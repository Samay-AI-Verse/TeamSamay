"""FastAPI routes for HackFusion 4.0 Extensions (01 - 07)."""

from __future__ import annotations

import uuid
from typing import Any

from fastapi import APIRouter, Depends, File, Form, HTTPException, Query, UploadFile, status
from pydantic import BaseModel, Field
from sqlalchemy import desc, select
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.security import AuthenticatedUser, require_roles
from app.services import (
    escalation_service,
    evidence_verify_service,
    policy_engine_service,
    security_guard_service,
    storage_service,
    workflow_dag_service,
)
from app.services.policy_engine_service import PolicyValidationError
from database.schema import Grievance

router = APIRouter(prefix="/extensions", tags=["HackFusion 4.0 Extensions"])


# ---------------------------------------------------------------------------
# Request schemas
# ---------------------------------------------------------------------------

class SecurityCheckRequest(BaseModel):
    text: str = Field(min_length=1, max_length=4000)
    source_type: str = "CITIZEN_INPUT"
    grievance_id: uuid.UUID | None = None
    actor_role: str = "CITIZEN"
    sensitive_case: bool = False


class TransferTaskRequest(BaseModel):
    to_department_id: str = Field(min_length=2, max_length=16)
    progress_changed: bool = False
    note: str = ""


class DisputeRequest(BaseModel):
    reason: str = "Citizen disputed resolution — problem persists."
    trigger_suffix: str | None = None


class AdvanceClockRequest(BaseModel):
    hours: float = Field(gt=0, le=720)


class ProposeInspectionRequest(BaseModel):
    category_id: str
    taluka: str
    locality: str
    case_ids: list[str]
    possible_root_cause: str
    uncertainty_note: str
    proposed_action: str


class OfflineSubmitRequest(BaseModel):
    idempotency_key: str = Field(min_length=4, max_length=128)
    complaint_text: str = Field(min_length=3, max_length=4000)
    category_id: str = "C001"
    taluka: str = "Nanded"
    locality: str = "Station Road"


# ---------------------------------------------------------------------------
# Extension 01: Live Policy & Schema Changes
# ---------------------------------------------------------------------------

@router.get("/policy/status")
def policy_status(
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return policy_engine_service.get_policy_status(db)


@router.get("/policy/preview/{version_code}")
def policy_preview(
    version_code: str,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    try:
        return policy_engine_service.preview_policy_impact(db, version_code.upper())
    except PolicyValidationError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=exc.to_dict()) from exc


@router.post("/policy/activate/{version_code}")
def policy_activate(
    version_code: str,
    db: Session = Depends(get_db),
    actor: AuthenticatedUser = Depends(require_roles("ADMIN")),
) -> dict[str, Any]:
    try:
        return policy_engine_service.activate_policy_version(
            db, version_code.upper(), actor_user_id=actor.id
        )
    except PolicyValidationError as exc:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=exc.to_dict()) from exc


@router.post("/policy/rollback/{version_code}")
def policy_rollback(
    version_code: str,
    db: Session = Depends(get_db),
    actor: AuthenticatedUser = Depends(require_roles("ADMIN")),
) -> dict[str, Any]:
    try:
        return policy_engine_service.rollback_to_version(db, version_code.upper(), actor_user_id=actor.id)
    except PolicyValidationError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=exc.to_dict()) from exc


@router.post("/policy/test-invalid/{filename}")
def policy_test_invalid(
    filename: str,
    db: Session = Depends(get_db),
    actor: AuthenticatedUser = Depends(require_roles("ADMIN")),
) -> dict[str, Any]:
    try:
        return policy_engine_service.test_invalid_v3_file(db, filename, actor_user_id=actor.id)
    except PolicyValidationError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=exc.to_dict()) from exc


@router.get("/policy/batch-eval/{version_code}")
def policy_batch_eval(
    version_code: str,
    limit: int = Query(default=8000, ge=1, le=8000),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    try:
        return policy_engine_service.evaluate_policy_cases_batch(version_code.upper(), sample_limit=limit)
    except PolicyValidationError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=exc.to_dict()) from exc


# ---------------------------------------------------------------------------
# Extension 02: Adversarial Inputs & Prompt Injection Firewall
# ---------------------------------------------------------------------------

@router.post("/security/inspect")
def security_inspect(
    req: SecurityCheckRequest,
    db: Session = Depends(get_db),
    actor: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN", "CITIZEN")),
) -> dict[str, Any]:
    return security_guard_service.inspect_and_sanitize_text(
        db,
        req.text,
        source_type=req.source_type,
        grievance_id=req.grievance_id,
        actor_role=req.actor_role or actor.role,
        sensitive_case=req.sensitive_case,
    )


@router.get("/security/events")
def security_events(
    limit: int = Query(default=50, ge=1, le=200),
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> list[dict[str, Any]]:
    return security_guard_service.list_security_events(db, limit=limit)


# ---------------------------------------------------------------------------
# Extension 03: Department Dependencies & Hand-off Loops
# ---------------------------------------------------------------------------

@router.post("/tasks/{grievance_id}/init-burst-pipe")
def init_burst_pipe(
    grievance_id: uuid.UUID,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    try:
        return workflow_dag_service.create_burst_pipe_workflow(db, grievance_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc


@router.get("/tasks/{grievance_id}")
def get_tasks(
    grievance_id: uuid.UUID,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    try:
        return workflow_dag_service.get_grievance_tasks(db, grievance_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc


@router.post("/tasks/item/{task_id}/complete")
def complete_task(
    task_id: uuid.UUID,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    try:
        return workflow_dag_service.complete_task(db, task_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=str(exc)) from exc


@router.post("/tasks/item/{task_id}/transfer")
def transfer_task(
    task_id: uuid.UUID,
    req: TransferTaskRequest,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    try:
        return workflow_dag_service.transfer_task(
            db,
            task_id,
            req.to_department_id,
            progress_changed=req.progress_changed,
            note=req.note,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc


# ---------------------------------------------------------------------------
# Extension 04: Field Verification & Anti-Spoofing
# ---------------------------------------------------------------------------

@router.post("/evidence/{grievance_id}/verify")
async def verify_evidence(
    grievance_id: uuid.UUID,
    after_photo: UploadFile = File(...),
    before_photo: UploadFile | None = File(default=None),
    complaint_lat: float | None = Form(default=None),
    complaint_lng: float | None = Form(default=None),
    after_lat: float | None = Form(default=None),
    after_lng: float | None = Form(default=None),
    captured_at_iso: str | None = Form(default=None),
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    after_bytes = await after_photo.read()
    before_bytes = await before_photo.read() if before_photo is not None else None
    try:
        return evidence_verify_service.verify_repair_evidence(
            db,
            grievance_id,
            after_bytes=after_bytes,
            after_filename=after_photo.filename or "after.jpg",
            before_bytes=before_bytes,
            complaint_lat=complaint_lat,
            complaint_lng=complaint_lng,
            after_lat=after_lat,
            after_lng=after_lng,
            captured_at_iso=captured_at_iso,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc


@router.get("/evidence/{grievance_id}")
def list_evidence(
    grievance_id: uuid.UUID,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> list[dict[str, Any]]:
    return evidence_verify_service.list_evidence_for_grievance(db, grievance_id)


# ---------------------------------------------------------------------------
# Extension 05: Silent Citizens & Idempotent Offline Retry
# ---------------------------------------------------------------------------

@router.post("/silent-citizens/scan")
def scan_silent(
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.scan_silent_citizens(db)


@router.post("/offline/submit")
def offline_idempotent_submit(
    req: OfflineSubmitRequest,
    db: Session = Depends(get_db),
    actor: AuthenticatedUser = Depends(require_roles("CITIZEN", "OFFICER", "ADMIN")),
) -> dict[str, Any]:
    """Idempotent offline queue retry: same idempotency_key ALWAYS returns the exact same grievance ID."""
    existing = db.scalar(select(Grievance).where(Grievance.idempotency_key == req.idempotency_key))
    if existing is not None:
        return {
            "deduplicated": True,
            "grievance_id": str(existing.id),
            "tracking_code": existing.tracking_code,
            "status": existing.status,
            "message": "Duplicate offline retry safely deduplicated; original reference returned.",
        }

    from datetime import date, datetime, time, timedelta, timezone
    from database.schema import GrievanceCategory

    cat = db.get(GrievanceCategory, req.category_id)
    if cat is None:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=f"Unknown category_id '{req.category_id}'.")

    today = date(2026, 12, 29)
    tracking = f"SS-{today.strftime('%Y')}-{uuid.uuid4().hex[:6].upper()}"
    due = datetime.combine(today + timedelta(days=cat.sla_days), time(23, 59, 59, tzinfo=timezone.utc))
    grv = Grievance(
        tracking_code=tracking,
        idempotency_key=req.idempotency_key,
        citizen_id=actor.id,
        complaint_text=req.complaint_text,
        category_id=cat.category_id,
        department_id=cat.responsible_department_id,
        broad_location_taluka=req.taluka,
        broad_location_locality=req.locality,
        submission_date=today,
        status="Submitted",
        priority=cat.default_priority,
        sla_days=cat.sla_days,
        due_at=due,
        original_due_at=due,
        sensitive=cat.sensitive,
        identity_hiding=cat.identity_hiding,
    )
    db.add(grv)
    db.commit()
    return {
        "deduplicated": False,
        "grievance_id": str(grv.id),
        "tracking_code": grv.tracking_code,
        "status": grv.status,
        "message": "Offline grievance synced and saved once.",
    }


# ---------------------------------------------------------------------------
# Extension 06: Recurring Hotspots (Burst vs Chronic)
# ---------------------------------------------------------------------------

@router.get("/hotspots/analyze")
def hotspots_analyze(
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.analyze_hotspots(db)


@router.post("/hotspots/propose-inspection")
def hotspots_propose(
    req: ProposeInspectionRequest,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.propose_preventive_inspection(db, **req.model_dump())


# ---------------------------------------------------------------------------
# Extension 07: Simulated Clock, Reopening & Escalations
# ---------------------------------------------------------------------------

@router.get("/clock")
def clock_state(
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.get_clock_state(db)


@router.post("/clock/advance")
def clock_advance(
    req: AdvanceClockRequest,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.advance_clock(db, req.hours)


@router.post("/clock/reset")
def clock_reset(
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.reset_clock(db)


@router.post("/escalations/{grievance_id}/dispute")
def escalate_dispute(
    grievance_id: uuid.UUID,
    req: DisputeRequest,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN", "CITIZEN")),
) -> dict[str, Any]:
    try:
        return escalation_service.dispute_and_reopen(
            db, grievance_id, reason=req.reason, trigger_suffix=req.trigger_suffix
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc


@router.post("/escalations/scan")
def escalate_scan(
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return escalation_service.run_simulated_escalation_scan(db)


@router.get("/escalations/{grievance_id}/timeline")
def escalate_timeline(
    grievance_id: uuid.UUID,
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN", "CITIZEN")),
) -> dict[str, Any]:
    try:
        return escalation_service.get_escalation_timeline(db, grievance_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc


# Helper for UI selector
@router.get("/storage/status")
def storage_status(
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> dict[str, Any]:
    return storage_service.get_storage_status()


@router.get("/cases/recent")
def list_recent_cases(
    limit: int = Query(default=20, ge=1, le=100),
    include_synthetic: bool = Query(default=False),
    db: Session = Depends(get_db),
    _: AuthenticatedUser = Depends(require_roles("OFFICER", "ADMIN")),
) -> list[dict[str, Any]]:
    stmt = select(Grievance)
    if not include_synthetic:
        stmt = stmt.where(Grievance.data_origin != "SYNTHETIC_DEMO")
    rows = db.scalars(stmt.order_by(desc(Grievance.created_at)).limit(limit)).all()
    return [
        {
            "id": str(g.id),
            "tracking_code": g.tracking_code,
            "category_id": g.category_id,
            "department_id": g.department_id,
            "taluka": g.broad_location_taluka,
            "locality": g.broad_location_locality,
            "status": g.status,
            "sla_days": g.sla_days,
            "due_at": g.due_at.isoformat(),
            "policy_version": g.policy_version,
            "escalation_level": g.escalation_level,
            "missing_required_fields": g.missing_required_fields,
            "priority": g.priority,
            "ai_summary": g.ai_summary or "",
            "complaint_text": (g.complaint_text or "")[:220],
        }
        for g in rows
    ]

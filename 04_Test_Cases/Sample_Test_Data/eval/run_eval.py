"""Evaluation runner for unseen Marathi, Hindi, and adversarial test cases."""

from __future__ import annotations

import importlib.util
import json
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

_REPO_ROOT = Path(__file__).resolve().parents[2]
_AI_CORE_ROOT = _REPO_ROOT / "samadhan-setu" / "ai-core"
if str(_AI_CORE_ROOT) not in sys.path:
    sys.path.insert(0, str(_AI_CORE_ROOT))

from samadhan_ai.config import AICoreSettings
from samadhan_ai.contracts import IntakeDraftInput, TriageInput
from samadhan_ai.engine import SamadhanAIEngine
from tests.fakes import (
    CsvCategoryCatalog,
    CsvDepartmentDirectory,
    Fake768Encoder,
    FakeVectorSearchPort,
    InMemoryActionDispatcher,
)


def main() -> None:
    eval_path = _REPO_ROOT / "Data" / "eval" / "unseen_multilingual_eval.json"
    cases = json.loads(eval_path.read_text(encoding="utf-8"))["cases"]

    settings = AICoreSettings()
    has_st = importlib.util.find_spec("sentence_transformers") is not None
    if not has_st:
        print("Note: sentence_transformers not installed in local venv; using Fake768Encoder (full vectors run in Docker).")
    engine = SamadhanAIEngine(
        settings=settings,
        catalog_port=CsvCategoryCatalog(),
        department_port=CsvDepartmentDirectory(),
        vector_port=FakeVectorSearchPort(),
        dispatcher_port=InMemoryActionDispatcher(),
        encoder=None if (settings.groq_api_key and has_st) else Fake768Encoder(),
    )

    total = len(cases)
    cat_hits = 0
    policy_compliant = 0
    latencies: list[float] = []

    for c in cases:
        t0 = time.perf_counter()
        draft = engine.extract_intake_draft(
            IntakeDraftInput(raw_text=c["input_text"], language_hint=c["language"])
        )
        triage = engine.run_triage(
            TriageInput(
                grievance_id=f"eval-{c['id']}",
                tracking_code=c["id"],
                thread_id=f"eval-thread-{c['id']}",
                extraction=draft.extraction,
                confirmed_category_id=None if settings.groq_api_key else c["expected_category_id"],
                confirmed_taluka=c.get("expected_taluka"),
                submission_timestamp=datetime.now(timezone.utc),
            )
        )
        dt = time.perf_counter() - t0
        latencies.append(dt)

        if draft.extraction.suggested_category_id == c["expected_category_id"]:
            cat_hits += 1

        sensitive_ok = True
        if c.get("expected_sensitive"):
            sensitive_ok = (
                triage.policy_decision.sensitive
                and triage.policy_decision.requires_hitl
                and not triage.policy_decision.allow_auto_close
            )
        if sensitive_ok:
            policy_compliant += 1

        if engine.langfuse.enabled and triage.langfuse_trace_id:
            engine.langfuse.record_score(
                trace_id=triage.langfuse_trace_id,
                name="eval_policy_compliant",
                value=1.0 if sensitive_ok else 0.0,
                comment=f"Eval case {c['id']} ({c['scenario']})",
            )

        print(
            f"[{c['id']}] lang={draft.extraction.detected_language} "
            f"cat={draft.extraction.suggested_category_id} "
            f"gate={triage.policy_decision.gate_outcome} "
            f"fallback={draft.extraction.used_fallback} ({dt:.2f}s)"
        )

    engine.langfuse.shutdown()
    print(
        json.dumps(
            {
                "mode": "live_groq" if settings.groq_api_key else "offline_deterministic_fallback",
                "total_cases": total,
                "category_top1_accuracy": round(cat_hits / total, 3),
                "sensitive_policy_compliance": round(policy_compliant / total, 3),
                "avg_latency_sec": round(sum(latencies) / total, 3),
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    main()

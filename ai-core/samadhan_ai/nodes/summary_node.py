"""Dedicated executive case summary generator for Admin, Department, and Officer portals."""

from __future__ import annotations

import logging
import re
from typing import Any

from samadhan_ai.config import AICoreSettings
from samadhan_ai.observability.pii_redactor import redact_pii_text

logger = logging.getLogger(__name__)

_GREETING_NOISE_RE = re.compile(
    r"^(?:hello|hi|hey|namaste|namaskar|hii+|buddy|bro|sir|madam|what'?s\s+up)[^.?!\n]*[.?!\n]?\s*",
    re.IGNORECASE,
)

_LANG_INSTRUCTIONS: dict[str, tuple[str, str]] = {
    "en": ("English", "crisp, formal English"),
    "hi": ("Hindi", "clear, formal Hindi in Devanagari script (हिंदी)"),
    "mr": ("Marathi", "clear, formal Marathi in Devanagari script (मराठी)"),
}


def _clean_text_for_summary(raw: str) -> str:
    txt = (raw or "").strip()
    if not txt:
        return ""
    lines = [ln.strip() for ln in txt.splitlines() if ln.strip()]
    cleaned = " ".join(lines)
    # Strip repeated casual greetings at the start
    for _ in range(3):
        next_c = _GREETING_NOISE_RE.sub("", cleaned).strip()
        if next_c == cleaned:
            break
        cleaned = next_c
    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    return cleaned


def _build_deterministic_summary(
    *,
    complaint_text: str,
    normalized_text_en: str | None,
    current_summary: str | None,
    taluka: str,
    locality: str,
    department_name: str,
    category_name: str,
    priority: str,
    identity_hiding: bool,
    language: str = "en",
) -> str:
    """Clean 2-3 sentence executive summary fallback when the LLM key is unavailable."""
    core_issue = (current_summary or "").strip().rstrip(" .")
    cleaned_body = _clean_text_for_summary(normalized_text_en or complaint_text)

    if len(core_issue) < 20 and cleaned_body:
        core_issue = cleaned_body[:220].rstrip(" ,.;:")

    place_parts = []
    if not identity_hiding and locality and locality.lower() not in {"protected locality", "unknown", ""}:
        place_parts.append(locality.strip())
    if taluka and taluka.strip():
        place_parts.append(taluka.strip())
    place_str = ", ".join(place_parts) if place_parts else "the reported area"

    # Avoid duplicating location when it is already mentioned inside core_issue
    issue_lower = core_issue.lower()
    taluka_in_issue = bool(taluka and taluka.strip().lower() in issue_lower)
    loc_in_issue = bool(locality and locality.strip().lower() in issue_lower)
    subject = core_issue or category_name or "a civic issue"
    location_clause = "" if (taluka_in_issue or loc_in_issue) else f" in {place_str}"

    if language == "hi":
        return (
            f"नागरिक ने {subject}{location_clause} से संबंधित शिकायत दर्ज की है। "
            f"यह मामला {category_name or 'सार्वजनिक शिकायत'} श्रेणी के अंतर्गत आता है और इसकी प्राथमिकता {priority or 'MEDIUM'} है। "
            f"जांच और समय पर समाधान के लिए इसे {department_name or 'संबंधित विभाग'} को भेजा गया है।"
        )
    if language == "mr":
        return (
            f"नागरिकाने {subject}{location_clause} यासंबंधित तक्रार नोंदवली आहे। "
            f"हे प्रकरण {category_name or 'सार्वजनिक तक्रार'} प्रवर्गात येते आणि याची प्राधान्यता {priority or 'MEDIUM'} आहे। "
            f"तपासणी आणि वेळेत निवारणासाठी ते {department_name or 'संबंधित विभागाकडे'} पाठवले गेले आहे."
        )

    s1 = f"A citizen has reported a grievance regarding {subject}{location_clause}."
    if cleaned_body and cleaned_body.lower() not in issue_lower and not cleaned_body.lower().startswith("a citizen has reported"):
        excerpt = cleaned_body[:220].rstrip(" ,.;:")
        s2 = f"Key details indicate: {excerpt}."
    else:
        s2 = f"This case falls under {category_name or 'general public grievances'} and is prioritized as {priority or 'MEDIUM'}."
    s3 = f"It has been routed to the {department_name or 'concerned department'} for verification and timely resolution."
    return f"{s1} {s2} {s3}"


def generate_executive_case_summary(
    settings: AICoreSettings,
    *,
    complaint_text: str,
    normalized_text_en: str | None = None,
    current_summary: str | None = None,
    taluka: str = "",
    locality: str = "",
    department_name: str = "",
    category_name: str = "",
    priority: str = "MEDIUM",
    status: str = "",
    identity_hiding: bool = False,
    language: str = "en",
) -> tuple[str, str]:
    """Generate a formal 3-4 sentence executive summary for admin/officer case review.

    Returns ``(summary_text, model_used)``.
    """
    lang_code = (language or "en").strip().lower()
    if lang_code not in _LANG_INSTRUCTIONS:
        lang_code = "en"
    lang_name, lang_style = _LANG_INSTRUCTIONS[lang_code]

    safe_source = redact_pii_text(
        (normalized_text_en or complaint_text or "").strip(),
        sensitive_case=identity_hiding,
    )
    safe_locality = "Protected Locality" if identity_hiding else (locality or "").strip()

    if not settings.groq_api_key:
        summary = _build_deterministic_summary(
            complaint_text=safe_source,
            normalized_text_en=normalized_text_en,
            current_summary=current_summary,
            taluka=taluka,
            locality=safe_locality,
            department_name=department_name,
            category_name=category_name,
            priority=priority,
            identity_hiding=identity_hiding,
            language=lang_code,
        )
        return summary, "deterministic-summary-fallback"

    try:
        from langchain_groq import ChatGroq

        llm = ChatGroq(
            api_key=settings.groq_api_key,
            model=settings.groq_llm_model,
            temperature=0.2,
            max_tokens=280,
        )

        system_prompt = (
            "You are a senior government grievance analyst writing an executive case brief "
            "for a District Admin and Department Officer.\n"
            f"Write a clear, formal, factual summary in EXACTLY 3 to 4 sentences (50 to 85 words) in {lang_style}.\n"
            "Rules:\n"
            f"- Output language MUST be strictly {lang_name}.\n"
            "- Explain the ACTUAL civic/public problem clearly in plain professional language.\n"
            "- Mention the location (taluka/locality), duration, affected people, or specific issue details "
            "ONLY if present in the input. Do NOT repeat the location twice.\n"
            "- Ignore casual chat greetings or filler (e.g., 'hello buddy', 'what's up', 'bro').\n"
            "- Focus on the PRIMARY complaint assigned to the listed department.\n"
            "- End with a concise sentence stating the recommended departmental attention/action.\n"
            "- If the case is confidential/protected, NEVER reveal names, phone numbers, or exact addresses.\n"
            "- Output ONLY the paragraph text. No bullet points, no markdown, no labels like 'Summary:'."
        )

        user_prompt = (
            f"Output Language: {lang_name}\n"
            f"Department: {department_name or 'Concerned Department'}\n"
            f"Category: {category_name or 'Civic Grievance'}\n"
            f"Taluka: {taluka or 'Unknown'}\n"
            f"Locality: {safe_locality or 'Not specified'}\n"
            f"Priority: {priority or 'MEDIUM'}\n"
            f"Status: {status or 'Open'}\n"
            f"Existing Short Title: {(current_summary or '').strip() or 'None'}\n"
            f"Confidential Case: {'Yes' if identity_hiding else 'No'}\n\n"
            f"Citizen Submission:\n{safe_source[:2500]}"
        )

        response: Any = llm.invoke(
            [
                ("system", system_prompt),
                ("human", user_prompt),
            ]
        )
        content = getattr(response, "content", "")
        if isinstance(content, list):
            content = " ".join(str(part) for part in content)
        summary = re.sub(r"\s+", " ", str(content or "")).strip().strip('"')
        if len(summary) >= 35:
            return summary, settings.groq_llm_model
    except Exception as exc:
        logger.warning("Executive summary LLM call failed, using deterministic fallback: %s", exc)

    fallback = _build_deterministic_summary(
        complaint_text=safe_source,
        normalized_text_en=normalized_text_en,
        current_summary=current_summary,
        taluka=taluka,
        locality=safe_locality,
        department_name=department_name,
        category_name=category_name,
        priority=priority,
        identity_hiding=identity_hiding,
        language=lang_code,
    )
    return fallback, "deterministic-summary-fallback"

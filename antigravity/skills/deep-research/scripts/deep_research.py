"""Antigravity deep-research workflow.

Orchestrates parallel researcher agents (Helium), an optional single gap-review
(Neon) + follow-up research round (Helium), and a final report writer (Neon).
"""

import json
from pathlib import Path

RESEARCHER_SCHEMA = {
    "type": "object",
    "properties": {
        "notes_path": {"type": "string"},
        "summary": {"type": "string"},
        "critical_gaps": {
            "type": "array",
            "items": {"type": "string"},
        },
    },
    "required": ["notes_path", "summary", "critical_gaps"],
}

GAP_REVIEW_SCHEMA = {
    "type": "object",
    "properties": {
        "needs_followup": {"type": "boolean"},
        "rationale": {"type": "string"},
        "followups": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "slug": {"type": "string"},
                    "role": {"type": "string"},
                    "topic": {"type": "string"},
                    "objective": {"type": "string"},
                    "key_questions": {
                        "type": "array",
                        "items": {"type": "string"},
                    },
                    "suggested_sources": {
                        "type": "array",
                        "items": {"type": "string"},
                    },
                    "constraints": {
                        "type": "array",
                        "items": {"type": "string"},
                    },
                },
                "required": ["slug", "role", "topic", "objective", "key_questions"],
            },
        },
    },
    "required": ["needs_followup", "rationale", "followups"],
}

WRITER_SCHEMA = {
    "type": "object",
    "properties": {
        "report_path": {"type": "string"},
        "title": {"type": "string"},
        "summary": {"type": "string"},
    },
    "required": ["report_path", "title", "summary"],
}


def _bullets(items, fallback="None specified"):
    if not items:
        return f"- {fallback}"
    return "\n".join(f"- {item}" for item in items)


def _researcher_prompt(subtopic, notes_dir, researcher_guide):
    slug = subtopic["slug"].removesuffix(".md")
    notes_path = notes_dir / f"{slug}.md"
    return (
        f"Research {subtopic['topic']}.\n\n"
        f"Objective: {subtopic['objective']}\n\n"
        f"Key questions:\n{_bullets(subtopic.get('key_questions'))}\n\n"
        f"Suggested sources:\n{_bullets(subtopic.get('suggested_sources'))}\n\n"
        f"Constraints:\n{_bullets(subtopic.get('constraints'))}\n\n"
        f"Save your output notes to: {notes_path}\n\n"
        f"**As a first step, read {researcher_guide} for instructions on how to "
        f"conduct research and structure your notes.**\n\n"
        f"When done, call `finish` with:\n"
        f"- `notes_path`: \"{notes_path}\"\n"
        f"- `summary`: 2-4 sentence summary of key findings\n"
        f"- `critical_gaps`: list of critical unanswered questions that would "
        f"make the final report incomplete (empty list `[]` if none)"
    )


def _gap_review_prompt(question, round1_results, existing_slugs):
    summaries = []
    for item in round1_results:
        gaps = item.get("critical_gaps") or []
        summaries.append(
            f"### {item['notes_path']}\n"
            f"Summary: {item['summary']}\n"
            f"Critical gaps:\n{_bullets(gaps, fallback='None')}"
        )
    joined = "\n\n".join(summaries)
    return (
        f"Review the round-1 research summaries for the question:\n"
        f"> {question}\n\n"
        f"{joined}\n\n"
        f"Decide whether a single follow-up research round is **strictly necessary** "
        f"to prevent the final report from being materially incomplete. Follow-up "
        f"research delays delivery, so default to `needs_followup: false` unless "
        f"a critical gap cannot be worked around.\n\n"
        f"If `needs_followup` is true, produce 1 to 3 tightly scoped follow-up "
        f"tasks with fresh slugs not in {sorted(existing_slugs)}.\n"
        f"Call `finish` with your decision."
    )


def _writer_prompt(question, notes_dir, report_path, earlier_research, writer_guide):
    return (
        f"Read all research notes in {notes_dir}/ and synthesize them into a "
        f"research report that answers: {question}\n\n"
        f"Earlier research in this conversation to build on: {earlier_research}\n\n"
        f"Save your final report to this exact path: {report_path}\n\n"
        f"**As a first step, read {writer_guide} for instructions on how to "
        f"structure and write your research report.**\n\n"
        f"When done, call `finish` with `report_path` (\"{report_path}\"), "
        f"the report `title`, and a 3-5 sentence `summary`."
    )


question = args["question"]
title = args["title"]
workdir = Path(args["workdir"])
skill_dir = Path(args["skill_dir"])
subtopics = args["subtopics"]
earlier_research = args.get("earlier_research", "none")
researcher_model = args.get("researcher_model", "Gemini Helium (Medium)")
reviewer_model = args.get("reviewer_model", "Gemini Neon (Medium)")
writer_model = args.get("writer_model", "Gemini Neon (Medium)")
allow_followup = args.get("allow_followup", True)
max_seconds = args.get("max_seconds", 1800)
max_agents = args.get("max_agents", len(subtopics) + 5)

notes_dir = workdir / "research_notes" / title
reports_dir = workdir / "reports"
report_path = reports_dir / f"{title}.md"
researcher_guide = skill_dir / "references" / "researcher.md"
writer_guide = skill_dir / "references" / "report-writer.md"

notes_dir.mkdir(parents=True, exist_ok=True)
reports_dir.mkdir(parents=True, exist_ok=True)


async def run_deep_research(scope):
    phase("Research")
    log(f"Starting {len(subtopics)} researcher(s) on {researcher_model}")
    round1_results = await parallel(
        subtopics,
        lambda st: agent(
            _researcher_prompt(st, notes_dir, researcher_guide),
            schema=RESEARCHER_SCHEMA,
            role=st.get("role", f"Research {st['slug']}"),
            model=researcher_model,
        ),
    )

    followup_results = []
    any_gaps = any(r.get("critical_gaps") for r in round1_results)
    if allow_followup and any_gaps:
        phase("Gap review")
        existing_slugs = {st["slug"].removesuffix(".md") for st in subtopics}
        review = await agent(
            _gap_review_prompt(question, round1_results, existing_slugs),
            schema=GAP_REVIEW_SCHEMA,
            role="Review research gaps",
            model=reviewer_model,
        )
        log(f"Gap review: needs_followup={review['needs_followup']} ({review['rationale']})")
        followups = (review.get("followups") or [])[:3]
        if review["needs_followup"] and followups:
            phase("Follow-up research")
            log(f"Running {len(followups)} follow-up researcher(s) on {researcher_model}")
            followup_results = await parallel(
                followups,
                lambda st: agent(
                    _researcher_prompt(st, notes_dir, researcher_guide),
                    schema=RESEARCHER_SCHEMA,
                    role=st.get("role", f"Follow-up {st['slug']}"),
                    model=researcher_model,
                ),
            )
    elif not allow_followup:
        log("Follow-up round disabled (allow_followup=False).")
    else:
        log("No critical gaps reported; skipping follow-up round.")

    phase("Write report")
    log(f"Synthesizing final report on {writer_model} -> {report_path}")
    writer_result = await agent(
        _writer_prompt(question, notes_dir, report_path, earlier_research, writer_guide),
        schema=WRITER_SCHEMA,
        role="Write final report",
        model=writer_model,
    )

    return {
        "report_path": writer_result["report_path"],
        "title": writer_result["title"],
        "summary": writer_result["summary"],
        "notes_dir": str(notes_dir),
        "researchers_run": len(round1_results),
        "followups_run": len(followup_results),
        "tokens": tokens_used(scope),
    }


output = await with_budget(
    run_deep_research,
    max_agents=max_agents,
    max_seconds=max_seconds,
)
print(json.dumps(output, indent=2))

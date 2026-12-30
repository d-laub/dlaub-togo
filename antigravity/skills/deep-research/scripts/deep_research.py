"""Antigravity deep-research workflow.

Orchestrates:
1. Parallel depth-0 researcher agents (Helium), each in `opinion` or `truth` mode.
2. For `truth` subtopics, recursive parallel rabbit-hole auditor agents (Helium)
   inspecting Methods, Supplements, GitHub repos, citation chains, and replications
   up to `max_audit_depth`, with deduplication, fault isolation, and a dedicated
   audit budget so the final report writer is never starved.
3. Optional single gap-review (Neon) + follow-up research round (Helium).
4. Final report writer (Neon) synthesizing all notes and audit verdicts.
"""

import json
import re
from pathlib import Path

AUDIT_LEAD_SCHEMA = {
    "type": "object",
    "properties": {
        "slug": {"type": "string"},
        "target_type": {
            "type": "string",
            "enum": [
                "methods_and_supplement",
                "github_repo",
                "citation_chain",
                "replication_or_critique",
                "raw_data_or_table",
            ],
        },
        "claim_to_verify": {"type": "string"},
        "artifact_url": {"type": "string"},
        "what_to_check": {"type": "string"},
        "priority": {
            "type": "string",
            "enum": ["high", "medium"],
        },
    },
    "required": [
        "slug",
        "target_type",
        "claim_to_verify",
        "artifact_url",
        "what_to_check",
        "priority",
    ],
}

RESEARCHER_SCHEMA = {
    "type": "object",
    "properties": {
        "notes_path": {"type": "string"},
        "summary": {"type": "string"},
        "critical_gaps": {
            "type": "array",
            "items": {"type": "string"},
        },
        "audit_leads": {
            "type": "array",
            "items": AUDIT_LEAD_SCHEMA,
        },
    },
    "required": ["notes_path", "summary", "critical_gaps", "audit_leads"],
}

AUDITOR_SCHEMA = {
    "type": "object",
    "properties": {
        "notes_path": {"type": "string"},
        "verdict": {
            "type": "string",
            "enum": [
                "verified",
                "partially_supported",
                "contradicted",
                "invalidated",
                "unverifiable",
            ],
        },
        "summary": {"type": "string"},
        "deeper_leads": {
            "type": "array",
            "items": AUDIT_LEAD_SCHEMA,
        },
    },
    "required": ["notes_path", "verdict", "summary", "deeper_leads"],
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
                    "mode": {"type": "string", "enum": ["opinion", "truth"]},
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
                "required": [
                    "slug",
                    "mode",
                    "role",
                    "topic",
                    "objective",
                    "key_questions",
                ],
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


def _safe_slug(raw, fallback="lead"):
    cleaned = re.sub(r"[^a-z0-9_]+", "_", raw.lower().strip()).strip("_")
    return (cleaned or fallback)[:48]


def _lead_key(lead):
    url = lead.get("artifact_url", "").strip().lower().rstrip("/")
    target_type = lead.get("target_type", "").strip().lower()
    if url:
        return (target_type, url)
    return (target_type, _safe_slug(lead.get("slug", "")))


def _researcher_prompt(subtopic, notes_dir, researcher_guide):
    slug = _safe_slug(subtopic["slug"].removesuffix(".md"), fallback="subtopic")
    mode = subtopic.get("mode", "truth")
    if mode not in ("opinion", "truth"):
        raise ValueError(f"Subtopic '{slug}' has invalid mode '{mode}' (expected 'opinion' or 'truth').")
    notes_path = notes_dir / f"{slug}.md"
    if mode == "truth":
        audit_instruction = (
            "- `audit_leads`: list of concrete primary-artifact verification leads "
            "(Methods/Supplements, GitHub repos, upstream citations, replications) "
            "for every load-bearing claim you could not fully audit yourself. "
            "Prioritize `high` leads first; empty list `[]` only if every load-bearing "
            "claim was already verified directly in primary artifacts."
        )
    else:
        audit_instruction = (
            "- `audit_leads`: MUST be an empty list `[]` (this is an `opinion` subtopic; "
            "verify attribution and quotes directly without spawning primary-artifact audits)."
        )
    return (
        f"Research {subtopic['topic']}.\n\n"
        f"Epistemic mode: **{mode}**\n\n"
        f"Objective: {subtopic['objective']}\n\n"
        f"Key questions:\n{_bullets(subtopic.get('key_questions'))}\n\n"
        f"Suggested sources:\n{_bullets(subtopic.get('suggested_sources'))}\n\n"
        f"Constraints:\n{_bullets(subtopic.get('constraints'))}\n\n"
        f"Save your output notes to: {notes_path}\n\n"
        f"**As a first step, read {researcher_guide} and follow the `{mode}` mode "
        f"instructions for conducting research and structuring your notes.**\n\n"
        f"When done, call `finish` with:\n"
        f"- `notes_path`: \"{notes_path}\"\n"
        f"- `summary`: 2-4 sentence summary of key findings\n"
        f"- `critical_gaps`: list of critical unanswered thematic questions that would "
        f"make the final report incomplete (empty list `[]` if none)\n"
        f"{audit_instruction}"
    )


def _auditor_prompt(lead, parent_slug, audit_path, depth, max_depth, auditor_guide):
    can_recurse = depth < max_depth
    deeper_instruction = (
        "- `deeper_leads`: list of NEW load-bearing upstream primary artifacts "
        "(e.g., a cited paper, referenced preprocessing repo, or hidden supplementary table) "
        "uncovered during this audit that are strictly required to settle the verdict "
        "(at most 2; empty list `[]` if your verdict is already settled)."
        if can_recurse
        else "- `deeper_leads`: MUST be `[]` (maximum audit depth reached)."
    )
    return (
        f"Primary-source audit (depth {depth}/{max_depth}) for parent subtopic `{parent_slug}`.\n\n"
        f"Target type: `{lead['target_type']}`\n"
        f"Claim to verify: {lead['claim_to_verify']}\n"
        f"Primary artifact URL / pointer: {lead['artifact_url']}\n"
        f"What to check: {lead['what_to_check']}\n\n"
        f"Save your audit notes to: {audit_path}\n\n"
        f"**As a first step, read {auditor_guide} for instructions on how to inspect "
        f"primary artifacts and structure your audit report.**\n\n"
        f"When done, call `finish` with:\n"
        f"- `notes_path`: \"{audit_path}\"\n"
        f"- `verdict`: one of `verified`, `partially_supported`, `contradicted`, "
        f"`invalidated`, `unverifiable`\n"
        f"- `summary`: 2-4 sentence summary of what the primary artifact actually shows\n"
        f"{deeper_instruction}"
    )


def _gap_review_prompt(question, round1_results, audit_results, existing_slugs):
    summaries = []
    for item in round1_results:
        gaps = item.get("critical_gaps") or []
        summaries.append(
            f"### {item['notes_path']}\n"
            f"Summary: {item['summary']}\n"
            f"Critical gaps:\n{_bullets(gaps, fallback='None')}"
        )
    audit_block = ""
    if audit_results:
        lines = [
            f"- [{a.get('verdict', 'unknown')}] {a.get('notes_path') or '(failed)'}: {a.get('summary', '')}"
            for a in audit_results
        ]
        audit_block = "\n\n## Completed Primary-Source Audits\n" + "\n".join(lines)

    joined = "\n\n".join(summaries) + audit_block
    return (
        f"Review the round-1 research summaries and completed audits for the question:\n"
        f"> {question}\n\n"
        f"{joined}\n\n"
        f"Decide whether a single follow-up research round is **strictly necessary** "
        f"to prevent the final report from being materially incomplete (ignore gaps "
        f"already resolved by the completed primary-source audits). Follow-up "
        f"research delays delivery, so default to `needs_followup: false` unless "
        f"a critical gap cannot be worked around.\n\n"
        f"If `needs_followup` is true, produce 1 to 3 tightly scoped follow-up "
        f"tasks (each with `mode` set to `opinion` or `truth`) with fresh slugs "
        f"not in {sorted(existing_slugs)}.\n"
        f"Call `finish` with your decision."
    )


def _writer_prompt(question, notes_dir, audits_dir, report_path, earlier_research, subtopic_modes, writer_guide):
    mode_lines = "\n".join(f"- `{slug}`: **{mode}**" for slug, mode in subtopic_modes.items())
    return (
        f"Read all research notes in {notes_dir}/ and all primary-source audit "
        f"reports in {audits_dir}/ (if any) and synthesize them into a research "
        f"report that answers: {question}\n\n"
        f"Subtopic epistemic modes:\n{mode_lines}\n\n"
        f"Earlier research in this conversation to build on: {earlier_research}\n\n"
        f"Save your final report to this exact path: {report_path}\n\n"
        f"**As a first step, read {writer_guide} for instructions on how to "
        f"structure, weight evidence, and write your research report.**\n\n"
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

has_truth_subtopics = any(st.get("mode", "truth") == "truth" for st in subtopics)
max_audit_depth = args.get("max_audit_depth", 2 if has_truth_subtopics else 0)
max_leads_per_node = args.get("max_leads_per_node", 4)
max_audit_agents = args.get("max_audit_agents", 20 if has_truth_subtopics else 0)
max_seconds = args.get("max_seconds", 2400 if has_truth_subtopics else 1200)
# Reserve headroom for gap reviewer + up to 3 followups + writer so audits never starve synthesis.
default_max_agents = len(subtopics) + max_audit_agents + 6
max_agents = args.get("max_agents", default_max_agents)

notes_dir = workdir / "research_notes" / title
audits_dir = notes_dir / "audits"
reports_dir = workdir / "reports"
report_path = reports_dir / f"{title}.md"
researcher_guide = skill_dir / "references" / "researcher.md"
auditor_guide = skill_dir / "references" / "auditor.md"
writer_guide = skill_dir / "references" / "report-writer.md"

notes_dir.mkdir(parents=True, exist_ok=True)
if has_truth_subtopics:
    audits_dir.mkdir(parents=True, exist_ok=True)
reports_dir.mkdir(parents=True, exist_ok=True)


async def run_deep_research(scope):
    phase("Research")
    subtopic_modes = {}
    for st in subtopics:
        slug = _safe_slug(st["slug"].removesuffix(".md"), fallback="subtopic")
        mode = st.get("mode", "truth")
        if mode not in ("opinion", "truth"):
            raise ValueError(f"Subtopic '{slug}' has invalid mode '{mode}'.")
        subtopic_modes[slug] = mode

    log(f"Starting {len(subtopics)} researcher(s) on {researcher_model} (modes: {subtopic_modes})")
    round1_results = await parallel(
        subtopics,
        lambda st: agent(
            _researcher_prompt(st, notes_dir, researcher_guide),
            schema=RESEARCHER_SCHEMA,
            role=st.get("role", f"Research {st['slug']}"),
            model=researcher_model,
        ),
    )

    # Recursive parallel rabbit-hole audits for `truth` subtopics.
    all_audit_results = []
    if has_truth_subtopics and max_audit_depth > 0 and max_audit_agents > 0:
        seen_keys = set()
        used_paths = set()
        remaining_slots = max_audit_agents

        def select_leads(raw_leads, parent_slug, limit):
            nonlocal remaining_slots
            # Prioritize high-priority leads first.
            ordered = sorted(
                raw_leads or [],
                key=lambda l: 0 if l.get("priority") == "high" else 1,
            )
            chosen = []
            for lead in ordered:
                if len(chosen) >= limit or remaining_slots <= 0:
                    break
                key = _lead_key(lead)
                if key in seen_keys:
                    continue
                seen_keys.add(key)
                lead_slug = _safe_slug(lead.get("slug", "audit"))
                base_name = f"{parent_slug}__{lead_slug}"
                candidate = audits_dir / f"{base_name}.md"
                idx = 2
                while str(candidate) in used_paths:
                    candidate = audits_dir / f"{base_name}_{idx}.md"
                    idx += 1
                used_paths.add(str(candidate))
                remaining_slots -= 1
                chosen.append((parent_slug, lead, candidate))
            return chosen

        async def run_audit_safe(parent_slug, lead, audit_path, depth):
            try:
                res = await agent(
                    _auditor_prompt(
                        lead,
                        parent_slug,
                        audit_path,
                        depth,
                        max_audit_depth,
                        auditor_guide,
                    ),
                    schema=AUDITOR_SCHEMA,
                    role=f"Audit {lead['target_type']}: {_safe_slug(lead['slug'])[:24]}",
                    model=researcher_model,
                )
                return {
                    "parent_slug": parent_slug,
                    "depth": depth,
                    "target_type": lead["target_type"],
                    "artifact_url": lead["artifact_url"],
                    **res,
                }
            except BudgetExceeded:
                raise
            except Exception as exc:
                log(f"Audit {audit_path.name} failed (isolated): {exc}")
                return {
                    "parent_slug": parent_slug,
                    "depth": depth,
                    "target_type": lead["target_type"],
                    "artifact_url": lead["artifact_url"],
                    "notes_path": "",
                    "verdict": "unverifiable",
                    "summary": f"Audit failed with error: {exc}",
                    "deeper_leads": [],
                }

        frontier = []
        for st, res in zip(subtopics, round1_results):
            slug = _safe_slug(st["slug"].removesuffix(".md"), fallback="subtopic")
            if subtopic_modes[slug] != "truth":
                continue
            frontier.extend(select_leads(res.get("audit_leads"), slug, max_leads_per_node))

        depth = 1
        while frontier and depth <= max_audit_depth:
            phase(f"Rabbit-hole audits (depth {depth})")
            log(f"Running {len(frontier)} parallel auditor(s) at depth {depth} (remaining audit budget: {remaining_slots})")
            depth_results = await parallel(
                frontier,
                lambda item: run_audit_safe(item[0], item[1], item[2], depth),
            )
            all_audit_results.extend(depth_results)

            if depth >= max_audit_depth or remaining_slots <= 0:
                break

            next_frontier = []
            deeper_limit = max(1, min(2, max_leads_per_node))
            for item, ares in zip(frontier, depth_results):
                parent_slug = item[0]
                next_frontier.extend(
                    select_leads(ares.get("deeper_leads"), parent_slug, deeper_limit)
                )
            frontier = next_frontier
            depth += 1

    followup_results = []
    any_gaps = any(r.get("critical_gaps") for r in round1_results)
    if allow_followup and any_gaps:
        phase("Gap review")
        existing_slugs = set(subtopic_modes.keys())
        review = await agent(
            _gap_review_prompt(question, round1_results, all_audit_results, existing_slugs),
            schema=GAP_REVIEW_SCHEMA,
            role="Review research gaps",
            model=reviewer_model,
        )
        log(f"Gap review: needs_followup={review['needs_followup']} ({review['rationale']})")
        followups = (review.get("followups") or [])[:3]
        if review["needs_followup"] and followups:
            phase("Follow-up research")
            log(f"Running {len(followups)} follow-up researcher(s) on {researcher_model}")
            for st in followups:
                subtopic_modes[_safe_slug(st["slug"].removesuffix(".md"))] = st.get("mode", "truth")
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
        _writer_prompt(
            question,
            notes_dir,
            audits_dir,
            report_path,
            earlier_research,
            subtopic_modes,
            writer_guide,
        ),
        schema=WRITER_SCHEMA,
        role="Write final report",
        model=writer_model,
    )

    return {
        "report_path": writer_result["report_path"],
        "title": writer_result["title"],
        "summary": writer_result["summary"],
        "notes_dir": str(notes_dir),
        "audits_dir": str(audits_dir) if has_truth_subtopics else None,
        "researchers_run": len(round1_results),
        "auditors_run": len(all_audit_results),
        "followups_run": len(followup_results),
        "tokens": tokens_used(scope),
    }


output = await with_budget(
    run_deep_research,
    max_agents=max_agents,
    max_seconds=max_seconds,
)
print(json.dumps(output, indent=2))

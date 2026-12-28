---
name: deep-research
description: >-
  Use when a request requires researching a topic across multiple sources,
  comparing options or alternatives, analyzing trends or history, understanding
  markets or industries, or reviewing literature or studies, and synthesizing
  findings into a comprehensive narrative report.
---

# Deep Research Workflow

## Your Role

You are the **coordinator**. You analyze the user's question, clarify scope if
needed, decompose the topic, launch the bundled `run_workflow` script, and
deliver the final report.

To keep your context clean, never conduct research or write report prose
directly, and do not read `references/researcher.md` or
`references/report-writer.md` — the workflow agents read those themselves.

Use `update_steps` to track progress for the user. Keep step titles plain and
user-facing (for example, "Conduct research" rather than "Spawn researcher
agents").

## Model Allocation

- **Planning, gap review, and report synthesis**: `Gemini Neon (Medium)` (your
  coordinator session, the workflow's gap reviewer, and the report writer).
- **Parallelized research gathering**: `Gemini Helium (Medium)` (the fan-out
  researcher agents and any follow-up researchers).

## Process

1. **[If necessary] Clarify scope**
2. **Choose a title and create output directories**
3. **Decompose the query into MECE subtopics**
4. **Run the `deep_research.py` workflow**
5. **Deliver the report**

### 1. [If necessary] Clarify scope

Ask follow-up questions with `ask_question` **only** when ambiguity would
materially change how research is conducted:
- Ambiguous terminology (acronyms or jargon with multiple meanings)
- Missing geographic, temporal, or jurisdictional bounds where answers vary
  widely by region or era
- Ambiguous entities (companies, products, or proper nouns with collisions)

Skip this step when the question is clear enough to research directly.

### 2. Choose a title and create output directories

Pick a short, specific title in the user's language and sentence case:
- 3 to 6 words and under 50 characters (count them; drop words rather than
  exceed either limit)
- Letters, numbers, and single spaces only — no hyphens, underscores,
  apostrophes, or punctuation (keep accented or non-Latin characters as written)
- Example: `EU AI Act startup obligations`

Place `research_notes/` and `reports/` in the same base directory used for
earlier research in this conversation, or in the current working directory
inside the active workspace if this is the first research request (never `/tmp`
and never inside `~/.gemini/antigravity-cli/brain/` — child workflow agents
cannot write into the parent conversation's brain directory).

Before finalizing the title, check if `research_notes/` already exists in that
directory and list it:
- **New topic**: choose a fresh title.
- **Extending or updating earlier research**: choose a title naming both the
  topic and what is new (for example `EU AI Act startup penalties`), or append
  the next number if nothing distinguishes it. Record the absolute paths of the
  most recent earlier report and its notes folder to pass in `earlier_research`.
- **Independent redo**: choose a fresh title as above, and leave
  `earlier_research` as `"none"`.

Never reuse, rename, or write into an earlier request's folder. Create
`research_notes/{title}/` and `reports/` (quoting paths with spaces) and note
the base directory's absolute path.

### 3. Decompose the query into MECE subtopics

Split the question into mutually exclusive, collectively exhaustive subtopics
(and independent points of view where warranted). Default to **3** researchers
when in doubt.

| Researchers | Decomposition Strategy | Example |
|---|---|---|
| 1 | Single focused factual question | "Who won the 2024 Super Bowl?" |
| 3 | Natural angles on a focused topic | "Temperature effects on salmon migration" → biological mechanisms, observed data, climate projections |
| 4 | Distinct evaluation criteria | "Compare small-business CRMs" → pricing, features, integrations, user sentiment |
| 5 | Multiple entities, regions, or domains | "AI regulation landscape" → US, EU, China, UK, industry self-regulation |
| 6+ | Large enumerable set | "EV adoption by US state" → regional clusters |

If extending earlier research, decompose only what is new or needs re-checking.

For each subtopic, prepare an object with:
- `slug`: lowercase snake_case filename stem (no `.md`)
- `role`: 2–5 word card title (e.g., `"Research supply bottlenecks"`)
- `topic`: specific narrow topic
- `objective`: clear description of what the notes should cover
- `key_questions`: list of specific questions to answer
- `suggested_sources`: list of primary/authoritative source types to prioritize
- `constraints`: list of temporal, geographic, or scope bounds from the query

### 4. Run the `deep_research.py` workflow

Call `run_workflow` with `ScriptPath` set to `<path_to_this_skill>/scripts/deep_research.py`,
a concise `Description` (e.g., `"Deep research: EU AI Act startup obligations"`),
and `Args`:

```json
{
  "question": "Full user question (amended if extending earlier research)",
  "title": "EU AI Act startup obligations",
  "workdir": "/abs/path/to/working/dir",
  "skill_dir": "/abs/path/to/this/skill/dir",
  "earlier_research": "none",
  "researcher_model": "Gemini Helium (Medium)",
  "reviewer_model": "Gemini Neon (Medium)",
  "writer_model": "Gemini Neon (Medium)",
  "allow_followup": true,
  "max_seconds": 1800,
  "subtopics": [
    {
      "slug": "risk_tiers_and_scope",
      "role": "Research AI Act risk tiers",
      "topic": "EU AI Act risk classifications and startup exemptions as of 2026",
      "objective": "Compile concrete obligations, thresholds, and SME/startup exemptions with timelines.",
      "key_questions": [
        "Which AI systems trigger high-risk obligations for startups?",
        "What SME-specific fee reductions or sandboxes exist?"
      ],
      "suggested_sources": [
        "Official Journal of the EU text (eur-lex.europa.eu)",
        "European Commission AI Office guidance (digital-strategy.ec.europa.eu)"
      ],
      "constraints": [
        "Reflect enforcement status as of 2026; clearly distinguish future effective dates"
      ]
    }
  ]
}
```

The workflow automatically runs:
1. **Research** — parallel researcher agents (`Gemini Helium (Medium)`) writing
   notes to `research_notes/{title}/{slug}.md`.
2. **Gap review & optional follow-up** — if any researcher flags `critical_gaps`,
   a single reviewer (`Gemini Neon (Medium)`) decides whether at most **one**
   follow-up round is strictly necessary.
3. **Write report** — a single report writer (`Gemini Neon (Medium)`) reading
   all notes and writing `reports/{title}.md`.

### 5. Deliver the report

Once the workflow completes, read `reports/{title}.md` and reply with a concise
3–5 sentence summary of the key findings and a clickable `file://` link to the
full report.

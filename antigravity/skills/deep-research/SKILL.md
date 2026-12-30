---
name: deep-research
description: >-
  Use when a request requires researching a topic across multiple sources,
  comparing options or alternatives, analyzing trends or history, understanding
  markets or industries, evaluating scientific or technical claims, auditing
  papers, methods, or code, or reviewing literature and community consensus, and
  synthesizing findings into a comprehensive narrative report.
---

# Deep Research Workflow

## Your Role

You are the **coordinator**. You analyze the user's question, classify its
epistemic mode, clarify scope if needed, decompose the topic, launch the
bundled `run_workflow` script, and deliver the final report.

To keep your context clean, never conduct research or write report prose
directly, and do not read `references/researcher.md`, `references/auditor.md`,
or `references/report-writer.md` — the workflow agents read those themselves.

Use `update_steps` to track progress for the user. Keep step titles plain and
user-facing (for example, "Conduct research" rather than "Spawn researcher
agents").

## Model Allocation

- **Planning, gap review, and report synthesis**: `Gemini Neon (Medium)` (your
  coordinator session, the workflow's gap reviewer, and the report writer).
- **Parallelized research gathering & primary-source auditing**: `Gemini Helium
  (Medium)` (the fan-out researchers, nested rabbit-hole auditors, and any
  follow-up researchers).

## Process

1. **[If necessary] Clarify scope**
2. **Classify epistemic mode (`opinion` vs `truth`)**
3. **Choose a title and create output directories**
4. **Decompose the query into MECE subtopics**
5. **Run the `deep_research.py` workflow**
6. **Deliver the report**

### 1. [If necessary] Clarify scope

Ask follow-up questions with `ask_question` **only** when ambiguity would
materially change how research is conducted:
- Ambiguous terminology (acronyms or jargon with multiple meanings)
- Missing geographic, temporal, or jurisdictional bounds where answers vary
  widely by region or era
- Ambiguous entities (companies, products, or proper nouns with collisions)
- Genuine ambiguity about whether the user wants **what people think**
  (`opinion`) or **what is actually true** (`truth`) when the phrasing could
  mean either

Skip this step when the question is clear enough to research directly.

### 2. Classify epistemic mode (`opinion` vs `truth`)

Before decomposing, classify what each part of the question is asking for. Every
subtopic MUST declare an explicit `mode`: `"opinion"` or `"truth"`.

| Mode | Observable Signal in Query | Verification Bar | Workflow Behavior |
|---|---|---|---|
| `opinion` | Asks **what people think**: consensus, sentiment, stakeholder views, adoption attitudes, vendor positioning, policy stances, or commentary ("What do X think about Y?", "How is Z perceived?") | **Simple attribution**: confirm who said what, when, and in what context; represent the spectrum of views accurately from primary quotes/posts | Flat parallel fan-out + optional lightweight gap review (no deep method/code auditing) |
| `truth` | Asks **what is true**: empirical, scientific, medical, benchmark, causal, or technical claims ("Does X actually beat Y?", "Does A cause B?", "Do the headline results hold up?", "How does Z actually work?") | **Rigorous primary-artifact audit**: follow load-bearing claims down into Methods sections, Supplementary tables/PDFs, GitHub repos/code/issues, upstream citations, and independent replications | **Nested parallel rabbit-hole fan-out**: discovery researchers emit structured `audit_leads`; the workflow recursively fans out parallel auditor agents to inspect primary artifacts |

**Mixed queries:** If a query asks both what people believe *and* whether it
holds up (for example, *"What is the consensus on X, and does the evidence
support it?"*), assign `mode: "opinion"` to the sentiment/consensus subtopic(s)
and `mode: "truth"` to the empirical/audit subtopic(s). Never blend both modes
inside one subtopic.

### 3. Choose a title and create output directories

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

### 4. Decompose the query into MECE subtopics

Split the question into mutually exclusive, collectively exhaustive subtopics
(and independent points of view where warranted). Default to **3** researchers
when in doubt.

| Researchers | Decomposition Strategy | Example |
|---|---|---|
| 1 | Single focused factual question | "Who won the 2024 Super Bowl?" |
| 3 | Natural angles on a focused topic | "Temperature effects on salmon migration" → biological mechanisms, observed data, climate projections |
| 4 | Distinct evaluation criteria or adversarial scrutiny | "Do scGPT benchmarks hold up?" → original paper/code claims, independent task A benchmarks, independent task B benchmarks, methodological pitfalls |
| 5 | Multiple entities, regions, or domains | "AI regulation landscape" → US, EU, China, UK, industry self-regulation |
| 6+ | Large enumerable set | "EV adoption by US state" → regional clusters |

If extending earlier research, decompose only what is new or needs re-checking.

For each subtopic, prepare an object with:
- `slug`: lowercase snake_case filename stem (no `.md`)
- `mode`: **required** — `"opinion"` or `"truth"`
- `role`: 2–5 word card title (e.g., `"Audit scGPT benchmark claims"`)
- `topic`: specific narrow topic
- `objective`: clear description of what the notes should cover
- `key_questions`: list of specific questions to answer
- `suggested_sources`: list of primary/authoritative source types to prioritize
  (for `truth` subtopics, prioritize primary papers, Methods/Supplements,
  GitHub repos, and independent replications — never suggest blogs or press
  releases as evidence of truth)
- `constraints`: list of temporal, geographic, or scope bounds from the query

### 5. Run the `deep_research.py` workflow

Call `run_workflow` with `ScriptPath` set to `<path_to_this_skill>/scripts/deep_research.py`,
a concise `Description` (e.g., `"Deep research: scGPT vs linear baseline benchmarks"`),
and `Args`:

```json
{
  "question": "Full user question (amended if extending earlier research)",
  "title": "scGPT vs linear baseline benchmarks",
  "workdir": "/abs/path/to/working/dir",
  "skill_dir": "/abs/path/to/this/skill/dir",
  "earlier_research": "none",
  "researcher_model": "Gemini Helium (Medium)",
  "reviewer_model": "Gemini Neon (Medium)",
  "writer_model": "Gemini Neon (Medium)",
  "allow_followup": true,
  "max_audit_depth": 2,
  "max_leads_per_node": 4,
  "max_audit_agents": 20,
  "max_seconds": 2400,
  "subtopics": [
    {
      "slug": "scgpt_headline_claims",
      "mode": "truth",
      "role": "Audit scGPT headline claims",
      "topic": "scGPT original paper benchmark setup, metrics, and code for cell-type annotation and perturbation prediction",
      "objective": "Identify the load-bearing benchmark claims in Cui et al. (2024) and surface concrete primary artifacts (Methods, Supplementary tables, official repo scripts/issues) for deep auditing.",
      "key_questions": [
        "What exact tasks, metrics, and baselines did Cui et al. report, and which were zero-shot vs fine-tuned?",
        "Which primary artifacts (Methods, Supplements, GitHub code, cited baselines) must be audited to verify those claims?"
      ],
      "suggested_sources": [
        "Cui et al. Nature Methods (2024) full text, Methods, and Supplementary Tables",
        "Official bowang-lab/scGPT GitHub repository, evaluation scripts, and issue tracker"
      ],
      "constraints": [
        "Treat abstract and Table 1 figures as unverified claims until Methods/code are audited"
      ]
    }
  ]
}
```

**Tuning parameters by mode:**
- **Pure `opinion` queries**: omit `max_audit_depth`, `max_leads_per_node`, and
  `max_audit_agents` (the workflow skips auditing for `opinion` subtopics and
  defaults `max_seconds` to `1200`).
- **Any `truth` subtopic**: keep `max_audit_depth: 2` (depth 0 discovery →
  depth 1 primary-artifact audit → depth 2 nested audit of upstream citations /
  secondary repos uncovered at depth 1), `max_leads_per_node: 4` (depth 2
  automatically narrows to 2), `max_audit_agents: 20` (increase to `30` for
  broad multi-paper audits), and `max_seconds: 2400`.

The workflow automatically runs:
1. **Research (Depth 0)** — parallel researcher agents (`Gemini Helium
   (Medium)`) writing notes to `research_notes/{title}/{slug}.md`. `truth`
   researchers also emit structured `audit_leads` for every load-bearing claim
   whose primary artifact (Methods, Supplement, GitHub code, upstream citation)
   was not fully verified.
2. **Nested Rabbit-Hole Audits (Depth 1..`max_audit_depth`)** — for `truth`
   subtopics only, the workflow deduplicates `audit_leads` and fans out parallel
   auditor agents (`Gemini Helium (Medium)`) to inspect Methods, Supplements,
   GitHub repos, and citation chains, writing verdicts to
   `research_notes/{title}/audits/{parent}__{lead}.md`. If a depth-1 auditor
   uncovers a deeper load-bearing artifact (`deeper_leads`), the workflow fans
   out depth-2 auditors in parallel up to `max_audit_agents`. Individual auditor
   failures are isolated so they never cancel sibling audits.
3. **Gap review & optional follow-up** — if any researcher flags `critical_gaps`
   not already addressed by audits, a single reviewer (`Gemini Neon (Medium)`)
   decides whether at most **one** follow-up round is strictly necessary.
4. **Write report** — a single report writer (`Gemini Neon (Medium)`) reading
   all discovery notes and audit verdicts and writing `reports/{title}.md`.

### 6. Deliver the report

Once the workflow completes, read `reports/{title}.md` and reply with a concise
3–5 sentence summary of the key findings (noting any major audit verdicts or
unaudited primary-source gaps for `truth` queries) and a clickable `file://`
link to the full report.

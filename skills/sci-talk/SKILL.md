---
name: sci-talk
description: Use when planning, structuring, revising, or critiquing a scientific talk, seminar, conference presentation, grant pitch, or slide deck — especially when turning a manuscript/repo into slides, trimming an overlong deck, pitching methods to a mixed-discipline panel, or fixing flat IMRaD-order presentations.
metadata:
  type: technique
---

# Scientific Talk (`sci-talk`)

## Overview

A scientific talk is a **visual story that transforms an audience**, not an oral manuscript or a technical specification. Synthesizes Nancy Duarte's *Resonate*, Arjun Raj's 3-act scientific adaptation, Edward Tufte's data-graphics discipline (`tufte-data-viz`), and repo-backed scientific rigor (`scientific-writing`).

**Core principles:**
- **Structure beats slide polish** (Raj): a clear narrative arc rescues imperfect slides; slick formatting never rescues an IMRaD data dump.
- **Audience = Hero, Speaker = Mentor** (Duarte): you are Yoda, not Luke. Open on the audience's world, never on credentials.
- **Every claim stays backed** (`scientific-writing`): if `docs/writing/*/story.md` exists, reuse its verified thesis, artifacts, and dropped threads; never invent numbers or citations.

For full *Resonate* rules, Feynman / Markus Covert / Barbara McClintock case studies, S.T.A.R. Moment taxonomy, and resistance lenses, read `references/resonate-and-raj.md`.

---

## Mode Selection

- **If building a talk** (from a repo, `story.md`, manuscript, or idea) → produce the 7-slot **Talk Plan** below *before* drafting individual slides.
- **If critiquing or revising an existing deck** → audit slots 1–5 (Big Idea, 3-Act Sparkline, Talisman, Data→Meaning, Close) *first*, then fix slide/figure density. Never polish wording on a broken structure.

---

## Talk-Length Presets

Self-impose a **brevity buffer** (Duarte: ~67–85% of the allotted slot) so Q&A and pacing breathe.

| Format | Total Slot | Target Spoken | Act Structure | Results | Talisman Cadence |
|---|---|---|---|---|---|
| **Seminar** | 45–60 min | 35–42 min | Full 3-Act (Act 1 + Act 2 montage + Act 3) | ≥2 major results | Every 5–10 min |
| **Conference / Pitch** | 10–15 min | 9–13 min | Compressed Act 2 (1–2 key controls) | 1–2 major results | 2–3 anchors |
| **Lightning** | 2–5 min | 2–4 min | Act 1 + Act 3 only (drop Act 2) | 1 sharp result | 1 opening/closing visual |

---

## Required Talk Plan Contract (7 Slots)

Every talk build or structural overhaul MUST populate all 7 slots in order before slide layout.

### Slot 1 — Audience & Journey (From → To)
- Name the audience segments (e.g., biologists, physicists, clinicians) and the **Overlap** (shared goals, questions, humble qualifications).
- State the transformation: **Move From** [current belief / habit] **→ To** [new belief / action].
- Cut dedicated lab-bio / credentials slides ("me-ness"); credibility comes from framing the problem clearly and rigorous evidence.

### Slot 2 — The Big Idea (1 Complete Sentence)
Must have all three parts:
1. **Your unique point of view** (not a topic label like *"Melanoma RNA variability"*).
2. **What is at stake** if the audience adopts or ignores it (calibrated to scientific gravity).
3. **A complete declarative sentence** (noun + verb; ideally addressed to the audience).

**Filter rule (*Murder Your Darlings*):** Cut or move to Backup every side-project, subplot, or experiment that does not serve the Big Idea. Cap surviving main themes at **3–5 MECE messages** written as full sentences with contrast. If working in a code+results repo, read `docs/writing/*/story.md` first (when present) to reuse its confirmed thesis, artifact pointers, and dropped-threads list, and back every result slide in Slot 6 with a concrete artifact or verified citation.

### Slot 3 — 3-Act Scientific Arc & Sparkline
Never copy a paper's frontloaded IMRaD order (`Abstract → Intro → Methods → Fig 1 → Fig 2 → Fig 3 → Fig 4 → Limitations → Future Directions`). Map the talk to the **Sparkline** (*What Is* ↔ *What Could Be*) and **Raj's 3-Act structure**:

- **Act 1 — Setup & Lock-In Contrast** (setup ≤10–15% of talk):
  1. State current field consensus (**What Is**) in plain language — zero hidden jargon.
  2. Sprinkle 1–2 hints from prior work of **What Could Be** hiding in plain sight (*Obi-Wan's Force tricks*).
  3. **Turning Point 1 (Call to Adventure):** Expose the stark gap between *What Is* and *What Could Be*.
  4. **Close Act 1 with Major Result #1** (or a concrete **cliffhanger** in methods talks: *perform the magic trick before explaining the equations*). Never spoil Act 3 here.
- **Act 2 — Contrast & Inoculation** (seminars full; conference talks compressed; lightning talks dropped):
  - Oscillate between *What Is* and *What Could Be* (content contrast). In foundational or methods-heavy talks where *What Is* dominates, oscillate **fact/math ↔ context/biology/history** (Feynman).
  - **Training Montage ("Resisting the Call"):** Proactively knock down the audience's top skepticism, controls, and alternative explanations *here* — not in a flat Limitations dump at the end. Gold standard: the audience thinks *"wouldn't it be cool if…"* and the **very next slide** shows that exact test.
  - **Fill Out the Story** (optional): deepen an implication without giving away the Act 3 turning point.
- **Act 3 — Turning Point 2 & New Bliss**:
  1. **Pivot to implications:** *"If this is true, then X must happen — does it?"*
  2. **Major Result #2** (seminars) or concrete biological/clinical consequence (methods/short talks).
  3. **Call to Action** (discrete, executable next step for Doers / Suppliers / Influencers / Innovators) — never a bare to-do list.
  4. **Return to the Beginning (New Bliss):** Re-show the opening consensus so it now looks *positively quaint*. End on a higher plane — **never** end on "Future Directions", a caveat list, or a blank "Thank You / Questions?" slide (leave a crisp take-home / New Bliss anchor up during Q&A).

### Slot 4 — Visual Talisman (TV-Series Attention Rule)
Audiences zone out mid-talk and will not retain an early framework slide. Design **one recurring visual talisman** (e.g., two competing models, a schematic pipeline, or a state diagram) and **re-display it every 5–10 minutes** (at every act/section boundary), highlighting what just changed and what comes next. Pair with explicit verbal wayfinding (*Signal* + *Itemize*, per Feynman).

### Slot 5 — Data → Meaning, Emotional Calibration & S.T.A.R. Moment
- **Data → Meaning:** Never leave a headline number naked (e.g., `0.89 vs 0.81 AUROC`). Translate every key metric with at least one of:
  - **Scale** (familiar physical/biological/clinical magnitude),
  - **Compare** (meaningful cross-domain or decision benchmark), or
  - **Context** (mechanistic driver of peaks, anomalies, or failure regimes).
- **Analytical-audience emotional calibration:** Pure rigor without *why* fails to move cross-disciplinary panels; melodrama destroys scientific credibility. Use a **"thin veneer of emotional appeal"** (Markus Covert PhD): **at minimum, open and close with *why*** (what changes for biology, patients, or the field). Never agree to strip out *why* or narrative arc even when a speaker asks for "just equations and benchmarks."
- **Delivery contrast:** Plan at least one mode shift every ~10 minutes (diagram ↔ data ↔ live intuition/question ↔ pause) and prevent Barbara McClintock-style leaping (never compress observation → model → conclusion → result into one sentence).
- **1 S.T.A.R. Moment** (*Something They'll Always Remember*): Choose one sincere, audience-calibrated peak (memorable dramatization/demo, repeatable sound bite [repeat ≥2× + pause + project], evocative visual, emotive story, or contextualized shocking statistic).

### Slot 6 — Per-Slide Storyboard & Tufte Talk-Figure Specs
Plan the full sequence **outside slide software first** (outline / storyboard table).

- **Slide rules (Duarte + Raj):**
  - **Single-channel rule:** Audiences read OR listen, never both. Ban "slideuments."
  - **1 idea per slide**, **<3-second glance test**, **≤2-minute dwell** per slide.
  - **Complete-sentence assertion titles** stating the slide's claim (never *"Results 2"* or *"Heatmap"*).
  - Move dense methods, derivations, and caveats to **Presenter View notes** or **Backup slides**.
- **Figure rules — REQUIRED SUB-SKILL: `tufte-data-viz` (adapted for projection):**
  - *Keep from Tufte:* Direct labels (no legend boxes), no top/right spines, no gridlines, gray-first + single accent highlight, Lie Factor 0.95–1.05, comparison context, plain-language labels (zero `snake_case`, raw column names, or filenames), eraser & collision tests.
  - *Adapt for live talks:* **Never paste raw multi-panel manuscript figures onto a slide.** Crop/split to 1 focal panel (or 1 direct comparison pair) per slide, or build complexity progressively across 2–3 sequential slides; use ≥18 pt labels legible from the back row; move full technical captions/provenance to speaker notes or Backup.

### Slot 7 — Rehearsal & Honest-Critics Screening Plan
Solo timed runs are necessary but **never sufficient** (Duarte Rule #8; Markus Covert's 20 cross-disciplinary rehearsals).
- **Host a Screening with Honest Critics:**
  - Recruit 2–4 critics matching the audience — **including cross-disciplinary naysayers** outside your sub-field.
  - Budget **3× the talk duration** (e.g., 45 min for a 15-min pitch; 2–3 hr for a 45-min seminar).
  - Hand every critic **printed slides + speaker notes** to mark words and visuals.
  - **Ban defensiveness** (*"yeah, but..."*, *"if they knew my field..."*). Iterate until critics outside your specialty converge on clarity.

---

## Common Rationalizations & Red Flags

| Rationalization (User or Agent) | Reality & Required Action |
|---|---|
| *"This is a technical methods talk — no storytelling or emotion, just equations and benchmarks."* | Analytical audiences still require a **thin veneer of *why*** (open & close with *why*, cliffhanger before equations, Feynman fact↔context oscillation, Data→Meaning). Never ship a flat spec. |
| *"Keep my secondary side-projects — the committee expects thoroughness."* | Off-Big-Idea projects dilute the thesis and signal poor judgment. Move to **Backup slides** and mention in one sentence (*Murder Your Darlings*). |
| *"I'll just drop my 4 manuscript figures onto slides to save time."* | Multi-panel paper figures fail the **<3s glance test** and force *"look at panel C..."*. Crop/split to 1 focal panel per slide, strip `snake_case`, re-label ≥18 pt, apply gray + 1 accent. |
| *"I should open with my lab's background / credentials so they trust me."* | "Me-ness" stalls Act 1. Cut to 0 dedicated slides (10 s on Title slide); earn credibility via problem framing and Act 2 resistance inoculation. |
| *"Put Limitations and Future Directions at the end, then Thank You."* | Ending on caveats/TODOs violates *New Bliss* and recency. Weave controls/limitations into **Act 2 inoculation**, and close on **return-to-opening contrast + take-home anchor**. |
| *"I'll just do 2 timed solo runs to rehearse."* | Solo runs miss jargon blindness and structural jumps (McClintock failure). Require a **3×-length Screening with Honest Critics** from outside the sub-field. |

### Red Flags — STOP and Fix
- Opening with an Abstract-style spoiler of Act 3, or with raw equations before the *why* / cliffhanger.
- Mapping `Fig 1 → Act 1, Fig 2 → Act 2, Fig 3 → Act 3, Fig 4 → Act 4` mechanically instead of building a *What Is ↔ What Could Be* Sparkline.
- A talk >15 min with no recurring **visual talisman** every 5–10 min.
- Any headline number (`AUROC`, `p-value`, `fold-change`) without **Scale, Compare, or Context**.
- A deck ending on *"Limitations"*, *"Future Directions"*, or a blank *"Thank You / Questions?"* slide.

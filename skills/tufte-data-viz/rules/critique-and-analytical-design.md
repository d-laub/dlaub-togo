# Critique Rubric & Analytical Design Reference

Load this file when **critiquing an existing visualization**, auditing graphical integrity, or designing high-density / manuscript-grade multivariate graphics.

Sources: Edward Tufte's *The Visual Display of Quantitative Information* (VDQI, 2nd ed.), *Envisioning Information* (EI), *Visual Explanations* (VE), and *Beautiful Evidence* (BE). Concepts from later books are marked accordingly.

---

## Part 1 — Nine-Criterion VDQI Critique Rubric

Score each criterion **0–10** with a chart-specific observation anchored in VDQI. Do not confuse an *ugly design* with an *integrity violation* — reserve the lowest Integrity scores for graphics that cause the viewer to misread numbers.

| # | Criterion | Wt | Low-score signal | VDQI anchor | Remedy |
|---|-----------|:--:|------------------|-------------|--------|
| 1 | **Integrity** | 3× | Truncated bar axis, distorted area, cherry-picked range | Lie Factor outside 0.95–1.05 is substantial distortion (p. 57) | B1 |
| 2 | **Proportionality** | 2× | 1D value drawn as 2D area (scaling radius) or 3D volume | NYT MPG 14.8 (p. 57); WaPo derricks 9.5 (p. 62); TIME 3D barrel 59.4 (p. 71) | B1 |
| 3 | **Data-ink ratio** | 2× | Heavy grids, boxes, backgrounds, 3D, shadows dominate | Tufte raised data-ink from 0.1–0.2 to 0.7–0.9+ by erasing chrome (pp. 95, 103, 136) | B5 |
| 4 | **Redundant ink** | 1× | Same datum encoded N ways (height + fill + border + label) | ~65% of bar-chart ink erased with zero data loss (p. 101) | B6 |
| 5 | **Data density** | 1× | Tiny payload occupies a huge canvas | 0.15 numbers/in² is overwrought (p. 162); strong graphics reach 180–110,000/in² (pp. 30, 166) | B3, C6 |
| 6 | **Integration** | 1× | Separate legend box; labels stranded from data marks | Words, numbers, and graphics belong together (p. 13) | B4 |
| 7 | **Context** | 1× | No baseline, comparison, timeframe, or deflated currency | ≤20 numbers → table usually beats a graphic (p. 56) | B2, B7, C6 |
| 8 | **Clarity** | 1× | Congested, colliding labels, ambiguous axes | Direct, horizontal, collision-free labels | B4 |
| 9 | **Typography** | 0.5× | Decorative, rotated, or tiny illegible type | Serif upper/lowercase, readable hierarchy | B4 |

**Overall score** = weighted average (divisor = 12.5). Prioritize fixes by weight: Integrity & Proportionality first, then Data-ink, then the rest.

> *"The principles should not be applied rigidly or in a peevish spirit."* (VDQI p. 191) — If a graphic is honest and clear, score it high and say so.

---

## Part 2 — Lie Factor & Chartjunk Species

### Lie Factor (VDQI p. 57)
```text
Lie Factor = (percentage change shown visually) / (percentage change in data)
```
- **0.95 – 1.05**: truthful.
- **> 1.05**: exaggerates change; **< 0.95**: suppresses change.
- **Dimensionality rule (VDQI p. 71)**: the number of information-carrying dimensions depicted must not exceed the number of dimensions in the data. Scaling a circle's radius linearly by $x$ turns a 2× data change into a 4× area change (Lie Factor = 2.0); always scale area $\propto x$ ($r \propto \sqrt{x}$).

### Four Chartjunk Species (VDQI ch. 5)
1. **Moiré vibration** — cross-hatching, dense stippling, or competing optical patterns.
2. **The dreaded grid** — gridlines darker or heavier than data marks (VDQI p. 114).
3. **The duck** — self-promoting decoration where graphic style drives the chart instead of data.
4. **Decoration** — 3D bevels, drop shadows, gradient fills, clip art, or borders carrying zero information.

---

## Part 3 — Remedies (B1–B7) & Tufte Genres (C1–C10)

### Remedies
- **B1 (Integrity & dimensionality)**: restore zero baseline for bars; fix area/volume scaling; remove 3D.
- **B2 (Range-frame axes, VDQI pp. 130–132)**: trim scatter/line axis lines to exact `[min, max]` of the data; label endpoints.
- **B3 (Small multiples, VDQI pp. 42, 170)**: split overplotted series into a grid of identical-scale panels ordered meaningfully (by effect/rank/time, never accidental alphabetical).
- **B4 (Integrate text & graphic)**: replace legends with direct endpoint/in-place labels; annotate notable events.
- **B5 (Erase non-data-ink)**: strip heavy grids, boxes, shadows, gradients, background fills.
- **B6 (Erase redundant data-ink)**: keep the strongest single channel per datum (position > length > angle/area > color).
- **B7 (Standardize currency)**: deflate multi-year monetary series using real CPI and label `"real <base-year> <currency>"`.

### Canonical Tufte Genres
- **C1 Quartile plot** (VDQI pp. 124–125): erased box plot — thin range stem, offset IQR stroke, median dot.
- **C2 Range-frame scatter** (VDQI pp. 130–132): scatter whose axes span exact data `[min, max]`.
- **C3 Dot-dash plot** (VDQI p. 133): C2 plus marginal rug dashes along both axes showing 1D distributions.
- **C4 Redesigned bar / dot plot**: sorted horizontal bars (zero baseline) or Cleveland/Tufte dot plot.
- **C5 Small multiples** (VDQI p. 170): invariant-scale grid across a conditioning variable.
- **C6 Supertable** (VDQI p. 56): clean borderless table with right-aligned numbers and subtle grouping rules (preferred for ≤20 numbers).
- **C7 Sparklines** (*BE*): word-sized inline time-series (~80×20 px) embedded in prose or tables.
- **C8 Slopegraph** (*EI*): two-point before/after comparison with direct labels at both ends.
- **C9 White-grid bar** (VDQI p. 128): bars crossed by thin white background-colored reference lines instead of external dark gridlines.
- **C10 Time-series line**: thin dark line, range-frame axes, direct right-end label, inline event annotations.

---

## Part 4 — Analytical Design (EI / VE / BE)

### The Six Principles of Analytical Design (*Beautiful Evidence*)
1. **Show comparisons, contrasts, differences** — every graphic answers *"Compared to what?"*
2. **Show causality, mechanism, structure, explanation** — annotate or layer the *why* (e.g. intervention, threshold, artifact regime), not just the descriptive correlation.
3. **Show multivariate data** — real scientific problems have >2 variables; encode extra variables via small multiples, layering, shape, opacity, or proportional area rather than over-reducing.
4. **Completely integrate words, numbers, images** — place short, plain-language labels right beside the marks they explain; never leave raw `snake_case` column names, filenames, or code-like jargon in the graphic.
5. **Thoroughly describe the evidence (in a separate editable caption)** — document provenance, sample sizes, thresholds, units, and caveats in an editable caption element (`<figcaption>`, Markdown, Typst/LaTeX `\caption{}`) outside the rendered image so prose stays easy to revise without regenerating the figure.
6. **Content is paramount** — design cannot rescue weak or cherry-picked evidence.

### Layering & Separation (*Envisioning Information*)
- **1+1=3 effect**: two heavy adjacent lines create a phantom third visual stripe; lighten secondary elements so primary data separates cleanly.
- **Hierarchy by weight**: primary finding in high-contrast ink/accent; context in medium gray; reference lines and grids in faint light gray ("whisper, don't shout").
- **Squint test**: squint at the rendered chart — the main finding should remain visible while chrome disappears first.
- **Micro/macro design**: reward both a 2-second glance (macro pattern/regime) and close inspection (individual labeled points, exact values, marginal rugs).

---

## Part 5 — Eraser Test & Collision Test Playbooks

### Eraser Test
Walk every element before shipping:
- Numeric value printed directly next to a bar/point that already sits on a labeled tick? Drop one.
- Legend duplicating direct labels? Delete the legend.
- Repeated x/y tick labels on every panel of a shared-scale small-multiple grid? Keep only outer left column and bottom row (or first panel).
- Per-panel unit or scale notes repeating the subtitle? Erase them.

### Collision Test
Check the bounding box of every text element against other text, data curves, markers, and axis ticks:
- **Dense scatter / dot cloud**: route annotations out to open whitespace with thin leader lines; never drop prose into the point cloud.
- **Regime / epoch / zone labels**: place in a dedicated horizontal strip *above* the plot area.
- **Baseline / reference labels**: push to the outside right margin, aligned with the dashed reference line.
- **Explanatory prose & provenance**: move out of the rendered plot image into a separate editable caption element (`<figcaption>`, Markdown, Typst/LaTeX) — never bake filenames, column names, or footnote paragraphs into the PNG/SVG.
- **Inverted axes / tight endpoints**: verify extreme-value annotations don't collide with axis titles or top-edge ticks; nudge endpoint labels vertically when multiple lines finish close together.

---

## Critique Output Template

```markdown
## Critique: <graphic>
Context: <purpose & audience>

### Scores
- Integrity (3×): X/10 — <observation>
- Proportionality (2×): X/10 — <observation>
- Data-ink ratio (2×): X/10 — <observation>
- Redundant ink (1×): X/10 — <observation>
- Data density (1×): X/10 — <observation>
- Integration (1×): X/10 — <observation>
- Context (1×): X/10 — <observation>
- Clarity (1×): X/10 — <observation>
- Typography (0.5×): X/10 — <observation>
**Overall: X.X/10** — <one-sentence verdict>

### Distortion & Chartjunk
- Lie Factor: <value or n/a>
- Species present: <moiré / dreaded grid / duck / decoration / none>

### Analytical Design Gaps
- <lowest-scoring principles from comparison, causality, multivariate, provenance, layering, collisions>

### Genres Considered (ranked)
1. <genre> — <why>
2. <genre> — <why>
Default-challenge / Multi-render trigger: <justification or pair of alternatives>

### Prioritized Fixes
1. [B?, C?] <highest-impact concrete fix>
2. ...
```

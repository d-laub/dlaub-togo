---
name: tufte-data-viz
description: >-
  Use when creating, redesigning, reviewing, or critiquing charts, graphs,
  dashboards, sparklines, small multiples, maps, or any data visualization.
  Applies to matplotlib, ultraplot, seaborn, Plotly, Recharts, ECharts,
  Chart.js, D3.js, and SVG/HTML. Combines Tufte's VDQI & analytical design
  principles (data-ink ratio, Lie Factor, range-frames, small multiples,
  multivariate layering, eraser & collision tests, 9-criterion critique rubric)
  with modern screen-first standards (accessibility, responsive, dark mode).
allowed-tools: Read, Glob, Grep
---

# Tufte Data Visualization

Apply Edward Tufte's principles from *The Visual Display of Quantitative Information*, *Envisioning Information*, *Visual Explanations*, and *Beautiful Evidence* whenever creating or critiquing data graphics. Covers chart design and critique, not slide-deck layout.

> Synthesizes library configs and screen-first rules from `caylent/tufte-data-viz` (MIT), analytical design and eraser/collision gates from `aparente/tufte-viz`, and the VDQI critique rubric and multi-render discipline from `gnurio/tufte-vdqi-plugin`.

**Special cases:**
- **Critiquing an existing chart** → read `rules/critique-and-analytical-design.md` and run the 9-criterion weighted VDQI rubric + analytical design audit.
- **Geographic / spatial maps** → also read `rules/maps.md`.

---

## Create / Redesign Workflow

Follow these five steps in order:

### Step 1: Clarify the data story and audience

Before writing code, establish (or ask briefly if genuinely ambiguous):
1. **Key finding & mechanism**: what pattern or causal relationship must the chart make visible?
2. **Comparison context**: baseline, control, prior period, target, or peer group ("Compared to what?").
3. **Audience & medium**:
   - *Manuscript / print / methods figure*: high data density, multivariate encoding, clean white `#ffffff` or warm `#fffff8` canvas, provenance in caption.
   - *Internal review / web / dashboard*: fast finding-first takeaway, `#fffff8` (light) / `#151515` (dark), progressive disclosure, responsive & accessible.
4. **Is a chart warranted?** For 1–2 numbers, write a sentence. For ≤20 numbers, prefer a clean table (VDQI p. 56) unless a visual pattern justifies a graphic.

### Step 2: Pick the genre and challenge the default

Choose the chart form from the table below, then apply the **default-challenge rule**: if your top pick is a generic line, bar, scatter, or pie chart, either justify what alternatives lose or reach for a stronger Tufte genre (small multiples, dot-dash scatter, quartile plot, slopegraph, supertable, sparkline).

**Multi-render rule (for exploratory / ambiguous shapes):** when a data shape has two genuinely different strong Tufte encodings, offer or render both side-by-side when exploring:
- **≤20 numbers** → clean supertable + dot/bar chart
- **Many series of one x** → small multiples (shared scales) + overplotted lines with direct end-labels
- **Distributions across groups** → Tufte quartile plot (erased box) + strip/rug plot
- **Bivariate scatter** → range-frame scatter + dot-dash marginal rug variant

### Step 3: Apply universal & analytical design rules

Apply the universal defaults (rules 1–22) plus Tufte's analytical design principles (multivariate encoding, layering & separation, causality, provenance). Deviate only when the user asks or data demands it.

### Step 4: Apply ONE library rule file

Use the Library quick reference table below. Read **one** matching file from `rules/` for complete rcParams, helper functions, and idioms.

### Step 5: Pass the three shipping gates

Before presenting any chart, run all three gates:
1. **Eraser test**: for every element (label, tick, gridline, border, annotation), ask *can this be erased without losing information?* Watch for duplicate encodings (numeric labels next to ticks, legends duplicating direct labels, per-panel scale labels duplicating a shared-scale caption).
2. **Collision test**: mentally (or visually, after rendering) check the bounding box of every text element against other text, data lines, and dense markers. Standard fixes: move explanatory prose to caption/`<figcaption>`, place regime/epoch labels in a dedicated strip above the plot, push reference-line labels to the outside margin, and route in-plot annotations with short leader lines into clear whitespace.
3. **Integrity & validation checklist**: verify Lie Factor ≈ 1.0, zero baselines for bars, dimensionality rule, contrast, and visually inspect the rendered PNG/SVG whenever possible.

---

## Universal rules

Rules 1–14 cover static principles; 15–19 cover screens; 20–24 cover analytical content and integrity.

### 1. Remove top and right borders
No top or right axis lines, borders, or spines. Bottom and left axes are sufficient.

### 2. Direct labels, not legends
Label each series directly — at the right endpoint of a line, beside a bar, next to a cluster. Remove separate legend boxes. Single-series charts need no series label if the title carries it.

### 3. No gridlines by default
Default to zero gridlines. If precise lookup is needed on static charts, use faint horizontal-only hairlines at 0.08–0.12 opacity. Never add heavy or vertical gridlines (except a single meaningful event/threshold vertical hairline).

### 4. Range-frame axes
For scatter and line plots, span axis lines only across the observed data range `[min, max]`, not arbitrary rounded padding. Exception: bar/column value axes must start at zero.

### 5. No 3D effects or chartjunk
No 3D perspective, drop shadows, gradient fills, moiré cross-hatching, or decorative icons ("ducks"). 2D data gets flat 2D encoding.

### 6. No pie charts unless explicitly requested
Default to a sorted horizontal bar chart or table. If explicitly requested: max 4 slices, 2D only, start at 12 o'clock, direct percentage labels.

### 7. Aspect ratio ~1.5:1
Aim for horizontal graphics ~50% wider than tall (VDQI p. 190; e.g., 9×6 in, 750×500 px). Exception: sparklines, small-multiple grids, or data-dictated banking.

### 8. Gray first, layer by weight, highlight selectively
Default series color is medium gray (`#666`). Layer secondary context in lighter/hollow gray (`#999`, low opacity) so primary data dominates ("whisper, don't shout"; avoid 1+1=3 collisions). Use a single accent color (`#e41a1c` / `#b91c1c`) for the focal series or finding. Never exceed 4 distinct colors; match palette type (categorical, sequential, diverging) to the variable. Never rely on red-vs-green alone.

### 9. Paper-toned or clean white background
Screen/web light mode: `#fffff8`; dark mode: `#151515`. Print/manuscript figures: `#ffffff` or `#fffff8` to match the page. Never pure `#000000` dark backgrounds.

### 10. Serif fonts for data
Use serif typography for titles, labels, and annotations: `"ET Book", "Palatino Linotype", Palatino, "Book Antiqua", Georgia, serif`. Sans-serif is acceptable only for small axis tick labels (10–12 px) or when matching a journal's house style. Keep text horizontal.

### 11. No dual y-axes
Two y-axes imply false correlations. Use vertically stacked small multiples with a shared x-axis instead.

### 12. Annotate the notable (without collisions)
Call out peaks, troughs, inflection points, regimes, or outliers directly on the chart. Place text in clear whitespace with a short leader line, in a dedicated strip above the plot, or in the outside margin.

### 13. Show comparison context
Every display must answer *"Compared to what?"* Include a baseline, control, reference line, shaded band, or peer group.

### 14. Minimal tooltips
For interactive charts, plain text with value and label — no colored box, border, shadow, or arrow pointer.

### 15. Progressive disclosure over static density
For interactive screens, show the Tufte-clean overview first and layer details on hover/tap/focus. A contextual crosshair replaces permanent gridlines.

### 16. Accessible by default
Minimum 3:1 contrast for graphic elements, 4.5:1 for text. Never encode solely with color — pair with shape, stroke style, or direct label. Provide a text alternative (`aria-label`, caption, or companion table) and keyboard/tap alternatives for hover-only info.

### 17. Responsive, not just resized
On web/dashboards, adapt layout at narrow viewports (flip vertical bars horizontal, thin ticks, abbreviate labels) rather than shrinking text into illegibility.

### 18. Animate to explain, not decorate
Transitions for data state changes (200–500 ms ease-out) are fine; entrance bounces and decorative motion are chartjunk. Respect `prefers-reduced-motion`.

### 19. Dark mode as first-class citizen
Design light and dark palettes intentionally — never invert. Desaturate accents on `#151515` so bright colors don't vibrate.

### 20. Plain-language titles & labels; keep captions separate and editable
State the insight in a short, lay-friendly title (*"Tumor Microenvironment Keeps Scaling Past 3M Cells"*, not *"F1 vs. Corpus Size"*). **Never put code-like text inside a plot** — no filenames (`a3_candidates.tsv`), raw column names (`blacklist_frac`, `mean_q`), `snake_case` identifiers, or internal jargon; translate them into concise plain English. Keep in-plot subtitles brief or omit them. Put detailed methodology, sample definitions, caveats, and data provenance in a **separate editable caption element** (`<figcaption>`, Markdown paragraph, Typst/LaTeX `\caption{}`), not baked into the rendered PNG/SVG, so text can be edited without re-running plotting code.

### 21. Format numbers for humans
Abbreviate large magnitudes (`100K`, `50M`, `$1.2M`), use thousand separators, match decimal precision to significance, right-align numbers in tables, and state units once.

### 22. Don't chart what a sentence or table says better
1–2 numbers → prose with inline context. Small exact-lookup ranking (≤20 numbers) → clean table (optionally with inline sparklines).

### 23. Honest proportions and dimensionality (Lie Factor 0.95–1.05)
Visual effect size must match numerical effect size. Bars start at zero. Never encode a 1D quantity as 2D area by scaling radius linearly (scale area $\propto x$, i.e. $r \propto \sqrt{x}$). Deflate multi-year currency series to real terms and label the base year.

### 24. Stay multivariate and show mechanism
Do not over-reduce rich problems to 1D summaries when layering (position + area + shape/opacity + small multiples) can reveal interactions, strata, or causal mechanisms on a flat 2D plane.

---

## Library quick reference

Read **ONE** rule file from `rules/` per task when generating code:

| Library | Rule file | Essential config (always apply) |
|---|---|---|
| matplotlib / seaborn / ultraplot | `rules/matplotlib.md` | `spines['top'/'right'].set_visible(False)`, `set_bounds(min, max)`, `font.family: serif`, remove legends |
| Plotly | `rules/plotly.md` | `showgrid=False`, `showlegend=False`, `plot_bgcolor='#fffff8'`, `zeroline=False` |
| Recharts | `rules/recharts.md` | `<CartesianGrid stroke="none" />`, no `<Legend />`, `<Line dot={false} strokeWidth={1.5} />` |
| ECharts | `rules/echarts.md` | `splitLine: { show: false }`, `legend: { show: false }`, use `endLabel` |
| Chart.js | `rules/chartjs.md` | `grid: { display: false }`, `plugins.legend.display: false`, `chartjs-plugin-datalabels` |
| D3 / SVG / HTML | `rules/svg-html.md` | `.domain { display: none }`, inert SVG (no `<script>`/event handlers/SMIL), `stroke-opacity: 0.1` |

---

## Chart type guidance

| Type | Key settings |
|---|---|
| **Line / Time series** | 1.5–2 px stroke, no markers unless <7 pts, direct right-end labels, annotate events/regimes, range-frame axes |
| **Small multiples** | Identical scales across ALL panels, meaningful sort order (by effect/rank, never accidental A–Z), ticks only on outer edges, no panel boxes |
| **Scatter / Dot-dash** | Gray dots `#999` + accent highlight; optional marginal rug dashes along axes; proportional area ($r \propto \sqrt{n}$) if encoding size |
| **Quartile plot** | Erased-box distribution: full-range thin stem, offset IQR segment, median dot/tick; beats heavy boxplots |
| **Bar** | Horizontal for categories, sorted descending, zero baseline mandatory, direct value labels, `#7a7a7a` default fill |
| **Slopegraph** | Before/after comparisons, label both endpoints (name + value), gray default + accent key slopes |
| **Sparklines** | ~80×20 px word-sized, no axes/grids, min/max/end dots, embed inline in prose or table cells |
| **Data tables** | No zebra striping, whitespace + thin horizontal rules every 3–5 rows, right-align numbers |
| **Heatmap** | Sequential or diverging palette only, direct cell values when small, companion summary/table |

---

## Critique workflow (summary)

When asked to review or critique an existing graphic, read `rules/critique-and-analytical-design.md` and deliver:
1. **Weighted 9-criterion VDQI score** (Integrity 3×, Proportionality 2×, Data-ink 2×, Redundant ink 1×, Data density 1×, Integration 1×, Context 1×, Clarity 1×, Typography 0.5×) with concrete observations.
2. **Lie Factor & chartjunk species** (moiré, dreaded grid, duck, decoration).
3. **Analytical design check** (comparison, causality, multivariate, integration, provenance, layering, micro/macro).
4. **Prioritized fixes** tagged with remedies (`B1`–`B7`) and better genres (`C1`–`C10`), plus whether a multi-render comparison is warranted.

---

## Shipping checklist

- [ ] **Eraser test passed**: no redundant encodings, no top/right spines, no legend box, no heavy gridlines
- [ ] **Collision test passed**: no text overlapping text, data lines, markers, or axis ticks
- [ ] **Integrity verified**: Lie Factor 0.95–1.05, bars start at 0, area scales with $\sqrt{\text{value}}$, real currency if monetary
- [ ] **Range-frame axes** span `[min, max]` (except bar value axes at 0); aspect ratio ~1.5:1
- [ ] **Layering & color**: gray default, single accent highlight, ≤4 colors, colorblind-safe, non-color redundancy
- [ ] **Comparison & mechanism**: reference baseline/band/peer group present; notable features annotated
- [ ] **Plain language & editable caption**: title asserts the finding in lay-friendly prose; no filenames, `snake_case`, or raw column names in the plot; detailed methods/provenance live in a separate editable caption element (not rendered inside the image)
- [ ] **Screen-first** (when interactive/web): WCAG contrast (3:1 / 4.5:1), text alternative, responsive, dark-mode safe, inert SVG

---

## Additional resources

- `rules/critique-and-analytical-design.md` — full 9-criterion VDQI rubric, Lie Factor catalogue, remedies B1–B7, genres C1–C10, analytical design, layering/1+1=3, micro/macro, eraser & collision playbooks
- `rules/matplotlib.md`, `rules/plotly.md`, `rules/recharts.md`, `rules/echarts.md`, `rules/chartjs.md`, `rules/svg-html.md` — library recipes (read ONE per task)
- `rules/small-multiples-sparklines.md`, `rules/typography-and-color.md`, `rules/interactive-and-accessible.md`, `rules/anti-patterns.md`, `rules/maps.md` — cross-cutting references

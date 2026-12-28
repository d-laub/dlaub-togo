# Tufte Data Visualization Skills — Comparison

Comparing three community Tufte skills against the merged `skills/tufte-data-viz/` skill on two computational biology datasets:

1. **Dataset 1 (Real cancer genomics)**: 50 recurrent pan-cancer copy-number candidate regions (`aster` `a3_candidates.tsv`).
2. **Dataset 2 (Synthetic comp bio × AI)**: scRNA-seq foundation model zero-shot macro-F1 vs. pretraining scale (100K–50M cells) across 6 tissues vs. supervised scVI baselines.

Open [comparison.html](comparison.html) locally for the side-by-side layout, or inspect the renders below.

---

## Dataset 1 — TCGA CN Candidate QC

### New Merged Skill (`skills/tufte-data-viz`)
![Merged Dataset 1](d1_merged.png)

### `caylent/tufte-data-viz`
![Caylent Dataset 1](d1_installed.png)

### `aparente/tufte-viz`
![aparente Dataset 1](d1_aparente.png)

### `gnurio/tufte-vdqi-plugin` (Multi-render: C2 range-frame + C3 dot-dash)
| C2 Range-Frame | C3 Dot-Dash Marginal Rug |
|---|---|
| ![gnurio C2](d1_gnurio_c2.png) | ![gnurio C3](d1_gnurio_c3.png) |

---

## Dataset 2 — scRNA-seq Foundation Model Scaling

### New Merged Skill (`skills/tufte-data-viz`)
![Merged Dataset 2](d2_merged.png)

### `caylent/tufte-data-viz`
![Caylent Dataset 2](d2_installed.png)

### `aparente/tufte-viz`
![aparente Dataset 2](d2_aparente.png)

### `gnurio/tufte-vdqi-plugin` (Multi-render: C5 small multiples + Overplotted)
| C5 Small Multiples | Overplotted Direct-Label |
|---|---|
| ![gnurio SM](d2_gnurio_sm.png) | ![gnurio Overplot](d2_gnurio_overplot.png) |

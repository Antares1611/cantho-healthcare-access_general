# Statistical Analysis & Visualization Scripts (R)

This directory contains the reproducible R scripts used to validate the 3SFCA accessibility outputs and generate Figures 1–5 (Pillars 1–5) for the Can Tho healthcare accessibility study.

## 1. Prerequisites & Package Installation

Run the following command once in RStudio to install all required packages:

```r
install.packages(c(
  "readxl", "dplyr", "tidyr", "ggplot2", "scales",
  "patchwork", "ggalluvial", "ggrepel", "ragg"
))
```

## 2. Input Data

Place the master statistics workbook at:
- `data/raw/CanTho_3SFCA_Statistics_2.xlsx`

*(Note: Raw data files are excluded from Git via `.gitignore`; see `data/README.md` for dataset documentation and access details.)*

## 3. Script Directory

Run scripts from the **repository root** so relative paths (`data/raw/` and `figures/charts/`) resolve automatically:

| Script | Description | Output Figures |
| :--- | :--- | :--- |
| `01_pillar1_accessibility_shift.R` | Population-weighted kernel density ($\log_{10}$) & 8 representative urban/rural commune boxplots | `figures/charts/fig1_accessibility_shift.{pdf,png}` |
| `02_pillar2_tier_transition.R` | 5×5 population accessibility tier transition cascade (Alluvial diagram) | `figures/charts/fig2_tier_transition.{pdf,png}` |
| `03_pillar3_commune_scatter.R` | All-103-commune log-log modal sensitivity bubble diagnostic | `figures/charts/fig3_commune_scatter.{pdf,png}` |
| `04_pillar4_lorenz_gini.R` | Population-weighted Spatial Lorenz curves & Gini coefficient ($\Delta	ext{Gini} = +0.127$) | `figures/charts/fig4_lorenz_gini.{pdf,png}` |
| `05_pillar5_priority_communes.R` | Two-panel dumbbell plot ranking Top 15 priority communes for facility & transport planning | `figures/charts/fig5_priority_communes.{pdf,png}` |

## 4. Technical Notes
- **Encoding:** All scripts are UTF-8 encoded to preserve Vietnamese commune diacritics.
- **Exports:** Each script outputs both a publication-grade vector PDF (`cairo_pdf`) and a 600 DPI raster PNG (`ragg::agg_png`).
- **Validation:** Built-in console checks (`check_sync`, `mobility_summary`, `check_gini`) verify exact numerical agreement between R calculations and Excel summary tables.

# Healthcare Accessibility across Road-Canal Networks: A Raster-Based 3SFCA Approach in Can Tho, Vietnam

![Status](https://img.shields.io/badge/Status-In%20Progress-amber?style=flat-square)
![GIS](https://img.shields.io/badge/GIS-QGIS%20%7C%20GRASS%20r.cost-2E7D32?style=flat-square)
![Stats](https://img.shields.io/badge/Stats-R%20%7C%20ggplot2-276DC3?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-lightgrey?style=flat-square)

> **Companion Interactive Lab:** Explore the mathematical evolution behind this study (2SFCA → 3SFCA → Huff-3SFCA → MHV3SFCA) in the **[Floating Catchment Area (FCA) Methodology Lab](https://antares1611.github.io/cantho-healthcare-access_methodology/)** *(GitHub repo: [`cantho-healthcare-access_methodology`](https://github.com/Antares1611/cantho-healthcare-access_methodology))*.

<!-- Uncomment the line below once you upload your preview figure to figures/ -->
<!-- ![Healthcare Accessibility Shift in Can Tho](figures/fig1_accessibility_shift.png) -->

## Overview

In urban planning settings, spatial accessibility data needed to guide healthcare infrastructure development are often scarce and confined to major metropolitan cores, leaving facility planning reliant on static administrative boundaries rather than multi-modal travel behavior and local geography. 

This study addresses those gaps in **Can Tho City, Mekong Delta**, a region defined by a unique water-based urban morphology. Using a continuous raster friction surface and a **Three-Step Floating Catchment Area (3SFCA)** model, we evaluate emergency healthcare accessibility across **3.36 million residents** and **257 geocoded healthcare facilities**, comparing:
- **Scenario A (Theoretical Ambulance Transit):** 60-minute motorized catchment (roads only; narrow tracks `<3 m` and unbridged canals treated as barriers).
- **Scenario B (Realistic Self-Transport):** 30-minute multi-modal catchment (motorbike on narrow rural tracks and boat along navigable canals).

---

## Key Preliminary Findings

| Metric | Scenario A (60-min Ambulance) | Scenario B (30-min Self-Transport) | Shift / Disparity |
| :--- | :---: | :---: | :---: |
| **Population-Weighted Median Access ($A_i$)** | `4.21` | `1.67` | **-60.3%** ($p < 0.0001$) |
| **Low or No Access Population** | 1.58M (`47.1%`) | 2.06M (`61.4%`) | **+480k residents** (+14.3 pp) |
| **Severely Underserved ($A_i \le 0.5$)** | 107,600 (`3.2%`) | 298,100 (`8.9%`) | **Nearly tripled** (50.1% in 10 rural communes) |
| **Rural vs. Urban Low/No Access (Scenario B)** | — | `78.5%` rural vs. `39.5%` urban | $p < 0.0001$ |
| **Self-Transport Advantage** | — | 492,700 (`14.7%`) | **97.9%** already live in high-access urban cores |

* **82.8%** of residents experience better accessibility via ambulance than via 30-minute self-transport[cite: 7, 8].
* **99 of 103** communes/wards lose median accessibility under Scenario B, while 4 dense urban hubs gain net median access due to reduced regional competition within shorter catchments.
* Spatial inequality widens substantially under self-transport constraints, with the **Spatial Gini coefficient** increasing by **+0.127**.

---

## Visual Highlights

### Study Area & Multi-Modal Inputs (QGIS, WGS 84)
| Waterways & Canal Network | Road Hierarchy |
| :---: | :---: |
| ![Waterways](figures/maps/map01_waterways_wgs84.png) | ![Roads](figures/maps/map02_roads_wgs84.png) |

| Population Distribution (30 m) | Deltaic Elevation (DEM) |
| :---: | :---: |
| ![Population](figures/maps/map03_population_wgs84.png) | ![Elevation](figures/maps/map04_elevation_wgs84.png) |

### 5-Pillar Statistical Analysis (R)

![Figure 1: Accessibility Shift](figures/charts/fig1_accessibility_shift.png)
*Figure 1 (Pillar 1): Population-weighted accessibility distribution (log10) and representative urban vs. peripheral rural commune shifts.*

| Tier Transition Cascade (Pillar 2) | All-103-Commune Sensitivity (Pillar 3) |
| :---: | :---: |
| ![Figure 2: Tier Transition](figures/charts/fig2_tier_transition.png) | ![Figure 3: 103 Communes Scatter](figures/charts/fig3_commune_scatter.png) |

| Spatial Lorenz Curve & Gini (Pillar 4) | Priority Communes for Planning (Pillar 5) |
| :---: | :---: |
| ![Figure 4: Lorenz Curve and Gini](figures/charts/fig4_lorenz_gini.png) | ![Figure 5: Priority Communes](figures/charts/fig5_priority_communes.png) |

---

## Methodology & Tech Stack

| Component | Tools & Parameters |
| :--- | :--- |
| **Spatial Engine** | QGIS 3.x, GRASS GIS (`r.cost`, Knight's move 16-neighbor routing) |
| **Projection** | WGS 84 / UTM Zone 48N (`EPSG:32648`) and VN-2000 / TM-3 Zone 482 (`EPSG:5897`) |
| **Travel Decay** | Continuous Gaussian decay: $W_{ij} = \exp(-d_{ij}^2 / \beta)$ ($\beta = 781$ for 60 min; $\beta = 195.4$ for 30 min) |
| **Supply Weights ($S_j$)** | Three-tier clinical hierarchy: Tertiary (`200`), District (`50`), Commune Health Station (`5`) |
| **Statistics & Viz** | R (`readxl`, `ggplot2`, `cairo_pdf`, `ragg`) — population-weighted quantiles, Lorenz/Gini, alluvial transitions |

---

## Repository Structure

```text
cantho-healthcare-access-general/
├── README.md                     # Project overview, key findings, and roadmap
├── .gitignore                    # Excludes heavy rasters (.tif), GeoPackages (.gpkg), and drafts
├── LICENSE                       # MIT License
├── data/
│   └── README.md                 # Data dictionary, sources, and access notes
├── docs/
│   └── methodology_notes.md      # 3SFCA / MHV3SFCA math & parameter documentation
├── qgis/
│   ├── expressions/              # Field Calculator & Raster Calculator SQL expressions
│   └── models/                   # QGIS Graphical Modeler workflows (planned)
├── scripts/
│   └── 01_stats_distributions.R  # Weighted accessibility distributions & figure scripts
└── figures/                      # Exported vector PDFs / 600 DPI PNGs

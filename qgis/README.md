# QGIS Expressions & Geoprocessing Workflow

This directory documents the exact SQL expressions, Field Calculator formulas, and Raster Calculator operations used to construct the multi-modal friction surfaces and execute the raster-based 3SFCA / MHV3SFCA model in **QGIS 3.x** and **GRASS GIS (`r.cost`)**.

## Spatial Environment
- **Analysis CRS:** `EPSG:32648` (WGS 84 / UTM Zone 48N)
- **Raster Resolution:** `100 m × 100 m` (aligned to WorldPop 100 m grid)
- **Routing Algorithm:** `GRASS r.cost` with **Knight's move (16-neighbor)** enabled
- **Catchment Thresholds ($d_0$):** `60 min` (Scenario A, Ambulance; $\beta = 781.0$) vs. `30 min` (Scenario B, Self-Transport; $\beta = 195.4$)

## File Directory

| File | Workflow Phase | Purpose |
| :--- | :--- | :--- |
| `expressions/01_speed_and_cost_surface.sql` | Phase 1: Friction Surface | OSM multi-tag road speed classification (`Speed_A`, `Speed_B`) and Raster Calculator time-cost conversion (`6 / Speed`). |
| `expressions/02_3sfca_field_calculator.sql` | Phase 2–3: 3SFCA / MHV3SFCA | Supply weights (`S_j`), Gaussian distance decay (`W_ij`), Huff attraction (`Sj_Wij`), selection probability (`H_ij`), demand, provider ratio (`R_j`), and final access (`A_ij`). |
| `expressions/03_raster_calculator_outputs.sql` | Phase 4: Output Surfaces | Rescaling interpolated surfaces to per 10,000 residents and computing the differential medical desert raster (`MapA - MapB`). |

## Reproducibility Note
Heavy geospatial layers (`.tif`, `.gpkg`, `.qgz`) are excluded from version control via `.gitignore`. All QGIS Processing Toolbox steps (Rasterize, Merge, `r.cost`, Sample Raster Values, Join Attributes by Nearest, Statistics by Categories, and IDW Interpolation) are fully reproducible using these expressions and the data sources listed in `data/README.md`.

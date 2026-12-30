# Data Dictionary & Sources

Because raw geospatial rasters (`.tif`), GeoPackages (`.gpkg`), and restricted facility records exceed GitHub size limits or require institutional permission, raw datasets are excluded via `.gitignore`. This document lists the exact inputs required to reproduce the analysis.

## Input Datasets

| Dataset | Format & Resolution | Source | Role in Model | Access |
| :--- | :--- | :--- | :--- | :--- |
| **Gridded Population ($P_k$)** | GeoTIFF, 100 m (and 30 m visualization grid) | [WorldPop](https://www.worldpop.org/) | Demand points (`524,551` cells; `3.36M` total residents) | Open Access |
| **Healthcare Facilities ($S_j$)** | Point vector (257 geocoded facilities) | Can Tho Department of Health | Supply capacity weighted by 3-tier clinical hierarchy (`200 : 50 : 5`) | Restricted / Upon Request |
| **Road Network** | Vector lines | [OpenStreetMap (OSM)](https://www.openstreetmap.org/) | Primary/highway (`60` / `40 km/h`) and `<3 m` rural tracks (`0` / `20 km/h`) | Open Access (ODbL) |
| **Waterway Network** | Vector lines | [OpenStreetMap (OSM)](https://www.openstreetmap.org/) | Canals and rivers (`0` / `15 km/h` boat transit in Scenario B) | Open Access (ODbL) |
| **Settlement Zoning** | Raster / Polygon | [GHSL (Global Human Settlement Layer)](https://human-settlement.emergency.copernicus.eu/) + manual zoning | Urban, rural, and canal-side settlement classification | Open Access |
| **Administrative Boundaries** | Polygon vector (`103` communes/wards) | GADM / National Administrative Dataset | Study area masking, zonal statistics, and urban-rural stratification | Open Access |

## Scenario Speed Parameters

| Land Cover / Network | Scenario A (Ambulance, 60 min) | Scenario B (Self-Transport, 30 min) |
| :--- | :---: | :---: |
| Highway / Primary Road | `60 km/h` | `40 km/h` |
| Narrow Rural Track (`<3 m`) | `0 km/h` (Barrier) | `20 km/h` |
| Waterway / Canal Network | `0 km/h` (Barrier) | `15 km/h` |
| Off-road / Walking | `2.5 km/h` | `2.5 km/h` |

*Time cost conversion for `GRASS r.cost` (100 m pixel):*  
$$\text{Minutes per pixel} = \frac{6}{\text{Speed (km/h)}}$$

## Coordinate Reference Systems (CRS)
- **Analysis & Routing:** `EPSG:32648` (WGS 84 / UTM Zone 48N)
- **Cartography / Dual Export:** `EPSG:4326` (WGS 84 geographic grid) and `EPSG:5897` (VN-2000 / TM-3 Zone 482)

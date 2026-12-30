# Methodology Notes: Raster-Based 3SFCA & MHV3SFCA Framework

This document provides the mathematical formulation, parameter calibration, and design rationale behind the Can Tho healthcare accessibility study. For the executable QGIS Field Calculator, Raster Calculator, and SQL expressions, see [`qgis/expressions/`](../qgis/expressions/).

---

## 1. Why a 100 m Raster Friction Surface?

Traditional spatial accessibility studies rely on Euclidean (straight-line) distance or vector road networks. In Can Tho City's riverine Mekong Delta morphology, both approaches introduce major bias:
- **Euclidean distance** ignores unbridged canals, rivers, and road hierarchy.
- **Vector network routing** suffers from the "broken road" problem—informal rural tracks and narrow paths (`< 3 m`) are frequently disconnected in OpenStreetMap, causing network algorithms to fail or reroute unrealistically.

To resolve this, we model travel impedance on a continuous **100 m × 100 m raster friction surface** (`EPSG:32648`, aligned to the WorldPop grid). Vector roads and waterways are rasterized using:

$$\text{Minutes per pixel} = \frac{0.1\text{ km}}{\text{Speed (km/h)}} \times 60 = \frac{6}{\text{Speed (km/h)}}$$

Layers are stacked with strict priority (**Roads > Waterways > Off-road Walking Baseline of 2.5 km/h**) so bridges naturally override underlying rivers. Cumulative travel time ($d_{ij}$) from each facility is computed with **GRASS GIS `r.cost`** using **Knight's move (16-neighbor)** routing to eliminate octagonal distortion.

---

## 2. Core Mathematical Framework (3SFCA → MHV3SFCA)

Standard Two-Step Floating Catchment Area (2SFCA) models overestimate demand when a population cell falls within multiple overlapping hospital catchments—counting the same residents toward every reachable facility simultaneously. The **Three-Step Floating Catchment Area (3SFCA)** method (Wan et al., 2012) resolves this by introducing a selection weight that splits demand probabilistically across competing facilities.

Our workflow further incorporates **Modified Huff (MH)** capacity attraction and **Variable Catchment (V)** thresholds (Scenario A vs. Scenario B), documented below.

### Notation
| Symbol | Definition |
| :--- | :--- |
| $i$ | Population grid cell centroid (WorldPop 100 m) |
| $j$ | Target healthcare facility (257 geocoded facilities) |
| $m$ | Any competing candidate facility within catchment $d_0$ of cell $i$ |
| $d_{ij}$ | Least-cost travel time (minutes) from cell $i$ to facility $j$ |
| $d_0$ | Maximum catchment travel-time threshold (`60 min` or `30 min`) |
| $P_i$ | Gridded population count at cell $i$ (`VALUE` field) |
| $S_j$ | Supply capacity weight of facility $j$ |

### Step 1: Distance Decay ($W_{ij}$) & Huff Selection Probability ($H_{ij}$)
Travel willingness declines non-linearly with travel time via a continuous **Gaussian decay function**:

$$W_{ij} = \begin{cases} \exp\left(-\dfrac{d_{ij}^2}{\beta}\right), & \text{if } d_{ij} \le d_0 \\ 0, & \text{if } d_{ij} > d_0 \end{cases}$$

The decay parameter $\beta$ is calibrated so that $W(d_0) = 0.01$ at the catchment boundary ($\beta = -d_0^2 / \ln(0.01)$):
- **Scenario A (Ambulance, $d_0 = 60\text{ min}$):** $\beta = 781.0$
- **Scenario B (Self-Transport, $d_0 = 30\text{ min}$):** $\beta = 195.4$

To capture **patient bypassing** (where residents skip smaller local clinics in favor of higher-tier hospitals), selection probability incorporates facility capacity ($S_j$) via a Modified Huff weight:

$$H_{ij} = \frac{S_j \cdot W_{ij}}{\sum_{m \in \{d_{im} \le d_0\}} S_m \cdot W_{im}}$$

### Step 2: Provider Supply-to-Demand Ratio ($R_j$)
Effective incoming patient demand at facility $j$ is normalized by both distance decay and selection probability, preventing demand inflation across overlapping catchments:

$$\text{Demand}_j = \sum_{i \in \{d_{ij} \le d_0\}} P_i \cdot W_{ij} \cdot H_{ij}, \qquad R_j = \frac{S_j}{\text{Demand}_j}$$

### Step 3: Final Spatial Accessibility Index ($A_i$)
The accessibility score at each population cell $i$ sums the congestion-adjusted provider ratios of all reachable facilities, weighted by travel decay and selection probability:

$$A_i = \sum_{j \in \{d_{ij} \le d_0\}} R_j \cdot W_{ij} \cdot H_{ij}$$

For policy readability, continuous interpolated surfaces (IDW, $P = 2.0$, 100 m cell size) are rescaled by `× 10,000` (per 10,000 residents), and hidden medical deserts are identified via the differential raster $\Delta A = \text{Map}_A - \text{Map}_B$.

---

## 3. Supply Capacity Weighting ($S_j$)

Where verified hospital bed counts (`bed_count`) are available, the model uses actual capacity directly. Where bed counts are missing, a three-tier clinical hierarchy proxy is applied:

| Clinical Tier | Vietnamese Label | Proxy Weight ($S_j$) |
| :--- | :--- | :---: |
| Tertiary / Specialized Hospital | `Cap Chuyen Sau` | `200` |
| District / General Hospital | `Cap Co Ban` | `50` |
| Commune Health Station (CHS) | `Cap Ban Dau` | `5` |

---

## 4. Known Limitations & Planned Refinements

- **Supply Proxy Verification:** The `200 : 50 : 5` fallback ratio reflects relative tier capacity in the absence of complete bed-count records; sensitivity testing against verified facility staffing and bed counts is planned for the extended MHV3SFCA phase.
- **Border / Edge Effects:** Because travel catchments are clipped to Can Tho's administrative boundary, residents near provincial borders may have unmodeled access to neighboring facilities outside the study area. Adding a cross-border buffer zone is planned for future work.
- **Facility Specialization:** Single-specialty facilities (e.g., Obstetrics, Oncology) are currently pooled with general emergency facilities; specialty-specific filtering will be evaluated in subsequent iterations.

---

## Key References
- Luo, W., & Wang, F. (2003). Measures of spatial accessibility to healthcare in a GIS environment. *Environment and Planning B: Planning and Design*, 30(6), 865–884.
- Luo, W., & Qi, Y. (2009). An enhanced two-step floating catchment area (E2SFCA) method for measuring spatial accessibility to primary care physicians. *Health & Place*, 15(4), 1100–1107.
- Wan, N., Zou, B., & Sternberg, T. (2012). A three-step floating catchment area method for analyzing spatial access to health services. *International Journal of Geographical Information Science*, 26(6), 1073–1089.
- Delamater, P. L. (2013). Spatial accessibility in suboptimally configured healthcare systems: A modified two-step floating catchment area (M2SFCA) metric. *Health & Place*, 24, 30–43.

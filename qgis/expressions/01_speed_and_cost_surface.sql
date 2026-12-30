-- ==============================================================================
-- 01. MULTI-MODAL SPEED CLASSIFICATION & TIME-COST CONVERSION (QGIS)
-- ==============================================================================
-- Layer: Clipped OSM Road Network (EPSG:32648)
-- Note: Uses top-down LIKE wildcards to handle multi-tag OSM highway arrays
--       (e.g., ['tertiary', 'primary'], ['unclassified', 'residential', 'secondary']).

-- ------------------------------------------------------------------------------
-- A. Scenario A: Theoretical Ambulance Speed (km/h) -> Field: Speed_A
--    Major roads = 60 km/h; local roads = 40 km/h; <3m tracks = 0 km/h (barrier)
-- ------------------------------------------------------------------------------
CASE
  -- 1. Major roads (highest priority)
  WHEN "highway" LIKE '%trunk%'
    OR "highway" LIKE '%primary%'
    OR "highway" LIKE '%secondary%' THEN 60

  -- 2. Local roads
  WHEN "highway" LIKE '%tertiary%'
    OR "highway" LIKE '%unclassified%'
    OR "highway" LIKE '%residential%'
    OR "highway" LIKE '%living_street%'
    OR "highway" LIKE '%road%' THEN 40

  -- 3. Narrow rural tracks/paths (impassable barrier for ambulances)
  WHEN "highway" LIKE '%track%'
    OR "highway" LIKE '%path%' THEN 0

  -- 4. Fallback
  ELSE 20
END


-- ------------------------------------------------------------------------------
-- B. Scenario B: Realistic Self-Transport Speed (km/h) -> Field: Speed_B
--    Major roads = 40 km/h; local = 30 km/h; narrow rural tracks = 20 km/h
-- ------------------------------------------------------------------------------
CASE
  -- 1. Major roads (motorbike speed adjusted for mixed traffic)
  WHEN "highway" LIKE '%trunk%'
    OR "highway" LIKE '%primary%'
    OR "highway" LIKE '%secondary%' THEN 40

  -- 2. Local roads
  WHEN "highway" LIKE '%tertiary%'
    OR "highway" LIKE '%unclassified%'
    OR "highway" LIKE '%residential%'
    OR "highway" LIKE '%living_street%'
    OR "highway" LIKE '%road%' THEN 30

  -- 3. Narrow rural tracks/paths (navigable by motorbike)
  WHEN "highway" LIKE '%track%'
    OR "highway" LIKE '%path%' THEN 20

  -- 4. Fallback
  ELSE 10
END


-- ------------------------------------------------------------------------------
-- C. Raster Merge Hierarchy (Raster > Miscellaneous > Merge, NoData = -9999)
--    1. Top:    Roads_Speed_A.tif (or Roads_Speed_B.tif)
--    2. Middle: Water_Speed_A.tif (0 km/h) or Water_Speed_B.tif (15 km/h)
--    3. Bottom: Background_Walking_2_5kmh.tif (2.5 km/h off-road baseline)
-- ------------------------------------------------------------------------------

-- ------------------------------------------------------------------------------
-- D. Time-Cost Conversion (QGIS Raster Calculator)
--    For 100 m (0.1 km) pixels: Minutes per pixel = (0.1 / Speed) * 60 = 6 / Speed
--    Note: 0 km/h barriers divide by zero -> NoData (impassable wall in GRASS r.cost)
-- ------------------------------------------------------------------------------
-- Scenario A Cost Surface (Cost_Surface_A_Minutes.tif):
6 / "Merged_Speed_A@1"

-- Scenario B Cost Surface (Cost_Surface_B_Minutes.tif):
6 / "Merged_Speed_B@1"

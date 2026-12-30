-- ==============================================================================
-- 03. RASTER CALCULATOR: 10K RESCALING & MEDICAL DESERT EXTRACTION (QGIS)
-- ==============================================================================
-- Inputs: Clipped 100 m IDW-interpolated accessibility rasters (NoData = -9999)
--         - MapA_Accessibility_60min_Clipped.tif
--         - MapB_Accessibility_30min_Clipped.tif

-- ------------------------------------------------------------------------------
-- A. Rescale Accessibility Index to Per 10,000 Residents (Readable Policy Scale)
-- ------------------------------------------------------------------------------
-- Output: MapA_Accessibility_60min_Clipped_10K.tif
"MapA_Accessibility_60min_Clipped@1" * 10000

-- Output: MapB_Accessibility_30min_Clipped_10K.tif
"MapB_Accessibility_30min_Clipped@1" * 10000


-- ------------------------------------------------------------------------------
-- B. Differential Medical Desert Surface (Scenario A minus Scenario B)
--    High positive values = communities covered on paper (60-min ambulance)
--    that lose access under realistic 30-min motorbike/boat self-transport.
-- ------------------------------------------------------------------------------
-- Output: Diff_MapA_minus_MapB_10K.tif
"MapA_Accessibility_60min_Clipped_10K@1" - "MapB_Accessibility_30min_Clipped_10K@1"

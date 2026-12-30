-- ==============================================================================
-- 02. 3SFCA / MHV3SFCA FIELD CALCULATOR EXPRESSIONS (QGIS)
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- STEP 0: Facility Supply Capacity Weight (S_j) on Health Facilities Layer
--         Uses actual bed_count when available; falls back to 200:50:5 tier proxy
-- ------------------------------------------------------------------------------
CASE
  WHEN "bed_count" IS NOT NULL AND "bed_count" > 0 THEN "bed_count"
  WHEN "tier" = 'Cap Chuyen Sau' THEN 200
  WHEN "tier" = 'Cap Co Ban'     THEN 50
  WHEN "tier" = 'Cap Ban Dau'    THEN 5
  ELSE 5
END


-- ------------------------------------------------------------------------------
-- STEP 1A: Continuous Gaussian Distance Decay Weight (W_ij)
--          Calibrated so W(d_0) = 0.01: beta = -d_0^2 / ln(0.01)
-- ------------------------------------------------------------------------------
-- Scenario A (60-min Ambulance, beta = 781.0) -> Field: W_ij_A
CASE
  WHEN "d_ij_A1" IS NOT NULL AND "d_ij_A1" <= 60
  THEN exp( - ("d_ij_A1" ^ 2) / 781.0 )
  ELSE 0
END

-- Scenario B (30-min Self-Transport, beta = 195.4) -> Field: W_ij_B
CASE
  WHEN "d_ij_B1" IS NOT NULL AND "d_ij_B1" <= 30
  THEN exp( - ("d_ij_B1" ^ 2) / 195.4 )
  ELSE 0
END


-- ------------------------------------------------------------------------------
-- STEP 1B: Distance-Adjusted Facility Attraction (S_j * W_ij) with d_0 Filter
--          Applied on k-nearest joined population-facility pairs (k = 50)
-- ------------------------------------------------------------------------------
-- Scenario A (60-min threshold, beta = 781.0) -> Field: Sj_Wij_A
CASE
  WHEN "d_ij_A1" IS NOT NULL AND ("d_ij_A1" + ("distance" / 1000.0)) <= 60
  THEN "hosp_A_S_j" * exp( - (("d_ij_A1" + ("distance" / 1000.0)) ^ 2) / 781.0 )
  ELSE 0
END

-- Scenario B (30-min threshold, beta = 195.4) -> Field: Sj_Wij_B
CASE
  WHEN "d_ij_B1" IS NOT NULL AND ("d_ij_B1" + ("distance" / 1000.0)) <= 30
  THEN "hosp_B_S_j" * exp( - (("d_ij_B1" + ("distance" / 1000.0)) ^ 2) / 195.4 )
  ELSE 0
END


-- ------------------------------------------------------------------------------
-- STEP 1C: Modified Huff Selection Probability (H_ij)
--          After summing Sj_Wij per population point (feature_x, feature_y) -> tot_sum
-- ------------------------------------------------------------------------------
-- Scenario A -> Field: H_ij_A (replace with Sj_Wij_B / tot_B_sum for Scenario B)
CASE
  WHEN "tot_sum" > 0 THEN "Sj_Wij_A" / "tot_sum"
  ELSE 0
END


-- ------------------------------------------------------------------------------
-- STEP 2A: Effective Route-Level Patient Demand (P_k * W_kj * H_kj)
--          VALUE = WorldPop 100 m population count
-- ------------------------------------------------------------------------------
-- Scenario A -> Field: Demand_A
CASE
  WHEN "H_ij_A" > 0
  THEN "VALUE" * ("Sj_Wij_A" / "hosp_A_S_j") * "H_ij_A"
  ELSE 0
END


-- ------------------------------------------------------------------------------
-- STEP 2B: Provider Supply-to-Demand Ratio (R_j = S_j / Sum(Demand))
--          After aggregating Demand by hosp_A_fid and joining sum -> tot_A_sum
-- ------------------------------------------------------------------------------
-- Scenario A -> Field: R_j_A (on 257-facility layer)
CASE
  WHEN "tot_A_sum" > 0 THEN "S_j" / "tot_A_sum"
  ELSE 0
END


-- ------------------------------------------------------------------------------
-- STEP 3: Route-Level Accessibility Contribution (A_ij = R_j * W_ij * H_ij)
--         Sum A_ij per population point (Statistics by categories) to obtain final A_i
-- ------------------------------------------------------------------------------
-- Scenario A -> Field: A_ij_A
CASE
  WHEN "H_ij_A" > 0
  THEN "R_j_A" * ("Sj_Wij_A" / "hosp_A_S_j") * "H_ij_A"
  ELSE 0
END

# ==============================================================================
# PILLAR 2: POPULATION ACCESSIBILITY TIER TRANSITION (ALLUVIAL DIAGRAM)
# Input:  data/raw/CanTho_3SFCA_Statistics_2.xlsx (Sheet: Pillar2_Transition_Matrix)
# Output: figures/charts/fig2_tier_transition.pdf (vector) & .png (600 DPI)
# ==============================================================================

library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(ggalluvial)
library(scales)
library(ragg)

excel_file <- "data/raw/CanTho_3SFCA_Statistics_2.xlsx"
dir.create("figures/charts", recursive = TRUE, showWarnings = FALSE)

# Accessibility tier order (top to bottom: High -> No Access)
tier_levels <- c(
  "5. High Access",
  "4. Moderate Access",
  "3. Low Access",
  "2. Very Low Access",
  "1. No Access"
)

tier_rank <- setNames(5:1, tier_levels)

pal_tiers <- c(
  "5. High Access"     = "#1B4F72",
  "4. Moderate Access" = "#2E86C1",
  "3. Low Access"      = "#EAB308",
  "2. Very Low Access" = "#D55E00",
  "1. No Access"       = "#B91C1C"
)

# Load 5x5 population transition matrix (A6:F11)
mat_raw <- read_excel(
  path  = excel_file,
  sheet = "Pillar2_Transition_Matrix",
  range = "A6:F11"
)

df_flow <- mat_raw %>%
  rename(Tier_A = `Row Labels`) %>%
  pivot_longer(cols = -Tier_A, names_to = "Tier_B", values_to = "Pop") %>%
  mutate(Pop = replace_na(Pop, 0)) %>%
  filter(Pop > 0) %>%
  mutate(
    Pop_M = Pop / 1e6,
    Tier_A = factor(Tier_A, levels = tier_levels),
    Tier_B = factor(Tier_B, levels = tier_levels),
    Transition = case_when(
      tier_rank[as.character(Tier_B)] < tier_rank[as.character(Tier_A)] ~ "Downgraded",
      tier_rank[as.character(Tier_B)] > tier_rank[as.character(Tier_A)] ~ "Upgraded",
      TRUE ~ "Unchanged"
    )
  )

tot_pop <- sum(df_flow$Pop)

# Print mobility summary to console for verification
mobility_summary <- df_flow %>%
  group_by(Transition) %>%
  summarise(Population = sum(Pop), Pct = sum(Pop) / tot_pop * 100, .groups = "drop")
print(mobility_summary)

# Compute side label coordinates for Scenario A (left) and Scenario B (right)
make_side_labels <- function(data, col_tier, x_pos, hjust_val) {
  data %>%
    group_by(Tier = .data[[col_tier]]) %>%
    summarise(Pop = sum(Pop), .groups = "drop") %>%
    mutate(Tier = factor(Tier, levels = rev(tier_levels))) %>%
    arrange(Tier) %>%
    mutate(
      Pop_M    = Pop / 1e6,
      ymax     = cumsum(Pop_M),
      ymin     = ymax - Pop_M,
      ymid     = (ymin + ymax) / 2,
      pct      = Pop / tot_pop * 100,
      ymid_adj = if_else(Tier == "1. No Access", -0.055, ymid),
      val_str  = if_else(Pop >= 1e6, sprintf("%.2fM", Pop / 1e6), sprintf("%.1fk", Pop / 1e3)),
      Label    = sprintf("%s
%s (%.1f%%)", Tier, val_str, pct),
      x        = x_pos,
      hjust    = hjust_val
    )
}

lbl_left  <- make_side_labels(df_flow, "Tier_A", x_pos = 0.85, hjust_val = 1)
lbl_right <- make_side_labels(df_flow, "Tier_B", x_pos = 2.15, hjust_val = 0)

# Highlight top 3 downward transition ribbons (>100k residents)
major_flows <- tibble(
  x     = c(1.50, 1.50, 1.50),
  y     = c(2.43, 1.72, 0.28),
  Label = c(
    sprintf("High → Moderate
%.1fk (%.1f%%)",
            df_flow %>% filter(Tier_A == "5. High Access", Tier_B == "4. Moderate Access") %>% pull(Pop) / 1e3,
            df_flow %>% filter(Tier_A == "5. High Access", Tier_B == "4. Moderate Access") %>% pull(Pop) / tot_pop * 100),
    sprintf("Moderate → Low
%.1fk (%.1f%%)",
            df_flow %>% filter(Tier_A == "4. Moderate Access", Tier_B == "3. Low Access") %>% pull(Pop) / 1e3,
            df_flow %>% filter(Tier_A == "4. Moderate Access", Tier_B == "3. Low Access") %>% pull(Pop) / tot_pop * 100),
    sprintf("Low → Very Low
%.1fk (%.1f%%)",
            df_flow %>% filter(Tier_A == "3. Low Access", Tier_B == "2. Very Low Access") %>% pull(Pop) / 1e3,
            df_flow %>% filter(Tier_A == "3. Low Access", Tier_B == "2. Very Low Access") %>% pull(Pop) / tot_pop * 100)
  )
)

# Build Alluvial diagram
fig2 <- ggplot(df_flow, aes(axis1 = Tier_A, axis2 = Tier_B, y = Pop_M)) +
  geom_alluvium(
    aes(fill = Tier_A, alpha = Transition),
    width = 0.22, knot.pos = 0.42, reverse = FALSE, colour = NA
  ) +
  geom_stratum(
    aes(fill = after_stat(stratum)),
    width = 0.22, reverse = FALSE, colour = "#1F2937", linewidth = 0.45
  ) +
  geom_text(
    data = lbl_left,
    aes(x = x, y = ymid_adj, label = Label, hjust = hjust),
    inherit.aes = FALSE, size = 2.85, fontface = "bold", color = "#111827", lineheight = 1.05
  ) +
  geom_text(
    data = lbl_right,
    aes(x = x, y = ymid_adj, label = Label, hjust = hjust),
    inherit.aes = FALSE, size = 2.85, fontface = "bold", color = "#111827", lineheight = 1.05
  ) +
  geom_label(
    data = major_flows,
    aes(x = x, y = y, label = Label),
    inherit.aes = FALSE, size = 2.75, fontface = "bold", color = "#7F1D1D",
    fill = alpha("white", 0.92), linewidth = 0.3, lineheight = 1.05
  ) +
  scale_fill_manual(values = pal_tiers, guide = "none") +
  scale_alpha_manual(
    values = c("Downgraded" = 0.72, "Upgraded" = 0.75, "Unchanged" = 0.20),
    name   = "Transition Status:"
  ) +
  scale_x_discrete(
    limits = c("Scenario A
Ambulance (≤ 60 min)", "Scenario B
Self-Transport (≤ 30 min)"),
    expand = c(0.36, 0.36)
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.06, 0.05))) +
  labs(
    title    = "Population Transitions Across Spatial Healthcare Accessibility Tiers",
    subtitle = "Darker ribbons highlight residents downgraded by at least one access tier (962,649 residents; 28.6%)",
    x        = NULL,
    y        = NULL,
    caption  = "Note: 1. No Access (1,779 residents; 0.05%) comprises 366 permanently isolated grid cells with null accessibility scores in both scenarios."
  ) +
  theme_void(base_size = 9.5) +
  theme(
    plot.title       = element_text(face = "bold", size = 11.5, hjust = 0.5, color = "#111827", margin = margin(b = 3)),
    plot.subtitle    = element_text(size = 8.8, hjust = 0.5, color = "#374151", margin = margin(b = 10)),
    plot.caption     = element_text(size = 7.8, hjust = 0.5, color = "#4B5563", margin = margin(t = 8)),
    axis.text.x      = element_text(face = "bold", size = 9.8, color = "#111827", margin = margin(t = 6)),
    legend.position  = "bottom",
    legend.title     = element_text(face = "bold", size = 8.6),
    legend.text      = element_text(size = 8.5),
    plot.margin      = margin(10, 10, 8, 10),
    plot.background  = element_rect(fill = "white", color = NA)
  )

ggsave("figures/charts/fig2_tier_transition.pdf", fig2, device = cairo_pdf, width = 180, height = 108, units = "mm")
ggsave("figures/charts/fig2_tier_transition.png", fig2, device = ragg::agg_png, width = 180, height = 108, units = "mm", dpi = 600, bg = "white")
message("Completed Pillar 2!")

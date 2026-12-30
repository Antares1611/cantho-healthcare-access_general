# ==============================================================================
# PILLAR 5: PRIORITY RURAL COMMUNES FOR HEALTHCARE & TRANSPORT PLANNING
# Input:  data/raw/CanTho_3SFCA_Statistics_2.xlsx (Sheet: CanTho_3SFCA_Statistics)
# Output: figures/charts/fig5_priority_communes.pdf (vector) & .png (600 DPI)
# ==============================================================================

library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(patchwork)
library(ragg)

excel_file <- "data/raw/CanTho_3SFCA_Statistics_2.xlsx"
dir.create("figures/charts", recursive = TRUE, showWarnings = FALSE)

# Define underserved tier groups
low_tiers  <- c("1. No Access", "2. Very Low Access", "3. Low Access")
vlow_tiers <- c("1. No Access", "2. Very Low Access")

scen_levels <- c(
  "Scenario A: Ambulance (≤ 60 min)",
  "Scenario B: Self-Transport (≤ 30 min)"
)

pal_scen <- c(
  "Scenario A: Ambulance (≤ 60 min)"      = "#0072B2",
  "Scenario B: Self-Transport (≤ 30 min)" = "#D55E00"
)

# Aggregate underserved population by administrative unit (103 units)
raw_df <- read_excel(excel_file, sheet = "CanTho_3SFCA_Statistics")

comm_summary <- raw_df %>%
  group_by(ten_xa) %>%
  summarise(
    Pop_Total = sum(VALUE, na.rm = TRUE),
    Low_A     = sum(VALUE[Tier_Scenario_A %in% low_tiers],  na.rm = TRUE),
    Low_B     = sum(VALUE[Tier_Scenario_B %in% low_tiers],  na.rm = TRUE),
    VLow_A    = sum(VALUE[Tier_Scenario_A %in% vlow_tiers], na.rm = TRUE),
    VLow_B    = sum(VALUE[Tier_Scenario_B %in% vlow_tiers], na.rm = TRUE),
    .groups   = "drop"
  ) %>%
  mutate(
    Pct_VLow_B = VLow_B / Pop_Total * 100,
    Added_Low  = Low_B - Low_A,
    Pct_Low_B  = Low_B / Pop_Total * 100
  )

tot_vlow_B    <- sum(comm_summary$VLow_B)
tot_added_low <- sum(comm_summary$Added_Low)

# Panel A: Top 15 communes by severely underserved population (Ai <= 0.5, Scenario B)
top15_a <- comm_summary %>%
  arrange(desc(VLow_B)) %>%
  slice_head(n = 15) %>%
  mutate(
    Commune   = factor(ten_xa, levels = rev(ten_xa)),
    A_k       = VLow_A / 1e3,
    B_k       = VLow_B / 1e3,
    Label     = sprintf("%.1fk (%.0f%%)", B_k, Pct_VLow_B),
    Highlight = Pct_VLow_B >= 60
  )

# Panel B: Top 15 communes by scenario-induced access loss (B - A, Ai <= 3.5)
top15_b <- comm_summary %>%
  arrange(desc(Added_Low)) %>%
  slice_head(n = 15) %>%
  mutate(
    Commune   = factor(ten_xa, levels = rev(ten_xa)),
    A_k       = Low_A / 1e3,
    B_k       = Low_B / 1e3,
    Add_k     = Added_Low / 1e3,
    Label     = sprintf("+%.1fk (%.0f%%)", Add_k, Pct_Low_B),
    Highlight = Add_k >= 15
  )

# Console verification summary
share_a <- sum(top15_a$VLow_B) / tot_vlow_B * 100
share_b <- sum(top15_b$Added_Low) / tot_added_low * 100
cat(sprintf("Panel A: Top 15 = %.1fk / %.1fk (%.1f%%)
", sum(top15_a$VLow_B)/1e3, tot_vlow_B/1e3, share_a))
cat(sprintf("Panel B: Top 15 = +%.1fk / +%.1fk (%.1f%%)
", sum(top15_b$Added_Low)/1e3, tot_added_low/1e3, share_b))
cat("Overlap between both Top 15 rankings:", paste(intersect(top15_a$ten_xa, top15_b$ten_xa), collapse = ", "), "
")

# Reshape to long format for unified Scenario A/B legend
pts_a <- top15_a %>%
  select(Commune, A_k, B_k) %>%
  pivot_longer(cols = c(A_k, B_k), names_to = "Code", values_to = "Val_k") %>%
  mutate(Scenario = factor(if_else(Code == "A_k", scen_levels[1], scen_levels[2]), levels = scen_levels))

pts_b <- top15_b %>%
  select(Commune, A_k, B_k) %>%
  pivot_longer(cols = c(A_k, B_k), names_to = "Code", values_to = "Val_k") %>%
  mutate(Scenario = factor(if_else(Code == "A_k", scen_levels[1], scen_levels[2]), levels = scen_levels))

# Shared dumbbell theme
theme_dumbbell <- theme_classic(base_size = 9.0) +
  theme(
    plot.title         = element_text(face = "bold", size = 9.8, color = "#111827", hjust = 0, margin = margin(b = 2)),
    plot.subtitle      = element_text(face = "bold", size = 7.8, hjust = 0, margin = margin(b = 6)),
    axis.title.x       = element_text(face = "bold", size = 8.6, color = "#111827", margin = margin(t = 5)),
    axis.text.y        = element_text(face = "bold", size = 8.2, color = "#111827"),
    axis.text.x        = element_text(size = 8.0, color = "#1F2937"),
    axis.line          = element_line(color = "#1F2937", linewidth = 0.45),
    axis.ticks         = element_line(color = "#1F2937", linewidth = 0.4),
    panel.grid.major.x = element_line(color = "#E5E7EB", linewidth = 0.35, linetype = "dotted"),
    panel.grid.major.y = element_blank(),
    legend.position    = "top",
    legend.title       = element_blank(),
    legend.text        = element_text(size = 8.6, face = "bold", color = "#1F2937"),
    plot.margin        = margin(6, 10, 6, 4)
  )

# Panel A: Severe Accessibility Deficit (Ai <= 0.5)
p_a <- ggplot() +
  geom_segment(
    data = top15_a,
    aes(x = A_k, xend = B_k, y = Commune, yend = Commune),
    color = "#9CA3AF", linewidth = 1.25
  ) +
  geom_point(
    data = pts_a,
    aes(x = Val_k, y = Commune, fill = Scenario),
    shape = 21, size = 2.9, color = "white", stroke = 0.55
  ) +
  geom_text(
    data = top15_a,
    aes(x = B_k + 0.85, y = Commune, label = Label, color = Highlight),
    hjust = 0, size = 2.6, fontface = "bold", show.legend = FALSE
  ) +
  scale_fill_manual(values = pal_scen) +
  scale_color_manual(values = c("TRUE" = "#9A3412", "FALSE" = "#374151")) +
  scale_x_continuous(limits = c(0, 36.5), breaks = seq(0, 30, 5), expand = c(0.01, 0)) +
  labs(
    title    = "Severe Accessibility Deficit (Top 15 Communes)",
    subtitle = sprintf("Top 15 communes hold %.1f%% (%.1fk / %.1fk) of residents with Ai ≤ 0.5",
                       share_a, sum(top15_a$VLow_B)/1e3, tot_vlow_B/1e3),
    x        = expression(bold("Very Low or No Access Population (Thousands; " * A[i] <= 0.5 * ")")),
    y        = NULL
  ) +
  theme_dumbbell +
  theme(plot.subtitle = element_text(color = "#9A3412"))

# Panel B: Scenario-Induced Access Loss (Ai <= 3.5)
p_b <- ggplot() +
  geom_segment(
    data = top15_b,
    aes(x = A_k, xend = B_k, y = Commune, yend = Commune),
    color = "#9CA3AF", linewidth = 1.25
  ) +
  geom_point(
    data = pts_b,
    aes(x = Val_k, y = Commune, fill = Scenario),
    shape = 21, size = 2.9, color = "white", stroke = 0.55,
    show.legend = FALSE
  ) +
  geom_text(
    data = top15_b,
    aes(x = B_k + 1.15, y = Commune, label = Label, color = Highlight),
    hjust = 0, size = 2.6, fontface = "bold", show.legend = FALSE
  ) +
  scale_fill_manual(values = pal_scen) +
  scale_color_manual(values = c("TRUE" = "#9A3412", "FALSE" = "#374151")) +
  scale_x_continuous(limits = c(0, 62), breaks = seq(0, 50, 10), expand = c(0.01, 0)) +
  labs(
    title    = "Scenario-Induced Access Loss (Top 15 Communes)",
    subtitle = sprintf("Top 15 communes account for %.1f%% (+%.1fk / +%.1fk) of newly underserved residents",
                       share_b, sum(top15_b$Added_Low)/1e3, tot_added_low/1e3),
    x        = expression(bold("Low-to-No Access Population (Thousands; " * A[i] <= 3.5 * ")")),
    y        = NULL
  ) +
  theme_dumbbell +
  theme(plot.subtitle = element_text(color = "#005380"))

# Combine panels and export vector PDF + 600 DPI PNG
fig5 <- (p_a + p_b) +
  plot_layout(widths = c(1, 1), guides = "collect") +
  plot_annotation(tag_levels = "a") &
  theme(
    legend.position = "top",
    plot.tag        = element_text(face = "bold", size = 11.5)
  )

ggsave("figures/charts/fig5_priority_communes.pdf", fig5, device = cairo_pdf, width = 180, height = 105, units = "mm")
ggsave("figures/charts/fig5_priority_communes.png", fig5, device = ragg::agg_png, width = 180, height = 105, units = "mm", dpi = 600, bg = "white")
message("Completed Pillar 5!")

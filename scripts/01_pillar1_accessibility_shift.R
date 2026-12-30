# ==============================================================================
# PILLAR 1: SYSTEM-WIDE ACCESSIBILITY DISTRIBUTION & REPRESENTATIVE COMMUNES
# Input:  data/raw/CanTho_3SFCA_Statistics_2.xlsx
# Output: figures/charts/fig1_accessibility_shift.pdf (vector) & .png (600 DPI)
# ==============================================================================

library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(scales)
library(patchwork)
library(ragg)

excel_file <- "data/raw/CanTho_3SFCA_Statistics_2.xlsx"
dir.create("figures/charts", recursive = TRUE, showWarnings = FALSE)

# Population-weighted quantile step function (aligned with Excel Part C)
weighted_quantile_step <- function(x, w, probs = c(0.05, 0.25, 0.50, 0.75, 0.95)) {
  valid <- !is.na(x) & !is.na(w) & w > 0
  x <- x[valid]; w <- w[valid]
  ord <- order(x)
  x <- x[ord]; w <- w[ord]
  cum_w <- cumsum(w) / sum(w)
  vapply(probs, function(p) {
    idx <- which(cum_w >= p)
    if (length(idx) == 0) x[length(x)] else x[idx[1]]
  }, numeric(1))
}

# Load raw grid-cell data and Excel Part C summary benchmarks (E20:G27)
raw_df      <- read_excel(excel_file, sheet = "CanTho_3SFCA_Statistics")
excel_partC <- read_excel(excel_file, sheet = "Descriptive Statistics", range = "E20:G27")

scen_levels <- c(
  "Scenario A: Ambulance (≤ 60 min)",
  "Scenario B: Self-Transport (≤ 30 min)"
)

pal_scen <- c(
  "Scenario A: Ambulance (≤ 60 min)"      = "#0072B2",
  "Scenario B: Self-Transport (≤ 30 min)" = "#D55E00"
)

# Extract city-wide Median and 90th percentile benchmarks
med_A <- excel_partC %>% filter(grepl("Median", Statistic)) %>% pull(`Scenario A (A_1)`)
med_B <- excel_partC %>% filter(grepl("Median", Statistic)) %>% pull(`Scenario B (B_1)`)
p90_A <- excel_partC %>% filter(grepl("90th", Statistic))   %>% pull(`Scenario A (A_1)`)
p90_B <- excel_partC %>% filter(grepl("90th", Statistic))   %>% pull(`Scenario B (B_1)`)

med_chg_pct <- (med_B - med_A) / med_A * 100
p90_chg_pct <- (p90_B - p90_A) / p90_A * 100

stats_city <- tibble(
  Scenario = factor(scen_levels, levels = scen_levels),
  Median   = c(med_A, med_B),
  P90      = c(p90_A, p90_B)
)

# Verify exact synchronization between R and Excel Part C (Diff should be 0)
check_sync <- tibble(
  Metric    = c("Median A", "Median B", "P90 A", "P90 B"),
  Excel_Val = c(med_A, med_B, p90_A, p90_B),
  R_Val     = c(
    weighted_quantile_step(replace_na(raw_df$A_1, 0), raw_df$VALUE, 0.50),
    weighted_quantile_step(replace_na(raw_df$B_1, 0), raw_df$VALUE, 0.50),
    weighted_quantile_step(replace_na(raw_df$A_1, 0), raw_df$VALUE, 0.90),
    weighted_quantile_step(replace_na(raw_df$B_1, 0), raw_df$VALUE, 0.90)
  )
) %>% mutate(Diff = abs(Excel_Val - R_Val))
print(check_sync)

# Prepare Panel A data (population-weighted kernel density)
df_density <- raw_df %>%
  select(VALUE, A_1, B_1) %>%
  pivot_longer(cols = c(A_1, B_1), names_to = "Scenario_Code", values_to = "Score") %>%
  filter(!is.na(Score), Score > 0, VALUE > 0) %>%
  mutate(
    Scenario = factor(
      if_else(Scenario_Code == "A_1", scen_levels[1], scen_levels[2]),
      levels = scen_levels
    )
  ) %>%
  group_by(Scenario) %>%
  mutate(w_norm = VALUE / sum(VALUE)) %>%
  ungroup()

# Prepare Panel B data (8 representative urban core & peripheral rural units)
selected_units <- c(
  "Ninh Kiều", "Sóc Trăng", "Tân An", "Phú Lợi",
  "Vĩnh Châu", "Thuận Hưng", "Lịch Hội Thượng", "Thốt Nốt"
)
unit_labels <- c(
  "Ninh Kiều", "Sóc Trăng", "Tân An", "Phú Lợi",
  "Vĩnh Châu", "Thuận Hưng", "Lịch Hội
Thượng", "Thốt Nốt"
)

df_box <- raw_df %>%
  filter(ten_xa %in% selected_units) %>%
  select(ten_xa, VALUE, A_1, B_1) %>%
  pivot_longer(cols = c(A_1, B_1), names_to = "Scenario_Code", values_to = "Score") %>%
  filter(!is.na(Score), Score > 0, VALUE > 0) %>%
  mutate(
    Scenario = factor(
      if_else(Scenario_Code == "A_1", scen_levels[1], scen_levels[2]),
      levels = scen_levels
    ),
    Unit = factor(ten_xa, levels = selected_units, labels = unit_labels)
  ) %>%
  group_by(Unit, Scenario) %>%
  summarise(
    p05 = weighted_quantile_step(Score, VALUE, 0.05),
    q25 = weighted_quantile_step(Score, VALUE, 0.25),
    q50 = weighted_quantile_step(Score, VALUE, 0.50),
    q75 = weighted_quantile_step(Score, VALUE, 0.75),
    p95 = weighted_quantile_step(Score, VALUE, 0.95),
    .groups = "drop"
  )
print(df_box, n = 16)

# Shared publication theme
theme_pub <- theme_classic(base_size = 9.5) +
  theme(
    plot.title       = element_text(face = "bold", size = 10.2, hjust = 0, margin = margin(b = 6)),
    axis.title       = element_text(face = "bold", size = 9.2, color = "#111827"),
    axis.text        = element_text(size = 8.4, color = "#1F2937"),
    axis.line        = element_line(color = "#1F2937", linewidth = 0.5),
    axis.ticks       = element_line(color = "#1F2937", linewidth = 0.45),
    panel.grid.major = element_line(color = "#E5E7EB", linewidth = 0.35),
    legend.position  = "top",
    legend.title     = element_blank(),
    legend.text      = element_text(size = 9, face = "bold", color = "#1F2937"),
    legend.key.size  = unit(0.45, "cm"),
    plot.margin      = margin(6, 8, 6, 6)
  )

# Panel A: Population-weighted density plot
p_density <- ggplot(df_density, aes(x = Score, weight = w_norm, fill = Scenario, color = Scenario)) +
  geom_density(alpha = 0.28, linewidth = 0.85, adjust = 1.15) +
  geom_vline(data = stats_city, aes(xintercept = Median, color = Scenario),
             linetype = "dashed", linewidth = 0.7, show.legend = FALSE) +
  geom_vline(data = stats_city, aes(xintercept = P90, color = Scenario),
             linetype = "dotted", linewidth = 0.65, show.legend = FALSE) +
  annotate("text", x = 1.38, y = 1.07,
           label = sprintf("Median B = %.2f
(%.1f%%)", med_B, med_chg_pct),
           hjust = 1, vjust = 1, size = 2.8, fontface = "bold", color = "#D55E00") +
  annotate("text", x = 4.95, y = 0.90,
           label = sprintf("Median A = %.2f", med_A),
           hjust = 0, vjust = 1, size = 2.8, fontface = "bold", color = "#0072B2") +
  annotate("text", x = 25, y = 1.14,
           label = sprintf("P90: %.1f → %.1f
(%+.1f%%)", p90_A, p90_B, p90_chg_pct),
           hjust = 1, vjust = 1, size = 2.7, fontface = "bold", color = "#374151") +
  scale_x_log10(breaks = c(0.1, 1, 10, 100), labels = c("0.1", "1", "10", "100")) +
  annotation_logticks(sides = "b", colour = "#4B5563") +
  coord_cartesian(xlim = c(0.04, 150), ylim = c(0, 1.18), expand = FALSE) +
  scale_fill_manual(values = pal_scen) +
  scale_color_manual(values = pal_scen) +
  labs(
    title = "Population-Weighted Accessibility Distribution",
    x     = expression(bold("Spatial Accessibility Index (" * A[i] * ", " * log[10] * " scale)")),
    y     = "Population-Weighted Density"
  ) +
  theme_pub +
  theme(panel.grid.major.y = element_blank())

# Panel B: Representative urban and peripheral rural communes
p_boxplot <- ggplot(df_box, aes(x = Unit, fill = Scenario)) +
  geom_hline(yintercept = 1.0, linetype = "dashed", color = "#6B7280", linewidth = 0.5) +
  geom_vline(xintercept = 4.5, linetype = "dotdash", color = "#4B5563", linewidth = 0.55) +
  geom_boxplot(
    stat = "identity",
    aes(ymin = p05, lower = q25, middle = q50, upper = q75, ymax = p95),
    position = position_dodge(width = 0.78),
    width = 0.66, alpha = 0.85, color = "#1F2937", linewidth = 0.45,
    show.legend = FALSE
  ) +
  annotate("label", x = 2.5, y = 98, label = "Urban Core Units",
           size = 2.9, fontface = "bold", color = "#005380", fill = "#EBF5FB") +
  annotate("label", x = 6.5, y = 98, label = "Peripheral Rural Communes",
           size = 2.9, fontface = "bold", color = "#9A3412", fill = "#FEF3C7") +
  scale_y_log10(breaks = c(0.1, 1, 10, 100), labels = c("0.1", "1", "10", "100")) +
  annotation_logticks(sides = "l", colour = "#4B5563") +
  coord_cartesian(ylim = c(0.18, 145)) +
  scale_fill_manual(values = pal_scen) +
  labs(
    title = "Representative Urban and Peripheral Communes",
    x     = NULL,
    y     = expression(bold("Spatial Accessibility Index (" * A[i] * ", " * log[10] * " scale)"))
  ) +
  theme_pub +
  theme(
    panel.grid.major.x = element_blank(),
    axis.text.x        = element_text(angle = 22, hjust = 1, vjust = 1, face = "bold", size = 8.2)
  )

# Combine panels and export vector PDF + 600 DPI PNG
fig1 <- (p_density + p_boxplot) +
  plot_layout(widths = c(1.0, 1.15), guides = "collect") +
  plot_annotation(tag_levels = "a") &
  theme(legend.position = "top", plot.tag = element_text(face = "bold", size = 12))

ggsave("figures/charts/fig1_accessibility_shift.pdf", fig1, device = cairo_pdf, width = 180, height = 88, units = "mm")
ggsave("figures/charts/fig1_accessibility_shift.png", fig1, device = ragg::agg_png, width = 180, height = 88, units = "mm", dpi = 600, bg = "white")
message("Completed Pillar 1!")

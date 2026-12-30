# ==============================================================================
# PILLAR 4: POPULATION-WEIGHTED SPATIAL LORENZ CURVE & GINI COEFFICIENT
# Input:  data/raw/CanTho_3SFCA_Statistics_2.xlsx
# Output: figures/charts/fig4_lorenz_gini.pdf (vector) & .png (600 DPI)
# ==============================================================================

library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(scales)
library(ragg)

excel_file <- "data/raw/CanTho_3SFCA_Statistics_2.xlsx"
dir.create("figures/charts", recursive = TRUE, showWarnings = FALSE)

# Load grid-cell data and Excel Part C Gini benchmarks (E20:G27)
raw_df      <- read_excel(excel_file, sheet = "CanTho_3SFCA_Statistics")
excel_partC <- read_excel(excel_file, sheet = "Descriptive Statistics", range = "E20:G27")

gini_A_xl <- excel_partC %>% filter(grepl("Gini Coefficient", Statistic)) %>% pull(`Scenario A (A_1)`)
gini_B_xl <- excel_partC %>% filter(grepl("Gini Coefficient", Statistic)) %>% pull(`Scenario B (B_1)`)
dgini_xl  <- gini_B_xl - gini_A_xl

# Compute population-weighted Lorenz curve (NA coded as 0; 1,000-point interpolation)
compute_lorenz <- function(x, w, n_pts = 1000) {
  x <- replace_na(as.numeric(x), 0)
  w <- replace_na(as.numeric(w), 0)
  ord <- order(x)
  x <- x[ord]; w <- w[ord]
  cum_pop <- c(0, cumsum(w) / sum(w))
  cum_acc <- c(0, cumsum(x * w) / sum(x * w))
  area_under <- sum(diff(cum_pop) * (head(cum_acc, -1) + tail(cum_acc, -1)) / 2)
  gini_val   <- 1 - 2 * area_under
  grid_p <- seq(0, 1, length.out = n_pts)
  grid_y <- approx(cum_pop, cum_acc, xout = grid_p, ties = max)$y
  list(
    grid     = tibble(Pop_Pct = grid_p * 100, Acc_Pct = grid_y * 100),
    gini     = gini_val,
    share_50 = approx(cum_pop, cum_acc, xout = 0.50, ties = max)$y * 100,
    share_90 = approx(cum_pop, cum_acc, xout = 0.90, ties = max)$y * 100
  )
}

lor_A <- compute_lorenz(raw_df$A_1, raw_df$VALUE)
lor_B <- compute_lorenz(raw_df$B_1, raw_df$VALUE)

# Verify exact Gini agreement between R and Excel Part C (Diff < 1e-5)
check_gini <- tibble(
  Metric    = c("Gini A", "Gini B", "Delta Gini"),
  Excel_Val = c(gini_A_xl, gini_B_xl, dgini_xl),
  R_Val     = c(lor_A$gini, lor_B$gini, lor_B$gini - lor_A$gini)
) %>% mutate(Diff = abs(Excel_Val - R_Val))
print(check_gini)

cat(sprintf("Bottom 50%% share: A = %.2f%%, B = %.2f%%
", lor_A$share_50, lor_B$share_50))
cat(sprintf("Top 10%% share:    A = %.2f%%, B = %.2f%%
", 100 - lor_A$share_90, 100 - lor_B$share_90))

# Prepare curve and equity-penalty ribbon tables
lbl_A <- sprintf("Scenario A: Ambulance (≤ 60 min; Gini = %.3f)", gini_A_xl)
lbl_B <- sprintf("Scenario B: Self-Transport (≤ 30 min; Gini = %.3f)", gini_B_xl)

df_curves <- bind_rows(
  lor_A$grid %>% mutate(Scenario = lbl_A),
  lor_B$grid %>% mutate(Scenario = lbl_B)
) %>%
  mutate(Scenario = factor(Scenario, levels = c(lbl_A, lbl_B)))

df_ribbon <- tibble(
  Pop_Pct = lor_A$grid$Pop_Pct,
  Acc_A   = lor_A$grid$Acc_Pct,
  Acc_B   = lor_B$grid$Acc_Pct
)

pal_lor <- setNames(c("#0072B2", "#D55E00"), c(lbl_A, lbl_B))

# Highlight points at 50% and 90% cumulative population
df_pts <- tibble(
  Pop_Pct  = c(50, 50, 90, 90),
  Acc_Pct  = c(lor_A$share_50, lor_B$share_50, lor_A$share_90, lor_B$share_90),
  Scenario = factor(c(lbl_A, lbl_B, lbl_A, lbl_B), levels = c(lbl_A, lbl_B))
)

# Build Spatial Lorenz curve plot
fig4 <- ggplot() +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "#374151", linewidth = 0.7) +
  geom_ribbon(
    data = df_ribbon,
    aes(x = Pop_Pct, ymin = Acc_B, ymax = Acc_A),
    fill = "#DC2626", alpha = 0.16
  ) +
  geom_line(
    data = df_curves,
    aes(x = Pop_Pct, y = Acc_Pct, color = Scenario),
    linewidth = 1.15
  ) +
  geom_segment(aes(x = 50, xend = 50, y = 0, yend = lor_A$share_50),
               linetype = "dotted", color = "#6B7280", linewidth = 0.55) +
  geom_segment(aes(x = 90, xend = 90, y = 0, yend = lor_A$share_90),
               linetype = "dotted", color = "#6B7280", linewidth = 0.55) +
  geom_point(
    data = df_pts,
    aes(x = Pop_Pct, y = Acc_Pct, fill = Scenario),
    shape = 21, size = 2.6, color = "white", stroke = 0.7, show.legend = FALSE
  ) +
  annotate(
    "label", x = 35, y = 27, hjust = 0.5, vjust = 0.5,
    label = sprintf("Bottom 50%% of Residents
Scenario A: %.1f%% of access
Scenario B: %.1f%% of access",
                    lor_A$share_50, lor_B$share_50),
    size = 2.8, fontface = "bold", color = "#111827", fill = "white", linewidth = 0.35
  ) +
  annotate("segment", x = 40, xend = 49.2, y = 20.5, yend = lor_B$share_50 + 1.2,
           arrow = arrow(length = unit(0.16, "cm")), color = "#374151", linewidth = 0.45) +
  annotate(
    "label", x = 57, y = 69, hjust = 0.5, vjust = 0.5,
    label = sprintf("Top 10%% of Residents Capture
Scenario A: %.1f%% of access
Scenario B: %.1f%% of access",
                    100 - lor_A$share_90, 100 - lor_B$share_90),
    size = 2.8, fontface = "bold", color = "#7F1D1D", fill = "#FEF2F2", linewidth = 0.35
  ) +
  annotate("segment", x = 67, xend = 89.0, y = 62.5, yend = lor_B$share_90 + 0.5,
           arrow = arrow(length = unit(0.16, "cm")), color = "#991B1B", linewidth = 0.45) +
  annotate("text", x = 30, y = 35, label = "Line of Perfect Equality (Gini = 0.000)",
           angle = 41, size = 2.8, fontface = "italic", color = "#374151") +
  annotate("text", x = 78.5, y = 29,
           label = sprintf("Equity Penalty
(ΔGini = +%.3f)", dgini_xl),
           size = 2.9, fontface = "bold", color = "#991B1B", lineheight = 1.05) +
  scale_color_manual(values = pal_lor) +
  scale_fill_manual(values = pal_lor) +
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 20), expand = c(0.01, 0.01)) +
  scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, 20), expand = c(0.01, 0.01)) +
  coord_fixed(ratio = 1) +
  labs(
    title = "Population-Weighted Spatial Lorenz Curves of Healthcare Accessibility",
    x     = "Cumulative Percentage of Population (Ranked Lowest to Highest Accessibility)",
    y     = "Cumulative Percentage of Total Population-Weighted Accessibility"
  ) +
  theme_classic(base_size = 9.5) +
  theme(
    plot.title           = element_text(face = "bold", size = 10.8, hjust = 0, margin = margin(b = 8)),
    axis.title           = element_text(face = "bold", size = 9.2, color = "#111827"),
    axis.text            = element_text(size = 8.5, color = "#1F2937"),
    axis.line            = element_line(color = "#1F2937", linewidth = 0.5),
    panel.grid.major     = element_line(color = "#E5E7EB", linewidth = 0.35),
    legend.position      = c(0.03, 0.96),
    legend.justification = c(0, 1),
    legend.title         = element_blank(),
    legend.text          = element_text(size = 8.6, face = "bold", color = "#1F2937"),
    legend.background    = element_rect(fill = alpha("white", 0.92), color = "#D1D5DB", linewidth = 0.35),
    plot.margin          = margin(8, 10, 8, 8)
  )

ggsave("figures/charts/fig4_lorenz_gini.pdf", fig4, device = cairo_pdf, width = 145, height = 140, units = "mm")
ggsave("figures/charts/fig4_lorenz_gini.png", fig4, device = ragg::agg_png, width = 145, height = 140, units = "mm", dpi = 600, bg = "white")
message("Completed Pillar 4!")

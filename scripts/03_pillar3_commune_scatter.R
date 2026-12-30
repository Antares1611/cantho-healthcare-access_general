# ==============================================================================
# PILLAR 3: ALL-103-COMMUNE MODAL SENSITIVITY DIAGNOSTIC (LOG-LOG BUBBLE PLOT)
# Input:  data/raw/CanTho_3SFCA_Statistics_2.xlsx
# Output: figures/charts/fig3_commune_scatter.pdf (vector) & .png (600 DPI)
# ==============================================================================

library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(ggrepel)
library(scales)
library(ragg)

excel_file <- "data/raw/CanTho_3SFCA_Statistics_2.xlsx"
dir.create("figures/charts", recursive = TRUE, showWarnings = FALSE)

# Population-weighted median helper function
weighted_quantile_step <- function(x, w, probs = 0.50) {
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

# Load all-103-commune summary table (A6:E110)
p3_excel <- read_excel(
  path  = excel_file,
  sheet = "Pillar3_All_103_Communes",
  range = "A6:E110"
) %>%
  filter(!is.na(`Row Labels`), `Row Labels` != "Grand Total") %>%
  transmute(
    ten_xa       = `Row Labels`,
    Pop_Total    = `Grand Total`,
    Pop_Self_Adv = replace_na(`Higher Self-Transport Access`, 0),
    Pct_Self_Adv = Pop_Self_Adv / Pop_Total * 100
  )

# Compute population-weighted commune medians from grid-cell data
raw_df <- read_excel(excel_file, sheet = "CanTho_3SFCA_Statistics")

commune_meds <- raw_df %>%
  filter(!is.na(A_1), !is.na(B_1), VALUE > 0) %>%
  group_by(ten_xa) %>%
  summarise(
    Med_A = weighted_quantile_step(A_1, VALUE, 0.50),
    Med_B = weighted_quantile_step(B_1, VALUE, 0.50),
    .groups = "drop"
  )

# Join tables (verify exact 103 administrative units)
df_comm <- p3_excel %>%
  inner_join(commune_meds, by = "ten_xa") %>%
  mutate(Drop_Pct = (Med_B - Med_A) / Med_A * 100)

cat("Total administrative units:", nrow(df_comm), "
")
cat("Units with Med_B > Med_A:", sum(df_comm$Med_B > df_comm$Med_A), "
")
cat("Units with Med_B < Med_A:", sum(df_comm$Med_B < df_comm$Med_A), "
")
print(df_comm %>% filter(Med_B > Med_A) %>% select(ten_xa, Pop_Total, Med_A, Med_B, Pct_Self_Adv))

# Select 13 representative units for non-overlapping ggrepel labels
label_communes <- c(
  "Ninh Kiều", "Sóc Trăng", "Tân An", "Phú Lợi",
  "Bình Thủy", "Cái Khế", "Ô Môn",
  "Vĩnh Châu", "Thuận Hưng", "Lịch Hội Thượng", "Thốt Nốt",
  "Thạnh An", "Vĩnh Lợi"
)

df_labels <- df_comm %>% filter(ten_xa %in% label_communes)

# Reference lines on log-log scale (Equality, -50%, -75%)
ref_x <- 10^seq(log10(0.35), log10(70), length.out = 200)
ref_lines <- tibble(
  x     = rep(ref_x, 3),
  y     = c(ref_x, 0.5 * ref_x, 0.25 * ref_x),
  Curve = factor(
    rep(c("Equality (B = A)", "50% Reduction (B = 0.5A)", "75% Reduction (B = 0.25A)"), each = length(ref_x)),
    levels = c("Equality (B = A)", "50% Reduction (B = 0.5A)", "75% Reduction (B = 0.25A)")
  )
)

# Build log-log bubble scatter plot
fig3 <- ggplot(df_comm, aes(x = Med_A, y = Med_B)) +
  geom_line(
    data = ref_lines,
    aes(x = x, y = y, linetype = Curve, color = Curve),
    inherit.aes = FALSE, linewidth = 0.65
  ) +
  scale_linetype_manual(
    values = c("Equality (B = A)" = "dashed", "50% Reduction (B = 0.5A)" = "dotted", "75% Reduction (B = 0.25A)" = "dotdash"),
    name   = "Reference Thresholds"
  ) +
  scale_color_manual(
    values = c("Equality (B = A)" = "#1F2937", "50% Reduction (B = 0.5A)" = "#6B7280", "75% Reduction (B = 0.25A)" = "#B91C1C"),
    name   = "Reference Thresholds"
  ) +
  geom_point(
    data = df_comm %>% arrange(desc(Pop_Total)),
    aes(size = Pop_Total / 1e3, fill = pmin(Pct_Self_Adv, 60)),
    shape = 21, color = "#1F2937", stroke = 0.45, alpha = 0.88
  ) +
  scale_fill_gradientn(
    colours = c("#2C7BB6", "#ABD9E9", "#FFFFBF", "#FDAE61", "#D7191C"),
    limits  = c(0, 60),
    breaks  = c(0, 15, 30, 45, 60),
    labels  = c("0%", "15%", "30%", "45%", "≥60%"),
    name    = "Share with Higher
Self-Transport Access"
  ) +
  scale_size_area(
    max_size = 9.5,
    breaks   = c(20, 50, 100),
    labels   = c("20k", "50k", "100k"),
    name     = "Commune Population"
  ) +
  geom_label_repel(
    data = df_labels,
    aes(label = ten_xa),
    size = 2.65, fontface = "bold", color = "#111827",
    fill = alpha("white", 0.88), label.padding = unit(0.14, "lines"),
    box.padding = 0.35, point.padding = 0.25,
    min.segment.length = 0, segment.color = "#4B5563", segment.size = 0.35,
    max.overlaps = 30, seed = 42
  ) +
  annotate("label", x = 0.42, y = 58, hjust = 0, vjust = 1,
           label = "Net Self-Transport Gain (B > A)
4 urban core units",
           size = 2.8, fontface = "bold", color = "#9A3412", fill = "#FEF3C7") +
  annotate("label", x = 58, y = 0.26, hjust = 1, vjust = 0,
           label = "Net Accessibility Loss (B < A)
99 of 103 communes decline under 30-min limit",
           size = 2.8, fontface = "bold", color = "#005380", fill = "#EBF5FB") +
  scale_x_log10(breaks = c(0.5, 1, 2, 5, 10, 20, 50), labels = c("0.5", "1", "2", "5", "10", "20", "50")) +
  scale_y_log10(breaks = c(0.25, 0.5, 1, 2, 5, 10, 20, 50), labels = c("0.25", "0.5", "1", "2", "5", "10", "20", "50")) +
  annotation_logticks(sides = "bl", colour = "#4B5563") +
  coord_cartesian(xlim = c(0.38, 65), ylim = c(0.22, 72)) +
  labs(
    title = "Commune-Level Modal Sensitivity Across All 103 Administrative Units",
    x     = expression(bold("Scenario A: Ambulance (" * "≤ 60 min) — Pop.-Weighted Median " * A[i] * " (" * log[10] * ")")),
    y     = expression(bold("Scenario B: Self-Transport (" * "≤ 30 min) — Pop.-Weighted Median " * A[i] * " (" * log[10] * ")"))
  ) +
  theme_classic(base_size = 9.5) +
  theme(
    plot.title       = element_text(face = "bold", size = 11, hjust = 0, margin = margin(b = 8)),
    axis.title       = element_text(face = "bold", size = 9.2, color = "#111827"),
    axis.text        = element_text(size = 8.4, color = "#1F2937"),
    axis.line        = element_line(color = "#1F2937", linewidth = 0.5),
    panel.grid.major = element_line(color = "#E5E7EB", linewidth = 0.35),
    legend.position  = "right",
    legend.title     = element_text(face = "bold", size = 8.4),
    legend.text      = element_text(size = 8.0),
    plot.margin      = margin(8, 8, 8, 8)
  )

ggsave("figures/charts/fig3_commune_scatter.pdf", fig3, device = cairo_pdf, width = 180, height = 128, units = "mm")
ggsave("figures/charts/fig3_commune_scatter.png", fig3, device = ragg::agg_png, width = 180, height = 128, units = "mm", dpi = 600, bg = "white")
message("Completed Pillar 3!")

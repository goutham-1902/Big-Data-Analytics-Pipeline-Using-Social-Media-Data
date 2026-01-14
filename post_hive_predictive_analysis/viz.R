############################################################
# viz.R
# Final visualizations for facebook_preprocessed.csv
# Outputs -> r_outputs/hive_viz
############################################################

library(tidyverse)

# ---------- 0. Paths & setup -------------------------------------------

data_path <- "/Users/lunatic/Desktop/workdesk/programming/Big_Data_Lab/prj/facebook_preprocessed.csv"

out_dir <- "/Users/lunatic/Desktop/workdesk/programming/Big_Data_Lab/prj/PA_outputs/viz"
if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE)

fb <- read_csv(data_path, show_col_types = FALSE)

# ensure factors where appropriate
fb <- fb %>%
  mutate(
    gender          = as.factor(gender),
    device          = as.factor(device),
    age_group       = as.factor(age_group),
    high_engagement = as.factor(high_engagement)
  )

cat("Rows:", nrow(fb), "  Cols:", ncol(fb), "\n")

# high engagement threshold (for reference line)
eng_threshold <- quantile(fb$engagement, 0.75, na.rm = TRUE)
cat("High engagement threshold (75th percentile):", eng_threshold, "\n")

# A simple global theme
theme_fb <- theme_minimal(base_size = 12) +
  theme(
    plot.title   = element_text(face = "bold", hjust = 0.5),
    panel.grid   = element_line(linewidth = 0.2),
    axis.title   = element_text(face = "bold"),
    legend.title = element_text(face = "bold")
  )

# ---------- 1. Age distribution by gender (histogram) -------------------

p_age_gender <- fb %>%
  filter(!is.na(age), !is.na(gender)) %>%
  ggplot(aes(x = age, fill = gender)) +
  geom_histogram(position = "identity", alpha = 0.6, binwidth = 2, color = "white") +
  facet_wrap(~ gender, nrow = 1) +
  labs(
    title = "Age Distribution by Gender",
    x = "Age (years)",
    y = "User count",
    fill = "Gender"
  ) +
  theme_fb

ggsave(
  filename = file.path(out_dir, "01_age_distribution_by_gender.png"),
  plot     = p_age_gender,
  width    = 10, height = 4, dpi = 300
)

# ---------- 2. Engagement distribution (histogram + threshold) ----------

p_eng_hist <- fb %>%
  filter(!is.na(engagement), engagement > 0) %>%
  ggplot(aes(x = engagement)) +
  geom_histogram(bins = 50, color = "white") +
  scale_x_log10() +
  geom_vline(xintercept = eng_threshold,
             linetype = "dashed") +
  labs(
    title = "Engagement Distribution (log scale)",
    x = "Engagement (log10 scale)",
    y = "User count"
  ) +
  theme_fb

ggsave(
  filename = file.path(out_dir, "02_engagement_histogram.png"),
  plot     = p_eng_hist,
  width    = 8, height = 5, dpi = 300
)

# ---------- 3. Gender share pie (donut) ---------------------------------

gender_counts <- fb %>%
  filter(!is.na(gender)) %>%
  count(gender) %>%
  mutate(
    pct = 100 * n / sum(n),
    lbl = paste0(gender, " (", round(pct, 1), "%)")
  )

p_gender_pie <- ggplot(gender_counts, aes(x = 2, y = pct, fill = gender)) +
  geom_col(color = "white") +
  coord_polar(theta = "y") +
  xlim(0.5, 2.5) +
  labs(
    title = "Gender Distribution (Donut Chart)",
    fill  = "Gender"
  ) +
  theme_fb +
  theme(
    axis.title = element_blank(),
    axis.text  = element_blank(),
    axis.ticks = element_blank()
  ) +
  geom_text(aes(label = lbl),
            position = position_stack(vjust = 0.5),
            size = 3)

ggsave(
  filename = file.path(out_dir, "03_gender_donut.png"),
  plot     = p_gender_pie,
  width    = 6, height = 6, dpi = 300
)

# ---------- 4. Device preference pie (donut) ----------------------------

device_counts <- fb %>%
  filter(!is.na(device)) %>%
  count(device) %>%
  mutate(
    pct = 100 * n / sum(n),
    lbl = paste0(device, " (", round(pct, 1), "%)")
  )

p_device_pie <- ggplot(device_counts, aes(x = 2, y = pct, fill = device)) +
  geom_col(color = "white") +
  coord_polar(theta = "y") +
  xlim(0.5, 2.5) +
  labs(
    title = "Device Preference (Donut Chart)",
    fill  = "Device"
  ) +
  theme_fb +
  theme(
    axis.title = element_blank(),
    axis.text  = element_blank(),
    axis.ticks = element_blank()
  ) +
  geom_text(aes(label = lbl),
            position = position_stack(vjust = 0.5),
            size = 3)

ggsave(
  filename = file.path(out_dir, "04_device_donut.png"),
  plot     = p_device_pie,
  width    = 6, height = 6, dpi = 300
)

# ---------- 5. Friend count by age group (boxplot) ----------------------

p_box_agegroup <- fb %>%
  filter(!is.na(age_group), !is.na(friend_count), friend_count > 0) %>%  # avoid log10(0)
  ggplot(aes(x = age_group, y = friend_count)) +
  geom_boxplot(outlier.alpha = 0.3) +
  scale_y_continuous(trans = "log10") +
  labs(
    title = "Friend Count by Age Group (log scale)",
    x = "Age group",
    y = "Friend count (log10)"
  ) +
  theme_fb

ggsave(
  filename = file.path(out_dir, "05_friend_count_by_age_group.png"),
  plot     = p_box_agegroup,
  width    = 8, height = 5, dpi = 300
)

# ---------- 6. Engagement vs age (scatter, colored by device) -----------

# compute sample size outside slice_sample so it's a constant
scatter_base <- fb %>%
  filter(!is.na(age), !is.na(engagement), engagement > 0)

sample_n <- min(5000, nrow(scatter_base))

set.seed(42)
scatter_sample <- scatter_base %>%
  slice_sample(n = sample_n)

p_scatter_eng_age <- ggplot(scatter_sample, aes(x = age, y = engagement, color = device)) +
  geom_point(alpha = 0.4) +
  scale_y_log10() +
  geom_smooth(se = FALSE, method = "loess", linewidth = 0.8) +
  labs(
    title = "Engagement vs Age (sampled, log scale)",
    x = "Age (years)",
    y = "Engagement (log10)",
    color = "Device"
  ) +
  theme_fb

ggsave(
  filename = file.path(out_dir, "06_engagement_vs_age_scatter.png"),
  plot     = p_scatter_eng_age,
  width    = 8, height = 5, dpi = 300
)

cat("Visualization pipeline complete. Plots written to:", out_dir, "\n")
############################################################
# Exploratory Data Analysis for pseudo_facebook.csv
# Outputs (tables + plots) are saved in ./eda_outputs
# Tables are saved as PNG images for readability
############################################################

library(tidyverse)
library(gridExtra)
library(grid)

# ---------------------------------------------------------
# Paths (assume working directory is project root "prj")
# ---------------------------------------------------------

raw_path <- file.path(getwd(), "pseudo_facebook.csv")

eda_dir <- file.path(getwd(), "eda_outputs")
if (!dir.exists(eda_dir)) dir.create(eda_dir, recursive = TRUE)

# ---------------------------------------------------------
# Helper: save a data frame as a table image
# ---------------------------------------------------------

save_table_image <- function(df, file, title = NULL,
                             row_height = 0.3,  # inches per row
                             col_width  = 1.6,  # inches per column (generous)
                             base_height = 2.0,
                             base_width  = 4.0) {
  n_rows <- nrow(df)
  n_cols <- ncol(df)

  h <- max(base_height, n_rows * row_height)
  w <- max(base_width,  n_cols * col_width)

  tbl <- tableGrob(df, rows = NULL)

  if (!is.null(title)) {
    title_grob <- textGrob(title,
                           gp = gpar(fontsize = 14, fontface = "bold"))
    tbl <- arrangeGrob(title_grob, tbl, ncol = 1,
                       heights = unit.c(unit(0.4, "in"), unit(1, "null")))
    h <- h + 0.5  # add a bit of extra height for the title
  }

  png(filename = file, width = w, height = h, units = "in", res = 300)
  grid.newpage()
  grid.draw(tbl)
  dev.off()
}

# 1. Load ------------------------------------------------------------------

fb_raw <- read_csv(raw_path, show_col_types = FALSE)

# 2. Basic info ------------------------------------------------------------

n_rows <- nrow(fb_raw)
n_cols <- ncol(fb_raw)

col_info <- tibble(
  column = names(fb_raw),
  dtype  = sapply(fb_raw, function(x) class(x)[1])
)

save_table_image(
  col_info,
  file  = file.path(eda_dir, "01_columns_and_types.png"),
  title = "Columns and Types"
)

sink(file.path(eda_dir, "00_basic_info.txt"))
cat("=== BASIC INFO ===\n\n")
cat("File: ", raw_path, "\n")
cat("Rows:", n_rows, "\n")
cat("Columns:", n_cols, "\n\n")

cat("=== Column Classes ===\n")
print(col_info)
cat("\n=== str(fb_raw) ===\n")
str(fb_raw)
sink()

# 3. Missing values --------------------------------------------------------

missing_df <- tibble(
  column      = names(fb_raw),
  n_missing   = colSums(is.na(fb_raw)),
  pct_missing = round(colSums(is.na(fb_raw)) / n_rows * 100, 3)
)

save_table_image(
  missing_df,
  file  = file.path(eda_dir, "02_missing_values_per_column.png"),
  title = "Missing Values per Column"
)

# 4. Unique counts ---------------------------------------------------------

unique_counts <- tibble(
  column   = names(fb_raw),
  n_unique = sapply(fb_raw, function(x) n_distinct(x, na.rm = TRUE))
)

save_table_image(
  unique_counts,
  file  = file.path(eda_dir, "03_unique_values_per_column.png"),
  title = "Unique Values per Column"
)

# 5. Numeric summary stats (describe-style) --------------------------------

numeric_df <- fb_raw %>% select(where(is.numeric))

if (ncol(numeric_df) > 0) {
  numeric_mat <- rbind(
    count = sapply(numeric_df, function(x) sum(!is.na(x))),
    mean  = sapply(numeric_df, function(x) mean(x, na.rm = TRUE)),
    std   = sapply(numeric_df, function(x) sd(x, na.rm = TRUE)),
    min   = sapply(numeric_df, function(x) min(x, na.rm = TRUE)),
    `25%` = sapply(numeric_df, function(x) quantile(x, 0.25, na.rm = TRUE)),
    `50%` = sapply(numeric_df, function(x) median(x, na.rm = TRUE)),
    `75%` = sapply(numeric_df, function(x) quantile(x, 0.75, na.rm = TRUE)),
    max   = sapply(numeric_df, function(x) max(x, na.rm = TRUE)
    )
  )

  for (i in seq_len(nrow(numeric_mat))) {
    row_name <- rownames(numeric_mat)[i]
    if (row_name != "count") {
      numeric_mat[i, ] <- round(numeric_mat[i, ], 3)
    }
  }

  numeric_summary <- as.data.frame(numeric_mat)
  numeric_summary$stat <- rownames(numeric_mat)
  numeric_summary <- numeric_summary %>%
    relocate(stat)

  save_table_image(
    numeric_summary,
    file  = file.path(eda_dir, "04_numeric_summary_stats.png"),
    title = "Numeric Summary (describe-style)"
  )
}

# 6. Categorical value counts ----------------------------------------------

cat_df <- fb_raw %>%
  select(where(~ is.character(.) || is.factor(.)))

if (ncol(cat_df) > 0) {
  cat_counts <- map_df(names(cat_df), function(col) {
    cat_df %>%
      count(.data[[col]], name = "count") %>%
      mutate(
        column = col,
        pct    = round(count / sum(count) * 100, 3)
      ) %>%
      rename(value = 1) %>%
      arrange(desc(count))
  })

  save_table_image(
    cat_counts,
    file  = file.path(eda_dir, "05_categorical_value_counts.png"),
    title = "Categorical Value Counts"
  )
}

# 7. Correlation heatmap ---------------------------------------------------

if (ncol(numeric_df) > 1) {
  cor_mat <- cor(numeric_df, use = "pairwise.complete.obs")

  cor_long <- as.data.frame(as.table(cor_mat)) %>%
    rename(var1 = Var1, var2 = Var2, corr = Freq)

  p_cor <- ggplot(cor_long, aes(x = var1, y = var2, fill = corr)) +
    geom_tile() +
    scale_fill_gradient2(low = "blue", mid = "white", high = "red", midpoint = 0) +
    theme_minimal() +
    theme(
      axis.text.x = element_text(angle = 45, hjust = 1),
      panel.grid  = element_blank()
    ) +
    labs(
      title = "Correlation Heatmap (Numeric Features)",
      x = NULL, y = NULL
    )

  ggsave(
    filename = file.path(eda_dir, "06_correlation_heatmap.png"),
    plot     = p_cor,
    width    = 8, height = 6, dpi = 300
  )
}

# 8. Groupby-style summaries -----------------------------------------------

# 8.1 By gender
if ("gender" %in% names(fb_raw)) {
  by_gender <- fb_raw %>%
    group_by(gender) %>%
    summarise(
      n_users            = n(),
      mean_age           = mean(age, na.rm = TRUE),
      mean_friend_count  = mean(friend_count, na.rm = TRUE),
      mean_likes         = mean(likes, na.rm = TRUE),
      mean_likes_recv    = mean(likes_received, na.rm = TRUE),
      mean_tenure        = mean(tenure, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(across(where(is.numeric), ~ round(., 3)))

  save_table_image(
    by_gender,
    file  = file.path(eda_dir, "07_groupby_gender_summary.png"),
    title = "Groupby Gender Summary"
  )
}

# 8.2 By age_band
fb_raw_with_age_band <- fb_raw %>%
  mutate(
    age_band = case_when(
      age < 13                     ~ "<13",
      age >= 13 & age <= 20        ~ "13-20",
      age >= 21 & age <= 30        ~ "21-30",
      age >= 31 & age <= 40        ~ "31-40",
      age >= 41 & age <= 50        ~ "41-50",
      age >= 51 & age <= 60        ~ "51-60",
      age > 60                     ~ ">60",
      TRUE                         ~ NA_character_
    )
  )

by_age_band <- fb_raw_with_age_band %>%
  group_by(age_band) %>%
  summarise(
    n_users           = n(),
    mean_friend_count = mean(friend_count, na.rm = TRUE),
    mean_likes        = mean(likes, na.rm = TRUE),
    mean_likes_recv   = mean(likes_received, na.rm = TRUE),
    mean_tenure       = mean(tenure, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(age_band) %>%
  mutate(across(where(is.numeric), ~ round(., 3)))

save_table_image(
  by_age_band,
  file  = file.path(eda_dir, "08_groupby_age_band_summary.png"),
  title = "Groupby Age Band Summary"
)

# 9. Basic plots -----------------------------------------------------------

# 9.1 Age histogram
if ("age" %in% names(fb_raw)) {
  p_age_hist <- ggplot(fb_raw, aes(x = age)) +
    geom_histogram(binwidth = 2, color = "white") +
    theme_minimal() +
    labs(
      title = "Age Distribution",
      x = "Age",
      y = "Count"
    )

  ggsave(
    filename = file.path(eda_dir, "09_age_histogram.png"),
    plot     = p_age_hist,
    width    = 8, height = 5, dpi = 300
  )
}

# 9.2 Friend count vs age scatter (sample) – fixed to avoid n() error
if ("age" %in% names(fb_raw) && "friend_count" %in% names(fb_raw)) {

  set.seed(42)

  base_df <- fb_raw %>%
    filter(!is.na(age), !is.na(friend_count))

  sample_size <- min(5000, nrow(base_df))

  sample_df <- if (sample_size < nrow(base_df)) {
    base_df %>% slice_sample(n = sample_size)
  } else {
    base_df
  }

  p_scatter <- ggplot(sample_df, aes(x = age, y = friend_count)) +
    geom_point(alpha = 0.3) +
    theme_minimal() +
    labs(
      title = "Friend Count vs Age (Sample)",
      x = "Age",
      y = "Friend Count"
    )

  ggsave(
    filename = file.path(eda_dir, "10_friend_count_vs_age_sample.png"),
    plot     = p_scatter,
    width    = 8, height = 5, dpi = 300
  )
}

# 9.3 Gender counts bar plot
if ("gender" %in% names(fb_raw)) {
  p_gender_bar <- fb_raw %>%
    filter(!is.na(gender)) %>%
    ggplot(aes(x = gender)) +
    geom_bar() +
    theme_minimal() +
    labs(
      title = "User Count by Gender",
      x = "Gender",
      y = "Count"
    )

  ggsave(
    filename = file.path(eda_dir, "11_gender_counts.png"),
    plot     = p_gender_bar,
    width    = 6, height = 4, dpi = 300
  )
}

cat("EDA complete. All outputs written to:", eda_dir, "\n")
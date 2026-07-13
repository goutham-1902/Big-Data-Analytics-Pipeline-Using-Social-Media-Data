suppressPackageStartupMessages(library(tidyverse))

root_dir <- getwd()
output_dir <- file.path(root_dir, "assets")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

model_metrics <- read_csv(
  file.path(root_dir, "PA_outputs", "ml", "09_model_comparison_metrics.csv"),
  show_col_types = FALSE
) %>%
  mutate(
    model = recode(model, logistic = "Logistic regression", tree = "Decision tree")
  ) %>%
  pivot_longer(
    cols = c(accuracy, precision, recall),
    names_to = "metric",
    values_to = "score"
  ) %>%
  mutate(metric = factor(metric, levels = c("accuracy", "precision", "recall")))

model_palette <- c(
  "Logistic regression" = "#1F4E79",
  "Decision tree" = "#D9A441"
)

model_plot <- ggplot(model_metrics, aes(metric, score, fill = model)) +
  geom_col(position = position_dodge(width = 0.72), width = 0.64, color = "#263238") +
  geom_text(
    aes(label = sprintf("%.3f", score)),
    position = position_dodge(width = 0.72),
    vjust = -0.45,
    size = 3.7
  ) +
  scale_fill_manual(values = model_palette) +
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2),
    labels = scales::percent_format(accuracy = 1),
    expand = expansion(mult = c(0, 0.04))
  ) +
  labs(
    title = "Logistic regression and decision-tree test metrics",
    subtitle = "Test partition: 28,195 records; logistic decision threshold: 0.40",
    x = NULL,
    y = "Score",
    fill = NULL,
    caption = "Source: PA_outputs/ml/09_model_comparison_metrics.csv"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", color = "#263238"),
    plot.subtitle = element_text(color = "#546E7A"),
    panel.grid.major.x = element_blank(),
    panel.grid.minor = element_blank(),
    axis.text.x = element_text(face = "bold"),
    legend.position = "top",
    plot.caption = element_text(color = "#607D8B")
  )

ggsave(
  file.path(output_dir, "model_performance_comparison.png"),
  model_plot,
  width = 8,
  height = 5,
  dpi = 220,
  bg = "white"
)

threshold_metrics <- read_csv(
  file.path(root_dir, "PA_outputs", "ml", "05_threshold_tuning_results.csv"),
  show_col_types = FALSE
) %>%
  pivot_longer(
    cols = c(accuracy, precision, recall),
    names_to = "metric",
    values_to = "score"
  ) %>%
  mutate(
    metric = recode(
      metric,
      accuracy = "Accuracy",
      precision = "Precision",
      recall = "Recall"
    )
  )

threshold_palette <- c(
  "Accuracy" = "#546E7A",
  "Precision" = "#1F4E79",
  "Recall" = "#D9822B"
)

threshold_plot <- ggplot(
  threshold_metrics,
  aes(threshold, score, color = metric, shape = metric)
) +
  geom_line(linewidth = 1) +
  geom_point(size = 3, fill = "white", stroke = 1.1) +
  scale_color_manual(values = threshold_palette) +
  scale_x_continuous(breaks = seq(0.2, 0.6, 0.1)) +
  scale_y_continuous(
    limits = c(0.2, 0.9),
    breaks = seq(0.2, 0.9, 0.1),
    labels = scales::percent_format(accuracy = 1)
  ) +
  labs(
    title = "Logistic-regression threshold sensitivity",
    subtitle = "Exploratory test-set tuning: higher thresholds trade recall for precision",
    x = "Decision threshold",
    y = "Score",
    color = NULL,
    shape = NULL,
    caption = "Source: PA_outputs/ml/05_threshold_tuning_results.csv"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", color = "#263238"),
    plot.subtitle = element_text(color = "#546E7A"),
    panel.grid.minor = element_blank(),
    legend.position = "top",
    plot.caption = element_text(color = "#607D8B")
  )

ggsave(
  file.path(output_dir, "logistic_threshold_tradeoff.png"),
  threshold_plot,
  width = 8,
  height = 5,
  dpi = 220,
  bg = "white"
)

message("README figures written to: ", output_dir)

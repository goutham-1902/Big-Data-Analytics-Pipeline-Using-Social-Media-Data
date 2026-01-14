############################################################
# ml.R
# Predict high_engagement from Facebook features
# Input: facebook_preprocessed.csv (from Pre_Processing.R)
# Outputs -> r_outputs/ml
############################################################

library(tidyverse)
# install.packages("broom")   # run once if you don't have it
library(broom)

# rpart is usually bundled with R; if not, run: install.packages("rpart")
library(rpart)


# ---------- 0. Paths -----------------------------------------------

data_path <- "facebook_preprocessed.csv"

out_dir <- "/Users/lunatic/Desktop/workdesk/programming/Big_Data_Lab/prj/PA_outputs/ml"
if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE)

# ---------- 1. Load data -------------------------------------------

fb <- read_csv(data_path, show_col_types = FALSE)

cat("Rows:", nrow(fb), "  Cols:", ncol(fb), "\n")
cat("Columns:\n")
print(names(fb))

# quick check that key columns exist
required_cols <- c(
  "age", "gender", "device", "tenure",
  "friend_count", "friendships_initiated",
  "high_engagement"
)


missing_cols <- setdiff(required_cols, names(fb))
if (length(missing_cols) > 0) {
  stop("These required columns are missing from facebook_preprocessed.csv: ",
       paste(missing_cols, collapse = ", "))
}

# ---------- 2. Build ML dataset ------------------------------------

ml_df <- fb %>%
  select(all_of(required_cols)) %>%
  mutate(
    gender          = as.factor(gender),
    device          = as.factor(device),
    high_engagement = as.factor(high_engagement)
  )

cat("\nHigh engagement distribution:\n")
print(table(ml_df$high_engagement))

cat("\nNAs per column:\n")
print(colSums(is.na(ml_df)))

# ---------- 3. Train / test split ----------------------------------

set.seed(42)

n <- nrow(ml_df)
test_frac <- 0.3
test_idx <- sample(seq_len(n), size = floor(test_frac * n))

test_df  <- ml_df[test_idx, ]
train_df <- ml_df[-test_idx, ]

cat("\nTrain rows:", nrow(train_df), "  Test rows:", nrow(test_df), "\n")

# ---------- 4. Fit logistic regression ------------------------------

logit_formula <- high_engagement ~
  age + gender + device + tenure +
  friend_count + friendships_initiated


model_glm <- glm(
  logit_formula,
  data   = train_df,
  family = binomial()
)

# save model summary
sink(file.path(out_dir, "01_logistic_model_summary.txt"))
cat("=== Logistic Regression Model Summary ===\n\n")
print(summary(model_glm))
sink()

# ---------- 5. Evaluate on test set ---------------------------------

# predicted probabilities for class "1"
test_probs <- predict(model_glm, newdata = test_df, type = "response")

threshold <- 0.4
test_pred <- ifelse(test_probs >= threshold, "1", "0") %>%
  factor(levels = c("0", "1"))

test_truth <- factor(test_df$high_engagement, levels = c("0", "1"))

conf_mat <- table(Predicted = test_pred, Actual = test_truth)
print(conf_mat)

tn <- conf_mat["0", "0"]
tp <- conf_mat["1", "1"]
fp <- conf_mat["1", "0"]
fn <- conf_mat["0", "1"]

accuracy  <- (tp + tn) / sum(conf_mat)
precision <- ifelse(tp + fp == 0, NA, tp / (tp + fp))
recall    <- ifelse(tp + fn == 0, NA, tp / (tp + fn))

metrics <- tibble(
  metric = c("accuracy", "precision", "recall"),
  value  = c(accuracy, precision, recall)
)

cat("\nMetrics:\n")
print(metrics)

sink(file.path(out_dir, "02_logistic_confusion_and_metrics.txt"))
cat("=== Confusion Matrix ===\n")
print(conf_mat)
cat("\n=== Metrics ===\n")
print(metrics)
sink()

# ---------- 6. Feature importance (|coefficients|) ------------------

coef_df <- tidy(model_glm) %>%
  filter(term != "(Intercept)") %>%
  mutate(abs_estimate = abs(estimate)) %>%
  arrange(desc(abs_estimate))

write_csv(coef_df, file.path(out_dir, "03_logistic_feature_importance.csv"))

top_n_features <- 10

coef_top <- coef_df %>%
  slice_head(n = top_n_features) %>%
  mutate(term = fct_reorder(term, abs_estimate))

p_coef <- ggplot(coef_top, aes(x = term, y = abs_estimate)) +
  geom_col() +
  coord_flip() +
  theme_minimal() +
  labs(
    title = "Logistic Regression Feature Importance (|coef|)",
    x = "Feature",
    y = "|Coefficient|"
  )

ggsave(
  filename = file.path(out_dir, "04_logistic_feature_importance.png"),
  plot     = p_coef,
  width    = 8, height = 5, dpi = 300
)

cat("\nML pipeline complete. Outputs written to:", out_dir, "\n")

# ---------- 7. Threshold tuning (precision/recall tradeoff) --------------

evaluate_threshold <- function(th) {
  pred_th <- ifelse(test_probs >= th, "1", "0") %>%
    factor(levels = c("0", "1"))
  cm <- table(Predicted = pred_th, Actual = test_truth)

  tn <- cm["0", "0"]
  tp <- cm["1", "1"]
  fp <- cm["1", "0"]
  fn <- cm["0", "1"]

  accuracy  <- (tp + tn) / sum(cm)
  precision <- ifelse(tp + fp == 0, NA, tp / (tp + fp))
  recall    <- ifelse(tp + fn == 0, NA, tp / (tp + fn))

  tibble(
    threshold = th,
    accuracy  = accuracy,
    precision = precision,
    recall    = recall
  )
}

threshold_grid <- c(0.2, 0.3, 0.4, 0.5, 0.6)

th_results <- map_dfr(threshold_grid, evaluate_threshold)
print(th_results)

write_csv(th_results, file.path(out_dir, "05_threshold_tuning_results.csv"))

# ---------- 8. Decision Tree model (rpart) -------------------------------

# We reuse the same predictors as logistic (without leakage features)
tree_formula <- high_engagement ~
  age + gender + device + tenure +
  friend_count
  # + friendships_initiated  # uncomment if it's in your data & required_cols

# Train a simple classification tree
tree_model <- rpart(
  formula = tree_formula,
  data    = train_df,
  method  = "class",
  control = rpart.control(
    cp       = 0.001,   # complexity parameter; smaller = bigger tree
    minsplit = 50       # minimum obs to attempt a split
  )
)

# Save basic tree summary
sink(file.path(out_dir, "06_tree_model_summary.txt"))
cat("=== Decision Tree Model Summary (rpart) ===\n\n")
print(tree_model)
cat("\n\n--- cp table (complexity parameter vs error) ---\n")
print(tree_model$cptable)
sink()

# ----- Predict on test set -----------------------------------------------

tree_pred <- predict(tree_model, newdata = test_df, type = "class")

# Ensure factor levels match truth
tree_pred  <- factor(tree_pred, levels = c("0", "1"))
tree_truth <- factor(test_df$high_engagement, levels = c("0", "1"))

tree_conf_mat <- table(Predicted = tree_pred, Actual = tree_truth)
print(tree_conf_mat)

# Metrics
tn_t <- tree_conf_mat["0", "0"]
tp_t <- tree_conf_mat["1", "1"]
fp_t <- tree_conf_mat["1", "0"]
fn_t <- tree_conf_mat["0", "1"]

tree_accuracy  <- (tp_t + tn_t) / sum(tree_conf_mat)
tree_precision <- ifelse(tp_t + fp_t == 0, NA, tp_t / (tp_t + fp_t))
tree_recall    <- ifelse(tp_t + fn_t == 0, NA, tp_t / (tp_t + fn_t))

tree_metrics <- tibble(
  metric = c("accuracy", "precision", "recall"),
  value  = c(tree_accuracy, tree_precision, tree_recall)
)

cat("\nDecision tree metrics:\n")
print(tree_metrics)

# Save confusion matrix + metrics
sink(file.path(out_dir, "07_tree_confusion_and_metrics.txt"))
cat("=== Decision Tree Confusion Matrix ===\n")
print(tree_conf_mat)
cat("\n=== Decision Tree Metrics ===\n")
print(tree_metrics)
sink()

# ----- Plot and save the tree -------------------------------------------

png(
  filename = file.path(out_dir, "08_decision_tree_plot.png"),
  width    = 1200,
  height   = 800
)
plot(tree_model, uniform = TRUE, main = "Decision Tree for high_engagement")
text(tree_model, use.n = TRUE, cex = 0.6)
dev.off()

cat("\nDecision tree pipeline complete. Extra outputs written to:", out_dir, "\n")

# ---------- 9. Side-by-side model comparison -----------------------------

# metrics: logistic
# tree_metrics: decision tree
# threshold: logistic decision threshold we chose

logistic_row <- metrics %>%
  mutate(model = "logistic", threshold = threshold) %>%
  pivot_wider(names_from = metric, values_from = value)

tree_row <- tree_metrics %>%
  mutate(model = "tree", threshold = NA_real_) %>%
  pivot_wider(names_from = metric, values_from = value)

model_comparison <- bind_rows(logistic_row, tree_row) %>%
  select(model, threshold, accuracy, precision, recall)

print(model_comparison)

# save as CSV
write_csv(model_comparison,
          file.path(out_dir, "09_model_comparison_metrics.csv"))

# make a small comparison plot
model_comp_long <- model_comparison %>%
  select(model, accuracy, precision, recall) %>%
  pivot_longer(cols = c(accuracy, precision, recall),
               names_to = "metric", values_to = "value")

p_models <- ggplot(model_comp_long,
                   aes(x = metric, y = value, fill = model)) +
  geom_col(position = position_dodge(width = 0.6)) +
  ylim(0, 1) +
  theme_minimal() +
  labs(
    title = "Logistic vs Decision Tree (Test Metrics)",
    x = "Metric",
    y = "Score"
  )

ggsave(
  filename = file.path(out_dir, "10_model_comparison_metrics.png"),
  plot     = p_models,
  width    = 6, height = 4, dpi = 300
)

cat("\nModel comparison saved to:\n",
    " - 09_model_comparison_metrics.csv\n",
    " - 10_model_comparison_metrics.png\n")
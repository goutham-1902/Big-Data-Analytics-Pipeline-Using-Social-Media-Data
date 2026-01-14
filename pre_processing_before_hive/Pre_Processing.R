############################################################
# preprocessing.R
# Clean + feature engineering for pseudo_facebook.csv
# Uses insights from EDA (age distribution, correlations, missingness)
# Output: facebook_preprocessed.csv
############################################################

library(tidyverse)

# --------- 0. Paths -------------------------------------------------------

# INPUT: same raw file used in EDA
input_path  <- "/Users/lunatic/Desktop/workdesk/programming/Big_Data_Lab/prj/pseudo_facebook.csv"

# OUTPUT: preprocessed dataset
output_path <- "facebook_preprocessed.csv"

# --------- 1. Load --------------------------------------------------------

fb <- read_csv(input_path, show_col_types = FALSE)

# Keep a copy of original row count for logging
n_raw <- nrow(fb)

# --------- 2. Remove exact duplicates ------------------------------------

fb <- fb %>% distinct()
n_after_dedup <- nrow(fb)

cat("Removed", n_raw - n_after_dedup, "duplicate rows\n")

# --------- 3. Basic sanity filters (age) ---------------------------------
# From EDA:
# - age ranges 13–113, with a long right tail and a weird bump > ~90
#   (see Age Distribution plot).
# For this project we'll:
#   * keep typical Facebook-like ages: [13, 90]
#   * drop rows outside this range as likely data quality issues.

fb <- fb %>%
  filter(!is.na(age), age >= 13, age <= 90)

n_after_age <- nrow(fb)
cat("Removed", n_after_dedup - n_after_age,
    "rows due to age < 13 or age > 90 / NA\n")

# --------- 4. Handle missing values (DROP, no imputation) -----------------
# From EDA, missingness is very small (gender, tenure mainly).
# Instead of imputing, we simply drop any rows containing NAs.

n_before_dropna <- nrow(fb)
fb <- fb %>% drop_na()
n_after_dropna <- nrow(fb)

cat("Removed", n_before_dropna - n_after_dropna,
    "rows containing any NA values\n")

na_counts <- colSums(is.na(fb))
cat("Remaining NAs per column (should all be 0):\n")
print(na_counts)

# --------- 5. Type casting ------------------------------------------------
# Make integers where appropriate, gender as factor

fb <- fb %>%
  mutate(
    userid                = as.integer(userid),
    age                   = as.integer(age),
    dob_day               = as.integer(dob_day),
    dob_month             = as.integer(dob_month),
    dob_year              = as.integer(dob_year),
    gender                = as.factor(gender),
    tenure                = as.integer(tenure),
    friend_count          = as.integer(friend_count),
    friendships_initiated = as.integer(friendships_initiated),
    likes                 = as.integer(likes),
    likes_received        = as.integer(likes_received),
    mobile_likes          = as.integer(mobile_likes),
    mobile_likes_received = as.integer(mobile_likes_received),
    www_likes             = as.integer(www_likes),
    www_likes_received    = as.integer(www_likes_received)
  )

# --------- 6. Feature engineering ----------------------------------------
# Based on EDA & the paper:
#   - age_group bands (for behavior by age)
#   - device preference (mobile vs web vs tie)
#   - engagement score (sum of like-related metrics)
#   - high_engagement (top 25% by engagement) for ML

## 6.1 Age groups
fb <- fb %>%
  mutate(
    age_group = case_when(
      age < 13                      ~ "<13",      # should be none after filter, but kept for completeness
      age >= 13 & age <= 20         ~ "13-20",
      age >= 21 & age <= 30         ~ "21-30",
      age >= 31 & age <= 40         ~ "31-40",
      age >= 41 & age <= 50         ~ "41-50",
      age >= 51 & age <= 60         ~ "51-60",
      age > 60                      ~ ">60",
      TRUE                          ~ NA_character_
    ),
    age_group = factor(
      age_group,
      levels = c("<13", "13-20", "21-30", "31-40", "41-50", "51-60", ">60")
    )
  )

## 6.2 Device preference
# Correlation heatmap shows strong relationships across likes metrics.
# Here we just derive a simple "primary device" based on which like counter is larger.

fb <- fb %>%
  mutate(
    device = case_when(
      mobile_likes >  www_likes ~ "mobile",
      www_likes    >  mobile_likes ~ "web",
      TRUE                        ~ "tie"
    ),
    device = factor(device, levels = c("mobile", "web", "tie"))
  )

## 6.3 Engagement score
fb <- fb %>%
  mutate(
    engagement = likes +
                 likes_received +
                 mobile_likes +
                 mobile_likes_received +
                 www_likes +
                 www_likes_received
  )

## 6.4 High-engagement label (top 25%)
eng_threshold <- quantile(fb$engagement, 0.75, na.rm = TRUE)
cat("High-engagement threshold (75th percentile):", eng_threshold, "\n")

fb <- fb %>%
  mutate(
    high_engagement = if_else(engagement >= eng_threshold, 1L, 0L)
  )

# --------- 7. Final checks -----------------------------------------------

cat("Final row count after preprocessing:", nrow(fb), "\n")
cat("Final column names:\n")
print(names(fb))

# --------- 8. Save -------------------------------------------------------

write_csv(fb, output_path)
cat("Preprocessed dataset written to:", output_path, "\n")
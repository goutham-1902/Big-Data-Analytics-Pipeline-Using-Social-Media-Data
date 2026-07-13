# Big Data Analytics Pipeline Using Social Media Data

An end-to-end educational analytics pipeline for exploring a pseudo-Facebook user dataset with R, Hadoop Distributed File System (HDFS), Apache Hive, and lightweight predictive modelling.

The project demonstrates how a tabular social-media dataset can move from local exploratory analysis through preprocessing, distributed storage, Hive aggregation, visual reporting, and binary classification.

> **Scope:** This is a reproducible learning project, not a production Facebook analytics system. The dataset is pseudonymous educational data, and the predictive target is a project-defined engagement label rather than an externally observed business outcome.

## Pipeline

```mermaid
flowchart LR
    A["Raw pseudo-Facebook CSV<br/>99,003 rows"] --> B["R exploratory analysis"]
    B --> C["Cleaning and feature engineering<br/>93,985 rows"]
    C --> D["HDFS ingestion"]
    D --> E["Hive table and HQL summaries"]
    E --> F["R visualisation"]
    C --> G["70/30 model split"]
    G --> H["Logistic regression"]
    G --> I["Decision tree"]
    H --> J["Test-set comparison"]
    I --> J
```

## Technology stack

| Stage | Technology |
|---|---|
| Exploration and preprocessing | R, tidyverse, ggplot2, gridExtra |
| Distributed storage | Hadoop HDFS through a Hortonworks Sandbox-style environment |
| Analytical warehouse | Apache Hive and HQL |
| Predictive modelling | R `glm`, broom, and rpart |
| Outputs | CSV, text summaries, PNG figures, Hive result directories |

## Dataset

The raw file contains 99,003 records and 15 fields covering age, gender, tenure, friend counts, friendships initiated, and several like-based interaction measures. Its schema and row count match the Udacity-hosted pseudo-Facebook teaching dataset.

- Repository copy: [`pseudo_facebook.csv`](pseudo_facebook.csv)
- Referenced source: [Udacity-hosted `pseudo_facebook.tsv`](https://s3.amazonaws.com/udacity-hosted-downloads/ud651/pseudo_facebook.tsv)
- Data-use note: [`DATA_NOTICE.md`](DATA_NOTICE.md)

The source dataset is included for educational reproducibility. Its reuse terms are not established by this repository's MIT software license.

### Validated data profile

| Check | Result |
|---|---:|
| Raw rows | 99,003 |
| Raw columns | 15 |
| Exact duplicate rows | 0 |
| Duplicate user IDs | 0 |
| Missing gender values | 175 |
| Missing tenure values | 2 |
| Rows removed outside the configured age range of 13-90 | 4,906 |
| Additional rows removed because of missing values | 112 |
| Final preprocessed rows | 93,985 |
| Retention after preprocessing | 94.93% |
| Final columns | 19 |
| Remaining missing values | 0 |

### Engineered fields

| Field | Definition |
|---|---|
| `age_group` | Ordered bands: 13-20, 21-30, 31-40, 41-50, 51-60, and >60 |
| `device` | `mobile`, `web`, or `tie`, based on mobile versus web likes |
| `engagement` | Sum of six total, mobile, web, sent, and received like measures |
| `high_engagement` | 1 when engagement is at or above the 75th percentile; otherwise 0 |

The engagement threshold in the committed preprocessed dataset is 298, producing 23,562 positive records (25.07%) and 70,423 negative records (74.93%).

> **Measurement caveat:** For 99.99% of cleaned rows, the total like fields equal the sum of their mobile and web components. The current `engagement` formula therefore nearly doubles the same activity by adding totals and components together. The high-engagement labels are unchanged if the score is instead defined as `likes + likes_received` with a threshold of 149, but the numerical engagement scale and its reported averages are inflated. This should be corrected in a future versioned data release.

## Methodology

### 1. Exploratory data analysis

[`pre_processing_before_hive/EDA.R`](pre_processing_before_hive/EDA.R) profiles column types, missingness, distinct values, numeric summaries, correlations, gender groups, age groups, and distributions. Generated artifacts are stored in [`eda_outputs/`](eda_outputs/).

### 2. Cleaning and feature engineering

[`pre_processing_before_hive/Pre_Processing.R`](pre_processing_before_hive/Pre_Processing.R):

1. removes exact duplicate rows;
2. retains ages from 13 through 90;
3. drops remaining rows containing missing values;
4. casts numeric and categorical fields;
5. derives age group, device preference, engagement, and the binary label; and
6. writes [`facebook_preprocessed.csv`](facebook_preprocessed.csv).

### 3. HDFS and Hive analytics

[`hive_setup.hql`](hive_setup.hql) creates a fresh `bigdata_prj.fb_users` table and loads the preprocessed CSV with overwrite semantics. [`data_analysis.hql`](data_analysis.hql) provides interactive summaries, while [`data_exports.hql`](data_exports.hql) writes five analysis datasets under `/PBDM_Prj/outputs/`.

The HQL layer covers:

- gender and age-group distributions;
- device-use summaries;
- high-engagement class balance;
- engagement by demographic and device group;
- age-level engagement summaries; and
- the highest-engagement records.

### 4. Visual analysis

[`post_hive_predictive_analysis/viz.R`](post_hive_predictive_analysis/viz.R) generates age, engagement, gender, device, friend-count, and age-engagement figures in [`PA_outputs/viz/`](PA_outputs/viz/).

### 5. Predictive comparison

[`post_hive_predictive_analysis/ml.R`](post_hive_predictive_analysis/ml.R) uses a seeded random 70/30 split:

| Model | Predictors | Decision rule |
|---|---|---|
| Logistic regression | age, gender, device, tenure, friend count, friendships initiated | probability >= 0.40 |
| Decision tree | age, gender, device, tenure, friend count | rpart class prediction |

The models use the same train/test rows, although the predictor sets are not identical because the tree excludes `friendships_initiated`.

## Results

### Test-set model comparison

The test partition contains 28,195 records. Metrics are calculated with high engagement as the positive class.

| Model | Threshold | Accuracy | Precision | Recall |
|---|---:|---:|---:|---:|
| Logistic regression | 0.40 | 0.8081 | 0.6230 | 0.5654 |
| Decision tree | Class prediction | 0.8178 | 0.6846 | 0.4870 |

The decision tree improves accuracy by 0.97 percentage points and precision by 6.16 points, but recall falls by 7.84 points. It is therefore more conservative about identifying the positive class. Because 74.93% of records are negative, accuracy should not be interpreted without precision and recall.

![Logistic regression and decision-tree test metrics](assets/model_performance_comparison.png)

### Logistic-regression threshold sensitivity

Lower thresholds recover more high-engagement records but create more false positives. Increasing the threshold from 0.20 to 0.60 raises precision from 0.448 to 0.780 while reducing recall from 0.838 to 0.246.

![Logistic-regression threshold sensitivity](assets/logistic_threshold_tradeoff.png)

The plotted values come from [`PA_outputs/ml/05_threshold_tuning_results.csv`](PA_outputs/ml/05_threshold_tuning_results.csv) and [`PA_outputs/ml/09_model_comparison_metrics.csv`](PA_outputs/ml/09_model_comparison_metrics.csv). Figures can be regenerated with [`scripts/generate_readme_figures.R`](scripts/generate_readme_figures.R).

### Confusion matrices

| Model | True negative | False positive | False negative | True positive |
|---|---:|---:|---:|---:|
| Logistic regression | 18,847 | 2,383 | 3,027 | 3,938 |
| Decision tree | 19,667 | 1,563 | 3,573 | 3,392 |

## Data-quality note on the historical Hive exports

The committed files under [`hive_outputs/txt_files/`](hive_outputs/txt_files/) sum to 187,970 rows, exactly twice the validated preprocessed row count of 93,985. This indicates that the Hive table was loaded twice before those historical exports were captured.

- Percentages and group averages remain consistent because every row appears to have been duplicated uniformly.
- Historical absolute counts from those text files should not be cited as dataset counts.
- The new [`hive_setup.hql`](hive_setup.hql) drops and recreates the table and uses `LOAD DATA ... OVERWRITE INTO TABLE` to prevent repeat-load inflation.
- Regenerate the Hive exports before treating the distributed-output directory as validated evidence.

## Reproduction

Run commands from the repository root.

### Local R workflow

Install the required R packages once:

```r
install.packages(c("tidyverse", "gridExtra", "broom", "rpart"))
```

Generate the analysis artifacts:

```bash
Rscript pre_processing_before_hive/EDA.R
Rscript pre_processing_before_hive/Pre_Processing.R
Rscript post_hive_predictive_analysis/viz.R
Rscript post_hive_predictive_analysis/ml.R
Rscript scripts/generate_readme_figures.R
```

The scripts now use paths relative to the current working directory rather than machine-specific `/Users/...` paths.

### Hortonworks/HDFS/Hive workflow

The following assumes the historical sandbox layout used by the project:

```bash
hdfs dfs -mkdir -p /PBDM_Prj/Data
hdfs dfs -mkdir -p /PBDM_Prj/scripts
hdfs dfs -put -f facebook_preprocessed.csv /PBDM_Prj/Data/facebook_preprocessed.csv
hdfs dfs -put -f hive_setup.hql /PBDM_Prj/scripts/hive_setup.hql
hdfs dfs -put -f data_analysis.hql /PBDM_Prj/scripts/data_analysis.hql
hdfs dfs -put -f data_exports.hql /PBDM_Prj/scripts/data_exports.hql
```

Execute the table setup, console analysis, and HDFS exports:

```bash
hdfs dfs -cat /PBDM_Prj/scripts/hive_setup.hql | hive
hdfs dfs -cat /PBDM_Prj/scripts/data_analysis.hql | hive | tee data_analysis.out
hdfs dfs -cat /PBDM_Prj/scripts/data_exports.hql | hive
hdfs dfs -ls /PBDM_Prj/outputs
```

The earlier VM document is preserved as a historical reference at [`docs/legacy_hortonworks_vm_execution_guide.pdf`](docs/legacy_hortonworks_vm_execution_guide.pdf). It refers to the outdated filename `preprocessed_ds.csv` and assumes that export statements are contained in `data_analysis.hql`; use the corrected commands above instead.

## Repository structure

```text
├── pseudo_facebook.csv                  # Raw educational dataset
├── facebook_preprocessed.csv            # Cleaned and engineered dataset
├── pre_processing_before_hive/          # EDA and preprocessing R scripts
├── hive_setup.hql                       # Repeat-safe Hive database/table setup
├── data_analysis.hql                    # Interactive Hive analysis queries
├── data_exports.hql                     # HDFS result exports
├── post_hive_predictive_analysis/       # Visualisation and modelling scripts
├── eda_outputs/                         # EDA summaries and figures
├── PA_outputs/                          # Visual and model outputs
├── hive_outputs/                        # Historical Hive outputs and screenshots
├── assets/                              # README figures
├── scripts/                             # README-figure generation
└── docs/                                # Historical VM guide
```

## Validity and limitations

- The 70/30 split is random but not stratified.
- Threshold sensitivity is evaluated on the same test set used for reported performance; it should be moved to a validation set or cross-validation loop.
- The two models do not use exactly the same predictor set.
- F1 score, ROC-AUC, calibration, confidence intervals, and repeated-split variability are not reported.
- Coefficient magnitudes are not directly comparable across predictors with different scales; the feature-importance image should be treated cautiously.
- The engagement formula contains redundant components, as described above.
- The data are educational pseudo-data and should not be generalized to current Facebook users or production behaviour.
- The Hortonworks/Hive workflow is legacy infrastructure and may require adaptation for current Hadoop distributions.

## Recommended methodological improvements

1. Correct and version the engagement definition, then regenerate all derived outputs.
2. Use a stratified train/validation/test design or nested cross-validation.
3. Tune the logistic threshold and tree complexity only on training/validation data.
4. Compare models with identical features and add F1, balanced accuracy, ROC-AUC, and PR-AUC.
5. Report uncertainty across repeated splits or resampling folds.
6. Add a modern containerized Hadoop or Spark alternative and automated data-quality tests.

## Author

**Goutham SDS Kodali**

- [LinkedIn](https://www.linkedin.com/in/sds-kodali/)
- [GitHub](https://github.com/goutham-1902)

## License

The original code and documentation are licensed under the [MIT License](LICENSE). The bundled dataset and third-party platform names are excluded from that software license; see [`DATA_NOTICE.md`](DATA_NOTICE.md).

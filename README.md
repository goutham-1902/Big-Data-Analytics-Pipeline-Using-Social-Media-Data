Big-Data-Analytics-Pipeline-Using-Social-Media-Data
===================================================

An end-to-end Big Data analytics pipeline built on a Facebook-like user activity dataset. This project covers the full workflow: EDA, preprocessing, HDFS ingestion, Hive analytics (HQL), and visualisation with lightweight ML in R.

**Project Overview**

This project demonstrates a complete Big Data pipeline using Hadoop (HDFS), Apache Hive, and R for:

*   Data exploration and quality checks (EDA)
    
*   Preprocessing and feature engineering (engagement score, age groups, device categories)
    
*   Scalable querying with Hive (SQL-like analytics at scale)
    
*   Visualisation and predictive modeling (high-engagement prediction)
    

The dataset used is a pseudo-Facebook dataset with ~94,000 user records and multiple engagement metrics.

**Tech Stack**

*   Hadoop (HDFS): Hortonworks Sandbox
    
*   Apache Hive: Data warehousing and HQL
    
*   R: ggplot2, dplyr, and ML via caret/tidymodels
    
*   Hive CLI / Ambari File View: Ingestion and execution
    

**Dataset**

Input file (raw): pseudo\_facebook.csvKey signals include demographics, engagement, and device-based metrics (e.g., likes, mobile likes, web likes, friend count, tenure).

**During preprocessing, we derive:**

*   engagement score: Sum of likes/interactions
    
*   age\_group: Binned age categories
    
*   device: Simplified device categories
    
*   high\_engagement: Label based on the 75th percentile threshold
    

**Pipeline Methodology**

1.  Exploratory Data Analysis (R)EDA outputs are auto-saved as plots and summaries, including:
    

*   Missing values and summary stats
    
*   Group-by gender/age bands
    
*   Correlation heatmaps and distribution plots
    

2.Data Preprocessing + Feature Engineering (R) Steps include:

*   Removing missing-value rows
    
*   Creating the engagement score and age groups
    
*   Generating high engagement labels
    
*   Exporting cleaned dataset to: preprocessed\_ds.csv
    

1.  HDFS Ingestion (Ambari File View)
    

**HDFS directory layout:**

/PBDM\_Prj/├── Data/ (contains preprocessed\_ds.csv)├── scripts/ (contains data\_analysis.hql)└── outputs/ (contains query results)

1.  Hive Table Creation + LoadingHive DB and table creation are performed in Hive CLI:
    

*   Database: bigdata\_prj
    
*   Table: fb\_users
    
*   Load Path: /PBDM\_Prj/Data/preprocessed\_ds.csv
    

2\. Analytical Querying (Hive / HQL Script) The script data\_analysis.hql computes:

*   Gender and age group distribution
    
*   Device usage patterns
    
*   Engagement vs demographics
    
*   Top highly engaged users
    

**Execution command:**hdfs dfs -cat /PBDM\_Prj/scripts/data\_analysis.hql | hive | tee output.txt

1.  Visualization & Predictive Modeling (R)
    

*   Visualizations: Donut charts, engagement histograms, and boxplots.
    
*   Predictive Modeling: Logistic regression for predicting high\_engagement using metrics like friend count, likes, and tenure.
    

**Key Insights**

*   Younger age groups (13–30) dominate the dataset in terms of volume and engagement.
    
*   Mobile-only usage is the most dominant form of interaction.
    
*   Engagement correlates positively with friend count, though the relationship is non-linear.
    
*   Logistic regression highlights friend count and mobile likes as top predictors for high engagement.
    

**How To Run**

1.  R Preprocessing: Place pseudo\_facebook.csv in your data folder and run scripts/preprocess.R to generate preprocessed\_ds.csv.
    
2.  HDFS Upload: Upload the cleaned CSV to /PBDM\_Prj/Data/.
    
3.  Hive Setup: Open Hive CLI, create the bigdata\_prj database, and load the data into the fb\_users table.
    
4.  Analytics: Run the HQL script using the Hive CLI to generate data\_analysis.out.
    
5.  Results: Use scripts/visualize\_hive\_results.R and scripts/model\_high\_engagement.R for final outputs.
    

**Future Improvements**

*   Integrate stronger ML models (Random Forest, Gradient Boosting).
    
*   Implement streaming analytics with Kafka and Spark Streaming.
    
*   Develop interactive dashboards using R Shiny or Tableau.
    
*   Expand to a multi-node Hadoop deployment for scalability testing.
    

**License**

This project is licensed under the MIT License.

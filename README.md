# E-Commerce Customer Churn & RFM Segmentation Engine

**Live Interactive Dashboard:** [View Report](https://github.io)

## Overview
An end-to-end data analytics and machine learning pipeline built using **SQL**, **R**, and **HTML5/CSS3**. Over 540,000 raw retail transactions (UCI Online Retail II dataset) were cleaned and aggregated into Recency, Frequency, and Monetary (RFM) customer profiles to segment buyers and predict 90-day customer churn.

## Tech Stack
* **Data Engineering:** SQL (SQLite, CTEs, Window Functions `NTILE`, Date/Aggregation Queries)
* **Statistical Modeling & ML:** R (K-Means Clustering, Binomial Logistic Regression, Stratified 80/20 Split)
* **Reporting & Visualization:** R Base Graphics, HTML5, CSS3, GitHub Pages

## Key Results
* **Customers Analyzed:** 4,338 unique customers (33.4% overall churn rate at >90 days inactivity)
* **Customer Segmentation:** Identified 4 distinct behavioral tiers—ranging from 13 high-volume VIP buyers (£127k avg spend, 0% churn) to 3,060 core retail shoppers (12.5% churn).
* **Churn Classifier Performance:** Achieved **89.7% test accuracy** and **0.893 ROC-AUC** while preventing target leakage by excluding raw recency from predictors.

## Repository Structure
* `01_sql_pipeline.R` — Ingests raw transaction data into SQLite and executes SQL queries to compute RFM scores and churn labels.
* `02_build_report.R` — Runs K-Means clustering, trains the Logistic Regression churn model, generates plots, and compiles `index.html`.
* `customer_rfm.csv` — Engineered customer-level RFM dataset (4,338 rows).
* `index.html` & `styles.css` — Styled executive summary report hosted via GitHub Pages.
*

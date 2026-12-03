# Run this line once in the terminal if you don't have these packages:
# install.packages(c("readxl", "DBI", "RSQLite", "readr"))

library(readxl)
library(DBI)
library(RSQLite)
library(readr)

# 1. Read the Year 2010-2011 sheet directly from your Excel file
print("Reading Excel file... (this takes ~10 seconds)")
raw_data <- read_excel("online_retail_II.xlsx", sheet = "Year 2010-2011")

# Convert InvoiceDate to standard YYYY-MM-DD text so SQL handles it cleanly
raw_data$InvoiceDate <- format(as.POSIXct(raw_data$InvoiceDate), "%Y-%m-%d")

# 2. Load into a local SQLite database
con <- dbConnect(RSQLite::SQLite(), "retail.db")
dbWriteTable(con, "raw_retail_data", raw_data, overwrite = TRUE)

# 3. Clean transactions using SQL
dbExecute(con, "DROP VIEW IF EXISTS clean_transactions;")
dbExecute(con, "
CREATE VIEW clean_transactions AS
SELECT 
    `Customer ID` AS CustomerID,
    Invoice AS InvoiceNo,
    InvoiceDate AS order_date,
    (Quantity * Price) AS total_spend
FROM raw_retail_data
WHERE `Customer ID` IS NOT NULL 
  AND Quantity > 0 
  AND Price > 0;
")

# 4. Run RFM + Churn SQL Query (CTEs + Window Functions)
rfm_query <- "
WITH max_date AS (
    SELECT MAX(order_date) AS snapshot_date FROM clean_transactions
),
rfm_base AS (
    SELECT 
        c.CustomerID,
        CAST(julianday((SELECT snapshot_date FROM max_date)) - julianday(MAX(c.order_date)) AS INTEGER) AS recency_days,
        COUNT(DISTINCT c.InvoiceNo) AS frequency,
        ROUND(SUM(c.total_spend), 2) AS monetary_value,
        ROUND(AVG(c.total_spend), 2) AS avg_order_value
    FROM clean_transactions c
    GROUP BY c.CustomerID
)
SELECT 
    *,
    NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
    NTILE(4) OVER (ORDER BY frequency ASC) AS f_score,
    NTILE(4) OVER (ORDER BY monetary_value ASC) AS m_score,
    CASE WHEN recency_days > 90 THEN 1 ELSE 0 END AS is_churned
FROM rfm_base;
"

customer_rfm <- dbGetQuery(con, rfm_query)
write_csv(customer_rfm, "customer_rfm.csv")
dbDisconnect(con)

print(paste("Success! Engineered RFM features for", nrow(customer_rfm), "customers."))
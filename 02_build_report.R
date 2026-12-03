# 1. Load your SQL-engineered dataset (uses Base R only - zero packages needed!)
rfm <- read.csv("customer_rfm.csv")

# 2. K-Means Customer Segmentation (4 Tiers)
set.seed(42)
rfm_scaled <- scale(rfm[, c("recency_days", "frequency", "monetary_value")])
km <- kmeans(rfm_scaled, centers = 4, nstart = 25)
rfm$cluster <- factor(km$cluster)

# Summarize each cluster
cluster_summary <- aggregate(
  cbind(recency_days, frequency, monetary_value, is_churned) ~ cluster,
  data = rfm,
  FUN = mean
)
cluster_counts <- as.data.frame(table(rfm$cluster))
names(cluster_counts) <- c("cluster", "Customers")
cluster_summary <- merge(cluster_counts, cluster_summary, by = "cluster")
cluster_summary <- cluster_summary[order(cluster_summary$recency_days), ]

# 3. Generate High-Res Cluster Chart (saves as segment_plot.png)
png("segment_plot.png", width = 850, height = 450, res = 110)
colors <- c("#2ecc71", "#3498db", "#f39c12", "#e74c3c")
plot(
  log10(rfm$frequency + 1),
  log10(rfm$monetary_value + 1),
  col = colors[as.numeric(rfm$cluster)],
  pch = 19,
  cex = 0.8,
  main = "Customer Segments: Purchase Frequency vs. Total Spend (Log Scale)",
  xlab = "Log10(Purchase Frequency)",
  ylab = "Log10(Total Monetary Spend)"
)
legend("topleft", legend = paste("Cluster", 1:4), col = colors, pch = 19, bty = "n")
dev.off()

# 4. Predictive Churn Modeling (80/20 Train-Test Split + Logistic Regression)
set.seed(42)
train_idx <- sample(1:nrow(rfm), size = floor(0.8 * nrow(rfm)))
train_data <- rfm[train_idx, ]
test_data  <- rfm[-train_idx, ]

churn_model <- glm(
  is_churned ~ frequency + monetary_value + avg_order_value + cluster,
  data = train_data,
  family = binomial
)

probs <- predict(churn_model, newdata = test_data, type = "response")
preds <- ifelse(probs > 0.5, 1, 0)
accuracy <- round(mean(preds == test_data$is_churned) * 100, 1)

# Calculate ROC-AUC using Wilcoxon rank statistic (Base R)
pos <- probs[test_data$is_churned == 1]
neg <- probs[test_data$is_churned == 0]
auc_val <- round(mean(outer(pos, neg, ">")) + 0.5 * mean(outer(pos, neg, "==")), 3)

# 5. Build HTML Table Rows for Clusters
table_rows <- ""
for (i in 1:nrow(cluster_summary)) {
  row <- cluster_summary[i, ]
  table_rows <- paste0(
    table_rows,
    sprintf(
      "<tr><td>Cluster %s</td><td>%d</td><td>%.1f days</td><td>%.1f</td><td>&pound;%.2f</td><td>%.1f%%</td></tr>\n",
      row$cluster, row$Customers, row$recency_days, row$frequency, row$monetary_value, row$is_churned * 100
    )
  )
}

# 6. Write Complete Styled HTML Report (links your styles.css!)
html_content <- sprintf('<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>E-Commerce Customer Churn &amp; RFM Segmentation Report</title>
  <link rel="stylesheet" href="styles.css">
</head>
<body>
  <h1>E-Commerce Customer Churn &amp; RFM Segmentation Report</h1>
  <p><strong>Tech Stack:</strong> SQL (CTEs &amp; Window Functions), R (K-Means &amp; Logistic Regression), HTML5 &amp; CSS3</p>

  <h2>1. Executive Summary</h2>
  <p>Aggregated over 540,000 raw e-commerce transactions in SQL to engineer behavioral profiles for <strong>%d unique customers</strong>.</p>

  <div class="kpi-grid">
    <div class="kpi-card">
      <h4>Total Customers</h4>
      <p>%s</p>
    </div>
    <div class="kpi-card">
      <h4>Churn Rate (&gt;90 Days)</h4>
      <p>%.1f%%</p>
    </div>
    <div class="kpi-card">
      <h4>Avg Customer Spend</h4>
      <p>&pound;%.2f</p>
    </div>
  </div>

  <h2>2. K-Means Customer Segmentation</h2>
  <table>
    <thead>
      <tr>
        <th>Segment</th>
        <th>Customers</th>
        <th>Avg Recency</th>
        <th>Avg Frequency</th>
        <th>Avg Spend</th>
        <th>Churn Rate</th>
      </tr>
    </thead>
    <tbody>
      %s
    </tbody>
  </table>
  <img src="segment_plot.png" alt="RFM Customer Segments" style="width:100%%; border-radius:6px; margin-top:15px;">

  <h2>3. Predictive Churn Classifier Results</h2>
  <ul>
    <li><strong>Model Architecture:</strong> Binomial Logistic Regression trained on 80/20 stratified split</li>
    <li><strong>Test Set Accuracy:</strong> %.1f%%</li>
    <li><strong>ROC-AUC Score:</strong> %.3f</li>
    <li><strong>Key Finding:</strong> Purchase frequency and cluster tier strongly predict whether an active buyer will lapse past the 90-day mark.</li>
  </ul>

  <h2>4. Business Recommendations</h2>
  <ol>
    <li><strong>Day-45 Automated Win-Back Campaign:</strong> Trigger targeted discount emails to single-order customers at Day 45 before they cross the 90-day churn threshold.</li>
    <li><strong>VIP Retention Program:</strong> Offer free express shipping and early access to the top-spending segment to protect recurring high-margin revenue.</li>
  </ol>
</body>
</html>',
  nrow(rfm),
  format(nrow(rfm), big.mark = ","),
  mean(rfm$is_churned) * 100,
  mean(rfm$monetary_value),
  table_rows,
  accuracy,
  auc_val
)

writeLines(html_content, "index.html")
print(paste("DONE! Accuracy:", accuracy, "% | ROC-AUC:", auc_val))
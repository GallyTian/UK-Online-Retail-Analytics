# Methodology — UK Online Retail Customer Analytics

## Overview

This document describes the analytical methodology used in the UK Online Retail customer behavior analysis. The full pipeline consists of 6 stages: Data Cleaning → EDA → Geographic Analysis → RFM Segmentation → Market Basket Analysis → Statistical Modeling.

---

## 1. Data Cleaning

**Objective**: Produce a clean, analysis-ready dataset from raw transaction records.

### Pipeline Steps

| Step | Action | Rationale |
|------|--------|-----------|
| C1 | Drop records with missing `CustomerID` | Cannot attribute transactions to specific customers; ~25% data loss but necessary for customer-level analysis |
| C2 | Drop cancelled orders (InvoiceNo prefix "C") | Cancellations do not represent actual purchases |
| C3 | Drop returns (Quantity < 0) | Returns are reverse transactions, not purchases |
| C4 | Drop zero/negative `UnitPrice` | Invalid pricing data |
| C5 | Winsorize `Quantity` and `UnitPrice` at 99th percentile | Controls extreme outliers without discarding observations |
| C6 | Re-label invalid countries | "Unspecified" and "European Community" → "Other/Unknown" |

**Retention**: ~73.3% of raw records preserved after cleaning.

---

## 2. Exploratory Data Analysis (EDA)

**Objective**: Understand data distributions, identify patterns, and surface anomalies before formal modeling.

### Techniques

- **Distribution Analysis**: Histogram + Kernel Density Estimation (KDE) + Empirical Cumulative Distribution Function (ECDF)
- **Temporal Decomposition**: Daily revenue with 7-day moving average, day-of-week aggregation, monthly trends, hourly patterns
- **Product Ranking**: Top-N products by revenue

**Key Finding**: Transaction amounts are heavily right-skewed (median £11.80, mean £19.27), necessitating log-transformation for normality assumptions.

---

## 3. Geographic Analysis

**Objective**: Segment international markets by value and customer base to inform expansion strategy.

### Techniques

- **Country Aggregation**: Revenue, orders, customers, products, AOV, ACV per country
- **Quadrant Classification**: Markets classified by Revenue (High/Low) × Customer Count (High/Low)
- **Choropleth + Bubble Map**: `sf` + `rnaturalearth` for country borders, `ggrepel` for labels, `ggnewscale` for dual fill scales

**Quadrant Interpretation**:
- **Stars** (High Rev, High Cust): Core growth markets → invest
- **Cash Cows** (High Rev, Low Cust): B2B/wholesale → nurture relationships
- **Potential** (Low Rev, High Cust): Under-monetized → increase AOV
- **Dogs** (Low Rev, Low Cust): Minimal priority → organic growth only

---

## 4. RFM Segmentation

**Objective**: Quantify customer value along three behavioral dimensions.

### Dimensions

| Dimension | Definition | Business Meaning |
|-----------|-----------|------------------|
| **Recency** | Days since last purchase | Engagement freshness — lower is better |
| **Frequency** | Number of distinct invoices | Purchase loyalty — higher is better |
| **Monetary** | Total spending (£) | Revenue contribution — higher is better |

### High-Value Classification

Customers in the **top 25% by Monetary** are labeled "High Value" (binary target for logistic regression). This threshold follows the Pareto principle: the top quartile accounts for ~73% of total revenue.

---

## 5. Market Basket Analysis

**Objective**: Discover product pairs frequently purchased together for cross-sell recommendations.

### Approach

- Focus on Top 50 SKUs by transaction count (to ensure sufficient co-occurrence)
- Enumerate all 2-combinations of products within each invoice
- Rank pairs by co-occurrence frequency

**Interpretation**: High co-occurrence pairs suggest complementary products suitable for bundling or cross-sell placement.

---

## 6. Statistical Modeling

**Objective**: Build a predictive model to identify high-value customers based on observable behavioral features.

### Model Specification

- **Type**: Binary Logistic Regression (GLM with binomial family and logit link)
- **Target**: `IsHighValue` (1 = Monetary > 75th percentile)
- **Predictors** (all standardized):
  - $R_i$: Recency (standardized)
  - $F_i$: Frequency (standardized)
  - $A_i$: Average Basket (standardized)
  - $U_i$: Unique Products (standardized)
  - $\text{UK}_i$: UK indicator (binary)

### Model Selection

- **Method**: Bidirectional stepwise selection via AIC (`MASS::stepAIC`)
- **Criterion**: $\text{AIC} = -2\ln\hat{L} + 2k$
- **Result**: All 5 predictors retained — each contributes independent predictive power

### Evaluation Metrics

- **Pseudo R²** (McFadden): $R^2_{\text{McFadden}} = 1 - \frac{\ln\hat{L}_{\text{model}}}{\ln\hat{L}_{\text{null}}}$
- **Accuracy / Sensitivity / Specificity**: Derived from confusion matrix at 0.5 probability threshold
- **Odds Ratios**: $\text{OR}_j = e^{\beta_j}$ — interpreted as the multiplicative change in odds of being high-value per 1 SD increase in predictor $j$

---

## 7. Reproducibility

- **Language**: R ≥ 4.0
- **Key Packages**: tidyverse, ggplot2, MASS, sf, kableExtra (full list in reports)
- **Data**: UCI Online Retail Dataset (public, included in `data/raw/`)
- **Source**: Full R Markdown reports in `reports/en/` and `reports/cn/`
- **Reusable Functions**: Extracted to `src/R/`

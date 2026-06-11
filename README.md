# UK Online Retail — Customer Analytics Report

**UK Online Retail 全链路零售客户行为分析**

[![R](https://img.shields.io/badge/R-%E2%89%A5%204.0-blue?logo=r)](https://www.r-project.org/)
[![License](https://img.shields.io/badge/license-MIT-green)](./LICENSE)
[![Status](https://img.shields.io/badge/status-production-brightgreen)]()

> A comprehensive end-to-end retail customer behavior analysis based on the **UCI Online Retail Dataset** (541,909 transactions, 38 countries).
> Covers: data cleaning → EDA → geographic analysis → RFM segmentation → market basket analysis → statistical modeling (logistic regression + stepAIC).

---

## Table of Contents

- [Project Structure](#project-structure)
- [Design Philosophy](#design-philosophy)
- [Quick Start](#quick-start)
- [Three Ways to Run](#three-ways-to-run)
- [Analysis Pipeline](#analysis-pipeline)
- [Key Findings](#key-findings)
- [Output Files](#output-files)
- [Reusable Function Library](#reusable-function-library)
- [Tech Stack](#tech-stack)
- [Data Source](#data-source)
- [Documentation](#documentation)
- [Reproducibility](#reproducibility)
- [FAQ](#faq)

---

## Project Structure

```
UK-Online-Retail-Analytics/
│
├── README.md                              # ← You are here
├── .gitignore                             # Git ignore rules (HTML outputs, temp files)
├── Makefile                               # Build automation (make / make en / make analysis)
├── UK-Online-Retail-Analytics.Rproj       # RStudio project file
│
├── analysis.R                             # ⭐ Standalone full-pipeline R script
├── run.R                                  # Rmd → HTML render orchestrator
│
├── data/
│   ├── raw/
│   │   └── data.csv                       # Original dataset (read-only, 45.6 MB)
│   └── processed/                         # Cleaned intermediates (.gitkeep)
│
├── src/
│   └── R/                                 # Reusable R function library
│       ├── theme_retail.R                 #   ggplot2 theme + brand colour palette
│       ├── clean_data.R                   #   6-step cleaning pipeline with audit trail
│       ├── build_rfm.R                    #   RFM table builder
│       ├── fit_model.R                    #   GLM + stepAIC + odds ratio extraction
│       └── utils.R                        #   Formatters, aggregators, helpers
│
├── reports/
│   ├── cn/
│   │   └── retail_analysis_cn.Rmd         # 中文版报告源码
│   ├── en/
│   │   └── retail_analysis_en.Rmd         # English report source
│   └── output/                            # Rendered HTML (.gitkeep)
│
├── output/
│   ├── figures/                           # PNG figures from analysis.R (10 files)
│   └── tables/                            # CSV tables from analysis.R (6 files)
│
├── docs/
│   ├── methodology.md                     # Full methodology (7 chapters)
│   └── data_dictionary.md                 # Variable definitions & data quality notes
│
└── .claude/                               # Claude Code workspace config
```

---

## Design Philosophy

This project follows three principles that distinguish an **enterprise-grade** data project from a one-off analysis script:

| Principle | How It's Applied |
|-----------|------------------|
| **Separation of Concerns** | Data (`data/`), source code (`src/R/`), reports (`reports/`), and outputs (`output/`) live in independent directories. Changing a ggplot theme doesn't risk breaking the data pipeline. |
| **Raw Data is Immutable** | `data/raw/` is read-only. All cleaning produces derived files in `data/processed/` (git-ignored). Reproducibility starts from the raw source. |
| **Don't Repeat Yourself (DRY)** | Core logic is extracted from Rmd files into `src/R/` functions. Both `analysis.R` and both Rmd reports call the same `clean_retail_data()`, `build_rfm()`, `fit_highvalue_model()` — one source of truth. |

**Data flow through the project:**

```
data/raw/data.csv
      │
      ▼
src/R/clean_data.R     ───→  data/processed/ (optional cache)
      │
      ▼
src/R/build_rfm.R
      │
      ├──→  src/R/fit_model.R  ───→  output/figures/ + output/tables/
      │
      └──→  reports/cn/*.Rmd   ───→  reports/output/*.html
            reports/en/*.Rmd
```

---

## Quick Start

### Prerequisites

| Requirement | Version / Notes |
|-------------|-----------------|
| **R** | ≥ 4.0 |
| **RStudio** | Recommended but optional (command-line works fine) |
| **GNU Make** | Optional — only needed for `make` commands |

### 1. Clone & Data

```bash
git clone <repo-url>
cd UK-Online-Retail-Analytics
```

Ensure `data/raw/data.csv` exists (45.6 MB — distributed with the repo or downloaded from [UCI](https://archive.ics.uci.edu/dataset/352/online+retail)).

### 2. Install Dependencies

```r
install.packages(c(
  "tidyverse", "ggplot2", "dplyr", "cowplot", "gridExtra",
  "knitr", "kableExtra", "scales", "corrplot", "viridis",
  "MASS", "sf", "rnaturalearth", "rnaturalearthdata",
  "ggrepel", "ggnewscale", "maps"
))
```

### 3. Run

```bash
# Option A: Generate all figures + tables (fastest, no HTML report)
Rscript analysis.R

# Option B: Render both CN + EN HTML reports
Rscript run.R

# Option C: Just the English report
Rscript run.R en
```

---

## Three Ways to Run

### Way 1: `analysis.R` — Full Pipeline (Recommended for Analysts)

```bash
Rscript analysis.R
# or
make analysis
```

Runs the complete data pipeline end-to-end:

| Stage | What It Does |
|-------|-------------|
| `[1/8]` | Loads all 14 R packages |
| `[2/8]` | Reads raw CSV (ISO-8859-1 encoding) |
| `[3/8]` | 6-step cleaning pipeline with audit log |
| `[4/8]` | EDA — amount distribution, top products, temporal patterns |
| `[5/8]` | Geographic analysis — country ranking, European bubble map |
| `[6/8]` | Customer analysis — RFM segmentation, market basket pairs |
| `[7/8]` | Statistical modelling — correlation matrix, GLM, stepAIC, odds ratios |
| `[8/8]` | Exports 10 PNG figures + 6 CSV tables + summary |

**Output**: `output/figures/` (10 `.png`) + `output/tables/` (6 `.csv` + summary)

### Way 2: `run.R` — Render Reports (Recommended for Presenting)

```bash
Rscript run.R          # Both languages
Rscript run.R en       # English only
Rscript run.R cn       # Chinese only
# or
make                   # Both
make en                # English only
```

Knitr renders the `.Rmd` files into self-contained HTML reports with embedded figures, styled tables, and interactive TOC.

**Output**: `reports/output/retail_analysis_{en,cn}.html`

### Way 3: RStudio — Interactive Development

1. Open `UK-Online-Retail-Analytics.Rproj` in RStudio
2. Open `reports/en/retail_analysis_en.Rmd` (or `cn/`)
3. Click **Knit** or run chunks interactively with `Ctrl+Enter`

> **Note**: Both `.Rmd` files reference data via relative path `../../data/raw/data.csv`. The `.Rproj` file ensures the working directory is always the project root, so all paths resolve correctly regardless of which Rmd you open.

---

## Analysis Pipeline

| # | Stage | Method | Key Metric / Output |
|---|-------|--------|---------------------|
| 1 | **Data Cleaning** | 6-step pipeline (NA removal → cancel filter → return filter → price filter → outlier capping → country relabel) | 397K clean rows (73.3% retention) |
| 2 | **EDA** | Histogram + KDE + ECDF, top-N ranking, temporal aggregation | Median £11.80, Thursday peak (20%), November top month |
| 3 | **Geographic** | Country aggregation, quadrant matrix, choropleth + bubble map | UK 87.7% revenue; NL/DE/FR = Stars quadrant |
| 4 | **RFM** | Recency / Frequency / Monetary with 75th-percentile cutoff | Top 25% customers → 72.9% revenue (26.8× avg spend) |
| 5 | **Market Basket** | Pairwise co-occurrence of Top 50 SKUs | Top 15 cross-sell bundles identified |
| 6 | **Statistical Modelling** | Binomial GLM (logit) + bidirectional stepAIC + odds ratios | Frequency OR > 7,000×; Pseudo R² ≈ 0.35 |

For a detailed walkthrough of each step, see [`docs/methodology.md`](docs/methodology.md).

---

## Key Findings

### 1. High-Value Customer Concentration (Pareto Effect)

> **1,085 customers (25%) contribute 72.9% of revenue.** Average HV customer spends **26.8×** more than a regular customer. `Frequency` (purchase count) is the single strongest predictor — each +1 SD increases the odds of being high-value by **7,000×**.

💡 *Action*: VIP loyalty program + automatic retention trigger at Recency > 30 days.

### 2. Basket Size Upside

> Median transaction is only **£11.80**; 90% are ≤ £72. `AvgBasket` is the second-strongest predictor (OR ≈ 20× per SD).

💡 *Action*: Threshold discounts (£50/£100 tiers) + product bundles based on co-purchase data.

### 3. Geographic Quadrant Strategy

| Quadrant | Markets | Strategy |
|----------|---------|----------|
| ⭐ **Stars** (High Rev × High Cust) | Netherlands, Germany, France | Invest — localised ads, landing pages |
| 💰 **Cash Cow** (High Rev × Low Cust) | EIRE (3 customers, £236K) | B2B outreach — these are likely wholesalers |
| 🌱 **Potential** (Low Rev × High Cust) | Belgium, Switzerland, Spain | Lift AOV — premium product recommendations |
| 🐾 **Dogs** (Low Rev × Low Cust) | Portugal, Norway, Finland | Organic only — no additional investment |

### 4. Seasonal Rhythm

> **November = peak revenue month** (Christmas lead-in). **Thursday = peak day** (≈20% of weekly revenue). Transaction volume spikes at 12:00 UTC (lunch-break browsing).

💡 *Action*: Christmas campaign from mid-October. "Thankful Thursday" weekly flash sale. January clearance to smooth the post-holiday trough.

### 5. Cross-Category Stickiness

> `UniqueProducts` (purchase breadth) has a positive but modest effect (OR = 1.8). However, it's a **leading indicator of retention** — the more categories a customer buys, the stickier they become.

💡 *Action*: Onboarding sequence targeting ≥3 categories within 30 days of first purchase. Cross-category recommendation emails after 3 same-category purchases.

---

## Output Files

After running `Rscript analysis.R`, you'll find:

### `output/figures/` (10 files)

| File | Content |
|------|---------|
| `01_transaction_distribution.png` | Histogram + density + ECDF of transaction amounts |
| `02_top_products.png` | Top 15 products by revenue (horizontal bar) |
| `03_temporal_patterns.png` | 4-panel: daily MA7, day-of-week, monthly, hourly |
| `04_non_uk_markets.png` | Top 12 non-UK countries by revenue |
| `05_europe_market_matrix.png` | Choropleth + bubble quadrant map |
| `06_rfm_scatter.png` | Recency vs Monetary + Frequency vs Monetary |
| `07_basket_pairs.png` | Top 15 co-purchased product pairs |
| `08_correlation_matrix.png` | Feature correlation heatmap |
| `09_odds_ratios.png` | Odds ratios with 95% CI bars |
| `10_model_performance.png` | Predicted probability density by customer type |

### `output/tables/` (6 files)

| File | Content |
|------|---------|
| `cleaning_audit.csv` | Step-by-step row counts through the cleaning pipeline |
| `top10_countries.csv` | Revenue, customers, AOV, ACV per country |
| `rfm_segmentation.csv` | Full RFM table for all 4,338 customers |
| `basket_top_pairs.csv` | Top 15 product pairs with co-occurrence counts |
| `model_comparison.csv` | Baseline vs stepAIC — AIC and Pseudo R² |
| `model_coefficients.csv` | β, OR, 95% CI, p-value for each predictor |
| `analysis_summary.csv` | 15 key metrics in a single file |

---

## Reusable Function Library

All core logic lives in `src/R/` and can be sourced independently of the Rmd reports:

```r
# Source all or pick individual files
lapply(list.files("src/R", full.names = TRUE), source)

# ── Run the full pipeline in 5 lines ──
raw   <- read.csv("data/raw/data.csv", encoding = "ISO-8859-1")
cln   <- clean_retail_data(raw)          # → list(df, audit)
rfm   <- build_rfm(cln$df)              # → data.frame with IsHighValue
model <- fit_highvalue_model(rfm)        # → list(baseline, optimal, coef_table, …)

summary(model$optimal)                   # StepAIC-selected GLM
model$coef_table                         # Odds ratios with CIs
```

| Function | File | Returns |
|----------|------|---------|
| `theme_retail()` | `theme_retail.R` | ggplot2 theme object |
| `use_retail_theme()` | `theme_retail.R` | Sets global theme |
| `clean_retail_data(raw)` | `clean_data.R` | `list(df = …, audit = …)` |
| `build_rfm(df)` | `build_rfm.R` | RFM data.frame with `IsHighValue` |
| `fit_highvalue_model(rfm)` | `fit_model.R` | `list(baseline, optimal, coef_table, pseudo_r2)` |
| `fmt_gbp(x)` | `utils.R` | `"£1,234"` formatted string |
| `fmt_pct(x)` | `utils.R` | `"85.7%"` formatted string |
| `aggregate_by_country(df)` | `utils.R` | Country-level summary tibble |
| `classify_market_quadrant(geo)` | `utils.R` | Adds `Quadrant` column |
| `aggregate_daily(df)` | `utils.R` | Daily revenue + 7-day MA |
| `top_products(df, n)` | `utils.R` | Top N products by revenue |

All functions include Roxygen documentation with `@param`, `@return`, and `@examples`.

---

## Tech Stack

| Category | Tool / Package | Purpose |
|----------|---------------|---------|
| **Language** | R ≥ 4.0 | Core computation |
| **IDE** | RStudio | Development & interactive exploration |
| **Data Wrangling** | tidyverse (dplyr, tidyr, stringr, magrittr) | Filter, mutate, group-by, summarise, pipe |
| **Visualization** | ggplot2 | All statistical charts |
| | cowplot, gridExtra | Multi-panel layout (`plot_grid`) |
| | corrplot | Correlation matrix heatmap |
| | viridis, scales | Colour scales, axis formatting |
| **Geospatial** | sf | Vector GIS (spatial joins, CRS transforms) |
| | rnaturalearth, rnaturalearthdata | Country boundary data (1:50M) |
| | ggrepel | Anti-overlap map labels |
| | ggnewscale | Dual fill-scale (`new_scale_fill()`) |
| **Modelling** | stats (glm, confint) | Binomial logistic regression |
| | MASS (stepAIC) | Bidirectional stepwise variable selection |
| **Reporting** | knitr | Rmd → HTML rendering engine |
| | kableExtra | Styled HTML tables |

---

## Data Source

| Attribute | Detail |
|-----------|--------|
| **Dataset** | [UCI Online Retail Dataset](https://archive.ics.uci.edu/dataset/352/online+retail) |
| **Citation** | Dua, D. and Graff, C. (2019). UCI Machine Learning Repository. |
| **Time Range** | 2010-12-01 → 2011-12-09 |
| **Raw Records** | 541,909 transactions |
| **After Cleaning** | ~397,000 transactions (73.3%) |
| **Entities** | 4,338 customers · 3,665 products · 36 countries · 18,532 invoices |
| **Currency** | GBP (£) |
| **Encoding** | ISO-8859-1 (Latin-1) |

See [`docs/data_dictionary.md`](docs/data_dictionary.md) for full variable definitions and data quality notes.

---

## Documentation

| Document | Audience | Content |
|----------|----------|---------|
| [`README.md`](README.md) | Developers & analysts | Setup, usage, project structure |
| [`docs/methodology.md`](docs/methodology.md) | Analysts & stakeholders | Full analytical methodology (7 chapters) |
| [`docs/data_dictionary.md`](docs/data_dictionary.md) | Analysts & data engineers | All variables, derivations, quality notes |
| `reports/en/retail_analysis_en.Rmd` | Business stakeholders | Narrative English report with visualisations |
| `reports/cn/retail_analysis_cn.Rmd` | 业务方 & 中文读者 | 全中文叙事分析报告 |
| [`src/R/*.R`](src/R/) | Developers | Inline Roxygen function documentation |

---

## Reproducibility

This project is **fully reproducible**. Every output — figures, tables, and HTML reports — can be regenerated from `data/raw/data.csv`.

### Checklist for a Clean Run

- [x] `data/raw/data.csv` present
- [x] R ≥ 4.0 with packages installed (see [Quick Start](#quick-start))
- [x] Run `Rscript analysis.R` (pipeline) or `Rscript run.R` (reports)
- [x] All paths are relative — no hard-coded `D:/` or `C:/` paths
- [x] `set.seed()` is not used (no stochastic components); results are deterministic

### On Another Machine

```bash
git clone <repo>
cd UK-Online-Retail-Analytics
Rscript -e 'install.packages(c("tidyverse","ggplot2","dplyr","cowplot","gridExtra","knitr","kableExtra","scales","corrplot","viridis","MASS","sf","rnaturalearth","rnaturalearthdata","ggrepel","ggnewscale","maps"))'
Rscript analysis.R
```

For exact package versions, see the `sessionInfo()` output at the end of any rendered report.

---

## FAQ

### Q: Why two separate Rmd files (CN + EN) instead of one parameterized report?

Two independent files are easier to maintain than a parameterized report with conditional text blocks. The two versions share the same code chunks and data, but differ in every narrative sentence, every chart title, and every table caption. Parameterization at that granularity would make the Rmd unreadable.

### Q: Why not use `renv` for dependency management?

`renv` would add ~200 MB of package binaries to the repo. For a project with 14 widely-available CRAN packages, a simple `install.packages()` list in the README is the pragmatic choice. If the package set grows or version-pinning becomes critical, `renv::init()` can be added at any time.

### Q: What's the difference between `analysis.R` and `run.R`?

| | `analysis.R` | `run.R` |
|---|---|---|
| **Input** | `data/raw/data.csv` | `reports/{cn,en}/*.Rmd` |
| **Output** | 10 PNG + 6 CSV + summary table | 2 self-contained HTML reports |
| **Audience** | Analysts who want data & figures | Stakeholders who want a story |
| **Runtime** | ~2-5 minutes | ~3-6 minutes (includes Rmd rendering) |

### Q: The European map fails to render. What's wrong?

The map requires `sf`, `rnaturalearth`, and `rnaturalearthdata`. On first run, `rnaturalearth` downloads coastline data (~10 MB). Ensure you have an internet connection. If the map still fails, `analysis.R` catches the error gracefully (prints a warning and skips the map — all other outputs are unaffected).

### Q: How do I update the data?

Replace `data/raw/data.csv` with the new file (keep the same column names and encoding). Then re-run `Rscript analysis.R`. All outputs will reflect the new data. The old `data/processed/` cache (if any) should be cleared first: `make clean_all`.

---

## License

This project is licensed under the MIT License — see the [LICENSE](./LICENSE) file for details.

The UCI Online Retail Dataset is publicly available under the [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/) license.

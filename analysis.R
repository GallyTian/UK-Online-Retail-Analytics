#!/usr/bin/env Rscript
# ============================================================================
# UK Online Retail — Full Pipeline Analysis
# ============================================================================
# Run:  Rscript analysis.R
#
# This script executes the complete retail customer behaviour analysis
# pipeline: Setup → Load → Clean → EDA → Geographic → RFM → Basket →
# Statistical Modelling → Output.
#
# All figures are saved to output/figures/ and key tables to output/tables/.
# ============================================================================

# ── 0. Setup ──────────────────────────────────────────────────────────────────
cat("\n===== UK Online Retail — Full Pipeline Analysis =====\n")
start_time <- Sys.time()

proj_root <- getwd()
fig_dir   <- file.path(proj_root, "output", "figures")
tbl_dir   <- file.path(proj_root, "output", "tables")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(tbl_dir, showWarnings = FALSE, recursive = TRUE)

# ── 1. Package Loading ────────────────────────────────────────────────────────
cat("\n[1/8] Loading packages...\n")

required_pkgs <- c(
  "tidyverse", "ggplot2", "dplyr", "tidyr", "stringr",
  "cowplot", "gridExtra", "knitr", "kableExtra",
  "scales", "corrplot", "viridis",
  "MASS", "sf", "rnaturalearth", "rnaturalearthdata",
  "ggrepel", "ggnewscale", "maps"
)

for (pkg in required_pkgs) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop(sprintf("Package '%s' is not installed. Run install.packages('%s')", pkg, pkg))
  }
}

suppressPackageStartupMessages({
  library(tidyverse)
  library(ggplot2)
  library(dplyr)
  library(tidyr)
  library(stringr)
  library(cowplot)
  library(gridExtra)
  library(knitr)
  library(kableExtra)
  library(scales)
  library(corrplot)
  library(viridis)
  library(MASS)
  library(sf)
  library(rnaturalearth)
  library(rnaturalearthdata)
  library(ggrepel)
  library(ggnewscale)
  library(maps)
})

cat("   All packages loaded successfully.\n")

# ── 2. Theme & Palette ────────────────────────────────────────────────────────
theme_retail <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title       = element_text(face = "bold", size = base_size + 3, color = "#2c3e50"),
      plot.subtitle    = element_text(size = base_size, color = "grey40"),
      plot.caption     = element_text(size = base_size - 2, color = "grey60"),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "#eaeaea", linewidth = 0.3),
      axis.title       = element_text(color = "#2c3e50", size = base_size - 1),
      axis.text        = element_text(color = "#555555", size = base_size - 2),
      legend.position  = "bottom",
      plot.background  = element_rect(fill = "#fcfcfc", color = NA)
    )
}
theme_set(theme_retail(12))

pal <- c("#004E89", "#FF6B35", "#1A936F", "#F9C80E", "#9452A5", "#E71D36")
cat("   Theme & palette configured.\n")

# ── 3. Data Loading ───────────────────────────────────────────────────────────
cat("\n[2/8] Loading data...\n")

raw <- read.csv(
  file.path(proj_root, "data", "raw", "data.csv"),
  stringsAsFactors = FALSE,
  encoding         = "ISO-8859-1"
)
cat(sprintf("   Raw: %s rows | %s invoices | %s products | %s countries\n",
    format(nrow(raw), big.mark = ","),
    format(n_distinct(raw$InvoiceNo), big.mark = ","),
    format(n_distinct(raw$StockCode), big.mark = ","),
    n_distinct(raw$Country)))

# ── 4. Data Cleaning ──────────────────────────────────────────────────────────
cat("\n[3/8] Cleaning data...\n")

audit <- tibble(Step = character(), Rows = integer(), Change = integer())
audit <- bind_rows(audit, tibble(Step = "C0. Raw Data", Rows = nrow(raw), Change = 0L))

# C1: Drop missing CustomerID
d1 <- sum(is.na(raw$CustomerID))
df <- raw %>% filter(!is.na(CustomerID)) %>% mutate(CustomerID = as.integer(CustomerID))
audit <- bind_rows(audit, tibble(Step = "C1. Drop NA CustomerID", Rows = nrow(df), Change = d1))

# C2: Drop cancelled orders
n_before <- nrow(df)
df <- df %>% filter(!grepl("^C", InvoiceNo))
audit <- bind_rows(audit, tibble(Step = "C2. Drop Cancelled Orders", Rows = nrow(df), Change = n_before - nrow(df)))

# C3: Drop returns
n_before <- nrow(df)
df <- df %>% filter(Quantity >= 0)
audit <- bind_rows(audit, tibble(Step = "C3. Drop Returns", Rows = nrow(df), Change = n_before - nrow(df)))

# C4: Drop zero/negative prices
n_before <- nrow(df)
df <- df %>% filter(UnitPrice > 0)
audit <- bind_rows(audit, tibble(Step = "C4. Drop Non-Positive Price", Rows = nrow(df), Change = n_before - nrow(df)))

# C5: Cap outliers at 99th percentile
qty_cap   <- quantile(df$Quantity, 0.99)
price_cap <- quantile(df$UnitPrice, 0.99)
df$Quantity  <- pmin(df$Quantity, qty_cap)
df$UnitPrice <- pmin(df$UnitPrice, price_cap)
audit <- bind_rows(audit, tibble(Step = "C5. Cap Outliers (99th pct)", Rows = nrow(df), Change = 0L))

# C6: Re-label invalid countries
df$Country[df$Country %in% c("Unspecified", "European Community")] <- "Other/Unknown"
df$Country <- as.factor(df$Country)

# Derived features
df$TotalAmount <- df$Quantity * df$UnitPrice
df$InvoiceDate  <- as.POSIXct(df$InvoiceDate, format = "%Y-%m-%d %H:%M:%S")
df$Date         <- as.Date(df$InvoiceDate)
df$YearMonth    <- format(df$Date, "%Y-%m")
df$Month        <- factor(month(df$Date), levels = 1:12)
df$DayOfWeek    <- factor(weekdays(df$Date),
  levels = c("Monday","Tuesday","Wednesday","Thursday","Friday","Sunday"))
df$Hour         <- hour(df$InvoiceDate)

audit <- bind_rows(audit, tibble(Step = "Final Cleaned", Rows = nrow(df), Change = 0L))
cat(sprintf("   Cleaned: %s rows (%.1f%% retention)\n",
    format(nrow(df), big.mark = ","),
    nrow(df) / nrow(raw) * 100))

# Save cleaning audit
write.csv(audit, file.path(tbl_dir, "cleaning_audit.csv"), row.names = FALSE)

# ── Key metrics
total_rev     <- sum(df$TotalAmount)
n_customers   <- n_distinct(df$CustomerID)
n_invoices    <- n_distinct(df$InvoiceNo)
n_countries   <- n_distinct(df$Country)
cat(sprintf("   Revenue: £%s | Customers: %s | Invoices: %s | Countries: %s\n",
    format(round(total_rev), big.mark = ","),
    format(n_customers, big.mark = ","),
    format(n_invoices, big.mark = ","),
    n_countries))

# ── 5. Exploratory Data Analysis ──────────────────────────────────────────────
cat("\n[4/8] Running EDA...\n")

# --- 5a. Transaction Amount Distribution ---
q99 <- quantile(df$TotalAmount, 0.99)

p_dist <- ggplot(df, aes(x = TotalAmount)) +
  geom_histogram(aes(y = after_stat(density)), bins = 100,
                 fill = pal[1], alpha = 0.75, color = "white", linewidth = 0.1) +
  geom_density(color = pal[2], linewidth = 1.3) +
  geom_vline(xintercept = mean(df$TotalAmount), color = pal[6],
             linetype = "dashed", linewidth = 1) +
  annotate("text", x = mean(df$TotalAmount) * 3.5, y = 0.03,
           label = paste0("Mean = £", round(mean(df$TotalAmount), 2)),
           color = pal[6], size = 4, fontface = "bold") +
  geom_vline(xintercept = median(df$TotalAmount), color = pal[3],
             linetype = "dotted", linewidth = 1) +
  annotate("text", x = median(df$TotalAmount) * 2.5, y = 0.025,
           label = paste0("Median = £", round(median(df$TotalAmount), 2)),
           color = pal[3], size = 4, fontface = "bold") +
  labs(title = "Transaction Amount Distribution",
       subtitle = paste0("Heavily right-skewed — median £", round(median(df$TotalAmount), 2),
                         ", mean £", round(mean(df$TotalAmount), 2)),
       x = "Total Amount (£)", y = "Density") +
  scale_x_continuous(labels = comma, limits = c(0, q99))

p_ecdf <- ggplot(df, aes(x = TotalAmount)) +
  stat_ecdf(geom = "step", color = pal[1], linewidth = 1.3) +
  geom_hline(yintercept = 0.5, color = pal[2], linetype = "dashed") +
  geom_hline(yintercept = 0.9, color = pal[6], linetype = "dotted") +
  annotate("text", x = 50, y = 0.52,
           label = paste("50% of transactions ≤ £", round(median(df$TotalAmount), 2)),
           color = pal[2], size = 3.5) +
  annotate("text", x = 50, y = 0.92,
           label = paste("90% of transactions ≤ £", round(quantile(df$TotalAmount, 0.9), 2)),
           color = pal[6], size = 3.5) +
  labs(title = "Cumulative Distribution (ECDF)",
       x = "Total Amount (£)", y = "Cumulative %") +
  scale_x_continuous(labels = comma, limits = c(0, q99)) +
  scale_y_continuous(labels = percent_format())

p_amount <- plot_grid(p_dist, p_ecdf, ncol = 1)
ggsave(file.path(fig_dir, "01_transaction_distribution.png"), p_amount, width = 12, height = 8, dpi = 150)
cat("   → 01_transaction_distribution.png\n")

# --- 5b. Top 15 Products ---
top_prods <- df %>%
  group_by(Description) %>%
  summarise(Revenue = sum(TotalAmount), Qty = sum(Quantity),
            Orders = n_distinct(InvoiceNo), .groups = "drop") %>%
  arrange(desc(Revenue)) %>% head(15)

p_products <- ggplot(top_prods, aes(x = reorder(str_trunc(Description, 38), Revenue), y = Revenue)) +
  geom_bar(stat = "identity", fill = pal[1], alpha = 0.88, width = 0.72) +
  geom_text(aes(label = paste0("£", format(round(Revenue / 1000), big.mark = ","), "K")),
            hjust = -0.08, size = 3.6, color = "#2c3e50") +
  coord_flip() +
  labs(title = "Top 15 Products by Revenue", x = "", y = "Total Revenue (£)") +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.18)))

ggsave(file.path(fig_dir, "02_top_products.png"), p_products, width = 10, height = 7, dpi = 150)
cat("   → 02_top_products.png\n")

# --- 5c. Temporal Patterns ---
daily <- df %>%
  group_by(Date) %>%
  summarise(Revenue = sum(TotalAmount), Orders = n_distinct(InvoiceNo), .groups = "drop") %>%
  arrange(Date) %>%
  mutate(MA7 = as.numeric(stats::filter(Revenue, rep(1/7, 7), sides = 2)))

p_daily <- ggplot(daily, aes(x = Date)) +
  geom_area(aes(y = Revenue), fill = pal[1], alpha = 0.10) +
  geom_line(aes(y = Revenue), color = pal[1], alpha = 0.30, linewidth = 0.35) +
  geom_line(aes(y = MA7), color = pal[2], linewidth = 1.5, na.rm = TRUE) +
  labs(title = "Daily Revenue + 7-Day Moving Average", x = "", y = "Revenue (£)") +
  scale_y_continuous(labels = comma)

wd <- df %>%
  filter(!is.na(DayOfWeek)) %>%
  group_by(DayOfWeek) %>%
  summarise(Rev = sum(TotalAmount), Orders = n_distinct(InvoiceNo),
            Items = sum(Quantity), .groups = "drop") %>%
  mutate(RevPct = Rev / sum(Rev) * 100)

p_wd <- ggplot(wd, aes(x = DayOfWeek, y = Rev, fill = DayOfWeek)) +
  geom_bar(stat = "identity", alpha = 0.88, width = 0.72) +
  geom_text(aes(label = paste0("£", round(Rev / 1000, 0), "K\n(", round(RevPct, 1), "%)")),
            vjust = -0.25, size = 3.3, lineheight = 0.9, fontface = "bold", color = "#2c3e50") +
  scale_fill_manual(values = rep(pal[1:6], 2)) +
  labs(title = "Revenue by Day of Week", x = "", y = "Revenue (£)") +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.18))) +
  theme(legend.position = "none")

mo <- df %>%
  group_by(Month) %>%
  summarise(Revenue = sum(TotalAmount), .groups = "drop")

p_monthly <- ggplot(mo, aes(x = Month, y = Revenue, group = 1)) +
  geom_area(fill = pal[1], alpha = 0.08) +
  geom_line(color = pal[2], linewidth = 1.5) +
  geom_point(color = pal[1], size = 4, shape = 21, fill = "white", stroke = 1.5) +
  labs(title = "Monthly Revenue", x = "Month", y = "Revenue (£)") +
  scale_y_continuous(labels = comma)

hr <- df %>%
  group_by(Hour) %>%
  summarise(Revenue = sum(TotalAmount), .groups = "drop")

p_hourly <- ggplot(hr, aes(x = Hour, y = Revenue)) +
  geom_bar(stat = "identity", fill = pal[3], alpha = 0.85, width = 0.7) +
  geom_line(aes(group = 1), color = pal[2], linewidth = 1.2) +
  labs(title = "Revenue by Hour of Day", x = "Hour", y = "Revenue (£)") +
  scale_y_continuous(labels = comma)

p_temporal <- plot_grid(p_daily, p_wd, p_monthly, p_hourly, ncol = 2,
                        labels = "AUTO", label_size = 14, label_fontface = "bold")
ggsave(file.path(fig_dir, "03_temporal_patterns.png"), p_temporal, width = 14, height = 10, dpi = 150)
cat("   → 03_temporal_patterns.png\n")

# ── 6. Geographic Analysis ────────────────────────────────────────────────────
cat("\n[5/8] Running geographic analysis...\n")

geo <- df %>%
  group_by(Country) %>%
  summarise(
    Revenue       = sum(TotalAmount),
    Orders        = n_distinct(InvoiceNo),
    Customers     = n_distinct(CustomerID),
    Products      = n_distinct(StockCode),
    AvgOrderValue = Revenue / Orders,
    AvgCustValue  = Revenue / Customers,
    .groups       = "drop"
  ) %>%
  mutate(RevenuePct = Revenue / sum(Revenue) * 100) %>%
  arrange(desc(Revenue))

# Top 10 countries table
write.csv(head(geo, 10), file.path(tbl_dir, "top10_countries.csv"), row.names = FALSE)

# Non-UK bar chart
non_uk_top <- geo %>% filter(Country != "United Kingdom") %>% head(12)

p_nonuk <- ggplot(non_uk_top, aes(x = reorder(Country, Revenue), y = Revenue)) +
  geom_bar(stat = "identity", fill = pal[2], alpha = 0.88, width = 0.72) +
  geom_text(aes(label = paste0("£", round(Revenue / 1000, 0), "K  (",
                                Customers, " customers)")),
            hjust = -0.04, size = 3.4, color = "#2c3e50") +
  coord_flip() +
  labs(title = "Top 12 Non-UK Markets by Revenue",
       subtitle = paste0("UK accounts for ", round(geo$RevenuePct[geo$Country == "United Kingdom"], 1),
                         "% of total revenue"),
       x = "", y = "Total Revenue (£)") +
  scale_y_continuous(labels = comma, expand = expansion(mult = c(0, 0.22)))

ggsave(file.path(fig_dir, "04_non_uk_markets.png"), p_nonuk, width = 10, height = 7, dpi = 150)
cat("   → 04_non_uk_markets.png\n")

# European market value matrix (bubble map)
tryCatch({
  world_sf <- ne_countries(scale = "medium", returnclass = "sf")

  country_match <- tibble(
    data_name = c("EIRE", "United Kingdom", "Czech Republic", "Channel Islands"),
    map_name  = c("Ireland", "United Kingdom", "Czechia", "United Kingdom")
  )

  geo_clean <- geo %>%
    filter(Country != "United Kingdom") %>%
    left_join(country_match, by = c("Country" = "data_name")) %>%
    mutate(
      map_country = ifelse(is.na(map_name), Country, map_name),
      Quadrant = paste(
        ifelse(Revenue > median(Revenue), "High Rev", "Low Rev"),
        ifelse(Customers > median(Customers), "High Cust", "Low Cust")
      )
    )

  city_coords <- tibble(
    Country = c("EIRE","Netherlands","Germany","France","Belgium","Switzerland",
                "Spain","Portugal","Italy","Norway","Sweden","Finland","Denmark",
                "Poland","Austria","Czech Republic","Greece","Iceland","Cyprus",
                "Malta","Lithuania"),
    long = c(-6.3,4.9,10.5,2.3,4.4,7.4,-3.7,-8.2,12.5,10.8,18.1,25.0,12.6,19.1,16.4,
             14.4,23.7,-19.0,33.4,14.5,23.9),
    lat  = c(53.3,52.4,51.2,48.9,50.5,46.8,40.4,38.7,41.9,60.4,59.3,61.9,55.7,52.2,
             48.2,49.8,39.1,64.1,35.1,35.9,55.2)
  ) %>%
    st_as_sf(coords = c("long", "lat"), crs = 4326) %>%
    left_join(geo_clean, by = "Country")

  map_data <- world_sf %>%
    left_join(geo_clean, by = c("name_long" = "map_country"))

  bbox           <- st_bbox(city_coords)
  map_xlim       <- c(bbox["xmin"] - 3, bbox["xmax"] + 3)
  map_ylim       <- c(bbox["ymin"] - 2, bbox["ymax"] + 2)
  graticule_lat  <- seq(floor(map_ylim[1]/5)*5, ceiling(map_ylim[2]/5)*5, 5)
  graticule_lon  <- seq(floor(map_xlim[1]/5)*5, ceiling(map_xlim[2]/5)*5, 5)

  p_europe <- ggplot() +
    geom_sf(data = st_graticule(lat = graticule_lat, lon = graticule_lon),
            color = "#dce4ec", linewidth = 0.12) +
    geom_sf(data = map_data, aes(fill = Revenue),
            color = "white", linewidth = 0.25, alpha = 0.95) +
    scale_fill_gradientn(
      colors  = c("#f8f8f8", "#e0e0e0", "#c0c0c0", "#888888", "#505050"),
      trans   = "log10",
      labels  = comma,
      name    = "Revenue (£)",
      na.value = "#f5f5f5") +
    ggnewscale::new_scale_fill() +
    geom_sf(data = city_coords %>% filter(!is.na(Revenue)),
            aes(size = Revenue, fill = Quadrant),
            shape = 21, color = "white", stroke = 1.0, alpha = 0.92) +
    scale_fill_manual(
      values = c("High Rev High Cust" = "#FFB3BA",
                 "High Rev Low Cust"  = "#A2D5F2",
                 "Low Rev High Cust"  = "#B5EAD7",
                 "Low Rev Low Cust"   = "#DCD3FF"),
      name = "Market Quadrant") +
    scale_size_continuous(range = c(5, 22), labels = comma, name = "Revenue (£)") +
    geom_text_repel(
      data = city_coords %>% filter(!is.na(Revenue), Revenue > 5000) %>%
        mutate(label = paste0(Country, "\n£", round(Revenue/1000, 1), "K")),
      aes(label = label, geometry = geometry),
      stat = "sf_coordinates",
      size = 3.8, color = "#2c3e50", lineheight = 0.9,
      min.segment.length = 0.3, segment.color = "#b0bec5", segment.size = 0.22,
      max.overlaps = 15) +
    coord_sf(xlim = map_xlim, ylim = map_ylim, expand = FALSE) +
    labs(title = "European Market Value Matrix",
         subtitle = "Non-UK markets | Bubble size = Revenue | Fill = Quadrant",
         x = NULL, y = NULL) +
    theme_minimal(base_size = 10) +
    theme(
      plot.title = element_text(face = "bold", size = 15, color = "#2c3e50"),
      plot.subtitle = element_text(size = 10, color = "#5a6c7d"),
      legend.position = "right",
      legend.box = "vertical",
      panel.grid = element_blank(),
      axis.text = element_blank(),
      plot.background = element_rect(fill = "#fcfcfc", color = NA),
      panel.background = element_rect(fill = "#fcfcfc", color = NA))

  ggsave(file.path(fig_dir, "05_europe_market_matrix.png"), p_europe, width = 12, height = 9, dpi = 150)
  cat("   → 05_europe_market_matrix.png\n")
}, error = function(e) {
  cat(sprintf("   ⚠ European map skipped: %s\n", e$message))
})

# ── 7. Customer Analysis (RFM + Basket) ───────────────────────────────────────
cat("\n[6/8] Running customer analysis...\n")

# --- 7a. RFM Segmentation ---
ref_date <- max(df$Date) + 1

rfm <- df %>%
  group_by(CustomerID) %>%
  summarise(
    Recency        = as.numeric(ref_date - max(Date)),
    Frequency      = n_distinct(InvoiceNo),
    Monetary       = sum(TotalAmount),
    AvgBasket      = Monetary / Frequency,
    UniqueProducts = n_distinct(StockCode),
    TopCountry     = names(sort(table(Country), decreasing = TRUE))[1],
    .groups = "drop"
  )

rfm$IsHighValue <- ifelse(rfm$Monetary > quantile(rfm$Monetary, 0.75), 1, 0)

hv_count   <- sum(rfm$IsHighValue)
hv_rev     <- sum(rfm$Monetary[rfm$IsHighValue == 1])
hv_rev_pct <- hv_rev / sum(rfm$Monetary) * 100
cat(sprintf("   RFM: %d customers | %d High Value (%.1f%% of revenue)\n",
    nrow(rfm), hv_count, hv_rev_pct))

# Save RFM table
write.csv(rfm, file.path(tbl_dir, "rfm_segmentation.csv"), row.names = FALSE)

# RFM scatter plots
p_rf <- ggplot(rfm, aes(x = Recency, y = Monetary, color = factor(IsHighValue))) +
  geom_point(alpha = 0.40, size = 2.2) +
  scale_color_manual(values = c("0" = pal[5], "1" = pal[3]),
                     labels = c("Regular", "High Value")) +
  scale_y_log10(labels = comma) +
  labs(title = "RFM: Recency vs Monetary",
       x = "Recency (days since last purchase)",
       y = "Monetary (£, log scale)", color = "Customer Type")

p_fm <- ggplot(rfm, aes(x = Frequency, y = Monetary, color = factor(IsHighValue))) +
  geom_point(alpha = 0.40, size = 2.2) +
  scale_color_manual(values = c("0" = pal[5], "1" = pal[3]),
                     labels = c("Regular", "High Value")) +
  scale_x_log10() + scale_y_log10(labels = comma) +
  labs(title = "RFM: Frequency vs Monetary",
       x = "Frequency (log scale)",
       y = "Monetary (£, log scale)", color = "Customer Type")

p_rfm <- plot_grid(p_rf, p_fm, ncol = 2)
ggsave(file.path(fig_dir, "06_rfm_scatter.png"), p_rfm, width = 12, height = 6, dpi = 150)
cat("   → 06_rfm_scatter.png\n")

# --- 7b. Market Basket Analysis ---
top50 <- df %>% count(StockCode, sort = TRUE) %>% head(50) %>% pull(StockCode)

pair_counts <- df %>%
  filter(StockCode %in% top50) %>%
  group_by(InvoiceNo) %>%
  filter(n_distinct(StockCode) >= 2) %>%
  summarise(pairs = {
    codes <- sort(unique(StockCode))
    if (length(codes) >= 2) {
      list(tibble(
        A = sapply(combn(codes, 2, simplify = FALSE), `[`, 1),
        B = sapply(combn(codes, 2, simplify = FALSE), `[`, 2)
      ))
    } else { list(tibble(A = character(), B = character())) }
  }, .groups = "drop") %>%
  tidyr::unnest(pairs) %>%
  count(A, B, sort = TRUE) %>%
  head(15)

pn <- df %>% distinct(StockCode, .keep_all = TRUE) %>% dplyr::select(StockCode, Description)
pair_counts <- pair_counts %>%
  left_join(pn %>% rename(A = StockCode, NameA = Description), by = "A") %>%
  left_join(pn %>% rename(B = StockCode, NameB = Description), by = "B") %>%
  mutate(Label = paste0(str_trunc(NameA, 24), "  +  ", str_trunc(NameB, 24)))

p_basket <- ggplot(pair_counts, aes(x = reorder(Label, n), y = n)) +
  geom_bar(stat = "identity", fill = pal[1], alpha = 0.88, width = 0.72) +
  geom_text(aes(label = n), hjust = -0.2, size = 3.5, fontface = "bold") +
  coord_flip() +
  labs(title = "Top 15 Co-Purchased Product Pairs",
       subtitle = "Products most frequently bought together in the same invoice",
       x = "", y = "Times Bought Together") +
  scale_y_continuous(expand = expansion(mult = c(0, 0.15)))

ggsave(file.path(fig_dir, "07_basket_pairs.png"), p_basket, width = 10, height = 6, dpi = 150)
cat("   → 07_basket_pairs.png\n")

# Save basket pairs table
write.csv(pair_counts, file.path(tbl_dir, "basket_top_pairs.csv"), row.names = FALSE)

# ── 8. Statistical Modelling ──────────────────────────────────────────────────
cat("\n[7/8] Running statistical modelling...\n")

# --- 8a. Feature Preparation ---
model_data <- rfm %>%
  mutate(
    Recency_s        = as.numeric(scale(Recency)),
    Frequency_s      = as.numeric(scale(Frequency)),
    AvgBasket_s      = as.numeric(scale(AvgBasket)),
    UniqueProducts_s = as.numeric(scale(UniqueProducts)),
    IsUK             = ifelse(TopCountry == "United Kingdom", 1, 0)
  ) %>%
  drop_na()

# Correlation matrix
cor_data <- model_data %>% dplyr::select(
  Recency_s, Frequency_s, AvgBasket_s, UniqueProducts_s, IsUK, IsHighValue
)
cor_matrix <- cor(cor_data)

png(file.path(fig_dir, "08_correlation_matrix.png"), width = 800, height = 700)
corrplot(cor_matrix, method = "color", type = "upper", addCoef.col = "#2c3e50",
         number.cex = 0.85, tl.col = "#2c3e50", tl.cex = 0.95,
         col = colorRampPalette(
           c("#053061", "#2166AC", "#4393C3", "#92C5DE",
             "#F7F7F7",
             "#F4A582", "#D6604D", "#B2182B", "#80000F"))(200),
         title = "Feature Correlation Matrix", mar = c(0, 0, 2, 0))
dev.off()
cat("   → 08_correlation_matrix.png\n")

# --- 8b. Baseline Model ---
baseline <- glm(IsHighValue ~ Recency_s + Frequency_s + AvgBasket_s +
                UniqueProducts_s + IsUK,
                data = model_data, family = binomial(link = "logit"))

# --- 8c. Stepwise Model Selection ---
optimal <- stepAIC(baseline, direction = "both", trace = FALSE)

# Model comparison
model_comp <- tibble(
  Model    = c(paste0("Baseline (all 5 vars)"),
               paste0("Optimal (stepAIC, ", length(coef(optimal)) - 1, " vars)")),
  AIC      = c(round(AIC(baseline), 1), round(AIC(optimal), 1)),
  PseudoR2 = c(round(1 - baseline$deviance / baseline$null.deviance, 3),
               round(1 - optimal$deviance / optimal$null.deviance, 3))
)
cat(sprintf("   Baseline AIC: %.1f | Optimal AIC: %.1f | Pseudo R²: %.3f\n",
    AIC(baseline), AIC(optimal), 1 - optimal$deviance / optimal$null.deviance))

write.csv(model_comp, file.path(tbl_dir, "model_comparison.csv"), row.names = FALSE)

# --- 8d. Odds Ratios ---
coef_df <- tibble(
  Variable = names(coef(optimal)),
  Coef     = coef(optimal),
  OR       = exp(coef(optimal)),
  CI_Lo    = exp(confint.default(optimal)[, 1]),
  CI_Hi    = exp(confint.default(optimal)[, 2]),
  P        = summary(optimal)$coefficients[, 4]
) %>%
  mutate(
    Sig       = case_when(P < 0.001 ~ "***", P < 0.01 ~ "**", P < 0.05 ~ "*", TRUE ~ ""),
    Direction = ifelse(OR > 1, "High Value", "Low Value")
  )

coef_plot_data <- coef_df %>% filter(Variable != "(Intercept)")

p_odds <- ggplot(coef_plot_data, aes(x = reorder(Variable, OR), y = OR, fill = Direction)) +
  geom_bar(stat = "identity", alpha = 0.88, width = 0.60) +
  geom_errorbar(aes(ymin = CI_Lo, ymax = CI_Hi), width = 0.18,
                color = "grey40", linewidth = 0.8) +
  geom_text(aes(label = paste0(sprintf("%.1f", OR), "×"),
                y = ifelse(OR > 1, CI_Hi * 1.5, CI_Lo * 0.5)),
            size = 4.2, fontface = "bold") +
  geom_hline(yintercept = 1, linetype = "dashed", color = "grey50", linewidth = 1.2) +
  scale_fill_manual(values = c("High Value" = pal[3], "Low Value" = pal[6])) +
  coord_flip() +
  scale_y_log10(breaks = c(0.1, 0.5, 1, 10, 100, 1000, 10000),
                labels = c("0.1","0.5","1","10","100","1K","10K")) +
  labs(title = "Feature Impact on High-Value Customer Prediction",
       subtitle = "Odds Ratios per Standard Deviation increase | 95% CI shown",
       x = "", y = "Odds Ratio (log scale)", fill = "") +
  theme(legend.position = "bottom")

ggsave(file.path(fig_dir, "09_odds_ratios.png"), p_odds, width = 10, height = 6, dpi = 150)
cat("   → 09_odds_ratios.png\n")

write.csv(coef_df, file.path(tbl_dir, "model_coefficients.csv"), row.names = FALSE)

# --- 8e. Model Performance ---
model_data$Prob <- predict(optimal, type = "response")
model_data$Pred <- ifelse(model_data$Prob > 0.5, 1, 0)

cm     <- table(Actual = model_data$IsHighValue, Predicted = model_data$Pred)
acc    <- round(sum(diag(cm)) / sum(cm) * 100, 1)
sens   <- round(cm[2, 2] / sum(cm[2, ]) * 100, 1)
spec   <- round(cm[1, 1] / sum(cm[1, ]) * 100, 1)
pseudo_r2 <- round(1 - optimal$deviance / optimal$null.deviance, 3)

cat(sprintf("   Accuracy: %.1f%% | Sensitivity: %.1f%% | Specificity: %.1f%% | Pseudo R²: %.3f\n",
    acc, sens, spec, pseudo_r2))

p_perf <- ggplot(model_data, aes(x = Prob, fill = factor(IsHighValue))) +
  geom_density(alpha = 0.65, adjust = 1.2) +
  scale_fill_manual(values = c("0" = pal[5], "1" = pal[3]),
                    labels = c("Regular", "High Value")) +
  geom_vline(xintercept = 0.5, linetype = "dashed", color = "grey50", linewidth = 1.3) +
  annotate("text", x = 0.5, y = Inf, vjust = 2,
           label = "Threshold = 0.5", color = "grey50", size = 3.5) +
  labs(title = "Predicted Probability Distribution by Customer Type",
       subtitle = paste0("Accuracy: ", acc, "% | Sensitivity: ", sens,
                         "% | Specificity: ", spec, "% | Pseudo R²: ", pseudo_r2),
       x = "P(High Value)", y = "Density", fill = "Actual Type") +
  theme(legend.position = "bottom")

ggsave(file.path(fig_dir, "10_model_performance.png"), p_perf, width = 10, height = 5, dpi = 150)
cat("   → 10_model_performance.png\n")

# ── 9. Summary & Export ───────────────────────────────────────────────────────
cat("\n[8/8] Finalising...\n")

elapsed <- difftime(Sys.time(), start_time, units = "secs")

# Key metrics summary
summary_tbl <- tibble(
  Metric = c("Raw Transactions", "Cleaned Transactions", "Retention Rate",
             "Total Revenue", "Unique Customers", "Unique Invoices",
             "Countries", "High Value Customers", "HV Revenue Share",
             "Baseline AIC", "Optimal AIC", "Pseudo R² (McFadden)",
             "Accuracy", "Sensitivity", "Specificity"),
  Value  = c(
    format(nrow(raw), big.mark = ","),
    format(nrow(df), big.mark = ","),
    paste0(round(nrow(df) / nrow(raw) * 100, 1), "%"),
    paste0("£", format(round(total_rev), big.mark = ",")),
    format(n_customers, big.mark = ","),
    format(n_invoices, big.mark = ","),
    as.character(n_countries),
    as.character(hv_count),
    paste0(round(hv_rev_pct, 1), "%"),
    as.character(round(AIC(baseline), 1)),
    as.character(round(AIC(optimal), 1)),
    as.character(pseudo_r2),
    paste0(acc, "%"),
    paste0(sens, "%"),
    paste0(spec, "%")
  )
)

write.csv(summary_tbl, file.path(tbl_dir, "analysis_summary.csv"), row.names = FALSE)

cat("\n===== Analysis Complete =====\n")
cat(sprintf("Total time : %.1f seconds\n", as.numeric(elapsed)))
cat(sprintf("Figures    : %s\n", fig_dir))
cat(sprintf("Tables     : %s\n", tbl_dir))
cat("==============================\n")

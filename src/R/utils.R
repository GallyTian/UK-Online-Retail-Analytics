#' Utility Functions for Retail Analytics
#'
#' Helper functions for formatting, aggregation, and common analysis patterns.

# ── Formatting ────────────────────────────────────────────────────────────────

#' Format currency in GBP
#' @param x Numeric value(s)
#' @return Character string with £ symbol and comma formatting
#' @export
fmt_gbp <- function(x, digits = 0) {
  paste0("£", format(round(x, digits), big.mark = ","))
}

#' Format percentage
#' @param x Numeric proportion (e.g., 0.857 for 85.7%)
#' @param digits Number of decimal places (default: 1)
#' @return Character string like "85.7%"
#' @export
fmt_pct <- function(x, digits = 1) {
  paste0(round(x * 100, digits), "%")
}

#' Create a formatted audit trail display table
#' @param audit A data.frame from clean_retail_data()$audit
#' @return A tibble with formatted columns ready for kable rendering
#' @export
format_audit <- function(audit) {
  total_raw <- audit$Rows[1]
  audit %>%
    dplyr::mutate(
      Records      = format(Rows, big.mark = ","),
      Retained_Pct = round(Rows / total_raw * 100, 1),
      Retained     = paste0(Retained_Pct, "%"),
      Dropped      = ifelse(Change == 0, "—",
                            paste0("-", scales::comma(Change)))
    ) %>%
    dplyr::select(Step, Records, Retained, Dropped)
}

# ── Geographic ────────────────────────────────────────────────────────────────

#' Aggregate transactions by country
#' @param df Cleaned transaction data.frame
#' @return A tibble with country-level metrics sorted by revenue descending
#' @export
aggregate_by_country <- function(df) {
  df %>%
    dplyr::group_by(Country) %>%
    dplyr::summarise(
      Revenue       = sum(TotalAmount),
      Orders        = dplyr::n_distinct(InvoiceNo),
      Customers     = dplyr::n_distinct(CustomerID),
      Products      = dplyr::n_distinct(StockCode),
      AvgOrderValue = Revenue / Orders,
      AvgCustValue  = Revenue / Customers,
      .groups       = "drop"
    ) %>%
    dplyr::mutate(RevenuePct = Revenue / sum(Revenue) * 100) %>%
    dplyr::arrange(dplyr::desc(Revenue))
}

#' Classify non-UK markets into quadrants based on Revenue and Customers
#' @param geo A country-aggregated tibble from aggregate_by_country()
#' @return The input tibble with an added Quadrant column
#' @export
classify_market_quadrant <- function(geo) {
  geo %>%
    dplyr::filter(Country != "United Kingdom") %>%
    dplyr::mutate(
      Quadrant = paste(
        ifelse(Revenue   > stats::median(Revenue),   "High Rev", "Low Rev"),
        ifelse(Customers > stats::median(Customers), "High Cust", "Low Cust")
      )
    )
}

# ── Temporal ──────────────────────────────────────────────────────────────────

#' Aggregate transactions to daily level
#' @param df Cleaned transaction data.frame
#' @return A tibble with Date, Revenue, Orders, and 7-day moving average
#' @export
aggregate_daily <- function(df) {
  df %>%
    dplyr::group_by(Date) %>%
    dplyr::summarise(
      Revenue = sum(TotalAmount),
      Orders  = dplyr::n_distinct(InvoiceNo),
      .groups = "drop"
    ) %>%
    dplyr::arrange(Date) %>%
    dplyr::mutate(
      MA7 = as.numeric(stats::filter(Revenue, rep(1/7, 7), sides = 2))
    )
}

# ── Product ───────────────────────────────────────────────────────────────────

#' Get top N products by revenue
#' @param df Cleaned transaction data.frame
#' @param n Number of products to return (default: 15)
#' @return A tibble sorted by revenue descending
#' @export
top_products <- function(df, n = 15) {
  df %>%
    dplyr::group_by(StockCode, Description) %>%
    dplyr::summarise(
      Revenue = sum(TotalAmount),
      Qty     = sum(Quantity),
      Orders  = dplyr::n_distinct(InvoiceNo),
      .groups = "drop"
    ) %>%
    dplyr::arrange(dplyr::desc(Revenue)) %>%
    utils::head(n)
}

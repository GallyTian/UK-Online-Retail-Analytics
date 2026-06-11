#' Build RFM (Recency, Frequency, Monetary) Table
#'
#' Aggregates transaction-level data into a customer-level RFM table.
#'
#' @param df A cleaned transaction data.frame. Must contain:
#'   CustomerID, Date, InvoiceNo, TotalAmount, StockCode, Country.
#' @param ref_date Reference date for recency calculation.
#'   Defaults to one day after the latest transaction date.
#' @param hv_quantile Quantile threshold for High Value classification
#'   (default: 0.75 — top 25% by Monetary).
#'
#' @return A data.frame with one row per customer and columns:
#'   CustomerID, Recency, Frequency, Monetary, AvgBasket,
#'   UniqueProducts, TopCountry, IsHighValue.
#'
#' @examples
#' \dontrun{
#' df <- clean_retail_data(raw)$df
#' rfm <- build_rfm(df)
#' }
#' @export
build_rfm <- function(df, ref_date = NULL, hv_quantile = 0.75) {

  required_cols <- c("CustomerID", "Date", "InvoiceNo", "TotalAmount",
                      "StockCode", "Country")
  missing_cols <- setdiff(required_cols, names(df))
  if (length(missing_cols) > 0) {
    stop("Missing required columns: ", paste(missing_cols, collapse = ", "))
  }

  # Set reference date (day after last transaction)
  if (is.null(ref_date)) {
    ref_date <- max(df$Date) + 1
  }

  rfm <- df %>%
    dplyr::group_by(CustomerID) %>%
    dplyr::summarise(
      Recency        = as.numeric(ref_date - max(Date)),
      Frequency      = dplyr::n_distinct(InvoiceNo),
      Monetary       = sum(TotalAmount),
      AvgBasket      = Monetary / Frequency,
      UniqueProducts = dplyr::n_distinct(StockCode),
      TopCountry     = names(sort(table(Country), decreasing = TRUE))[1],
      .groups = "drop"
    )

  # Binary High Value indicator (top hv_quantile by Monetary)
  rfm$IsHighValue <- ifelse(
    rfm$Monetary > stats::quantile(rfm$Monetary, hv_quantile), 1, 0
  )

  rfm
}

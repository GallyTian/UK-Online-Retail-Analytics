#' Data Cleaning Pipeline for UK Online Retail Dataset
#'
#' Applies a 6-step cleaning pipeline to the raw UCI Online Retail dataset:
#' \enumerate{
#'   \item Drop rows with missing CustomerID
#'   \item Drop cancelled orders (InvoiceNo starting with "C")
#'   \item Drop returns (negative Quantity)
#'   \item Drop zero/negative UnitPrice
#'   \item Cap Quantity and UnitPrice outliers at the 99th percentile
#'   \item Re-label invalid countries ("Unspecified", "European Community")
#' }
#'
#' @param raw A data.frame containing the raw UCI Online Retail data.
#'   Must include columns: CustomerID, InvoiceNo, Quantity, UnitPrice,
#'   Country, InvoiceDate, StockCode, Description.
#' @param qty_cap_pct Percentile for capping Quantity (default: 0.99)
#' @param price_cap_pct Percentile for capping UnitPrice (default: 0.99)
#'
#' @return A list with two elements:
#'   \describe{
#'     \item{df}{The cleaned data.frame with derived features (TotalAmount,
#'              Date, YearMonth, Month, DayOfWeek, Hour)}
#'     \item{audit}{A tibble recording rows removed at each cleaning step}
#'   }
#'
#' @examples
#' \dontrun{
#' raw <- read.csv("data/raw/data.csv", encoding = "ISO-8859-1")
#' result <- clean_retail_data(raw)
#' df <- result$df
#' audit <- result$audit
#' }
#' @export
clean_retail_data <- function(raw,
                               qty_cap_pct   = 0.99,
                               price_cap_pct = 0.99) {

  # Validate required columns
  required_cols <- c("CustomerID", "InvoiceNo", "Quantity", "UnitPrice",
                     "Country", "InvoiceDate", "StockCode", "Description")
  missing_cols <- setdiff(required_cols, names(raw))
  if (length(missing_cols) > 0) {
    stop("Missing required columns: ", paste(missing_cols, collapse = ", "))
  }

  # Audit trail
  audit <- data.frame(
    Step    = character(),
    Rows    = integer(),
    Change  = integer(),
    stringsAsFactors = FALSE
  )
  audit <- rbind(audit, data.frame(
    Step = "C0. Raw Data", Rows = nrow(raw), Change = 0L,
    stringsAsFactors = FALSE
  ))

  # C1: Drop missing CustomerID
  d1 <- sum(is.na(raw$CustomerID))
  df <- raw[!is.na(raw$CustomerID), ]
  df$CustomerID <- as.integer(df$CustomerID)
  audit <- rbind(audit, data.frame(
    Step = "C1. Drop NA CustomerID", Rows = nrow(df), Change = d1,
    stringsAsFactors = FALSE
  ))

  # C2: Drop cancelled orders (InvoiceNo starts with "C")
  n_before <- nrow(df)
  df <- df[!grepl("^C", df$InvoiceNo), ]
  audit <- rbind(audit, data.frame(
    Step = "C2. Drop Cancelled Orders", Rows = nrow(df),
    Change = n_before - nrow(df), stringsAsFactors = FALSE
  ))

  # C3: Drop returns (negative quantity)
  n_before <- nrow(df)
  df <- df[df$Quantity >= 0, ]
  audit <- rbind(audit, data.frame(
    Step = "C3. Drop Returns", Rows = nrow(df),
    Change = n_before - nrow(df), stringsAsFactors = FALSE
  ))

  # C4: Drop zero/negative prices
  n_before <- nrow(df)
  df <- df[df$UnitPrice > 0, ]
  audit <- rbind(audit, data.frame(
    Step = "C4. Drop Non-Positive Price", Rows = nrow(df),
    Change = n_before - nrow(df), stringsAsFactors = FALSE
  ))

  # C5: Cap outliers at specified percentile
  qty_cap   <- stats::quantile(df$Quantity,  qty_cap_pct)
  price_cap <- stats::quantile(df$UnitPrice, price_cap_pct)
  df$Quantity  <- pmin(df$Quantity,  qty_cap)
  df$UnitPrice <- pmin(df$UnitPrice, price_cap)
  audit <- rbind(audit, data.frame(
    Step = paste0("C5. Cap Outliers (", qty_cap_pct * 100, "th pct)"),
    Rows = nrow(df), Change = 0L, stringsAsFactors = FALSE
  ))

  # C6: Re-label invalid countries
  df$Country[df$Country %in% c("Unspecified", "European Community")] <- "Other/Unknown"
  df$Country <- as.factor(df$Country)

  # Derived features
  df$TotalAmount <- df$Quantity * df$UnitPrice
  df$InvoiceDate  <- as.POSIXct(df$InvoiceDate, format = "%Y-%m-%d %H:%M:%S")
  df$Date         <- as.Date(df$InvoiceDate)
  df$YearMonth    <- format(df$Date, "%Y-%m")
  df$Month        <- factor(
    as.integer(format(df$Date, "%m")),
    levels = 1:12,
    labels = month.abb
  )
  df$DayOfWeek <- factor(
    weekdays(df$Date),
    levels = c("Monday", "Tuesday", "Wednesday", "Thursday",
               "Friday", "Sunday")
  )
  df$Hour <- as.integer(format(df$InvoiceDate, "%H"))

  audit <- rbind(audit, data.frame(
    Step = "Final Cleaned", Rows = nrow(df), Change = 0L,
    stringsAsFactors = FALSE
  ))

  list(df = df, audit = audit)
}

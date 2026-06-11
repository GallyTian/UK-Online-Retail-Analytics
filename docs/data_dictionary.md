# Data Dictionary — UK Online Retail Dataset

## Source

**UCI Machine Learning Repository** — [Online Retail Dataset](https://archive.ics.uci.edu/dataset/352/online+retail)

## Raw Variables

| Variable     | Type      | Description |
|-------------|-----------|-------------|
| `InvoiceNo` | Character | Invoice number. Nominal — a 6-digit integral number uniquely assigned to each transaction. If this code starts with the letter `C`, it indicates a cancellation. |
| `StockCode` | Character | Product (item) code. Nominal — a 5-digit integral number uniquely assigned to each distinct product. |
| `Description` | Character | Product name/description. |
| `Quantity`  | Integer   | The quantities of each product per transaction. |
| `InvoiceDate` | DateTime | Invoice date and time — the day and time when a transaction was generated. |
| `UnitPrice` | Numeric   | Product price per unit in sterling (£). |
| `CustomerID` | Integer   | Customer number. Nominal — a 5-digit integral number uniquely assigned to each customer. Contains missing values (~25% of records). |
| `Country`   | Character | Country name — the name of the country where a customer resides. |

## Derived Variables (Created During Cleaning)

| Variable      | Type   | Derivation |
|--------------|--------|------------|
| `TotalAmount` | Numeric | `Quantity × UnitPrice` |
| `Date`        | Date   | Date component of `InvoiceDate` |
| `YearMonth`   | Character | `YYYY-MM` format of `Date` |
| `Month`       | Factor | Month number (1–12) |
| `DayOfWeek`   | Factor | Day of week (Monday–Sunday) |
| `Hour`        | Integer | Hour of day (0–23) from `InvoiceDate` |

## RFM Variables (Customer-Level)

| Variable        | Type    | Derivation |
|----------------|---------|------------|
| `Recency`       | Numeric | Days between customer's last purchase and reference date |
| `Frequency`     | Integer | Number of distinct invoices per customer |
| `Monetary`      | Numeric | Total spending per customer (£) |
| `AvgBasket`     | Numeric | `Monetary / Frequency` — average order value |
| `UniqueProducts` | Integer | Number of distinct `StockCode` values purchased |
| `TopCountry`    | Character | Most frequent country for the customer |
| `IsHighValue`   | Binary  | 1 if `Monetary` > 75th percentile, 0 otherwise |

## Data Quality Notes

1. **Missing CustomerID**: ~135,000 records (~25%) lack a `CustomerID` — these are removed during cleaning as they cannot be linked to a specific customer.
2. **Cancellations**: Invoices prefixed with "C" indicate cancelled orders — removed during cleaning.
3. **Returns**: Negative `Quantity` values represent product returns — removed during cleaning.
4. **Zero/Negative Prices**: A small number of records have `UnitPrice ≤ 0` — removed.
5. **Outliers**: `Quantity` and `UnitPrice` are capped at the 99th percentile to prevent extreme values from distorting analyses.

## Data Volume

| Stage | Records |
|-------|---------|
| Raw | 541,909 |
| After Cleaning | ~397,000 (73.3% retention) |
| Unique Customers | 4,338 |
| Unique Products | ~3,665 |
| Countries | 36 |
| Time Range | 2010-12-01 to 2011-12-09 |

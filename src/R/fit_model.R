#' Fit Logistic Regression Model for High-Value Customer Prediction
#'
#' Prepares standardized features from an RFM table, fits a baseline
#' logistic regression, and performs stepwise model selection via stepAIC.
#'
#' @param rfm A data.frame from \code{\link{build_rfm}}.
#'
#' @return A list with elements:
#'   \describe{
#'     \item{model_data}{The feature-engineered data.frame used for modeling}
#'     \item{baseline}{The full baseline \code{glm} object (all 5 predictors)}
#'     \item{optimal}{The stepAIC-selected optimal \code{glm} object}
#'     \item{coef_table}{A tibble of coefficients with odds ratios and 95\% CI}
#'     \item{pseudo_r2}{McFadden's pseudo R-squared for the optimal model}
#'   }
#'
#' @examples
#' \dontrun{
#' rfm <- build_rfm(df)
#' model <- fit_highvalue_model(rfm)
#' summary(model$optimal)
#' }
#' @export
fit_highvalue_model <- function(rfm) {

  required_cols <- c("CustomerID", "Recency", "Frequency", "AvgBasket",
                      "UniqueProducts", "TopCountry", "IsHighValue")
  missing_cols <- setdiff(required_cols, names(rfm))
  if (length(missing_cols) > 0) {
    stop("Missing required columns: ", paste(missing_cols, collapse = ", "))
  }

  # Feature engineering — standardize continuous predictors
  model_data <- rfm %>%
    dplyr::mutate(
      Recency_s        = as.numeric(scale(Recency)),
      Frequency_s      = as.numeric(scale(Frequency)),
      AvgBasket_s      = as.numeric(scale(AvgBasket)),
      UniqueProducts_s = as.numeric(scale(UniqueProducts)),
      IsUK             = ifelse(TopCountry == "United Kingdom", 1, 0)
    ) %>%
    tidyr::drop_na()

  # Baseline model — all 5 predictors
  baseline <- stats::glm(
    IsHighValue ~ Recency_s + Frequency_s + AvgBasket_s +
      UniqueProducts_s + IsUK,
    data    = model_data,
    family  = stats::binomial(link = "logit")
  )

  # Stepwise variable selection (both-direction)
  optimal <- MASS::stepAIC(baseline, direction = "both", trace = FALSE)

  # Coefficient table with odds ratios and CIs
  coef_df <- tibble::tibble(
    Variable = names(stats::coef(optimal)),
    Coef     = stats::coef(optimal),
    OR       = exp(stats::coef(optimal)),
    CI_Lo    = exp(stats::confint.default(optimal)[, 1]),
    CI_Hi    = exp(stats::confint.default(optimal)[, 2]),
    P        = summary(optimal)$coefficients[, 4]
  ) %>%
    dplyr::mutate(
      Sig = dplyr::case_when(
        P < 0.001 ~ "***",
        P < 0.01  ~ "**",
        P < 0.05  ~ "*",
        TRUE       ~ ""
      ),
      Direction = ifelse(OR > 1, "↑ High Value", "↓ High Value")
    )

  # Pseudo R-squared (McFadden)
  pseudo_r2 <- 1 - optimal$deviance / optimal$null.deviance

  list(
    model_data = model_data,
    baseline   = baseline,
    optimal    = optimal,
    coef_table = coef_df,
    pseudo_r2  = pseudo_r2
  )
}

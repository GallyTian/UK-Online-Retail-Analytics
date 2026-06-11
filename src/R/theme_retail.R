#' Unified ggplot2 Theme for Retail Analytics
#'
#' A clean, minimal ggplot2 theme with brand-consistent styling used across
#' all visualizations in the UK Online Retail customer analytics report.
#'
#' @param base_size Base font size in points (default: 12)
#' @return A ggplot2 theme object
#' @examples
#' \dontrun{
#' ggplot(mpg, aes(displ, hwy)) +
#'   geom_point() +
#'   theme_retail(12)
#' }
#' @export
theme_retail <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title       = element_text(face = "bold", size = base_size + 3,
                                       color = "#2c3e50"),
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

#' Brand Color Palette
#'
#' Six-color brand palette used throughout the retail analytics report.
#'
#' @format A character vector of 6 hex color codes
#' @export
pal_retail <- c(
  "#004E89",  # Blue
  "#FF6B35",  # Orange
  "#1A936F",  # Green
  "#F9C80E",  # Yellow
  "#9452A5",  # Purple
  "#E71D36"   # Red
)

#' Apply retail theme globally
#'
#' Sets `theme_retail()` as the default ggplot2 theme for the current session.
#' @param base_size Base font size (default: 12)
#' @export
use_retail_theme <- function(base_size = 12) {
  ggplot2::theme_set(theme_retail(base_size))
}

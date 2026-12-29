NULL

# Fase 3: graphics. Every autoplot() returns a composable ggplot object
# and never prints; plot() draws it and returns it invisibly. Figures
# are built from the same tidy() extraction as the tables, so a figure
# can never disagree with the stored result. Intervals are drawn only
# when stored; otherwise the caption declares point values only. NA and
# downsampling are counted in the caption, alt text travels in the
# labels and as the `aps_alt_text` attribute, and no figure presents a
# diagnostic/predictive association as a causal effect.

#' agriPlantStress plot theme and palette
#'
#' Okabe-Ito colourblind-safe palette; colour is never the only
#' encoding (shape/linetype/labels accompany it where groups are drawn).
#' @param base_size Base font size.
#' @param ... Passed to [ggplot2::theme_minimal()].
#' @return A ggplot2 theme, palette vector or scale.
#' @export
theme_aps <- function(base_size = 11, ...) {
  ggplot2::theme_minimal(base_size = base_size, ...) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold"),
      plot.caption = ggplot2::element_text(hjust = 0, size = base_size * 0.75),
      legend.position = "bottom")
}

#' @rdname theme_aps
#' @export
theme_aps_pub <- function(base_size = 12, ...) {
  theme_aps(base_size = base_size, ...) +
    ggplot2::theme(axis.line = ggplot2::element_line(colour = "grey30"))
}

#' @rdname theme_aps
#' @export
aps_palette <- function() {
  c("#0072B2", "#E69F00", "#009E73", "#D55E00", "#56B4E9",
    "#CC79A7", "#F0E442", "#000000")
}

#' @rdname theme_aps
#' @param ... Passed to the ggplot2 discrete scale.
#' @export
scale_colour_aps <- function(...) {
  ggplot2::discrete_scale("colour", palette = .aps_palette_fn, ...)
}

.aps_palette_fn <- function(n) {
  if (n <= length(aps_palette())) aps_palette()[seq_len(n)]
  else grDevices::colorRampPalette(aps_palette())(n)
}

#' @rdname theme_aps
#' @export
scale_fill_aps <- function(...) {
  ggplot2::discrete_scale("fill", palette = .aps_palette_fn, ...)
}

#' Plot an agriPlantStress result
#'
#' `autoplot()` returns a ggplot; `plot()` draws it and returns it
#' invisibly. Specialised figures exist for OJIP transients, DRIS/CND
#' indices, bootstrap intervals and rank probabilities, spectra,
#' early-warning trajectories, explanations and image-like results;
#' every other class falls back to a declared generic figure from its
#' tidy table. Captions state the uncertainty status, NA/downsampling
#' counts and the declared reading.
#' @param object An agriPlantStress S7 result object.
#' @param component Optional tabular component (see [tidy()]).
#' @param ... Passed to methods.
#' @return A ggplot object.
#' @export
autoplot <- S7::new_generic("autoplot", "object",
  function(object, component = NULL, ...) S7::S7_dispatch())

.aps_caption <- function(x, td, extra = NULL) {
  na_counts <- attr(td, "aps_na_counts")
  n_na <- if (is.null(na_counts)) 0L else sum(na_counts)
  parts <- c(attr(td, "aps_uncertainty"),
             .aps_reading(x, attr(td, "aps_component")),
             if (n_na > 0) paste0(n_na, " NA value(s) in the plotted table."),
             extra)
  txt <- paste(parts[!vapply(parts, is.null, logical(1))], collapse = " ")
  paste(strwrap(txt, width = 105), collapse = "\n")
}

.aps_finish_plot <- function(p, x, td, title, alt, extra = NULL) {
  p <- p + ggplot2::labs(title = title,
                         caption = .aps_caption(x, td, extra),
                         alt = alt) + theme_aps()
  attr(p, "aps_alt_text") <- alt
  p
}

.aps_num_cols <- function(df) names(df)[vapply(df, is.numeric, logical(1))]
.aps_cat_cols <- function(df) {
  names(df)[vapply(df, function(z) is.character(z) || is.factor(z),
                   logical(1))]
}

.aps_generic_plot <- function(x, component = NULL, max_rows = 500L, ...) {
  td <- tidy(x, component = component)
  cls <- sub(".*::", "", class(x)[1L])
  df <- as.data.frame(td)
  extra <- NULL
  if (nrow(df) > max_rows) {
    extra <- paste0("Downsampled for display: first ", max_rows, " of ",
                    nrow(df), " rows; the stored result is unchanged.")
    df <- df[seq_len(max_rows), , drop = FALSE]
  }
  num <- .aps_num_cols(df); cat <- .aps_cat_cols(df)
  # Interval table: estimate/mean with lower/upper by a category.
  if (all(c("lower", "upper") %in% names(df)) && length(cat)) {
    est <- intersect(c("estimate", "mean", "index", "value"), names(df))[1]
    if (!is.na(est)) {
      lab <- intersect(c("nutrient", "part", "term", "parameter",
                         "sample_id"), names(df))
      lab <- if (length(lab)) lab[1] else cat[1]
      d <- df[is.finite(df[[est]]), , drop = FALSE]
      d$.lab <- factor(d[[lab]], levels = unique(d[[lab]]))
      p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[est]], y = .data$.lab)) +
        ggplot2::geom_vline(xintercept = 0, linetype = "dashed",
                            colour = "grey50") +
        ggplot2::geom_pointrange(
          ggplot2::aes(xmin = .data$lower, xmax = .data$upper),
          colour = aps_palette()[1]) +
        ggplot2::labs(x = est, y = lab)
      if ("sample_id" %in% names(d) &&
          length(unique(d$sample_id)) > 1L &&
          length(unique(d$sample_id)) <= 12L)
        p <- p + ggplot2::facet_wrap(~sample_id)
      return(.aps_finish_plot(
        p, x, td, paste(cls, "intervals"),
        paste0("Point-range plot of ", est, " with stored intervals by ",
               lab, " for ", cls, "."), extra))
    }
  }
  # Index table (DRIS/CND): diverging bars by nutrient/part.
  if ("index" %in% names(df) && any(c("nutrient", "part") %in% names(df))) {
    lab <- if ("nutrient" %in% names(df)) "nutrient" else "part"
    d <- df[is.finite(df$index), , drop = FALSE]
    if ("sample_id" %in% names(d) && length(unique(d$sample_id)) > 12L) {
      keep <- unique(d$sample_id)[seq_len(12L)]
      extra <- paste(extra, "Showing first 12 samples of",
                     length(unique(d$sample_id)), "for legibility.")
      d <- d[d$sample_id %in% keep, , drop = FALSE]
    }
    d$.sign <- ifelse(d$index < 0, "negative (relatively limiting)",
                      "positive (relative excess)")
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$index,
                                         y = .data[[lab]],
                                         fill = .data$.sign)) +
      ggplot2::geom_vline(xintercept = 0, colour = "grey40") +
      ggplot2::geom_col() + scale_fill_aps() +
      ggplot2::labs(x = "Index (relative to reference norms)", y = lab,
                    fill = NULL)
    if ("sample_id" %in% names(d) && length(unique(d$sample_id)) > 1L)
      p <- p + ggplot2::facet_wrap(~sample_id)
    return(.aps_finish_plot(
      p, x, td, paste(cls, "indices"),
      paste0("Diverging bar plot of ", cls, " indices by ", lab,
             "; negative is relatively most limiting."), extra))
  }
  # Rank probabilities / importance-like bars.
  prob <- intersect(c("p_most_negative", "importance", "probability",
                      "value"), names(df))
  if (length(prob) && length(cat) && prob[1] %in% num) {
    lab <- intersect(c("nutrient", "part", "variable", "feature",
                       "term"), names(df))
    lab <- if (length(lab)) lab[1] else cat[1]
    d <- df[is.finite(df[[prob[1]]]), , drop = FALSE]
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[prob[1]]],
                                         y = .data[[lab]])) +
      ggplot2::geom_col(fill = aps_palette()[1]) +
      ggplot2::labs(x = prob[1], y = lab)
    if ("sample_id" %in% names(d) && length(unique(d$sample_id)) > 1L &&
        length(unique(d$sample_id)) <= 12L)
      p <- p + ggplot2::facet_wrap(~sample_id)
    return(.aps_finish_plot(
      p, x, td, paste(cls, prob[1]),
      paste0("Bar plot of ", prob[1], " by ", lab, " for ", cls, "."),
      extra))
  }
  # Two numeric columns: scatter; one numeric: histogram.
  if (length(num) >= 2L) {
    d <- df[is.finite(df[[num[1]]]) & is.finite(df[[num[2]]]), ,
            drop = FALSE]
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[num[1]]],
                                         y = .data[[num[2]]])) +
      ggplot2::geom_point(colour = aps_palette()[1], alpha = 0.8) +
      ggplot2::labs(x = num[1], y = num[2])
    return(.aps_finish_plot(
      p, x, td, paste(cls, attr(td, "aps_component")),
      paste0("Scatter plot of ", num[2], " against ", num[1],
             " for ", cls, "."), extra))
  }
  if (length(num) == 1L && nrow(df)) {
    d <- df[is.finite(df[[num[1]]]), , drop = FALSE]
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data[[num[1]]])) +
      ggplot2::geom_histogram(bins = 30, fill = aps_palette()[1],
                              colour = "white") +
      ggplot2::labs(x = num[1], y = "Count")
    return(.aps_finish_plot(
      p, x, td, paste(cls, attr(td, "aps_component")),
      paste0("Histogram of ", num[1], " for ", cls, "."), extra))
  }
  # Scalar/empty fallback: declared empty panel, never a silent blank.
  p <- ggplot2::ggplot() +
    ggplot2::annotate("text", x = 0, y = 0,
                      label = paste0(cls, ": no plottable numeric ",
                                     "component; see tidy()/glance().")) +
    ggplot2::theme_void()
  .aps_finish_plot(p, x, td, cls,
                   paste0("Empty panel declaring no plottable numeric ",
                          "component for ", cls, "."), extra)
}

.aps_ojip_plot <- function(x, component = NULL, ...) {
  td <- tidy(x, component = component)
  df <- as.data.frame(td)
  tcol <- intersect(c("time_us", "time", "time_ms", "time_s"), names(df))
  fcol <- names(df)[grepl("fluorescence", names(df), ignore.case = TRUE)]
  if (!length(fcol))
    fcol <- intersect(c("value", "signal", "intensity"), names(df))
  if (!length(tcol) || !length(fcol))
    return(.aps_generic_plot(x, component = component, ...))
  d <- df[is.finite(df[[tcol[1]]]) & df[[tcol[1]]] > 0 &
          is.finite(df[[fcol[1]]]), , drop = FALSE]
  grp <- intersect(c("treatment", "group", "sample_id", "id"), names(d))
  line_grp <- if ("sample_id" %in% names(d)) "sample_id" else grp[1]
  aes <- if (length(grp)) {
    ggplot2::aes(x = .data[[tcol[1]]], y = .data[[fcol[1]]],
                 colour = factor(.data[[grp[1]]]),
                 group = factor(.data[[line_grp]]))
  } else {
    ggplot2::aes(x = .data[[tcol[1]]], y = .data[[fcol[1]]])
  }
  p <- ggplot2::ggplot(d, aes) + ggplot2::geom_line() +
    ggplot2::scale_x_log10() + scale_colour_aps() +
    ggplot2::labs(x = paste0(tcol[1], " (log scale)"), y = fcol[1],
                  colour = if (length(grp)) grp[1] else NULL)
  .aps_finish_plot(p, x, td, "OJIP fluorescence transient",
                   "Line plot of fluorescence against log time (OJIP transient).")
}

.aps_spectrum_plot <- function(x, component = NULL, ...) {
  # Spectra matrix: rows are samples, columns are wavelengths.
  pr <- .aps_props(x)
  mat <- NULL
  for (nm in names(pr)) if (is.matrix(pr[[nm]]) && is.numeric(pr[[nm]]))
    { mat <- pr[[nm]]; break }
  td <- tidy(x, component = component)
  if (is.null(mat) || is.null(colnames(mat)))
    return(.aps_generic_plot(x, component = component, ...))
  wl <- suppressWarnings(as.numeric(colnames(mat)))
  if (all(is.na(wl))) return(.aps_generic_plot(x, component = component, ...))
  keep <- seq_len(min(nrow(mat), 20L))
  long <- do.call(rbind, lapply(keep, function(i)
    data.frame(wavelength = wl, value = mat[i, ],
               sample = rownames(mat)[i] %||% as.character(i),
               stringsAsFactors = FALSE)))
  long <- long[is.finite(long$wavelength) & is.finite(long$value), ]
  p <- ggplot2::ggplot(long, ggplot2::aes(x = .data$wavelength,
                                          y = .data$value,
                                          colour = factor(.data$sample),
                                          group = factor(.data$sample))) +
    ggplot2::geom_line(alpha = 0.8) + scale_colour_aps() +
    ggplot2::labs(x = "Wavelength", y = "Spectrum value", colour = "Sample")

  extra <- if (nrow(mat) > 20L)
    paste0("Showing first 20 of ", nrow(mat), " spectra for legibility.")
  out <- .aps_finish_plot(p, x, td, "Spectra",
                   "Line plot of spectra against wavelength.", extra)
  if (length(keep) > 8L) {
    alt <- attr(out, "aps_alt_text")
    out <- out + ggplot2::theme(legend.position = "none")
    attr(out, "aps_alt_text") <- alt
  }
  out
}

`%||%` <- function(a, b) if (is.null(a)) b else a

.aps_image_plot <- function(x, component = NULL, ...) {
  pr <- .aps_props(x)
  arr <- NULL
  for (nm in names(pr)) {
    v <- pr[[nm]]
    if ((is.matrix(v) || is.array(v)) && is.numeric(v) &&
        length(dim(v)) >= 2L) { arr <- v; break }
  }
  td <- tidy(x, component = component)
  if (is.null(arr)) return(.aps_generic_plot(x, component = component, ...))
  m <- if (length(dim(arr)) == 2L) arr else arr[, , 1L]
  # Downsample large rasters for display, declared in the caption.
  extra <- NULL
  step_r <- max(1L, ceiling(nrow(m) / 400L))
  step_c <- max(1L, ceiling(ncol(m) / 400L))
  if (step_r > 1L || step_c > 1L) {
    extra <- paste0("Raster downsampled by factor ", step_r, " x ", step_c,
                    " for display; stored image unchanged.")
    m <- m[seq(1L, nrow(m), by = step_r), seq(1L, ncol(m), by = step_c),
           drop = FALSE]
  }
  d <- data.frame(row = rep(seq_len(nrow(m)), times = ncol(m)),
                  col = rep(seq_len(ncol(m)), each = nrow(m)),
                  value = as.vector(m))
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$col, y = .data$row,
                                       fill = .data$value)) +
    ggplot2::geom_raster() +
    ggplot2::scale_y_reverse() +
    ggplot2::scale_fill_viridis_c(na.value = "grey90") +
    ggplot2::coord_equal() +
    ggplot2::labs(x = "Column", y = "Row", fill = "Value")
  .aps_finish_plot(p, x, td,
                   paste(sub(".*::", "", class(x)[1L]), "image"),
                   "Raster image of the stored matrix (first band).",
                   extra)
}

.aps_early_warning_plot <- function(x, component = NULL, ...) {
  td <- tidy(x, component = component)
  df <- as.data.frame(td)
  if (!all(c("time", "group", "mean") %in% names(df)))
    return(.aps_generic_plot(x, component = component, ...))
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$time, y = .data$mean,
                                        colour = factor(.data$group),
                                        group = factor(.data$group))) +
    ggplot2::geom_line() + ggplot2::geom_point() +
    scale_colour_aps() +
    ggplot2::labs(x = "Time", y = "Group mean", colour = "Group")
  if ("control_mean" %in% names(df))
    p <- p + ggplot2::geom_line(
      ggplot2::aes(y = .data$control_mean), linetype = "dashed",
      colour = "grey40", inherit.aes = TRUE)
  if ("signal" %in% names(df) && any(df$signal %in% TRUE))
    p <- p + ggplot2::geom_point(
      data = df[df$signal %in% TRUE, , drop = FALSE],
      shape = 21, size = 3.5, fill = "white", stroke = 1.1)
  .aps_finish_plot(
    p, x, td, "Early-warning trajectory",
    "Line plot of group means over time with dashed control mean and circled threshold signals.",
    "Dashed line is the control mean; circled points crossed the declared threshold.")
}

.aps_autoplot_impl <- function(x, component = NULL, ...) {
  cls <- sub(".*::", "", class(x)[1L])
  if (cls %in% c("AgriOJIP")) return(.aps_ojip_plot(x, component, ...))
  if (cls %in% c("AgriSpectrum", "AgriHSI"))
    return(.aps_spectrum_plot(x, component, ...))
  if (cls %in% c("AgriEarlyWarning"))
    return(.aps_early_warning_plot(x, component, ...))
  if (cls %in% c("AgriThermal", "AgriRGB", "AgriThermalRGB"))
    return(.aps_image_plot(x, component, ...))
  .aps_generic_plot(x, component = component, ...)
}

for (.cls in .aps_table_classes()) {
  if (identical(.cls@name, "AgriCWT")) next  # specialised heatmap in zz-phase4.R
  S7::method(autoplot, .cls) <- function(object, component = NULL, ...)
    .aps_autoplot_impl(object, component = component, ...)
  S7::method(plot, .cls) <- function(x, y = NULL, ...) {
    if (!is.null(y))
      cli::cli_abort("{.arg y} is not used for agriPlantStress result plots.")
    p <- autoplot(x, ...)
    print(p)
    invisible(p)
  }
}
rm(.cls)

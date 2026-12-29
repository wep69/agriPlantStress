#' @importFrom ggplot2 aes ggplot
#' @importFrom tibble as_tibble tibble
#' @importFrom tinytable format_tt save_tt style_tt tt
NULL

#' Convert an agriPlantStress result to a tibble
#'
#' Delegates to [tidy()] for agriPlantStress results (fallback to tibble) so `as_tibble()` works after
#' `library(agriPlantStress)` alone; methods delegate to [tidy()].
#' @name as_tibble
#' @export
as_tibble <- S7::new_generic("as_tibble", "x",
  function(x, ...) S7::S7_dispatch())
S7::method(as_tibble, S7::class_any) <-
  function(x, ...) tibble::as_tibble(x, ...)

# Fase 2: tidy/glance (broom convention, S7 generics) and a single
# tinytable renderer. Tables are extracted from the same S7 objects the
# analysis functions return -- never re-derived from a backend -- so a
# table can never disagree with the stored result. Uncertainty is
# labelled when interval/SE columns exist and its absence is declared
# otherwise; diagnostic/predictive quantities are not causal effects.

#' Tidy an agriPlantStress result
#'
#' One row per estimable unit (observation, nutrient, parameter, metric).
#' @param x An agriPlantStress S7 result object.
#' @param component Optional component name where a result carries
#'   several tables; invalid components error listing the available ones.
#' @param ... Passed to methods.
#' @return A tibble with `aps_component`, `aps_uncertainty` and
#'   `aps_na_counts` attributes.
#' @export
tidy <- S7::new_generic("tidy", "x",
  function(x, component = NULL, ...) S7::S7_dispatch())

#' Glance at an agriPlantStress result
#'
#' Exactly one row summarising the result.
#' @param x An agriPlantStress S7 result object.
#' @param ... Passed to methods.
#' @return A one-row tibble.
#' @export
glance <- S7::new_generic("glance", "x",
  function(x, ...) S7::S7_dispatch())

.aps_props <- function(x) {
  nms <- S7::prop_names(x)
  stats::setNames(lapply(nms, function(n) S7::prop(x, n)), nms)
}

# Preferred tidy component per class (first data-frame property present
# wins); every data-frame property remains available via `component=`.
.aps_tidy_preference <- list(
  AgriPlantDesign = character(), AgriInstrument = character(),
  AgriProtocol = character(), AgriCalibration = character(),
  AgriMeasurement = "data", AgriPlantData = "data",
  AgriPlantPlan = character(), AgriChlorophyll = "data",
  AgriPAM = "data", AgriLightCurve = c("fits", "data"),
  AgriCalibrationModel = character(), AgriOJIP = "data",
  AgriJIP = c("parameters", "summary"),
  AgriGasExchange = "data", AgriACi = c("parameters", "data"),
  AgriLightResponse = c("parameters", "data"),
  AgriPorometry = "data", AgriWaterPotential = "data",
  AgriWaterStatus = "data", AgriThermal = character(),
  AgriRGB = character(), AgriThermalRGB = character(),
  AgriNutrition = "data", AgriSufficiency = c("diagnosis", "ranges"),
  AgriSalinity = "data", AgriDRISNorms = "norms",
  AgriDRIS = c("indices", "summary", "functions"),
  AgriDRISBootstrap = c("intervals", "rank_probability"),
  AgriComposition = c("composition", "source_data"),
  AgriCNDNorms = "norms",
  AgriCND = c("indices", "summary", "clr", "ilr"),
  AgriCNDBootstrap = c("intervals", "rank_probability",
                       "distance_intervals"),
  AgriDiagnosisComparison = c("table", "agreement"),
  AgriSpectrum = c("spectra", "sample_data"),
  AgriHSI = character(), AgriWaveletFeatures = "features",
  AgriSensorFusion = "data", AgriStressFingerprint = "fingerprint",
  AgriEarlyWarning = "trajectory",
  AgriSplit = c("assignment", "data"),
  AgriModel = "training_summary",
  AgriTuning = c("results", "best", "outer_results"),
  AgriProbabilityCalibration = character(),
  AgriConformal = character(),
  AgriExplanation = c("importance", "partial_dependence"),
  AgriModelCard = c("table", "card"),
  AgriMultiTask = c("classification", "severity"),
  AgriCNDBayes = c("summary", "diagnostics", "rank_probability"),
  AgriCWT = "features", AgriSPASelection = c("selection", "cv_results")
)

.aps_uncertainty_note <- function(df) {
  cn <- tolower(names(df))
  has <- any(grepl(paste0("conf|_lo$|_hi$|lower|upper|std[._]error|",
                          "mcse|(^|_)se$|interval|quantile"), cn))
  if (has) {
    paste0("Interval/uncertainty columns are shown as stored; see the ",
           "producing function for method, level and resampling unit.")
  } else {
    paste0("Uncertainty not reported in this table: point values only; ",
           "do not read differences as established.")
  }
}

.aps_as_table <- function(v, nm) {
  if (is.data.frame(v)) return(tibble::as_tibble(v))
  if (is.matrix(v)) {
    df <- as.data.frame(v, stringsAsFactors = FALSE)
    if (!is.null(rownames(v)) && !identical(rownames(v),
                                            as.character(seq_len(nrow(v)))))
      df <- cbind(row_id = rownames(v), df, stringsAsFactors = FALSE)
    return(tibble::as_tibble(df))
  }
  if (is.atomic(v) && length(v)) {
    return(tibble::tibble(quantity = nm, value = format(v)))
  }
  tibble::tibble()
}

.aps_scalar_table <- function(x) {
  pr <- .aps_props(x)
  keep <- vapply(pr, function(z) is.atomic(z) && length(z) == 1L,
                 logical(1))
  # Array-like properties (thermal image, RGB, HSI cube, spectra matrix)
  # are summarised by dimension, never dumped pixel by pixel.
  dims <- vapply(pr, function(z) !is.null(dim(z)) && !is.data.frame(z),
                 logical(1))
  rows <- list()
  if (any(keep))
    rows$scalar <- tibble::tibble(
      quantity = names(pr)[keep],
      value = vapply(pr[keep], function(z) format(z), character(1)))
  if (any(dims))
    rows$dims <- tibble::tibble(
      quantity = paste0(names(pr)[dims], "_dim"),
      value = vapply(pr[dims], function(z)
        paste(dim(z), collapse = " x "), character(1)))
  if (!length(rows)) return(tibble::tibble(quantity = character(),
                                            value = character()))
  do.call(rbind, rows)
}

.aps_tidy_impl <- function(x, component = NULL, ...) {
  cls <- sub(".*::", "", class(x)[1L])
  pr <- .aps_props(x)
  tabular <- vapply(pr, function(z) is.data.frame(z) || is.matrix(z),
                    logical(1))
  available <- names(pr)[tabular]
  if (!is.null(component)) {
    if (!component %in% available)
      cli::cli_abort(paste0(
        "Component {.val {component}} is not a tabular component of ",
        "{.cls {cls}}. Available: {.val {available}}."))
    out <- .aps_as_table(pr[[component]], component)
    chosen <- component
  } else if (length(available)) {
    pref <- .aps_tidy_preference[[cls]]
    hit <- intersect(pref, available)
    chosen <- if (length(hit)) hit[1L] else available[1L]
    out <- .aps_as_table(pr[[chosen]], chosen)
  } else {
    chosen <- "summary"
    out <- .aps_scalar_table(x)
  }
  attr(out, "aps_component") <- chosen
  attr(out, "aps_uncertainty") <- .aps_uncertainty_note(out)
  attr(out, "aps_na_counts") <-
    vapply(out, function(z) sum(is.na(z)), integer(1))
  out
}

.aps_glance_impl <- function(x, ...) {
  cls <- sub(".*::", "", class(x)[1L])
  pr <- .aps_props(x)
  td <- .aps_tidy_impl(x)
  out <- list(result_class = cls,
              component = attr(td, "aps_component"),
              n_rows = nrow(td), n_cols = ncol(td),
              n_na = sum(attr(td, "aps_na_counts")))
  scalars <- pr[vapply(pr, function(z) is.atomic(z) && length(z) == 1L,
                       logical(1))]
  for (nm in names(scalars)) {
    if (!nm %in% names(out))
      out[[nm]] <- if (is.factor(scalars[[nm]]))
        as.character(scalars[[nm]]) else scalars[[nm]]
  }
  tibble::as_tibble(out)
}

.aps_table_classes <- function() list(
  AgriPlantDesign, AgriInstrument, AgriProtocol, AgriCalibration,
  AgriMeasurement, AgriPlantData, AgriPlantPlan, AgriChlorophyll,
  AgriPAM, AgriLightCurve, AgriCalibrationModel, AgriOJIP, AgriJIP,
  AgriGasExchange, AgriACi, AgriLightResponse, AgriPorometry,
  AgriWaterPotential, AgriWaterStatus, AgriThermal, AgriRGB,
  AgriThermalRGB, AgriNutrition, AgriSufficiency, AgriSalinity,
  AgriDRISNorms, AgriDRIS, AgriDRISBootstrap, AgriComposition,
  AgriCNDNorms, AgriCND, AgriCNDBootstrap, AgriDiagnosisComparison,
  AgriSpectrum, AgriHSI, AgriWaveletFeatures, AgriSensorFusion,
  AgriStressFingerprint, AgriEarlyWarning, AgriSplit, AgriModel,
  AgriTuning, AgriProbabilityCalibration, AgriConformal,
  AgriExplanation, AgriModelCard, AgriMultiTask, AgriCNDBayes,
  AgriCWT, AgriSPASelection
)

for (.cls in .aps_table_classes()) {
  S7::method(tidy, .cls) <-
    function(x, component = NULL, ...) .aps_tidy_impl(x, component, ...)
  S7::method(glance, .cls) <-
    function(x, ...) .aps_glance_impl(x, ...)
  S7::method(as_tibble, .cls) <-
    function(x, ...) .aps_tidy_impl(x, ...)
  S7::method(as.data.frame, .cls) <-
    function(x, row.names = NULL, optional = FALSE, ...)
      as.data.frame(.aps_tidy_impl(x, ...))
}
rm(.cls)

#' Format p-values without stars and never as zero
#'
#' @param p Numeric p-values.
#' @param digits Significant digits.
#' @return Character vector; values below `10^-digits` print as
#'   `<0.001`-style bounds, `NA` stays `NA`.
#' @export
aps_format_p <- function(p, digits = 3L) {
  if (!is.numeric(p)) cli::cli_abort("{.arg p} must be numeric.")
  digits <- as.integer(digits)
  bound <- 10^(-digits)
  out <- formatC(p, format = "f", digits = digits)
  small <- !is.na(p) & p < bound
  out[small] <- paste0("<", formatC(bound, format = "f", digits = digits))
  out[is.na(p)] <- NA_character_
  unname(out)
}

.aps_reading <- function(x, component) {
  cls <- sub(".*::", "", class(x)[1L])
  switch(cls,
    AgriDRIS = , AgriCND = paste0(
      "Indices are relative to the reference norms: the most negative ",
      "nutrient is the relatively most limiting one, not proof of a ",
      "causal deficiency; read with NBI/distance and the norms used."),
    AgriDRISBootstrap = , AgriCNDBootstrap = paste0(
      "Bootstrap intervals/rank probabilities over the declared ",
      "resampling unit; a rank probability is not a posterior ",
      "probability and interval coverage is not guaranteed nominal."),
    AgriJIP = paste0(
      "JIP-test parameters derive from the same OJIP transient and are ",
      "strongly correlated; Fv/Fm outside [0, 1] is flagged, and ",
      "Area/Sm carry the declared time unit."),
    AgriSufficiency = paste0(
      "Sufficiency classes compare concentrations with the supplied ",
      "ranges only; ranges are crop/stage specific and not transferable ",
      "without declaration."),
    AgriConformal = paste0(
      "Split-conformal guarantee is marginal over the calibration ",
      "distribution (Mondrian: within each pre-declared group), not ",
      "conditional on an individual site or treatment."),
    AgriCNDBayes = paste0(
      "Posterior CND indices under the declared prior and reference ",
      "population: a posterior probability below a declared threshold ",
      "is relative to those norms, not proof of causal deficiency."),
    AgriCWT = , AgriSPASelection = paste0(
      "Wavelet power / SPA-selected features are predictive features; ",
      "selection must be repeated inside each validation fold, and ",
      "edge (cone-of-influence) regions are declared, not interpreted."),
    AgriModel = , AgriTuning = , AgriExplanation = paste0(
      "Predictive performance/importance under the declared split; ",
      "association under leakage-aware validation, not a causal ",
      "physiological effect."),
    AgriEarlyWarning = paste0(
      "Threshold crossings are descriptive alerts against the declared ",
      "control/threshold, not confirmed stress onset."),
    AgriStressFingerprint = paste0(
      "Fingerprint values are scaled against the declared control; ",
      "scale and control choice drive the reading."),
    paste0("Descriptive quantities under the declared design, units ",
           "and protocol; not causal effects."))
}

#' Interpretation table for an agriPlantStress result
#'
#' Tidy table plus a declared reading (relative diagnosis, marginal
#' conformal guarantee, predictive-not-causal, ...) and uncertainty
#' status. The reading travels as an attribute and as a table note in
#' [aps_table()].
#' @param x An agriPlantStress S7 result object.
#' @param component Optional tabular component name.
#' @param ... Passed to [tidy()].
#' @return A tibble with `aps_reading`, `aps_uncertainty` and
#'   `aps_na_counts` attributes.
#' @export
aps_interpret_table <- function(x, component = NULL, ...) {
  out <- tidy(x, component = component, ...)
  attr(out, "aps_reading") <-
    .aps_reading(x, attr(out, "aps_component"))
  out
}

#' Render an agriPlantStress result as a formatted table
#'
#' Single tinytable renderer (HTML, LaTeX, Typst, Markdown) with
#' automatic notes on uncertainty and interpretation. Numeric columns
#' are rounded for display only; `format = "tibble"` returns the
#' unrounded data from the same source.
#' @param x An agriPlantStress S7 result object or a data frame.
#' @param component Optional tabular component name.
#' @param digits Rounding digits for display.
#' @param format Output format.
#' @param caption Optional caption.
#' @param ... Passed to [aps_interpret_table()].
#' @return A tinytable object, rendered text, or a tibble.
#' @export
aps_table <- function(x, component = NULL, digits = 3L,
                      format = c("tinytable", "html", "latex", "typst",
                                 "markdown", "tibble"),
                      caption = NULL, ...) {
  format <- match.arg(format)
  if (is.data.frame(x)) {
    df <- tibble::as_tibble(x)
    note <- .aps_uncertainty_note(df)
    reading <- paste0("Descriptive quantities as supplied; ",
                      "not causal effects.")
  } else {
    df <- aps_interpret_table(x, component = component, ...)
    note <- attr(df, "aps_uncertainty")
    reading <- attr(df, "aps_reading")
  }
  if (format == "tibble") return(df)
  disp <- as.data.frame(df)
  num <- vapply(disp, is.numeric, logical(1))
  disp[num] <- lapply(disp[num], round, digits = as.integer(digits))
  tt_out <- tinytable::tt(disp, caption = caption,
                          notes = c(note, reading))
  tt_out <- tinytable::style_tt(tt_out, fontsize = 0.9)
  if (format == "tinytable") return(tt_out)
  tinytable::save_tt(tt_out, output = format)
}

.aps_check_class <- function(x, classes, fn) {
  ok <- any(vapply(classes, function(cl) S7::S7_inherits(x, cl),
                   logical(1)))
  if (!ok)
    cli::cli_abort("{.fn {fn}} does not accept class {.cls {class(x)[1L]}}.")
  invisible(x)
}

#' Diagnosis table (DRIS/CND/sufficiency/comparison)
#' @param x An `AgriDRIS`, `AgriCND`, `AgriSufficiency` or
#'   `AgriDiagnosisComparison` object.
#' @param ... Passed to [aps_table()].
#' @return See [aps_table()].
#' @export
aps_table_diagnosis <- function(x, ...) {
  .aps_check_class(x, list(AgriDRIS, AgriCND, AgriSufficiency,
                           AgriDiagnosisComparison),
                   "aps_table_diagnosis")
  aps_table(x, ...)
}

#' JIP-test parameter table
#' @param x An `AgriJIP` object.
#' @param ... Passed to [aps_table()] (e.g. `component = "summary"`).
#' @return See [aps_table()].
#' @export
aps_table_jip <- function(x, ...) {
  .aps_check_class(x, list(AgriJIP), "aps_table_jip")
  aps_table(x, ...)
}

#' Bootstrap interval/rank table (DRIS/CND)
#' @param x An `AgriDRISBootstrap` or `AgriCNDBootstrap` object.
#' @param ... Passed to [aps_table()] (e.g.
#'   `component = "rank_probability"`).
#' @return See [aps_table()].
#' @export
aps_table_bootstrap <- function(x, ...) {
  .aps_check_class(x, list(AgriDRISBootstrap, AgriCNDBootstrap),
                   "aps_table_bootstrap")
  aps_table(x, ...)
}

#' Predictive-model table (model/tuning/explanation/conformal)
#' @param x An `AgriModel`, `AgriTuning`, `AgriExplanation` or
#'   `AgriConformal` object.
#' @param ... Passed to [aps_table()].
#' @return See [aps_table()].
#' @export
aps_table_model <- function(x, ...) {
  .aps_check_class(x, list(AgriModel, AgriTuning, AgriExplanation,
                           AgriConformal), "aps_table_model")
  aps_table(x, ...)
}

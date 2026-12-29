# Chlorophyll-meter analysis ----------------------------------------------

.aps_chl_value <- function(x, column = NULL) {
  if (S7::S7_inherits(x, AgriChlorophyll)) {
    data <- x@data
    if (is.null(column)) {
      if (length(x@value_columns) != 1L) {
        cli::cli_abort("{.arg column} is required when the object contains multiple chlorophyll indices.")
      }
      column <- x@value_columns[[1L]]
    }
  } else if (is.data.frame(x)) {
    data <- x
    if (is.null(column)) cli::cli_abort("{.arg column} is required for a data.frame.")
  } else {
    cli::cli_abort("{.arg x} must be an AgriChlorophyll or data.frame.")
  }
  if (!column %in% names(data)) cli::cli_abort("Column {.field {column}} was not found.")
  z <- suppressWarnings(as.numeric(data[[column]]))
  list(data = data, value = z, column = column)
}

#' Construct a chlorophyll-meter object
#'
#' @param x Data frame or `AgriMeasurement`.
#' @param value Character vector of columns containing optical index values.
#' @param index Index labels corresponding to `value`: SPAD, CCI, ICF_total,
#'   ICF_a, ICF_b, or custom.
#' @param instrument Optional chlorophyll-meter `AgriInstrument`.
#' @param protocol Optional `AgriProtocol`.
#' @param reference Optional reference information.
#' @param derived Whether the index values were derived after acquisition.
#' @param metadata Additional metadata.
#' @return An `AgriChlorophyll`.
#' @export
aps_chlorophyll <- function(x, value, index = "custom", instrument = NULL,
                            protocol = NULL, reference = NULL,
                            derived = FALSE, metadata = list()) {
  if (S7::S7_inherits(x, AgriMeasurement)) {
    data <- x@data
    if (is.null(instrument)) instrument <- x@instrument
    if (is.null(protocol)) protocol <- x@protocol
  } else if (is.data.frame(x)) {
    data <- x
  } else {
    cli::cli_abort("{.arg x} must be a data.frame or AgriMeasurement.")
  }

  value <- .aps_chr(value, "value")
  .aps_has_cols(data, value)
  index <- .aps_chr(index, "index")
  if (length(index) == 1L && length(value) > 1L) index <- rep(index, length(value))
  if (length(index) != length(value)) {
    cli::cli_abort("{.arg index} must have one label per {.arg value} column.")
  }
  allowed <- c("SPAD","CCI","ICF","ICF_total","ICF_a","ICF_b","custom")
  if (any(!index %in% allowed)) {
    cli::cli_abort("Unsupported chlorophyll index label.")
  }
  if (!is.null(instrument)) {
    S7::check_is_S7(instrument, AgriInstrument, arg = "instrument")
    if (instrument@type != "chlorophyll_meter") {
      cli::cli_abort("{.arg instrument} must have type 'chlorophyll_meter'.")
    }
  }
  if (!is.null(protocol)) S7::check_is_S7(protocol, AgriProtocol, arg = "protocol")
  if (!is.logical(derived) || length(derived) != 1L || is.na(derived)) {
    cli::cli_abort("{.arg derived} must be TRUE or FALSE.")
  }

  AgriChlorophyll(
    data = as.data.frame(data, stringsAsFactors = FALSE),
    index_type = index,
    value_columns = value,
    instrument = instrument,
    protocol = protocol,
    reference = reference,
    derived = derived,
    metadata = c(.aps_list(metadata, "metadata"),
                 list(created_at = .aps_timestamp()))
  )
}

#' Construct a SPAD chlorophyll-index object
#'
#' @param x Data frame or AgriMeasurement.
#' @param value SPAD column name.
#' @param instrument Optional instrument.
#' @param protocol Optional protocol.
#' @param reference Optional reference.
#' @return An `AgriChlorophyll`.
#' @export
aps_spad <- function(x, value = "SPAD", instrument = NULL, protocol = NULL,
                     reference = NULL) {
  aps_chlorophyll(x, value = value, index = "SPAD",
                  instrument = instrument, protocol = protocol,
                  reference = reference)
}

#' Construct a Falker Chlorophyll Index object
#'
#' @param x Data frame or AgriMeasurement.
#' @param total Total ICF column.
#' @param chlorophyll_a Optional chlorophyll-a-index column.
#' @param chlorophyll_b Optional chlorophyll-b-index column.
#' @param instrument Optional Falker clorofiLOG instrument.
#' @param protocol Optional acquisition protocol.
#' @param model clorofiLOG model.
#' @param reference Optional reference measurement.
#' @return An `AgriChlorophyll`.
#' @export
aps_clorofilog <- function(x, total = "ICF_total", chlorophyll_a = NULL,
                           chlorophyll_b = NULL, instrument = NULL,
                           protocol = NULL,
                           model = c("CFL2060", "CFL1030"),
                           reference = NULL) {
  model <- match.arg(model)
  if (is.null(instrument)) {
    instrument <- aps_instrument(
      "chlorophyll_meter",
      manufacturer = "Falker",
      model = paste("clorofiLOG", model),
      profile = if (model == "CFL2060")
        "falker_clorofilog_cfl2060" else "falker_clorofilog_cfl1030"
    )
  }
  if (!instrument@profile %in%
      c("falker_clorofilog_cfl1030","falker_clorofilog_cfl2060")) {
    cli::cli_abort("{.arg instrument} is not registered as a Falker clorofiLOG profile.")
  }
  profile_model <- if (identical(instrument@profile, "falker_clorofilog_cfl1030")) "CFL1030" else "CFL2060"
  if (!identical(profile_model, model)) {
    cli::cli_abort("Instrument profile {.val {instrument@profile}} does not match {.arg model} {.val {model}}.")
  }
  values <- total
  indices <- "ICF_total"
  if (!is.null(chlorophyll_a)) {
    values <- c(values, chlorophyll_a); indices <- c(indices, "ICF_a")
  }
  if (!is.null(chlorophyll_b)) {
    values <- c(values, chlorophyll_b); indices <- c(indices, "ICF_b")
  }
  out <- aps_chlorophyll(
    x, value = values, index = indices,
    instrument = instrument, protocol = protocol, reference = reference,
    metadata = list(
      model = model,
      index_note = paste(
        "ICF values are dimensionless Falker optical indices.",
        "They are not absolute chlorophyll concentrations without calibration."
      )
    )
  )
  out
}

.aps_detect_column <- function(nms, aliases, field = "column") {
  nn <- .aps_norm_colname(nms)
  aa <- unique(.aps_norm_colname(aliases))
  aa <- aa[nzchar(aa)]
  hit <- which(nn %in% aa)
  if (!length(hit)) return(NULL)
  if (length(hit) > 1L) {
    cli::cli_abort(c(
      "Ambiguous columns for {.field {field}}: {paste(nms[hit], collapse = ', ')}.",
      "i" = "Supply {.arg mapping} explicitly to choose the source column."
    ))
  }
  nms[hit[[1L]]]
}

#' Read an exported Falker clorofiLOG table
#'
#' @param path CSV, TSV/TXT, or XLSX/XLS path.
#' @param model `CFL2060` or `CFL1030`.
#' @param mapping Optional named mapping. Canonical names are `ICF_total`,
#'   `ICF_a`, `ICF_b`, `latitude`, `longitude`, `point`, and `timestamp`.
#' @param ... Additional reader arguments.
#' @return An `AgriChlorophyll`.
#' @details Because Falker export schemas can vary by software generation and
#'   locale, automatic mapping is conservative. When a field is not recognized,
#'   supply `mapping` explicitly. The function never reconstructs the proprietary
#'   ICF algorithm from raw transmittances.
#' @export
aps_read_clorofilog <- function(path, model = c("CFL2060", "CFL1030"),
                                mapping = NULL, ...) {
  model <- match.arg(model)
  profile <- if (model == "CFL2060")
    "falker_clorofilog_cfl2060" else "falker_clorofilog_cfl1030"

  instrument <- aps_instrument(
    "chlorophyll_meter", manufacturer = "Falker",
    model = paste("clorofiLOG", model), profile = profile
  )
  m <- aps_import(path, profile = profile, instrument = instrument, ...)
  d <- m@data

  if (!is.null(mapping)) {
    if (is.null(names(mapping))) cli::cli_abort("{.arg mapping} must be named.")
    miss <- setdiff(unname(mapping), names(d))
    if (length(miss)) {
      cli::cli_abort("Mapped source columns are missing: {paste(miss, collapse = ', ')}.")
    }
    if (anyDuplicated(unname(mapping))) {
      cli::cli_abort("Each source column may be mapped to only one canonical field.")
    }
    for (nm in names(mapping)) {
      src <- mapping[[nm]]
      if (src != nm && nm %in% names(d)) {
        cli::cli_abort("Renaming {.field {src}} to {.field {nm}} would collide with an existing column.")
      }
      names(d)[names(d) == src] <- nm
    }
  } else {
    aliases <- list(
      ICF_total = c("ICF_total","ICF","TOTAL","Total","Clorofila Total","Chlorophyll Total"),
      ICF_a = c("ICF_a","CL A","CLA","Cl A","Clorofila A","Chlorophyll A"),
      ICF_b = c("ICF_b","CL B","CLB","Cl B","Clorofila B","Chlorophyll B"),
      latitude = c("latitude","lat","Latitude"),
      longitude = c("longitude","lon","lng","Longitude"),
      point = c("point","ponto","Point","Ponto"),
      timestamp = c("timestamp","date time","data hora","DateTime")
    )
    for (nm in names(aliases)) {
      src <- .aps_detect_column(names(d), aliases[[nm]], field = nm)
      if (!is.null(src) && src != nm) {
        if (nm %in% names(d)) {
          cli::cli_abort("Detected {.field {src}} for {.field {nm}}, but {.field {nm}} already exists; supply {.arg mapping}.")
        }
        names(d)[names(d) == src] <- nm
      }
    }
  }

  if (!"ICF_total" %in% names(d)) {
    cli::cli_abort(c(
      "No total Falker Chlorophyll Index column was recognized.",
      "i" = "Provide {.arg mapping}, for example c(ICF_total = 'TOTAL')."
    ))
  }
  # Preserve imported provenance and protocol; only standardize column names.
  m@data <- d
  aps_clorofilog(
    m, total = "ICF_total",
    chlorophyll_a = if ("ICF_a" %in% names(d)) "ICF_a" else NULL,
    chlorophyll_b = if ("ICF_b" %in% names(d)) "ICF_b" else NULL,
    instrument = instrument, protocol = m@protocol, model = model
  )
}

#' Summarise chlorophyll indices
#'
#' @param x AgriChlorophyll.
#' @param by Optional grouping columns.
#' @param na.rm Remove missing values.
#' @return A data frame with n, mean, sd, median, minimum, and maximum.
#' @export
aps_chl_summary <- function(x, by = NULL, na.rm = TRUE) {
  S7::check_is_S7(x, AgriChlorophyll, arg = "x")
  d <- x@data
  by <- if (is.null(by)) character() else .aps_chr(by, "by")
  .aps_has_cols(d, by)
  vals <- x@value_columns

  groups <- if (!length(by)) {
    list(all = seq_len(nrow(d)))
  } else {
    split(seq_len(nrow(d)), interaction(d[by], drop = TRUE, lex.order = TRUE))
  }

  out <- list()
  k <- 0L
  for (g in names(groups)) {
    ii <- groups[[g]]
    base <- if (length(by)) d[ii[[1L]], by, drop = FALSE] else data.frame(.group = "all")
    for (v in vals) {
      z <- suppressWarnings(as.numeric(d[[v]][ii]))
      k <- k + 1L
      out[[k]] <- cbind(
        base,
        data.frame(
          index = v,
          n = sum(!is.na(z)),
          mean = mean(z, na.rm = na.rm),
          sd = stats::sd(z, na.rm = na.rm),
          median = stats::median(z, na.rm = na.rm),
          min = min(z, na.rm = na.rm),
          max = max(z, na.rm = na.rm),
          stringsAsFactors = FALSE
        )
      )
    }
  }
  ans <- do.call(rbind, out)
  rownames(ans) <- NULL
  ans
}

#' Express a chlorophyll index relative to a reference
#'
#' @param x AgriChlorophyll.
#' @param reference Numeric scalar, named reference, or function returning a
#'   reference value from the index vector.
#' @param column Index column.
#' @param method Ratio, difference, or percent of reference.
#' @return A data frame containing the original data and the derived column.
#' @export
aps_chl_relative <- function(x, reference, column = NULL,
                             method = c("ratio","difference","percent")) {
  method <- match.arg(method)
  z <- .aps_chl_value(x, column)
  ref <- if (is.function(reference)) reference(z$value) else reference
  if (!is.numeric(ref) || length(ref) != 1L || !is.finite(ref)) {
    cli::cli_abort("{.arg reference} must resolve to one finite numeric value.")
  }
  if (method %in% c("ratio","percent") && ref == 0) {
    cli::cli_abort("Reference must be non-zero for ratio/percent methods.")
  }
  out <- z$data
  nm <- paste0(z$column, "_", method)
  out[[nm]] <- switch(
    method,
    ratio = z$value / ref,
    difference = z$value - ref,
    percent = 100 * z$value / ref
  )
  attr(out, "reference") <- ref
  out
}

#' Calibrate an optical chlorophyll index against laboratory chlorophyll
#'
#' @param x AgriChlorophyll.
#' @param lab_chlorophyll Numeric vector or column name in `x@data`.
#' @param column Optical-index column.
#' @param model Linear or quadratic regression.
#' @param response_name Name of the laboratory response.
#' @param response_unit Unit of the laboratory response.
#' @return An `AgriCalibrationModel`.
#' @export
aps_chl_calibrate <- function(x, lab_chlorophyll, column = NULL,
                              model = c("linear","quadratic"),
                              response_name = "lab_chlorophyll",
                              response_unit = "") {
  model <- match.arg(model)
  z <- .aps_chl_value(x, column)
  y <- if (is.character(lab_chlorophyll) && length(lab_chlorophyll) == 1L &&
           lab_chlorophyll %in% names(z$data)) {
    suppressWarnings(as.numeric(z$data[[lab_chlorophyll]]))
  } else suppressWarnings(as.numeric(lab_chlorophyll))
  if (length(y) != length(z$value)) {
    cli::cli_abort("{.arg lab_chlorophyll} must have one value per observation.")
  }
  ok <- is.finite(z$value) & is.finite(y)
  if (sum(ok) < if (model == "linear") 3L else 4L) {
    cli::cli_abort("Too few complete observations for calibration.")
  }
  dd <- data.frame(index = z$value[ok], response = y[ok])
  fit <- if (model == "linear") {
    stats::lm(response ~ index, data = dd)
  } else {
    stats::lm(response ~ index + I(index^2), data = dd)
  }
  AgriCalibrationModel(
    fit = fit,
    method = model,
    index_column = z$column,
    response_name = .aps_scalar_chr(response_name, "response_name"),
    response_unit = .aps_scalar_chr(response_unit, "response_unit", allow_empty = TRUE),
    metadata = list(
      n = nrow(dd),
      created_at = .aps_timestamp(),
      warning = paste(
        "This model is study-specific. Do not transfer it to another species,",
        "growth stage, instrument, or protocol without external validation."
      )
    )
  )
}

#' Predict laboratory chlorophyll from a study-specific calibration
#'
#' @param calibration AgriCalibrationModel.
#' @param newdata AgriChlorophyll, data frame, or numeric index values.
#' @param column Optional optical-index column.
#' @param interval None, confidence, or prediction.
#' @param level Interval level.
#' @return Numeric predictions or a prediction matrix.
#' @export
aps_chl_predict <- function(calibration, newdata, column = NULL,
                            interval = c("none","confidence","prediction"),
                            level = 0.95) {
  S7::check_is_S7(calibration, AgriCalibrationModel, arg = "calibration")
  interval <- match.arg(interval)
  if (S7::S7_inherits(newdata, AgriChlorophyll)) {
    z <- .aps_chl_value(newdata, column %||% calibration@index_column)$value
  } else if (is.data.frame(newdata)) {
    col <- column %||% calibration@index_column
    if (!col %in% names(newdata)) cli::cli_abort("Calibration index column was not found.")
    z <- suppressWarnings(as.numeric(newdata[[col]]))
  } else {
    z <- suppressWarnings(as.numeric(newdata))
  }
  nd <- data.frame(index = z)
  if (interval == "none") return(as.numeric(stats::predict(calibration@fit, newdata = nd)))
  stats::predict(calibration@fit, newdata = nd, interval = interval, level = level)
}

#' Fit a simple longitudinal chlorophyll-index trend
#'
#' @param x AgriChlorophyll.
#' @param time Time column.
#' @param column Index column.
#' @param group Optional grouping columns included as fixed effects.
#' @param degree Polynomial degree, 1 or 2.
#' @return A base-R `lm` object with metadata attributes.
#' @export
aps_chl_curve <- function(x, time, column = NULL, group = NULL, degree = 1L) {
  S7::check_is_S7(x, AgriChlorophyll, arg = "x")
  z <- .aps_chl_value(x, column)
  time <- .aps_scalar_chr(time, "time")
  if (!time %in% names(z$data)) cli::cli_abort("Time column was not found.")
  degree <- as.integer(degree)
  if (!degree %in% c(1L,2L)) cli::cli_abort("{.arg degree} must be 1 or 2.")
  group <- if (is.null(group)) character() else .aps_chr(group, "group")
  .aps_has_cols(z$data, group)

  dd <- z$data
  dd$.aps_y <- z$value
  dd$.aps_time <- suppressWarnings(as.numeric(dd[[time]]))
  rhs <- if (degree == 1L) ".aps_time" else ".aps_time + I(.aps_time^2)"
  if (length(group)) rhs <- paste(rhs, paste(group, collapse = " + "), sep = " + ")
  f <- stats::as.formula(paste(".aps_y ~", rhs))
  fit <- stats::lm(f, data = dd)
  attr(fit, "agriPlantStress_note") <- paste(
    "This is a descriptive fixed-effect trend in 0.2.0.",
    "Use repeated-measures/mixed modelling in the dedicated inference module",
    "for experimental conclusions when observations are dependent."
  )
  fit
}

# A small compatibility helper because base R has no infix null-coalescing operator.
`%||%` <- function(x, y) if (is.null(x)) y else x

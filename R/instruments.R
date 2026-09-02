# Instruments, protocols, calibration, import, QC ------------------------

#' Register an instrument
#'
#' @param type Registered instrument type.
#' @param manufacturer Manufacturer name.
#' @param model Model name.
#' @param serial Serial number.
#' @param firmware Firmware identifier.
#' @param calibration_date Optional calibration date.
#' @param metadata Named list of additional metadata.
#' @param profile Optional registered profile. If omitted, the default profile
#'   for `type` is used.
#' @return An `AgriInstrument`.
#' @export
aps_instrument <- function(type, manufacturer = "", model = "", serial = "",
                           firmware = "", calibration_date = NULL,
                           metadata = list(), profile = NULL) {
  type <- .aps_scalar_chr(type, "type")
  row <- .aps_profile_row(profile = profile, type = type)
  if (!is.null(profile) && row$instrument_type != type) {
    cli::cli_abort("Profile {.val {profile}} is registered for instrument type {.val {row$instrument_type}}, not {.val {type}}.")
  }
  manufacturer <- .aps_scalar_chr(manufacturer, "manufacturer", allow_empty = TRUE)
  model <- .aps_scalar_chr(model, "model", allow_empty = TRUE)
  serial <- .aps_scalar_chr(serial, "serial", allow_empty = TRUE)
  firmware <- .aps_scalar_chr(firmware, "firmware", allow_empty = TRUE)
  metadata <- .aps_list(metadata, "metadata")
  if (!is.null(calibration_date)) {
    calibration_date <- tryCatch(as.Date(calibration_date),
                                 error = function(e) cli::cli_abort("{.arg calibration_date} must be coercible to Date."))
  }

  AgriInstrument(
    type = type,
    profile = row$profile,
    manufacturer = manufacturer,
    model = model,
    serial = serial,
    firmware = firmware,
    calibration_date = calibration_date,
    metadata = c(metadata, list(lifecycle = row$lifecycle))
  )
}

#' Define an acquisition protocol
#'
#' @param instrument An `AgriInstrument`.
#' @param protocol_id Stable protocol identifier.
#' @param settings Named list of acquisition settings.
#' @param adaptation Optional adaptation information (for example dark
#'   adaptation duration for fluorescence).
#' @param operator Operator identifier.
#' @param metadata Additional protocol metadata.
#' @return An `AgriProtocol`.
#' @export
aps_protocol <- function(instrument, protocol_id, settings = list(),
                         adaptation = NULL, operator = "", metadata = list()) {
  S7::check_is_S7(instrument, AgriInstrument, arg = "instrument")
  protocol_id <- .aps_scalar_chr(protocol_id, "protocol_id")
  settings <- .aps_list(settings, "settings")
  operator <- .aps_scalar_chr(operator, "operator", allow_empty = TRUE)
  metadata <- .aps_list(metadata, "metadata")

  AgriProtocol(
    instrument = instrument,
    protocol_id = protocol_id,
    settings = settings,
    adaptation = adaptation,
    operator = operator,
    metadata = c(metadata, list(created_at = .aps_timestamp()))
  )
}

#' Record instrument calibration
#'
#' @param instrument An `AgriInstrument`.
#' @param date Calibration date.
#' @param method Calibration method.
#' @param reference Optional reference material/device.
#' @param coefficients Optional calibration coefficients.
#' @param pass Logical pass/fail status or `NA`.
#' @param metadata Additional calibration metadata.
#' @return An `AgriCalibration`.
#' @export
aps_calibration <- function(instrument, date, method, reference = NULL,
                            coefficients = NULL, pass = NA, metadata = list()) {
  S7::check_is_S7(instrument, AgriInstrument, arg = "instrument")
  date <- tryCatch(as.Date(date),
                   error = function(e) cli::cli_abort("{.arg date} must be coercible to Date."))
  method <- .aps_scalar_chr(method, "method")
  if (!is.logical(pass) || length(pass) != 1L) {
    cli::cli_abort("{.arg pass} must be TRUE, FALSE, or NA.")
  }
  metadata <- .aps_list(metadata, "metadata")

  AgriCalibration(
    instrument = instrument,
    date = date,
    method = method,
    reference = reference,
    coefficients = coefficients,
    pass = pass,
    metadata = c(metadata, list(recorded_at = .aps_timestamp()))
  )
}

#' Construct an instrument-linked measurement
#'
#' @param data Data frame of measurements.
#' @param instrument An `AgriInstrument`.
#' @param protocol An `AgriProtocol`.
#' @param unit Unit metadata.
#' @param timestamp A vector or column name containing acquisition times.
#' @param subject_id A vector or column name containing experimental subjects.
#' @param derived Whether the supplied values are derived rather than directly
#'   measured.
#' @param provenance Optional provenance metadata.
#' @return An `AgriMeasurement`.
#' @export
aps_measurement <- function(data, instrument, protocol, unit = NULL,
                            timestamp = NULL, subject_id = NULL,
                            derived = FALSE, provenance = NULL) {
  if (!is.data.frame(data)) cli::cli_abort("{.arg data} must be a data.frame.")
  S7::check_is_S7(instrument, AgriInstrument, arg = "instrument")
  S7::check_is_S7(protocol, AgriProtocol, arg = "protocol")
  if (!identical(protocol@instrument@type, instrument@type) ||
      !identical(protocol@instrument@profile, instrument@profile)) {
    cli::cli_abort("The protocol instrument does not match {.arg instrument}.")
  }
  if (!is.logical(derived) || length(derived) != 1L || is.na(derived)) {
    cli::cli_abort("{.arg derived} must be TRUE or FALSE.")
  }

  timestamp <- .aps_match_col_or_vector(timestamp, data, "timestamp")
  subject_id <- .aps_match_col_or_vector(subject_id, data, "subject_id")
  if (is.null(provenance)) provenance <- .aps_provenance(source = "measurement")
  provenance <- .aps_list(provenance, "provenance")

  AgriMeasurement(
    data = as.data.frame(data, stringsAsFactors = FALSE),
    instrument = instrument,
    protocol = protocol,
    unit = unit,
    timestamp = timestamp,
    subject_id = subject_id,
    derived = derived,
    provenance = provenance
  )
}

#' Import an instrument table using a registered profile
#'
#' @param path Path to CSV, TSV/TXT, RDS, or optionally XLSX.
#' @param profile Registered instrument profile.
#' @param instrument Optional `AgriInstrument`. If omitted, a generic instrument
#'   is constructed from the profile.
#' @param mapping Optional named character vector whose names are canonical
#'   output names and values are source column names.
#' @param ... Passed to the underlying reader where applicable.
#' @return An `AgriMeasurement`.
#' @export
aps_import <- function(path, profile, instrument = NULL, mapping = NULL, ...) {
  if (!file.exists(path)) cli::cli_abort("File does not exist: {.file {path}}.")
  profile <- .aps_scalar_chr(profile, "profile")
  row <- .aps_profile_row(profile = profile)
  if (is.null(instrument)) {
    instrument <- aps_instrument(row$instrument_type, profile = profile)
  } else {
    S7::check_is_S7(instrument, AgriInstrument, arg = "instrument")
    if (!identical(instrument@profile, profile)) {
      cli::cli_abort("Instrument profile and requested {.arg profile} differ.")
    }
  }

  ext <- tolower(tools::file_ext(path))
  dots <- list(...)
  if (identical(ext, "csv")) {
    data <- do.call(utils::read.csv,
                    c(list(file = path, stringsAsFactors = FALSE), dots))
  } else if (ext %in% c("tsv", "txt")) {
    data <- do.call(utils::read.delim,
                    c(list(file = path, stringsAsFactors = FALSE), dots))
  } else if (identical(ext, "rds")) {
    data <- readRDS(path)
  } else if (ext %in% c("xlsx", "xls")) {
    if (!requireNamespace("readxl", quietly = TRUE)) {
      cli::cli_abort("Package {.pkg readxl} is required to import Excel files.")
    }
    data <- as.data.frame(do.call(readxl::read_excel,
                                  c(list(path = path), dots)))
  } else {
    cli::cli_abort("Unsupported file extension {.val {ext}}.")
  }
  if (!is.data.frame(data)) cli::cli_abort("Imported object is not tabular.")

  if (!is.null(mapping)) {
    if (is.null(names(mapping)) || any(!nzchar(names(mapping)))) {
      cli::cli_abort("{.arg mapping} must be named: canonical_name = source_name.")
    }
    missing <- setdiff(unname(mapping), names(data))
    if (length(missing)) cli::cli_abort("Mapped source columns are missing: {paste(missing, collapse = ', ')}.")
    for (nm in names(mapping)) names(data)[names(data) == mapping[[nm]]] <- nm
  }

  protocol <- aps_protocol(
    instrument,
    protocol_id = paste0("import-", profile),
    settings = list(file_extension = ext)
  )
  aps_measurement(
    data,
    instrument = instrument,
    protocol = protocol,
    derived = FALSE,
    provenance = .aps_provenance(
      source = "file_import",
      details = list(
        path = normalizePath(path, winslash = "/", mustWork = TRUE),
        md5 = .aps_file_md5(path),
        profile = profile
      )
    )
  )
}

#' Apply generic and profile-aware quality-control rules
#'
#' @param x `AgriMeasurement`, `AgriPlantData`, or data frame.
#' @param rules Optional named list of user rules. Each rule is a function that
#'   receives a data frame and returns a logical vector where `TRUE` means a
#'   flagged row.
#' @param action `flag`, `error`, or `repair`. Version 0.1.0 never changes
#'   scientific measurement values automatically; `repair` is restricted to
#'   safe metadata operations and otherwise behaves as `flag`.
#' @param audit Whether to record rule metadata.
#' @return An object of class `aps_qc`.
#' @export
aps_qc <- function(x, rules = NULL, action = c("flag", "error", "repair"),
                   audit = TRUE) {
  action <- match.arg(action)
  profile <- NULL
  if (S7::S7_inherits(x, AgriMeasurement)) {
    data <- x@data
    profile <- x@instrument@profile
  } else if (S7::S7_inherits(x, AgriPlantData)) {
    data <- x@data
  } else if (is.data.frame(x)) {
    data <- x
  } else {
    cli::cli_abort("{.arg x} must be AgriMeasurement, AgriPlantData, or data.frame.")
  }

  n <- nrow(data)
  flags <- data.frame(row = seq_len(n), stringsAsFactors = FALSE)
  flags$missing_any <- if (n) apply(is.na(data), 1L, any) else logical()
  flags$nonfinite_numeric <- FALSE
  num <- vapply(data, is.numeric, logical(1))
  if (any(num) && n) {
    flags$nonfinite_numeric <- apply(data[num], 1L, function(z) any(!is.finite(z) & !is.na(z)))
  }
  flags$duplicate_row <- if (n) duplicated(data) | duplicated(data, fromLast = TRUE) else logical()

  if (identical(profile, "generic_spad")) {
    spad_col <- intersect(c("SPAD", "spad", "Spad"), names(data))
    if (length(spad_col)) {
      z <- suppressWarnings(as.numeric(data[[spad_col[[1L]]]]))
      flags$spad_outside_instrument_scale <- !is.na(z) & (z < 0 | z > 100)
    }
  }

  if (profile %in% c("falker_clorofilog_cfl1030","falker_clorofilog_cfl2060")) {
    icf_cols <- intersect(c("ICF_total","ICF_a","ICF_b","ICF","TOTAL","CL A","CL B"),
                          names(data))
    if (length(icf_cols)) {
      mat <- sapply(data[icf_cols], function(z) suppressWarnings(as.numeric(z)))
      if (is.null(dim(mat))) mat <- matrix(mat, ncol = 1L)
      flags$falker_icf_negative <- apply(mat, 1L, function(z)
        any(is.finite(z) & z < 0))
      if (identical(profile,"falker_clorofilog_cfl1030")) {
        flags$cfl1030_icf_outside_documented_scale <- apply(mat, 1L, function(z)
          any(is.finite(z) & z > 100))
      }
    }
  }

  if (!is.null(rules)) {
    if (!is.list(rules) || is.null(names(rules))) cli::cli_abort("{.arg rules} must be a named list of functions.")
    for (nm in names(rules)) {
      f <- rules[[nm]]
      if (!is.function(f)) cli::cli_abort("QC rule {.val {nm}} is not a function.")
      z <- f(data)
      if (!is.logical(z) || length(z) != n) {
        cli::cli_abort("QC rule {.val {nm}} must return one logical value per row.")
      }
      z[is.na(z)] <- TRUE
      flags[[nm]] <- z
    }
  }

  rule_cols <- setdiff(names(flags), "row")
  flags$any_flag <- if (length(rule_cols) && n) apply(flags[rule_cols], 1L, any) else rep(FALSE, n)
  summary <- data.frame(
    rule = rule_cols,
    n_flagged = vapply(rule_cols, function(nm) sum(flags[[nm]], na.rm = TRUE), numeric(1)),
    stringsAsFactors = FALSE
  )

  if (action == "error" && any(flags$any_flag)) {
    cli::cli_abort("Quality-control flags were detected. Run with {.code action = 'flag'} to inspect them.")
  }
  if (action == "repair" && any(flags$any_flag)) {
    cli::cli_warn("Version 0.1.0 does not modify scientific measurement values automatically; flagged data are returned unchanged.")
  }

  audit_info <- if (isTRUE(audit)) {
    list(timestamp = .aps_timestamp(), profile = profile, action = action,
         rules = rule_cols, package_version = .aps_pkg_version())
  } else list()

  .aps_new_qc(data, flags, summary, audit_info)
}

#' Report package capabilities
#'
#' @return A data frame describing instrument profiles and version status.
#' @export
aps_capabilities <- function() {
  p <- .aps_profiles_data()
  p$release <- "0.2.0"
  p$implemented_now <- p$lifecycle == "stable"
  p$note <- ifelse(
    p$implemented_now,
    "instrument registry/import contract available; specialist physiology algorithms are versioned separately",
    "profile reserved; specialist implementation planned"
  )
  p
}

#' Diagnose the local agriPlantStress environment
#'
#' @param backends Check optional scientific backends.
#' @param instruments Check the instrument registry.
#' @param optional Include optional packages.
#' @return An object of class `aps_doctor`.
#' @export
aps_doctor <- function(backends = TRUE, instruments = TRUE, optional = TRUE) {
  checks <- list()
  add <- function(component, ok, detail) {
    checks[[length(checks) + 1L]] <<- data.frame(
      component = component, ok = isTRUE(ok), detail = detail,
      stringsAsFactors = FALSE
    )
  }

  add("R >= 4.3.0", getRversion() >= "4.3.0", as.character(getRversion()))
  s7v <- tryCatch(as.character(utils::packageVersion("S7")), error = function(e) NA_character_)
  add("S7 >= 0.2.2", !is.na(s7v) && utils::compareVersion(s7v, "0.2.2") >= 0, s7v)
  add("demo assets", dir.exists(system.file("extdata", "demo", package = "agriPlantStress")),
      system.file("extdata", "demo", package = "agriPlantStress"))

  if (isTRUE(instruments)) {
    p <- .aps_profiles_data()
    add("instrument registry", nrow(p) >= 13L && !anyDuplicated(p$profile),
        paste(nrow(p), "registered profiles"))
  }

  if (isTRUE(optional)) {
    for (z in c("readxl", "units", "tibble", "knitr", "rmarkdown", "testthat")) {
      add(paste0("optional:", z), requireNamespace(z, quietly = TRUE),
          if (requireNamespace(z, quietly = TRUE))
            as.character(utils::packageVersion(z)) else "not installed")
    }
  }

  if (isTRUE(backends)) {
    add("specialist backends", TRUE,
        "physiology/wavelet/AI backends are intentionally deferred beyond 0.1.0")
  }

  out <- do.call(rbind, checks)
  structure(list(checks = out, all_core_ok = all(out$ok[!grepl("^optional:", out$component)])),
            class = "aps_doctor")
}

#' Return registered instrument profiles
#'
#' @return A data frame with instrument types, profiles, scope, and lifecycle.
#' @export
aps_instrument_profiles <- function() {
  .aps_profiles_data()
}

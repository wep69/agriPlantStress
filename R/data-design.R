# Data, design, provenance -------------------------------------------------

#' Define an agronomic experimental design
#'
#' Creates an explicit design object. The experimental unit is required so
#' downstream validation can distinguish independent replication from repeated
#' or technical measurements.
#'
#' @param type Design type: `CRD`, `RCBD`, `factorial`, `split_plot`,
#'   `repeated_measures`, `longitudinal`, or `custom`.
#' @param treatments Character vector of treatment labels.
#' @param blocks Optional block identifiers or a block-column name.
#' @param subjects Optional subject identifiers or subject-column name.
#' @param time Optional time values or time-column name.
#' @param hierarchy Optional named list describing nested levels.
#' @param experimental_unit Name of the column identifying the independent
#'   experimental unit.
#' @param ... Additional metadata stored in the design.
#' @return An `AgriPlantDesign` object.
#' @export
aps_design <- function(type, treatments, blocks = NULL, subjects = NULL,
                       time = NULL, hierarchy = NULL,
                       experimental_unit = NULL, ...) {
  type <- tolower(.aps_scalar_chr(type, "type"))
  aliases <- c(
    crd = "CRD", dic = "CRD",
    rcbd = "RCBD", dbc = "RCBD",
    factorial = "factorial",
    split_plot = "split_plot", "split-plot" = "split_plot",
    repeated_measures = "repeated_measures",
    longitudinal = "longitudinal",
    custom = "custom"
  )
  if (!type %in% names(aliases)) {
    cli::cli_abort("Unsupported {.arg type}. Use CRD, RCBD, factorial, split_plot, repeated_measures, longitudinal, or custom.")
  }
  type <- unname(aliases[[type]])
  treatments <- .aps_chr(treatments, "treatments")
  if (!length(treatments)) cli::cli_abort("{.arg treatments} must contain at least one treatment.")

  if (is.null(experimental_unit)) {
    if (is.character(subjects) && length(subjects) == 1L) {
      experimental_unit <- subjects
    } else {
      cli::cli_abort(c(
        "{.arg experimental_unit} is required.",
        "i" = "Name the column that identifies independent biological/experimental units."
      ))
    }
  }
  experimental_unit <- .aps_scalar_chr(experimental_unit, "experimental_unit")
  hierarchy <- .aps_list(hierarchy, "hierarchy")
  metadata <- c(list(...), list(created_at = .aps_timestamp()))

  AgriPlantDesign(
    type = type,
    treatments = treatments,
    blocks = blocks,
    subjects = subjects,
    time = time,
    hierarchy = hierarchy,
    experimental_unit = experimental_unit,
    metadata = metadata
  )
}

#' Construct an integrated plant-stress data object
#'
#' @param data A data frame.
#' @param design Optional `AgriPlantDesign`.
#' @param instruments Optional list of `AgriInstrument` objects.
#' @param units Optional named list or named character vector of units.
#' @param provenance Optional provenance list.
#' @param key Character vector of columns forming the unique observation key.
#' @return An `AgriPlantData` object.
#' @export
aps_data <- function(data, design = NULL, instruments = NULL, units = NULL,
                     provenance = NULL, key = NULL) {
  if (!is.data.frame(data)) cli::cli_abort("{.arg data} must be a data.frame.")
  data <- as.data.frame(data, stringsAsFactors = FALSE)

  if (!is.null(design)) S7::check_is_S7(design, AgriPlantDesign, arg = "design")
  instruments <- if (is.null(instruments)) list() else instruments
  if (!is.list(instruments)) cli::cli_abort("{.arg instruments} must be a list.")
  if (length(instruments)) {
    ok <- vapply(instruments, function(z) S7::S7_inherits(z, AgriInstrument), logical(1))
    if (any(!ok)) cli::cli_abort("Every element of {.arg instruments} must be an AgriInstrument.")
  }

  if (is.null(units)) units <- list()
  if (is.character(units)) units <- as.list(units)
  if (!is.list(units) || (length(units) && is.null(names(units)))) {
    cli::cli_abort("{.arg units} must be a named list or named character vector.")
  }
  bad_units <- setdiff(names(units), names(data))
  if (length(bad_units)) {
    cli::cli_abort("Units were supplied for unknown columns: {paste(bad_units, collapse = ', ')}.")
  }

  if (is.null(key)) {
    key <- character()
    if (!is.null(design)) {
      eu <- design@experimental_unit
      if (!eu %in% names(data)) {
        cli::cli_abort("Experimental-unit column {.field {eu}} is absent from {.arg data}.")
      }
      key <- eu
      if (is.character(design@time) && length(design@time) == 1L &&
          design@time %in% names(data)) {
        key <- c(key, design@time)
      }
      if (!.aps_is_unique_key(data, key)) {
        cli::cli_abort(c(
          "The inferred observation key is not unique.",
          "x" = paste(key, collapse = " + "),
          "i" = "Supply an explicit {.arg key} that distinguishes repeated/technical observations without redefining the experimental unit."
        ))
      }
    } else {
      data$.aps_obs_id <- seq_len(nrow(data))
      key <- ".aps_obs_id"
    }
  } else {
    key <- .aps_chr(key, "key")
    .aps_has_cols(data, key)
    if (!.aps_is_unique_key(data, key)) {
      cli::cli_abort("{.arg key} does not uniquely identify observations.")
    }
  }

  if (is.null(provenance)) provenance <- .aps_provenance()
  provenance <- .aps_list(provenance, "provenance")

  AgriPlantData(
    data = data,
    design = design,
    instruments = instruments,
    units = units,
    provenance = provenance,
    key = key
  )
}

#' Validate agriPlantStress scientific objects
#'
#' @param x Object to validate.
#' @param strict If `TRUE`, invalid objects raise an error.
#' @param repair If `TRUE`, only safe metadata normalizations may be proposed.
#'   Scientific measurements are never altered automatically.
#' @return An object of class `aps_validation`.
#' @export
aps_validate <- function(x, strict = TRUE, repair = FALSE) {
  issues <- character()
  warnings <- character()
  repaired <- NULL

  if (S7::S7_inherits(x, AgriPlantData)) {
    tryCatch(S7::validate(x), error = function(e) issues <<- c(issues, conditionMessage(e)))
    if (!nrow(x@data)) warnings <- c(warnings, "The data table has zero rows.")
    if (!length(x@units)) warnings <- c(warnings, "No units metadata were supplied.")
    if (!length(x@provenance)) issues <- c(issues, "Provenance is empty.")
  } else if (S7::S7_inherits(x, AgriPlantDesign) ||
             S7::S7_inherits(x, AgriInstrument) ||
             S7::S7_inherits(x, AgriProtocol) ||
             S7::S7_inherits(x, AgriCalibration) ||
             S7::S7_inherits(x, AgriMeasurement) ||
             S7::S7_inherits(x, AgriPlantPlan)) {
    tryCatch(S7::validate(x), error = function(e) issues <<- c(issues, conditionMessage(e)))
  } else if (is.data.frame(x)) {
    if (anyDuplicated(names(x))) issues <- c(issues, "Column names are duplicated.")
    if (!nrow(x)) warnings <- c(warnings, "The data table has zero rows.")
    if (repair && any(names(x) != trimws(names(x)))) {
      repaired <- x
      names(repaired) <- trimws(names(repaired))
      warnings <- c(warnings, "Only whitespace in column names was normalized in the proposed repair.")
    }
  } else {
    issues <- c(issues, "Unsupported object type.")
  }

  ans <- .aps_new_validation(!length(issues), issues, warnings, repaired,
                             context = deparse(substitute(x)))
  if (strict && !ans$valid) {
    cli::cli_abort(c("Validation failed.", "x" = ans$issues))
  }
  ans
}

#' Create a scientific analysis plan
#'
#' @param question One scientific question.
#' @param outcomes Outcome variable names.
#' @param predictors Predictor variable names.
#' @param design An `AgriPlantDesign`.
#' @param instruments Optional list of instruments.
#' @param analysis Optional analysis specification.
#' @param notes Optional notes.
#' @return An `AgriPlantPlan`.
#' @export
aps_plan <- function(question, outcomes, predictors = character(), design,
                     instruments = NULL, analysis = NULL, notes = character()) {
  question <- .aps_scalar_chr(question, "question")
  outcomes <- .aps_chr(outcomes, "outcomes")
  predictors <- .aps_chr(predictors, "predictors", allow_empty = TRUE)
  S7::check_is_S7(design, AgriPlantDesign, arg = "design")
  instruments <- if (is.null(instruments)) list() else instruments
  if (!is.list(instruments)) cli::cli_abort("{.arg instruments} must be a list.")
  if (length(instruments) &&
      any(!vapply(instruments, function(z) S7::S7_inherits(z, AgriInstrument), logical(1)))) {
    cli::cli_abort("Every instrument must be an AgriInstrument.")
  }
  notes <- if (length(notes)) .aps_chr(notes, "notes", allow_empty = TRUE) else character()

  AgriPlantPlan(
    question = question,
    outcomes = outcomes,
    predictors = predictors,
    design = design,
    instruments = instruments,
    analysis = analysis,
    notes = notes
  )
}

#' Link tables while enforcing relationship cardinality
#'
#' @param x Data frame or `AgriPlantData`.
#' @param y Data frame or `AgriPlantData`.
#' @param by Character vector of join keys.
#' @param relationship One of `one-to-one`, `one-to-many`, or `many-to-one`.
#' @return An `AgriPlantData` when `x` is one; otherwise a data frame.
#' @export
aps_link <- function(x, y, by,
                     relationship = c("one-to-one", "one-to-many", "many-to-one")) {
  relationship <- match.arg(relationship)
  dx <- .aps_as_df(x, "x")
  dy <- .aps_as_df(y, "y")
  by <- .aps_chr(by, "by")
  .aps_has_cols(dx, by, "x")
  .aps_has_cols(dy, by, "y")

  ux <- .aps_is_unique_key(dx, by)
  uy <- .aps_is_unique_key(dy, by)

  if (relationship == "one-to-one" && (!ux || !uy)) {
    cli::cli_abort("A one-to-one link requires unique {.arg by} keys in both tables.")
  }
  if (relationship == "one-to-many" && !ux) {
    cli::cli_abort("A one-to-many link requires unique {.arg by} keys in {.arg x}.")
  }
  if (relationship == "many-to-one" && !uy) {
    cli::cli_abort("A many-to-one link requires unique {.arg by} keys in {.arg y}.")
  }

  dx$.aps_link_order <- seq_len(nrow(dx))
  out <- merge(dx, dy, by = by, all.x = TRUE, sort = FALSE, suffixes = c(".x", ".y"))
  out <- out[order(out$.aps_link_order), , drop = FALSE]
  out$.aps_link_order <- NULL
  rownames(out) <- NULL

  if (S7::S7_inherits(x, AgriPlantData)) {
    key <- x@key
    if (!all(key %in% names(out)) || !.aps_is_unique_key(out, key)) {
      key <- by
      if (!.aps_is_unique_key(out, key)) {
        cli::cli_abort("The link changed observation cardinality; a unique scientific observation key can no longer be preserved.")
      }
    }
    return(AgriPlantData(
      data = out,
      design = x@design,
      instruments = x@instruments,
      units = x@units,
      provenance = c(x@provenance, list(link = list(by = by, relationship = relationship,
                                                    timestamp = .aps_timestamp()))),
      key = key
    ))
  }
  out
}

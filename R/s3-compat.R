# S3 compatibility and printing ------------------------------------------

#' @export
as.data.frame.AgriPlantData <- function(x, ...) {
  x@data
}

#' @export
as.data.frame.AgriMeasurement <- function(x, ...) {
  x@data
}

#' @export
print.aps_validation <- function(x, ...) {
  cat("<aps_validation>\n")
  cat("  valid: ", x$valid, "\n", sep = "")
  if (length(x$issues)) cat("  issues: ", paste(x$issues, collapse = " | "), "\n", sep = "")
  if (length(x$warnings)) cat("  warnings: ", paste(x$warnings, collapse = " | "), "\n", sep = "")
  invisible(x)
}

#' @export
print.aps_qc <- function(x, ...) {
  cat("<aps_qc>\n")
  cat("  rows: ", nrow(x$data), "\n", sep = "")
  cat("  flagged rows: ", sum(x$flags$any_flag), "\n", sep = "")
  print(x$summary, row.names = FALSE)
  invisible(x)
}

#' @export
print.aps_doctor <- function(x, ...) {
  cat("<aps_doctor>\n")
  print(x$checks, row.names = FALSE)
  cat("  core status: ", if (isTRUE(x$all_core_ok)) "OK" else "CHECK REQUIRED", "\n", sep = "")
  invisible(x)
}

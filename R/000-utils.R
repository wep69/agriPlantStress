# Internal utilities -------------------------------------------------------

.aps_pkg_version <- function() {
  tryCatch(as.character(utils::packageVersion("agriPlantStress")),
           error = function(e) "unknown")
}

.aps_scalar_chr <- function(x, arg, allow_empty = FALSE) {
  if (!is.character(x) || length(x) != 1L || is.na(x) ||
      (!allow_empty && !nzchar(trimws(x)))) {
    cli::cli_abort("{.arg {arg}} must be a single non-missing character value.")
  }
  trimws(x)
}

.aps_chr <- function(x, arg, allow_empty = FALSE) {
  if (is.null(x)) return(character())
  if (!is.character(x) || anyNA(x) || (!allow_empty && any(!nzchar(trimws(x))))) {
    cli::cli_abort("{.arg {arg}} must contain non-missing character values.")
  }
  unique(trimws(x))
}

.aps_list <- function(x, arg) {
  if (is.null(x)) return(list())
  if (!is.list(x)) cli::cli_abort("{.arg {arg}} must be a list.")
  x
}

.aps_as_df <- function(x, arg = "data") {
  if (S7::S7_inherits(x, AgriPlantData)) return(x@data)
  if (!is.data.frame(x)) {
    cli::cli_abort("{.arg {arg}} must be a data.frame or an AgriPlantData object.")
  }
  x
}

.aps_has_cols <- function(data, cols, arg = "data") {
  missing <- setdiff(cols, names(data))
  if (length(missing)) {
    cli::cli_abort(c(
      "{.arg {arg}} is missing required columns.",
      "x" = paste(missing, collapse = ", ")
    ))
  }
  invisible(TRUE)
}

.aps_comp_key <- function(data, key) {
  .aps_has_cols(data, key)
  if (!length(key)) return(character(nrow(data)))
  vals <- lapply(data[key], function(z) {
    z <- as.character(z)
    z[is.na(z)] <- "<NA>"
    z
  })
  do.call(paste, c(vals, sep = "\u241F"))
}

.aps_is_unique_key <- function(data, key) {
  if (!length(key)) return(TRUE)
  k <- .aps_comp_key(data, key)
  !anyDuplicated(k)
}

.aps_timestamp <- function() {
  format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
}

.aps_file_md5 <- function(path) {
  unname(tools::md5sum(path))
}

.aps_provenance <- function(source = "user", details = list()) {
  list(
    source = source,
    created_at = .aps_timestamp(),
    package_version = .aps_pkg_version(),
    r_version = as.character(getRversion()),
    details = details
  )
}

.aps_profiles_data <- function() {
  data.frame(
    instrument_type = c(
      "chlorophyll_meter", "chlorophyll_meter", "chlorophyll_meter",
      "pam_fluorometer", "ojip_fluorometer",
      "irga", "irga", "irga", "porometer", "pressure_chamber",
      "thermal_camera", "rgb_camera", "multispectral",
      "hyperspectral", "hyperspectral", "spectroradiometer",
      "lab_nutrition", "ec_meter"
    ),
    profile = c(
      "generic_spad", "falker_clorofilog_cfl1030", "falker_clorofilog_cfl2060",
      "generic_pam", "generic_ojip",
      "generic_irga", "licor_li6800", "licor_li6400",
      "generic_porometer", "generic_pressure_chamber",
      "flir_radiometric", "generic_rgb", "generic_multispectral",
      "envi_hsi", "specim_envi_nir", "generic_spectrum",
      "generic_lab", "generic_ec"
    ),
    scope = c(
      "SPAD/relative chlorophyll index",
      "Falker clorofiLOG CFL1030: ICF total/a/b optical indices",
      "Falker clorofiLOG CFL2060: ICF total/a/b, GPS-capable acquisition metadata",
      "PAM fluorescence: Fo/Fm/Fs/Fm'/Fo', derived PSII metrics",
      "fast OJIP fluorescence trace metadata",
      "generic infrared gas analyser: A, gs, E, Ci, Ca, VPD, Tleaf, PPFD",
      "LI-COR LI-6800 gas-exchange acquisition/import contract",
      "LI-COR LI-6400/6400XT gas-exchange acquisition/import contract",
      "leaf porometer conductance measurements",
      "Scholander-type pressure-chamber water-potential measurements",
      "FLIR radiometric temperature data", "RGB image and EXIF metadata",
      "multiband proximal/UAV imagery",
      "ENVI Standard hyperspectral BIL/BIP/BSQ exports",
      "Specim-compatible NIR hyperspectral ENVI exports; no proprietary raw decoder",
      "leaf/canopy reflectance spectra", "laboratory tissue nutrient analysis",
      "electrical-conductivity measurements"
    ),
    lifecycle = c(
      "stable", "stable", "stable", "stable", "stable",
      "stable", "stable", "stable", "stable", "stable", "stable", "stable",
      "planned", "stable", "stable", "stable", "stable", "stable"
    ), stringsAsFactors = FALSE
  )
}

.aps_profile_row <- function(profile = NULL, type = NULL) {
  p <- .aps_profiles_data()
  if (!is.null(profile)) {
    i <- match(profile, p$profile)
    if (is.na(i)) cli::cli_abort("Unknown instrument profile {.val {profile}}.")
    return(p[i, , drop = FALSE])
  }
  i <- match(type, p$instrument_type)
  if (is.na(i)) cli::cli_abort("Unknown instrument type {.val {type}}.")
  p[i, , drop = FALSE]
}

.aps_new_validation <- function(valid, issues = character(), warnings = character(),
                                repaired = NULL, context = NULL) {
  structure(
    list(
      valid = isTRUE(valid),
      issues = unique(issues),
      warnings = unique(warnings),
      repaired = repaired,
      context = context
    ),
    class = "aps_validation"
  )
}

.aps_new_qc <- function(data, flags, summary, audit) {
  structure(
    list(data = data, flags = flags, summary = summary, audit = audit),
    class = "aps_qc"
  )
}

.aps_match_col_or_vector <- function(x, data, arg) {
  if (is.null(x)) return(NULL)
  if (is.character(x) && length(x) == 1L && x %in% names(data)) return(data[[x]])
  if (length(x) != nrow(data)) {
    cli::cli_abort("{.arg {arg}} must be a column name or have one value per row.")
  }
  x
}

# Seed locally without disturbing the caller's RNG stream. Returns a restore
# function; callers register it with on.exit().
.aps_seed_guard <- function(seed) {
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = .GlobalEnv) else NULL
  set.seed(seed)
  function() {
    if (had) {
      assign(".Random.seed", old, envir = .GlobalEnv)
    } else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
      rm(".Random.seed", envir = .GlobalEnv)
    }
    invisible(NULL)
  }
}

.aps_check_conf <- function(conf) {
  if (length(conf) != 1L || !is.finite(conf) || conf <= 0 || conf >= 1) {
    cli::cli_abort("{.arg conf} must be a single number in (0, 1).")
  }
  invisible(conf)
}

.aps_check_unique_ids <- function(ids, arg = "id") {
  if (anyNA(ids)) cli::cli_abort("{.arg {arg}} must not contain missing values.")
  if (anyDuplicated(ids)) {
    cli::cli_abort(c(
      "{.arg {arg}} must identify one row per sample; duplicated identifiers would merge distinct samples.",
      "i" = "Make identifiers unique (e.g. include block/date) before diagnosis."
    ))
  }
  invisible(TRUE)
}

# Case-insensitive column-name normalization: lowercase BEFORE stripping
# non-alphanumerics, so "TOTAL"/"E"/"VPD" do not collapse to "".
.aps_norm_colname <- function(z) {
  z <- iconv(z, from = "", to = "ASCII//TRANSLIT")
  z[is.na(z)] <- ""
  gsub("[^a-z0-9]+", "", tolower(z))
}

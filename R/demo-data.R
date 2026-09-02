# Demonstration data ------------------------------------------------------

#' Locate bundled synthetic demonstration assets
#'
#' @param name Asset family: `integrated`, `ojip`, `spectra`, `rgb`,
#'   `thermal`, or `thermal_metadata`.
#' @return A file path or directory path.
#' @export
aps_demo_path <- function(name = c("integrated", "ojip", "ojip_summary", "ojip_golden", "irga_spot", "aci", "light_curve", "porometer", "pressure_rwc", "licor6400_like", "spectra", "clorofilog_cfl2060",
                                   "clorofilog_cfl1030", "pam", "rgb",
                                   "thermal", "thermal_metadata", "thermal_rgb_index", "rgb_golden", "thermal_rgb", "nutrition_survey", "dris_survey", "sufficiency_ranges", "dris_norms_golden", "dris_indices_golden", "dris_functions_golden", "salinity_longitudinal", "cnd_macro", "cnd_macro_micro", "cnd_norms_golden", "cnd_basis_golden", "cnd_ilr_center_golden", "cnd_ilr_cov_golden", "cnd_indices_golden", "cnd_summary_golden", "cnd_zeros", "spectral_indices_golden", "snv_golden", "wavelet_golden", "hsi_index", "hsi", "fusion_physiology", "fusion_chemistry", "fusion_spectral", "fusion_context", "early_warning", "ml_fusion", "lm_golden", "group_split_golden", "conformal_golden")) {
  name <- match.arg(name)
  rel <- switch(
    name,
    integrated = file.path("tabular", "aps_demo_integrated.csv"),
    ojip = file.path("ojip", "aps_demo_ojip_long.csv"),
    ojip_summary = file.path("ojip", "aps_demo_ojip_summary.csv"),
    ojip_golden = file.path("ojip", "aps_demo_ojip_golden.csv"),
    irga_spot = file.path("irga", "aps_demo_irga_spot.csv"),
    aci = file.path("irga", "aps_demo_aci_curves.csv"),
    light_curve = file.path("irga", "aps_demo_light_curves.csv"),
    porometer = file.path("water", "aps_demo_porometer.csv"),
    pressure_rwc = file.path("water", "aps_demo_pressure_rwc.csv"),
    licor6400_like = file.path("irga", "aps_demo_licor6400_like.csv"),
    spectra = file.path("spectra", "aps_demo_spectra_long.csv"),
    clorofilog_cfl2060 = file.path("chlorophyll", "aps_demo_clorofilog_cfl2060.csv"),
    clorofilog_cfl1030 = file.path("chlorophyll", "aps_demo_clorofilog_cfl1030.csv"),
    pam = file.path("pam", "aps_demo_pam_raw.csv"),
    rgb = "rgb",
    thermal = "thermal",
    thermal_metadata = file.path("thermal", "flir_demo_metadata.csv"),
    thermal_rgb_index = file.path("thermal_rgb", "aps_demo_thermal_rgb_index.csv"),
    rgb_golden = file.path("thermal_rgb", "aps_demo_rgb_golden.csv"),
    thermal_rgb = "thermal_rgb",
    nutrition_survey = file.path("nutrition", "aps_demo_nutrition_survey.csv"),
    dris_survey = file.path("nutrition", "aps_demo_dris_survey.csv"),
    sufficiency_ranges = file.path("nutrition", "aps_demo_sufficiency_ranges.csv"),
    dris_norms_golden = file.path("nutrition", "aps_demo_dris_norms_golden.csv"),
    dris_indices_golden = file.path("nutrition", "aps_demo_dris_indices_golden.csv"),
    dris_functions_golden = file.path("nutrition", "aps_demo_dris_functions_golden.csv"),
    salinity_longitudinal = file.path("nutrition", "aps_demo_salinity_longitudinal.csv"),
    cnd_macro = file.path("nutrition", "aps_demo_cnd_macro_composition.csv"),
    cnd_macro_micro = file.path("nutrition", "aps_demo_cnd_macro_micro_composition.csv"),
    cnd_norms_golden = file.path("nutrition", "aps_demo_cnd_norms_golden.csv"),
    cnd_basis_golden = file.path("nutrition", "aps_demo_cnd_helmert_basis_golden.csv"),
    cnd_ilr_center_golden = file.path("nutrition", "aps_demo_cnd_ilr_center_golden.csv"),
    cnd_ilr_cov_golden = file.path("nutrition", "aps_demo_cnd_ilr_cov_golden.csv"),
    cnd_indices_golden = file.path("nutrition", "aps_demo_cnd_indices_golden.csv"),
    cnd_summary_golden = file.path("nutrition", "aps_demo_cnd_summary_golden.csv"),
    cnd_zeros = file.path("nutrition", "aps_demo_cnd_zeros.csv"),
    spectral_indices_golden = file.path("spectra", "aps_demo_spectral_indices_golden.csv"),
    snv_golden = file.path("spectra", "aps_demo_snv_golden.csv"),
    wavelet_golden = file.path("spectra", "aps_demo_wavelet_golden.csv"),
    hsi_index = file.path("hsi", "aps_demo_hsi_index.csv"),
    hsi = "hsi",
    fusion_physiology = file.path("fusion", "aps_demo_fusion_physiology.csv"),
    fusion_chemistry = file.path("fusion", "aps_demo_fusion_chemistry.csv"),
    fusion_spectral = file.path("fusion", "aps_demo_fusion_spectral.csv"),
    fusion_context = file.path("fusion", "aps_demo_fusion_context.csv"),
    early_warning = file.path("fusion", "aps_demo_early_warning.csv"),
    ml_fusion = file.path("ml", "aps_demo_ml_fusion.csv"),
    lm_golden = file.path("ml", "aps_demo_lm_golden.csv"),
    group_split_golden = file.path("ml", "aps_demo_group_split_golden.csv"),
    conformal_golden = file.path("ml", "aps_demo_conformal_golden.csv")
  )
  p <- system.file("extdata", "demo", rel, package = "agriPlantStress")
  if (!nzchar(p)) cli::cli_abort("Bundled demo asset {.val {name}} was not found.")
  p
}

#' Load a bundled tabular synthetic demonstration dataset
#'
#' @param name `integrated`, `ojip`, `spectra`, or `thermal_metadata`.
#' @return A data frame.
#' @export
aps_demo_data <- function(name = c("integrated", "ojip", "ojip_summary", "ojip_golden", "irga_spot", "aci", "light_curve", "porometer", "pressure_rwc", "licor6400_like", "spectra", "clorofilog_cfl2060",
                                   "clorofilog_cfl1030", "pam",
                                   "thermal_metadata", "thermal_rgb_index", "rgb_golden", "nutrition_survey", "dris_survey", "sufficiency_ranges", "dris_norms_golden", "dris_indices_golden", "dris_functions_golden", "salinity_longitudinal", "cnd_macro", "cnd_macro_micro", "cnd_norms_golden", "cnd_basis_golden", "cnd_ilr_center_golden", "cnd_ilr_cov_golden", "cnd_indices_golden", "cnd_summary_golden", "cnd_zeros", "spectral_indices_golden", "snv_golden", "wavelet_golden", "hsi_index", "fusion_physiology", "fusion_chemistry", "fusion_spectral", "fusion_context", "early_warning", "ml_fusion", "lm_golden", "group_split_golden", "conformal_golden")) {
  name <- match.arg(name)
  utils::read.csv(aps_demo_path(name), check.names = FALSE,
                  stringsAsFactors = FALSE)
}

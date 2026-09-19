.libPaths(c("D:/Walter/R/Pacotes_criados/agriPlantStress/04_lib","D:/RLibrary","C:/Program Files/R/R-4.6.0/library"))
suppressPackageStartupMessages(library(agriPlantStress))
keys <- c("integrated","ojip","ojip_summary","ojip_golden","irga_spot","aci","light_curve",
 "porometer","pressure_rwc","licor6400_like","spectra","clorofilog_cfl2060","clorofilog_cfl1030",
 "pam","thermal_metadata","thermal_rgb_index","rgb_golden","nutrition_survey","dris_survey",
 "sufficiency_ranges","dris_norms_golden","dris_indices_golden","dris_functions_golden",
 "salinity_longitudinal","cnd_macro","cnd_macro_micro","cnd_norms_golden","cnd_basis_golden",
 "cnd_ilr_center_golden","cnd_ilr_cov_golden","cnd_indices_golden","cnd_summary_golden","cnd_zeros",
 "spectral_indices_golden","snv_golden","wavelet_golden","hsi_index","fusion_physiology",
 "fusion_chemistry","fusion_spectral","fusion_context","early_warning","ml_fusion","lm_golden",
 "group_split_golden","conformal_golden")
con <- file("D:/Walter/R/Pacotes_criados/agriPlantStress/01_source/agriPlantStress/tutorial/_artefatos/demo-estrutura.txt","w",encoding="UTF-8")
for (k in keys) {
  d <- tryCatch(aps_demo_data(k), error=function(e) NULL)
  if (is.null(d)) { writeLines(paste0("### ",k,"  [NAO DISPONIVEL]"), con); next }
  writeLines(paste0("### ",k,"  nrow=",nrow(d),"  ncol=",ncol(d)), con)
  writeLines(paste0("  cols: ", paste(names(d), collapse=" | ")), con)
  cls <- vapply(d, function(z) class(z)[1], character(1))
  writeLines(paste0("  tipos: ", paste(paste0(names(d),"=",cls), collapse=" | ")), con)
  writeLines("", con)
}
close(con)
cat("ok\n")

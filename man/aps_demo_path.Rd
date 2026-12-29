\name{aps_demo_path}
\alias{aps_demo_path}
\title{Locate synthetic demonstration assets}
\description{Locates bundled synthetic assets.}
\usage{
aps_demo_path(name = c("integrated", "ojip", "ojip_summary", "ojip_golden",
  "irga_spot", "aci", "light_curve", "porometer", "pressure_rwc",
  "licor6400_like", "spectra", "clorofilog_cfl2060", "clorofilog_cfl1030",
  "pam", "rgb", "thermal", "thermal_metadata", "thermal_rgb_index",
  "rgb_golden", "thermal_rgb", "nutrition_survey", "dris_survey",
  "sufficiency_ranges", "dris_norms_golden", "dris_indices_golden",
  "dris_functions_golden", "salinity_longitudinal", "cnd_macro",
  "cnd_macro_micro", "cnd_norms_golden", "cnd_basis_golden",
  "cnd_ilr_center_golden", "cnd_ilr_cov_golden", "cnd_indices_golden",
  "cnd_summary_golden", "cnd_zeros", "spectral_indices_golden",
  "snv_golden", "wavelet_golden", "hsi_index", "hsi",
  "fusion_physiology", "fusion_chemistry", "fusion_spectral",
  "fusion_context", "early_warning", "ml_fusion", "lm_golden",
  "group_split_golden", "conformal_golden"))
}
\arguments{
\item{name}{Asset family.}
}
\value{A file or directory path.}
\examples{
p <- aps_demo_path("integrated")
basename(p)
file.exists(p)
}
\keyword{methods}

# Regenerate core tabular teaching data for development.
# This script is not run at package load time.
# It intentionally uses base R only.
set.seed(20260902)

treatments <- c("control", "N_def", "K_def", "salinity",
                "water_deficit", "salinity_x_K_def")
days <- c(0, 4, 8, 12, 16, 20)

# The frozen CSV distributed with 0.1.0 is generated during release engineering.
# This R script documents the canonical experimental structure; future releases
# will migrate all release-fixture generation to R and numerical golden files.
design_grid <- expand.grid(
  treatment = treatments,
  block = 1:4,
  plant_within_block = 1:5,
  day = days,
  KEEP.OUT.ATTRS = FALSE,
  stringsAsFactors = FALSE
)
design_grid$plant_id <- with(
  design_grid,
  sprintf("P%03d", as.integer(interaction(treatment, block, plant_within_block)))
)

stopifnot(nrow(design_grid) == 720)
write.csv(
  design_grid,
  file.path("data-raw", "aps_demo_design_grid.csv"),
  row.names = FALSE
)


# Version 0.7.0 CND assets are deterministically derived from
# inst/extdata/demo/nutrition/aps_demo_nutrition_survey.csv:
# 1) convert selected nutrients to percent dry matter;
# 2) residual R = 100 - sum(measured nutrient percentages);
# 3) compute clr and Helmert-ilr coordinates;
# 4) select the upper yield quartile as the synthetic reference population;
# 5) freeze clr means/SDs, ilr center/covariance, and first-12 diagnostic truths.
# No biological CND norm is simulated or claimed.
\n\n# Version 0.8.0 assets: the ENVI BIL scenes are generated from smooth synthetic\n# reflectance curves on 400-1000 nm plus small spatial/noise terms. Golden\n# spectral indices, SNV invariants and Haar energies are computed independently\n# at freeze time. Fusion blocks use plant-level final-day keys; HSI pixels are\n# never treated as independent experimental units.\n
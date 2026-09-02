test_that("synthetic demo assets have the frozen teaching structure", {
  x <- aps_demo_data("integrated")
  expect_equal(nrow(x), 720)
  expect_true(all(c("plant_id", "treatment", "day", "SPAD", "FvFm",
                    "A_umol_m2_s", "psi_leaf_MPa", "N_pct", "K_pct",
                    "Na_pct", "severity_true") %in% names(x)))

  o <- aps_demo_data("ojip")
  expect_equal(nrow(o), 9000)

  s <- aps_demo_data("spectra")
  expect_equal(nrow(s), 10890)
})

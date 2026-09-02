test_that("descriptive RLC returns a scientific object", {
  d <- aps_demo_data("pam")
  x <- aps_pam(d, absorptance=0.84, psii_fraction=0.5)
  r <- aps_rlc(x,group="treatment",model="descriptive")
  expect_true(S7::S7_inherits(r,AgriLightCurve))
  expect_true(nrow(r@data) >= 1)
})

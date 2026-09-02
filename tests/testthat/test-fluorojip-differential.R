test_that("overlapping formulas can be validated against fluorojip", {
  skip_if_not_installed("fluorojip")
  f <- system.file("extdata","demo","ojip","aps_fluorojip_manual_fixture.csv",
                   package="agriPlantStress")
  s <- utils::read.csv(f)
  # fluorojip::calc_fluorojip() reports JIP-test parameters rounded to six
  # decimal places, so the attainable absolute agreement floor is 5e-7. The
  # tolerance below therefore still demands exact formula agreement: after
  # rounding our parameters to six decimals, every overlapping parameter
  # matches fluorojip with difference exactly zero.
  v <- aps_compare_fluorojip(s,tolerance=1e-6)
  expect_s3_class(v,"aps_validation")
  expect_true(v$valid)
  expect_true(all(v$context$within_tolerance))
  expect_true(max(v$context$max_abs_diff) <= 5e-7)
})

test_that("instrument registry covers the 0.1.0 contract", {
  p <- aps_instrument_profiles()
  expect_gte(nrow(p), 13)
  expect_false(anyDuplicated(p$profile) > 0)
  expect_true(all(c("irga", "thermal_camera", "pressure_chamber",
                    "pam_fluorometer", "ojip_fluorometer",
                    "chlorophyll_meter", "rgb_camera",
                    "hyperspectral") %in% p$instrument_type))
})

test_that("instrument, protocol and calibration are linked", {
  # The 1.0.0 profile registry refined the single legacy "licor" profile into
  # the specific "licor_li6800" and "licor_li6400" contracts. Request the
  # canonical LI-6800 profile explicitly: profile selection is explicit in
  # aps_instrument(), and the default for a bare type is the generic contract.
  i <- aps_instrument("irga", manufacturer = "LI-COR", model = "LI-6800",
                      profile = "licor_li6800")
  p <- aps_protocol(i, "TEST", settings = list(ppfd = 1200))
  c <- aps_calibration(i, "2026-09-01", "verification", pass = TRUE)

  expect_true(S7::S7_inherits(i, AgriInstrument))
  expect_true(S7::S7_inherits(p, AgriProtocol))
  expect_true(S7::S7_inherits(c, AgriCalibration))
  expect_identical(p@instrument@profile, "licor_li6800")
  expect_true("licor_li6800" %in% aps_instrument_profiles()$profile)
  expect_identical(aps_instrument("irga")@profile, "generic_irga")
})

test_that("measurements preserve direct versus derived status", {
  i <- aps_instrument("chlorophyll_meter")
  p <- aps_protocol(i, "P1")
  d <- data.frame(plant_id = c("p1", "p2"), SPAD = c(45, 48))
  m <- aps_measurement(d, i, p, subject_id = "plant_id", derived = FALSE)
  expect_true(S7::S7_inherits(m, AgriMeasurement))
  expect_false(m@derived)
  expect_equal(as.data.frame(m), d)
})

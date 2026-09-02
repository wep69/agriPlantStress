test_that("QC flags but does not silently modify values", {
  i <- aps_instrument("chlorophyll_meter")
  p <- aps_protocol(i, "P1")
  d <- data.frame(plant_id = c("p1", "p2", "p3"),
                  SPAD = c(42, 101, NA_real_))
  m <- aps_measurement(d, i, p, subject_id = "plant_id")
  q <- aps_qc(m)

  expect_s3_class(q, "aps_qc")
  expect_equal(q$data$SPAD, d$SPAD)
  expect_true(any(q$flags$spad_outside_instrument_scale))
  expect_true(any(q$flags$missing_any))
})

test_that("link cardinality is enforced", {
  x <- data.frame(id = c(1, 1, 2), y = 1:3)
  y <- data.frame(id = c(1, 2), z = 4:5)
  expect_silent(aps_link(x, y, "id", "many-to-one"))

  y_bad <- data.frame(id = c(1, 1, 2), z = 4:6)
  expect_error(aps_link(x, y_bad, "id", "many-to-one"), "unique")
})

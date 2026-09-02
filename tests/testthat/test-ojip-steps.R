test_that("complete OJIP traces retain raw data and step definitions", {
  d <- aps_demo_data("ojip")
  x <- aps_ojip(d,time="time_us",fluorescence="fluorescence_a.u.",
                id="sample_id",treatment="treatment",time_unit="us")
  expect_true(S7::S7_inherits(x,AgriOJIP))
  s <- aps_ojip_steps(x)
  expect_equal(nrow(s),60)
  expect_true(all(c("Fo","F300","Fj","Fi","Fm","Area") %in% names(s)))
})

test_that("summary extraction matches the frozen summary fixture", {
  d <- aps_demo_data("ojip")
  x <- aps_ojip(d,time="time_us",fluorescence="fluorescence_a.u.",
                id="sample_id",treatment="treatment")
  s <- aps_ojip_steps(x,method="nearest")
  g <- aps_demo_data("ojip_summary")
  m <- match(s$sample_id,g$sample_id)
  expect_equal(s$Fo,g$Fo[m],tolerance=1e-10)
  expect_equal(s$F300,g$F300[m],tolerance=1e-10)
  expect_equal(s$Fj,g$Fj[m],tolerance=1e-10)
  expect_equal(s$Fi,g$Fi[m],tolerance=1e-10)
  expect_equal(s$Fm,g$Fm[m],tolerance=1e-10)
})

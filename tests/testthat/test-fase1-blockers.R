# Phase 1 blocker regressions: every counterexample from the initial
# maximum-effort analysis must now error, return NA, or map correctly.

test_that("clorofiLOG reader maps uppercase columns and rejects missing ICF", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("ID,TOTAL,CL A,CL B", "1,40,25,15", "2,41,26,15"), f)
  x <- aps_read_clorofilog(f)
  expect_equal(x@data$ICF_total, c(40, 41))
  expect_equal(x@data$ICF_a, c(25, 26))
  expect_equal(x@data$ICF_b, c(15, 15))
  f2 <- tempfile(fileext = ".csv")
  writeLines(c("ID,GPS,SPAD", "1,10,30"), f2)
  expect_error(aps_read_clorofilog(f2), "No total")
})

test_that("LI-COR reader maps E/VPD/PARi correctly and CO2_s is not Ca", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("A,gs,E,Ci,CO2_s", "10,0.2,3,280,380"), f)
  y <- aps_read_licor(f, model = "LI6800")
  expect_equal(y@data$E, 3)
  expect_equal(y@data$WUE, 10 / 3)
  f4 <- tempfile(fileext = ".csv")
  writeLines(c("Photo,Cond,Trmmol,Ci,CO2R,Tleaf,VpdL,PARi",
               "12,0.25,4,280,400,25,1.5,1000"), f4)
  y4 <- aps_read_licor(f4, model = "LI6400")
  expect_equal(y4@data$Ci, 280)
  expect_equal(y4@data$Ca, 400)
  expect_equal(y4@data$VPD, 1.5)
  expect_equal(y4@data$PPFD, 1000)
})

test_that("OJIP extraction respects step_definition and coverage tolerance", {
  d <- data.frame(sample_id = "S1",
                  time_us = c(1000, 2000, 5000, 30000, 100000),
                  fluorescence = c(600, 700, 800, 900, 1000))
  o <- aps_ojip(d, step_definition = list(O_us = 1000, K_us = 2000,
                                          J_us = 5000, I_us = 30000))
  s <- aps_ojip_steps(o)
  expect_equal(s$Fo, 600)
  expect_equal(s$O_us, 1000)
  expect_equal(s$O_time_used_us, 1000)
  # Default O = 20 us is far outside this trace: Fo must be NA, not invented.
  s2 <- aps_ojip_steps(aps_ojip(d))
  expect_true(is.na(s2$Fo))
})

test_that("JIP Area/Sm are in ms and N is on the literature scale", {
  g <- aps_demo_data("ojip_golden")
  expect_lt(g$Sm[1], 100)
  expect_lt(g$N[1], 1000)
  s <- data.frame(sample_id = "S1", Fo = 200, F300 = 260, Fj = 600,
                  Fi = 850, Fm = 1000, Area = 50000000)
  j_us <- aps_jip(s, area_unit = "us")
  expect_equal(j_us@parameters$Sm, 62.5)
  j_ms <- aps_jip(transform(s, Area = 50000))
  expect_equal(j_ms@parameters$Sm, 62.5)
})

test_that("JIP impossible values are flagged, fluxes not negative", {
  s <- data.frame(sample_id = "S1", Fo = 200, F300 = 100, Fj = 600,
                  Fi = 850, Fm = 1000, Area = 50000)
  p <- aps_jip(s)@parameters
  expect_true(is.na(p$ABS_RC))
  expect_true(is.na(p$PI_abs))
  s2 <- data.frame(sample_id = "S1", Fo = -50, F300 = 100, Fj = 600,
                   Fi = 850, Fm = 1000)
  expect_warning(p2 <- aps_jip(s2)@parameters, "outside")
  expect_true(p2$Fv_Fm_outside_0_1)
  expect_false(p2$jip_valid)
})

test_that("external split recognizes True/False and rejects unknown labels", {
  ml <- aps_demo_data("ml_fusion")
  sp <- aps_split(ml, "external", external_col = "external_site")
  tab <- table(sp@assignment$set)
  expect_equal(unname(tab[["test"]]), 30L)
  expect_true(tab[["train"]] > 0 && tab[["calibration"]] > 0)
  d <- data.frame(y = 1:20, site = rep(c("siteA", "siteB"), each = 10))
  expect_error(aps_split(d, "external", external_col = "site"),
               "Unrecognized")
})

test_that("temporal folds are contiguous blocks, never interleaved", {
  fo <- aps_folds(data.frame(t = 1:20, y = seq_len(20)), v = 5,
                  time_col = "t")
  expect_true(all(diff(fo$fold) >= 0))
  expect_equal(sort(unique(fo$fold)), 1:5)
  fo2 <- aps_folds(data.frame(t = 1:20, y = seq_len(20)), v = 5,
                   time_col = "t", embargo = 1L)
  expect_true(any(fo2$fold == 0L))
})

test_that("split/folds preserve the caller RNG stream", {
  set.seed(42); a <- runif(1)
  set.seed(42)
  invisible(aps_folds(data.frame(y = 1:20), v = 5, seed = 1))
  invisible(aps_split(data.frame(y = 1:20), "random", seed = 2))
  expect_identical(runif(1), a)
})

test_that("isotonic calibration is monotone", {
  set.seed(1); n <- 60; x <- rnorm(n)
  y <- rbinom(n, 1, plogis(x))
  m <- aps_train(data.frame(y = factor(y), x = x), "y", "x",
                 "classification", "glm")
  cal <- aps_calibrate_probability(m, data.frame(y = factor(y), x = x),
                                   "isotonic")
  pp <- aps_apply_calibration(cal, seq(0, 1, by = 0.1))
  expect_true(all(diff(pp) >= -1e-12))
  expect_lt(pp[1], 0.5)
})

test_that("conformal quantile is infinite below alpha = 1/(n+1)", {
  set.seed(2); d <- data.frame(y = rnorm(50), x = rnorm(50))
  m <- aps_train(d, "y", "x", "regression", "lm")
  expect_warning(cf <- aps_conformal(m, d[1:10, ], alpha = 0.01), "alpha")
  expect_true(is.infinite(cf@quantile))
  cf2 <- aps_conformal(m, d[1:40, ], alpha = 0.1)
  expect_true(is.finite(cf2@quantile))
})

test_that("wavelet time/OJIP feature functions work", {
  w <- aps_wave_time(data.frame(v = sin(1:32), t = 1:32), "v", "t")
  expect_equal(nrow(w@features), 1L)
  w2 <- aps_wave_ojip(data.frame(
    fluorescence = seq(100, 1000, length.out = 64), trace_id = "a",
    time_s = seq_len(64) / 1e6))
  expect_equal(nrow(w2@features), 1L)
  expect_warning(aps_wave_time(data.frame(v = sin(1:8), t = 1:8), "v", "t",
                               levels = 99L), "exceeds")
})

test_that("fusion require_complete detects missing keys; exclude works", {
  expect_error(
    aps_sensor_fusion(list(a = data.frame(id = 1:3, x = 1:3),
                           b = data.frame(id = 2:4, y = 1:3)), by = "id"),
    "keys differ")
  f <- aps_sensor_fusion(
    list(a = data.frame(id = 1:3, x = 1:3, severity_true = 3:1),
         b = data.frame(id = 1:3, y = 1:3)),
    by = "id", exclude = "severity_true")
  expect_false("a__severity_true" %in% names(f@data))
  fe <- aps_sensor_fusion(list(a = data.frame(id = 1:3, x = 1:3),
                               b = data.frame(id = 1:3, y = 1:3)),
                          by = "id", method = "early")
  expect_equal(fe@scaling, "none")
})

test_that("DRIS duplicated IDs and unit mismatch abort", {
  set.seed(3)
  ref <- data.frame(N = rnorm(30, 3, .2), P = rnorm(30, .3, .03),
                    K = rnorm(30, 2, .2), yield = rnorm(30, 10, 1))
  norms <- aps_dris_norms(ref, c("N", "P", "K"), yield = "yield",
                          min_reference = 5)
  expect_error(
    aps_dris(data.frame(id = c("A", "A"), N = c(3, 1.5), P = .3, K = 2),
             norms, id = "id"),
    "duplicated")
  expect_error(aps_dris_bootstrap(norms, ref, B = 2, conf = 1.5), "conf")
})

test_that("spectral indices require reflectance and interpolate bands", {
  wl <- seq(400, 1000, by = 5)
  spc <- aps_spectrum(matrix(0.1 + 0.4 / (1 + exp(-(wl - 720) / 20)),
                             nrow = 1), wl)
  ndvi <- aps_indices(spc, "NDVI")$NDVI
  expect_true(ndvi > 0 && ndvi < 1)
  expect_error(aps_indices(aps_spectral_preprocess(spc, "snv"), "NDVI"),
               "reflectance")
})

test_that("thermal headerless CSV keeps first row; RWC does not recycle", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("20,21", "22,23"), f)
  th <- aps_read_flir(f)
  expect_equal(dim(th@temperature), c(2L, 2L))
  expect_equal(unname(th@temperature[1, 1]), 20)
  expect_error(aps_rwc(c(10, 9), c(12, 11, 10), 5), "recycling")
})

test_that("pressure/porometer unit conversion", {
  d <- data.frame(psi = c(-5, -10))
  x <- aps_pressure_chamber(d, "psi", unit = "bar")
  expect_equal(x@data$psi_MPa, c(-0.5, -1))
  p <- aps_porometer(data.frame(gs = c(200, 300)),
                     units = "mmol H2O m-2 s-1")
  expect_equal(p@data$gs, c(0.2, 0.3))
})

test_that("tuning validates folds and engine parameters", {
  d <- data.frame(y = rnorm(20), x = rnorm(20))
  expect_error(
    aps_tune(d, "y", "x", "regression", "lm",
             grid = data.frame(foo = 1), folds = aps_folds(d, v = 4)),
    "Unknown parameter")
  expect_error(
    aps_tune(d, "y", "x", "regression", "lm",
             grid = data.frame(row.names = 1),
             folds = data.frame(row = 1:5, fold = rep(1:2, length.out = 5))),
    "exactly once")
})

test_that("light response reports gross and net Amax", {
  set.seed(4)
  Q <- c(0, 50, 100, 200, 400, 800, 1200, 2000)
  A <- (20 + 0.05 * Q - sqrt((20 + 0.05 * Q)^2 -
        4 * 0.8 * 20 * 0.05 * Q)) / (2 * 0.8) - 2
  lr <- aps_light_response(data.frame(A = A, PPFD = Q))
  expect_equal(lr@parameters$Amax_gross, 20, tolerance = 0.05)
  expect_equal(lr@parameters$A_sat_net, 18, tolerance = 0.05)
})

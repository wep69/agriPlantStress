test_that("SBP basis is orthonormal and named", {
  sbp <- matrix(c(1, 1, -1, -1,
                  1, -1, 0, 0,
                  0, 0, 1, -1), nrow = 4,
                dimnames = list(NULL, c("macro_micro", "N_P", "K_R")))
  B <- aps_cnd_basis_sbp(c("N", "P", "K", "R"), sbp)
  expect_equal(unname(crossprod(B)), diag(3), tolerance = 1e-10)
  expect_equal(colnames(B), c("macro_micro", "N_P", "K_R"))
  expect_error(aps_cnd_basis_sbp(c("N", "P"), matrix(1, 2, 1)))
})

test_that("Bayesian CND requires declared prior and threshold", {
  set.seed(1)
  d <- data.frame(N = rnorm(60, 3, .3), P = rnorm(60, .3, .05),
                  K = rnorm(60, 2, .3), yield = rnorm(60, 10, 2))
  comp <- aps_cnd_composition(d, c("N", "P", "K"), units = "%")
  norms <- aps_cnd_norms(comp, yield = "yield")
  expect_error(aps_cnd_bayes(comp, norms))
  expect_error(aps_cnd_bayes(comp, norms,
    prior = list(kappa0 = 1, nu0 = 10, psi_scale = 1,
                 mu0 = "reference_mean", typo = 1)))
  fit <- aps_cnd_bayes(comp, norms,
    prior = list(kappa0 = 1, nu0 = 10, psi_scale = 0.5,
                 mu0 = "reference_mean"),
    threshold = -1, n_draws = 800)
  expect_true(S7::S7_inherits(fit, AgriCNDBayes))
  expect_true(all(fit@summary$lower <= fit@summary$upper))
  expect_true(all(fit@summary$p_below_threshold >= 0 &
                  fit@summary$p_below_threshold <= 1))
  expect_true(all(fit@diagnostics$rhat < 1.05))
  rp <- fit@rank_probability
  expect_equal(as.numeric(tapply(rp$p_most_negative, rp$sample_id, sum)),
               rep(1, 60), tolerance = 1e-8)
  no_thr <- aps_cnd_bayes(comp, norms,
    prior = list(kappa0 = 1, nu0 = 10, psi_scale = 0.5,
                 mu0 = "reference_mean"), n_draws = 400)
  expect_true(all(is.na(no_thr@summary$p_below_threshold)))
  expect_equal(nrow(tidy(fit)), nrow(fit@summary))
  expect_equal(nrow(glance(fit)), 1L)
  expect_true(inherits(autoplot(fit), "ggplot"))
  sens <- aps_cnd_bayes_sensitivity(comp, norms,
    prior = list(kappa0 = 1, nu0 = 10, psi_scale = 0.5,
                 mu0 = "reference_mean"), n_draws = 400)
  expect_equal(nrow(sens), 3L)
  pp <- aps_cnd_bayes_prior_predictive(comp, norms,
    prior = list(kappa0 = 1, nu0 = 10, psi_scale = 0.5,
                 mu0 = "reference_mean"), n_draws = 200)
  expect_equal(nrow(pp), 4L)
  out <- aps_composition_outliers(comp)
  expect_equal(nrow(out), 60L)
})

test_that("Mondrian conformal calibrates within group; audit/coverage", {
  set.seed(2)
  mk <- function(n, grp) data.frame(
    x = rnorm(n), grp = grp,
    y = rnorm(n, sd = ifelse(grp == "a", 1, 3)))
  train <- rbind(mk(200, "a"), mk(200, "b"))
  cal <- rbind(mk(200, "a"), mk(200, "b"))
  test <- rbind(mk(400, "a"), mk(400, "b"))
  model <- aps_train(train, outcome = "y", predictors = "x",
                     task = "regression", engine = "lm")
  conf <- aps_conformal(model, cal, alpha = .1, group = "grp")
  expect_equal(nrow(conf@group_quantiles), 2L)
  expect_true(conf@group_quantiles$quantile[2] >
              conf@group_quantiles$quantile[1])
  pred <- aps_conformal_predict(model, conf, test)
  expect_true(all(pred$upper >= pred$lower))
  audit <- aps_conformal_audit(model, conf, test, group = "grp")
  expect_true(all(audit$coverage > .8 & audit$coverage < .98))
  unseen <- test[1, ]; unseen$grp <- "zzz"
  expect_error(aps_conformal_predict(model, conf, unseen))
  expect_warning(aps_conformal_predict(model, conf, unseen,
                                       fallback = "marginal"))
  cov_sim <- aps_conformal_coverage(reps = 100)
  mond <- cov_sim[cov_sim$method == "mondrian", ]
  marg <- cov_sim[cov_sim$method == "marginal", ]
  expect_true(all(abs(mond$coverage - .9) < .04))
  expect_true(marg$coverage[marg$group == "g2"] < .85)
})

test_that("CWT power, SPA selection and in-fold CV", {
  set.seed(3)
  wl <- seq(400, 900, by = 5)
  M <- t(vapply(1:40, function(i)
    exp(-((wl - (550 + i)) / 60)^2) + rnorm(length(wl), sd = .02),
    numeric(length(wl))))
  y <- as.numeric(1:40) + rnorm(40, sd = 2)
  cwt <- aps_cwt(M, wavelengths = wl, scales = c(1, 2, 4, 8))
  expect_true(S7::S7_inherits(cwt, AgriCWT))
  expect_equal(dim(cwt@power), c(40L, 4L, length(wl)))
  expect_true(all(cwt@power >= 0))
  expect_true(inherits(autoplot(cwt), "ggplot"))
  expect_true(all(cwt@features$argmax_wavelength[cwt@features$scale == 1] > 500 &
                  cwt@features$argmax_wavelength[cwt@features$scale == 1] < 650))
  spa <- aps_wavelet_select_spa(cwt, y = y, n_select = 6)
  expect_equal(nrow(spa@selection), 6L)
  expect_equal(length(unique(spa@selection$feature)), 6L)
  folds <- aps_folds(data.frame(id = rep(1:20, each = 2)),
                     v = 5, id_cols = "id")$fold
  cv <- aps_cwt_spa_cv(cwt, y, folds = folds, n_select = 6)
  expect_equal(nrow(cv@cv_results), 3L)
  expect_true(cv@cv_results$value[cv@cv_results$metric == "r2_oof"] > .5)
  expect_equal(length(unique(cv@selection$fold)), 5L)
})

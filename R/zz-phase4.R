NULL

# Fase 4: Bayesian CND-ILR (conjugate NIW posterior over ILR balances),
# Mondrian/grouped conformal audit + coverage simulation, and CWT-SPA
# spectral features with selection inside the fold. Priors and
# deficiency thresholds are mandatory declarations -- never silent
# defaults; posterior probabilities are relative to the declared
# reference norms, not causal deficiency proof. SPA selection done on
# all rows before validation leaks; aps_cwt_spa_cv() repeats it inside
# each fold. PLSR and Stan/brms engines remain optional Suggests
# backends, declared, never Imports.

.aps_hdi <- function(z, level = 0.95) {
  z <- sort(z[is.finite(z)]); n <- length(z)
  if (!n) return(c(NA_real_, NA_real_))
  k <- max(1L, ceiling(level * n))
  if (k >= n) return(c(z[1L], z[n]))
  widths <- z[(k + 1L):n] - z[seq_len(n - k)]
  i <- which.min(widths)
  c(z[i], z[i + k])
}

.aps_split_rhat <- function(chain_mat) {
  # chain_mat: draws x chains for one scalar; classic split-Rhat.
  n <- nrow(chain_mat); half <- floor(n / 2)
  sp <- cbind(chain_mat[seq_len(half), , drop = FALSE],
              chain_mat[(n - half + 1L):n, , drop = FALSE])
  m <- ncol(sp); nn <- nrow(sp)
  chain_means <- colMeans(sp); chain_vars <- apply(sp, 2L, stats::var)
  W <- mean(chain_vars); B <- nn * stats::var(chain_means)
  if (!is.finite(W) || W <= 0) return(NA_real_)
  sqrt(((nn - 1) / nn * W + B / nn) / W)
}

#' Orthonormal ilr basis from a sequential binary partition (SBP)
#'
#' Each column of `sbp` contrasts a `+1` group against a `-1` group
#' (0 = not in the balance), giving named, interpretable balances
#' instead of anonymous Helmert/pivot coordinates.
#' @param parts Part names.
#' @param sbp Matrix with one row per part and `length(parts) - 1`
#'   columns of -1/0/+1.
#' @return Orthonormal basis matrix usable in [aps_cnd_ilr()] and
#'   [aps_cnd_norms()] via a custom basis.
#' @export
aps_cnd_basis_sbp <- function(parts, sbp) {
  parts <- as.character(parts); D <- length(parts)
  sbp <- as.matrix(sbp)
  if (!identical(dim(sbp), c(D, D - 1L)))
    cli::cli_abort("{.arg sbp} must be a {D} x {D - 1L} matrix (parts x balances).")
  if (!all(sbp %in% c(-1, 0, 1)))
    cli::cli_abort("{.arg sbp} entries must be -1, 0 or +1.")
  B <- matrix(0, D, D - 1L)
  for (j in seq_len(D - 1L)) {
    r <- sum(sbp[, j] == 1); s <- sum(sbp[, j] == -1)
    if (r < 1L || s < 1L)
      cli::cli_abort("Balance {j} needs at least one +1 and one -1 part.")
    B[sbp[, j] == 1, j] <- sqrt(s / (r * (r + s)))
    B[sbp[, j] == -1, j] <- -sqrt(r / (s * (r + s)))
  }
  rownames(B) <- parts
  colnames(B) <- if (!is.null(colnames(sbp))) colnames(sbp)
                 else paste0("balance", seq_len(D - 1L))
  if (max(abs(crossprod(B) - diag(D - 1L))) > 1e-8)
    cli::cli_abort("The supplied SBP does not yield an orthonormal basis (balances must be hierarchical).")
  B
}

#' Audit compositional outliers before CND norms (never excludes)
#'
#' Returns a mask/table only: exclusion before norm construction is a
#' declared user decision, never silent.
#' @param x AgriComposition.
#' @param method mahalanobis (ILR space), iqr (per-part clr), or both.
#' @param cutoff Chi-square probability cutoff for Mahalanobis distance.
#' @return Data frame with distance, flag and method per row.
#' @export
aps_composition_outliers <- function(x, method = c("both", "mahalanobis", "iqr"),
                                     cutoff = 0.975) {
  S7::check_is_S7(x, AgriComposition, arg = "x")
  method <- match.arg(method)
  if (cutoff <= 0 || cutoff >= 1) cli::cli_abort("{.arg cutoff} must lie in (0,1).")
  ilr <- aps_cnd_ilr(x); clr <- aps_cnd_clr(x)
  d2 <- as.numeric(stats::mahalanobis(ilr, colMeans(ilr), stats::cov(ilr)))
  crit <- stats::qchisq(cutoff, df = ncol(ilr))
  flag_m <- d2 > crit
  flag_i <- rep(FALSE, nrow(clr))
  for (j in seq_len(ncol(clr))) {
    qs <- stats::quantile(clr[, j], c(0.25, 0.75), names = FALSE)
    iqr <- qs[2L] - qs[1L]
    flag_i <- flag_i | clr[, j] < qs[1L] - 1.5 * iqr | clr[, j] > qs[2L] + 1.5 * iqr
  }
  flag <- switch(method, mahalanobis = flag_m, iqr = flag_i,
                 both = flag_m | flag_i)
  data.frame(row = seq_len(nrow(clr)), mahalanobis_d2 = d2,
             chi2_cutoff = crit, outlier_mahalanobis = flag_m,
             outlier_iqr = flag_i, outlier = flag,
             note = "Audit mask only; no row was excluded.",
             stringsAsFactors = FALSE)
}

.aps_niw_prior <- function(prior, p, zbar) {
  if (is.null(prior) || !is.list(prior))
    cli::cli_abort(c("A declared {.arg prior} list is required (no silent prior).",
      "i" = "Supply list(kappa0=, nu0=, psi_scale= or psi=, mu0=)."))
  unknown <- setdiff(names(prior), c("kappa0", "nu0", "psi_scale", "psi", "mu0"))
  if (length(unknown))
    cli::cli_abort("Unknown prior key(s): {paste(unknown, collapse=', ')} (typo would silently change the prior).")
  kappa0 <- prior$kappa0; nu0 <- prior$nu0
  if (is.null(kappa0) || length(kappa0) != 1L || !is.finite(kappa0) || kappa0 <= 0)
    cli::cli_abort("{.arg prior$kappa0} must be a positive scalar (prior pseudo-count for the mean).")
  if (is.null(nu0) || length(nu0) != 1L || !is.finite(nu0) || nu0 <= p + 1)
    cli::cli_abort("{.arg prior$nu0} must exceed p + 1 = {p + 1L} for a proper inverse-Wishart prior.")
  psi <- if (!is.null(prior[["psi"]])) as.matrix(prior[["psi"]])
         else if (!is.null(prior[["psi_scale"]])) {
           if (length(prior$psi_scale) != 1L || prior$psi_scale <= 0)
             cli::cli_abort("{.arg prior$psi_scale} must be a positive scalar.")
           diag(prior$psi_scale, p)
         } else cli::cli_abort("Supply {.arg prior$psi_scale} or {.arg prior$psi}.")
  if (!identical(dim(psi), c(p, p)) || max(abs(psi - t(psi))) > 1e-8)
    cli::cli_abort("{.arg prior$psi} must be a symmetric {p} x {p} matrix.")
  mu0_declared <- "declared vector"
  mu0 <- prior$mu0
  if (is.null(mu0))
    cli::cli_abort(c("{.arg prior$mu0} is required: a numeric ILR vector, or the declared string 'reference_mean'.",
      "i" = "'reference_mean' centres the prior on the reference sample (empirical, must be reported)."))
  if (identical(mu0, "reference_mean")) {
    mu0 <- zbar; mu0_declared <- "reference_mean (empirical centring, declared)"
  }
  mu0 <- as.numeric(mu0)
  if (length(mu0) != p || any(!is.finite(mu0)))
    cli::cli_abort("{.arg prior$mu0} must be a finite ILR vector of length {p}.")
  list(kappa0 = kappa0, nu0 = nu0, psi = psi, mu0 = mu0,
       mu0_declared = mu0_declared)
}

#' Bayesian CND diagnosis in ILR coordinates (conjugate NIW posterior)
#'
#' Normal-inverse-Wishart posterior for the reference population in ILR
#' space, propagated to per-sample CND indices
#' `(clr - reference clr mean) / reference clr SD`, so index
#' uncertainty reflects norm estimation, not only sampling noise.
#' Draws are i.i.d. from the conjugate posterior (split into chains
#' for split-Rhat/ESS diagnostics); this is not MCMC and has no
#' divergences. A declared `prior` is mandatory and a deficiency
#' probability is computed only for a declared `threshold`.
#' @param x AgriComposition to diagnose.
#' @param norms Optional AgriCNDNorms (reference population/basis).
#' @param yield,reference,reference_quantile Reference definition when
#'   `norms` is omitted (see [aps_cnd_norms()]).
#' @param basis_method Basis when `norms` is omitted.
#' @param prior Declared list(kappa0, nu0, psi_scale or psi, mu0).
#' @param threshold Optional declared index threshold; posterior
#'   `p_below_threshold` is computed only when supplied.
#' @param n_draws,chains Posterior draws and diagnostic chains.
#' @param seed Seed (user RNG preserved).
#' @return AgriCNDBayes with summary/diagnostics/rank_probability.
#' @export
aps_cnd_bayes <- function(x, norms = NULL, yield = NULL, reference = NULL,
                          reference_quantile = 0.75,
                          basis_method = c("helmert", "pivot"),
                          prior, threshold = NULL, n_draws = 4000L,
                          chains = 4L, seed = 123) {
  S7::check_is_S7(x, AgriComposition, arg = "x")
  if (is.null(norms))
    norms <- aps_cnd_norms(x, yield = yield, reference = reference,
                           reference_quantile = reference_quantile,
                           basis_method = match.arg(basis_method))
  S7::check_is_S7(norms, AgriCNDNorms, arg = "norms")
  if (!identical(x@parts, norms@parts))
    cli::cli_abort("Composition parts/order must match CND norms.")
  if (!is.null(threshold) && (length(threshold) != 1L || !is.finite(threshold)))
    cli::cli_abort("{.arg threshold} must be a single finite index value.")
  n_draws <- as.integer(n_draws); chains <- as.integer(chains)
  if (is.na(n_draws) || n_draws < 400L)
    cli::cli_abort("{.arg n_draws} must be at least 400 for stable HDI/MCSE.")
  if (is.na(chains) || chains < 2L || n_draws %% chains != 0L)
    cli::cli_abort("{.arg chains} must be >= 2 and divide {.arg n_draws}.")
  B <- norms@basis
  ref_comp <- norms@reference_composition
  Z <- aps_cnd_ilr(ref_comp, B)[norms@reference_mask, , drop = FALSE]
  n <- nrow(Z); p <- ncol(Z); zbar <- colMeans(Z)
  pr <- .aps_niw_prior(prior, p, zbar)
  kappa_n <- pr$kappa0 + n; nu_n <- pr$nu0 + n
  mu_n <- (pr$kappa0 * pr$mu0 + n * zbar) / kappa_n
  S <- crossprod(sweep(Z, 2L, zbar))
  d <- zbar - pr$mu0
  psi_n <- pr$psi + S + (pr$kappa0 * n / kappa_n) * tcrossprod(d)
  clr <- aps_cnd_clr(x); D <- length(x@parts); ns <- nrow(clr)
  .restore_rng <- .aps_seed_guard(seed); on.exit(.restore_rng(), add = TRUE)
  psi_n_inv <- solve(psi_n)
  mu_draws <- matrix(NA_real_, n_draws, p,
                     dimnames = list(NULL, colnames(Z)))
  idx_draws <- array(NA_real_, dim = c(n_draws, ns, D))
  for (s in seq_len(n_draws)) {
    W <- stats::rWishart(1L, nu_n, psi_n_inv)[, , 1L]
    Sigma <- solve(W)
    mu <- as.numeric(mu_n + t(chol(Sigma / kappa_n)) %*% stats::rnorm(p))
    mu_draws[s, ] <- mu
    clr_mean <- as.numeric(B %*% mu)
    clr_sd <- sqrt(pmax(diag(B %*% Sigma %*% t(B)), .Machine$double.eps))
    idx_draws[s, , ] <- sweep(sweep(clr, 2L, clr_mean, "-"), 2L, clr_sd, "/")
  }
  per_chain <- n_draws %/% chains
  diagnostics <- do.call(rbind, lapply(seq_len(p), function(j) {
    cm <- matrix(mu_draws[, j], nrow = per_chain, ncol = chains)
    rhat <- .aps_split_rhat(cm)
    data.frame(parameter = paste0("mu_", colnames(Z)[j]),
               estimate = mean(mu_draws[, j]), sd = stats::sd(mu_draws[, j]),
               ess = n_draws, rhat = rhat,
               mcse_mean = stats::sd(mu_draws[, j]) / sqrt(n_draws),
               stringsAsFactors = FALSE)
  })); rownames(diagnostics) <- NULL
  if (any(diagnostics$rhat > 1.05, na.rm = TRUE) ||
      any(diagnostics$ess < 400))
    cli::cli_warn("Bayesian diagnostics flagged (Rhat > 1.05 or ESS < 400); increase n_draws and inspect before interpreting.")
  rows <- list(); k <- 0L
  for (i in seq_len(ns)) for (j in seq_len(D)) {
    z <- idx_draws[, i, j]; hdi <- .aps_hdi(z, 0.95)
    et <- stats::quantile(z, c(0.025, 0.975), names = FALSE)
    k <- k + 1L
    rows[[k]] <- data.frame(
      sample_id = i, part = x@parts[j],
      is_residual = x@parts[j] == x@residual_name,
      estimate = stats::median(z), mean = mean(z), sd = stats::sd(z),
      lower = hdi[1L], upper = hdi[2L], et_lower = et[1L], et_upper = et[2L],
      mcse_mean = stats::sd(z) / sqrt(n_draws),
      p_below_threshold = if (is.null(threshold)) NA_real_
                          else mean(z < threshold),
      threshold = if (is.null(threshold)) NA_real_ else threshold,
      stringsAsFactors = FALSE)
  }
  summary <- do.call(rbind, rows); rownames(summary) <- NULL
  nut <- which(x@parts != x@residual_name)
  rank_probability <- do.call(rbind, lapply(seq_len(ns), function(i) {
    sub <- idx_draws[, i, nut, drop = FALSE]
    dim(sub) <- c(n_draws, length(nut))
    most <- apply(sub, 1L, which.min)
    data.frame(sample_id = i, part = x@parts[nut],
               p_most_negative = tabulate(most, length(nut)) / n_draws,
               stringsAsFactors = FALSE)
  })); rownames(rank_probability) <- NULL
  AgriCNDBayes(summary = summary, diagnostics = diagnostics,
               rank_probability = rank_probability,
               metadata = list(
                 created_at = .aps_timestamp(), n_reference = n,
                 n_draws = n_draws, chains = chains, seed = seed,
                 prior = list(kappa0 = pr$kappa0, nu0 = pr$nu0,
                              psi = pr$psi, mu0 = pr$mu0,
                              mu0_declared = pr$mu0_declared),
                 threshold = threshold,
                 method = "conjugate NIW posterior in ILR coordinates (i.i.d. draws, not MCMC)",
                 warning = paste("Posterior probabilities are relative to the",
                                 "declared prior and reference norms; not causal",
                                 "deficiency proof. Residual part is a closure",
                                 "component, excluded from rank probabilities.")))
}

#' Prior sensitivity for Bayesian CND (exact refits)
#' @param x AgriComposition.
#' @param norms Optional AgriCNDNorms.
#' @param prior Declared prior (see [aps_cnd_bayes()]).
#' @param scales Multipliers applied to kappa0 and psi_scale/psi.
#' @param ... Passed to [aps_cnd_bayes()] (e.g. threshold, seed).
#' @return Data frame of median-index shifts versus the declared prior.
#' @export
aps_cnd_bayes_sensitivity <- function(x, norms = NULL, prior,
                                      scales = c(0.5, 2), ...) {
  base <- aps_cnd_bayes(x, norms = norms, prior = prior, ...)
  out <- list(data.frame(scale = 1, max_abs_median_shift = 0,
                         mean_abs_median_shift = 0))
  for (sc in scales) {
    pr <- prior; pr$kappa0 <- prior$kappa0 * sc
    if (!is.null(prior[["psi_scale"]])) pr$psi_scale <- prior[["psi_scale"]] * sc
    if (!is.null(prior[["psi"]])) pr$psi <- prior[["psi"]] * sc
    fit <- aps_cnd_bayes(x, norms = norms, prior = pr, ...)
    shift <- abs(fit@summary$estimate - base@summary$estimate)
    out[[length(out) + 1L]] <- data.frame(
      scale = sc, max_abs_median_shift = max(shift),
      mean_abs_median_shift = mean(shift))
  }
  do.call(rbind, out)
}

#' Prior-predictive check for Bayesian CND
#' @param x AgriComposition (parts/basis/reference definition).
#' @param norms Optional AgriCNDNorms.
#' @param prior Declared prior (see [aps_cnd_bayes()]).
#' @param n_draws Prior draws.
#' @param seed Seed (user RNG preserved).
#' @return Per-part prior-predictive composition quantiles.
#' @export
aps_cnd_bayes_prior_predictive <- function(x, norms = NULL, prior,
                                           n_draws = 2000L, seed = 123) {
  S7::check_is_S7(x, AgriComposition, arg = "x")
  if (is.null(norms))
    cli::cli_abort("Supply {.arg norms} so the basis/reference are declared.")
  B <- norms@basis; p <- ncol(B)
  Z <- aps_cnd_ilr(norms@reference_composition, B)[norms@reference_mask, , drop = FALSE]
  pr <- .aps_niw_prior(prior, p, colMeans(Z))
  .restore_rng <- .aps_seed_guard(seed); on.exit(.restore_rng(), add = TRUE)
  psi_inv <- solve(pr$psi)
  comps <- matrix(NA_real_, n_draws, length(x@parts),
                  dimnames = list(NULL, x@parts))
  for (s in seq_len(n_draws)) {
    Sigma <- solve(stats::rWishart(1L, pr$nu0, psi_inv)[, , 1L])
    mu <- as.numeric(pr$mu0 + t(chol(Sigma / pr$kappa0)) %*% stats::rnorm(p))
    z <- as.numeric(mu + t(chol(Sigma)) %*% stats::rnorm(p))
    comps[s, ] <- aps_cnd_inverse_ilr(matrix(z, nrow = 1L), B, x@total)[1L, ]
  }
  do.call(rbind, lapply(x@parts, function(part) {
    qs <- stats::quantile(comps[, part], c(0.025, 0.5, 0.975), names = FALSE)
    data.frame(part = part, prior_q025 = qs[1L], prior_median = qs[2L],
               prior_q975 = qs[3L],
               observed_median = stats::median(x@composition[, part]),
               stringsAsFactors = FALSE)
  }))
}

#' Optional brms backend for Bayesian ILR balances (Suggests only)
#'
#' Stan/brms is never an Import. Without the backend this errors
#' clearly; the conjugate [aps_cnd_bayes()] is the core path.
#' @param x AgriComposition.
#' @param norms AgriCNDNorms.
#' @param prior Declared brms prior object (mandatory).
#' @param ... Passed to `brms::brm()`.
#' @return A brms fit (only when brms is installed).
#' @export
aps_cnd_bayes_brms <- function(x, norms, prior, ...) {
  if (!requireNamespace("brms", quietly = TRUE))
    cli::cli_abort("Optional package {.pkg brms} is required for the Stan backend; use {.fn aps_cnd_bayes} for the conjugate core path.")
  if (missing(prior) || is.null(prior))
    cli::cli_abort("A declared {.arg prior} is mandatory for the brms backend.")
  Z <- aps_cnd_ilr(x, norms@basis)
  dat <- as.data.frame(Z)
  f <- stats::as.formula(paste0("brms::mvbind(",
                                paste(colnames(Z), collapse = ", "), ") ~ 1"))
  brms::brm(f, data = dat, prior = prior, ...)
}

#' Audit conformal coverage overall and by group
#' @param model AgriModel.
#' @param conformal AgriConformal.
#' @param data Assessment data with the outcome (untouched by calibration).
#' @param group Optional group column name or vector.
#' @return Coverage table with Wilson intervals.
#' @export
aps_conformal_audit <- function(model, conformal, data, group = NULL) {
  S7::check_is_S7(model, AgriModel, arg = "model")
  S7::check_is_S7(conformal, AgriConformal, arg = "conformal")
  if (!model@outcome %in% names(data))
    cli::cli_abort("Assessment data lack the outcome column.")
  gv <- if (is.null(group)) rep("all", nrow(data))
        else if (is.character(group) && length(group) == 1L &&
                 group %in% names(data)) as.character(data[[group]])
        else as.character(group)
  if (length(gv) != nrow(data) || anyNA(gv))
    cli::cli_abort("{.arg group} must have one non-missing value per row.")
  pred <- aps_conformal_predict(model, conformal, data, group = group)
  y <- data[[model@outcome]]
  covered <- if (model@task == "regression")
    as.numeric(y) >= pred$lower & as.numeric(y) <= pred$upper
  else vapply(seq_len(nrow(data)), function(i)
    as.character(y[i]) %in% strsplit(pred$set[i], "|", fixed = TRUE)[[1L]],
    logical(1))
  do.call(rbind, lapply(sort(unique(gv)), function(g) {
    z <- covered[gv == g]; n <- length(z); phat <- mean(z)
    zc <- stats::qnorm(0.975); den <- 1 + zc^2 / n
    centre <- (phat + zc^2 / (2 * n)) / den
    half <- zc * sqrt(phat * (1 - phat) / n + zc^2 / (4 * n^2)) / den
    data.frame(group = g, n = n, coverage = phat,
               wilson_lower = max(0, centre - half),
               wilson_upper = min(1, centre + half),
               nominal = 1 - conformal@alpha,
               mcse = sqrt(phat * (1 - phat) / n),
               stringsAsFactors = FALSE)
  }))
}

#' Known-truth conformal coverage simulation (marginal vs Mondrian)
#'
#' Two groups with different residual scales: marginal calibration
#' undercovers the high-variance group; Mondrian calibration targets
#' nominal coverage within each pre-declared group.
#' @param n_cal,n_test Calibration/test rows per group.
#' @param reps Simulation replicates.
#' @param alpha Miscoverage level.
#' @param sd_group Residual SDs of the two groups.
#' @param seed Seed (user RNG preserved).
#' @return Coverage by method/group with MCSE.
#' @export
aps_conformal_coverage <- function(n_cal = 200L, n_test = 200L, reps = 200L,
                                   alpha = 0.1, sd_group = c(1, 3),
                                   seed = 123) {
  if (length(sd_group) != 2L || any(sd_group <= 0))
    cli::cli_abort("{.arg sd_group} must hold two positive residual SDs.")
  .restore_rng <- .aps_seed_guard(seed); on.exit(.restore_rng(), add = TRUE)
  qfun <- function(scores) {
    rk <- ceiling((length(scores) + 1) * (1 - alpha))
    if (rk > length(scores)) Inf else sort(scores)[rk]
  }
  cov <- matrix(0, reps, 4L,
                dimnames = list(NULL, c("marginal_g1", "marginal_g2",
                                        "mondrian_g1", "mondrian_g2")))
  for (r in seq_len(reps)) {
    cal <- lapply(sd_group, function(s) abs(stats::rnorm(n_cal, sd = s)))
    test <- lapply(sd_group, function(s) abs(stats::rnorm(n_test, sd = s)))
    qm <- qfun(unlist(cal))
    cov[r, 1L] <- mean(test[[1L]] <= qm); cov[r, 2L] <- mean(test[[2L]] <= qm)
    cov[r, 3L] <- mean(test[[1L]] <= qfun(cal[[1L]]))
    cov[r, 4L] <- mean(test[[2L]] <= qfun(cal[[2L]]))
  }
  do.call(rbind, lapply(colnames(cov), function(nm) {
    data.frame(method = sub("_g[12]$", "", nm),
               group = sub(".*_(g[12])$", "\\1", nm),
               coverage = mean(cov[, nm]),
               mcse = stats::sd(cov[, nm]) / sqrt(reps),
               nominal = 1 - alpha, reps = reps,
               stringsAsFactors = FALSE)
  }))
}

.aps_cwt_kernel <- function(scale, mother, n) {
  half <- ceiling(4 * scale)
  t <- seq(-half, half) / scale
  psi <- switch(mother,
    morlet = pi^(-0.25) * exp(1i * 6 * t) * exp(-t^2 / 2),
    gaus1 = -t * exp(-t^2 / 2),
    mexican = (1 - t^2) * exp(-t^2 / 2))
  Conj(psi) / sqrt(scale)
}

#' Continuous wavelet transform of spectra (CWT power)
#'
#' Base-R FFT convolution with reflect padding. Scales are in sample
#' (band) units; the approximate wavelength width is recorded.
#' Edge regions within the cone of influence are declared in metadata
#' and must not be interpreted as spectral features.
#' @param x AgriSpectrum or numeric matrix (samples x bands).
#' @param wavelengths Band wavelengths for matrix input.
#' @param scales Positive scales in band units.
#' @param mother morlet, gaus1 or mexican.
#' @return AgriCWT with power array and per-scale feature table.
#' @export
aps_cwt <- function(x, wavelengths = NULL, scales = c(1, 2, 4, 8, 16),
                    mother = c("morlet", "gaus1", "mexican")) {
  mother <- match.arg(mother)
  sample_data <- NULL
  if (S7::S7_inherits(x, AgriSpectrum)) {
    M <- x@spectra; wavelengths <- x@wavelengths; sample_data <- x@sample_data
  } else {
    M <- as.matrix(x)
    if (is.null(wavelengths)) wavelengths <- seq_len(ncol(M))
  }
  if (!is.numeric(M) || any(!is.finite(M)))
    cli::cli_abort("CWT input must be a finite numeric matrix/AgriSpectrum.")
  if (length(wavelengths) != ncol(M) || any(diff(wavelengths) <= 0))
    cli::cli_abort("{.arg wavelengths} must be strictly increasing, one per band.")
  if (any(scales <= 0) || any(!is.finite(scales)))
    cli::cli_abort("{.arg scales} must be positive.")
  if (ncol(M) < 16L)
    cli::cli_warn("Only {ncol(M)} bands: CWT edge effects dominate; interpret with care.")
  n <- ncol(M); ns <- nrow(M)
  power <- array(NA_real_, dim = c(ns, length(scales), n),
                 dimnames = list(NULL, paste0("scale_", scales), NULL))
  for (si in seq_along(scales)) {
    kern <- .aps_cwt_kernel(scales[si], mother, n)
    pad <- length(kern)
    for (i in seq_len(ns)) {
      sig <- M[i, ]
      ext <- c(rev(sig[seq_len(min(pad, n))]), sig,
               rev(sig[(n - min(pad, n) + 1L):n]))
      conv <- stats::convolve(ext, kern, type = "open")
      start <- pad + (length(kern) %/% 2L) + 1L
      coef <- conv[start:(start + n - 1L)]
      power[i, si, ] <- Mod(coef)^2
    }
  }
  feats <- do.call(rbind, lapply(seq_len(ns), function(i)
    do.call(rbind, lapply(seq_along(scales), function(si) {
      pw <- power[i, si, ]
      data.frame(sample_id = i, scale = scales[si],
                 mean_power = mean(pw), max_power = max(pw),
                 argmax_wavelength = wavelengths[which.max(pw)],
                 energy_fraction = sum(pw) / sum(power[i, , ]),
                 stringsAsFactors = FALSE)
    }))))
  rownames(feats) <- NULL
  AgriCWT(power = power, features = feats,
          wavelengths = as.double(wavelengths),
          scales = as.double(scales), mother = mother,
          metadata = list(
            created_at = .aps_timestamp(), sample_data = sample_data,
            scale_unit = "bands",
            approx_wavelength_width = scales * stats::median(diff(wavelengths)),
            cone_of_influence_bands = ceiling(2 * scales),
            warning = paste("Power within cone_of_influence_bands of either",
                            "edge is padding-influenced; scales are band units,",
                            "not physical wavelengths.")))
}

.aps_cwt_feature_matrix <- function(x, log_power = TRUE) {
  pw <- x@power
  M <- matrix(NA_real_, dim(pw)[1L], dim(pw)[2L] * dim(pw)[3L])
  cn <- character(ncol(M)); k <- 0L
  for (si in seq_len(dim(pw)[2L])) for (j in seq_len(dim(pw)[3L])) {
    k <- k + 1L; M[, k] <- pw[, si, j]
    cn[k] <- paste0("s", x@scales[si], "_wl", x@wavelengths[j])
  }
  colnames(M) <- cn
  if (log_power) M <- log1p(pmax(M, 0))
  M
}

.aps_spa_select <- function(X, n_select) {
  X <- scale(X, center = TRUE, scale = FALSE)
  norms <- colSums(X^2)
  selected <- which.max(norms)
  proj <- X
  for (step in seq_len(n_select - 1L)) {
    v <- proj[, selected[length(selected)]]
    nv <- sum(v^2)
    if (nv <= .Machine$double.eps) break
    proj <- proj - tcrossprod(v, as.numeric(crossprod(v, proj)) / nv)
    norms <- colSums(proj^2); norms[selected] <- -Inf
    selected <- c(selected, which.max(norms))
  }
  selected
}

#' Successive Projections Algorithm (SPA) on CWT features
#'
#' Classic SPA: iteratively selects the feature with maximum norm in
#' the subspace orthogonal to already-selected features (minimal
#' collinearity). Selection on all rows before validation leaks --
#' use [aps_cwt_spa_cv()] for honest performance.
#' @param x AgriCWT or numeric feature matrix.
#' @param y Optional outcome, reported as univariate correlation only.
#' @param n_select Number of features to select.
#' @return AgriSPASelection.
#' @export
aps_wavelet_select_spa <- function(x, y = NULL, n_select = 10L) {
  X <- if (S7::S7_inherits(x, AgriCWT)) .aps_cwt_feature_matrix(x)
       else as.matrix(x)
  if (!is.numeric(X) || any(!is.finite(X)))
    cli::cli_abort("SPA features must be finite numeric.")
  n_select <- as.integer(n_select)
  if (is.na(n_select) || n_select < 1L || n_select > ncol(X))
    cli::cli_abort("{.arg n_select} must lie in 1..{ncol(X)}.")
  sel <- .aps_spa_select(X, n_select)
  selection <- data.frame(
    order = seq_along(sel), feature = colnames(X)[sel],
    column = sel,
    univariate_cor = if (is.null(y)) NA_real_
                     else vapply(sel, function(j)
                       stats::cor(X[, j], as.numeric(y)), numeric(1)),
    stringsAsFactors = FALSE)
  AgriSPASelection(selection = selection, cv_results = data.frame(),
                   metadata = list(created_at = .aps_timestamp(),
                     method = "SPA (successive projections, minimal collinearity)",
                     warning = "Selection used all rows; repeat inside folds for validation (aps_cwt_spa_cv)."))
}

#' CWT-SPA validation with selection inside each fold
#'
#' SPA selection, standardisation and ridge regression are refit on
#' training rows only, per fold; out-of-fold predictions give the
#' honest performance estimate. PLSR remains an optional declared
#' backend, not the core engine.
#' @param x AgriCWT or numeric feature matrix.
#' @param y Numeric outcome.
#' @param folds Fold id per row (e.g. from [aps_folds()]); grouped
#'   folds keep whole experimental units out.
#' @param n_select SPA features per fold.
#' @param lambda Ridge penalty (declared).
#' @return AgriSPASelection with per-fold selection and OOF metrics.
#' @export
aps_cwt_spa_cv <- function(x, y, folds, n_select = 10L, lambda = 1) {
  X <- if (S7::S7_inherits(x, AgriCWT)) .aps_cwt_feature_matrix(x)
       else as.matrix(x)
  y <- as.numeric(y)
  if (length(y) != nrow(X) || length(folds) != nrow(X) || anyNA(y) || anyNA(folds))
    cli::cli_abort("{.arg y} and {.arg folds} must match rows without missing values.")
  if (lambda < 0) cli::cli_abort("{.arg lambda} must be non-negative.")
  oof <- rep(NA_real_, length(y)); sel_rows <- list()
  for (f in sort(unique(folds))) {
    tr <- folds != f; te <- folds == f
    if (sum(tr) < 5L || sum(te) < 1L)
      cli::cli_abort("Fold {f} leaves too few training rows.")
    sel <- .aps_spa_select(X[tr, , drop = FALSE], n_select)
    mu <- colMeans(X[tr, sel, drop = FALSE])
    sdv <- apply(X[tr, sel, drop = FALSE], 2L, stats::sd)
    sdv[sdv <= 0] <- 1
    Xtr <- scale(X[tr, sel, drop = FALSE], mu, sdv)
    Xte <- scale(X[te, sel, drop = FALSE], mu, sdv)
    ybar <- mean(y[tr])
    beta <- solve(crossprod(Xtr) + diag(lambda, length(sel)),
                  crossprod(Xtr, y[tr] - ybar))
    oof[te] <- ybar + as.numeric(Xte %*% beta)
    sel_rows[[length(sel_rows) + 1L]] <- data.frame(
      fold = f, order = seq_along(sel), feature = colnames(X)[sel],
      column = sel, stringsAsFactors = FALSE)
  }
  selection <- do.call(rbind, sel_rows); rownames(selection) <- NULL
  resid <- y - oof
  cv_results <- data.frame(
    metric = c("rmse_oof", "mae_oof", "r2_oof"),
    value = c(sqrt(mean(resid^2)), mean(abs(resid)),
              1 - sum(resid^2) / sum((y - mean(y))^2)),
    n = length(y), n_select = n_select, lambda = lambda,
    stringsAsFactors = FALSE)
  AgriSPASelection(selection = selection, cv_results = cv_results,
                   metadata = list(created_at = .aps_timestamp(),
                     method = "SPA inside fold + ridge (declared lambda)",
                     oof_prediction = oof,
                     warning = paste("Selection/standardisation refit per fold;",
                                     "grouped folds are the user's declared design.")))
}

# Specialised CWT heatmap (mean power over samples); other Fase 4
# classes use the generic interval/bar figures from their tidy tables.
.aps_cwt_plot <- function(x, component = NULL, ...) {
  td <- tidy(x, component = component)
  pw <- x@power
  mean_power <- apply(pw, c(2L, 3L), mean)
  df <- expand.grid(scale = x@scales, wavelength = x@wavelengths)
  df$mean_power <- as.numeric(mean_power)  # column-major: scale varies fastest, matching expand.grid
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$wavelength,
                                        y = factor(.data$scale),
                                        fill = log1p(.data$mean_power))) +
    ggplot2::geom_raster() +
    ggplot2::scale_fill_viridis_c() +
    ggplot2::labs(x = "Wavelength", y = "Scale (bands)",
                  fill = "log1p mean power")
  .aps_finish_plot(p, x, td, paste0("CWT power (", x@mother, ")"),
                   "Heatmap of mean CWT power by scale and wavelength.",
                   "Edge bands within the cone of influence are padding-influenced.")
}

S7::method(autoplot, AgriCWT) <- function(object, component = NULL, ...)
  .aps_cwt_plot(object, component = component, ...)
S7::method(plot, AgriCWT) <- function(x, y = NULL, ...) {
  if (!is.null(y))
    cli::cli_abort("{.arg y} is not used for agriPlantStress result plots.")
  p <- autoplot(x, ...); print(p); invisible(p)
}

\name{aps_phase4}
\alias{aps_phase4}
\alias{aps_cnd_basis_sbp}
\alias{aps_composition_outliers}
\alias{aps_cnd_bayes}
\alias{aps_cnd_bayes_sensitivity}
\alias{aps_cnd_bayes_prior_predictive}
\alias{aps_cnd_bayes_brms}
\alias{aps_conformal_audit}
\alias{aps_conformal_coverage}
\alias{aps_cwt}
\alias{aps_wavelet_select_spa}
\alias{aps_cwt_spa_cv}
\alias{AgriCNDBayes}
\alias{AgriCWT}
\alias{AgriSPASelection}
\title{Bayesian CND-ILR, grouped conformal and CWT-SPA (Phase 4)}
\description{
Conjugate normal-inverse-Wishart posterior for CND reference norms in
ILR coordinates with mandatory declared prior and threshold-only
deficiency probabilities; Mondrian (grouped) split-conformal
calibration with coverage audit and known-truth simulation; and
continuous wavelet transform power with Successive Projections
Algorithm feature selection repeated inside validation folds.
Posterior probabilities are relative to the declared prior/reference
norms, conformal guarantees are marginal (within pre-declared groups
for Mondrian), and wavelet edge regions are declared, not interpreted.
}
\usage{
aps_cnd_basis_sbp(parts, sbp)
aps_composition_outliers(x, method = c("both", "mahalanobis", "iqr"),
                         cutoff = 0.975)
aps_cnd_bayes(x, norms = NULL, yield = NULL, reference = NULL,
              reference_quantile = 0.75,
              basis_method = c("helmert", "pivot"), prior,
              threshold = NULL, n_draws = 4000L, chains = 4L, seed = 123)
aps_cnd_bayes_sensitivity(x, norms = NULL, prior, scales = c(0.5, 2), ...)
aps_cnd_bayes_prior_predictive(x, norms = NULL, prior, n_draws = 2000L,
                               seed = 123)
aps_cnd_bayes_brms(x, norms, prior, ...)
aps_conformal_audit(model, conformal, data, group = NULL)
aps_conformal_coverage(n_cal = 200L, n_test = 200L, reps = 200L,
                       alpha = 0.1, sd_group = c(1, 3), seed = 123)
aps_cwt(x, wavelengths = NULL, scales = c(1, 2, 4, 8, 16),
        mother = c("morlet", "gaus1", "mexican"))
aps_wavelet_select_spa(x, y = NULL, n_select = 10L)
aps_cwt_spa_cv(x, y, folds, n_select = 10L, lambda = 1)
}
\arguments{
\item{x}{AgriComposition (Bayesian/outliers), AgriSpectrum or matrix
(CWT), AgriCWT or feature matrix (SPA).}
\item{parts, sbp}{Part names and -1/0/+1 sequential binary partition.}
\item{method, cutoff}{Outlier audit method and chi-square cutoff.}
\item{norms}{Optional AgriCNDNorms reference population/basis.}
\item{yield, reference, reference_quantile, basis_method}{Reference
definition when \code{norms} is omitted.}
\item{prior}{Mandatory declared prior: list(kappa0, nu0, psi_scale or
psi, mu0) for the conjugate path; a brms prior for the Stan backend.}
\item{threshold}{Optional declared CND index threshold.}
\item{n_draws, chains, seed}{Posterior draws, diagnostic chains, seed.}
\item{scales}{Prior sensitivity multipliers, or CWT scales in bands.}
\item{wavelengths, mother}{Band wavelengths and wavelet mother.}
\item{model, conformal, data, group}{Conformal audit inputs.}
\item{n_cal, n_test, reps, alpha, sd_group}{Coverage simulation.}
\item{y, folds, n_select, lambda}{SPA outcome, fold ids, features per
fold and declared ridge penalty.}
\item{...}{Passed to the underlying fit.}
}
\value{S7 result objects (\code{AgriCNDBayes}, \code{AgriCWT},
\code{AgriSPASelection}) or data frames, as documented per function.}
\references{
Wen, S. et al. (2022). Continuous Wavelet Transform and Back Propagation
Neural Network for Condition Monitoring Chlorophyll Fluorescence Parameters
Fv/Fm of Rice Leaves. \emph{Agriculture}, 12(8), 1197.
\doi{10.3390/agriculture12081197}

Passos, D. d. R. C. et al. (2024). Nutritional Diagnosis of Potato Crops
Using the Multivariate Method. \emph{Agronomy}, 14(7), 1500.
\doi{10.3390/agronomy14071500}

Chen, X., Li, F. & Chang, Q. (2023). Combination of Continuous Wavelet
Transform and Successive Projection Algorithm for the Estimation of Winter
Wheat Plant Nitrogen Concentration. \emph{Remote Sensing}, 15(4), 997.
\doi{10.3390/rs15040997}

Zhang, L. et al. (2024). Hyperspectral Estimation of Chlorophyll Content in
Wheat under CO2 Stress Based on Fractional Order Differentiation and
Continuous Wavelet Transforms. \emph{Remote Sensing}, 16(17), 3341.
\doi{10.3390/rs16173341}

Cui, A. et al. (2026). The Role of Solar-Induced Chlorophyll Fluorescence
(SIF) in the Mechanistic Simulation of Eco-Hydrological Processes.
\emph{Remote Sensing}, 18(9), 1364. \doi{10.3390/rs18091364}
(SIF background; no SIF sensor module is implemented in 1.1.0.)

Qi, X. et al. (2026). Estimation of Citrus Leaf Relative Water Content Using
CWT Combined with Chlorophyll-Sensitive Bands. \emph{Sensors}, 26(2), 467.
\doi{10.3390/s26020467}
}
\examples{
set.seed(1)
d <- data.frame(yield = rnorm(40, 5, 1), N = rnorm(40, 3, 0.3),
                P = rnorm(40, 0.3, 0.05), K = rnorm(40, 2, 0.3))
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K"), units = "\%")
norms <- aps_cnd_norms(comp, yield = "yield")
sbp <- matrix(c(1, -1, -1, -1, 0, 1, -1, -1, 0, 0, 1, -1), nrow = 4)
aps_cnd_basis_sbp(comp@parts, sbp)
head(aps_composition_outliers(comp))
prior <- list(kappa0 = 1, nu0 = 10, psi_scale = 0.5,
              mu0 = "reference_mean")
fit <- aps_cnd_bayes(comp, norms, prior = prior, threshold = -1,
                     n_draws = 400)
head(fit@summary)
aps_cnd_bayes_prior_predictive(comp, norms, prior = prior, n_draws = 200)
aps_cnd_bayes_sensitivity(comp, norms, prior = prior, scales = 2,
                          n_draws = 400)
## Optional brms backend (Suggests):
if (requireNamespace("brms", quietly = TRUE)) {
  aps_cnd_bayes_brms(comp, norms, prior = prior)
}
d2 <- data.frame(y = rnorm(60), x = rnorm(60))
d2$y <- 1 + 2 * d2$x + rnorm(60, sd = 0.3)
m <- aps_train(d2[1:30, ], "y", "x", task = "regression", engine = "lm")
cf <- aps_conformal(m, d2[31:50, ], alpha = 0.1)
aps_conformal_audit(m, cf, d2[51:60, ])
cov_sim <- aps_conformal_coverage(reps = 20)
cov_sim
sp <- aps_demo_data("spectra")
sp <- sp[sp$sample_id \%in\% unique(sp$sample_id)[1:30], ]
x <- aps_spectrum(sp, id = "sample_id")
cwt <- aps_cwt(x, scales = c(1, 2, 4))
dim(cwt@power)
aps_wavelet_select_spa(cwt, n_select = 5)@selection
aps_cwt_spa_cv(cwt, y = rnorm(30), folds = rep(1:3, 10), n_select = 3)
}

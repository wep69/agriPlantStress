# agriPlantStress

`agriPlantStress` is an R-first scientific workflow for integrated diagnosis
and modelling of crop stress: experimental design, provenance and instrument
quality control; chlorophyll meters, PAM fluorescence and the OJIP/JIP-test;
gas exchange and plant water relations; thermal and RGB imaging; tissue
nutrition, salinity, DRIS and CND/compositional analysis; spectroscopy,
hyperspectral imaging and wavelet features; multi-sensor fusion and early
warning; and leakage-aware predictive modelling with probability calibration,
split-conformal uncertainty, interpretable-model summaries and model cards.

Three distinctions are kept explicit throughout:

- **the experimental unit** — independent replication is declared in the
  design, so repeated or technical measurements are never silently counted
  as replicates;
- **diagnosis vs. causation** — a DRIS/CND imbalance, a sensor feature or an
  XAI importance is a relative signal against declared norms, not by itself
  proof of a causal deficiency or of fertiliser response;
- **marginal vs. group guarantees** — grouped, spatial, temporal and external
  validation, and Mondrian (group-conditional) conformal calibration, are
  available because a good average can hide a badly covered group.

The public API is S7-based (219 exports in version 1.1.0), with `ggplot2`, `tinytable` and `tibble` as
mandatory imports for publication tables and figures; specialised scientific
backends (for example `brms`, `ranger`, `xgboost`, `waveslim`, `hyperSpec`,
`compositions`) remain optional `Suggests`. Every example below is
self-contained — it loads the package, uses the packaged synthetic demo data
(or a declared simulation), prints an interpretive table and saves a 600 dpi
figure — and every number shown was produced by running the code exactly as
written (seed 42 wherever randomness is involved). Demo data are synthetic
with planted structure: they illustrate the workflow, they are not field
evidence.

## Installation

Install from GitHub with all dependencies (`dependencies = TRUE` also brings
the `Suggests` backends):

```r
# Option 1: remotes
install.packages("remotes")
remotes::install_github("wep69/agriPlantStress", dependencies = TRUE)

# Option 2: pak
install.packages("pak", repos = "https://r-lib.github.io/p/pak/dev/")
pak::pak("wep69/agriPlantStress", dependencies = TRUE)
```

Verify the installation:

```r
library(agriPlantStress)
packageVersion("agriPlantStress")
aps_capabilities()
aps_doctor()
```

## Example 1 — Experimental design, provenance and instrument QC

```r
library(agriPlantStress)
d <- aps_demo_data("integrated")            # synthetic demo: 120 plants x 6 days
design <- aps_design("RCBD", unique(d$treatment), blocks = "block",
                     subjects = "plant_id", time = "day",
                     experimental_unit = "plant_id")
x <- aps_data(d, design = design, units = list(SPAD = "index", FvFm = "ratio"),
              provenance = list(source = "aps_demo_data('integrated'), synthetic"),
              key = c("plant_id", "day"))
aps_validate(x)                             # valid: TRUE

# QC through the instrument-profile route, with three declared injected faults
qc_data <- d[, c("plant_id", "treatment", "day", "SPAD", "FvFm")]
qc_data$SPAD[c(3, 50)] <- c(-2, 140)        # outside the 0-100 SPAD scale
qc_data$FvFm[10] <- NA
f <- tempfile(fileext = ".csv"); write.csv(qc_data, f, row.names = FALSE)
qc <- aps_qc(aps_import(f, profile = "generic_spad"),
             rules = list(fvfm_outside_0_1 = function(z)
               !is.na(z$FvFm) & (z$FvFm < 0 | z$FvFm > 1)))
qc$summary                                  # flags per rule; nothing is deleted

agg <- aggregate(SPAD ~ treatment + day, data = d, mean)
p <- ggplot2::ggplot(agg, ggplot2::aes(day, SPAD, colour = treatment)) +
  ggplot2::geom_line(linewidth = 0.9) + ggplot2::geom_point(size = 2) +
  scale_colour_aps() + theme_aps_pub() +
  ggplot2::labs(x = "Day", y = "Mean SPAD (index)", colour = "Treatment",
                title = "Design-aware QC starts from the experimental unit")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example1_design_qc.png", p, width = 8.5, height = 4.8, dpi = 600)
```

| QC rule | Rows flagged (of 720) |
|---|---:|
| `missing_any` | 1 |
| `nonfinite_numeric` | 0 |
| `duplicate_row` | 0 |
| `spad_outside_instrument_scale` | 2 |
| `fvfm_outside_0_1` (user rule) | 0 |

![Example 1: mean SPAD trajectories by treatment](figs/example1_design_qc.png)

**Reading.** The design object declares the plant as the experimental unit
(120 plants, 6 treatments, 4 blocks, days 0–20), so the 720 rows are read as
6 repeated measures per plant, not 720 replicates; `aps_validate()` returns
`valid: TRUE` with units and provenance recorded. QC flags exactly the three
declared injected faults (2 SPAD values outside the 0–100 instrument scale,
1 missing Fv/Fm) and deletes nothing — flagging is separated from any
decision to exclude. By day 20, mean SPAD is 46.9 in the control against
35.5 under N deficiency, 39.1 under salinity × K deficiency, 41.0 under
salinity, 42.7 under K deficiency and 43.7 under water deficit.

**Limitations.** QC rules check plausibility against an instrument profile
and user-declared ranges; they cannot detect a plausible-but-wrong value
(swapped labels, drift within scale). The trajectory means are descriptive:
inference must respect the declared unit and the repeated-measures
correlation, which this example deliberately does not model.

## Example 2 — OJIP transients and JIP-test parameters

```r
library(agriPlantStress)
o <- aps_demo_data("ojip")                  # 60 transients, 6 treatments x 10
names(o)[names(o) == "fluorescence_a.u."] <- "fluorescence"
oj <- aps_ojip(o, treatment = "treatment")
aps_ojip_qc(oj)$summary                     # step coverage, ordering, Fm > Fo
norm <- aps_ojip_normalize(oj, basis = "OP")  # V_OP = (F - Fo) / (Fm - Fo)
jip <- aps_jip(aps_demo_data("ojip_summary"))
summ <- aps_jip_summary(jip, parameters = c("Fv_Fm", "Vj", "PI_abs", "DIo_RC"))
summ[summ$parameter %in% c("Fv_Fm", "PI_abs"), ]

med <- aggregate(V_OP ~ treatment + time_us, data = norm, median)
p <- ggplot2::ggplot(med, ggplot2::aes(time_us, V_OP, colour = treatment)) +
  ggplot2::geom_line(linewidth = 0.9) +
  ggplot2::scale_x_log10() + scale_colour_aps() + theme_aps_pub() +
  ggplot2::labs(x = "Time (microseconds, log scale)", y = expression(V[OP]),
                colour = "Treatment",
                title = "Median OJIP transients, OP-normalised")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example2_ojip_jip.png", p, width = 8.5, height = 4.8, dpi = 600)
```

| Treatment | Fv/Fm, mean (SD) | Vj | PI_abs, mean (SD) | DIo/RC |
|---|---:|---:|---:|---:|
| control | 0.820 (0.007) | 0.446 | 1.822 (0.110) | 0.560 |
| K_def | 0.820 (0.005) | 0.460 | 1.719 (0.066) | 0.561 |
| N_def | 0.815 (0.005) | 0.457 | 1.676 (0.049) | 0.578 |
| water_deficit | 0.812 (0.007) | 0.470 | 1.560 (0.074) | 0.589 |
| salinity | 0.813 (0.006) | 0.469 | 1.563 (0.097) | 0.590 |
| salinity_x_K_def | 0.809 (0.009) | 0.484 | 1.430 (0.105) | 0.606 |

n = 10 transients per treatment; all 10 OJIP QC rules flag 0 rows.

![Example 2: OP-normalised median OJIP transients](figs/example2_ojip_jip.png)

**Reading.** Fv/Fm barely moves (0.809–0.820), but the composite performance
index PI_abs separates the treatments clearly: 1.822 in the control down to
1.430 under combined salinity × K deficiency (−22%), with higher Vj (0.484
vs. 0.446) and higher dissipation per reaction centre DIo/RC (0.606 vs.
0.560) — the classic signature of acceptor-side limitation that a single
Fv/Fm reading would miss. The OP-normalised medians show the same ordering
in the J–I region of the transient.

**Limitations.** JIP parameters are algebraic recombinations of a few
fluorescence steps (Fo, F300, Fj, Fi, Fm); they are correlated by
construction and should not be tested as if independent. Step extraction
(nearest vs. log-linear interpolation) and the dark-adaptation protocol
affect the values, which is why both are declared arguments, not hidden
defaults.

## Example 3 — DRIS diagnosis with cluster-bootstrap uncertainty

```r
library(agriPlantStress)
d <- aps_demo_data("dris_survey")           # 480 synthetic survey samples, 4 sites
names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
               names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
nutrients <- c("N", "P", "K", "Ca", "Mg", "S")
norms <- aps_dris_norms(d, nutrients, yield = "yield_t_ha")  # top-quartile reference
z <- aps_dris(d[1:2, ], norms, id = "sample_id", method = "jones")
aps_dris_nbi(z)
# Cluster bootstrap over sites: the resampling unit is declared, not the row.
# Only 4 sites exist, so the package warns that intervals are coarse.
boot <- aps_dris_bootstrap(norms, d[1:2, ], id = "sample_id", B = 500,
                           seed = 42, cluster = "site")
boot@intervals[boot@intervals$sample_id == "F0001", ]

iv <- boot@intervals
p <- ggplot2::ggplot(iv, ggplot2::aes(estimate, nutrient, colour = sample_id)) +
  ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey40") +
  ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                         orientation = "y", width = 0.18,
                         position = ggplot2::position_dodge(width = 0.45)) +
  ggplot2::geom_point(size = 2.4, position = ggplot2::position_dodge(width = 0.45)) +
  scale_colour_aps() + theme_aps_pub() +
  ggplot2::labs(x = "DRIS index (95% cluster-bootstrap interval)", y = NULL,
                colour = "Sample", title = "DRIS diagnosis with site-cluster uncertainty")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example3_dris_bootstrap.png", p, width = 8.5, height = 4.8, dpi = 600)
```

Sample F0001 (Jones indices; 95% percentile intervals, B = 500, resampling
the 4 sites as clusters):

| Nutrient | Index | 95% interval |
|---|---:|---:|
| K | −1.058 | [−1.185, −0.939] |
| P | −0.382 | [−0.622, −0.209] |
| Ca | −0.316 | [−0.439, −0.214] |
| N | −0.258 | [−0.339, −0.173] |
| S | 0.962 | [0.871, 1.056] |
| Mg | 1.053 | [0.967, 1.184] |

NBI = 4.03 (F0001) and 3.27 (F0002); no bootstrap replicate failed.

![Example 3: DRIS indices with site-cluster bootstrap intervals](figs/example3_dris_bootstrap.png)

**Reading.** For F0001, K is the relatively most limiting nutrient and its
interval stays well below zero, while Mg and S are in relative excess; the
ordering of the middle nutrients (P, Ca, N) is not resolved — their
intervals overlap. F0002 shows the mirror pattern (P −0.79, Mg −0.84
limiting; K +0.87 in excess). Reporting the interval, not just the rank, is
what prevents over-reading small index differences.

**Limitations.** The package warns, correctly, that only 4 site clusters
exist here: cluster-bootstrap intervals with so few clusters are coarse and
can undercover, so treat widths as a lower bound on uncertainty. The
bootstrap reflects reference-sample (norm) uncertainty only — not sampling,
laboratory or within-field variation — and DRIS indices are relative to the
declared top-quartile reference population, not absolute sufficiency.

## Example 4 — Bayesian CND with a declared prior

```r
library(agriPlantStress)
cm <- aps_demo_data("cnd_macro")            # 480 synthetic compositions (% dry matter)
nutrients <- c("N", "P", "K", "Ca", "Mg", "S")
comp_all <- aps_cnd_composition(cm, nutrients = nutrients, units = "%")
norms <- aps_cnd_norms(comp_all, yield = "yield_t_ha")   # 120 reference samples
# Diagnose two samples against those norms; the prior must be declared.
comp <- aps_cnd_composition(cm[c(5, 1), ], nutrients = nutrients, units = "%")
prior <- list(kappa0 = 1, nu0 = 10, psi_scale = 0.5, mu0 = "reference_mean")
fit <- aps_cnd_bayes(comp, norms, prior = prior, threshold = -1,
                     n_draws = 4000, seed = 42)
fit@summary[fit@summary$sample_id == 1 & !fit@summary$is_residual, ]
fit@rank_probability                        # P(nutrient is the most negative)
range(fit@diagnostics$rhat); fit@diagnostics$ess[1]

s <- fit@summary[!fit@summary$is_residual, ]
s$sample <- ifelse(s$sample_id == 1, "F0005", "F0001")
p <- ggplot2::ggplot(s, ggplot2::aes(mean, part, colour = sample)) +
  ggplot2::geom_vline(xintercept = c(-1, 0), linetype = c("dotted", "dashed"),
                      colour = "grey40") +
  ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                         orientation = "y", width = 0.18,
                         position = ggplot2::position_dodge(width = 0.45)) +
  ggplot2::geom_point(size = 2.4, position = ggplot2::position_dodge(width = 0.45)) +
  scale_colour_aps() + theme_aps_pub() +
  ggplot2::labs(x = "CND index (posterior mean, 95% HDI; dotted line = -1 threshold)",
                y = NULL, colour = "Sample",
                title = "Bayesian CND in ILR coordinates, declared prior")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example4_cnd_bayes.png", p, width = 8.5, height = 4.8, dpi = 600)
```

Posterior summary (4,000 draws; HDI = 95% highest-density interval;
P(< −1) uses the declared threshold):

| Sample | Part | Posterior mean | 95% HDI | P(index < −1) | P(most negative) |
|---|---|---:|---:|---:|---:|
| F0005 | N | −3.93 | [−4.47, −3.43] | 1.000 | 1.000 |
| F0005 | S | −2.27 | [−2.62, −1.94] | 1.000 | 0.000 |
| F0005 | K | −0.61 | [−0.80, −0.42] | 0.000 | 0.000 |
| F0005 | P | 2.17 | [1.85, 2.50] | 0.000 | 0.000 |
| F0001 | K | −1.09 | [−1.32, −0.88] | 0.794 | 1.000 |
| F0001 | P | −0.32 | [−0.51, −0.14] | 0.000 | 0.000 |
| F0001 | N | −0.07 | [−0.24, 0.12] | 0.000 | 0.000 |
| F0001 | S | 1.09 | [0.87, 1.31] | 0.000 | 0.000 |

Diagnostics: split-Rhat 0.9998–1.0009 across the 6 ILR coordinates,
ESS = 4,000, MCSE ≤ 0.0043. The residual part R is excluded from the table
and figure.

![Example 4: Bayesian CND posterior intervals](figs/example4_cnd_bayes.png)

**Reading.** The compositional (ILR) analysis agrees with DRIS on F0001 — K
is the most negative part with probability 1.000 — but adds the calibrated
statement that P(K index < −1) = 0.794, not certainty. F0005 is a different
diagnosis altogether: N (−3.93) and S (−2.27) are both below the declared
−1 threshold with probability 1.000, while P is in strong relative excess
(+2.17). Rank probabilities sum to 1 within each sample, so "most limiting"
is a probability statement, not a label.

**Limitations.** Posterior probabilities are relative to the declared prior
(`kappa0 = 1`, `nu0 = 10`, `psi_scale = 0.5`, `mu0 = "reference_mean"`,
an empirical centring that is declared, not hidden) and to the reference
norms; `aps_cnd_bayes_sensitivity()` refits under scaled priors and should
accompany any decision. The residual R is a closure component, not a
measured nutrient, and a most-negative part is not causal proof of
deficiency — that requires a response trial.

## Example 5 — Grouped (Mondrian) conformal prediction

```r
library(agriPlantStress)
# Declared simulation with known truth: same regression, residual SD 0.5 vs 2.
set.seed(42)
mk <- function(n, regime, sd) {
  x <- rnorm(n); data.frame(y = 1 + 2 * x + rnorm(n, sd = sd), x = x, regime = regime)
}
train <- rbind(mk(100, "low", 0.5), mk(100, "high", 2))
cal   <- rbind(mk(100, "low", 0.5), mk(100, "high", 2))
test  <- rbind(mk(100, "low", 0.5), mk(100, "high", 2))
model <- aps_train(train, "y", "x", task = "regression", engine = "lm")
marginal <- aps_conformal(model, cal, alpha = 0.10)
mondrian <- aps_conformal(model, cal, alpha = 0.10, group = "regime")  # pre-declared groups
mondrian@group_quantiles
audit_m <- aps_conformal_audit(model, marginal, test, group = "regime")
audit_g <- aps_conformal_audit(model, mondrian, test, group = "regime")
sim <- aps_conformal_coverage(n_cal = 200, n_test = 200, reps = 200,
                              alpha = 0.10, sd_group = c(1, 3), seed = 42)

audit <- rbind(cbind(method = "marginal", audit_m), cbind(method = "Mondrian", audit_g))
p <- ggplot2::ggplot(audit, ggplot2::aes(coverage, group, colour = method)) +
  ggplot2::geom_vline(xintercept = 0.90, linetype = "dashed", colour = "grey40") +
  ggplot2::geom_errorbar(ggplot2::aes(xmin = wilson_lower, xmax = wilson_upper),
                         orientation = "y", width = 0.15,
                         position = ggplot2::position_dodge(width = 0.4)) +
  ggplot2::geom_point(size = 2.6, position = ggplot2::position_dodge(width = 0.4)) +
  ggplot2::scale_x_continuous(limits = c(0.65, 1.02)) +
  scale_colour_aps() + theme_aps_pub() +
  ggplot2::labs(x = "Empirical coverage on the test set (Wilson 95% CI; nominal = 0.90)",
                y = "Residual-variance regime", colour = "Calibration",
                title = "Marginal conformal hides group undercoverage")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example5_conformal_grouped.png", p, width = 8.5, height = 4.8, dpi = 600)
```

| Calibration | Regime | Test coverage (n = 100) | Wilson 95% CI | Calibration quantile |
|---|---|---:|---:|---:|
| marginal | high variance | 0.79 | [0.700, 0.858] | 2.34 (pooled) |
| marginal | low variance | 1.00 | [0.963, 1.000] | 2.34 (pooled) |
| Mondrian | high variance | 0.86 | [0.779, 0.915] | 3.107 |
| Mondrian | low variance | 0.91 | [0.838, 0.952] | 0.911 |

Nominal coverage 0.90. Known-truth simulation (200 repetitions, SD 1 vs. 3):
marginal covers 0.9999 / 0.8030 in the two groups; Mondrian covers
0.9039 / 0.9032.

![Example 5: coverage by regime, marginal vs. Mondrian calibration](figs/example5_conformal_grouped.png)

**Reading.** One pooled quantile (2.34) is simultaneously too wide for the
low-variance regime (coverage 1.00) and too narrow for the high-variance
regime (0.79, Wilson CI entirely below the 0.90 nominal) — the marginal
guarantee is satisfied on average while failing the group that matters.
Calibrating inside the pre-declared groups (quantiles 3.107 vs. 0.911)
brings both regimes close to nominal in this realisation (0.86 and 0.91),
and the known-truth simulation shows the same pattern without sampling
luck: 0.8030 marginal vs. 0.9032 Mondrian in the high-variance group.

**Limitations.** Mondrian calibration needs enough calibration points per
group (here 100; `min_group` guards this) and the groups must be declared
before seeing test outcomes — groups chosen from residuals invalidate the
guarantee. An unseen group errors by default; the marginal fallback exists
only as an explicitly declared option. Coverage is a property of the
procedure under exchangeability within group, not a promise for a shifted
field season.

## Example 6 — CWT wavelet features with SPA selection inside folds

```r
library(agriPlantStress)
sp <- aps_demo_data("spectra")              # 90 spectra, 400-1000 nm every 5 nm
ids <- unique(sp$sample_id); wl <- sort(unique(sp$wavelength_nm))
mat <- t(vapply(ids, function(id) {
  z <- sp[sp$sample_id == id, ]; z$reflectance[order(z$wavelength_nm)]
}, numeric(length(wl))))
colnames(mat) <- wl; rownames(mat) <- ids
treatment <- sp$treatment[match(ids, sp$sample_id)]
cw <- aps_cwt(mat, wavelengths = wl)        # Morlet CWT, scales 1/2/4/8/16 bands
y <- as.numeric(treatment != "control")     # declared binary stress target
folds <- integer(length(ids))               # stratified by treatment, deterministic
for (tr in unique(treatment)) {
  ii <- which(treatment == tr); folds[ii] <- rep(1:5, length.out = length(ii))
}
# SPA selection and standardisation are refit inside every fold (anti-leakage).
cv <- aps_cwt_spa_cv(cw, y, folds = folds, n_select = 6, lambda = 1)
cv@cv_results
sort(table(cv@selection$feature), decreasing = TRUE)

power <- apply(cw@power, c(2, 3), mean)
heat <- data.frame(scale = rep(cw@scales, times = length(wl)),
                   wavelength = rep(wl, each = length(cw@scales)),
                   log_power = log10(as.vector(power) + 1e-12))
p <- ggplot2::ggplot(heat, ggplot2::aes(wavelength, factor(scale, levels = c(1, 2, 4, 8, 16)),
               fill = log_power)) +
  ggplot2::geom_tile(height = 0.92) +
  ggplot2::scale_fill_viridis_c(name = "Mean log10 power") +
  theme_aps_pub() +
  ggplot2::labs(x = "Wavelength (nm)", y = "CWT scale (bands)",
                title = "Morlet CWT power of the demo spectra (mean of 90)")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example6_cwt_spa.png", p, width = 8.5, height = 4.8, dpi = 600)
```

Out-of-fold performance (5 treatment-stratified folds, 6 SPA-selected
wavelet features per fold, ridge λ = 1, binary stress target, n = 90):

| Metric | Value |
|---|---:|
| RMSE (OOF) | 0.236 |
| MAE (OOF) | 0.213 |
| R² (OOF) | 0.600 |

Most frequently selected features across folds: `s1_wl1000` (5/5 folds),
`s1_wl865` and `s1_wl975` (4/5), `s1_wl785`, `s1_wl920`, `s1_wl940` (3/5) —
all at CWT scale 1, in the red-edge/NIR region.

![Example 6: mean Morlet CWT power by scale and wavelength](figs/example6_cwt_spa.png)

**Reading.** With selection and standardisation refit inside every fold —
the anti-leakage discipline that makes the number honest — six wavelet
features explain 60% of the out-of-fold variance of the binary stress
target (RMSE 0.236 on a 0/1 scale). Selection is stable: the same
scale-1 NIR features recur in most folds, consistent with the power map,
where scale 1 dominates and power rises towards 1000 nm.

**Limitations.** The target collapses five distinct stresses into one
binary label, so R² = 0.600 is a screening statement, not a diagnosis of
which stress is present. Morlet power at scales 2–8 is near zero for these
smooth demo spectra (energy fraction 0.998 at scale 1 for the first
spectrum), so "wavelet features" here are effectively fine-scale NIR
contrasts; edge bands are padding-influenced (cone of influence) and
`s1_wl1000` sits exactly on that edge — interpret it with care. Folds are
stratified by treatment but not grouped by plant or site; grouped folds are
the user's declared design.

## Example 7 — Multi-sensor fusion and early warning

```r
library(agriPlantStress)
blocks <- list(physiology = aps_demo_data("fusion_physiology"),
               chemistry  = aps_demo_data("fusion_chemistry"),
               spectral   = aps_demo_data("fusion_spectral"))
fusion <- aps_sensor_fusion(blocks, by = "sample_id", method = "block_scaled")
dim(fusion@data)                            # 120 samples x 20 block-scaled features
ctx <- aps_demo_data("fusion_context")
dat <- merge(fusion@data, ctx[, c("sample_id", "treatment")], by = "sample_id")
pca <- prcomp(dat[, setdiff(names(dat), c("sample_id", "treatment"))])
summary(pca)$importance[, 1:3]

ew <- aps_demo_data("early_warning")
warn <- aps_early_warning(ew, feature = "SPAD", time = "day", group = "treatment",
                          control = "control", threshold = 1.5,
                          direction = "decrease", consecutive = 2)
aps_detection_time(warn)

scores <- data.frame(PC1 = pca$x[, 1], PC2 = pca$x[, 2], treatment = dat$treatment)
p <- ggplot2::ggplot(scores, ggplot2::aes(PC1, PC2, colour = treatment)) +
  ggplot2::geom_point(size = 2.2, alpha = 0.85) +
  scale_colour_aps() + theme_aps_pub() +
  ggplot2::labs(x = sprintf("PC1 (%.1f%% of variance)", 100 * summary(pca)$importance[2, 1]),
                y = sprintf("PC2 (%.1f%% of variance)", 100 * summary(pca)$importance[2, 2]),
                colour = "Treatment",
                title = "Block-scaled multi-sensor fusion (PCA of fused features)")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example7_fusion_early_warning.png", p, width = 8.5, height = 4.8, dpi = 600)
```

Fusion: 120 samples × 20 block-scaled features (7 physiology + 9 chemistry
+ 4 spectral). PCA of the fused matrix: PC1 = 48.6%, PC2 = 15.9%,
PC3 = 8.1% of variance (64.6% in two components).

Early warning on SPAD (threshold z = −1.5 vs. control, 2 consecutive days):

| Treatment | First detection (day) |
|---|---:|
| N_def | 12 |
| salinity | 12 |
| salinity_x_K_def | 12 |
| K_def | 16 |
| water_deficit | 20 |

![Example 7: PCA of block-scaled fused sensor features](figs/example7_fusion_early_warning.png)

**Reading.** Block scaling stops the 9-variable chemistry block from
drowning the 4-variable spectral block, and the fused space separates the
treatments without any labels being used in the fusion: control isolated at
low PC1, water deficit alone at low PC2, salinity and salinity × K at high
PC1, N and K deficiency adjacent in between. The early-warning rule turns
the SPAD trajectories of Example 1 into decision times: N deficiency,
salinity and their combination with K deficiency cross z = −1.5 for two
consecutive readings by day 12, K deficiency by day 16, and water deficit
only at day 20 (z = −2.31; by then N deficiency is at z = −8.33).

**Limitations.** PCA separation on synthetic data with planted structure
is a workflow check, not evidence of field separability; block weights are
a declared modelling choice that moves the geometry. The detection rule's
threshold, direction and persistence (`consecutive = 2`) trade false alarms
against delay and must be tuned on the cost of each error, not copied from
this demo; the control mean/SD reference also assumes the control itself is
stable over time.

## Example 8 — Publication tables with `aps_table()`

```r
library(agriPlantStress)
d <- aps_demo_data("dris_survey")
names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
               names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"), yield = "yield_t_ha")
z <- aps_dris(d[1:3, ], norms, id = "sample_id", method = "jones")
tidy(z); glance(z)
aps_table_diagnosis(z, format = "tibble")   # machine-readable table
cat(aps_table(z, format = "markdown"))      # publication table + reading notes
aps_table(z)                                # default: styled tinytable object
aps_format_p(c(0.04, 0.0001, NA))

p <- autoplot(z) + theme_aps_pub() +
  ggplot2::labs(title = "DRIS indices for three survey samples")
dir.create("figs", showWarnings = FALSE)
ggplot2::ggsave("figs/example8_aps_table.png", p, width = 8.5, height = 4.8, dpi = 600)
```

DRIS indices as returned by `aps_table_diagnosis(z, format = "tibble")`
(the same content is rendered as a styled `tinytable` by default and as
markdown text with `format = "markdown"`):

| Sample | N | P | K | Ca | Mg | S |
|---|---:|---:|---:|---:|---:|---:|
| F0001 | −0.258 | −0.382 | −1.058 | −0.316 | 1.053 | 0.962 |
| F0002 | 0.441 | −0.792 | 0.868 | 0.267 | −0.843 | 0.058 |
| F0003 | −0.168 | −0.031 | 1.332 | 0.423 | 0.319 | −1.875 |

`glance(z)`: AgriDRIS, 18 rows × 4 columns, 0 NA, method `jones`.
`aps_format_p(c(0.04, 0.0001, NA))` returns `"0.040"`, `"<0.001"`, `NA`.

![Example 8: DRIS index figure accompanying the table](figs/example8_aps_table.png)

**Reading.** One call produces the table in the format the destination
needs — tibble for downstream code, markdown for a manuscript draft, styled
tinytable (or HTML/LaTeX/Typst) for publication — and the markdown/tinytable
renderings carry their reading notes with them: uncertainty is not reported
in this point-value table, and the most negative nutrient is the relatively
most limiting one, not proof of a causal deficiency. The accompanying
`autoplot()` figure repeats the same caveat in its caption, so table and
figure cannot drift apart interpretively. The most limiting nutrient reads
K for F0001 (−1.058), Mg for F0002 (−0.843) and S for F0003 (−1.875).

**Limitations.** A point-value table is the wrong artefact when intervals
exist: for bootstrap or Bayesian results use `aps_table_bootstrap()` /
the posterior summary (Examples 3–4) so uncertainty travels with the
numbers. Formatted output is presentation, not analysis — keep the tibble
as the archival record and regenerate formatted tables from it.

## Scientific boundary

A sensor feature, DRIS/CND imbalance, XAI importance or cross-validation
score is not by itself a causal fertiliser-response or deployment-validity
claim. Norms are specific to tissue, stage and reference population;
conformal guarantees assume exchangeability within the declared group;
wavelet and fusion features are representations, not mechanisms. The
package's job is to make each of those declarations explicit and auditable —
the agronomic claim still has to be earned with designed experiments and
external validation.

## Documentation

- Vignettes `v00`–`v17` cover the consolidated workflow and each layer
  (design/provenance, instruments/QC, chlorophyll, PAM, OJIP/JIP, gas
  exchange, water relations, thermal/RGB, nutrition/salinity, DRIS, CND,
  DRIS–CND comparison, spectroscopy/HSI, wavelets/fusion, ML validation,
  calibration/conformal/XAI).
- `aps_capabilities()` and `aps_doctor()` report which optional backends
  are available in the current installation.

# agriPlantStress 1.1.0

* Correctness hardening of the 1.0.0 core: instrument readers
  (clorofiLOG, LI-6800/LI-6400) no longer import wrong columns,
  OJIP/JIP steps are never invented outside coverage and Area/Sm are
  reported in ms, external/temporal splits and folds are honest,
  isotonic calibration is monotone, split-conformal quantiles are
  `Inf` with a warning when alpha < 1/(n+1), wavelet time/OJIP entry
  points work, fusion scaling is leakage-safe, and DRIS/CND reject
  duplicated IDs and divergent units.
* Presentation layer: `ggplot2 (>= 4.0.5)`, `tinytable` and `tibble`
  are hard Imports; S7 `tidy()`/`glance()` for all result classes,
  the `aps_table()` tinytable renderer with declared readings, and
  `theme_aps()`/`autoplot()`/`plot()` returning composable ggplot
  figures with labelled uncertainty.
* Cluster/strata bootstrap for DRIS and CND indices with percentile,
  basic and BCa intervals.
* Bayesian CND in ILR coordinates with a mandatory declared prior,
  HDI/equal-tailed intervals and rank probabilities; Mondrian
  (group-conditional) conformal calibration with coverage audit;
  CWT power and leakage-safe CWT-SPA variable selection with
  selection refit inside each fold.
* Documentation: examples on all help pages, 19 executable
  vignettes, self-contained README examples, 20 dense infographics
  (Scheme A · Canopy Signal, 219/219 exports) and a formatted
  cheatsheet.

# agriPlantStress 1.0.0.9008 (development, Phase 4 bayesian/conformal/CWT-SPA)

* Bayesian CND: `aps_cnd_bayes()` conjugate normal-inverse-Wishart
  posterior in ILR coordinates with mandatory declared prior (unknown
  keys error), HDI + equal-tailed intervals, posterior rank
  probabilities, split-Rhat/ESS/MCSE diagnostics, and deficiency
  probabilities only for a declared threshold. Exact-refit
  `aps_cnd_bayes_sensitivity()`, `aps_cnd_bayes_prior_predictive()`,
  named SBP balances via `aps_cnd_basis_sbp()`, audit-only
  `aps_composition_outliers()` (never excludes), and guarded
  Suggests-only `aps_cnd_bayes_brms()`.
* Grouped conformal: `aps_conformal(group=)` Mondrian calibration
  within pre-declared groups (group-conditional marginal guarantee),
  unseen-group handling in `aps_conformal_predict()` (error by
  default, declared marginal fallback), `aps_conformal_audit()`
  coverage by group with Wilson intervals, and known-truth
  `aps_conformal_coverage()` simulation.
* CWT-SPA: `aps_cwt()` continuous wavelet power (Morlet/Gaus1/Mexican,
  reflect padding, cone of influence declared), classic
  `aps_wavelet_select_spa()`, and leakage-safe `aps_cwt_spa_cv()` with
  selection/standardisation refit inside each fold. New S7 classes
  `AgriCNDBayes`/`AgriCWT`/`AgriSPASelection` with tidy/glance/
  autoplot/plot.

# agriPlantStress 1.0.0.9006 (development, Phase 3 graphics/bootstrap)

* Graphics layer: `theme_aps()`/`theme_aps_pub()`, Okabe-Ito
  `aps_palette()` and `scale_colour_aps()`/`scale_fill_aps()`, and
  S7 `autoplot()`/`plot()` methods for all 47 result classes returning
  composable ggplot objects (never printing from `autoplot()`).
  Specialised figures for OJIP transients (log time), DRIS/CND
  diverging indices, bootstrap intervals/rank probabilities, spectra
  and image-like results; declared generic fallback otherwise.
  Captions state uncertainty status (intervals only when stored),
  NA/downsampling counts and the declared reading; alt text travels
  in the labels and as `aps_alt_text`.
* Bootstrap resampling unit is explicit in `aps_dris_bootstrap()` and
  `aps_cnd_bootstrap()`: new `cluster=` (whole plots/blocks/plants
  resampled together, warning below 10 clusters) and `strata=`
  arguments, defaulting to the historical i.i.d. row bootstrap.
  New `interval_method=` (percentile default, basic, BCa via jackknife
  over the declared units with declared percentile fallback).
  Intervals gain `estimate`, `mcse_mean`, `n_boot` and
  `interval_method`; failed replicates are counted (`B_failed`) and
  the design is recorded in metadata.

# agriPlantStress 1.0.0.9004 (development, Phase 2 tables)

* `ggplot2 (>= 4.0.5)`, `tinytable` and `tibble` are now hard Imports
  (family standard), imported in fact.
* New S7 `tidy()`/`glance()` generics with methods for all 47 result
  classes: tidy is one row per estimable unit with a validated
  `component=` argument, glance is exactly one row, NA counts and the
  uncertainty status (labelled intervals or declared absence) travel as
  attributes. `as_tibble()` delegates to tidy (fallback to tibble) and `as.data.frame()`
  delegates to tidy.
* New single tinytable renderer `aps_table()` (tinytable/HTML/LaTeX/
  Typst/Markdown/tibble) with automatic uncertainty and interpretation
  notes, `aps_interpret_table()` with declared readings (relative
  DRIS/CND diagnosis, marginal conformal guarantee, predictive-not-
  causal), specialized `aps_table_diagnosis()`/`aps_table_jip()`/
  `aps_table_bootstrap()`/`aps_table_model()`, and `aps_format_p()`
  (exact p, no stars, never zero).

# agriPlantStress 1.0.0.9002 (development, Phase 1 blockers)

* Readers: column-name normalization no longer erases uppercase letters;
  clorofiLOG/LI-COR imports map TOTAL/E/VPD/PARi correctly, ambiguous or
  duplicated source columns abort, and `CO2_s` is no longer treated as Ca.
* OJIP/JIP: step extraction respects `step_definition`, returns NA outside
  a declared log-time tolerance instead of inventing Fo, reports the time
  actually used, and complementary Area/Sm are in ms (N on the literature
  scale); summary Area in microseconds requires `area_unit = "us"`.
  Mo is derived from the declared O/K times; physically impossible
  fluxes/PI are NA and Fv/Fm outside [0, 1] is flagged.
* Splits/folds: external labels are case-insensitive with unknown labels
  and empty sets erroring; temporal folds are contiguous blocks (optional
  embargo), timestamps never cross temporal split sets, and grouping
  identifiers are preserved for leakage checks.
* Calibration/conformal: isotonic mapping is monotone again; conformal
  quantile is infinite when alpha < 1/(n+1) instead of silently capping
  at the maximum score.
* Wavelet `aps_wave_time()`/`aps_wave_ojip()` work; fusion
  `require_complete` verifies identical keys and honest scaling metadata,
  with an `exclude` argument for outcome columns.
* DRIS/CND duplicated sample IDs abort instead of merging samples; DRIS
  unit mismatches abort; CND most-negative/positive exclude the residual;
  bootstrap `conf` is validated.
* Spectral indices require reflectance (not SNV/MSC/derivative spectra)
  and interpolate to target wavelengths; ENVI reflectance scale factor,
  micrometre wavelengths, bad bands and more data types are handled.
* PAM rename collisions abort, Fv/Fm outside [0, 1] warns, ETR recomputes
  PhiPSII from Fs/Fmp and validates PAR/absorptance/fraction; thermal CSV
  without header keeps its first row; RWC no longer recycles silently;
  pressure chamber and porometer convert declared units.
* RNG state is preserved by split/folds/train/explain; tuning validates
  folds and engine parameters; light-response reports Amax_gross and
  A_sat_net explicitly.

# agriPlantStress 1.0.0 — Consolidated Scientific Release

## Stable API
* Froze the complete public API and generated an API SHA-256 fingerprint.
* Removed no public export from the final 0.9.0 namespace.
* Consolidated the duplicated internal `aps_predict()` implementation.
* Preserved `AgriCalibration` for instruments and
  `AgriProbabilityCalibration` for predictive probabilities.

## Scientific consolidation
* Added a full cross-module integrative vignette.
* Added metamorphic scientific-invariant tests.
* Added migration, benchmark and reverse-dependency governance.

## FAIR/release metadata
* Corrected `CITATION.cff` to CFF 1.2.0.
* Updated CodeMeta context to 3.1.
* Reconciled release metadata.
* Added accessible text alternatives.

## Validation
* Added Windows validation guide/scripts.
* Updated CI for Windows/macOS/Linux and release/oldrel/devel R.
* Dynamic R CMD build/check remains mandatory in an R-enabled environment.

## Release engineering (2026-09-02)
* Renamed all vignettes to the `vNN-*.Rmd` pattern. CRAN requires vignette
  output names to start with a letter; the previous `NN-*.Rmd` names produced
  the check WARNING `Subdirectory 'inst/doc' contains invalid file names`.
* Added `URL` and `BugReports` to `DESCRIPTION` and published a pkgdown site
  at `https://wep69.github.io/agriPlantStress/`.
* Excluded `tools/`, `data-raw/`, `docs/` and pkgdown assets from the tarball
  via `.Rbuildignore`. No public export, S7 class or principal argument
  changed, so the 1.0.0 API fingerprint remains valid.

## Fixes
* `as.data.frame()` now works on `AgriPlantData` and `AgriMeasurement` S7
  objects. S7 objects carry the namespaced class string
  `"agriPlantStress::AgriMeasurement"`, so the S3 methods registered in
  `NAMESPACE` as `as.data.frame.AgriMeasurement` were never reached by
  `UseMethod()`. The fully qualified methods are now registered in `.onLoad()`.
* `aps_rgb_indices()`, `aps_rgb_segment()` and `aps_rgb_traits()` now preserve
  the `nrow x ncol` matrix shape of every index map and mask. Channel
  extraction used `a[, , k]`, which drops dimensions on degenerate images
  (for example a 1x1 array) and silently returned scalars instead of maps.
* `aps_compare_fluorojip()` now defaults to `tolerance = 1e-6`.
  `fluorojip::calc_fluorojip()` reports JIP-test parameters rounded to six
  decimal places, so the attainable absolute agreement floor is 5e-7; the
  previous default of 1e-8 could not be satisfied even by identical formulas.
  After rounding to six decimals, all eleven overlapping parameters match
  with difference exactly zero.

## Test-suite corrections
* `test-cnd-coda.R` and `test-spectroscopy-hsi.R` now compare unnamed vectors.
  waldo compares names and dimnames, but only the numeric invariant
  (orthonormal Helmert basis; SNV zero mean and unit variance) is under test.
* `test-instruments.R` now requests the canonical `licor_li6800` profile
  explicitly instead of the legacy `licor` name, which the 1.0.0 registry
  refined into `licor_li6800` and `licor_li6400`. The test also pins the
  documented default: `aps_instrument("irga")` returns `generic_irga`.
* `test-fluorojip-differential.R` now uses the rounding-aware tolerance and
  additionally asserts that every overlapping parameter lies within the
  5e-7 agreement floor.

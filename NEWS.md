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

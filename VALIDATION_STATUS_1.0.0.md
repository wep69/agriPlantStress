# Validation status — agriPlantStress 1.0.0

Release type: **Consolidated Scientific Release**

Static, structural, metadata and release-contract checks passed:
**436/436**.

Corrections/consolidations include CFF 1.2.0, CodeMeta 3.1, a single canonical
`aps_predict()` implementation, stable API inventory/fingerprint, migration,
scientific metamorphic tests, Windows validation, benchmark/reverse-dependency
protocols and accessible text alternatives.

The artifact environment contains no R/Rscript. Therefore `R CMD build`,
`R CMD check --as-cran`, live testthat, vignette rendering, optional-backend
differential execution and reverse-dependency execution are not claimed as
completed. They are mandatory before public release.

The supplied `.tar.gz` is a frozen source-layout snapshot, not a canonical
`R CMD build` tarball.

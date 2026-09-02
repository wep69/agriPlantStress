# 1.0.0 release checklist

## Completed in source freeze
- [x] version/author/license metadata reconciled
- [x] API frozen and fingerprinted
- [x] no 0.9.0 export removed
- [x] duplicate internal `aps_predict()` consolidated
- [x] migration and lifecycle policy
- [x] scientific invariants and metamorphic tests
- [x] benchmark and reverse-dependency protocols
- [x] central integrative vignette
- [x] accessibility text alternatives
- [x] Windows validation protocol
- [x] SHA-256 and archive integrity checks

## Mandatory in R-enabled Windows/CI
- [ ] R CMD build
- [ ] R CMD check --as-cran
- [ ] testthat suite
- [ ] vignette build
- [ ] optional-backend differential tests
- [ ] R-devel matrix
- [ ] reverse-dependency run when downstream packages exist

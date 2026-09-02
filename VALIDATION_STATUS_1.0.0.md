# Validation status — agriPlantStress 1.0.0

Release type: **Consolidated Scientific Release — Windows Validated 2026-09-02**

Static, structural, metadata and release-contract checks passed:
**436/436**.

Corrections/consolidations include CFF 1.2.0, CodeMeta 3.1, a single canonical
`aps_predict()` implementation, stable API inventory/fingerprint, migration,
scientific metamorphic tests, Windows validation, benchmark/reverse-dependency
protocols and accessible text alternatives.

## Windows validation 2026-09-02 (R 4.6.0, Windows 11)

- `R CMD build` → PASS (canonical tarball, vignettes OK after fixes)
- `R CMD check --as-cran --no-manual` → PASS 0 ERROR 0 WARNING 3 NOTEs
  - NOTE 1: CRAN incoming New submission (expected)
  - NOTE 2: Rd Dropping empty section \arguments (aps_capabilities, aps_instrument_profiles)
  - NOTE 3: Rd line widths >90 truncated in PDF manual (14 files, non-blocking)
- `testthat` → 84 files PASS, 0 FAIL, 0 SKIP (6 expected warnings), 189 exports OK
- `install` (clean lib) → PASS, `aps_capabilities()`/`aps_doctor()` OK
- Vignettes: 18/18 rebuilt OK (fixed ave() coercion in v01a, title alignment v00/v05/v07/v13, missing citations)
- API freeze: 189 exports, fingerprint `997b315dcef15b157dc2c7bcd41d97b97bd6833e4045673005f30f0d0b93e5ef` verified
- Canonical tarball: `02_build/agriPlantStress_1.0.0.tar.gz` (4.78 MB) SHA256 `A28B7E491071AF4AE2D928593AE371D93342FAA9A1B6600B42D0E63459F52BEA`
- Location (origem): `D:\Walter\R\Pacotes_criados\agriPlantStress\01_source\agriPlantStress` → `02_build/` + `08_release/`
- Git: `wep69/agriPlantStress` private, main `13b7574`, CI R-CMD-check 6 jobs + pkgdown
- Site: `06_site/docs` built locally (pkgdown), deploy via `gh-pages` branch → https://wep69.github.io/agriPlantStress/

> **Status:** PASS_WITH_DOCUMENTED_NOTE — ready for win-builder/mac-builder submission and GitHub Pages publication.


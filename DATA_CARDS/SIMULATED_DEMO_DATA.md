# Data Card: synthetic demonstration assets

## Release

agriPlantStress 0.1.0

## Status

Every asset in `inst/extdata/demo/` is synthetic. These files are software
fixtures and teaching materials, not biological evidence.

## Seed

The principal generator uses seed `20260902`. Thermal fields use a separately
derived deterministic seed to keep their random stream independent.

## Integrated table

720 repeated observations across six didactic conditions: control, N deficiency,
K deficiency, salinity, water deficit, and salinity + K deficiency. Variables
cover chlorophyll index, fluorescence-like quantities, gas-exchange-like
quantities, leaf/air temperature, leaf water potential, tissue nutrients,
salinity indicators, biomass, and known simulated severity.

## OJIP table

9,000 time-resolved values from smooth mathematical transients plus deterministic
noise. These traces are appropriate for parser, plotting, QC, and future wavelet
tests only.

## Spectral table

10,890 reflectance values spanning 400--1000 nm at 5-nm spacing. Curves are
mathematical teaching shapes, not spectra measured from real leaves.

## RGB

Algorithmic leaf illustrations for segmentation/color-workflow teaching. They are
not reference symptom photographs.

## Thermal

Numeric synthetic temperature matrices plus metadata. They are not captures from
a FLIR camera. Numeric matrices, rather than display colours, are the intended
thermal teaching object.

## Prohibited interpretation

Do not use these assets to estimate crop thresholds, diagnostic sensitivity or
specificity, cultivar tolerance, physiological reference ranges, fertilizer
recommendations, or instrument accuracy.


## Version 0.2.0 chlorophyll-meter fixture

`chlorophyll/aps_demo_clorofilog_cfl2060.csv` contains 720 synthetic
rows with ICF total, ICF-a, ICF-b and demonstration GPS coordinates.
`aps_demo_clorofilog_cfl1030.csv` is a smaller legacy-model fixture.

The values are mathematical teaching values. They do **not** reproduce Falker's
proprietary ICF calculation from transmittance and must not be used to infer a
conversion between SPAD and ICF.

## Version 0.2.0 PAM fixture

`pam/aps_demo_pam_raw.csv` contains 720 rows of internally consistent
synthetic Fo, Fm, Fs, Fm', Fo', PAR, absorptance and PSII allocation values.
Columns ending in `_truth` are deterministic formula checks for software tests,
not physiological reference values.


## Version 0.3.0 OJIP/JIP fixtures

- `ojip/aps_demo_ojip_long.csv`: complete synthetic long-form OJIP traces
  (9,000 fluorescence-time observations).
- `ojip/aps_demo_ojip_summary.csv`: 60 trace summaries with O/K/J/I/P and area.
- `ojip/aps_demo_ojip_golden.csv`: deterministic JIP-test golden values
  recomputed independently during release engineering.
- `ojip/aps_fluorojip_manual_fixture.csv`: two-row summary fixture matching the
  public example values in the fluorojip documentation for optional differential
  testing.

The golden values are mathematical software-test targets. They are not
physiological reference ranges or crop-stress thresholds.


## Version 0.4.0 fixtures
- IRGA spot: 720 rows.
- A-Ci: 288 rows / 24 curves; not FvCB truth.
- Light response: 264 rows / 24 curves.
- Porometer: 720 rows.
- Pressure/RWC: 720 rows.
- LI-6400-like fixture: 120 rows; not a native proprietary file.

Synthetic data cannot establish physiological thresholds, instrument accuracy
or treatment effects.


## Version 0.5.0 paired thermal/RGB fixtures

`thermal_rgb/` contains 4 paired synthetic scenes with:
- 256 x 256 radiometric temperature matrices;
- matching RGB PNGs;
- exact plant masks;
- FLIR-style object/environment metadata;
- masked Tleaf generator truths;
- teaching Twet/Tdry values and CWSI truths;
- RGB index/trait golden values.

These scenes are algorithmic teaching assets. The visible/thermal patterns are
not measured signatures of salinity, drought or nutrient deficiency and must
not be used to train or validate a biological classifier.


## Version 0.6.0 nutrition/salinity/DRIS fixtures

- `nutrition/aps_demo_nutrition_survey.csv`: 480 independent synthetic
  survey units with macro/micronutrients, EC, Na/Cl and yield.
- `nutrition/aps_demo_dris_survey.csv`: macro-only DRIS view.
- `nutrition/aps_demo_sufficiency_ranges.csv`: synthetic ranges used only for
  teaching API mechanics.
- `nutrition/aps_demo_dris_norms_golden.csv`: canonical top-quartile Jones norm
  regression fixture.
- `nutrition/aps_demo_dris_functions_golden.csv`: independent Jones-function
  truth values.
- `nutrition/aps_demo_dris_indices_golden.csv`: independent Jones-index truth
  values for 12 samples.
- `nutrition/aps_demo_salinity_longitudinal.csv`: 720 repeated
  synthetic observations for sensor-integration teaching.

No file in this section constitutes a fertilizer recommendation, validated crop
sufficiency range, salinity tolerance threshold or transferable DRIS norm.


## Version 0.7.0 CND/CoDA fixtures

- `aps_demo_cnd_macro_composition.csv`: 480 macro-nutrient + residual
  synthetic compositions.
- `aps_demo_cnd_macro_micro_composition.csv`: 480 macro + Zn/B/Fe/Mn +
  residual compositions.
- `aps_demo_cnd_norms_golden.csv`: independent top-quartile clr norms.
- `aps_demo_cnd_helmert_basis_golden.csv`: exact orthonormal Helmert basis.
- `aps_demo_cnd_ilr_center_golden.csv` and `aps_demo_cnd_ilr_cov_golden.csv`:
  reference ilr geometry.
- `aps_demo_cnd_indices_golden.csv` and `aps_demo_cnd_summary_golden.csv`:
  first-12 CND index, CND-r2 and Mahalanobis D2 regression truths.
- `aps_demo_cnd_zeros.csv`: artificial zero/censoring cases.

These data do not define crop CND norms, fertilizer-response thresholds or
probability cutoffs for field diagnosis.


## Version 0.8.0 spectroscopy / HSI / fusion fixtures

- Existing spectral long table: 10890 rows, 90 spectra, 121 wavelengths.
- Frozen index truth: 90 spectra.
- Frozen SNV truth: 90 spectra.
- Frozen Haar truth: 8 spectra with four detail levels.
- HSI: four 24 x 30 x 61 ENVI BIL float32 scenes (400-1000 nm) with exact masks and golden ROI/index summaries.
- Fusion snapshot: 120 plant-level final-day rows shared across physiology, chemistry and spectral blocks.
- Early-warning table: 720 repeated synthetic observations.

The synthetic HSI spectra are mathematical stress-like curves. They are not measured fingerprints and cannot validate a classifier.

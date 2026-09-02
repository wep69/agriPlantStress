# agriPlantStress
## Formal Scientific and Implementation Specification
### Integrated Physiological, Nutritional and Sensor-Based Diagnosis of Crop Stress

**Specification date:** 2026-09-02  
**Target language:** R  
**Package language/documentation:** English by default  
**Target release:** 1.0.0 Consolidated Scientific Release  
**Status:** formal pre-implementation specification

---

## 1. Scientific mission

`agriPlantStress` will be an R-first scientific package for integrated diagnosis of crop stress from physiological, nutritional, environmental, imaging and spectroscopic evidence. Its central design principle is that sensor predictions must remain anchored to experimentally interpretable plant measurements. The package therefore treats chlorophyll fluorescence, chlorophyll-meter readings, gas exchange, water status, tissue nutrition and salinity as first-class measurements and uses imaging, wavelets and AI as complementary layers.

The package is explicitly designed for agronomy, crop physiology, plant nutrition, stress physiology, precision agriculture, environmental physiology and teaching.

### 1.1 Core questions

1. Is the plant stressed?
2. Which evidence supports that diagnosis?
3. Is the signal compatible with nutritional imbalance, salinity, water deficit, temperature stress or a combined condition?
4. What is the severity and uncertainty?
5. Which physiological subsystem is affected first?
6. Do fluorescence, SPAD/CCI, IRGA, thermal and spectral signals precede visible symptoms?
7. Are tissue nutrient concentrations and DRIS/CND diagnoses consistent with the sensor evidence?
8. Does a trained model generalize to new plants, plots, sites, years, cultivars and instruments?

### 1.2 Non-goals

The package will not claim that a predicted image class replaces laboratory plant analysis. It will not infer causal mechanisms from observational associations. It will not derive radiometric temperature from a display palette. It will not use random pixel-level cross-validation as the default for plant/plot inference.

---

## 2. Relationship to the existing package ecosystem

`agriPlantStress` is the biological/physiological orchestrator.

- `agriWaveVision`: advanced wavelet-native image/deep-learning methods.
- `agriWaveSpectra`: optional future specialist for spectral chemometrics.
- `circularwavelet`: circular/time-frequency and phenology-oriented wavelet methods.
- `agriFieldSpatial`: field spatial models and adjusted spatial inference.
- `agriSoilHealth`: soil condition and soil-health interpretation.
- `agriClimateRisk`: environmental pressure and agroclimatic risk.
- `agriGrowthFlow`: longitudinal growth and biomass responses.

The package should exchange standardized S7 objects with these packages but avoid copying their specialist algorithms.

---

## 3. Instrument and data-source coverage

| instrument_type   | profile                  | scope                                               | variables                                            | input_format    | lifecycle                           |
|:------------------|:-------------------------|:----------------------------------------------------|:-----------------------------------------------------|:----------------|:------------------------------------|
| chlorophyll_meter | generic_spad             | SPAD-502Plus compatible profile                     | SPAD/relative chlorophyll index                      | csv/manual      | stable                              |
| pam_fluorometer   | generic_pam              | MINI-PAM-II / PAM-family profile                    | Fo,Fm,Fv/Fm,Fs,Fm',Y(II),NPQ,qP,qL,ETR               | csv/text        | stable                              |
| ojip_fluorometer  | generic_ojip             | Handy PEA+/Pocket PEA/FluorPen export profile       | fast OJIP trace and JIP-test inputs                  | csv/xlsx export | stable                              |
| irga              | licor                    | LI-6800 / LI-6400-style tabular profile             | A,gs,E,Ci,Ca,VPD,Tleaf,PPFD                          | csv/txt         | stable                              |
| porometer         | generic_porometer        | leaf porometer profile                              | gs,E,VPD,Tleaf                                       | csv/manual      | stable                              |
| pressure_chamber  | generic_pressure_chamber | Scholander-type chamber                             | leaf/stem water potential                            | csv/manual      | stable                              |
| thermal_camera    | flir_radiometric         | FLIR radiometric export profile                     | temperature matrix + emissivity/environment metadata | CSV/TIFF/RJPEG* | stable CSV/TIFF; experimental RJPEG |
| rgb_camera        | generic_rgb              | DSLR/mirrorless/smartphone                          | RGB image + EXIF                                     | jpg/png/tiff    | stable                              |
| multispectral     | generic_multispectral    | multiband proximal/UAV                              | reflectance bands                                    | tiff/cube       | planned                             |
| hyperspectral     | envi_hsi                 | ENVI BIL/BIP/BSQ-style cube                         | spectral-spatial reflectance                         | hdr+binary/tiff | planned                             |
| spectroradiometer | generic_spectrum         | leaf/canopy spectrum                                | reflectance vs wavelength                            | csv/txt         | stable                              |
| lab_nutrition     | generic_lab              | ICP/OES, elemental analyzer or validated lab export | N,P,K,Ca,Mg,S,Na,Cl etc.                             | csv/xlsx        | stable                              |
| ec_meter          | generic_ec               | substrate/solution EC meter                         | electrical conductivity                              | csv/manual      | stable                              |

### 3.1 Radiometric FLIR rule

The canonical teaching and validation workflow will use radiometric temperature matrices exported by FLIR software or radiometric TIFF/CSV. Direct RJPEG decoding is marked experimental until validated against vendor-exported temperature values across multiple cameras. Required metadata include emissivity, reflected apparent temperature, atmospheric temperature, relative humidity and distance when applicable.

### 3.2 IRGA rule

LI-COR-specific parsers are adapters; the scientific class is instrument-independent. Raw variables are preserved, and derived variables are flagged as derived. A-Ci and light-response fitting should delegate to established backends where appropriate rather than silently reimplementing mature physiological models.

### 3.3 Fluorescence rule

PAM and OJIP are distinct acquisition families. The API must not conflate saturation-pulse parameters with fast continuous-excitation OJIP kinetics. Original traces and acquisition protocol must remain available after all derivations.

---

## 4. Package architecture

### Layer A — Acquisition and provenance
instrument registry, calibration, protocol, units, import and QC.

### Layer B — Physiological measurements
chlorophyll meter, PAM fluorescence, OJIP/JIP, IRGA, porometry, pressure chamber and water status.

### Layer C — Plant nutrition and ionic environment
leaf analysis, sufficiency ranges, critical levels, DRIS, CND, CoDA, salinity, Na/K and related ionic balances.

### Layer D — Imaging and spectra
FLIR radiometry, RGB, multispectral, HSI and point spectra.

### Layer E — Statistical inference
mixed models, repeated measures, dose-response, multiblock analysis, uncertainty and temporal/spatial dependence.

### Layer F — Multiscale and AI
wavelets, machine learning, deep learning, sensor fusion, early warning, unknown-stress detection, conformal prediction and XAI.

### Layer G — Reporting and interoperability
data cards, model cards, audit trail, package handoffs and scientific reports.

---

## 5. Core S7 classes

| S7 class | Meaning | Required invariants |
|---|---|---|
| `AgriPlantData` | linked experimental data container | unique observation key; explicit experimental unit; provenance |
| `AgriPlantDesign` | experimental hierarchy | treatment/replicate structure; repeated-measure subject ID when applicable |
| `AgriInstrument` | instrument identity | instrument type; model/profile; calibration status |
| `AgriProtocol` | acquisition protocol | settings, adaptation conditions, operator/time metadata |
| `AgriMeasurement` | measured data | units; subject; timestamp; direct-vs-derived flag |
| `AgriChlorophyll` | SPAD/CCI-like data | index type and instrument profile retained |
| `AgriPAM` | pulse-amplitude-modulated fluorescence | Fo/Fm formula consistency; light/dark state explicit |
| `AgriOJIP` | full fast-fluorescence trace | time monotonicity; trace identity; raw fluorescence preserved |
| `AgriJIP` | JIP-test results | trace hash and calculation method preserved |
| `AgriGasExchange` | IRGA observations | A/gs/E/Ci units; chamber area and environmental context when available |
| `AgriWaterPotential` | pressure chamber data | tissue type, MPa convention, sampling timing metadata |
| `AgriThermal` | radiometric thermal object | temperature matrix plus radiometric metadata; display pixels never substituted for temperature |
| `AgriRGB` / `AgriHSI` / `AgriSpectrum` | optical measurements | original dimensions/wavelengths and calibration metadata |
| `AgriNutrition` | tissue nutrient composition | units/basis; sampled tissue/stage; analyte provenance |
| `AgriDRIS` | DRIS diagnosis | norm set/version and formula method retained |
| `AgriCND` | CND diagnosis | composition definition, residual component and log-ratio basis retained |
| `AgriStress` | integrated diagnosis | target definition, evidence blocks, uncertainty and validation domain |
| `AgriStressFingerprint` | physiological/nutritional signature | group-wise contributions; no causal language without causal design |
| `AgriStressModel` | predictive model | training split, experimental unit, data card, model card |
| `AgriWavelet` | multiscale representation | transform, mother wavelet/filter, scale/level definitions and reconstruction metadata |

---

## 6. API specification

## M01. Data, design and provenance

**Primary file:** `R/data-design.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_data()` | `aps_data(data, design = NULL, instruments = NULL, units = NULL, provenance = NULL)` | `AgriPlantData` | experimental unit IDs; no implicit pseudoreplication |
| `aps_design()` | `aps_design(type, treatments, blocks = NULL, subjects = NULL, time = NULL, hierarchy = NULL, ...)` | `AgriPlantDesign` | experimental unit IDs; no implicit pseudoreplication |
| `aps_validate()` | `aps_validate(x, strict = TRUE, repair = FALSE)` | `aps_validation` | experimental unit IDs; no implicit pseudoreplication |
| `aps_plan()` | `aps_plan(question, outcomes, predictors, design, instruments, analysis = NULL)` | `AgriPlantPlan` | experimental unit IDs; no implicit pseudoreplication |
| `aps_link()` | `aps_link(x, y, by, relationship = c('one-to-one','one-to-many','many-to-one'))` | `AgriPlantData` | experimental unit IDs; no implicit pseudoreplication |

## M02. Instrument registry, protocol and QC

**Primary file:** `R/instruments.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_instrument()` | `aps_instrument(type, manufacturer = NULL, model = NULL, serial = NULL, firmware = NULL, calibration_date = NULL, metadata = list())` | `AgriInstrument` | profile/schema; units; calibration/provenance |
| `aps_protocol()` | `aps_protocol(instrument, protocol_id, settings = list(), adaptation = NULL, operator = NULL)` | `AgriProtocol` | profile/schema; units; calibration/provenance |
| `aps_calibration()` | `aps_calibration(instrument, date, method, reference = NULL, coefficients = NULL, pass = NA)` | `AgriCalibration` | profile/schema; units; calibration/provenance |
| `aps_measurement()` | `aps_measurement(data, instrument, protocol, unit = NULL, timestamp = NULL, subject_id = NULL)` | `AgriMeasurement` | profile/schema; units; calibration/provenance |
| `aps_qc()` | `aps_qc(x, rules = NULL, action = c('flag','error','repair'), audit = TRUE)` | `aps_qc` | profile/schema; units; calibration/provenance |
| `aps_import()` | `aps_import(path, profile, instrument = NULL, mapping = NULL, ...)` | `AgriMeasurement` | profile/schema; units; calibration/provenance |
| `aps_capabilities()` | `aps_capabilities()` | `data.frame` | profile/schema; units; calibration/provenance |
| `aps_doctor()` | `aps_doctor(backends = TRUE, instruments = TRUE, optional = TRUE)` | `aps_doctor` | profile/schema; units; calibration/provenance |

## M03. Chlorophyll meter

**Primary file:** `R/chlorophyll.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_chlorophyll()` | `aps_chlorophyll(x, index = c('SPAD','CCI','custom'), reference = NULL)` | `AgriChlorophyll` | index type; replicate position; plausible range flagging |
| `aps_spad()` | `aps_spad(x, leaf = NULL, position = NULL, replicate = NULL, aggregate = c('none','plant','plot'))` | `AgriChlorophyll` | index type; replicate position; plausible range flagging |
| `aps_chl_calibrate()` | `aps_chl_calibrate(x, lab_chlorophyll, model = c('linear','nonlinear','mixed'), group = NULL)` | `AgriCalibrationModel` | index type; replicate position; plausible range flagging |
| `aps_chl_relative()` | `aps_chl_relative(x, reference, method = c('ratio','difference','percent'))` | `AgriChlorophyll` | index type; replicate position; plausible range flagging |
| `aps_chl_curve()` | `aps_chl_curve(x, time, model = c('mixed','gam','nonlinear'))` | `AgriLongitudinalModel` | index type; replicate position; plausible range flagging |

## M04. PAM chlorophyll fluorescence

**Primary file:** `R/pam.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_pam()` | `aps_pam(x, Fo, Fm, Fs = NULL, Fmp = NULL, Fop = NULL, PAR = NULL, absorptance = NULL, psii_fraction = NULL)` | `AgriPAM` | dark/light state; saturation pulse consistency; formula identities |
| `aps_fvfm()` | `aps_fvfm(x)` | `numeric` | dark/light state; saturation pulse consistency; formula identities |
| `aps_yii()` | `aps_yii(x)` | `numeric` | dark/light state; saturation pulse consistency; formula identities |
| `aps_npq()` | `aps_npq(x)` | `numeric` | dark/light state; saturation pulse consistency; formula identities |
| `aps_ql()` | `aps_ql(x)` | `numeric` | dark/light state; saturation pulse consistency; formula identities |
| `aps_etr()` | `aps_etr(x, absorptance = NULL, psii_fraction = NULL, assumption = c('explicit','instrument'))` | `numeric` | dark/light state; saturation pulse consistency; formula identities |
| `aps_rlc()` | `aps_rlc(x, PAR, model = c('descriptive','nonlinear','mixed'))` | `AgriLightCurve` | dark/light state; saturation pulse consistency; formula identities |
| `aps_pam_qc()` | `aps_pam_qc(x, dark_adapt_min = NULL, saturation_check = TRUE, range_rules = TRUE)` | `aps_qc` | dark/light state; saturation pulse consistency; formula identities |

## M05. OJIP and JIP-test

**Primary file:** `R/ojip.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_ojip()` | `aps_ojip(x, time, fluorescence, id, treatment = NULL, normalize = c('none','FoFm','OP'))` | `AgriOJIP` | time order; O/J/I/P windows; trace preservation |
| `aps_jip()` | `aps_jip(x, method = 'strasser', steps = NULL)` | `AgriJIP` | time order; O/J/I/P windows; trace preservation |
| `aps_pi_abs()` | `aps_pi_abs(x)` | `numeric` | time order; O/J/I/P windows; trace preservation |
| `aps_ojip_qc()` | `aps_ojip_qc(x, monotonic_checks = TRUE, saturation_check = TRUE, timing_check = TRUE)` | `aps_qc` | time order; O/J/I/P windows; trace preservation |
| `aps_ojip_normalize()` | `aps_ojip_normalize(x, basis = c('OP','OJ','OI','JP'))` | `AgriOJIP` | time order; O/J/I/P windows; trace preservation |
| `aps_compare_fluorojip()` | `aps_compare_fluorojip(x, tolerance = 1e-8)` | `aps_validation` | time order; O/J/I/P windows; trace preservation |

## M06. IRGA and gas exchange

**Primary file:** `R/irga.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_irga()` | `aps_irga(x, A, gs, E, Ci, Ca = NULL, Tleaf = NULL, VPD = NULL, PPFD = NULL, area = NULL)` | `AgriGasExchange` | units; chamber stability; grouping for curves |
| `aps_read_licor()` | `aps_read_licor(path, model = c('auto','LI6800','LI6400'), mapping = NULL)` | `AgriGasExchange` | units; chamber stability; grouping for curves |
| `aps_gas_exchange()` | `aps_gas_exchange(x, derive = c('WUE','iWUE','CiCa'))` | `AgriGasExchange` | units; chamber stability; grouping for curves |
| `aps_aci()` | `aps_aci(x, group, backend = c('plantecophys','photosynthesis'), fit_tpu = TRUE, ...)` | `AgriACi` | units; chamber stability; grouping for curves |
| `aps_light_response()` | `aps_light_response(x, group, backend = c('photosynthesis','internal'), ...)` | `AgriLightCurve` | units; chamber stability; grouping for curves |
| `aps_irga_qc()` | `aps_irga_qc(x, stability = TRUE, leak = TRUE, chamber = TRUE, range_rules = TRUE)` | `aps_qc` | units; chamber stability; grouping for curves |

## M07. Water relations and porometry

**Primary file:** `R/water-status.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_porometer()` | `aps_porometer(x, gs, E = NULL, VPD = NULL, Tleaf = NULL, instrument = NULL)` | `AgriPorometry` | MPa sign convention; excision/timing metadata |
| `aps_pressure_chamber()` | `aps_pressure_chamber(x, psi, tissue = c('leaf','stem'), bagged = NULL, excision_delay_s = NULL)` | `AgriWaterPotential` | MPa sign convention; excision/timing metadata |
| `aps_rwc()` | `aps_rwc(fresh, turgid, dry)` | `numeric` | MPa sign convention; excision/timing metadata |
| `aps_water_status()` | `aps_water_status(psi = NULL, rwc = NULL, gs = NULL, thermal = NULL, soil = NULL)` | `AgriWaterStatus` | MPa sign convention; excision/timing metadata |

## M08. FLIR and thermal phenotyping

**Primary file:** `R/thermal.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_thermal()` | `aps_thermal(x, temperature, metadata, mask = NULL, crs = NULL)` | `AgriThermal` | radiometric metadata; no palette-derived temperature |
| `aps_read_flir()` | `aps_read_flir(path, format = c('auto','csv','radiometric_tiff','rjpeg'), metadata = NULL, experimental_rjpeg = FALSE)` | `AgriThermal` | radiometric metadata; no palette-derived temperature |
| `aps_thermal_metadata()` | `aps_thermal_metadata(x, emissivity, reflected_temp, atmospheric_temp, humidity, distance)` | `AgriThermal` | radiometric metadata; no palette-derived temperature |
| `aps_thermal_correct()` | `aps_thermal_correct(x, metadata, method = c('vendor_export','radiometric_equation'))` | `AgriThermal` | radiometric metadata; no palette-derived temperature |
| `aps_canopy_temp()` | `aps_canopy_temp(x, mask = NULL, statistic = c('mean','median','quantiles'))` | `aps_thermal_summary` | radiometric metadata; no palette-derived temperature |
| `aps_cwsi()` | `aps_cwsi(x, wet, dry, method = c('reference','empirical','theoretical'))` | `AgriCWSI` | radiometric metadata; no palette-derived temperature |
| `aps_thermal_segment()` | `aps_thermal_segment(x, rgb = NULL, method = c('threshold','registered_rgb','model'))` | `AgriMask` | radiometric metadata; no palette-derived temperature |
| `aps_thermal_qc()` | `aps_thermal_qc(x, metadata_complete = TRUE, saturation = TRUE, range_rules = TRUE)` | `aps_qc` | radiometric metadata; no palette-derived temperature |

## M09. RGB, multispectral, HSI and spectra

**Primary file:** `R/imaging-spectra.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_rgb()` | `aps_rgb(path, metadata = TRUE, color_space = 'sRGB')` | `AgriRGB` | dimensions/wavelength order; calibration and mask provenance |
| `aps_segment_leaf()` | `aps_segment_leaf(x, method = c('index','threshold','model'), background = NULL)` | `AgriMask` | dimensions/wavelength order; calibration and mask provenance |
| `aps_color_features()` | `aps_color_features(x, mask = NULL, spaces = c('RGB','HSV','Lab'))` | `data.frame` | dimensions/wavelength order; calibration and mask provenance |
| `aps_multispectral()` | `aps_multispectral(x, wavelengths, calibration = NULL, mask = NULL)` | `AgriMultispectral` | dimensions/wavelength order; calibration and mask provenance |
| `aps_hsi()` | `aps_hsi(x, wavelengths, format = c('array','ENVI','raster'), calibration = NULL)` | `AgriHSI` | dimensions/wavelength order; calibration and mask provenance |
| `aps_spectrum()` | `aps_spectrum(x, wavelength, reflectance, id = NULL)` | `AgriSpectrum` | dimensions/wavelength order; calibration and mask provenance |
| `aps_spectral_preprocess()` | `aps_spectral_preprocess(x, methods, backend = c('prospectr','internal'), ...)` | `AgriSpectrum` | dimensions/wavelength order; calibration and mask provenance |
| `aps_indices()` | `aps_indices(x, indices, wavelengths = NULL)` | `data.frame` | dimensions/wavelength order; calibration and mask provenance |

## M10. Plant nutrition, salinity and ionic balance

**Primary file:** `R/nutrition-salinity.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_nutrition()` | `aps_nutrition(x, nutrients, basis = c('dry_matter','fresh_matter'), units = NULL, residual = NULL)` | `AgriNutrition` | dry/fresh basis; analyte units; composition completeness |
| `aps_leaf_analysis()` | `aps_leaf_analysis(x, tissue, stage, sampling_protocol = NULL)` | `AgriNutrition` | dry/fresh basis; analyte units; composition completeness |
| `aps_sufficiency()` | `aps_sufficiency(x, reference, crop = NULL, stage = NULL)` | `AgriNutrientStatus` | dry/fresh basis; analyte units; composition completeness |
| `aps_critical_level()` | `aps_critical_level(response, nutrient, method = c('linear_plateau','quadratic_plateau','mitscherlich','quantile'))` | `AgriCriticalLevel` | dry/fresh basis; analyte units; composition completeness |
| `aps_salinity()` | `aps_salinity(ec = NULL, Na = NULL, Cl = NULL, K = NULL, medium = c('solution','soil','substrate','leaf'))` | `AgriSalinity` | dry/fresh basis; analyte units; composition completeness |
| `aps_ionic_balance()` | `aps_ionic_balance(x, cations = NULL, anions = NULL, charge_check = FALSE)` | `AgriIonicBalance` | dry/fresh basis; analyte units; composition completeness |
| `aps_nak()` | `aps_nak(Na, K, scale = c('mass','molar'))` | `numeric` | dry/fresh basis; analyte units; composition completeness |

## M11. DRIS

**Primary file:** `R/dris.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_dris_population()` | `aps_dris_population(x, response, rule = c('quantile','threshold','cluster','user'), cutoff = NULL)` | `AgriDRISPopulation` | reference population and norm version; ratio orientation |
| `aps_dris_norms()` | `aps_dris_norms(x, reference_population, nutrients, ratio_rule = c('variance','all','user'))` | `AgriDRISNorms` | reference population and norm version; ratio orientation |
| `aps_dris_indices()` | `aps_dris_indices(x, norms, method = c('beaufils','jones','elwali_gascho'))` | `AgriDRIS` | reference population and norm version; ratio orientation |
| `aps_dris_nbi()` | `aps_dris_nbi(x, method = c('mean_abs','sum_abs'))` | `numeric` | reference population and norm version; ratio orientation |
| `aps_dris_pra()` | `aps_dris_pra(x, interpretation = c('standard','probabilistic'))` | `AgriNutrientStatus` | reference population and norm version; ratio orientation |
| `aps_dris_bootstrap()` | `aps_dris_bootstrap(x, B = 1000, stratify = NULL, seed = NULL)` | `AgriDRISUncertainty` | reference population and norm version; ratio orientation |
| `aps_dris_validate()` | `aps_dris_validate(x, response = NULL, resampling = NULL)` | `aps_validation` | reference population and norm version; ratio orientation |

## M12. CND and compositional analysis

**Primary file:** `R/cnd.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_cnd_basis()` | `aps_cnd_basis(x, nutrients, residual = c('computed','provided'), total = 100, zero_method = NULL)` | `AgriComposition` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_norms()` | `aps_cnd_norms(x, reference_population, transform = c('clr','ilr'))` | `AgriCNDNorms` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_indices()` | `aps_cnd_indices(x, norms, transform = c('clr','ilr'))` | `AgriCND` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_distance()` | `aps_cnd_distance(x, metric = c('mahalanobis','euclidean_ilr'))` | `numeric` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_clr()` | `aps_cnd_clr(x)` | `matrix` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_ilr()` | `aps_cnd_ilr(x, basis = NULL)` | `matrix` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_bootstrap()` | `aps_cnd_bootstrap(x, B = 1000, seed = NULL)` | `AgriCNDUncertainty` | closure/residual; zeros; log-ratio basis |
| `aps_cnd_validate()` | `aps_cnd_validate(x, response = NULL, reference_stability = TRUE)` | `aps_validation` | closure/residual; zeros; log-ratio basis |

## M13. Experimental inference and sensor fusion

**Primary file:** `R/inference-fusion.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_mixed()` | `aps_mixed(formula, data, random = NULL, repeated = NULL, backend = c('nlme','lme4','glmmTMB'))` | `AgriInference` | design-compatible model; experimental unit and dependence |
| `aps_repeated()` | `aps_repeated(outcome, time, subject, treatment, data, covariance = c('auto','AR1','CS','UN'))` | `AgriInference` | design-compatible model; experimental unit and dependence |
| `aps_dose_response()` | `aps_dose_response(response, dose, data, model = c('auto','LL4','LL3','brain_cousens','custom'))` | `AgriDoseResponse` | design-compatible model; experimental unit and dependence |
| `aps_multiblock()` | `aps_multiblock(blocks, outcome = NULL, method = c('MBPLS','DIABLO','MFA'))` | `AgriMultiblock` | design-compatible model; experimental unit and dependence |
| `aps_sensor_fusion()` | `aps_sensor_fusion(data, blocks, strategy = c('early','intermediate','late'), outcome = NULL)` | `AgriSensorFusion` | design-compatible model; experimental unit and dependence |

## M14. Stress diagnosis, multistress and early warning

**Primary file:** `R/stress.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_stress()` | `aps_stress(x, target, evidence = NULL, reference = NULL, mode = c('classification','regression','probabilistic'))` | `AgriStress` | label ontology; severity scale; unknown class policy |
| `aps_multistress()` | `aps_multistress(x, labels, interaction = TRUE, unknown = TRUE)` | `AgriStress` | label ontology; severity scale; unknown class policy |
| `aps_stress_fingerprint()` | `aps_stress_fingerprint(x, groups = c('pigment','photochemistry','gas_exchange','water','nutrition','thermal','spectral'))` | `AgriStressFingerprint` | label ontology; severity scale; unknown class policy |
| `aps_early_warning()` | `aps_early_warning(x, outcome, time, baseline, confirmation = NULL, method = c('mixed','changepoint','survival'))` | `AgriEarlyWarning` | label ontology; severity scale; unknown class policy |
| `aps_detection_time()` | `aps_detection_time(x, threshold, persistence = 2)` | `data.frame` | label ontology; severity scale; unknown class policy |
| `aps_stress_severity()` | `aps_stress_severity(x, reference, scale = c('0-1','ordinal','continuous'))` | `AgriStressSeverity` | label ontology; severity scale; unknown class policy |
| `aps_unknown_detect()` | `aps_unknown_detect(model, new_data, method = c('conformal','distance','entropy'), alpha = 0.05)` | `AgriUnknownDetection` | label ontology; severity scale; unknown class policy |

## M15. Wavelet analytics

**Primary file:** `R/wavelets.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_wave_ojip()` | `aps_wave_ojip(x, transform = c('CWT','MODWT'), wavelet = 'morl', scales = NULL)` | `AgriWavelet` | transform parameters; energy/reconstruction invariants when applicable |
| `aps_wave_spectrum()` | `aps_wave_spectrum(x, transform = c('CWT','DWT'), wavelet = NULL, scales = NULL)` | `AgriWavelet` | transform parameters; energy/reconstruction invariants when applicable |
| `aps_wave_image()` | `aps_wave_image(x, transform = c('DWT2','SWT2'), levels = NULL, wavelet = NULL)` | `AgriWavelet` | transform parameters; energy/reconstruction invariants when applicable |
| `aps_wave_time()` | `aps_wave_time(x, time, transform = c('CWT','MODWT'), ...)` | `AgriWavelet` | transform parameters; energy/reconstruction invariants when applicable |
| `aps_wave_features()` | `aps_wave_features(x, features = c('energy','entropy','ridge','band_power'))` | `data.frame` | transform parameters; energy/reconstruction invariants when applicable |
| `aps_wave_compare()` | `aps_wave_compare(x, groups, resampling = c('permutation','bootstrap'), multiplicity = 'FDR')` | `AgriInference` | transform parameters; energy/reconstruction invariants when applicable |

## M16. ML, deep learning, uncertainty and XAI

**Primary file:** `R/ml-ai.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_split()` | `aps_split(x, outcome, unit = c('plant','plot','site','year'), method = c('group','spatial','temporal'), v = 5)` | `AgriSplit` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_train()` | `aps_train(x, outcome, predictors, learner, resampling, metrics = NULL, ...)` | `AgriStressModel` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_tune()` | `aps_tune(model_spec, search_space, resampling, budget = NULL)` | `AgriStressModel` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_multitask()` | `aps_multitask(x, outcomes, predictors, learner = c('torch','multivariate'), ...)` | `AgriStressModel` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_deep()` | `aps_deep(x, architecture = c('mlp','cnn','multimodal','transformer'), backend = 'torch', ...)` | `AgriStressModel` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_explain()` | `aps_explain(model, data, method = c('permutation','shap','ablation'), groups = NULL)` | `AgriExplanation` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_conformal()` | `aps_conformal(model, calibration, alpha = 0.10, method = c('split','cv_plus'))` | `AgriUncertainty` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_calibrate_probability()` | `aps_calibrate_probability(pred, truth, method = c('isotonic','platt','beta'))` | `AgriCalibrationModel` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |
| `aps_model_card()` | `aps_model_card(model, intended_use, training_data, validation, limitations, ethics = NULL)` | `character` | leakage-safe resampling; calibration/uncertainty; external-domain reporting |

## M17. Spatial-temporal diagnosis

**Primary file:** `R/spatial-temporal.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_spatial()` | `aps_spatial(x, coords, crs = NULL, unit = c('plant','plot','pixel'))` | `AgriSpatial` | CRS/group/time separation; no random pixel CV by default |
| `aps_stress_map()` | `aps_stress_map(x, value, method = c('points','interpolate','model'))` | `AgriStressMap` | CRS/group/time separation; no random pixel CV by default |
| `aps_field_cv()` | `aps_field_cv(x, coords, group = NULL, method = c('blockCV','group'), ...)` | `AgriSplit` | CRS/group/time separation; no random pixel CV by default |
| `aps_time_cv()` | `aps_time_cv(x, time, horizon, assess, skip = 0)` | `AgriSplit` | CRS/group/time separation; no random pixel CV by default |
| `aps_export_fieldspatial()` | `aps_export_fieldspatial(x)` | `data.frame` | CRS/group/time separation; no random pixel CV by default |

## M18. Reporting, audit and interoperability

**Primary file:** `R/reporting.R`

| Function | Formal signature | Returns | Key validation |
|---|---|---|---|
| `aps_report()` | `aps_report(x, template = c('integrated','physiology','nutrition','stress'), format = c('html','pdf','docx'))` | `path` | hashes, session info, provenance and reproducibility metadata |
| `aps_data_card()` | `aps_data_card(x, provenance, simulation = FALSE, limitations = NULL)` | `character` | hashes, session info, provenance and reproducibility metadata |
| `aps_audit()` | `aps_audit(x, include_session = TRUE, include_hashes = TRUE)` | `AgriAudit` | hashes, session info, provenance and reproducibility metadata |
| `aps_export()` | `aps_export(x, format = c('csv','parquet','rds','json'), path)` | `path` | hashes, session info, provenance and reproducibility metadata |
| `aps_reproduce()` | `aps_reproduce(audit, strict = TRUE)` | `aps_validation` | hashes, session info, provenance and reproducibility metadata |

---

## 7. Scientific calculations and invariants

### 7.1 PAM fluorescence

The package will compute, when the required raw measurements exist,

`Fv = Fm - Fo`

`Fv/Fm = (Fm - Fo)/Fm`

and light-adapted PSII operating efficiency from the corresponding steady-state and saturating-pulse measurements. Parameter names will follow published fluorescence nomenclature and record which formula convention was used. `qL` is retained separately from `qP`; they are not synonyms.

ETR estimates must store the assumed leaf absorptance and PSII partitioning. If defaults are used for illustration, the output must carry an `assumption_used` flag.

### 7.2 OJIP

OJIP calculations retain:
- raw trace;
- time base;
- instrument/protocol;
- selected O, J, I, P time windows;
- calculation method;
- trace hash.

Differential tests compare selected outputs to `fluorojip` within documented tolerances.

### 7.3 Gas exchange

Raw `A`, `gs`, `E`, `Ci`, `Ca`, `Tleaf`, `VPD`, `PPFD` and chamber metadata remain accessible. Fitted A-Ci parameters must expose convergence status, admissibility and residual diagnostics. `plantecophys` and `photosynthesis` are recommended backends for specialist curve fitting.

### 7.4 Thermal measurements

Display colors are visualization only. Numeric temperature is read from radiometric data. CWSI outputs must identify wet/dry reference method and uncertainty. Emissivity/environmental settings are part of the object and audit trail.

### 7.5 DRIS

Every DRIS result stores:
- reference population rule;
- norm dataset/version/hash;
- nutrient ratios used;
- ratio orientation rule;
- DRIS formula (`beaufils`, `jones`, `elwali_gascho`);
- uncertainty when requested.

No DRIS ranking is presented without the norm set used to generate it.

### 7.6 CND and CoDA

The residual component and closure total must be explicit. Zeros are never replaced silently. Zero replacement, when justified, requires an explicit method and audit record. clr and ilr representations are available; distance metrics must state the coordinate system.

### 7.7 Wavelet invariants

For invertible transforms, reconstruction error is tested numerically. Orthonormal transforms receive Parseval/energy checks when mathematically applicable. Scale, level, boundary handling and mother wavelet/filter are always stored.

### 7.8 ML/DL validation

Default resampling unit is never `pixel` or repeated measurement when the scientific target is plant/plot-level generalization. Grouped, spatial or temporal splits must be possible. Tuning occurs inside training resamples; the final assessment set remains untouched.

---

## 8. Experimental stress ontology

Initial controlled vocabulary:

- `healthy`
- `N_deficiency`
- `P_deficiency`
- `K_deficiency`
- `Ca_deficiency`
- `Mg_deficiency`
- `S_deficiency`
- `salinity`
- `water_deficit`
- `waterlogging`
- `heat`
- `cold`
- `high_radiation`
- `combined_stress`
- `unknown_stress`

The ontology supports hierarchical labels:

`stress → abiotic → nutrition → K_deficiency`

and multi-label combinations:

`salinity + K_deficiency`.

---

## 9. Simulated teaching datasets

The bundle accompanying this specification already contains reproducible synthetic assets with seed `20260902`.

### 9.1 `aps_demo_integrated.csv`

A repeated-measures synthetic experiment with six conditions:
control, N deficiency, K deficiency, salinity, water deficit and salinity × K deficiency.

Variables include:
SPAD, Fv/Fm, ΦPSII, NPQ, assimilation, stomatal conductance, transpiration, Ci, leaf/air temperature, leaf water potential, N/P/K/Ca/Mg/S/Na/Cl, substrate EC, Na/K, instantaneous WUE, didactic CWSI, biomass and known simulated severity.

**Purpose:** integration examples, mixed models, sensor fusion, early warning and ML leakage demonstrations.

### 9.2 `aps_demo_ojip_long.csv`

Fast fluorescence traces on a logarithmic time axis with treatment labels.

**Purpose:** OJIP plotting, QC, JIP calculations, wavelet analysis and feature extraction.

### 9.3 `aps_demo_spectra_long.csv`

400–1000 nm synthetic reflectance spectra at 5-nm spacing.

**Purpose:** preprocessing, spectral indices, wavelet transforms and sensor-fusion examples.

### 9.4 RGB images

Six synthetic leaf PNGs:
control, N deficiency, K deficiency, Mg deficiency, salinity and water deficit.

**Purpose:** segmentation and color/texture demonstrations only. They are not biologically validated symptom images.

### 9.5 Thermal images

Four numeric temperature matrices plus PNG previews:
control, water deficit, salinity and salinity × K deficiency.

**Purpose:** radiometric object handling, canopy masking, summaries and CWSI teaching examples.

### 9.6 Mandatory simulation disclaimer

No simulated dataset may be used to claim diagnostic accuracy, biological thresholds, sensor performance or agronomic recommendations. All vignettes must state which conclusions are mathematical demonstrations and which would require real experimental validation.

---

## 10. Real-data acquisition templates planned for the package

Templates will be supplied for:

1. randomized greenhouse salinity × nutrient factorial experiments;
2. repeated SPAD/PAM/IRGA measurements on the same tagged leaf;
3. destructive leaf-analysis sampling linked to nondestructive measurements;
4. paired RGB + FLIR acquisition with registration metadata;
5. OJIP dark-adaptation workflow;
6. A-Ci and light-response curves;
7. pressure-chamber sampling;
8. HSI/spectroradiometer acquisition with white/dark reference;
9. field plot sampling with coordinates;
10. external site/year validation.

---

## 11. Vignette system

| # | Vignette | Target size | Core teaching outcomes |
|---:|---|---|---|
| 1 | **Integrated physiological and nutritional diagnosis of crop stress** | 14,000–18,000 words | full experiment from design through sensor fusion, DRIS/CND, uncertainty and reporting |
| 2 | Data structure, experimental units and provenance | 7,500–9,500 | repeated measures, destructive vs nondestructive sampling, avoiding pseudoreplication |
| 3 | Chlorophyll meters in crop nutrition | 7,500–9,500 | SPAD/CCI interpretation, calibration, repeated readings, N-status limitations |
| 4 | PAM fluorescence from protocol to interpretation | 8,000–10,000 | Fo/Fm, Fv/Fm, Y(II), NPQ, qL, ETR, dark/light adaptation |
| 5 | OJIP and JIP-test | 8,000–10,000 | O-J-I-P kinetics, JIP indices, QC, comparison with `fluorojip` |
| 6 | IRGA and gas-exchange physiology | 8,500–10,500 | A, gs, E, Ci, VPD, A-Ci and light-response curves |
| 7 | Plant water relations | 7,500–9,500 | porometry, pressure chamber, RWC, measurement timing |
| 8 | FLIR thermal phenotyping and CWSI | 8,000–10,000 | radiometry, emissivity, segmentation, wet/dry references and uncertainty |
| 9 | RGB imaging of nutrient and abiotic stress | 7,500–9,500 | acquisition, color calibration, segmentation, feature extraction and failure modes |
| 10 | Spectroscopy and hyperspectral plant diagnosis | 8,500–10,500 | reflectance calibration, preprocessing, spectral indices, HSI cubes |
| 11 | Leaf analysis, salinity and ionic balance | 8,000–10,000 | N/P/K/Ca/Mg/S, Na/Cl, Na/K, basis and sampling stage |
| 12 | DRIS from reference population to uncertainty | 9,000–11,000 | norm building, competing formulas, NBI/PRA, bootstrap and validation |
| 13 | CND and compositional data analysis | 9,000–11,000 | closure, residual component, clr/ilr, zeros, CND distance and interpretation |
| 14 | Combined stresses and physiological fingerprints | 8,500–10,500 | simple vs combined stress, interaction, unknown stress, severity |
| 15 | Wavelets for OJIP, spectra, images and time series | 9,000–11,000 | scale-space thinking, feature extraction, reconstruction and biological interpretation |
| 16 | Sensor fusion and multiblock analysis | 8,500–10,500 | early/intermediate/late fusion; block scaling; physiological interpretation |
| 17 | Machine learning without leakage | 8,500–10,500 | plant/plot/site/year splits, spatial CV, nested tuning, external validation |
| 18 | Deep learning, uncertainty and explainability | 8,500–10,500 | torch/luz, multitask, calibration, conformal prediction, XAI by physiological block |
| 19 | Early-warning stress detection | 8,000–10,000 | time-to-detection, confirmation criteria, false alarms and previsual stress |
| 20 | Spatial field diagnosis and interoperability | 8,000–10,000 | maps, `agriFieldSpatial`, `agriSoilHealth`, `agriWaveVision` handoff |
| 21 | Reproducibility, data cards and model cards | 7,500–9,500 | provenance, frozen datasets, hashes, reporting and limitations |

### Required structure for every vignette

1. agronomic question;
2. experimental unit and design;
3. instrument and protocol;
4. raw-data schema;
5. QC;
6. derivation of physiological variables;
7. statistical method and assumptions;
8. complete R workflow;
9. observed-data visualization where real data exist;
10. uncertainty;
11. biological interpretation;
12. common mistakes;
13. reproducibility/audit section;
14. exercises;
15. references.

The integrative vignette is the length/style reference. Other major vignettes target approximately 50–60% of its extent, consistent with the project documentation standard.

---

## 12. Version roadmap

| Version | Scientific scope | Main deliverables |
|---|---|---|
| 0.1.0 | Core data, experimental design, units, provenance, instrument registry | S7 classes, import contracts, QC, audit trail, first simulated dataset |
| 0.2.0 | Chlorophyll meter + PAM fluorescence | SPAD/CCI, Fv/Fm, Y(II), NPQ, qL, ETR, RLC; protocol-aware QC |
| 0.3.0 | OJIP/JIP-test | OJIP traces, JIP indices, differential validation against `fluorojip`, wavelet-ready trace class |
| 0.4.0 | IRGA + water relations | LI-COR/generic import, gas exchange, A-Ci/light curves, porometry, pressure chamber, RWC |
| 0.5.0 | Thermal FLIR + RGB | radiometric metadata, canopy temperature, CWSI, segmentation, RGB symptom phenotyping |
| 0.6.0 | Plant nutrition + salinity + DRIS | leaf analysis, sufficiency/critical levels, ionic balance, DRIS norms/indices/PRA, bootstrap |
| 0.7.0 | CND + CoDA + uncertainty | clr/ilr, CND norms/indices/distances, zero handling policy, uncertainty and reference stability |
| 0.8.0 | Spectra/HSI + wavelets + multistress | preprocessing, spectral/image/OJIP wavelets, multiblock fusion, early-warning workflows |
| 0.9.0 | ML/DL/XAI + spatial-temporal validation | grouped/spatial/time CV, torch/luz, multitask, unknown-stress detection, conformal prediction, model cards |
| 1.0.0 | Consolidated Scientific Release | stable API, full vignettes, benchmark suite, data/model cards, verified references, frozen source snapshots |

---

## 13. Dependency policy

### Imports: keep minimal

Proposed stable imports:
`S7`, `vctrs`, `cli`, `rlang`, `tibble`, `units`, `stats`, `utils`, `graphics`, `grDevices`.

A dependency is promoted to Imports only when a stable core feature cannot reasonably be implemented without it.

### Suggests / optional scientific backends

- physiology: `plantecophys`, `photosynthesis`, `fluorojip`;
- mixed models/inference: `nlme`, `lme4`, `glmmTMB`, `emmeans`, `performance`, `DHARMa`;
- compositional analysis: `compositions`, `zCompositions`;
- spectroscopy: `prospectr`;
- image metadata: `exifr`;
- spatial: `sf`, `terra`, `stars`, `blockCV`, `mlr3spatiotempcv`;
- wavelets: validated R wavelet packages selected per transform;
- AI: `torch`, `luz`, `mlr3`, `mlr3torch`;
- workflows: `targets`, `renv`, `pak`;
- testing: `testthat`, `vdiffr`, `waldo`, `bench`, `covr`.

Python and Julia remain optional backends only and must never be required for the core API.

---

## 14. Testing specification

### Unit tests
formula correctness, parsers, unit conversions, validation messages, class invariants.

### Numerical tests
known hand calculations for fluorescence, DRIS/CND and physiological summaries.

### Differential tests
- OJIP/JIP against `fluorojip`;
- A-Ci against selected `plantecophys`/`photosynthesis` cases;
- CoDA transforms against `compositions`;
- spectral preprocessing against `prospectr`.

### Property/invariant tests
- unique IDs preserved through joins;
- grouped resampling never splits an experimental unit;
- thermal object never loses radiometric metadata;
- CND closure/residual maintained;
- wavelet reconstruction within tolerance;
- probability intervals contain valid bounds.

### Metamorphic tests
- row permutation must not change deterministic estimates;
- relabeling IDs must not change model fit;
- duplicated technical readings handled according to aggregation rule;
- changing display palette must not change thermal temperature;
- image resizing must not silently change physical spatial calibration.

### Native-code quality
If native C/C++ code is added: registered routines, current C standard, ASAN/UBSAN and Valgrind checks where applicable.

---

## 15. Benchmark protocol

Benchmarks are versioned and reproducible:
- OJIP traces: 10², 10³, 10⁴ traces;
- RGB: 256², 1024², batch workloads;
- thermal: matrix and registered RGB+thermal;
- spectra: 10²–10⁵ spectra × wavelength counts;
- HSI: crop-size cubes;
- ML/DL: CPU and optional GPU.

Report wall time, peak memory, session info, hardware, backend versions and numerical agreement.

---

## 16. Documentation/data governance

Every bundled dataset receives a data card with:
- source/simulation status;
- experimental unit;
- variables and units;
- missing-data mechanism;
- intended use;
- prohibited interpretation;
- generator version and seed;
- checksum.

Every predictive model demonstrated in long-running vignettes receives a model card with:
- intended use;
- training domain;
- target definition;
- split unit;
- metrics with uncertainty;
- calibration;
- failure modes;
- external-validation status;
- limitations.

---

## 17. Reference verification policy

Core scientific references are recorded in `REFERENCES_DOUBLE_VERIFIED.csv` and `.ris`. Metadata were checked against two independent bibliographic/publisher records when available. Vendor technical documentation is treated separately from peer-reviewed evidence and is used only for instrument-specific acquisition/metadata requirements.

No reference should be added to a release without DOI/title/author/year verification or an explicit note that no DOI exists.

---

## 18. Package file map

```text
agriPlantStress/
├─ DESCRIPTION
├─ NAMESPACE
├─ R/
│  ├─ 000-classes.R
│  ├─ data-design.R
│  ├─ instruments.R
│  ├─ chlorophyll.R
│  ├─ pam.R
│  ├─ ojip.R
│  ├─ irga.R
│  ├─ water-status.R
│  ├─ thermal.R
│  ├─ imaging-spectra.R
│  ├─ nutrition-salinity.R
│  ├─ dris.R
│  ├─ cnd.R
│  ├─ inference-fusion.R
│  ├─ stress.R
│  ├─ wavelets.R
│  ├─ ml-ai.R
│  ├─ spatial-temporal.R
│  └─ reporting.R
├─ data/
├─ data-raw/
│  ├─ simulate_demo_data.R
│  └─ build_demo_assets.R
├─ inst/extdata/
├─ tests/testthat/
├─ vignettes/
├─ man/
├─ references/
│  ├─ agriPlantStress.ris
│  └─ verification.csv
├─ CITATION.cff
├─ codemeta.json
├─ README.md
├─ NEWS.md
├─ ARCHITECTURE.md
├─ DATA_CARDS/
└─ MODEL_CARDS/
```

---

## 19. Release acceptance criteria for 1.0.0

1. all stable functions documented and tested;
2. no undocumented exported objects;
3. NAMESPACE/Rd synchronization;
4. core package usable without Python/Julia;
5. no hidden data leakage in examples;
6. all simulated assets reproducible from scripts;
7. all real datasets licensed/documented;
8. every core scientific reference metadata-verified;
9. `R CMD build` and `R CMD check --as-cran` clean or deviations documented;
10. differential/numerical tests passing;
11. data/model cards complete;
12. accessibility text alternatives for figures/cheatsheets;
13. CITATION.cff/Codemeta/DESCRIPTION reconciled;
14. migration notes for API changes;
15. source snapshot frozen with SHA-256 and `FREEZE_MANIFEST`.

---

## 20. Recommended first real experiment

A high-value first validation dataset should use a factorial or structured set of treatments allowing separation of nutritional and osmotic/ionic stress. A practical initial design is:

- control;
- N deficiency;
- K deficiency;
- moderate salinity;
- severe salinity;
- salinity × K deficiency.

Repeated nondestructive measurements:
SPAD/CCI, PAM fluorescence, leaf temperature/FLIR, RGB and, when feasible, IRGA/porometry.

Selected destructive harvests:
leaf N/P/K/Ca/Mg/S/Na/Cl, biomass and water-status measurements.

This creates the minimum evidence chain needed to validate early-warning claims and to test whether sensor signatures agree with DRIS/CND and direct nutrient measurements.

---

## 21. Scientific publication opportunities

The package architecture supports distinct methodological papers without conflating them:

1. reproducible multisensor physiological/nutritional data model;
2. uncertainty-aware DRIS/CND with compositional integration;
3. wavelet analysis of OJIP transients for stress discrimination;
4. early-warning lead-time framework across PAM/SPAD/IRGA/thermal/visual endpoints;
5. leakage-safe multimodal ML for nutrient and salinity diagnosis;
6. physiological-block explainability rather than feature-only XAI;
7. open simulated benchmark plus later multi-site real benchmark.

The package should not claim novelty merely from combining algorithms. Scientific novelty must be demonstrated by validated methods, generalization, improved inference or new biological insight.

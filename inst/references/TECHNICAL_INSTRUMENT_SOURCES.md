# Technical instrument sources and adapter policy

These sources are used only to define acquisition metadata, file-import contracts, instrument capability fields and QC requirements. They do not substitute for peer-reviewed plant-physiology references.

| Instrument family | Primary official source | Independent/second official check | Package implication |
|---|---|---|---|
| SPAD chlorophyll meter | Konica Minolta SPAD-502Plus instruction manual | Konica Minolta instrument manual/download catalog | retain instrument/index type; SPAD is an optical index, not an absolute chlorophyll concentration without calibration |
| PAM chlorophyll fluorometer | Heinz Walz MINI-PAM-II product/measurement documentation | MINI-PAM-II specifications/accessory documentation | retain dark/light state, pulse protocol and raw fluorescence terms used to derive Fv/Fm, Y(II), NPQ, qP/qL and ETR |
| Fast OJIP fluorometer | Hansatech Handy PEA+ product documentation | Hansatech Pocket PEA/OJIP documentation | preserve full time-resolved trace, acquisition frequency and dark-adaptation metadata |
| IRGA | LI-COR LI-6800 measurements documentation | LI-6800 operating instructions / fluorometer chamber documentation | retain A, gs, E, Ci/Ca, VPD, leaf temperature, PPFD and chamber settings; allow simultaneous fluorescence link |
| FLIR radiometric thermal camera | Teledyne FLIR Research Studio documentation | FLIR measurement-tool documentation | require emissivity, reflected apparent temperature, atmospheric temperature, relative humidity and distance as applicable; never infer numeric temperature from display palette |
| Pressure chamber | peer-reviewed pressure-chamber best-practice literature is preferred over vendor-specific behavior | contemporary water-status review | record tissue, bagging, excision delay, pressurization/protocol and MPa convention |
| Porometer | instrument-specific adapter only when export schema is available | physiological validation against gs/IRGA where possible | keep direct porometer readings distinct from IRGA-derived conductance |
| RGB/HSI/spectroradiometer | device-neutral data contracts | EXIF/ENVI/vendor metadata retained in provenance | original calibration references and wavelengths must remain linked to processed features |

## Canonical FLIR policy

For the first stable implementation, numeric temperature matrices exported from vendor software or a validated radiometric TIFF/CSV workflow are the reference path. Direct RJPEG conversion is experimental until differential tests demonstrate agreement with vendor-exported temperatures over a predefined set of images and environmental/emissivity settings.

## Canonical OJIP policy

`fluorojip` is an external validation backend for overlapping JIP-test quantities. `agriPlantStress` adds experimental-design linkage, protocol provenance, multistress workflows, wavelet treatment of full traces, sensor fusion and uncertainty; it should not copy an existing parser/calculation merely to duplicate functionality.

## Canonical IRGA policy

`plantecophys` and `photosynthesis` are preferred specialist backends for established curve-fitting workflows. `agriPlantStress` owns the experiment/instrument linkage, QC, joint physiological interpretation, sensor fusion, stress diagnosis and uncertainty layer.


## Falker clorofiLOG additions for 0.2.0

- **CFL2060 current profile**: Falker official support page + official manual
  `MAN_CFL2060`, Revision B, 05/2023. The package stores total, CL A and CL B
  outputs as dimensionless instrument indices and supports GPS metadata.
- **CFL1030 legacy profile**: Falker official manual `MAN_CFL1030_D` + Falker
  knowledge base. The documented measurement scale is 0--100 ICF with 0.1 ICF
  resolution.
- Falker states that ICF is a dimensionless optical index derived from
  transmittance at three wavelengths. `agriPlantStress` does not reconstruct the
  proprietary calculation.

### CFL2060 scale nuance verified in official manual

The official CFL2060 technical-specification table reports a nominal measurement
scale of 0--100 ICF and resolution of 0.1 ICF, but its footnote explicitly states
that a measurement may exceed 100 ICF in some situations. Version 0.2.0 therefore
does not use `ICF > 100` alone as an exclusion/error rule for CFL2060. The same
manual documents 20,000-measurement memory, internal GPS, USB and Bluetooth.


## OJIP additions for 0.3.0

- Hansatech Handy PEA+ and Pocket PEA official manual download pages were
  rechecked in September 2026; both official resources were updated in July
  2026.
- `fluorojip` 0.1.1 was published on CRAN on 2026-04-09 and its current manual
  documents Fo/Fm/J/I summary inputs plus a K/F300 requirement for Mo,
  reaction-centre fluxes and PIabs.
- `agriPlantStress` therefore follows a conservative missing-information rule:
  parameters requiring F300/K are not guessed if the trace does not cover that
  region.


## Version 0.4.0 IRGA/water relations

- LI-6800/LI-6400 profiles added. Native-file parsing can delegate to gasanalyzer 0.4.3.
- A-Ci biochemical fitting delegates to plantecophys 1.4-6 or photosynthesis 2.1.5.
- Pressure-chamber sign/tissue/protocol metadata follow current best-practice literature; positive balancing pressure is converted only after explicit declaration.


## Version 0.5.0 thermal/RGB additions

- FLIR official documentation explicitly treats emissivity, reflected
  temperature, target distance, relative humidity and atmospheric temperature
  as object/environment parameters required for quantitative thermography.
- Version 0.5.0 therefore stores those parameters and flags their absence for
  quantitative workflows.
- Raw FLIR radiometric-JPEG count-to-temperature decoding is not reimplemented;
  radiometric temperature matrices must be exported or decoded by validated
  external software.
- Empirical CWSI requires explicit wet and dry reference temperatures.
- RGB vegetation/color indices are transparent descriptive features. They are
  not treated as validated salinity, nutrient-deficiency or disease diagnoses.


## Version 0.6.0 nutrition/salinity/DRIS policy

- Tissue nutrient diagnosis requires explicit tissue, phenological stage,
  analytical units and reference system.
- DRIS formula variants are kept distinct: Jones uses a standardized deviation;
  Beaufils uses a ratio-relative function scaled by coefficient of variation;
  Elwali-Gascho introduces a zero band around the reference mean.
- NBI is the sum of absolute nutrient indices; NBIm is the mean absolute index.
- DRIS is a relative nutritional-balance diagnostic system. A negative index
  does not, by itself, establish causal fertilizer response.
- EC and Na/K interpretation is context/crop/method dependent; 0.6.0 has no
  universal salinity severity thresholds.


## Version 0.7.0 CND/CoDA policy

- CND follows Parent & Dafir's compositional framework: measured nutrients are
  converted to a common mass basis and closed with an explicit residual part.
- clr coordinates are row-centered log ratios; their row sum is numerically zero.
- ilr uses an explicit orthonormal basis; Mahalanobis D2 is computed in ilr
  coordinates rather than by directly inverting singular clr covariance.
- CND-r2-all is the sum of squared standardized CND indices including the residual.
- Zeros are never silently replaced. Optional zCompositions can be invoked for
  a documented replacement method.
- compositions 2.0-9 is Suggests-only and supports differential clr validation.
- CND and DRIS are diagnostic frameworks, not direct evidence of fertilizer yield response.


## Version 0.8.0 spectroscopy / HSI / wavelet policy

- ENVI reader: Standard BIL/BIP/BSQ only, data types float32, float64 and uint16; no proprietary Specim/raw vendor decoding.
- `specim_envi_nir` denotes an ENVI-export adapter, not a claim of native Specim binary support.
- Spectral preprocessing provenance is stored. Savitzky-Golay delegates optionally to prospectr 0.2.11.
- hyperSpec 0.100.3 is optional interoperability, not a mandatory data model.
- Haar DWT is orthonormal; zero-padded Parseval energy is a numerical invariant. waveslim 1.8.5 is optional differential validation.
- HSI pixels/bands are not experimental replicates. Fusion occurs only after alignment by biological keys.
- Stress fingerprints and early-warning rules are descriptive; predictive ML is deferred to 0.9.0.

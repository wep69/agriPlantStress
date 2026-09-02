# Architecture: agriPlantStress 0.9.0

## Design rule

Version 0.9.0 separates five concepts that are frequently collapsed in
plant-stress datasets:

1. **experimental unit**: the biological/statistical unit that was independently assigned;
2. **observation**: one row identified by a unique observation key;
3. **instrument**: the device and stable profile that produced a measurement;
4. **protocol**: settings and acquisition conditions used with the instrument;
5. **provenance**: where the data came from and how they entered the workflow.

This separation is the foundation for future repeated-measures models, multimodal
sensor fusion, DRIS/CND, wavelets, and machine learning.

## Object graph

```text
AgriPlantDesign
      |
      +-----------> AgriPlantData <-----------+
      |                                       |
AgriInstrument -> AgriProtocol -> AgriMeasurement
      |
      +---------> AgriCalibration

AgriPlantDesign + Instruments + outcomes/predictors
      |
      +-----------> AgriPlantPlan
```

## Dependency policy

The runtime core is intentionally small: R, S7, cli, and rlang. Specialist
backends remain in Suggests and are introduced only when their scientific module
is implemented.

## Stability

The seven S7 classes and M01/M02 core functions are designated **experimental but
release-frozen** in 0.9.0. Breaking changes before 1.0.0 require migration notes.


## Version 0.9.0 physiological layer

```text
AgriInstrument(chlorophyll_meter)
   + AgriProtocol
          |
          v
   AgriChlorophyll
       |       |
       |       +--> AgriCalibrationModel -> study-specific prediction
       |
       +--> SPAD / CCI / ICF total / ICF-a / ICF-b

AgriInstrument(pam_fluorometer)
   + AgriProtocol
          |
          v
       AgriPAM
  Fo Fm Fs Fm' Fo'
          |
          +--> Fv/Fm
          +--> PhiPSII
          +--> NPQ
          +--> qP
          +--> qL
          +--> ETR (explicit optical assumptions)
          |
          +--> AgriLightCurve
```

PAM and chlorophyll-meter indices remain separate evidence blocks. The package
does not infer nutrient deficiency directly from either block in version 0.9.0.


## Version 0.9.0 OJIP architecture

```text
AgriInstrument(ojip_fluorometer)
        +
   AgriProtocol
        |
        v
     AgriOJIP
 complete trace
 time + fluorescence
        |
        +--> aps_ojip_qc()
        |
        +--> aps_ojip_steps()
        |       O K J I P Area
        |             |
        |             v
        |          AgriJIP
        |     yields / efficiencies
        |     RC fluxes / PIabs
        |
        +--> aps_ojip_normalize()
        |
        +--> aps_ojip_wave_ready()
                |
                v
        common logarithmic time grid
        (no wavelet transform in 0.9.0)
```

The complete transient remains linked to every derived object through a source
hash. `fluorojip` is a Suggests-only differential-validation backend.


## Version 0.9.0

`AgriGasExchange` links IRGA + protocol to WUE/iWUE/CiCa and to A-Ci/light
curve objects. `AgriPorometry` and `AgriWaterPotential` remain separate
measurement families and feed `AgriWaterStatus`; no component is overwritten by
an integrated score.


## Version 0.9.0 thermal / RGB architecture

```text
FLIR radiometric temperature export
      + object/environment parameters
                 |
                 v
             AgriThermal
          /        |       \
       mask      Tleaf     CWSI
                   |
                   +---- water relations / IRGA

RGB PNG/array
      |
      v
   AgriRGB
  /   |    \
mask indices traits

AgriThermal + AgriRGB
        |
        v
 AgriThermalRGB
 registration provenance
```

No raw FLIR-count inversion and no automatic computer-vision registration are
claimed in this release.


## Version 0.9.0 nutrition / salinity / DRIS architecture

```text
leaf/tissue chemistry
        |
        v
   AgriNutrition
    |        \
    |         +--> explicit sufficiency ranges
    |
    +--> DRIS reference definition
              |
              v
        AgriDRISNorms
              |
              +--> Jones
              +--> Beaufils
              +--> Elwali-Gascho
                         |
                         v
                     AgriDRIS
                  indices / NBI
                         |
                         v
                 bootstrap uncertainty

EC + Na + K + Cl + Ca + Mg
            |
            v
       AgriSalinity
       Na/K / K/Na
            |
            +----> water status / IRGA / FLIR / RGB / fluorescence
```

CND is not emulated inside DRIS; it will receive its own compositional layer.


## Version 0.9.0 CND / compositional architecture

```text
AgriNutrition
     |
common mass-percent basis
     |
     v
AgriComposition
N P K Ca Mg S ... + residual R
     |
     +---- clr
     +---- alr
     +---- ilr + explicit basis
     |
reference population
     |
     v
AgriCNDNorms
clr means / SDs
ilr center / covariance
     |
     v
AgriCND
indices / CND-r2 / D2
     |
     +---- bootstrap uncertainty
     |
     +---- compare with DRIS / sufficiency
```

CLR is used for classical CND indices. ILR is used for nonsingular multivariate
geometry such as covariance inversion, Mahalanobis D2 and PCA.
\n\n## Version 0.9.0 spectroscopy / wavelet / fusion architecture\n\n```text\nSpectrum / HSI -> QC -> preprocessing -> indices / Haar features\n                                      \\nPAM/OJIP -> physiological features ----+\nIRGA / water / FLIR / RGB --------------+--> align by plant/plot/time key\nNutrition / salinity / DRIS / CND ------+             |\n                                                       v\n                                                AgriSensorFusion\n                                                       |\n                                              descriptive fingerprint\n                                                       |\n                                                early-warning rule\n```\n\nPredictive learners are intentionally absent from 0.9.0. This boundary keeps feature engineering separate from validation design and model selection.\n

## 1.0.0 consolidated architecture

```text
DESIGN / PROVENANCE
        |
INSTRUMENT / PROTOCOL / QC
        |
+-------+---------+----------+
|                 |          |
PHYSIOLOGY      IMAGING     CHEMISTRY
|                 |          |
Falker/PAM      FLIR/RGB    EC/ions
OJIP/IRGA       spectra/HSI nutrients
water           wavelets    DRIS/CND
+-----------------+----------+
                  |
             SENSOR FUSION
                  |
       VALIDATION / RESAMPLING
                  |
         PREDICTIVE MODELS
                  |
 CALIBRATION / CONFORMAL / XAI
                  |
              MODEL CARD
```

Public interfaces are frozen in `API_FREEZE_1.0.0.csv`.

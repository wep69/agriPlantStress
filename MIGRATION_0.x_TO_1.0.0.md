# Migration guide: 0.x → 1.0.0

1.0.0 is a consolidation release and intentionally removes no public symbol
from the final frozen 0.9.0 namespace.

## Stable API
The public symbols in `API_FREEZE_1.0.0.csv` are promoted from the 0.x
experimental lifecycle to stable 1.x contracts.

## Important naming distinction
Instrument calibration remains `AgriCalibration`.
Predictive probability calibration is `AgriProbabilityCalibration`.

## Metadata correction
The root `CITATION.cff` now correctly uses `cff-version: 1.2.0`; the software
version is a separate `version: 1.0.0` field. CodeMeta uses context 3.1.

## Historical layer map
- 0.1 data/design/provenance/instruments/QC
- 0.2 Falker/clorofiLOG + chlorophyll + PAM
- 0.3 OJIP/JIP
- 0.4 IRGA + water relations
- 0.5 thermal/FLIR + RGB
- 0.6 nutrition + salinity + DRIS
- 0.7 CND + CoDA
- 0.8 spectroscopy/HSI + wavelets + fusion
- 0.9 ML/DL + validation + calibration/conformal/XAI
- 1.0 consolidated stable scientific release

Run existing 0.9.0 scripts unchanged first. A newly observed failure should be
treated as a potential regression before rewriting the analysis.

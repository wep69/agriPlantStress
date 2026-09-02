# Validation status: agriPlantStress 0.9.0

Implemented:
- grouped/random/spatial/time/external train-calibration-test splitting;
- leakage checking and grouped/time folds;
- base-R LM/GLM reference models;
- optional ranger, xgboost and torch engines;
- grid and nested tuning;
- separate stress classification and severity regression;
- Platt and isotonic probability calibration;
- split-conformal regression intervals and classification sets;
- permutation importance and partial dependence;
- scientific model cards;
- synthetic multi-sensor ML fixtures;
- two extensive vignettes and 0.9.0 references.

Static and independent checks passed: **422/422**.

Compatibility note: the legacy instrument class `AgriCalibration` remains intact.
Probability calibration uses `AgriProbabilityCalibration`.

Dynamic R validation remains mandatory because R/Rscript are unavailable in the
artifact environment:

R CMD build agriPlantStress
R CMD check --as-cran agriPlantStress_0.9.0.tar.gz
Rscript -e "testthat::test_local('agriPlantStress')"

Optional backends to exercise locally include ranger, xgboost, torch, DALEX,
vip and the optional packages inherited from previous releases.

The delivered tar.gz is a frozen source-layout snapshot, not an R CMD build
tarball.

# agriPlantStress roadmap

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

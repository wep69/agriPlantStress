# agriPlantStress 0.8.0 — frozen scope

Inherited intact: all public 0.1.0-0.7.0 APIs.

## M14 Spectroscopy / HSI
Classes: `AgriSpectrum`, `AgriHSI`.
Functions: `aps_spectrum()`, `aps_hsi()`, `aps_read_envi()`, `aps_spectral_preprocess()`, `aps_spectral_resample()`, `aps_indices()`, `aps_hsi_spectrum()`, `aps_spectral_qc()`, `aps_as_hyperSpec()`.

## M15 Wavelet features
Class: `AgriWaveletFeatures`.
Functions: `aps_wave_spectrum()`, `aps_wave_ojip()`, `aps_wave_image()`, `aps_wave_time()`, `aps_wave_features()`, `aps_wave_compare()`, `aps_compare_waveslim()`.

## M16 Sensor fusion / multistress
Classes: `AgriSensorFusion`, `AgriStressFingerprint`, `AgriEarlyWarning`.
Functions: `aps_sensor_fusion()`, `aps_multiblock()`, `aps_multistress()`, `aps_stress_fingerprint()`, `aps_stress_severity()`, `aps_early_warning()`, `aps_detection_time()`, `aps_stress_fingerprint_distance()`.

Scientific policies:
- no proprietary HSI raw-file reverse engineering;
- preprocessing provenance is retained;
- nearest-band tolerance is explicit;
- pixels/bands are not experimental replicates;
- Haar DWT energy invariants are tested;
- fusion is aligned by biological keys;
- severity weights/directions are explicit;
- early warning is reference-based, not predictive;
- ML/DL/XAI are deferred to 0.9.0.

Optional backends: prospectr >=0.2.11, hyperSpec >=0.100.3, waveslim >=1.8.5.

Planned: 0.9.0 predictive ML/DL/XAI + grouped/spatial/temporal external validation; 1.0.0 consolidated scientific release.

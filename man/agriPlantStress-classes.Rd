\name{agriPlantStress-classes}
\alias{AgriPlantDesign}
\alias{AgriInstrument}
\alias{AgriProtocol}
\alias{AgriCalibration}
\alias{AgriMeasurement}
\alias{AgriPlantData}
\alias{AgriPlantPlan}
\alias{AgriChlorophyll}
\alias{AgriPAM}
\alias{AgriLightCurve}
\alias{AgriCalibrationModel}
\alias{AgriOJIP}
\alias{AgriJIP}
\alias{AgriGasExchange}
\alias{AgriACi}
\alias{AgriLightResponse}
\alias{AgriPorometry}
\alias{AgriWaterPotential}
\alias{AgriWaterStatus}
\alias{AgriThermal}
\alias{AgriRGB}
\alias{AgriThermalRGB}
\alias{AgriNutrition}
\alias{AgriSufficiency}
\alias{AgriSalinity}
\alias{AgriDRISNorms}
\alias{AgriDRIS}
\alias{AgriDRISBootstrap}
\alias{AgriComposition}
\alias{AgriCNDNorms}
\alias{AgriCND}
\alias{AgriCNDBootstrap}
\alias{AgriDiagnosisComparison}
\alias{AgriSpectrum}
\alias{AgriHSI}
\alias{AgriWaveletFeatures}
\alias{AgriSensorFusion}
\alias{AgriStressFingerprint}
\alias{AgriEarlyWarning}
\title{Core S7 scientific classes}
\description{
Core classes used by agriPlantStress 0.1.0 to preserve experimental design,
instrument identity, acquisition protocols, calibration, measurement provenance,
integrated data, analysis plans, chlorophyll-meter measurements, PAM fluorescence, light curves, optical-index calibration models, complete OJIP traces, and JIP-test results.
}
\details{
The constructors are exported so advanced users and extension packages can
construct compatible objects. In ordinary workflows prefer the public helper
functions \code{aps_design()}, \code{aps_instrument()}, \code{aps_protocol()},
\code{aps_calibration()}, \code{aps_measurement()}, \code{aps_data()}, and
\code{aps_plan()}, which perform additional semantic validation.
}
\examples{
d <- AgriPlantDesign(type = "RCBD", treatments = c("control", "salinity"),
                     experimental_unit = "plant_id")
d@type
inst <- AgriInstrument(type = "pam_fluorometer", profile = "generic_pam")
inst@profile
}
\keyword{classes}

\alias{AgriSplit}
\alias{AgriModel}
\alias{AgriTuning}
\alias{AgriCalibration}
\alias{AgriConformal}
\alias{AgriExplanation}
\alias{AgriModelCard}
\alias{AgriMultiTask}
\alias{AgriProbabilityCalibration}

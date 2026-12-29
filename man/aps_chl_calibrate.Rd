\name{aps_chl_calibrate}
\alias{aps_chl_calibrate}
\alias{aps_chl_predict}
\title{Study-specific calibration of optical chlorophyll indices}
\description{Calibrates an optical index against a measured laboratory response.}
\usage{
aps_chl_calibrate(x, lab_chlorophyll, column = NULL,
  model = c("linear", "quadratic"), response_name = "lab_chlorophyll",
  response_unit = "")

aps_chl_predict(calibration, newdata, column = NULL,
  interval = c("none", "confidence", "prediction"), level = 0.95)
}
\arguments{
\item{x}{AgriChlorophyll.}
\item{lab_chlorophyll}{Laboratory response values or column.}
\item{column}{Optical-index column.}
\item{model}{Linear or quadratic calibration.}
\item{response_name}{Response name.}
\item{response_unit}{Response unit.}
\item{calibration}{AgriCalibrationModel.}
\item{newdata}{New optical-index data.}
\item{interval}{Prediction interval type.}
\item{level}{Interval level.}
}
\value{An \code{AgriCalibrationModel} or predictions.}
\details{Calibration is study-specific and must not be transferred across species, stages, instruments or protocols without external validation.}
\examples{
d <- data.frame(SPAD = c(20, 30, 40, 50), lab = c(1.2, 1.9, 2.6, 3.3))
x <- aps_spad(d)
cal <- aps_chl_calibrate(x, lab_chlorophyll = "lab",
                         response_unit = "mg g-1")
aps_chl_predict(cal, data.frame(SPAD = c(25, 45)))
}
\keyword{methods}

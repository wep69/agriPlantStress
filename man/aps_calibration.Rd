\name{aps_calibration}
\alias{aps_calibration}
\title{Record instrument calibration}
\description{Records calibration evidence without altering raw measurements.}
\usage{
aps_calibration(instrument, date, method, reference = NULL,
  coefficients = NULL, pass = NA, metadata = list())
}
\arguments{
\item{instrument}{AgriInstrument.}
\item{date}{Calibration date.}
\item{method}{Calibration method.}
\item{reference}{Reference material/device.}
\item{coefficients}{Optional coefficients.}
\item{pass}{Pass/fail/NA.}
\item{metadata}{Additional metadata.}
}
\value{An \code{AgriCalibration}.}
\keyword{methods}

\name{aps_calibrate_probability}
\alias{aps_calibrate_probability}
\alias{aps_apply_calibration}
\title{Binary probability calibration}
\description{Fits Platt or isotonic calibration on a separate calibration set.}
\usage{
aps_calibrate_probability(model, data, method = c("platt","isotonic"))
aps_apply_calibration(calibration, prob_positive)
}
\arguments{
\item{model}{Classification AgriModel.}
\item{data}{Independent calibration data.}
\item{method}{Calibration method.}
\item{calibration}{AgriCalibration.}
\item{prob_positive}{Positive-class probability.}
}
\value{AgriProbabilityCalibration or numeric.}
\keyword{methods}

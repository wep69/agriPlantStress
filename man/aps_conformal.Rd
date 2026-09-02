\name{aps_conformal}
\alias{aps_conformal}
\alias{aps_conformal_predict}
\title{Split-conformal prediction}
\description{Implements split-conformal absolute residual intervals and classification sets.}
\usage{
aps_conformal(model, calibration_data, alpha = .1)
aps_conformal_predict(model, conformal, newdata)
}
\arguments{
\item{model}{AgriModel.}
\item{calibration_data}{Independent calibration set.}
\item{alpha}{Miscoverage level.}
\item{conformal}{AgriConformal.}
\item{newdata}{New samples.}
}
\value{AgriConformal or prediction intervals/sets.}
\keyword{methods}

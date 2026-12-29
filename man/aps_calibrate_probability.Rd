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
\examples{
set.seed(1)
d <- data.frame(y = factor(rep(c("no", "yes"), each = 20)),
                x = c(rnorm(20), rnorm(20, 1.5)))
m <- aps_train(d, "y", "x", task = "classification", engine = "glm")
cal <- aps_calibrate_probability(m, d, method = "platt")
aps_apply_calibration(cal, c(0.2, 0.8))
}
\keyword{methods}

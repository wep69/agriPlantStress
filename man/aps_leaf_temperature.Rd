\name{aps_leaf_temperature}
\alias{aps_leaf_temperature}
\alias{aps_delta_t}
\alias{aps_thermal_summary}
\title{Thermal temperature summaries}
\description{Summarises masked thermal temperatures without inventing stress thresholds.}
\usage{
aps_leaf_temperature(x, mask = NULL,
  statistic = c("mean","median","min","max","quantile"),
  probs = 0.5, na.rm = TRUE)
aps_delta_t(Tleaf, Tair)
aps_thermal_summary(x, probs = c(.05,.25,.5,.75,.95))
}
\arguments{
\item{x}{AgriThermal or matrix.}
\item{mask}{Mask.}
\item{statistic}{Summary statistic.}
\item{probs}{Quantile probabilities.}
\item{na.rm}{Remove missing.}
\item{Tleaf}{Leaf/canopy temperature.}
\item{Tair}{Air/reference temperature.}
}
\value{Numeric or data frame.}
\examples{
x <- aps_thermal(matrix(c(27, 28, 29, 30), 2, 2))
aps_leaf_temperature(x)
aps_delta_t(Tleaf = c(28, 30), Tair = 27)
aps_thermal_summary(x)
}
\keyword{methods}

\name{aps_thermal_qc}
\alias{aps_thermal_qc}
\title{Thermal phenotyping quality control}
\description{Flags missing radiometric metadata and broad temperature/mask issues.}
\usage{
aps_thermal_qc(x, require_radiometry = TRUE, expected_range_C = c(-20,80), action = c("flag","error"))
}
\arguments{
\item{x}{AgriThermal.}
\item{require_radiometry}{Require FLIR object parameters.}
\item{expected_range_C}{Broad screening range.}
\item{action}{Flag/error.}
}
\value{aps_qc.}
\keyword{methods}

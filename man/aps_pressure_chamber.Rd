\name{aps_pressure_chamber}
\alias{aps_pressure_chamber}
\title{Pressure-chamber water potential}
\description{Standardizes output to negative MPa after explicit convention.}
\usage{
aps_pressure_chamber(x, psi, tissue = c("leaf","stem"), input = c("negative_water_potential","positive_balancing_pressure"), bagged = NULL, excision_delay_s = NULL, instrument = NULL, protocol = NULL)
}
\arguments{
\item{x}{Data.}
\item{psi}{Potential/pressure.}
\item{tissue}{Leaf/stem.}
\item{input}{Sign convention.}
\item{bagged}{Bagging.}
\item{excision_delay_s}{Delay.}
\item{instrument}{Chamber.}
\item{protocol}{Protocol.}
}
\value{AgriWaterPotential.}
\keyword{methods}

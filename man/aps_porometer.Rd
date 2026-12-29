\name{aps_porometer}
\alias{aps_porometer}
\title{Porometer measurements}
\description{Stores porometer conductance and acquisition context.}
\usage{
aps_porometer(x, gs = "gs", E = NULL, VPD = NULL, Tleaf = NULL, instrument = NULL, protocol = NULL, units = c("mol H2O m-2 s-1", "mmol H2O m-2 s-1"))
}
\arguments{
\item{x}{Data.}
\item{gs}{Conductance.}
\item{E}{Transpiration.}
\item{VPD}{VPD.}
\item{Tleaf}{Leaf temperature.}
\item{instrument}{Porometer.}
\item{protocol}{Protocol.}
\item{units}{Declared conductance unit; mmol values are converted to mol.}
}
\value{AgriPorometry.}
\examples{
d <- head(aps_demo_data("porometer"), 3)
x <- aps_porometer(d, gs = "gs", VPD = "VPD", Tleaf = "Tleaf")
x@data
}
\keyword{methods}

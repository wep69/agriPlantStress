\name{aps_porometer}
\alias{aps_porometer}
\title{Porometer measurements}
\description{Stores porometer conductance and acquisition context.}
\usage{
aps_porometer(x, gs = "gs", E = NULL, VPD = NULL, Tleaf = NULL, instrument = NULL, protocol = NULL, units = "mol H2O m-2 s-1")
}
\arguments{
\item{x}{Data.}
\item{gs}{Conductance.}
\item{E}{Transpiration.}
\item{VPD}{VPD.}
\item{Tleaf}{Leaf temperature.}
\item{instrument}{Porometer.}
\item{protocol}{Protocol.}
\item{units}{Units.}
}
\value{AgriPorometry.}
\keyword{methods}

\name{aps_irga}
\alias{aps_irga}
\alias{aps_gas_exchange}
\alias{aps_wue}
\title{IRGA gas exchange and derived quantities}
\description{Stores canonical gas exchange and transparent ratios.}
\usage{
aps_irga(x, A = "A", gs = "gs", E = "E", Ci = "Ci", Ca = NULL,
  Tleaf = NULL, VPD = NULL, PPFD = NULL, RH = NULL, Patm = NULL,
  instrument = NULL, protocol = NULL, derive = c("WUE","iWUE","CiCa"),
  provenance = NULL)
aps_gas_exchange(x, derive = c("WUE","iWUE","CiCa"))
aps_wue(x, type = c("both","instantaneous","intrinsic"))
}
\arguments{
\item{x}{Gas-exchange data/object.}
\item{A}{Assimilation.}
\item{gs}{Stomatal conductance.}
\item{E}{Transpiration.}
\item{Ci}{Intercellular CO2.}
\item{Ca}{Ambient CO2.}
\item{Tleaf}{Leaf temperature.}
\item{VPD}{VPD.}
\item{PPFD}{Photon flux.}
\item{RH}{RH.}
\item{Patm}{Atmospheric pressure.}
\item{instrument}{IRGA.}
\item{protocol}{Protocol.}
\item{derive}{Derived quantities.}
\item{provenance}{Provenance.}
\item{type}{WUE type.}
}
\value{AgriGasExchange/data.frame/numeric.}
\details{WUE=A/E; iWUE=A/gs. Report units explicitly.}
\examples{
d <- head(aps_demo_data("irga_spot"), 3)
x <- aps_irga(d, A = "A", gs = "gs", E = "E", Ci = "Ci", Ca = "Ca",
              Tleaf = "Tleaf", VPD = "VPD", PPFD = "PPFD")
x@data[, c("A", "WUE", "iWUE", "CiCa")]
aps_wue(x)
aps_gas_exchange(x)
}
\keyword{methods}

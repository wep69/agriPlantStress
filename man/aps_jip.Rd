\name{aps_jip}
\alias{aps_jip}
\alias{aps_pi_abs}
\title{Calculate JIP-test parameters}
\description{Calculates standard JIP-test yields, efficiencies, reaction-centre fluxes and performance indices.}
\usage{
aps_jip(x, method = c("strasser2004"),
  extraction = c("nearest", "linear_log"), ...)

aps_pi_abs(x)
}
\arguments{
\item{x}{AgriOJIP, AgriJIP, or summary data frame as appropriate.}
\item{method}{JIP-test formula set.}
\item{extraction}{OJIP step extraction method.}
\item{...}{Arguments passed to aps_ojip_steps().}
}
\value{An \code{AgriJIP} or numeric PIabs.}
\details{Mo is based on F300/K: 4*(F300-Fo)/(Fm-Fo). Parameters requiring F300 are returned unavailable rather than guessed when the required information is missing.}
\keyword{methods}

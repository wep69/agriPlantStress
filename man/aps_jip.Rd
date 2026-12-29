\name{aps_jip}
\alias{aps_jip}
\alias{aps_pi_abs}
\title{Calculate JIP-test parameters}
\description{Calculates standard JIP-test yields, efficiencies, reaction-centre fluxes and performance indices.}
\usage{
aps_jip(x, method = c("strasser2004"),
  extraction = c("nearest", "linear_log"), area_unit = c("ms", "us"), ...)

aps_pi_abs(x)
}
\arguments{
\item{x}{AgriOJIP, AgriJIP, or summary data frame as appropriate.}
\item{method}{JIP-test formula set.}
\item{extraction}{OJIP step extraction method.}
\item{area_unit}{Unit of summary \code{Area}: ms (default, JIP convention) or us. Sm is reported in ms.}
\item{...}{Arguments passed to aps_ojip_steps().}
}
\value{An \code{AgriJIP} or numeric PIabs.}
\details{Mo is the initial slope per ms, (F300-Fo)/(Fm-Fo) divided by the O-to-K interval in ms (classic factor 4 when O/K times are not supplied). Fv/Fm outside [0,1] is flagged in \code{jip_valid}. Parameters requiring F300 are returned unavailable rather than guessed when the required information is missing.}
\examples{
s <- head(aps_demo_data("ojip_summary"), 3)
j <- aps_jip(s)
j@parameters
aps_pi_abs(j)
}
\keyword{methods}

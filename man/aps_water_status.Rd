\name{aps_water_status}
\alias{aps_water_status}
\alias{aps_water_qc}
\title{Integrated water-status evidence}
\description{Integrates separate evidence without a universal stress score.}
\usage{
aps_water_status(psi = NULL, rwc = NULL, gs = NULL, E = NULL, VPD = NULL, Tleaf = NULL, data = NULL)
aps_water_qc(x, action = c("flag","error"))
}
\arguments{
\item{psi}{Water potential.}
\item{rwc}{RWC.}
\item{gs}{Conductance.}
\item{E}{Transpiration.}
\item{VPD}{VPD.}
\item{Tleaf}{Temperature.}
\item{data}{Data frame.}
\item{x}{Water object.}
\item{action}{Flag/error.}
}
\value{AgriWaterStatus or aps_qc.}
\examples{
w <- aps_water_status(psi = c(-0.4, -1.2), rwc = c(92, 78),
                      gs = c(0.25, 0.08), E = c(4, 1.5),
                      VPD = c(1.2, 2.0), Tleaf = c(27, 31))
w@data
aps_water_qc(w)
}
\keyword{methods}

\name{aps_doctor}
\alias{aps_doctor}
\title{Diagnose local package environment}
\description{Checks core requirements, assets, instrument profiles, and optional packages.}
\usage{
aps_doctor(backends = TRUE, instruments = TRUE, optional = TRUE)
}
\arguments{
\item{backends}{Check specialist-backend status.}
\item{instruments}{Check instrument registry.}
\item{optional}{Check optional packages.}
}
\value{An object of class \code{aps_doctor}.}
\examples{
aps_doctor(backends = FALSE, instruments = TRUE, optional = FALSE)
}
\keyword{methods}

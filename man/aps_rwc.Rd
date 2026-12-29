\name{aps_rwc}
\alias{aps_rwc}
\title{Relative water content}
\description{RWC=(fresh-dry)/(turgid-dry).}
\usage{
aps_rwc(fresh, turgid, dry, percent = TRUE)
}
\arguments{
\item{fresh}{Fresh mass.}
\item{turgid}{Turgid mass.}
\item{dry}{Dry mass.}
\item{percent}{Return percent.}
}
\value{Numeric.}
\examples{
aps_rwc(fresh = c(10, 9), turgid = c(12, 11), dry = c(2, 2))
}
\keyword{methods}

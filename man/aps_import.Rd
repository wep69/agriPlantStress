\name{aps_import}
\alias{aps_import}
\title{Import instrument data}
\description{Imports common tabular formats and records file provenance and MD5.}
\usage{
aps_import(path, profile, instrument = NULL, mapping = NULL, ...)
}
\arguments{
\item{path}{Input path.}
\item{profile}{Registered profile.}
\item{instrument}{Optional AgriInstrument.}
\item{mapping}{Named canonical-to-source column mapping.}
\item{...}{Reader arguments.}
}
\value{An \code{AgriMeasurement}.}
\keyword{methods}

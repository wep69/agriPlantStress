\name{aps_read_clorofilog}
\alias{aps_read_clorofilog}
\title{Import Falker clorofiLOG data}
\description{Conservatively imports Falker clorofiLOG data with provenance.}
\usage{
aps_read_clorofilog(path, model = c("CFL2060", "CFL1030"),
  mapping = NULL, ...)
}
\arguments{
\item{path}{Input CSV/TSV/TXT or optional Excel file.}
\item{model}{Falker clorofiLOG model.}
\item{mapping}{Optional canonical-to-source column mapping.}
\item{...}{Reader arguments.}
}
\value{An \code{AgriChlorophyll}.}
\details{Supported semantic fields include total ICF, ICF-a, ICF-b, GPS coordinates, point identifiers and timestamps. The proprietary ICF algorithm is not reconstructed.}
\keyword{methods}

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
\examples{
f <- tempfile(fileext = ".csv")
writeLines(c("ID,TOTAL,CL A,CL B", "1,40,25,15", "2,41,26,15"), f)
x <- aps_read_clorofilog(f)
x@data
}
\keyword{methods}

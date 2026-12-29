\name{aps_read_licor}
\alias{aps_read_licor}
\title{Import LI-COR gas-exchange files}
\description{Imports LI-6800/LI-6400 data while preserving provenance.}
\usage{
aps_read_licor(path, model = c("auto","LI6800","LI6400"), backend = c("internal","gasanalyzer"), mapping = NULL, recalculate = FALSE, ...)
}
\arguments{
\item{path}{File.}
\item{model}{Instrument model.}
\item{backend}{Import backend.}
\item{mapping}{Explicit column mapping.}
\item{recalculate}{Recalculate in gasanalyzer mode.}
\item{...}{Reader arguments.}
}
\value{AgriGasExchange.}
\examples{
f <- tempfile(fileext = ".csv")
writeLines(c("A,gs,E,Ci,CO2_s", "10,0.2,3,280,400"), f)
x <- aps_read_licor(f, model = "LI6800")
x@data[, c("A", "E", "WUE")]
}
\keyword{methods}

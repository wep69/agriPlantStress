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
\keyword{methods}

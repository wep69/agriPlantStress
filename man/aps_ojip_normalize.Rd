\name{aps_ojip_normalize}
\alias{aps_ojip_normalize}
\title{Normalize complete OJIP transients}
\description{Adds OP, OJ, OI or JP double/single normalization while preserving raw fluorescence.}
\usage{
aps_ojip_normalize(x, basis = c("OP", "OJ", "OI", "JP"),
  extraction = c("nearest", "linear_log"))
}
\arguments{
\item{x}{AgriOJIP.}
\item{basis}{Normalization basis.}
\item{extraction}{Step extraction method.}
}
\value{A long data frame.}
\keyword{methods}

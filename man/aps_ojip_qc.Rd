\name{aps_ojip_qc}
\alias{aps_ojip_qc}
\title{Quality control for complete OJIP traces}
\description{Flags timing, coverage, fluorescence-order and mathematical problems without deleting traces.}
\usage{
aps_ojip_qc(x, require_k = TRUE, require_i = TRUE,
  action = c("flag", "error"))
}
\arguments{
\item{x}{AgriOJIP.}
\item{require_k}{Require K-region temporal coverage.}
\item{require_i}{Require I-region temporal coverage.}
\item{action}{Flag or stop.}
}
\value{An \code{aps_qc}.}
\keyword{methods}

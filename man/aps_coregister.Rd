\name{aps_coregister}
\alias{aps_coregister}
\title{Pair RGB and thermal scenes}
\description{Pairs RGB and thermal scenes while preserving registration provenance.}
\usage{
aps_coregister(thermal, rgb, method = c("identity","manual"), transform = NULL, note = NULL)
}
\arguments{
\item{thermal}{AgriThermal.}
\item{rgb}{AgriRGB.}
\item{method}{Registration method.}
\item{transform}{Optional 3x3 manual transform metadata.}
\item{note}{Registration note.}
}
\value{AgriThermalRGB.}
\details{Automatic computer-vision registration is deliberately deferred. Manual transforms are stored but not silently applied.}
\keyword{methods}

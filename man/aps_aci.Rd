\name{aps_aci}
\alias{aps_aci}
\title{Analyse A-Ci curves}
\description{Uses descriptive summaries or mature optional biochemical backends.}
\usage{
aps_aci(x, group = NULL, backend = c("descriptive","plantecophys","photosynthesis"), fit_tpu = TRUE, ...)
}
\arguments{
\item{x}{Gas-exchange data.}
\item{group}{Curve grouping.}
\item{backend}{Backend.}
\item{fit_tpu}{Fit TPU if supported.}
\item{...}{Backend arguments.}
}
\value{AgriACi.}
\details{Descriptive slopes are never relabelled Vcmax/Jmax.}
\keyword{methods}

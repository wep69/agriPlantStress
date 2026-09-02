\name{aps_dris_bootstrap}
\alias{aps_dris_bootstrap}
\title{Bootstrap DRIS reference uncertainty}
\description{Bootstraps the reference population to obtain index intervals and probability of being the most-negative nutrient.}
\usage{
aps_dris_bootstrap(norms, newdata, id = NULL,
  method = c("jones","beaufils","elwali_gascho"),
  B = 200L, conf = .95, seed = 123)
}
\arguments{
\item{norms}{AgriDRISNorms with reference data.}
\item{newdata}{Diagnostic samples.}
\item{id}{Sample ID.}
\item{method}{DRIS formula.}
\item{B}{Bootstrap replicates.}
\item{conf}{Confidence level.}
\item{seed}{Random seed.}
}
\value{AgriDRISBootstrap.}
\details{This quantifies reference-sample uncertainty only; it is not a complete uncertainty model.}
\keyword{methods}

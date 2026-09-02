\name{aps_cnd_bootstrap}
\alias{aps_cnd_bootstrap}
\title{Bootstrap CND reference uncertainty}
\description{Bootstraps reference clr norms, nutrient rankings and CND distance uncertainty.}
\usage{
aps_cnd_bootstrap(norms, newdata, id = NULL, B = 200L,
  conf = .95, seed = 123)
}
\arguments{
\item{norms}{AgriCNDNorms.}
\item{newdata}{AgriComposition.}
\item{id}{Sample ID.}
\item{B}{Bootstrap replicates.}
\item{conf}{Confidence level.}
\item{seed}{Random seed.}
}
\value{AgriCNDBootstrap.}
\keyword{methods}

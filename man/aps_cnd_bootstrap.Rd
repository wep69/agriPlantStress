\name{aps_cnd_bootstrap}
\alias{aps_cnd_bootstrap}
\title{Bootstrap CND reference uncertainty}
\description{Bootstraps reference clr norms, nutrient rankings and CND distance uncertainty.}
\usage{
aps_cnd_bootstrap(norms, newdata, id = NULL, B = 200L,
  conf = .95, seed = 123, cluster = NULL, strata = NULL,
  interval_method = c("percentile", "basic", "bca"))
}
\arguments{
\item{norms}{AgriCNDNorms.}
\item{newdata}{AgriComposition.}
\item{id}{Sample ID.}
\item{B}{Bootstrap replicates.}
\item{conf}{Confidence level.}
\item{seed}{Random seed.}
\item{cluster}{Optional column name in the reference data identifying
clusters (plots/blocks/plants) resampled whole; default resamples rows
i.i.d. (historical behaviour). Fewer than 10 clusters warns.}
\item{strata}{Optional column name in the reference data; resampling
is performed within strata (clusters must be nested in strata).}
\item{interval_method}{Percentile (default), basic or BCa (jackknife
over the declared resampling units, declared percentile fallback when
not estimable). The resampling unit, cluster/strata, method, B, failed
replicates and MCSE are recorded in the object.}
}
\value{AgriCNDBootstrap.}
\examples{
d <- aps_demo_data("cnd_macro")[1:90, ]
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K", "Ca", "Mg", "S"), units = "\%")
norms <- aps_cnd_norms(comp, yield = "yield_t_ha")
b <- aps_cnd_bootstrap(norms, comp, B = 10, seed = 1)
head(b@intervals)
}
\keyword{methods}

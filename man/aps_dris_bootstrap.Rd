\name{aps_dris_bootstrap}
\alias{aps_dris_bootstrap}
\title{Bootstrap DRIS reference uncertainty}
\description{Bootstraps the reference population to obtain index intervals and probability of being the most-negative nutrient.}
\usage{
aps_dris_bootstrap(norms, newdata, id = NULL,
  method = c("jones","beaufils","elwali_gascho"),
  B = 200L, conf = .95, seed = 123, cluster = NULL, strata = NULL,
  interval_method = c("percentile", "basic", "bca"))
}
\arguments{
\item{norms}{AgriDRISNorms with reference data.}
\item{newdata}{Diagnostic samples.}
\item{id}{Sample ID.}
\item{method}{DRIS formula.}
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
\value{AgriDRISBootstrap.}
\details{This quantifies reference-sample uncertainty only; it is not a complete uncertainty model.}
\examples{
set.seed(1)
d <- data.frame(sample_id = 1:40, yield = rnorm(40, 5, 1),
                N = rnorm(40, 3, 0.3), P = rnorm(40, 0.3, 0.05),
                K = rnorm(40, 2, 0.3))
norms <- aps_dris_norms(d, c("N", "P", "K"), yield = "yield")
b <- aps_dris_bootstrap(norms, d[1:3, ], id = "sample_id", B = 20, seed = 1)
head(b@intervals)
}
\keyword{methods}

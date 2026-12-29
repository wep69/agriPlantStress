\name{aps_cnd_indices}
\alias{aps_cnd_indices}
\alias{aps_cnd_distance}
\alias{aps_cnd_status}
\title{CND indices, CND-r2 and Mahalanobis distance}
\description{Standardizes clr coordinates against reference norms and calculates CND imbalance.}
\usage{
aps_cnd_indices(x, norms, id = NULL)
aps_cnd_distance(x, type = c("r2_all","r2_nutrients","euclidean","mahalanobis"))
aps_cnd_status(x, balanced_band = 0, include_residual = FALSE)
}
\arguments{
\item{x}{AgriComposition or AgriCND as appropriate.}
\item{norms}{AgriCNDNorms.}
\item{id}{Sample ID.}
\item{type}{Distance type.}
\item{balanced_band}{Near-balance band.}
\item{include_residual}{Include residual status.}
}
\value{AgriCND or data frame.}
\details{CND-r2-all sums squared indices including the residual. Mahalanobis D2 is computed in ilr space.}
\examples{
d <- aps_demo_data("cnd_macro")[1:120, ]
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K", "Ca", "Mg", "S"), units = "\%")
norms <- aps_cnd_norms(comp, yield = "yield_t_ha")
idx <- aps_cnd_indices(comp, norms, id = "sample_id")
head(idx@indices)
head(aps_cnd_distance(idx))
head(aps_cnd_status(idx))
}
\keyword{methods}

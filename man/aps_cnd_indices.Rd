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
\keyword{methods}

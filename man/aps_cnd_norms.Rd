\name{aps_cnd_norms}
\alias{aps_cnd_norms}
\title{Construct CND reference norms}
\description{Stores clr means/SDs and ilr covariance for the reference population.}
\usage{
aps_cnd_norms(x, yield = NULL, reference = NULL,
  reference_quantile = .75, basis_method = c("helmert","pivot"),
  min_reference = 10L)
}
\arguments{
\item{x}{AgriComposition.}
\item{yield}{Yield/productivity.}
\item{reference}{Explicit reference mask.}
\item{reference_quantile}{High-yield quantile.}
\item{basis_method}{ILR basis method.}
\item{min_reference}{Minimum reference size.}
}
\value{AgriCNDNorms.}
\details{The residual component is retained in the simplex.}
\keyword{methods}

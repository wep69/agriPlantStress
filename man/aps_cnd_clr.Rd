\name{aps_cnd_clr}
\alias{aps_cnd_clr}
\alias{aps_cnd_alr}
\alias{aps_cnd_basis}
\alias{aps_cnd_ilr}
\alias{aps_cnd_inverse_ilr}
\title{Compositional log-ratio transformations}
\description{Implements clr, alr and orthonormal ilr transformations.}
\usage{
aps_cnd_clr(x)
aps_cnd_alr(x, denominator = NULL)
aps_cnd_basis(parts, method = c("helmert","pivot","custom"), custom = NULL)
aps_cnd_ilr(x, basis = NULL, method = c("helmert","pivot"))
aps_cnd_inverse_ilr(z, basis, total = 100)
}
\arguments{
\item{x}{AgriComposition or positive matrix.}
\item{denominator}{ALR denominator.}
\item{parts}{Part names/composition.}
\item{method}{Basis method.}
\item{custom}{Custom orthonormal basis.}
\item{basis}{ILR basis.}
\item{z}{ILR coordinates.}
\item{total}{Closure total.}
}
\value{Numeric matrix/basis.}
\details{CLR rows sum to zero and are singular; ILR provides D-1 Euclidean coordinates.}
\examples{
d <- data.frame(N = c(3, 2.8), P = c(0.3, 0.25), K = c(2, 1.8))
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K"), units = "\%")
aps_cnd_clr(comp)
aps_cnd_alr(comp)
basis <- aps_cnd_basis(comp@parts)
z <- aps_cnd_ilr(comp, basis = basis)
aps_cnd_inverse_ilr(z, basis)
}
\keyword{methods}

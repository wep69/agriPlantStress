\name{aps_cnd_validate}
\alias{aps_cnd_validate}
\alias{aps_cnd_pca}
\alias{aps_compare_compositions}
\title{CND validation, compositional PCA and differential checks}
\description{Checks closure/clr invariants, performs PCA in ilr coordinates, and optionally compares clr with compositions.}
\usage{
aps_cnd_validate(x, tolerance = 1e-10, action = c("flag","error"))
aps_cnd_pca(x, basis = NULL, center = TRUE, scale. = FALSE)
aps_compare_compositions(x, tolerance = 1e-10)
}
\arguments{
\item{x}{AgriComposition.}
\item{tolerance}{Numerical tolerance.}
\item{action}{QC action.}
\item{basis}{ILR basis.}
\item{center}{PCA centering.}
\item{scale.}{PCA scaling.}
}
\value{aps_qc, aps_cnd_pca list, or validation data frame.}
\examples{
d <- data.frame(N = c(3, 2.8, 3.2), P = c(0.3, 0.25, 0.35),
                K = c(2, 1.8, 2.2))
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K"), units = "\%")
aps_cnd_validate(comp)
aps_cnd_pca(comp)
## Optional compositions backend (Suggests):
if (requireNamespace("compositions", quietly = TRUE)) {
  aps_compare_compositions(comp)
}
}
\keyword{methods}

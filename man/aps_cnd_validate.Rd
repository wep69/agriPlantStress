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
\keyword{methods}

\name{aps_indices}
\alias{aps_indices}
\title{Transparent vegetation and stress spectral indices}
\description{Calculates formula-based indices with explicit nearest-band matching.}
\usage{
aps_indices(x, indices = c("NDVI","NDRE","PRI","WBI","PSRI","CRI1"), tolerance_nm = 12)
}
\arguments{
\item{x}{AgriSpectrum or AgriHSI.}
\item{indices}{Requested indices.}
\item{tolerance_nm}{Maximum nearest-band wavelength error.}
}
\value{Data frame for spectra or named list of matrices for HSI.}
\keyword{methods}

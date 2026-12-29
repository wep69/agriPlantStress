\name{aps_indices}
\alias{aps_indices}
\title{Transparent vegetation and stress spectral indices}
\description{Calculates formula-based indices on reflectance spectra, linearly interpolating to target wavelengths.}
\usage{
aps_indices(x, indices = c("NDVI","NDRE","PRI","WBI","PSRI","CRI1"), tolerance_nm = 12, allow_transformed = FALSE)
}
\arguments{
\item{x}{AgriSpectrum or AgriHSI.}
\item{indices}{Requested indices.}
\item{tolerance_nm}{Maximum distance from a target wavelength to the nearest observed band.}
\item{allow_transformed}{Allow indices on non-reflectance (e.g. SNV) spectra; declared sensitivity checks only.}
}
\value{Data frame for spectra or named list of matrices for HSI.}
\examples{
d <- aps_demo_data("spectra")
d <- d[d$sample_id \%in\% unique(d$sample_id)[1:2], ]
x <- aps_spectrum(d, id = "sample_id")
aps_indices(x, indices = c("NDVI", "NDRE", "PRI"))
}
\keyword{methods}

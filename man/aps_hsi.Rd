\name{aps_hsi}
\alias{aps_hsi}
\alias{aps_read_envi}
\alias{aps_hsi_spectrum}
\title{Hyperspectral cubes and ENVI exports}
\description{Reads/represents hyperspectral imagery.}
\usage{
aps_hsi(cube, wavelengths, mask = NULL, instrument = NULL, protocol = NULL, spatial = list(), provenance = NULL)
aps_read_envi(hdr, data_file = NULL, mask = NULL, instrument = NULL, protocol = NULL)
aps_hsi_spectrum(x, mask = NULL, statistic = c("mean","median"))
}
\arguments{
\item{cube}{Lines x samples x bands numeric array.}
\item{wavelengths}{Band wavelengths.}
\item{mask}{Spatial mask.}
\item{instrument}{Hyperspectral instrument.}
\item{protocol}{Protocol.}
\item{spatial}{Spatial metadata.}
\item{provenance}{Provenance.}
\item{hdr}{ENVI header.}
\item{data_file}{ENVI binary.}
\item{x}{AgriHSI.}
\item{statistic}{ROI spectral statistic.}
}
\value{AgriHSI or AgriSpectrum.}
\details{ENVI support is intentionally constrained to Standard BIL/BIP/BSQ data types 4, 5 and 12; proprietary vendor raw formats are not decoded.}
\examples{
cube <- array(runif(4 * 5 * 6), dim = c(4, 5, 6))
x <- aps_hsi(cube, wavelengths = seq(450, 700, length.out = 6))
aps_hsi_spectrum(x)
hdr <- file.path(aps_demo_path("hsi"), "aps_demo_hsi_control.hdr")
demo <- aps_read_envi(hdr)
dim(demo@cube)
}
\keyword{methods}

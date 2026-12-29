\name{aps_spectrum}
\alias{aps_spectrum}
\alias{aps_spectral_preprocess}
\alias{aps_spectral_resample}
\alias{aps_spectral_qc}
\alias{aps_as_hyperSpec}
\title{Spectral objects and preprocessing}
\description{Stores spectra and transparent preprocessing provenance.}
\usage{
aps_spectrum(x, wavelengths = NULL, id = NULL, wavelength = "wavelength_nm", value = "reflectance", sample_data = NULL, value_type = "reflectance", wavelength_unit = "nm", instrument = NULL, protocol = NULL, provenance = NULL)
aps_spectral_preprocess(x, method = c("snv","msc","center","scale","sgolay"), reference = NULL, deriv = 0L, poly_order = 2L, window = 11L)
aps_spectral_resample(x, wavelengths)
aps_spectral_qc(x, reflectance_range = c(0,1.5), spacing_cv_max = .05, action = c("flag","error"))
aps_as_hyperSpec(x)
}
\arguments{
\item{x}{Spectral object/data.}
\item{wavelengths}{Wavelength vector.}
\item{id}{Long-format sample ID.}
\item{wavelength}{Wavelength column.}
\item{value}{Spectral value column.}
\item{sample_data}{One row per spectrum.}
\item{value_type}{Reflectance/other signal label.}
\item{wavelength_unit}{Wavelength unit.}
\item{instrument}{Instrument.}
\item{protocol}{Protocol.}
\item{provenance}{Provenance.}
\item{method}{Preprocessing method.}
\item{reference}{MSC reference spectrum.}
\item{deriv}{Savitzky-Golay derivative.}
\item{poly_order}{Polynomial order.}
\item{window}{Odd window.}
\item{reflectance_range}{QC screening range.}
\item{spacing_cv_max}{Spacing CV flag.}
\item{action}{QC action.}
}
\value{AgriSpectrum, aps_qc, or hyperSpec.}
\details{Savitzky-Golay requires optional prospectr; hyperSpec conversion requires optional hyperSpec.}
\examples{
d <- aps_demo_data("spectra")
d <- d[d$sample_id \%in\% unique(d$sample_id)[1:2], ]
x <- aps_spectrum(d, id = "sample_id")
dim(x@spectra)
aps_spectral_qc(x)
snv <- aps_spectral_preprocess(x, method = "snv")
dim(snv@spectra)
rs <- aps_spectral_resample(x, wavelengths = seq(450, 900, by = 50))
rs@wavelengths
## Optional hyperSpec backend (Suggests):
if (requireNamespace("hyperSpec", quietly = TRUE)) {
  aps_as_hyperSpec(x)
}
}
\keyword{methods}

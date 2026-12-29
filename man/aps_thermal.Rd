\name{aps_thermal}
\alias{aps_thermal}
\alias{aps_read_flir}
\title{Radiometric thermal phenotyping}
\description{Stores radiometric temperature matrices and acquisition parameters.}
\usage{
aps_thermal(temperature, mask = NULL, emissivity = NULL,
  reflected_temp_C = NULL, atmospheric_temp_C = NULL,
  relative_humidity_pct = NULL, distance_m = NULL,
  instrument = NULL, protocol = NULL, scene = list(), provenance = NULL)

aps_read_flir(path, metadata = NULL, mask = NULL, instrument = NULL,
  protocol = NULL, ...)
}
\arguments{
\item{temperature}{Numeric degC matrix.}
\item{mask}{Logical plant/canopy mask.}
\item{emissivity}{Emissivity.}
\item{reflected_temp_C}{Reflected apparent temperature.}
\item{atmospheric_temp_C}{Atmospheric temperature.}
\item{relative_humidity_pct}{Relative humidity.}
\item{distance_m}{Distance.}
\item{instrument}{Thermal camera.}
\item{protocol}{Protocol.}
\item{scene}{Scene metadata.}
\item{provenance}{Provenance.}
\item{path}{Radiometric temperature export.}
\item{metadata}{Radiometry metadata.}
\item{...}{Reader arguments.}
}
\value{AgriThermal.}
\details{Raw proprietary FLIR radiometric JPEG counts are not decoded by this release.}
\examples{
x <- aps_thermal(matrix(c(27, 28, 29, 30), 2, 2), emissivity = 0.97,
                 reflected_temp_C = 26)
x@temperature
f <- tempfile(fileext = ".csv")
writeLines(c("20,21", "22,23"), f)
aps_read_flir(f)@temperature
}
\keyword{methods}

\name{aps_chlorophyll}
\alias{aps_chlorophyll}
\alias{aps_spad}
\alias{aps_clorofilog}
\title{Construct chlorophyll-meter index objects}
\description{Constructs optical chlorophyll-index objects while retaining instrument and protocol identity.}
\usage{
aps_chlorophyll(x, value, index = "custom", instrument = NULL,
  protocol = NULL, reference = NULL, derived = FALSE, metadata = list())

aps_spad(x, value = "SPAD", instrument = NULL, protocol = NULL,
  reference = NULL)

aps_clorofilog(x, total = "ICF_total", chlorophyll_a = NULL,
  chlorophyll_b = NULL, instrument = NULL, protocol = NULL,
  model = c("CFL2060", "CFL1030"), reference = NULL)
}
\arguments{
\item{x}{A data frame or AgriMeasurement.}
\item{value}{Index-value columns.}
\item{index}{Index labels.}
\item{instrument}{Optional chlorophyll-meter instrument.}
\item{protocol}{Optional acquisition protocol.}
\item{reference}{Optional reference.}
\item{derived}{Whether values were derived.}
\item{metadata}{Additional metadata.}
\item{total}{Total ICF column.}
\item{chlorophyll_a}{Optional ICF-a column.}
\item{chlorophyll_b}{Optional ICF-b column.}
\item{model}{Falker clorofiLOG model.}
}
\value{An \code{AgriChlorophyll}.}
\details{ICF and SPAD are dimensionless optical indices. They must not be interpreted as absolute pigment or nutrient concentration without study-specific calibration.}
\examples{
aps_spad(data.frame(SPAD = c(30, 35)))
aps_clorofilog(data.frame(ICF_total = c(40, 41), ICF_a = c(25, 26),
                          ICF_b = c(15, 15)))
aps_chlorophyll(data.frame(index = c(0.5, 0.6)), value = "index",
                index = "custom")
}
\keyword{methods}

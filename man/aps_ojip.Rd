\name{aps_ojip}
\alias{aps_ojip}
\title{Construct complete OJIP fluorescence traces}
\description{Stores the complete fast chlorophyll-a fluorescence transient with trace identity and acquisition metadata.}
\usage{
aps_ojip(x, time = "time_us", fluorescence = "fluorescence",
  id = "sample_id", treatment = NULL, time_unit = c("us", "ms", "s"),
  instrument = NULL, protocol = NULL, step_definition = NULL,
  provenance = NULL)
}
\arguments{
\item{x}{Long data frame or AgriMeasurement.}
\item{time}{Time column.}
\item{fluorescence}{Fluorescence column.}
\item{id}{Trace identifier column.}
\item{treatment}{Optional treatment column.}
\item{time_unit}{Time unit.}
\item{instrument}{Optional OJIP fluorometer.}
\item{protocol}{Optional protocol.}
\item{step_definition}{Optional canonical-step definition.}
\item{provenance}{Optional provenance.}
}
\value{An \code{AgriOJIP}.}
\details{Original times and fluorescence values are preserved. A canonical microsecond time column is added internally.}
\examples{
d <- aps_demo_data("ojip")
d <- d[d$sample_id == d$sample_id[1], ]
names(d)[names(d) == "fluorescence_a.u."] <- "fluorescence"
x <- aps_ojip(d, time = "time_us", fluorescence = "fluorescence",
              id = "sample_id", treatment = "treatment")
head(x@data)
}
\keyword{methods}

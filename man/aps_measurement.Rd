\name{aps_measurement}
\alias{aps_measurement}
\title{Construct an instrument-linked measurement}
\description{Links measurements to instrument, protocol, subjects, units, and provenance.}
\usage{
aps_measurement(data, instrument, protocol, unit = NULL, timestamp = NULL,
  subject_id = NULL, derived = FALSE, provenance = NULL)
}
\arguments{
\item{data}{Measurement data frame.}
\item{instrument}{AgriInstrument.}
\item{protocol}{AgriProtocol.}
\item{unit}{Unit metadata.}
\item{timestamp}{Timestamp vector or column name.}
\item{subject_id}{Subject vector or column name.}
\item{derived}{Whether values are derived.}
\item{provenance}{Optional provenance.}
}
\value{An \code{AgriMeasurement}.}
\examples{
inst <- aps_instrument("pam_fluorometer", profile = "generic_pam")
prot <- aps_protocol(inst, protocol_id = "pam_01",
                     settings = list(dark_adapt_min = 30))
m <- aps_measurement(data.frame(FvFm = c(0.80, 0.72)), inst, prot)
m@data
}
\keyword{methods}

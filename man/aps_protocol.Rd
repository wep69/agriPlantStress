\name{aps_protocol}
\alias{aps_protocol}
\title{Define an acquisition protocol}
\description{Stores acquisition settings separately from the instrument identity.}
\usage{
aps_protocol(instrument, protocol_id, settings = list(), adaptation = NULL,
  operator = "", metadata = list())
}
\arguments{
\item{instrument}{AgriInstrument.}
\item{protocol_id}{Stable protocol identifier.}
\item{settings}{Settings list.}
\item{adaptation}{Optional adaptation information.}
\item{operator}{Operator identifier.}
\item{metadata}{Additional metadata.}
}
\value{An \code{AgriProtocol}.}
\examples{
inst <- aps_instrument("pam_fluorometer", profile = "generic_pam")
prot <- aps_protocol(inst, protocol_id = "pam_01",
                     settings = list(dark_adapt_min = 30))
prot@settings
}
\keyword{methods}

\name{aps_instrument}
\alias{aps_instrument}
\title{Register an instrument}
\description{Registers instrument identity and a stable semantic profile.}
\usage{
aps_instrument(type, manufacturer = "", model = "", serial = "",
  firmware = "", calibration_date = NULL, metadata = list(), profile = NULL)
}
\arguments{
\item{type}{Registered instrument type.}
\item{manufacturer}{Manufacturer.}
\item{model}{Model.}
\item{serial}{Serial number.}
\item{firmware}{Firmware.}
\item{calibration_date}{Optional calibration date.}
\item{metadata}{Additional metadata.}
\item{profile}{Optional profile override.}
}
\value{An \code{AgriInstrument}.}
\examples{
inst <- aps_instrument("pam_fluorometer", manufacturer = "demo",
                       model = "PAM-1", profile = "generic_pam")
inst@profile
}
\keyword{methods}

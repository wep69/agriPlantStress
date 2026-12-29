\name{aps_cwsi}
\alias{aps_cwsi}
\title{Empirical crop water stress index}
\description{Calculates (Tcanopy-Twet)/(Tdry-Twet).}
\usage{
aps_cwsi(Tcanopy, Twet, Tdry, clamp = FALSE)
}
\arguments{
\item{Tcanopy}{Canopy temperature.}
\item{Twet}{Wet reference temperature.}
\item{Tdry}{Dry reference temperature.}
\item{clamp}{Clamp to [0,1].}
}
\value{Numeric CWSI.}
\details{Wet and dry references must be supplied explicitly; the package does not manufacture a non-water-stressed baseline.}
\examples{
aps_cwsi(Tcanopy = c(28, 31), Twet = 25, Tdry = 35)
}
\keyword{methods}

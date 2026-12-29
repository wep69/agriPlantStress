\name{aps_light_response}
\alias{aps_light_response}
\title{Analyse assimilation-light response curves}
\description{Fits an internal non-rectangular hyperbola or delegates to photosynthesis.}
\usage{
aps_light_response(x, group = NULL, backend = c("internal","photosynthesis"), ...)
}
\arguments{
\item{x}{Gas-exchange data.}
\item{group}{Curve grouping.}
\item{backend}{Backend.}
\item{...}{Backend arguments.}
}
\value{AgriLightResponse.}
\examples{
d <- aps_demo_data("light_curve")
d <- d[d$curve_id == d$curve_id[1], ]
x <- aps_irga(d, A = "A", gs = "gs", E = "E", Ci = "Ci", Ca = "Ca",
              Tleaf = "Tleaf", PPFD = "PPFD")
fit <- aps_light_response(x)
fit@parameters
}
\keyword{methods}

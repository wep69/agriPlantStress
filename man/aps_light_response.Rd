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
\keyword{methods}

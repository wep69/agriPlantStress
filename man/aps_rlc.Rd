\name{aps_rlc}
\alias{aps_rlc}
\title{Rapid light curves}
\description{Fits or summarises rapid light curves with convergence metadata.}
\usage{
aps_rlc(x, PAR = "PAR", ETR = "ETR", group = NULL,
  model = c("webb", "descriptive"), absorptance = NULL,
  psii_fraction = NULL)
}
\arguments{
\item{x}{AgriPAM or data frame.}
\item{PAR}{PAR column.}
\item{ETR}{ETR column.}
\item{group}{Optional grouping columns.}
\item{model}{Webb saturation or descriptive.}
\item{absorptance}{Explicit absorptance if ETR is calculated.}
\item{psii_fraction}{Explicit PSII allocation if ETR is calculated.}
}
\value{An \code{AgriLightCurve}.}
\keyword{methods}

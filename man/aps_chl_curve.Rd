\name{aps_chl_curve}
\alias{aps_chl_curve}
\title{Descriptive longitudinal chlorophyll-index trend}
\description{Fits a descriptive fixed-effect trend. It is not a substitute for repeated-measures inference.}
\usage{
aps_chl_curve(x, time, column = NULL, group = NULL, degree = 1L)
}
\arguments{
\item{x}{AgriChlorophyll.}
\item{time}{Time column.}
\item{column}{Index column.}
\item{group}{Optional fixed-effect groups.}
\item{degree}{Polynomial degree 1 or 2.}
}
\value{A base-R linear model.}
\examples{
d <- data.frame(day = rep(c(0, 7, 14), 2), SPAD = c(30, 32, 31, 30, 27, 24),
                treatment = rep(c("control", "salinity"), each = 3))
aps_chl_curve(aps_spad(d), time = "day", group = "treatment")
}
\keyword{methods}

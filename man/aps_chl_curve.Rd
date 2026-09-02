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
\keyword{methods}

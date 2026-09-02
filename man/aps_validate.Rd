\name{aps_validate}
\alias{aps_validate}
\title{Validate scientific objects}
\description{Validates S7 package objects and selected raw data frames without silently modifying scientific measurements.}
\usage{
aps_validate(x, strict = TRUE, repair = FALSE)
}
\arguments{
\item{x}{Object to validate.}
\item{strict}{Raise an error when invalid.}
\item{repair}{Propose only safe metadata normalisation.}
}
\value{An object of class \code{aps_validation}.}
\keyword{methods}

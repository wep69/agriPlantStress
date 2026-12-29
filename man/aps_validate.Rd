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
\examples{
x <- aps_data(data.frame(id = 1:3, SPAD = c(30, 32, 28)), key = "id")
aps_validate(x)
}
\keyword{methods}

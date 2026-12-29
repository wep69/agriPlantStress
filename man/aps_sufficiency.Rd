\name{aps_sufficiency}
\alias{aps_sufficiency}
\title{User-supplied sufficiency-range diagnosis}
\description{Compares nutrients with explicit reference ranges.}
\usage{
aps_sufficiency(x, ranges, id = NULL, labels = c(below="below_range", adequate="within_range", above="above_range"))
}
\arguments{
\item{x}{AgriNutrition.}
\item{ranges}{Data frame nutrient/lower/upper/unit.}
\item{id}{Optional sample ID.}
\item{labels}{Status labels.}
}
\value{AgriSufficiency.}
\details{No crop-specific thresholds are hard-coded; validity of supplied ranges remains the user's scientific responsibility.}
\examples{
d <- data.frame(sample_id = 1:2, N = c(3.0, 2.2), P = c(0.3, 0.18),
                K = c(2.0, 1.4))
ranges <- data.frame(nutrient = c("N", "P", "K"), lower = c(2.5, 0.2, 1.5),
                     upper = c(3.5, 0.4, 2.5))
x <- aps_nutrition(d, nutrients = c("N", "P", "K"), units = "\%")
z <- aps_sufficiency(x, ranges, id = "sample_id")
z@diagnosis
}
\keyword{methods}

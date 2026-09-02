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
\keyword{methods}

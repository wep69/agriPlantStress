\name{aps_link}
\alias{aps_link}
\title{Link tables with explicit cardinality}
\description{Performs a left link only after verifying the declared relationship cardinality.}
\usage{
aps_link(x, y, by,
  relationship = c("one-to-one", "one-to-many", "many-to-one"))
}
\arguments{
\item{x}{Left table or AgriPlantData.}
\item{y}{Right table or AgriPlantData.}
\item{by}{Join keys.}
\item{relationship}{Expected key relationship.}
}
\value{A linked data frame or AgriPlantData.}
\keyword{methods}

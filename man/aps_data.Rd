\name{aps_data}
\alias{aps_data}
\title{Construct integrated plant-stress data}
\description{Constructs validated integrated data while preserving observation identity and experimental-unit metadata.}
\usage{
aps_data(data, design = NULL, instruments = NULL, units = NULL,
  provenance = NULL, key = NULL)
}
\arguments{
\item{data}{A data frame.}
\item{design}{Optional AgriPlantDesign.}
\item{instruments}{Optional instrument list.}
\item{units}{Named units metadata.}
\item{provenance}{Provenance list.}
\item{key}{Columns forming a unique observation key.}
}
\value{An \code{AgriPlantData}.}
\keyword{methods}

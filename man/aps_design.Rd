\name{aps_design}
\alias{aps_design}
\title{Define an agronomic experimental design}
\description{Creates a design object that keeps the independent experimental unit distinct from repeated observations.}
\usage{
aps_design(type, treatments, blocks = NULL, subjects = NULL, time = NULL,
  hierarchy = NULL, experimental_unit = NULL, ...)
}
\arguments{
\item{type}{Design type.}
\item{treatments}{Treatment labels.}
\item{blocks}{Optional blocks or block column.}
\item{subjects}{Optional subject identifiers or column.}
\item{time}{Optional time vector or column.}
\item{hierarchy}{Optional named hierarchy list.}
\item{experimental_unit}{Column identifying the independent experimental unit.}
\item{...}{Additional design metadata.}
}
\value{An \code{AgriPlantDesign}.}
\examples{
d <- aps_design("RCBD", c("control", "salinity"),
  blocks = "block", subjects = "plant_id", time = "day",
  experimental_unit = "plant_id")
}
\keyword{methods}

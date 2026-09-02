\name{aps_salinity}
\alias{aps_salinity}
\alias{aps_na_k}
\alias{aps_salinity_classify}
\alias{aps_salinity_qc}
\alias{aps_salinity_summary}
\title{Salinity and ionic balance}
\description{Integrates EC and ions while keeping salinity thresholds explicit.}
\usage{
aps_salinity(x, EC, Na = NULL, K = NULL, Cl = NULL, Ca = NULL,
  Mg = NULL, context = c("substrate","soil","solution","irrigation_water","tissue"),
  units = list(EC="dS/m"), protocol = NULL, provenance = NULL)
aps_na_k(Na, K, reciprocal = FALSE)
aps_salinity_classify(x, breaks, labels, right = FALSE)
aps_salinity_qc(x, action = c("flag","error"))
aps_salinity_summary(x, response = NULL, group = NULL)
}
\arguments{
\item{x}{Data/salinity object.}
\item{EC}{Electrical conductivity.}
\item{Na}{Sodium.}
\item{K}{Potassium.}
\item{Cl}{Chloride.}
\item{Ca}{Calcium.}
\item{Mg}{Magnesium.}
\item{context}{Measurement context.}
\item{units}{Units metadata.}
\item{protocol}{Protocol.}
\item{provenance}{Provenance.}
\item{reciprocal}{Return K/Na.}
\item{breaks}{Explicit EC breaks.}
\item{labels}{Explicit classes.}
\item{right}{Cut convention.}
\item{action}{QC action.}
\item{response}{Optional response variable.}
\item{group}{Grouping columns.}
}
\value{AgriSalinity, numeric/factor, aps_qc or data frame.}
\keyword{methods}

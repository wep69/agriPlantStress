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
\examples{
d <- data.frame(EC = c(1, 4, 8), Na = c(0.1, 0.5, 1.0),
                K = c(2, 1.8, 1.5), Cl = c(0.2, 0.8, 1.6),
                biomass = c(10, 8, 5),
                treatment = c("control", "salinity", "salinity"))
x <- aps_salinity(d, EC = "EC", Na = "Na", K = "K", Cl = "Cl")
aps_na_k(Na = d$Na, K = d$K)
aps_salinity_classify(x, breaks = c(0, 2, 6, Inf),
                      labels = c("low", "moderate", "high"))
aps_salinity_qc(x)
aps_salinity_summary(x, response = "biomass", group = "treatment")
}
\keyword{methods}

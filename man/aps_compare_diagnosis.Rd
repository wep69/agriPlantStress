\name{aps_compare_diagnosis}
\alias{aps_compare_diagnosis}
\title{Compare DRIS, CND and sufficiency-range diagnoses}
\description{Compares statuses and nutrient-index rank agreement without treating any method as fertilizer-response truth.}
\usage{
aps_compare_diagnosis(dris, cnd, sufficiency = NULL,
  dris_band = 0, cnd_band = 0)
}
\arguments{
\item{dris}{AgriDRIS.}
\item{cnd}{AgriCND.}
\item{sufficiency}{Optional AgriSufficiency.}
\item{dris_band}{DRIS near-balance band.}
\item{cnd_band}{CND near-balance band.}
}
\value{AgriDiagnosisComparison.}
\examples{
set.seed(1)
d <- data.frame(sample_id = 1:40, yield = rnorm(40, 5, 1),
                N = rnorm(40, 3, 0.3), P = rnorm(40, 0.3, 0.05),
                K = rnorm(40, 2, 0.3))
dris <- aps_dris(d, aps_dris_norms(d, c("N", "P", "K"), yield = "yield"),
                 id = "sample_id")
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K"), units = "\%")
cnd <- aps_cnd_indices(comp, aps_cnd_norms(comp, yield = "yield"),
                       id = "sample_id")
ranges <- data.frame(nutrient = c("N", "P", "K"), lower = c(2.5, 0.2, 1.5),
                     upper = c(3.5, 0.4, 2.5))
suf <- aps_sufficiency(aps_nutrition(d, nutrients = c("N", "P", "K"),
                                     units = "\%"),
                       ranges, id = "sample_id")
head(aps_compare_diagnosis(dris, cnd, suf)@table)
}
\keyword{methods}

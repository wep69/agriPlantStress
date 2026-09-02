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
\keyword{methods}

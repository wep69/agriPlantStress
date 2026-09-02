\name{aps_dris}
\alias{aps_dris}
\alias{aps_dris_functions}
\alias{aps_dris_nbi}
\alias{aps_dris_rank}
\alias{aps_dris_status}
\title{Calculate and interpret DRIS indices}
\description{Calculates ratio functions, nutrient indices, NBI/NBIm, rankings and relative status.}
\usage{
aps_dris(x, norms, id = NULL,
  method = c("jones","beaufils","elwali_gascho"), k = 1)
aps_dris_functions(x, norms, id = NULL,
  method = c("jones","beaufils","elwali_gascho"), k = 1)
aps_dris_nbi(x)
aps_dris_rank(x, direction = c("deficiency","excess"))
aps_dris_status(x, balanced_band = 0)
}
\arguments{
\item{x}{Diagnostic data or AgriDRIS as appropriate.}
\item{norms}{AgriDRISNorms.}
\item{id}{Sample ID.}
\item{method}{DRIS formula variant.}
\item{k}{Sensitivity constant.}
\item{direction}{Ranking direction.}
\item{balanced_band}{Explicit near-balance band.}
}
\value{AgriDRIS or data frame.}
\details{Negative indices are relative imbalances within the selected DRIS system; they do not by themselves demonstrate fertilizer response.}
\keyword{methods}

\name{aps_pam}
\alias{aps_pam}
\alias{aps_fvfm}
\alias{aps_yii}
\alias{aps_npq}
\alias{aps_qp}
\alias{aps_ql}
\alias{aps_etr}
\title{PAM chlorophyll fluorescence and core PSII parameters}
\description{Constructs PAM data and computes mathematically defined PSII fluorescence parameters.}
\usage{
aps_pam(x, Fo = "Fo", Fm = "Fm", Fs = "Fs", Fmp = "Fmp",
  Fop = "Fop", PAR = NULL, absorptance = NULL, psii_fraction = NULL,
  instrument = NULL, protocol = NULL, derive = TRUE)

aps_fvfm(x)
aps_yii(x)
aps_npq(x)
aps_qp(x)
aps_ql(x)
aps_etr(x, PAR = NULL, absorptance = NULL, psii_fraction = NULL)
}
\arguments{
\item{x}{AgriPAM, data frame, or (for constructor) AgriMeasurement.}
\item{Fo}{Dark-adapted minimum fluorescence column.}
\item{Fm}{Dark-adapted maximum fluorescence column.}
\item{Fs}{Light-adapted steady fluorescence column.}
\item{Fmp}{Light-adapted maximum fluorescence column.}
\item{Fop}{Light-adapted minimum fluorescence column.}
\item{PAR}{PAR value/vector/column.}
\item{absorptance}{Explicit leaf absorptance.}
\item{psii_fraction}{Explicit excitation fraction allocated to PSII.}
\item{instrument}{PAM fluorometer instrument.}
\item{protocol}{Protocol.}
\item{derive}{Derive available parameters.}
}
\value{An \code{AgriPAM} or numeric parameter vector.}
\details{ETR never silently assumes absorptance or a 0.5 PSII fraction. qP and qL are retained as distinct quantities.}
\examples{
d <- head(aps_demo_data("pam"), 3)
x <- aps_pam(d, PAR = "PAR", absorptance = 0.84, psii_fraction = 0.5)
x@data[, c("FvFm", "PhiPSII", "NPQ", "ETR")]
aps_fvfm(x)
aps_yii(x)
aps_npq(x)
aps_qp(x)
aps_ql(x)
aps_etr(x)
}
\keyword{methods}

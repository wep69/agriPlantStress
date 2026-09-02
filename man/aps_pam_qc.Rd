\name{aps_pam_qc}
\alias{aps_pam_qc}
\title{PAM fluorescence quality control}
\description{Checks fluorescence ordering, mathematical ranges and optional dark-adaptation metadata without deleting observations.}
\usage{
aps_pam_qc(x, dark_adapt_min = NULL, check_ranges = TRUE,
  action = c("flag", "error"))
}
\arguments{
\item{x}{AgriPAM or data frame.}
\item{dark_adapt_min}{Optional protocol expectation.}
\item{check_ranges}{Apply mathematical range checks.}
\item{action}{Flag or stop.}
}
\value{An \code{aps_qc}.}
\keyword{methods}

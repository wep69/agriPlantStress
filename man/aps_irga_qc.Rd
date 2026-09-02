\name{aps_irga_qc}
\alias{aps_irga_qc}
\title{IRGA quality control}
\description{Flags broad mathematical/physical inconsistencies.}
\usage{
aps_irga_qc(x, action = c("flag","error"), check_ci_ca = TRUE, check_environment = TRUE)
}
\arguments{
\item{x}{Gas-exchange data.}
\item{action}{Flag/error.}
\item{check_ci_ca}{Screen Ci/Ca.}
\item{check_environment}{Screen environment.}
}
\value{aps_qc.}
\keyword{methods}

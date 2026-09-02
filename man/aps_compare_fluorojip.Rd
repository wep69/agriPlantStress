\name{aps_compare_fluorojip}
\alias{aps_compare_fluorojip}
\title{Differential validation against fluorojip}
\description{Compares overlapping JIP-test outputs against the optional fluorojip package.}
\usage{
aps_compare_fluorojip(x, tolerance = 1e-6)
}
\arguments{
\item{x}{AgriJIP, AgriOJIP, or summary data frame.}
\item{tolerance}{Absolute comparison tolerance.}
}
\value{An \code{aps_validation}.}
\details{Cross-section operational quantities are not part of the default differential comparison.

\code{fluorojip::calc_fluorojip()} reports JIP-test parameters rounded to six
decimal places, so the smallest attainable absolute agreement is 5e-7. The
default tolerance of 1e-6 therefore represents exact formula agreement; a
stricter tolerance cannot be satisfied even when both implementations compute
identical values.}
\keyword{methods}

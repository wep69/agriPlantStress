\name{aps_ojip_steps}
\alias{aps_ojip_steps}
\title{Extract canonical O/K/J/I/P steps}
\description{Extracts O, K/F300, J, I and P fluorescence values transparently from complete traces.}
\usage{
aps_ojip_steps(x, O_us = 20, K_us = 300, J_us = 2000,
  I_us = 30000, P = "maximum",
  method = c("nearest", "linear_log"), area = TRUE)
}
\arguments{
\item{x}{AgriOJIP.}
\item{O_us}{O-step target time in microseconds.}
\item{K_us}{K/F300 target time.}
\item{J_us}{J-step target time.}
\item{I_us}{I-step target time.}
\item{P}{Maximum or numeric P time.}
\item{method}{Nearest observed point or log-time interpolation.}
\item{area}{Calculate complementary area.}
}
\value{A one-row-per-trace summary data frame.}
\keyword{methods}

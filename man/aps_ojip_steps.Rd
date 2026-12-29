\name{aps_ojip_steps}
\alias{aps_ojip_steps}
\title{Extract canonical O/K/J/I/P steps}
\description{Extracts O, K/F300, J, I and P fluorescence values transparently from complete traces.}
\usage{
aps_ojip_steps(x, O_us = NULL, K_us = NULL, J_us = NULL,
  I_us = NULL, P = "maximum",
  method = c("nearest", "linear_log"), area = TRUE,
  max_log10_distance = 0.5)
}
\arguments{
\item{x}{AgriOJIP.}
\item{O_us}{O-step target time in microseconds; NULL inherits the object's step_definition.}
\item{K_us}{K/F300 target time.}
\item{J_us}{J-step target time.}
\item{I_us}{I-step target time.}
\item{P}{Maximum or numeric P time.}
\item{method}{Nearest observed point or log-time interpolation.}
\item{area}{Calculate complementary area (ms * fluorescence units).}
\item{max_log10_distance}{Maximum log10 distance from target to nearest observed point; beyond it the step is NA instead of invented.}
}
\value{A one-row-per-trace summary data frame.}
\examples{
d <- aps_demo_data("ojip")
d <- d[d$sample_id == d$sample_id[1], ]
names(d)[names(d) == "fluorescence_a.u."] <- "fluorescence"
x <- aps_ojip(d, time = "time_us", fluorescence = "fluorescence",
              id = "sample_id")
aps_ojip_steps(x)
}
\keyword{methods}

\name{aps_early_warning}
\alias{aps_early_warning}
\alias{aps_detection_time}
\title{Reference-based early-warning detection}
\description{Detects sustained group-mean deviation from contemporaneous controls.}
\usage{
aps_early_warning(data, feature, time, group, control = "control", threshold = 2, direction = c("both","increase","decrease"), consecutive = 1L)
aps_detection_time(x)
}
\arguments{
\item{data}{Repeated-measures data frame.}
\item{feature}{Feature column.}
\item{time}{Time column.}
\item{group}{Treatment/stress column.}
\item{control}{Contemporaneous control label.}
\item{threshold}{Control-SD threshold.}
\item{direction}{Deviation direction.}
\item{consecutive}{Required consecutive time points.}
\item{x}{AgriEarlyWarning.}
}
\value{AgriEarlyWarning or detection table.}
\details{This is a transparent statistical rule, not a validated predictive alarm.}
\examples{
d <- aps_demo_data("early_warning")
w <- aps_early_warning(d, feature = "SPAD", time = "day",
                       group = "treatment", control = "control",
                       threshold = 1.5, direction = "decrease")
w@detection
aps_detection_time(w)
}
\keyword{methods}

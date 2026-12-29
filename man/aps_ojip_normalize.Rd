\name{aps_ojip_normalize}
\alias{aps_ojip_normalize}
\title{Normalize complete OJIP transients}
\description{Adds OP, OJ, OI or JP double/single normalization while preserving raw fluorescence.}
\usage{
aps_ojip_normalize(x, basis = c("OP", "OJ", "OI", "JP"),
  extraction = c("nearest", "linear_log"))
}
\arguments{
\item{x}{AgriOJIP.}
\item{basis}{Normalization basis.}
\item{extraction}{Step extraction method.}
}
\value{A long data frame.}
\examples{
d <- aps_demo_data("ojip")
d <- d[d$sample_id == d$sample_id[1], ]
names(d)[names(d) == "fluorescence_a.u."] <- "fluorescence"
x <- aps_ojip(d, time = "time_us", fluorescence = "fluorescence",
              id = "sample_id")
head(aps_ojip_normalize(x, basis = "OP"))
}
\keyword{methods}

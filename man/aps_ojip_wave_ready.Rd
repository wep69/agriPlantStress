\name{aps_ojip_wave_ready}
\alias{aps_ojip_wave_ready}
\title{Prepare OJIP traces for later multiscale analysis}
\description{Interpolates complete traces onto a common logarithmic time support.}
\usage{
aps_ojip_wave_ready(x, n = 256L, time_range_us = NULL,
  normalize = c("OP", "none", "OJ", "OI", "JP"))
}
\arguments{
\item{x}{AgriOJIP.}
\item{n}{Number of common log-time points.}
\item{time_range_us}{Optional shared time range.}
\item{normalize}{Optional normalization.}
}
\value{A long common-grid data frame.}
\details{No wavelet transform is calculated in version 0.3.0; the output is explicitly marked wavelet-ready.}
\keyword{methods}

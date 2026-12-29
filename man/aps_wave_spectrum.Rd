\name{aps_wave_spectrum}
\alias{aps_wave_spectrum}
\alias{aps_wave_ojip}
\alias{aps_wave_image}
\alias{aps_wave_time}
\alias{aps_wave_features}
\alias{aps_wave_compare}
\alias{aps_compare_waveslim}
\title{Haar wavelet feature engineering}
\description{Computes orthonormal Haar DWT energy features in one or two dimensions.}
\usage{
aps_wave_spectrum(x, levels = 4L, pad = c("zero","reflect","error"))
aps_wave_ojip(x, signal = "fluorescence", group = "trace_id", time = "time_s", levels = 4L, pad = c("zero","reflect","error"))
aps_wave_image(x, levels = 3L, mask = NULL)
aps_wave_time(data, value, time, group = NULL, levels = 4L, pad = c("zero","reflect","error"))
aps_wave_features(x)
aps_wave_compare(x, group, reference = NULL)
aps_compare_waveslim(signal, levels = 3L, tolerance = 1e-8)
}
\arguments{
\item{x}{Spectrum/OJIP/image/wavelet object.}
\item{levels}{DWT levels.}
\item{pad}{Power-of-two padding.}
\item{signal}{OJIP signal column or numeric signal for waveslim comparison.}
\item{group}{Trace/time grouping or comparison group.}
\item{time}{Time column.}
\item{mask}{Image mask.}
\item{data}{Longitudinal data frame.}
\item{value}{Signal value column.}
\item{reference}{Reference group.}
\item{tolerance}{Energy agreement tolerance.}
}
\value{AgriWaveletFeatures, feature table, comparison table, or validation result.}
\details{Version 0.8.0 focuses on transparent Haar energy features; optional waveslim comparison is energy-based because coefficient ordering/sign conventions can differ.}
\examples{
d <- aps_demo_data("spectra")
ids <- c(head(unique(d$sample_id[d$treatment == "control"]), 2),
         head(unique(d$sample_id[d$treatment == "salinity"]), 2))
d <- d[d$sample_id \%in\% ids, ]
x <- aps_spectrum(d, id = "sample_id")
w <- aps_wave_spectrum(x, levels = 4)
aps_wave_features(w)
aps_wave_time(data.frame(v = sin(1:32), t = 1:32), value = "v", time = "t")
aps_wave_ojip(data.frame(fluorescence = seq(100, 1000, length.out = 64),
                         trace_id = "a", time_s = seq_len(64) / 1e6))
aps_wave_image(matrix(seq_len(64), 8, 8), levels = 2)
head(aps_wave_compare(w, group = "treatment", reference = "control"))
## Optional waveslim backend (Suggests):
if (requireNamespace("waveslim", quietly = TRUE)) {
  aps_compare_waveslim(sin(1:64), levels = 3)
}
}
\keyword{methods}

\name{aps_split}
\alias{aps_split}
\alias{aps_split_data}
\alias{aps_leakage_check}
\alias{aps_folds}
\title{Leakage-aware resampling}
\description{Creates train/calibration/test assignments and grouped folds.}
\usage{
aps_split(x, method = c("group","random","spatial","time","external"),
  prop_train = .6, prop_calibration = .2, id_cols = NULL, strata = NULL,
  x_col = NULL, y_col = NULL, time_col = NULL, external_col = NULL,
  seed = 123)
aps_split_data(x, set = c("train","calibration","test"))
aps_leakage_check(x, id_cols = NULL)
aps_folds(data, v = 5, id_cols = NULL, time_col = NULL, seed = 123)
}
\arguments{
\item{x}{Data/split object.}
\item{method}{Split strategy.}
\item{prop_train}{Training fraction.}
\item{prop_calibration}{Calibration fraction.}
\item{id_cols}{Grouping IDs.}
\item{strata}{Optional strata.}
\item{x_col}{Spatial x.}
\item{y_col}{Spatial y.}
\item{time_col}{Time column.}
\item{external_col}{External-assessment marker.}
\item{seed}{Seed.}
\item{set}{Requested set.}
\item{data}{Data frame.}
\item{v}{Number of folds.}
}
\value{AgriSplit or data frame.}
\details{Biological grouping IDs should be used whenever rows are repeated measures, spectra, pixels or technical replicates.}
\keyword{methods}

\name{aps_tune}
\alias{aps_tune}
\alias{aps_nested_tune}
\title{Grid and nested tuning}
\description{Performs tuning with grouped/time folds and nested outer assessment.}
\usage{
aps_tune(data, outcome, predictors, task = c("classification","regression"),
  engine, grid, folds = NULL, id_cols = NULL, time_col = NULL,
  metric = NULL, seed = 123)
aps_nested_tune(data, outcome, predictors,
  task = c("classification","regression"), engine, grid,
  outer_v = 5, inner_v = 4, id_cols = NULL, time_col = NULL,
  metric = NULL, seed = 123)
}
\arguments{
\item{data}{Data frame.}
\item{outcome}{Outcome.}
\item{predictors}{Predictors.}
\item{task}{Task.}
\item{engine}{Engine.}
\item{grid}{Hyperparameter grid.}
\item{folds}{Fold assignment.}
\item{id_cols}{Grouped identifiers.}
\item{time_col}{Time blocking.}
\item{metric}{Metric.}
\item{seed}{Seed.}
\item{outer_v}{Outer folds.}
\item{inner_v}{Inner folds.}
}
\value{AgriTuning.}
\keyword{methods}

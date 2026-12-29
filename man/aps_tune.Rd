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
\examples{
set.seed(1)
d <- data.frame(y = rnorm(40), x = rnorm(40))
d$y <- 1 + 2 * d$x + rnorm(40, sd = 0.3)
## The internal lm engine has no hyperparameters, so the grid is empty;
## use a non-empty grid with ranger/xgboost/torch (Suggests).
tu <- aps_tune(d, "y", "x", task = "regression", engine = "lm",
               grid = data.frame(row.names = 1),
               folds = aps_folds(d, v = 4, seed = 1))
tu@results
## Nested tuning with a hyperparameter grid (ranger, Suggests):
if (requireNamespace("ranger", quietly = TRUE)) {
  aps_nested_tune(d, "y", "x", task = "regression", engine = "ranger",
                  grid = data.frame(num.trees = 100, mtry = 1,
                                    min.node.size = 5),
                  outer_v = 3, inner_v = 3, seed = 1)
}
}
\keyword{methods}

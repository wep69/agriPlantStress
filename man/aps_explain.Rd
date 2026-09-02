\name{aps_explain}
\alias{aps_explain}
\title{Model explanation}
\description{Computes permutation importance and one-variable partial dependence.}
\usage{
aps_explain(model, data, metric = NULL, variables = NULL,
  grid_points = 20, repeats = 5, seed = 123)
}
\arguments{
\item{model}{AgriModel.}
\item{data}{Assessment data.}
\item{metric}{Performance metric.}
\item{variables}{Variables for PD.}
\item{grid_points}{Partial-dependence grid.}
\item{repeats}{Permutation repeats.}
\item{seed}{Seed.}
}
\value{AgriExplanation.}
\details{Predictive importance is not causal importance.}
\keyword{methods}

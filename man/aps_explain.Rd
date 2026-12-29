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
\examples{
set.seed(1)
d <- data.frame(y = rnorm(40), x1 = rnorm(40), x2 = rnorm(40))
d$y <- 2 * d$x1 + rnorm(40, sd = 0.3)
m <- aps_train(d, "y", c("x1", "x2"), task = "regression", engine = "lm")
ex <- aps_explain(m, d, grid_points = 5, repeats = 2, seed = 1)
ex@importance
}
\keyword{methods}

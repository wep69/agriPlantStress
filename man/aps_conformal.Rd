\name{aps_conformal}
\alias{aps_conformal}
\alias{aps_conformal_predict}
\title{Split-conformal prediction}
\description{Implements split-conformal absolute residual intervals and classification sets.}
\usage{
aps_conformal(model, calibration_data, alpha = .1, group = NULL,
  min_group = 10L)
aps_conformal_predict(model, conformal, newdata, group = NULL,
  fallback = c("error", "marginal"))
}
\arguments{
\item{model}{AgriModel.}
\item{calibration_data}{Independent calibration set.}
\item{alpha}{Miscoverage level.}
\item{conformal}{AgriConformal.}
\item{newdata}{New samples.}
\item{group}{Optional pre-declared Mondrian group column name or vector;
calibration is then within group (marginal guarantee within group).}
\item{min_group}{Minimum calibration rows per Mondrian group before a
coarseness warning.}
\item{fallback}{For an unseen Mondrian group at prediction: error
(default) or the declared marginal quantile with a warning.}
}
\value{AgriConformal or prediction intervals/sets.}
\examples{
set.seed(1)
d <- data.frame(y = rnorm(60), x = rnorm(60))
d$y <- 1 + 2 * d$x + rnorm(60, sd = 0.3)
m <- aps_train(d[1:30, ], "y", "x", task = "regression", engine = "lm")
cf <- aps_conformal(m, d[31:50, ], alpha = 0.1)
aps_conformal_predict(m, cf, d[51:55, ])
}
\keyword{methods}

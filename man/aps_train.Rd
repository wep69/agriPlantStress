\name{aps_train}
\alias{aps_train}
\alias{aps_predict}
\alias{aps_evaluate}
\alias{aps_multitask}
\title{Train and evaluate predictive models}
\description{Provides base-R reference engines and optional ranger/xgboost/torch adapters.}
\usage{
aps_train(data, outcome, predictors,
  task = c("classification","regression"), engine = NULL,
  standardize = TRUE, params = list(), seed = 123)
aps_predict(object, newdata, type = c("response","class","prob"))
aps_evaluate(model, data, metric = NULL)
aps_multitask(data, stress_outcome, severity_outcome, predictors,
  class_engine = "glm", severity_engine = "lm",
  class_params = list(), severity_params = list(), seed = 123)
}
\arguments{
\item{data}{Training/assessment data.}
\item{outcome}{Outcome.}
\item{predictors}{Numeric predictors.}
\item{task}{Task.}
\item{engine}{lm/glm/ranger/xgboost/torch.}
\item{standardize}{Standardize predictors.}
\item{params}{Engine parameters.}
\item{seed}{Seed.}
\item{object}{AgriModel.}
\item{newdata}{New data.}
\item{type}{Prediction type.}
\item{model}{AgriModel.}
\item{metric}{Metrics.}
\item{stress_outcome}{Stress class outcome.}
\item{severity_outcome}{Severity outcome.}
\item{class_engine}{Classification engine.}
\item{severity_engine}{Severity engine.}
\item{class_params}{Classification params.}
\item{severity_params}{Severity params.}
}
\value{AgriModel, AgriMultiTask, predictions, or evaluation table.}
\keyword{methods}

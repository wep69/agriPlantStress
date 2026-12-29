\name{aps_model_card}
\alias{aps_model_card}
\alias{aps_write_model_card}
\title{Scientific model cards}
\description{Creates a compact scientific model card including split strategy and limitations.}
\usage{
aps_model_card(model, split = NULL, evaluation = NULL,
  intended_use = "research and teaching", limitations = character(),
  training_data = "user supplied")
aps_write_model_card(x, path)
}
\arguments{
\item{model}{AgriModel.}
\item{split}{Optional AgriSplit.}
\item{evaluation}{Evaluation table.}
\item{intended_use}{Intended use.}
\item{limitations}{Known limitations.}
\item{training_data}{Training-data description.}
\item{x}{AgriModelCard.}
\item{path}{Markdown path.}
}
\value{AgriModelCard or path.}
\examples{
set.seed(1)
d <- data.frame(y = rnorm(30), x = rnorm(30))
m <- aps_train(d, "y", "x", task = "regression", engine = "lm")
card <- aps_model_card(m, intended_use = "research and teaching")
card@table
f <- tempfile(fileext = ".md")
aps_write_model_card(card, f)
file.exists(f)
}
\keyword{methods}

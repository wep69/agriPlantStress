\name{aps_cnd_composition}
\alias{aps_cnd_composition}
\alias{aps_coda_zero_replace}
\title{Closed nutrient compositions and explicit zero handling}
\description{Converts nutrients to mass percent, adds the residual component and closes the composition.}
\usage{
aps_cnd_composition(x, nutrients = NULL, units = NULL, total = 100,
  residual_name = "R",
  zero_method = c("error","multiplicative","pseudocount","zCompositions"),
  delta = NULL, pseudocount = NULL)
aps_coda_zero_replace(x,
  method = c("multiplicative","pseudocount","zCompositions"),
  delta = NULL, pseudocount = NULL)
}
\arguments{
\item{x}{AgriNutrition/data frame or AgriComposition.}
\item{nutrients}{Nutrient columns.}
\item{units}{Named source units for data-frame input.}
\item{total}{Closure total.}
\item{residual_name}{Residual component name.}
\item{zero_method}{Zero policy.}
\item{delta}{Explicit multiplicative replacement amount.}
\item{pseudocount}{Explicit pseudocount.}
\item{method}{Replacement method.}
}
\value{AgriComposition.}
\details{Zeros are never silently replaced. zCompositions is optional.}
\examples{
d <- data.frame(N = c(3, 0), P = c(0.3, 0.25), K = c(2, 1.8))
comp <- aps_cnd_composition(d, nutrients = c("N", "P", "K"), units = "\%",
                            zero_method = "multiplicative", delta = 0.01)
comp@composition
aps_coda_zero_replace(comp, method = "multiplicative", delta = 0.01)
## Optional zCompositions backend (Suggests):
if (requireNamespace("zCompositions", quietly = TRUE)) {
  aps_coda_zero_replace(comp, method = "zCompositions")
}
}
\keyword{methods}

\name{aps_dris_norms}
\alias{aps_dris_norms}
\title{Build DRIS reference norms}
\description{Constructs auditable bivariate ratio norms.}
\usage{
aps_dris_norms(x, nutrients = NULL, yield = NULL, reference = NULL,
  reference_quantile = 0.75,
  ratio_selection = c("canonical","variance","correlation","explicit"),
  ratios = NULL, min_reference = 10L)
}
\arguments{
\item{x}{AgriNutrition or data frame.}
\item{nutrients}{Nutrients.}
\item{yield}{Yield/productivity used for reference selection.}
\item{reference}{Explicit logical reference population.}
\item{reference_quantile}{Upper yield quantile.}
\item{ratio_selection}{Ratio orientation method.}
\item{ratios}{Explicit numerator/denominator table.}
\item{min_reference}{Minimum reference size.}
}
\value{AgriDRISNorms.}
\details{Norm validity is local to crop, tissue, stage, analytical method and reference population; external validation is mandatory for advisory use.}
\examples{
set.seed(1)
d <- data.frame(yield = rnorm(40, 5, 1), N = rnorm(40, 3, 0.3),
                P = rnorm(40, 0.3, 0.05), K = rnorm(40, 2, 0.3))
norms <- aps_dris_norms(d, c("N", "P", "K"), yield = "yield")
norms@norms
}
\keyword{methods}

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
\keyword{methods}

\name{aps_rgb_indices}
\alias{aps_rgb_indices}
\alias{aps_rgb_segment}
\alias{aps_rgb_traits}
\title{Transparent RGB vegetation and symptom traits}
\description{Provides transparent color indices and threshold-based teaching phenotypes.}
\usage{
aps_rgb_indices(x, indices = c("ExG","ExR","GLI","VARI","NGRDI"))
aps_rgb_segment(x, method = c("ExG","green_dominance"),
  threshold = 0.05, min_intensity = 0.08)
aps_rgb_traits(x, mask = NULL, symptom_rule = c("red_yellow","none"))
}
\arguments{
\item{x}{AgriRGB or RGB array.}
\item{indices}{Requested indices.}
\item{method}{Segmentation method.}
\item{threshold}{Segmentation threshold.}
\item{min_intensity}{Minimum RGB intensity.}
\item{mask}{Plant/leaf mask.}
\item{symptom_rule}{Simple interpretable symptom rule.}
}
\value{List, logical matrix, or trait data frame.}
\details{These color rules are descriptive features, not validated nutrient- or disease-diagnosis algorithms.}
\keyword{methods}

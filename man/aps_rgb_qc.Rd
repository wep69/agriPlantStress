\name{aps_rgb_qc}
\alias{aps_rgb_qc}
\title{RGB image quality control}
\description{Screens non-finite and heavily clipped image rows.}
\usage{
aps_rgb_qc(x, saturation_cutoff = 0.20, action = c("flag","error"))
}
\arguments{
\item{x}{AgriRGB.}
\item{saturation_cutoff}{Clipped-pixel fraction threshold.}
\item{action}{Flag/error.}
}
\value{aps_qc.}
\examples{
img <- array(0.5, dim = c(10, 12, 3))
aps_rgb_qc(aps_rgb(img))
}
\keyword{methods}

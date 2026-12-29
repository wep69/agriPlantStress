\name{aps_rgb}
\alias{aps_rgb}
\alias{aps_read_rgb}
\title{RGB plant images}
\description{Stores sRGB images with acquisition provenance.}
\usage{
aps_rgb(image, mask = NULL, instrument = NULL, protocol = NULL, provenance = NULL)
aps_read_rgb(path, instrument = NULL, protocol = NULL)
}
\arguments{
\item{image}{RGB numeric array.}
\item{mask}{Logical mask.}
\item{instrument}{RGB camera.}
\item{protocol}{Protocol.}
\item{provenance}{Provenance.}
\item{path}{PNG file.}
}
\value{AgriRGB.}
\examples{
img <- array(0.5, dim = c(10, 12, 3))
img[, , 2] <- 0.8
x <- aps_rgb(img)
dim(x@image)
## Reading PNG files uses the optional png backend (Suggests):
if (requireNamespace("png", quietly = TRUE)) {
  demo <- aps_read_rgb(file.path(aps_demo_path("rgb"), "leaf_control.png"))
  dim(demo@image)
}
}
\keyword{methods}

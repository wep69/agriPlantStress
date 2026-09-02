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
\keyword{methods}

\name{aps_sensor_fusion}
\alias{aps_sensor_fusion}
\alias{aps_multiblock}
\title{Aligned multi-sensor data fusion}
\description{Aligns sensor blocks by unique biological keys before concatenation.}
\usage{
aps_sensor_fusion(blocks, by, method = c("early","block_scaled"), scaling = c("zscore","center","none"), require_complete = TRUE)
aps_multiblock(blocks, by, scaling = c("zscore","center","none"), require_complete = TRUE)
}
\arguments{
\item{blocks}{Named list of sensor data frames.}
\item{by}{Biological key columns.}
\item{method}{Early or block-scaled concatenation.}
\item{scaling}{Feature scaling.}
\item{require_complete}{Require complete alignment.}
}
\value{AgriSensorFusion.}
\details{Pixel, wavelength and repeated-read pseudoreplication must be resolved upstream.}
\keyword{methods}

\name{aps_sensor_fusion}
\alias{aps_sensor_fusion}
\alias{aps_multiblock}
\title{Aligned multi-sensor data fusion}
\description{Aligns sensor blocks by unique biological keys before concatenation.}
\usage{
aps_sensor_fusion(blocks, by, method = c("early","block_scaled"), scaling = c("zscore","center","none"), require_complete = TRUE, exclude = NULL)
aps_multiblock(blocks, by, scaling = c("zscore","center","none"), require_complete = TRUE, exclude = NULL)
}
\arguments{
\item{blocks}{Named list of sensor data frames.}
\item{by}{Biological key columns.}
\item{method}{Early or block-scaled concatenation.}
\item{scaling}{Feature scaling.}
\item{require_complete}{Require identical keys in every block and complete alignment.}
\item{exclude}{Numeric columns (e.g. outcomes) never used as fused features.}
}
\value{AgriSensorFusion.}
\details{Pixel, wavelength and repeated-read pseudoreplication must be resolved upstream.}
\examples{
phys <- head(aps_demo_data("fusion_physiology"), 10)
chem <- head(aps_demo_data("fusion_chemistry"), 10)
spec <- head(aps_demo_data("fusion_spectral"), 10)
fused <- aps_sensor_fusion(list(phys = phys, chem = chem, spec = spec),
                           by = "sample_id", method = "block_scaled")
dim(fused@data)
blocks <- aps_multiblock(list(phys = phys, chem = chem), by = "sample_id")
dim(blocks@data)
}
\keyword{methods}

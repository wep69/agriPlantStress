\name{agriPlantStress-s3}
\alias{as.data.frame.AgriPlantData}
\alias{as.data.frame.AgriMeasurement}
\alias{print.aps_validation}
\alias{print.aps_qc}
\alias{print.aps_doctor}
\title{S3 compatibility and printing methods}
\description{
Compatibility methods for converting data-bearing S7 objects to data frames and
printing validation, QC, and environment-diagnostic results.
}
\examples{
x <- aps_data(data.frame(id = 1:2, SPAD = c(30, 35)), key = "id")
as.data.frame(x)
print(aps_validate(x))
f <- tempfile(fileext = ".csv")
write.csv(data.frame(SPAD = c(30, 35)), f, row.names = FALSE)
print(aps_qc(aps_import(f, profile = "generic_spad")))
print(aps_doctor(backends = FALSE, instruments = TRUE, optional = FALSE))
}
\keyword{methods}

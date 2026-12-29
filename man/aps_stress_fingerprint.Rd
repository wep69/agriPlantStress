\name{aps_stress_fingerprint}
\alias{aps_multistress}
\alias{aps_stress_fingerprint}
\alias{aps_stress_severity}
\alias{aps_stress_fingerprint_distance}
\title{Descriptive multistress fingerprints and severity}
\description{Builds descriptive stress signatures and explicit reference-based scores.}
\usage{
aps_multistress(data, stress_cols, control = "control")
aps_stress_fingerprint(data, stress, features, control = "control", scale = c("control_sd","pooled_sd","raw"))
aps_stress_severity(data, features, reference, directions, weights = NULL, id = NULL)
aps_stress_fingerprint_distance(x)
}
\arguments{
\item{data}{Data frame.}
\item{stress_cols}{Logical stress indicator columns.}
\item{control}{Control label.}
\item{stress}{Stress label column.}
\item{features}{Numeric features.}
\item{scale}{Effect scaling.}
\item{reference}{Logical reference rows.}
\item{directions}{Named signs defining stress-increasing direction.}
\item{weights}{Explicit weights.}
\item{id}{Sample ID.}
\item{x}{AgriStressFingerprint.}
}
\value{Data frame, AgriStressFingerprint, or distance matrix.}
\details{No learned classifier or diagnostic probability is produced.}
\examples{
set.seed(1)
d <- data.frame(treatment = rep(c("control", "salinity"), each = 10),
                SPAD = c(rnorm(10, 35, 2), rnorm(10, 28, 2)),
                FvFm = c(rnorm(10, 0.80, 0.02), rnorm(10, 0.72, 0.03)),
                salinity = rep(c(FALSE, TRUE), each = 10))
aps_multistress(d, stress_cols = "salinity")
fp <- aps_stress_fingerprint(d, stress = "treatment",
                             features = c("SPAD", "FvFm"),
                             control = "control")
fp@fingerprint
aps_stress_fingerprint_distance(fp)
aps_stress_severity(d, features = c("SPAD", "FvFm"),
                    reference = d$treatment == "control",
                    directions = c(SPAD = -1, FvFm = -1))
}
\keyword{methods}

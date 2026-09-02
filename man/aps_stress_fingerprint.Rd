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
\keyword{methods}

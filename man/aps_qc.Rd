\name{aps_qc}
\alias{aps_qc}
\title{Quality-control flags}
\description{Flags potential data-quality issues without silently deleting or changing scientific values.}
\usage{
aps_qc(x, rules = NULL, action = c("flag", "error", "repair"), audit = TRUE)
}
\arguments{
\item{x}{Measurement, integrated data, or data frame.}
\item{rules}{Optional named rule functions.}
\item{action}{Flag, error, or restricted repair mode.}
\item{audit}{Record QC audit metadata.}
}
\value{An object of class \code{aps_qc}.}
\examples{
f <- tempfile(fileext = ".csv")
write.csv(data.frame(SPAD = c(30, 35)), f, row.names = FALSE)
aps_qc(aps_import(f, profile = "generic_spad"))
}
\keyword{methods}

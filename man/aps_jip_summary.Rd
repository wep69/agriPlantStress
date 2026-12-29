\name{aps_jip_summary}
\alias{aps_jip_summary}
\title{Summarise JIP-test parameters}
\description{Provides group summaries without replacing design-aware experimental inference.}
\usage{
aps_jip_summary(x, by = "treatment",
  parameters = c("Fv_Fm", "Vj", "Vi", "Mo", "PI_abs",
                 "ABS_RC", "TRo_RC", "ETo_RC", "DIo_RC"))
}
\arguments{
\item{x}{AgriJIP.}
\item{by}{Grouping columns.}
\item{parameters}{Parameters to summarise.}
}
\value{A long descriptive data frame.}
\examples{
s <- aps_demo_data("ojip_summary")
aps_jip_summary(aps_jip(s), by = "treatment")
}
\keyword{methods}

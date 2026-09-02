\name{aps_chl_summary}
\alias{aps_chl_summary}
\alias{aps_chl_relative}
\title{Summarise or relativise chlorophyll indices}
\description{Provides descriptive summaries and explicitly referenced relative indices.}
\usage{
aps_chl_summary(x, by = NULL, na.rm = TRUE)

aps_chl_relative(x, reference, column = NULL,
  method = c("ratio", "difference", "percent"))
}
\arguments{
\item{x}{AgriChlorophyll.}
\item{by}{Optional grouping columns.}
\item{na.rm}{Remove missing values.}
\item{reference}{Numeric/function reference.}
\item{column}{Index column.}
\item{method}{Relative-index method.}
}
\value{A data frame.}
\keyword{methods}

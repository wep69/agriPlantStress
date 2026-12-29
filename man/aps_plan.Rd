\name{aps_plan}
\alias{aps_plan}
\title{Create a scientific analysis plan}
\description{Records analysis intent separately from model fitting.}
\usage{
aps_plan(question, outcomes, predictors = character(), design,
  instruments = NULL, analysis = NULL, notes = character())
}
\arguments{
\item{question}{Scientific question.}
\item{outcomes}{Outcome names.}
\item{predictors}{Predictor names.}
\item{design}{AgriPlantDesign.}
\item{instruments}{Optional instrument list.}
\item{analysis}{Optional analysis specification.}
\item{notes}{Optional notes.}
}
\value{An \code{AgriPlantPlan}.}
\examples{
design <- aps_design("RCBD", c("control", "salinity"),
                     blocks = "block", subjects = "plant_id",
                     experimental_unit = "plant_id")
plan <- aps_plan(question = "Does salinity reduce PSII efficiency?",
                 outcomes = "FvFm", predictors = "treatment",
                 design = design)
plan@question
}
\keyword{methods}

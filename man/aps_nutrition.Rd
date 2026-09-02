\name{aps_nutrition}
\alias{aps_nutrition}
\alias{aps_nutrition_convert}
\alias{aps_nutrition_qc}
\title{Plant tissue nutrition}
\description{Stores tissue nutrient concentrations with explicit units and sampling context.}
\usage{
aps_nutrition(x, nutrients = c("N","P","K","Ca","Mg","S"),
  units = NULL, tissue = "leaf", growth_stage = "unspecified",
  protocol = NULL, provenance = NULL)
aps_nutrition_convert(x, target)
aps_nutrition_qc(x, action = c("flag","error"))
}
\arguments{
\item{x}{Data frame or nutrition object.}
\item{nutrients}{Nutrient columns.}
\item{units}{Per-nutrient units.}
\item{tissue}{Sampled tissue.}
\item{growth_stage}{Growth stage.}
\item{protocol}{Sampling/laboratory protocol.}
\item{provenance}{Provenance.}
\item{target}{Target units.}
\item{action}{QC action.}
}
\value{AgriNutrition or aps_qc.}
\details{Supported simple unit conversion is percent, g/kg and mg/kg/ppm.}
\keyword{methods}

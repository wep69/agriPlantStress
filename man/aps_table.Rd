\name{aps_table}
\alias{aps_table}
\alias{aps_interpret_table}
\alias{aps_table_diagnosis}
\alias{aps_table_jip}
\alias{aps_table_bootstrap}
\alias{aps_table_model}
\alias{aps_format_p}
\alias{tidy}
\alias{glance}
\alias{as_tibble}
\title{Tables for agriPlantStress results}
\usage{
tidy(x, component = NULL, ...)

glance(x, ...)

as_tibble(x, ...)

aps_interpret_table(x, component = NULL, ...)

aps_table(x, component = NULL, digits = 3L,
  format = c("tinytable", "html", "latex", "typst", "markdown", "tibble"),
  caption = NULL, ...)

aps_table_diagnosis(x, ...)

aps_table_jip(x, ...)

aps_table_bootstrap(x, ...)

aps_table_model(x, ...)

aps_format_p(p, digits = 3L)
}
\arguments{
\item{x}{An agriPlantStress S7 result object (or, for \code{aps_table()},
a data frame).}
\item{component}{Optional tabular component name where a result carries
several tables; invalid components error listing the available ones.}
\item{digits}{Rounding digits for display (or significant digits for
\code{aps_format_p()}).}
\item{format}{Output format for \code{aps_table()}.}
\item{caption}{Optional table caption.}
\item{p}{Numeric p-values.}
\item{...}{Passed to methods or to \code{aps_table()}.}
}
\value{
\code{tidy()} returns a tibble, one row per estimable unit, with
\code{aps_component}, \code{aps_uncertainty} and \code{aps_na_counts}
attributes. \code{glance()} returns a one-row tibble.
\code{aps_interpret_table()} adds a declared \code{aps_reading}.
\code{aps_table()} returns a tinytable object, rendered text, or the
unrounded tibble for \code{format = "tibble"}.
\code{aps_format_p()} returns character p-values, never zero and
without significance stars.
}
\description{
S7 \code{tidy()}/\code{glance()} methods cover all 47 result classes.
Tables are extracted from the stored result objects, never re-derived
from a backend. Uncertainty is labelled when interval/SE columns exist
and its absence is declared otherwise; diagnostic and predictive
quantities are not causal effects. DRIS/CND indices are relative to
the reference norms, and the split-conformal guarantee is marginal.
}
\examples{
d <- aps_demo_data("dris_survey")
names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
               names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                        yield = "yield_t_ha", ratio_selection = "canonical")
z <- aps_dris(d[1:3, ], norms, id = "sample_id", method = "jones")
tidy(z)
glance(z)
aps_table_diagnosis(z, format = "tibble")
aps_format_p(c(0.04, 0.0001, NA))
}

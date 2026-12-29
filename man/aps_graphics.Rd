\name{aps_graphics}
\alias{aps_graphics}
\alias{autoplot}
\alias{theme_aps}
\alias{theme_aps_pub}
\alias{aps_palette}
\alias{scale_colour_aps}
\alias{scale_fill_aps}
\title{Graphics for agriPlantStress results}
\usage{
theme_aps(base_size = 11, ...)

theme_aps_pub(base_size = 12, ...)

aps_palette()

scale_colour_aps(...)

scale_fill_aps(...)
}
\arguments{
\item{base_size}{Base font size.}
\item{...}{Passed to \code{ggplot2::theme_minimal()} or the discrete scale.}
}
\value{
A ggplot2 theme, palette vector or scale. \code{autoplot()} methods
for all 47 result classes return a composable ggplot object and never
print; \code{plot()} draws it and returns it invisibly.
}
\description{
Figures are built from the same \code{tidy()} extraction as the
tables, so a figure can never disagree with the stored result.
Specialised figures exist for OJIP transients, DRIS/CND indices,
bootstrap intervals and rank probabilities, spectra, image-like
results and explanations; other classes use a declared generic
figure. Intervals are drawn only when stored; otherwise the caption
declares point values only. Captions state the uncertainty status,
NA/downsampling counts and the declared reading, alt text travels in
the labels and as the \code{aps_alt_text} attribute, and colour
(Okabe-Ito) is never the only encoding. Diagnostic and predictive
associations are not causal effects.
}
\examples{
d <- aps_demo_data("dris_survey")
names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
               names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                        yield = "yield_t_ha", ratio_selection = "canonical")
z <- aps_dris(d[1:3, ], norms, id = "sample_id", method = "jones")
p <- autoplot(z)
inherits(p, "ggplot")
aps_palette()
}

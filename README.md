# agriPlantStress

**Version 1.0.0 — Consolidated Scientific Release**

An R-first scientific package for integrated crop-stress research spanning
experimental design, physiology, nutrition, imaging, spectroscopy, sensor
fusion and uncertainty-aware predictive modelling.

## Layers
1. design/provenance/instrument QC
2. Falker chlorophyll + PAM + OJIP
3. IRGA + water relations
4. FLIR + RGB
5. nutrition + salinity + DRIS
6. CND + CoDA
7. spectroscopy + HSI + wavelets
8. fusion + multistress + early warning
9. leakage-aware ML/DL
10. calibration + conformal + XAI + model cards

## API stability
The stable 1.0.0 namespace contains **189 public exports**.
See `inst/specification/API_FREEZE_1.0.0.csv`.

## Core dependencies
Only S7 and cli are mandatory beyond R. Specialized scientific and predictive
backends remain optional.

## Installation

```r
remotes::install_github(
    "wep69/agriPlantStress",
    dependencies = TRUE,
    build_vignettes = TRUE,
    upgrade = "ask",
    force = FALSE
)
```

Faster installation without pre-built vignettes:

```r
pak::pak("wep69/agriPlantStress")
```

## Start here
`vignettes/v00-consolidated-scientific-workflow.Rmd`

### Tutorial completo (PT-BR)

Material de entrada para usuário novo, com **dados sintéticos discrepantes** e
verdade plantada, cobrindo a API inteira (189 exports, 47 classes S7):

- livro navegável: <https://wep69.github.io/agriPlantStress/tutorials/index.html>
- documento único autocontido: `tutorials/tutorial-completo.html`
- PDF (99 páginas): `tutorials/agriPlantStress-tutorial-1.0.0.pdf`
- achados de auditoria: `tutorials/RELATORIO-AO-AUTOR.md`

## Documentation site
<https://wep69.github.io/agriPlantStress/>

## Scientific boundary
A sensor feature, DRIS/CND imbalance, XAI importance or cross-validation score
is not by itself a causal fertilizer-response or deployment-validity claim.

## Windows validation
Follow `WINDOWS_LOCAL_VALIDATION_1.0.0.md`.

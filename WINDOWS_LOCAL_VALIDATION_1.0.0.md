# Windows local validation — agriPlantStress 1.0.0

## Toolchain
Install the current R release plus the Rtools version recommended by the
official CRAN Rtools page for your R version.

Command Prompt:

```bat
R --version
Rscript --version
where R
where Rscript
```

Inside R:

```r
Sys.which(c("make","gcc","g++"))
sessionInfo()
```

## Clean library

```r
dir.create("D:/Rlibs/agriPlantStress-1.0",recursive=TRUE,showWarnings=FALSE)
.libPaths(c("D:/Rlibs/agriPlantStress-1.0",.libPaths()))
install.packages(c("S7","cli","testthat","knitr","rmarkdown","readxl",
                   "units","tibble","waldo","covr"))
```

Optional scientific backends:

```r
install.packages(c(
 "fluorojip","gasanalyzer","plantecophys","photosynthesis","png",
 "compositions","zCompositions","prospectr","hyperSpec","waveslim",
 "ranger","xgboost","torch","DALEX","vip","yardstick"
))
```

Failure of an optional package must be recorded but must not prevent the core
package from installing.

## Validate historical sequence
For each available source snapshot 0.1.0 → 0.9.0, then 1.0.0:

```bat
R CMD build agriPlantStress
R CMD check --as-cran agriPlantStress_<VERSION>.tar.gz
```

The artifact `.tar.gz` files are frozen source-layout snapshots. Rebuild the
canonical R tarball locally.

## Final 1.0.0 check

```bat
R CMD build agriPlantStress
R CMD check --as-cran agriPlantStress_1.0.0.tar.gz
Rscript -e "testthat::test_local('agriPlantStress')"
```

Target:

```text
0 errors
0 warnings
0 notes
```

Document any unavoidable NOTE before public submission.

## API freeze

```r
library(agriPlantStress)
api <- read.csv(system.file("specification","API_FREEZE_1.0.0.csv",
                            package="agriPlantStress"))
stopifnot(setequal(api$symbol,getNamespaceExports("agriPlantStress")))
```

## Module smoke checks

```r
aps_capabilities()
aps_doctor()
aps_demo_data("clorofilog_cfl2060")
aps_demo_data("pam")
aps_demo_data("ojip")
aps_demo_data("nutrition_survey")
aps_demo_data("dris_survey")
aps_demo_data("cnd_macro")
aps_demo_data("ml_fusion")
```

Use `?aps_demo_data` if a historical demo key differs.

## Optional differential matrix
Exercise at least:
- OJIP: fluorojip
- gas exchange: gasanalyzer
- A-Ci: plantecophys / photosynthesis
- CND: compositions / zCompositions
- spectra: prospectr / hyperSpec
- wavelets: waveslim
- ML: ranger / xgboost / torch

## Clean-session install

```bat
R CMD INSTALL --library=D:/Rlibs/agriPlantStress-1.0 agriPlantStress_1.0.0.tar.gz
Rscript -e ".libPaths(c('D:/Rlibs/agriPlantStress-1.0',.libPaths())); library(agriPlantStress); packageVersion('agriPlantStress'); aps_capabilities()"
```

## Archive as validation evidence
Keep canonical R-build tarball, check directory, `00check.log`, `sessionInfo()`,
testthat output, optional-backend versions, SHA-256, API fingerprint and this
protocol.

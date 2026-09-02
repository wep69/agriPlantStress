param([string]$PackageDir=".\agriPlantStress")
$ErrorActionPreference="Stop"
R --version
Rscript --version
Rscript "$PackageDir\tools\validate_windows_1.0.0.R" "$PackageDir"
R CMD build "$PackageDir"
Write-Host "Then run: R CMD check --as-cran agriPlantStress_1.0.0.tar.gz"

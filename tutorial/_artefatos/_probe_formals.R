.libPaths(c("D:/Walter/R/Pacotes_criados/agriPlantStress/04_lib","D:/RLibrary","C:/Program Files/R/R-4.6.0/library"))
suppressPackageStartupMessages(library(agriPlantStress))
ns <- asNamespace("agriPlantStress")
exp <- sort(getNamespaceExports("agriPlantStress"))
con <- file("D:/Walter/R/Pacotes_criados/agriPlantStress/01_source/agriPlantStress/tutorial/_artefatos/api-formals.txt", "w", encoding="UTF-8")
for (f in exp) {
  obj <- tryCatch(get(f, envir = ns), error=function(e) NULL)
  if (!is.function(obj)) { writeLines(paste0("### ", f, "  [S7 class]"), con); next }
  writeLines(paste0("### ", f), con)
  fo <- formals(obj)
  if (!length(fo)) { writeLines("  (sem argumentos)", con); next }
  for (n in names(fo)) {
    d <- paste(deparse(fo[[n]]), collapse=" ")
    writeLines(sprintf("  %-22s = %s", n, if (!nzchar(trimws(d))) "<obrigatorio>" else d), con)
  }
}
close(con)
cat("ok\n")

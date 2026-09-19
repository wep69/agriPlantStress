.libPaths(c("D:/Walter/R/Pacotes_criados/agriPlantStress/04_lib","D:/RLibrary","C:/Program Files/R/R-4.6.0/library"))
suppressPackageStartupMessages(library(agriPlantStress))
ns  <- asNamespace("agriPlantStress")
exp <- sort(getNamespaceExports("agriPlantStress"))

out <- list()
for (f in exp) {
  obj <- tryCatch(get(f, envir = ns), error = function(e) NULL)
  is_fun  <- is.function(obj)
  is_s7   <- inherits(obj, "S7_class") || inherits(obj, "S7_object")
  fo <- if (is_fun) formals(obj) else NULL
  out[[length(out)+1L]] <- data.frame(
    symbol = f,
    kind = if (is_s7) "S7_class" else if (is_fun) "function" else class(obj)[1],
    n_args = if (is_fun) length(fo) else NA_integer_,
    required = if (is_fun) sum(vapply(fo, function(z) identical(z, quote(expr=)) || (is.symbol(z) && !nzchar(as.character(z))) , logical(1))) else NA_integer_,
    args = if (is_fun) paste(names(fo), collapse = "|") else "",
    stringsAsFactors = FALSE
  )
}
api <- do.call(rbind, out)
write.csv(api, "D:/Walter/R/Pacotes_criados/agriPlantStress/01_source/agriPlantStress/tutorial/_artefatos/api-inventario.csv", row.names = FALSE)

cat("versao:", as.character(packageVersion("agriPlantStress")), "\n")
cat("exports:", length(exp), "\n")
cat("funcoes:", sum(api$kind=="function"), "\n")
cat("classes S7:", sum(api$kind=="S7_class"), "\n\n")
cat("--- classes ---\n"); print(sort(api$symbol[api$kind=="S7_class"]))
cat("\n--- S3 methods no namespace ---\n")
s3 <- sort(grep("^(print|summary|plot|predict|as\\.data\\.frame|format|coef|confint|fitted|residuals|update|str)\\.", ls(ns), value=TRUE))
print(s3)

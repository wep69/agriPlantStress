# _common.R -----------------------------------------------------------------
# Infraestrutura compartilhada por todos os capítulos.
# Nada aqui descreve comportamento do pacote: só formatação, cache, registro
# de uso e registro de decisões. Toda afirmação sobre o pacote vem de execução.

## --- biblioteca local e pacotes ---------------------------------------------
local_lib <- "D:/Walter/R/Pacotes_criados/agriPlantStress/04_lib"
if (dir.exists(local_lib) && !(local_lib %in% .libPaths())) {
  .libPaths(c(local_lib, .libPaths()))
}
suppressPackageStartupMessages({
  library(agriPlantStress)
  library(ggplot2)
  library(patchwork)
})

ART <- "_artefatos"
dir.create(ART, showWarnings = FALSE, recursive = TRUE)

## --- formatação em convenção PT-BR (vírgula decimal) ------------------------
fmt <- function(x, d = 3) {
  x <- suppressWarnings(as.numeric(x))
  if (length(x) == 0L) return("NA")
  out <- formatC(round(x, d), format = "f", digits = d,
                 big.mark = "", decimal.mark = ",")
  out[is.na(x)] <- "NA"
  trimws(out)
}

pct <- function(x, d = 1) paste0(fmt(100 * as.numeric(x), d), "%")

fmtp <- function(p, d = 4) {
  p <- suppressWarnings(as.numeric(p))
  vapply(p, function(v) {
    if (is.na(v)) return("NA")
    if (v < 1e-4) return(sub("\\.", ",", format(v, scientific = TRUE, digits = 3)))
    fmt(v, d)
  }, character(1))
}

## --- tabelas que funcionam em HTML e PDF ------------------------------------
tab <- function(x, caption = NULL, digits = 3, ...) {
  k <- knitr::kable(x, caption = caption, digits = digits, booktabs = TRUE,
                    row.names = FALSE, linesep = "",
                    format.args = list(decimal.mark = ",", big.mark = ""), ...)
  if (requireNamespace("kableExtra", quietly = TRUE) &&
      (knitr::is_html_output() || knitr::is_latex_output())) {
    k <- kableExtra::kable_styling(
      k,
      latex_options = if (knitr::is_latex_output())
        c("scale_down", "HOLD_position") else NULL,
      bootstrap_options = c("striped", "condensed"), full_width = FALSE)
  }
  k
}

## --- veredito derivado dos números (nunca digitado na prosa) ----------------
verbo <- function(v) if (isTRUE(v < 0)) "perde" else "ganha"

sim_nao <- function(cond) if (isTRUE(cond)) "sim" else "não"

## --- extratores tolerantes --------------------------------------------------
df_de <- function(x) {
  if (is.data.frame(x)) return(x)
  for (nm in names(x)) if (is.data.frame(x[[nm]]) && nrow(x[[nm]])) return(x[[nm]])
  stop("nenhum componente data.frame em: ", paste(names(x), collapse = ", "))
}

p_de <- function(x) {
  alvos <- c("p_value", "p_boot", "p.value", "p", "Pr(>F)", "pval")
  puxa <- function(z) {
    for (a in alvos) if (a %in% names(z)) {
      v <- suppressWarnings(as.numeric(z[[a]])); v <- v[!is.na(v)]
      if (length(v)) return(v[1])
    }
    NA_real_
  }
  if (is.list(x) && !is.data.frame(x)) {
    v <- puxa(x); if (!is.na(v)) return(v)
    for (nm in names(x)) if (is.data.frame(x[[nm]]) && nrow(x[[nm]])) {
      v <- puxa(x[[nm]]); if (!is.na(v)) return(v)
    }
    return(NA_real_)
  }
  puxa(x)
}

## --- captura de erro/aviso como texto (para mostrar recusas) ---------------
capturar <- function(expr) {
  avisos <- character()
  valor <- withCallingHandlers(
    tryCatch(expr, error = function(e) structure(
      list(msg = conditionMessage(e)), class = "aps_erro_capturado")),
    warning = function(w) {
      avisos <<- c(avisos, conditionMessage(w))
      invokeRestart("muffleWarning")
    },
    message = function(m) invokeRestart("muffleMessage")
  )
  list(valor = valor, avisos = unique(avisos),
       erro = inherits(valor, "aps_erro_capturado"))
}

rotulo_captura <- function(cap) {
  if (cap$erro) return(paste0("ERRO: ", cap$valor$msg))
  if (length(cap$avisos)) return(paste0("AVISO: ", paste(cap$avisos, collapse = " | ")))
  "OK"
}

## --- guarda de semente (nunca deixa o pacote sequestrar o gerador) ----------
preservando_semente <- function(expr) {
  tinha <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  antes <- if (tinha) get(".Random.seed", envir = .GlobalEnv) else NULL
  on.exit({
    if (tinha) assign(".Random.seed", antes, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  force(expr)
}

## --- cache com assinatura do código que gerou -------------------------------
cache_rds <- function(chave, expr, deps = NULL) {
  assinatura <- paste(c(deparse(substitute(expr)),
                        if (!is.null(deps)) deparse(deps)), collapse = "\n")
  f <- file.path(ART, paste0("cache-", chave, ".rds"))
  if (file.exists(f)) {
    obj <- readRDS(f)
    if (is.list(obj) && identical(obj[[".assinatura"]], assinatura))
      return(obj[[".valor"]])
    message("cache '", chave, "' descartado: o codigo do bloco mudou")
  }
  val <- force(expr)
  saveRDS(list(.assinatura = assinatura, .valor = val), f)
  val
}

## --- registro de uso da API (base da auditoria de cobertura) ---------------
USO <- new.env(parent = emptyenv()); USO$reg <- list()
usar <- function(fn, ...) {
  a <- list(...)
  USO$reg[[length(USO$reg) + 1L]] <- list(
    fn = fn,
    args = vapply(a, function(v) paste(format(v), collapse = "/"), character(1)))
  invisible(TRUE)
}

# registra um método S3 lendo o nome do primeiro formal (x vs object)
usar_s3 <- function(m, valor, ...) {
  ns <- asNamespace("agriPlantStress")
  if (!exists(m, envir = ns, inherits = FALSE)) {
    message("usar_s3: o metodo '", m, "' nao existe, registro ignorado")
    return(invisible(FALSE))
  }
  prim <- names(formals(get(m, envir = ns)))[1]
  do.call(usar, c(list(m), stats::setNames(list(valor), prim), list(...)))
}

salvar_uso <- function(cap)
  saveRDS(USO$reg, file.path(ART, paste0("uso-", cap, ".rds")))

## --- registro de decisões (todo capítulo fecha com uma) --------------------
DEC <- list()
decidir <- function(capitulo, decisao, porque, evidencia) {
  DEC[[length(DEC) + 1L]] <<- data.frame(capitulo, decisao, porque, evidencia,
                                         stringsAsFactors = FALSE)
  invisible(TRUE)
}
salvar_decisoes <- function(cap)
  if (length(DEC)) saveRDS(do.call(rbind, DEC),
                           file.path(ART, paste0("dec-", cap, ".rds")))

## --- opções de exibição -----------------------------------------------------
options(width = 110)
set.seed(20260902L)

`%||%` <- function(a, b) if (is.null(a)) b else a



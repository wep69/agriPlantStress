# Fase 2 - sondagem de comportamento. Descartável. Não é entregável.
source("_common.R", encoding = "UTF-8")
source("_data/simular_discrepantes.R", encoding = "UTF-8")
cen <- readRDS("_data/cenarios.rds")

ck <- function(rotulo, expr) {
  cat("\n##### ", rotulo, "\n", sep = "")
  cap <- capturar(expr)
  if (cap$erro) { cat("ERRO: ", cap$valor$msg, "\n", sep = ""); return(invisible(cap)) }
  if (length(cap$avisos)) cat("AVISO: ", paste(cap$avisos, collapse = " | "), "\n", sep = "")
  v <- cap$valor
  if (is.data.frame(v)) { cat("data.frame ", nrow(v), "x", ncol(v), "\n", sep=""); print(utils::head(v, 4)) }
  else if (is.list(v)) { cat("list: ", paste(names(v), collapse=", "), "\n", sep="") }
  else { cat(class(v)[1], ": ", paste(utils::head(format(v), 8), collapse=" "), "\n", sep="") }
  invisible(cap)
}

cat("=========== S1 FUNDAMENTOS ===========\n")
f <- cen$fundamentos$dados
ck("aps_qc(data.frame)", aps_qc(f))
ck("aps_qc action=error", aps_qc(f, action = "error"))
q <- aps_qc(f)
cat("\n-- regras disparadas (summary) --\n"); print(q$summary)
cat("\n-- verdade plantada --\n"); print(cen$fundamentos$verdade)
ck("aps_data chave nao unica", aps_data(f, key = c("plant_id", "day")))
ck("aps_validate data.frame", aps_validate(f, strict = FALSE))

cat("\n=========== S2 CLOROFILA ===========\n")
ck("aps_clorofilog 2060 (ICF negativo)", aps_clorofilog(cen$clorofila$cfl2060$dados, model = "CFL2060"))
ck("aps_clorofilog 1030 (ICF > 100)", aps_clorofilog(cen$clorofila$cfl1030$dados, model = "CFL1030"))

cat("\n=========== S3 PAM ===========\n")
p <- cen$pam$dados
ck("aps_pam (Fo>Fm)", aps_pam(p))
pm <- tryCatch(aps_pam(p), error = function(e) NULL)
if (!is.null(pm)) {
  ck("aps_fvfm", aps_fvfm(pm))
  ck("aps_yii (Fmp NA)", aps_yii(pm))
  ck("aps_npq (Fmp NA)", aps_npq(pm))
  ck("aps_qp", aps_qp(pm)); ck("aps_ql", aps_ql(pm))
  ck("aps_etr sem absorptance", aps_etr(pm, PAR = "PAR"))
  ck("aps_pam_qc", aps_pam_qc(pm))
}

cat("\n=========== S4 OJIP ===========\n")
o <- cen$ojip$traco$dados
oj <- tryCatch(aps_ojip(o, time="time_us", fluorescence="fluorescence_a.u.",
                        id="sample_id", treatment="treatment", time_unit="us"),
               error = function(e) structure(list(msg=conditionMessage(e)), class="e"))
if (inherits(oj, "e")) cat("aps_ojip ERRO:", oj$msg, "\n") else {
  ck("aps_ojip_steps", aps_ojip_steps(oj))
  ck("aps_ojip_qc", aps_ojip_qc(oj))
  ck("aps_jip", aps_jip(oj))
}
ck("aps_jip SEM F300", aps_jip(cen$ojip$sem_k$dados))

cat("\n=========== S5 IRGA ===========\n")
ck("aps_irga (A<0, Ci>Ca, gs=0)", aps_irga(cen$irga$spot$dados))
i <- tryCatch(aps_irga(cen$irga$spot$dados), error=function(e) NULL)
if (!is.null(i)) { ck("aps_wue", aps_wue(i)); ck("aps_irga_qc", aps_irga_qc(i)) }

cat("\n=========== S6 AGUA ===========\n")
w <- cen$agua$rwc$dados
ck("aps_rwc (fresh>turgid)", aps_rwc(w$fresh_g, w$turgid_g, w$dry_g))
ck("aps_rwc (turgid NA)", aps_rwc(w$fresh_g[12], w$turgid_g[12], w$dry_g[12]))
ck("aps_pressure_chamber", aps_pressure_chamber(w, psi = "psi_leaf_MPa",
     input = "negative_water_potential"))

cat("\n=========== S7 TERMICO ===========\n")
t7 <- cen$termico_rgb$pares$dados
ck("aps_cwsi (Tdry<Twet)", aps_cwsi(t7$Tleaf_truth_C, t7$Twet_demo_C, t7$Tdry_demo_C))
ck("aps_cwsi (normal)", aps_cwsi(t7$Tleaf_truth_C[1], t7$Twet_demo_C[1], t7$Tdry_demo_C[1]))

cat("\n=========== S8 NUTRICAO ===========\n")
n8 <- cen$nutricao$dados
ck("aps_nutrition (zero, negativo, unidade)", aps_nutrition(n8,
     nutrients = c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct")))

cat("\n=========== S10 CND ===========\n")
k <- cen$cnd$zeros$dados
names(k)[match(c("N","P","K","Ca","Mg","S"), names(k))] <- c("N","P","K","Ca","Mg","S")
ck("aps_cnd_composition (zero estrutural)", aps_cnd_composition(k,
     nutrients = c("N","P","K","Ca","Mg","S")))
ck("aps_coda_zero_replace pseudocount",
   aps_coda_zero_replace(as.matrix(k[, c("N","P","K","Ca","Mg","S")]), method = "pseudocount"))

cat("\n=========== S11 ESPECTRO ===========\n")
sp <- cen$espectro$longo$dados
ck("aps_spectrum (lambda irregular)", aps_spectrum(sp, id = "sample_id",
     wavelength = "wavelength_nm", value = "reflectance"))

cat("\n=========== S12 WAVELET ===========\n")
ck("aps_wave_time nao potencia 2", aps_wave_time(
   data.frame(t = seq_along(cen$wavelet$nao_potencia), v = cen$wavelet$nao_potencia),
   value = "v", time = "t"))
ck("aps_wave_time com NaN", aps_wave_time(
   data.frame(t = seq_along(cen$wavelet$com_nan), v = cen$wavelet$com_nan),
   value = "v", time = "t"))
ck("aps_wave_time constante", aps_wave_time(
   data.frame(t = seq_along(cen$wavelet$constante), v = cen$wavelet$constante),
   value = "v", time = "t"))

cat("\n=========== S14 ML ===========\n")
ml <- cen$ml$dados
sp14 <- aps_split(ml, method = "group", id_cols = "field_id", seed = 123)
ck("aps_leakage_check", aps_leakage_check(sp14))
tr <- aps_split_data(sp14, "train"); ca <- aps_split_data(sp14, "calibration"); te <- aps_split_data(sp14, "test")
ck("aps_train glm separacao perfeita", aps_train(tr, "stress_binary", c("SPAD","FvFm","PhiPSII","A"),
     "classification", "glm"))

cat("\n=========== S15 CONFORMAL ===========\n")
ck("aps_conformal cobertura", {
  reg <- aps_train(tr, "severity_target", c("SPAD","FvFm","PhiPSII","A"), "regression", "lm")
  cf <- aps_conformal(reg, ca, alpha = .10)
  pr <- aps_conformal_predict(reg, cf, te)
  cov <- mean(te$severity_target >= pr$lower & te$severity_target <= pr$upper)
  list(quantile = cf@quantile, cobertura_teste = cov, n_teste = nrow(te))
})

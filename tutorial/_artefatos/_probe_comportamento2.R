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
  else if (S7::S7_inherits(v)) { cat("S7 ", class(v)[1], " | slots: ", paste(names(v), collapse=", "), "\n", sep="") }
  else if (is.list(v)) { cat("list: ", paste(names(v), collapse=", "), "\n", sep="") }
  else if (is.atomic(v)) { cat(class(v)[1], "[", length(v), "]: ", paste(utils::head(v, 8), collapse=" "), "\n", sep="") }
  else cat("objeto ", class(v)[1], "\n", sep="")
  invisible(cap)
}

mm <- function(df, prof) aps_measurement(df, aps_instrument(type = prof$type, profile = prof$profile),
        aps_protocol(aps_instrument(type = prof$type, profile = prof$profile), "PROBE"))

cat("=========== S1 via AgriMeasurement ===========\n")
f <- cen$fundamentos$dados
mf <- mm(f, list(type = "chlorophyll_meter", profile = "generic_spad"))
q <- aps_qc(mf)
cat("-- summary --\n"); print(q$summary)
cat("-- verdade --\n"); print(cen$fundamentos$verdade)

cat("\n=========== S2 CLOROFILA ===========\n")
ck("aps_clorofilog 2060 (ICF negativo)", aps_clorofilog(cen$clorofila$cfl2060$dados, model = "CFL2060"))
ck("aps_clorofilog 1030 (ICF>100)", aps_clorofilog(cen$clorofila$cfl1030$dados, model = "CFL1030"))
ck("aps_clorofilog QC 2060", {
  x <- aps_clorofilog(cen$clorofila$cfl2060$dados, model = "CFL2060")
  qc <- tryCatch(aps_qc(mm(cen$clorofila$cfl2060$dados,
        list(type="chlorophyll_meter", profile="falker_clorofilog_cfl2060"))), error=function(e) e)
  qc
})

cat("\n=========== S3 PAM ===========\n")
p <- cen$pam$dados
ck("aps_pam (Fo>Fm)", aps_pam(p))
pm <- tryCatch(aps_pam(p), error = function(e) NULL)
if (!is.null(pm)) {
  ck("aps_fvfm", aps_fvfm(pm))
  ck("aps_yii", aps_yii(pm)); ck("aps_npq", aps_npq(pm))
  ck("aps_qp", aps_qp(pm)); ck("aps_ql", aps_ql(pm))
  ck("aps_etr com PAR so", aps_etr(pm, PAR="PAR"))
  ck("aps_etr com absorptance+psii", aps_etr(pm, PAR="PAR", absorptance=0.85, psii_fraction=0.5))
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
  ck("aps_pi_abs", aps_pi_abs(aps_jip(oj)))
  ck("aps_ojip_wave_ready", aps_ojip_wave_ready(oj, n=128))
}
ck("aps_jip SEM F300", aps_jip(cen$ojip$sem_k$dados))

cat("\n=========== S5 IRGA ===========\n")
ck("aps_irga (A<0,Ci>Ca,gs=0)", aps_irga(cen$irga$spot$dados))
i <- tryCatch(aps_irga(cen$irga$spot$dados), error=function(e) NULL)
if (!is.null(i)) { ck("aps_wue", aps_wue(i)); ck("aps_irga_qc", aps_irga_qc(i))
  ck("aps_gas_exchange", aps_gas_exchange(i)) }
ck("aps_aci sem backend", aps_aci(cen$irga$aci$dados))
ck("aps_light_response descritivo", aps_light_response(aps_irga(transform(cen$irga$luz$dados, A=A))))
ck("aps_irga em colunas LI-COR (espera erro)", aps_irga(cen$irga$licor$dados))

cat("\n=========== S6 AGUA ===========\n")
w <- cen$agua$rwc$dados
ck("aps_rwc (fresh>turgid -> >100)", aps_rwc(w$fresh_g, w$turgid_g, w$dry_g))
ck("aps_rwc (turgid NA)", aps_rwc(w$fresh_g[12], w$turgid_g[12], w$dry_g[12]))
ck("aps_pressure_chamber negativo", aps_pressure_chamber(w, psi="psi_leaf_MPa",
     input="negative_water_potential"))
ck("aps_pressure_chamber positivo->neg", aps_pressure_chamber(w, psi="balancing_pressure_MPa",
     input="positive_balancing_pressure"))
ck("aps_water_status", aps_water_status(psi=w$psi_leaf_MPa[1:5], rwc=aps_rwc(w$fresh_g[1:5], w$turgid_g[1:5], w$dry_g[1:5])))
ck("aps_porometer", aps_porometer(cen$agua$poro$dados))

cat("\n=========== S7 TERMICO/RGB ===========\n")
t7 <- cen$termico_rgb$pares$dados
ck("aps_cwsi (Tdry<Twet linha2)", aps_cwsi(t7$Tleaf_truth_C, t7$Twet_demo_C, t7$Tdry_demo_C))
ck("aps_cwsi normal linha1", aps_cwsi(t7$Tleaf_truth_C[1], t7$Twet_demo_C[1], t7$Tdry_demo_C[1]))
ck("aps_coregister identity", {
  th <- aps_thermal(matrix(25, 4, 4))
  rgb <- aps_rgb(array(0.5, dim=c(4,4,3)))
  aps_coregister(th, rgb, method = "identity")
})

cat("\n=========== S8 NUTRICAO ===========\n")
n8 <- cen$nutricao$dados
ck("aps_nutrition", aps_nutrition(n8, nutrients=c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct")))
ck("aps_nutrition_convert", aps_nutrition_convert(n8, target="percent"))
ck("aps_sufficiency", aps_sufficiency(aps_nutrition(n8, nutrients=c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct")),
   aps_demo_data("sufficiency_ranges")))
ck("aps_salinity", aps_salinity(cen$nutricao$dados, EC="Zn_mg_kg", Na="N_pct", K="K_pct"))
ck("aps_na_k", aps_na_k(n8$Na_pct, n8$K_pct))

cat("\n=========== S9 DRIS ===========\n")
dr <- cen$dris$cheio
dr2 <- dr; names(dr2)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(dr2))] <- c("N","P","K","Ca","Mg","S")
ck("aps_dris_norms canônico", aps_dris_norms(dr2, c("N","P","K","Ca","Mg","S"), yield="yield_t_ha"))
nn <- aps_dris_norms(dr2, c("N","P","K","Ca","Mg","S"), yield="yield_t_ha")
ck("aps_dris jones", aps_dris(dr2[1:12,], nn, id="sample_id", method="jones"))
ck("aps_dris beaufils", aps_dris(dr2[1:12,], nn, id="sample_id", method="beaufils"))
ck("aps_dris elwali", aps_dris(dr2[1:12,], nn, id="sample_id", method="elwali_gascho"))
dd <- aps_dris(dr2[1:12,], nn, id="sample_id", method="jones")
ck("aps_dris_nbi", aps_dris_nbi(dd)); ck("aps_dris_rank", aps_dris_rank(dd))
ck("aps_dris_bootstrap", aps_dris_bootstrap(nn, dr2, B=20, id="sample_id"))

cat("\n=========== S10 CND ===========\n")
k <- cen$cnd$limpo
kk <- k; names(kk)[match(c("N","P","K","Ca","Mg","S"),names(kk))] <- c("N","P","K","Ca","Mg","S")
ck("aps_cnd_composition limpo", aps_cnd_composition(kk, nutrients=c("N","P","K","Ca","Mg","S")))
cz <- cen$cnd$zeros$dados
ck("aps_cnd_composition com zero (default)", aps_cnd_composition(cz, nutrients=c("N","P","K","Ca","Mg","S")))
ck("aps_cnd_composition zero_method=pseudocount", aps_cnd_composition(cz, nutrients=c("N","P","K","Ca","Mg","S"), zero_method="pseudocount"))
comp <- aps_cnd_composition(kk, nutrients=c("N","P","K","Ca","Mg","S"))
ck("aps_cnd_clr", aps_cnd_clr(comp)); ck("aps_cnd_alr", aps_cnd_alr(comp))
ck("aps_cnd_basis", aps_cnd_basis(comp, "helmert"))
B <- aps_cnd_basis(comp, "helmert")
ck("aps_cnd_ilr", aps_cnd_ilr(comp, B))
ck("aps_cnd_validate", aps_cnd_validate(comp))
nn2 <- aps_cnd_norms(comp, yield="yield_t_ha")
ck("aps_cnd_norms", nn2@norms)
ck("aps_cnd_indices", aps_cnd_indices(comp, nn2, id="sample_id"))
ci <- aps_cnd_indices(comp, nn2, id="sample_id")
ck("aps_cnd_distance", aps_cnd_distance(ci, "mahalanobis"))
ck("aps_cnd_pca", aps_cnd_pca(comp))
ck("aps_cnd_bootstrap", aps_cnd_bootstrap(nn2, comp, B=20, id="sample_id"))
ck("aps_cnd_status", aps_cnd_status(ci))
ck("aps_compare_compositions", aps_compare_compositions(comp))

cat("\n=========== S11 ESPECTRO ===========\n")
sp <- cen$espectro$longo$dados
ck("aps_spectrum (lambda irregular)", aps_spectrum(sp, id="sample_id", wavelength="wavelength_nm", value="reflectance"))
sx <- tryCatch(aps_spectrum(sp, id="sample_id", wavelength="wavelength_nm", value="reflectance"), error=function(e) NULL)
if(!is.null(sx)) { ck("aps_spectral_qc", aps_spectral_qc(sx))
  ck("aps_spectral_preprocess snv", aps_spectral_preprocess(sx, "snv"))
  ck("aps_indices", aps_indices(sx)) }
sf <- aps_demo_data("spectra")
sxf <- aps_spectrum(sf, id="sample_id", wavelength="wavelength_nm", value="reflectance")
ck("aps_indices limpo", aps_indices(sxf))
ck("aps_spectral_resample", aps_spectral_resample(sxf, seq(400, 900, by=5)))

cat("\n=========== S12 WAVELET ===========\n")
ck("aps_wave_time pot2", aps_wave_time(data.frame(t=1:64, v=cen$wavelet$potencia2), "v","t"))
ck("aps_wave_time nao-pot2", aps_wave_time(data.frame(t=1:50, v=cen$wavelet$nao_potencia), "v","t"))
ck("aps_wave_time NaN", aps_wave_time(data.frame(t=1:64, v=cen$wavelet$com_nan), "v","t"))
ck("aps_wave_time constante", aps_wave_time(data.frame(t=1:32, v=cen$wavelet$constante), "v","t"))

cat("\n=========== S13 FUSAO ===========\n")
ck("aps_sensor_fusion", aps_sensor_fusion(
  list(phys=cen$fusao$phys, chem=cen$fusao$chem, spec=cen$fusao$spec), by="sample_id"))
ck("aps_multistress", aps_multistress(cen$fusao$ctx, stress_cols=c("severity_true","biomass_g")))
ck("aps_stress_fingerprint", aps_stress_fingerprint(cen$fusao$ctx, stress="treatment", features=c("severity_true","biomass_g")))
ck("aps_early_warning", aps_early_warning(aps_demo_data("early_warning"), feature="SPAD", time="day", group="plant_id"))

cat("\n=========== S14 ML ===========\n")
ml <- cen$ml$dados
sp14 <- aps_split(ml, method="group", id_cols="field_id", seed=123)
ck("aps_leakage_check", aps_leakage_check(sp14))
tr <- aps_split_data(sp14,"train"); ca <- aps_split_data(sp14,"calibration"); te <- aps_split_data(sp14,"test")
ck("aps_train lm", aps_train(tr,"severity_target",c("SPAD","FvFm","PhiPSII","A"),"regression","lm"))
rg <- aps_train(tr,"severity_target",c("SPAD","FvFm","PhiPSII","A"),"regression","lm")
ck("aps_evaluate", aps_evaluate(rg, te))
ck("aps_train glm sep-perfeita", aps_train(tr,"stress_binary",c("SPAD","FvFm","PhiPSII","A"),"classification","glm"))
ck("aps_folds", aps_folds(tr, v=3, id_cols="field_id"))

cat("\n=========== S15 CONFORMAL/XAI ===========\n")
ck("aps_conformal cobertura", {
  cf <- aps_conformal(rg, ca, alpha=.10); pr <- aps_conformal_predict(rg, cf, te)
  list(quantile=cf@quantile, cobertura=mean(te$severity_target>=pr$lower & te$severity_target<=pr$upper))
})
ck("aps_explain", aps_explain(rg, te, repeats=2))
ck("aps_model_card", aps_model_card(rg, split=sp14, evaluation=aps_evaluate(rg,te)))


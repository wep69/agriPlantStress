source("_common.R", encoding = "UTF-8")
cen <- readRDS("_data/cenarios.rds")
ck <- function(rotulo, expr) {
  cat("\n##### ", rotulo, "\n", sep = "")
  cap <- capturar(expr)
  if (cap$erro) { cat("ERRO: ", cap$valor$msg, "\n", sep = ""); return(invisible(cap)) }
  if (length(cap$avisos)) cat("AVISO: ", paste(cap$avisos, collapse = " | "), "\n", sep = "")
  v <- cap$valor
  if (is.data.frame(v)) { cat("df ", nrow(v), "x", ncol(v), "\n", sep=""); print(utils::head(v, 6)) }
  else if (S7::S7_inherits(v)) cat("S7 ", class(v)[1], "\n", sep="")
  else if (is.list(v)) { cat("list: ", paste(names(v), collapse=", "), "\n", sep=""); print(v) }
  else if (is.atomic(v)) cat(class(v)[1], "[", length(v), "]\n", sep="")
  else cat("objeto ", class(v)[1], "\n", sep="")
  invisible(cap)
}
mm <- function(df, prof) aps_measurement(df, aps_instrument(type=prof$type, profile=prof$profile),
        aps_protocol(aps_instrument(type=prof$type, profile=prof$profile), "PROBE"))

cat("=== QC summaries ===\n")
ck("QC falker 2060 (ICF neg, >100 se 1030)", {
  q <- aps_qc(mm(cen$clorofila$cfl2060$dados, list(type="chlorophyll_meter", profile="falker_clorofilog_cfl2060")))
  list(flags=subset(q$flags, any_flag), summary=q$summary)
})
ck("QC falker 1030", {
  q <- aps_qc(mm(cen$clorofila$cfl1030$dados, list(type="chlorophyll_meter", profile="falker_clorofilog_cfl1030")))
  q$summary
})
ck("QC SPAD fora de escala", {
  d <- cen$fundamentos$dados[1:20, ]; d$SPAD[3] <- 137; d$SPAD[4] <- -9
  q <- aps_qc(mm(d, list(type="chlorophyll_meter", profile="generic_spad")))
  list(summary=q$summary, linhas=which(q$flags$spad_outside_instrument_scale))
})
ck("PAM QC (Fo>Fm)", {
  p <- aps_pam(cen$pam$dados); q <- aps_pam_qc(p)
  list(summary=q$summary, n_any=sum(q$flags$any_flag %||% rep(0,nrow(q$flags))))
})
ck("OJIP QC (tempo dup/invertido, ruido)", {
  o <- aps_ojip(cen$ojip$traco$dados, time="time_us", fluorescence="fluorescence_a.u.",
                id="sample_id", treatment="treatment", time_unit="us")
  q <- aps_ojip_qc(o); list(summary=q$summary)
})
ck("IRGA QC (A<0,Ci>Ca,VPD)", {
  i <- aps_irga(cen$irga$spot$dados); q <- aps_irga_qc(i); list(summary=q$summary)
})

cat("\n=== CND ===\n")
U <- setNames(rep("%", 6), c("N","P","K","Ca","Mg","S"))
kk <- cen$cnd$limpo$dados
ck("cnd_composition limpo", aps_cnd_composition(kk, nutrients=c("N","P","K","Ca","Mg","S"), units = U))
cz <- cen$cnd$zeros$dados
cz0 <- cz[cz$Ca > 0, ]   # isola o zero estrutural, remove a parte negativa plantada
ck("cnd_composition zero default(erro)", aps_cnd_composition(cz0, nutrients=c("N","P","K","Ca","Mg","S"), units = U))
ck("cnd_composition zero pseudocount", {
  z <- aps_cnd_composition(cz0, nutrients=c("N","P","K","Ca","Mg","S"), units = U,
        zero_method="pseudocount", pseudocount=0.001)
  list(zero_method=z@zero_method, min=min(z@composition))
})
ck("cnd_composition parte negativa Ca=-0.4 (deve recusar)", aps_cnd_composition(cz[7,], nutrients=c("N","P","K","Ca","Mg","S"), units = setNames(rep("%", 6), c("N","P","K","Ca","Mg","S"))))
comp <- aps_cnd_composition(kk, nutrients=c("N","P","K","Ca","Mg","S"), units = setNames(rep("%", 6), c("N","P","K","Ca","Mg","S")))
ck("cnd_clr rowSums~0", { cl <- aps_cnd_clr(comp); max(abs(rowSums(cl))) })
B <- aps_cnd_basis(comp, "helmert")
ck("cnd_basis B'B=I", { Bm <- as.matrix(B); max(abs(crossprod(Bm)-diag(ncol(Bm)))) })
ck("cnd_ilr round-trip", {
  z <- aps_cnd_ilr(comp, B)
  back <- aps_cnd_inverse_ilr(as.matrix(z)[1:3,,drop=FALSE], B, total=100)
  list(dim=dim(back), rowsums=range(rowSums(back)))
})
ck("cnd_validate", aps_cnd_validate(comp)@valid %||% aps_cnd_validate(comp))
nn2 <- aps_cnd_norms(comp, yield="yield_t_ha")
ck("cnd_norms reference", nn2@reference_definition)
ci <- aps_cnd_indices(comp, nn2, id="sample_id")
ck("cnd_indices head", utils::head(ci@indices, 5))
ck("cnd_distance", utils::head(aps_cnd_distance(ci, "mahalanobis"), 4))
ck("cnd_status", utils::head(aps_cnd_status(ci), 4))
ck("cnd_bootstrap B=25", aps_cnd_bootstrap(nn2, comp, B=25, id="sample_id"))
ck("cnd_pca", { p <- aps_cnd_pca(comp); list(names=names(p), load=head(p$part_loadings)) })
ck("compare_compositions", aps_compare_compositions(comp))

cat("\n=== DRIS multimetodo ===\n")
dr <- cen$dris$cheio
nn <- aps_dris_norms(dr, c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"), yield="yield_t_ha")
ck("dris_norms ratios", utils::head(nn@norms, 4))
for (m in c("jones","beaufils","elwali_gascho")) {
  d <- aps_dris(dr[1:12,], nn, id="sample_id", method=m)
  cat("  metodo", m, "| NBI range:", paste(round(range(aps_dris_nbi(d)),3), collapse=" a "), "\n")
}
d1 <- aps_dris(dr[1:12,], nn, id="sample_id", method="jones")
ck("dris_rank", utils::head(aps_dris_rank(d1), 4))
ck("dris_status", utils::head(aps_dris_status(d1), 4))
ck("dris_bootstrap B=25", { b <- aps_dris_bootstrap(nn, dr, B=25, id="sample_id"); b@B })
ck("dris population pequena n=11", {
  np <- aps_dris_norms(cen$dris$pequeno, c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"), yield="yield_t_ha")
  nrow(np@norms)
})

cat("\n=== FUSAO ===\n")
ck("sensor_fusion", aps_sensor_fusion(list(phys=cen$fusao$phys, chem=cen$fusao$chem, spec=cen$fusao$spec), by="sample_id"))
ck("multistress", aps_multistress(cen$fusao$ctx, stress_cols=c("severity_true","biomass_g")))
ck("stress_fingerprint", aps_stress_fingerprint(cen$fusao$ctx, stress="treatment", features=c("severity_true","biomass_g")))
fp <- aps_stress_fingerprint(cen$fusao$ctx, stress="treatment", features=c("severity_true","biomass_g"))
ck("stress_severity", aps_stress_severity(cen$fusao$ctx, features=c("severity_true"), reference=1:30, directions=-1))
ck("early_warning", aps_early_warning(aps_demo_data("early_warning"), feature="SPAD", time="day", group="plant_id"))
ew <- aps_early_warning(aps_demo_data("early_warning"), feature="SPAD", time="day", group="plant_id")
ck("detection_time", aps_detection_time(ew))
ck("fingerprint_distance", aps_stress_fingerprint_distance(fp))
ck("multiblock", aps_multiblock(list(a=cen$fusao$phys, b=cen$fusao$chem), by="sample_id"))

cat("\n=== ML/CONFORMAL ===\n")
ml <- cen$ml$dados
sp <- aps_split(ml, method="group", id_cols="field_id", seed=123)
ck("leakage_check", aps_leakage_check(sp))
tr <- aps_split_data(sp,"train"); ca <- aps_split_data(sp,"calibration"); te <- aps_split_data(sp,"test")
pr <- c("SPAD","FvFm","PhiPSII","A")
rg <- aps_train(tr,"severity_target",pr,"regression","lm")
ck("evaluate lm", aps_evaluate(rg, te))
ck("train glm sep-perfeita", { m <- aps_train(tr,"stress_binary",pr,"classification","glm"); m@task })
cl <- aps_train(tr,"stress_binary",pr,"classification","glm")
ck("predict prob", utils::head(aps_predict(cl, te, "prob"), 3))
ck("calibrate platt", aps_calibrate_probability(cl, ca, "platt")@method)
pl <- aps_calibrate_probability(cl, ca, "platt")
ck("apply_calibration", utils::head(aps_apply_calibration(pl, c(0.1,0.5,0.9)), 3))
ck("conformal reg", { cf <- aps_conformal(rg, ca, .10); cf@quantile })
cf <- aps_conformal(rg, ca, .10)
ck("conformal_predict cobertura", {
  p <- aps_conformal_predict(rg, cf, te)
  mean(te$severity_target >= p$lower & te$severity_target <= p$upper)
})
ck("conformal class", { cc <- aps_conformal(cl, ca, .10); aps_conformal_predict(cl, cc, te)[1:5,] })
ck("explain", { ex <- aps_explain(rg, te, repeats=3); utils::head(ex@importance, 4) })
ck("model_card", { mc <- aps_model_card(rg, split=sp, evaluation=aps_evaluate(rg, te)); mc@table })
ck("folds grupo", table(aps_folds(tr, v=3, id_cols="field_id")$fold))
ck("nested_tune", { nt <- aps_nested_tune(tr, "severity_target", pr, "regression",
      grid=data.frame(mtry=c(2)), inner_v=2, outer_v=2, engine="lm"); class(nt)[1] })
ck("multitask", { mt <- aps_multitask(tr, "stress_binary", "severity_target", pr); mt@metadata$tasks })
cat("\nFIM\n")



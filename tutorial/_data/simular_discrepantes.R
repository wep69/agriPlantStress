# simulador de cenários discrepantes -----------------------------------------
# Cada cenário parte dos dados sintéticos reais do pacote (aps_demo_data) e
# injeta discrepâncias *plantadas*, registrando a verdade por construção:
# quais linhas foram corrompidas e de que forma. Isso permite perguntar se o QC
# do pacote recuperou a verdade, pergunta que dados reais nunca permitiriam.
#
# Nenhuma conclusão biológica é simulada. As discrepâncias são de software.

sim_discrepantes <- function(seed = 20260902L) {
  set.seed(seed)
  d_int   <- aps_demo_data("integrated")
  d_2060  <- aps_demo_data("clorofilog_cfl2060")
  d_1030  <- aps_demo_data("clorofilog_cfl1030")
  d_pam   <- aps_demo_data("pam")
  d_ojip  <- aps_demo_data("ojip")
  d_ojsum <- aps_demo_data("ojip_summary")
  d_irga  <- aps_demo_data("irga_spot")
  d_aci   <- aps_demo_data("aci")
  d_lcur  <- aps_demo_data("light_curve")
  d_lic64 <- aps_demo_data("licor6400_like")
  d_poro  <- aps_demo_data("porometer")
  d_rwc   <- aps_demo_data("pressure_rwc")
  d_trim  <- aps_demo_data("thermal_rgb_index")
  d_tmet  <- aps_demo_data("thermal_metadata")
  d_nut   <- aps_demo_data("nutrition_survey")
  d_dris  <- aps_demo_data("dris_survey")
  d_cnd   <- aps_demo_data("cnd_macro")
  d_spec  <- aps_demo_data("spectra")
  d_fus_p <- aps_demo_data("fusion_physiology")
  d_fus_c <- aps_demo_data("fusion_chemistry")
  d_fus_s <- aps_demo_data("fusion_spectral")
  d_fus_x <- aps_demo_data("fusion_context")
  d_ml    <- aps_demo_data("ml_fusion")

  S <- list()

  ## ---- S1 fundamentos: duplicatas, NA, não-finitos, chave não única --------
  f <- d_int[c("plant_id", "block", "treatment", "day", "SPAD", "FvFm",
               "A_umol_m2_s", "E_mmol_m2_s", "gs_mol_m2_s", "psi_leaf_MPa")]
  f <- f[1:60, ]; rownames(f) <- NULL
  v1 <- data.frame(row = integer(), issue = character(), variable = character())
  add <- function(row, issue, variable) {
    v1 <<- rbind(v1, data.frame(row = row, issue = issue, variable = variable))
  }
  # duplicata exata: linha 7 vira cópia da 6
  f[7, ] <- f[6, ]
  add(7, "duplicata_exata", "*")
  # NA biológico ausente
  f$SPAD[c(11, 12)] <- NA_real_; add(c(11, 12), "valor_ausente", "SPAD")
  f$FvFm[13] <- NA_real_; add(13, "valor_ausente", "FvFm")
  # não-finitos
  f$A_umol_m2_s[14] <- Inf;  add(14, "nao_finito", "A_umol_m2_s")
  f$E_mmol_m2_s[15] <- NaN;  add(15, "nao_finito", "E_mmol_m2_s")
  # gs = 0 (divisão impossível em iWUE)
  f$gs_mol_m2_s[16] <- 0;    add(16, "zero_divisor", "gs_mol_m2_s")
  # A negativo (troca de sinal por erro de convenção)
  f$A_umol_m2_s[17] <- -3.1; add(17, "valor_negativo", "A_umol_m2_s")
  # psi positivo (convenção invertida)
  f$psi_leaf_MPa[18] <- 0.6; add(18, "psi_positivo", "psi_leaf_MPa")
  # chave de observação não única
  f[20, c("plant_id", "day")] <- f[19, c("plant_id", "day")]
  add(20, "chave_nao_unica", "plant_id+day")
  S$fundamentos <- list(dados = f, verdade = v1)

  ## ---- S2 clorofila: escalas violadas ------------------------------------
  c2 <- d_2060[c("plant_id", "block", "treatment", "day", "ICF_total", "ICF_a", "ICF_b")]
  c2 <- c2[1:80, ]; rownames(c2) <- NULL
  v2 <- data.frame(row = integer(), issue = character(), variable = character())
  add2 <- function(row, issue, var) v2 <<- rbind(v2, data.frame(row, issue, variable = var))
  c2$ICF_a[5] <- -2.4;   add2(5, "indice_negativo", "ICF_a")
  c2$ICF_b[6] <- -0.8;   add2(6, "indice_negativo", "ICF_b")
  tmp <- c2; tmp$ICF_total[7] <- 137; add2(7, "fora_escala_2060", "ICF_total")
  c3 <- d_1030[c("plant_id", "block", "treatment", "day", "ICF_total", "ICF_a", "ICF_b")]
  c3 <- c3[1:60, ]; rownames(c3) <- NULL
  v2b <- data.frame(row = integer(), issue = character(), variable = character())
  c3$ICF_total[9] <- 118   # CFL1030 documentado <= 100
  v2b <- rbind(v2b, data.frame(row = 9, issue = "fora_escala_1030", variable = "ICF_total"))
  c3$ICF_b[10] <- -1.2
  v2b <- rbind(v2b, data.frame(row = 10, issue = "indice_negativo", variable = "ICF_b"))
  S$clorofila <- list(cfl2060 = list(dados = c2, verdade = v2),
                      cfl1030 = list(dados = c3, verdade = v2b))

  ## ---- S3 PAM: Fo > Fm, Fm' ausente, ponto saturado -----------------------
  p <- d_pam[c("plant_id", "block", "treatment", "day", "Fo", "Fm", "Fs", "Fmp", "Fop", "PAR")]
  p <- p[1:80, ]; rownames(p) <- NULL
  v3 <- data.frame(row = integer(), issue = character(), variable = character())
  add3 <- function(row, issue, var) v3 <<- rbind(v3, data.frame(row, issue, variable = var))
  p$Fo[4] <- p$Fm[4] + 210       # Fo acima de Fm: fisicamente impossível
  add3(4, "fo_maior_que_fm", "Fo")
  p$Fmp[c(8, 9)] <- NA_real_     # sem Fm' não há Y(II) nem NPQ
  add3(c(8, 9), "valor_ausente", "Fmp")
  p$Fm[12] <- p$Fo[12] * 0.4     # Fm abaixo de Fo
  add3(12, "fm_menor_que_fo", "Fm")
  S$pam <- list(dados = p, verdade = v3)

  ## ---- S4 OJIP: tempo não-monótono, duplicado, F300 ausente ---------------
  o <- d_ojip
  alvo <- unique(o$sample_id)[1]
  idx <- which(o$sample_id == alvo)
  o$time_us[idx[40]] <- o$time_us[idx[39]]          # tempo duplicado
  o$time_us[idx[41]] <- o$time_us[idx[38]]          # inversão de ordem
  v4 <- data.frame(row = idx[c(40, 41)], issue = c("tempo_duplicado", "tempo_nao_crescente"),
                   variable = "time_us")
  # traço com ruído extremo na segunda metade da aquisição
  alvo2 <- unique(o$sample_id)[2]
  idx2 <- which(o$sample_id == alvo2)
  n2 <- length(idx2); meio <- floor(n2 / 2)
  o$`fluorescence_a.u.`[idx2] <- o$`fluorescence_a.u.`[idx2] +
    c(rep(0, meio), rnorm(n2 - meio, 0, 90))
  v4 <- rbind(v4, data.frame(row = idx2[1], issue = "ruido_extremo", variable = "fluorescence_a.u."))
  # versão da tabela de passos sem F300 (força NA em quantidades dependentes de Mo)
  osem <- d_ojsum[1:12, c("sample_id", "treatment", "Fo", "Fj", "Fi", "Fm", "Area")]
  v4 <- rbind(v4, data.frame(row = NA_integer_, issue = "f300_ausente", variable = "F300"))
  S$ojip <- list(traco = list(dados = o, verdade = v4),
                 sem_k = list(dados = osem))

  ## ---- S5 IRGA: A<0, Ci>Ca, VPD extremo, A-Ci não-monótono ---------------
  i5 <- d_irga[c("plant_id", "block", "treatment", "day", "A", "gs", "E", "Ci", "Ca",
                 "Tleaf", "VPD", "PPFD")]
  i5 <- i5[1:80, ]; rownames(i5) <- NULL
  v5 <- data.frame(row = integer(), issue = character(), variable = character())
  add5 <- function(row, issue, var) v5 <<- rbind(v5, data.frame(row, issue, variable = var))
  i5$A[3] <- -6.2;                     add5(3, "assimilacao_negativa", "A")
  i5$gs[5] <- 0;                       add5(5, "zero_divisor", "gs")
  i5$Ci[7] <- i5$Ca[7] * 1.35;         add5(7, "ci_maior_que_ca", "Ci")
  i5$VPD[9] <- 9.8;                    add5(9, "vpd_extremo", "VPD")
  # A-Ci com trecho decrescente (não-monótono)
  a5 <- d_aci[d_aci$treatment == d_aci$treatment[1], ]
  a5 <- a5[a5$curve_id == unique(a5$curve_id)[1], ]
  a5 <- a5[order(a5$Ci), ]
  if (nrow(a5) >= 6) a5$A[4] <- a5$A[4] + 6   # salto local
  l5 <- d_lcur[d_lcur$curve_id == unique(d_lcur$curve_id)[1], ]
  l5 <- l5[order(l5$PPFD), ]
  if (nrow(l5) >= 5) l5$A[nrow(l5)] <- l5$A[nrow(l5) - 1] * 0.55  # fotoinibição forçada
  S$irga <- list(spot = list(dados = i5, verdade = v5),
                 aci = list(dados = a5), luz = list(dados = l5),
                 licor = list(dados = d_lic64[1:40, ]))

  ## ---- S6 água: RWC>100, psi+, fresh<dry, turgid ausente -----------------
  w <- d_rwc[c("plant_id", "block", "treatment", "day", "psi_leaf_MPa",
               "balancing_pressure_MPa", "fresh_g", "turgid_g", "dry_g")]
  w <- w[1:80, ]; rownames(w) <- NULL
  v6 <- data.frame(row = integer(), issue = character(), variable = character())
  add6 <- function(row, issue, var) v6 <<- rbind(v6, data.frame(row, issue, variable = var))
  w$fresh_g[6] <- w$turgid_g[6] * 1.12;  add6(6, "rwc_acima_de_100", "fresh_g")
  w$psi_leaf_MPa[8] <- 0.85;             add6(8, "psi_positivo", "psi_leaf_MPa")
  w$fresh_g[10] <- w$dry_g[10] * 0.6;    add6(10, "fresh_menor_que_dry", "fresh_g")
  w$turgid_g[12] <- NA_real_;            add6(12, "valor_ausente", "turgid_g")
  S$agua <- list(rwc = list(dados = w, verdade = v6),
                 poro = list(dados = d_poro[1:60, ]))

  ## ---- S7 térmico/RGB: Tdry<Twet, radiometria ausente, saturação ---------
  t7 <- d_trim
  v7 <- data.frame(row = integer(), issue = character(), variable = character())
  add7 <- function(row, issue, var) v7 <<- rbind(v7, data.frame(row, issue, variable = var))
  t7$Tdry_demo_C[2] <- t7$Twet_demo_C[2] - 1.5; add7(2, "tdry_menor_que_twet", "Tdry_demo_C")
  t7$emissivity[3] <- NA_real_;                 add7(3, "radiometria_ausente", "emissivity")
  m7 <- d_tmet
  m7$emissivity[2] <- NA_real_
  S$termico_rgb <- list(pares = list(dados = t7, verdade = v7),
                        meta = list(dados = m7))

  ## ---- S8 nutrição: zeros, unidade trocada, negativo --------------------
  n8 <- d_nut[c("sample_id", "site", "yield_t_ha", "N_pct", "P_pct", "K_pct",
                "Ca_pct", "Mg_pct", "S_pct", "Zn_mg_kg")]
  n8 <- n8[1:60, ]; rownames(n8) <- NULL
  v8 <- data.frame(row = integer(), issue = character(), variable = character())
  add8 <- function(row, issue, var) v8 <<- rbind(v8, data.frame(row, issue, variable = var))
  n8$Zn_mg_kg[4] <- 0;      add8(4, "zero_estrutural", "Zn_mg_kg")
  n8$P_pct[6] <- -0.03;     add8(6, "concentracao_negativa", "P_pct")
  n8$N_pct[8] <- 4520       # valor em mg/kg enviado como se fosse %
  add8(8, "unidade_trocada", "N_pct")
  n8$Mg_pct[10] <- NA_real_; add8(10, "valor_ausente", "Mg_pct")
  S$nutricao <- list(dados = n8, verdade = v8)

  ## ---- S9 DRIS: população pequena e referência degenerada ---------------
  dr <- d_dris
  S$dris <- list(pequeno = dr[1:11, ],
                 colinear = dr[1:120, ],
                 cheio = dr)

  ## ---- S10 CND: zeros, closure violada, parte negativa -------------------
  k10 <- d_cnd[c("sample_id", "site", "yield_t_ha", "N", "P", "K", "Ca", "Mg", "S")]
  k10 <- k10[1:60, ]; rownames(k10) <- NULL
  v10 <- data.frame(row = integer(), issue = character(), variable = character())
  add10 <- function(row, issue, var) v10 <<- rbind(v10, data.frame(row, issue, variable = var))
  k10$S[5] <- 0;    add10(5, "zero_estrutural", "S")
  k10$Ca[7] <- -0.4; add10(7, "parte_negativa", "Ca")
  k10$N[9] <- 42    # fora de escala plausível (fecha com R negativo)
  add10(9, "closure_impossivel", "N")
  S$cnd <- list(zeros = list(dados = k10, verdade = v10),
                limpo = list(dados = d_cnd))

  ## ---- S11 espectros: gap, reflectância negativa, espaçamento irregular --
  sp <- d_spec[d_spec$sample_id == unique(d_spec$sample_id)[1], ]
  sp <- sp[order(sp$wavelength_nm), ]
  v11 <- data.frame(row = integer(), issue = character(), variable = character())
  add11 <- function(row, issue, var) v11 <<- rbind(v11, data.frame(row, issue, variable = var))
  sp$reflectance[10] <- -0.08; add11(10, "reflectancia_negativa", "reflectance")
  sp$reflectance[20] <- 1.9;   add11(20, "reflectancia_acima_de_1", "reflectance")
  sp <- sp[-(15:16), ]                       # buraco no eixo de lambda
  sp$wavelength_nm[30] <- sp$wavelength_nm[30] + 7  # espaçamento irregular
  add11(30, "espacamento_irregular", "wavelength_nm")
  S$espectro <- list(longo = list(dados = sp, verdade = v11),
                     cheio = list(dados = d_spec))

  ## ---- S12 wavelet: comprimento não potência de 2, NaN, constante -------
  s12_sinais <- list(
    potencia2 = rnorm(64),
    nao_potencia = rnorm(50),
    com_nan = { z <- rnorm(64); z[3] <- NaN; z },
    constante = rep(1, 32)
  )
  S$wavelet <- s12_sinais

  ## ---- S13 fusão: chave duplicada, desalinhamento -----------------------
  fus_p <- d_fus_p; fus_c <- d_fus_c; fus_s <- d_fus_s; fus_x <- d_fus_x
  fus_c <- rbind(fus_c, fus_c[3, ])              # amostra duplicada na química
  fus_x$day[2] <- fus_x$day[2] + 3               # desalinhamento temporal
  v13 <- data.frame(row = c(nrow(fus_c), 2), issue = c("chave_duplicada", "tempo_desalinhado"),
                    variable = c("sample_id", "day"))
  S$fusao <- list(phys = fus_p, chem = fus_c, spec = fus_s, ctx = fus_x, verdade = v13)

  ## ---- S14 ML: separação perfeita, vazamento de grupo, domínio shift ----
  ml14 <- d_ml
  # separação perfeita artificial para uma classe
  sep_idx <- which(ml14$stress_binary == "stress")[1:12]
  ml14$SPAD[sep_idx] <- ml14$SPAD[sep_idx] + 40
  # vazamento de grupo: mesma field_id em train e test
  v14 <- data.frame(issue = c("separacao_perfeita", "vazamento_grupo_forcado"),
                    detail = c(paste0(length(sep_idx), " linhas com SPAD deslocado"),
                               "field_id repetida entre estratos"))
  S$ml <- list(dados = ml14, verdade = v14)

  ## ---- S15 conformal: miscalibração e deslocamento ----------------------
  ml15 <- d_ml
  shift_idx <- ml15$external_site == "external"
  v15 <- data.frame(issue = "deslocamento_de_dominio",
                    n_externo = sum(shift_idx, na.rm = TRUE))
  S$conformal <- list(dados = ml15, verdade = v15)

  attr(S, "seed") <- seed
  attr(S, "gerado_em") <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
  S
}

# gravação -------------------------------------------------------------------
if (sys.nframe() == 0L) {
  cen <- sim_discrepantes()
  saveRDS(cen, file.path("_data", "cenarios.rds"))
  cat("cenarios gravados:", length(cen), "blocos\n")
  print(vapply(cen, function(z) length(z), integer(1)))
}

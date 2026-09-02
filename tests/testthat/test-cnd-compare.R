test_that("DRIS and CND comparison retains common nutrients", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  n<-c("N","P","K","Ca","Mg","S")
  dn<-aps_dris_norms(d,n,yield="yield_t_ha",ratio_selection="canonical")
  dr<-aps_dris(d[1:5,],dn,id="sample_id")
  comp<-aps_cnd_composition(d,n,units=setNames(rep("%",6),n))
  cn<-aps_cnd_norms(comp,yield="yield_t_ha")
  small<-.aps_comp_from_matrix(comp@composition[1:5,,drop=FALSE],comp,
                               source_data=comp@source_data[1:5,,drop=FALSE])
  cd<-aps_cnd_indices(small,cn,id="sample_id")
  cmp<-aps_compare_diagnosis(dr,cd)
  expect_true(S7::S7_inherits(cmp,AgriDiagnosisComparison))
  expect_true(all(c("spearman_index","status_agreement")%in%names(cmp@agreement)))
})

test_that("compositions differential clr agrees when installed", {
  skip_if_not_installed("compositions")
  d<-data.frame(N=c(3,3.2),P=c(.3,.32),K=c(2.5,2.7))
  x<-aps_cnd_composition(d,c("N","P","K"),
                         units=setNames(rep("%",3),c("N","P","K")))
  z<-aps_compare_compositions(x,tolerance=1e-9)
  expect_true(z$passed)
})

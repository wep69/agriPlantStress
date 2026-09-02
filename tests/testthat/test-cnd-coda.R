test_that("CND closure and clr invariants hold", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  cnd<-aps_cnd_composition(d,c("N","P","K","Ca","Mg","S"),
                           units=setNames(rep("%",6),c("N","P","K","Ca","Mg","S")))
  expect_equal(rowSums(cnd@composition),rep(100,nrow(d)),tolerance=1e-12)
  expect_equal(rowSums(aps_cnd_clr(cnd)),rep(0,nrow(d)),tolerance=1e-12)
})

test_that("CND golden norms and indices are reproduced", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  comp<-aps_cnd_composition(d,c("N","P","K","Ca","Mg","S"),
                            units=setNames(rep("%",6),c("N","P","K","Ca","Mg","S")))
  norms<-aps_cnd_norms(comp,yield="yield_t_ha",reference_quantile=.75,
                       basis_method="helmert")
  g<-aps_demo_data("cnd_norms_golden")
  expect_equal(norms@norms$clr_mean,g$clr_mean,tolerance=1e-10)
  expect_equal(norms@norms$clr_sd,g$clr_sd,tolerance=1e-10)

  z<-aps_cnd_indices(comp,norms,id="sample_id")
  gi<-aps_demo_data("cnd_indices_golden")
  zz<-z@indices[z@indices$sample_id%in%unique(gi$sample_id),]
  key<-paste(zz$sample_id,zz$part)
  m<-match(key,paste(gi$sample_id,gi$part))
  expect_equal(zz$index,gi$index_truth[m],tolerance=1e-10)
})

test_that("Helmert ilr basis is orthonormal and invertible", {
  B<-aps_cnd_basis(c("N","P","K","R"),"helmert")
  # unname(): waldo compares names/dimnames, but only the numeric orthonormal
  # contract is under test, so ilr coordinate labels are irrelevant here.
  expect_equal(unname(crossprod(B)),diag(3),tolerance=1e-12)
  expect_equal(unname(colSums(B)),rep(0,3),tolerance=1e-12)
  m<-matrix(c(3,.3,2.5,94.2, 2.8,.4,3,93.8),2,4,byrow=TRUE,
            dimnames=list(NULL,c("N","P","K","R")))
  z<-aps_cnd_ilr(m,B)
  back<-aps_cnd_inverse_ilr(z,B,total=100)
  expect_equal(back,m,tolerance=1e-10)
})

test_that("CND-r2 and Mahalanobis golden summaries are reproduced", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  comp<-aps_cnd_composition(d,c("N","P","K","Ca","Mg","S"),
                            units=setNames(rep("%",6),c("N","P","K","Ca","Mg","S")))
  norms<-aps_cnd_norms(comp,yield="yield_t_ha")
  z<-aps_cnd_indices(comp,norms,id="sample_id")
  gs<-aps_demo_data("cnd_summary_golden")
  ss<-z@summary[match(gs$sample_id,z@summary$sample_id),]
  expect_equal(ss$CND_r2_all,gs$CND_r2_all_truth,tolerance=1e-9)
  expect_equal(ss$mahalanobis_D2,gs$mahalanobis_D2_truth,tolerance=1e-8)
  expect_true(all(abs(ss$clr_sum)<1e-10))
})

test_that("zero replacement is never silent", {
  d<-data.frame(N=c(3,0),P=c(.3,.3),K=c(2.5,2.4))
  expect_error(aps_cnd_composition(d,c("N","P","K"),
               units=setNames(rep("%",3),c("N","P","K"))))
  x<-aps_cnd_composition(d,c("N","P","K"),
       units=setNames(rep("%",3),c("N","P","K")),
       zero_method="pseudocount",pseudocount=.001)
  expect_true(all(x@composition>0))
})

test_that("CND bootstrap produces rank probabilities", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  comp<-aps_cnd_composition(d,c("N","P","K","Ca","Mg","S"),
                            units=setNames(rep("%",6),c("N","P","K","Ca","Mg","S")))
  norms<-aps_cnd_norms(comp,yield="yield_t_ha")
  nd<-.aps_comp_from_matrix(comp@composition[1:2,,drop=FALSE],comp,
                            source_data=comp@source_data[1:2,,drop=FALSE])
  bt<-aps_cnd_bootstrap(norms,nd,id="sample_id",B=10,seed=1)
  p<-aggregate(p_most_negative~sample_id,bt@rank_probability,sum)
  expect_equal(p$p_most_negative,c(1,1),tolerance=1e-12)
})

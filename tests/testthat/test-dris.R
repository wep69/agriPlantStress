test_that("Jones DRIS functions match frozen golden values", {
  d<-aps_demo_data("dris_survey")
  units<-c(N="%",P="%",K="%",Ca="%",Mg="%",S="%")
  x<-aps_nutrition(d,nutrients=c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),
                   units=setNames(units,c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct")))
  # Rename a copy to canonical nutrient names for the compact teaching test.
  dd<-d
  names(dd)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(dd))]<-c("N","P","K","Ca","Mg","S")
  norms<-aps_dris_norms(dd,nutrients=c("N","P","K","Ca","Mg","S"),
                        yield="yield_t_ha",reference_quantile=.75,
                        ratio_selection="canonical")
  gnorm<-aps_demo_data("dris_norms_golden")
  expect_equal(norms@norms$mean,gnorm$mean,tolerance=1e-10)
  expect_equal(norms@norms$sd,gnorm$sd,tolerance=1e-10)

  z<-aps_dris(dd[1:12,],norms,id="sample_id",method="jones")
  gi<-aps_demo_data("dris_indices_golden")
  key<-paste(z@indices$sample_id,z@indices$nutrient)
  m<-match(key,paste(gi$sample_id,gi$nutrient))
  expect_equal(z@indices$index,gi$index_jones_truth[m],tolerance=1e-10)
})

test_that("DRIS index sums are numerically zero when all pair functions exist", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  norms<-aps_dris_norms(d,c("N","P","K","Ca","Mg","S"),
                        yield="yield_t_ha",ratio_selection="canonical")
  z<-aps_dris(d[1:10,],norms,id="sample_id",method="jones")
  expect_true(all(abs(z@summary$index_sum)<1e-10))
  expect_equal(z@summary$NBIm,z@summary$NBI/6,tolerance=1e-12)
})

test_that("Beaufils and Elwali-Gascho are kept distinct", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  norms<-aps_dris_norms(d,c("N","P","K","Ca","Mg","S"),
                        yield="yield_t_ha",ratio_selection="canonical")
  b<-aps_dris(d[1:5,],norms,id="sample_id",method="beaufils")
  e<-aps_dris(d[1:5,],norms,id="sample_id",method="elwali_gascho")
  expect_false(isTRUE(all.equal(b@functions$function_value,e@functions$function_value)))
})

test_that("DRIS bootstrap returns rank probabilities", {
  d<-aps_demo_data("dris_survey")
  names(d)[match(c("N_pct","P_pct","K_pct","Ca_pct","Mg_pct","S_pct"),names(d))]<-c("N","P","K","Ca","Mg","S")
  norms<-aps_dris_norms(d,c("N","P","K","Ca","Mg","S"),
                        yield="yield_t_ha",ratio_selection="canonical")
  bt<-aps_dris_bootstrap(norms,d[1:2,],id="sample_id",B=10,seed=1)
  expect_true(S7::S7_inherits(bt,AgriDRISBootstrap))
  p<-aggregate(p_most_negative~sample_id,bt@rank_probability,sum)
  expect_equal(p$p_most_negative,c(1,1),tolerance=1e-12)
})

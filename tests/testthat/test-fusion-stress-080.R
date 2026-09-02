test_that("sensor fusion aligns biological keys", {
  a<-aps_demo_data("fusion_physiology");b<-aps_demo_data("fusion_chemistry");c<-aps_demo_data("fusion_spectral");f<-aps_sensor_fusion(list(phys=a,chem=b,spec=c),by="sample_id",method="block_scaled")
  expect_equal(nrow(f@data),nrow(a));expect_true(all(c("phys__SPAD","chem__N_pct","spec__NDVI")%in%names(f@data)))
})

test_that("fingerprints are centered on explicit controls", {
  d<-aps_demo_data("fusion_context");p<-aps_demo_data("fusion_physiology");z<-merge(d,p,by="sample_id");fp<-aps_stress_fingerprint(z,"treatment",c("SPAD","FvFm","A"),control="control")
  expect_true(S7::S7_inherits(fp,AgriStressFingerprint));expect_false(any(fp@fingerprint$stress=="control"))
})

test_that("early warning returns one row per noncontrol group", {
  d<-aps_demo_data("early_warning");w<-aps_early_warning(d,"SPAD","day","treatment",control="control",threshold=1.5,direction="decrease")
  expect_equal(nrow(w@detection),length(setdiff(unique(d$treatment),"control")))
})

test_that("long spectra construct and SNV invariants hold", {
  d<-aps_demo_data("spectra");x<-aps_spectrum(d,id="sample_id")
  s<-aps_spectral_preprocess(x,"snv")
  # unname(): waldo compares names, but only the SNV numeric contract
  # (zero mean, unit variance per spectrum) is under test here.
  expect_equal(unname(rowMeans(s@spectra)),rep(0,nrow(s@spectra)),tolerance=1e-10)
  expect_equal(unname(apply(s@spectra,1,sd)),rep(1,nrow(s@spectra)),tolerance=1e-10)
})

test_that("spectral indices match frozen values", {
  d<-aps_demo_data("spectra");x<-aps_spectrum(d,id="sample_id");z<-aps_indices(x,c("NDVI","NDRE","PRI","WBI","PSRI","CRI1"));g<-aps_demo_data("spectral_indices_golden")
  m<-match(z$sample_id,g$sample_id)
  for(v in c("NDVI","NDRE","PRI","WBI","PSRI","CRI1"))expect_equal(z[[v]],g[[v]][m],tolerance=1e-10)
})

test_that("ENVI BIL reader reproduces synthetic cube summaries", {
  idx<-aps_demo_data("hsi_index");root<-aps_demo_path("hsi")
  for(i in seq_len(nrow(idx))){M<-as.matrix(utils::read.csv(gzfile(file.path(root,idx$mask_file[i])),check.names=FALSE))>0;x<-aps_read_envi(file.path(root,idx$hdr_file[i]),file.path(root,idx$data_file[i]),mask=M);s<-aps_hsi_spectrum(x);expect_equal(mean(s@spectra),idx$mean_reflectance_truth[i],tolerance=1e-6);q<-aps_indices(x,c("NDVI","NDRE","PRI","WBI"));expect_equal(mean(q$NDVI[M]),idx$NDVI_truth[i],tolerance=1e-4)}
})

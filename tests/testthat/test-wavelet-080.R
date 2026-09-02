test_that("Haar DWT conserves zero-padded energy", {
  d<-aps_demo_data("spectra");x<-aps_spectrum(d,id="sample_id");w<-aps_wave_spectrum(x,levels=4,pad="zero");f<-w@features
  expect_equal(f$E_total,f$E_D1+f$E_D2+f$E_D3+f$E_D4+f$E_A,tolerance=1e-10)
})

test_that("spectral Haar golden values reproduce", {
  d<-aps_demo_data("spectra");x<-aps_spectrum(d,id="sample_id");w<-aps_wave_spectrum(x,levels=4,pad="zero");g<-aps_demo_data("wavelet_golden");z<-w@features[match(g$sample_id,w@features$sample_id),]
  for(j in 1:4)expect_equal(z[[paste0("E_D",j)]],g[[paste0("E_D",j,"_truth")]],tolerance=1e-8)
  expect_equal(z$E_A,g$E_A_truth,tolerance=1e-8);expect_equal(z$E_total,g$signal_energy_truth,tolerance=1e-8)
})

test_that("2D Haar energy equals zero-padded image energy", {
  M<-matrix(seq_len(35),5,7);w<-aps_wave_image(M,levels=2);expect_equal(w@features$E_total,w@features$E_original,tolerance=1e-8)
})

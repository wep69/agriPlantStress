test_that("CWSI identity is correct", {
  expect_equal(aps_cwsi(28,24,32),0.5,tolerance=1e-12)
  expect_true(is.na(aps_cwsi(28,32,24)))
})

test_that("thermal constructor preserves radiometric metadata", {
  T<-matrix(c(25,26,27,28),2,2)
  x<-aps_thermal(T,emissivity=.97,reflected_temp_C=26,
                 atmospheric_temp_C=26,relative_humidity_pct=55,distance_m=.7)
  expect_true(S7::S7_inherits(x,AgriThermal))
  expect_equal(x@radiometry$emissivity,.97)
})

test_that("frozen paired thermal truths are reproduced", {
  idx<-aps_demo_data("thermal_rgb_index")
  root<-aps_demo_path("thermal_rgb")
  for(i in seq_len(nrow(idx))) {
    T<-utils::read.csv(gzfile(file.path(root,idx$thermal_file[i])),check.names=FALSE)
    M<-as.matrix(utils::read.csv(gzfile(file.path(root,idx$mask_file[i])),check.names=FALSE))>0
    x<-aps_thermal(as.matrix(T),mask=M,
      emissivity=idx$emissivity[i],reflected_temp_C=idx$reflected_temp_C[i],
      atmospheric_temp_C=idx$atmospheric_temp_C[i],
      relative_humidity_pct=idx$relative_humidity_pct[i],distance_m=idx$distance_m[i])
    tl<-aps_leaf_temperature(x)
    expect_equal(tl,idx$Tleaf_truth_C[i],tolerance=1e-10)
    expect_equal(aps_cwsi(tl,idx$Twet_demo_C[i],idx$Tdry_demo_C[i]),
                 idx$CWSI_demo_truth[i],tolerance=1e-10)
  }
})

test_that("thermal QC flags missing radiometry", {
  x<-aps_thermal(matrix(25,3,3))
  q<-aps_thermal_qc(x)
  expect_true(all(q$flags$missing_radiometry_metadata))
})

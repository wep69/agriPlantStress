test_that("RGB indices have hand-checkable values", {
  a<-array(c(.2,.6,.1),dim=c(1,1,3))
  z<-aps_rgb_indices(a,c("ExG","NGRDI"))
  expect_equal(z$ExG[1,1],.9,tolerance=1e-12)
  expect_equal(z$NGRDI[1,1],.5,tolerance=1e-12)
})

test_that("identity coregistration requires equal dimensions", {
  t<-aps_thermal(matrix(25,10,12))
  r<-aps_rgb(array(.5,dim=c(10,12,3)))
  x<-aps_coregister(t,r)
  expect_true(S7::S7_inherits(x,AgriThermalRGB))
  expect_true(x@registration$validated_pixelwise)
})

test_that("frozen RGB golden summaries are reproducible when png is installed", {
  skip_if_not_installed("png")
  idx<-aps_demo_data("thermal_rgb_index")
  gold<-aps_demo_data("rgb_golden")
  root<-aps_demo_path("thermal_rgb")
  for(i in seq_len(nrow(idx))) {
    r<-aps_read_rgb(file.path(root,idx$rgb_file[i]))
    m<-as.matrix(utils::read.csv(gzfile(file.path(root,idx$mask_file[i])),check.names=FALSE))>0
    r@mask<-m
    z<-aps_rgb_indices(r,c("ExG","VARI"))
    tr<-aps_rgb_traits(r,mask=m)
    g<-gold[gold$scene_id==idx$scene_id[i],]
    expect_equal(mean(z$ExG[m],na.rm=TRUE),g$ExG_mean_truth,tolerance=1e-10)
    expect_equal(mean(z$VARI[m],na.rm=TRUE),g$VARI_mean_truth,tolerance=1e-10)
    expect_equal(tr$green_fraction,g$green_fraction_truth,tolerance=1e-10)
    expect_equal(tr$red_yellow_fraction,g$red_yellow_fraction_truth,tolerance=1e-10)
  }
})

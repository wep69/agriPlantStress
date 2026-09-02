test_that("group split has no field leakage", {
  d<-aps_demo_data("ml_fusion")
  s<-aps_split(d,method="group",id_cols="field_id",seed=123)
  z<-aps_leakage_check(s)
  expect_true(z$passed)
  expect_equal(sort(unique(s@assignment$set)),sort(c("train","calibration","test")))
})

test_that("time split is chronological", {
  d<-data.frame(id=1:20,t=1:20,x=rnorm(20))
  s<-aps_split(d,method="time",time_col="t",seed=1)
  tr<-aps_split_data(s,"train");te<-aps_split_data(s,"test")
  expect_true(max(tr$t)<min(te$t))
})

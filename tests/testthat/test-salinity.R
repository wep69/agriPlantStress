test_that("Na/K is transparent", {
  expect_equal(aps_na_k(c(.1,.2),c(2,1)),c(.05,.2),tolerance=1e-12)
})
test_that("frozen salinity Na/K truth is reproduced", {
  d<-aps_demo_data("salinity_longitudinal")
  expect_equal(aps_na_k(d$Na_pct,d$K_pct),d$Na_K_truth,tolerance=1e-12)
})
test_that("salinity classes require explicit breaks", {
  d<-data.frame(ec=c(.5,2,5))
  x<-aps_salinity(d,EC="ec")
  z<-aps_salinity_classify(x,breaks=c(0,1,3,Inf),labels=c("a","b","c"))
  expect_equal(as.character(z),c("a","b","c"))
})

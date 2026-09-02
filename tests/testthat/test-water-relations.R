test_that("RWC formula is correct", {
 expect_equal(aps_rwc(1,1.2,.2),80);expect_equal(aps_rwc(1,1.2,.2,percent=FALSE),.8)
})
test_that("balancing pressure converts explicitly to negative psi", {
 x<-aps_pressure_chamber(data.frame(p=c(.5,1.2)),"p",input="positive_balancing_pressure");expect_equal(x@data$psi_MPa,c(-.5,-1.2))
})
test_that("frozen RWC truth is reproduced", {
 d<-aps_demo_data("pressure_rwc");expect_equal(aps_rwc(d$fresh_g,d$turgid_g,d$dry_g),d$RWC_truth,tolerance=1e-10)
})

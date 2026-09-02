test_that("IRGA derives transparent ratios", {
 d<-data.frame(A=c(20,10),gs=c(.4,.2),E=c(4,2),Ci=c(280,300),Ca=c(400,400));x<-aps_irga(d,Ca="Ca")
 expect_equal(x@data$WUE,c(5,5));expect_equal(x@data$iWUE,c(50,50));expect_equal(x@data$CiCa,c(.7,.75))
})
test_that("frozen IRGA truths are reproduced", {
 d<-aps_demo_data("irga_spot");x<-aps_irga(d,Ca="Ca")
 expect_equal(x@data$WUE,d$WUE_truth,tolerance=1e-12);expect_equal(x@data$iWUE,d$iWUE_truth,tolerance=1e-12);expect_equal(x@data$CiCa,d$CiCa_truth,tolerance=1e-12)
})
test_that("descriptive A-Ci does not invent Vcmax", {
 d<-aps_demo_data("aci");x<-aps_irga(d,A="A",gs="gs",E="E",Ci="Ci",Ca="Ca",Tleaf="Tleaf",PPFD="PPFD");f<-aps_aci(x,group="curve_id")
 expect_true(all(is.na(f@parameters$Vcmax)));expect_true(all(is.na(f@parameters$Jmax)))
})

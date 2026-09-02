test_that("internal light curves return curve fits", {
 d<-aps_demo_data("light_curve");x<-aps_irga(d,A="A",gs="gs",E="E",Ci="Ci",Ca="Ca",PPFD="PPFD",Tleaf="Tleaf");f<-aps_light_response(x,group="curve_id")
 expect_equal(nrow(f@parameters),length(unique(d$curve_id)));expect_true(any(f@parameters$converged))
})

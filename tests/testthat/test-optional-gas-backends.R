test_that("plantecophys adapter can run when installed", {
 skip_if_not_installed("plantecophys");d<-aps_demo_data("aci");z<-d[d$curve_id==unique(d$curve_id)[1],];x<-aps_irga(z,A="A",gs="gs",E="E",Ci="Ci",Tleaf="Tleaf",PPFD="PPFD")
 expect_true(S7::S7_inherits(aps_aci(x,backend="plantecophys",fit_tpu=FALSE),AgriACi))
})

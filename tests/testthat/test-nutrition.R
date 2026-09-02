test_that("nutrition conversion is exact", {
  d<-data.frame(N=3.2,P=.3,Zn=35)
  x<-aps_nutrition(d,nutrients=c("N","P","Zn"),
                   units=c(N="%",P="%",Zn="mg/kg"))
  y<-aps_nutrition_convert(x,c(N="g/kg",P="g/kg",Zn="g/kg"))
  expect_equal(y@data$N,32,tolerance=1e-12)
  expect_equal(y@data$P,3,tolerance=1e-12)
  expect_equal(y@data$Zn,.035,tolerance=1e-12)
})

test_that("sufficiency uses explicit ranges", {
  d<-data.frame(id=1:3,N=c(2,3.2,4.2))
  x<-aps_nutrition(d,"N",units=c(N="%"))
  r<-data.frame(nutrient="N",lower=2.8,upper=3.8,unit="%")
  z<-aps_sufficiency(x,r,id="id")
  expect_equal(z@diagnosis$status,c("below_range","within_range","above_range"))
})

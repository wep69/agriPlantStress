test_that("regression conformal intervals have fixed half-width", {
  set.seed(1)
  d<-data.frame(y=1:30+rnorm(30),x=1:30)
  m<-aps_train(d[1:15,],"y","x","regression","lm")
  cf<-aps_conformal(m,d[16:24,],alpha=.2)
  z<-aps_conformal_predict(m,cf,d[25:30,])
  expect_equal(z$upper-z$prediction,rep(cf@quantile,6),tolerance=1e-12)
  expect_equal(z$prediction-z$lower,rep(cf@quantile,6),tolerance=1e-12)
})

test_that("model card contains scientific warning", {
  d<-data.frame(y=1:20,x=1:20)
  m<-aps_train(d,"y","x","regression","lm")
  c<-aps_model_card(m)
  expect_true(grepl("External",c@card$scientific_warning))
})

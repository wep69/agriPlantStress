test_that("base regression predicts finite values", {
  d<-aps_demo_data("ml_fusion")
  p<-setdiff(names(d)[vapply(d,is.numeric,logical(1))],
             c("severity_target","x_m","y_m","date_index"))[1:4]
  m<-aps_train(d,"severity_target",p,task="regression",engine="lm")
  pr<-aps_predict(m,d[1:5,])
  expect_equal(length(pr),5)
  expect_true(all(is.finite(pr)))
})

test_that("binary glm returns probabilities summing to one", {
  d<-aps_demo_data("ml_fusion")
  p<-setdiff(names(d)[vapply(d,is.numeric,logical(1))],
             c("severity_target","x_m","y_m","date_index"))[1:4]
  m<-aps_train(d,"stress_binary",p,task="classification",engine="glm")
  pr<-aps_predict(m,d[1:8,],"prob")
  expect_equal(rowSums(pr),rep(1,8),tolerance=1e-12)
})

test_that("multitask preserves separate tasks", {
  d<-aps_demo_data("ml_fusion")
  p<-setdiff(names(d)[vapply(d,is.numeric,logical(1))],
             c("severity_target","x_m","y_m","date_index"))[1:4]
  mt<-aps_multitask(d,"stress_binary","severity_target",p)
  expect_equal(mt@classification@task,"classification")
  expect_equal(mt@severity@task,"regression")
})

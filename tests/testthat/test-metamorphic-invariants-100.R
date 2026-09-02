test_that("RWC is invariant to common positive mass scaling", {
  expect_equal(aps_rwc(8,10,2),aps_rwc(80,100,20),tolerance=1e-12)
})
test_that("CWSI is invariant to common temperature offset", {
  expect_equal(aps_cwsi(c(28,30),24,32),aps_cwsi(c(38,40),34,42),tolerance=1e-12)
})
test_that("CLR is invariant to common positive scaling", {
  x <- matrix(c(3,.3,2.5,94.2,2.8,.35,2.7,94.15),2,byrow=TRUE)
  colnames(x) <- c("N","P","K","R")
  expect_equal(aps_cnd_clr(x),aps_cnd_clr(x*10),tolerance=1e-12)
})
test_that("ILR round trip preserves closure", {
  x <- matrix(c(3,.3,2.5,94.2,2.8,.35,2.7,94.15),2,byrow=TRUE)
  colnames(x) <- c("N","P","K","R")
  x <- sweep(x,1,rowSums(x),"/")*100
  B <- aps_cnd_basis(colnames(x),"helmert")
  expect_equal(aps_cnd_inverse_ilr(aps_cnd_ilr(x,B),B,100),x,tolerance=1e-10)
})
test_that("Na/K reciprocal products equal one", {
  a <- aps_na_k(c(.1,.2),c(2,1))
  b <- aps_na_k(c(.1,.2),c(2,1),reciprocal=TRUE)
  expect_equal(a*b,c(1,1),tolerance=1e-12)
})
test_that("group split keeps field IDs together", {
  d <- aps_demo_data("ml_fusion")
  s <- aps_split(d,method="group",id_cols="field_id",seed=123)
  expect_true(aps_leakage_check(s)$passed)
})

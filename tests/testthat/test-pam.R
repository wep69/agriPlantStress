test_that("PAM formula identities are correct", {
  d <- data.frame(Fo=200,Fm=1000,Fs=400,Fmp=800,Fop=160,PAR=1000)
  expect_equal(aps_fvfm(d),0.8,tolerance=1e-12)
  expect_equal(aps_yii(d),0.5,tolerance=1e-12)
  expect_equal(aps_npq(d),0.25,tolerance=1e-12)
  expect_equal(aps_qp(d),400/640,tolerance=1e-12)
  expect_equal(aps_ql(d),(400/640)*(160/400),tolerance=1e-12)
  expect_equal(aps_etr(d,absorptance=0.84,psii_fraction=0.5),
               0.5*1000*0.84*0.5,tolerance=1e-12)
})

test_that("ETR assumptions are never inserted silently", {
  d <- data.frame(Fo=200,Fm=1000,Fs=400,Fmp=800,PAR=1000)
  expect_error(aps_etr(d),"explicit")
})

test_that("synthetic PAM truth columns satisfy formula invariants", {
  d <- aps_demo_data("pam")
  expect_equal(aps_fvfm(d),d$FvFm_truth,tolerance=1e-12)
  expect_equal(aps_yii(d),d$PhiPSII_truth,tolerance=1e-12)
  expect_equal(aps_npq(d),d$NPQ_truth,tolerance=1e-12)
  expect_equal(aps_qp(d),d$qP_truth,tolerance=1e-12)
  expect_equal(aps_ql(d),d$qL_truth,tolerance=1e-12)
  expect_equal(aps_etr(d,absorptance=d$absorptance,
                       psii_fraction=d$psii_fraction),
               d$ETR_truth,tolerance=1e-10)
})

test_that("PAM QC flags impossible ordering", {
  d <- data.frame(Fo=c(200,400),Fm=c(1000,300),
                  Fs=c(400,500),Fmp=c(800,450),Fop=c(160,550))
  q <- aps_pam_qc(d)
  expect_true(q$flags$Fm_not_above_Fo[2])
  expect_true(q$flags$Fmp_not_above_Fs[2])
  expect_true(q$flags$light_order_violation[2])
})

test_that("NPQ can be derived without requiring Fs", {
  d <- data.frame(Fo=200,Fm=1000,Fmp=800)
  x <- aps_pam(d)
  expect_true("NPQ" %in% names(x@data))
  expect_false("PhiPSII" %in% names(x@data))
  expect_equal(x@data$NPQ,0.25,tolerance=1e-12)
})

test_that("qP and qL mathematical bounds are checked", {
  d <- data.frame(Fo=200,Fm=1000,Fs=100,Fmp=800,Fop=700)
  q <- aps_pam_qc(d)
  expect_true(any(q$flags$any_flag))
})

test_that("OJIP QC detects incomplete timing and impossible step order", {
  d <- data.frame(sample_id=rep(c("late","bad"),each=4),
                  time_us=rep(c(1000,300,2000,30000),2),
                  fluorescence=c(500,450,700,900, 500,450,700,900))
  d$time_us[d$sample_id=="bad"] <- c(20,300,2000,30000)
  x <- aps_ojip(d)
  q <- aps_ojip_qc(x)
  expect_true(q$flags$insufficient_O_coverage[q$flags$sample_id=="late"])
  expect_true(q$flags$step_order_violation[q$flags$sample_id=="bad"])
})

test_that("wave-ready representation uses a common log-time grid", {
  d <- aps_demo_data("ojip")
  x <- aps_ojip(d,time="time_us",fluorescence="fluorescence_a.u.",
                id="sample_id",treatment="treatment")
  w <- aps_ojip_wave_ready(x,n=128,normalize="OP")
  expect_equal(nrow(w),60*128)
  expect_true(isTRUE(attr(w,"wavelet_ready")))
  counts <- table(w$sample_id)
  expect_true(all(counts==128))
  first <- w[w$sample_id==unique(w$sample_id)[1],]
  expect_true(all(diff(first$log10_time_us)>0))
})

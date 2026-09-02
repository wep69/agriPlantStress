test_that("Falker profiles are registered explicitly", {
  p <- aps_instrument_profiles()
  expect_true(all(c("falker_clorofilog_cfl1030",
                    "falker_clorofilog_cfl2060") %in% p$profile))
})

test_that("clorofiLOG preserves total, a and b as optical indices", {
  d <- aps_demo_data("clorofilog_cfl2060")
  x <- aps_clorofilog(d, total="ICF_total", chlorophyll_a="ICF_a",
                      chlorophyll_b="ICF_b", model="CFL2060")
  expect_true(S7::S7_inherits(x, AgriChlorophyll))
  expect_identical(x@index_type, c("ICF_total","ICF_a","ICF_b"))
  expect_true(grepl("dimensionless", x@metadata$index_note))
})

test_that("CFL1030 documented 0-100 scale can be flagged", {
  i <- aps_instrument("chlorophyll_meter", manufacturer="Falker",
    model="clorofiLOG CFL1030", profile="falker_clorofilog_cfl1030")
  p <- aps_protocol(i,"test")
  m <- aps_measurement(data.frame(ICF_total=c(50,101)),i,p)
  q <- aps_qc(m)
  expect_equal(sum(q$flags$cfl1030_icf_outside_documented_scale),1)
})

test_that("relative indices retain an explicit reference", {
  d <- data.frame(SPAD=c(40,50,60))
  x <- aps_spad(d)
  z <- aps_chl_relative(x,50,column="SPAD",method="percent")
  expect_equal(z$SPAD_percent,c(80,100,120))
  expect_equal(attr(z,"reference"),50)
})

test_that("study calibration reproduces a simple linear relation", {
  d <- data.frame(ICF_total=seq(20,60,10))
  d$lab <- 0.05*d$ICF_total + 0.2
  x <- aps_clorofilog(d,model="CFL2060")
  cal <- aps_chl_calibrate(x,"lab",column="ICF_total",model="linear",
                           response_unit="mg g-1")
  pred <- aps_chl_predict(cal,c(30,50))
  expect_equal(pred,c(1.7,2.7),tolerance=1e-10)
})

test_that("1.0.0 API freeze matches namespace", {
  f <- system.file("specification","API_FREEZE_1.0.0.csv",package="agriPlantStress")
  expect_true(nzchar(f))
  api <- utils::read.csv(f,stringsAsFactors=FALSE)
  expect_false(anyDuplicated(api$symbol)>0)
  expect_setequal(api$symbol,getNamespaceExports("agriPlantStress"))
  expect_true(all(api$lifecycle %in% c("stable","experimental")))
})
test_that("package version is the Phase 3 development version", {
  expect_equal(as.character(utils::packageVersion("agriPlantStress")),"1.1.0")
})

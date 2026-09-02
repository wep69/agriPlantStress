test_that("design requires an explicit experimental unit", {
  expect_error(
    aps_design("RCBD", c("A", "B"), blocks = "block"),
    "experimental_unit"
  )

  d <- aps_design(
    "RCBD", c("A", "B"),
    blocks = "block", subjects = "plant_id", time = "day",
    experimental_unit = "plant_id"
  )
  expect_true(S7::S7_inherits(d, AgriPlantDesign))
  expect_identical(d@experimental_unit, "plant_id")
})

test_that("repeated observations use a unique observation key", {
  d <- aps_design(
    "repeated_measures", c("A", "B"),
    subjects = "plant_id", time = "day",
    experimental_unit = "plant_id"
  )
  z <- data.frame(
    plant_id = c("p1", "p1", "p2", "p2"),
    day = c(0, 1, 0, 1),
    y = 1:4
  )
  x <- aps_data(z, design = d, key = c("plant_id", "day"))
  expect_true(S7::S7_inherits(x, AgriPlantData))
  expect_error(aps_data(z, design = d, key = "plant_id"), "uniquely")
})

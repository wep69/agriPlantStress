test_that("tidy/glance cover DRIS with validated component and notes", {
  d <- aps_demo_data("dris_survey")
  names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
                 names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
  norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                          yield = "yield_t_ha",
                          ratio_selection = "canonical")
  z <- aps_dris(d[1:3, ], norms, id = "sample_id", method = "jones")
  td <- tidy(z)
  expect_true(inherits(td, "tbl_df"))
  expect_equal(nrow(td), nrow(z@indices))
  expect_equal(attr(td, "aps_component"), "indices")
  expect_true(grepl("not reported", attr(td, "aps_uncertainty")))
  expect_equal(nrow(tidy(z, component = "summary")), 3L)
  expect_error(tidy(z, component = "nope"), "not a tabular component")
  gl <- glance(z)
  expect_equal(nrow(gl), 1L)
  expect_equal(gl$result_class, "AgriDRIS")
  expect_equal(as_tibble(z), td)
  expect_equal(nrow(as.data.frame(z)), nrow(td))
  it <- aps_interpret_table(z)
  expect_true(grepl("relatively most limiting", attr(it, "aps_reading")))
})

test_that("bootstrap tidy labels intervals; renderer formats work", {
  d <- aps_demo_data("dris_survey")
  names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
                 names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
  norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                          yield = "yield_t_ha",
                          ratio_selection = "canonical")
  bt <- aps_dris_bootstrap(norms, d[1:2, ], id = "sample_id",
                           B = 10, seed = 1)
  td <- tidy(bt)
  expect_true(grepl("shown as stored", attr(td, "aps_uncertainty")))
  expect_equal(nrow(glance(bt)), 1L)
  tt <- aps_table_bootstrap(bt)
  expect_true(inherits(tt, "tinytable"))
  md <- aps_table_bootstrap(bt, format = "markdown")
  expect_true(is.character(md) && grepl("Bootstrap", md))
  tb <- aps_table_bootstrap(bt, format = "tibble")
  expect_equal(tb$mean, td$mean)
  expect_error(aps_table_jip(bt), "does not accept")
})

test_that("aps_format_p never prints zero and keeps NA", {
  expect_equal(aps_format_p(c(0.04, 0.0001, 1, NA)),
               c("0.040", "<0.001", "1.000", NA))
  expect_error(aps_format_p("x"), "numeric")
})

test_that("every S7 class has tidy/glance methods registered", {
  classes <- agriPlantStress:::.aps_table_classes()
  expect_equal(length(classes), 50L)
  for (cl in classes) {
    expect_true(!is.null(S7::method(tidy, cl)))
    expect_true(!is.null(S7::method(glance, cl)))
  }
})

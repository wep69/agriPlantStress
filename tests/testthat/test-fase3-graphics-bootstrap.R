.fase3_dris <- function() {
  d <- aps_demo_data("dris_survey")
  names(d)[match(c("N_pct", "P_pct", "K_pct", "Ca_pct", "Mg_pct", "S_pct"),
                 names(d))] <- c("N", "P", "K", "Ca", "Mg", "S")
  norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                          yield = "yield_t_ha",
                          ratio_selection = "canonical")
  list(d = d, norms = norms)
}

test_that("autoplot returns ggplot with caption and alt text; plot invisibly", {
  fx <- .fase3_dris()
  z <- aps_dris(fx$d[1:3, ], fx$norms, id = "sample_id", method = "jones")
  p <- autoplot(z)
  expect_true(ggplot2::is_ggplot(p))
  expect_true(nzchar(attr(p, "aps_alt_text")))
  labs <- ggplot2::get_labs(p)
  expect_true(grepl("relatively most limiting", labs$caption))
  expect_true(grepl("not reported", labs$caption))
  bt <- aps_dris_bootstrap(fx$norms, fx$d[1:2, ], id = "sample_id",
                           B = 20, seed = 1)
  pb <- autoplot(bt)
  expect_true(ggplot2::is_ggplot(pb))
  expect_true(grepl("shown as stored", ggplot2::get_labs(pb)$caption))
  pr <- autoplot(bt, component = "rank_probability")
  expect_true(ggplot2::is_ggplot(pr))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_invisible(plot(z))
})

test_that("every S7 class has autoplot/plot methods registered", {
  classes <- agriPlantStress:::.aps_table_classes()
  expect_equal(length(classes), 50L)
  for (cl in classes) {
    expect_true(!is.null(S7::method(autoplot, cl)))
  }
  expect_equal(length(aps_palette()), 8L)
  expect_true(inherits(theme_aps(), "theme"))
})

test_that("cluster bootstrap resamples whole clusters and records design", {
  fx <- .fase3_dris()
  d <- fx$d
  # Reference rows are those selected by the norms; attach a cluster id
  # to the full survey and rebuild norms so it travels in reference_data.
  d$plot_id <- rep(seq_len(ceiling(nrow(d) / 4)), each = 4)[seq_len(nrow(d))]
  norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                          yield = "yield_t_ha",
                          ratio_selection = "canonical")
  bt <- aps_dris_bootstrap(norms, d[1:2, ], id = "sample_id",
                           B = 20, seed = 1, cluster = "plot_id")
  expect_equal(bt@metadata$resampling_unit, "cluster")
  expect_equal(bt@metadata$cluster, "plot_id")
  expect_true(bt@metadata$n_units >= 3L)
  expect_true(all(c("estimate", "mcse_mean", "n_boot",
                    "interval_method") %in% names(bt@intervals)))
  expect_true(all(bt@intervals$interval_method == "percentile"))
  # Deterministic under the declared seed; RNG state preserved.
  set.seed(42); before <- .Random.seed
  bt2 <- aps_dris_bootstrap(norms, d[1:2, ], id = "sample_id",
                            B = 20, seed = 1, cluster = "plot_id")
  expect_identical(.Random.seed, before)
  expect_equal(bt@intervals$lower, bt2@intervals$lower)
  expect_error(
    aps_dris_bootstrap(norms, d[1:2, ], id = "sample_id", B = 5,
                       cluster = "nope"),
    "plot_id|nope|column|Column")
})

test_that("basic and BCa intervals are declared; strata are honoured", {
  fx <- .fase3_dris()
  bb <- aps_dris_bootstrap(fx$norms, fx$d[1:2, ], id = "sample_id",
                           B = 30, seed = 2, interval_method = "basic")
  expect_true(all(bb@intervals$interval_method == "basic"))
  bc <- aps_dris_bootstrap(fx$norms, fx$d[1:2, ], id = "sample_id",
                           B = 30, seed = 2, interval_method = "bca")
  expect_true(all(bc@intervals$interval_method %in%
                    c("bca", "percentile")))
  expect_equal(bc@metadata$interval_method, "bca")
  d <- fx$d
  d$block <- rep(c("a", "b"), length.out = nrow(d))
  norms <- aps_dris_norms(d, c("N", "P", "K", "Ca", "Mg", "S"),
                          yield = "yield_t_ha",
                          ratio_selection = "canonical")
  bs <- aps_dris_bootstrap(norms, d[1:2, ], id = "sample_id",
                           B = 10, seed = 3, strata = "block")
  expect_equal(bs@metadata$strata, "block")
})

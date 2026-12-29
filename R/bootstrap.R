# Fase 3: resampling-unit-aware bootstrap helpers shared by the DRIS and
# CND reference bootstraps. The resampling unit is explicit: rows
# (i.i.d., the historical default), whole clusters (plots/blocks/plants
# resampled with all their rows), optionally within strata. Interval
# method is declared in the object metadata; BCa is computed only when
# requested, from a jackknife over the declared resampling units, with
# a declared percentile fallback when it is not estimable.

.aps_boot_design <- function(n, cluster = NULL, strata = NULL,
                             cluster_name = NULL, strata_name = NULL) {
  if (!is.null(cluster) && length(cluster) != n)
    cli::cli_abort("Cluster vector length does not match the reference rows.")
  if (!is.null(strata) && length(strata) != n)
    cli::cli_abort("Strata vector length does not match the reference rows.")
  if (anyNA(cluster) || anyNA(strata))
    cli::cli_abort("Cluster/strata identifiers must not contain NA.")
  unit <- if (!is.null(cluster)) "cluster" else "row"
  units <- if (!is.null(cluster)) {
    split(seq_len(n), cluster)
  } else {
    as.list(seq_len(n))
  }
  unit_strata <- NULL
  if (!is.null(strata)) {
    unit_strata <- vapply(units, function(ii) {
      s <- unique(strata[ii])
      if (length(s) != 1L)
        cli::cli_abort(paste0(
          "A resampling unit spans several strata; clusters must be ",
          "nested within strata."))
      as.character(s)
    }, character(1))
  }
  n_units <- length(units)
  if (n_units < 3L)
    cli::cli_abort(paste0(
      "Bootstrap needs at least 3 resampling units; got ", n_units, "."))
  if (!is.null(cluster) && n_units < 10L)
    cli::cli_warn(paste0(
      "Only ", n_units, " clusters: cluster-bootstrap intervals are ",
      "coarse and can undercover; interpret with the cluster count."))
  list(unit = unit, units = units, unit_strata = unit_strata,
       n_units = n_units, cluster_name = cluster_name,
       strata_name = strata_name)
}

# One bootstrap draw of row indices under the declared design: units are
# resampled with replacement, within strata when declared, and every
# row of a drawn cluster enters together (with multiplicity).
.aps_boot_draw <- function(design) {
  draw_units <- function(ids) {
    picked <- sample(ids, length(ids), replace = TRUE)
    unlist(design$units[picked], use.names = FALSE)
  }
  if (is.null(design$unit_strata)) {
    draw_units(seq_along(design$units))
  } else {
    unlist(lapply(split(seq_along(design$units), design$unit_strata),
                  draw_units), use.names = FALSE)
  }
}

# Jackknife row-index sets: leave one resampling unit out at a time.
.aps_boot_jackknife <- function(design) {
  lapply(seq_along(design$units), function(u)
    unlist(design$units[-u], use.names = FALSE))
}

.aps_interval <- function(v, estimate, conf, method = "percentile",
                          jack = NULL) {
  v <- v[is.finite(v)]
  alpha <- (1 - conf) / 2
  pct <- unname(stats::quantile(v, c(alpha, 1 - alpha), names = FALSE))
  out <- list(lower = pct[1], upper = pct[2], method_used = "percentile",
              fallback = NA_character_)
  if (!length(v)) {
    out$lower <- NA_real_; out$upper <- NA_real_
    return(out)
  }
  if (method == "basic" && is.finite(estimate)) {
    out$lower <- 2 * estimate - pct[2]
    out$upper <- 2 * estimate - pct[1]
    out$method_used <- "basic"
  } else if (method == "bca") {
    ok <- is.finite(estimate) && !is.null(jack) &&
      sum(is.finite(jack)) >= 3L && stats::sd(v) > 0
    if (ok) {
      jack <- jack[is.finite(jack)]
      prop <- mean(v < estimate)
      if (prop <= 0 || prop >= 1) {
        ok <- FALSE
      } else {
        z0 <- stats::qnorm(prop)
        jm <- mean(jack)
        num <- sum((jm - jack)^3)
        den <- 6 * (sum((jm - jack)^2))^1.5
        acc <- if (den > 0) num / den else 0
        za <- stats::qnorm(c(alpha, 1 - alpha))
        adj <- stats::pnorm(z0 + (z0 + za) / (1 - acc * (z0 + za)))
        if (all(is.finite(adj)) && adj[1] < adj[2]) {
          q <- unname(stats::quantile(v, adj, names = FALSE))
          out$lower <- q[1]; out$upper <- q[2]
          out$method_used <- "bca"
        } else ok <- FALSE
      }
    }
    if (!ok)
      out$fallback <- paste0(
        "BCa not estimable (degenerate replicates or jackknife); ",
        "percentile interval shown and declared.")
  }
  out
}

.aps_boot_meta <- function(design, interval_method, B, conf, seed,
                           n_failed = 0L) {
  list(resampling_unit = design$unit,
       cluster = design$cluster_name, strata = design$strata_name,
       n_units = design$n_units, interval_method = interval_method,
       B = B, B_failed = n_failed, conf = conf, seed = seed)
}

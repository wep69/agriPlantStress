# PAM chlorophyll fluorescence --------------------------------------------

.aps_pam_df <- function(x) {
  if (S7::S7_inherits(x, AgriPAM)) return(x@data)
  if (is.data.frame(x)) return(x)
  cli::cli_abort("{.arg x} must be an AgriPAM or data.frame.")
}

.aps_numcol <- function(d, name, required = TRUE) {
  if (!name %in% names(d)) {
    if (required) cli::cli_abort("PAM column {.field {name}} is required.")
    return(rep(NA_real_, nrow(d)))
  }
  suppressWarnings(as.numeric(d[[name]]))
}

.aps_safe_ratio <- function(num, den, name) {
  bad <- !is.na(den) & (!is.finite(den) | den == 0)
  if (any(bad)) {
    cli::cli_warn("{.field {name}} is undefined for {sum(bad)} row(s) because the denominator is zero/non-finite.")
  }
  out <- num / den
  out[bad] <- NA_real_
  out
}

#' Construct PAM fluorescence data and derive core parameters
#'
#' @param x Data frame or AgriMeasurement.
#' @param Fo,Fm Column names for dark-adapted minimum and maximum fluorescence.
#' @param Fs,Fmp,Fop Optional light-adapted steady-state, maximum, and minimum
#'   fluorescence column names.
#' @param PAR Optional photosynthetically active radiation column or scalar.
#' @param absorptance Optional leaf absorptance scalar/vector.
#' @param psii_fraction Optional fraction of absorbed excitation allocated to PSII.
#' @param instrument Optional PAM fluorometer instrument.
#' @param protocol Optional acquisition protocol.
#' @param derive Whether to add derivable parameters to the data table.
#' @return An `AgriPAM`.
#' @export
aps_pam <- function(x, Fo = "Fo", Fm = "Fm", Fs = "Fs", Fmp = "Fmp",
                    Fop = "Fop", PAR = NULL, absorptance = NULL,
                    psii_fraction = NULL, instrument = NULL, protocol = NULL,
                    derive = TRUE) {
  if (S7::S7_inherits(x, AgriMeasurement)) {
    d <- x@data
    if (is.null(instrument)) instrument <- x@instrument
    if (is.null(protocol)) protocol <- x@protocol
  } else if (is.data.frame(x)) {
    d <- x
  } else {
    cli::cli_abort("{.arg x} must be data.frame or AgriMeasurement.")
  }
  d <- as.data.frame(d, stringsAsFactors = FALSE)

  rename_one <- function(src, target) {
    if (!is.null(src) && src %in% names(d) && src != target) {
      if (target %in% names(d))
        cli::cli_abort("Renaming {.field {src}} to {.field {target}} would collide with an existing {.field {target}} column.")
      names(d)[names(d) == src] <<- target
    }
  }
  rename_one(Fo,"Fo"); rename_one(Fm,"Fm")
  if (!is.null(Fs)) rename_one(Fs,"Fs")
  if (!is.null(Fmp)) rename_one(Fmp,"Fmp")
  if (!is.null(Fop)) rename_one(Fop,"Fop")
  .aps_has_cols(d,c("Fo","Fm"))

  if (!is.null(PAR)) {
    d$PAR <- if (is.character(PAR) && length(PAR)==1L && PAR %in% names(d)) {
      suppressWarnings(as.numeric(d[[PAR]]))
    } else {
      if (length(PAR)==1L) rep(as.numeric(PAR),nrow(d)) else as.numeric(PAR)
    }
    if (length(d$PAR)!=nrow(d)) cli::cli_abort("{.arg PAR} must be scalar, a column, or one value per row.")
  }
  assumptions <- list(absorptance = absorptance, psii_fraction = psii_fraction)

  if (!is.null(instrument)) {
    S7::check_is_S7(instrument,AgriInstrument,arg="instrument")
    if (instrument@type!="pam_fluorometer") cli::cli_abort("{.arg instrument} must be a PAM fluorometer.")
  }
  if (!is.null(protocol)) S7::check_is_S7(protocol,AgriProtocol,arg="protocol")

  out <- AgriPAM(
    data=d, instrument=instrument, protocol=protocol,
    assumptions=assumptions,
    metadata=list(created_at=.aps_timestamp(),
                  formula_reference="Murchie & Lawson 2013; Kramer et al. 2004")
  )
  if (isTRUE(derive)) {
    out@data$FvFm <- aps_fvfm(out)
    bad <- is.finite(out@data$FvFm) & (out@data$FvFm < 0 | out@data$FvFm > 1)
    if (any(bad))
      cli::cli_warn("Fv/Fm outside [0, 1] for {sum(bad)} row(s); check Fo/Fm ordering, sign and dark adaptation.")
    if ("Fmp" %in% names(out@data)) {
      out@data$NPQ <- aps_npq(out)
    }
    if (all(c("Fs","Fmp") %in% names(out@data))) {
      out@data$PhiPSII <- aps_yii(out)
    }
    if (all(c("Fs","Fmp","Fop") %in% names(out@data))) {
      out@data$qP <- aps_qp(out)
      out@data$qL <- aps_ql(out)
    }
    if ("PAR" %in% names(out@data) &&
        !is.null(absorptance) && !is.null(psii_fraction) &&
        "PhiPSII" %in% names(out@data)) {
      out@data$ETR <- aps_etr(out, absorptance=absorptance,
                             psii_fraction=psii_fraction)
    }
  }
  out
}

#' Maximum quantum efficiency of PSII photochemistry
#'
#' @param x AgriPAM or data frame containing Fo and Fm.
#' @return Numeric Fv/Fm.
#' @export
aps_fvfm <- function(x) {
  d <- .aps_pam_df(x)
  Fo <- .aps_numcol(d,"Fo")
  Fm <- .aps_numcol(d,"Fm")
  .aps_safe_ratio(Fm-Fo,Fm,"Fv/Fm")
}

#' PSII operating efficiency
#'
#' @param x AgriPAM or data frame containing Fs and Fmp.
#' @return Numeric PhiPSII, also written as Y(II).
#' @export
aps_yii <- function(x) {
  d <- .aps_pam_df(x)
  Fs <- .aps_numcol(d,"Fs")
  Fmp <- .aps_numcol(d,"Fmp")
  .aps_safe_ratio(Fmp-Fs,Fmp,"PhiPSII")
}

#' Non-photochemical quenching
#'
#' @param x AgriPAM or data frame containing Fm and Fmp.
#' @return Numeric NPQ.
#' @export
aps_npq <- function(x) {
  d <- .aps_pam_df(x)
  Fm <- .aps_numcol(d,"Fm")
  Fmp <- .aps_numcol(d,"Fmp")
  .aps_safe_ratio(Fm-Fmp,Fmp,"NPQ")
}

#' Photochemical quenching coefficient qP
#'
#' @param x AgriPAM or data frame containing Fs, Fmp, and Fop.
#' @return Numeric qP.
#' @export
aps_qp <- function(x) {
  d <- .aps_pam_df(x)
  Fs <- .aps_numcol(d,"Fs")
  Fmp <- .aps_numcol(d,"Fmp")
  Fop <- .aps_numcol(d,"Fop")
  .aps_safe_ratio(Fmp-Fs,Fmp-Fop,"qP")
}

#' Lake-model estimate qL
#'
#' @param x AgriPAM or data frame containing Fs, Fmp, and Fop.
#' @return Numeric qL.
#' @details Implements qL = qP * (Fo'/Fs), equivalent to the expression
#'   described by Kramer et al. and Murchie & Lawson when the required
#'   light-adapted minimum fluorescence value is available.
#' @export
aps_ql <- function(x) {
  d <- .aps_pam_df(x)
  qp <- aps_qp(d)
  Fs <- .aps_numcol(d,"Fs")
  Fop <- .aps_numcol(d,"Fop")
  qp * .aps_safe_ratio(Fop,Fs,"Fo'/Fs")
}

#' Estimate PSII electron transport rate
#'
#' @param x AgriPAM or data frame containing PhiPSII and PAR, or raw Fs/Fmp.
#' @param PAR Optional scalar/vector/column name overriding data PAR.
#' @param absorptance Leaf absorptance. Must be explicit.
#' @param psii_fraction Fraction of absorbed excitation allocated to PSII.
#'   Must be explicit.
#' @return Numeric ETR in units implied by PAR.
#' @export
aps_etr <- function(x, PAR = NULL, absorptance = NULL, psii_fraction = NULL) {
  d <- .aps_pam_df(x)
  if (is.null(absorptance) && S7::S7_inherits(x,AgriPAM)) absorptance <- x@assumptions$absorptance
  if (is.null(psii_fraction) && S7::S7_inherits(x,AgriPAM)) psii_fraction <- x@assumptions$psii_fraction
  if (is.null(absorptance) || is.null(psii_fraction)) {
    cli::cli_abort(c(
      "ETR requires explicit {.arg absorptance} and {.arg psii_fraction}.",
      "i" = "agriPlantStress does not silently assume 0.84 and 0.5."
    ))
  }
  # Prefer recomputing PhiPSII from raw Fs/Fmp over a possibly stale column.
  phi <- if (all(c("Fs","Fmp") %in% names(d))) {
    raw <- aps_yii(d)
    if ("PhiPSII" %in% names(d)) {
      old <- suppressWarnings(as.numeric(d$PhiPSII))
      if (any(is.finite(old) & is.finite(raw) & abs(old-raw) > 1e-6))
        cli::cli_warn("Stored PhiPSII disagrees with Fs/Fmp; ETR uses the recomputed value.")
    }
    raw
  } else if ("PhiPSII" %in% names(d)) suppressWarnings(as.numeric(d$PhiPSII)) else aps_yii(d)
  par <- if (is.null(PAR)) {
    if (!"PAR" %in% names(d)) cli::cli_abort("PAR is required for ETR.")
    suppressWarnings(as.numeric(d$PAR))
  } else if (is.character(PAR) && length(PAR)==1L && PAR %in% names(d)) {
    suppressWarnings(as.numeric(d[[PAR]]))
  } else if (length(PAR)==1L) rep(as.numeric(PAR),nrow(d)) else as.numeric(PAR)

  a <- if (length(absorptance)==1L) rep(as.numeric(absorptance),nrow(d)) else as.numeric(absorptance)
  f <- if (length(psii_fraction)==1L) rep(as.numeric(psii_fraction),nrow(d)) else as.numeric(psii_fraction)
  if (any(c(length(par),length(a),length(f)) != nrow(d))) {
    cli::cli_abort("PAR, absorptance, and psii_fraction must be scalar or one value per row.")
  }
  if (any(a <= 0 | a > 1,na.rm=TRUE) || any(f <= 0 | f > 1,na.rm=TRUE)) {
    cli::cli_abort("Absorptance and psii_fraction must lie in (0, 1].")
  }
  if (any(is.finite(par) & par < 0)) cli::cli_abort("PAR must be non-negative for ETR.")
  if (any(is.finite(phi) & (phi < 0 | phi > 1)))
    cli::cli_abort("PhiPSII outside [0, 1]; ETR would be physically meaningless. Check Fs/Fmp.")
  phi * par * a * f
}

#' Fit a rapid light curve
#'
#' @param x AgriPAM or data frame.
#' @param PAR PAR column.
#' @param ETR Optional ETR column. If absent, ETR is calculated and explicit
#'   absorptance/PSII fraction must be supplied.
#' @param group Optional grouping columns.
#' @param model Webb saturation model or descriptive summaries.
#' @param absorptance,psii_fraction Passed to `aps_etr()` when needed.
#' @return An `AgriLightCurve`.
#' @export
aps_rlc <- function(x, PAR = "PAR", ETR = "ETR", group = NULL,
                    model = c("webb","descriptive"),
                    absorptance = NULL, psii_fraction = NULL) {
  model <- match.arg(model)
  d <- .aps_pam_df(x)
  if (!PAR %in% names(d)) cli::cli_abort("PAR column was not found.")
  if (!ETR %in% names(d)) {
    d$ETR <- aps_etr(x, PAR=PAR, absorptance=absorptance,
                     psii_fraction=psii_fraction)
    ETR <- "ETR"
  }
  group <- if (is.null(group)) character() else .aps_chr(group,"group")
  .aps_has_cols(d,group)

  spl <- if (!length(group)) list(all=seq_len(nrow(d))) else
    split(seq_len(nrow(d)),interaction(d[group],drop=TRUE,lex.order=TRUE))
  fits <- list()
  summary_rows <- list()
  k <- 0L
  for (nm in names(spl)) {
    ii <- spl[[nm]]
    dd <- data.frame(PAR=as.numeric(d[[PAR]][ii]),ETR=as.numeric(d[[ETR]][ii]))
    dd <- dd[is.finite(dd$PAR)&is.finite(dd$ETR),,drop=FALSE]
    k <- k+1L
    if (model=="descriptive" || nrow(dd)<4L) {
      fits[[nm]] <- NULL
      if (!nrow(dd)) {
        summary_rows[[k]] <- data.frame(
          group=nm,n=0L,ETRmax_observed=NA_real_,
          PAR_at_ETRmax=NA_real_,converged=NA
        )
      } else {
        summary_rows[[k]] <- data.frame(group=nm,n=nrow(dd),
          ETRmax_observed=max(dd$ETR,na.rm=TRUE),
          PAR_at_ETRmax=dd$PAR[which.max(dd$ETR)][1],converged=NA)
      }
    } else {
      start_max <- max(dd$ETR,na.rm=TRUE)
      ord <- order(dd$PAR)
      slope <- if (nrow(dd)>=2L) {
        q <- head(ord,min(3L,length(ord)))
        coef(stats::lm(ETR~PAR,data=dd[q,,drop=FALSE]))[[2L]]
      } else 0.1
      slope <- max(1e-6,as.numeric(slope))
      fit <- tryCatch(
        stats::nls(
          ETR ~ ETRmax * (1 - exp(-alpha * PAR / ETRmax)),
          data=dd,
          start=list(ETRmax=max(start_max,1e-6),alpha=slope),
          algorithm="port",
          lower=c(ETRmax=1e-8,alpha=1e-8)
        ),
        error=function(e)e
      )
      conv <- !inherits(fit,"error")
      fits[[nm]] <- if (conv) fit else NULL
      cf <- if (conv) stats::coef(fit) else c(ETRmax=NA_real_,alpha=NA_real_)
      summary_rows[[k]] <- data.frame(group=nm,n=nrow(dd),
        ETRmax_fit=unname(cf["ETRmax"]),alpha=unname(cf["alpha"]),
        converged=conv)
    }
  }
  meta <- do.call(rbind,summary_rows); rownames(meta)<-NULL
  AgriLightCurve(
    data=meta,fits=fits,model=model,group=group,
    metadata=list(
      model_equation=if(model=="webb")
        "ETR = ETRmax * (1 - exp(-alpha * PAR / ETRmax))" else "descriptive",
      warning="RLC fits require biological interpretation, residual inspection, and design-aware inference."
    )
  )
}

#' Quality control for PAM fluorescence data
#'
#' @param x AgriPAM or data frame.
#' @param dark_adapt_min Optional expected minimum dark-adaptation duration.
#' @param check_ranges Apply mathematical-range checks.
#' @param action Flag or error.
#' @return An `aps_qc`.
#' @export
aps_pam_qc <- function(x, dark_adapt_min = NULL, check_ranges = TRUE,
                       action = c("flag","error")) {
  action <- match.arg(action)
  d <- .aps_pam_df(x)
  flags <- data.frame(row=seq_len(nrow(d)))
  Fo <- .aps_numcol(d,"Fo"); Fm <- .aps_numcol(d,"Fm")
  flags$Fo_nonpositive <- !is.na(Fo) & Fo <= 0
  flags$Fm_not_above_Fo <- !is.na(Fo)&!is.na(Fm)&Fm <= Fo
  if (all(c("Fs","Fmp") %in% names(d))) {
    Fs <- .aps_numcol(d,"Fs"); Fmp <- .aps_numcol(d,"Fmp")
    flags$Fmp_not_above_Fs <- !is.na(Fs)&!is.na(Fmp)&Fmp <= Fs
  }
  if (all(c("Fop","Fs","Fmp") %in% names(d))) {
    Fop <- .aps_numcol(d,"Fop"); Fs <- .aps_numcol(d,"Fs"); Fmp <- .aps_numcol(d,"Fmp")
    flags$light_order_violation <- !is.na(Fop)&!is.na(Fs)&!is.na(Fmp)&
      !(Fop < Fs & Fs < Fmp)
  }
  if (isTRUE(check_ranges)) {
    fv <- aps_fvfm(d)
    flags$FvFm_outside_math_range <- !is.na(fv)&(fv<0|fv>1)
    if (all(c("Fs","Fmp") %in% names(d))) {
      yi <- aps_yii(d)
      flags$PhiPSII_outside_math_range <- !is.na(yi)&(yi<0|yi>1)
      nq <- aps_npq(d)
      flags$NPQ_negative <- !is.na(nq)&nq<0
    }
    if (all(c("Fs","Fmp","Fop") %in% names(d))) {
      qp <- aps_qp(d)
      ql <- aps_ql(d)
      flags$qP_outside_math_range <- !is.na(qp)&(qp<0|qp>1)
      flags$qL_outside_math_range <- !is.na(ql)&(ql<0|ql>1)
    }
  }
  if (!is.null(dark_adapt_min) && S7::S7_inherits(x,AgriPAM) &&
      !is.null(x@protocol)) {
    observed <- x@protocol@adaptation
    if (is.list(observed) && !is.null(observed$dark_minutes)) {
      flags$dark_adaptation_short <- rep(
        is.finite(observed$dark_minutes) &&
          observed$dark_minutes < dark_adapt_min,nrow(d))
    }
  }
  rule_cols=setdiff(names(flags),"row")
  flags$any_flag <- if(length(rule_cols)) apply(flags[rule_cols],1L,any) else FALSE
  sm <- data.frame(
    rule=rule_cols,
    n_flagged=vapply(rule_cols,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
    stringsAsFactors=FALSE
  )
  if (action=="error" && any(flags$any_flag)) {
    cli::cli_abort("PAM quality-control flags were detected.")
  }
  .aps_new_qc(d,flags,sm,
              list(timestamp=.aps_timestamp(),profile="PAM",action=action,
                   dark_adapt_min=dark_adapt_min))
}

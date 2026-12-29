# Fast chlorophyll-a fluorescence OJIP / JIP-test ------------------------

.aps_time_to_us <- function(x, unit) {
  unit <- match.arg(unit,c("us","ms","s"))
  x <- suppressWarnings(as.numeric(x))
  switch(unit, us=x, ms=x*1000, s=x*1e6)
}

.aps_trapz <- function(x,y) {
  ok <- is.finite(x)&is.finite(y)
  x <- x[ok]; y <- y[ok]
  if (length(x)<2L) return(NA_real_)
  ord <- order(x); x<-x[ord]; y<-y[ord]
  sum(diff(x)*(head(y,-1L)+tail(y,-1L))/2)
}

.aps_interp_nearest <- function(t,f,target,method=c("nearest","linear_log"),
                                max_log10_distance=0.5) {
  method <- match.arg(method)
  if (length(max_log10_distance)!=1L || !is.finite(max_log10_distance) ||
      max_log10_distance<0)
    cli::cli_abort("{.arg max_log10_distance} must be a non-negative scalar.")
  ok <- is.finite(t)&is.finite(f)&t>0
  t<-t[ok]; f<-f[ok]
  if (!length(t)) return(list(value=NA_real_, time_used_us=NA_real_))
  ord<-order(t); t<-t[ord]; f<-f[ord]
  if (method=="nearest") {
    i<-which.min(abs(log10(t)-log10(target)))
    if (abs(log10(t[i])-log10(target))>max_log10_distance)
      return(list(value=NA_real_, time_used_us=NA_real_))
    return(list(value=f[i], time_used_us=t[i]))
  }
  if (target<min(t) || target>max(t))
    return(list(value=NA_real_, time_used_us=NA_real_))
  list(value=as.numeric(stats::approx(log(t),f,xout=log(target),ties="ordered")$y),
       time_used_us=target)
}

.aps_trace_hash <- function(d,id,time,fluorescence) {
  z <- d[c(id,time,fluorescence)]
  raw <- serialize(z,NULL,version=2)
  tf <- tempfile()
  on.exit(unlink(tf),add=TRUE)
  writeBin(raw,tf)
  unname(tools::md5sum(tf))
}

.aps_ojip_defaults <- function() {
  list(
    O_us = 20,
    K_us = 300,
    J_us = 2000,
    I_us = 30000,
    P = "maximum"
  )
}

#' Construct a complete OJIP fluorescence object
#'
#' @param x Data frame or AgriMeasurement containing a long fluorescence trace.
#' @param time Time column.
#' @param fluorescence Fluorescence column.
#' @param id Trace/sample identifier column.
#' @param treatment Optional treatment column.
#' @param time_unit Unit of `time`: us, ms, or s.
#' @param instrument Optional OJIP fluorometer AgriInstrument.
#' @param protocol Optional acquisition protocol.
#' @param step_definition Optional list overriding canonical O/K/J/I step times.
#' @param provenance Optional provenance list.
#' @return An `AgriOJIP`.
#' @export
aps_ojip <- function(x, time="time_us", fluorescence="fluorescence",
                     id="sample_id", treatment=NULL,
                     time_unit=c("us","ms","s"),
                     instrument=NULL, protocol=NULL,
                     step_definition=NULL, provenance=NULL) {
  time_unit <- match.arg(time_unit)
  if (S7::S7_inherits(x,AgriMeasurement)) {
    d <- x@data
    if (is.null(instrument)) instrument <- x@instrument
    if (is.null(protocol)) protocol <- x@protocol
    if (is.null(provenance)) provenance <- x@provenance
  } else if (is.data.frame(x)) {
    d <- x
  } else {
    cli::cli_abort("{.arg x} must be a data.frame or AgriMeasurement.")
  }
  d <- as.data.frame(d,stringsAsFactors=FALSE)
  for (z in c(time,fluorescence,id)) {
    if (!z %in% names(d)) cli::cli_abort("Column {.field {z}} was not found.")
  }
  if (!is.null(treatment) && !treatment %in% names(d)) {
    cli::cli_abort("Treatment column was not found.")
  }
  if (!is.null(instrument)) {
    S7::check_is_S7(instrument,AgriInstrument,arg="instrument")
    if (instrument@type!="ojip_fluorometer") {
      cli::cli_abort("{.arg instrument} must have type 'ojip_fluorometer'.")
    }
  }
  if (!is.null(protocol)) S7::check_is_S7(protocol,AgriProtocol,arg="protocol")

  # Preserve original time while adding an internal canonical microsecond field.
  d$.aps_time_us <- .aps_time_to_us(d[[time]],time_unit)
  d[[fluorescence]] <- suppressWarnings(as.numeric(d[[fluorescence]]))
  if (any(!is.finite(d$.aps_time_us) | d$.aps_time_us <= 0,na.rm=TRUE)) {
    cli::cli_warn("Non-positive/non-finite times are retained but will be flagged by OJIP QC.")
  }
  if (is.null(step_definition)) step_definition <- .aps_ojip_defaults()
  if (is.null(provenance)) provenance <- .aps_provenance(source="ojip_trace")
  provenance <- .aps_list(provenance,"provenance")

  AgriOJIP(
    data=d,id=id,time=time,fluorescence=fluorescence,
    treatment=if(is.null(treatment)) character() else treatment,
    instrument=instrument,protocol=protocol,time_unit=time_unit,
    step_definition=step_definition,provenance=provenance,
    metadata=list(
      canonical_time_unit="us",
      created_at=.aps_timestamp(),
      source_hash=.aps_trace_hash(d,id,time,fluorescence)
    )
  )
}

#' Extract canonical O, K, J, I and P fluorescence steps
#'
#' @param x AgriOJIP.
#' @param O_us,K_us,J_us,I_us Target times in microseconds.
#' @param P `maximum` or a numeric target time in microseconds.
#' @param method Nearest observed point or interpolation on log time.
#' @param area Calculate complementary area between the transient and Fm up to P.
#' @return A summary data frame with one row per trace.
#' @export
aps_ojip_steps <- function(x,O_us=NULL,K_us=NULL,J_us=NULL,I_us=NULL,
                           P="maximum",
                           method=c("nearest","linear_log"),
                           area=TRUE,max_log10_distance=0.5) {
  S7::check_is_S7(x,AgriOJIP,arg="x")
  method <- match.arg(method)
  sd0 <- x@step_definition
  if (is.null(O_us)) O_us <- if (!is.null(sd0$O_us)) sd0$O_us else 20
  if (is.null(K_us)) K_us <- if (!is.null(sd0$K_us)) sd0$K_us else 300
  if (is.null(J_us)) J_us <- if (!is.null(sd0$J_us)) sd0$J_us else 2000
  if (is.null(I_us)) I_us <- if (!is.null(sd0$I_us)) sd0$I_us else 30000
  if (is.null(P) || (length(P)==1L && is.na(P))) P <- "maximum"
  d<-x@data
  ids<-unique(as.character(d[[x@id]]))
  out<-vector("list",length(ids))

  for (ii in seq_along(ids)) {
    sid<-ids[[ii]]
    z<-d[as.character(d[[x@id]])==sid,,drop=FALSE]
    t<-z$.aps_time_us
    f<-suppressWarnings(as.numeric(z[[x@fluorescence]]))
    ok<-is.finite(t)&is.finite(f)&t>0
    t<-t[ok]; f<-f[ok]
    ord<-order(t); t<-t[ord]; f<-f[ord]
    eFo<-.aps_interp_nearest(t,f,O_us,method,max_log10_distance)
    eF300<-.aps_interp_nearest(t,f,K_us,method,max_log10_distance)
    eFj<-.aps_interp_nearest(t,f,J_us,method,max_log10_distance)
    eFi<-.aps_interp_nearest(t,f,I_us,method,max_log10_distance)
    Fo<-eFo$value; F300<-eF300$value; Fj<-eFj$value; Fi<-eFi$value
    if (is.character(P) && identical(P,"maximum")) {
      if (length(f)) {
        im<-which.max(f); Fm<-f[im]; tFm<-t[im]
      } else {Fm<-NA_real_; tFm<-NA_real_}
    } else {
      pt<-as.numeric(P)
      eFm<-.aps_interp_nearest(t,f,pt,method,max_log10_distance)
      Fm<-eFm$value
      tFm<-if (is.finite(Fm)) pt else NA_real_
    }
    ar<-NA_real_
    if (isTRUE(area) && is.finite(Fm) && is.finite(tFm)) {
      keep<-t>=O_us & t<=tFm
      # Complementary area in ms * fluorescence units (JIP convention),
      # so Sm is in ms and N is dimensionless on the literature scale.
      if (sum(keep)>=2L) ar<-.aps_trapz(t[keep]/1000,pmax(Fm-f[keep],0))
    }
    base<-data.frame(
      sample_id=sid,
      Fo=Fo,F300=F300,Fj=Fj,Fi=Fi,Fm=Fm,
      tFm_us=tFm,tFm_ms=tFm/1000,Area=ar,Area_unit="ms*fluorescence",
      O_us=O_us,K_us=K_us,J_us=J_us,I_us=I_us,
      O_time_used_us=eFo$time_used_us,K_time_used_us=eF300$time_used_us,
      J_time_used_us=eFj$time_used_us,I_time_used_us=eFi$time_used_us,
      extraction_method=method,
      stringsAsFactors=FALSE
    )
    if (length(x@treatment)) {
      vals<-unique(as.character(z[[x@treatment]]))
      base$treatment<-if(length(vals)) vals[[1L]] else NA_character_
    }
    out[[ii]]<-base
  }
  ans<-do.call(rbind,out)
  rownames(ans)<-NULL
  ans
}

.aps_jip_from_summary <- function(s, area_unit=c("ms","us")) {
  area_unit<-match.arg(area_unit)
  req<-c("Fo","Fm","Fj","Fi")
  .aps_has_cols(s,req,"summary")
  Fo<-as.numeric(s$Fo); Fm<-as.numeric(s$Fm)
  Fj<-as.numeric(s$Fj); Fi<-as.numeric(s$Fi)
  F300<-if("F300"%in%names(s))as.numeric(s$F300) else rep(NA_real_,nrow(s))
  Area<-if("Area"%in%names(s))as.numeric(s$Area) else rep(NA_real_,nrow(s))
  if ("Area_unit" %in% names(s)) {
    au <- unique(as.character(s$Area_unit)); au <- au[!is.na(au)]
    if (length(au)==1L && grepl("^us", au)) area_unit <- "us"
    if (length(au)==1L && grepl("^ms", au)) area_unit <- "ms"
  }
  if (identical(area_unit,"us")) Area <- Area/1000  # to ms*fluorescence
  Fv<-Fm-Fo
  valid_fv<-is.finite(Fv)&Fv>0
  Vj<-Vi<-phiPo<-psiEo<-phiEo<-deltaRo<-phiRo<-rep(NA_real_,nrow(s))
  Vj[valid_fv]<-(Fj[valid_fv]-Fo[valid_fv])/Fv[valid_fv]
  Vi[valid_fv]<-(Fi[valid_fv]-Fo[valid_fv])/Fv[valid_fv]
  phiPo[is.finite(Fm)&Fm!=0]<-Fv[is.finite(Fm)&Fm!=0]/Fm[is.finite(Fm)&Fm!=0]
  psiEo<-1-Vj
  phiEo<-phiPo*psiEo
  okd<-is.finite(Vj)&is.finite(Vi)&abs(1-Vj)>sqrt(.Machine$double.eps)
  deltaRo[okd]<-(1-Vi[okd])/(1-Vj[okd])
  phiRo<-phiEo*deltaRo
  phiRo[!(is.finite(deltaRo)&deltaRo>0&deltaRo<1)]<-NA_real_

  # Mo = (dV/dt) at O, per ms. The classic factor 4 assumes Fo at 50 us
  # and K at 300 us (delta = 0.25 ms); when the summary carries the actual
  # O/K target times, derive the factor from them instead.
  mo_factor<-rep(4,nrow(s))
  if (all(c("O_us","K_us") %in% names(s))) {
    dt_ms<-(as.numeric(s$K_us)-as.numeric(s$O_us))/1000
    okdt<-is.finite(dt_ms)&dt_ms>0
    mo_factor[okdt]<-1/dt_ms[okdt]
  }
  M0<-rep(NA_real_,nrow(s))
  okm<-valid_fv&is.finite(F300)
  M0[okm]<-mo_factor[okm]*(F300[okm]-Fo[okm])/Fv[okm]

  TR0_RC<-ET0_RC<-ABS_RC<-DI0_RC<-RE0_RC<-RC_ABS<-rep(NA_real_,nrow(s))
  okrc<-is.finite(M0)&M0>0&is.finite(Vj)&Vj>0&Vj<1&is.finite(phiPo)&phiPo>0&phiPo<1
  TR0_RC[okrc]<-M0[okrc]/Vj[okrc]
  ABS_RC[okrc]<-TR0_RC[okrc]/phiPo[okrc]
  ET0_RC[okrc]<-TR0_RC[okrc]*psiEo[okrc]
  DI0_RC[okrc]<-ABS_RC[okrc]-TR0_RC[okrc]
  okre<-okrc&is.finite(deltaRo)&deltaRo>0&deltaRo<1
  RE0_RC[okre]<-ET0_RC[okre]*deltaRo[okre]
  RC_ABS[okrc]<-1/ABS_RC[okrc]

  PIabs<-rep(NA_real_,nrow(s))
  okpi<-is.finite(RC_ABS)&phiPo>0&phiPo<1&psiEo>0&psiEo<1
  PIabs[okpi]<-RC_ABS[okpi]*
    (phiPo[okpi]/(1-phiPo[okpi]))*
    (psiEo[okpi]/(1-psiEo[okpi]))

  PItotal<-rep(NA_real_,nrow(s))
  okt<-is.finite(PIabs)&is.finite(deltaRo)&deltaRo>0&deltaRo<1
  PItotal[okt]<-PIabs[okt]*(deltaRo[okt]/(1-deltaRo[okt]))

  Sm<-N<-rep(NA_real_,nrow(s))
  oka<-is.finite(Area)&valid_fv
  Sm[oka]<-Area[oka]/Fv[oka]
  okn<-oka&is.finite(M0)&M0>0&is.finite(Vj)&Vj>0&Vj<1
  N[okn]<-Sm[okn]*M0[okn]/Vj[okn]

  Vk_Vj<-rep(NA_real_,nrow(s))
  okk<-is.finite(F300)&is.finite(Fj)&is.finite(Fo)&(Fj-Fo)!=0
  Vk_Vj[okk]<-(F300[okk]-Fo[okk])/(Fj[okk]-Fo[okk])

  data.frame(
    Fv=Fv,
    Fv_Fm=phiPo,
    Vj=Vj,
    Vi=Vi,
    Mo=M0,
    psi_Eo=psiEo,
    phi_Eo=phiEo,
    delta_Ro=deltaRo,
    phi_Ro=phiRo,
    ABS_RC=ABS_RC,
    TRo_RC=TR0_RC,
    ETo_RC=ET0_RC,
    DIo_RC=DI0_RC,
    REo_RC=RE0_RC,
    RC_ABS=RC_ABS,
    PI_abs=PIabs,
    PI_total=PItotal,
    Sm=Sm,
    Sm_unit="ms",
    N=N,
    Vk_Vj=Vk_Vj,
    W_K=Vk_Vj,
    V_K=ifelse(valid_fv&is.finite(F300),(F300-Fo)/Fv,NA_real_),
    phi_Do=1-phiPo,
    Mo_factor=mo_factor,
    Fv_Fm_outside_0_1=is.finite(phiPo)&(phiPo<0|phiPo>1),
    jip_valid=valid_fv&is.finite(phiPo)&phiPo>=0&phiPo<=1,
    stringsAsFactors=FALSE
  )
}

#' Calculate JIP-test parameters
#'
#' @param x AgriOJIP or a summary data frame with Fo, F300, Fj, Fi, Fm
#'   and optionally Area.
#' @param method JIP-test implementation identifier.
#' @param extraction Passed to `aps_ojip_steps()` when `x` is an AgriOJIP.
#' @param ... Passed to `aps_ojip_steps()`.
#' @return An `AgriJIP`.
#' @export
aps_jip <- function(x,method=c("strasser2004"),extraction=c("nearest","linear_log"),area_unit=c("ms","us"),...) {
  area_unit<-match.arg(area_unit)
  method<-match.arg(method)
  extraction<-match.arg(extraction)
  if (S7::S7_inherits(x,AgriOJIP)) {
    s<-aps_ojip_steps(x,method=extraction,...)
    source_hash<-x@metadata$source_hash
    stepdef<-list(
      O_us=unique(s$O_us),K_us=unique(s$K_us),
      J_us=unique(s$J_us),I_us=unique(s$I_us),
      extraction=extraction
    )
  } else if (is.data.frame(x)) {
    s<-x
    tf<-tempfile();on.exit(unlink(tf),add=TRUE)
    writeBin(serialize(s,NULL,version=2),tf)
    source_hash<-unname(tools::md5sum(tf))
    stepdef<-list(input="summary")
  } else {
    cli::cli_abort("{.arg x} must be an AgriOJIP or summary data.frame.")
  }
  pars<-.aps_jip_from_summary(s,area_unit=area_unit)
  if (any(pars$Fv_Fm_outside_0_1))
    cli::cli_warn("Fv/Fm outside [0, 1] for {sum(pars$Fv_Fm_outside_0_1)} row(s); check Fo/Fm ordering and coverage (see jip_valid).")
  idcols<-intersect(c("sample_id","treatment"),names(s))
  pars<-cbind(s[idcols],pars)
  AgriJIP(
    parameters=pars,
    summary=s,
    source_hash=source_hash,
    method=method,
    step_definition=stepdef,
    metadata=list(
      created_at=.aps_timestamp(),
      formula_basis=c(
        "Strasser, Tsimilli-Michael & Srivastava (2004)",
        "Stirbet & Govindjee (2011)"
      ),
      area_unit="ms*fluorescence (Sm in ms; summary Area in us must use area_unit='us')",
      missing_rule=paste(
        "Mo, RC-based fluxes, N and PI_abs are not guessed when",
        "F300/K information required by their formulas is unavailable."
      )
    )
  )
}

#' Extract PIabs from a JIP-test result
#'
#' @param x AgriJIP or a suitable OJIP/summary object.
#' @return Numeric PIabs.
#' @export
aps_pi_abs <- function(x) {
  if (!S7::S7_inherits(x,AgriJIP)) x<-aps_jip(x)
  x@parameters$PI_abs
}

#' Normalize complete OJIP transients
#'
#' @param x AgriOJIP.
#' @param basis OP, OJ, OI, or JP normalization.
#' @param extraction Step extraction method.
#' @return A long data frame retaining raw fluorescence and a normalized column.
#' @export
aps_ojip_normalize <- function(x,basis=c("OP","OJ","OI","JP"),
                               extraction=c("nearest","linear_log")) {
  S7::check_is_S7(x,AgriOJIP,arg="x")
  basis<-match.arg(basis); extraction<-match.arg(extraction)
  s<-aps_ojip_steps(x,method=extraction)
  d<-x@data
  key<-setNames(s$sample_id,s$sample_id)
  maprow<-match(as.character(d[[x@id]]),s$sample_id)
  Fo<-s$Fo[maprow]; Fm<-s$Fm[maprow]; Fj<-s$Fj[maprow]; Fi<-s$Fi[maprow]
  Ft<-as.numeric(d[[x@fluorescence]])
  num<-den<-rep(NA_real_,nrow(d))
  if (basis=="OP") {num<-Ft-Fo; den<-Fm-Fo}
  if (basis=="OJ") {num<-Ft-Fo; den<-Fj-Fo}
  if (basis=="OI") {num<-Ft-Fo; den<-Fi-Fo}
  if (basis=="JP") {num<-Ft-Fj; den<-Fm-Fj}
  val<-num/den
  val[!is.finite(val)]<-NA_real_
  out<-d
  out[[paste0("V_",basis)]]<-val
  attr(out,"normalization_basis")<-basis
  out
}

#' Quality control for full OJIP transients
#'
#' @param x AgriOJIP.
#' @param require_k Require temporal coverage of the K/F300 region.
#' @param require_i Require temporal coverage of the I/30 ms region.
#' @param action Flag or error.
#' @return An `aps_qc`.
#' @export
aps_ojip_qc <- function(x,require_k=TRUE,require_i=TRUE,
                        action=c("flag","error")) {
  S7::check_is_S7(x,AgriOJIP,arg="x")
  action<-match.arg(action)
  d<-x@data
  ids<-unique(as.character(d[[x@id]]))
  flags<-data.frame(sample_id=ids,stringsAsFactors=FALSE)
  flags$nonpositive_time<-FALSE
  flags$nonfinite_fluorescence<-FALSE
  flags$time_not_strictly_increasing<-FALSE
  flags$duplicate_time<-FALSE
  flags$insufficient_O_coverage<-FALSE
  flags$insufficient_K_coverage<-FALSE
  flags$insufficient_J_coverage<-FALSE
  flags$insufficient_I_coverage<-FALSE
  flags$Fm_not_above_Fo<-FALSE
  flags$step_order_violation<-FALSE

  st<-aps_ojip_steps(x,method="nearest",area=FALSE)
  for (i in seq_along(ids)) {
    sid<-ids[[i]]
    z<-d[as.character(d[[x@id]])==sid,,drop=FALSE]
    t<-z$.aps_time_us
    f<-as.numeric(z[[x@fluorescence]])
    flags$nonpositive_time[i]<-any(!is.finite(t)|t<=0)
    flags$nonfinite_fluorescence[i]<-any(!is.finite(f))
    tt<-t[is.finite(t)]
    flags$duplicate_time[i]<-anyDuplicated(tt)>0
    flags$time_not_strictly_increasing[i]<-length(tt)>1L && any(diff(tt)<=0)
    tr<-range(tt[tt>0],na.rm=TRUE)
    if (!all(is.finite(tr))) tr<-c(Inf,-Inf)
    sd0<-x@step_definition
    o_us<-if(!is.null(sd0$O_us))sd0$O_us else 20
    k_us<-if(!is.null(sd0$K_us))sd0$K_us else 300
    j_us<-if(!is.null(sd0$J_us))sd0$J_us else 2000
    i_us<-if(!is.null(sd0$I_us))sd0$I_us else 30000
    flags$insufficient_O_coverage[i]<-tr[1]>o_us*10^0.5
    flags$insufficient_K_coverage[i]<-isTRUE(require_k) && (tr[1]>k_us*10^0.5 || tr[2]<k_us/10^0.5)
    flags$insufficient_J_coverage[i]<-tr[1]>j_us*10^0.5 || tr[2]<j_us/10^0.5
    flags$insufficient_I_coverage[i]<-isTRUE(require_i) && (tr[1]>i_us*10^0.5 || tr[2]<i_us/10^0.5)
    r<-st[st$sample_id==sid,,drop=FALSE]
    if (nrow(r)) {
      flags$Fm_not_above_Fo[i]<-is.finite(r$Fm)&is.finite(r$Fo)&r$Fm<=r$Fo
      vals<-c(r$Fo,r$F300,r$Fj,r$Fi,r$Fm)
      if (all(is.finite(vals))) flags$step_order_violation[i]<-any(diff(vals)<0)
    }
  }
  rule_cols<-setdiff(names(flags),"sample_id")
  flags$any_flag<-apply(flags[rule_cols],1L,any)
  sm<-data.frame(
    rule=rule_cols,
    n_flagged=vapply(rule_cols,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
    stringsAsFactors=FALSE
  )
  if (action=="error" && any(flags$any_flag)) {
    cli::cli_abort("OJIP quality-control flags were detected.")
  }
  .aps_new_qc(d,flags,sm,list(
    timestamp=.aps_timestamp(),profile="OJIP",action=action,
    require_k=require_k,require_i=require_i
  ))
}

#' Prepare complete OJIP transients for later multiscale/wavelet analysis
#'
#' @param x AgriOJIP.
#' @param n Number of equally spaced points on log10 time.
#' @param time_range_us Optional lower/upper time bounds.
#' @param normalize OP, OJ, OI, JP, or none.
#' @return A long data frame with common log-time support across traces.
#' @details This function performs interpolation only. It does not calculate a
#'   wavelet transform in version 0.3.0.
#' @export
aps_ojip_wave_ready <- function(x,n=256L,time_range_us=NULL,
                                normalize=c("OP","none","OJ","OI","JP")) {
  S7::check_is_S7(x,AgriOJIP,arg="x")
  normalize<-match.arg(normalize)
  n<-as.integer(n)
  if (!is.finite(n)||n<32L) cli::cli_abort("{.arg n} must be at least 32.")
  d<-if(normalize=="none")x@data else {
    zz<-aps_ojip_normalize(x,basis=normalize,extraction="linear_log")
    zz
  }
  valuecol<-if(normalize=="none")x@fluorescence else paste0("V_",normalize)
  ids<-unique(as.character(d[[x@id]]))
  if (is.null(time_range_us)) {
    mins<-max(vapply(ids,function(sid)min(d$.aps_time_us[as.character(d[[x@id]])==sid &
      d$.aps_time_us>0],na.rm=TRUE),numeric(1)))
    maxs<-min(vapply(ids,function(sid)max(d$.aps_time_us[as.character(d[[x@id]])==sid &
      d$.aps_time_us>0],na.rm=TRUE),numeric(1)))
    time_range_us<-c(mins,maxs)
  }
  if (length(time_range_us)!=2L || any(!is.finite(time_range_us)) ||
      any(time_range_us<=0) || time_range_us[1]>=time_range_us[2]) {
    cli::cli_abort("{.arg time_range_us} must contain two increasing positive values.")
  }
  grid<-10^seq(log10(time_range_us[1]),log10(time_range_us[2]),length.out=n)
  out<-vector("list",length(ids))
  for (i in seq_along(ids)) {
    sid<-ids[[i]]
    z<-d[as.character(d[[x@id]])==sid,,drop=FALSE]
    ok<-is.finite(z$.aps_time_us)&z$.aps_time_us>0&is.finite(as.numeric(z[[valuecol]]))
    t<-z$.aps_time_us[ok]; y<-as.numeric(z[[valuecol]][ok])
    ord<-order(t); t<-t[ord]; y<-y[ord]
    keep<-!duplicated(t)
    yi<-stats::approx(log10(t[keep]),y[keep],xout=log10(grid),
                      method="linear",rule=1,ties="ordered")$y
    rr<-data.frame(
      sample_id=sid,
      point=seq_len(n),
      time_us=grid,
      log10_time_us=log10(grid),
      value=yi,
      normalization=normalize,
      stringsAsFactors=FALSE
    )
    if(length(x@treatment)) {
      vals<-unique(as.character(z[[x@treatment]]))
      rr$treatment<-if(length(vals))vals[[1L]] else NA_character_
    }
    out[[i]]<-rr
  }
  ans<-do.call(rbind,out); rownames(ans)<-NULL
  attr(ans,"wavelet_ready")<-TRUE
  attr(ans,"note")<-"Interpolated on a common logarithmic time grid; no wavelet transform has been applied."
  ans
}

#' Compare overlapping JIP-test outputs with fluorojip
#'
#' @param x AgriJIP, AgriOJIP, or summary data frame.
#' @param tolerance Absolute numerical tolerance.
#' @return An object of class `aps_validation` containing a comparison table in
#'   the `context` element.
#' @details Requires the optional package `fluorojip`. Only parameters available
#'   under compatible definitions are compared. Cross-section fluxes are not
#'   included in the default differential test. `fluorojip::calc_fluorojip()`
#'   reports parameters rounded to six decimal places, so the attainable
#'   agreement floor is 5e-7 and the default tolerance is 1e-6.
#' @export
# Default tolerance is 1e-6 because fluorojip reports JIP-test parameters
# rounded to six decimal places; a stricter tolerance cannot be met even when
# both implementations compute identical values.
aps_compare_fluorojip <- function(x,tolerance=1e-6) {
  if (!requireNamespace("fluorojip",quietly=TRUE)) {
    cli::cli_abort("Optional package {.pkg fluorojip} is required for differential validation.")
  }
  if (S7::S7_inherits(x,AgriOJIP)) x<-aps_jip(x)
  if (S7::S7_inherits(x,AgriJIP)) {
    ours<-x@parameters; s<-x@summary
  } else if (is.data.frame(x)) {
    s<-x; ours<-aps_jip(s)@parameters
  } else cli::cli_abort("{.arg x} must be AgriJIP, AgriOJIP, or summary data.frame.")

  inp<-data.frame(
    sample_id=if("sample_id"%in%names(s))s$sample_id else seq_len(nrow(s)),
    fo=s$Fo,fm=s$Fm,j=s$Fj,i=s$Fi,
    k=if("F300"%in%names(s))s$F300 else NA_real_,
    area=if("Area"%in%names(s))s$Area else NA_real_
  )
  ref<-fluorojip::calc_fluorojip(inp)

  aliases<-list(
    Fv_Fm=c("Fv_Fm","FvFm","phi_Po"),
    Vj=c("Vj","V_J"),
    Vi=c("Vi","V_I"),
    psi_Eo=c("psi_Eo","psi_E0"),
    phi_Eo=c("phi_Eo","phi_E0"),
    Mo=c("Mo","M0"),
    PI_abs=c("PI_abs","PIabs"),
    ABS_RC=c("ABS_RC","ABS.RC"),
    TRo_RC=c("TRo_RC","TR0_RC","TRo.RC"),
    ETo_RC=c("ETo_RC","ET0_RC","ETo.RC"),
    DIo_RC=c("DIo_RC","DI0_RC","DIo.RC"),
    Sm=c("Sm","S_m"),
    N=c("N","N_turnover")
  )
  rows<-list(); krow<-0L
  for (nm in names(aliases)) {
    if (!nm %in% names(ours)) next
    hit<-aliases[[nm]][aliases[[nm]]%in%names(ref)]
    if (!length(hit)) next
    rr<-hit[[1L]]
    a<-as.numeric(ours[[nm]])
    b<-as.numeric(ref[[rr]])
    diff<-abs(a-b)
    krow<-krow+1L
    rows[[krow]]<-data.frame(
      parameter=nm,
      reference_column=rr,
      n_compared=sum(is.finite(a)&is.finite(b)),
      max_abs_diff=if(any(is.finite(diff)))max(diff,na.rm=TRUE) else NA_real_,
      within_tolerance=if(any(is.finite(diff)))all(diff[is.finite(diff)]<=tolerance) else NA,
      stringsAsFactors=FALSE
    )
  }
  tab<-if(length(rows))do.call(rbind,rows) else data.frame()
  compared<-nrow(tab)>0 && any(tab$n_compared>0)
  bad<-nrow(tab)>0 && any(tab$within_tolerance %in% FALSE,na.rm=TRUE)
  .aps_new_validation(
    valid=compared && !bad,
    issues=c(if(bad)"At least one overlapping fluorojip parameter exceeded tolerance.",
             if(!compared)"No fluorojip parameter could actually be compared (no overlapping finite values)."),
    warnings=if(!nrow(tab))"No overlapping parameter names were found for comparison." else character(),
    context=tab
  )
}

#' Summarise JIP-test parameters by treatment or other grouping
#'
#' @param x AgriJIP.
#' @param by Grouping columns present in the parameter table.
#' @param parameters Parameter names to summarise.
#' @return Long descriptive summary table.
#' @export
aps_jip_summary <- function(x,by="treatment",
                            parameters=c("Fv_Fm","Vj","Vi","Mo","PI_abs",
                                         "ABS_RC","TRo_RC","ETo_RC","DIo_RC")) {
  S7::check_is_S7(x,AgriJIP,arg="x")
  d<-x@parameters
  by<-if(is.null(by))character() else .aps_chr(by,"by")
  .aps_has_cols(d,by)
  parameters<-intersect(parameters,names(d))
  if(!length(parameters))cli::cli_abort("No requested JIP parameters are present.")
  groups<-if(!length(by))list(all=seq_len(nrow(d))) else
    split(seq_len(nrow(d)),interaction(d[by],drop=TRUE,lex.order=TRUE))
  out<-list(); k<-0L
  for(g in names(groups)) {
    ii<-groups[[g]]
    base<-if(length(by))d[ii[[1L]],by,drop=FALSE] else data.frame(.group="all")
    for(v in parameters) {
      z<-as.numeric(d[[v]][ii]); k<-k+1L
      out[[k]]<-cbind(base,data.frame(
        parameter=v,n=sum(is.finite(z)),
        mean=mean(z,na.rm=TRUE),sd=stats::sd(z,na.rm=TRUE),
        median=stats::median(z,na.rm=TRUE),
        stringsAsFactors=FALSE
      ))
    }
  }
  ans<-do.call(rbind,out); rownames(ans)<-NULL
  ans
}

# Radiometric thermal phenotyping ----------------------------------------

.aps_matrix_num <- function(x,arg="x") {
  if (is.data.frame(x)) x <- as.matrix(x)
  if (!is.matrix(x)) cli::cli_abort("{.arg {arg}} must be a matrix or data frame.")
  storage.mode(x) <- "double"
  x
}

#' Construct a radiometric thermal object
#'
#' @param temperature Numeric temperature matrix in degrees C.
#' @param mask Optional logical plant/canopy mask.
#' @param emissivity Surface emissivity used by acquisition/export.
#' @param reflected_temp_C Reflected apparent temperature.
#' @param atmospheric_temp_C Atmospheric temperature.
#' @param relative_humidity_pct Relative humidity between sensor and target.
#' @param distance_m Sensor-target distance.
#' @param instrument Optional thermal-camera instrument.
#' @param protocol Optional acquisition protocol.
#' @param scene Scene metadata.
#' @param provenance Provenance metadata.
#' @return An `AgriThermal`.
#' @export
aps_thermal <- function(temperature,mask=NULL,emissivity=NULL,
                        reflected_temp_C=NULL,atmospheric_temp_C=NULL,
                        relative_humidity_pct=NULL,distance_m=NULL,
                        instrument=NULL,protocol=NULL,scene=list(),
                        provenance=NULL) {
  T <- .aps_matrix_num(temperature,"temperature")
  if (!is.null(mask)) {
    if (is.data.frame(mask)) mask <- as.matrix(mask)
    storage.mode(mask) <- "logical"
    if (!identical(dim(mask),dim(T)))
      cli::cli_abort("{.arg mask} must match temperature dimensions.")
  }
  if (!is.null(instrument)) {
    S7::check_is_S7(instrument,AgriInstrument,arg="instrument")
    if (instrument@type!="thermal_camera")
      cli::cli_abort("{.arg instrument} must have type 'thermal_camera'.")
  }
  if (!is.null(protocol)) S7::check_is_S7(protocol,AgriProtocol,arg="protocol")
  chk01 <- function(z,nm,lo=-Inf,hi=Inf) {
    if (is.null(z)) return(NULL)
    z <- as.numeric(z)
    if (length(z)!=1L || !is.finite(z) || z<lo || z>hi)
      cli::cli_abort("{.arg {nm}} is outside its allowed range.")
    z
  }
  emissivity <- chk01(emissivity,"emissivity",0,1)
  relative_humidity_pct <- chk01(relative_humidity_pct,"relative_humidity_pct",0,100)
  distance_m <- chk01(distance_m,"distance_m",0,Inf)
  reflected_temp_C <- chk01(reflected_temp_C,"reflected_temp_C")
  atmospheric_temp_C <- chk01(atmospheric_temp_C,"atmospheric_temp_C")
  if (is.null(provenance)) provenance <- .aps_provenance(source="thermal_temperature_matrix")
  AgriThermal(
    temperature=T,mask=mask,instrument=instrument,protocol=protocol,
    radiometry=list(
      emissivity=emissivity,
      reflected_temp_C=reflected_temp_C,
      atmospheric_temp_C=atmospheric_temp_C,
      relative_humidity_pct=relative_humidity_pct,
      distance_m=distance_m,
      note=paste(
        "These are acquisition/export parameters. Version 0.5.0 does not",
        "recalculate proprietary FLIR raw counts to temperature."
      )
    ),
    scene=.aps_list(scene,"scene"),
    provenance=.aps_list(provenance,"provenance"),
    metadata=list(created_at=.aps_timestamp(),unit="degC")
  )
}

#' Read a FLIR radiometric temperature export
#'
#' @param path CSV, TSV/TXT, RDS, or gzipped CSV temperature matrix.
#' @param metadata Optional named list or one-row data frame containing
#'   emissivity, reflected_temp_C, atmospheric_temp_C,
#'   relative_humidity_pct, and distance_m.
#' @param mask Optional logical mask.
#' @param instrument Optional thermal camera; defaults to a FLIR profile.
#' @param protocol Optional protocol.
#' @param ... Reader arguments.
#' @return An `AgriThermal`.
#' @details Raw FLIR radiometric JPEG decoding is intentionally not performed.
#'   Export radiometric temperatures with FLIR software or another validated
#'   decoder and preserve the object parameters.
#' @export
aps_read_flir <- function(path,metadata=NULL,mask=NULL,instrument=NULL,
                          protocol=NULL,...) {
  if (!file.exists(path)) cli::cli_abort("File does not exist: {.file {path}}.")
  low <- tolower(path)
  if (grepl("\\.(jpg|jpeg|fff)$",low))
    cli::cli_abort(c(
      "Raw/proprietary FLIR radiometric image decoding is not implemented.",
      "i"="Export a radiometric temperature matrix or use a validated external decoder."
    ))
  dots <- list(...)
  if (is.null(dots$header)) {
    # A headerless temperature matrix must not lose its first row: if every
    # token on the first line is numeric, there is no header.
    first <- tryCatch({
      con <- if (grepl("\\.gz$",low)) gzfile(path) else file(path)
      on.exit(close(con),add=TRUE); readLines(con,n=1L,warn=FALSE)
    },error=function(e) character())
    if (length(first)) {
      toks <- trimws(strsplit(first, "[,;\t ]+")[[1]])
      toks <- toks[nzchar(toks)]
      if (length(toks) && all(!is.na(suppressWarnings(as.numeric(toks)))))
        dots$header <- FALSE
    }
  }
  if (grepl("\\.csv\\.gz$",low)) {
    d <- do.call(utils::read.csv,c(list(gzfile(path),check.names=FALSE),dots))
  } else {
    ext <- tolower(tools::file_ext(path))
    d <- if (ext=="csv") do.call(utils::read.csv,c(list(path,check.names=FALSE),dots))
    else if (ext%in%c("tsv","txt")) do.call(utils::read.delim,c(list(path,check.names=FALSE),dots))
    else if (ext=="rds") readRDS(path)
    else cli::cli_abort("Unsupported thermal export extension {.val {ext}}.")
  }
  T <- .aps_matrix_num(d,"path")
  md <- if (is.null(metadata)) list() else if (is.data.frame(metadata)) {
    if (nrow(metadata)!=1L) cli::cli_abort("{.arg metadata} data frame must have one row.")
    as.list(metadata[1,,drop=FALSE])
  } else .aps_list(metadata,"metadata")
  if (is.null(instrument))
    instrument <- aps_instrument("thermal_camera",manufacturer="FLIR",
                                 model="radiometric export",profile="flir_radiometric")
  aps_thermal(
    T,mask=mask,
    emissivity=md$emissivity %||% NULL,
    reflected_temp_C=md$reflected_temp_C %||% NULL,
    atmospheric_temp_C=md$atmospheric_temp_C %||% NULL,
    relative_humidity_pct=md$relative_humidity_pct %||% NULL,
    distance_m=md$distance_m %||% NULL,
    instrument=instrument,protocol=protocol,
    scene=md,
    provenance=.aps_provenance(
      source="flir_temperature_export",
      details=list(path=normalizePath(path,winslash="/",mustWork=TRUE),
                   md5=.aps_file_md5(path))
    )
  )
}

#' Extract plant or canopy temperature
#'
#' @param x AgriThermal or numeric matrix.
#' @param mask Optional mask overriding object mask.
#' @param statistic mean, median, min, max, or quantile.
#' @param probs Quantile probability.
#' @param na.rm Remove missing values.
#' @return Numeric temperature summary.
#' @export
aps_leaf_temperature <- function(x,mask=NULL,
                                 statistic=c("mean","median","min","max","quantile"),
                                 probs=0.5,na.rm=TRUE) {
  statistic<-match.arg(statistic)
  if (S7::S7_inherits(x,AgriThermal)) {
    T<-x@temperature
    if (is.null(mask)) mask<-x@mask
  } else T<-.aps_matrix_num(x)
  z<-if(is.null(mask))as.numeric(T) else {
    if(is.data.frame(mask))mask<-as.matrix(mask)
    if(!identical(dim(mask),dim(T)))cli::cli_abort("Mask dimensions do not match.")
    as.numeric(T[as.logical(mask)])
  }
  switch(statistic,
    mean=mean(z,na.rm=na.rm),
    median=stats::median(z,na.rm=na.rm),
    min=min(z,na.rm=na.rm),
    max=max(z,na.rm=na.rm),
    quantile=unname(stats::quantile(z,probs=probs,na.rm=na.rm))
  )
}

#' Temperature differential relative to air or another reference
#'
#' @param Tleaf Leaf/canopy temperature.
#' @param Tair Air/reference temperature.
#' @return Numeric difference Tleaf - Tair.
#' @export
aps_delta_t <- function(Tleaf,Tair) as.numeric(Tleaf)-as.numeric(Tair)

#' Empirical crop water stress index from wet/dry references
#'
#' @param Tcanopy Canopy/leaf temperature.
#' @param Twet Wet/non-stressed reference temperature.
#' @param Tdry Dry/non-transpiring reference temperature.
#' @param clamp Clamp results to [0,1].
#' @return Numeric empirical CWSI.
#' @export
aps_cwsi <- function(Tcanopy,Twet,Tdry,clamp=FALSE) {
  Tcanopy<-as.numeric(Tcanopy);Twet<-as.numeric(Twet);Tdry<-as.numeric(Tdry)
  den<-Tdry-Twet
  if(any(!is.na(den)&den<=0))cli::cli_warn("Some Tdry values are not above Twet; affected CWSI values are set to NA.")
  out<-(Tcanopy-Twet)/den
  out[!is.finite(out)|den<=0]<-NA_real_
  if(isTRUE(clamp))out<-pmin(1,pmax(0,out))
  out
}

#' Thermal image descriptive statistics
#'
#' @param x AgriThermal.
#' @param probs Quantiles.
#' @return One-row data frame.
#' @export
aps_thermal_summary <- function(x,probs=c(.05,.25,.5,.75,.95)) {
  S7::check_is_S7(x,AgriThermal,arg="x")
  z<-if(is.null(x@mask))as.numeric(x@temperature) else as.numeric(x@temperature[x@mask])
  q<-stats::quantile(z,probs=probs,na.rm=TRUE,names=FALSE)
  out<-data.frame(n=sum(is.finite(z)),mean=mean(z,na.rm=TRUE),sd=stats::sd(z,na.rm=TRUE),
                  min=min(z,na.rm=TRUE),max=max(z,na.rm=TRUE))
  for(i in seq_along(probs))out[[paste0("q",format(probs[i]*100,trim=TRUE))]]<-q[i]
  out
}

#' Quality control for thermal phenotyping
#'
#' @param x AgriThermal.
#' @param require_radiometry Require all FLIR object parameters.
#' @param expected_range_C Broad expected temperature range.
#' @param action Flag or error.
#' @return An aps_qc object.
#' @export
aps_thermal_qc <- function(x,require_radiometry=TRUE,
                           expected_range_C=c(-20,80),
                           action=c("flag","error")) {
  S7::check_is_S7(x,AgriThermal,arg="x");action<-match.arg(action)
  T<-x@temperature
  flags<-data.frame(row=seq_len(nrow(T)))
  flags$nonfinite_row<-apply(T,1L,function(z)any(!is.finite(z)))
  flags$temp_outside_screen<-apply(T,1L,function(z)any(is.finite(z)&(z<expected_range_C[1]|z>expected_range_C[2])))
  if(!is.null(x@mask))flags$empty_mask_row<-rowSums(x@mask,na.rm=TRUE)==0
  rad<-x@radiometry
  miss<-vapply(c("emissivity","reflected_temp_C","atmospheric_temp_C",
                 "relative_humidity_pct","distance_m"),
               function(nm)is.null(rad[[nm]])||length(rad[[nm]])==0L,logical(1))
  flags$missing_radiometry_metadata<-rep(isTRUE(require_radiometry)&&any(miss),nrow(T))
  rc<-setdiff(names(flags),"row");flags$any_flag<-apply(flags[rc],1L,any)
  sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
                 stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("Thermal quality-control flags were detected.")
  .aps_new_qc(T,flags,sm,list(timestamp=.aps_timestamp(),profile="thermal",missing_parameters=names(miss)[miss]))
}

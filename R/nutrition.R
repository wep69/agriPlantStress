# Plant tissue nutrition -------------------------------------------------

.aps_unit_map <- function(nutrients, units) {
  if (is.null(units)) {
    return(as.list(stats::setNames(rep(NA_character_,length(nutrients)),nutrients)))
  }
  if (is.character(units) && length(units)==1L)
    units <- stats::setNames(rep(units,length(nutrients)),nutrients)
  if (is.character(units) && is.null(names(units)) && length(units)==length(nutrients))
    names(units) <- nutrients
  if (is.character(units)) units <- as.list(units)
  if (!is.list(units) || is.null(names(units)))
    cli::cli_abort("{.arg units} must be named or a scalar character unit.")
  miss <- setdiff(nutrients,names(units))
  if (length(miss)) cli::cli_abort("Units missing for nutrients: {paste(miss,collapse=', ')}.")
  units[nutrients]
}

#' Construct plant-tissue nutrition data
#'
#' @param x Data frame or AgriMeasurement.
#' @param nutrients Nutrient columns.
#' @param units Named units, e.g. N/P/K in percent or g/kg and Zn in mg/kg.
#' @param tissue Tissue description.
#' @param growth_stage Sampling stage.
#' @param protocol Optional protocol.
#' @param provenance Optional provenance.
#' @return An `AgriNutrition`.
#' @export
aps_nutrition <- function(x,nutrients=c("N","P","K","Ca","Mg","S"),
                          units=NULL,tissue="leaf",growth_stage="unspecified",
                          protocol=NULL,provenance=NULL) {
  if (S7::S7_inherits(x,AgriMeasurement)) {
    d <- x@data
    if (is.null(protocol)) protocol <- x@protocol
    if (is.null(provenance)) provenance <- x@provenance
  } else if (is.data.frame(x)) d <- x else
    cli::cli_abort("{.arg x} must be a data.frame or AgriMeasurement.")
  d <- as.data.frame(d,stringsAsFactors=FALSE)
  nutrients <- unique(as.character(nutrients))
  .aps_has_cols(d,nutrients)
  for (nm in nutrients) d[[nm]] <- suppressWarnings(as.numeric(d[[nm]]))
  um <- .aps_unit_map(nutrients,units)
  if (is.null(provenance)) provenance <- .aps_provenance(source="plant_tissue_nutrition")
  AgriNutrition(
    data=d,nutrients=nutrients,units=um,
    tissue=as.character(tissue)[1],growth_stage=as.character(growth_stage)[1],
    protocol=protocol,provenance=.aps_list(provenance,"provenance"),
    metadata=list(
      created_at=.aps_timestamp(),
      caution=paste(
        "Sampling tissue, growth stage, analytical method and units must match",
        "the reference system used for diagnosis."
      )
    )
  )
}

#' Convert common nutrient concentration units
#'
#' @param x AgriNutrition.
#' @param target Named target units using percent, g/kg, or mg/kg.
#' @return AgriNutrition with converted concentrations.
#' @export
aps_nutrition_convert <- function(x,target) {
  S7::check_is_S7(x,AgriNutrition,arg="x")
  target <- .aps_unit_map(x@nutrients,target)
  d <- x@data
  factor_to_gkg <- function(unit) {
    u <- tolower(gsub("\\s+","",unit))
    if (u %in% c("%","percent","pct")) return(10)
    if (u %in% c("g/kg","gkg-1","gkg^-1")) return(1)
    if (u %in% c("mg/kg","mgkg-1","mgkg^-1","ppm")) return(0.001)
    NA_real_
  }
  for (nm in x@nutrients) {
    old <- x@units[[nm]]
    new <- target[[nm]]
    fo <- factor_to_gkg(old); fn <- factor_to_gkg(new)
    if (!is.finite(fo) || !is.finite(fn))
      cli::cli_abort("Unsupported conversion for nutrient {.val {nm}}: {.val {old}} -> {.val {new}}.")
    d[[nm]] <- as.numeric(d[[nm]]) * fo/fn
  }
  AgriNutrition(
    data=d,nutrients=x@nutrients,units=target,tissue=x@tissue,
    growth_stage=x@growth_stage,protocol=x@protocol,provenance=x@provenance,
    metadata=c(x@metadata,list(converted_at=.aps_timestamp()))
  )
}

#' Quality control for tissue nutrient data
#'
#' @param x AgriNutrition.
#' @param action Flag or error.
#' @return aps_qc.
#' @export
aps_nutrition_qc <- function(x,action=c("flag","error")) {
  S7::check_is_S7(x,AgriNutrition,arg="x"); action<-match.arg(action)
  d<-x@data
  flags<-data.frame(row=seq_len(nrow(d)))
  for (nm in x@nutrients) {
    z<-as.numeric(d[[nm]])
    flags[[paste0(nm,"_nonpositive")]]<-is.finite(z)&z<=0
    flags[[paste0(nm,"_nonfinite")]]<-!is.finite(z)
  }
  rc<-setdiff(names(flags),"row")
  flags$any_flag<-apply(flags[rc],1L,any)
  sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
                 stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("Nutrition QC flags were detected.")
  .aps_new_qc(d,flags,sm,list(timestamp=.aps_timestamp(),profile="nutrition"))
}

#' Diagnose user-supplied nutrient sufficiency ranges
#'
#' @param x AgriNutrition.
#' @param ranges Data frame with nutrient, lower, upper and optionally unit.
#' @param id Optional sample identifier column.
#' @param labels Status labels.
#' @return An `AgriSufficiency`.
#' @export
aps_sufficiency <- function(x,ranges,id=NULL,
                            labels=c(below="below_range",
                                     adequate="within_range",
                                     above="above_range")) {
  S7::check_is_S7(x,AgriNutrition,arg="x")
  if(!is.data.frame(ranges))cli::cli_abort("{.arg ranges} must be a data.frame.")
  .aps_has_cols(ranges,c("nutrient","lower","upper"))
  ranges<-as.data.frame(ranges,stringsAsFactors=FALSE)
  ranges$nutrient<-as.character(ranges$nutrient)
  if(anyDuplicated(ranges$nutrient))cli::cli_abort("Each nutrient may appear only once in {.arg ranges}.")
  rr<-ranges[ranges$nutrient%in%x@nutrients,,drop=FALSE]
  if(!nrow(rr))cli::cli_abort("No range nutrient matches the nutrition object.")
  if("unit"%in%names(rr)) {
    for(i in seq_len(nrow(rr))) {
      nm<-rr$nutrient[i]
      if(!is.na(rr$unit[i])&&!is.na(x@units[[nm]])&&rr$unit[i]!=x@units[[nm]])
        cli::cli_abort("Unit mismatch for nutrient {.val {nm}}; convert explicitly first.")
    }
  }
  ids<-if(is.null(id))seq_len(nrow(x@data)) else {
    .aps_has_cols(x@data,id);x@data[[id]]
  }
  out<-list();k<-0L
  for(i in seq_len(nrow(rr))) {
    nm<-rr$nutrient[i];z<-as.numeric(x@data[[nm]])
    status<-ifelse(!is.finite(z),NA_character_,
                   ifelse(z<rr$lower[i],labels[["below"]],
                          ifelse(z>rr$upper[i],labels[["above"]],labels[["adequate"]])))
    k<-k+1L
    out[[k]]<-data.frame(sample_id=ids,nutrient=nm,value=z,
                         lower=rr$lower[i],upper=rr$upper[i],status=status,
                         stringsAsFactors=FALSE)
  }
  diag<-do.call(rbind,out);rownames(diag)<-NULL
  AgriSufficiency(
    diagnosis=diag,ranges=rr,
    metadata=list(
      created_at=.aps_timestamp(),tissue=x@tissue,growth_stage=x@growth_stage,
      warning=paste(
        "The package does not certify that supplied ranges are valid for the",
        "crop, tissue, stage, environment or analytical method."
      )
    )
  )
}

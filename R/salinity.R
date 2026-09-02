# Salinity and ionic balance ---------------------------------------------

.aps_sal_copy <- function(d,src,target,required=FALSE) {
  if(is.null(src)) {
    if(required)cli::cli_abort("A source for {.field {target}} is required.")
    return(d)
  }
  if(is.character(src)&&length(src)==1L&&src%in%names(d))d[[target]]<-suppressWarnings(as.numeric(d[[src]]))
  else if(length(src)==1L&&is.numeric(src))d[[target]]<-rep(as.numeric(src),nrow(d))
  else if(length(src)==nrow(d))d[[target]]<-suppressWarnings(as.numeric(src))
  else cli::cli_abort("Invalid source for {.field {target}}.")
  d
}

#' Construct salinity and ionic-balance data
#'
#' @param x Data frame or AgriMeasurement.
#' @param EC Electrical conductivity.
#' @param Na,K,Cl,Ca,Mg Optional ion columns/vectors.
#' @param context soil, substrate, solution, irrigation_water, or tissue.
#' @param units Named unit metadata.
#' @param protocol Optional protocol.
#' @param provenance Optional provenance.
#' @return AgriSalinity.
#' @export
aps_salinity <- function(x,EC,Na=NULL,K=NULL,Cl=NULL,Ca=NULL,Mg=NULL,
                         context=c("substrate","soil","solution","irrigation_water","tissue"),
                         units=list(EC="dS/m"),protocol=NULL,provenance=NULL) {
  context<-match.arg(context)
  if(S7::S7_inherits(x,AgriMeasurement)) {
    d<-x@data
    if(is.null(protocol))protocol<-x@protocol
    if(is.null(provenance))provenance<-x@provenance
  } else if(is.data.frame(x))d<-x else
    cli::cli_abort("{.arg x} must be data.frame or AgriMeasurement.")
  d<-as.data.frame(d,stringsAsFactors=FALSE)
  d<-.aps_sal_copy(d,EC,"EC",TRUE)
  for(nm in c("Na","K","Cl","Ca","Mg")) {
    src<-get(nm);if(!is.null(src))d<-.aps_sal_copy(d,src,nm,FALSE)
  }
  if(all(c("Na","K")%in%names(d))) {
    d$Na_K<-d$Na/d$K;d$Na_K[!is.finite(d$Na_K)]<-NA_real_
    d$K_Na<-d$K/d$Na;d$K_Na[!is.finite(d$K_Na)]<-NA_real_
  }
  if(all(c("Na","Ca")%in%names(d))) {
    d$Na_Ca<-d$Na/d$Ca;d$Na_Ca[!is.finite(d$Na_Ca)]<-NA_real_
  }
  if(is.null(provenance))provenance<-.aps_provenance(source="salinity")
  AgriSalinity(
    data=d,context=context,units=.aps_list(units,"units"),protocol=protocol,
    provenance=.aps_list(provenance,"provenance"),
    metadata=list(
      created_at=.aps_timestamp(),
      warning=paste(
        "EC and ionic thresholds are method-, extract-, crop- and context-dependent;",
        "no universal severity threshold is imposed."
      )
    )
  )
}

#' Sodium-potassium ratio
#'
#' @param Na Sodium concentration/activity.
#' @param K Potassium concentration/activity.
#' @param reciprocal Return K/Na instead.
#' @return Numeric ratio.
#' @export
aps_na_k <- function(Na,K,reciprocal=FALSE) {
  Na<-as.numeric(Na);K<-as.numeric(K)
  z<-if(isTRUE(reciprocal))K/Na else Na/K
  z[!is.finite(z)]<-NA_real_;z
}

#' Classify salinity using explicit user thresholds
#'
#' @param x AgriSalinity or numeric EC.
#' @param breaks Numeric increasing breaks.
#' @param labels Labels; length one less than breaks.
#' @param right Passed to cut.
#' @return Ordered factor.
#' @export
aps_salinity_classify <- function(x,breaks,labels,right=FALSE) {
  ec<-if(S7::S7_inherits(x,AgriSalinity))x@data$EC else as.numeric(x)
  breaks<-as.numeric(breaks)
  if(length(labels)!=length(breaks)-1L)
    cli::cli_abort("{.arg labels} must have length length(breaks)-1.")
  cut(ec,breaks=breaks,labels=labels,right=right,include.lowest=TRUE,ordered_result=TRUE)
}

#' Quality control for salinity/ionic data
#'
#' @param x AgriSalinity.
#' @param action Flag or error.
#' @return aps_qc.
#' @export
aps_salinity_qc <- function(x,action=c("flag","error")) {
  S7::check_is_S7(x,AgriSalinity,arg="x");action<-match.arg(action)
  d<-x@data;flags<-data.frame(row=seq_len(nrow(d)))
  for(nm in intersect(c("EC","Na","K","Cl","Ca","Mg"),names(d))) {
    z<-as.numeric(d[[nm]])
    flags[[paste0(nm,"_negative")]]<-is.finite(z)&z<0
    flags[[paste0(nm,"_nonfinite")]]<-!is.finite(z)
  }
  rc<-setdiff(names(flags),"row");flags$any_flag<-apply(flags[rc],1L,any)
  sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
                 stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("Salinity QC flags were detected.")
  .aps_new_qc(d,flags,sm,list(timestamp=.aps_timestamp(),profile="salinity",context=x@context))
}

#' Descriptive salinity response summary
#'
#' @param x AgriSalinity.
#' @param response Response column.
#' @param group Optional grouping columns.
#' @return Data frame.
#' @export
aps_salinity_summary <- function(x,response=NULL,group=NULL) {
  S7::check_is_S7(x,AgriSalinity,arg="x");d<-x@data
  vars<-intersect(c("EC","Na","K","Cl","Ca","Mg","Na_K","K_Na","Na_Ca"),names(d))
  if(!is.null(response)){.aps_has_cols(d,response);vars<-unique(c(vars,response))}
  if(is.null(group))group<-character() else {.aps_has_cols(d,group);group<-as.character(group)}
  key<-if(length(group))interaction(d[group],drop=TRUE,lex.order=TRUE) else factor(rep("all",nrow(d)))
  sp<-split(seq_len(nrow(d)),key)
  out<-list();k<-0L
  for(g in names(sp)) {
    ii<-sp[[g]]
    base<-if(length(group))d[ii[1],group,drop=FALSE] else data.frame(group="all")
    for(v in vars) {
      z<-as.numeric(d[[v]][ii]);k<-k+1L
      out[[k]]<-cbind(base,data.frame(variable=v,n=sum(is.finite(z)),
        mean=mean(z,na.rm=TRUE),sd=stats::sd(z,na.rm=TRUE),
        median=stats::median(z,na.rm=TRUE),stringsAsFactors=FALSE))
    }
  }
  ans<-do.call(rbind,out);rownames(ans)<-NULL;ans
}

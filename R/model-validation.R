# Leakage-aware data splitting and validation ----------------------------

.aps_split_df <- function(x) {
  if (S7::S7_inherits(x,AgriSensorFusion)) return(x@data)
  if (is.data.frame(x)) return(x)
  cli::cli_abort("{.arg x} must be a data.frame or AgriSensorFusion.")
}

#' Create leakage-aware train/calibration/test assignments
#'
#' @param x Data frame or AgriSensorFusion.
#' @param method random, group, spatial, time, external.
#' @param prop_train,prop_calibration Fractions; test is remainder.
#' @param id_cols Grouping identifiers that must never cross sets.
#' @param strata Optional classification stratum for random/group split.
#' @param x_col,y_col Spatial coordinates for spatial split.
#' @param time_col Time variable for chronological split.
#' @param external_col Logical or categorical external assessment indicator.
#' @param seed Seed.
#' @return AgriSplit.
#' @export
aps_split <- function(x,method=c("group","random","spatial","time","external"),
                      prop_train=.6,prop_calibration=.2,id_cols=NULL,strata=NULL,
                      x_col=NULL,y_col=NULL,time_col=NULL,external_col=NULL,
                      seed=123) {
  method<-match.arg(method);d<-.aps_split_df(x)
  if(prop_train<=0||prop_calibration<0||prop_train+prop_calibration>=1)
    cli::cli_abort("Train/calibration proportions must leave a positive test fraction.")
  n<-nrow(d)
  if(n<5L)cli::cli_abort("At least five rows are required.")
  set.seed(seed)
  assignment<-rep(NA_character_,n)

  if(method=="random") {
    idx<-seq_len(n)
    if(!is.null(strata)) {
      .aps_has_cols(d,strata)
      groups<-split(idx,d[[strata]])
      for(g in groups) {
        g<-sample(g)
        nt<-max(1,floor(length(g)*prop_train))
        nc<-max(0,floor(length(g)*prop_calibration))
        assignment[g[seq_len(nt)]]<-"train"
        if(nc>0)assignment[g[nt+seq_len(nc)]]<-"calibration"
        rest<-setdiff(g,g[c(seq_len(nt),if(nc>0)nt+seq_len(nc)else integer())])
        assignment[rest]<-"test"
      }
    } else {
      idx<-sample(idx);nt<-floor(n*prop_train);nc<-floor(n*prop_calibration)
      assignment[idx[seq_len(nt)]]<-"train"
      if(nc>0)assignment[idx[nt+seq_len(nc)]]<-"calibration"
      assignment[idx[(nt+nc+1):n]]<-"test"
    }
  } else if(method=="group") {
    if(is.null(id_cols))cli::cli_abort("{.arg id_cols} is required for group split.")
    .aps_has_cols(d,id_cols)
    key<-interaction(d[id_cols],drop=TRUE,lex.order=TRUE)
    lev<-sample(levels(key))
    ng<-length(lev);nt<-max(1,floor(ng*prop_train));nc<-max(0,floor(ng*prop_calibration))
    tr<-lev[seq_len(nt)]
    ca<-if(nc>0)lev[nt+seq_len(nc)]else character()
    assignment[key%in%tr]<-"train";assignment[key%in%ca]<-"calibration"
    assignment[is.na(assignment)]<-"test"
  } else if(method=="spatial") {
    if(is.null(x_col)||is.null(y_col))cli::cli_abort("Spatial split requires x_col and y_col.")
    .aps_has_cols(d,c(x_col,y_col))
    # deterministic coarse grid blocks; whole blocks assigned to sets.
    xq<-cut(d[[x_col]],breaks=unique(stats::quantile(d[[x_col]],probs=seq(0,1,length.out=5),
                                                     na.rm=TRUE)),include.lowest=TRUE)
    yq<-cut(d[[y_col]],breaks=unique(stats::quantile(d[[y_col]],probs=seq(0,1,length.out=5),
                                                     na.rm=TRUE)),include.lowest=TRUE)
    key<-interaction(xq,yq,drop=TRUE)
    lev<-sample(levels(key));ng<-length(lev);nt<-max(1,floor(ng*prop_train));nc<-max(0,floor(ng*prop_calibration))
    assignment[key%in%lev[seq_len(nt)]]<-"train"
    if(nc>0)assignment[key%in%lev[nt+seq_len(nc)]]<-"calibration"
    assignment[is.na(assignment)]<-"test"
    id_cols<-c(x_col,y_col)
  } else if(method=="time") {
    if(is.null(time_col))cli::cli_abort("{.arg time_col} is required for time split.")
    .aps_has_cols(d,time_col)
    ord<-order(d[[time_col]],na.last=NA);m<-length(ord)
    nt<-floor(m*prop_train);nc<-floor(m*prop_calibration)
    assignment[ord[seq_len(nt)]]<-"train"
    if(nc>0)assignment[ord[nt+seq_len(nc)]]<-"calibration"
    assignment[ord[(nt+nc+1):m]]<-"test"
    id_cols<-time_col
  } else {
    if(is.null(external_col))cli::cli_abort("{.arg external_col} is required.")
    .aps_has_cols(d,external_col)
    ext<-d[[external_col]]
    extlog<-if(is.logical(ext))ext else as.character(ext)%in%c("external","test","holdout","1","TRUE")
    assignment[extlog]<-"test"
    avail<-which(!extlog);avail<-sample(avail)
    nt<-floor(length(avail)*prop_train/(prop_train+prop_calibration))
    assignment[avail[seq_len(nt)]]<-"train"
    assignment[avail[(nt+1):length(avail)]]<-"calibration"
    id_cols<-external_col
  }
  if(any(is.na(assignment)))cli::cli_abort("Split assignment contains missing values.")
  tab<-data.frame(row=seq_len(n),set=assignment,stringsAsFactors=FALSE)
  AgriSplit(
    data=d,assignment=tab,method=method,
    id_cols=if(is.null(id_cols))character()else as.character(id_cols),
    strata=if(is.null(strata))character()else as.character(strata),
    metadata=list(created_at=.aps_timestamp(),seed=seed,
                  prop_train=prop_train,prop_calibration=prop_calibration,
                  warning="Assessment rows must remain untouched during tuning and calibration.")
  )
}

#' Extract one split partition
#' @export
aps_split_data <- function(x,set=c("train","calibration","test")) {
  S7::check_is_S7(x,AgriSplit,arg="x");set<-match.arg(set)
  x@data[x@assignment$set==set,,drop=FALSE]
}

#' Check for grouping leakage across split sets
#'
#' @param x AgriSplit.
#' @param id_cols Grouping identifiers; defaults to split identifiers.
#' @return Data frame.
#' @export
aps_leakage_check <- function(x,id_cols=NULL) {
  S7::check_is_S7(x,AgriSplit,arg="x")
  if(is.null(id_cols))id_cols<-x@id_cols
  if(!length(id_cols))return(data.frame(check="group_overlap",overlap=0,passed=TRUE))
  .aps_has_cols(x@data,id_cols)
  key<-interaction(x@data[id_cols],drop=TRUE,lex.order=TRUE)
  sets<-split(x@assignment$set,key)
  overlap<-sum(vapply(sets,function(z)length(unique(z))>1L,logical(1)))
  data.frame(check="group_overlap",overlap=overlap,passed=overlap==0)
}

#' Create grouped or time-blocked folds
#' @export
aps_folds <- function(data,v=5,id_cols=NULL,time_col=NULL,seed=123) {
  if(!is.data.frame(data))cli::cli_abort("{.arg data} must be data.frame.")
  if(v<2L)cli::cli_abort("{.arg v} must be at least 2.")
  set.seed(seed)
  if(!is.null(time_col)) {
    .aps_has_cols(data,time_col)
    ord<-order(data[[time_col]])
    fold<-rep(seq_len(v),length.out=nrow(data))
    out<-integer(nrow(data));out[ord]<-fold
  } else if(!is.null(id_cols)) {
    .aps_has_cols(data,id_cols)
    key<-interaction(data[id_cols],drop=TRUE,lex.order=TRUE)
    lev<-sample(levels(key))
    fmap<-setNames(rep(seq_len(v),length.out=length(lev)),lev)
    out<-as.integer(fmap[as.character(key)])
  } else out<-sample(rep(seq_len(v),length.out=nrow(data)))
  data.frame(row=seq_len(nrow(data)),fold=out)
}

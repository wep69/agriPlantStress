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
  .restore_rng<-.aps_seed_guard(seed);on.exit(.restore_rng(),add=TRUE)
  assignment<-rep(NA_character_,n)

  if(method=="random") {
    idx<-seq_len(n)
    if(!is.null(strata)) {
      .aps_has_cols(d,strata)
      groups<-split(idx,d[[strata]])
      for(g in groups) {
        g<-sample(g)
        nt<-min(length(g),max(1,floor(length(g)*prop_train)))
        nc<-min(length(g)-nt,max(0,floor(length(g)*prop_calibration)))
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
    if(!is.null(strata))cli::cli_warn("{.arg strata} is not used by group split; group sizes may unbalance strata.")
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
    if(any(!is.finite(d[[x_col]]))||any(!is.finite(d[[y_col]])))
      cli::cli_abort("Spatial coordinates must be finite for spatial split.")
    if(length(unique(d[[x_col]]))<2L||length(unique(d[[y_col]]))<2L)
      cli::cli_abort("Spatial split requires variation in both coordinates.")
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
    id_cols<-unique(c(id_cols,x_col,y_col))
  } else if(method=="time") {
    if(is.null(time_col))cli::cli_abort("{.arg time_col} is required for time split.")
    .aps_has_cols(d,time_col)
    if(anyNA(d[[time_col]]))cli::cli_abort("Time column contains missing values; repair before temporal split.")
    # Cut at unique-time boundaries so one timestamp never crosses sets.
    ut<-sort(unique(d[[time_col]]))
    if(length(ut)<3L)cli::cli_abort("Temporal split requires at least three distinct times.")
    nt<-max(1L,floor(length(ut)*prop_train))
    nc<-if(prop_calibration>0)max(1L,floor(length(ut)*prop_calibration)) else 0L
    if(nt+nc>=length(ut)){nc<-max(0L,length(ut)-nt-1L)}
    if(nt>=length(ut))cli::cli_abort("Temporal proportions leave no test period.")
    tr_t<-ut[seq_len(nt)]
    ca_t<-if(nc>0)ut[nt+seq_len(nc)] else ut[integer()]
    assignment[d[[time_col]]%in%tr_t]<-"train"
    if(nc>0)assignment[d[[time_col]]%in%ca_t]<-"calibration"
    assignment[is.na(assignment)]<-"test"
    id_cols<-unique(c(id_cols,time_col))
  } else {
    if(is.null(external_col))cli::cli_abort("{.arg external_col} is required.")
    .aps_has_cols(d,external_col)
    ext<-d[[external_col]]
    if(anyNA(ext))cli::cli_abort("External indicator contains missing values.")
    if(is.logical(ext)) {
      extlog<-ext
    } else if(is.numeric(ext)) {
      if(any(!ext%in%c(0,1)))cli::cli_abort("Numeric external indicator must be coded 0/1.")
      extlog<-ext==1
    } else {
      lab<-tolower(trimws(as.character(ext)))
      yes<-c("external","test","holdout","1","true","yes","y","t")
      no<-c("internal","train","training","calibration","0","false","no","n","f")
      unknown<-setdiff(unique(lab),c(yes,no))
      if(length(unknown))
        cli::cli_abort(c("Unrecognized external indicator label(s): {paste(unknown,collapse=', ')}.",
                         "i"="Use logical, 0/1, or documented labels (external/test/holdout vs internal/train)."))
      extlog<-lab%in%yes
    }
    if(!any(extlog))cli::cli_abort("External split found no external (test) rows.")
    if(all(extlog))cli::cli_abort("External split found no internal rows for train/calibration.")
    assignment[extlog]<-"test"
    avail<-which(!extlog);avail<-sample(avail)
    if(prop_calibration>0 && length(avail)<2L)
      cli::cli_abort("Too few internal rows to form train and calibration sets.")
    nt<-floor(length(avail)*prop_train/(prop_train+prop_calibration))
    nt<-min(max(nt,1L),length(avail)-(prop_calibration>0))
    assignment[avail[seq_len(nt)]]<-"train"
    rest<-avail[-seq_len(nt)]
    if(length(rest))assignment[rest]<-"calibration"
    id_cols<-unique(c(id_cols,external_col))
  }
  if(any(is.na(assignment)))cli::cli_abort("Split assignment contains missing values.")
  counts<-table(factor(assignment,levels=c("train","calibration","test")))
  if(counts[["train"]]==0L||counts[["test"]]==0L)
    cli::cli_abort("Split produced an empty train or test set; adjust proportions/groups.")
  if(prop_calibration>0&&counts[["calibration"]]==0L)
    cli::cli_abort("Split produced an empty calibration set; adjust proportions/groups.")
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
  if(!length(id_cols))return(data.frame(check="group_overlap",overlap=NA_integer_,passed=NA))
  .aps_has_cols(x@data,id_cols)
  key<-interaction(x@data[id_cols],drop=TRUE,lex.order=TRUE)
  sets<-split(x@assignment$set,key)
  overlap<-sum(vapply(sets,function(z)length(unique(z))>1L,logical(1)))
  data.frame(check="group_overlap",overlap=overlap,passed=overlap==0)
}

#' Create grouped or time-blocked folds
#' @export
aps_folds <- function(data,v=5,id_cols=NULL,time_col=NULL,seed=123,embargo=0L) {
  if(!is.data.frame(data))cli::cli_abort("{.arg data} must be data.frame.")
  v<-as.integer(v)
  if(length(v)!=1L||is.na(v)||v<2L)cli::cli_abort("{.arg v} must be at least 2.")
  embargo<-as.integer(embargo)
  if(length(embargo)!=1L||is.na(embargo)||embargo<0L)
    cli::cli_abort("{.arg embargo} must be a non-negative integer (unique-time periods).")
  .restore_rng<-.aps_seed_guard(seed);on.exit(.restore_rng(),add=TRUE)
  n<-nrow(data)
  if(!is.null(time_col)) {
    .aps_has_cols(data,time_col)
    if(anyNA(data[[time_col]]))cli::cli_abort("Time column contains missing values.")
    ut<-sort(unique(data[[time_col]]))
    if(length(ut)<v)
      cli::cli_abort("Temporal folds require at least {.arg v} distinct times.")
    # Contiguous blocked folds over unique times: validation periods are
    # never interleaved with future periods in other folds. With embargo>0,
    # the embargo periods after each validation block are marked fold 0
    # (excluded) so tuning must drop them from training.
    block<-cut(seq_along(ut),breaks=v,labels=FALSE)
    fold_of_time<-block
    if(embargo>0L) {
      for(b in seq_len(v-1L)) {
        last<-max(which(block==b))
        excl<-seq.int(last+1L,min(length(ut),last+embargo))
        fold_of_time[excl]<-0L
      }
    }
    out<-as.integer(fold_of_time[match(data[[time_col]],ut)])
    if(!is.null(id_cols)) {
      .aps_has_cols(data,id_cols)
      key<-interaction(data[id_cols],drop=TRUE,lex.order=TRUE)
      crossed<-sum(vapply(split(out[out>0],key[out>0]),
                           function(z)length(unique(z))>1L,logical(1)))
      if(crossed>0)
        cli::cli_warn("{crossed} group(s) cross temporal folds; grouped-time leakage remains possible. Consider group folds or a grouped temporal design.")
    }
  } else if(!is.null(id_cols)) {
    .aps_has_cols(data,id_cols)
    key<-interaction(data[id_cols],drop=TRUE,lex.order=TRUE)
    lev<-sample(levels(key))
    if(length(lev)<v)
      cli::cli_abort("{.arg v} exceeds the number of groups ({length(lev)}); folds would be empty.")
    fmap<-setNames(rep(seq_len(v),length.out=length(lev)),lev)
    out<-as.integer(fmap[as.character(key)])
  } else {
    if(n<v)cli::cli_abort("{.arg v} exceeds the number of rows.")
    out<-sample(rep(seq_len(v),length.out=n))
  }
  data.frame(row=seq_len(n),fold=out)
}

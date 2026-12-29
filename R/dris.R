# Diagnosis and Recommendation Integrated System -------------------------

.aps_dris_df <- function(x) {
  if(S7::S7_inherits(x,AgriNutrition))return(x@data)
  if(is.data.frame(x))return(x)
  cli::cli_abort("{.arg x} must be AgriNutrition or data.frame.")
}
.aps_dris_units <- function(x,nutrients) {
  if(S7::S7_inherits(x,AgriNutrition))return(x@units[nutrients])
  as.list(stats::setNames(rep(NA_character_,length(nutrients)),nutrients))
}
.aps_dris_reference <- function(d,yield=NULL,reference=NULL,reference_quantile=.75) {
  n<-nrow(d)
  if(!is.null(reference)) {
    if(length(reference)!=n)cli::cli_abort("{.arg reference} must have one value per row.")
    ref<-as.logical(reference);ref[is.na(ref)]<-FALSE
    return(list(mask=ref,definition=list(type="explicit",n_reference=sum(ref))))
  }
  if(is.null(yield))cli::cli_abort("Provide {.arg reference} or {.arg yield}.")
  if(is.character(yield)&&length(yield)==1L&&yield%in%names(d)) y<-as.numeric(d[[yield]]) else y<-as.numeric(yield)
  if(length(y)!=n)cli::cli_abort("{.arg yield} must be a column or one value per row.")
  cutoff<-stats::quantile(y,probs=reference_quantile,na.rm=TRUE,names=FALSE,type=7)
  ref<-is.finite(y)&y>=cutoff
  list(mask=ref,definition=list(type="yield_quantile",quantile=reference_quantile,
                                cutoff=cutoff,n_reference=sum(ref),yield_name=if(is.character(yield))yield else NULL))
}
.aps_pair_candidates <- function(nutrients) {
  cmb<-utils::combn(nutrients,2,simplify=FALSE)
  do.call(rbind,lapply(cmb,function(z)data.frame(a=z[1],b=z[2],stringsAsFactors=FALSE)))
}
.aps_ratio_stat <- function(d,a,b,mask) {
  z<-as.numeric(d[[a]])/as.numeric(d[[b]])
  z[!is.finite(z)|z<=0]<-NA_real_
  zr<-z[mask]
  c(mean=mean(zr,na.rm=TRUE),sd=stats::sd(zr,na.rm=TRUE),
    cv_pct=100*stats::sd(zr,na.rm=TRUE)/mean(zr,na.rm=TRUE),
    n=sum(is.finite(zr)))
}

#' Build DRIS norms
#'
#' @param x AgriNutrition or data frame.
#' @param nutrients Nutrients included in DRIS.
#' @param yield Yield/productivity column or vector used to define reference.
#' @param reference Explicit logical reference vector; overrides yield rule.
#' @param reference_quantile Upper yield quantile used as reference.
#' @param ratio_selection canonical, variance, correlation, or explicit.
#' @param ratios Explicit data frame numerator/denominator when selected.
#' @param min_reference Minimum reference observations per ratio.
#' @return AgriDRISNorms.
#' @export
aps_dris_norms <- function(x,nutrients=NULL,yield=NULL,reference=NULL,
                           reference_quantile=.75,
                           ratio_selection=c("canonical","variance","correlation","explicit"),
                           ratios=NULL,min_reference=10L) {
  ratio_selection<-match.arg(ratio_selection);d<-.aps_dris_df(x)
  if(is.null(nutrients)) {
    if(S7::S7_inherits(x,AgriNutrition))nutrients<-x@nutrients
    else cli::cli_abort("{.arg nutrients} is required for data-frame input.")
  }
  nutrients<-unique(as.character(nutrients));.aps_has_cols(d,nutrients)
  for(nm in nutrients) {
    z<-as.numeric(d[[nm]])
    if(any(is.finite(z)&z<=0))cli::cli_abort("DRIS nutrient {.val {nm}} contains non-positive values.")
  }
  rr<-.aps_dris_reference(d,yield,reference,reference_quantile)
  ref<-rr$mask
  if(sum(ref)<min_reference)cli::cli_abort("Reference population is smaller than {.arg min_reference}.")
  pair<-.aps_pair_candidates(nutrients)

  if(ratio_selection=="explicit") {
    if(!is.data.frame(ratios))cli::cli_abort("{.arg ratios} must be supplied for explicit selection.")
    .aps_has_cols(ratios,c("numerator","denominator"))
    selected<-ratios[c("numerator","denominator")]
    if(any(!selected$numerator%in%nutrients)|any(!selected$denominator%in%nutrients))
      cli::cli_abort("Explicit ratios contain nutrients outside {.arg nutrients}.")
    if(any(selected$numerator==selected$denominator))
      cli::cli_abort("Explicit DRIS ratios must not be self-ratios (numerator == denominator).")
    if(anyDuplicated(paste(selected$numerator,selected$denominator,sep="/")))
      cli::cli_abort("Explicit DRIS ratios contain duplicates, which would double-count functions.")
    selected$selection_metric<-NA_real_
  } else {
    sel<-list()
    yv<-NULL
    if(ratio_selection=="correlation") {
      if(is.null(yield))cli::cli_abort("Correlation ratio selection requires {.arg yield}.")
      yv<-if(is.character(yield)&&yield%in%names(d))as.numeric(d[[yield]])else as.numeric(yield)
    }
    for(i in seq_len(nrow(pair))) {
      a<-pair$a[i];b<-pair$b[i]
      r1<-as.numeric(d[[a]])/as.numeric(d[[b]])
      r2<-as.numeric(d[[b]])/as.numeric(d[[a]])
      if(ratio_selection=="canonical") {
        num<-a;den<-b;metric<-NA_real_
      } else if(ratio_selection=="variance") {
        v1r<-stats::var(r1[ref],na.rm=TRUE);v1l<-stats::var(r1[!ref],na.rm=TRUE)
        v2r<-stats::var(r2[ref],na.rm=TRUE);v2l<-stats::var(r2[!ref],na.rm=TRUE)
        f1<-v1l/v1r;f2<-v2l/v2r
        if(!is.finite(f1))f1<--Inf;if(!is.finite(f2))f2<--Inf
        if(f2>f1){num<-b;den<-a;metric<-f2}else{num<-a;den<-b;metric<-f1}
      } else {
        c1<-suppressWarnings(stats::cor(r1,yv,use="complete.obs"))
        c2<-suppressWarnings(stats::cor(r2,yv,use="complete.obs"))
        if(!is.finite(c1))c1<-0;if(!is.finite(c2))c2<-0
        if(abs(c2)>abs(c1)){num<-b;den<-a;metric<-c2}else{num<-a;den<-b;metric<-c1}
      }
      sel[[i]]<-data.frame(numerator=num,denominator=den,selection_metric=metric,
                           stringsAsFactors=FALSE)
    }
    selected<-do.call(rbind,sel)
  }

  norms<-list()
  for(i in seq_len(nrow(selected))) {
    a<-selected$numerator[i];b<-selected$denominator[i]
    st<-.aps_ratio_stat(d,a,b,ref)
    norms[[i]]<-data.frame(
      numerator=a,denominator=b,mean=unname(st["mean"]),sd=unname(st["sd"]),
      cv_pct=unname(st["cv_pct"]),n=as.integer(st["n"]),
      selection_method=ratio_selection,
      selection_metric=if("selection_metric"%in%names(selected))selected$selection_metric[i]else NA_real_,
      stringsAsFactors=FALSE
    )
  }
  norms<-do.call(rbind,norms);rownames(norms)<-NULL
  bad<-!is.finite(norms$mean)|!is.finite(norms$sd)|norms$sd<=0|norms$n<min_reference
  if(any(bad)) {
    cli::cli_warn("{sum(bad)} DRIS ratio norm(s) were unusable and removed.")
    norms<-norms[!bad,,drop=FALSE]
  }
  AgriDRISNorms(
    norms=norms,nutrients=nutrients,units=.aps_dris_units(x,nutrients),
    reference_mask=ref,reference_definition=rr$definition,
    reference_data=d,ratio_selection=ratio_selection,
    metadata=list(created_at=.aps_timestamp(),
      warning=paste(
        "Norm validity is population-, crop-, tissue-, stage- and method-specific.",
        "External validation is required before advisory use."
      ))
  )
}

.aps_dris_f <- function(x,mean,sd,cv,method,k=1) {
  if(!is.finite(x)||x<=0||!is.finite(mean)||mean<=0||!is.finite(sd)||sd<=0)return(NA_real_)
  if(method=="jones")return((x-mean)*k/sd)
  if(method=="elwali_gascho" && x>=mean-sd && x<=mean+sd)return(0)
  if(!is.finite(cv)||cv<=0)return(NA_real_)
  if(x<mean)(1-mean/x)*(100*k/cv) else (x/mean-1)*(100*k/cv)
}

#' Calculate individual DRIS ratio functions
#'
#' @param x Diagnostic samples.
#' @param norms AgriDRISNorms.
#' @param id Optional sample ID column.
#' @param method Jones, Beaufils, or Elwali-Gascho.
#' @param k Sensitivity constant.
#' @return Long data frame of DRIS functions.
#' @export
aps_dris_functions <- function(x,norms,id=NULL,
                               method=c("jones","beaufils","elwali_gascho"),
                               k=1) {
  method<-match.arg(method);S7::check_is_S7(norms,AgriDRISNorms,arg="norms")
  d<-.aps_dris_df(x);.aps_has_cols(d,norms@nutrients)
  # Unit contract: when both sides declare units they must agree.
  xu<-.aps_dris_units(x,norms@nutrients); nu<-norms@units
  for(nm in norms@nutrients) {
    a<-xu[[nm]]; b<-nu[[nm]]
    if(!is.null(a)&&!is.null(b)&&!is.na(a)&&!is.na(b)&&a!=b)
      cli::cli_abort("Unit mismatch for {.val {nm}}: diagnostic data use {.val {a}} but DRIS norms use {.val {b}}.")
  }
  ids<-if(is.null(id))seq_len(nrow(d)) else {.aps_has_cols(d,id);d[[id]]}
  if(!is.null(id)).aps_check_unique_ids(ids)
  out<-list();kk<-0L
  for(i in seq_len(nrow(d))) {
    for(j in seq_len(nrow(norms@norms))) {
      nr<-norms@norms[j,,drop=FALSE]
      ratio<-as.numeric(d[[nr$numerator]][i])/as.numeric(d[[nr$denominator]][i])
      f<-.aps_dris_f(ratio,nr$mean,nr$sd,nr$cv_pct,method,k)
      kk<-kk+1L
      out[[kk]]<-data.frame(
        sample_id=ids[i],numerator=nr$numerator,denominator=nr$denominator,
        ratio=ratio,norm_mean=nr$mean,norm_sd=nr$sd,cv_pct=nr$cv_pct,
        function_value=f,method=method,stringsAsFactors=FALSE
      )
    }
  }
  ans<-do.call(rbind,out);rownames(ans)<-NULL;ans
}

#' Calculate DRIS nutrient indices and nutritional balance
#'
#' @param x Diagnostic samples.
#' @param norms AgriDRISNorms.
#' @param id Optional sample ID column.
#' @param method Formula variant.
#' @param k Sensitivity constant.
#' @return AgriDRIS.
#' @export
aps_dris <- function(x,norms,id=NULL,
                     method=c("jones","beaufils","elwali_gascho"),k=1) {
  method<-match.arg(method);S7::check_is_S7(norms,AgriDRISNorms,arg="norms")
  f<-aps_dris_functions(x,norms,id=id,method=method,k=k)
  ids<-unique(f$sample_id);idx<-list();z<-0L
  for(sid in ids) {
    ff<-f[f$sample_id==sid,,drop=FALSE]
    for(nu in norms@nutrients) {
      plus<-ff$function_value[ff$numerator==nu]
      minus<-ff$function_value[ff$denominator==nu]
      vals<-c(plus,-minus);vals<-vals[is.finite(vals)]
      z<-z+1L
      idx[[z]]<-data.frame(sample_id=sid,nutrient=nu,
                            index=if(length(vals))mean(vals)else NA_real_,
                            n_functions=length(vals),stringsAsFactors=FALSE)
    }
  }
  ind<-do.call(rbind,idx);rownames(ind)<-NULL
  sm<-list()
  for(i in seq_along(ids)) {
    sid<-ids[i];q<-ind[ind$sample_id==sid,,drop=FALSE]
    good<-is.finite(q$index)
    nbi<-sum(abs(q$index[good]))
    nbim<-if(any(good))mean(abs(q$index[good]))else NA_real_
    sm[[i]]<-data.frame(
      sample_id=sid,NBI=nbi,NBIm=nbim,
      most_negative=if(any(good))q$nutrient[which.min(q$index)]else NA_character_,
      most_positive=if(any(good))q$nutrient[which.max(q$index)]else NA_character_,
      index_sum=sum(q$index[good]),stringsAsFactors=FALSE
    )
  }
  sm<-do.call(rbind,sm);rownames(sm)<-NULL
  AgriDRIS(
    indices=ind,functions=f,summary=sm,method=method,norms=norms,
    metadata=list(
      created_at=.aps_timestamp(),k=k,
      interpretation=paste(
        "More-negative indices indicate relative deficiency within the DRIS",
        "balance system; more-positive indices indicate relative excess.",
        "They do not prove fertilizer response."
      )
    )
  )
}

#' Nutritional balance index from a DRIS result
#'
#' @param x AgriDRIS.
#' @return Data frame with NBI and NBIm.
#' @export
aps_dris_nbi <- function(x) {
  S7::check_is_S7(x,AgriDRIS,arg="x")
  x@summary[c("sample_id","NBI","NBIm","index_sum")]
}

#' Rank DRIS indices within samples
#'
#' @param x AgriDRIS.
#' @param direction deficiency or excess.
#' @return Ranked long data frame.
#' @export
aps_dris_rank <- function(x,direction=c("deficiency","excess")) {
  S7::check_is_S7(x,AgriDRIS,arg="x");direction<-match.arg(direction)
  d<-x@indices
  sp<-split(seq_len(nrow(d)),d$sample_id)
  out<-list();k<-0L
  for(sid in names(sp)) {
    z<-d[sp[[sid]],,drop=FALSE]
    ord<-if(direction=="deficiency")order(z$index,na.last=TRUE)else order(-z$index,na.last=TRUE)
    z<-z[ord,,drop=FALSE];z$rank<-seq_len(nrow(z));k<-k+1L;out[[k]]<-z
  }
  ans<-do.call(rbind,out);rownames(ans)<-NULL;ans
}

#' Categorize DRIS indices using an explicit balanced band
#'
#' @param x AgriDRIS.
#' @param balanced_band Absolute index magnitude considered near balance.
#' @return Long diagnosis table.
#' @export
aps_dris_status <- function(x,balanced_band=0) {
  S7::check_is_S7(x,AgriDRIS,arg="x")
  if(length(balanced_band)!=1L||!is.finite(balanced_band)||balanced_band<0)
    cli::cli_abort("{.arg balanced_band} must be a non-negative scalar.")
  d<-x@indices
  d$status<-ifelse(!is.finite(d$index),NA_character_,
                   ifelse(abs(d$index)<=balanced_band,"near_balance",
                          ifelse(d$index<0,"relative_deficiency","relative_excess")))
  d
}

#' Bootstrap DRIS norm uncertainty and limiting-nutrient rank
#'
#' @param norms AgriDRISNorms containing its reference data.
#' @param newdata Diagnostic data.
#' @param id Optional sample ID.
#' @param method DRIS formula.
#' @param B Bootstrap replicates.
#' @param conf Confidence level.
#' @param seed Random seed.
#' @param cluster Optional column name in the reference data identifying
#'   clusters (plots/blocks/plants) resampled whole; default resamples
#'   rows i.i.d. (historical behaviour).
#' @param strata Optional column name in the reference data; resampling
#'   is performed within strata (clusters must be nested in strata).
#' @param interval_method Interval method: percentile (default), basic
#'   or BCa (jackknife over the declared resampling units, with a
#'   declared percentile fallback when not estimable).
#' @return AgriDRISBootstrap.
#' @export
aps_dris_bootstrap <- function(norms,newdata,id=NULL,
                               method=c("jones","beaufils","elwali_gascho"),
                               B=200L,conf=.95,seed=123,
                               cluster=NULL,strata=NULL,
                               interval_method=c("percentile","basic","bca")) {
  S7::check_is_S7(norms,AgriDRISNorms,arg="norms");method<-match.arg(method)
  interval_method<-match.arg(interval_method)
  B<-as.integer(B);.aps_check_conf(conf)
  if(B<2L)cli::cli_abort("{.arg B} must be at least 2.")
  refdata<-norms@reference_data[norms@reference_mask,,drop=FALSE]
  if(nrow(refdata)<3L)cli::cli_abort("Reference population too small for bootstrap.")
  nd<-.aps_dris_df(newdata)
  ids<-if(is.null(id))seq_len(nrow(nd)) else {.aps_has_cols(nd,id);nd[[id]]}
  oldseed<-if(exists(".Random.seed",envir=.GlobalEnv,inherits=FALSE))get(".Random.seed",envir=.GlobalEnv)else NULL
  on.exit({
    if(is.null(oldseed)){if(exists(".Random.seed",envir=.GlobalEnv,inherits=FALSE))rm(".Random.seed",envir=.GlobalEnv)}
    else assign(".Random.seed",oldseed,envir=.GlobalEnv)
  },add=TRUE)
  if(!is.null(cluster)) .aps_has_cols(refdata,cluster)
  if(!is.null(strata)) .aps_has_cols(refdata,strata)
  design<-.aps_boot_design(nrow(refdata),
    cluster=if(is.null(cluster))NULL else refdata[[cluster]],
    strata=if(is.null(strata))NULL else refdata[[strata]],
    cluster_name=cluster,strata_name=strata)
  replicate_idx<-function(ii){
    nb<-aps_dris_norms(
      refdata[ii,,drop=FALSE],nutrients=norms@nutrients,
      reference=rep(TRUE,length(ii)),ratio_selection="explicit",
      ratios=norms@norms[c("numerator","denominator")],
      min_reference=3L
    )
    aps_dris(nd,nb,id=id,method=method)@indices
  }
  point<-aps_dris(nd,norms,id=id,method=method)@indices
  set.seed(seed)
  all<-list();n_failed<-0L
  for(b in seq_len(B)) {
    z<-tryCatch(replicate_idx(.aps_boot_draw(design)),
                error=function(e)NULL)
    if(is.null(z)){n_failed<-n_failed+1L;next}
    z$bootstrap<-b;all[[length(all)+1L]]<-z
  }
  if(!length(all))cli::cli_abort("All bootstrap replicates failed.")
  if(n_failed)cli::cli_warn(paste0(n_failed," of ",B,
    " bootstrap replicates failed and were excluded; see B_failed."))
  boot<-do.call(rbind,all);rownames(boot)<-NULL
  jack<-NULL
  if(interval_method=="bca"){
    jack<-do.call(rbind,lapply(.aps_boot_jackknife(design),function(ii){
      z<-tryCatch(replicate_idx(ii),error=function(e)NULL)
      if(is.null(z))return(NULL)
      z$jack<-1L;z
    }))
  }
  key<-interaction(boot$sample_id,boot$nutrient,drop=TRUE,lex.order=TRUE)
  sp<-split(seq_len(nrow(boot)),key)
  ints<-lapply(sp,function(ii){
    z<-boot[ii,,drop=FALSE];v<-z$index
    est<-point$index[point$sample_id==z$sample_id[1] &
                     point$nutrient==z$nutrient[1]]
    est<-if(length(est))est[1] else NA_real_
    jv<-if(is.null(jack))NULL else
      jack$index[jack$sample_id==z$sample_id[1] &
                 jack$nutrient==z$nutrient[1]]
    iv<-.aps_interval(v,est,conf,interval_method,jack=jv)
    data.frame(sample_id=z$sample_id[1],nutrient=z$nutrient[1],
      estimate=est,mean=mean(v,na.rm=TRUE),sd=stats::sd(v,na.rm=TRUE),
      mcse_mean=stats::sd(v,na.rm=TRUE)/sqrt(sum(is.finite(v))),
      lower=iv$lower,upper=iv$upper,n_boot=sum(is.finite(v)),
      interval_method=iv$method_used,
      stringsAsFactors=FALSE)
  })
  ints<-do.call(rbind,ints);rownames(ints)<-NULL

  # Probability each nutrient is the most negative within a bootstrap/sample.
  grp<-split(seq_len(nrow(boot)),interaction(boot$sample_id,boot$bootstrap,drop=TRUE,lex.order=TRUE))
  winners<-lapply(grp,function(ii){
    z<-boot[ii,,drop=FALSE];z$nutrient[which.min(z$index)]
  })
  win_df<-data.frame(
    sample_boot=names(winners),
    nutrient=unlist(winners,use.names=FALSE),
    stringsAsFactors=FALSE
  )
  # Recover sample id robustly from boot groups.
  win_rows<-lapply(grp,function(ii){
    z<-boot[ii,,drop=FALSE]
    data.frame(sample_id=z$sample_id[1],nutrient=z$nutrient[which.min(z$index)],
               stringsAsFactors=FALSE)
  })
  win<-do.call(rbind,win_rows)
  rp<-list();k<-0L
  for(sid in unique(win$sample_id)) {
    z<-win[win$sample_id==sid,,drop=FALSE]
    tab<-table(factor(z$nutrient,levels=norms@nutrients))
    for(nu in norms@nutrients) {
      k<-k+1L
      rp[[k]]<-data.frame(sample_id=sid,nutrient=nu,
                          p_most_negative=as.numeric(tab[nu])/sum(tab),
                          stringsAsFactors=FALSE)
    }
  }
  rp<-do.call(rbind,rp);rownames(rp)<-NULL
  AgriDRISBootstrap(
    intervals=ints,rank_probability=rp,B=B,method=method,
    metadata=c(list(created_at=.aps_timestamp()),
      .aps_boot_meta(design,interval_method,B,conf,seed,n_failed),
      list(warning="Bootstrap reflects reference-sample uncertainty, not all sources of agronomic uncertainty."))
  )
}

# Multi-sensor fusion and descriptive multistress -----------------------

.aps_numeric_features <- function(d,by)names(d)[vapply(d,is.numeric,logical(1)) & !names(d)%in%by]
.aps_scale_block <- function(m,scaling) {
  if(scaling=="none")return(list(x=m,center=rep(0,ncol(m)),scale=rep(1,ncol(m))))
  cen<-colMeans(m,na.rm=TRUE);x<-sweep(m,2L,cen,"-")
  if(scaling=="zscore"){s<-apply(m,2L,stats::sd,na.rm=TRUE);s[!is.finite(s)|s==0]<-1;x<-sweep(x,2L,s,"/")}else s<-rep(1,ncol(m))
  list(x=x,center=cen,scale=s)
}

#' Align and fuse multiple sensor blocks by biological identifiers
#' @export
aps_sensor_fusion <- function(blocks,by,method=c("early","block_scaled"),
                              scaling=c("zscore","center","none"),require_complete=TRUE,
                              exclude=NULL) {
  method<-match.arg(method);scaling<-match.arg(scaling)
  if(!is.list(blocks)||length(blocks)<2L||is.null(names(blocks)))cli::cli_abort("{.arg blocks} must be a named list of at least two data frames.")
  by<-as.character(by);proc<-list();weights<-list();map<-list();k<-0L
  for(nm in names(blocks)){
    d<-blocks[[nm]];if(!is.data.frame(d))cli::cli_abort("Every fusion block must be a data.frame.");.aps_has_cols(d,by)
    if(!.aps_is_unique_key(d,by))cli::cli_abort("Fusion key is not unique in block {.val {nm}}.")
    feats<-setdiff(.aps_numeric_features(d,by),exclude)
    if(!length(feats))cli::cli_abort("Block {.val {nm}} has no numeric features (after {.arg exclude}).")
    m<-as.matrix(d[feats]);sc<-.aps_scale_block(m,if(method=="early")"none" else scaling)
    if(method=="block_scaled"){fro<-sqrt(sum(sc$x^2,na.rm=TRUE));w<-if(is.finite(fro)&&fro>0)1/fro else 1;sc$x<-sc$x*w}else w<-1
    z<-d[by];for(j in seq_along(feats)){new<-paste0(nm,"__",feats[j]);z[[new]]<-sc$x[,j];k<-k+1L;map[[k]]<-data.frame(block=nm,source_feature=feats[j],fused_feature=new,stringsAsFactors=FALSE)}
    proc[[nm]]<-z;weights[[nm]]<-list(center=sc$center,scale=sc$scale,block_weight=w,features=feats)
  }
  if(require_complete) {
    keysets<-lapply(blocks,function(d).aps_comp_key(d,by))
    ref<-keysets[[1]]
    for(nm in names(keysets)) {
      if(!setequal(keysets[[nm]],ref))
        cli::cli_abort(c("Fusion keys differ between blocks (block {.val {nm}}).",
                         "i"="require_complete=TRUE requires identical keys in every block; align explicitly or set require_complete=FALSE."))
    }
  }
  out<-proc[[1]]
  for(i in 2:length(proc))out<-merge(out,proc[[i]],by=by,all=!require_complete,sort=FALSE)
  if(require_complete && anyNA(out))cli::cli_abort("Aligned fusion contains missing values; set require_complete=FALSE or repair upstream.")
  AgriSensorFusion(data=out,block_map=do.call(rbind,map),by=by,method=method,scaling=if(method=="early")"none" else scaling,weights=weights,
    metadata=list(created_at=.aps_timestamp(),n_blocks=length(blocks),warning="Rows are biological keys; pixels, bands and repeated readings must be summarized or modeled before fusion."))
}

#' Alias for block-scaled multi-block fusion
#' @export
aps_multiblock <- function(blocks,by,scaling=c("zscore","center","none"),require_complete=TRUE,exclude=NULL) {
  aps_sensor_fusion(blocks,by=by,method="block_scaled",scaling=match.arg(scaling),require_complete=require_complete,exclude=exclude)
}

#' Construct multistress combination labels from logical stress indicators
#' @export
aps_multistress <- function(data,stress_cols,control="control") {
  if(!is.data.frame(data))cli::cli_abort("{.arg data} must be a data.frame.");.aps_has_cols(data,stress_cols);z<-data
  for(nm in stress_cols)if(!is.logical(z[[nm]]))cli::cli_abort("Stress indicator {.val {nm}} must be logical.")
  z$multistress<-vapply(seq_len(nrow(z)),function(i){hit<-stress_cols[vapply(stress_cols,function(nm)isTRUE(z[[nm]][i]),logical(1))];if(!length(hit))control else paste(hit,collapse="_x_")},character(1));z
}

#' Construct descriptive stress fingerprints relative to a control group
#' @export
aps_stress_fingerprint <- function(data,stress,features,control="control",
                                   scale=c("control_sd","pooled_sd","raw")) {
  scale<-match.arg(scale);if(!is.data.frame(data))cli::cli_abort("{.arg data} must be data.frame.");.aps_has_cols(data,c(stress,features));grp<-as.character(data[[stress]])
  if(!control%in%grp)cli::cli_abort("Control label is absent.");lev<-setdiff(unique(grp),control);out<-list();k<-0L
  for(g in lev)for(f in features){a<-as.numeric(data[[f]][grp==g]);c0<-as.numeric(data[[f]][grp==control]);dif<-mean(a,na.rm=TRUE)-mean(c0,na.rm=TRUE);den<-switch(scale,raw=1,control_sd=stats::sd(c0,na.rm=TRUE),pooled_sd=sqrt(((sum(is.finite(a))-1)*stats::var(a,na.rm=TRUE)+(sum(is.finite(c0))-1)*stats::var(c0,na.rm=TRUE))/max(1,sum(is.finite(a))+sum(is.finite(c0))-2)));if(!is.finite(den)||den==0)eff<-NA_real_ else eff<-dif/den;k<-k+1L;out[[k]]<-data.frame(stress=g,feature=f,n_stress=sum(is.finite(a)),n_control=sum(is.finite(c0)),mean_stress=mean(a,na.rm=TRUE),mean_control=mean(c0,na.rm=TRUE),difference=dif,effect=eff,stringsAsFactors=FALSE)}
  AgriStressFingerprint(fingerprint=do.call(rbind,out),control=control,stress_column=stress,features=features,scale=scale,metadata=list(created_at=.aps_timestamp(),warning="Fingerprints are descriptive effects, not trained classifiers."))
}

#' Explicit reference-based stress severity score
#' @export
aps_stress_severity <- function(data,features,reference,directions,weights=NULL,id=NULL) {
  if(!is.data.frame(data))cli::cli_abort("{.arg data} must be data.frame.");.aps_has_cols(data,features)
  if(length(reference)!=nrow(data))cli::cli_abort("{.arg reference} must contain one logical value per row.");reference<-as.logical(reference)
  if(sum(reference,na.rm=TRUE)<2L)cli::cli_abort("At least two reference rows are required.")
  if(is.null(names(directions))&&length(directions)==length(features))names(directions)<-features
  if(is.null(weights))weights<-stats::setNames(rep(1,length(features)),features) else if(is.null(names(weights))&&length(weights)==length(features))names(weights)<-features
  if(!all(features%in%names(directions))||!all(features%in%names(weights)))cli::cli_abort("Directions and weights must cover every feature.")
  Z<-matrix(NA_real_,nrow(data),length(features),dimnames=list(NULL,features))
  for(j in seq_along(features)){f<-features[j];mu<-mean(data[[f]][reference],na.rm=TRUE);s<-stats::sd(data[[f]][reference],na.rm=TRUE);if(!is.finite(s)||s==0)s<-1;Z[,j]<-(as.numeric(data[[f]])-mu)/s*as.numeric(directions[[f]])}
  w<-as.numeric(weights[features]);score<-as.numeric(Z%*%w/sum(abs(w)))
  data.frame(sample_id=if(is.null(id))seq_len(nrow(data))else data[[id]],severity_score=score,stringsAsFactors=FALSE)
}

#' Detect first sustained deviation from a contemporaneous control
#' @export
aps_early_warning <- function(data,feature,time,group,control="control",
                              threshold=2,direction=c("both","increase","decrease"),consecutive=1L) {
  direction<-match.arg(direction);if(!is.data.frame(data))cli::cli_abort("{.arg data} must be data.frame.");.aps_has_cols(data,c(feature,time,group));consecutive<-as.integer(consecutive);times<-sort(unique(data[[time]]));grps<-setdiff(unique(as.character(data[[group]])),control);traj<-list();k<-0L
  for(t in times){c0<-as.numeric(data[[feature]][data[[time]]==t & as.character(data[[group]])==control]);mu<-mean(c0,na.rm=TRUE);s<-stats::sd(c0,na.rm=TRUE);if(!is.finite(s)||s==0)s<-NA_real_;for(g in grps){z<-as.numeric(data[[feature]][data[[time]]==t & as.character(data[[group]])==g]);m<-mean(z,na.rm=TRUE);zz<-(m-mu)/s;k<-k+1L;traj[[k]]<-data.frame(time=t,group=g,n=sum(is.finite(z)),mean=m,control_mean=mu,control_sd=s,z=zz,stringsAsFactors=FALSE)}}
  tr<-do.call(rbind,traj);tr$signal<-switch(direction,both=abs(tr$z)>=threshold,increase=tr$z>=threshold,decrease=tr$z<=-threshold);det<-list()
  for(i in seq_along(grps)){g<-grps[i];z<-tr[tr$group==g,,drop=FALSE];hit<-rep(FALSE,nrow(z));if(consecutive<=1L)hit<-z$signal else if(nrow(z)>=consecutive)for(j in seq_len(nrow(z)-consecutive+1L))if(isTRUE(all(z$signal[j:(j+consecutive-1L)],na.rm=FALSE)))hit[j+consecutive-1L]<-TRUE;ix<-which(hit)[1];det[[i]]<-data.frame(group=g,detection_time=if(length(ix))z$time[ix]else NA,detected=length(ix)>0,stringsAsFactors=FALSE)}
  AgriEarlyWarning(trajectory=tr,detection=do.call(rbind,det),feature=feature,time=time,group=group,control=control,metadata=list(created_at=.aps_timestamp(),threshold=threshold,direction=direction,consecutive=consecutive,warning="Detection is a reference-band rule, not a validated predictive alarm."))
}

#' Extract early-warning detection times
#' @export
aps_detection_time <- function(x) {S7::check_is_S7(x,AgriEarlyWarning,arg="x");x@detection}

#' Compare stress fingerprints by Euclidean distance in common effect space
#' @export
aps_stress_fingerprint_distance <- function(x) {
  S7::check_is_S7(x,AgriStressFingerprint,arg="x");d<-x@fingerprint;wide<-reshape(d[c("stress","feature","effect")],idvar="stress",timevar="feature",direction="wide");rn<-wide$stress;M<-as.matrix(wide[setdiff(names(wide),"stress")]);rownames(M)<-rn;as.matrix(stats::dist(M))
}

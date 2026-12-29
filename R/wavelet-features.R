# Orthonormal Haar wavelet feature engineering ---------------------------

.aps_next_pow2 <- function(n)2^ceiling(log2(max(2,n)))
.aps_pad_signal <- function(x,n2,pad) {
  if(length(x)==n2)return(x);k<-n2-length(x)
  if(pad=="error")cli::cli_abort("Signal length must be a power of two when pad='error'.")
  if(pad=="zero")return(c(x,rep(0,k)))
  if(length(x)==1L)return(rep(x,n2))
  ext<-rep(rev(x),length.out=k);c(x,ext)
}
.aps_haar_dwt <- function(x,levels=NULL,pad=c("zero","reflect","error")) {
  pad<-match.arg(pad);x<-as.numeric(x)
  if(any(!is.finite(x)))cli::cli_abort("Wavelet input must be finite.")
  n0<-length(x);n2<-.aps_next_pow2(n0);xp<-.aps_pad_signal(x,n2,pad)
  maxlev<-as.integer(log2(n2))
  if(is.null(levels))levels<-maxlev else {
    levels<-as.integer(levels)
    if(length(levels)!=1L||is.na(levels)||levels<1L)
      cli::cli_abort("{.arg levels} must be a positive integer.")
    if(levels>maxlev){
      cli::cli_warn("{.arg levels}={levels} exceeds the maximum {maxlev} for this signal; using {maxlev}.")
      levels<-maxlev
    }
  }
  cur<-xp;details<-vector("list",levels)
  for(j in seq_len(levels)){odd<-cur[seq(1,length(cur),2)];even<-cur[seq(2,length(cur),2)];details[[j]]<-(odd-even)/sqrt(2);cur<-(odd+even)/sqrt(2)}
  list(approx=cur,details=details,original_length=n0,padded_length=n2,pad=pad)
}
.aps_wave_feature_row <- function(x,levels,pad) {
  w<-.aps_haar_dwt(x,levels,pad);ed<-vapply(w$details,function(z)sum(z^2),numeric(1));ea<-sum(w$approx^2);tot<-ea+sum(ed)
  p<-if(tot>0)c(ed,ea)/tot else numeric();p<-p[p>0]
  vals<-c(stats::setNames(ed,paste0("E_D",seq_along(ed))),E_A=ea,E_total=tot,wavelet_entropy=if(length(p)) -sum(p*log(p)) else 0,original_length=w$original_length,padded_length=w$padded_length)
  for(j in seq_along(ed))vals[paste0("RE_D",j)]<-if(tot>0)ed[j]/tot else NA_real_
  vals
}

#' Haar-wavelet features for spectra
#' @export
aps_wave_spectrum <- function(x,levels=4L,pad=c("zero","reflect","error")) {
  S7::check_is_S7(x,AgriSpectrum,arg="x");pad<-match.arg(pad)
  ft<-t(vapply(seq_len(nrow(x@spectra)),function(i).aps_wave_feature_row(x@spectra[i,],levels,pad),numeric(5+2*min(levels,as.integer(log2(.aps_next_pow2(ncol(x@spectra))))))))
  ft<-as.data.frame(ft);out<-cbind(x@sample_data,ft)
  AgriWaveletFeatures(features=out,transform="haar_dwt",source_family="spectrum",settings=list(levels=levels,pad=pad),metadata=list(created_at=.aps_timestamp(),note="Energy is computed on the padded signal."))
}

.aps_ojip_df <- function(x) {
  if(S7::S7_inherits(x,AgriOJIP))return(x@data)
  if(is.data.frame(x))return(x)
  cli::cli_abort("{.arg x} must be AgriOJIP or data.frame.")
}

#' Haar-wavelet features for OJIP traces
#' @export
aps_wave_ojip <- function(x,signal="fluorescence",group="trace_id",time="time_s",levels=4L,pad=c("zero","reflect","error")) {
  d<-.aps_ojip_df(x);.aps_has_cols(d,c(signal,group,time));pad<-match.arg(pad);ids<-unique(d[[group]]);out<-list()
  for(i in seq_along(ids)){z<-d[d[[group]]==ids[i],,drop=FALSE];z<-z[order(z[[time]]),,drop=FALSE];r<-.aps_wave_feature_row(z[[signal]],levels,pad);out[[i]]<-cbind(data.frame(trace_id=ids[i],stringsAsFactors=FALSE),as.data.frame(as.list(r)))}
  AgriWaveletFeatures(features=do.call(rbind,out),transform="haar_dwt",source_family="OJIP",settings=list(levels=levels,pad=pad,signal=signal,time=time),metadata=list(created_at=.aps_timestamp()))
}

.aps_haar2_one <- function(M) {
  nr<-nrow(M);nc<-ncol(M);if(nr%%2||nc%%2)cli::cli_abort("2D Haar level requires even dimensions.")
  a<-(M[,seq(1,nc,2),drop=FALSE]+M[,seq(2,nc,2),drop=FALSE])/sqrt(2)
  d<-(M[,seq(1,nc,2),drop=FALSE]-M[,seq(2,nc,2),drop=FALSE])/sqrt(2)
  LL<-(a[seq(1,nr,2),,drop=FALSE]+a[seq(2,nr,2),,drop=FALSE])/sqrt(2)
  LH<-(a[seq(1,nr,2),,drop=FALSE]-a[seq(2,nr,2),,drop=FALSE])/sqrt(2)
  HL<-(d[seq(1,nr,2),,drop=FALSE]+d[seq(2,nr,2),,drop=FALSE])/sqrt(2)
  HH<-(d[seq(1,nr,2),,drop=FALSE]-d[seq(2,nr,2),,drop=FALSE])/sqrt(2)
  list(LL=LL,LH=LH,HL=HL,HH=HH)
}
.aps_pad_matrix_pow2 <- function(M) {
  nr<-.aps_next_pow2(nrow(M));nc<-.aps_next_pow2(ncol(M));out<-matrix(0,nr,nc);out[seq_len(nrow(M)),seq_len(ncol(M))]<-M;out
}

#' Haar-wavelet features for 2D images
#' @export
aps_wave_image <- function(x,levels=3L,mask=NULL) {
  if(S7::S7_inherits(x,AgriThermal)){M<-x@temperature;if(is.null(mask))mask<-x@mask}
  else if(S7::S7_inherits(x,AgriRGB)){a<-x@image;M<-(a[,,1]+a[,,2]+a[,,3])/3;if(is.null(mask))mask<-x@mask}
  else {if(is.data.frame(x))x<-as.matrix(x);if(!is.matrix(x))cli::cli_abort("Image must be matrix, AgriThermal or AgriRGB.");M<-x}
  storage.mode(M)<-"double";if(!is.null(mask)){if(is.data.frame(mask))mask<-as.matrix(mask);M[!mask]<-0}
  if(any(!is.finite(M)))cli::cli_abort("Image wavelet input must be finite after masking.")
  P<-.aps_pad_matrix_pow2(M);cur<-P;vals<-c();maxlev<-floor(log2(min(dim(P))));levels<-as.integer(levels)
  if(length(levels)!=1L||is.na(levels)||levels<1L)cli::cli_abort("{.arg levels} must be a positive integer.")
  if(levels>maxlev){cli::cli_warn("{.arg levels} exceeds the maximum {maxlev}; using {maxlev}.");levels<-maxlev}
  for(j in seq_len(levels)){w<-.aps_haar2_one(cur);vals[paste0("E_LH",j)]<-sum(w$LH^2);vals[paste0("E_HL",j)]<-sum(w$HL^2);vals[paste0("E_HH",j)]<-sum(w$HH^2);cur<-w$LL}
  vals["E_LL"]<-sum(cur^2);vals["E_total"]<-sum(vals[grep("^E_",names(vals))]);orig<-sum(M^2);vals["E_original"]<-orig
  AgriWaveletFeatures(features=as.data.frame(as.list(vals)),transform="haar_dwt",source_family="image2d",settings=list(levels=levels,padding="zero"),metadata=list(created_at=.aps_timestamp(),original_dim=dim(M),padded_dim=dim(P)))
}

#' Haar-wavelet features for generic longitudinal signals
#' @export
aps_wave_time <- function(data,value,time,group=NULL,levels=4L,pad=c("zero","reflect","error")) {
  if(!is.data.frame(data))cli::cli_abort("{.arg data} must be data.frame.");.aps_has_cols(data,c(value,time,group));pad<-match.arg(pad)
  if(is.null(group)){sp<-list(all=seq_len(nrow(data)))}else sp<-split(seq_len(nrow(data)),interaction(data[group],drop=TRUE,lex.order=TRUE))
  out<-list();k<-0L
  for(nm in names(sp)){z<-data[sp[[nm]],,drop=FALSE];z<-z[order(z[[time]]),,drop=FALSE];r<-.aps_wave_feature_row(z[[value]],levels,pad);k<-k+1L;out[[k]]<-cbind(data.frame(group=nm,stringsAsFactors=FALSE),as.data.frame(as.list(r)))}
  AgriWaveletFeatures(features=do.call(rbind,out),transform="haar_dwt",source_family="time",settings=list(levels=levels,pad=pad,value=value,time=time,group=group),metadata=list(created_at=.aps_timestamp()))
}

#' Extract wavelet feature table
#' @export
aps_wave_features <- function(x) {S7::check_is_S7(x,AgriWaveletFeatures,arg="x");x@features}

#' Compare wavelet feature centroids across groups
#' @export
aps_wave_compare <- function(x,group,reference=NULL) {
  S7::check_is_S7(x,AgriWaveletFeatures,arg="x");d<-x@features;.aps_has_cols(d,group);num<-names(d)[vapply(d,is.numeric,logical(1))];num<-setdiff(num,c("original_length","padded_length"));lev<-unique(d[[group]])
  sm<-do.call(rbind,lapply(lev,function(g){z<-d[d[[group]]==g,,drop=FALSE];data.frame(group=g,feature=num,mean=vapply(z[num],mean,numeric(1),na.rm=TRUE),stringsAsFactors=FALSE)}));rownames(sm)<-NULL
  if(!is.null(reference)){
    if(!reference%in%lev)cli::cli_abort("Reference group {.val {reference}} is not present.")
    ref<-sm[sm$group==reference,c("feature","mean")];names(ref)[2]<-"reference_mean";sm<-merge(sm,ref,by="feature",all.x=TRUE);sm$difference<-sm$mean-sm$reference_mean}
  sm
}

#' Optional differential Haar DWT check with waveslim
#' @export
aps_compare_waveslim <- function(signal,levels=3L,tolerance=1e-8) {
  if(!requireNamespace("waveslim",quietly=TRUE))cli::cli_abort("Optional package {.pkg waveslim} is required.")
  x<-as.numeric(signal);n2<-.aps_next_pow2(length(x));x<-.aps_pad_signal(x,n2,"zero");lev<-min(as.integer(levels),as.integer(log2(n2)))
  ours<-.aps_haar_dwt(x,lev,"error");theirs<-waveslim::dwt(x,wf="haar",n.levels=lev,boundary="periodic")
  # Compare energies because coefficient sign/order conventions can differ.
  eo<-vapply(ours$details,function(z)sum(z^2),numeric(1));et<-vapply(seq_len(lev),function(j)sum(theirs[[paste0("d",j)]]^2),numeric(1))
  dif<-max(abs(eo-et));data.frame(max_abs_energy_difference=dif,tolerance=tolerance,passed=dif<=tolerance,backend_version=as.character(utils::packageVersion("waveslim")))
}

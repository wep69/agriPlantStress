# RGB plant phenotyping --------------------------------------------------

# Extract one colour channel as an nrow x ncol matrix.
# Plain `a[, , k]` drops dimensions on degenerate images (for example 1x1),
# which would silently turn index maps and masks into scalars.
.aps_rgb_channel <- function(a,k) {
  z<-a[,,k,drop=FALSE]
  dim(z)<-dim(a)[1:2]
  z
}

.aps_rgb_array <- function(x) {
  if (S7::S7_inherits(x,AgriRGB)) return(x@image)
  if (is.array(x) && length(dim(x))==3L && dim(x)[3]>=3L) {
    storage.mode(x)<-"double";return(x)
  }
  cli::cli_abort("{.arg x} must be an AgriRGB or numeric RGB array.")
}

#' Read an RGB image
#'
#' @param path PNG file.
#' @param instrument Optional RGB camera.
#' @param protocol Optional acquisition protocol.
#' @return An `AgriRGB`.
#' @export
aps_read_rgb <- function(path,instrument=NULL,protocol=NULL) {
  if(!file.exists(path))cli::cli_abort("File does not exist: {.file {path}}.")
  ext<-tolower(tools::file_ext(path))
  if(ext!="png")cli::cli_abort("Version 0.5.0 reads PNG through optional package {.pkg png}.")
  if(!requireNamespace("png",quietly=TRUE))cli::cli_abort("Optional package {.pkg png} is required.")
  a<-png::readPNG(path)
  if(length(dim(a))==2L)a<-array(rep(a,3L),dim=c(dim(a),3L))
  if(dim(a)[3]>3L)a<-a[,,1:3,drop=FALSE]
  if(is.null(instrument))
    instrument<-aps_instrument("rgb_camera",manufacturer="generic",model="sRGB camera",profile="generic_rgb")
  AgriRGB(
    image=a,mask=NULL,instrument=instrument,protocol=protocol,color_space="sRGB",
    provenance=.aps_provenance(source="rgb_png",
      details=list(path=normalizePath(path,winslash="/",mustWork=TRUE),md5=.aps_file_md5(path))),
    metadata=list(created_at=.aps_timestamp(),range=c(0,1))
  )
}

#' Construct an RGB object from an array
#'
#' @param image Numeric RGB array.
#' @param mask Optional logical mask.
#' @param instrument Optional RGB camera.
#' @param protocol Optional protocol.
#' @param provenance Optional provenance.
#' @return An `AgriRGB`.
#' @export
aps_rgb <- function(image,mask=NULL,instrument=NULL,protocol=NULL,provenance=NULL) {
  a<-.aps_rgb_array(image)
  if(max(a,na.rm=TRUE)>1) a<-a/255
  if(any(a<0|a>1,na.rm=TRUE))cli::cli_warn("RGB values outside [0,1] were retained.")
  if(!is.null(mask)){
    if(is.data.frame(mask))mask<-as.matrix(mask)
    storage.mode(mask)<-"logical"
    if(!identical(dim(mask),dim(a)[1:2]))cli::cli_abort("Mask dimensions do not match RGB image.")
  }
  if(is.null(provenance))provenance<-.aps_provenance(source="rgb_array")
  AgriRGB(image=a,mask=mask,instrument=instrument,protocol=protocol,color_space="sRGB",
          provenance=.aps_list(provenance,"provenance"),
          metadata=list(created_at=.aps_timestamp(),range=c(0,1)))
}

#' RGB vegetation and color indices
#'
#' @param x AgriRGB or RGB array.
#' @param indices One or more of ExG, ExR, GLI, VARI, NGRDI, RminusG.
#' @return Named list of index matrices.
#' @export
aps_rgb_indices <- function(x,indices=c("ExG","ExR","GLI","VARI","NGRDI")) {
  a<-.aps_rgb_array(x)
  if(max(a,na.rm=TRUE)>1)a<-a/255
  R<-.aps_rgb_channel(a,1);G<-.aps_rgb_channel(a,2);B<-.aps_rgb_channel(a,3)
  idx<-list(
    ExG=2*G-R-B,
    ExR=1.4*R-G,
    GLI=(2*G-R-B)/(2*G+R+B),
    VARI=(G-R)/(G+R-B),
    NGRDI=(G-R)/(G+R),
    RminusG=R-G
  )
  idx<-idx[intersect(indices,names(idx))]
  lapply(idx,function(z){z[!is.finite(z)]<-NA_real_;z})
}

#' Segment vegetation/leaf pixels from RGB
#'
#' @param x AgriRGB or RGB array.
#' @param method ExG or green dominance.
#' @param threshold Threshold.
#' @param min_intensity Minimum total RGB intensity.
#' @return Logical matrix.
#' @export
aps_rgb_segment <- function(x,method=c("ExG","green_dominance"),
                            threshold=0.05,min_intensity=0.08) {
  method<-match.arg(method)
  a<-.aps_rgb_array(x);if(max(a,na.rm=TRUE)>1)a<-a/255
  R<-.aps_rgb_channel(a,1);G<-.aps_rgb_channel(a,2);B<-.aps_rgb_channel(a,3)
  score<-if(method=="ExG")2*G-R-B else G-pmax(R,B)
  is.finite(score)&score>threshold&(R+G+B)>min_intensity
}

#' RGB phenotyping traits
#'
#' @param x AgriRGB or RGB array.
#' @param mask Optional leaf/plant mask.
#' @param symptom_rule Red/yellow symptom rule.
#' @return One-row data frame.
#' @export
aps_rgb_traits <- function(x,mask=NULL,
                           symptom_rule=c("red_yellow","none")) {
  symptom_rule<-match.arg(symptom_rule)
  a<-.aps_rgb_array(x);if(max(a,na.rm=TRUE)>1)a<-a/255
  if(is.null(mask)&&S7::S7_inherits(x,AgriRGB))mask<-x@mask
  if(is.null(mask))mask<-aps_rgb_segment(a)
  R<-.aps_rgb_channel(a,1);G<-.aps_rgb_channel(a,2);B<-.aps_rgb_channel(a,3)
  n<-sum(mask,na.rm=TRUE)
  if(n==0L)return(data.frame(n_pixels=0,green_fraction=NA,red_yellow_fraction=NA,
                              mean_R=NA,mean_G=NA,mean_B=NA))
  green<-(G>R)&(G>B)
  symptom<-if(symptom_rule=="red_yellow")mask & R>0.45 & G>0.20 & R>1.05*G & B<0.45 else matrix(FALSE,nrow(R),ncol(R))
  data.frame(
    n_pixels=n,
    green_fraction=sum(mask&green,na.rm=TRUE)/n,
    red_yellow_fraction=sum(symptom,na.rm=TRUE)/n,
    mean_R=mean(R[mask],na.rm=TRUE),mean_G=mean(G[mask],na.rm=TRUE),mean_B=mean(B[mask],na.rm=TRUE)
  )
}

#' Quality control for RGB images
#'
#' @param x AgriRGB.
#' @param saturation_cutoff Fraction of pixels near 0 or 1 that triggers a flag.
#' @param action Flag or error.
#' @return aps_qc.
#' @export
aps_rgb_qc <- function(x,saturation_cutoff=0.20,action=c("flag","error")) {
  S7::check_is_S7(x,AgriRGB,arg="x");action<-match.arg(action)
  a<-x@image
  n<-dim(a)[1]
  flags<-data.frame(row=seq_len(n))
  flags$nonfinite_row<-vapply(seq_len(n),function(i)any(!is.finite(a[i,,,drop=FALSE])),logical(1))
  flags$high_clipping_row<-vapply(seq_len(n),function(i){
    z<-a[i,,,drop=FALSE];mean(z<=.001|z>=.999,na.rm=TRUE)>saturation_cutoff
  },logical(1))
  if(!is.null(x@mask))flags$empty_mask_row<-rowSums(x@mask,na.rm=TRUE)==0
  rc<-setdiff(names(flags),"row");flags$any_flag<-apply(flags[rc],1L,any)
  sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
                 stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("RGB quality-control flags were detected.")
  .aps_new_qc(a,flags,sm,list(timestamp=.aps_timestamp(),profile="RGB"))
}

#' Pair an RGB scene with a thermal scene
#'
#' @param thermal AgriThermal.
#' @param rgb AgriRGB.
#' @param method Identity or documented manual transform.
#' @param transform Optional numeric 3x3 homogeneous transform metadata.
#' @param note Registration note.
#' @return An `AgriThermalRGB`.
#' @details Version 0.5.0 does not claim automatic feature-based registration.
#'   Identity registration requires equal raster dimensions. A manual transform
#'   is stored as metadata and should be applied/validated externally before
#'   pixelwise inference.
#' @export
aps_coregister <- function(thermal,rgb,method=c("identity","manual"),
                           transform=NULL,note=NULL) {
  method<-match.arg(method)
  S7::check_is_S7(thermal,AgriThermal,arg="thermal")
  S7::check_is_S7(rgb,AgriRGB,arg="rgb")
  if(method=="identity"&&!identical(dim(thermal@temperature),dim(rgb@image)[1:2]))
    cli::cli_abort("Identity registration requires matching thermal and RGB raster dimensions.")
  if(method=="manual"){
    if(is.null(transform))cli::cli_abort("{.arg transform} is required for manual registration.")
    transform<-as.matrix(transform)
    if(!identical(dim(transform),c(3L,3L)))cli::cli_abort("Manual transform must be a 3x3 matrix.")
  }
  AgriThermalRGB(
    thermal=thermal,rgb=rgb,
    registration=list(method=method,transform=transform,note=note,
      validated_pixelwise=isTRUE(method=="identity")),
    metadata=list(created_at=.aps_timestamp(),
      warning="Manual transforms are stored, not automatically validated or resampled in version 0.5.0.")
  )
}

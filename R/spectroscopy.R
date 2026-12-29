# Spectroscopy and hyperspectral imaging ---------------------------------

.aps_spectrum_matrix <- function(x) {
  if(S7::S7_inherits(x,AgriSpectrum))return(x@spectra)
  if(is.data.frame(x))x<-as.matrix(x)
  if(!is.matrix(x))cli::cli_abort("{.arg x} must be AgriSpectrum or numeric matrix.")
  storage.mode(x)<-"double";x
}

#' Construct spectral data
#' @export
aps_spectrum <- function(x,wavelengths=NULL,id=NULL,wavelength="wavelength_nm",
                         value="reflectance",sample_data=NULL,
                         value_type="reflectance",wavelength_unit="nm",
                         instrument=NULL,protocol=NULL,provenance=NULL) {
  if(is.data.frame(x) && is.null(wavelengths)) {
    .aps_has_cols(x,c(id,wavelength,value))
    if(is.null(id)||length(id)!=1L)cli::cli_abort("Long spectral input requires one {.arg id} column.")
    ids<-unique(x[[id]]);wl<-sort(unique(as.numeric(x[[wavelength]])))
    m<-matrix(NA_real_,length(ids),length(wl),dimnames=list(as.character(ids),as.character(wl)))
    for(i in seq_along(ids)) {
      z<-x[x[[id]]==ids[i],,drop=FALSE]
      if(anyDuplicated(z[[wavelength]]))cli::cli_abort("Duplicate wavelengths occur within spectrum {.val {ids[i]}}.")
      j<-match(as.numeric(z[[wavelength]]),wl);m[i,j]<-as.numeric(z[[value]])
    }
    if(anyNA(m))cli::cli_abort("Long spectral grid is incomplete; resample explicitly before construction.")
    if(is.null(sample_data)) {
      keep<-setdiff(names(x),c(wavelength,value))
      sample_data<-do.call(rbind,lapply(ids,function(z)x[match(z,x[[id]]),keep,drop=FALSE]))
      rownames(sample_data)<-NULL
    }
    wavelengths<-wl
  } else {
    m<-.aps_spectrum_matrix(x)
    if(is.null(wavelengths)||length(wavelengths)!=ncol(m))cli::cli_abort("Matrix spectral input requires one wavelength per column.")
    wavelengths<-as.numeric(wavelengths)
    if(is.null(sample_data))sample_data<-data.frame(sample_id=if(!is.null(rownames(m)))rownames(m)else seq_len(nrow(m)))
  }
  if(any(!is.finite(wavelengths))||any(diff(wavelengths)<=0))cli::cli_abort("Wavelengths must be finite and strictly increasing.")
  if(!is.data.frame(sample_data)||nrow(sample_data)!=nrow(m))cli::cli_abort("{.arg sample_data} must have one row per spectrum.")
  if(!is.null(instrument))S7::check_is_S7(instrument,AgriInstrument,arg="instrument")
  if(!is.null(protocol))S7::check_is_S7(protocol,AgriProtocol,arg="protocol")
  if(is.null(provenance))provenance<-.aps_provenance(source="spectrum")
  AgriSpectrum(spectra=m,wavelengths=as.double(wavelengths),sample_data=sample_data,
    value_type=as.character(value_type)[1],wavelength_unit=as.character(wavelength_unit)[1],
    instrument=instrument,protocol=protocol,preprocessing=list(),
    provenance=.aps_list(provenance,"provenance"),metadata=list(created_at=.aps_timestamp()))
}

#' Construct a hyperspectral cube
#' @export
aps_hsi <- function(cube,wavelengths,mask=NULL,instrument=NULL,protocol=NULL,
                    spatial=list(),provenance=NULL) {
  if(!is.array(cube)||length(dim(cube))!=3L)cli::cli_abort("{.arg cube} must be lines x samples x bands.")
  storage.mode(cube)<-"double";wavelengths<-as.numeric(wavelengths)
  if(dim(cube)[3]!=length(wavelengths))cli::cli_abort("Band count and wavelengths differ.")
  if(any(diff(wavelengths)<=0))cli::cli_abort("Wavelengths must be strictly increasing.")
  if(!is.null(mask)){if(is.data.frame(mask))mask<-as.matrix(mask);storage.mode(mask)<-"logical";if(!identical(dim(mask),dim(cube)[1:2]))cli::cli_abort("Mask dimensions do not match cube.")}
  if(!is.null(instrument)){S7::check_is_S7(instrument,AgriInstrument,arg="instrument");if(instrument@type!="hyperspectral")cli::cli_abort("Instrument must be hyperspectral.")}
  if(is.null(provenance))provenance<-.aps_provenance(source="hyperspectral_cube")
  AgriHSI(cube=cube,wavelengths=as.double(wavelengths),mask=mask,instrument=instrument,
    protocol=protocol,spatial=.aps_list(spatial,"spatial"),provenance=.aps_list(provenance,"provenance"),
    metadata=list(created_at=.aps_timestamp(),value_type="reflectance"))
}

.aps_envi_value <- function(txt,key) {
  pat<-paste0("(?i)(^|\\n)\\s*",key,"\\s*=\\s*([^\\n]+)")
  m<-regexec(pat,txt,perl=TRUE);r<-regmatches(txt,m)[[1]]
  if(!length(r))return(NULL);trimws(r[length(r)])
}
.aps_envi_list <- function(txt,key) {
  pat<-paste0("(?is)",key,"\\s*=\\s*\\{([^}]*)\\}")
  m<-regexec(pat,txt,perl=TRUE);r<-regmatches(txt,m)[[1]]
  if(length(r)<2L)return(NULL);trimws(strsplit(r[2],",",fixed=TRUE)[[1]])
}

#' Read a constrained ENVI Standard hyperspectral export
#' @export
aps_read_envi <- function(hdr,data_file=NULL,mask=NULL,instrument=NULL,protocol=NULL) {
  if(!file.exists(hdr))cli::cli_abort("Header does not exist: {.file {hdr}}.")
  txt<-paste(readLines(hdr,warn=FALSE),collapse="\n")
  num<-function(k)as.numeric(gsub("[^0-9.+-]","",.aps_envi_value(txt,k)))
  samples<-as.integer(num("samples"));lines<-as.integer(num("lines"));bands<-as.integer(num("bands"))
  offset<-as.integer(num("header offset"));dtype<-as.integer(num("data type"));bo<-as.integer(num("byte order"))
  interleave<-tolower(trimws(.aps_envi_value(txt,"interleave")))
  wl<-as.numeric(.aps_envi_list(txt,"wavelength"))
  if(any(!is.finite(c(samples,lines,bands)))||any(c(samples,lines,bands)<=0))cli::cli_abort("Invalid ENVI dimensions.")
  if(length(wl)!=bands)cli::cli_abort("ENVI wavelength list is absent or has the wrong length.")
  if(is.null(data_file)) {
    stem<-sub("\\.[Hh][Dd][Rr]$","",hdr);candidates<-c(stem,paste0(stem,".bil"),paste0(stem,".bip"),paste0(stem,".bsq"),paste0(stem,".dat"))
    hit<-candidates[file.exists(candidates)];if(!length(hit))cli::cli_abort("Could not locate ENVI binary data file.");data_file<-hit[1]
  }
  if(!file.exists(data_file))cli::cli_abort("ENVI data file does not exist.")
  spec<-switch(as.character(dtype),
    "1"=list(what="integer",size=1,signed=FALSE),
    "2"=list(what="integer",size=2,signed=TRUE),
    "3"=list(what="integer",size=4,signed=TRUE),
    "4"=list(what="numeric",size=4,signed=TRUE),
    "5"=list(what="numeric",size=8,signed=TRUE),
    "12"=list(what="integer",size=2,signed=FALSE),NULL)
  if(is.null(spec))cli::cli_abort("Unsupported ENVI data type {.val {dtype}} (supported: 1, 2, 3, 4, 5, 12).")
  con<-file(data_file,"rb");on.exit(close(con),add=TRUE);if(is.finite(offset)&&offset>0)seek(con,where=offset,origin="start")
  v<-readBin(con,what=spec$what,n=samples*lines*bands,size=spec$size,signed=spec$signed,endian=if(bo==1)"big" else "little")
  if(length(v)!=samples*lines*bands)cli::cli_abort("ENVI binary file ended before expected cube size.")
  cube<-switch(interleave,
    bil=aperm(array(v,dim=c(samples,bands,lines)),c(3,1,2)),
    bip=aperm(array(v,dim=c(bands,samples,lines)),c(3,2,1)),
    bsq=aperm(array(v,dim=c(samples,lines,bands)),c(2,1,3)),
    cli::cli_abort("Unsupported ENVI interleave {.val {interleave}}."))
  # Reflectance scale factor and wavelength units are part of the contract:
  # DN / scale factor, and micrometres converted to nm.
  scale_factor<-suppressWarnings(as.numeric(.aps_envi_value(txt,"reflectance scale factor")))
  if(length(scale_factor)==1L&&is.finite(scale_factor)&&scale_factor>0&&scale_factor!=1)
    cube<-cube/scale_factor
  wl_units<-tolower(trimws(.aps_envi_value(txt,"wavelength units") %||% ""))
  if(grepl("micro|um|\u00b5m",wl_units)) wl<-wl*1000
  bbl<-suppressWarnings(as.numeric(.aps_envi_list(txt,"bbl")))
  if(length(bbl)==bands&&any(bbl==0)) cube[,,bbl==0]<-NA_real_
  if(is.null(instrument))instrument<-aps_instrument("hyperspectral",manufacturer="generic",model="ENVI export",profile="envi_hsi")
  aps_hsi(cube,wl,mask=mask,instrument=instrument,protocol=protocol,
    spatial=list(lines=lines,samples=samples,interleave=interleave),
    provenance=.aps_provenance(source="ENVI",details=list(hdr=normalizePath(hdr,winslash="/",mustWork=TRUE),data_file=normalizePath(data_file,winslash="/",mustWork=TRUE),data_type=dtype,byte_order=bo,header_offset=offset)))
}

#' Spectral preprocessing
#' @export
aps_spectral_preprocess <- function(x,method=c("snv","msc","center","scale","sgolay"),
                                    reference=NULL,deriv=0L,poly_order=2L,window=11L) {
  S7::check_is_S7(x,AgriSpectrum,arg="x");method<-match.arg(method);m<-x@spectra;wl<-x@wavelengths
  if(method=="snv") {
    mu<-rowMeans(m);ss<-apply(m,1L,stats::sd);ss[!is.finite(ss)|ss==0]<-NA_real_;m<-sweep(sweep(m,1L,mu,"-"),1L,ss,"/")
  } else if(method=="msc") {
    ref<-if(is.null(reference))colMeans(m) else as.numeric(reference)
    if(length(ref)!=ncol(m))cli::cli_abort("MSC reference must have one value per wavelength.")
    out<-m
    for(i in seq_len(nrow(m))){fit<-stats::lm(m[i,]~ref);cf<-stats::coef(fit);if(!is.finite(cf[2])||cf[2]==0)out[i,]<-NA_real_ else out[i,]<-(m[i,]-cf[1])/cf[2]}
    m<-out
  } else if(method=="center") m<-sweep(m,2L,colMeans(m),"-")
  else if(method=="scale") {s<-apply(m,2L,stats::sd);s[!is.finite(s)|s==0]<-1;m<-sweep(m,2L,s,"/")}
  else {
    if(!requireNamespace("prospectr",quietly=TRUE))cli::cli_abort("Optional package {.pkg prospectr} is required for Savitzky-Golay preprocessing.")
    window<-as.integer(window);deriv<-as.integer(deriv);poly_order<-as.integer(poly_order)
    if(window%%2L!=1L||window<3L)cli::cli_abort("Savitzky-Golay window must be odd and >=3.")
    m<-prospectr::savitzkyGolay(m,m=deriv,p=poly_order,w=window)
    trim<-(length(wl)-ncol(m))/2;if(trim>0)wl<-wl[(1+trim):(length(wl)-trim)]
  }
  AgriSpectrum(spectra=m,wavelengths=as.double(wl),sample_data=x@sample_data,
    value_type=paste0(method,"_",x@value_type),wavelength_unit=x@wavelength_unit,instrument=x@instrument,protocol=x@protocol,
    preprocessing=c(x@preprocessing,list(list(method=method,deriv=deriv,poly_order=poly_order,window=window))),
    provenance=x@provenance,metadata=c(x@metadata,list(last_preprocess=.aps_timestamp())))
}

#' Resample spectra by linear interpolation
#' @export
aps_spectral_resample <- function(x,wavelengths) {
  S7::check_is_S7(x,AgriSpectrum,arg="x");nw<-as.numeric(wavelengths)
  if(any(diff(nw)<=0))cli::cli_abort("Target wavelengths must be increasing.")
  out<-t(vapply(seq_len(nrow(x@spectra)),function(i)stats::approx(x@wavelengths,x@spectra[i,],xout=nw,rule=1)$y,numeric(length(nw))))
  AgriSpectrum(spectra=out,wavelengths=as.double(nw),sample_data=x@sample_data,value_type=x@value_type,
    wavelength_unit=x@wavelength_unit,instrument=x@instrument,protocol=x@protocol,
    preprocessing=c(x@preprocessing,list(list(method="linear_resample"))),provenance=x@provenance,metadata=x@metadata)
}

.aps_band_values <- function(getplane,wl,target,tolerance_nm) {
  if(target<min(wl)||target>max(wl))
    cli::cli_abort("Target wavelength {target} nm is outside the spectral range [{min(wl)}, {max(wl)}] nm.")
  nearest<-min(abs(wl-target))
  if(nearest>tolerance_nm)
    cli::cli_abort("No wavelength within {tolerance_nm} nm of {target} nm (nearest is {round(nearest,2)} nm away).")
  hit<-match(target,wl)
  if(!is.na(hit))return(getplane(hit))
  hi<-which(wl>target)[1]; lo<-hi-1L
  w<-(target-wl[lo])/(wl[hi]-wl[lo])
  getplane(lo)*(1-w)+getplane(hi)*w
}
.aps_index_formula <- function(getplane,name,wl,tol) {
  b<-function(z).aps_band_values(getplane,wl,z,tol)
  z<-switch(name,
    NDVI={n<-b(800);r<-b(670);(n-r)/(n+r)},
    NDRE={n<-b(750);re<-b(705);(n-re)/(n+re)},
    PRI={a<-b(531);c<-b(570);(a-c)/(a+c)},
    WBI={a<-b(900);c<-b(970);a/c},
    PSRI={a<-b(680);c<-b(500);n<-b(750);(a-c)/n},
    CRI1={a<-b(510);c<-b(550);1/a-1/c},
    cli::cli_abort("Unknown spectral index {.val {name}}."))
  z[!is.finite(z)]<-NA_real_;z
}
.aps_index_targets <- list(NDVI=c(800,670),NDRE=c(750,705),PRI=c(531,570),
                           WBI=c(900,970),PSRI=c(680,500,750),CRI1=c(510,550))

#' Calculate transparent spectral indices
#' @export
aps_indices <- function(x,indices=c("NDVI","NDRE","PRI","WBI","PSRI","CRI1"),
                        tolerance_nm=12,allow_transformed=FALSE) {
  indices<-unique(as.character(indices))
  unknown<-setdiff(indices,names(.aps_index_targets))
  if(length(unknown))cli::cli_abort("Unknown spectral index: {paste(unknown,collapse=', ')}.")
  if(S7::S7_inherits(x,AgriSpectrum)) {
    if(!identical(x@value_type,"reflectance")&&!isTRUE(allow_transformed))
      cli::cli_abort(c("Spectral indices require reflectance, but value_type is {.val {x@value_type}}.",
                       "i"="Indices on SNV/MSC/derivative spectra are not comparable; set allow_transformed=TRUE only for a declared sensitivity check."))
    out<-x@sample_data
    for(nm in indices)out[[nm]]<-.aps_index_formula(function(i)x@spectra[,i],nm,x@wavelengths,tolerance_nm)
    attr(out,"wavelengths_target_nm")<-.aps_index_targets[indices]
    attr(out,"band_method")<-"linear interpolation to target wavelength"
    return(out)
  }
  if(S7::S7_inherits(x,AgriHSI)) {
    out<-list()
    for(nm in indices)out[[nm]]<-.aps_index_formula(function(i)x@cube[,,i],nm,x@wavelengths,tolerance_nm)
    attr(out,"wavelengths_target_nm")<-.aps_index_targets[indices]
    attr(out,"band_method")<-"linear interpolation to target wavelength"
    return(out)
  }
  cli::cli_abort("{.arg x} must be AgriSpectrum or AgriHSI.")
}

#' Extract a mean/median spectrum from an HSI mask
#' @export
aps_hsi_spectrum <- function(x,mask=NULL,statistic=c("mean","median")) {
  S7::check_is_S7(x,AgriHSI,arg="x");statistic<-match.arg(statistic)
  if(is.null(mask))mask<-x@mask
  if(is.null(mask))mask<-matrix(TRUE,dim(x@cube)[1],dim(x@cube)[2])
  if(is.data.frame(mask))mask<-as.matrix(mask);storage.mode(mask)<-"logical"
  if(!identical(dim(mask),dim(x@cube)[1:2]))cli::cli_abort("Mask dimensions do not match HSI cube.")
  vals<-vapply(seq_along(x@wavelengths),function(k){z<-x@cube[,,k][mask];if(statistic=="mean")mean(z,na.rm=TRUE)else stats::median(z,na.rm=TRUE)},numeric(1))
  aps_spectrum(matrix(vals,nrow=1),x@wavelengths,sample_data=data.frame(sample_id="HSI_ROI"),value_type="reflectance",instrument=x@instrument,protocol=x@protocol,provenance=x@provenance)
}

#' Spectral and HSI quality control
#' @export
aps_spectral_qc <- function(x,reflectance_range=c(0,1.5),spacing_cv_max=.05,action=c("flag","error")) {
  action<-match.arg(action)
  if(S7::S7_inherits(x,AgriSpectrum)){m<-x@spectra;wl<-x@wavelengths;flags<-data.frame(row=seq_len(nrow(m)));flags$nonfinite<-apply(m,1L,function(z)any(!is.finite(z)));flags$outside_reflectance<-apply(m,1L,function(z)any(is.finite(z)&(z<reflectance_range[1]|z>reflectance_range[2])))}
  else if(S7::S7_inherits(x,AgriHSI)){m<-x@cube;wl<-x@wavelengths;flags<-data.frame(row=seq_len(dim(m)[1]));flags$nonfinite<-vapply(seq_len(dim(m)[1]),function(i)any(!is.finite(m[i,,,drop=FALSE])),logical(1));flags$outside_reflectance<-vapply(seq_len(dim(m)[1]),function(i)any(is.finite(m[i,,,drop=FALSE])&(m[i,,,drop=FALSE]<reflectance_range[1]|m[i,,,drop=FALSE]>reflectance_range[2])),logical(1))}
  else cli::cli_abort("Unsupported spectral object.")
  dw<-diff(wl);irr<-if(length(dw)>1)stats::sd(dw)/mean(dw) else 0;flags$irregular_wavelength_spacing<-rep(is.finite(irr)&&irr>spacing_cv_max,nrow(flags));flags$any_flag<-apply(flags[setdiff(names(flags),"row")],1L,any)
  rc<-setdiff(names(flags),c("row","any_flag"));sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("Spectral quality-control flags were detected.")
  .aps_new_qc(if(S7::S7_inherits(x,AgriSpectrum))x@spectra else x@cube,flags,sm,list(timestamp=.aps_timestamp(),profile="spectroscopy/HSI",spacing_cv=irr))
}

#' Optional conversion to hyperSpec
#' @export
aps_as_hyperSpec <- function(x) {
  S7::check_is_S7(x,AgriSpectrum,arg="x")
  if(!requireNamespace("hyperSpec",quietly=TRUE))cli::cli_abort("Optional package {.pkg hyperSpec} is required.")
  methods::new("hyperSpec",wavelength=x@wavelengths,spc=x@spectra,data=x@sample_data)
}

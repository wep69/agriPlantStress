# Compositional Nutrient Diagnosis and CoDA ------------------------------

.aps_cnd_df <- function(x) {
  if (S7::S7_inherits(x,AgriComposition)) return(x@source_data)
  if (S7::S7_inherits(x,AgriNutrition)) return(x@data)
  if (is.data.frame(x)) return(x)
  cli::cli_abort("{.arg x} must be AgriComposition, AgriNutrition, or data.frame.")
}

.aps_unit_to_percent_factor <- function(unit) {
  if (is.null(unit) || length(unit)==0L || is.na(unit)) return(NA_real_)
  u <- tolower(gsub("\\s+","",as.character(unit)[1]))
  if (u %in% c("%","percent","pct")) return(1)
  if (u %in% c("g/kg","gkg-1","gkg^-1")) return(.1)
  if (u %in% c("mg/kg","mgkg-1","mgkg^-1","ppm")) return(.0001)
  if (u %in% c("fraction","proportion","1")) return(100)
  NA_real_
}

.aps_cnd_unit_map <- function(x,nutrients,units=NULL) {
  if (S7::S7_inherits(x,AgriNutrition)) {
    u <- x@units[nutrients]
    if (!is.null(units)) cli::cli_warn("{.arg units} ignored because AgriNutrition already stores units.")
    return(u)
  }
  if (is.null(units))
    cli::cli_abort("{.arg units} is required for data-frame input.")
  if (is.character(units) && length(units)==1L)
    units <- stats::setNames(rep(units,length(nutrients)),nutrients)
  if (is.character(units) && is.null(names(units)) && length(units)==length(nutrients))
    names(units)<-nutrients
  if (is.character(units)) units<-as.list(units)
  if (!is.list(units) || is.null(names(units)))
    cli::cli_abort("{.arg units} must be named.")
  miss<-setdiff(nutrients,names(units))
  if(length(miss))cli::cli_abort("Missing CND units for: {paste(miss,collapse=', ')}.")
  units[nutrients]
}

.aps_close_matrix <- function(m,total=100) {
  rs<-rowSums(m)
  if(any(!is.finite(rs)|rs<=0))
    cli::cli_abort("Cannot close rows with non-positive or non-finite totals.")
  sweep(m,1L,rs,"/")*total
}

.aps_zero_replace_matrix <- function(m,total,method,delta=NULL,pseudocount=NULL) {
  if (!any(m<=0,na.rm=TRUE)) return(m)
  if (any(m<0,na.rm=TRUE))
    cli::cli_abort("Negative compositional parts cannot be log-ratio transformed.")
  if (method=="error")
    cli::cli_abort("Zero compositional parts detected. Choose an explicit zero-replacement method.")
  if (method=="pseudocount") {
    if(is.null(pseudocount)||length(pseudocount)!=1L||!is.finite(pseudocount)||pseudocount<=0)
      cli::cli_abort("{.arg pseudocount} must be an explicit positive scalar.")
    z<-m
    z[z==0]<-pseudocount
    return(.aps_close_matrix(z,total))
  }
  if (method=="multiplicative") {
    if(is.null(delta)||length(delta)!=1L||!is.finite(delta)||delta<=0)
      cli::cli_abort("{.arg delta} must be an explicit positive replacement amount.")
    z<-m
    for(i in seq_len(nrow(z))) {
      zero<-z[i,]==0
      if(!any(zero))next
      k<-sum(zero)
      remain<-total-k*delta
      if(remain<=0)cli::cli_abort("Multiplicative replacement delta is too large.")
      pos<-!zero
      s<-sum(z[i,pos])
      if(!is.finite(s)||s<=0)cli::cli_abort("A row contains no positive compositional parts.")
      z[i,zero]<-delta
      z[i,pos]<-z[i,pos]*(remain/s)
    }
    return(z)
  }
  if (method=="zCompositions") {
    if(!requireNamespace("zCompositions",quietly=TRUE))
      cli::cli_abort("Optional package {.pkg zCompositions} is required.")
    z<-zCompositions::cmultRepl(m,label=0,method="CZM",output="prop")
    return(as.matrix(z)*total)
  }
  cli::cli_abort("Unsupported zero-replacement method.")
}

#' Construct a closed nutrient composition for CND
#'
#' @param x AgriNutrition or data frame.
#' @param nutrients Nutrient columns.
#' @param units Named source units for data-frame input.
#' @param total Closure total, conventionally 100 percent dry matter.
#' @param residual_name Name of the unmeasured residual component.
#' @param zero_method error, multiplicative, pseudocount, or zCompositions.
#' @param delta Explicit zero replacement amount for multiplicative replacement.
#' @param pseudocount Explicit pseudocount.
#' @return AgriComposition.
#' @export
aps_cnd_composition <- function(x,nutrients=NULL,units=NULL,total=100,
                                residual_name="R",
                                zero_method=c("error","multiplicative",
                                              "pseudocount","zCompositions"),
                                delta=NULL,pseudocount=NULL) {
  zero_method<-match.arg(zero_method)
  d<-.aps_cnd_df(x)
  if(is.null(nutrients)) {
    if(S7::S7_inherits(x,AgriNutrition))nutrients<-x@nutrients
    else cli::cli_abort("{.arg nutrients} is required for data-frame input.")
  }
  nutrients<-unique(as.character(nutrients));.aps_has_cols(d,nutrients)
  if(residual_name%in%nutrients)
    cli::cli_abort("{.arg residual_name} must differ from nutrient names.")
  um<-.aps_cnd_unit_map(x,nutrients,units)
  m<-matrix(NA_real_,nrow=nrow(d),ncol=length(nutrients),
            dimnames=list(NULL,nutrients))
  for(j in seq_along(nutrients)) {
    nm<-nutrients[j]
    f<-.aps_unit_to_percent_factor(um[[nm]])
    if(!is.finite(f))
      cli::cli_abort("Unsupported CND concentration unit for {.val {nm}}: {.val {um[[nm]]}}.")
    m[,j]<-as.numeric(d[[nm]])*f
  }
  if(any(!is.finite(m)))
    cli::cli_abort("CND nutrient matrix contains non-finite values.")
  if(any(m<0))
    cli::cli_abort("CND nutrient concentrations cannot be negative.")
  residual<-total-rowSums(m)
  if(any(!is.finite(residual)|residual<=0))
    cli::cli_abort(c(
      "Residual component is non-positive for at least one row.",
      "i"="Check units, nutrients, and closure total."
    ))
  comp<-cbind(m,stats::setNames(data.frame(residual),residual_name))
  comp<-as.matrix(comp)
  comp<-.aps_zero_replace_matrix(comp,total,zero_method,delta,pseudocount)
  comp<-.aps_close_matrix(comp,total)
  parts<-colnames(comp)
  AgriComposition(
    composition=comp,source_data=as.data.frame(d,stringsAsFactors=FALSE),
    nutrients=nutrients,parts=parts,residual_name=residual_name,
    total=as.double(total),zero_method=zero_method,units_original=um,
    metadata=list(
      created_at=.aps_timestamp(),common_basis="mass percent dry matter",
      closure_formula=paste0(residual_name," = ",total," - sum(measured nutrient percent)"),
      warning=paste(
        "CND residual is a closure component, not a chemically measured nutrient.",
        "Zero replacement changes log-ratios and must be reported."
      )
    )
  )
}

#' Replace zeros in an existing composition
#'
#' @param x AgriComposition.
#' @param method multiplicative, pseudocount, or zCompositions.
#' @param delta Explicit multiplicative replacement amount.
#' @param pseudocount Explicit pseudocount.
#' @return AgriComposition.
#' @export
aps_coda_zero_replace <- function(x,
                                  method=c("multiplicative","pseudocount","zCompositions"),
                                  delta=NULL,pseudocount=NULL) {
  S7::check_is_S7(x,AgriComposition,arg="x");method<-match.arg(method)
  z<-.aps_zero_replace_matrix(x@composition,x@total,method,delta,pseudocount)
  AgriComposition(
    composition=z,source_data=x@source_data,nutrients=x@nutrients,
    parts=x@parts,residual_name=x@residual_name,total=x@total,
    zero_method=method,units_original=x@units_original,
    metadata=c(x@metadata,list(zero_replaced_at=.aps_timestamp(),
                               zero_replacement_method=method,
                               delta=delta,pseudocount=pseudocount))
  )
}

.aps_comp_matrix <- function(x) {
  if(S7::S7_inherits(x,AgriComposition))return(x@composition)
  if(is.data.frame(x))x<-as.matrix(x)
  if(!is.matrix(x))cli::cli_abort("{.arg x} must be AgriComposition or positive numeric matrix.")
  storage.mode(x)<-"double";x
}

.aps_assert_positive_comp <- function(m) {
  if(any(!is.finite(m)|m<=0))
    cli::cli_abort("Log-ratio transformations require strictly positive finite parts.")
  invisible(TRUE)
}

#' Centered log-ratio transform
#'
#' @param x AgriComposition or positive matrix.
#' @return Numeric clr matrix whose rows sum to zero.
#' @export
aps_cnd_clr <- function(x) {
  m<-.aps_comp_matrix(x);.aps_assert_positive_comp(m)
  lm<-log(m);out<-lm-rowMeans(lm)
  colnames(out)<-colnames(m);out
}

#' Additive log-ratio transform
#'
#' @param x AgriComposition or positive matrix.
#' @param denominator Part used as denominator.
#' @return Numeric alr matrix.
#' @export
aps_cnd_alr <- function(x,denominator=NULL) {
  m<-.aps_comp_matrix(x);.aps_assert_positive_comp(m)
  if(is.null(denominator))denominator<-colnames(m)[ncol(m)]
  if(!denominator%in%colnames(m))
    cli::cli_abort("{.arg denominator} is not a compositional part.")
  num<-setdiff(colnames(m),denominator)
  out<-log(m[,num,drop=FALSE]/m[,denominator])
  colnames(out)<-paste0("alr_",num,"_",denominator);out
}

#' Build an orthonormal ilr basis
#'
#' @param parts Part names or positive composition/matrix.
#' @param method helmert, pivot, or custom.
#' @param custom Custom D x (D-1) orthonormal contrast basis.
#' @return Basis matrix with parts as rows.
#' @export
aps_cnd_basis <- function(parts,method=c("helmert","pivot","custom"),custom=NULL) {
  method<-match.arg(method)
  if(S7::S7_inherits(parts,AgriComposition))parts<-parts@parts
  else if(is.matrix(parts)||is.data.frame(parts))parts<-colnames(parts)
  parts<-as.character(parts);D<-length(parts)
  if(D<2L)cli::cli_abort("At least two compositional parts are required.")
  if(method=="custom") {
    B<-as.matrix(custom)
    if(!identical(dim(B),c(D,D-1L)))
      cli::cli_abort("Custom ilr basis must have D rows and D-1 columns.")
  } else if(method=="helmert") {
    B<-stats::contr.helmert(D)
    B<-sweep(B,2L,sqrt(colSums(B^2)),"/")
  } else {
    B<-matrix(0,D,D-1L)
    for(j in seq_len(D-1L)) {
      r<-D-j
      B[j,j]<-sqrt(r/(r+1))
      B[(j+1):D,j]<--1/sqrt(r*(r+1))
    }
  }
  rownames(B)<-parts
  colnames(B)<-paste0("ilr",seq_len(ncol(B)))
  ortho<-crossprod(B)
  if(max(abs(ortho-diag(ncol(B))))>1e-8 ||
     max(abs(colSums(B)))>1e-8)
    cli::cli_abort("The supplied ilr basis is not orthonormal in the simplex.")
  B
}

#' Isometric log-ratio transform
#'
#' @param x AgriComposition or positive matrix.
#' @param basis Optional D x (D-1) orthonormal basis.
#' @param method Basis method when basis is omitted.
#' @return Numeric ilr coordinate matrix.
#' @export
aps_cnd_ilr <- function(x,basis=NULL,method=c("helmert","pivot")) {
  method<-match.arg(method);m<-.aps_comp_matrix(x);.aps_assert_positive_comp(m)
  if(is.null(basis))basis<-aps_cnd_basis(colnames(m),method=method)
  basis<-as.matrix(basis)
  if(!identical(rownames(basis),colnames(m))) {
    if(setequal(rownames(basis),colnames(m)))basis<-basis[colnames(m),,drop=FALSE]
    else cli::cli_abort("Basis rows must match composition columns.")
  }
  out<-log(m)%*%basis
  colnames(out)<-colnames(basis);out
}

#' Inverse ilr transform
#'
#' @param z ilr coordinates.
#' @param basis Basis used for ilr coordinates.
#' @param total Closure total.
#' @return Closed positive composition matrix.
#' @export
aps_cnd_inverse_ilr <- function(z,basis,total=100) {
  z<-as.matrix(z);basis<-as.matrix(basis)
  if(ncol(z)!=ncol(basis))
    cli::cli_abort("Coordinate and basis dimensions are incompatible.")
  logc<-z%*%t(basis);m<-exp(logc);m<-.aps_close_matrix(m,total)
  colnames(m)<-rownames(basis);m
}

.aps_cnd_reference <- function(comp,yield=NULL,reference=NULL,reference_quantile=.75) {
  n<-nrow(comp@composition)
  if(!is.null(reference)) {
    if(length(reference)!=n)cli::cli_abort("{.arg reference} must have one value per row.")
    ref<-as.logical(reference);ref[is.na(ref)]<-FALSE
    return(list(mask=ref,definition=list(type="explicit",n_reference=sum(ref))))
  }
  if(is.null(yield))cli::cli_abort("Provide {.arg reference} or {.arg yield}.")
  d<-comp@source_data
  if(is.character(yield)&&length(yield)==1L&&yield%in%names(d))y<-as.numeric(d[[yield]])else y<-as.numeric(yield)
  if(length(y)!=n)cli::cli_abort("{.arg yield} must be a source-data column or one value per row.")
  cutoff<-stats::quantile(y,reference_quantile,na.rm=TRUE,names=FALSE,type=7)
  ref<-is.finite(y)&y>=cutoff
  list(mask=ref,definition=list(type="yield_quantile",quantile=reference_quantile,
                                cutoff=cutoff,n_reference=sum(ref),
                                yield_name=if(is.character(yield))yield else NULL))
}

#' Construct CND reference norms
#'
#' @param x AgriComposition.
#' @param yield Yield/productivity defining the high-performance reference.
#' @param reference Explicit reference mask.
#' @param reference_quantile Upper yield quantile if reference is omitted.
#' @param basis_method helmert or pivot.
#' @param min_reference Minimum reference rows.
#' @return AgriCNDNorms.
#' @export
aps_cnd_norms <- function(x,yield=NULL,reference=NULL,reference_quantile=.75,
                          basis_method=c("helmert","pivot"),
                          min_reference=10L) {
  S7::check_is_S7(x,AgriComposition,arg="x")
  basis_method<-match.arg(basis_method)
  rr<-.aps_cnd_reference(x,yield,reference,reference_quantile)
  ref<-rr$mask
  if(sum(ref)<min_reference)
    cli::cli_abort("CND reference population is smaller than {.arg min_reference}.")
  clr<-aps_cnd_clr(x);B<-aps_cnd_basis(x@parts,basis_method)
  ilr<-aps_cnd_ilr(x,B)
  nr<-lapply(seq_along(x@parts),function(j){
    z<-clr[ref,j]
    data.frame(part=x@parts[j],clr_mean=mean(z),clr_sd=stats::sd(z),
               n=sum(is.finite(z)),stringsAsFactors=FALSE)
  })
  nr<-do.call(rbind,nr);rownames(nr)<-NULL
  if(any(!is.finite(nr$clr_sd)|nr$clr_sd<=0))
    cli::cli_abort("At least one CND clr reference standard deviation is non-positive.")
  center<-colMeans(ilr[ref,,drop=FALSE])
  cv<-stats::cov(ilr[ref,,drop=FALSE])
  kappa_cv<-tryCatch(kappa(cv),error=function(e)Inf)
  if(is.finite(kappa_cv)&&kappa_cv>1e6)
    cli::cli_warn("Reference ilr covariance is ill-conditioned (kappa={signif(kappa_cv,3)}); Mahalanobis distances may be unstable. Enlarge the reference population or reduce parts.")
  inv<-tryCatch(solve(cv),error=function(e)NULL)
  if(is.null(inv))
    cli::cli_abort("Reference ilr covariance matrix is singular; revise reference population/parts.")
  AgriCNDNorms(
    norms=nr,nutrients=x@nutrients,parts=x@parts,residual_name=x@residual_name,
    basis=B,ilr_center=as.double(center),ilr_cov=cv,ilr_cov_inv=inv,
    reference_mask=ref,reference_definition=rr$definition,
    reference_composition=x,
    metadata=list(
      created_at=.aps_timestamp(),basis_method=basis_method,
      formula="I_part = (clr_part - reference clr mean) / reference clr SD",
      warning=paste(
        "CND norms are specific to composition definition, tissue, stage and",
        "reference population. The residual component is part of the simplex."
      )
    )
  )
}

#' Calculate CND indices and imbalance distances
#'
#' @param x AgriComposition.
#' @param norms AgriCNDNorms.
#' @param id Optional source-data sample identifier.
#' @return AgriCND.
#' @export
aps_cnd_indices <- function(x,norms,id=NULL) {
  S7::check_is_S7(x,AgriComposition,arg="x")
  S7::check_is_S7(norms,AgriCNDNorms,arg="norms")
  if(!identical(x@parts,norms@parts))
    cli::cli_abort("Composition parts/order must match CND norms.")
  clr<-aps_cnd_clr(x);ilr<-aps_cnd_ilr(x,norms@basis)
  ids<-if(is.null(id))seq_len(nrow(clr)) else {
    .aps_has_cols(x@source_data,id);x@source_data[[id]]
  }
  if(!is.null(id)).aps_check_unique_ids(ids)
  idx<-list();k<-0L
  means<-stats::setNames(norms@norms$clr_mean,norms@norms$part)
  sds<-stats::setNames(norms@norms$clr_sd,norms@norms$part)
  for(i in seq_len(nrow(clr))) {
    for(p in norms@parts) {
      k<-k+1L
      idx[[k]]<-data.frame(
        sample_id=ids[i],part=p,
        is_residual=p==norms@residual_name,
        clr=clr[i,p],
        reference_clr_mean=means[[p]],
        reference_clr_sd=sds[[p]],
        index=(clr[i,p]-means[[p]])/sds[[p]],
        stringsAsFactors=FALSE
      )
    }
  }
  ind<-do.call(rbind,idx);rownames(ind)<-NULL
  sm<-list()
  for(i in seq_len(nrow(clr))) {
    z<-ind[((i-1L)*length(norms@parts)+1L):(i*length(norms@parts)),,drop=FALSE]
    allidx<-z$index
    nutidx<-z$index[!z$is_residual]
    di<-ilr[i,]-norms@ilr_center
    D2<-as.numeric(t(di)%*%norms@ilr_cov_inv%*%di)
    sm[[i]]<-data.frame(
      sample_id=ids[i],
      CND_r2_all=sum(allidx^2),
      CND_r2_nutrients=sum(nutidx^2),
      CND_r_all=sqrt(sum(allidx^2)),
      mahalanobis_D2=D2,
      most_negative=z$part[!z$is_residual][which.min(z$index[!z$is_residual])],
      most_positive=z$part[!z$is_residual][which.max(z$index[!z$is_residual])],
      clr_sum=sum(clr[i,]),
      stringsAsFactors=FALSE
    )
  }
  sm<-do.call(rbind,sm);rownames(sm)<-NULL
  AgriCND(
    indices=ind,clr=clr,ilr=ilr,summary=sm,norms=norms,
    metadata=list(
      created_at=.aps_timestamp(),
      interpretation=paste(
        "CND-r2-all is the sum of squared standardized clr indices including",
        "the residual component. Mahalanobis D2 is computed in nonsingular ilr space."
      )
    )
  )
}

#' Extract CND imbalance distance
#'
#' @param x AgriCND.
#' @param type r2_all, r2_nutrients, euclidean, or mahalanobis.
#' @return Data frame.
#' @export
aps_cnd_distance <- function(x,type=c("r2_all","r2_nutrients","euclidean","mahalanobis")) {
  S7::check_is_S7(x,AgriCND,arg="x");type<-match.arg(type)
  col<-switch(type,r2_all="CND_r2_all",r2_nutrients="CND_r2_nutrients",
              euclidean="CND_r_all",mahalanobis="mahalanobis_D2")
  out<-x@summary[c("sample_id",col)]
  names(out)[2]<-"distance";out$type<-type;out
}

#' Categorize CND nutrient indices
#'
#' @param x AgriCND.
#' @param balanced_band Absolute index band.
#' @param include_residual Include residual component.
#' @return Long data frame.
#' @export
aps_cnd_status <- function(x,balanced_band=0,include_residual=FALSE) {
  S7::check_is_S7(x,AgriCND,arg="x")
  if(length(balanced_band)!=1L||!is.finite(balanced_band)||balanced_band<0)
    cli::cli_abort("{.arg balanced_band} must be non-negative.")
  d<-x@indices
  if(!include_residual)d<-d[!d$is_residual,,drop=FALSE]
  d$status<-ifelse(!is.finite(d$index),NA_character_,
                   ifelse(abs(d$index)<=balanced_band,"near_balance",
                          ifelse(d$index<0,"relative_deficiency","relative_excess")))
  d
}

#' Validate closure and log-ratio invariants
#'
#' @param x AgriComposition.
#' @param tolerance Numerical tolerance.
#' @param action flag or error.
#' @return aps_qc.
#' @export
aps_cnd_validate <- function(x,tolerance=1e-10,action=c("flag","error")) {
  S7::check_is_S7(x,AgriComposition,arg="x");action<-match.arg(action)
  m<-x@composition
  clr<-matrix(NA_real_,nrow(m),ncol(m))
  positive<-apply(m,1L,function(z)all(is.finite(z)&z>0))
  if(any(positive))clr[positive,]<-aps_cnd_clr(m[positive,,drop=FALSE])
  flags<-data.frame(
    row=seq_len(nrow(m)),
    nonpositive=!positive,
    closure_error=abs(rowSums(m)-x@total)>tolerance,
    clr_sum_error=ifelse(positive,abs(rowSums(clr))>tolerance,TRUE)
  )
  flags$any_flag<-apply(flags[setdiff(names(flags),"row")],1L,any)
  rc<-setdiff(names(flags),c("row","any_flag"))
  sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),
                 stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))
    cli::cli_abort("CND compositional validation flags were detected.")
  .aps_new_qc(m,flags,sm,list(timestamp=.aps_timestamp(),profile="CND/CoDA"))
}

#' PCA in ilr coordinates for compositional exploration
#'
#' @param x AgriComposition.
#' @param basis Optional ilr basis.
#' @param center,scale. Passed to prcomp.
#' @return An `aps_cnd_pca` list with scores and loadings.
#' @export
aps_cnd_pca <- function(x,basis=NULL,center=TRUE,scale.=FALSE) {
  S7::check_is_S7(x,AgriComposition,arg="x")
  if(is.null(basis))basis<-aps_cnd_basis(x@parts,"helmert")
  z<-aps_cnd_ilr(x,basis)
  fit<-stats::prcomp(z,center=center,scale.=scale.)
  part_loadings<-basis%*%fit$rotation
  out<-list(
    prcomp=fit,scores=as.data.frame(fit$x),
    ilr_loadings=as.data.frame(fit$rotation),
    part_loadings=as.data.frame(part_loadings),
    basis=basis,parts=x@parts
  )
  class(out)<-"aps_cnd_pca";out
}

#' Differentially compare internal clr with compositions package
#'
#' @param x AgriComposition.
#' @param tolerance Agreement tolerance.
#' @return One-row validation data frame.
#' @export
aps_compare_compositions <- function(x,tolerance=1e-10) {
  S7::check_is_S7(x,AgriComposition,arg="x")
  if(!requireNamespace("compositions",quietly=TRUE))
    cli::cli_abort("Optional package {.pkg compositions} is required.")
  ours<-aps_cnd_clr(x)
  theirs<-as.matrix(compositions::clr(compositions::acomp(x@composition)))
  if(!identical(dim(ours),dim(theirs)))
    cli::cli_abort("Unexpected compositions::clr dimensions.")
  dif<-max(abs(ours-theirs),na.rm=TRUE)
  data.frame(max_abs_difference=dif,tolerance=tolerance,passed=dif<=tolerance,
             backend_version=as.character(utils::packageVersion("compositions")))
}

.aps_comp_from_matrix <- function(m,template,source_data=NULL,zero_method=NULL) {
  if(is.null(source_data))source_data<-data.frame(.row=seq_len(nrow(m)))
  AgriComposition(
    composition=m,source_data=source_data,nutrients=template@nutrients,
    parts=template@parts,residual_name=template@residual_name,total=template@total,
    zero_method=if(is.null(zero_method))template@zero_method else zero_method,
    units_original=template@units_original,
    metadata=c(template@metadata,list(reconstructed_at=.aps_timestamp()))
  )
}

#' Bootstrap CND reference uncertainty
#'
#' @param norms AgriCNDNorms.
#' @param newdata AgriComposition to diagnose.
#' @param id Optional ID column.
#' @param B Bootstrap replicates.
#' @param conf Confidence level.
#' @param seed Seed.
#' @param cluster Optional column name in the reference composition's
#'   source data identifying clusters resampled whole; default
#'   resamples rows i.i.d. (historical behaviour).
#' @param strata Optional column name in the reference source data;
#'   resampling is performed within strata.
#' @param interval_method Interval method: percentile (default), basic
#'   or BCa (jackknife over the declared resampling units, with a
#'   declared percentile fallback when not estimable).
#' @return AgriCNDBootstrap.
#' @export
aps_cnd_bootstrap <- function(norms,newdata,id=NULL,B=200L,conf=.95,seed=123,
                              cluster=NULL,strata=NULL,
                              interval_method=c("percentile","basic","bca")) {
  interval_method<-match.arg(interval_method)
  S7::check_is_S7(norms,AgriCNDNorms,arg="norms")
  S7::check_is_S7(newdata,AgriComposition,arg="newdata")
  if(!identical(norms@parts,newdata@parts))
    cli::cli_abort("CND bootstrap requires identical parts/order.")
  B<-as.integer(B);.aps_check_conf(conf)
  if(B<2L)cli::cli_abort("{.arg B} must be at least 2.")
  refx<-norms@reference_composition
  refm<-refx@composition[norms@reference_mask,,drop=FALSE]
  if(nrow(refm)<3L)cli::cli_abort("Reference population is too small.")
  ids<-if(is.null(id))seq_len(nrow(newdata@composition)) else {
    .aps_has_cols(newdata@source_data,id);newdata@source_data[[id]]
  }
  oldseed<-if(exists(".Random.seed",envir=.GlobalEnv,inherits=FALSE))get(".Random.seed",envir=.GlobalEnv)else NULL
  on.exit({
    if(is.null(oldseed)){if(exists(".Random.seed",envir=.GlobalEnv,inherits=FALSE))rm(".Random.seed",envir=.GlobalEnv)}
    else assign(".Random.seed",oldseed,envir=.GlobalEnv)
  },add=TRUE)
  refsrc<-refx@source_data[norms@reference_mask,,drop=FALSE]
  if(!is.null(cluster)) .aps_has_cols(refsrc,cluster)
  if(!is.null(strata)) .aps_has_cols(refsrc,strata)
  design<-.aps_boot_design(nrow(refm),
    cluster=if(is.null(cluster))NULL else refsrc[[cluster]],
    strata=if(is.null(strata))NULL else refsrc[[strata]],
    cluster_name=cluster,strata_name=strata)
  replicate_idx<-function(ii){
    boot_comp<-.aps_comp_from_matrix(refm[ii,,drop=FALSE],refx,
                                     source_data=data.frame(.boot=seq_along(ii)))
    nb<-aps_cnd_norms(boot_comp,reference=rep(TRUE,length(ii)),
                      basis_method=norms@metadata$basis_method,min_reference=3L)
    z<-aps_cnd_indices(newdata,nb,id=id)
    q<-z@indices
    q$CND_r2_all<-z@summary$CND_r2_all[match(q$sample_id,z@summary$sample_id)]
    q$mahalanobis_D2<-z@summary$mahalanobis_D2[match(q$sample_id,z@summary$sample_id)]
    q
  }
  point<-aps_cnd_indices(newdata,norms,id=id)@indices
  set.seed(seed)
  store<-list();n_failed<-0L
  for(b in seq_len(B)) {
    q<-tryCatch(replicate_idx(.aps_boot_draw(design)),
                error=function(e)NULL)
    if(is.null(q)){n_failed<-n_failed+1L;next}
    q$bootstrap<-b;store[[length(store)+1L]]<-q
  }
  if(!length(store))cli::cli_abort("All bootstrap replicates failed.")
  if(n_failed)cli::cli_warn(paste0(n_failed," of ",B,
    " bootstrap replicates failed and were excluded; see B_failed."))
  boot<-do.call(rbind,store);rownames(boot)<-NULL
  alpha<-(1-conf)/2
  jack<-NULL
  if(interval_method=="bca"){
    jack<-do.call(rbind,lapply(.aps_boot_jackknife(design),function(ii)
      tryCatch(replicate_idx(ii),error=function(e)NULL)))
  }
  key<-interaction(boot$sample_id,boot$part,drop=TRUE,lex.order=TRUE)
  ints<-do.call(rbind,lapply(split(seq_len(nrow(boot)),key),function(ii){
    z<-boot[ii,,drop=FALSE];v<-z$index
    est<-point$index[point$sample_id==z$sample_id[1] &
                     point$part==z$part[1]]
    est<-if(length(est))est[1] else NA_real_
    jv<-if(is.null(jack))NULL else
      jack$index[jack$sample_id==z$sample_id[1] & jack$part==z$part[1]]
    iv<-.aps_interval(v,est,conf,interval_method,jack=jv)
    data.frame(sample_id=z$sample_id[1],part=z$part[1],
               estimate=est,mean=mean(v,na.rm=TRUE),
               sd=stats::sd(v,na.rm=TRUE),
               mcse_mean=stats::sd(v,na.rm=TRUE)/sqrt(sum(is.finite(v))),
               lower=iv$lower,upper=iv$upper,n_boot=sum(is.finite(v)),
               interval_method=iv$method_used,
               stringsAsFactors=FALSE)
  }))
  rownames(ints)<-NULL

  # Most-negative nutrient only, excluding residual
  nb<-boot[!boot$is_residual,,drop=FALSE]
  grp<-split(seq_len(nrow(nb)),interaction(nb$sample_id,nb$bootstrap,drop=TRUE,lex.order=TRUE))
  win<-do.call(rbind,lapply(grp,function(ii){
    z<-nb[ii,,drop=FALSE]
    data.frame(sample_id=z$sample_id[1],part=z$part[which.min(z$index)],
               stringsAsFactors=FALSE)
  }))
  rp<-list();k<-0L
  for(sid in unique(win$sample_id)) {
    z<-win[win$sample_id==sid,,drop=FALSE]
    tab<-table(factor(z$part,levels=norms@nutrients))
    for(p in norms@nutrients) {
      k<-k+1L;rp[[k]]<-data.frame(sample_id=sid,part=p,
                                   p_most_negative=as.numeric(tab[p])/sum(tab),
                                   stringsAsFactors=FALSE)
    }
  }
  rp<-do.call(rbind,rp);rownames(rp)<-NULL

  dist_unique<-boot[!duplicated(boot[c("sample_id","bootstrap")]),
                    c("sample_id","bootstrap","CND_r2_all","mahalanobis_D2")]
  dsp<-split(seq_len(nrow(dist_unique)),dist_unique$sample_id)
  di<-do.call(rbind,lapply(dsp,function(ii){
    z<-dist_unique[ii,,drop=FALSE]
    data.frame(sample_id=z$sample_id[1],
      r2_lower=unname(stats::quantile(z$CND_r2_all,alpha,na.rm=TRUE)),
      r2_upper=unname(stats::quantile(z$CND_r2_all,1-alpha,na.rm=TRUE)),
      D2_lower=unname(stats::quantile(z$mahalanobis_D2,alpha,na.rm=TRUE)),
      D2_upper=unname(stats::quantile(z$mahalanobis_D2,1-alpha,na.rm=TRUE)),
      stringsAsFactors=FALSE)
  }))
  rownames(di)<-NULL
  AgriCNDBootstrap(
    intervals=ints,rank_probability=rp,distance_intervals=di,B=B,
    metadata=c(list(created_at=.aps_timestamp()),
      .aps_boot_meta(design,interval_method,B,conf,seed,n_failed),
      list(warning="Bootstrap quantifies reference-sample uncertainty, not all analytical or agronomic uncertainty."))
  )
}

#' Compare DRIS, CND and optional sufficiency diagnosis
#'
#' @param dris AgriDRIS.
#' @param cnd AgriCND.
#' @param sufficiency Optional AgriSufficiency.
#' @param dris_band,cnd_band Explicit near-balance bands.
#' @return AgriDiagnosisComparison.
#' @export
aps_compare_diagnosis <- function(dris,cnd,sufficiency=NULL,
                                  dris_band=0,cnd_band=0) {
  S7::check_is_S7(dris,AgriDRIS,arg="dris")
  S7::check_is_S7(cnd,AgriCND,arg="cnd")
  ds<-aps_dris_status(dris,balanced_band=dris_band)
  cs<-aps_cnd_status(cnd,balanced_band=cnd_band,include_residual=FALSE)
  names(ds)[names(ds)=="nutrient"]<-"part"
  dd<-merge(ds[c("sample_id","part","index","status")],
            cs[c("sample_id","part","index","status")],
            by=c("sample_id","part"),all=TRUE,suffixes=c("_dris","_cnd"))
  if(!is.null(sufficiency)) {
    S7::check_is_S7(sufficiency,AgriSufficiency,arg="sufficiency")
    sf<-sufficiency@diagnosis
    names(sf)[names(sf)=="nutrient"]<-"part"
    dd<-merge(dd,sf[c("sample_id","part","status")],
              by=c("sample_id","part"),all=TRUE)
    names(dd)[names(dd)=="status"]<-"status_sufficiency"
  }
  sp<-split(seq_len(nrow(dd)),dd$sample_id)
  ag<-do.call(rbind,lapply(sp,function(ii){
    z<-dd[ii,,drop=FALSE]
    ok<-is.finite(z$index_dris)&is.finite(z$index_cnd)
    rho<-if(sum(ok)>=3L)suppressWarnings(stats::cor(z$index_dris[ok],z$index_cnd[ok],
                                                    method="spearman"))else NA_real_
    data.frame(
      sample_id=z$sample_id[1],n_common=sum(ok),
      spearman_index=rho,
      status_agreement=if(any(ok))mean(z$status_dris[ok]==z$status_cnd[ok],na.rm=TRUE)else NA_real_,
      stringsAsFactors=FALSE
    )
  }))
  rownames(ag)<-NULL
  AgriDiagnosisComparison(
    table=dd,agreement=ag,
    metadata=list(created_at=.aps_timestamp(),
      warning=paste(
        "Agreement among DRIS, CND and sufficiency ranges is descriptive.",
        "None is treated as independent fertilizer-response ground truth."
      ))
  )
}

# IRGA and gas-exchange physiology ---------------------------------------

.aps_ge_df <- function(x) {
  if (S7::S7_inherits(x, AgriGasExchange)) return(x@data)
  if (is.data.frame(x)) return(x)
  cli::cli_abort("{.arg x} must be an AgriGasExchange or data.frame.")
}
.aps_ge_num <- function(d,name,required=TRUE) {
  if(!name%in%names(d)) {
    if(required)cli::cli_abort("Gas-exchange column {.field {name}} is required.")
    return(rep(NA_real_,nrow(d)))
  }
  suppressWarnings(as.numeric(d[[name]]))
}
.aps_ge_copy_col <- function(d,src,target,required=FALSE) {
  if(is.null(src)) {
    if(required)cli::cli_abort("A source column for {.field {target}} is required.")
    return(d)
  }
  if(is.character(src)&&length(src)==1L&&src%in%names(d)) d[[target]]<-suppressWarnings(as.numeric(d[[src]]))
  else if(length(src)==1L&&is.numeric(src)) d[[target]]<-rep(as.numeric(src),nrow(d))
  else if(length(src)==nrow(d)) d[[target]]<-suppressWarnings(as.numeric(src))
  else cli::cli_abort("Input for {.field {target}} must be a column name, scalar, or one value per row.")
  d
}

#' Construct canonical IRGA gas-exchange data
#' @export
aps_irga <- function(x,A="A",gs="gs",E="E",Ci="Ci",
                     Ca=NULL,Tleaf=NULL,VPD=NULL,PPFD=NULL,RH=NULL,Patm=NULL,
                     instrument=NULL,protocol=NULL,
                     derive=c("WUE","iWUE","CiCa"),provenance=NULL) {
  if(S7::S7_inherits(x,AgriMeasurement)) {
    d<-x@data
    if(is.null(instrument))instrument<-x@instrument
    if(is.null(protocol))protocol<-x@protocol
    if(is.null(provenance))provenance<-x@provenance
  } else if(is.data.frame(x)) d<-x else
    cli::cli_abort("{.arg x} must be a data.frame or AgriMeasurement.")
  d<-as.data.frame(d,stringsAsFactors=FALSE)
  if(length(setdiff(derive,c("WUE","iWUE","CiCa"))))
    cli::cli_abort("Unknown {.arg derive} value(s): {paste(setdiff(derive,c('WUE','iWUE','CiCa')),collapse=', ')}.")
  d<-.aps_ge_copy_col(d,A,"A",TRUE);d<-.aps_ge_copy_col(d,gs,"gs",TRUE)
  d<-.aps_ge_copy_col(d,E,"E",TRUE);d<-.aps_ge_copy_col(d,Ci,"Ci",TRUE)
  for(z in c("Ca","Tleaf","VPD","PPFD","RH","Patm")) {
    src<-get(z);if(!is.null(src))d<-.aps_ge_copy_col(d,src,z,FALSE)
  }
  if(!is.null(instrument)) {
    S7::check_is_S7(instrument,AgriInstrument,arg="instrument")
    if(instrument@type!="irga")cli::cli_abort("{.arg instrument} must have type 'irga'.")
  }
  if(!is.null(protocol))S7::check_is_S7(protocol,AgriProtocol,arg="protocol")
  if(is.null(provenance))provenance<-.aps_provenance(source="irga")
  direct<-intersect(c("A","gs","E","Ci","Ca","Tleaf","VPD","PPFD","RH","Patm"),names(d))
  derived<-character()
  if("WUE"%in%derive){d$WUE<-d$A/d$E;d$WUE[!is.finite(d$WUE)]<-NA_real_;derived<-c(derived,"WUE")}
  if("iWUE"%in%derive){d$iWUE<-d$A/d$gs;d$iWUE[!is.finite(d$iWUE)]<-NA_real_;derived<-c(derived,"iWUE")}
  if("CiCa"%in%derive&&"Ca"%in%names(d)){d$CiCa<-d$Ci/d$Ca;d$CiCa[!is.finite(d$CiCa)]<-NA_real_;derived<-c(derived,"CiCa")}
  AgriGasExchange(
    data=d,instrument=instrument,protocol=protocol,
    variables=list(A="net CO2 assimilation",gs="stomatal conductance to H2O",
                   E="transpiration",Ci="intercellular CO2",Ca="reference/ambient CO2"),
    units=list(A="umol CO2 m-2 s-1",gs="mol H2O m-2 s-1",
               E="mmol H2O m-2 s-1",Ci="umol mol-1",Ca="umol mol-1",
               VPD="kPa",PPFD="umol photons m-2 s-1",Tleaf="degC"),
    direct_variables=direct,derived_variables=derived,
    provenance=.aps_list(provenance,"provenance"),
    metadata=list(created_at=.aps_timestamp(),
      note=paste("Primary columns supplied to this object remain separate from",
                 "ratios derived by agriPlantStress."))
  )
}

#' Add transparent gas-exchange derived variables
#' @export
aps_gas_exchange <- function(x,derive=c("WUE","iWUE","CiCa")) {
  if(length(setdiff(derive,c("WUE","iWUE","CiCa"))))
    cli::cli_abort("Unknown {.arg derive} value(s).")
  d<-.aps_ge_df(x);out<-d
  if("WUE"%in%derive){out$WUE<-.aps_ge_num(out,"A")/.aps_ge_num(out,"E");out$WUE[!is.finite(out$WUE)]<-NA_real_}
  if("iWUE"%in%derive){out$iWUE<-.aps_ge_num(out,"A")/.aps_ge_num(out,"gs");out$iWUE[!is.finite(out$iWUE)]<-NA_real_}
  if("CiCa"%in%derive){
    if(!"Ca"%in%names(out))cli::cli_abort("Ca is required for Ci/Ca.")
    out$CiCa<-.aps_ge_num(out,"Ci")/.aps_ge_num(out,"Ca");out$CiCa[!is.finite(out$CiCa)]<-NA_real_
  }
  out
}

#' Calculate water-use-efficiency metrics
#' @export
aps_wue <- function(x,type=c("both","instantaneous","intrinsic")) {
  type<-match.arg(type);d<-.aps_ge_df(x);A<-.aps_ge_num(d,"A")
  if(type%in%c("both","instantaneous")){WUE<-A/.aps_ge_num(d,"E");WUE[!is.finite(WUE)]<-NA_real_}
  if(type%in%c("both","intrinsic")){iWUE<-A/.aps_ge_num(d,"gs");iWUE[!is.finite(iWUE)]<-NA_real_}
  if(type=="instantaneous")return(WUE)
  if(type=="intrinsic")return(iWUE)
  data.frame(WUE=WUE,iWUE=iWUE)
}

.aps_read_table_simple <- function(path,...) {
  ext<-tolower(tools::file_ext(path))
  if(ext=="csv")return(utils::read.csv(path,stringsAsFactors=FALSE,...))
  if(ext%in%c("tsv","txt","dat"))return(utils::read.delim(path,stringsAsFactors=FALSE,...))
  if(ext=="rds")return(readRDS(path))
  if(ext%in%c("xlsx","xls")){
    if(!requireNamespace("readxl",quietly=TRUE))cli::cli_abort("Package {.pkg readxl} is required for Excel files.")
    return(as.data.frame(readxl::read_excel(path,...)))
  }
  cli::cli_abort("Unsupported file extension {.val {ext}}.")
}
.aps_licor_aliases <- function(model) {
  list(
    A=c("A","Photo","GasEx.A","PHOTO","Assim","A_net"),
    gs=c("gs","gsw","Cond","GasEx.gsw","GS"),
    E=c("E","Trmmol","Tr","GasEx.E","Trans"),
    Ci=c("Ci","GasEx.Ci","CI"),Ca=c("Ca","CO2_r","GasEx.Ca","CO2R"),
    Tleaf=c("Tleaf","TleafCnd","GasEx.Tleaf","T_leaf"),
    VPD=c("VPD","VPDleaf","VpdL","GasEx.VPDleaf"),
    PPFD=c("PPFD","PARi","Qin","LeafQ.Qin"),
    RH=c("RH","RHcham","RH_S","GasEx.RHcham"),Patm=c("Patm","Press","Meas.Press")
  )
}
.aps_pick_alias <- function(nms,aliases) {
  nn<-.aps_norm_colname(nms)
  for(a in aliases){
    hit<-which(nn==.aps_norm_colname(a))
    if(length(hit)>1L)
      cli::cli_abort("Ambiguous LI-COR columns matching {.val {a}}: {paste(nms[hit],collapse=', ')}; supply mapping explicitly.")
    if(length(hit)==1L)return(nms[[hit]])
  }
  NULL
}

#' Read LI-COR gas-exchange data
#' @export
aps_read_licor <- function(path,model=c("auto","LI6800","LI6400"),
                           backend=c("internal","gasanalyzer"),
                           mapping=NULL,recalculate=FALSE,...) {
  model<-match.arg(model);backend<-match.arg(backend)
  if(!file.exists(path))cli::cli_abort("File does not exist: {.file {path}}.")
  if(model=="auto"){
    nm<-tolower(basename(path))
    model<-if(grepl("6800",nm))"LI6800" else if(grepl("6400",nm))"LI6400" else "LI6800"
    cli::cli_inform("Auto-selected model {.val {model}} from file name; specify model explicitly for reproducibility.")
  }
  profile<-if(model=="LI6800")"licor_li6800" else "licor_li6400"
  instrument<-aps_instrument("irga",manufacturer="LI-COR",model=model,profile=profile)
  if(backend=="gasanalyzer"){
    if(!requireNamespace("gasanalyzer",quietly=TRUE))cli::cli_abort("Optional package {.pkg gasanalyzer} is required.")
    ext<-tolower(tools::file_ext(path))
    raw<-if(model=="LI6800"){
      if(ext=="xlsx")gasanalyzer::read_6800_xlsx(path,recalculate=recalculate)
      else gasanalyzer::read_6800_txt(path)
    } else gasanalyzer::read_6400_txt(path)
    if(isTRUE(recalculate)&&!(model=="LI6800"&&ext=="xlsx")){
      flags<-c("default",if(model=="LI6800")"li6800" else "li6400")
      raw<-gasanalyzer::recalculate(raw,gasanalyzer::create_equations(flags))
    }
    d<-as.data.frame(raw);aliases<-.aps_licor_aliases(model)
    map<-lapply(aliases,function(a).aps_pick_alias(names(d),a))
  } else {
    d<-.aps_read_table_simple(path,...);aliases<-.aps_licor_aliases(model)
    if(is.null(mapping))map<-lapply(aliases,function(a).aps_pick_alias(names(d),a))
    else {
      if(is.null(names(mapping)))cli::cli_abort("{.arg mapping} must be named.")
      absent<-setdiff(unname(mapping),names(d))
      if(length(absent))cli::cli_abort("Mapped source columns are absent: {paste(absent,collapse=', ')}.")
      map<-as.list(mapping)
    }
  }
  srcs<-unname(unlist(map[!vapply(map,is.null,logical(1))]))
  if(anyDuplicated(srcs))
    cli::cli_abort("The same source column was assigned to more than one gas-exchange variable: {paste(unique(srcs[duplicated(srcs)]),collapse=', ')}.")
  required<-c("A","gs","E","Ci")
  missing<-required[vapply(required,function(nm)!nm%in%names(map)||is.null(map[[nm]]),logical(1))]
  if(length(missing))cli::cli_abort(c("Required gas-exchange columns were not recognized.","x"=paste(missing,collapse=", "),"i"="Supply mapping explicitly."))
  protocol<-aps_protocol(instrument,paste0("import-",tolower(model)),
                         settings=list(backend=backend,recalculate=recalculate,source_file=basename(path)))
  getmap<-function(nm)if(nm%in%names(map))map[[nm]]else NULL
  aps_irga(d,A=getmap("A"),gs=getmap("gs"),E=getmap("E"),Ci=getmap("Ci"),
           Ca=getmap("Ca"),Tleaf=getmap("Tleaf"),VPD=getmap("VPD"),
           PPFD=getmap("PPFD"),RH=getmap("RH"),Patm=getmap("Patm"),
           instrument=instrument,protocol=protocol,
           provenance=.aps_provenance(source="licor_import",
             details=list(path=normalizePath(path,winslash="/",mustWork=TRUE),
                          md5=.aps_file_md5(path),model=model,backend=backend)))
}

#' Quality control for gas-exchange measurements
#' @export
aps_irga_qc <- function(x,action=c("flag","error"),check_ci_ca=TRUE,check_environment=TRUE) {
  action<-match.arg(action);d<-.aps_ge_df(x);flags<-data.frame(row=seq_len(nrow(d)))
  A<-.aps_ge_num(d,"A");gs<-.aps_ge_num(d,"gs");E<-.aps_ge_num(d,"E");Ci<-.aps_ge_num(d,"Ci")
  flags$gs_negative<-is.finite(gs)&gs<0;flags$E_negative<-is.finite(E)&E<0
  flags$Ci_negative<-is.finite(Ci)&Ci<0
  flags$nonfinite_core<-!(is.finite(A)&is.finite(gs)&is.finite(E)&is.finite(Ci))
  if(isTRUE(check_ci_ca)&&"Ca"%in%names(d)){
    Ca<-.aps_ge_num(d,"Ca");ratio<-Ci/Ca
    flags$CiCa_outside_screen<-is.finite(ratio)&(ratio<0|ratio>1.2)
    flags$Ca_nonpositive<-is.finite(Ca)&Ca<=0
  }
  if(isTRUE(check_environment)){
    if("VPD"%in%names(d)){v<-.aps_ge_num(d,"VPD");flags$VPD_negative<-is.finite(v)&v<0}
    if("PPFD"%in%names(d)){q<-.aps_ge_num(d,"PPFD");flags$PPFD_negative<-is.finite(q)&q<0}
    if("RH"%in%names(d)){rh<-.aps_ge_num(d,"RH");flags$RH_outside_percent<-is.finite(rh)&(rh<0|rh>100)}
    if("Patm"%in%names(d)){pa<-.aps_ge_num(d,"Patm");flags$Patm_nonpositive<-is.finite(pa)&pa<=0}
  }
  rc<-setdiff(names(flags),"row");flags$any_flag<-apply(flags[rc],1L,any)
  sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("IRGA quality-control flags were detected.")
  .aps_new_qc(d,flags,sm,list(timestamp=.aps_timestamp(),profile="IRGA",action=action,
                              note="Screening rules are not automatic exclusion criteria."))
}
.aps_group_indices <- function(d,group) {
  if(is.null(group)||!length(group))return(list(all=seq_len(nrow(d))))
  group<-.aps_chr(group,"group");.aps_has_cols(d,group)
  split(seq_len(nrow(d)),interaction(d[group],drop=TRUE,lex.order=TRUE))
}

#' Analyse A-Ci curves
#' @export
aps_aci <- function(x,group=NULL,backend=c("descriptive","plantecophys","photosynthesis"),
                    fit_tpu=TRUE,...) {
  backend<-match.arg(backend);d<-.aps_ge_df(x);groups<-.aps_group_indices(d,group)
  fits<-list();pars<-list();k<-0L
  for(nm in names(groups)){
    z<-d[groups[[nm]],,drop=FALSE];z<-z[is.finite(z$A)&is.finite(z$Ci),,drop=FALSE];k<-k+1L
    if(backend=="descriptive"){
      zz<-z[order(z$Ci),,drop=FALSE];nlow<-min(3L,nrow(zz));nhigh<-min(3L,nrow(zz))
      low<-if(nlow>=2L)unname(stats::coef(stats::lm(A~Ci,data=head(zz,nlow)))[["Ci"]])else NA_real_
      high<-if(nhigh>=2L)unname(stats::coef(stats::lm(A~Ci,data=tail(zz,nhigh)))[["Ci"]])else NA_real_
      fits[[nm]]<-NULL;pars[[k]]<-data.frame(group=nm,n=nrow(zz),
        Ci_min=if(nrow(zz))min(zz$Ci)else NA,Ci_max=if(nrow(zz))max(zz$Ci)else NA,
        A_max_observed=if(nrow(zz))max(zz$A)else NA,low_Ci_slope=low,high_Ci_slope=high,
        Vcmax=NA_real_,Jmax=NA_real_,TPU=NA_real_,converged=NA,stringsAsFactors=FALSE)
    } else if(backend=="plantecophys"){
      if(!requireNamespace("plantecophys",quietly=TRUE))cli::cli_abort("Optional package {.pkg plantecophys} is required.")
      pd<-data.frame(Ci=z$Ci,Photo=z$A);if("Tleaf"%in%names(z))pd$Tleaf<-z$Tleaf;if("PPFD"%in%names(z))pd$PPFD<-z$PPFD
      fit<-tryCatch(plantecophys::fitaci(pd,fitTPU=fit_tpu,...),error=function(e)e);conv<-!inherits(fit,"error")
      fits[[nm]]<-fit;cf<-if(conv)tryCatch(as.data.frame(as.list(stats::coef(fit))),error=function(e)data.frame())else data.frame()
      gv<-function(nms){h<-intersect(nms,names(cf));if(length(h))as.numeric(cf[[h[[1L]]]][1])else NA_real_}
      pars[[k]]<-data.frame(group=nm,n=nrow(z),Ci_min=min(z$Ci),Ci_max=max(z$Ci),A_max_observed=max(z$A),
        low_Ci_slope=NA,high_Ci_slope=NA,Vcmax=gv(c("Vcmax","VCMAX")),Jmax=gv(c("Jmax","JMAX")),
        TPU=gv("TPU"),converged=conv,stringsAsFactors=FALSE)
    } else {
      if(!requireNamespace("photosynthesis",quietly=TRUE))cli::cli_abort("Optional package {.pkg photosynthesis} is required.")
      if(!all(c("Tleaf","PPFD")%in%names(z)))cli::cli_abort("photosynthesis backend requires Tleaf and PPFD.")
      pd<-data.frame(A_net=z$A,T_leaf=z$Tleaf+273.15,C_i=z$Ci,PPFD=z$PPFD)
      fit<-tryCatch(photosynthesis::fit_aci_response(pd,
        varnames=list(A_net="A_net",T_leaf="T_leaf",C_i="C_i",PPFD="PPFD"),fitTPU=fit_tpu,...),error=function(e)e)
      conv<-!inherits(fit,"error");fits[[nm]]<-fit
      pp<-if(conv&&length(fit)>=1L)tryCatch(as.data.frame(fit[[1]]),error=function(e)data.frame())else data.frame()
      gv<-function(nms){h<-intersect(nms,names(pp));if(length(h))as.numeric(pp[[h[[1L]]]][1])else NA_real_}
      pars[[k]]<-data.frame(group=nm,n=nrow(z),Ci_min=min(z$Ci),Ci_max=max(z$Ci),A_max_observed=max(z$A),
        low_Ci_slope=NA,high_Ci_slope=NA,Vcmax=gv(c("Vcmax","V_cmax","V_cmax25")),
        Jmax=gv(c("Jmax","J_max","J_max25")),TPU=gv(c("TPU","V_TPU")),converged=conv,stringsAsFactors=FALSE)
    }
  }
  par<-do.call(rbind,pars);rownames(par)<-NULL
  AgriACi(parameters=par,fits=fits,backend=backend,group=if(is.null(group))character()else group,data=d,
          metadata=list(created_at=.aps_timestamp(),
            warning=if(backend=="descriptive")"Descriptive mode does not estimate biochemical Vcmax/Jmax/TPU."
                    else "Backend/version and temperature-correction assumptions must be reported."))
}

#' Analyse assimilation-light response curves
#' @export
aps_light_response <- function(x,group=NULL,backend=c("internal","photosynthesis"),...) {
  backend<-match.arg(backend);d<-.aps_ge_df(x)
  if(!all(c("A","PPFD")%in%names(d)))cli::cli_abort("A and PPFD are required.")
  groups<-.aps_group_indices(d,group);fits<-list();pars<-list();k<-0L
  for(nm in names(groups)){
    z<-d[groups[[nm]],,drop=FALSE];z<-z[is.finite(z$A)&is.finite(z$PPFD),,drop=FALSE];k<-k+1L
    if(backend=="internal"){
      fit<-NULL;conv<-FALSE;cf<-c(Amax=NA,alpha=NA,theta=NA,Rd=NA)
      if(nrow(z)>=5L){
        low<-head(z[order(z$PPFD),,drop=FALSE],min(3L,nrow(z)))
        al<-tryCatch(max(1e-5,unname(coef(lm(A~PPFD,data=low))[["PPFD"]])),error=function(e)0.03)
        fit<-tryCatch(stats::nls(A~(Amax+alpha*PPFD-sqrt((Amax+alpha*PPFD)^2-4*theta*Amax*alpha*PPFD))/(2*theta)-Rd,
          data=z,start=list(Amax=max(max(z$A),1),alpha=al,theta=0.8,Rd=max(0,-min(z$A))),
          algorithm="port",lower=c(Amax=1e-6,alpha=1e-7,theta=0.05,Rd=0),
          upper=c(Amax=200,alpha=1,theta=0.999,Rd=50)),error=function(e)e)
        conv<-!inherits(fit,"error");if(conv)cf<-coef(fit)
      }
      fits[[nm]]<-fit;pars[[k]]<-data.frame(group=nm,n=nrow(z),Amax=unname(cf["Amax"]),
                                            Amax_gross=unname(cf["Amax"]),
                                            A_sat_net=unname(cf["Amax"]-cf["Rd"]),
                                            alpha=unname(cf["alpha"]),
                                            theta=unname(cf["theta"]),Rd=unname(cf["Rd"]),converged=conv)
    } else {
      if(!requireNamespace("photosynthesis",quietly=TRUE))cli::cli_abort("Optional package {.pkg photosynthesis} is required.")
      pd<-data.frame(A_net=z$A,PPFD=z$PPFD)
      fit<-tryCatch(photosynthesis::fit_aq_response2(data=pd,varnames=list(A_net="A_net",PPFD="PPFD"),...),error=function(e)e)
      conv<-!inherits(fit,"error");fits[[nm]]<-fit
      pp<-if(conv&&length(fit)>=2L)tryCatch(as.data.frame(fit[[2]]),error=function(e)data.frame())else data.frame()
      gv<-function(nms){h<-intersect(nms,names(pp));if(length(h))as.numeric(pp[[h[[1L]]]][1])else NA_real_}
      asat<-gv(c("A_sat","Amax"));rd<-gv(c("Rd","R_d"))
      pars[[k]]<-data.frame(group=nm,n=nrow(z),Amax=asat,
                            Amax_gross=if(is.finite(asat)&&is.finite(rd))asat+rd else NA_real_,
                            A_sat_net=asat,alpha=gv(c("phi_J","alpha")),
                            theta=gv(c("theta_J","theta")),Rd=rd,converged=conv)
    }
  }
  par<-do.call(rbind,pars);rownames(par)<-NULL
  AgriLightResponse(parameters=par,fits=fits,backend=backend,group=if(is.null(group))character()else group,data=d,
    metadata=list(created_at=.aps_timestamp(),equation=if(backend=="internal")"non-rectangular hyperbola"else"photosynthesis::fit_aq_response2",
                  warning=paste("Analyse fitted curve parameters using the biological experimental unit.",
                    "Amax_gross is the gross asymptote; A_sat_net = Amax_gross - Rd.",
                    "Legacy Amax is gross for the internal backend and net (A_sat) for photosynthesis; prefer the explicit columns.")))
}

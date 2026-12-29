# Porometry, pressure chamber and plant water status ---------------------

#' Construct porometer measurements
#' @export
aps_porometer <- function(x,gs="gs",E=NULL,VPD=NULL,Tleaf=NULL,instrument=NULL,protocol=NULL,
                          units=c("mol H2O m-2 s-1","mmol H2O m-2 s-1")) {
  units<-match.arg(units)
  if(S7::S7_inherits(x,AgriMeasurement)){d<-x@data;if(is.null(instrument))instrument<-x@instrument;if(is.null(protocol))protocol<-x@protocol}
  else if(is.data.frame(x))d<-x else cli::cli_abort("{.arg x} must be data.frame or AgriMeasurement.")
  d<-as.data.frame(d,stringsAsFactors=FALSE)
  if(is.character(gs)&&length(gs)==1L&&gs%in%names(d))d$gs<-as.numeric(d[[gs]])else if(length(gs)==nrow(d))d$gs<-as.numeric(gs)else cli::cli_abort("{.arg gs} must be a column or one value per row.")
  for(nm in c("E","VPD","Tleaf")){z<-get(nm);if(!is.null(z)){if(is.character(z)&&length(z)==1L&&z%in%names(d))d[[nm]]<-as.numeric(d[[z]])else if(length(z)==1L)d[[nm]]<-rep(as.numeric(z),nrow(d))else if(length(z)==nrow(d))d[[nm]]<-as.numeric(z)else cli::cli_abort("Invalid {.field {nm}} input.")}}
  if(!is.null(instrument)){S7::check_is_S7(instrument,AgriInstrument,arg="instrument");if(instrument@type!="porometer")cli::cli_abort("{.arg instrument} must be a porometer.")}
  if(!is.null(protocol))S7::check_is_S7(protocol,AgriProtocol,arg="protocol")
  if(identical(units,"mmol H2O m-2 s-1"))d$gs<-d$gs/1000
  AgriPorometry(data=d,instrument=instrument,protocol=protocol,conductance_column="gs",units="mol H2O m-2 s-1",
                provenance=.aps_provenance(source="porometry"),
                metadata=list(created_at=.aps_timestamp(),caution="Conductance depends on leaf/environment/protocol and stomatal kinetics."))
}

#' Construct pressure-chamber water-potential measurements
#' @export
aps_pressure_chamber <- function(x,psi,tissue=c("leaf","stem"),
                                 input=c("negative_water_potential","positive_balancing_pressure"),
                                 unit=c("MPa","bar","kPa"),
                                 bagged=NULL,excision_delay_s=NULL,instrument=NULL,protocol=NULL) {
  tissue<-match.arg(tissue);input<-match.arg(input);unit<-match.arg(unit)
  if(S7::S7_inherits(x,AgriMeasurement)){d<-x@data;if(is.null(instrument))instrument<-x@instrument;if(is.null(protocol))protocol<-x@protocol}
  else if(is.data.frame(x))d<-x else cli::cli_abort("{.arg x} must be data.frame or AgriMeasurement.")
  d<-as.data.frame(d,stringsAsFactors=FALSE)
  val<-if(is.character(psi)&&length(psi)==1L&&psi%in%names(d))as.numeric(d[[psi]])else as.numeric(psi)
  if(length(val)==1L)val<-rep(val,nrow(d));if(length(val)!=nrow(d))cli::cli_abort("{.arg psi} must be scalar, column, or one value per row.")
  val<-val*switch(unit,MPa=1,bar=0.1,kPa=0.001)
  if(input=="positive_balancing_pressure"&&any(val<0,na.rm=TRUE))
    cli::cli_warn("Negative values supplied as positive balancing pressure; sign was corrected with abs().")
  d$psi_MPa<-if(input=="positive_balancing_pressure")-abs(val)else val
  if(input=="negative_water_potential"&&any(d$psi_MPa>0,na.rm=TRUE))cli::cli_warn("Positive values were supplied under the negative-water-potential convention.")
  if(!is.null(bagged)){if(length(bagged)==1L)bagged<-rep(as.logical(bagged),nrow(d));if(length(bagged)!=nrow(d))cli::cli_abort("{.arg bagged} length mismatch.");d$bagged<-as.logical(bagged)}
  if(!is.null(excision_delay_s)){if(length(excision_delay_s)==1L)excision_delay_s<-rep(as.numeric(excision_delay_s),nrow(d));if(length(excision_delay_s)!=nrow(d))cli::cli_abort("{.arg excision_delay_s} length mismatch.");d$excision_delay_s<-as.numeric(excision_delay_s)}
  if(!is.null(instrument)){S7::check_is_S7(instrument,AgriInstrument,arg="instrument");if(instrument@type!="pressure_chamber")cli::cli_abort("{.arg instrument} must be a pressure chamber.")}
  if(!is.null(protocol))S7::check_is_S7(protocol,AgriProtocol,arg="protocol")
  AgriWaterPotential(data=d,instrument=instrument,protocol=protocol,psi_column="psi_MPa",tissue=tissue,
                     sign_convention=input,metadata=list(created_at=.aps_timestamp(),unit="MPa",
                     standardized_output="negative water potential",
                     caution="Record tissue, bagging/storage, excision timing, leaf wetness, pressurization and endpoint protocol."))
}

#' Relative water content
#' @export
aps_rwc <- function(fresh,turgid,dry,percent=TRUE) {
  fresh<-as.numeric(fresh);turgid<-as.numeric(turgid);dry<-as.numeric(dry)
  lens<-c(length(fresh),length(turgid),length(dry));n<-max(lens)
  if(any(lens!=1L&lens!=n))
    cli::cli_abort("fresh, turgid and dry must be scalars or have a common length; recycling is not performed.")
  fresh<-rep(fresh,length.out=n);turgid<-rep(turgid,length.out=n);dry<-rep(dry,length.out=n)
  den<-turgid-dry;bad<-!is.finite(den)|den<=0;out<-(fresh-dry)/den;out[bad]<-NA_real_
  if(any(fresh>turgid,na.rm=TRUE))cli::cli_warn("Some fresh masses exceed turgid masses.")
  if(any(fresh<dry,na.rm=TRUE))cli::cli_warn("Some fresh masses are below dry masses.")
  if(isTRUE(percent))out<-100*out;out
}

#' Integrate plant water-status measurements
#' @export
aps_water_status <- function(psi=NULL,rwc=NULL,gs=NULL,E=NULL,VPD=NULL,Tleaf=NULL,data=NULL) {
  if(is.null(data)){
    vals<-list(psi=psi,rwc=rwc,gs=gs,E=E,VPD=VPD,Tleaf=Tleaf);lens<-vapply(vals,function(z)if(is.null(z))0L else length(z),integer(1));n<-max(lens)
    if(n<1L)cli::cli_abort("At least one water-status component is required.");d<-data.frame(.aps_row=seq_len(n))
    for(nm in names(vals)){z<-vals[[nm]];if(is.null(z))next;if(length(z)==1L)z<-rep(z,n);if(length(z)!=n)cli::cli_abort("Water-status components have incompatible lengths.");d[[nm]]<-as.numeric(z)}
  } else {
    if(!is.data.frame(data))cli::cli_abort("{.arg data} must be a data.frame.");d<-as.data.frame(data,stringsAsFactors=FALSE)
    for(nm in c("psi","rwc","gs","E","VPD","Tleaf")){z<-get(nm);if(is.null(z))next;if(is.character(z)&&length(z)==1L&&z%in%names(d))d[[nm]]<-as.numeric(d[[z]])else if(length(z)==1L)d[[nm]]<-rep(as.numeric(z),nrow(d))else if(length(z)==nrow(d))d[[nm]]<-as.numeric(z)else cli::cli_abort("Invalid {.field {nm}} input.")}
  }
  comps<-intersect(c("psi","rwc","gs","E","VPD","Tleaf"),names(d))
  AgriWaterStatus(data=d,components=comps,metadata=list(created_at=.aps_timestamp(),
    note="Components remain separate; no universal water-stress index is invented."))
}

#' Quality control for water-relations data
#' @export
aps_water_qc <- function(x,action=c("flag","error")) {
  action<-match.arg(action)
  d<-if(S7::S7_inherits(x,AgriWaterPotential)||S7::S7_inherits(x,AgriPorometry)||S7::S7_inherits(x,AgriWaterStatus))x@data else if(is.data.frame(x))x else cli::cli_abort("Unsupported water-status object.")
  flags<-data.frame(row=seq_len(nrow(d)))
  if("psi_MPa"%in%names(d))flags$psi_positive<-is.finite(d$psi_MPa)&d$psi_MPa>0
  if("psi"%in%names(d))flags$psi_positive<-is.finite(d$psi)&d$psi>0
  if("rwc"%in%names(d))flags$rwc_outside_0_100<-is.finite(d$rwc)&(d$rwc<0|d$rwc>100)
  if("gs"%in%names(d))flags$gs_negative<-is.finite(d$gs)&d$gs<0
  if("E"%in%names(d))flags$E_negative<-is.finite(d$E)&d$E<0
  if("VPD"%in%names(d))flags$VPD_negative<-is.finite(d$VPD)&d$VPD<0
  if("excision_delay_s"%in%names(d))flags$excision_delay_negative<-is.finite(d$excision_delay_s)&d$excision_delay_s<0
  rc<-setdiff(names(flags),"row");if(!length(rc)){flags$no_rule_applied<-FALSE;rc<-"no_rule_applied"}
  flags$any_flag<-apply(flags[rc],1L,any);sm<-data.frame(rule=rc,n_flagged=vapply(rc,function(nm)sum(flags[[nm]],na.rm=TRUE),numeric(1)),stringsAsFactors=FALSE)
  if(action=="error"&&any(flags$any_flag))cli::cli_abort("Water-status quality-control flags were detected.")
  .aps_new_qc(d,flags,sm,list(timestamp=.aps_timestamp(),profile="water_relations",action=action))
}

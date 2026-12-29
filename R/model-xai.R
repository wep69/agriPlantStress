# Calibration, conformal prediction, explainability and model cards -------

#' Calibrate binary predicted probabilities
#'
#' @param model AgriModel classification model.
#' @param data Calibration data with true outcome.
#' @param method platt or isotonic.
#' @return AgriCalibration.
#' @export
aps_calibrate_probability <- function(model,data,method=c("platt","isotonic")) {
  S7::check_is_S7(model,AgriModel,arg="model");method<-match.arg(method)
  if(model@task!="classification")cli::cli_abort("Probability calibration requires classification model.")
  if(!model@outcome%in%names(data))cli::cli_abort("Calibration data lack the outcome column.")
  p<-aps_predict(model,data,"prob")[[model@levels[2]]]
  y<-as.integer(factor(data[[model@outcome]],levels=model@levels)==model@levels[2])
  if(anyNA(y)||length(unique(y))<2L)
    cli::cli_abort("Probability calibration requires both outcome classes in calibration data.")
  if(nrow(data)<20L)
    cli::cli_warn("Calibration set is small (n={nrow(data)}); calibrated probabilities will be unstable.")
  eps<-1e-8;p<-pmin(1-eps,pmax(eps,p))
  if(method=="platt") {
    fit<-stats::glm(y~qlogis(p),family=stats::binomial())
  } else {
    fit<-stats::isoreg(p,y)
  }
  AgriProbabilityCalibration(method=method,fit=fit,classes=model@levels,
                  metadata=list(created_at=.aps_timestamp(),n=nrow(data)))
}

#' Apply probability calibration
#' @export
aps_apply_calibration <- function(calibration,prob_positive) {
  S7::check_is_S7(calibration,AgriProbabilityCalibration,arg="calibration")
  p<-as.numeric(prob_positive);eps<-1e-8;p<-pmin(1-eps,pmax(eps,p))
  if(calibration@method=="platt")
    return(as.numeric(stats::predict(calibration@fit,
      newdata=data.frame(p=p),type="response")))
  # isoreg()$yf is already ordered by increasing x; pair it with sort(x),
  # aggregating tied x, so the map stays monotone non-decreasing.
  xs<-sort(calibration@fit$x); yf<-calibration@fit$yf
  ux<-unique(xs)
  uy<-vapply(ux,function(z)mean(yf[xs==z]),numeric(1))
  uy<-cummax(uy)
  stats::approx(ux,uy,xout=p,rule=2,ties="ordered")$y
}

#' Fit split conformal prediction
#'
#' @param model Trained AgriModel.
#' @param calibration_data Independent calibration set.
#' @param alpha Miscoverage level.
#' @param group Optional pre-declared Mondrian group: a column name in
#'   `calibration_data` or a vector with one value per calibration row.
#'   Quantiles are then calibrated within each group (group-conditional
#'   marginal guarantee, not pointwise conditional).
#' @param min_group Warn when a calibration group is smaller than this.
#' @return AgriConformal.
#' @export
aps_conformal <- function(model,calibration_data,alpha=.1,group=NULL,
                          min_group=10L) {
  S7::check_is_S7(model,AgriModel,arg="model")
  if(alpha<=0||alpha>=1)cli::cli_abort("{.arg alpha} must lie in (0,1).")
  n<-nrow(calibration_data)
  if(n<5L)cli::cli_abort("Calibration set is too small.")
  if(!model@outcome%in%names(calibration_data))
    cli::cli_abort("Calibration data lack the outcome column.")
  if(alpha<1/(n+1))
    cli::cli_warn("alpha={alpha} is below 1/(n+1)={signif(1/(n+1),3)} for n={n}; the conformal quantile is infinite (trivial interval/full set) to keep finite-sample coverage.")
  if(model@task=="regression") {
    pred<-aps_predict(model,calibration_data)
    scores<-abs(as.numeric(calibration_data[[model@outcome]])-pred)
    rank<-ceiling((n+1)*(1-alpha))
    q<-if(rank>n)Inf else sort(scores)[rank]
    classes<-character()
  } else {
    probs<-aps_predict(model,calibration_data,"prob")
    truth<-factor(calibration_data[[model@outcome]],levels=model@levels)
    py<-vapply(seq_len(n),function(i)probs[i,as.character(truth[i])],numeric(1))
    scores<-1-py
    rank<-ceiling((n+1)*(1-alpha))
    q<-if(rank>n)Inf else sort(scores)[rank]
    classes<-model@levels
  }
  group_quantiles<-NULL; group_col<-NULL
  if(!is.null(group)) {
    if(is.character(group)&&length(group)==1L&&group%in%names(calibration_data)) {
      group_col<-group; gv<-calibration_data[[group]]
    } else gv<-group
    if(length(gv)!=n||anyNA(gv))
      cli::cli_abort("{.arg group} must have one non-missing value per calibration row.")
    gv<-as.character(gv)
    group_quantiles<-do.call(rbind,lapply(sort(unique(gv)),function(g) {
      sc<-scores[gv==g]; ng<-length(sc); rk<-ceiling((ng+1)*(1-alpha))
      if(ng<min_group)
        cli::cli_warn("Mondrian group {.val {g}} has only n={ng} calibration rows (< min_group={min_group}); its quantile is coarse.")
      if(rk>ng)
        cli::cli_warn("alpha={alpha} is below 1/(n_g+1) for Mondrian group {.val {g}} (n_g={ng}); group quantile is infinite.")
      data.frame(group=g,n_calibration=ng,
                 quantile=if(rk>ng)Inf else sort(sc)[rk],
                 alpha_min_finite=1/(ng+1),stringsAsFactors=FALSE)
    })); rownames(group_quantiles)<-NULL
  }
  AgriConformal(task=model@task,alpha=as.double(alpha),scores=as.double(scores),
                quantile=as.double(q),classes=classes,
                group_quantiles=group_quantiles,
                metadata=list(created_at=.aps_timestamp(),n_calibration=n,
                              method=if(is.null(group))"split_conformal" else "mondrian_split_conformal",
                              guarantee=if(is.null(group))"marginal" else "marginal_within_predeclared_group",
                              group_column=group_col,
                              alpha_min_finite=1/(n+1)))
}

#' Generate conformal intervals or prediction sets
#' @export
aps_conformal_predict <- function(model,conformal,newdata,group=NULL,
                                  fallback=c("error","marginal")) {
  S7::check_is_S7(model,AgriModel,arg="model")
  S7::check_is_S7(conformal,AgriConformal,arg="conformal")
  fallback<-match.arg(fallback)
  if(model@task!=conformal@task)cli::cli_abort("Model/conformal task mismatch.")
  q<-rep(conformal@quantile,nrow(newdata)); gv<-NULL
  if(!is.null(conformal@group_quantiles)) {
    if(is.null(group)) group<-conformal@metadata$group_column
    if(is.character(group)&&length(group)==1L&&group%in%names(newdata))
      gv<-as.character(newdata[[group]]) else gv<-as.character(group)
    if(length(gv)!=nrow(newdata)||anyNA(gv))
      cli::cli_abort("Mondrian conformal prediction requires one non-missing group per new row.")
    gq<-conformal@group_quantiles
    unseen<-setdiff(unique(gv),gq$group)
    if(length(unseen)&&fallback=="error")
      cli::cli_abort("Unseen Mondrian group(s): {paste(unseen,collapse=', ')}. Recalibrate or declare fallback='marginal'.")
    if(length(unseen))
      cli::cli_warn("Unseen Mondrian group(s) use the marginal quantile (declared fallback): {paste(unseen,collapse=', ')}.")
    q<-gq$quantile[match(gv,gq$group)]; q[is.na(q)]<-conformal@quantile
  }
  if(model@task=="regression") {
    p<-aps_predict(model,newdata)
    out<-data.frame(prediction=p,lower=p-q,upper=p+q)
    if(!is.null(gv))out$group<-gv
    return(out)
  }
  probs<-aps_predict(model,newdata,"prob")
  cutoff<-1-q
  # Build the membership matrix directly instead of round-tripping through
  # "|"-joined strings. An empty prediction set is a legitimate outcome and used
  # to crash the string path: paste(character(0), collapse = "|") gives "", and
  # strsplit("", "|") returns character(0), whose first element is NA.
  memb<-!is.na(probs)&probs>=matrix(cutoff,nrow(probs),ncol(probs))
  sets<-apply(memb,1,function(z)paste(names(z)[z],collapse="|"))
  data.frame(predicted=aps_predict(model,newdata,"class"),
             set=sets,set_size=as.integer(rowSums(memb)),
             stringsAsFactors=FALSE)
}

#' Permutation importance and partial dependence
#'
#' @param model AgriModel.
#' @param data Assessment data.
#' @param metric Optional metric.
#' @param variables Variables for partial dependence.
#' @param grid_points Number of PD grid points.
#' @param repeats Permutation repeats.
#' @param seed Seed.
#' @return AgriExplanation.
#' @export
aps_explain <- function(model,data,metric=NULL,variables=NULL,
                        grid_points=20,repeats=5,seed=123) {
  S7::check_is_S7(model,AgriModel,arg="model")
  if(is.null(metric))metric<-if(model@task=="regression")"rmse"else"balanced_accuracy"
  truth<-data[[model@outcome]]
  basepred<-aps_predict(model,data,type=if(model@task=="classification")"class"else"response")
  base<-.aps_metric(truth,basepred,model@task,metric)
  .restore_rng<-.aps_seed_guard(seed);on.exit(.restore_rng(),add=TRUE);imp<-list();k<-0L
  for(v in model@predictors) {
    vals<-numeric(repeats)
    for(r in seq_len(repeats)) {
      dd<-data;dd[[v]]<-sample(dd[[v]])
      pr<-aps_predict(model,dd,type=if(model@task=="classification")"class"else"response")
      sc<-.aps_metric(truth,pr,model@task,metric)
      vals[r]<-if(metric%in%c("rmse","mae"))sc-base else base-sc
    }
    k<-k+1L
    imp[[k]]<-data.frame(variable=v,importance=mean(vals),sd=stats::sd(vals))
  }
  imp<-do.call(rbind,imp);rownames(imp)<-NULL
  if(is.null(variables))variables<-head(imp$variable[order(-imp$importance)],min(3,nrow(imp)))
  pd<-list();k<-0L
  for(v in variables) {
    grid<-seq(min(data[[v]],na.rm=TRUE),max(data[[v]],na.rm=TRUE),length.out=grid_points)
    for(g in grid) {
      dd<-data;dd[[v]]<-g
      if(model@task=="regression")val<-mean(aps_predict(model,dd))
      else val<-mean(aps_predict(model,dd,"prob")[[model@levels[2]]])
      k<-k+1L;pd[[k]]<-data.frame(variable=v,value=g,prediction=val)
    }
  }
  pd<-if(length(pd))do.call(rbind,pd)else data.frame()
  AgriExplanation(importance=imp,partial_dependence=pd,
                  metadata=list(created_at=.aps_timestamp(),metric=metric,repeats=repeats,
                                warning="Permutation importance is association with predictive performance, not causation."))
}

#' Create a model card
#'
#' @param model AgriModel.
#' @param split Optional AgriSplit.
#' @param evaluation Optional evaluation table.
#' @param intended_use Intended use statement.
#' @param limitations Character limitations.
#' @param training_data Description.
#' @return AgriModelCard.
#' @export
aps_model_card <- function(model,split=NULL,evaluation=NULL,
                           intended_use="research and teaching",
                           limitations=character(),
                           training_data="user supplied") {
  S7::check_is_S7(model,AgriModel,arg="model")
  spl<-if(is.null(split))"not recorded"else split@method
  evaltxt<-if(is.null(evaluation))"not supplied"else paste(evaluation$metric,signif(evaluation$value,4),collapse="; ")
  card<-list(
    package_version=.aps_pkg_version(),task=model@task,engine=model@engine,
    outcome=model@outcome,predictors=model@predictors,
    intended_use=intended_use,training_data=training_data,
    split_strategy=spl,evaluation=evaltxt,
    limitations=limitations,
    scientific_warning=paste(
      "Predictive discrimination does not establish stress mechanism, nutrient",
      "causality or fertilizer response. External/site/time validation is required",
      "before deployment."
    )
  )
  tab<-data.frame(field=names(card),
                  value=vapply(card,function(z)paste(z,collapse=", "),character(1)),
                  stringsAsFactors=FALSE)
  AgriModelCard(card=card,table=tab,metadata=list(created_at=.aps_timestamp()))
}

#' Write a model card to Markdown
#' @export
aps_write_model_card <- function(x,path) {
  S7::check_is_S7(x,AgriModelCard,arg="x")
  lines<-c("# agriPlantStress model card","",
           unlist(lapply(seq_len(nrow(x@table)),function(i)
             c(paste0("## ",x@table$field[i]),"",x@table$value[i],""))))
  writeLines(lines,path,useBytes=TRUE);invisible(path)
}

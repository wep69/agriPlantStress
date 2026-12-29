# Predictive modelling ---------------------------------------------------

.aps_model_frame <- function(data,outcome,predictors,task) {
  .aps_has_cols(data,c(outcome,predictors))
  d<-data[c(outcome,predictors)]
  if(any(!stats::complete.cases(d)))
    cli::cli_abort("Training data contain missing outcome/predictor values; preprocess explicitly.")
  for(p in predictors) {
    if(!is.numeric(d[[p]]))cli::cli_abort("Version 0.9.0 internal engines require numeric predictor {.val {p}}.")
  }
  if(task=="regression")d[[outcome]]<-as.numeric(d[[outcome]])
  else d[[outcome]]<-factor(d[[outcome]])
  d
}

.aps_standardize_fit <- function(d,predictors) {
  mu<-vapply(d[predictors],mean,numeric(1))
  sdv<-vapply(d[predictors],stats::sd,numeric(1));sdv[!is.finite(sdv)|sdv==0]<-1
  list(center=mu,scale=sdv)
}
.aps_standardize_apply <- function(d,predictors,prep) {
  out<-d
  for(p in predictors)out[[p]]<-(as.numeric(out[[p]])-prep$center[[p]])/prep$scale[[p]]
  out
}

#' Train a predictive model
#'
#' @param data Training data.
#' @param outcome Outcome column.
#' @param predictors Numeric predictor columns.
#' @param task regression or classification.
#' @param engine lm, glm, ranger, xgboost, or torch.
#' @param standardize Standardize predictors.
#' @param params Engine parameters.
#' @param seed Seed.
#' @return AgriModel.
#' @export
aps_train <- function(data,outcome,predictors,
                      task=c("classification","regression"),
                      engine=NULL,standardize=TRUE,params=list(),seed=123) {
  task<-match.arg(task)
  if(is.null(engine))engine<-if(task=="regression")"lm"else"glm"
  engine<-match.arg(engine,c("lm","glm","ranger","xgboost","torch"))
  allowed_params<-switch(engine,
    lm=character(),glm=character(),
    ranger=c("num.trees","mtry","min.node.size"),
    xgboost=c("nrounds","max_depth","eta"),
    torch=c("hidden","epochs","lr","dropout"))
  unknown<-setdiff(names(params),allowed_params)
  if(length(unknown))
    cli::cli_abort("Unknown parameter(s) for engine {.val {engine}}: {paste(unknown,collapse=', ')}.")
  d<-.aps_model_frame(data,outcome,predictors,task)
  prep<-if(isTRUE(standardize)).aps_standardize_fit(d,predictors)else list(center=NULL,scale=NULL)
  dd<-if(isTRUE(standardize)).aps_standardize_apply(d,predictors,prep)else d
  form<-stats::reformulate(predictors,response=outcome)
  .restore_rng<-.aps_seed_guard(seed);on.exit(.restore_rng(),add=TRUE);fit<-NULL;lev<-character()

  if(engine=="lm") {
    if(task!="regression")cli::cli_abort("Engine 'lm' supports regression only.")
    fit<-stats::lm(form,data=dd)
  } else if(engine=="glm") {
    if(task!="classification")cli::cli_abort("Engine 'glm' supports classification only.")
    lev<-levels(dd[[outcome]])
    if(length(lev)!=2L)cli::cli_abort("Internal glm engine supports binary classification only.")
    # second factor level is positive class
    yy<-as.integer(dd[[outcome]]==lev[2])
    gd<-dd;gd$.aps_y<-yy
    fit<-stats::glm(stats::reformulate(predictors,response=".aps_y"),
                    data=gd,family=stats::binomial())
  } else if(engine=="ranger") {
    if(!requireNamespace("ranger",quietly=TRUE))cli::cli_abort("Optional package {.pkg ranger} is required.")
    fit<-ranger::ranger(form,data=dd,probability=task=="classification",
                        num.trees=params$num.trees %||% 500,
                        mtry=params$mtry %||% max(1,floor(sqrt(length(predictors)))),
                        min.node.size=params$min.node.size %||% if(task=="classification")1 else 5,
                        seed=seed)
    if(task=="classification")lev<-levels(dd[[outcome]])
  } else if(engine=="xgboost") {
    if(!requireNamespace("xgboost",quietly=TRUE))cli::cli_abort("Optional package {.pkg xgboost} is required.")
    X<-as.matrix(dd[predictors])
    if(task=="regression") {
      y<-as.numeric(dd[[outcome]])
      fit<-xgboost::xgboost(data=X,label=y,nrounds=params$nrounds %||% 100,
                           objective="reg:squarederror",max_depth=params$max_depth %||% 6,
                           eta=params$eta %||% .1,verbose=0)
    } else {
      lev<-levels(dd[[outcome]])
      if(length(lev)!=2L)cli::cli_abort("xgboost adapter currently supports binary classification.")
      y<-as.integer(dd[[outcome]]==lev[2])
      fit<-xgboost::xgboost(data=X,label=y,nrounds=params$nrounds %||% 100,
                           objective="binary:logistic",max_depth=params$max_depth %||% 6,
                           eta=params$eta %||% .1,verbose=0)
    }
  } else {
    if(!requireNamespace("torch",quietly=TRUE))cli::cli_abort("Optional package {.pkg torch} is required.")
    X<-torch::torch_tensor(as.matrix(dd[predictors]),dtype=torch::torch_float())
    hidden<-as.integer(params$hidden %||% 32L);epochs<-as.integer(params$epochs %||% 100L)
    lr<-as.numeric(params$lr %||% .01)
    net<-torch::nn_sequential(
      torch::nn_linear(length(predictors),hidden),
      torch::nn_relu(),
      torch::nn_dropout(params$dropout %||% 0),
      torch::nn_linear(hidden,1)
    )
    opt<-torch::optim_adam(net$parameters,lr=lr)
    if(task=="regression") {
      y<-torch::torch_tensor(matrix(as.numeric(dd[[outcome]]),ncol=1),dtype=torch::torch_float())
      lossfun<-torch::nn_mse_loss()
    } else {
      lev<-levels(dd[[outcome]])
      if(length(lev)!=2L)cli::cli_abort("torch adapter currently supports binary classification.")
      y<-torch::torch_tensor(matrix(as.numeric(dd[[outcome]]==lev[2]),ncol=1),dtype=torch::torch_float())
      lossfun<-torch::nn_bce_with_logits_loss()
    }
    net$train()
    for(ep in seq_len(epochs)) {
      opt$zero_grad();pred<-net(X);loss<-lossfun(pred,y);loss$backward();opt$step()
    }
    fit<-net
  }

  AgriModel(
    fit=fit,task=task,engine=engine,outcome=outcome,predictors=predictors,levels=lev,
    training_summary=data.frame(n=nrow(d),p=length(predictors),stringsAsFactors=FALSE),
    preprocessing=list(standardize=isTRUE(standardize),center=prep$center,scale=prep$scale),
    resampling=list(),provenance=.aps_provenance(source="aps_train"),
    metadata=list(created_at=.aps_timestamp(),seed=seed,params=params,
                  warning="Training performance is not external validation.")
  )
}

#' Predict from an AgriModel
#'
#' @param object AgriModel.
#' @param newdata New data.
#' @param type response, class, or prob.
#' @return Numeric/factor/data frame.
#' @export
# Base-R probability helper and canonical prediction implementation
.aps_prob_df <- function(p,levels) {
  z<-data.frame(1-p,p,check.names=FALSE);names(z)<-levels;z
}

# overwrite prediction for base compatibility
aps_predict <- function(object,newdata,type=c("response","class","prob")) {
  S7::check_is_S7(object,AgriModel,arg="object");type<-match.arg(type)
  .aps_has_cols(newdata,object@predictors);d<-newdata
  if(isTRUE(object@preprocessing$standardize))
    d<-.aps_standardize_apply(d,object@predictors,object@preprocessing)
  eng<-object@engine;task<-object@task
  if(eng=="lm")return(as.numeric(stats::predict(object@fit,newdata=d)))
  if(eng=="glm")p<-as.numeric(stats::predict(object@fit,newdata=d,type="response"))
  else if(eng=="ranger") {
    pr<-predict(object@fit,data=d)$predictions
    if(task=="regression")return(as.numeric(pr))
    p<-as.numeric(pr[,object@levels[2]])
  } else if(eng=="xgboost") {
    p<-as.numeric(stats::predict(object@fit,as.matrix(d[object@predictors])))
    if(task=="regression")return(p)
  } else {
    object@fit$eval()
    X<-torch::torch_tensor(as.matrix(d[object@predictors]),dtype=torch::torch_float())
    raw<-as.numeric(as.array(object@fit(X)))
    if(task=="regression")return(raw)
    p<-1/(1+exp(-raw))
  }
  if(task=="classification") {
    if(type=="prob")return(.aps_prob_df(p,object@levels))
    return(factor(ifelse(p>=.5,object@levels[2],object@levels[1]),levels=object@levels))
  }
  p
}

.aps_metric <- function(truth,pred,task,metric) {
  if(task=="regression") {
    if(metric=="rmse")return(sqrt(mean((as.numeric(truth)-as.numeric(pred))^2)))
    if(metric=="mae")return(mean(abs(as.numeric(truth)-as.numeric(pred))))
    if(metric=="rsq")return(stats::cor(as.numeric(truth),as.numeric(pred))^2)
  } else {
    truth<-factor(truth);pred<-factor(pred,levels=levels(truth))
    if(metric=="accuracy")return(mean(truth==pred))
    if(metric=="balanced_accuracy") {
      cm<-table(truth,pred)
      rec<-diag(cm)/rowSums(cm);return(mean(rec,na.rm=TRUE))
    }
  }
  cli::cli_abort("Unsupported metric.")
}

#' Evaluate an AgriModel
#' @export
aps_evaluate <- function(model,data,metric=NULL) {
  S7::check_is_S7(model,AgriModel,arg="model")
  if(is.null(metric))metric<-if(model@task=="regression")c("rmse","mae","rsq")else c("accuracy","balanced_accuracy")
  truth<-data[[model@outcome]]
  pred<-aps_predict(model,data,type=if(model@task=="classification")"class"else"response")
  data.frame(metric=metric,value=vapply(metric,function(m).aps_metric(truth,pred,model@task,m),numeric(1)))
}

#' Grid tuning with grouped folds
#' @export
aps_tune <- function(data,outcome,predictors,task=c("classification","regression"),
                     engine,grid,folds=NULL,id_cols=NULL,time_col=NULL,
                     metric=NULL,seed=123) {
  task<-match.arg(task)
  if(!is.data.frame(grid)||!nrow(grid))cli::cli_abort("{.arg grid} must be a non-empty data.frame.")
  if(is.null(metric))metric<-if(task=="regression")"rmse"else"balanced_accuracy"
  if(is.null(folds))folds<-aps_folds(data,v=5,id_cols=id_cols,time_col=time_col,seed=seed)
  if(!is.data.frame(folds)||!all(c("row","fold")%in%names(folds)))
    cli::cli_abort("{.arg folds} must be a data.frame with row and fold columns.")
  if(nrow(folds)!=nrow(data)||anyDuplicated(folds$row)||
     !setequal(folds$row,seq_len(nrow(data))))
    cli::cli_abort("{.arg folds} must assign each data row exactly once (row = 1..nrow(data)).")
  folds<-folds[order(folds$row),,drop=FALSE]
  if(length(setdiff(unique(folds$fold),0L))<2L)
    cli::cli_abort("{.arg folds} must contain at least two validation folds.")
  results<-list();k<-0L
  for(g in seq_len(nrow(grid))) {
    vals<-numeric()
    for(f in sort(setdiff(unique(folds$fold),0L))) {
      # fold 0 = embargo/excluded: never in training or validation
      tr<-data[folds$fold!=f&folds$fold!=0L,,drop=FALSE];va<-data[folds$fold==f,,drop=FALSE]
      if(!nrow(tr)||!nrow(va))cli::cli_abort("Fold {f} has empty training or validation rows.")
      m<-aps_train(tr,outcome,predictors,task,engine,params=as.list(grid[g,,drop=FALSE]),seed=seed+g+f)
      p<-aps_predict(m,va,type=if(task=="classification")"class"else"response")
      vals<-c(vals,.aps_metric(va[[outcome]],p,task,metric))
    }
    k<-k+1L
    results[[k]]<-cbind(grid[g,,drop=FALSE],
                        data.frame(mean_metric=mean(vals),sd_metric=stats::sd(vals),
                                   stringsAsFactors=FALSE))
  }
  res<-do.call(rbind,results);rownames(res)<-NULL
  best_i<-if(metric%in%c("rmse","mae"))which.min(res$mean_metric)else which.max(res$mean_metric)
  AgriTuning(results=res,best=res[best_i,,drop=FALSE],outer_results=data.frame(),
             metric=metric,task=task,metadata=list(created_at=.aps_timestamp(),seed=seed))
}

#' Nested cross-validation tuning
#' @export
aps_nested_tune <- function(data,outcome,predictors,task=c("classification","regression"),
                            engine,grid,outer_v=5,inner_v=4,id_cols=NULL,time_col=NULL,
                            metric=NULL,seed=123) {
  task<-match.arg(task)
  if(is.null(metric))metric<-if(task=="regression")"rmse"else"balanced_accuracy"
  outer<-aps_folds(data,v=outer_v,id_cols=id_cols,time_col=time_col,seed=seed)
  all_outer<-list();all_inner<-list()
  for(f in sort(unique(outer$fold))) {
    tr<-data[outer$fold!=f,,drop=FALSE];te<-data[outer$fold==f,,drop=FALSE]
    inner<-aps_folds(tr,v=inner_v,id_cols=id_cols,time_col=time_col,seed=seed+f)
    tu<-aps_tune(tr,outcome,predictors,task,engine,grid,inner,id_cols,time_col,metric,seed+100*f)
    pars<-as.list(tu@best[setdiff(names(tu@best),c("mean_metric","sd_metric")),drop=FALSE])
    mod<-aps_train(tr,outcome,predictors,task,engine,params=pars,seed=seed+1000*f)
    pr<-aps_predict(mod,te,type=if(task=="classification")"class"else"response")
    sc<-.aps_metric(te[[outcome]],pr,task,metric)
    all_outer[[f]]<-data.frame(outer_fold=f,metric=metric,value=sc,n_test=nrow(te))
    z<-tu@results;z$outer_fold<-f;all_inner[[f]]<-z
  }
  or<-do.call(rbind,all_outer);inn<-do.call(rbind,all_inner)
  # overall best by frequency/mean inner metric
  param_cols<-setdiff(names(grid),character())
  sig<-interaction(inn[param_cols],drop=TRUE,lex.order=TRUE)
  summ<-aggregate(inn$mean_metric,list(signature=sig),mean)
  chosen<-if(metric%in%c("rmse","mae"))which.min(summ$x)else which.max(summ$x)
  target<-as.character(summ$signature[chosen])
  bestrow<-inn[as.character(sig)==target,param_cols,drop=FALSE][1,,drop=FALSE]
  AgriTuning(results=inn,best=bestrow,outer_results=or,metric=metric,task=task,
             metadata=list(created_at=.aps_timestamp(),outer_v=outer_v,inner_v=inner_v,
                           id_cols=id_cols,time_col=time_col,seed=seed))
}

#' Fit separate classification and severity models with shared predictors
#' @export
aps_multitask <- function(data,stress_outcome,severity_outcome,predictors,
                          class_engine="glm",severity_engine="lm",
                          class_params=list(),severity_params=list(),seed=123) {
  cm<-aps_train(data,stress_outcome,predictors,"classification",class_engine,
                params=class_params,seed=seed)
  sm<-aps_train(data,severity_outcome,predictors,"regression",severity_engine,
                params=severity_params,seed=seed+1)
  AgriMultiTask(classification=cm,severity=sm,shared_predictors=predictors,
                metadata=list(created_at=.aps_timestamp(),
                              note="Separate heads share predictors but not fitted parameters."))
}

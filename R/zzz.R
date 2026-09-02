.onLoad <- function(libname, pkgname) {
  S7::methods_register()

  # S7 objects carry a namespaced class string, for example
  # c("agriPlantStress::AgriMeasurement", "S7_object"). The S3 methods declared
  # in NAMESPACE ("as.data.frame.AgriMeasurement") therefore are never reached
  # by UseMethod(), because the class attribute does not contain the bare class
  # name. Register the fully qualified S3 methods explicitly so that
  # as.data.frame() works on the S7 objects returned by this package.
  ns <- asNamespace(pkgname)
  registerS3method(
    "as.data.frame", "agriPlantStress::AgriPlantData",
    get("as.data.frame.AgriPlantData", envir = ns),
    envir = ns
  )
  registerS3method(
    "as.data.frame", "agriPlantStress::AgriMeasurement",
    get("as.data.frame.AgriMeasurement", envir = ns),
    envir = ns
  )
  invisible(NULL)
}

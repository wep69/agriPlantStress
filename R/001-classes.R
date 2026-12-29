# S7 scientific classes ---------------------------------------------------

AgriPlantDesign <- S7::new_class(
  "AgriPlantDesign",
  package = "agriPlantStress",
  properties = list(
    type = S7::class_character,
    treatments = S7::class_character,
    blocks = S7::class_any,
    subjects = S7::class_any,
    time = S7::class_any,
    hierarchy = S7::class_list,
    experimental_unit = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@type) != 1L || !nzchar(self@type)) {
      issues <- c(issues, "@type must be one non-empty value")
    }
    if (!length(self@treatments)) {
      issues <- c(issues, "@treatments must contain at least one treatment")
    }
    if (length(self@experimental_unit) != 1L || !nzchar(self@experimental_unit)) {
      issues <- c(issues, "@experimental_unit must identify the independent experimental unit")
    }
    if (self@type %in% c("repeated_measures", "longitudinal") && is.null(self@subjects)) {
      issues <- c(issues, "@subjects is required for repeated-measures or longitudinal designs")
    }
    if (length(issues)) issues else NULL
  }
)

AgriInstrument <- S7::new_class(
  "AgriInstrument",
  package = "agriPlantStress",
  properties = list(
    type = S7::class_character,
    profile = S7::class_character,
    manufacturer = S7::class_character,
    model = S7::class_character,
    serial = S7::class_character,
    firmware = S7::class_character,
    calibration_date = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@type) != 1L || !self@type %in% .aps_profiles_data()$instrument_type) {
      issues <- c(issues, "@type is not a registered instrument type")
    }
    if (length(self@profile) != 1L || !self@profile %in% .aps_profiles_data()$profile) {
      issues <- c(issues, "@profile is not a registered instrument profile")
    }
    if (length(issues)) issues else NULL
  }
)

AgriProtocol <- S7::new_class(
  "AgriProtocol",
  package = "agriPlantStress",
  properties = list(
    instrument = S7::class_any,
    protocol_id = S7::class_character,
    settings = S7::class_list,
    adaptation = S7::class_any,
    operator = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!S7::S7_inherits(self@instrument, AgriInstrument)) {
      issues <- c(issues, "@instrument must be an AgriInstrument")
    }
    if (length(self@protocol_id) != 1L || !nzchar(self@protocol_id)) {
      issues <- c(issues, "@protocol_id must be one non-empty identifier")
    }
    if (length(issues)) issues else NULL
  }
)

AgriCalibration <- S7::new_class(
  "AgriCalibration",
  package = "agriPlantStress",
  properties = list(
    instrument = S7::class_any,
    date = S7::class_any,
    method = S7::class_character,
    reference = S7::class_any,
    coefficients = S7::class_any,
    pass = S7::class_logical,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!S7::S7_inherits(self@instrument, AgriInstrument)) {
      issues <- c(issues, "@instrument must be an AgriInstrument")
    }
    if (length(self@method) != 1L || !nzchar(self@method)) {
      issues <- c(issues, "@method must be one non-empty value")
    }
    if (length(self@pass) != 1L) {
      issues <- c(issues, "@pass must be TRUE, FALSE, or NA")
    }
    if (length(issues)) issues else NULL
  }
)

AgriMeasurement <- S7::new_class(
  "AgriMeasurement",
  package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    instrument = S7::class_any,
    protocol = S7::class_any,
    unit = S7::class_any,
    timestamp = S7::class_any,
    subject_id = S7::class_any,
    derived = S7::class_logical,
    provenance = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (!S7::S7_inherits(self@instrument, AgriInstrument)) {
      issues <- c(issues, "@instrument must be an AgriInstrument")
    }
    if (!S7::S7_inherits(self@protocol, AgriProtocol)) {
      issues <- c(issues, "@protocol must be an AgriProtocol")
    }
    if (length(self@derived) != 1L || is.na(self@derived)) {
      issues <- c(issues, "@derived must be TRUE or FALSE")
    }
    if (length(issues)) issues else NULL
  }
)

AgriPlantData <- S7::new_class(
  "AgriPlantData",
  package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    design = S7::class_any,
    instruments = S7::class_list,
    units = S7::class_list,
    provenance = S7::class_list,
    key = S7::class_character
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (!is.null(self@design) && !S7::S7_inherits(self@design, AgriPlantDesign)) {
      issues <- c(issues, "@design must be NULL or an AgriPlantDesign")
    }
    if (length(self@key)) {
      missing <- setdiff(self@key, names(self@data))
      if (length(missing)) {
        issues <- c(issues, paste0("@key columns not found: ", paste(missing, collapse = ", ")))
      } else if (!.aps_is_unique_key(self@data, self@key)) {
        issues <- c(issues, "@key does not uniquely identify observations")
      }
    }
    if (!is.null(self@design) && S7::S7_inherits(self@design, AgriPlantDesign)) {
      eu <- self@design@experimental_unit
      if (!eu %in% names(self@data)) {
        issues <- c(issues, paste0("experimental-unit column not found: ", eu))
      }
    }
    if (length(issues)) issues else NULL
  }
)

AgriPlantPlan <- S7::new_class(
  "AgriPlantPlan",
  package = "agriPlantStress",
  properties = list(
    question = S7::class_character,
    outcomes = S7::class_character,
    predictors = S7::class_character,
    design = S7::class_any,
    instruments = S7::class_list,
    analysis = S7::class_any,
    notes = S7::class_character
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@question) != 1L || !nzchar(self@question)) {
      issues <- c(issues, "@question must contain one scientific question")
    }
    if (!length(self@outcomes)) issues <- c(issues, "@outcomes must not be empty")
    if (!S7::S7_inherits(self@design, AgriPlantDesign)) {
      issues <- c(issues, "@design must be an AgriPlantDesign")
    }
    if (length(issues)) issues else NULL
  }
)


# Version 0.2.0 physiological classes -------------------------------------

AgriChlorophyll <- S7::new_class(
  "AgriChlorophyll",
  package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    index_type = S7::class_character,
    value_columns = S7::class_character,
    instrument = S7::class_any,
    protocol = S7::class_any,
    reference = S7::class_any,
    derived = S7::class_logical,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    allowed <- c("SPAD", "CCI", "ICF", "ICF_total", "ICF_a", "ICF_b", "custom")
    if (length(self@index_type) < 1L || any(!self@index_type %in% allowed)) {
      issues <- c(issues, "@index_type contains unsupported chlorophyll-index labels")
    }
    if (!length(self@value_columns) ||
        any(!self@value_columns %in% names(self@data))) {
      issues <- c(issues, "@value_columns must identify columns in @data")
    }
    if (!is.null(self@instrument) &&
        !S7::S7_inherits(self@instrument, AgriInstrument)) {
      issues <- c(issues, "@instrument must be NULL or an AgriInstrument")
    }
    if (!is.null(self@protocol) &&
        !S7::S7_inherits(self@protocol, AgriProtocol)) {
      issues <- c(issues, "@protocol must be NULL or an AgriProtocol")
    }
    if (length(self@derived) != 1L || is.na(self@derived)) {
      issues <- c(issues, "@derived must be TRUE or FALSE")
    }
    if (length(issues)) issues else NULL
  }
)

AgriPAM <- S7::new_class(
  "AgriPAM",
  package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    instrument = S7::class_any,
    protocol = S7::class_any,
    assumptions = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    needed <- c("Fo", "Fm")
    missing <- setdiff(needed, names(self@data))
    if (length(missing)) {
      issues <- c(issues, paste0("PAM data are missing: ", paste(missing, collapse = ", ")))
    }
    if (!is.null(self@instrument) &&
        (!S7::S7_inherits(self@instrument, AgriInstrument) ||
         self@instrument@type != "pam_fluorometer")) {
      issues <- c(issues, "@instrument must be NULL or a pam_fluorometer AgriInstrument")
    }
    if (!is.null(self@protocol) &&
        !S7::S7_inherits(self@protocol, AgriProtocol)) {
      issues <- c(issues, "@protocol must be NULL or an AgriProtocol")
    }
    if (length(issues)) issues else NULL
  }
)

AgriLightCurve <- S7::new_class(
  "AgriLightCurve",
  package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    fits = S7::class_list,
    model = S7::class_character,
    group = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (length(self@model) != 1L || !self@model %in% c("webb", "descriptive")) {
      issues <- c(issues, "@model must be 'webb' or 'descriptive'")
    }
    if (length(issues)) issues else NULL
  }
)

AgriCalibrationModel <- S7::new_class(
  "AgriCalibrationModel",
  package = "agriPlantStress",
  properties = list(
    fit = S7::class_any,
    method = S7::class_character,
    index_column = S7::class_character,
    response_name = S7::class_character,
    response_unit = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@method) != 1L ||
        !self@method %in% c("linear", "quadratic")) {
      issues <- c(issues, "@method must be 'linear' or 'quadratic'")
    }
    if (length(self@index_column) != 1L || !nzchar(self@index_column)) {
      issues <- c(issues, "@index_column must identify the optical index")
    }
    if (length(issues)) issues else NULL
  }
)


# Version 0.3.0 OJIP / JIP-test classes ----------------------------------

AgriOJIP <- S7::new_class(
  "AgriOJIP",
  package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    id = S7::class_character,
    time = S7::class_character,
    fluorescence = S7::class_character,
    treatment = S7::class_character,
    instrument = S7::class_any,
    protocol = S7::class_any,
    time_unit = S7::class_character,
    step_definition = S7::class_list,
    provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    for (z in c(self@id,self@time,self@fluorescence)) {
      if (length(z) != 1L || !z %in% names(self@data)) {
        issues <- c(issues, "@id, @time and @fluorescence must each name one data column")
      }
    }
    if (length(self@treatment) &&
        (length(self@treatment) != 1L || !self@treatment %in% names(self@data))) {
      issues <- c(issues, "@treatment must be empty or name one data column")
    }
    if (length(self@time_unit) != 1L ||
        !self@time_unit %in% c("us","ms","s")) {
      issues <- c(issues, "@time_unit must be 'us', 'ms', or 's'")
    }
    if (!is.null(self@instrument) &&
        (!S7::S7_inherits(self@instrument, AgriInstrument) ||
         self@instrument@type != "ojip_fluorometer")) {
      issues <- c(issues, "@instrument must be NULL or an ojip_fluorometer AgriInstrument")
    }
    if (!is.null(self@protocol) &&
        !S7::S7_inherits(self@protocol, AgriProtocol)) {
      issues <- c(issues, "@protocol must be NULL or AgriProtocol")
    }
    if (length(issues)) issues else NULL
  }
)

AgriJIP <- S7::new_class(
  "AgriJIP",
  package = "agriPlantStress",
  properties = list(
    parameters = S7::class_any,
    summary = S7::class_any,
    source_hash = S7::class_character,
    method = S7::class_character,
    step_definition = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@parameters)) issues <- c(issues, "@parameters must be a data.frame")
    if (!is.data.frame(self@summary)) issues <- c(issues, "@summary must be a data.frame")
    if (length(self@source_hash) != 1L || !nzchar(self@source_hash)) {
      issues <- c(issues, "@source_hash must identify the source trace table")
    }
    if (length(self@method) != 1L ||
        !self@method %in% c("strasser2004","summary")) {
      issues <- c(issues, "@method is unsupported")
    }
    if (length(issues)) issues else NULL
  }
)


# Version 0.4.0 gas exchange and water-relations classes -----------------

AgriGasExchange <- S7::new_class(
  "AgriGasExchange", package = "agriPlantStress",
  properties = list(
    data = S7::class_any, instrument = S7::class_any,
    protocol = S7::class_any, variables = S7::class_list,
    units = S7::class_list, direct_variables = S7::class_character,
    derived_variables = S7::class_character, provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (!all(c("A","gs","E","Ci") %in% names(self@data)))
      issues <- c(issues, "@data must contain canonical A, gs, E, and Ci columns")
    if (!is.null(self@instrument) &&
        (!S7::S7_inherits(self@instrument, AgriInstrument) ||
         self@instrument@type != "irga"))
      issues <- c(issues, "@instrument must be NULL or an IRGA AgriInstrument")
    if (!is.null(self@protocol) && !S7::S7_inherits(self@protocol, AgriProtocol))
      issues <- c(issues, "@protocol must be NULL or AgriProtocol")
    if (length(issues)) issues else NULL
  }
)

AgriACi <- S7::new_class(
  "AgriACi", package = "agriPlantStress",
  properties = list(
    parameters = S7::class_any, fits = S7::class_list,
    backend = S7::class_character, group = S7::class_character,
    data = S7::class_any, metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@parameters)) issues <- c(issues, "@parameters must be a data.frame")
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (length(self@backend) != 1L ||
        !self@backend %in% c("descriptive","plantecophys","photosynthesis"))
      issues <- c(issues, "@backend is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriLightResponse <- S7::new_class(
  "AgriLightResponse", package = "agriPlantStress",
  properties = list(
    parameters = S7::class_any, fits = S7::class_list,
    backend = S7::class_character, group = S7::class_character,
    data = S7::class_any, metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@parameters)) issues <- c(issues, "@parameters must be a data.frame")
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (length(self@backend) != 1L ||
        !self@backend %in% c("internal","photosynthesis"))
      issues <- c(issues, "@backend is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriPorometry <- S7::new_class(
  "AgriPorometry", package = "agriPlantStress",
  properties = list(
    data = S7::class_any, instrument = S7::class_any,
    protocol = S7::class_any, conductance_column = S7::class_character,
    units = S7::class_character, provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (length(self@conductance_column) != 1L ||
        !self@conductance_column %in% names(self@data))
      issues <- c(issues, "@conductance_column must name one data column")
    if (!is.null(self@instrument) &&
        (!S7::S7_inherits(self@instrument, AgriInstrument) ||
         self@instrument@type != "porometer"))
      issues <- c(issues, "@instrument must be NULL or a porometer AgriInstrument")
    if (length(issues)) issues else NULL
  }
)

AgriWaterPotential <- S7::new_class(
  "AgriWaterPotential", package = "agriPlantStress",
  properties = list(
    data = S7::class_any, instrument = S7::class_any,
    protocol = S7::class_any, psi_column = S7::class_character,
    tissue = S7::class_character, sign_convention = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (length(self@psi_column) != 1L || !self@psi_column %in% names(self@data))
      issues <- c(issues, "@psi_column must name one data column")
    if (length(self@tissue) != 1L || !self@tissue %in% c("leaf","stem"))
      issues <- c(issues, "@tissue must be leaf or stem")
    if (length(self@sign_convention) != 1L ||
        !self@sign_convention %in% c("negative_water_potential","positive_balancing_pressure"))
      issues <- c(issues, "@sign_convention is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriWaterStatus <- S7::new_class(
  "AgriWaterStatus", package = "agriPlantStress",
  properties = list(
    data = S7::class_any, components = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (!length(self@components)) issues <- c(issues, "@components must identify at least one water-status variable")
    if (length(issues)) issues else NULL
  }
)


# Version 0.5.0 thermal and RGB classes ----------------------------------

AgriThermal <- S7::new_class(
  "AgriThermal", package = "agriPlantStress",
  properties = list(
    temperature = S7::class_any,
    mask = S7::class_any,
    instrument = S7::class_any,
    protocol = S7::class_any,
    radiometry = S7::class_list,
    scene = S7::class_list,
    provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.matrix(self@temperature) || !is.numeric(self@temperature))
      issues <- c(issues, "@temperature must be a numeric matrix")
    if (!is.null(self@mask)) {
      if (!is.matrix(self@mask) || !is.logical(self@mask) ||
          !identical(dim(self@mask), dim(self@temperature)))
        issues <- c(issues, "@mask must be NULL or a logical matrix matching temperature dimensions")
    }
    if (!is.null(self@instrument) &&
        (!S7::S7_inherits(self@instrument, AgriInstrument) ||
         self@instrument@type != "thermal_camera"))
      issues <- c(issues, "@instrument must be NULL or a thermal_camera AgriInstrument")
    if (!is.null(self@protocol) && !S7::S7_inherits(self@protocol, AgriProtocol))
      issues <- c(issues, "@protocol must be NULL or AgriProtocol")
    if (length(issues)) issues else NULL
  }
)

AgriRGB <- S7::new_class(
  "AgriRGB", package = "agriPlantStress",
  properties = list(
    image = S7::class_any,
    mask = S7::class_any,
    instrument = S7::class_any,
    protocol = S7::class_any,
    color_space = S7::class_character,
    provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    dm <- dim(self@image)
    if (length(dm) != 3L || dm[3] < 3L || !is.numeric(self@image))
      issues <- c(issues, "@image must be a numeric height x width x >=3 array")
    if (!is.null(self@mask)) {
      if (!is.matrix(self@mask) || !is.logical(self@mask) ||
          !identical(dim(self@mask), dm[1:2]))
        issues <- c(issues, "@mask must be NULL or a logical matrix matching image rows/columns")
    }
    if (length(self@color_space) != 1L || self@color_space != "sRGB")
      issues <- c(issues, "@color_space must be sRGB in version 0.5.0")
    if (length(issues)) issues else NULL
  }
)

AgriThermalRGB <- S7::new_class(
  "AgriThermalRGB", package = "agriPlantStress",
  properties = list(
    thermal = S7::class_any,
    rgb = S7::class_any,
    registration = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!S7::S7_inherits(self@thermal, AgriThermal))
      issues <- c(issues, "@thermal must be AgriThermal")
    if (!S7::S7_inherits(self@rgb, AgriRGB))
      issues <- c(issues, "@rgb must be AgriRGB")
    if (length(issues)) issues else NULL
  }
)


# Version 0.6.0 nutrition, salinity and DRIS classes --------------------

AgriNutrition <- S7::new_class(
  "AgriNutrition", package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    nutrients = S7::class_character,
    units = S7::class_list,
    tissue = S7::class_character,
    growth_stage = S7::class_character,
    protocol = S7::class_any,
    provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (!length(self@nutrients)) issues <- c(issues, "@nutrients must be non-empty")
    if (length(self@nutrients) && !all(self@nutrients %in% names(self@data)))
      issues <- c(issues, "all @nutrients must be columns of @data")
    if (length(issues)) issues else NULL
  }
)

AgriSufficiency <- S7::new_class(
  "AgriSufficiency", package = "agriPlantStress",
  properties = list(
    diagnosis = S7::class_any,
    ranges = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@diagnosis)) issues <- c(issues, "@diagnosis must be a data.frame")
    if (!is.data.frame(self@ranges)) issues <- c(issues, "@ranges must be a data.frame")
    if (length(issues)) issues else NULL
  }
)

AgriSalinity <- S7::new_class(
  "AgriSalinity", package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    context = S7::class_character,
    units = S7::class_list,
    protocol = S7::class_any,
    provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (length(self@context) != 1L ||
        !self@context %in% c("soil","substrate","solution","irrigation_water","tissue"))
      issues <- c(issues, "@context is unsupported")
    if (!"EC" %in% names(self@data))
      issues <- c(issues, "@data must contain canonical EC")
    if (length(issues)) issues else NULL
  }
)

AgriDRISNorms <- S7::new_class(
  "AgriDRISNorms", package = "agriPlantStress",
  properties = list(
    norms = S7::class_any,
    nutrients = S7::class_character,
    units = S7::class_list,
    reference_mask = S7::class_any,
    reference_definition = S7::class_list,
    reference_data = S7::class_any,
    ratio_selection = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@norms)) issues <- c(issues, "@norms must be a data.frame")
    req <- c("numerator","denominator","mean","sd","cv_pct","n")
    if (is.data.frame(self@norms) && !all(req %in% names(self@norms)))
      issues <- c(issues, "@norms lacks required columns")
    if (length(self@ratio_selection) != 1L ||
        !self@ratio_selection %in% c("canonical","variance","correlation","explicit"))
      issues <- c(issues, "@ratio_selection is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriDRIS <- S7::new_class(
  "AgriDRIS", package = "agriPlantStress",
  properties = list(
    indices = S7::class_any,
    functions = S7::class_any,
    summary = S7::class_any,
    method = S7::class_character,
    norms = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@indices)) issues <- c(issues, "@indices must be a data.frame")
    if (!is.data.frame(self@functions)) issues <- c(issues, "@functions must be a data.frame")
    if (!is.data.frame(self@summary)) issues <- c(issues, "@summary must be a data.frame")
    if (length(self@method) != 1L ||
        !self@method %in% c("jones","beaufils","elwali_gascho"))
      issues <- c(issues, "@method is unsupported")
    if (!S7::S7_inherits(self@norms, AgriDRISNorms))
      issues <- c(issues, "@norms must be AgriDRISNorms")
    if (length(issues)) issues else NULL
  }
)

AgriDRISBootstrap <- S7::new_class(
  "AgriDRISBootstrap", package = "agriPlantStress",
  properties = list(
    intervals = S7::class_any,
    rank_probability = S7::class_any,
    B = S7::class_integer,
    method = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@intervals)) issues <- c(issues, "@intervals must be a data.frame")
    if (!is.data.frame(self@rank_probability)) issues <- c(issues, "@rank_probability must be a data.frame")
    if (length(self@B) != 1L || self@B < 1L) issues <- c(issues, "@B must be positive")
    if (length(issues)) issues else NULL
  }
)


# Version 0.7.0 CND / compositional-data classes ------------------------

AgriComposition <- S7::new_class(
  "AgriComposition", package = "agriPlantStress",
  properties = list(
    composition = S7::class_any,
    source_data = S7::class_any,
    nutrients = S7::class_character,
    parts = S7::class_character,
    residual_name = S7::class_character,
    total = S7::class_double,
    zero_method = S7::class_character,
    units_original = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.matrix(self@composition) || !is.numeric(self@composition))
      issues <- c(issues, "@composition must be a numeric matrix")
    if (!is.data.frame(self@source_data))
      issues <- c(issues, "@source_data must be a data.frame")
    if (!all(self@parts %in% colnames(self@composition)))
      issues <- c(issues, "@parts must match composition columns")
    if (length(self@residual_name)!=1L ||
        !self@residual_name %in% self@parts)
      issues <- c(issues, "@residual_name must identify the residual part")
    if (length(self@total)!=1L || !is.finite(self@total) || self@total<=0)
      issues <- c(issues, "@total must be positive")
    if (length(self@zero_method)!=1L ||
        !self@zero_method %in% c("error","multiplicative","pseudocount","zCompositions"))
      issues <- c(issues, "@zero_method is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriCNDNorms <- S7::new_class(
  "AgriCNDNorms", package = "agriPlantStress",
  properties = list(
    norms = S7::class_any,
    nutrients = S7::class_character,
    parts = S7::class_character,
    residual_name = S7::class_character,
    basis = S7::class_any,
    ilr_center = S7::class_double,
    ilr_cov = S7::class_any,
    ilr_cov_inv = S7::class_any,
    reference_mask = S7::class_any,
    reference_definition = S7::class_list,
    reference_composition = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@norms))
      issues <- c(issues, "@norms must be a data.frame")
    if (is.data.frame(self@norms) &&
        !all(c("part","clr_mean","clr_sd","n") %in% names(self@norms)))
      issues <- c(issues, "@norms lacks required columns")
    if (!is.matrix(self@basis))
      issues <- c(issues, "@basis must be a matrix")
    if (!is.matrix(self@ilr_cov) || !is.matrix(self@ilr_cov_inv))
      issues <- c(issues, "@ilr covariance objects must be matrices")
    if (!S7::S7_inherits(self@reference_composition,AgriComposition))
      issues <- c(issues, "@reference_composition must be AgriComposition")
    if (length(issues)) issues else NULL
  }
)

AgriCND <- S7::new_class(
  "AgriCND", package = "agriPlantStress",
  properties = list(
    indices = S7::class_any,
    clr = S7::class_any,
    ilr = S7::class_any,
    summary = S7::class_any,
    norms = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@indices))
      issues <- c(issues, "@indices must be a data.frame")
    if (!is.matrix(self@clr) || !is.matrix(self@ilr))
      issues <- c(issues, "@clr and @ilr must be matrices")
    if (!is.data.frame(self@summary))
      issues <- c(issues, "@summary must be a data.frame")
    if (!S7::S7_inherits(self@norms,AgriCNDNorms))
      issues <- c(issues, "@norms must be AgriCNDNorms")
    if (length(issues)) issues else NULL
  }
)

AgriCNDBootstrap <- S7::new_class(
  "AgriCNDBootstrap", package = "agriPlantStress",
  properties = list(
    intervals = S7::class_any,
    rank_probability = S7::class_any,
    distance_intervals = S7::class_any,
    B = S7::class_integer,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@intervals))
      issues <- c(issues, "@intervals must be a data.frame")
    if (!is.data.frame(self@rank_probability))
      issues <- c(issues, "@rank_probability must be a data.frame")
    if (!is.data.frame(self@distance_intervals))
      issues <- c(issues, "@distance_intervals must be a data.frame")
    if (length(self@B)!=1L || self@B<1L)
      issues <- c(issues, "@B must be positive")
    if (length(issues)) issues else NULL
  }
)

AgriDiagnosisComparison <- S7::new_class(
  "AgriDiagnosisComparison", package = "agriPlantStress",
  properties = list(
    table = S7::class_any,
    agreement = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@table))
      issues <- c(issues, "@table must be a data.frame")
    if (!is.data.frame(self@agreement))
      issues <- c(issues, "@agreement must be a data.frame")
    if (length(issues)) issues else NULL
  }
)


# Version 0.8.0 spectroscopy, wavelet, fusion and stress classes --------

AgriSpectrum <- S7::new_class(
  "AgriSpectrum", package = "agriPlantStress",
  properties = list(
    spectra = S7::class_any, wavelengths = S7::class_double,
    sample_data = S7::class_any, value_type = S7::class_character,
    wavelength_unit = S7::class_character, instrument = S7::class_any,
    protocol = S7::class_any, preprocessing = S7::class_list,
    provenance = S7::class_list, metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.matrix(self@spectra) || !is.numeric(self@spectra)) issues <- c(issues,"@spectra must be a numeric matrix")
    if (ncol(self@spectra) != length(self@wavelengths)) issues <- c(issues,"spectral columns must equal wavelength count")
    if (!is.data.frame(self@sample_data) || nrow(self@sample_data)!=nrow(self@spectra)) issues <- c(issues,"@sample_data must have one row per spectrum")
    if (length(self@wavelengths)>1L && any(diff(self@wavelengths)<=0)) issues <- c(issues,"@wavelengths must be strictly increasing")
    if (length(issues)) issues else NULL
  }
)

AgriHSI <- S7::new_class(
  "AgriHSI", package = "agriPlantStress",
  properties = list(
    cube = S7::class_any, wavelengths = S7::class_double,
    mask = S7::class_any, instrument = S7::class_any,
    protocol = S7::class_any, spatial = S7::class_list,
    provenance = S7::class_list, metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character(); dm<-dim(self@cube)
    if (length(dm)!=3L || !is.numeric(self@cube)) issues<-c(issues,"@cube must be numeric lines x samples x bands")
    if (length(dm)==3L && dm[3]!=length(self@wavelengths)) issues<-c(issues,"cube bands must equal wavelength count")
    if (!is.null(self@mask) && (!is.matrix(self@mask) || !is.logical(self@mask) || !identical(dim(self@mask),dm[1:2]))) issues<-c(issues,"@mask must match spatial cube dimensions")
    if (!is.null(self@instrument) && (!S7::S7_inherits(self@instrument,AgriInstrument) || self@instrument@type!="hyperspectral")) issues<-c(issues,"@instrument must be hyperspectral")
    if (length(issues)) issues else NULL
  }
)

AgriWaveletFeatures <- S7::new_class(
  "AgriWaveletFeatures", package = "agriPlantStress",
  properties = list(
    features = S7::class_any, transform = S7::class_character,
    source_family = S7::class_character, settings = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues<-character()
    if(!is.data.frame(self@features))issues<-c(issues,"@features must be a data.frame")
    if(length(self@transform)!=1L || self@transform!="haar_dwt")issues<-c(issues,"@transform must be haar_dwt in 0.8.0")
    if(length(self@source_family)!=1L)issues<-c(issues,"@source_family must be scalar")
    if(length(issues))issues else NULL
  }
)

AgriSensorFusion <- S7::new_class(
  "AgriSensorFusion", package = "agriPlantStress",
  properties = list(
    data = S7::class_any, block_map = S7::class_any,
    by = S7::class_character, method = S7::class_character,
    scaling = S7::class_character, weights = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues<-character()
    if(!is.data.frame(self@data))issues<-c(issues,"@data must be a data.frame")
    if(!is.data.frame(self@block_map))issues<-c(issues,"@block_map must be a data.frame")
    if(length(self@method)!=1L || !self@method%in%c("early","block_scaled"))issues<-c(issues,"unsupported fusion method")
    if(length(issues))issues else NULL
  }
)

AgriStressFingerprint <- S7::new_class(
  "AgriStressFingerprint", package = "agriPlantStress",
  properties = list(
    fingerprint = S7::class_any, control = S7::class_character,
    stress_column = S7::class_character, features = S7::class_character,
    scale = S7::class_character, metadata = S7::class_list
  ),
  validator = function(self) {
    issues<-character()
    if(!is.data.frame(self@fingerprint))issues<-c(issues,"@fingerprint must be data.frame")
    if(length(self@control)!=1L || length(self@stress_column)!=1L)issues<-c(issues,"control and stress_column must be scalar")
    if(length(issues))issues else NULL
  }
)

AgriEarlyWarning <- S7::new_class(
  "AgriEarlyWarning", package = "agriPlantStress",
  properties = list(
    trajectory = S7::class_any, detection = S7::class_any,
    feature = S7::class_character, time = S7::class_character,
    group = S7::class_character, control = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues<-character()
    if(!is.data.frame(self@trajectory)||!is.data.frame(self@detection))issues<-c(issues,"trajectory/detection must be data.frames")
    if(length(issues))issues else NULL
  }
)


# Version 0.9.0 predictive modelling classes ----------------------------

AgriSplit <- S7::new_class(
  "AgriSplit", package = "agriPlantStress",
  properties = list(
    data = S7::class_any,
    assignment = S7::class_any,
    method = S7::class_character,
    id_cols = S7::class_character,
    strata = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@data)) issues <- c(issues, "@data must be a data.frame")
    if (!is.data.frame(self@assignment)) issues <- c(issues, "@assignment must be a data.frame")
    if (length(self@method)!=1L ||
        !self@method %in% c("random","group","spatial","time","external"))
      issues <- c(issues, "@method is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriModel <- S7::new_class(
  "AgriModel", package = "agriPlantStress",
  properties = list(
    fit = S7::class_any,
    task = S7::class_character,
    engine = S7::class_character,
    outcome = S7::class_character,
    predictors = S7::class_character,
    levels = S7::class_character,
    training_summary = S7::class_any,
    preprocessing = S7::class_list,
    resampling = S7::class_list,
    provenance = S7::class_list,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@task)!=1L ||
        !self@task %in% c("regression","classification"))
      issues <- c(issues, "@task must be regression or classification")
    if (length(self@engine)!=1L ||
        !self@engine %in% c("lm","glm","ranger","xgboost","torch"))
      issues <- c(issues, "@engine is unsupported")
    if (length(self@outcome)!=1L) issues <- c(issues, "@outcome must be scalar")
    if (!length(self@predictors)) issues <- c(issues, "@predictors must be non-empty")
    if (length(issues)) issues else NULL
  }
)

AgriTuning <- S7::new_class(
  "AgriTuning", package = "agriPlantStress",
  properties = list(
    results = S7::class_any,
    best = S7::class_any,
    outer_results = S7::class_any,
    metric = S7::class_character,
    task = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@results)) issues <- c(issues, "@results must be data.frame")
    if (!is.data.frame(self@best)) issues <- c(issues, "@best must be data.frame")
    if (!is.data.frame(self@outer_results)) issues <- c(issues, "@outer_results must be data.frame")
    if (length(issues)) issues else NULL
  }
)

AgriProbabilityCalibration <- S7::new_class(
  "AgriProbabilityCalibration", package = "agriPlantStress",
  properties = list(
    method = S7::class_character,
    fit = S7::class_any,
    classes = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@method)!=1L ||
        !self@method %in% c("platt","isotonic"))
      issues <- c(issues, "@method is unsupported")
    if (length(issues)) issues else NULL
  }
)

AgriConformal <- S7::new_class(
  "AgriConformal", package = "agriPlantStress",
  properties = list(
    task = S7::class_character,
    alpha = S7::class_double,
    scores = S7::class_double,
    quantile = S7::class_double,
    classes = S7::class_character,
    group_quantiles = S7::new_property(S7::class_any, default = NULL),
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (length(self@task)!=1L ||
        !self@task %in% c("regression","classification"))
      issues <- c(issues, "@task is unsupported")
    if (length(self@alpha)!=1L || self@alpha<=0 || self@alpha>=1)
      issues <- c(issues, "@alpha must lie in (0,1)")
    if (length(issues)) issues else NULL
  }
)

AgriExplanation <- S7::new_class(
  "AgriExplanation", package = "agriPlantStress",
  properties = list(
    importance = S7::class_any,
    partial_dependence = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@importance)) issues <- c(issues, "@importance must be data.frame")
    if (!is.data.frame(self@partial_dependence)) issues <- c(issues, "@partial_dependence must be data.frame")
    if (length(issues)) issues else NULL
  }
)

AgriModelCard <- S7::new_class(
  "AgriModelCard", package = "agriPlantStress",
  properties = list(
    card = S7::class_list,
    table = S7::class_any,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@table)) issues <- c(issues, "@table must be data.frame")
    if (length(issues)) issues else NULL
  }
)

AgriMultiTask <- S7::new_class(
  "AgriMultiTask", package = "agriPlantStress",
  properties = list(
    classification = S7::class_any,
    severity = S7::class_any,
    shared_predictors = S7::class_character,
    metadata = S7::class_list
  ),
  validator = function(self) {
    issues <- character()
    if (!S7::S7_inherits(self@classification,AgriModel))
      issues <- c(issues, "@classification must be AgriModel")
    if (!S7::S7_inherits(self@severity,AgriModel))
      issues <- c(issues, "@severity must be AgriModel")
    if (length(issues)) issues else NULL
  }
)


AgriCNDBayes <- S7::new_class(
  "AgriCNDBayes", package = "agriPlantStress",
  properties = list(summary = S7::class_any, diagnostics = S7::class_any,
                    rank_probability = S7::class_any,
                    metadata = S7::class_list),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@summary)) issues <- c(issues, "@summary must be a data.frame")
    if (!is.data.frame(self@diagnostics)) issues <- c(issues, "@diagnostics must be a data.frame")
    if (!is.data.frame(self@rank_probability)) issues <- c(issues, "@rank_probability must be a data.frame")
    if (length(issues)) issues else NULL
  })

AgriCWT <- S7::new_class(
  "AgriCWT", package = "agriPlantStress",
  properties = list(power = S7::class_any, features = S7::class_any,
                    wavelengths = S7::class_double, scales = S7::class_double,
                    mother = S7::class_character, metadata = S7::class_list),
  validator = function(self) {
    issues <- character()
    if (!is.array(self@power) || length(dim(self@power)) != 3L)
      issues <- c(issues, "@power must be a 3-D array (sample x scale x wavelength)")
    if (!is.data.frame(self@features)) issues <- c(issues, "@features must be a data.frame")
    if (length(issues)) issues else NULL
  })

AgriSPASelection <- S7::new_class(
  "AgriSPASelection", package = "agriPlantStress",
  properties = list(selection = S7::class_any, cv_results = S7::class_any,
                    metadata = S7::class_list),
  validator = function(self) {
    issues <- character()
    if (!is.data.frame(self@selection)) issues <- c(issues, "@selection must be a data.frame")
    if (!is.data.frame(self@cv_results)) issues <- c(issues, "@cv_results must be a data.frame")
    if (length(issues)) issues else NULL
  })

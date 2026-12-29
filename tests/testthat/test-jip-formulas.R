test_that("hand-computable JIP identities are correct", {
  s <- data.frame(
    sample_id="S1",Fo=200,F300=260,Fj=600,Fi=850,Fm=1000,Area=50000
  )
  j <- aps_jip(s)
  p <- j@parameters
  expect_equal(p$Fv_Fm,0.8,tolerance=1e-12)
  expect_equal(p$Vj,0.5,tolerance=1e-12)
  expect_equal(p$Vi,0.8125,tolerance=1e-12)
  expect_equal(p$Mo,0.3,tolerance=1e-12)
  expect_equal(p$psi_Eo,0.5,tolerance=1e-12)
  expect_equal(p$phi_Eo,0.4,tolerance=1e-12)
  expect_equal(p$TRo_RC,0.6,tolerance=1e-12)
  expect_equal(p$ABS_RC,0.75,tolerance=1e-12)
  expect_equal(p$ETo_RC,0.3,tolerance=1e-12)
  expect_equal(p$DIo_RC,0.15,tolerance=1e-12)
})

test_that("F300-dependent parameters are not guessed", {
  s <- data.frame(sample_id="S1",Fo=200,Fj=600,Fi=850,Fm=1000)
  j <- aps_jip(s)
  expect_true(is.na(j@parameters$Mo))
  expect_true(is.na(j@parameters$PI_abs))
  expect_true(is.na(j@parameters$ABS_RC))
})

test_that("frozen OJIP golden parameters satisfy numerical invariants", {
  g <- aps_demo_data("ojip_golden")
  s <- g[c("sample_id","treatment","Fo","F300","Fj","Fi","Fm","Area","O_us","K_us","Area_unit")]
  j <- aps_jip(s)
  for (nm in c("Fv","Fv_Fm","Vj","Vi","Mo","psi_Eo","phi_Eo",
               "delta_Ro","phi_Ro","ABS_RC","TRo_RC","ETo_RC",
               "DIo_RC","REo_RC","RC_ABS","PI_abs","PI_total","Sm","N","Vk_Vj")) {
    expect_equal(j@parameters[[nm]],g[[nm]],tolerance=1e-8,info=nm)
  }
})

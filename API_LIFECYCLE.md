# API lifecycle — agriPlantStress 1.x

All public symbols listed in `inst/specification/API_FREEZE_1.0.0.csv` are
**stable** in version 1.0.0.

Within 1.x the project intends to preserve exported names, S7 identities,
principal argument names/meanings, documented return contracts and scientific
sign conventions. Optional backend implementations may evolve while the
package-level contract remains stable.

A deprecated API must remain callable for a documented transition period, emit
a migration message, identify its replacement and appear in both `NEWS.md` and
migration documentation. Breaking changes are reserved for a future major
release unless keeping old behavior would preserve a scientific or security
error.

The frozen sorted export set is fingerprinted in
`inst/specification/API_FINGERPRINT_1.0.0.sha256`.

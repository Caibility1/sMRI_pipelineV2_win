# SHCH direct infant reconstruction implementation plan

**Goal:** Keep the validated preprocessing middle route, skip unavailable external segmentation and presurf by default, and run infant FreeSurfer from the nnUNet-masked T1 while preserving the original segmented route.

## Tasks

1. Add regression tests for T1/T2 modality tokens located in the middle of filenames, then replace prefix-only matching with bounded modality-token matching.
2. Add a masked-input reconstruction checker mode and a direct `infant_recon_all --masked` job that does not require an external `aseg.nii.gz` or `--segfile`.
3. Make direct masked infant reconstruction the SHCH default; retain the current `6_seg -> 7_presurf -> --segfile` route behind `--use-external-seg`.
4. Mount the checked-out SHCH repository into the existing runtime image and set `PIPELINE_DIR`, so code updates do not require rebuilding the unchanged dependency image.
5. Run focused tests, full unit tests, shell syntax checks, then commit and push branch `shch`.

## Safety boundaries

- Do not delete or rewrite legacy scripts.
- Do not change preprocessing algorithms, nnUNet inference, registration, or masking.
- Do not silently select adult versus infant FreeSurfer from age; standard `recon-all` remains future explicit work.
- Do not alter `main` or the dirty teaching-demo checkout.

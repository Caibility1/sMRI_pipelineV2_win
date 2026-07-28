#!/bin/bash

set -u

BATCH_DIR=${1:?Usage: bash recon_infant_masked.sh <BATCH_DIR> <PIPELINE_DIR> [SOURCE_ROOT] [TARGET_ROOT] [SUMMARY_NAME] [REPORT_PATH]}
PIPELINE_DIR=${2:?Usage: bash recon_infant_masked.sh <BATCH_DIR> <PIPELINE_DIR> [SOURCE_ROOT] [TARGET_ROOT] [SUMMARY_NAME] [REPORT_PATH]}
SOURCE_ROOT="${3:-${BATCH_DIR}/3_skullstrip/data}"
TARGET_ROOT="${4:-${BATCH_DIR}/7_recon}"
SUMMARY_NAME="${5:-40_recon_summary.csv}"
REPORT_PATH="${6:-}"
LOG_DIR="${TARGET_ROOT}/logs"
PYTHON_BIN="${PYTHON:-python}"
if command -v "$PYTHON_BIN" >/dev/null 2>&1; then
    PYTHON_BIN="$(command -v "$PYTHON_BIN")"
fi
RECON_JOBS="${SMRI_RECON_JOBS:-4}"

mkdir -p "$LOG_DIR" "${BATCH_DIR}/manifests"
exec > >(tee -a "${LOG_DIR}/recon_infant_masked_${SLURM_JOB_ID:-local}.out") \
    2> >(tee -a "${LOG_DIR}/recon_infant_masked_${SLURM_JOB_ID:-local}.err" >&2)

echo "=== sMRI Pipeline V2 SHCH: direct masked infant_recon_all ==="
date
echo "BATCH_DIR=$BATCH_DIR"
echo "SOURCE_ROOT=$SOURCE_ROOT"
echo "TARGET_ROOT=$TARGET_ROOT"
echo "SUMMARY_NAME=$SUMMARY_NAME"
echo "RECON_JOBS=$RECON_JOBS"

if type module >/dev/null 2>&1; then
    module load tools/parallel/20200122 || true
    module load apps/fsl/6.0 || true
    module load apps/ants || true
fi

export FREESURFER_HOME="${FREESURFER_HOME:-/public_bme2/bme-zhanghan/linmo2025/Freesurfer8.1/FS8.1}"
export FS_LICENSE="${FS_LICENSE:-/public_bme2/bme-zhanghan/linmo2025/Freesurfer8.1/license.txt}"
if [ -f "${FREESURFER_HOME}/SetUpFreeSurfer.sh" ]; then
    fs_nounset_was_enabled=0
    case $- in
        *u*)
            fs_nounset_was_enabled=1
            set +u
            ;;
    esac
    # shellcheck disable=SC1090
    if source "${FREESURFER_HOME}/SetUpFreeSurfer.sh"; then
        fs_setup_rc=0
    else
        fs_setup_rc=$?
    fi
    if [ "$fs_nounset_was_enabled" -eq 1 ]; then
        set -u
    fi
    if [ "$fs_setup_rc" -ne 0 ]; then
        echo "FreeSurfer setup failed: ${FREESURFER_HOME}/SetUpFreeSurfer.sh" >&2
        exit "$fs_setup_rc"
    fi
    unset fs_nounset_was_enabled fs_setup_rc
else
    echo "Missing FreeSurfer setup script: ${FREESURFER_HOME}/SetUpFreeSurfer.sh" >&2
    exit 2
fi
if [ ! -f "$FS_LICENSE" ]; then
    echo "Missing FreeSurfer license: $FS_LICENSE" >&2
    exit 2
fi
if ! command -v infant_recon_all >/dev/null 2>&1; then
    echo "infant_recon_all not found after sourcing FreeSurfer: $FREESURFER_HOME" >&2
    exit 2
fi
if [ ! -d "$SOURCE_ROOT" ]; then
    echo "Missing masked T1 source directory: $SOURCE_ROOT" >&2
    exit 2
fi
echo "FREESURFER_HOME=$FREESURFER_HOME"
echo "FS_LICENSE=$FS_LICENSE"
echo "infant_recon_all=$(command -v infant_recon_all)"

export SUBJECTS_DIR="$TARGET_ROOT"

recon_complete() {
    local subject_dir="$1"
    [ -f "${subject_dir}/scripts/recon-all.done" ] || \
    [ -f "${subject_dir}/surf/lh.white" ] || \
    [ -f "${subject_dir}/surf/rh.white" ] || \
    [ -f "${subject_dir}/stats/aseg.stats" ]
}

process_subject() {
    local subj="$1"
    local age
    local source_t1="${SOURCE_ROOT}/${subj}/T1.nii.gz"
    local subject_dir="${TARGET_ROOT}/${subj}"
    local mask_file="${subject_dir}/masked.nii.gz"
    local recon_rc
    age=$(echo "$subj" | sed -n 's/.*_\([0-9][0-9]*\)mo$/\1/p')

    echo "[$subj] preparing direct masked reconstruction"
    if [ -z "$age" ]; then
        echo "[$subj] FAILED: missing _NNmo age suffix" >&2
        return 1
    fi
    if [ ! -s "$source_t1" ]; then
        echo "[$subj] FAILED: missing nnUNet-masked T1: $source_t1" >&2
        return 1
    fi
    mkdir -p "$subject_dir"
    if [ ! -e "$mask_file" ]; then
        cp -p "$source_t1" "$mask_file"
        echo "[$subj] copied masked T1 to reconstruction directory"
    elif [ ! -s "$mask_file" ]; then
        echo "[$subj] FAILED: existing reconstruction input is empty: $mask_file" >&2
        return 1
    else
        echo "[$subj] reconstruction input already exists; keeping it for resume"
    fi
    if recon_complete "$subject_dir"; then
        echo "[$subj] COMPLETE: reconstruction outputs already exist; skipping"
        return 0
    fi
    if [ -f "${subject_dir}/log/recon.log" ]; then
        mv "${subject_dir}/log/recon.log" \
            "${subject_dir}/log/recon_$(date +%Y%m%d_%H%M%S).previous.log"
    fi

    echo "[$subj] infant_recon_all started"
    if [ "$age" -eq 0 ]; then
        infant_recon_all --s "$subj" \
            --masked "$mask_file" \
            --newborn \
            --keep-going
    else
        infant_recon_all --s "$subj" \
            --masked "$mask_file" \
            --age "$age" \
            --keep-going
    fi
    recon_rc=$?
    if [ "$recon_rc" -ne 0 ]; then
        echo "[$subj] FAILED: infant_recon_all rc=$recon_rc" >&2
        return "$recon_rc"
    fi
    if ! recon_complete "$subject_dir"; then
        echo "[$subj] FAILED: no known completion marker was created" >&2
        return 1
    fi
    echo "[$subj] COMPLETE: infant reconstruction"
}

export SOURCE_ROOT TARGET_ROOT
export -f recon_complete
export -f process_subject

SUBJECT_LIST="${LOG_DIR}/recon_subjects_${SLURM_JOB_ID:-local}.txt"
find "$SOURCE_ROOT" -mindepth 1 -maxdepth 1 -type d ! -name logs -printf '%f\n' | sort > "$SUBJECT_LIST"

if [ ! -s "$SUBJECT_LIST" ]; then
    echo "No subjects found under $SOURCE_ROOT" >&2
    parallel_rc=1
elif command -v parallel >/dev/null 2>&1; then
    set +e
    parallel --jobs "$RECON_JOBS" --halt never process_subject :::: "$SUBJECT_LIST"
    parallel_rc=$?
    set -e
else
    echo "GNU parallel not found; using serial reconstruction"
    parallel_rc=0
    while IFS= read -r subj; do
        process_subject "$subj" || parallel_rc=1
    done < "$SUBJECT_LIST"
fi

"$PYTHON_BIN" "${PIPELINE_DIR}/scripts/steps/31_check_recon_outputs_v2.py" \
    --batch-dir "$BATCH_DIR" \
    --target-root "$TARGET_ROOT" \
    --summary-name "$SUMMARY_NAME" \
    --input-mode "masked"
if [ -n "$REPORT_PATH" ]; then
    "$PYTHON_BIN" "${PIPELINE_DIR}/scripts/steps/32_write_postprocessing_report_v2.py" \
        --batch-dir "$BATCH_DIR" --report-path "$REPORT_PATH"
else
    "$PYTHON_BIN" "${PIPELINE_DIR}/scripts/steps/32_write_postprocessing_report_v2.py" \
        --batch-dir "$BATCH_DIR"
fi
date
echo "=== direct masked infant_recon_all batch complete: rc=$parallel_rc ==="
exit "$parallel_rc"

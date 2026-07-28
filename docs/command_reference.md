# Command Reference

以下命令在 Windows PowerShell 运行。镜像内部会设置 Python、FSL、ANTs、Workbench、FreeSurfer、nnU-Net 和 MoAR-Diff 环境变量，不需要手动 source。`shch` 分支代码由启动器只读挂载进镜像。

## Preprocessing

```powershell
.\bin\smri_preprocessing.cmd <BATCH_DIR> [options]
```

- `--submit`：执行流程；不加时只做输入检查和报告。
- `--stage1-only`：只运行 registration、nnUNet 和 mask 所在的第一阶段。
- `--acpc-start`：从 ACPC 阶段续跑。
- `--denoising-start`：重新选择 questionable/fail 后运行去噪。
- `--denoising`：使用已有 `5_questionable\input` 运行去噪。
- `--no-denoise-submit`：生成去噪候选但不启动 MoAR-Diff。
- `--qc-excel <xlsx>`：年龄/QC 表绝对路径，入口会自动挂载。
- `--age-source auto|excel|folder`：年龄来源。
- `--qc-mode visual|all-pass`：有图像 QC 表用 `visual`；没有时用 `all-pass`。
- `--nnunet-task-name 523`：默认 Task523。
- `--acpc-jobs N`：ACPC 并发受试者数，默认 4；内存有限时降低。

`--registration-backend` 等 backend 参数是旧混合架构兼容项。单镜像运行不要设置。

## Direct Infant Recon

```powershell
.\bin\smri_presurf_recon.cmd <BATCH_DIR> --submit --recon-jobs 1
```

- `--submit`：默认跳过外部分割和 presurf，将 `3_skullstrip\data` 中 nnUNet-mask T1 送入 `infant_recon_all --masked`。
- `--recon-jobs N`：同时重建 N 名受试者；建议从 1 开始。
- `--use-external-seg`：恢复 `6_seg -> 7_presurf -> infant_recon_all --segfile` 路线。
- `--presurf-only`：只用于外部分割路线，必须同时加 `--use-external-seg`。
- `--Qsubmit`：已禁用。

默认结果目录为 `<BATCH_DIR>\7_recon`；外部分割路线结果目录仍为 `<BATCH_DIR>\7_presurf`。

`--presurf-backend`、`--recon-backend` 和 `--docker-tools-image` 是兼容参数，单镜像用户不需要设置。

## Runtime Image Override

测试本地镜像：

```powershell
$env:SMRI_RUNTIME_IMAGE = "smri_pipeline_win:runtime-test"
```

恢复发布版：

```powershell
Remove-Item Env:SMRI_RUNTIME_IMAGE
```

## Output

```text
>>> START <step> [<backend>]
    log: <path>
<<< COMPLETE <step> [<backend>] rc=0 elapsed=<time>
```

失败时首先查看：

```text
<BATCH_DIR>\manifests\windows_status.csv
<BATCH_DIR>\logs\preprocessing_report.md
<BATCH_DIR>\logs\postprocessing_report.md
<BATCH_DIR>\manifests\40_recon_summary.csv
```

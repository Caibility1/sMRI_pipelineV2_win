# sMRI Pipeline V2 Windows Container Runtime

> 当前分支：`shch`。这是上海儿童医院数据接入和“无外部分割直接 infant 重建”版本；通用版本仍在 `main`。

本项目在 Windows PowerShell 中提供两个一站式入口：

```text
bin\smri_preprocessing.cmd
bin\smri_presurf_recon.cmd
```

Docker 镜像提供 Python、FSL、ANTs、FreeSurfer 8.1、Workbench、nnU-Net、MoAR-Diff、模型和模板。启动器会把当前 Git 工作区只读挂载到容器内，因此 `shch` 代码更新不需要重建 Docker 镜像。数据始终留在 Windows 批次目录。

## 1. New Computer

需要 Windows 10/11、已启用的 WSL2 系统能力、已启动的 Docker Desktop、Git、NVIDIA 驱动和 FreeSurfer `license.txt`。不需要在 Windows 安装 Conda，也不需要在个人 Ubuntu 中安装 FSL/ANTs/FreeSurfer。

以下命令全部在 **Windows PowerShell** 运行：

```powershell
wsl --status

docker version

git clone --branch shch --single-branch https://github.com/Caibility1/sMRI_pipelineV2_win.git D:\sMRI_pipelineV2_win

cd D:\sMRI_pipelineV2_win

git branch --show-current

docker pull caibility1/smri_pipeline_win:runtime-v2-2026-07-22

$env:SMRI_FS_LICENSE = "D:\smri_install\license.txt"

.\docker\doctor_runtime.ps1 -LicensePath $env:SMRI_FS_LICENSE
```

`git branch --show-current` 应输出 `shch`。正常部署不运行 `setup_new_machine.ps1`，它只为旧的宿主 Conda/分体 WSL 架构保留。

## 2. Data

```text
<BATCH_DIR>\1_T2toT1\data\<ID>\<T1 file>.nii.gz
<BATCH_DIR>\1_T2toT1\data\<ID>\<T2 file>.nii.gz   optional
```

文件可直接命名为 `T1.nii.gz`/`T2.nii.gz`，也可在文件名中包含独立的 `t1`、`t1w`、`mprage`、`t2`、`t2w` 或 `space` 标记。例如 `001_t1_mprage.nii.gz` 可以识别为 T1。

每个受试者必须只有一个 T1、最多一个 T2。多个候选不会自动猜测，pipeline 会停止并在 `manifests\01_copy_rename_summary.csv` 中列出问题。

年龄可来自 Excel，也可来自 `<ID>_<age>mo` 文件夹名。没有图像质量 QC 表时使用 `--qc-mode all-pass`。

## 3. Preprocessing

年龄来自 Excel：

```powershell
.\bin\smri_preprocessing.cmd D:\data\batch001 --submit --qc-excel D:\data\info.xlsx --age-source excel --qc-mode all-pass
```

文件夹已带月龄：

```powershell
.\bin\smri_preprocessing.cmd D:\data\batch001 --submit --age-source folder --qc-mode all-pass
```

SHCH 中间路线保留 T1/T2 标准化、可选 T2-to-T1 配准、nnUNet 去头骨和 mask。默认重建输入是：

```text
<BATCH_DIR>\3_skullstrip\data\<ID_age>\T1.nii.gz
```

## 4. Direct Infant Recon

SHCH 默认不要求外部 `6_seg`，也不执行 presurf。它把 nnUNet-mask T1 传给 `infant_recon_all --masked`，不传 `--segfile`：

```powershell
.\bin\smri_presurf_recon.cmd D:\data\batch001 --submit --recon-jobs 1
```

结果写入：

```text
<BATCH_DIR>\7_recon\<ID_age>
```

`--recon-jobs 1` 最稳妥。命令同步等待，终端会显示 `START`、`COMPLETE` 或 `FAILED`，不是 Slurm 提交。

当前默认实现是 `infant_recon_all`。标准成人/大龄儿童 `recon-all` 将作为后续显式模式实现，当前版本不会仅凭年龄自动切换算法。

## 5. Optional External Segmentation Route

原研究路线没有删除。有以下文件时可以显式恢复 `6_seg -> 7_presurf -> infant_recon_all --segfile`：

```text
<BATCH_DIR>\6_seg\<ID_age>\brain.nii.gz
<BATCH_DIR>\6_seg\<ID_age>\dk-struct.nii.gz
<BATCH_DIR>\6_seg\<ID_age>\tissue.nii.gz
```

```powershell
.\bin\smri_presurf_recon.cmd D:\data\batch001 --submit --use-external-seg --recon-jobs 1
```

## 6. Logs And Results

```text
<BATCH_DIR>\logs\preprocessing_report.md
<BATCH_DIR>\logs\postprocessing_report.md
<BATCH_DIR>\manifests\windows_status.csv
<BATCH_DIR>\manifests\40_recon_summary.csv
<BATCH_DIR>\7_recon\<ID_age>\log\recon.log
<BATCH_DIR>\7_recon\<ID_age>\surf\lh.white
```

FreeSurfer 每个目录和常见文件的中文解释见 [FreeSurfer 重建结果说明](docs/freesurfer_recon_outputs_zh.md)。完整参数见 [命令参考](docs/command_reference.md)。

## 7. Update SHCH Code

```powershell
cd D:\sMRI_pipelineV2_win

git fetch origin

git switch shch

git pull --ff-only origin shch
```

本次 SHCH 改动只更新代码，现有 `runtime-v2-2026-07-22` 环境镜像无需重新下载。仅当依赖、模型、模板或 Linux 工具变化时才需要构建和发布新镜像。

## More Documentation

- [命令参考](docs/command_reference.md)
- [FreeSurfer 重建结果说明](docs/freesurfer_recon_outputs_zh.md)
- [单镜像从零部署](docs/portable_docker_tutorial.md)
- [新电脑完整测试](docs/full_test_runbook.md)
- [硬件与性能](docs/performance_and_hardware.md)

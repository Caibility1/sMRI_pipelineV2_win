# FreeSurfer Recon 输出文件中文说明

本文用于解释 FreeSurfer `recon-all` 或 `infant_recon_all` 完成后，一个受试者目录中常见文件的含义、用途和读取方式。

本文以本项目 FreeSurfer 8.1 的实际标准 `recon-all` 输出为基础。不同 FreeSurfer 版本、是否提供 T2、是否使用 infant pipeline、是否启用外部分割，可能增减少量中间文件，但核心目录与主要表面文件基本一致。

## 1. 先看懂目录

一个完整受试者通常包含：

```text
<SUBJECT_ID>/
├── label/      皮层分区、脑区标签和颜色表
├── mri/        三维体数据、脑区分割和空间变换
├── scripts/    运行命令、日志、状态和完成标记
├── stats/      脑区体积、面积、厚度等统计表
├── surf/       左右半球表面网格和逐顶点测量值
├── tmp/        临时计算文件，成功结束后通常为空
├── touch/      各步骤完成标记，供断点续跑使用
└── trash/      FreeSurfer 内部废弃或备份文件
```

真正用于查看和分析的五个主要目录是 `mri`、`surf`、`label`、`stats` 和 `scripts`。`tmp`、`touch`、`trash` 主要服务于程序运行和断点续跑。

## 2. 文件格式速查

| 文件形式 | 数据类型 | 推荐工具 |
|---|---|---|
| `.mgz`、`.mgh` | 三维或四维 MRI 体数据 | Freeview、ITK-SNAP、nibabel |
| `lh.*`、`rh.*` 表面文件 | FreeSurfer 二进制三角网格或逐顶点数据 | Freeview、`mris_convert`、nibabel |
| `.annot` | 每个表面顶点所属的皮层分区 | Freeview、nibabel |
| `.label` | 一组被选中的表面顶点 | Freeview、nibabel |
| `.stats` | FreeSurfer 生成的文本统计表 | 文本编辑器、Python、`aparcstats2table` |
| `.ctab` | 标签编号、名称和显示颜色 | 文本编辑器、Freeview |
| `.lta`、`.xfm`、`.m3z` | 线性或非线性空间变换 | FreeSurfer 配准工具 |
| `.touch` | 某一步已完成的空标记文件 | 不用于科研分析 |

`lh` 表示左半球，`rh` 表示右半球。`lh.pial`、`lh.white` 等文件虽然看起来像具有 `.pial`、`.white` 扩展名，但本质上是 FreeSurfer 自己的二进制表面格式，不是文本，也不是损坏文件。

## 3. `mri/`：三维体数据

### 3.1 输入和标准化体数据

| 文件 | 含义 | 常见用途 |
|---|---|---|
| `rawavg.mgz` | 一个或多个原始 T1 输入合并后的体数据，通常仍保持原始采集空间 | 对照原始图像、排查输入方向和分辨率 |
| `orig.mgz` | 将 `rawavg.mgz` conform 到 FreeSurfer 标准体素和方向后的图像 | 多数后续步骤的标准空间输入 |
| `T1.mgz` | 强度归一化后的主要 T1 数据 | 查看组织对比、后续分割与表面定位 |
| `T2.mgz` | 导入并对齐的 T2 数据；只有提供 T2 时才存在 | 改善 pial 边界或辅助 QC |
| `T2.prenorm.mgz` | T2 强度归一化前的中间结果 | 排查 T2 预处理问题 |
| `T2.norm.mgz` | T2 强度归一化后的结果 | T2 辅助 pial 处理 |

### 3.2 去头骨、偏置场和强度归一化

| 文件 | 含义 | 常见用途 |
|---|---|---|
| `nu.mgz` | 非均匀性或偏置场校正后的 T1 | 检查亮度是否均匀 |
| `norm.mgz` | 白质强度进一步归一化后的体数据 | 查看白质是否接近一致强度 |
| `brainmask.mgz` | 去除头皮、颅骨等非脑组织后的脑图像 | 最重要的体数据 QC 文件之一 |
| `brain.mgz` | 后续分割使用的脑内体数据 | 组织分割输入与 QC |
| `brain.finalsurfs.mgz` | 为最终表面确定边界而准备的脑图像 | 检查 pial 表面是否被硬脑膜、血管影响 |
| `brain.finalsurfs.manedit.mgz` | 若存在，表示 finalsurfs 阶段使用过自动或人工编辑版本 | 表面纠错和追踪编辑来源 |
| `synthstrip.mgz` | FreeSurfer 8 中 SynthStrip 相关脑提取结果 | 比较内部 skull stripping 与外部 mask |
| `antsdn.brain.mgz` | ANTs 去噪或相关内部步骤生成的脑图像 | 中间 QC，不是最终分区 |

### 3.3 体分割和脑区分区

| 文件 | 含义 | 常见用途 |
|---|---|---|
| `aseg.auto.mgz` | 自动皮层下分割的早期结果 | 查看自动分割初稿 |
| `aseg.auto_noCCseg.mgz` | 尚未加入胼胝体细分的自动分割 | 中间结果 |
| `aseg.presurf.mgz` | 表面生成前使用的皮层下分割 | 排查表面生成前的标签问题 |
| `aseg.presurf.hypos.mgz` | 包含相关低信号或补充分区处理的 presurf 版本 | 中间诊断 |
| `aseg.mgz` | 最终皮层下结构分割 | 计算皮层下体积、Freeview 标签 QC |
| `aparc+aseg.mgz` | Desikan-Killiany 皮层分区与 `aseg` 合并的体数据 | 最常用的全脑 ROI 体标签之一 |
| `aparc.a2009s+aseg.mgz` | Destrieux 2009 分区与 `aseg` 合并结果 | 更细粒度皮层 ROI 分析 |
| `aparc.DKTatlas+aseg.mgz` | DKT atlas 分区与 `aseg` 合并结果 | DKT ROI 分析 |
| `wmparc.mgz` | 白质分区结果 | 白质 ROI 体积分析 |
| `wm.mgz` | 用于构建白质表面的白质分割 | 白质边界 QC 和人工编辑 |
| `wm.seg.mgz` | 白质分割的内部版本 | 中间诊断 |
| `wm.asegedit.mgz` | 结合 `aseg` 修正后的白质分割 | 追踪白质修正 |
| `filled.auto.mgz` | 自动填充左右半球和内部孔洞的结果 | 中间拓扑处理 |
| `filled.mgz` | 最终填充体 | 表面初始拓扑构建 |
| `lh.ribbon.mgz` | 左半球白质表面和 pial 表面之间的皮层带 | 左侧皮层带 QC |
| `rh.ribbon.mgz` | 右半球皮层带 | 右侧皮层带 QC |
| `ribbon.mgz` | 左右半球皮层带合并结果 | 检查表面是否覆盖正确皮层范围 |

### 3.4 FreeSurfer 8 辅助分割

| 文件 | 含义 | 常见用途 |
|---|---|---|
| `synthseg.rca.mgz` | SynthSeg 相关自动分割或质量辅助结果 | FreeSurfer 8 内部处理与 QC |
| `mca-dura.mgz` | 中脑动脉/硬脑膜相关自动识别结果 | 减少 pial 表面被血管或硬脑膜吸引 |
| `vsinus.mgz` | 静脉窦分割结果 | 检查 pial 边界附近静脉窦影响 |
| `entowm.mgz` | 内嗅皮层附近白质相关结果 | 内嗅区表面优化 |
| `mrisps.white.mgz` | 表面定位相关体数据 | 内部表面处理 |
| `mrisps.wpa.mgz` | 表面/白质/pial 辅助结果 | 内部诊断 |
| `surface.defects.mgz` | 检测到的表面或拓扑缺陷体表示 | 排查 topology fixing |

### 3.5 其他 MRI 文件

| 文件 | 含义 |
|---|---|
| `ctrl_pts.mgz` | 强度归一化使用的控制点 |
| `segment.dat` | 某些分割步骤使用的参数或记录 |
| `talairach.log` | Talairach 配准日志 |
| `mri_nu_correct.mni.log` | 非均匀性校正日志 |
| `rawavg2orig.lta` | 原始平均图像到 conform 图像的线性变换 |
| `vsinus.log` | 静脉窦处理日志 |

`mri/transforms/` 若存在，常见文件包括 `talairach.xfm`、`talairach.lta`、`talairach_with_skull.lta` 和 `talairach.m3z`。前三者主要记录线性空间变换，`m3z` 为非线性形变场。

## 4. `surf/`：皮层表面和逐顶点测量

### 4.1 最重要的最终表面

| 文件模式 | 含义 | 是否常用于科研/导出 |
|---|---|---|
| `lh.white`、`rh.white` | 灰质与白质交界面 | 是；厚度计算的内边界 |
| `lh.pial`、`rh.pial` | 灰质与脑脊液交界面 | 是；皮层外表面、STL 常用来源 |
| `lh.inflated`、`rh.inflated` | 在不改变顶点对应关系的前提下膨胀后的表面 | 是；观察脑沟脑回和分区 |
| `lh.sphere`、`rh.sphere` | 将皮层表面变形成球面 | 是；表面配准的中间表示 |
| `lh.sphere.reg`、`rh.sphere.reg` | 已配准到 FreeSurfer 球面 atlas 的结果 | 是；跨受试者顶点对应 |
| `lh.orig`、`rh.orig` | 拓扑修复后的原始皮层网格 | 主要用于内部步骤和 QC |
| `lh.smoothwm`、`rh.smoothwm` | 平滑后的白质表面 | 表面重建中间结果 |

`white` 与 `pial` 之间的距离用于估计皮层厚度。`inflated` 和 `sphere` 不代表脑组织真实外形，而是为了观察和配准而产生的几何变形；它们保留与原表面相同的顶点编号和拓扑关系。

### 4.2 最重要的逐顶点测量

| 文件模式 | 每个顶点保存的内容 | 常见用途 |
|---|---|---|
| `lh.thickness`、`rh.thickness` | 皮层厚度 | 顶点水平或 ROI 厚度统计 |
| `lh.area`、`rh.area` | 白质表面附近的顶点面积 | 皮层表面积分析 |
| `*.area.pial` | pial 表面顶点面积 | pial 面积分析 |
| `*.area.mid` | 中间皮层面的顶点面积 | 中层表面积分析 |
| `lh.volume`、`rh.volume` | 每个顶点对应的局部皮层体积 | 顶点水平体积分析 |
| `lh.curv`、`rh.curv` | 局部曲率 | 脑回/脑沟几何分析 |
| `lh.sulc`、`rh.sulc` | 沟深或折叠相关值 | 球面配准、脑沟脑回显示 |
| `lh.avg_curv`、`rh.avg_curv` | 平均曲率相关结果 | 形态分析 |
| `lh.jacobian_white`、`rh.jacobian_white` | 表面变换的局部 Jacobian | 表面配准形变分析 |
| `lh.w-g.pct.mgh`、`rh.w-g.pct.mgh` | 白质-灰质对比度百分比 | 组织对比和 QC |

### 4.3 表面阶段中间文件

| 文件模式 | 含义 |
|---|---|
| `*.orig.nofix` | 拓扑修复前的原始表面 |
| `*.inflated.nofix` | 拓扑修复前的膨胀表面 |
| `*.qsphere.nofix` | 拓扑修复使用的快速球面 |
| `*.smoothwm.nofix` | 拓扑修复前的平滑白质表面 |
| `*.orig.premesh` | 初始网格生成前后相关中间表面 |
| `*.white.preaparc` | 皮层分区前的白质表面 |
| `*.pial.T1` | 仅依据 T1 得到的 pial 候选表面 |
| `*.pial.T2` | 使用 T2 辅助得到的 pial 候选表面 |

`nofix` 文件适合排查拓扑缺陷，不应代替最终 `white` 或 `pial` 进行常规统计。

### 4.4 曲率、拓扑与质量诊断文件

| 文件模式 | 含义 |
|---|---|
| `*.white.H`、`*.white.K` | 白质表面的平均曲率 H 和高斯曲率 K |
| `*.inflated.H`、`*.inflated.K` | inflated 表面的曲率 |
| `*.smoothwm.H.crv`、`*.smoothwm.K.crv` | 平滑白质表面的曲率数据 |
| `*.smoothwm.K1.crv`、`*.smoothwm.K2.crv` | 两个主曲率 |
| `*.smoothwm.BE.crv`、`C/FI/S.crv` | FreeSurfer 内部表面能量或形态诊断量 |
| `*.defects.pointset` | 检测到的拓扑缺陷点集 |
| `*.defect_borders` | 缺陷边界 |
| `*.defect_chull` | 缺陷凸包相关结果 |
| `*.defect_labels` | 缺陷标签 |
| `autodet.gw.stats.*.dat` | 灰白质边界自动检测统计 |

这些文件大多用于算法内部和失败排查。日常科研通常优先使用 `white`、`pial`、`sphere.reg`、`thickness`、`area`、`volume`、`curv` 和 `sulc`。

## 5. `label/`：皮层分区与标签

### 5.1 常用皮层分区

| 文件 | 含义 |
|---|---|
| `lh.aparc.annot`、`rh.aparc.annot` | Desikan-Killiany 分区，每个半球约 34 个皮层区 |
| `lh.aparc.a2009s.annot`、`rh.aparc.a2009s.annot` | Destrieux 2009 更细分区 |
| `lh.aparc.DKTatlas.annot`、`rh.aparc.DKTatlas.annot` | DKT atlas 皮层分区 |
| `lh.cortex.label`、`rh.cortex.label` | 被认定为皮层的顶点集合 |
| `lh.cortex+hipamyg.label`、`rh.cortex+hipamyg.label` | 皮层并包含相关海马/杏仁核边界处理的标签集合 |
| `lh.nofix.cortex.label`、`rh.nofix.cortex.label` | 拓扑修复前的皮层标签 |

`.annot` 是“每个顶点属于哪个脑区”的完整分区；`.label` 通常只是“哪些顶点被选中”的集合。

### 5.2 Brodmann 和 ex vivo 标签

| 文件模式 | 含义 |
|---|---|
| `lh.BA_exvivo.annot`、`rh.BA_exvivo.annot` | ex vivo Brodmann 分区投影 |
| `*.BA_exvivo.thresh.annot` | 经过阈值筛选的版本 |
| `*.BA1/BA2/BA3a/BA3b/BA4a/BA4p/BA6/BA44/BA45_exvivo.label` | 单独 Brodmann 区域标签 |
| 对应的 `*.thresh.label` | 更严格阈值版本 |
| `*.V1_exvivo.label`、`*.V2_exvivo.label` | 初级和次级视觉皮层标签 |
| `*.MT_exvivo.label` | MT 视觉运动区标签 |
| `*.entorhinal_exvivo.label`、`*.perirhinal_exvivo.label` | 内嗅和周嗅区域标签 |

### 5.3 MPM/VPNL 标签

`lh.FG1/FG2/FG3/FG4.mpm.vpnl.label`、`lh.hOc1/hOc2/hOc3v/hOc4v.mpm.vpnl.label` 及右半球对应文件，是基于概率图谱投影的梭状回和枕叶视觉区标签。`lh.mpm.vpnl.annot`、`rh.mpm.vpnl.annot` 将这些标签整合为 annotation。

### 5.4 颜色表

| 文件 | 含义 |
|---|---|
| `aparc.annot.ctab` | Desikan-Killiany 标签名称和颜色 |
| `aparc.annot.a2009s.ctab` | Destrieux 标签颜色表 |
| `aparc.annot.DKTatlas.ctab` | DKT 标签颜色表 |
| `BA_exvivo.ctab`、`BA_exvivo.thresh.ctab` | Brodmann 标签颜色表 |

颜色表用于把整数标签显示成可读名称和固定颜色，不是 MRI 图像。

## 6. `stats/`：可直接汇总的统计结果

| 文件 | 主要内容 | 常见用途 |
|---|---|---|
| `aseg.stats` | 皮层下结构体积、全脑体积和 eTIV 等 | 皮层下体积分析 |
| `brainvol.stats` | 全脑、灰质、白质、脑脊液等总体积 | 全脑指标 |
| `wmparc.stats` | 按皮层分区对应的白质体积 | 白质 ROI 分析 |
| `lh.aparc.stats`、`rh.aparc.stats` | Desikan-Killiany 每区面积、厚度、体积、曲率 | 最常用皮层 ROI 统计 |
| `*.aparc.a2009s.stats` | Destrieux 分区统计 | 细粒度 ROI 分析 |
| `*.aparc.DKTatlas.stats` | DKT 分区统计 | DKT ROI 分析 |
| `*.aparc.pial.stats` | 与 pial 分区/表面相关的统计 | pial 结果分析 |
| `*.BA_exvivo.stats` | Brodmann 区统计 | 功能解剖区域分析 |
| `*.BA_exvivo.thresh.stats` | 阈值版 Brodmann 统计 | 更严格区域分析 |
| `lh.curv.stats`、`rh.curv.stats` | 半球曲率总体统计 | 表面形态 QC |
| `lh.w-g.pct.stats`、`rh.w-g.pct.stats` | 白质-灰质对比度统计 | 组织对比/QC |
| `entowm.stats` | 内嗅区白质相关统计 | 内嗅区分析 |
| `vsinus.stats` | 静脉窦相关统计 | QC 和内部诊断 |
| `synthseg.vol.csv` | SynthSeg 标签体积表 | FreeSurfer 8 辅助体积分析 |
| `synthseg.tiv.dat` | SynthSeg 估计的颅内容积 | 体积归一化参考 |

`.stats` 文件包含以 `#` 开头的元数据和后续数据表。不要只按固定行号读取，优先使用 FreeSurfer 自带汇总工具，或按列名解析。

## 7. `scripts/`：运行记录和成功判定

| 文件 | 含义 | 是否重要 |
|---|---|---|
| `recon-all.log` | 全流程完整日志，失败时首先查看 | 非常重要 |
| `recon-all-status.log` | 各阶段状态与时间记录 | 非常重要 |
| `recon-all.done` | 成功完成标记 | 非常重要，但仍应结合核心输出检查 |
| `recon-all.cmd` | 实际运行过的命令 | 用于复现 |
| `recon-all.env` | 运行时环境变量 | 用于排查版本和路径问题 |
| `recon-config.yaml` | 当前版本使用的配置 | 用于复现和排查 |
| `build-stamp.txt` | FreeSurfer 构建版本 | 用于确认软件版本 |
| `lastcall.build-stamp.txt` | 最近一次调用时的软件构建版本 | 判断是否跨版本续跑 |
| `recon-all.local-copy` | recon-all 脚本的本地副本或运行记录 | 追踪实际实现 |
| `unknown-args.txt` | 未识别或兼容处理的参数记录 | 参数排障 |
| `patchdir.txt` | 补丁目录记录 | 版本排障 |
| `defect2seg.log` | 拓扑缺陷转换日志 | 表面失败排查 |
| `seg2cc.log`、`ponscc.cut.log` | 胼胝体、脑桥相关分割日志 | 分割排查 |
| `pctsurfcon.log` | 表面对比度相关日志 | 表面 QC |

判断成功时，不应只看目录是否存在。至少确认：

```text
scripts/recon-all.done
surf/lh.white
surf/rh.white
surf/lh.pial
surf/rh.pial
stats/aseg.stats
```

## 8. `tmp/`、`touch/`、`trash/`

### `tmp/`

存放临时文件。成功结束后为空是正常现象；异常中断时可能残留大文件。不要在任务运行期间删除。

### `touch/`

包含 `conform.touch`、`wmsegment.touch`、`lh.white.touch`、`rh.pial.touch`、`segstats.touch` 等步骤完成标记。FreeSurfer 会利用这些文件判断断点续跑位置。它们没有科研数值，不应作为分析输入，也不要为了“清理目录”随意删除。

### `trash/`

可能存放内部废弃或替换文件。正常为空并不表示缺失结果。

## 9. 如何查看结果

### 9.1 Freeview 同时查看体数据和表面

在已经激活 FreeSurfer 的 Linux/Docker 终端中：

```bash
freeview \
  -v /data/3_recon/SUBJECT_ID/mri/T1.mgz \
     /data/3_recon/SUBJECT_ID/mri/brainmask.mgz \
     /data/3_recon/SUBJECT_ID/mri/aseg.mgz:colormap=lut:opacity=0.35 \
  -f /data/3_recon/SUBJECT_ID/surf/lh.white:edgecolor=blue \
     /data/3_recon/SUBJECT_ID/surf/lh.pial:edgecolor=red \
     /data/3_recon/SUBJECT_ID/surf/rh.white:edgecolor=blue \
     /data/3_recon/SUBJECT_ID/surf/rh.pial:edgecolor=red
```

QC 时重点检查：

1. `brainmask.mgz` 是否误删脑组织或保留大量头皮。
2. `aseg.mgz` 的皮层下标签是否落在正确解剖位置。
3. `white` 是否沿灰白质边界。
4. `pial` 是否沿灰质与脑脊液边界，且没有进入硬脑膜、静脉窦或颅骨。
5. 左右半球表面是否完整、无明显大洞或跨越。

### 9.2 导出 pial 表面为 STL

```bash
mris_convert /data/3_recon/SUBJECT_ID/surf/lh.pial /data/3_recon/SUBJECT_ID/surf/lh.pial.stl
```

```bash
mris_convert /data/3_recon/SUBJECT_ID/surf/rh.pial /data/3_recon/SUBJECT_ID/surf/rh.pial.stl
```

`pial` 是皮层外表面，适合制作脑表面模型。`white` 是灰白质边界，不等同于脑的外轮廓。STL 不保存 MRI 强度、脑区名称和皮层厚度，只保存三角网格几何。

### 9.3 Python 读取表面、厚度和分区

```python
from pathlib import Path
import nibabel as nib

subject = Path("/data/3_recon/SUBJECT_ID")

vertices, faces = nib.freesurfer.read_geometry(subject / "surf" / "lh.pial")
thickness = nib.freesurfer.read_morph_data(subject / "surf" / "lh.thickness")
labels, color_table, names = nib.freesurfer.read_annot(subject / "label" / "lh.aparc.annot")

print("vertices:", vertices.shape)
print("faces:", faces.shape)
print("thickness:", thickness.shape)
print("regions:", [name.decode("utf-8") for name in names[:5]])
```

### 9.4 Python 读取 MGZ

```python
import nibabel as nib

image = nib.load("/data/3_recon/SUBJECT_ID/mri/aseg.mgz")
data = image.get_fdata()

print("shape:", data.shape)
print("voxel sizes:", image.header.get_zooms())
```

### 9.5 汇总多个受试者的统计表

```bash
asegstats2table \
  --subjects SUBJECT_001 SUBJECT_002 \
  --meas volume \
  --tablefile aseg_volume.tsv
```

```bash
aparcstats2table \
  --subjects SUBJECT_001 SUBJECT_002 \
  --hemi lh \
  --meas thickness \
  --tablefile lh_aparc_thickness.tsv
```

这些命令要求 `SUBJECTS_DIR` 指向包含受试者结果目录的上一级目录。

## 10. 有外部分割与无外部分割时如何解释

本项目保留两种 infant reconstruction 路线：

### 外部分割路线

```text
联影 brain/dk-struct/tissue
→ presurf 生成 masked.nii.gz 和 aseg.nii.gz
→ infant_recon_all --masked --segfile
```

此时最终 `aseg` 和部分后续结果受外部分割标签影响。

### nnUNet Mask 中间路线

```text
原始规范化 T1
→ nnUNet 脑 Mask
→ Mask 应用得到去头骨 T1
→ infant_recon_all --masked
```

此时 nnUNet 只负责脑提取，组织分割、皮层下分割和表面重建由 Infant FreeSurfer 自己完成。两条路线都可能产生 `white`、`pial`、`inflated`、`sphere` 和厚度统计，但分割来源不同，科研比较时必须在方法中明确记录，不能混作同一处理方案。

标准 `recon-all` 通常从未去头骨的 T1 开始，让 FreeSurfer 自己完成脑提取和后续步骤。它使用的 atlas、参数和适用年龄与 `infant_recon_all` 不同。

## 11. 哪些文件最值得保留

不建议手工删除 FreeSurfer 受试者目录。若只讨论归档优先级，最重要的是：

```text
mri/orig/
mri/T1.mgz
mri/brainmask.mgz
mri/aseg.mgz
mri/aparc+aseg.mgz
mri/wmparc.mgz
surf/lh.white
surf/rh.white
surf/lh.pial
surf/rh.pial
surf/lh.sphere.reg
surf/rh.sphere.reg
surf/lh.thickness
surf/rh.thickness
label/*.annot
stats/*.stats
scripts/recon-all.log
scripts/recon-all.done
```

但为了保证可复现、断点续跑和后续重新统计，实际项目应保留完整受试者目录，而不是只挑选上述文件。

## 12. 官方参考

- [FreeSurfer ReconAll Output File Descriptions](https://surfer.nmr.mgh.harvard.edu/fswiki/ReconAllOutputFiles)
- [FreeSurfer Morphometry and Reconstruction Tutorial](https://surfer.nmr.mgh.harvard.edu/fswiki/FsTutorial/MorphAndRecon)
- [FreeSurfer infantFS](https://surfer.nmr.mgh.harvard.edu/fswiki/infantFS)
- [FreeSurfer Surface Registration and Templates](https://surfer.nmr.mgh.harvard.edu/fswiki/SurfaceRegAndTemplates)


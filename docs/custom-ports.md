# 第三方库 ports 与兼容脚本：改了什么，为什么要改

本仓库优先使用 vcpkg 官方配方。小范围的安装兼容处理放在 `scripts/port-fixes/`，不复制官方 port。`ports/` 只放确需自定义的部分，由根目录 `vcpkg-configuration.json` 注册为 overlay。

以下以当前 baseline `eecf7c2a5db0c23fd0a9830007c9a0c26076ed74` 为参考。目前有 14 个自定义 ports；`at-spi2-core`、`ompl`、`fmt`、`icu`、`octomap`、`qtbase` 使用官方 port 加兼容脚本，`vtk` 改用本地 port（官方 port 停留在 ParaView 分支的 `9.3.0-pv5.12.1`）。`at-spi2-core`、`ompl`、`octomap`、`qtbase` 的兼容处理仅在 Linux 加载，fmt 的选项处理用于两平台，ICU 的标准修正仅用于 Windows。

**为什么要自己维护这些 port：** 只有当官方 registry 没有该库、官方 port 版本被上游/其它项目分支锁死（如 VTK 停在 ParaView 分支）、或官方同名 port 的行为与本项目需求不符（如 `python3` 需要自由线程 ABI 与 `CPython::Python`、`scintilla` 需要 Qt6 而非 Win32 构建、`cgal` 需要许可白名单）时，才在 `ports/` 建立或替换配方。官方 port 能解决的问题优先用官方 port + `scripts/port-fixes/` 兼容脚本，不复制整份配方。每个本地 port 的原因和验证范围在下方各节说明。

| Port | 版本 | 保留本地配方的主要原因 |
| --- | --- | --- |
| [cccorelib](#cccorelib) | 2024.04.10 | 补充点云算法库，适配 oneTBB 与共享库安装 |
| [coal](#coal) | 3.0.4 | 补充碰撞检测库，供 Pinocchio 共用 |
| [ifcopenshell](#ifcopenshell) | 0.8.6 | 补充 IFC C++ SDK，处理共享库导出与 OCCT 依赖 |
| [nodeeditor](#nodeeditor) | 3.0.16 | 补充 QtNodes，修复安装后头文件与依赖查找 |
| [pinocchio](#pinocchio) | 4.1.0 | 补充机器人算法库，明确启用 URDF 与 Coal 碰撞功能 |
| [saribbon](#saribbon) | 2.8.0 | 补充 Qt Ribbon 控件，修复编码、生成头与导出配置 |
| [scintillua](#scintillua) | 6.8 | 补充 Lua 着色库，与公共 Lua、LPeg、Lexilla 配套 |
| [tk](#tk) | 9.0.3 | 补充独立 Tk GUI 库，与公共 Tcl 配套 |
| [cgal](#cgal) | 6.2.1 | 按商用闭源要求审核模块与头文件，排除 GPL 模块及依赖它们的头文件 |
| [scintilla](#scintilla) | 5.6.9 | 将原 Win32 构建改为两平台共用的 Qt6 控件构建 |
| [lexilla](#lexilla) | 5.6.0 | 提供跨平台 CMake 包及 Scintillua 需要的支持层 |
| [tcl](#tcl) | 9.0.3 | 为 Linux 上独立构建 Tk 保留配置模板 |
| [vtk](#vtk) | 9.7.2 | 官方 port 停留在 ParaView 分支，改用上游最新稳定版；OCCT 不再依赖 VTK |

每个目录的 `vcpkg.json` 声明版本、依赖和 features；`portfile.cmake` 固定源码、校验值和构建选项；补丁或额外 CMake 文件记录实际差异。具体代码以这些文件为准。

## 版本由哪几层决定

| 层次 | 位置 | 作用 | 维护方式 |
| --- | --- | --- | --- |
| 官方 vcpkg 工具与 registry | `config.ini` 的 `VCPKG_ROOT` 指向的外部 checkout | 提供命令、官方 port 源码、补丁与 `versions` 数据 | 用户独立维护，本仓库脚本不修改它 |
| registry baseline | [vcpkg-configuration.json](../vcpkg-configuration.json) | 固定官方未 override 的传递依赖 | 本仓库决定，升级时显式修改 |
| `overrides` | [vcpkg.json](../vcpkg.json)、[vcpkg-modeling-suite.json](../vcpkg-modeling-suite.json) | 固定直接使用的官方库版本（含 `port-version`） | 本仓库决定 |
| 本地 overlay port | [ports/](../ports) | 官方没有或需替换/定制的 port | 本仓库自行维护 |
| 官方 port 兼容脚本 | [scripts/port-fixes/](../scripts/port-fixes) | 保留官方配方，仅注入选项或安装后处理 | 计入对应包 ABI |

官方 port 的源码、补丁与依赖由 vcpkg 维护；本仓库通过 baseline 和 `overrides` 选择版本。Qt 模块不单独 override，随 baseline 解析；Boost 只固定完整入口，各 `boost-*` 组件由 baseline 提供，升级时必须一起核对。未固定的传递依赖由 baseline 与依赖边求解，更新 baseline 后必须查看 `plan` 的完整结果。

## 当前维护版本（2026-12-18 重建后）

- **baseline**：`eecf7c2a5db0c23fd0a9830007c9a0c26076ed74`。
- 官方端口取 registry 最新版本；`overrides` 只保留三个兼容例外：
  - `openssl 3.6.5#2`：registry 当前 3.5.10 是从 EOL 3.6 回退的 LTS，版本号反而更低。
  - `fast-float 8.0.0#1`：本地 VTK 9.7.2 要求 8.x，9.0.0 被其 `find_package` 拒绝。
  - `octomap 1.10.1`：本地 coal 要求 1.x，2.0.1 与其 `find_package(octomap 1.8.0)` 不兼容。
- **本地 overlay ports**：cccorelib 2024.04.10、cgal 6.2.1#1、coal 3.0.4、ifcopenshell 0.8.6、lexilla 5.6.0、nodeeditor 3.0.16、pinocchio 4.1.0、python3 3.15.2、saribbon 2.8.0、scintilla 5.6.9、scintillua 6.8、tcl 9.0.3#3、tk 9.0.3、vtk 9.7.2。
- **关键官方库**：Qt 全套 6.12.1（Windows 10 支持的版本上限）、OpenCV 4.14.0、PCL 1.15.1、OCCT 8.0.1#1（不含 `vtk` feature）、Boost 1.92.0 随 baseline、fmt 12.2.0#1。
- `CPP_STANDARD_OVERRIDES = assimp=cpp17, vtk=cpp17`：assimp 是已验证的 IFC 比较运算符重载歧义回退；VTK 9.7.2 沿用 C++17，尚未按 C++20 重新实测（见下方 vtk 一节）。
- 安装树 `install_vc143_cpp20/`，triplet `x64-windows-v143-cpp20`。**Linux/WSL 本轮未验证**。

> 2026-12-17~18 的全量重建中，外部 vcpkg checkout 更新导致 `scripts/ports.cmake` 等构建脚本哈希变化，所有已安装包 ABI 失效，触发整轮重编。上表是重建完成后的最终状态。

**验证结果（2026-12-18）**：`python build.py verify --config both` 通过，Release 与 Debug 各 **27/27** 项消费用例全部通过（含 VTK 9.7.2 的 `vision`、OCCT/IFC、Qt、Python、Tcl/Tk 等）。报告位于 `BUILD_DIR/reports/verify-full.json`。Linux/WSL 本轮未验证。

## 升级流程

1. **判断归属**：库在 `ports/` 中 → 本地 port；否则为官方 port，先确认官方 registry 是否已含目标上游版本，再决定改 baseline/`overrides` 还是新建 overlay。官方 port 的兼容需求优先放进 `scripts/port-fixes/`。
2. **修改来源**：本地 port 改 `ports/<库>/vcpkg.json` + `portfile.cmake`（源码提交、校验值、补丁、选项），并同步根清单里的 `$comment` 与本文档；官方 port 改 baseline/`overrides`。
3. **验证补丁与依赖**：逐个确认现有补丁仍能应用且仍有必要；检查导出配置、DLL 导出、依赖声明。若影响一组库（Scintilla/Lexilla/Scintillua、Tcl/Tk、Pinocchio/Coal、urdfdom/urdfdom-headers），成组验证。
4. **构建**：`python build.py build`（Windows 用 `python`，Ubuntu/WSL 用 `python3`）；已安装且 ABI 未变的包会复用。
5. **消费验证**：`python build.py verify --config both`，并检查实际 DLL/共享库与加载路径；`python build.py licenses` 复核许可。
6. **标准与平台**：C++20 优先，只有确认无法编译才在 `CPP_STANDARD_OVERRIDES` 回退并记录；升级 Windows 依赖后同步评估 Ubuntu/GCC 16；Qt 保持 6.12.x 以满足 Windows 10。
7. **回退**：失败时回退 `vcpkg-configuration.json`、清单、`ports/`、`scripts/port-fixes/` 与本文档到升级前状态，重新 `plan`/`build`；不手工混合不同 baseline 的安装记录。

## at-spi2-core（官方 port）

本库最初由 OpenCV 的 `gtk` feature（仅 Linux 系统有效）间接引入，目前项目已不再使用该 feature。

**做了什么：** 直接使用固定 baseline 中的官方 `at-spi2-core` 2.44.1#5，不在 `ports/` 保存配方副本。生成的 Linux triplet 仅在构建这个库时加载兼容脚本：对 Release、Debug 的 `atspi-2.pc` 删除 `-DG_LOG_DOMAIN="dbind"` 的操作补充 `IGNORE_UNCHANGED`，其余调用转交原函数。脚本内容通过 `VCPKG_HASH_ADDITIONAL_FILES` 纳入包的缓存标识；Windows 不加载该脚本。

**为什么：** 当前生成的 `atspi-2.pc` 已不含该宏，官方配方仍要求替换必须产生修改。错误发生在配方执行期间，安装完成后的脚本来不及处理，因此在执行官方配方前安装这一处函数兼容处理。保留严格安装检查，不修改外部 vcpkg 或 registry 缓存；升级 baseline 后可重新评估并移除脚本。

实现：[兼容脚本](../scripts/port-fixes/at-spi2-core.cmake)、[triplet 生成](../scripts/config.py)。默认清单已关闭 OpenCV 的 `gtk`，不再通过该功能引入本库；其他清单需要时仍可使用这段兼容处理。

## fmt（官方 port）

**做了什么：** 保留官方 12.2.0#1 配方，仅为本 port 追加 `FMT_MODULE=OFF`。两平台仍按首选 C++ 标准编译常规 `fmt::fmt` 库；不提供额外的 `import fmt` 模块库。

**为什么：** 上游检测到 C++20 和较新 CMake 时默认启用模块库，Windows 共享构建生成无导出符号的 `fmt-module.dll`，无法通过严格安装检查。本项目使用普通头文件和 `fmt::fmt`，关闭额外模块即可保留 C++20，无需复制 port 或降低标准。脚本仅计入 fmt 的 ABI，严格检查照常执行。

实现：[fmt 选项脚本](../scripts/port-fixes/fmt.cmake)、[triplet 生成](../scripts/config.py)。

## octomap（官方 port）

**做了什么：** 保留官方 OctoMap 1.10.1 配方和 C++20。Linux 通过逐 port 配置加载 CMake 项目 hook，仅为 GNU C++ 添加 `-Wno-error=cpp`，保留预处理器警告及其余 `-Werror` 检查。两个脚本均计入 OctoMap 的 ABI，不改变公共 triplet，不复制配方或修改外部 vcpkg。

**为什么：** 上游 `Pointcloud.cpp` 用 `<ciso646>` 检测标准库，GCC 16 会提示该头文件已在 C++20 中移除；上游固定启用的 `-Werror` 将此兼容性警告升级为错误。上游还会重设 Debug、Release 的 flags，因此在项目层添加这一选项，保留工具链的其他设置。Ubuntu 26.04.1 / GCC 16.2.0 已通过 C++20 的 Debug、Release 构建与严格安装检查，不加入标准回退清单。

实现：[逐 port 选项](../scripts/port-fixes/octomap.cmake)、[CMake 项目 hook](../scripts/port-fixes/octomap-project.cmake)、[配置生成](../scripts/config.py)。

## qtbase（官方 port）

**做了什么：** 保留 Qt Base 6.11.2 官方配方，仅在 Linux/GNU 构建本 port 时，通过 CMake 项目 hook 为目标启用同级别的 GNU C++ 扩展模式。当前实际标准为 `gnu++20`，继续保留 C++20、int128 和所选 features。脚本通过既有逐 port 配置计入 Qt Base 的 ABI，不改变公共标准 hook 或 Windows 配置。

**为什么：** Qt 的 `qtypes.h` 在 libstdc++ 严格标准模式下不启用 `QT_SUPPORTS_INT128`，而 `qtypes.cpp` 又要求支持 int128 的编译器必须启用它。同一份源文件、相同 include 和编译选项在 GCC 16.2.0 的严格 `c++20` 下失败，在 `gnu++20` 下通过。通用标准 hook 执行后，再仅为 Qt Base 设置 `CXX_EXTENSIONS=ON`，让最终标准选项使用 GNU 模式；不降级到 C++17，不全局启用 GNU 扩展。

实现：[逐 port 选项](../scripts/port-fixes/qtbase.cmake)、[CMake 项目 hook](../scripts/port-fixes/qtbase-project.cmake)、[配置生成](../scripts/config.py)。

Ubuntu 26.04.1 / GCC 16.2.0 的 Debug、Release 已通过完整构建与严格安装检查，并通过完整 SDK 消费用例及 WSLg XCB 后端的 Qt 消费程序。保留的 2,378 条 Qt Base C++ 编译命令最终标准均为 `gnu++20`。

## icu（官方 port）

**做了什么：** 保留官方 ICU 78.3#2 配方。Windows 通过 `VCPKG_MAKE_OPTIONS` 覆盖 GNU Make 的 `COMPILE.cc`，保留原有 CRT、优化、调试和 include 选项，过滤旧的 C++ 标准参数后使用 INI 选择的标准。修正从已有的逐 port 标准文件加载，只计入 ICU 的 ABI；不修改公共 triplet 文本、上游源码或外部 vcpkg 配方。

**为什么：** ICU 的 `mh-msys-msvc` 在 `CXXFLAGS` 末尾追加 `-std:c++17`，会覆盖项目先传入的 C++20。此修正用于落实首选标准，不属于因源码不兼容而回退 C++17；Linux 不应用这段 MSVC 专用处理。

Windows/vc143 的 Release、Debug 已按 C++20 编译并通过 vcpkg 安装检查；两种配置各核对 519 条实际 C++ 编译命令，分别保留 `/MD`、`/MDd`。ICU 没有加入 C++17 回退清单。

Linux/GCC 16.2.0 的两种配置也已通过完整构建与消费验证，保留的 1,038 条实际 C++ 编译命令均使用 `c++20`，无需加载 MSVC 专用修正。

实现：[ICU 标准脚本](../scripts/port-fixes/icu-cxx-standard.cmake)、[逐 port 配置生成](../scripts/config.py)。

## cccorelib

**做了什么：** 增加共享 CCCoreLib 配方，连接同一安装树中的 TBB，关闭 Qt Concurrent 和 CGAL。补丁把旧 TBB 并行代码改为 oneTBB 的 `task_arena`、`parallel_for`，用原子变量保存并行计算状态；补齐 DLL/PDB 安装和 CMake 依赖导出。上游固定版本的 nanoflann 只作为私有构建依赖，不向消费者导出未安装的 nanoflann target，并处理其旧 CMake 策略与 CMake 4 的兼容问题。

**为什么：** 需要在点云距离、八叉树等运算中复用公共 oneTBB，同时让安装后的库能够独立被 `find_package(CCCoreLib)` 使用。仅下载并编译上游源码，不能解决旧 TBB 接口、并发状态及安装导出问题。这里包含并行实现调整，升级时需要检查数值结果与多线程行为。

实现：[配方](../ports/cccorelib/portfile.cmake)、[补丁](../ports/cccorelib/sdk.patch)。

## ompl（官方 port）

**做了什么：** 使用官方 2.0.2 配方，通过 `VCPKG_POST_PORTFILE_INCLUDES` 在配方执行完后清理空 `bin`、`debug/bin`。版本、补丁及构建选项由官方配方维护；官方已关闭 Python 绑定。

**为什么：** Linux 共享库安装到 `lib`，删除附带脚本后留下的空目录会触发严格安装检查。只删除确实为空的目录，非空目录保留。

实现：[空目录清理脚本](../scripts/port-fixes/remove-empty-bin.cmake)。

## vtk（本地 port）

**当前版本：** 上游 `9.7.2`，源码 `https://github.com/Kitware/VTK` tag `v9.7.2`，启用 `opengl`、`tbb` feature，模块范围接近官方 port 的 `StandAlone + Rendering + Views`。清单不启用 Python/Qt/MPI/CUDA/VTKm。

**做了什么：**

- 固定 9.7.2 GitHub archive 与校验值，替代官方 `9.3.0-pv5.12.1`（ParaView 5.12.0 分支，官方最新也只到 `#20`）。
- 关闭测试/示例/远程模块、Python 包装、Tk、Ospray；启用 OpenGL 相关模块与 TBB 后端。
- OCCT 侧关闭 `opencascade[vtk]`：不再编译 `TKIVtk`，`OpenCASCADEConfig.cmake` 不含 `find_dependency(VTK)`，VTK 作为独立库存在。
- 第三方依赖：`VTK_USE_EXTERNAL=OFF`，全部走 VTK 内置子树。VTK 9.7 会逐个 `find_package` 所有启用的第三方外部包，而 vcpkg registry 未全覆盖（`scn`、`token`、`ogg`、`theora` 等都没有对应 port），逐项禁用只能解决一部分；改为内置后一次性绕过整轮查找。
- 显式关闭 vcpkg 未提供的可选模块：`CommonArchive`、`fides`、`xdmf3`；并把新增的 `vtkWrapJavaScript-9.7`、`vtkWrapSerDes-9.7` 与既有工具一起移到 `tools/vtk`，避免安装后检查因 `bin/` 中的可执行文件失败。
- 依赖版本联动：`fast-float` 固定 8.0.0#1（见“当前维护版本”）；`double-conversion`、`eigen3`、`expat`、`exprtk`、`fmt`、`freetype`、`gl2ps`、`glew`、`hdf5[hl,zlib]`、`jsoncpp`、`libjpeg-turbo`、`liblzma`、`libpng`、`libxml2[zlib]`、`lz4`、`nlohmann-json`、`pegtl`、`pugixml`、`tiff`、`utfcpp`、`verdict`、`zlib` 由 registry 取最新。

**为什么保留本地 port：** 官方 vcpkg 的 VTK 停留在 ParaView 5.12 分支的 `9.3.0-pv5.12.1`，无论升级 baseline 还是加 override 都拿不到上游稳定版；而参数化建模渲染需要较新的 VTK。OCCT 不再依赖 VTK，使两者可以独立升级，未来由应用侧自建 OCCT→VTK 数据桥接（复用现有三角剖分与显示数据提取代码），不依赖 `TKIVtk`。

**标准说明：** 当前沿用 `vtk=cpp17`。VTK 9.3 的回退原因是内置 DIY2 使用 C++20 已移除的 allocator 成员；9.7 可能已修复，但本轮未按 C++20 重新实测，暂不回退或移除该例外。

**构建环境注意：** 仓库路径较深，qtdeclarative 的 `.rcc/qmlcache` 对象路径曾达到 262 字符超过 MAX_PATH(260)（`cl.exe` 的 `/Fo` 不接受），因此 `config.ini` 的 Windows `BUILD_DIR` 使用短路径 `D:/b`，构建树为 `D:\b\b`。VTK 全量 Debug+Release 构建约 50 分钟、占用数十 GB，需要预留磁盘空间。

实现：[配方](../ports/vtk/vcpkg.json)、[portfile](../ports/vtk/portfile.cmake)。

## coal

**做了什么：** 增加共享 Coal 配方，复用 Eigen、Boost、Assimp、Octomap 和 Qhull。补丁使用这些库导出的 CMake CONFIG 包；单独固定 JRL CMake 子模块。关闭 Python、ROS2、日志及旧 hpp-fcl 兼容层。

**为什么：** Pinocchio 的碰撞功能需要 Coal；明确依赖查找方式后，可以与其他库共用同一套几何和模型导入依赖。当前需要 C++ 碰撞 SDK，因此不引入额外 Python/ROS 接口。

实现：[配方](../ports/coal/portfile.cmake)、[补丁](../ports/coal/sdk.patch)。

## ifcopenshell

**做了什么：** 增加共享 C++ SDK 和 `IfcConvert`，使用 OCCT 8.0.1 后端，启用 IFC2X3、IFC4、IFC4X3_ADD2。修复几何内核、schema、序列化器等 Windows DLL 导出，向消费者传递必要宏、头文件路径和依赖；补齐 Boost 的直接依赖，包括只用头文件的组件。导出配置完整加载 OCCT 所需组件，并处理先查找 FoundationClasses 后再查找 IFC 的情况。沿用公共 Eigen 对齐设置，关闭 CGAL、Python 及其他未选后端。

**为什么：** 业务需要通过 C++ 读取 IFC、生成 OCCT 几何，并运行格式转换工具。上游工程能够编译不等于安装后的共享库可以完整链接；缺少导出符号、依赖组件或宏定义都会影响外部消费者。统一 Eigen 和 Boost 设置可保持公共依赖的 ABI 一致。

实现：[配方](../ports/ifcopenshell/portfile.cmake)、[依赖清单](../ports/ifcopenshell/vcpkg.json)、[补丁](../ports/ifcopenshell/sdk.patch)。

## nodeeditor

**做了什么：** 增加基于 Qt6 的共享 QtNodes，关闭示例、测试和文档。补丁补齐公开头文件所需的 include 路径、包版本文件以及对应 Qt 版本的依赖查找；同时修正部分 SVG 路径数据的格式。

**为什么：** 安装后的 QtNodes 应直接供外部项目使用，不要求消费者再手填上游源码中的内部目录。导出包需要找到构建时对应的 Qt，资源文件也需要能被 Qt SVG 正常读取。

实现：[配方](../ports/nodeeditor/portfile.cmake)、[补丁](../ports/nodeeditor/sdk.patch)。

## pinocchio

**做了什么：** 增加共享实现库及上游 interface targets，连接公共 Eigen、Boost、Coal。`urdf` feature 映射到 `BUILD_WITH_URDF_SUPPORT`，并声明 `urdfdom`、`urdfdom-headers`；根清单启用此 feature。保留模板实例化，关闭 Python、OpenMP、SDF、自动微分等未选功能。补丁使单元测试目录遵循 `BUILD_TESTING`，并在 MSVC 下为不可达分支增加 `__assume(0)`，处理 Debug 的 C4716 返回路径错误。

**为什么：** 机器人应用需要从真实 URDF 建模、进行运动学/动力学计算以及碰撞检测，不能只安装无 URDF 的核心头文件。依赖和导出必须与 Coal 共用同一套库；MSVC 的返回路径问题则需要针对性修复。

实现：[配方](../ports/pinocchio/portfile.cmake)、[feature 定义](../ports/pinocchio/vcpkg.json)、[补丁](../ports/pinocchio/sdk.patch)。

## saribbon

**做了什么：** 增加 Qt6 共享 SARibbonBar，关闭 FramelessHelper、SnapLayout、示例和测试。补丁为 MSVC 设置 UTF-8，将生成的版本头放在构建目录，按已有 `.ts` 文件生成翻译而不在构建时改写源码，并在安装包中声明 Qt 依赖；尊重调用方已选择的 C++ 标准。

**为什么：** 避免中文源码受系统代码页影响，减少 Release/Debug 构建对源文件的改写，并让安装后的 Ribbon 控件能通过导出包直接使用。未选窗口扩展不进入当前 SDK 的依赖范围。

实现：[配方](../ports/saribbon/portfile.cmake)、[补丁](../ports/saribbon/sdk.patch)。

## scintilla

**做了什么：** 保持 baseline 的 5.6.7 源码，添加 CMake 包装，编译上游 Qt6 `ScintillaEditBase` 共享控件，安装控件所需头文件，并导出 `Scintilla::ScintillaEditBase` 和 `Scintilla::Headers`。文档统一使用 UTF-8，复用上游 UTF-8 绘制、字符宽度和大小写处理；Qt 文本通过 `QString::fromUtf8()` / `toUtf8()` 转换，移除 `QTextCodec` 和 `qt5compat` 依赖。

**为什么：** baseline 原配方调用 Win32 的 MSBuild 工程；本项目需要 Windows 与 Ubuntu 使用同一套 Qt6 控件接口和 UTF-8 文本格式。新建文档沿用上游的 UTF-8 默认值，拒绝切换到其他代码页；GBK、Big5、Shift-JIS 等旧编码文件由应用在读写时转换。这里使用 Scintilla 自带 Qt 包装，不引入 QScintilla。

实现：[配方](../ports/scintilla/portfile.cmake)、[CMake 包装](../ports/scintilla/CMakeLists.txt)、[UTF-8 补丁](../ports/scintilla/utf8-only.patch)。

## lexilla

**做了什么：** 保持 baseline 的 5.4.6 源码，将 MSBuild 构建改为 CMake，构建完整 lexer 集合和 `lexlib` 支持层，安装相应头文件并导出 `Lexilla::Lexilla`。该库明确使用 PIC 静态库。

**为什么：** Scintillua 需要共用 Lexilla 支持层的 C++ 类，而这些类没有完整的 DLL 导出接口。PIC 静态支持库可以链接进共享 Scintillua，同时保留完整 Lexilla 功能；它是本 SDK 动态库默认策略的一个明确例外。

实现：[配方](../ports/lexilla/portfile.cmake)、[CMake 包装](../ports/lexilla/CMakeLists.txt)。

## scintillua

**做了什么：** 增加共享 Scintillua 的 CMake 构建和安装配置，连接公共 Scintilla 头文件、Lexilla、Lua、LPeg；公开 C API 的定义移到全局作用域，与头文件声明保持一致，内部类和状态保留在匿名命名空间。公开头文件在 Windows 下声明 DLL 导出或导入，并使用与实现一致的 `__stdcall`；Linux 使用默认调用约定和公开符号可见性。安装 lexer 脚本到 `share/scintillua/lexers`，导出 `Scintillua::Scintillua`。

**为什么：** 编辑器需要 Lua lexer 着色能力，并应与其他脚本模块共用 Lua、LPeg。上游头文件面向静态嵌入，DLL 实现的调用约定和匿名命名空间中的定义与公开声明不一致，MSVC C++20 会报告 C2375/C2733；对齐声明和定义后继续使用 C++20。库文件之外还必须提供 lexer 脚本；使用方要将 `scintillua.lexers` 属性指向安装后的脚本目录。

实现：[配方](../ports/scintillua/portfile.cmake)、[CMake 包装](../ports/scintillua/CMakeLists.txt)、[共享库 API 补丁](../ports/scintillua/shared-api.patch)。

## tcl

**做了什么：** 复制固定 baseline 的 Tcl 9.0.3 配方和原生补丁。新增的功能仅在 Unix 安装阶段：将 `tclConfig.sh` 保存为包含 `@TCL_PREFIX@`、`@TCL_SOURCE@` 占位符的模板，放到 `share/tcl`，供 Tk 使用。Windows 构建沿用原生实现，并按实际安装文件名探测 zlib 导入库（`libz.lib`/`libzd.lib`，zlib 1.4 由旧名 `z.lib`/`zd.lib` 改名而来）。

**为什么：** 原配方会清理这些带构建路径的配置脚本，而独立 Tk 构建又需要它们。模板可以在 Tk 自己的构建目录中填入当次路径，避免 Tk 读取 Tcl 的临时构建树；清理构建树或从二进制缓存恢复 Tcl 后仍有明确的配置输入。该路径已在 Ubuntu 26.04.1 / GCC 16.2.0 完成 Tcl、Tk 的 Debug、Release 构建与严格安装检查。

实现：[配方](../ports/tcl/portfile.cmake)，重点看 Unix 分支的模板保存代码。

## tk

**做了什么：** 增加与公共 Tcl 9.0.3 配套的共享 Tk。Windows 使用 NMake，Linux 使用 configure/make；下载固定 Tcl 源码仅用于取得私有头和构建规则，链接已安装的 Tcl。安装脚本、`wish` 和 `Tk::Tk` 配置。Windows 归档构建预先写入固定提交号的 `manifest.uuid`。

**为什么：** 当前需要独立 C/C++ Tk GUI 库，不能用 Python 的 tkinter feature 代替。Tk 依赖 Tcl 私有构建材料，但不应重新构建第二套 Tcl，或读取另一个 port 随时可能被清理的 buildtrees。归档中没有 Git 元数据，预写版本标识可以避免 NMake 失败或误读外层仓库。

Linux 额外修正两处实际构建问题：GCC 16 默认采用 C23，`strchr` 保留参数的 const 属性，字体回退代码改为通过指向可写字体名缓冲区的局部 `char*` 截断字符串，再交给只读指针使用；`vcpkg_make` 已将 `wish9.0` 安装到 `tools/tk/bin` 和 `tools/tk/debug/bin`，不再从不存在的顶层 `bin` 重复搬运工具。两种配置的编译与严格安装检查均已通过。

独立 Tcl/Tk 消费用例已在 WSLg 上通过 Release、Debug 运行验证，包括初始化、创建控件、处理事件和运行库路径检查。

实现：[配方](../ports/tk/portfile.cmake)、[Unix 字体指针补丁](../ports/tk/unix-font-const.patch)、[导出配置](../ports/tk/TkConfig.cmake)。

## cgal

**做了什么：** 保持 CGAL 6.2.1，增加安装白名单和逐文件检查，当前安装范围为经审核的 46 包、1454 个头文件子集。该范围是固定版本的审核结果，不以 LGPL 作为唯一准入条件。检查各文件实际适用的许可证与内部 include 依赖关系，安装后校验头文件路径清单 SHA256，并检查 `CGAL_LICENSE_ERROR` 开关。GMP、MPFR 和 Boost 使用公共依赖。该包只有头文件，迁移 CMake 配置后清理空 `lib` 目录。

**为什么：** 项目只选用在履行许可义务后允许商用闭源的 CGAL 模块与头文件，许可不限于 LGPL，也可纳入经审核的 BSL、BSD 等内容；GPL 模块及直接或间接依赖这些模块的头文件明确排除。普通全量安装不能表达这个要求。检查需要落实到实际安装内容，避免新增或残留未经选定的头文件。各文件分别按自身许可证分发；更换 CGAL 版本或扩充范围时必须重新核对名单与校验值，不能为通过安装而关闭检查。分发条件见 [许可说明](licensing.md)。

实现：[配方](../ports/cgal/portfile.cmake)、[限制安装补丁](../ports/cgal/restricted-sdk.patch)、[安装后核对](../ports/cgal/verify-inventory.cmake)。

## python3

**做了什么：** 固定上游 `v3.15.2` 及源码校验值。Windows 直接调用 PCbuild/MSBuild，Linux 调用 configure/make；构建 x64、无 GIL 的 Release/Debug 共享库，关闭 JIT、tail-call、pip 和测试模块。保留正常标准库以及 ctypes、decimal、SSL/hashlib、SQLite、zlib、bz2、lzma、zstd、XML 模块。libffi、mpdecimal、zlib、OpenSSL、SQLite3、zstd、bzip2、liblzma、Expat 均由 vcpkg 公共 ports 提供，使用对应 Release/Debug 动态库。保留 CPython 配套的内置 mimalloc 与 HACL。

**为什么：** 需要 CPython 3.15 自由线程接口，同时复用 SDK 已有的公共 C 库。Windows 设置 `KillPython=false`，跳过 PCbuild 的进程清理任务（该目标使用 MSBuild 内联任务，本机环境会因权限报 MSB4175）；补丁让扩展链接 vcpkg 导入库，不构建内置 Expat 或下载 CPython externals。Linux 显式传入库路径并限定 pkg-config 到当前配置的 SDK 目录，使用 `--with-system-expat`。安装时处理 DLL 依赖、相对 RUNPATH 与 sysconfig，使解释器和 SDK 可以整体搬迁。

当前明确不引入 Tcl/Tk、GNU Readline：Windows 使用 `IncludeTkinter=false`，Linux 在 `Setup.local` 中禁用 `_tkinter`、`readline`，同时传入 `--without-readline`；也不启用 curses、dbm/gdbm、系统 UUID 后端。此限制针对 CPython，不改变完整 SDK 中独立的 Tcl/Tk 包。内置 mimalloc 涉及自由线程运行时的内部接口，不直接替换为普通公共 mimalloc。

Linux 的 sysconfig 分别计算当前配置前缀和 SDK 公共前缀，移除不可搬迁的构建元数据。保留上游仅在 Release 生成的 `libpython3.so` 转发库，并为这项上游差异设置库数量检查策略；其余严格检查照常执行。

完整清单与单库清单都由本地配方控制版本，不能用 registry override 替代 overlay 的版本声明。

zlib 1.4 将导入库由 `z.lib`/`zd.lib` 改名为 `libz.lib`/`libzd.lib`，Windows 分支按实际文件探测（`libz` → `zs` → `z`），避免链接失败。官方 vcpkg 的 `python3` port 在本机无法替代本 overlay：它未设 `KillPython=false`，CPython 的 `KillPython` 目标使用 MSBuild 内联任务，在本机因权限报 `MSB4175`；且官方 port 不提供应用使用的 `cpython` 配置与 `CPython::Python` target，也不构建自由线程 ABI。因此 `python3` 继续保留本地 overlay。

3.15.2 继续使用 `3.15t` 自由线程 ABI 和原有安装路径。Windows 的公共依赖补丁适配新增的 Expat `xcs.c/xcs.h` 工程项，仍链接公共 Expat 2.9.0；Ubuntu 26.04 沿用 `--with-system-expat`，不构建内置 Expat。两平台的构建与暂存目录包含完整版本号，避免升级时复用旧版本对象文件。源码与补丁检查不能替代两平台实际编译及消费验证。

2026-10-27：Windows x64 / MSVC 19.44 的 3.15.2 Release、Debug 已通过源码构建、严格安装检查、独立解释器及 C++ 嵌入用例；九个公共 C 库的实际加载路径、Expat 上下文与位置接口、自由线程扩展及 Tk/Readline 禁用状态均通过检查。完整 SDK 两种配置各 27 项消费测试通过。pip 配置保持原样；本轮未构建 Ubuntu，也未重做 SDK 搬迁验证。

port 沿用官方名称 `python3`，因此官方 pybind11 等库对 `python3` 的依赖也会解析到本地 overlay。消费工程通过 `CPython::Python` 明确选择共享库和自由线程 ABI，pybind11 只提供头文件，不另找系统 Python；单库清单 `vcpkg-python3.json` 不包含 pybind11。

安装后通过 `find_package(cpython CONFIG REQUIRED)` 和 `CPython::Python` 使用共享库，target 提供自由线程宏和 Debug 宏。Windows 解释器位于 `tools/python3/python.exe`、`tools/python3/debug/python_d.exe`；Linux 对应 `tools/python3/python3.15t`、`tools/python3/debug/python3.15td`。嵌入式宿主应使用 PyConfig 指向对应解释器的标准库目录。

实现：[入口](../ports/python3/portfile.cmake)、[Windows](../ports/python3/windows.cmake)、[Linux](../ports/python3/linux.cmake)、[统一公共依赖补丁](../ports/python3/public-libraries.patch)。

## 维护这些 ports 时看什么

升级一个库时，先核对配方里的源码提交、归档校验、依赖和选项，再检查补丁是否仍有必要。所有配方、补丁和辅助源码均在本仓库内；补丁来源与具体改动保留在各 port 的源码、版权文件和 Git 历史中。

构建、单库选择和消费验证统一见 [README 命令](../README.md#命令)，各 port 不重复列出操作命令。消费者代码位于 [tests](../tests/CMakeLists.txt)。

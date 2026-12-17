# C++ 共享依赖与构建环境

使用 [vcpkg](https://github.com/microsoft/vcpkg) 清单模式预先构建一组 C/C++ 第三方依赖，并安装到固定目录，供多个兼容的 C++ 项目重复使用。这样可以避免每个项目都重新下载和构建相同的依赖。

更完整的背景和使用示例见 [blog.md](blog.md)。

## 项目内容

- `vcpkg.json`：第三方依赖清单及版本配置。
- `vcpkg-configuration.json`：本地 registry、overlay ports 和 overlay triplets 配置。
- `vcpkg/ports`：项目维护的自定义 vcpkg ports，例如 [cckit](https://github.com/xrui94/cckit)(自己的C++代码)。
- `vcpkg/triplets`：项目维护的目标平台配置，例如 Linux 动态库和 Emscripten。

## 前置条件

- 已准备好 vcpkg 命令行工具（具体安装配置方式，参考 [vcpkg](https://learn.microsoft.com/zh-cn/vcpkg/) 官方文档），并能在终端运行 `vcpkg`。
- 已安装对应目标平台的 C/C++ 编译工具链。
- 构建 Emscripten/WebAssembly 依赖前，先安装 Emscripten SDK 并设置 `EMSDK`。

首次构建依赖仍需从上游下载源码或二进制文件。网络不稳定时，可按需配置代理。安装完成后，消费者项目通常只需访问本地共享目录；升级或添加依赖时则需要重新安装。

如果需要通过 HTTP/HTTPS 代理访问上游，可在运行 `vcpkg install` 的终端中设置代理环境变量。请将示例中的地址和端口替换为本机代理软件实际提供的 HTTP 代理地址。

Windows PowerShell：

```powershell
$env:HTTP_PROXY = "http://127.0.0.1:6864"
$env:HTTPS_PROXY = "http://127.0.0.1:6864"
```

Linux shell（bash/zsh）：

```bash
export HTTP_PROXY="http://127.0.0.1:6864"
export HTTPS_PROXY="http://127.0.0.1:6864"
```

以上设置仅对当前终端会话及其启动的进程生效；如果希望每次打开终端都生效，可将对应设置加入 PowerShell 配置文件或 `~/.bashrc` / `~/.zshrc`。

## 安装依赖

在仓库根目录（包含 `vcpkg.json` 的目录）运行对应平台的命令。`--x-install-root` 指安装树根目录，vcpkg 会在其中按 triplet 建立子目录；该选项在当前 vcpkg 中是实验性参数，建议固定 vcpkg 版本并在升级后重新确认其行为。

### Windows x64

```powershell
vcpkg install `
  --triplet x64-windows `
  '--x-install-root=C:\env\libcpp\vcpkg-x64-windows'
```

实际安装目录为 `C:\env\libcpp\vcpkg-x64-windows\x64-windows`，其下包含 `include`、`lib`、`bin` 和 `share`。

### Linux x64

```bash
vcpkg install --triplet x64-linux-dynamic \
  --x-install-root="$HOME/MySpace/env/libcpp/vcpkg"
```

实际安装目录为 `$HOME/MySpace/env/libcpp/vcpkg/x64-linux-dynamic`。省略 `--x-install-root` 时，manifest 模式默认安装到仓库下的 `vcpkg_installed/x64-linux-dynamic`。

### Emscripten / WebAssembly

先设置 Emscripten SDK 环境，再运行安装命令：

```powershell
$env:EMSDK = 'C:\env\emsdk'
vcpkg install --triplet wasm32-emscripten `
  '--x-install-root=C:\env\libcpp\vcpkg'
```

实际安装目录为 `C:\env\libcpp\vcpkg\wasm32-emscripten`。省略 `--x-install-root` 时，默认目录为仓库下的 `vcpkg_installed/wasm32-emscripten`。

不同操作系统、架构和 triplet 的依赖产物不能互相替代，应分别安装并为消费者项目选择匹配的目录。

## 在 CMake 项目中使用

将 `CMAKE_PREFIX_PATH` 指向对应 triplet 的实际安装目录。例如 Windows x64：

```powershell
cmake -S . -B build `
  -DCMAKE_PREFIX_PATH="C:/env/libcpp/vcpkg-x64-windows/x64-windows"

cmake --build build --config Release
```

也可以在 `CMakePresets.json` 或 `CMakeUserPresets.json` 的 `cacheVariables` 中设置相同的 `CMAKE_PREFIX_PATH`。

然后使用依赖提供的 CMake package 和导入目标：

```cmake
find_package(fmt CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE fmt::fmt)
```

优先使用导入目标，而不是手工拼接头文件和库文件路径，以保留传递依赖和编译配置。使用动态库时，还需确保运行程序时能够找到对应的共享库或 DLL。

## Docker 与 CI/CD

可以在有网络的构建环境中预装依赖，再将依赖目录和匹配的编译工具链打包到构建镜像中，供无法访问外网的 CI 环境使用。镜像中的依赖必须匹配 CI 的操作系统、架构、编译器和 triplet。

容器本身通常不需要 Docker 命令；由 CI runner 或宿主机负责构建和运行镜像。只有需要在容器内再构建镜像等特殊场景时，才需要配置 Docker-in-Docker 或挂载宿主机 Docker socket。

预装第三方依赖不会自动提供对内部 Git 仓库的访问权限。CI 应通过受控的 SSH 凭据或 HTTPS token 获取内部源码，并通过流水线制品传递各个内部项目的构建产物；不要将凭据写入镜像。当前仓库未包含 Dockerfile，镜像构建命令需在提供 Dockerfile 的构建上下文中执行。

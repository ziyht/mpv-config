# mpv-glass

mpv 的界面配置项目，基于 uosc 修改而来，界面脚本名为 ui_glass。标题栏、弹出菜单和播放列表使用液态玻璃效果，着色器为 `shaders/liquid-glass.glsl`。带有 FHDR（SDR 转 HDR 亮度增强，三档方案）功能；需要 vo=gpu-next。

## 安装

1. `git clone git@github.com:ziyht/mpv-glass.git ~/.config/mpv-glass` —— 把项目克隆到 `~/.config/mpv-glass`。
   （SSH 不可用时改用 HTTPS：`git clone https://github.com/ziyht/mpv-glass.git ~/.config/mpv-glass`）
2. `~/.config/mpv-glass/install.sh` —— 把项目链接为 mpv 的配置目录 `~/.config/mpv`。

## 验证

启动 mpv 查看界面。

## 更新

在 `~/.config/mpv-glass` 目录下执行 `git pull`。

## 卸载

运行 `~/.config/mpv-glass/install.sh --uninstall`。

## install.sh 其他选项

- `--target <路径>`：指定链接目标位置（默认 `~/.config/mpv`）。
- `--force`：目标是指向别处的软链接时，替换为指向本项目。
- `--backup`：目标是真实目录或文件时，先改名为 `<目标>.bak.<时间戳>` 再链接。
- `--help`：显示帮助。

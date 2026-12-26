# mpv-glass

mpv 的界面配置项目，基于 uosc 修改而来，界面脚本名为 ui_glass。标题栏、弹出菜单和播放列表使用液态玻璃效果，着色器为 `shaders/liquid-glass.glsl`。带有 FHDR（SDR 转 HDR 亮度增强，三档方案）功能；需要 vo=gpu-next。

## 安装

```bash
curl -fsSL https://raw.githubusercontent.com/ziyht/mpv-glass/main/install.sh | bash
```

## 验证

启动 mpv 查看界面。

## 更新

再次运行同一条命令。

## 卸载

运行 `~/.config/mpv-glass/install.sh --uninstall`。

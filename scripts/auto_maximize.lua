-- auto_maximize.lua (2026-11-13)
-- 超屏源自动最大化窗口(非全屏) —— 替代 mpv.conf 原 [auto_maximize] 条件 profile
-- 原 profile 的问题:cond 引用 display-width/height,该属性跟随【当前窗口】实时变化(并非屏幕物理分辨率,
-- 原 profile 注释理解有误)。4K 源最大化动画途中 display-height 瞬时 ≥ 视频高(2160) → cond 翻假 →
-- profile-restore 还原 → 窗口缩回 → cond 又真 → 再最大化 → 死循环振荡(窗口反复弹跳,
-- ui_glass 窗口边框在窗口态反复出现 = "四周黑边闪烁",时间线反复 obstructed = "细条时有时无")。
-- 本脚本一次性判定:file-loaded 后延迟 0.15s(等窗口/视频参数就绪),视频任一维度超过当时窗口即
-- set window-maximized=yes,之后不再干预 → 不可能振荡。macOS 该属性单向(设 no 不还原),与原行为一致。
-- 阈值随当时窗口自适应(14"/外接屏等场景下窗口即屏幕适配结果),保留原设计意图。

mp.register_event('file-loaded', function()
    mp.add_timeout(0.15, function()
        local vw = mp.get_property_number('video-params/w', 0)
        local vh = mp.get_property_number('video-params/h', 0)
        local dw = mp.get_property_number('display-width', 0)
        local dh = mp.get_property_number('display-height', 0)
        if vw > 0 and dw > 0 and (vw > dw or vh > dh) then
            mp.set_property('window-maximized', 'yes')
        end
    end)
end)

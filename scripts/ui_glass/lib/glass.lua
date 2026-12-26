-- 2026-12-21 patch: 液态玻璃底板（Liquid Glass）—— 标题栏（elements/TopBar）与弹出菜单（elements/Menu）共用。
-- 2026-12-13 初版写在 TopBar.lua 里，现抽出成模块：
--   · plate()  画一块底板：能交给着色器就只叠一层淡着色（真模糊），否则画纯 OSD 材质（glass_fallback）
--   · 着色器 = 仓库 shaders/liquid-glass.glsl，本模块加载时装进 glsl-shaders（lg_on=0 时四个 pass 全部跳过）
--   · 一帧的流程：各元素在 render 里 plate() 登记底板 → 所有元素画完后 flush()（lib/utils.lua 的 render 末尾）
--     把这一帧的全部矩形一次交给着色器；标题栏不再自己提交。
-- 坐标：ui_glass 画布 display.width/height 对应整个窗口。着色器挂在 OUTPUT 钩子上，钩子拿到的纹理只有视频画面那一块
--   （有黑边时比窗口小），所以「画布坐标 ÷ 画布宽高」还要再换算进画面在窗口里占的那一块（见 flush）。
-- lg_u = 布局倍率 = 最高一块标题栏底板的高度 ÷ 70（4K/5K 档的胶囊 / 圆钮高 70px = 1，1080p 档 ≈ 0.67）；
--   着色器里的线宽 / 过渡带 / 投影按它缩放。菜单这类大面板不参与定倍率（否则倍率会被面板高度带跑）。
-- 矩形分两类交给着色器：
--   · 顶栏区（band）：顶部一条横带内早退，和初版一样，只在 lg_band 内逐像素算距离
--   · 窗口（window）：菜单链的包围盒（外扩一圈投影 / 亮边的范围）lg_mx/y/w/h；横带和窗口之外的像素直接跳过，
--     所以菜单开在屏幕下半部也不会让整屏都走进模糊合成
local Glass = {}

Glass.SLOTS = 16 -- 着色器里的槽位数（lg_0 … lg_15，改它要同步改 shaders/liquid-glass.glsl）
Glass.CORNER = 0.28 -- 方形底板的圆角（= 底板高度 × 该比例；0.5 = 胶囊）

local g = {
	state = 'off', on = false, sig = nil, rects = {}, owners = {}, u = nil, sent_slots = 0,
	-- 2026-12-26 减少着色器重载：只提交有可见变化的参数；连续动画按小步长取整，停稳后再提交精确值
	anim_count = 0, -- 正在运行的 tween 数量（lib/utils.lua 的 tween 登记），>0 表示动画中
	prev_raw = nil, -- 上一帧的精确数值（用于识别哪些字段真的在变）
	qvals = nil, -- 上一帧取整后的字段文本（未变化的字段沿用它，避免整帧取整）
	exact_kv = nil, -- 最近一帧的精确参数文本，停稳时补交
	exact_sig = nil,
	exact_slots = 0,
	pending = false, -- 精确值还没提交（当前提交的是取整值）
	last_exact_time = nil,
	-- 2026-12-26: 玻璃风格 / 自动压暗（右键菜单可切，持久化在 main.lua）
	style = 'classic', -- 'classic' | 'liquid'
	auto_dim = 'auto', -- 'auto'（默认关） | 'yes'（亮画面压暗） | 'no'
	acc_gen = 1, -- 自动压暗时间平滑的重置代号（切换风格/开关时 +1）
}
local settle_timer = nil

local function send(list, action, value)
	mp.command_native_async(value and {'change-list', list, action, value} or {'change-list', list, action}, function() end)
end

-- 动画期间只量化这些数值字段：位置/尺寸/圆角/窗口盒/横带按 0.5 像素，透明度按 1/20，布局倍率按 0.01
local function quant_key(k)
	if k:match('^lg_%d+a$') then return 'a' end
	-- 压暗比例单步 0.01，动画期间不会超过目标值（文字透明度仍按 1/20）
	if k:match('^lg_%d+d$') then return 'd' end
	if k == 'lg_band' then return 'y' end
	if k == 'lg_mx' or k == 'lg_mw' then return 'x' end
	if k == 'lg_my' or k == 'lg_mh' then return 'y' end
	if k == 'lg_u' then return 'u' end
	local f = k:match('^lg_%d+([xywhr])$')
	if f then return f end
	return nil
end

local function quantize(v, kind, W, H, vw, vh)
	if kind == 'a' then
		return math.floor(v * 20 + 0.5) / 20
	elseif kind == 'd' then
		return math.floor(v * 100 + 0.5) / 100
	elseif kind == 'u' then
		return math.floor(v * 100 + 0.5) / 100
	elseif kind == 'x' then
		local step = 0.5 / math.max(W * vw, 1e-6)
		return math.floor(v / step + 0.5) * step
	elseif kind == 'y' then
		local step = 0.5 / math.max(H * vh, 1e-6)
		return math.floor(v / step + 0.5) * step
	end
	return v
end

-- 字段文本格式与旧版保持一致：坐标/尺寸 5 位小数，透明度 2 位，倍率 3 位，k/on/pq 整数
local function fmt_key(k, v)
	if k:match('^lg_%d+[ad]$') then return ('%.2f'):format(v) end
	if k == 'lg_u' then return ('%.3f'):format(v) end
	if k == 'lg_white' then return ('%.4f'):format(v) end
	if k == 'lg_on' or k == 'lg_pq' or k == 'lg_style' or k == 'lg_autodim' or k == 'lg_acc_paused' or k == 'lg_acc_gen'
		or k:match('^lg_%d+[kg]$') then return tostring(v) end
	return ('%.5f'):format(v)
end

local function serialize(kv)
	local parts = {}
	for k, v in pairs(kv) do parts[#parts + 1] = k .. '=' .. v end
	table.sort(parts)
	return table.concat(parts, ',')
end

local function cancel_settle()
	if settle_timer then settle_timer:kill() settle_timer = nil end
end

local function flush_exact()
	settle_timer = nil
	local kv, sig = g.exact_kv, g.exact_sig
	if not kv or not sig or sig == g.sig then return end
	g.sig, g.on, g.pending, g.sent_slots = sig, true, false, g.exact_slots
	send('glsl-shader-opts', 'add', sig)
end

local function schedule_settle()
	cancel_settle()
	settle_timer = mp.add_timeout(0.12, flush_exact)
end

function Glass.anim_begin()
	g.anim_count = (g.anim_count or 0) + 1
end

function Glass.anim_end()
	g.anim_count = math.max(0, (g.anim_count or 0) - 1)
	-- 动画收尾那一帧按静态处理，直接提交精确值
	g.last_exact_time = nil
end

local function effective_auto_dim(style, auto_dim)
	-- 2026-12-26: 参考项目的「液态」主题不压暗面板（ACC 在 Liquid 下只作用于第二层控件，而该主题 control_glass=0），
	-- 实测面板透光率约 0.97；这里 auto 改为默认关，只有显式选「开」才在亮画面压暗底色（可读性优先于透明度时用）。
	return auto_dim == 'yes'
end

-- 设置玻璃风格 / 自动压暗（main.lua 启动读取配置和 state 后调用；菜单切换时再次调用）
function Glass.configure(style, auto_dim)
	local new_style = style == 'liquid' and 'liquid' or 'classic'
	local new_auto = (auto_dim == 'yes' or auto_dim == 'no') and auto_dim or 'auto'
	if new_style ~= g.style or effective_auto_dim(new_style, new_auto) ~= effective_auto_dim(g.style, g.auto_dim) then
		-- 重置自动压暗的时间平滑缓冲（新风格第一帧直接取目标亮度）
		g.acc_gen = (g.acc_gen % 65000) + 1
	end
	g.style, g.auto_dim = new_style, new_auto
end

function Glass.get_style() return g.style end
function Glass.get_auto_dim() return g.auto_dim end

local function fmt(v) return ('%.5f'):format(v) end

-- HDR 下 OSD 的白位（尼特）：sub-hdr-peak 设了就是它（字幕 / OSD 白按它出），否则是参考白
local function osd_white()
	local nits = mp.get_property_number('options/sub-hdr-peak') or 0
	if nits <= 0 then nits = mp.get_property_number('options/hdr-reference-white') or 203 end
	return nits
end

-- ST 2084（BT.2100 table 5）：尼特 → PQ 码值
local function pq_code(nits)
	local m1, m2 = 2610 / 16384, 2523 / 4096 * 128
	local c1, c2, c3 = 3424 / 4096, 2413 / 4096 * 32, 2392 / 4096 * 32
	local y = math.pow(math.max(nits or 203, 1e-6) / 10000, m1)
	return math.pow((c1 + c2 * y) / (1 + c3 * y), m2)
end

-- 没有标题栏底板在场时的布局倍率：按标题栏主标题底板的高度算（与 TopBar 同一公式），再不行用上次用过的
local function layout_u(hmax)
	if hmax > 0 then
		g.u = math.max(0.5, math.min(2, hmax / 70))
	elseif not g.u then
		local bar = Elements and Elements.top_bar
		local plate = bar and bar.font_size and round(bar.font_size * 1.75) or 0
		g.u = plate > 0 and math.max(0.5, math.min(2, plate / 70)) or 1
	end
	return g.u
end

-- 2026-12-23 patch: 玻璃底板能画的范围 = 视频画面在窗口里占的一块（x0, y0 = 左上角，w, h = 宽高），
-- 元素摆放底板（标题栏的全部内容、弹出菜单）时以它为界，不伸进黑边。
-- 画面太小（宽或高不足窗口一半，比如横屏里的竖屏视频）放不下这些内容的，照旧返回整个窗口。
function Glass.area()
	local x0, y0, w, h = 0, 0, display.width, display.height
	local dim = mp.get_property_native('osd-dimensions') or {}
	local vw, vh = w - (dim.ml or 0) - (dim.mr or 0), h - (dim.mt or 0) - (dim.mb or 0)
	if vw >= w / 2 and vh >= h / 2 then x0, y0, w, h = dim.ml, dim.mt, vw, vh end
	return x0, y0, w, h
end

-- 把这一帧登记的底板交给着色器；一个都没登记就关掉着色器
function Glass.flush()
	local rects, owners = g.rects, g.owners
	-- 每个元素这一帧登记的底板里最大的不透明度（看门狗用）
	local owner_a = {}
	for i = 1, #rects do
		local o, a = rects[i][9], rects[i][5]
		if o and a > (owner_a[o] or 0) then owner_a[o] = a end
	end
	g.rects, g.owners, g.last_owners, g.last_owner_a = {}, {}, owners, owner_a
	if g.state ~= 'loaded' or display.width <= 0 then return end
	-- 完全不可见的矩形不提交（plates 正常不会登记它们，这里再兜底一次）
	local vis = {}
	for i = 1, #rects do
		local r = rects[i]
		-- 不透明度按 %.2f 提交；< 0.005 会写成 0.00（完全透明），同样视为不可见
		if (r[5] or 0) >= 0.005 and r[3] > 0 and r[4] > 0 then vis[#vis + 1] = r end
	end
	rects = vis
	if #rects == 0 then
		cancel_settle()
		g.prev_raw, g.qvals, g.exact_kv, g.exact_sig, g.pending = nil, nil, nil, nil, false
		if g.on then
			g.on, g.sig = false, nil
			send('glsl-shader-opts', 'add', 'lg_on=0')
		end
		return
	end
	local W, H = display.width, display.height
	-- 视频画面在窗口里占的一块（左上角和宽高，都是窗口的比例）。全屏放有黑边的片子时画面比窗口小，
	-- 玻璃底板的坐标要按它换算，否则底板会朝画面那边挤过去，和字错开（黑边本身不经着色器，那里只剩 OSD 的淡着色）
	local dim = mp.get_property_native('osd-dimensions') or {}
	local vx, vy, vw, vh = 0, 0, 1, 1
	if (dim.w or 0) > 0 and (dim.h or 0) > 0 then
		vx, vy, vw, vh = dim.ml / dim.w, dim.mt / dim.h,
			(dim.w - (dim.ml or 0) - (dim.mr or 0)) / dim.w, (dim.h - (dim.mt or 0) - (dim.mb or 0)) / dim.h
		if vw <= 0 then vx, vw = 0, 1 end
		if vh <= 0 then vy, vh = 0, 1 end
	end
	-- 画布坐标 → 画面坐标 ÷ 画面宽高
	local function fx(x) return (x / W - vx) / vw end
	local function fy(y) return (y / H - vy) / vh end
	local raw, band, box, hmax = {}, 0, nil, 0
	for i = 1, #rects do
		local r, p = rects[i], 'lg_' .. (i - 1)
		raw[p .. 'x'], raw[p .. 'y'] = fx(r[1]), fy(r[2])
		raw[p .. 'w'], raw[p .. 'h'] = fx(r[1] + r[3]) - fx(r[1]), fy(r[2] + r[4]) - fy(r[2])
		raw[p .. 'r'] = r[7] / H / vh
		raw[p .. 'a'] = math.max(0, math.min(1, r[5]))
		-- k：0 / 1 = 顶栏小底板（深色 / 奶灰），2 = 菜单这类整块面板 / 指定按面板材质画的小底板
		--   （深色、不做上下渐变、多透出画面，见着色器）
		raw[p .. 'k'] = (r[10] or (not r[8] and not r[6])) and 2 or (r[6] and 1 or 0)
		raw[p .. 'g'] = r[8] and 1 or 0 -- 相邻底板融合候选（顶栏小底板）
		-- 2026-12-26: 被压暗的上一级菜单（只在液态风格用着色器按比例压暗玻璃合成结果；其余底板 0）
		raw[p .. 'd'] = math.max(0, math.min(1, r[11] or 0))
		if r[8] then
			-- 顶栏区：横带盖到它的底边
			band = math.max(band, r[2] + r[4])
			hmax = math.max(hmax, r[4])
		else
			-- 窗口：所有面板的包围盒
			local x2, y2 = r[1] + r[3], r[2] + r[4]
			box = box and {math.min(box[1], r[1]), math.min(box[2], r[2]), math.max(box[3], x2), math.max(box[4], y2)}
				or {r[1], r[2], x2, y2}
		end
	end
	local u = layout_u(hmax)
	-- 上次用到、这次空出来的槽位清零（其余槽位是着色器里的默认值 0）
	for i = #rects + 1, g.sent_slots do raw['lg_' .. (i - 1) .. 'w'] = 0 end
	if box then
		-- 外扩 64 × 倍率像素：投影 + 亮边的作用范围（着色器里 d > 48u 就不管了，投影再多一点）
		local pad = 64 * u
		local x1, y1, x2, y2 = math.max(0, box[1] - pad), math.max(0, box[2] - pad), math.min(W, box[3] + pad), math.min(H, box[4] + pad)
		raw['lg_mx'], raw['lg_my'] = fx(x1), fy(y1)
		raw['lg_mw'] = math.max(0, fx(x2) - fx(x1))
		raw['lg_mh'] = math.max(0, fy(y2) - fy(y1))
	else
		raw['lg_mw'] = 0
	end
	raw['lg_on'] = 1
	raw['lg_u'] = u
	raw['lg_band'] = math.max(0, (math.min(1, (band + 64) / H) - vy) / vh)
	-- 2026-12-26: 风格 / 自动压暗 / 时间平滑参数
	raw['lg_style'] = g.style == 'liquid' and 1 or 0
	raw['lg_autodim'] = effective_auto_dim(g.style, g.auto_dim) and 1 or 0
	raw['lg_acc_paused'] = mp.get_property_bool('pause', false) and 1 or 0
	raw['lg_acc_gen'] = g.acc_gen
	if mp.get_property('video-target-params/gamma') == 'pq' then
		-- 输出是 PQ（target-colorspace-hint 下 SDR 片也是）。着色器里的「白」锚定在 OSD 白位（= 白字的亮度：
		--   sub-hdr-peak，没设则是 hdr-reference-white），而不是画面的白位。
		--   FHDR（sdrboost，inverse-tone-mapping）会把 SDR 画面白拉到 target-peak：画面白 ≠ 字白。若跟着画面白位走，
		--   玻璃在亮画面上只按比例压暗，底板仍比白字亮得多（2026-12-13 实测：lg_white=2000 nit 时标题胶囊发白、白字读不出）。
		raw['lg_pq'] = 1
		raw['lg_white'] = pq_code(osd_white())
	end
	local exact_kv = {}
	for k, v in pairs(raw) do exact_kv[k] = fmt_key(k, v) end
	local exact_sig = serialize(exact_kv)
	local now = mp.get_time()
	if exact_sig == g.exact_sig then
		-- 参数没变：静态帧绝不重复提交；若动画已停、上次只提交了取整值，趁这一帧补上精确值
		local still_anim = (g.anim_count or 0) > 0
			or (g.last_exact_time ~= nil and now - g.last_exact_time < 0.05)
		if not still_anim and g.pending and g.exact_kv and g.exact_sig ~= g.sig then
			cancel_settle()
			flush_exact()
		end
		return
	end
	local prev_raw, prev_qvals = g.prev_raw, g.qvals
	local prev_time = g.last_exact_time
	g.exact_kv, g.exact_sig, g.exact_slots = exact_kv, exact_sig, #rects
	g.prev_raw, g.last_exact_time = raw, now
	local animating = (g.anim_count or 0) > 0
		or (prev_raw ~= nil and prev_time ~= nil and now - prev_time < 0.05)
	if animating then
		-- 动画期间：只把这一帧真的变了的数值字段取整，未变化的字段沿用上一帧的文本（保持静态坐标精确）
		local qvals = {}
		for k, v in pairs(raw) do
			local kind = quant_key(k)
			if prev_raw and prev_raw[k] == v then
				qvals[k] = prev_qvals and prev_qvals[k] or fmt_key(k, v)
			elseif kind and prev_raw and prev_raw[k] ~= nil then
				qvals[k] = fmt_key(k, quantize(v, kind, W, H, vw, vh))
			else
				qvals[k] = fmt_key(k, v)
			end
		end
		g.qvals = qvals
		local qsig = serialize(qvals)
		if qsig ~= g.sig then
			g.sig, g.on = qsig, true
			g.sent_slots = #rects
			send('glsl-shader-opts', 'add', qsig)
		end
		g.pending = exact_sig ~= g.sig
		if g.pending then schedule_settle() else cancel_settle() end
	else
		-- 非动画（或 tween 收尾帧）：直接提交精确值；静态时不会重复走到这里
		cancel_settle()
		g.qvals, g.pending = nil, false
		if exact_sig ~= g.sig then
			g.sig, g.on = exact_sig, true
			g.sent_slots = #rects
			send('glsl-shader-opts', 'add', exact_sig)
		end
	end
end

-- 着色器现在能不能用（gpu-next、已装好、画面不带旋转）
function Glass.available()
	return g.state == 'loaded' and mp.get_property('current-vo') == 'gpu-next'
		and (mp.get_property_number('video-params/rotate') or 0) == 0
end

-- 这块底板能不能交给着色器（槽位没满）；band = true 是标题栏那种顶部小底板（参与定横带和布局倍率），
-- 否则是菜单这类面板（进窗口包围盒）。radius = 圆角半径（像素）
local function register(ax, ay, bx, by, visibility, band, milky, radius, owner, panel, dim)
	local w, h = bx - ax, by - ay
	local rects = g.rects
	if #rects >= Glass.SLOTS then return false end
	-- {x, y, w, h, 不透明度, 奶灰材质, 圆角像素, 顶栏区, 所属元素, 按面板材质画, 压暗比例}
	rects[#rects + 1] = {ax, ay, w, h, math.max(0, math.min(1, visibility)), milky and true or false,
		math.min(radius, w / 2, h / 2), band or nil, owner, panel or nil, dim or nil}
	return true
end

local function install()
	if g.state ~= 'off' then return end
	local vo = mp.get_property('vo') or ''
	local path = vo:find('gpu-next', 1, true) and mp.command_native({'expand-path', '~~/shaders/liquid-glass.glsl'}) or nil
	if not path or not utils.file_info(path) then
		g.state = 'failed'
		return
	end
	g.state = 'loaded'
	send('glsl-shader-opts', 'add', 'lg_on=0')
	send('glsl-shaders', 'append', path)
	-- 元素停在屏上不动时 ui_glass 不再重画（render 里没机会交清单）→ 看门狗：上一次交清单时登记底板的元素全都淡出 /
	-- 被停用了，就把着色器关掉
	-- 2026-12-22：菜单的光标一移开，Menu 这个元素的「可见性」就是 0（它只看光标接近度），可面板还整块画着；
	-- 以前这里据此把着色器关掉，之后任何一次重画又打开，面板就一直闪。所以登记着不透明度不低于一半的底板（没在淡出）
	-- 的元素算作「还在画」。
	mp.add_periodic_timer(0.2, function()
		if not g.on then return end
		local owners, owner_a = g.last_owners, g.last_owner_a or {}
		for i = 1, #(owners or {}) do
			local owner = owners[i]
			if not owner.destroyed and owner.enabled
				and (owner:get_visibility() > 0 or (owner_a[owner] or 0) >= 0.5) then return end
		end
		g.on, g.sig = false, nil
		send('glsl-shader-opts', 'add', 'lg_on=0')
	end)
end
install()

-- ── 纯 OSD 回退材质（不是 gpu-next / 着色器没装上时） ──────────────────────────────────────────────
-- 每块底板 = 外投影 → 玻璃体 → 顶部提亮 → 边缘光晕（模糊的环）→ 清晰细边（→ 奶灰材质的底缘暗线）
local glass_fallback = {
	shadow = {color = '000000', opacity = 0.30, blur = 6, offset_y = 3},
	dark = {
		body = {color = '5a5a5e', opacity = 0.68},
		sheen = {color = 'ffffff', bands = {0.06, 0.05, 0.04, 0.03, 0.02, 0.012, 0.005, 0}},
		glow = {color = 'ffffff', blur = 4, width = 2, bands = {0.20, 0.13, 0.08, 0.05, 0.03, 0.02, 0.025, 0.04}},
		rim = {color = 'ffffff', blur = 0.3, width = 1.2, bands = {0.90, 0.66, 0.46, 0.32, 0.22, 0.15, 0.10, 0.07}},
	},
	milky = {
		body = {color = '929297', opacity = 0.62},
		sheen = {color = 'ffffff', bands = {0.06, 0.05, 0.04, 0.03, 0.02, 0.012, 0.005, 0}},
		glow = {color = 'ffffff', blur = 4, width = 2, bands = {0.14, 0.10, 0.07, 0.045, 0.03, 0.02, 0.02, 0.03}},
		rim = {color = 'ffffff', blur = 0.3, width = 1.2, bands = {0.85, 0.60, 0.42, 0.30, 0.22, 0.16, 0.11, 0.08}},
		foot = {color = '000000', blur = 0.3, width = 1.0, bands = {0, 0, 0, 0, 0.04, 0.10, 0.17, 0.24}},
	},
}

local glass_k = 0.551915024494 -- 圆的贝塞尔近似系数（同 assdraw.lua）

-- 配置里的不透明度 → 底板浓度倍率（0.35 = 设计值）
function Glass.fill_k(opacity)
	return math.max(0, math.min(2.5, opacity / 0.35))
end

-- 2026-12-26: 被压暗的上一级菜单（经典风格）：在活动级底板（自身暗色填充 base = 0.08 × fill）的基础上
-- 再压暗 relative_drop 比例所需的暗罩不透明度；progress = 压暗进度（0..1，平滑过渡用）
function Glass.dim_veil_alpha(fill, relative_drop, progress)
	local base = math.min(0.95, 0.08 * (fill or 1))
	local target = 1 - (1 - base) * (1 - relative_drop)
	return base + (target - base) * (progress or 1)
end

local function clamp01(v)
	return math.max(0, math.min(1, v))
end

local function num(v)
	local str = ('%.2f'):format(v):gsub('%.?0+$', '')
	return str ~= '' and str or '0'
end

-- 'RRGGBB' + 不透明度 → \1c&HBBGGRR&\1a&HAA&
function Glass.color(rgb, opacity)
	return '\\1c&H' .. rgb:sub(5, 6) .. rgb:sub(3, 4) .. rgb:sub(1, 2)
		.. '&\\1a&H' .. ('%02X'):format(opacity_to_alpha(clamp01(opacity))) .. '&'
end

-- 直接写一个矢量图形事件（ass:rect 只会画平面圆角矩形，画不了模糊 / 环形 / 弧段）
function Glass.shape(ass, tags, path, ...)
	ass:new_event()
	ass.text = ass.text .. '{\\pos(0,0)\\rDefault\\an7\\bord0\\shad0' .. tags .. '}'
	ass:draw_start()
	path(ass, ...)
	ass:draw_stop()
end

-- 圆角矩形路径（r = 高的一半时两端是半圆 = 胶囊；宽高相等时是正圆）
-- 2026-12-25: 从圆角结束处起笔、顺时针描一圈，不写长度为 0 的线段：原来的写法停在上沿的中间，
-- libass 会把收尾那段弧漏填（窗口按钮的悬停圆盘缺一块）。
function Glass.capsule(ass, ax, ay, bx, by, r)
	local k = glass_k * r
	local x, y = ax + r, ay
	ass:move_to(x, y)
	local function line(x2, y2) -- 长度为 0 的线段不写
		if math.abs(x2 - x) < 0.01 and math.abs(y2 - y) < 0.01 then return end
		x, y = x2, y2
		ass:line_to(x, y)
	end
	local function curve(c1x, c1y, c2x, c2y, x2, y2)
		x, y = x2, y2
		ass:bezier_curve(c1x, c1y, c2x, c2y, x, y)
	end
	line(bx - r, ay)
	curve(bx - r + k, ay, bx, ay + r - k, bx, ay + r)
	line(bx, by - r)
	curve(bx, by - r + k, bx - r + k, by, bx - r, by)
	line(ax + r, by)
	curve(ax + r - k, by, ax, by - r + k, ax, by - r)
	line(ax, ay + r)
	curve(ax, ay + r - k, ax + r - k, ay, ax + r, ay)
end

-- 亮度剖面：bands 自上而下（u = 0 顶 → 1 底），中间高度线性插值
local function profile(bands, u)
	local n = #bands
	local x = clamp01(u) * (n - 1) + 1
	local i = math.min(n - 1, math.floor(x))
	return bands[i] + (bands[i + 1] - bands[i]) * (x - i)
end

-- 沿圆弧从角 a0 描到 a1（角度制；屏幕坐标 y 向下：-90 最上、0 最右、90 最下、180 最左）。
-- 不含起点 move：调用方保证「当前点」已在起点；每段 ≤ 22.5° 的三次贝塞尔
local function arc(ass, cx, cy, R, a0, a1)
	local n = math.max(1, math.ceil(math.abs(a1 - a0) / 22.5))
	local step = math.rad((a1 - a0) / n)
	local k = (4 / 3) * math.tan(step / 4) * R
	local a = math.rad(a0)
	local sx, sy = cx + R * math.cos(a), cy + R * math.sin(a)
	for _ = 1, n do
		local a2 = a + step
		local tx, ty = cx + R * math.cos(a2), cy + R * math.sin(a2)
		ass:bezier_curve(sx - k * math.sin(a), sy + k * math.cos(a), tx + k * math.sin(a2), ty - k * math.cos(a2), tx, ty)
		sx, sy, a = tx, ty, a2
	end
end

-- 把胶囊 / 正圆的轮廓拆成若干段：顶边、右半圆、底边、左半圆。返回 { {画路径的函数, 这段的高度位置 u}, … }
-- 画路径的函数签名为 function(ass, 环宽)：描一段闭合的环带（外缘去、内缘回）
local function ring_parts(ax, ay, bx, by, r, steps)
	local out = {}
	local cxl, cxr, cy = ax + r, bx - r, (ay + by) / 2
	if cxr - cxl > 0.5 then
		out[#out + 1] = {function(ass, w)
			ass:move_to(cxl, ay)
			ass:line_to(cxr, ay)
			ass:line_to(cxr, ay + w)
			ass:line_to(cxl, ay + w)
		end, 0}
		out[#out + 1] = {function(ass, w)
			ass:move_to(cxl, by)
			ass:line_to(cxr, by)
			ass:line_to(cxr, by - w)
			ass:line_to(cxl, by - w)
		end, 1}
	end
	for _, cap in ipairs({{cxr, -90}, {cxl, 90}}) do
		local cx, start = cap[1], cap[2]
		for i = 0, steps - 1 do
			local a0, a1 = start + 180 * i / steps, start + 180 * (i + 1) / steps
			out[#out + 1] = {function(ass, w)
				local ri = math.max(r - w, 0)
				local a, b = math.rad(a0), math.rad(a1)
				ass:move_to(cx + r * math.cos(a), cy + r * math.sin(a))
				arc(ass, cx, cy, r, a0, a1)
				ass:line_to(cx + ri * math.cos(b), cy + ri * math.sin(b))
				arc(ass, cx, cy, ri, a1, a0)
			end, 0.5 + 0.5 * math.sin(math.rad((a0 + a1) / 2))}
		end
	end
	return out
end

-- 画一圈环（模糊的光晕 / 清晰的细边 / 底缘暗线）：各段的不透明度取自剖面上对应的高度
local function ring(ass, part, ax, ay, bx, by, r, s, visibility)
	local base = (part.blur and part.blur > 0) and ('\\blur' .. num(part.blur * s)) or ''
	for _, piece in ipairs(ring_parts(ax, ay, bx, by, r, 12)) do
		local opacity = profile(part.bands, piece[2]) * visibility
		if opacity > 0.002 then
			Glass.shape(ass, base .. Glass.color(part.color, opacity), piece[1], part.width * s)
		end
	end
end

-- 顶部提亮：把底板竖着切成若干细横条，每条 = 底板轮廓与该高度带的精确交集（不靠 \clip），
-- 各条叠一点点白，累计值沿剖面向下递减；条足够细 + 轻模糊 → 平滑渐变，没有阶梯
local function sheen(ass, part, ax, ay, bx, by, r, visibility)
	local h, n = by - ay, 16
	local cxl, cxr, cy = ax + r, bx - r, (ay + by) / 2
	local blur = h / n * 0.6
	local function sin_a(y)
		return math.max(-1, math.min(1, (y - cy) / r))
	end
	for i = 1, n do
		local y0, y1 = ay + h * (i - 1) / n, ay + h * i / n
		local opacity = (profile(part.bands, (i - 1) / n) - profile(part.bands, i / n)) * visibility
		if opacity > 0.002 then
			local a0, a1 = math.deg(math.asin(sin_a(y0))), math.deg(math.asin(sin_a(y1)))
			Glass.shape(ass, '\\blur' .. num(blur) .. Glass.color(part.color, opacity), function(ass)
				ass:move_to(cxr + r * math.cos(math.rad(a0)), y0)
				arc(ass, cxr, cy, r, a0, a1)
				ass:line_to(cxl - r * math.cos(math.rad(a1)), y1)
				arc(ass, cxl, cy, r, 180 - a1, 180 - a0)
			end)
		end
	end
end

-- 画一块 Liquid Glass 底板（圆角矩形 / 胶囊 / 正圆）
-- o = {material = 'milky'|'dark', scale = 回退材质的样式倍率, fill = 底板浓度倍率, edge = 边缘光倍率（仅回退材质）,
--      boost = 提亮倍率（悬停）, corner = 圆角半径（底板高度的比例，不传 = 胶囊）| radius = 圆角半径（像素）,
--      owner = 登记底板的元素（看门狗用它判断底板是否还可见）, band = true 顶栏小底板（见文件头）,
--      panel = true 按菜单面板的材质画（不做上下渐变、多透出画面；2026-12-25 窗口按钮用）}
-- 真模糊版：register 把这块的矩形交给着色器（糊开 / 压暗 / 亮边 / 投影由着色器画，这里只叠一层淡着色）；
-- 槽位满了等交不出去的底板画 glass_fallback 的纯 OSD 材质。返回是否交给了着色器
function Glass.plate(ass, ax, ay, bx, by, visibility, o)
	local w, h = bx - ax, by - ay
	if visibility <= 0 or w <= 0 or h <= 0 then return false end
	local real = Glass.available() and register(ax, ay, bx, by, visibility, o.band == true, o.material == 'milky',
		o.radius or (o.corner or 0.5) * h, o.owner, o.panel == true, o.dim)
	if real and o.owner then
		local owners = g.owners
		if not itable_index_of(owners, o.owner) then owners[#owners + 1] = o.owner end
	end
	-- 真模糊版上的淡着色（颜色串是 RRGGBB，Glass.color 换序进 ASS）：烟色 / 奶灰
	local st = real and {body = o.material == 'milky' and {color = 'f2f2f7', opacity = 0.14} or {color = '0b0b12', opacity = 0.08}}
		or glass_fallback[o.material or 'dark']
	local s, edge = o.scale or 1, o.edge or 0
	local body = math.min(0.95, st.body.opacity * (o.fill or 1) * (o.boost or 1))
	-- 2026-12-26: 被压暗的父级菜单直接指定暗罩不透明度（见 Menu 的 DIM_* / Glass.dim_veil_alpha）
	if o.veil_alpha then body = math.min(0.95, o.veil_alpha) end
	local r = math.min(o.radius or (o.corner or 0.5) * h, w / 2)
	if not real then
		local sh = glass_fallback.shadow
		-- 1. 外投影
		Glass.shape(ass, '\\blur' .. num(sh.blur * s) .. Glass.color(sh.color, sh.opacity * visibility), Glass.capsule,
			ax, ay + sh.offset_y * s, bx, by + sh.offset_y * s, r)
	end
	-- 2. 玻璃体
	-- 2026-12-26: 液态风格的真模糊底板不再叠 ASS 暗色填充（参考项目「液态」主题 shader_fill_alpha 返回 0xFF = 全透明，
	-- 画面完全由着色器合成）；原来 0.08 × fill_k(1)=2.5 → 20% 的暗罩是底板不够透的主因之一。
	-- 只有被压暗的父级菜单（o.veil = true，原来靠 fill×2 叠出压暗层）仍画这层暗罩；classic 保持原样。
	if not (real and g.style == 'liquid' and not o.veil) then
		Glass.shape(ass, Glass.color(st.body.color, body * visibility), Glass.capsule, ax, ay, bx, by, r)
	end
	if real then return true end
	-- 3. 顶部提亮
	sheen(ass, st.sheen, ax, ay, bx, by, r, visibility)
	if st.foot then
		ring(ass, st.foot, ax, ay, bx, by, r, s, visibility)
	end
	if edge > 0 then
		-- 4. 边缘光晕（模糊的环：上亮、腰弱、下微亮）
		ring(ass, st.glow, ax, ay, bx, by, r, s, visibility * edge)
		-- 5. 清晰细边
		ring(ass, st.rim, ax, ay, bx, by, r, s, visibility * edge)
	end
	return false
end

return Glass

local Element = require('elements/Element')

---@alias TopBarButtonProps {icon: string; hover_fg?: string; hover_bg?: string; command: (fun():string)}

---@class TopBar : Element
local TopBar = class(Element)

function TopBar:new() return Class.new(self) --[[@as TopBar]] end
function TopBar:init()
	Element.init(self, 'top_bar', {render_order = 4})
	self.size = 0
	self.alt_title_size = 0
	self.chapter_size = 0
	self.titles_spacing = 1
	self.icon_size, self.font_size, self.title_by = 1, 1, 1
	self.show_alt_as_main = false
	self.main_title, self.alt_title = nil, nil
	---@type table<string, string|nil>
	self.render_titles = {}
	---@type {index: number; title: string}|nil
	self.current_chapter = nil

	local function maximized_command()
		if state.platform == 'windows' then
			mp.command(state.border
				and (state.fullscreen and 'set fullscreen no;cycle window-maximized' or 'cycle window-maximized')
				or 'set window-maximized no;cycle fullscreen')
		else
			mp.command(state.fullormaxed and 'set fullscreen no;set window-maximized no' or 'set window-maximized yes')
		end
	end

	local close = {icon = 'close', hover_bg = '2311e8', hover_fg = 'ffffff', command = function() mp.command('quit') end}
	local max = {icon = 'crop_square', command = maximized_command}
	local min = {icon = 'minimize', command = function() mp.command('cycle window-minimized') end}
	self.buttons = options.top_bar_controls == 'left' and {close, max, min} or {min, max, close}

	self:register_observers()
	self:decide_enabled()
	self:update_dimensions()
end

---@return string|nil
local function expand_template(template)
	-- escape ASS, and strip newlines and trailing slashes and trim whitespace
	local tmp = mp.command_native({'expand-text', template}):gsub('\\n', ' '):gsub('[\\%s]+$', ''):gsub('^%s+', '')
	return tmp and tmp ~= '' and ass_escape(tmp) or nil
end

function TopBar:add_template_listener(template, callback)
	local props = get_expansion_props(template)
	for prop, _ in pairs(props) do
		self:observe_mp_property(prop, 'native', callback)
	end
	if not next(props) then callback() end
end

function TopBar:register_observers()
	-- Main title
	if #options.top_bar_title > 0 and options.top_bar_title ~= 'no' then
		if options.top_bar_title == 'yes' then
			local template = nil
			local function update_main_title()
				self.main_title = expand_template(template)
				self:update_render_titles()
			end
			local function remove_template_listener(callback) mp.unobserve_property(callback) end

			self:observe_mp_property('title', 'string', function(_, title)
				remove_template_listener(update_main_title)
				template = title
				if template then
					if template:sub(-6) == ' - mpv' then template = template:sub(1, -7) end
					self:add_template_listener(template, update_main_title)
				end
			end)
		elseif type(options.top_bar_title) == 'string' then
			self:add_template_listener(options.top_bar_title, function()
				self.main_title = expand_template(options.top_bar_title)
				self:update_render_titles()
			end)
		end
	end

	-- Alt title
	if #options.top_bar_alt_title > 0 and options.top_bar_alt_title ~= 'no' then
		self:add_template_listener(options.top_bar_alt_title, function()
			self.alt_title = expand_template(options.top_bar_alt_title)
			self:update_render_titles()
		end)
	end
end

function TopBar:decide_enabled()
	if options.top_bar == 'no-border' then
		self.enabled = not state.border or state.title_bar == false or state.fullscreen
	else
		self.enabled = options.top_bar == 'always'
	end
	self.enabled = self.enabled and (options.top_bar_controls or options.top_bar_title ~= 'no' or state.has_playlist)
end

-- Set titles. Both have to be passed at the same time so that they can be normalized & deduplicated.
function TopBar:update_render_titles()
	local main, alt = self.main_title, self.alt_title

	if main == 'No file' then
		main = t('No file')
	end

	-- Fall back to alt title if main is empty
	if not main or main == '' then
		main, alt = alt, nil
	end

	-- Deduplicate the main and alt titles by checking if one completely
	-- contains the other, and using only the longer one.
	if main and alt and not self.show_alt_as_main then
		local longer_title, shorter_title
		if #main < #alt then
			longer_title, shorter_title = alt, main
		else
			longer_title, shorter_title = main, alt
		end

		local escaped_shorter_title = regexp_escape(shorter_title --[[@as string]])
		if string.match(longer_title --[[@as string]], escaped_shorter_title) then
			main, alt = longer_title, nil
		end
	end

	if self.show_alt_as_main and alt and alt ~= '' then
		main, alt = alt, nil
	end

	self.render_titles.main, self.render_titles.alt = main, alt
	self:update_dimensions()
	request_render()
end

function TopBar:select_current_chapter()
	local current_chapter_index = self.current_chapter and self.current_chapter.index
	local current_chapter
	if state.time and state.chapters then
		_, current_chapter = itable_find(state.chapters, function(c) return state.time >= c.time end, #state.chapters, 1)
	end
	local new_chapter_index = current_chapter and current_chapter.index
	if current_chapter_index ~= new_chapter_index then
		self.current_chapter = current_chapter
		if itable_has(config.top_bar_flash_on, 'chapter') then
			self:flash()
		end
		self:update_dimensions()
	end
end

function TopBar:update_dimensions()
	-- 2026-12-11 patch: 标题栏整体按专用缩放 topbar_scale（高分辨率分档，见 main.lua）；高度、字号、图标随之
	self.size = round(options.top_bar_size * (state.topbar_scale or state.scale))
	self.title_spacing = round(1 * (state.topbar_scale or state.scale))
	-- 2026-12-13 patch: 标题字 / 窗口按钮图标 / 播放列表位置标记可各自分档（*_size_tiers，见 main.lua）；未配置时仍由标题栏高度推导
	self.icon_size = state.topbar_icon_scale
		and round(options.top_bar_size * 0.5 * state.topbar_icon_scale) or round(self.size * 0.5)
	self.font_size = state.topbar_title_scale
		and math.floor(20 * state.topbar_title_scale * options.font_scale)
		or math.floor((self.size - (math.ceil(self.size * 0.25) * 2)) * options.font_scale)
	self.playlist_font_size = state.topbar_playlist_scale
		and math.floor(20 * state.topbar_playlist_scale * options.font_scale) or self.font_size
	self.alt_title_size = round(self.font_size * 1.2)
	self.chapter_size = round(self.font_size * 1.1)
	local window_border_size = Elements:v('window_border', 'size', 0)
	local min_hitbox_height = self.size
	if self.render_titles.alt and options.top_bar_alt_title_place == 'below' then
		min_hitbox_height = min_hitbox_height + self.title_spacing + self.alt_title_size
	end
	if self.current_chapter then
		min_hitbox_height = min_hitbox_height + self.title_spacing + self.chapter_size
	end
	self.ax = window_border_size
	self.ay = window_border_size
	self.bx = display.width - window_border_size
	-- We extend the hitbox so that people with low proximity options can still click on chapter button
	self.by = math.max(self.size + window_border_size, min_hitbox_height - options.proximity_in)
end

function TopBar:toggle_title()
	if options.top_bar_alt_title_place ~= 'toggle' then return end
	self.show_alt_as_main = not self.show_alt_as_main
	self:update_render_titles()
end

function TopBar:on_prop_time()
	self:select_current_chapter()
end

function TopBar:on_prop_chapters()
	self:select_current_chapter()
end

function TopBar:on_prop_border()
	self:decide_enabled()
	self:update_dimensions()
end

function TopBar:on_prop_title_bar()
	self:decide_enabled()
	self:update_dimensions()
end

function TopBar:on_prop_fullscreen()
	self:decide_enabled()
	self:update_dimensions()
end

function TopBar:on_prop_maximized()
	self:decide_enabled()
	self:update_dimensions()
end

function TopBar:on_prop_has_playlist()
	self:decide_enabled()
	self:update_dimensions()
end

function TopBar:on_display() self:update_dimensions() end

function TopBar:on_options()
	self:decide_enabled()
	self:update_dimensions()
end

-- 2026-12-13 patch: Liquid Glass 底板（参照 iOS 控制中心；纯 OSD/ASS 层，不含真模糊）。
-- libass 0.17.5 实测边界（2026-12-13）：
--   · \1vc/\1va 顶点渐变无效 → 上亮下暗用「细横条叠色」逼近
--   · 行内颜色写 8 位会被忽略 → 一律 6 位色 + \1a
--   · \clip 裁出的条带经 \blur 后会往裁剪框外渗、带与带之间留接缝 → 这里不用 \clip
--   · 环的每一段 = 外弧去 + 内弧回，自己闭合成环带（不靠绕向镂空）
-- 两种材质（glass_icon_shadow = 奶灰底上图标的软阴影）：
--   · milky 奶灰磨砂：窗口按钮。底色取中灰——暗画面上提亮、亮画面上压暗（磨砂玻璃「往中灰拉」的静近似）
--   · dark  烟色玻璃：标题 / 副标题 / 章节 / 「2/2」胶囊，保住白字在亮画面上的对比
-- 每块底板 = 外投影 → 玻璃体 → 顶部提亮 → 边缘光晕（模糊的环）→ 清晰细边（→ 奶灰材质的底缘暗线）
-- 方形底板的圆角（= 底板高度 × 该比例；0.5 = 胶囊）。窗口按钮保持正圆。
local GLASS_CORNER = 0.28

local glass_style = {
	shadow = {color = '000000', opacity = 0, blur = 0, offset_y = 0},
	dark = {
		body = {color = '0b0b12', opacity = 0.08},
		sheen = {color = 'ffffff', bands = {0, 0, 0, 0, 0, 0, 0, 0}},
		glow = {color = 'ffffff', blur = 0, width = 0, bands = {0, 0, 0, 0, 0, 0, 0, 0}},
		rim = {color = 'ffffff', blur = 0, width = 0, bands = {0, 0, 0, 0, 0, 0, 0, 0}},
	},
	milky = {
		body = {color = 'f2f2f7', opacity = 0.14},
		sheen = {color = 'ffffff', bands = {0, 0, 0, 0, 0, 0, 0, 0}},
		glow = {color = 'ffffff', blur = 0, width = 0, bands = {0, 0, 0, 0, 0, 0, 0, 0}},
		rim = {color = 'ffffff', blur = 0, width = 0, bands = {0, 0, 0, 0, 0, 0, 0, 0}},
	},
}
local glass_icon_shadow = {opacity = 0.55, blur = 2.6}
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


-- ── 真模糊：着色器把每块底板底下的画面糊开 ──────────────────────────────────────────────────
-- 做法（矩形经 glsl-shader-opts 交给 OUTPUT 钩子）参照 Demetter/ModernGlass 内嵌的 glass shader。
-- 着色器 = 仓库 shaders/liquid-glass.glsl，本脚本启动时装进 glsl-shaders（lg_on=0 时四个 pass 全部跳过）。
-- 坐标：uosc 画布 display.width/height 对应整块 OUTPUT 纹理，「画布坐标 ÷ 画布宽高」就是着色器要的分数；
-- lg_u = 布局倍率 = 最高一块底板的高度 ÷ 70（4K/5K 档的胶囊 / 圆钮高 70px = 1，1080p 档 ≈ 0.67）；着色器里的线宽 / 过渡带 / 投影按它缩放。
local glass_shader = {state = 'off', on = false, sig = nil, rects = {}, last = 0, bar = nil}
local GLASS_SLOTS = 8

local function glass_send(list, action, value)
	mp.command_native_async(value and {'change-list', list, action, value} or {'change-list', list, action}, function() end)
end

-- HDR 下 OSD 的白位（尼特）：sub-hdr-peak 设了就是它（字幕 / OSD 白按它出），否则是参考白
local function glass_osd_white()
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

-- 把这次登记的底板矩形交给着色器；off = 顶栏已淡出 / 被停用，交空清单
local function glass_flush(off, bar)
	local g = glass_shader
	local rects = g.rects
	g.rects = {}
	g.bar = bar or nil
	if g.state ~= 'loaded' or display.width <= 0 then return end
	if off or #rects == 0 then
		if g.on then
			g.on, g.sig = false, nil
			glass_send('glsl-shader-opts', 'add', 'lg_on=0')
		end
		return
	end
	local kv, band = {}, 0
	for i = 1, GLASS_SLOTS do
		local p, r = 'lg_' .. (i - 1), rects[i]
		if r then
			kv[p .. 'x'] = ('%.5f'):format(r[1] / display.width)
			kv[p .. 'y'] = ('%.5f'):format(r[2] / display.height)
			kv[p .. 'w'] = ('%.5f'):format(r[3] / display.width)
			kv[p .. 'h'] = ('%.5f'):format(r[4] / display.height)
			kv[p .. 'r'] = ('%.5f'):format(r[7] / display.height)
			kv[p .. 'a'] = ('%.2f'):format(r[5])
			kv[p .. 'k'] = r[6] and '1' or '0'
			band = math.max(band, r[2] + r[4])
		else
			kv[p .. 'w'] = '0'
		end
	end
	local hmax, u = 0, 0
	for i = 1, #rects do hmax = math.max(hmax, rects[i][4]) end
	u = math.max(0.5, math.min(2, hmax / 70))
	kv['lg_on'] = '1'
	kv['lg_u'] = ('%.3f'):format(u)
	kv['lg_band'] = ('%.5f'):format(math.min(1, (band + 64) / display.height))
	if mp.get_property('video-target-params/gamma') == 'pq' then
		-- 输出是 PQ（target-colorspace-hint 下 SDR 片也是）。着色器里的「白」锚定在 OSD 白位（= 白字的亮度：
		--   sub-hdr-peak，没设则是 hdr-reference-white），而不是画面的白位。
		--   FHDR（sdrboost，inverse-tone-mapping）会把 SDR 画面白拉到 target-peak：画面白 ≠ 字白。若跟着画面白位走，
		--   玻璃在亮画面上只按比例压暗，底板仍比白字亮得多（2026-12-13 实测：lg_white=2000 nit 时标题胶囊发白、白字读不出）。
		local white_nits = glass_osd_white()
		kv['lg_pq'] = '1'
		kv['lg_white'] = ('%.4f'):format(pq_code(white_nits))
	end
	local parts = {}
	for k in pairs(kv) do parts[#parts + 1] = k .. '=' .. kv[k] end
	table.sort(parts)
	local sig = table.concat(parts, ',')
	-- 没变就不发：改一次着色器参数渲染器会重来一遍
	if sig == g.sig then return end
	g.on, g.sig = true, sig
	glass_send('glsl-shader-opts', 'add', sig)
end

-- 这块底板能不能交给着色器：要 gpu-next、着色器装好、画面不带旋转、槽位没满；kind = true 是奶灰材质（窗口按钮）
local function glass_register(ax, ay, bx, by, visibility, kind, o_r)
	local g = glass_shader
	if g.state ~= 'loaded' or mp.get_property('current-vo') ~= 'gpu-next' then return false end
	if (mp.get_property_number('video-params/rotate') or 0) ~= 0 then return false end
	local rects = g.rects
	if #rects >= GLASS_SLOTS then return false end
	local w, h = bx - ax, by - ay
	rects[#rects + 1] = {ax, ay, w, h, math.max(0, math.min(1, visibility)), kind, o_r and math.min(o_r * h, w / 2) or math.min(w, h) / 2}
	return true
end

local function glass_install()
	local g = glass_shader
	if g.state ~= 'off' then return end
	local vo = mp.get_property('vo') or ''
	local path = vo:find('gpu-next', 1, true) and mp.command_native({'expand-path', '~~/shaders/liquid-glass.glsl'}) or nil
	if not path or not utils.file_info(path) then
		g.state = 'failed'
		return
	end
	g.state = 'loaded'
	glass_send('glsl-shader-opts', 'add', 'lg_on=0')
	glass_send('glsl-shaders', 'append', path)
	-- 顶栏停在屏上不动时 uosc 不再重画（render 里没机会交清单）→ 看门狗盯它的实际可见度：淡出 / 被停用就把着色器关掉
	mp.add_periodic_timer(0.2, function()
		local bar = g.bar
		if g.on and (not bar or not bar.enabled or bar:get_visibility() <= 0) then glass_flush(true) end
	end)
end
glass_install()

local glass_k = 0.551915024494 -- 圆的贝塞尔近似系数（同 assdraw.lua）

-- 配置里的不透明度 → 底板浓度倍率（0.35 = 设计值）
local function glass_fill_k(opacity)
	return math.max(0, math.min(2.5, opacity / 0.35))
end

local function glass_clamp01(v)
	return math.max(0, math.min(1, v))
end

local function glass_num(v)
	local str = ('%.2f'):format(v):gsub('%.?0+$', '')
	return str ~= '' and str or '0'
end

-- 'RRGGBB' + 不透明度 → \1c&HBBGGRR&\1a&HAA&
local function glass_color(rgb, opacity)
	return '\\1c&H' .. rgb:sub(5, 6) .. rgb:sub(3, 4) .. rgb:sub(1, 2)
		.. '&\\1a&H' .. ('%02X'):format(opacity_to_alpha(glass_clamp01(opacity))) .. '&'
end

-- 直接写一个矢量图形事件（ass:rect 只会画平面圆角矩形，画不了模糊 / 环形 / 弧段）
local function glass_shape(ass, tags, path, ...)
	ass:new_event()
	ass.text = ass.text .. '{\\pos(0,0)\\rDefault\\an7\\bord0\\shad0' .. tags .. '}'
	ass:draw_start()
	path(ass, ...)
	ass:draw_stop()
end

-- 胶囊 / 正圆路径（r = 高的一半时两端是半圆；宽高相等时是正圆）
local function glass_capsule(ass, ax, ay, bx, by, r)
	local k = glass_k * r
	local xm = (ax + bx) / 2
	ass:move_to(xm, ay)
	ass:line_to(bx - r, ay)
	ass:bezier_curve(bx - r + k, ay, bx, ay + r - k, bx, ay + r)
	ass:line_to(bx, by - r)
	ass:bezier_curve(bx, by - r + k, bx - r + k, by, bx - r, by)
	ass:line_to(ax + r, by)
	ass:bezier_curve(ax + r - k, by, ax, by - r + k, ax, by - r)
	ass:line_to(ax, ay + r)
	ass:bezier_curve(ax, ay + r - k, ax + r - k, ay, ax + r, ay)
	ass:line_to(xm, ay)
end

-- 亮度剖面：bands 自上而下（u = 0 顶 → 1 底），中间高度线性插值
local function glass_profile(bands, u)
	local n = #bands
	local x = glass_clamp01(u) * (n - 1) + 1
	local i = math.min(n - 1, math.floor(x))
	return bands[i] + (bands[i + 1] - bands[i]) * (x - i)
end

-- 沿圆弧从角 a0 描到 a1（角度制；屏幕坐标 y 向下：-90 最上、0 最右、90 最下、180 最左）。
-- 不含起点 move：调用方保证「当前点」已在起点；每段 ≤ 22.5° 的三次贝塞尔
local function glass_arc(ass, cx, cy, R, a0, a1)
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
local function glass_ring_parts(ax, ay, bx, by, r, steps)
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
				glass_arc(ass, cx, cy, r, a0, a1)
				ass:line_to(cx + ri * math.cos(b), cy + ri * math.sin(b))
				glass_arc(ass, cx, cy, ri, a1, a0)
			end, 0.5 + 0.5 * math.sin(math.rad((a0 + a1) / 2))}
		end
	end
	return out
end

-- 画一圈环（模糊的光晕 / 清晰的细边 / 底缘暗线）：各段的不透明度取自剖面上对应的高度
local function glass_ring(ass, part, ax, ay, bx, by, r, s, visibility)
	local base = (part.blur and part.blur > 0) and ('\\blur' .. glass_num(part.blur * s)) or ''
	for _, piece in ipairs(glass_ring_parts(ax, ay, bx, by, r, 12)) do
		local opacity = glass_profile(part.bands, piece[2]) * visibility
		if opacity > 0.002 then
			glass_shape(ass, base .. glass_color(part.color, opacity), piece[1], part.width * s)
		end
	end
end

-- 顶部提亮：把底板竖着切成若干细横条，每条 = 底板轮廓与该高度带的精确交集（不靠 \clip），
-- 各条叠一点点白，累计值沿剖面向下递减；条足够细 + 轻模糊 → 平滑渐变，没有阶梯
local function glass_sheen(ass, part, ax, ay, bx, by, r, visibility)
	local h, n = by - ay, 16
	local cxl, cxr, cy = ax + r, bx - r, (ay + by) / 2
	local blur = h / n * 0.6
	local function sin_a(y)
		return math.max(-1, math.min(1, (y - cy) / r))
	end
	for i = 1, n do
		local y0, y1 = ay + h * (i - 1) / n, ay + h * i / n
		local opacity = (glass_profile(part.bands, (i - 1) / n) - glass_profile(part.bands, i / n)) * visibility
		if opacity > 0.002 then
			local a0, a1 = math.deg(math.asin(sin_a(y0))), math.deg(math.asin(sin_a(y1)))
			glass_shape(ass, '\\blur' .. glass_num(blur) .. glass_color(part.color, opacity), function(ass)
				ass:move_to(cxr + r * math.cos(math.rad(a0)), y0)
				glass_arc(ass, cxr, cy, r, a0, a1)
				ass:line_to(cxl - r * math.cos(math.rad(a1)), y1)
				glass_arc(ass, cxl, cy, r, 180 - a1, 180 - a0)
			end)
		end
	end
end

-- 画一块 Liquid Glass 底板（胶囊或正圆）
-- o = {material = 'milky'|'dark', scale = 样式倍率, fill = 底板浓度倍率, edge = 边缘光倍率, boost = 提亮倍率（悬停）}
-- 真模糊版：glass_register 把这块的矩形交给着色器（true = 糊开 / 压暗 / 亮边 / 投影由着色器画，这里只叠一层淡着色）；
-- 返回 false 的底板画 glass_fallback 的纯 OSD 材质
local function glass_plate(ass, ax, ay, bx, by, visibility, o)
	local w, h = bx - ax, by - ay
	if visibility <= 0 or w <= 0 or h <= 0 then return end
	local real = glass_register(ax, ay, bx, by, visibility, o.material == 'milky', o.corner)
	local styles = real and glass_style or glass_fallback
	local st = styles[o.material or 'dark']
	local s, edge = o.scale or 1, o.edge or 0
	local body = math.min(0.95, st.body.opacity * (o.fill or 1) * (o.boost or 1))
	-- corner = 圆角半径（底板高度的比例）；不传 = 胶囊（短边的一半）
	local r = math.min((o.corner or 0.5) * h, w / 2)
	if not real then
		local sh = styles.shadow
		-- 1. 外投影
		glass_shape(ass, '\\blur' .. glass_num(sh.blur * s) .. glass_color(sh.color, sh.opacity * visibility), glass_capsule,
			ax, ay + sh.offset_y * s, bx, by + sh.offset_y * s, r)
	end
	-- 2. 玻璃体
	glass_shape(ass, glass_color(st.body.color, body * visibility), glass_capsule, ax, ay, bx, by, r)
	-- 3. 顶部提亮
	glass_sheen(ass, st.sheen, ax, ay, bx, by, r, visibility)
	if st.foot then
		glass_ring(ass, st.foot, ax, ay, bx, by, r, s, visibility)
	end
	if edge > 0 then
		-- 4. 边缘光晕（模糊的环：上亮、腰弱、下微亮）
		glass_ring(ass, st.glow, ax, ay, bx, by, r, s, visibility * edge)
		-- 5. 清晰细边
		glass_ring(ass, st.rim, ax, ay, bx, by, r, s, visibility * edge)
	end
end

-- 奶灰底上的图标：模糊的深色软阴影副本 + 清晰的白色本体（亮画面上保住对比；\blur 会把字也糊掉，所以拆成两个事件）
local function glass_icon(ass, x, y, size, name, visibility, s)
	ass:new_event()
	ass.text = ass.text .. '{\\pos(' .. x .. ',' .. y .. ')\\rDefault\\an5\\b0\\blur' .. glass_num(glass_icon_shadow.blur * s)
		.. '\\fnMaterialIconsRound-Regular\\fs' .. size .. '\\bord0\\shad0\\1c&H000000&\\1a&H'
		.. ('%02X'):format(opacity_to_alpha(glass_icon_shadow.opacity * visibility)) .. '&}' .. name
	ass:icon(x, y, size, name, {color = fg, opacity = visibility})
end

-- 真模糊版：原 render 里每块底板都登记了矩形，画完后一次性交给着色器，再返回 ass
local topbar_render_base
function TopBar:render()
	local ass = topbar_render_base(self)
	glass_flush(nil, self)
	return ass
end
topbar_render_base = function(self)
	local visibility = self:get_visibility()
	if visibility <= 0 then return end
	local ass = assdraw.ass_new()
	-- `by` might be artificially extended so people with low proximity options
	-- can still click on chapter button, so we can't use it for rendering.
	local ax, ay, bx, by = self.ax, self.ay, self.bx, self.ay + self.size
	local margin = math.floor((self.size - self.font_size) / 4)
local tb_scale = state.topbar_scale or state.scale
-- 液态玻璃样式倍率 = 标题栏档位 ÷ 基准档（1080 档 1，4K/5K 档 1.5，档间随标题栏平滑）；边缘光倍率由 opacity.top_bar_border 控制
local glass_s = math.max(0.5, math.min(3, tb_scale / (state.hidpi_scale or 1)))
local glass_edge = math.max(0, math.min(2, config.opacity.top_bar_border / 0.5))

	-- Window controls
	if options.top_bar_controls then
		local is_left, button_ax = options.top_bar_controls == 'left', 0
		if is_left then
			button_ax = ax
			ax = self.size * #self.buttons
		else
			button_ax = bx - self.size * #self.buttons
			bx = button_ax
		end

		for _, button in ipairs(self.buttons) do
			local rect = {ax = button_ax, ay = ay, bx = button_ax + self.size, by = by}
			local is_hover = get_point_to_rectangle_proximity(cursor, rect) <= 0
			local button_fg = is_hover and (button.hover_fg or bg) or fg
			local button_bg = is_hover and (button.hover_bg or fg) or bg

			cursor:zone('primary_click', rect, button.command)

			-- 2026-12-13 patch: 每个窗口按钮一块居中底板，边长 = 图标 × 1.75（1080 档 70px，与原底板同大）
			-- 悬停 = 不透明正圆（原配色）；未悬停 = 液态玻璃奶灰磨砂（opacity.top_bar_buttons，0 = 不画）
			local bg_size = round(self.icon_size * 1.75)
			local bg_ax, bg_ay = rect.ax + (self.size - bg_size) / 2, rect.ay + (self.size - bg_size) / 2
			local bg_bx, bg_by = bg_ax + bg_size, bg_ay + bg_size

			local glass = config.opacity.top_bar_buttons > 0
			if is_hover then
				-- glass_color 按 RRGGBB→BGR 换序；uosc 其余部分（含 ass:icon 的 border_color）把颜色串原样写进 ASS（BGR）。
				-- 这里换序回去，圆盘与图标描边才是同一个颜色（悬停前 = 旧版的红底白叉）。
					local disc = button_bg:sub(5, 6) .. button_bg:sub(3, 4) .. button_bg:sub(1, 2)
					glass_shape(ass, glass_color(disc, visibility), glass_capsule, bg_ax, bg_ay, bg_bx, bg_by, bg_size / 2)
			elseif glass then
				glass_plate(ass, bg_ax, bg_ay, bg_bx, bg_by, visibility, {
					material = 'milky', scale = glass_s, fill = glass_fill_k(config.opacity.top_bar_buttons), edge = glass_edge,
				})
			end

			if is_hover or not glass then
				ass:icon(bg_ax + bg_size / 2, bg_ay + bg_size / 2, bg_size * 0.5, button.icon, {
					color = button_fg,
					border_color = button_bg,
					opacity = visibility,
					border = options.text_border * (state.topbar_scale or state.scale),
				})
			else
				glass_icon(ass, bg_ax + bg_size / 2, bg_ay + bg_size / 2, bg_size * 0.5, button.icon, visibility, glass_s)
			end

			button_ax = button_ax + self.size
		end
	end

	-- Window title
	local main_title, alt_title = self.render_titles.main, self.render_titles.alt
	if main_title or state.has_playlist then
		local padding = round(self.font_size / 2)
		local left_aligned = options.top_bar_controls == 'left'
		local title_ax, title_bx, title_ay = ax + margin, bx - margin, self.ay + margin

		-- Playlist position
		-- 2026-12-13 patch: 字号可分档（playlist_font_size）；底板高 = 字号 × 1.75，在标题栏内垂直居中。
		-- playlist_position ≥ 0.6 = 原样（浅底深字）；0 < 值 < 0.6 = 液态玻璃烟色胶囊（白字，悬停时底板提亮）；0 = 无底板（浅字深描边）
		if state.has_playlist then
			local pp_size = self.playlist_font_size or self.font_size
			local text = state.playlist_pos .. '' .. state.playlist_count
			local formatted_text = '{\\b1}' .. state.playlist_pos .. '{\\b0\\fs' .. pp_size * 0.9 .. '}/'
				.. state.playlist_count
			local is_solid = config.opacity.playlist_position >= 0.6
			local opts = {
				-- 液态玻璃：底板为深色玻璃，数字用白字（fg）
				size = pp_size, wrap = 2, color = fg,
				-- 液态玻璃底板上：白字外一圈柔和的黑色光晕（同主标题）
				blur = config.opacity.playlist_position > 0 and 2.0 * tb_scale or 0,
				opacity = not is_solid and config.opacity.playlist_position > 0 and {main = visibility, border = visibility * 0.6} or visibility,
			}
			if is_solid or config.opacity.playlist_position <= 0 then
				-- 浅底深字（原样）/ 无底板：沿用原描边
				opts.border, opts.border_color, opts.blur = options.text_border * tb_scale, bg, 0
			else
				-- 玻璃底板上：柔和的黑色光晕
				opts.border, opts.border_color = 1.6 * tb_scale, '000000'
			end
			local pp_padding = is_solid and padding or round(pp_size * 0.4)
			local rect_width = round(text_width(text, opts) + pp_padding * 2)
			local rect_height = round(pp_size * 1.75)
			local ax = left_aligned and title_bx - rect_width or title_ax
			local rect = {
				ax = ax,
				ay = self.ay + (self.size - rect_height) / 2,
				bx = ax + rect_width,
				by = self.ay + (self.size + rect_height) / 2,
			}
			-- 命中区：横向取底板，纵向放大到整个标题栏（底板小也好点）
			local hit_rect = {ax = rect.ax, ay = self.ay, bx = rect.bx, by = by}
			local is_hover = get_point_to_rectangle_proximity(cursor, hit_rect) <= 0
			if is_solid then
				-- 浅底深字的旧样式：几何与旧版完全一致（title_ay..by − margin）
				rect.ay, rect.by = title_ay, by - margin
				local opacity = is_hover and 1 or config.opacity.playlist_position
				if opacity > 0 then
					ass:rect(rect.ax, rect.ay, rect.bx, rect.by, {
						color = fg, opacity = visibility * opacity, radius = radius_of(tb_scale),
					})
				end
			elseif config.opacity.playlist_position > 0 then
				glass_plate(ass, rect.ax, rect.ay, rect.bx, rect.by, visibility, {
					material = 'dark', scale = glass_s, fill = glass_fill_k(config.opacity.playlist_position), corner = GLASS_CORNER,
					edge = glass_edge, boost = is_hover and 1.35 or 1,
				})
			end
			ass:txt(rect.ax + (rect.bx - rect.ax) / 2, rect.ay + (rect.by - rect.ay) / 2, 5, formatted_text, opts)
			if left_aligned then title_bx = rect.ax - margin else title_ax = rect.bx + margin end

			-- Click action
			cursor:zone('primary_click', hit_rect, function() mp.command('script-binding uosc/playlist') end)
		end

		-- Skip rendering titles if there's not enough horizontal space
		if title_bx - title_ax > self.font_size * 3 and options.top_bar_title ~= 'no' then
			-- Main title
			if main_title then
				local opts = {
					size = self.font_size,
					wrap = 2,
					color = fg,
					-- 液态玻璃底板上：白字外一圈柔和的黑色光晕（模糊的描边），底板可以更透而字仍读得出
					border = config.opacity.title > 0 and 1.6 * (state.topbar_scale or state.scale) or options.text_border * (state.topbar_scale or state.scale),
					border_color = config.opacity.title > 0 and '000000' or bg,
					blur = config.opacity.title > 0 and 2.0 * (state.topbar_scale or state.scale) or 0,
					opacity = config.opacity.title > 0 and {main = visibility, border = visibility * 0.6} or visibility,
					clip = string.format('\\clip(%d, %d, %d, %d)', self.ax, ay, title_bx, by),
				}
				local rect_ideal_width = round(text_width(main_title, opts) + padding * 2)
				local rect_width = math.min(rect_ideal_width, title_bx - title_ax)
				local ax = left_aligned and title_bx - rect_width or title_ax
				-- 2026-12-13 patch: 底板高 = 字号 × 1.75，在标题栏内垂直居中（原为 栏高 − 2×边距）
				local plate_height = math.min(round(self.font_size * 1.75), by - self.ay)
				local t_ay = self.ay + (by - self.ay - plate_height) / 2
				local by = t_ay + plate_height
				local title_rect = {ax = ax, ay = t_ay, bx = ax + rect_width, by = by}

				if options.top_bar_alt_title_place == 'toggle' then
					cursor:zone('primary_click', title_rect, function() self:toggle_title() end)
				end

				if config.opacity.title > 0 then
					glass_plate(ass, title_rect.ax, title_rect.ay, title_rect.bx, title_rect.by, visibility, {
						material = 'dark', scale = glass_s, fill = glass_fill_k(config.opacity.title), corner = GLASS_CORNER, edge = glass_edge,
					})
				end
				local align = left_aligned and rect_ideal_width == rect_width and 6 or 4
				local x = align == 6 and title_rect.bx - padding or ax + padding
				ass:txt(x, ay + (self.size / 2), align, main_title, opts)
				title_ay = by + self.title_spacing
			end

			-- Alt title
			if alt_title and options.top_bar_alt_title_place == 'below' then
				local by = title_ay + self.alt_title_size
				local opts = {
					size = round(self.alt_title_size * 0.77),
					wrap = 2,
					color = fg,
					border = config.opacity.title > 0 and 0 or options.text_border * (state.topbar_scale or state.scale),
					border_color = bg,
					opacity = visibility,
				}
				local rect_ideal_width = round(text_width(alt_title, opts) + padding * 2)
				local rect_width = math.min(rect_ideal_width, title_bx - title_ax)
				local ax = left_aligned and title_bx - rect_width or title_ax
				local bx = ax + rect_width
				opts.clip = string.format('\\clip(%d, %d, %d, %d)', title_ax, title_ay, bx, by)
				if config.opacity.title > 0 then
					glass_plate(ass, ax, title_ay, bx, by, visibility, {
						material = 'dark', scale = glass_s, fill = glass_fill_k(config.opacity.title), corner = GLASS_CORNER, edge = glass_edge,
					})
				end
				local align = left_aligned and rect_ideal_width == rect_width and 6 or 4
				local x = align == 6 and bx - padding or ax + padding
				ass:txt(x, title_ay + self.alt_title_size / 2, align, alt_title, opts)
				title_ay = by + self.title_spacing
			end

			-- Current chapter
			if self.current_chapter then
				local padding_half = round(padding / 2)
				local prefix, postfix = left_aligned and '' or '└ ', left_aligned and ' ┘' or ''
				local text = prefix .. self.current_chapter.index .. ': ' .. self.current_chapter.title .. postfix
				local next_chapter = state.chapters[self.current_chapter.index + 1]
				local chapter_end = next_chapter and next_chapter.time or state.duration or 0
				local remaining_time = ((state.time or 0) - chapter_end) /
					(options.destination_time == 'time-remaining' and 1 or state.speed)
				local remaining_human = format_time(remaining_time, math.abs(remaining_time))
				local opts = {
					size = round(self.chapter_size * 0.77),
					italic = true,
					wrap = 2,
					color = fg,
					border = config.opacity.title > 0 and 0 or options.text_border * (state.topbar_scale or state.scale),
					border_color = bg,
					opacity = visibility * 0.8,
				}
				local remaining_width = timestamp_width(remaining_human, opts)
				local remaining_box_width = remaining_width + padding_half * 2

				-- Title
				local max_bx = title_bx - remaining_box_width - self.title_spacing
				local rect_ideal_width = round(text_width(text, opts) + padding * 2)
				local rect_width = math.min(rect_ideal_width, max_bx - title_ax)
				local ax = left_aligned and title_bx - rect_width or title_ax
				local rect = {
					ax = ax,
					ay = title_ay,
					bx = ax + rect_width,
					by = title_ay + self.chapter_size,
				}
				opts.clip = string.format('\\clip(%d, %d, %d, %d)', title_ax, title_ay, rect.bx, rect.by)
				if config.opacity.title > 0 then
					glass_plate(ass, rect.ax, rect.ay, rect.bx, rect.by, visibility, {
						material = 'dark', scale = glass_s, fill = glass_fill_k(config.opacity.title), corner = GLASS_CORNER, edge = glass_edge,
					})
				end
				local align = left_aligned and rect_ideal_width == rect_width and 6 or 4
				local x = align == 6 and rect.bx - padding or rect.ax + padding
				ass:txt(x, rect.ay + self.chapter_size / 2, align, text, opts)

				-- Time
				local time_ax = left_aligned
					and rect.ax - self.title_spacing - remaining_box_width or rect.bx + self.title_spacing
				local time_bx = time_ax + remaining_box_width
				opts.clip = nil
				if config.opacity.title > 0 then
					glass_plate(ass, time_ax, rect.ay, time_bx, rect.by, visibility, {
						material = 'dark', scale = glass_s, fill = glass_fill_k(config.opacity.title), corner = GLASS_CORNER, edge = glass_edge,
					})
				end
				ass:txt(time_ax + padding_half, rect.ay + self.chapter_size / 2, 4, remaining_human, opts)

				-- Click action
				rect.bx = time_bx
				cursor:zone('primary_click', rect, function() mp.command('script-binding uosc/chapters') end)

				title_ay = rect.by + self.title_spacing
			end
		end
		self.title_by = title_ay - 1
	else
		self.title_by = ay
	end

	return ass
end

return TopBar

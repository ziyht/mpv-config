local Element = require('elements/Element')
local Glass = require('lib/glass') -- 底板画法 / 可摆放范围（update_dimensions 里也用到，所以要放在文件开头）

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
	-- 2026-12-23 patch: 有黑边时，标题栏的内容（播放列表位置、标题、窗口按钮）收进画面范围：左右靠 ax / bx，
	-- 上方用 inset_top 把画的内容下移到画面上沿。底板是着色器画在画面上的，画不进黑边。
	-- 元素自己的矩形（感应鼠标的范围）仍在最上面，鼠标移到窗口顶上照旧能唤出标题栏
	local x0, y0, vw = Glass.area()
	self.ax = math.max(window_border_size, x0 + window_border_size)
	self.ay = window_border_size
	self.bx = math.min(display.width - window_border_size, x0 + vw - window_border_size)
	self.inset_top = math.max(0, y0 - window_border_size)
	-- We extend the hitbox so that people with low proximity options can still click on chapter button
	self.by = self.inset_top + math.max(self.size + window_border_size, min_hitbox_height - options.proximity_in)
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

-- 2026-12-13 patch: Liquid Glass 底板（参照 iOS 控制中心）。窗口按钮：悬停 = 不透明正圆，未悬停 = 烟色玻璃；
-- 标题 / 副标题 / 章节 / 「2/2」胶囊：烟色玻璃，白字加柔和的黑色光晕。
-- 2026-12-21 patch: 底板的画法、给着色器登记矩形、整帧提交都抽到了 lib/glass.lua（弹出菜单共用同一套），
-- 标题栏只决定在哪画；着色器在所有元素画完后由 lib/utils.lua 的 render 统一提交。
-- 2026-12-26: 标题栏的文字底板（标题、播放位置、章节、时间）与弹出菜单面板同材质：登记时带 panel，着色器里按面板
-- 材质画；圆角也用菜单的算法（10 × 标题栏倍率 px，见 elements/Menu.lua 的 glass_opts）。以前是方块底板专用材质
-- （上下渐变）加「底板高度 × 0.28」的圆角，与菜单面板不是同一种外观。
local GLASS_RADIUS = 10 -- 圆角半径：px × 标题栏倍率

function TopBar:render()
	local visibility = self:get_visibility()
	if visibility <= 0 then return end
	local ass = assdraw.ass_new()
	-- 画的内容的上沿（有上方黑边时 = 画面上沿，见 update_dimensions）
	local top = self.ay + self.inset_top
	-- `by` might be artificially extended so people with low proximity options
	-- can still click on chapter button, so we can't use it for rendering.
	local ax, ay, bx, by = self.ax, top, self.bx, top + self.size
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
			-- 悬停 = 不透明正圆（原配色）；未悬停 = 液态玻璃烟色底板（与标题底板同材质、图标同白字 + 黑色光晕；
			-- opacity.top_bar_buttons，0 = 不画）
			local bg_size = round(self.icon_size * 1.75)
			local bg_ax, bg_ay = rect.ax + (self.size - bg_size) / 2, rect.ay + (self.size - bg_size) / 2
			local bg_bx, bg_by = bg_ax + bg_size, bg_ay + bg_size

			local glass = config.opacity.top_bar_buttons > 0
			if is_hover then
				-- Glass.color 按 RRGGBB→BGR 换序；ui_glass 其余部分（含 ass:icon 的 border_color）把颜色串原样写进 ASS（BGR）。
				-- 这里换序回去，圆盘与图标描边才是同一个颜色（悬停前 = 旧版的红底白叉）。
					local disc = button_bg:sub(5, 6) .. button_bg:sub(3, 4) .. button_bg:sub(1, 2)
					Glass.shape(ass, Glass.color(disc, visibility), Glass.capsule, bg_ax, bg_ay, bg_bx, bg_by, bg_size / 2)
			elseif glass then
				Glass.plate(ass, bg_ax, bg_ay, bg_bx, bg_by, visibility, {
					material = 'dark', band = true, owner = self, scale = glass_s, fill = Glass.fill_k(config.opacity.top_bar_buttons), edge = glass_edge,
					panel = true, -- 未悬停的底板与菜单同材质：不做上下渐变，比标题底板多透出画面（2026-12-25）
				})
			end

			if is_hover or not glass then
				-- 悬停 / 无玻璃底板：原配色
				ass:icon(bg_ax + bg_size / 2, bg_ay + bg_size / 2, bg_size * 0.5, button.icon, {
					color = button_fg,
					border_color = button_bg,
					opacity = visibility,
					border = options.text_border * (state.topbar_scale or state.scale),
				})
			else
				-- 玻璃底板上：白图标 + 与标题相同的柔和黑色光晕
				ass:icon(bg_ax + bg_size / 2, bg_ay + bg_size / 2, bg_size * 0.5, button.icon, {
					color = fg,
					border_color = '000000',
					opacity = {main = visibility, border = visibility * 0.6},
					border = 1.6 * tb_scale,
					blur = 2.0 * tb_scale,
				})
			end

			button_ax = button_ax + self.size
		end
	end

	-- Window title
	local main_title, alt_title = self.render_titles.main, self.render_titles.alt
	if main_title or state.has_playlist then
		local padding = round(self.font_size / 2)
		local left_aligned = options.top_bar_controls == 'left'
		local title_ax, title_bx, title_ay = ax + margin, bx - margin, top + margin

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
				ay = top + (self.size - rect_height) / 2,
				bx = ax + rect_width,
				by = top + (self.size + rect_height) / 2,
			}
			-- 命中区：横向取底板，纵向放大到整个标题栏（底板小也好点）
			local hit_rect = {ax = rect.ax, ay = top, bx = rect.bx, by = by}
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
				Glass.plate(ass, rect.ax, rect.ay, rect.bx, rect.by, visibility, {
					material = 'dark', band = true, owner = self, scale = glass_s, fill = Glass.fill_k(config.opacity.playlist_position), radius = round(GLASS_RADIUS * tb_scale), panel = true,
					edge = glass_edge, boost = is_hover and 1.35 or 1,
				})
			end
			ass:txt(rect.ax + (rect.bx - rect.ax) / 2, rect.ay + (rect.by - rect.ay) / 2, 5, formatted_text, opts)
			if left_aligned then title_bx = rect.ax - margin else title_ax = rect.bx + margin end

			-- Click action
			-- 2026-12-21 patch: 先记下这块胶囊，播放列表菜单贴着它弹出（标题栏在菜单开着时保持显示）
			cursor:zone('primary_click', hit_rect, function()
				Element.set_menu_opener(self, {ax = hit_rect.ax, ay = hit_rect.ay, bx = hit_rect.bx, by = hit_rect.by})
				mp.command('script-binding ui_glass/playlist')
			end)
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
				local plate_height = math.min(round(self.font_size * 1.75), by - top)
				local t_ay = top + (by - top - plate_height) / 2
				local by = t_ay + plate_height
				local title_rect = {ax = ax, ay = t_ay, bx = ax + rect_width, by = by}

				if options.top_bar_alt_title_place == 'toggle' then
					cursor:zone('primary_click', title_rect, function() self:toggle_title() end)
				end

				if config.opacity.title > 0 then
					Glass.plate(ass, title_rect.ax, title_rect.ay, title_rect.bx, title_rect.by, visibility, {
						material = 'dark', band = true, owner = self, scale = glass_s, fill = Glass.fill_k(config.opacity.title), radius = round(GLASS_RADIUS * tb_scale), panel = true, edge = glass_edge,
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
					Glass.plate(ass, ax, title_ay, bx, by, visibility, {
						material = 'dark', band = true, owner = self, scale = glass_s, fill = Glass.fill_k(config.opacity.title), radius = round(GLASS_RADIUS * tb_scale), panel = true, edge = glass_edge,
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
					Glass.plate(ass, rect.ax, rect.ay, rect.bx, rect.by, visibility, {
						material = 'dark', band = true, owner = self, scale = glass_s, fill = Glass.fill_k(config.opacity.title), radius = round(GLASS_RADIUS * tb_scale), panel = true, edge = glass_edge,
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
					Glass.plate(ass, time_ax, rect.ay, time_bx, rect.by, visibility, {
						material = 'dark', band = true, owner = self, scale = glass_s, fill = Glass.fill_k(config.opacity.title), radius = round(GLASS_RADIUS * tb_scale), panel = true, edge = glass_edge,
					})
				end
				ass:txt(time_ax + padding_half, rect.ay + self.chapter_size / 2, 4, remaining_human, opts)

				-- Click action
				rect.bx = time_bx
				cursor:zone('primary_click', rect, function()
					Element.set_menu_opener(self, {ax = rect.ax, ay = rect.ay, bx = rect.bx, by = rect.by})
					mp.command('script-binding ui_glass/chapters')
				end)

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

--[[ 字幕 / OSD 提示字号 · 分档适配（薄壳）
逻辑复用 ~~/lua-modules/tiered.lua —— 与 ui_glass 界面分档是同一个函数，不另写。
配置在 ~~/script-opts/tiered_osd.conf：
  sub_font_size_tiers   纯文本字幕（SRT 等）字号
  osd_font_size_tiers   OSD 提示文字（show-text / osd_message，如 FHDR 方案切换提示）
档位表写法与规则同 ui_glass.conf 的 *_tiers：`画面物理高:该档字号(pt)`，命中取值、档间线性、最低档以下封底 0.75、最高档以上固定。
档位值 = 字号 pt（hidpi=2 口径，物理像素 = 值 × 2）。
键留空 = 不接管：mpv.conf / profile 里设的 sub-font-size、osd-font-size 原样生效（mpv 原规则：随画面高等比缩放）。
]]
local msg = require('mp.msg')
local opt = require('mp.options')

-- 显式加搜索路径，不依赖 mpv 默认 package.path（同 ui_glass/main.lua）
local lib_dir = mp.command_native({'expand-path', '~~/lua-modules'})
if type(lib_dir) == 'string' then package.path = lib_dir .. '/?.lua;' .. package.path end
local tiered = require('tiered')

local options = {sub_font_size_tiers = '', osd_font_size_tiers = ''}

local function apply()
	local h = mp.get_property_number('osd-height')
	if not h or h < 1 then return end
	local hidpi = mp.get_property_number('display-hidpi-scale') or 1
	-- sub-font-size / osd-font-size 的单位是「osd 高 / 720」（*-scale-by-window=yes 时）：
	-- pt × hidpi 得到物理像素，再换算回该单位；两项都是整数选项，四舍五入。
	for prop, spec in pairs({['sub-font-size'] = options.sub_font_size_tiers, ['osd-font-size'] = options.osd_font_size_tiers}) do
		local pt = tiered.size(h, spec)
		if pt then
			local value = math.max(1, math.floor(pt * hidpi * 720 / h + 0.5))
			mp.set_property_number(prop, value)
			msg.verbose(string.format('tiered_osd: osd=%d hidpi=%.3f %s=%.2fpt -> %s=%d', h, hidpi, prop, pt, prop, value))
		end
	end
end

opt.read_options(options, 'tiered_osd')
mp.observe_property('osd-height', 'native', function() apply() end)
apply()

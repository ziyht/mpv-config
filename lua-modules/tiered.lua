--[[ 分档取值（纯函数，无 mpv 依赖）
ui_glass（界面元素）与 scripts/tiered_osd.lua（字幕 / OSD 文字）共用这一份。

规格（御者 2026-12-11）：
  不同的元素有不同的设置；可按不同的等级设置不同的固定大小；等级之间自动平滑；由一个函数单独处理。

用法：
  local tiered = require('tiered')
  local value = tiered.size(osd_height, '1080:17.28, 2160:13, 2820:15.5')

档位表 spec：`画面物理高:值`，逗号分隔，档数不限、各元素各写各的。
  · 命中档位        → 该档的固定值
  · 两档之间        → 线性过渡
  · 低于最低档      → 随窗口等比缩小（值 × 高度 ÷ 最低档），最低到 FLOOR
  · 高于最高档      → 固定为最高档的值
  · spec 为空 / 无法解析 → 返回 nil，调用方回落到自己的默认规则
]]
local M = {
	FLOOR = 0.75, -- 最低档以下的缩小下限（与 ui_glass 窗口缩放下限一致）
}

local cache = {}

--- 解析档位表，返回按高度升序的 { {高度, 值}, ... }；无法解析返回 nil
function M.parse(spec)
	if type(spec) ~= 'string' then return nil end
	local hit = cache[spec]
	if hit ~= nil then return hit or nil end

	local tiers = {}
	for h, v in string.gmatch(spec, '([%d_%.]+)%s*[:=]%s*([%d_%.]+)') do
		local hh = tonumber((h:gsub('_', '')))
		local vv = tonumber((v:gsub('_', '')))
		if hh and vv and hh > 0 then
			local at = nil
			for i, t in ipairs(tiers) do
				if t[1] == hh then at = i end
			end
			if at then
				tiers[at][2] = vv
			else
				tiers[#tiers + 1] = {hh, vv}
			end
		end
	end
	if #tiers == 0 then
		cache[spec] = false
		return nil
	end
	table.sort(tiers, function(a, b) return a[1] < b[1] end)
	cache[spec] = tiers
	return tiers
end

--- 返回元素在画面高度 osd_h 下的值；未配置返回 nil
function M.size(osd_h, spec)
	local t = M.parse(spec)
	if not t then return nil end
	osd_h = tonumber(osd_h) or 0

	local lo, hi = t[1], t[#t]
	if osd_h >= hi[1] then return hi[2] end
	if osd_h <= lo[1] then return lo[2] * math.max(M.FLOOR, osd_h / lo[1]) end

	for i = 2, #t do
		local a, b = t[i - 1], t[i]
		if osd_h <= b[1] then
			return a[2] + (b[2] - a[2]) * (osd_h - a[1]) / (b[1] - a[1])
		end
	end
	return hi[2]
end

--- 调试用：值 + 落点说明，如 `15.00` / `13.75 [1080→2160 75%]` / `11.25 [floor]`
function M.describe(osd_h, spec)
	local t = M.parse(spec)
	local v = M.size(osd_h, spec)
	if not v then return '-' end
	osd_h = tonumber(osd_h) or 0
	for _, tier in ipairs(t) do
		if osd_h == tier[1] then return string.format('%.2f [tier %d]', v, tier[1]) end
	end
	if osd_h < t[1][1] then return string.format('%.2f [floor %.2f]', v, math.max(M.FLOOR, osd_h / t[1][1])) end
	if osd_h > t[#t][1] then return string.format('%.2f [above %d]', v, t[#t][1]) end
	for i = 2, #t do
		if osd_h < t[i][1] then
			local a, b = t[i - 1], t[i]
			return string.format('%.2f [%d→%d %.0f%%]', v, a[1], b[1], (osd_h - a[1]) / (b[1] - a[1]) * 100)
		end
	end
	return string.format('%.2f', v)
end

return M

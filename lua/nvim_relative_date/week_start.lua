local M = {}

---@alias nvim_relative_date.WeekStart "monday" | "sunday"

---Territories where the week starts on Sunday.
---@see https://github.com/unicode-org/cldr/blob/main/common/supplemental/supplementalData.xml (firstDay)
local sunday_territories = {}
for territory in
	([[
		AG AS BD BR BS BT BW BZ CA CO DM DO ET GT GU HK HN ID IL IN IS JM JP KE KH
		KR LA MH MM MO MT MX MZ NI NP PA PE PH PK PR PT PY SA SG SV TH TT TW UM US
		VE VI WS YE ZA ZW
	]]):gmatch("%u%u")
do
	sunday_territories[territory] = true
end

---@param locale string For example `en_US.UTF-8`
---@return nvim_relative_date.WeekStart
function M.from_locale(locale)
	-- NOTE: Windows uses names like `English_United States.1252`, which do not
	-- contain the territory code
	local territory = locale:match("^%a+[_-](%u%u)%f[%W]") or locale:match("^%a+[_-]%a+[_-](%u%u)%f[%W]")
	return sunday_territories[territory] and "sunday" or "monday"
end

---@param week_start nvim_relative_date.WeekStart | "auto"
---@return nvim_relative_date.WeekStart
function M.resolve(week_start)
	if week_start == "auto" then
		return M.from_locale(vim.v.lc_time)
	elseif week_start == "monday" or week_start == "sunday" then
		return week_start
	end

	error(
		string.format(
			'nvim-relative-date: invalid week_start: %s (expected "auto", "monday" or "sunday")',
			vim.inspect(week_start)
		),
		0
	)
end

return M

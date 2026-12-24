---Freezes the time returned by `os.time()` and `os.date()`, so tests do not
---depend on the real current date.

local M = {}

local real_time = os.time
local real_date = os.date

---@param now osdateparam Local time. The hour defaults to 12.
function M.freeze(now)
	local timestamp = real_time(now)

	-- selene: allow(incorrect_standard_library_use)
	os.time = function(date)
		if date == nil then
			return timestamp
		end
		return real_time(date)
	end

	-- selene: allow(incorrect_standard_library_use)
	os.date = function(format, time)
		return real_date(format, time or timestamp)
	end
end

function M.unfreeze()
	-- selene: allow(incorrect_standard_library_use)
	os.time = real_time
	-- selene: allow(incorrect_standard_library_use)
	os.date = real_date
end

return M

local M = {}

---Returns a function that matches the signature of `callback`.
---When called, schedules a timer that calls `callback` after `duration`
---milliseconds.
---During that time, if the function is called again, the timer is reset, and
---it starts counting `duration` milliseconds from scratch.
---
---@param callback fun(...: unknown[]): unknown
---@param duration_ms integer Number of milliseconds after which to call the `callback`
---@return fun(...: unknown[]): nil debounced
---@return fun(): nil cancel Stops the timer, if there is one
function M.debounce(callback, duration_ms)
	local latest_args = nil
	local timer = nil

	local function close_timer()
		if timer ~= nil then
			vim.uv.close(timer)
			timer = nil
		end
	end

	local function debounced(...)
		latest_args = { ... }

		if timer ~= nil then
			vim.uv.timer_stop(timer)
		else
			timer = vim.uv.new_timer()
		end

		vim.uv.timer_start(timer, duration_ms, 0, function()
			close_timer()
			vim.schedule_wrap(callback)(unpack(latest_args))
		end)
	end

	return debounced, close_timer
end

local seconds_in_hour = 60 * 60
local seconds_in_day = 24 * seconds_in_hour

---Calls `callback` each time the local date changes.
---
---@param callback fun(): nil
---@return fun(): nil stop
function M.on_date_change(callback)
	local timer = vim.uv.new_timer()
	local last_date = os.date("%Y-%m-%d")

	local function schedule_check()
		local now = os.date("*t") --[[@as osdate]]
		local seconds_since_midnight = now.hour * seconds_in_hour + now.min * 60 + now.sec
		-- NOTE: check at least once an hour, because the time left until midnight
		-- can change (DST, changing the clock, suspending the computer)
		local delay_seconds = math.min(seconds_in_day - seconds_since_midnight, seconds_in_hour)

		vim.uv.timer_start(timer, math.max(delay_seconds, 1) * 1000, 0, function()
			local current_date = os.date("%Y-%m-%d")
			if current_date ~= last_date then
				last_date = current_date
				vim.schedule(callback)
			end

			schedule_check()
		end)
	end

	schedule_check()

	return function()
		if not vim.uv.is_closing(timer) then
			vim.uv.close(timer)
		end
	end
end

return M

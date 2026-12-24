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

return M

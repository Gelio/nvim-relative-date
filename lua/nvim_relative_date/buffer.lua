local M = {}

local relative_date = require("nvim_relative_date.relative_date")
local relative_date_common = require("nvim_relative_date.common")

local namespace_id = vim.api.nvim_create_namespace("nvim_relative_date")

-- NOTE: the frontiers (`%f`) prevent matching a part of a longer number
local iso_date_pattern = "%f[%d](%d%d%d%d)%-(%d%d)%-(%d%d)%f[%D]"

-- Name of a buffer-scoped variable, that, when set, means the plugin
-- is attached to that buffer.
local buf_scoped_attached_variable_name = "nvim_relative_date_attached"

---@param year_str string
---@param month_str string
---@param day_str string
---@return osdate | nil date `nil` when there is no such date (e.g. February 30th)
local function parse_date(year_str, month_str, day_str)
	local month, day = tonumber(month_str), tonumber(day_str)

	local time = os.time({ year = tonumber(year_str), month = month, day = day })
	if time == nil then
		return nil
	end

	-- NOTE: `os.time` normalizes invalid dates (February 30th -> March 1st)
	local date = os.date("*t", time) --[[@as osdate]]
	if date.month ~= month or date.day ~= day then
		return nil
	end

	return date
end

---@param bufnr integer
---@param start_line integer 1-based, inclusive
---@param end_line integer 1-based, inclusive
---@param highlight_group string Name of the highlight group to use
---@param current_osdate osdate
---@param week_start nvim_relative_date.WeekStart | nil Defaults to "monday"
function M.show_relative_dates_in_line_range(bufnr, start_line, end_line, highlight_group, current_osdate, week_start)
	vim.api.nvim_buf_clear_namespace(bufnr, namespace_id, start_line - 1, end_line)

	local visible_buffer_lines = vim.api.nvim_buf_get_lines(bufnr, start_line - 1, end_line, true)

	-- The same dates tend to repeat, and parsing them is the most expensive part.
	---@type table<string, string | false> ISO date -> relative date
	local relative_date_cache = {}

	for line_index, line in ipairs(visible_buffer_lines) do
		local match_start_index = 1

		while true do
			-- 1-based, inclusive
			local start_column, end_column, year_str, month_str, day_str =
				line:find(iso_date_pattern, match_start_index)
			if start_column == nil or end_column == nil then
				break
			end

			match_start_index = end_column + 1

			local iso_date = line:sub(start_column, end_column)
			local target_relative_date = relative_date_cache[iso_date]
			if target_relative_date == nil then
				local target_date = parse_date(year_str, month_str, day_str)
				target_relative_date = target_date ~= nil
						and relative_date.get_relative_date(current_osdate, target_date, week_start)
					or false
				relative_date_cache[iso_date] = target_relative_date
			end

			if target_relative_date then
				-- 0-based
				local line_nr = (start_line - 1) + (line_index - 1)
				vim.api.nvim_buf_set_extmark(bufnr, namespace_id, line_nr, end_column, {
					virt_text = {
						{ string.format(" (%s)", target_relative_date), highlight_group },
					},
					virt_text_pos = "inline",
					right_gravity = false,
				})
			end
		end
	end
end

---@class nvim_relative_date.AttachBufferOpts
---@field bufnr integer
---@field invalidate_buffer fun(bufnr: integer): nil
---@field debounced_invalidate_buffer fun(bufnr: integer): nil

---@param opts nvim_relative_date.AttachBufferOpts
function M.attach(opts)
	-- NOTE: the buffer may already be attached, for example when `:edit`
	-- reloads the file and triggers `FileType` again
	vim.api.nvim_clear_autocmds({
		group = relative_date_common.augroup,
		buffer = opts.bufnr,
	})

	vim.b[opts.bufnr][buf_scoped_attached_variable_name] = true
	opts.invalidate_buffer(opts.bufnr)

	-- TODO: use nvim_buf_attach (`on_lines`) to only invalidate the lines that changed
	vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
		group = relative_date_common.augroup,
		buffer = opts.bufnr,
		callback = function()
			opts.debounced_invalidate_buffer(opts.bufnr)
		end,
	})

	vim.api.nvim_create_autocmd({ "WinScrolled", "BufEnter", "FocusGained" }, {
		group = relative_date_common.augroup,
		buffer = opts.bufnr,
		callback = function()
			-- TODO: update only the region of the window that was scrolled
			opts.debounced_invalidate_buffer(opts.bufnr)
		end,
	})
end

---@param bufnr integer
function M.detach(bufnr)
	vim.api.nvim_buf_clear_namespace(bufnr, namespace_id, 0, -1)
	vim.b[bufnr][buf_scoped_attached_variable_name] = nil

	vim.api.nvim_clear_autocmds({
		group = relative_date_common.augroup,
		buffer = bufnr,
	})
end

---@param bufnr integer
---@return boolean
function M.is_attached(bufnr)
	return vim.b[bufnr][buf_scoped_attached_variable_name] ~= nil
end

return M

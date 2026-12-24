local M = {}

local timers = require("nvim_relative_date.timers")
local relative_date_buffer = require("nvim_relative_date.buffer")
local relative_date_common = require("nvim_relative_date.common")
local week_start = require("nvim_relative_date.week_start")

---@type nvim_relative_date.FullConfig
local current_config = nil

---@type nvim_relative_date.WeekStart
local current_week_start = nil

---@param winid integer
---@return integer, integer
local function get_visible_window_lines_range(winid)
	return vim.fn.line("w0", winid), vim.fn.line("w$", winid)
end

---@param bufnr integer
local function show_relative_dates(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	if not relative_date_buffer.is_attached(bufnr) then
		return
	end

	local buf_winids = vim.fn.win_findbuf(bufnr)
	if #buf_winids == 0 then
		return
	end

	local current_osdate = os.date("*t") --[[@as osdate]]

	for _, winid in ipairs(buf_winids) do
		-- 1-based, inclusive
		local start_line, end_line = get_visible_window_lines_range(winid)

		relative_date_buffer.show_relative_dates_in_line_range(
			bufnr,
			start_line,
			end_line,
			current_config.highlight_group,
			current_osdate,
			current_week_start
		)
	end
end

---@class nvim_relative_date.DebouncedUpdate
---@field run fun(bufnr: integer): nil
---@field cancel fun(): nil

---@type table<integer, nvim_relative_date.DebouncedUpdate | nil>
local debounced_updates = {}

---@param bufnr integer
local function debounced_show_relative_dates(bufnr)
	local debounced_update = debounced_updates[bufnr]
	if debounced_update == nil then
		local run, cancel = timers.debounce(show_relative_dates, current_config.debounce_ms)
		debounced_update = { run = run, cancel = cancel }
		debounced_updates[bufnr] = debounced_update
	end

	debounced_update.run(bufnr)
end

---@param bufnr integer
local function discard_debounced_update(bufnr)
	local debounced_update = debounced_updates[bufnr]
	if debounced_update ~= nil then
		debounced_update.cancel()
		debounced_updates[bufnr] = nil
	end
end

local function detach_all_buffers()
	vim.api.nvim_clear_autocmds({ group = relative_date_common.augroup })

	-- NOTE: includes buffers that are no longer attached, like deleted ones
	for _, bufnr in ipairs(vim.tbl_keys(debounced_updates)) do
		discard_debounced_update(bufnr)
	end

	for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_valid(bufnr) and relative_date_buffer.is_attached(bufnr) then
			relative_date_buffer.detach(bufnr)
		end
	end
end

---@param bufnr integer
---@return integer
local function resolve_bufnr(bufnr)
	return bufnr == 0 and vim.api.nvim_get_current_buf() or bufnr
end

local function update_attached_buffers()
	for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
		-- NOTE: does nothing for buffers that are not attached or not visible
		show_relative_dates(bufnr)
	end
end

---@type (fun(): nil) | nil
local stop_watching_date = nil

local function create_user_commands()
	vim.api.nvim_create_user_command("RelativeDateAttach", function()
		M.attach_buffer(vim.api.nvim_get_current_buf())
	end, { desc = "Attach nvim-relative-date to the current buffer" })

	vim.api.nvim_create_user_command("RelativeDateDetach", function()
		M.detach_buffer(vim.api.nvim_get_current_buf())
	end, { desc = "Detach nvim-relative-date from the current buffer" })

	vim.api.nvim_create_user_command("RelativeDateToggle", function()
		M.toggle_buffer(vim.api.nvim_get_current_buf())
	end, { desc = "Toggle nvim-relative-date in the current buffer" })
end

---@param config nvim_relative_date.Config?
function M.setup(config)
	---@type nvim_relative_date.FullConfig
	local new_config = vim.tbl_extend("force", require("nvim_relative_date.config").default, config or {})
	-- NOTE: raises an error for invalid values, so do it before changing anything
	local new_week_start = week_start.resolve(new_config.week_start)

	if current_config ~= nil then
		detach_all_buffers()
	end

	current_config = new_config
	current_week_start = new_week_start

	vim.api.nvim_create_autocmd("FileType", {
		group = relative_date_common.augroup,
		pattern = vim.fn.join(current_config.filetypes, ","),
		callback = function(opt)
			local bufnr = opt.buf

			if current_config.should_attach_to_buffer(bufnr) then
				M.attach_buffer(bufnr)
			end
		end,
	})

	if stop_watching_date ~= nil then
		stop_watching_date()
	end
	stop_watching_date = timers.on_date_change(update_attached_buffers)

	create_user_commands()
end

---@param bufnr integer 0 for the current buffer
function M.attach_buffer(bufnr)
	bufnr = resolve_bufnr(bufnr)

	relative_date_buffer.attach({
		bufnr = bufnr,
		debounced_invalidate_buffer = debounced_show_relative_dates,
		invalidate_buffer = show_relative_dates,
	})

	vim.api.nvim_create_autocmd("BufWipeout", {
		group = relative_date_common.augroup,
		buffer = bufnr,
		callback = function()
			discard_debounced_update(bufnr)
		end,
	})
end

---@param bufnr integer 0 for the current buffer
function M.detach_buffer(bufnr)
	bufnr = resolve_bufnr(bufnr)

	discard_debounced_update(bufnr)
	relative_date_buffer.detach(bufnr)
end

---@param bufnr integer 0 for the current buffer
function M.toggle_buffer(bufnr)
	bufnr = resolve_bufnr(bufnr)

	if relative_date_buffer.is_attached(bufnr) then
		M.detach_buffer(bufnr)
	else
		M.attach_buffer(bufnr)
	end
end

return M

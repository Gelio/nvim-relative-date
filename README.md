# nvim-relative-date

[![CI](https://github.com/Gelio/nvim-relative-date/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Gelio/nvim-relative-date/actions/workflows/ci.yml)

Display relative dates as inline virtual text

## Demo

Default behavior:

![ISO dates are rendered like usual in the document.](https://github.com/Gelio/nvim-relative-date/assets/889383/237c36c0-9b3b-4e32-b632-1343b3b24b31)

With nvim-relative-date:

![Next to ISO dates within a week from now, there is a label like "(today)" rendered using virtual inline text.](https://github.com/Gelio/nvim-relative-date/assets/889383/ebbf5038-3519-4364-b47d-b7894d9bfbb4)

## Detected relative dates

- today, yesterday, tomorrow
- days of last week, this week, next week (see
  [`week_start`](#configuration-optional))

Only ISO dates (`YYYY-MM-DD`) are detected.

## Requirements

Neovim 0.10 or newer (for inline virtual text).

## Installation

- Using [lazy.nvim](https://github.com/folke/lazy.nvim):

  ```lua
  {
      "Gelio/nvim-relative-date",
      config = true,
      ft = "markdown",
      cmd = { "RelativeDateAttach", "RelativeDateToggle" },
  }
  ```

- Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

  ```lua
  use {
      "Gelio/nvim-relative-date",
      config = function()
           require("nvim_relative_date").setup()
      end,
      ft = "markdown",
      cmd = { "RelativeDateAttach", "RelativeDateToggle" },
  }
  ```

## Configuration (optional)

By default, the plugin will attach to all Markdown buffers and show relative
dates as inline virtual text using the `Comment` highlight group.

The `setup()` method accepts the following configuration options:

- `debounce_ms` (`integer`) - number of milliseconds to wait between the buffer
  text changed or the window was scrolled and the plugin should update the dates
  in the buffer.

  Default: `100`

- `highlight_group` (`string`) - highlight group to use for the inline text

  Default: `Comment`

- `filetypes` (`string[]`) - filetypes to consider enabling this plugin in. For
  each buffer with this filetype, `should_attach_to_buffer` will be executed to
  determine if the plugin should attach to it.

  Use `{ "*" }` to consider all filetypes and execute more advanced logic in
  `should_attach_to_buffer`.

  Default: `{ "markdown" }`

- `should_attach_to_buffer` (`fun(bufnr: integer): boolean`) - a function that
  is run for each buffer with the filetype mentioned in `filetypes`. The output
  of this function determines if the plugin should attach to that buffer.

  Default: accepts all normal buffers (with an empty `buftype`)

- `week_start` (`"auto" | "monday" | "sunday"`) - first day of the week. It
  determines which days belong to the last, this, and next week.

  `"auto"` uses the territory of the current locale (`:echo v:lc_time`). For
  example, weeks start on Sunday for `en_US` and on Monday for `en_GB`. When the
  territory is unknown (like in the `C` locale), weeks start on Monday.

  Default: `"auto"`

For example, to also use the plugin in text files, except for large ones:

```lua
require("nvim_relative_date").setup({
    highlight_group = "DiagnosticHint",
    filetypes = { "markdown", "text" },
    should_attach_to_buffer = function(bufnr)
        return vim.bo[bufnr].buftype == ""
            and vim.api.nvim_buf_line_count(bufnr) < 10000
    end,
})
```

When using lazy.nvim, pass these options as `opts = { ... }` instead of
`config = true`, and add the additional filetypes to `ft`.

## Commands

nvim-relative-date exposes the following Ex commands:

- `RelativeDateAttach` - attaches the plugin to the current buffer (even if the
  buffer wouldn't be attached to given the current configuration).

- `RelativeDateDetach` - detaches the plugin from the current buffer.

- `RelativeDateToggle` - works like `RelativeDateAttach` or `RelativeDateDetach`
  depending on whether the current buffer is attached to or not.

## Lua API

The same actions are available as Lua functions, for example to use in mappings:

```lua
local relative_date = require("nvim_relative_date")
local bufnr = vim.api.nvim_get_current_buf()

relative_date.attach_buffer(bufnr)
relative_date.detach_buffer(bufnr)
relative_date.toggle_buffer(bufnr)
```

Call `setup()` before using them.

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md).

## Recommended plugins

nvim-relative-date works well with:

- [cmp-natdat](https://github.com/Gelio/cmp-natdat) - a
  [nvim-cmp](https://github.com/hrsh7th/nvim-cmp) source for expanding relative
  dates into ISO dates.

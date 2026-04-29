local M = {}

local defaults = {
  -- Name of the Ghostty key table that passes Ctrl-h/j/k/l through to Neovim.
  key_table = "nvim",

  -- Automatically activate/deactivate the Ghostty key table with Neovim.
  auto_activate = true,

  -- Disable vim-tmux-navigator's default mappings while running inside Ghostty.
  disable_tmux_navigator = true,

  -- Create Ctrl-h/j/k/l mappings in Neovim.
  create_mappings = true,

  -- Delay activation a little so Ghostty has finished focusing the terminal.
  activation_delay_ms = 100,

  mappings = {
    h = { wincmd = "h", ghostty_direction = "left", desc = "Move left" },
    j = { wincmd = "j", ghostty_direction = "down", desc = "Move down" },
    k = { wincmd = "k", ghostty_direction = "up", desc = "Move up" },
    l = { wincmd = "l", ghostty_direction = "right", desc = "Move right" },
  },
}

M.opts = vim.deepcopy(defaults)

local function merge_opts(opts)
  M.opts = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
end

local function is_ghostty()
  return vim.env.TERM_PROGRAM == "ghostty" or vim.env.TERM == "xterm-ghostty" or vim.env.GHOSTTY_RESOURCES_DIR ~= nil
end

local function is_available()
  return vim.uv.os_uname().sysname == "Darwin" and is_ghostty() and vim.fn.executable("osascript") == 1
end

local function escape_applescript_string(value)
  return tostring(value):gsub("\\", "\\\\"):gsub('"', '\\"')
end

local function run_ghostty_action(action)
  if not is_available() then
    return false
  end

  vim.fn.jobstart({
    "osascript",
    "-e",
    'tell application "Ghostty"',
    "-e",
    "set targetTerminal to focused terminal of selected tab of front window",
    "-e",
    ('perform action "%s" on targetTerminal'):format(escape_applescript_string(action)),
    "-e",
    "end tell",
  }, { detach = true })

  return true
end

function M.perform_action(action)
  return run_ghostty_action(action)
end

function M.activate_key_table()
  if not M.opts.key_table or M.opts.key_table == "" then
    return false
  end

  return run_ghostty_action("activate_key_table:" .. M.opts.key_table)
end

function M.deactivate_key_table()
  return run_ghostty_action("deactivate_key_table")
end

function M.navigate(wincmd, ghostty_direction)
  local current_win = vim.api.nvim_get_current_win()

  vim.cmd("wincmd " .. wincmd)

  if vim.api.nvim_get_current_win() == current_win then
    run_ghostty_action("goto_split:" .. ghostty_direction)
  end
end

local function map_navigation()
  for key, mapping in pairs(M.opts.mappings) do
    vim.keymap.set("n", "<C-" .. key .. ">", function()
      M.navigate(mapping.wincmd, mapping.ghostty_direction)
    end, { desc = mapping.desc .. " window/Ghostty pane", silent = true })

    vim.keymap.set(
      "t",
      "<C-" .. key .. ">",
      ([[<C-\><C-n><cmd>lua require("ghostty-navigator").navigate(%q, %q)<CR>]]):format(
        mapping.wincmd,
        mapping.ghostty_direction
      ),
      { desc = mapping.desc .. " window/Ghostty pane", silent = true }
    )
  end
end

local function setup_autocmds()
  local group = vim.api.nvim_create_augroup("GhosttyNavigator", { clear = true })

  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = function()
      vim.defer_fn(M.activate_key_table, M.opts.activation_delay_ms)
    end,
  })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = M.deactivate_key_table,
  })

  vim.api.nvim_create_autocmd("VimSuspend", {
    group = group,
    callback = M.deactivate_key_table,
  })

  vim.api.nvim_create_autocmd("VimResume", {
    group = group,
    callback = function()
      vim.defer_fn(M.activate_key_table, M.opts.activation_delay_ms)
    end,
  })
end

function M.setup(opts)
  merge_opts(opts)

  if not is_available() then
    return
  end

  if M.opts.disable_tmux_navigator then
    vim.g.tmux_navigator_no_mappings = 1
  end

  if M.opts.create_mappings then
    map_navigation()
  end

  if M.opts.auto_activate then
    setup_autocmds()
  end
end

return M

-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")
-- Always-insert setup: only real files, not the dashboard, explorer, help etc.
local function is_file_buffer(buf)
  return vim.bo[buf].buftype == "" and vim.bo[buf].modifiable
end

local function go_insert()
  if is_file_buffer(0) and vim.api.nvim_get_mode().mode == "n" then
    vim.cmd("startinsert")
  end
end

-- Every time a file buffer gets entered: start insert mode
vim.api.nvim_create_autocmd("BufEnter", {
  callback = function()
    vim.schedule(go_insert)
  end,
})

-- Whenever normal mode is reached anyway (after visual mode etc.): back to insert mode
vim.api.nvim_create_autocmd("ModeChanged", {
  pattern = "*:n",
  callback = function()
    vim.schedule(go_insert)
  end,
})

-- This file loads late (LazyVim "VeryLazy"), so the first file is already open
go_insert()
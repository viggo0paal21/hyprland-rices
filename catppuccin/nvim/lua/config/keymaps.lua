-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
-- Always-insert setup: Esc and Ctrl+C no longer leave insert mode
vim.keymap.set("i", "<Esc>", "<Nop>")
vim.keymap.set("i", "<C-c>", "<Nop>")

-- Save and quit without leaving insert mode
vim.keymap.set({ "i", "n" }, "<C-s>", "<Cmd>w<CR>", { desc = "Save file" })
vim.keymap.set({ "i", "n" }, "<C-q>", "<Cmd>q<CR>", { desc = "Quit" })
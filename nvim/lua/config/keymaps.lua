-- Keymaps are automatically loaded on the VeryLazy event.
-- LazyVim defaults: https://www.lazyvim.org/keymaps
--
-- Colemak note: Colemak lives in the keyboard firmware, so Neovim sees QWERTY keycodes.
-- Letter mnemonics (w, b, e, f, t, ciw, dd, /) work unchanged. hjkl are scattered on
-- Colemak, so these maps add arrow-key versions of the hjkl-based defaults.
-- Arrows: Go60 base layer (inverted T) / Q13 Fn layer under U N E I.

local map = vim.keymap.set

-- Window focus: arrows instead of <C-h/j/k/l> (LazyVim uses <C-arrows> for resize; moved below)
map("n", "<C-Left>", "<C-w>h", { desc = "Go to left window", remap = true })
map("n", "<C-Down>", "<C-w>j", { desc = "Go to lower window", remap = true })
map("n", "<C-Up>", "<C-w>k", { desc = "Go to upper window", remap = true })
map("n", "<C-Right>", "<C-w>l", { desc = "Go to right window", remap = true })

-- Window resize moves to Ctrl+Shift+arrows
map("n", "<C-S-Up>", "<cmd>resize +2<cr>", { desc = "Increase window height" })
map("n", "<C-S-Down>", "<cmd>resize -2<cr>", { desc = "Decrease window height" })
map("n", "<C-S-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease window width" })
map("n", "<C-S-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase window width" })

-- Buffers: Shift+arrows alongside LazyVim's <S-h>/<S-l>
map("n", "<S-Left>", "<cmd>bprevious<cr>", { desc = "Prev buffer" })
map("n", "<S-Right>", "<cmd>bnext<cr>", { desc = "Next buffer" })

-- Move lines: Alt+Up/Down alongside LazyVim's <A-j>/<A-k>
map("n", "<A-Down>", "<cmd>execute 'move .+' . v:count1<cr>==", { desc = "Move line down" })
map("n", "<A-Up>", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", { desc = "Move line up" })
map("i", "<A-Down>", "<esc><cmd>m .+1<cr>==gi", { desc = "Move line down" })
map("i", "<A-Up>", "<esc><cmd>m .-2<cr>==gi", { desc = "Move line up" })
map("v", "<A-Down>", ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv", { desc = "Move selection down" })
map("v", "<A-Up>", ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv", { desc = "Move selection up" })

-- Habits from VS Code while you learn
map({ "n", "i", "v" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save file" }) -- LazyVim has this too; kept explicit


-- Enter between a bracket pair, like {|}, opens an indented middle line and keeps the closer below.
-- Other Enter presses use the normal indent rules (treesitter, cindent, or filetype indent).
-- blink.cmp runs this map as its fallback when the completion menu is closed.
local bracket_pairs = { ["{}"] = true, ["()"] = true, ["[]"] = true }
map("i", "<CR>", function()
  local col = vim.fn.col(".")
  local around_cursor = vim.api.nvim_get_current_line():sub(col - 1, col)
  return bracket_pairs[around_cursor] and "<CR><C-o>O" or "<CR>"
end, { expr = true, desc = "Enter with smart indent between brackets" })

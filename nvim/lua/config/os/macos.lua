-- macOS-only options. Loaded from config/options.lua.
-- Alt maps (<A-Up>/<A-Down> move lines) need the terminal to send Option as Meta:
--   Ghostty: macos-option-as-alt = true   WezTerm: send_composed_key_when_left_alt_is_pressed = false
--   iTerm2: Profiles > Keys > Left Option key = Esc+   Neovide: vim.g.neovide_input_macos_option_key_is_meta = "both"
if vim.g.neovide then
  vim.g.neovide_input_macos_option_key_is_meta = "both"
end

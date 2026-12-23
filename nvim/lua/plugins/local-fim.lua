-- Local code autocomplete: llama.vim talking to a llama.cpp server on this machine.
-- On by default on macOS only. Other machines: set local_fim.enabled = true in lua/user/local.lua.
--
-- Start the server first (it downloads the model the first time):
--   llama-server --fim-qwen-3b-default     fast, light
--   llama-server --fim-qwen-7b-default     better suggestions, slower
--
-- Insert mode: Tab = accept all, Shift+Tab = accept one line, Alt+W = accept one word,
--              Alt+F = ask for a suggestion now.  :LlamaToggle turns it off and on.
local settings = require("user.settings").local_fim

local function accept(kind)
  if vim.fn.exists("*llama#is_fim_hint_shown") == 0 or not vim.api.nvim_eval("llama#is_fim_hint_shown()") then
    return
  end
  LazyVim.create_undo()
  vim.schedule(function()
    vim.fn["llama#fim_accept"](kind)
  end)
  return true
end

return {
  {
    "ggml-org/llama.vim",
    cond = settings.enabled, -- cond (not enabled) keeps it in lazy-lock.json on every machine
    event = "InsertEnter",
    cmd = { "LlamaToggle", "LlamaEnable" },
    init = function()
      vim.g.llama_config = {
        endpoint_fim = settings.endpoint,
        show_info = 0,
        -- Tab / Shift+Tab go through blink.cmp below. llama.vim would otherwise delete
        -- blink's own Tab map each time a suggestion disappears.
        keymap_fim_accept_full = "",
        keymap_fim_accept_line = "",
        keymap_fim_accept_word = "<A-w>",
        keymap_fim_trigger = "<A-f>", -- the default starts with Space, which makes Space lag in insert mode
        keymap_fim_next = "",
        keymap_fim_prev = "",
        keymap_debug_toggle = "",
        -- Instruction editing needs a chat model; its defaults also take over Tab and Esc in normal mode.
        keymap_inst_trigger = "",
        keymap_inst_rerun = "",
        keymap_inst_continue = "",
        keymap_inst_accept = "",
        keymap_inst_cancel = "",
      }
    end,
  },
  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      if not settings.enabled then
        return
      end
      -- LazyVim's Tab already runs snippet jump, then ai_accept, then a normal Tab.
      LazyVim.cmp.actions.ai_accept = function()
        return accept("full")
      end
      opts.keymap = opts.keymap or {}
      opts.keymap["<S-Tab>"] = {
        "snippet_backward",
        function()
          return accept("line")
        end,
        "fallback",
      }
    end,
  },
}

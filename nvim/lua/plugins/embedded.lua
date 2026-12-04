-- C / embedded setup for Zephyr, FreeRTOS and bare-metal Cortex-M work.
-- Pair with the LazyVim extras: lang.clangd and lang.cmake (enable them in :LazyExtras).
return {
  -- clangd: let it ask the cross compiler for its system headers, and find the
  -- compile_commands.json in whatever build folder the project uses
  -- (build/, cmake-build-debug/, cmake-build-release/, build-esp32/ ...).
  -- If several exist, the most recently built one wins.
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        clangd = {
          before_init = function(params, config)
            local root = config.root_dir
            if not root then
              return
            end
            local dbs = {}
            for _, pattern in ipairs({ "/cmake-build-*/compile_commands.json", "/build*/compile_commands.json" }) do
              vim.list_extend(dbs, vim.fn.glob(root .. pattern, false, true))
            end
            if #dbs == 0 then
              return -- fall back to clangd's own search (project root, build/)
            end
            table.sort(dbs, function(a, b)
              return vim.uv.fs_stat(a).mtime.sec > vim.uv.fs_stat(b).mtime.sec
            end)
            params.initializationOptions = params.initializationOptions or {}
            params.initializationOptions.compilationDatabasePath = vim.fs.dirname(dbs[1])
          end,
          cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
            "--function-arg-placeholders",
            "--fallback-style=llvm",
            "--query-driver=**", -- trust any compiler in compile_commands.json (gcc, arm-none-eabi-gcc, xtensa, ...)
          },
        },
      },
    },
  },

  -- Syntax highlighting for the file types you touch around firmware.
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "c",
        "cpp",
        "cmake",
        "make",
        "asm",
        "devicetree", -- .dts / .overlay
        "kconfig", -- Kconfig / prj.conf
        "python",
        "yaml",
        "json",
        "toml",
        "markdown",
      },
    },
  },
}

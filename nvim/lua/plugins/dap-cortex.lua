-- Cortex-M debug through OpenOCD and the GDB built-in DAP server (GDB 14 or later).
-- Presets come from the first .debug-presets.json file above the current directory.
local PRESET_FILE = ".debug-presets.json"
local STOP_WAIT_MS = 2000
local OPENOCD_LOG = vim.fs.joinpath(vim.fn.stdpath("state"), "openocd.log")

local platform = require("user.platform")
local settings = require("user.settings").cortex

-- The DAP mode of GDB needs Python. The Arm GDB build for Windows needs Python 3.8 (python38.dll),
-- set by settings.cortex.gdb_python_home. Only the GDB process gets this Python.
-- Other tools in Neovim keep the default Python.
local function gdb_env()
  local home = settings.gdb_python_home
  if not home then
    return nil -- inherit Neovim's environment
  end
  return platform.env_list({ PYTHONHOME = home }, { home })
end

local function gdb_command()
  local candidates = type(settings.gdb) == "table" and settings.gdb or { settings.gdb }
  return platform.find_executable(candidates) or candidates[1]
end

local server_job = nil

local function stop_server()
  if not server_job then
    return
  end
  local job = server_job
  server_job = nil
  vim.fn.jobstop(job)
  -- A new OpenOCD cannot open the probe until the old OpenOCD releases it.
  vim.fn.jobwait({ job }, STOP_WAIT_MS)
end

local function load_presets()
  local file = vim.fs.find(PRESET_FILE, { upward = true, path = vim.fn.getcwd() })[1]
  if not file then
    return nil, PRESET_FILE .. " not found above " .. vim.fn.getcwd()
  end
  local ok, data = pcall(vim.json.decode, table.concat(vim.fn.readfile(file), "\n"))
  if not ok then
    return nil, file .. ": " .. tostring(data)
  end
  return data, vim.fs.dirname(file)
end

-- The path can contain wildcards. The newest matching file wins.
local function resolve_file(root, path)
  if vim.fn.isabsolutepath(path) == 0 then
    path = vim.fs.joinpath(root, path)
  end
  local matches = vim.fn.glob(path, true, true)
  table.sort(matches, function(a, b)
    return vim.uv.fs_stat(a).mtime.sec > vim.uv.fs_stat(b).mtime.sec
  end)
  return matches[1] and vim.fs.normalize(matches[1])
end

local function resolve_preset(name)
  local data, root_or_error = load_presets()
  if not data then
    vim.notify(root_or_error, vim.log.levels.ERROR)
    return nil
  end
  local preset = data.presets and data.presets[name]
  if not preset then
    vim.notify("Unknown preset: " .. name, vim.log.levels.ERROR)
    return nil
  end

  local cfg = vim.tbl_extend("force", {
    interface = settings.interface,
    target = settings.target,
    port = settings.port,
    connect_under_reset = false,
  }, data.defaults or {}, preset)

  cfg.root = root_or_error
  for _, key in ipairs({ "elf", "image" }) do
    if cfg[key] then
      local pattern = cfg[key]
      cfg[key] = resolve_file(cfg.root, pattern)
      if not cfg[key] then
        vim.notify(("Preset '%s': no file matches %s"):format(name, pattern), vim.log.levels.ERROR)
        return nil
      end
    end
  end
  return cfg
end

-- handlers.on_line(line) is optional. handlers.on_exit(code, log_tail) runs only when OpenOCD stops by itself.
local function run_openocd(cfg, extra_args, handlers)
  if vim.fn.executable("openocd") == 0 then
    vim.notify("openocd is not on PATH", vim.log.levels.ERROR)
    return
  end
  stop_server()

  local cmd = { "openocd", "-f", cfg.interface }
  if cfg.transport then
    -- The transport must be selected before the target file loads.
    vim.list_extend(cmd, { "-c", "transport select " .. cfg.transport })
  end
  vim.list_extend(cmd, { "-f", cfg.target })
  if cfg.connect_under_reset then
    -- OpenOCD holds NRST low while the probe connects. This works when the firmware disables the SWD pins.
    vim.list_extend(cmd, { "-c", "reset_config srst_only srst_nogate connect_assert_srst" })
  end
  vim.list_extend(cmd, extra_args)

  local log = {}
  local partial_line = ""
  vim.fn.writefile({}, OPENOCD_LOG)
  local job
  job = vim.fn.jobstart(cmd, {
    on_stderr = function(_, lines)
      -- A chunk can end inside a line. The next chunk continues that line.
      lines[1] = partial_line .. lines[1]
      partial_line = table.remove(lines)
      for _, line in ipairs(lines) do
        if line ~= "" then
          table.insert(log, line)
          vim.fn.writefile({ line }, OPENOCD_LOG, "a")
          if handlers.on_line then
            handlers.on_line(line)
          end
        end
      end
    end,
    on_exit = function(_, code)
      if server_job ~= job then
        return
      end
      server_job = nil
      handlers.on_exit(code, table.concat(log, "\n", math.max(1, #log - 9)))
    end,
  })
  server_job = job
end

local function flash(name, on_done)
  local cfg = resolve_preset(name)
  if not cfg then
    return
  end
  local image = cfg.image or cfg.elf
  if not image then
    vim.notify("Preset '" .. name .. "' has no image or elf", vim.log.levels.ERROR)
    return
  end
  vim.notify("Flashing " .. image)
  run_openocd(cfg, { "-c", ("program {%s} verify reset exit"):format(image) }, {
    on_exit = function(code, log_tail)
      if code == 0 then
        vim.notify("Flash done: " .. name)
        if on_done then
          on_done()
        end
      else
        vim.notify("Flash failed:\n" .. log_tail, vim.log.levels.ERROR)
      end
    end,
  })
end

local function attach(name)
  local cfg = resolve_preset(name)
  if not cfg then
    return
  end
  if not cfg.elf then
    vim.notify("Preset '" .. name .. "' has no elf", vim.log.levels.ERROR)
    return
  end
  local listening = "Listening on port " .. cfg.port .. " for gdb connections"
  local attached = false
  local server_args = { "-c", "gdb port " .. cfg.port }
  if cfg.connect_under_reset then
    -- The firmware can disable the JTAG pins soon after reset. Halt in the reset vector before GDB connects.
    vim.list_extend(server_args, { "-c", "init", "-c", "reset halt" })
  end
  run_openocd(cfg, server_args, {
    on_line = function(line)
      if attached or not line:find(listening, 1, true) then
        return
      end
      attached = true
      vim.notify("OpenOCD ready. Starting GDB.")
      require("dap").run({
        type = "gdb",
        request = "attach",
        name = "Cortex-M: " .. name,
        program = cfg.elf,
        target = "localhost:" .. cfg.port,
        cwd = cfg.root,
      })
    end,
    on_exit = function(_, log_tail)
      vim.notify("OpenOCD stopped:\n" .. log_tail, vim.log.levels.ERROR)
    end,
  })
end

local function complete_presets(arg_lead)
  local data = load_presets()
  local names = {}
  for name in pairs(data and data.presets or {}) do
    if vim.startswith(name, arg_lead) then
      table.insert(names, name)
    end
  end
  table.sort(names)
  return names
end

return {
  {
    "mfussenegger/nvim-dap",
    init = function()
      local with_preset = { nargs = 1, complete = complete_presets }
      vim.api.nvim_create_user_command("DebugFlash", function(opts)
        flash(opts.args)
      end, with_preset)
      vim.api.nvim_create_user_command("DebugAttach", function(opts)
        attach(opts.args)
      end, with_preset)
      vim.api.nvim_create_user_command("DebugFlashAttach", function(opts)
        flash(opts.args, function()
          attach(opts.args)
        end)
      end, with_preset)
      vim.api.nvim_create_user_command("DebugFlashRelease", function()
        flash("release")
      end, {})
      vim.api.nvim_create_user_command("DebugStop", stop_server, {})
      vim.api.nvim_create_autocmd("VimLeavePre", { callback = stop_server })
    end,
    opts = function()
      local dap = require("dap")
      dap.set_log_level("TRACE")

      dap.adapters.gdb = {
        type = "executable",
        command = gdb_command(),
        args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
        options = { env = gdb_env() },
      }

      -- Manual fallback for a GDB server that you start yourself.
      local function pick_elf()
        return vim.fn.input("ELF file: ", vim.fn.getcwd() .. "/build/", "file")
      end

      local function pick_target()
        return vim.fn.input("GDB server (host:port): ", "localhost:3333")
      end

      local manual_attach = {
        name = "Cortex-M: attach to GDB server",
        type = "gdb",
        request = "attach",
        program = pick_elf,
        target = pick_target,
        cwd = "${workspaceFolder}",
      }

      for _, filetype in ipairs({ "c", "cpp", "rust" }) do
        dap.configurations[filetype] = dap.configurations[filetype] or {}
        table.insert(dap.configurations[filetype], manual_attach)
      end
    end,
  },
}

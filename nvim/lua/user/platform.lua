-- OS detection and small path/executable helpers shared by the whole config.
-- Everything here is plain Lua plus vim.* so it can load before lazy.nvim.
local M = {}

local has = function(feature)
  return vim.fn.has(feature) == 1
end

M.is_windows = has("win32")
M.is_mac = has("mac") or has("macunix")
M.is_wsl = has("wsl")
M.is_linux = not M.is_windows and not M.is_mac -- includes WSL

--- "windows" | "macos" | "wsl" | "linux"
M.os = (M.is_windows and "windows") or (M.is_mac and "macos") or (M.is_wsl and "wsl") or "linux"

--- Separator for PATH-style environment variables.
M.path_sep = M.is_windows and ";" or ":"

--- Executable name with ".exe" on Windows.
function M.exe(name)
  return M.is_windows and name .. ".exe" or name
end

--- First command from the list that is on PATH (or an absolute path that is executable), else nil.
---@param candidates string[]
function M.find_executable(candidates)
  for _, cmd in ipairs(candidates) do
    if cmd and cmd ~= "" and vim.fn.executable(cmd) == 1 then
      return cmd
    end
  end
end

--- Join path parts, skipping nil, and normalize. Returns nil if the first part is nil.
function M.path(...)
  local parts = { ... }
  if parts[1] == nil then
    return nil
  end
  local clean = {}
  for _, p in ipairs(parts) do
    if p ~= nil then
      table.insert(clean, p)
    end
  end
  return vim.fs.normalize(vim.fs.joinpath(unpack(clean)))
end

--- True if the path exists (file or directory).
function M.exists(path)
  return path ~= nil and (vim.uv or vim.loop).fs_stat(path) ~= nil
end

--- Copy of the current environment as a "KEY=VALUE" list, with `extra` set and
--- `prepend_path` dirs put in front of PATH. Used for jobs that need a tweaked env.
---@param extra? table<string,string>
---@param prepend_path? string[]
function M.env_list(extra, prepend_path)
  extra = extra or {}
  local env = {}
  for key, value in pairs(vim.fn.environ()) do
    -- Windows has hidden variables like "=C:" that cannot be passed back.
    if not key:find("=", 1, true) and extra[key] == nil then
      if key:lower() == "path" and prepend_path and #prepend_path > 0 then
        value = table.concat(prepend_path, M.path_sep) .. M.path_sep .. value
      end
      table.insert(env, key .. "=" .. value)
    end
  end
  for key, value in pairs(extra) do
    table.insert(env, key .. "=" .. value)
  end
  return env
end

return M

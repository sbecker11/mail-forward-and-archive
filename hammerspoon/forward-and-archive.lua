-- Forward and Archive: Hammerspoon launcher
-- https://github.com/sbecker11/mail-forward-and-archive
--
-- Binds a global hotkey that runs forward-and-archive.applescript
-- (installed next to this file in ~/.hammerspoon/) against Mail's selection.
--
-- Load it from ~/.hammerspoon/init.lua with:
--     require("forward-and-archive")

local M = {}

-- ===== CONFIGURATION =====
M.mods = { "ctrl", "alt", "cmd" }   -- hotkey modifiers
-- Hotkeys live in ~/.hammerspoon/forward-and-archive-hotkeys.lua, a local
-- file that returns { { key = "F", label = "Leads", to = "a@b.com" }, ... }.
-- hammerspoon/update-hammerspoon.sh appends to it and never overwrites it, so
-- re-installing this module keeps your hotkeys. With no hotkeys file, one
-- hotkey (Ctrl-Option-Cmd-F) forwards to the AppleScript's destAddress.
-- Mail-only: the hotkeys are switched on while Mail is the frontmost app and
-- off otherwise, so they can share keys with hotkeys you use elsewhere.
M.mailOnly = true
M.hotkeysPath = hs.configdir .. "/forward-and-archive-hotkeys.lua"
M.defaultBindings = { { key = "F", label = "Forward", to = nil } }
-- ==========================

M.scriptPath = hs.configdir .. "/forward-and-archive.applescript"
M.logPath = os.getenv("HOME") .. "/Library/Logs/forward-and-archive.log"
M.task = nil   -- kept here so the running task isn't garbage-collected

local function notify(title, text, persistent)
  hs.notify.new({
    title = title,
    informativeText = text,
    soundName = persistent and "Basso" or nil,
    withdrawAfter = persistent and 0 or 5,
  }):send()
end

-- Turns the script's report into a notification; problems stay on screen.
function M.report(text)
  text = text or ""
  print("[forward-and-archive]\n" .. text)
  local problems, summary = 0, nil
  for line in text:gmatch("[^\n]+") do
    if line:find("FAILED", 1, true) or line:find("STILL IN INBOX", 1, true)
        or line:match("^NOT IN INBOX") then
      problems = problems + 1
    end
    if line:match("^Out of Inbox:") or line:match("^Selected: 0") then
      summary = line
    end
  end
  summary = summary or "no summary in report"
  if problems > 0 then
    notify("Forward and Archive: " .. problems .. " problem(s)",
      summary .. " — details on clipboard and in " .. M.logPath, true)
  else
    notify("Forward and Archive finished", summary, false)
  end
end

function M.run(binding)
  binding = binding or M.defaultBindings[1]
  local front = hs.application.frontmostApplication()
  if not front or front:name() ~= "Mail" then
    hs.alert.show("Forward and Archive: switch to Mail and select messages first")
    return
  end
  if not hs.fs.attributes(M.scriptPath) then
    hs.alert.show("Forward and Archive: script not found at " .. M.scriptPath)
    return
  end
  if M.task and M.task:isRunning() then
    hs.alert.show("Forward and Archive is already running")
    return
  end

  hs.alert.show("Forward and Archive → " .. (binding.label or binding.to or "default") .. "…")
  -- The script's run handler is `on run {input, parameters}`. The second
  -- argument tells it to skip its own notification and return the report.
  M.task = hs.task.new("/usr/bin/osascript", function(exitCode, stdOut, stdErr)
    if exitCode ~= 0 then
      print("[forward-and-archive] exit " .. tostring(exitCode) .. ": " .. tostring(stdErr))
      notify("Forward and Archive failed (exit " .. tostring(exitCode) .. ")",
        (stdErr ~= "" and stdErr or "no error text") .. " — see Hammerspoon Console", true)
      return
    end
    M.report(stdOut)
  end, { M.scriptPath, binding.to or "", "hammerspoon" })
  M.task:start()
end

-- Loads the local hotkeys file; falls back to the single default hotkey.
function M.loadBindings()
  if not hs.fs.attributes(M.hotkeysPath) then return M.defaultBindings end
  local ok, list = pcall(dofile, M.hotkeysPath)
  if not ok or type(list) ~= "table" or #list == 0 then
    print("[forward-and-archive] ignoring " .. M.hotkeysPath .. ": " .. tostring(list))
    hs.alert.show("Forward and Archive: hotkeys file unreadable, using Ctrl-Option-Cmd-F only")
    return M.defaultBindings
  end
  return list
end

M.bindings = M.loadBindings()
M.hotkeys = {}
for _, b in ipairs(M.bindings) do
  table.insert(M.hotkeys, hs.hotkey.new(b.mods or M.mods, b.key, function() M.run(b) end))
end

function M.setEnabled(on)
  for _, hk in ipairs(M.hotkeys) do
    if on then hk:enable() else hk:disable() end
  end
end

if M.mailOnly then
  local front = hs.application.frontmostApplication()
  M.setEnabled(front ~= nil and front:name() == "Mail")
  -- Kept on M so the watcher isn't garbage-collected.
  M.watcher = hs.application.watcher.new(function(appName, event)
    if event == hs.application.watcher.activated then
      M.setEnabled(appName == "Mail")
    end
  end)
  M.watcher:start()
else
  M.setEnabled(true)
end

return M

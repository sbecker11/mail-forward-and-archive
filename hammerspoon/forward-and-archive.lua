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
M.key  = "F"                        -- hotkey key  (default: Ctrl-Option-Cmd-F)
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

function M.run()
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

  hs.alert.show("Forward and Archive…")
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
  end, { M.scriptPath, "", "hammerspoon" })
  M.task:start()
end

M.hotkey = hs.hotkey.bind(M.mods, M.key, M.run)

return M

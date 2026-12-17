-- Forward and Archive for Apple Mail + Gmail
-- https://github.com/sbecker11/mail-forward-and-archive
--
-- Forwards every selected message in Apple Mail to a destination address,
-- archives the selection with Mail's own Archive command (Ctrl-Cmd-A),
-- and verifies that each message actually left the Inbox.
--
-- Runs from the Hammerspoon hotkey or a macOS Shortcuts "Run AppleScript" action.
-- The run log is copied to the clipboard and appended to
-- ~/Library/Logs/forward-and-archive.log.

-- ===== CONFIGURATION =====
-- destAddress: where selected messages are forwarded when the caller passes
-- no address. The Hammerspoon launcher passes each hotkey's own address as
-- the first argument (see hammerspoon/forward-and-archive-hotkeys.example.lua).
property destAddress : "destination@example.com"
-- ==========================

on run {input, parameters}
	-- A text first argument containing "@" overrides destAddress.
	try
		if class of input is text and input contains "@" then set my destAddress to input
	end try
	set logLines to {"To: " & (my destAddress)}
	set msgRefs to {}
	set checks to {} -- {message id, Inbox mailbox, account name} per message found in an Inbox
	
	-- 1. Capture the selection (does not move keyboard focus).
	--    Each message's Inbox is found through its account: `mailbox of msg`
	--    often returns Gmail's All Mail copy, but the account is still right.
	--    A message whose Message-ID isn't in that Inbox has nothing to archive.
	tell application "Mail"
		set selectedMessages to selection
		set end of logLines to "Selected: " & (count of selectedMessages) & " message(s)"
		repeat with m in selectedMessages
			set m to contents of m
			set end of msgRefs to m
			set found to my inboxCheck(m)
			if class of found is list then
				set end of checks to found
			else
				set end of logLines to found
			end if
		end repeat
	end tell
	if (count of msgRefs) is 0 then
		return my showLog(logLines, parameters)
	end if
	
	-- 2. Archive FIRST, while focus is still on the message list.
	--    Ctrl-Cmd-A files messages into the account's Archive mailbox
	--    (set in Mail > Settings > Accounts > Mailbox Behaviors).
	if (count of checks) is 0 then
		set end of logLines to "Archive skipped: no selected message is in an Inbox"
	else
		try
			tell application "Mail" to activate
			tell application "System Events"
				repeat 20 times
					if frontmost of process "Mail" then exit repeat
					delay 0.25
				end repeat
				delay 0.5
				set frontApp to name of first process whose frontmost is true
				keystroke "a" using {control down, command down}
			end tell
			set end of logLines to "Archive keystroke sent (frontmost: " & frontApp & ")"
		on error errMsg number errNum
			set end of logLines to "Archive keystroke FAILED: " & errMsg & " (" & errNum & ")"
		end try
		delay 1
	end if
	
	-- 3. Forward each captured message (references stay valid after archiving)
	tell application "Mail"
		repeat with theMessage in msgRefs
			set theMessage to contents of theMessage
			try
				set theSubject to subject of theMessage
			on error
				set theSubject to "(subject unavailable)"
			end try
			set end of logLines to ""
			set end of logLines to "• " & theSubject
			try
				set forwarded to forward theMessage without opening window
				tell forwarded
					make new to recipient at end of to recipients with properties {address:(my destAddress)}
					send
				end tell
				set end of logLines to "   forwarded: OK"
			on error errMsg number errNum
				set end of logLines to "   forward FAILED: " & errMsg & " (" & errNum & ")"
			end try
		end repeat
	end tell
	
	-- 4. Verify (10 s total) in each message's own Inbox. Any error counts as
	--    STILL IN INBOX, so a Mail failure can never be reported as success.
	set end of logLines to ""
	set remaining to checks
	tell application "Mail"
		repeat 10 times
			set stillIn to {}
			repeat with c in remaining
				set c to contents of c
				set mid to item 1 of c
				set inboxBox to item 2 of c
				try
					if (count of (messages of inboxBox whose message id is mid)) > 0 then set end of stillIn to c
				on error
					set end of stillIn to c
				end try
			end repeat
			set remaining to stillIn
			if (count of remaining) is 0 then exit repeat
			delay 1
		end repeat
	end tell
	set end of logLines to "Out of Inbox: " & ((count of checks) - (count of remaining)) & " of " & (count of checks)
	repeat with c in remaining
		set end of logLines to "   STILL IN INBOX (" & (item 3 of c) & "): " & (item 1 of c)
	end repeat
	
	return my showLog(logLines, parameters)
end run

-- Returns {message id, Inbox mailbox, account name} when the message is in its
-- account's Inbox, otherwise a log line saying why it isn't.
on inboxCheck(m)
	tell application "Mail"
		try
			set mid to message id of m
			set acct to account of mailbox of m
			set inboxBox to mailbox "INBOX" of acct
			if (count of (messages of inboxBox whose message id is mid)) > 0 then
				return {mid, inboxBox, name of acct}
			end if
			return "NOT IN INBOX (already in " & (name of acct) & "/" & (name of mailbox of m) & "): " & (subject of m)
		on error errMsg number errNum
			return "Inbox lookup FAILED: " & errMsg & " (" & errNum & ")"
		end try
	end tell
end inboxCheck

-- The Hammerspoon launcher passes "hammerspoon" as the second run argument
-- and posts its own notification from the returned report.
on showLog(logLines, parameters)
	set AppleScript's text item delimiters to linefeed
	set report to logLines as text
	set AppleScript's text item delimiters to ""
	set the clipboard to report
	
	set problems to 0
	set summary to ""
	repeat with l in logLines
		set l to contents of l
		if l contains "FAILED" or l contains "STILL IN INBOX" or l starts with "NOT IN INBOX" then set problems to problems + 1
		if l starts with "Out of Inbox:" or l starts with "Selected: 0" then set summary to l
	end repeat
	
	try
		set stamp to do shell script "date '+%Y-%m-%d %H:%M:%S'"
		do shell script "printf '%s\\n' " & quoted form of ("=== " & stamp & " (" & problems & " problem(s))" & linefeed & report) & " >> " & quoted form of (my logPath())
	end try
	
	if parameters is not "hammerspoon" then
		if problems > 0 then
			display notification (summary & " — details on clipboard") with title "Forward and Archive: " & problems & " problem(s)" sound name "Basso"
		else
			display notification summary with title "Forward and Archive finished"
		end if
	end if
	return report
end showLog

on logPath()
	return (POSIX path of (path to home folder)) & "Library/Logs/forward-and-archive.log"
end logPath

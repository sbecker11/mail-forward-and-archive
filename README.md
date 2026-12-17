# Mail Forward and Archive

The AppleScript icon on each Mac:

<p><img src="src/applescript-icon-mac-intel.png" alt="AppleScript icon on Mac Intel" width="32" height="32"> <strong>Mac Intel</strong>&nbsp;&nbsp;&nbsp;<img src="src/applescript-icon-mac-m4.png" alt="AppleScript icon on Mac M4" width="32" height="32"> <strong>Mac M4</strong></p>

An AppleScript for **Apple Mail**, run from a macOS Shortcut or a Hammerspoon hotkey, that does three things in one step for whatever messages you've selected:

1. **Archives** them out of the Inbox, using Mail's own Archive command.
2. **Forwards** each one, with its full original content, to an address you choose.
3. **Verifies** that each message actually left the Inbox, and shows a log of everything it did.

It was built for a Gmail account in Apple Mail, where the obvious AppleScript approaches don't work (see [Why it works this way](#why-it-works-this-way)). Typical use: send recruiter emails and job-alert digests from a personal inbox to a dedicated recruiting inbox and clear them out in one keystroke.

---

## Contents

- [Requirements](#requirements)
- [Setup](#setup)
  - [Create the NewArchived label in Gmail on the web](#create-the-newarchived-label-in-gmail-on-the-web)
  - [Point Mail's Archive behavior at that label](#point-mails-archive-behavior-at-that-label)
  - [Configure the script](#configure-the-script)
  - [Run the script](#run-the-script)
- [Option A: Set up an Apple Shortcut](#option-a-set-up-an-apple-shortcut)
- [Option B: Set up a Hammerspoon hotkey](#option-b-set-up-a-hammerspoon-hotkey)
  - [Automatic install](#automatic-install)
  - [Manual install](#manual-install)
  - [After installing](#after-installing)
  - [Hotkeys](#hotkeys)
  - [Updating](#updating)
  - [Uninstalling](#uninstalling)
- [Usage](#usage)
- [Reading the log](#reading-the-log)
- [How it works](#how-it-works)
- [Why it works this way](#why-it-works-this-way)
- [Troubleshooting](#troubleshooting)
- [Limitations](#limitations)
- [Repository layout](#repository-layout)
- [License](#license)

---

## Requirements

- macOS with **Apple Mail**, plus either **Shortcuts** (built in) or **[Hammerspoon](https://www.hammerspoon.org/)** (free) to launch the script.
- A Gmail (IMAP) account set up in Mail. Other IMAP accounts will probably work, but they haven't been tested.
- Accessibility permission for whichever launcher you use, so it can send keystrokes. The setup sections cover this.

---

## Setup

### Create the `NewArchived` label in Gmail on the web

The script archives into a normal Gmail label named `NewArchived`. Create that label in Gmail before you point Mail at it:

1. Open [Gmail](https://mail.google.com) in a browser and sign in to the account you use in Apple Mail.
2. In the left sidebar, scroll down and click **More** if the label list is collapsed.
3. At the bottom of the label list, click **Create new label**.
4. In **Please enter a new label name**, type `NewArchived`.
5. Leave **Nest label under** unchecked, so the label is top-level.
6. Click **Create**.

`NewArchived` should now appear in the sidebar label list. If **Create new label** is not in the sidebar, use **Settings** (the gear) → **See all settings** → **Labels** → **Create new label**, then use the same name.

You can instead create it from Apple Mail with **Mailbox → New Mailbox**, choosing your Gmail account as the **Location**. Don't put it under _On My Mac_.

After either method, confirm the label is visible in Gmail on the web, then in Apple Mail choose **Mailbox → Get All New Mail** so the new label is available when you [point Mail's Archive behavior at that label](#point-mails-archive-behavior-at-that-label).

> **Why not Gmail's built-in archive?** Mail's default "Archive" mailbox for Gmail is mapped to _All Mail_, and moves into All Mail don't reliably remove the Inbox label. A real label behaves like an ordinary folder.

### Point Mail's Archive behavior at that label

**Mail → Settings → Accounts →** _(your Gmail account)_ **→ Mailbox Behaviors → Archive Mailbox:** choose the `NewArchived` label.

After this, ⌃⌘A, whether you press it or the script does, files messages into your label.

### Configure the script

Open `src/forward-and-archive.applescript` and edit the property at the top:

```applescript
property destAddress : "destination@example.com" -- where to forward
```

Each message's own account is used to find its Inbox, so the script works with messages from any account.

### Run the script

There are two ways to run `src/forward-and-archive.applescript` on messages you have selected in an account's Inbox. Hold ⌘ and click to select more than one message.

- **Option A.** A shortcut in the Shortcuts app. Continue with [Option A](#option-a-set-up-an-apple-shortcut).
- **Option B.** A Hammerspoon hotkey. Skip to [Option B](#option-b-set-up-a-hammerspoon-hotkey).

---

## Option A: Set up an Apple Shortcut

To use Hammerspoon instead, skip this section and go to [Option B](#option-b-set-up-a-hammerspoon-hotkey).

1. Open **Shortcuts**, create a new shortcut, and name it something like _Forward and Archive_.
2. Add a **Run AppleScript** action.
3. Replace its entire contents with the configured script from [Configure the script](#configure-the-script).
4. Optional: in the shortcut's details, turn on **Pin in Menu Bar** and/or assign a **keyboard shortcut**.

Grant permissions on the first run:

- **System Settings → Privacy & Security → Accessibility:** enable **Shortcuts**. If you launch from the menu bar or a keyboard shortcut, also enable **Shortcuts Events** if it's listed.
- Allow Shortcuts to control **System Events** and **Mail** when prompted. If you clicked Don't Allow earlier, re-enable it under **Privacy & Security → Automation**.
- After changing Accessibility settings, quit Shortcuts completely (⌘Q) and reopen it.

---

## Option B: Set up a Hammerspoon hotkey

[Hammerspoon](https://www.hammerspoon.org/) is a free macOS automation tool scripted in Lua. Use it instead of Shortcuts if you want hotkeys that don't depend on the Shortcuts app or its permission prompts, including several hotkeys that each forward to a different address. It runs the **same** AppleScript.

Complete [Create the NewArchived label in Gmail on the web](#create-the-newarchived-label-in-gmail-on-the-web) and [Point Mail's Archive behavior at that label](#point-mails-archive-behavior-at-that-label) first. You can skip [Configure the script](#configure-the-script), because the installer fills in your addresses.

### Automatic install

From the repository folder:

```bash
./hammerspoon/install.sh
```

The installer:

1. Installs Hammerspoon with Homebrew (`brew install --cask hammerspoon`) if it isn't already installed.
2. Prompts for the forward-to address (`destAddress`).
3. Copies a configured copy of the AppleScript and the Lua module into `~/.hammerspoon/`. Any existing copies are backed up as `.bak`.
4. Adds `require("forward-and-archive")` to `~/.hammerspoon/init.lua`, if it isn't already there.
5. Launches Hammerspoon.

To run it non-interactively:

```bash
DEST_ADDRESS="destination@example.com" ./hammerspoon/install.sh
```

### Manual install

1. Install Hammerspoon: `brew install --cask hammerspoon`, or download it from hammerspoon.org.
2. Copy `src/forward-and-archive.applescript` to `~/.hammerspoon/` and edit the `destAddress` property at the top.
3. Copy `hammerspoon/forward-and-archive.lua` to `~/.hammerspoon/`.
4. Add this line to `~/.hammerspoon/init.lua`:
   ```lua
   require("forward-and-archive")
   ```

### After installing

1. **System Settings → Privacy & Security → Accessibility:** enable **Hammerspoon**.
2. Optional: in Hammerspoon's **Preferences**, turn on **Launch Hammerspoon at login**.
3. Click the Hammerspoon menu-bar icon and choose **Reload Config**.
4. In Mail, select messages in the Inbox and press **⌃⌥⌘F** (Control-Option-Command-F), the default hotkey. To set up your own hotkeys, see [Hotkeys](#hotkeys).
5. On the first run, allow control of **Mail** and **System Events** when prompted. If you missed the prompt, enable it under **Privacy & Security → Automation**.

The hotkeys are switched on only while Mail is the frontmost app; in any other app the keystroke passes through untouched. The run log goes to the clipboard and `~/Library/Logs/forward-and-archive.log`, the same as with Shortcuts, and a notification gives the result; one that reports a problem stays on screen until dismissed.

### Hotkeys

Each hotkey forwards the selected messages to its own address, then archives and verifies them like any other run. You can have as many as you like, for example one per destination inbox:

| Hotkey | Forwards to | Label shown |
|---|---|---|
| ⌃⌥⌘L | `you+leads@example.com` | Leads |
| ⌃⌥⌘P | `you+political@example.com` | Political |

**How they behave**

- **Mail only.** The hotkeys switch on when Mail becomes the frontmost app and off when you leave it, so in any other app the keystroke passes through untouched. A key can therefore also be used by a different hotkey outside Mail, such as a global ⌃⌥⌘L in your own `init.lua`. To make the forward hotkeys global instead, set `M.mailOnly = false` in `forward-and-archive.lua`.
- **One address per hotkey.** The launcher passes the hotkey's address to the AppleScript, which uses it instead of `destAddress`. Several keys may share one address.
- **Feedback.** Pressing a hotkey shows an alert naming it ("Forward and Archive → Leads…"). The first line of the run log shows the address used (`To: …`).
- **Default.** With no hotkeys file, a single hotkey, ⌃⌥⌘F, forwards to the AppleScript's `destAddress`. This is how a fresh `install.sh` works.
- **One run at a time.** Pressing a hotkey while a run is in progress shows "already running" and does nothing.

Release the hotkey promptly after pressing it. The script sends ⌃⌘A about half a second later, and modifier keys still held down could combine with it.

#### The hotkeys file

Hotkeys live in their own local file, `~/.hammerspoon/forward-and-archive-hotkeys.lua`, separate from the module, so updating or re-installing the module never touches them:

```lua
return {
  { key = "L", label = "Leads",     to = "you+leads@example.com" },
  { key = "P", label = "Political", to = "you+political@example.com" },
}
```

| Field | Required | Meaning |
|---|---|---|
| `key` | yes | The key pressed with ⌃⌥⌘, e.g. `"L"` |
| `to` | yes | Address the selected messages are forwarded to |
| `label` | no | Name shown in the alert; defaults to the address |
| `mods` | no | Modifiers for this hotkey only, e.g. `{ "ctrl", "cmd" }`; defaults to ⌃⌥⌘ |

If the file has a syntax error, Hammerspoon shows "hotkeys file unreadable" and falls back to the default ⌃⌥⌘F; the Hammerspoon Console shows the error.

#### Adding a hotkey

Use the update script, which appends any hotkey whose key isn't in the file yet and never changes or removes an existing one:

```bash
./hammerspoon/update-hammerspoon.sh L=you+leads@example.com=Leads
```

To keep a standing list, put it in `hammerspoon/hotkeys.conf`. This file is gitignored, so your addresses stay out of the repository; `hotkeys.conf.example` shows the format, one hotkey per line:

```
L  you+leads@example.com      Leads
P  you+political@example.com  Political
```

Then run the script with no arguments. On another Mac, the same `hotkeys.conf` and one script run give the same hotkeys.

| Option | Effect |
|---|---|
| `KEY=ADDRESS[=LABEL]` | Hotkeys to ensure exist; replaces reading `hotkeys.conf` |
| `--dry-run` | Shows what would change; writes nothing |
| `--no-reload` | Skips reloading Hammerspoon |
| `HS_DIR=…` | Uses another Hammerspoon folder (default `~/.hammerspoon`) |
| `HOTKEYS_CONF=…` | Uses another hotkeys list (default `hammerspoon/hotkeys.conf`) |

A key that is already bound to a different address is reported ("already bound to something else") and left unchanged.

#### Changing or removing a hotkey

The script only adds hotkeys, so make changes by hand:

1. Edit or delete the entry in `~/.hammerspoon/forward-and-archive-hotkeys.lua`.
2. Make the same change in `hammerspoon/hotkeys.conf`. Otherwise the next run of `update-hammerspoon.sh` adds a deleted hotkey back.
3. Reload the config.

### Updating

After pulling a new version of the repository, run:

```bash
./hammerspoon/update-hammerspoon.sh
```

It refreshes the installed AppleScript (keeping your `destAddress`) and Lua module, keeping `.bak` backups; creates the hotkeys file on first run, carrying over the hotkeys your old module bound; appends hotkeys from `hammerspoon/hotkeys.conf`; makes sure `init.lua` loads the module; and reloads Hammerspoon (via the `hs` command-line tool if installed, otherwise reload by hand). Re-running `./hammerspoon/install.sh` also works and keeps your hotkeys.

### Uninstalling

Remove the `require("forward-and-archive")` line from `~/.hammerspoon/init.lua`, delete `~/.hammerspoon/forward-and-archive.*` and `~/.hammerspoon/forward-and-archive-hotkeys.lua`, and reload the config.

---

## Usage

1. In Mail, click the account's **Inbox** in the sidebar, not All Mail or a smart mailbox.
2. Click a message in the list so keyboard focus is on the message list.
3. Select one or more messages (⌘-click or ⇧-click).
4. Run the shortcut, or press a Hammerspoon hotkey (⌃⌥⌘F by default; see [Hotkeys](#hotkeys)).

No dialog opens. A notification gives the result ("Out of Inbox: N of N", or the number of problems), and the full log is copied to the clipboard and appended to `~/Library/Logs/forward-and-archive.log`.

Running the shortcut again on the same message forwards it again. If you don't want duplicates at the destination, deduplicate there.

---

## Reading the log

A successful run:

```
Selected: 6 message(s)
Archive keystroke sent (frontmost: Mail)

• SHAWN, I think this job might be right for you!
   forwarded: OK

• Your latest Oracle jobs
   forwarded: OK

Out of Inbox: 6 of 6
```

| Line                                       | Meaning                                                                                                                                                           |
| ------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Selected: N message(s)`                   | What Mail reported as selected.                                                                                                                                   |
| `Archive keystroke sent (frontmost: Mail)` | ⌃⌘A was sent while Mail was frontmost. If another app is named, the keystroke went to the wrong place.                                                            |
| `• <subject>`                              | The message's **subject line**. Job digests often use the first listing as the subject, but the whole message is forwarded.                                       |
| `forwarded: OK`                            | The forward was created and sent.                                                                                                                                 |
| `Out of Inbox: X of N`                     | Messages confirmed gone from the Inbox after up to 10 seconds. Any error during this check counts as _still in Inbox_, so a failure can't be reported as success. |
| `STILL IN INBOX (<account>): <message-id>` | That message didn't leave the Inbox. See [Troubleshooting](#troubleshooting).                                                                                     |
| `NOT IN INBOX (already in <account>/<mailbox>): <subject>` | The message wasn't in its account's Inbox when you ran the script, so there was nothing to archive. It is still forwarded, and the run counts as a problem. |
| `Archive skipped: no selected message is in an Inbox` | Every selected message was already out of the Inbox, so ⌃⌘A wasn't sent. |

---

## How it works

1. **Capture.** Read Mail's selection and store a reference and Message-ID for each message, and look the Message-ID up in the Inbox of the message's account. This doesn't move keyboard focus.
2. **Archive first.** Bring Mail to the front, wait until it's actually frontmost, and send ⌃⌘A. This has to happen _before_ forwarding, because sending a forward moves focus away from the message list and the keystroke would then do nothing.
3. **Forward.** Forward each stored message, without opening a window, to `destAddress`. The references stay valid after archiving because Mail tends to hand the script the _All Mail_ copy of a Gmail message, which archiving doesn't remove.
4. **Verify.** Poll each message's Inbox for its Message-ID for up to 10 seconds total.

---

## Why it works this way

This design came out of a long round of trial and error. If you want to adapt the script, here's what **didn't** work with Gmail in Apple Mail:

| Approach                                                                  | Result                                                                                                                                                              |
| ------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `move msg to mailbox "Archived"`                                          | Error -1728. Gmail has no such folder unless you create the label.                                                                                                  |
| `move msg to` Mail's "Archive" mailbox (mapped to All Mail)               | Reported OK, but the message stayed in the Inbox.                                                                                                                   |
| Deciding "already archived" from `mailbox of msg`                         | Unreliable. Mail often returns the **All Mail** copy even when you selected the message in the Inbox.                                                               |
| Finding the Inbox copy by Message-ID and `move`-ing it to a real label    | The label was added, but the Inbox copy stayed. With Gmail, an AppleScript `move` behaves like a **copy**. Turning on Gmail's IMAP Auto-Expunge didn't change this. |
| `set deleted status of msg to true`                                       | **Crashed Mail.** Every later command failed with -609, "Connection is invalid".                                                                                    |
| Clicking _Message → Archive_ via System Events                            | Unreliable. The menu item may be missing or disabled for the selection, and clicking a disabled item fails silently.                                                |
| Sending ⌃⌘A _after_ forwarding                                            | Did nothing. Focus had left the message list.                                                                                                                       |
| **Sending ⌃⌘A _before_ forwarding, with Archive pointed at a real label** | ✅ Works for one or many messages.                                                                                                                                  |

Two other AppleScript pitfalls came up along the way:

- Don't name a variable or handler parameter `container` inside `tell application "Mail"`. It's a reserved term in Mail's dictionary and silently breaks lookups.
- Don't wrap verification in a bare `try` that ignores errors. A crashed Mail then looks like success.

---

## Troubleshooting

`Archive keystroke FAILED: Shortcuts is not allowed to send keystrokes. (1002)`
Grant Accessibility access under [Option A](#option-a-set-up-an-apple-shortcut). If it's already on, remove Shortcuts from the list with **−**, add it back, and relaunch Shortcuts.

`Archive keystroke sent (frontmost: <something other than Mail>)`
Mail didn't come to the front in time. Click into Mail's message list before running. If it keeps happening, increase the `delay 0.5` after the frontmost loop.

`STILL IN INBOX` **even though the keystroke was sent**

- Make sure you selected the messages in the account's **Inbox**, with focus on the message list.
- Press ⌃⌘A yourself on the same message. If that doesn't archive it either, it's a Mail or Gmail problem, not the script. Check _Mailbox Behaviors_ under [Point Mail's Archive behavior at that label](#point-mails-archive-behavior-at-that-label).
- Force a refresh with **Mailbox → Get All New Mail**, or **Take All Accounts Offline** and then **Online**, and compare with Gmail on the web.

`NOT IN INBOX (already in …)`
The message had already left the Inbox, for example because it was selected from the Archive mailbox or from search results. Select messages in an Inbox.

`forward FAILED: …`
Check that the account can send mail and that `destAddress` is correct.

**Hammerspoon hotkey does nothing**
Make sure Mail is the frontmost app (the hotkeys are off in every other app) and that the config loaded: the Hammerspoon Console should show no errors after **Reload Config**. Check that `~/.hammerspoon/init.lua` contains `require("forward-and-archive")`, that the key is listed in `~/.hammerspoon/forward-and-archive-hotkeys.lua`, and that no other app has claimed the same hotkey.

**A hotkey I deleted came back**
`update-hammerspoon.sh` re-adds every hotkey listed in `hammerspoon/hotkeys.conf`. Delete it there too (see [Changing or removing a hotkey](#changing-or-removing-a-hotkey)).

**Hammerspoon:** `Forward and Archive failed — see Hammerspoon Console`
Open the Console from the Hammerspoon menu-bar icon. The osascript error is printed there. "Not allowed to send keystrokes" means Accessibility isn't enabled for Hammerspoon. "Not authorized to send Apple events" means the Automation permission was denied.

**Mail quit unexpectedly**
Make sure you're running the current script. Earlier experimental versions that set `deleted status` crash Mail. The current version starts its log with `Selected:` followed by `Archive keystroke sent`.

---

## Limitations

- **Hammerspoon launcher is new.** The AppleScript is the tested version, but the Hammerspoon launcher hasn't been run end-to-end yet. Please report any problems.
- **UI-dependent.** Archiving relies on a simulated ⌃⌘A, so Mail must be able to come to the front, and focus must be on the message list.
- **No deduplication.** Re-running forwards again.
- **Tested setup:** Apple Mail with Gmail over IMAP, run from macOS Shortcuts in October 2026. Mail's scripting behavior changes between macOS releases.

---

## Repository layout

```
mail-forward-and-archive/
├── README.md
├── LICENSE
├── hammerspoon/
│   ├── forward-and-archive.lua                       # Hammerspoon hotkey module
│   ├── forward-and-archive-hotkeys.example.lua       # format of ~/.hammerspoon/forward-and-archive-hotkeys.lua
│   ├── hotkeys.conf.example                          # copy to hotkeys.conf (gitignored) for update-hammerspoon.sh
│   ├── install.sh                                    # installs Hammerspoon + hotkey
│   └── update-hammerspoon.sh                         # refreshes installed files, appends missing hotkeys
├── src/
│   └── forward-and-archive.applescript   # Shortcuts "Run AppleScript" action, or run by Hammerspoon
├── tests/
│   └── test-update-hammerspoon.sh        # ./tests/test-update-hammerspoon.sh
└── tools/
    └── list-mailboxes.applescript        # diagnostic: list account and mailbox names
```

---

## License

MIT. See [LICENSE](LICENSE).

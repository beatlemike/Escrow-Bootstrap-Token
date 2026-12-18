<img src="Bootstrap%20Token%20Escrow%20Icon.png" alt="Bootstrap Token Escrow" width="128">

# Escrow Bootstrap Token
![platform][platform-Jamf-shield] ![language][language-zshell-shield] ![ui][ui-AppleScript-shield]

**macOS** script for use in **Jamf** that prompts for a local administrator's credentials to force a Bootstrap Token escrow to Jamf Pro.

---

## Overview

| Script | Checks Escrow Status | Prompts for Admin | Validates Secure Token | Escrows Token | Notifies if Escrowed |
|--------|----------------------|-------------------|------------------------|---------------|----------------------|
| [Escrow Bootstrap Token](Escrow%20Bootstrap%20Token.zsh) | ✅ | ✅ | ✅ | ✅ | ✅ |

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Checks whether the Mac computer's Bootstrap Token is already escrowed to Jamf Pro
- Lets the user know with a dialog if no action is needed
- Prompts for a local administrator's username and password
- Validates the admin account before attempting the escrow
- Generates and escrows the Bootstrap Token to Jamf Pro
- Logs every step to the terminal and a log file

---

## Where It Looks

**Bootstrap Token:**
```
/usr/bin/profiles status -type bootstraptoken
/usr/bin/profiles install -type bootstraptoken
```

**System-level paths:**
- `/usr/bin/osascript`
- `/usr/bin/dscl`
- `/usr/sbin/dseditgroup`
- `/usr/sbin/sysadminctl`
- `/bin/launchctl`

**Log file:**
```
~/Library/Logs/ORG/Escrow Bootstrap Token <date>.log    (user logged in)
/Library/Logs/ORG/Escrow Bootstrap Token <date>.log     (no user logged in)
```

---

## How It Works

1. **Check for a logged-in user**
   - Exits with a warning if no one is logged in, or the console user is `root` or `loginwindow`

2. **Check escrow status**
   - Reads `profiles status -type bootstraptoken`
   - If already escrowed, shows a dialog saying no action is needed and exits successfully

3. **Prompt for admin credentials**
   - Shows a dialog for a local administrator's username, then a hidden dialog for the password
   - Exits if the user clicks Cancel or leaves either field blank

4. **Validate the admin**
   - Confirms the account exists, is in the `admin` group, has a Secure Token, and the password is correct
   - Exits with a warning for whichever check fails

5. **Escrow the Bootstrap Token**
   - Runs `profiles install -type bootstraptoken` with the admin's credentials
   - Logs each line of output with a timestamp

6. **Verify the escrow**
   - Re-checks the escrow status and exits with `0` on success or `1` on failure

---

## Usage

Intended to be deployed as a Jamf policy:

- Must be run as root
- Self Service (Software Center) or a policy scoped to Mac computers missing an escrowed Bootstrap Token
- Requires a logged-in user and a local administrator account with a Secure Token

---

## Notes for Developers

- Dialogs use `osascript` `display dialog` run as the logged-in user via `launchctl asuser`, so no Automation (TCC) approval for System Events is needed
- `osascript` errors are sent to `/dev/null`, so a dialog that fails to launch logs as a user cancel; remove `2>/dev/null` when troubleshooting
- Dialog text lives in the **Dialog Text** section of Global Variables
- All exits route through `exitScript`, which logs the closing banner with the result

[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green
[ui-AppleScript-shield]: https://img.shields.io/badge/ui-AppleScript-yellow

<!--
Shield Library
- Add the badge to the line under the title, e.g. ![api][api-Jamf Pro-shield]
- Copy the matching reference line above this comment block
- Delete every shield you didn't use, keep only the ones in this README
- Colors: platform = blue, language = green, api = purple, ui = yellow

# # # # # Platform # # # # #
[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue

# # # # # Language # # # # #
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green

# # # # # UI # # # # #
[ui-AppleScript-shield]: https://img.shields.io/badge/ui-AppleScript-yellow
-->

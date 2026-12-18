#!/bin/zsh --no-rcs

####################################################################################################
#
# Escrow Bootstrap Token
#
####################################################################################################
#
# Description
#
#   Prompts for a local administrator's username and password to manually force a Bootstrap Token
#   escrow to Jamf Pro.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Global Variables
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Dialog Text
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

dialog_title="Your Organization"
dialog_username_message="Your Mac needs to update its secure connection to Your Organization.\n\nPlease enter a local administrator username:"
dialog_password_message="Please enter the password for the local administrator account:"
dialog_escrowed_message="Your Mac is already securely connected to Your Organization. No action needed."

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# User
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Get the logged in user, their UID, and their home folder
logged_in_user=$(/usr/bin/stat -f %Su /dev/console)
logged_in_user_uid=$(/usr/bin/id -u "$logged_in_user" 2>/dev/null)
user_home=$(/usr/bin/dscl . -read "/Users/$logged_in_user" NFSHomeDirectory | /usr/bin/awk '{print $2}')

# Admin credentials entered in the dialogs
admin_user=""
admin_password=""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Use the user's Logs folder if someone's logged in, otherwise the system Logs folder
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	log_dir="/Library/Logs/ORG"
else
	log_dir="$user_home/Library/Logs/ORG"
fi
log_name="Escrow Bootstrap Token $(/bin/date "+%Y-%m-%d %H.%M.%S").log"
logfile="$log_dir/$log_name"

####################################################################################################
#
# Functions
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Logs a timestamped message to terminal
logMe() {
	local msg="$1"
	local notimestamp="$2"

	if [[ -z "$msg" || -n "$notimestamp" ]]; then
		echo "$msg"
		[[ -n "$logfile" ]] && echo "$msg" >> "$logfile"
		return
	fi

	local ts
	ts=$(date "+%b %e %T")

	echo "$ts $msg"
	[[ -n "$logfile" ]] && echo "$ts $msg" >> "$logfile"
}

# Logs a success message
logSuccess() {
	logMe "✅ $1"
}

# Logs a warning message
logWarn() {
	logMe "⚠️ $1"
}

# Logs an error message
logError() {
	logMe "❌ $1"
}

# Logs the closing banner and exits with the given code
exitScript() {
	logMe ""
	logMe "================================================================" "banner"
	if [[ "$1" -eq 0 ]]; then
		logMe " ✅ Bootstrap Token Escrow Complete" "banner"
	else
		logMe " ❌ Bootstrap Token Escrow Failed ($1)" "banner"
	fi
	logMe "================================================================" "banner"

	exit "$1"
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Checks
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Return the Bootstrap Token escrow status (YES/NO)
getEscrowStatus() {
	/usr/bin/profiles status -type bootstraptoken | /usr/bin/awk '/escrowed to server/ {print $NF}'
}

# Exits if the Bootstrap Token is already escrowed
checkEscrowStatus() {
	escrow_status=$(getEscrowStatus)
	if [[ "$escrow_status" == "YES" || "$escrow_status" == "Yes" ]]; then
		logSuccess "Bootstrap Token is escrowed."
		showEscrowedDialog
		exitScript 0
	fi
	logMe "🔴 Bootstrap Token missing."
}

# Lets the user know the Bootstrap Token is already escrowed
showEscrowedDialog() {
	/bin/launchctl asuser "$logged_in_user_uid" /usr/bin/osascript >/dev/null 2>&1 <<EOT
	display dialog "$dialog_escrowed_message" with title "$dialog_title" with icon note buttons {"OK"} default button "OK"
EOT
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Admin Prompt
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Prompts for a local admin's username using a native macOS dialog
promptForAdminUser() {
	admin_user=$(/bin/launchctl asuser "$logged_in_user_uid" /usr/bin/osascript 2>/dev/null <<EOT
	set theResponse to display dialog "$dialog_username_message" default answer "" with title "$dialog_title" with icon caution buttons {"Cancel", "OK"} default button "OK"
	return text returned of theResponse
EOT
)
	# Exit if the user clicked Cancel or left it blank
	if [[ -z "$admin_user" ]]; then
		logMe "🔴 User canceled escrow."
		exitScript 1
	fi
}

# Prompts for the admin's password using a native macOS dialog
promptForAdminPassword() {
	admin_password=$(/bin/launchctl asuser "$logged_in_user_uid" /usr/bin/osascript 2>/dev/null <<EOT
	set theResponse to display dialog "$dialog_password_message" default answer "" with title "$dialog_title" with icon caution buttons {"Cancel", "OK"} default button "OK" with hidden answer
	return text returned of theResponse
EOT
)
	# Exit if the user clicked Cancel or left it blank
	if [[ -z "$admin_password" ]]; then
		logMe "🔴 User canceled escrow."
		exitScript 1
	fi
}

# Makes sure the account exists, is an admin, has a Secure Token, and the password is right
validateAdmin() {
	# Account exists
	if ! /usr/bin/id "$admin_user" >/dev/null 2>&1; then
		logWarn "Account '$admin_user' doesn't exist."
		exitScript 1
	fi

	# Account is an admin
	if ! /usr/sbin/dseditgroup -o checkmember -m "$admin_user" admin >/dev/null 2>&1; then
		logWarn "'$admin_user' is not an admin."
		exitScript 1
	fi

	# Account has a Secure Token
	if ! /usr/sbin/sysadminctl -secureTokenStatus "$admin_user" 2>&1 | /usr/bin/grep -q "ENABLED"; then
		logWarn "'$admin_user' does not have a Secure Token."
		exitScript 1
	fi

	# Password is correct
	if ! /usr/bin/dscl /Local/Default -authonly "$admin_user" "$admin_password" 2>/dev/null; then
		logWarn "Incorrect password entered."
		exitScript 1
	fi

	logSuccess "Admin verified: $admin_user"
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Escrow
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Generates and escrows the Bootstrap Token to Jamf Pro
escrowBootstrapToken() {
	logMe "Escrowing Bootstrap Token..."
	/usr/bin/profiles install -type bootstraptoken -user "$admin_user" -password "$admin_password" 2>&1 | while read -r line; do
		logMe "$line"
	done
}

# Confirms the escrow worked
verifyEscrow() {
	final_status=$(getEscrowStatus)
	if [[ "$final_status" == "YES" || "$final_status" == "Yes" ]]; then
		logSuccess "Bootstrap Token escrowed."
		exit_code=0
	else
		logWarn "Escrow status still: No."
		exit_code=1
	fi
}

####################################################################################################
#
# Do The Thing
#
####################################################################################################

/bin/mkdir -p "$log_dir"
[[ "$log_dir" == "$user_home"* ]] && /usr/sbin/chown -R "$logged_in_user" "$log_dir"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Begin Log
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "================================================================" "banner"
logMe " Bootstrap Token Escrow" "banner"
logMe "================================================================" "banner"
logMe ""

# Make sure someone is actually logged in
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	logWarn "No user logged in"
	exitScript 0
fi

logSuccess "Logged in user: $logged_in_user"
logSuccess "User home: $user_home"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Check Escrow Status
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Check Escrow Status" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

checkEscrowStatus
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Admin Prompt
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Admin Credentials" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

promptForAdminUser
promptForAdminPassword
validateAdmin
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Escrow
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Escrow Bootstrap Token" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

escrowBootstrapToken
verifyEscrow

####################################################################################################
#
# Exit
#
####################################################################################################

exitScript "$exit_code"

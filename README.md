# Shared Mailbox Report - Exchange Online

A PowerShell script that pulls shared mailbox data from Exchange Online and exports it to a formatted .txt file.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- Exchange Online Management module
- Exchange Online admin credentials

## Installation

Install the required module if you haven't already:

```powershell
Install-Module ExchangeOnlineManagement -Scope CurrentUser -Force
```

## Usage

Run the script in PowerShell:

```powershell
.\SharedMailboxReport.ps1
```

You will be prompted to sign in with your Exchange Online admin credentials. The script will then pull all shared mailboxes and display the results in the console, as well as export them to a .txt file on your desktop.

## Output

The report includes the following columns:

| Column | Width | Description |
|---|---|---|
| DisplayName | 48 | The display name of the shared mailbox |
| UserPrincipalName | 44 | The UPN / login address of the mailbox |
| PrimarySmtpAddress | 48 | The primary email address of the mailbox |
| SignIn | 6 | Whether sign-in is enabled for the mailbox account |
| LastLogon | 16 | Last logon as `yyyy-MM-dd HH:mm`, or `Never` |
| SizeGB | 7 | The total size of the mailbox in gigabytes |

Widths are fixed rather than auto-sized, and total 174 characters including
separators. `-AutoSize` cannot be used here: Exchange returns a 70-character
GUID UPN for mailboxes created from a group, and sizing to that value starved
the last two columns until `MailboxSizeGB` stopped printing altogether. A UPN
longer than its column wraps onto a second line instead of being cut.

Results are displayed in the console and exported to `SharedMailboxes.txt` on
the desktop. The desktop location is resolved at runtime, so a machine where
OneDrive Known Folder Move has redirected it
(`C:\Users\<user>\OneDrive - <tenant>\Desktop`) exports correctly.
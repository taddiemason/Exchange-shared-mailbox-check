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

| Column | Description |
|---|---|
| DisplayName | The display name of the shared mailbox |
| UserPrincipalName | The UPN / login address of the mailbox |
| PrimarySmtpAddress | The primary email address of the mailbox |
| SignInEnabled | Whether sign-in is enabled for the mailbox account |
| LastLogonTime | The last time someone logged into the mailbox |
| MailboxSizeGB | The total size of the mailbox in gigabytes |

Results are displayed in the console and exported to:
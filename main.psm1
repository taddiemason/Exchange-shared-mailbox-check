# ============================================================
# Shared Mailbox Report - Exchange Online ONLY
# ============================================================

Import-Module ExchangeOnlineManagement -ErrorAction Stop

# ==============================
# OUTPUT WIDTH
# ==============================
# Start-Audit.ps1 dot-sources this script, so when launched through the menu
# the values it set are already in scope and win. Only a standalone run falls
# back to the literals below.
#
# Format-Table truncates two independent ways, and each needs its own fix: it
# cuts a value inside a column that IS shown (-Wrap fixes that, at any
# width), and it drops whole columns off the right edge entirely (only a
# wider render target fixes that - for the console that is the buffer width,
# NOT the window width). The six columns below need roughly 175.

if (-not $PSDefaultParameterValues.ContainsKey('Format-Table:Wrap')) {
    $PSDefaultParameterValues['Format-Table:Wrap'] = $true
}

if (-not $AuditConsoleWidthSet) {
    try {
        $RawUI = $Host.UI.RawUI
        if ($RawUI -and $RawUI.BufferSize -and $RawUI.BufferSize.Width -lt 220) {
            $NewBuffer = $RawUI.BufferSize
            $NewBuffer.Width = 220
            $RawUI.BufferSize = $NewBuffer
        }
    }
    catch {
        # Non-console host refused the resize; wrapping is already in effect.
    }

    $AuditConsoleWidthSet = $true
}

Write-Host "Connecting to Exchange Online..." -ForegroundColor Cyan
Connect-ExchangeOnline -ShowBanner:$false

Write-Host "Pulling shared mailboxes..." -ForegroundColor Cyan
$mailboxes = Get-EXOMailbox -RecipientTypeDetails SharedMailbox -ResultSize Unlimited `
    -Properties DisplayName, UserPrincipalName, PrimarySmtpAddress

$results = $mailboxes | ForEach-Object {
    $stats = Get-EXOMailboxStatistics -Identity $_.UserPrincipalName -ErrorAction SilentlyContinue
    $mbxDetail = Get-Mailbox -Identity $_.UserPrincipalName -ErrorAction SilentlyContinue

    [PSCustomObject]@{
        DisplayName        = $_.DisplayName
        UserPrincipalName  = $_.UserPrincipalName
        PrimarySmtpAddress = $_.PrimarySmtpAddress
        SignInEnabled      = if ($mbxDetail) { -not $mbxDetail.AccountDisabled } else { $null }
        LastLogonTime      = if ($stats.LastLogonTime) { $stats.LastLogonTime } else { "Never" }
        MailboxSizeGB      = if ($stats.TotalItemSize) {
                                [math]::Round(($stats.TotalItemSize.Value.ToBytes() / 1GB), 2)
                             } else { 0 }
    }
}

$sorted = $results | Sort-Object DisplayName

# ==============================
# COLUMN LAYOUT
# ==============================
# Fixed widths, NOT -AutoSize. -AutoSize sizes every column to its widest
# value, and Exchange hands back a 70-character GUID UPN for mailboxes created
# from a group (293ca69a-...@audubonmachinery.onmicrosoft.com). Five such rows
# claimed the whole width budget, which starved LastLogonTime down to four
# characters - it rendered as a header spelling "Last/Logo/nTim/e" down the
# page - and pushed MailboxSizeGB off the right edge so it never printed at
# all. Fixed widths total 174 including separators, well inside the 220 buffer
# set above, so all six columns always render.
#
# The widths suit the real data: display names carry disabled-date and ticket
# notes (up to 48), and primary addresses reach 48 on the onmicrosoft.com
# domain. Only the GUID UPNs exceed their column, wrapping onto a second line
# rather than being silently cut.
$Columns = @(
    @{ Label = "DisplayName"        ; Width = 48 ; Expression = { $_.DisplayName } }
    @{ Label = "UserPrincipalName"  ; Width = 44 ; Expression = { $_.UserPrincipalName } }
    @{ Label = "PrimarySmtpAddress" ; Width = 48 ; Expression = { $_.PrimarySmtpAddress } }
    @{ Label = "SignIn"             ; Width =  6 ; Expression = { $_.SignInEnabled } }
    @{ Label = "LastLogon"          ; Width = 16 ; Expression = {
            # Shortened from the default DateTime rendering, which needs 22
            # characters for information this report does not use.
            if ($_.LastLogonTime -is [datetime]) { $_.LastLogonTime.ToString("yyyy-MM-dd HH:mm") }
            else { $_.LastLogonTime }
        } }
    @{ Label = "SizeGB" ; Width = 7 ; Alignment = "Right" ; Expression = { $_.MailboxSizeGB } }
)

# ---- Display in CLI ----
$sorted | Format-Table -Property $Columns -Wrap

# ---- Export to TXT ----
# Desktop is resolved, never assembled from USERPROFILE. OneDrive Known Folder
# Move redirects it (C:\Users\<user>\OneDrive - <tenant>\Desktop), so the
# literal profile path does not exist on a redirected machine and the export
# used to abort the whole audit after several minutes of Exchange calls.
$Desktop = [Environment]::GetFolderPath("Desktop")
if (-not $Desktop -or -not (Test-Path -LiteralPath $Desktop)) {
    $Desktop = Join-Path $env:USERPROFILE "Desktop"
}
if (-not (Test-Path -LiteralPath $Desktop)) {
    New-Item -ItemType Directory -Path $Desktop -Force | Out-Null
}

# Out-String width exceeds the 174 the columns need, so the file is not
# re-wrapped to the console width on the way out.
$txtPath = Join-Path $Desktop "SharedMailboxes.txt"
$sorted | Format-Table -Property $Columns -Wrap | Out-String -Width 400 | Out-File -FilePath $txtPath -Encoding UTF8
Write-Host "Exported to $txtPath" -ForegroundColor Green
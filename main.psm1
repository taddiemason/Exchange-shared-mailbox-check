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
# NOT the window width). The six columns below need roughly 150.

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

# ---- Display in CLI ----
$sorted | Format-Table DisplayName, UserPrincipalName, PrimarySmtpAddress, SignInEnabled, LastLogonTime, MailboxSizeGB -AutoSize

# ---- Export to TXT ----
$txtPath = "$env:USERPROFILE\Desktop\SharedMailboxes.txt"
$sorted | Format-Table DisplayName, UserPrincipalName, PrimarySmtpAddress, SignInEnabled, LastLogonTime, MailboxSizeGB -AutoSize -Wrap | Out-String -Width 400 | Out-File -FilePath $txtPath -Encoding UTF8
Write-Host "Exported to $txtPath" -ForegroundColor Green
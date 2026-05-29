# ============================================================
# Shared Mailbox Report - Exchange Online ONLY
# ============================================================

Import-Module ExchangeOnlineManagement -ErrorAction Stop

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
$ReportPath = "C:\scripts\Exchange-Shared-Mailbox-Reports"
if (!(Test-Path $ReportPath)) {
    New-Item -ItemType Directory -Path $ReportPath -Force | Out-Null
}

$txtPath = "$ReportPath\SharedMailboxes.txt"
$sorted | Format-Table DisplayName, UserPrincipalName, PrimarySmtpAddress, SignInEnabled, LastLogonTime, MailboxSizeGB -AutoSize | Out-String -Width 400 | Out-File -FilePath $txtPath -Encoding UTF8
Write-Host "Exported to $txtPath" -ForegroundColor Green
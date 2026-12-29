<#
.SYNOPSIS
    SAMPLE portfolio script: Active Directory account hygiene report (read-only).

.DESCRIPTION
    Reports accounts that need review: inactive enabled users, enabled users that
    have never logged on, disabled users still present, and enabled users whose
    password is set to never expire. Exports CSV plus an optional HTML summary
    with counts by status and department.

    This script makes NO changes to Active Directory. It does not disable,
    delete, move, or modify any account. Review results with account owners
    through your normal change process before taking action.

    Note on LastLogonDate: this attribute is replicated and can lag real
    logons. Treat results as a review list, not proof an account is unused.
    For a definitive check, query lastLogon on every domain controller.

.PARAMETER DaysInactive
    Days since last logon to flag an enabled account as inactive. Default 90.

.PARAMETER OutputPath
    CSV path. Default .\AD-Account-Hygiene-Report.csv

.PARAMETER HtmlPath
    Optional HTML summary path. Omit to skip the HTML report.

.PARAMETER SearchBase
    Optional OU distinguished name, e.g. "OU=Staff,DC=example,DC=local".

.PARAMETER IncludePasswordNeverExpires
    Also flag enabled accounts with PasswordNeverExpires = True.
    Default: on. Use -IncludePasswordNeverExpires:$false to turn it off.

.PARAMETER SampleData
    Test mode for a home PC without Active Directory. Fictional users only,
    same reporting logic.

.EXAMPLE
    .\AD-InactiveUsers-Report.ps1 -DaysInactive 90 -HtmlPath .\report.html

.EXAMPLE
    .\AD-InactiveUsers-Report.ps1 -SampleData -HtmlPath .\sample-report.html

.NOTES
    Author: Victor Guichardo - IT Support & Systems Specialist (portfolio sample)
    Requirements: PowerShell 5.1+ or 7+, RSAT Active Directory module,
    read access to the target domain/OUs. Run in a test environment first.
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 3650)]
    [int]$DaysInactive = 90,
    [string]$OutputPath = ".\AD-Account-Hygiene-Report.csv",
    [string]$HtmlPath,
    [string]$SearchBase,
    [switch]$IncludePasswordNeverExpires = $true,
    [switch]$SampleData
)

$ErrorActionPreference = 'Stop'
$now = Get-Date
$cutoff = $now.AddDays(-$DaysInactive)

if ($SampleData) {
    Write-Host "SAMPLE MODE: fictional users only. No Active Directory connection."
    $users = @(
        [PSCustomObject]@{ SamAccountName='SAMPLE.ana'; DisplayName='SAMPLE Ana Example'; EmailAddress='ana@example.local'; Department='Sales'; Title='Representative'; Manager='SAMPLE Manager'; Enabled=$true; LastLogonDate=$now.AddDays(-5); WhenCreated=$now.AddYears(-2); PasswordLastSet=$now.AddDays(-20); PasswordNeverExpires=$false; DistinguishedName='CN=SAMPLE Ana,OU=Sales,DC=example,DC=local' }
        [PSCustomObject]@{ SamAccountName='SAMPLE.luis'; DisplayName='SAMPLE Luis Example'; EmailAddress='luis@example.local'; Department='Operations'; Title='Technician'; Manager='SAMPLE Manager'; Enabled=$true; LastLogonDate=$now.AddDays(-140); WhenCreated=$now.AddYears(-3); PasswordLastSet=$now.AddDays(-150); PasswordNeverExpires=$false; DistinguishedName='CN=SAMPLE Luis,OU=Operations,DC=example,DC=local' }
        [PSCustomObject]@{ SamAccountName='SAMPLE.maria'; DisplayName='SAMPLE Maria Example'; EmailAddress='maria@example.local'; Department='Finance'; Title='Analyst'; Manager='SAMPLE Manager'; Enabled=$false; LastLogonDate=$now.AddDays(-30); WhenCreated=$now.AddYears(-4); PasswordLastSet=$now.AddDays(-200); PasswordNeverExpires=$false; DistinguishedName='CN=SAMPLE Maria,OU=Finance,DC=example,DC=local' }
        [PSCustomObject]@{ SamAccountName='SAMPLE.newhire'; DisplayName='SAMPLE New Hire'; EmailAddress='newhire@example.local'; Department='Support'; Title='Specialist'; Manager='SAMPLE Manager'; Enabled=$true; LastLogonDate=$null; WhenCreated=$now.AddDays(-120); PasswordLastSet=$now.AddDays(-120); PasswordNeverExpires=$false; DistinguishedName='CN=SAMPLE New Hire,OU=Support,DC=example,DC=local' }
        [PSCustomObject]@{ SamAccountName='SAMPLE.svc-backup'; DisplayName='SAMPLE Backup Service'; EmailAddress=''; Department='IT'; Title='Service Account'; Manager=''; Enabled=$true; LastLogonDate=$now.AddDays(-2); WhenCreated=$now.AddYears(-5); PasswordLastSet=$now.AddDays(-900); PasswordNeverExpires=$true; DistinguishedName='CN=SAMPLE Backup Service,OU=Service Accounts,DC=example,DC=local' }
        [PSCustomObject]@{ SamAccountName='SAMPLE.pedro'; DisplayName='SAMPLE Pedro Example'; EmailAddress='pedro@example.local'; Department='Sales'; Title='Representative'; Manager='SAMPLE Manager'; Enabled=$true; LastLogonDate=$now.AddDays(-365); WhenCreated=$now.AddYears(-6); PasswordLastSet=$now.AddDays(-400); PasswordNeverExpires=$true; DistinguishedName='CN=SAMPLE Pedro,OU=Sales,DC=example,DC=local' }
    )
}
else {
    try {
        if (-not (Get-Module -ListAvailable -Name ActiveDirectory)) {
            throw "The ActiveDirectory module is not available. Install RSAT (Active Directory tools) and try again."
        }
        Import-Module ActiveDirectory -ErrorAction Stop
    }
    catch {
        Write-Error "Could not load the ActiveDirectory module: $($_.Exception.Message)"
        exit 1
    }
    $properties = @('SamAccountName','DisplayName','EmailAddress','Department','Title','Manager',
        'Enabled','LastLogonDate','WhenCreated','PasswordLastSet','PasswordNeverExpires','DistinguishedName')
    $queryParams = @{ Filter = '*'; Properties = $properties }
    if ($SearchBase) { $queryParams['SearchBase'] = $SearchBase }
    try { $users = Get-ADUser @queryParams }
    catch { Write-Error "Active Directory query failed: $($_.Exception.Message)"; exit 1 }
}

$report = foreach ($user in $users) {
    $reasons = @()
    if (-not $user.Enabled) { $reasons += 'Disabled' }
    elseif ($null -eq $user.LastLogonDate) {
        if ($user.WhenCreated -lt $cutoff) { $reasons += 'NeverLoggedOn' }
    }
    elseif ($user.LastLogonDate -lt $cutoff) { $reasons += 'Inactive' }
    if ($IncludePasswordNeverExpires -and $user.Enabled -and $user.PasswordNeverExpires) {
        $reasons += 'PasswordNeverExpires'
    }
    if ($reasons.Count -gt 0) {
        $risk = if ($reasons -contains 'Inactive' -and $reasons -contains 'PasswordNeverExpires') { 'High' }
                elseif ($reasons -contains 'Inactive' -or $reasons -contains 'NeverLoggedOn') { 'Medium' }
                else { 'Low' }
        [PSCustomObject]@{
            SamAccountName = $user.SamAccountName
            DisplayName = $user.DisplayName
            EmailAddress = $user.EmailAddress
            Department = $user.Department
            Title = $user.Title
            Manager = $user.Manager
            Enabled = $user.Enabled
            Findings = ($reasons -join '; ')
            Risk = $risk
            LastLogonDate = $user.LastLogonDate
            DaysSinceLogon = if ($user.LastLogonDate) { [math]::Floor(($now - $user.LastLogonDate).TotalDays) } else { $null }
            WhenCreated = $user.WhenCreated
            PasswordLastSet = $user.PasswordLastSet
            PasswordAgeDays = if ($user.PasswordLastSet) { [math]::Floor(($now - $user.PasswordLastSet).TotalDays) } else { $null }
            PasswordNeverExpires = $user.PasswordNeverExpires
            DistinguishedName = $user.DistinguishedName
        }
    }
}
$report = @($report | Sort-Object @{Expression={ switch ($_.Risk) { 'High' {0} 'Medium' {1} default {2} } }}, DaysSinceLogon -Descending)

try { $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8 }
catch { Write-Error "Could not write report to '$OutputPath': $($_.Exception.Message)"; exit 1 }

if ($HtmlPath) {
    $byRisk = $report | Group-Object Risk | ForEach-Object { "<li>$($_.Name): $($_.Count)</li>" }
    $byDept = $report | Group-Object Department | Sort-Object Count -Descending |
        ForEach-Object { "<li>$([System.Net.WebUtility]::HtmlEncode($_.Name)): $($_.Count)</li>" }
    $rows = $report | ForEach-Object {
        "<tr><td>$([System.Net.WebUtility]::HtmlEncode($_.SamAccountName))</td><td>$([System.Net.WebUtility]::HtmlEncode($_.Department))</td><td>$($_.Findings)</td><td>$($_.Risk)</td><td>$($_.DaysSinceLogon)</td></tr>"
    }
    $html = @"
<!DOCTYPE html><html><head><meta charset="utf-8"><title>AD Account Hygiene Report</title>
<style>body{font-family:Segoe UI,Arial,sans-serif;margin:2rem}table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:6px 10px}</style></head>
<body><h1>Active Directory Account Hygiene Report</h1>
<p>Generated $($now.ToString('yyyy-MM-dd HH:mm')) - Inactive threshold: $DaysInactive days - Flagged: $($report.Count)</p>
<h2>By risk</h2><ul>$($byRisk -join '')</ul>
<h2>By department</h2><ul>$($byDept -join '')</ul>
<table><tr><th>Account</th><th>Department</th><th>Findings</th><th>Risk</th><th>Days since logon</th></tr>
$($rows -join "`n")</table>
<p>Read-only report. Review before making any account changes.</p></body></html>
"@
    Set-Content -Path $HtmlPath -Value $html -Encoding UTF8
    Write-Host "HTML summary saved to: $HtmlPath"
}

Write-Host "Report complete: $($report.Count) account(s) flagged."
$report | Group-Object Risk | ForEach-Object { Write-Host "  $($_.Name): $($_.Count)" }
Write-Host "Saved to: $OutputPath"
Write-Host "Reminder: this report is read-only. Review before making any account changes."

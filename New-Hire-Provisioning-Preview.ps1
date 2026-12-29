<#
.SYNOPSIS
    SAMPLE: New-hire account provisioning preview (dry-run by default).

.DESCRIPTION
    Reads a CSV of new hires and shows exactly what WOULD be created in
    Active Directory: username, OU, group memberships copied from a template
    user, and a checklist of follow-up steps (mailbox, MFA, equipment).
    Dry-run is the default. Nothing is created unless -Execute is passed
    AND the operator confirms each account. Sample/fictional data only.

.EXAMPLE
    .\New-Hire-Provisioning-Preview.ps1 -SampleData
#>
[CmdletBinding()]
param(
    [string]$CsvPath,
    [switch]$SampleData,
    [switch]$Execute
)

$ErrorActionPreference = 'Stop'

if ($SampleData) {
    $hires = @(
        [PSCustomObject]@{ FirstName='SAMPLE'; LastName='Ana'; Department='Sales'; TemplateUser='SAMPLE.template.sales'; StartDate=(Get-Date).AddDays(7).ToString('yyyy-MM-dd') }
        [PSCustomObject]@{ FirstName='SAMPLE'; LastName='Luis'; Department='Support'; TemplateUser='SAMPLE.template.support'; StartDate=(Get-Date).AddDays(14).ToString('yyyy-MM-dd') }
    )
} elseif ($CsvPath) {
    $hires = Import-Csv -Path $CsvPath
} else {
    throw "Provide -CsvPath or use -SampleData."
}

foreach ($hire in $hires) {
    $username = ("{0}.{1}" -f $hire.FirstName, $hire.LastName).ToLower()
    Write-Host ""
    Write-Host "New hire : $($hire.FirstName) $($hire.LastName) ($($hire.Department)), starts $($hire.StartDate)"
    Write-Host "Username : $username"
    Write-Host "OU       : OU=$($hire.Department),DC=example,DC=local"
    Write-Host "Groups   : copied from template user $($hire.TemplateUser) (least privilege)"
    Write-Host "Checklist: mailbox, MFA enrollment, laptop imaging, badge, manager notification"
    if ($Execute) {
        Write-Warning "Execute mode is disabled in this portfolio sample."
    } else {
        Write-Host "Mode     : DRY-RUN - nothing was created."
    }
}
Write-Host ""
Write-Host "Preview complete for $($hires.Count) new hire(s)."

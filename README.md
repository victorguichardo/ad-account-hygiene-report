# Active Directory Inactive Users Report — Portfolio Sample

**Sample only.** All names, accounts, and domains in the companion files are fictional
(`SAMPLE.*`, `example.local`). No client data is included.

## What this does
`AD-InactiveUsers-Report.ps1` is a **read-only** PowerShell script that reports Active
Directory user accounts that are:
- **Inactive** — enabled, but last logon is older than a threshold you choose (default 90 days)
- **NeverLoggedOn** — enabled, created before the threshold, with no recorded logon
- **Disabled** — already disabled accounts, listed for periodic review

Results are exported to CSV (see `sample-output.csv` for the format) so IT or management
can review them before deciding anything.

## Safety
- The script makes **no changes** to Active Directory: nothing is disabled, deleted,
  moved, or modified. It only reads and writes a local CSV file.
- `LastLogonDate` is a replicated attribute and can lag actual logons, so the report is
  a review list — not automatic proof an account is unused. Confirm with managers/HR
  and follow your normal change process before disabling or removing any account.
- Run it first in a test environment or against a single OU with `-SearchBase`.

## Requirements
- Windows PowerShell 5.1+ or PowerShell 7+
- RSAT Active Directory module
- An account with read access to the target domain/OUs (no domain admin required)

## Usage
```powershell
# Default: flag enabled accounts inactive for 90+ days
.\AD-InactiveUsers-Report.ps1

# Custom threshold, output path, and OU scope
.\AD-InactiveUsers-Report.ps1 -DaysInactive 60 -OutputPath C:\Reports\inactive.csv -SearchBase "OU=Staff,DC=example,DC=local"
```

## Parameters
| Parameter | Default | Description |
|---|---|---|
| `-DaysInactive` | 90 | Days since last logon to flag an enabled account |
| `-OutputPath` | `.\AD-InactiveUsers-Report.csv` | CSV file to create |
| `-SearchBase` | whole domain | Optional OU distinguished name to limit scope |

## About the author
Victor Guichardo — IT Support & Systems Specialist (bilingual English/Spanish).
Background as a Systems Engineer in banking: Active Directory, Windows Server,
PowerShell automation, Tier 2/3 support. CompTIA Security+ and Network+ in progress.

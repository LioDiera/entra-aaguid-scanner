# AAGUID Discovery Tool

A simple PowerShell script for discovering Authenticator Attestation Globally Unique Identifiers (AAGUIDs) registered in Microsoft Entra ID (Azure AD) tenants.

## Overview

This tool helps security administrators and IT professionals discover and analyze FIDO2 authenticators (security keys and passkeys) registered in their Microsoft tenant.

## Features

- **Simple AAGUID discovery**: Find all registered AAGUIDs and their models
- **User mapping**: See which users have registered which authenticators
- **Problematic authenticator detection**: Identifies disabled or problematic authenticators
- **CSV export**: Export results for further analysis
- **Clean output**: Easy-to-read summary and detailed views

## Prerequisites

- PowerShell 5.1 or later
- Microsoft Graph PowerShell module
- Microsoft Graph permissions:
  - `User.Read.All`
  - `UserAuthenticationMethod.Read.All`

## Installation & Setup

1. Install required modules:
   ```powershell
   Install-Module Microsoft.Graph -Scope CurrentUser -Force
   ```

2. Connect to Microsoft Graph:
   ```powershell
   Connect-MgGraph -Scopes "User.Read.All", "UserAuthenticationMethod.Read.All"
   ```

3. Verify connection:
   ```powershell
   Get-MgContext
   ```

## Usage

### Basic AAGUID Discovery

```powershell
# Basic discovery - get all AAGUIDs and models
.\Get-AAGUIDs.ps1

# Export results to CSV for analysis
.\Get-AAGUIDs.ps1 -ExportPath "C:\Reports\AAGUIDs.csv"
```

## Understanding the Output

The script provides three main sections:

### 1. Summary Table
Shows unique valid AAGUIDs with their models and usage counts across the tenant.

### 2. Detailed Authenticator List
Complete list of all FIDO2 authenticators with:
- User information (Name, UPN, ID)
- AAGUID and authenticator model
- Creation date

### 3. Problematic Authenticators Warning
Special section highlighting authenticators with zero AAGUIDs (`00000000-0000-0000-0000-000000000000`), which typically indicate:
- Disabled authenticators
- Registration issues
- Authenticators requiring attention

## Common AAGUIDs Reference

Here are some AAGUIDs you might encounter:

- `39a5647e-1853-446c-a1f6-a79bae9f5bc7` = IDmelon Android Authenticator
- `de1e552d-db1d-4423-a619-566b625cdc84` = Microsoft Authenticator (Android)
- `b92c3f9a-c014-4056-887f-140a2501163b` = Security Key by Yubico
- `2fc0579f-8113-47ea-b116-bb5a8db9202a` = YubiKey 5 Series with NFC
- `00000000-0000-0000-0000-000000000000` = **Problematic/Invalid AAGUID**

## Working with CSV Export

```powershell
# Export data
.\Get-AAGUIDs.ps1 -ExportPath "C:\Reports\AAGUIDs.csv"

# Analyze the exported data
$data = Import-Csv "C:\Reports\AAGUIDs.csv"

# Group by vendor/model
$data | Group-Object Model | Select-Object Name, Count | Sort-Object Count -Descending

# Find all YubiKeys
$data | Where-Object { $_.Model -like "*Yubi*" }

# Find problematic authenticators
$data | Where-Object { $_.AAGUID -eq "00000000-0000-0000-0000-000000000000" }
```

## Troubleshooting

### Permission Issues
```powershell
# Check current permissions
$context = Get-MgContext
Write-Host "Current scopes: $($context.Scopes -join ', ')"

# Reconnect if needed
if ($context.Scopes -notcontains "UserAuthenticationMethod.Read.All") {
    Connect-MgGraph -Scopes "User.Read.All", "UserAuthenticationMethod.Read.All"
}
```

### Common Issues

- **"Not connected to Microsoft Graph"** - Run `Connect-MgGraph` first
- **Permission errors** - Ensure you have the required scopes
- **No results** - Check if users actually have FIDO2 authenticators registered
- **Large tenant performance** - Script may take time with 1000+ users (monitor status messages)

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

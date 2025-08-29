# Get-AAGUIDs.ps1
# Simple script to discover AAGUIDs and models of FIDO2 security keys/passkeys

[CmdletBinding()]
param(
    [Parameter(HelpMessage = "Export results to CSV file")]
    [string]$ExportPath
)

#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Identity.SignIns

function Write-Status {
    param([string]$Message)
    Write-Host "[$(Get-Date -Format 'HH:mm:ss')] $Message" -ForegroundColor Cyan
}

try {
    Write-Status "Checking Microsoft Graph connection..."
    
    $context = Get-MgContext
    if (-not $context) {
        Write-Host "Not connected to Microsoft Graph. Please run:" -ForegroundColor Red
        Write-Host "Connect-MgGraph -Scopes 'User.Read.All', 'UserAuthenticationMethod.Read.All'" -ForegroundColor Yellow
        exit 1
    }
    
    Write-Status "Getting all users..."
    $users = Get-MgUser -All -Property Id, UserPrincipalName, DisplayName
    Write-Status "Found $($users.Count) users"
    
    Write-Status "Scanning for FIDO2 authenticators..."
    $results = @()
    $count = 0
    
    foreach ($user in $users) {
        $count++
        if ($count % 100 -eq 0) {
            Write-Status "Processed $count of $($users.Count) users..."
        }
        
        try {
            $fido2Methods = Get-MgUserAuthenticationFido2Method -UserId $user.Id -ErrorAction SilentlyContinue
            
            foreach ($method in $fido2Methods) {
                $results += [PSCustomObject]@{
                    User = $user.UserPrincipalName
                    DisplayName = $user.DisplayName
                    AAGUID = $method.AaGuid
                    Model = $method.Model
                    AuthenticatorName = $method.DisplayName
                    Created = $method.CreatedDateTime
                    AttestationType = $method.AttestationType
                    Id = $method.Id
                }
            }
        }
        catch {
            # Skip users we can't access
        }
    }
    
    Write-Status "Scan complete!"
    
    if ($results.Count -eq 0) {
        Write-Host "No FIDO2 authenticators found in the tenant." -ForegroundColor Yellow
        exit 0
    }
    
    Write-Host "`nFound $($results.Count) FIDO2 authenticators:" -ForegroundColor Green
    Write-Host ("=" * 80)
    
    # Show unique AAGUIDs and their counts (exclude problematic zero AAGUIDs)
    $validResults = $results | Where-Object { $_.AAGUID -ne "00000000-0000-0000-0000-000000000000" }
    $zeroAAGUIDs = $results | Where-Object { $_.AAGUID -eq "00000000-0000-0000-0000-000000000000" }
    
    Write-Host "AAGUID                               Count  Model"
    Write-Host ("-" * 80)
    
    if ($validResults.Count -gt 0) {
        $uniqueAAGUIDs = $validResults | Group-Object AAGUID | Sort-Object Count -Descending
        foreach ($group in $uniqueAAGUIDs) {
            $model = ($group.Group | Select-Object -First 1).Model
            if (-not $model) { $model = "Unknown" }
            Write-Host ("{0,-36} {1,5}  {2}" -f $group.Name, $group.Count, $model)
        }
    }
    
    if ($zeroAAGUIDs.Count -gt 0) {
        Write-Host ("{0,-36} {1,5}  {2}" -f "00000000-0000-0000-0000-000000000000", $zeroAAGUIDs.Count, "Problematic/Invalid AAGUID") -ForegroundColor Yellow
    }
    Write-Host ("=" * 80)
    
    # Show all results
    Write-Host "`nAll FIDO2 Authenticators:"
    $results | Format-Table User, AAGUID, Model, AuthenticatorName, AttestationType, Created -AutoSize
    
    # Highlight any unusual AAGUIDs
    $zeroAAGUIDs = $results | Where-Object { $_.AAGUID -eq "00000000-0000-0000-0000-000000000000" }
    if ($zeroAAGUIDs) {
        Write-Host "`nAuthenticators with Invalid/Problematic AAGUIDs:" -ForegroundColor Yellow
        Write-Host "These may indicate registration issues or disabled authenticators:" -ForegroundColor Yellow
        $zeroAAGUIDs | Format-Table User, AuthenticatorName, AttestationType, Created -AutoSize
    }
    
    # Export if requested
    if ($ExportPath) {
        $results | Export-Csv -Path $ExportPath -NoTypeInformation
        Write-Status "Results exported to: $ExportPath"
    }
    
    Write-Host "`nSummary:" -ForegroundColor Green
    Write-Host "- Total authenticators: $($results.Count)"
    Write-Host "- Valid AAGUIDs: $(($validResults | Group-Object AAGUID).Count)"
    Write-Host "- Users with FIDO2: $(($results | Group-Object User).Count)"
    if ($zeroAAGUIDs.Count -gt 0) {
        Write-Host "- Problematic authenticators: $($zeroAAGUIDs.Count)" -ForegroundColor Yellow
    }
}
catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

<#
.SYNOPSIS
Systems Administration Toolkit - one menu for routine admin tasks.
.DESCRIPTION
Settings come from toolkit-config.json so the code doesnt need to change.
.EXAMPLE
.\SysAdminToolkit.ps1
#>

# Load the settings from the JSON file
$Config = Get-Content "$PSScriptRoot\toolkit-config.json" -Raw | ConvertFrom-Json
$ReportFolder = "$PSScriptRoot\$($Config.ReportDirectory)"

# ---------- Functions (placeholders, filled in later tasks) ----------

function Invoke-EmployeeOnboarding {
    param([string]$CsvPath)
    Write-Host "Coming in Task 4"
}

function Update-EmployeeAccount {
    param([string]$CsvPath)
    Write-Host "Coming in Task 5"
}

function Disable-EmployeeAccount {
    param([string]$Username)
    Write-Host "Coming in Task 6"
}

function Export-ADAuditReport {
    Write-Host "Coming in Task 7"
}

function Get-DiskReport {
    param([string]$ComputerName)
    Write-Host "Coming in Task 8"
}

function Get-WindowsHealthAudit {
    Write-Host "Coming in Task 9"
}

# ---------- Menu ----------

do {
    Write-Host ""
    Write-Host "======= SYSTEMS ADMINISTRATION TOOLKIT ======="
    Write-Host "Organization:  $($Config.Organization)"
    Write-Host "Administrator: $env:USERNAME"
    Write-Host "Date:          $(Get-Date -Format 'MM/dd/yyyy')"
    Write-Host ""
    Write-Host "[1] Onboard New Employees"
    Write-Host "[2] Update Existing Employees"
    Write-Host "[3] Offboard an Employee"
    Write-Host "[4] Generate Active Directory Audit"
    Write-Host "[5] Generate Disk Usage Report"
    Write-Host "[6] Perform Windows Health Audit"
    Write-Host "[0] Exit Toolkit"

    $choice = Read-Host "Select an option"

    switch ($choice) {
        '1' {
            $path = Read-Host "CSV path (press Enter for Input\new-employees.csv)"
            if (-not $path) { $path = "$PSScriptRoot\Input\new-employees.csv" }
            Invoke-EmployeeOnboarding -CsvPath $path
        }
        '2' {
            $path = Read-Host "CSV path (press Enter for Input\employee-updates.csv)"
            if (-not $path) { $path = "$PSScriptRoot\Input\employee-updates.csv" }
            Update-EmployeeAccount -CsvPath $path
        }
        '3' {
            $user = Read-Host "Username to offboard"
            Disable-EmployeeAccount -Username $user
        }
        '4' { Export-ADAuditReport }
        '5' {
            $computer = Read-Host "Computer name (press Enter for this computer)"
            if (-not $computer) { $computer = $env:COMPUTERNAME }
            Get-DiskReport -ComputerName $computer
        }
        '6' { Get-WindowsHealthAudit }
        '0' { Write-Host "Goodbye!" }
        default { Write-Host "Invalid option. Choose 0-6." }
    }
} while ($choice -ne '0')
<#
Systems Administration Toolkit - one menu for routine admin tasks
DESCRIPTION
Settings come from toolkit-config.json so the code doesnt need to change
EXAMPLE
.\SysAdminToolkit.ps1
#>

# Load the settings from the JSON file
$Config = Get-Content "$PSScriptRoot\toolkit-config.json" -Raw | ConvertFrom-Json
$ReportFolder = "$PSScriptRoot\$($Config.ReportDirectory)"


function Invoke-EmployeeOnboarding {
    <#
    Creates AD accounts from a new employee CSV
    #>
    param([string]$CsvPath)

    if (-not (Test-Path $CsvPath)) { Write-Host "File not found: $CsvPath"; return }

    $password = Read-Host "Initial password" -AsSecureString

    $results = foreach ($emp in Import-Csv $CsvPath) {
        $username = ""
        $email = ""
        $dept = $Config.Departments | Where-Object Name -eq $emp.Department

        if (-not ($emp.FirstName -and $emp.LastName -and $emp.Department -and $emp.Title)) {
            $result = "Skipped - missing information"
        }
        elseif (-not $dept) {
            $result = "Skipped - invalid department"
        }
        else {
            $username = ($emp.FirstName.Substring(0, 1) + $emp.LastName).ToLower()
            $email = "$($emp.FirstName).$($emp.LastName)@$($Config.EmailDomain)".ToLower()

            if (Get-ADUser -Filter "SamAccountName -eq '$username'") {
                $result = "Already exists"
            }
            else {
                New-ADUser -Name "$($emp.FirstName) $($emp.LastName)" -SamAccountName $username -EmailAddress $email -Department $dept.Name -Title $emp.Title -Path $dept.OU -AccountPassword $password -Enabled $true
                Add-ADGroupMember -Identity $dept.Group -Members $username

                # Verify the account is enabled and in the group
                $user = Get-ADUser $username -Properties MemberOf
                if ($user.Enabled -and ($user.MemberOf -match $dept.Group)) { $result = "Created" } else { $result = "Failed" }
            }
        }

        Write-Host "$($emp.FirstName) $($emp.LastName): $result"
        [PSCustomObject]@{ Username = $username; Department = $emp.Department; Email = $email; Result = $result }
    }

    $results | Export-Csv "$ReportFolder\onboarding-report.csv"
    Write-Host "Report saved to Reports\onboarding-report.csv"
}


function Update-EmployeeAccount {
    <#
    
    Updates title and officePhone for existing employees from a CSV
    #>
    param([string]$CsvPath)

    if (-not (Test-Path $CsvPath)) { Write-Host "File not found: $CsvPath"; return }

    $results = foreach ($row in Import-Csv $CsvPath) {
        if (-not (Get-ADUser -Filter "SamAccountName -eq '$($row.Username)'")) {
            $result = "Not found"
        }
        else {
            Set-ADUser $row.Username -Title $row.Title -OfficePhone $row.OfficePhone

            # Verify the changes got applied
            $user = Get-ADUser $row.Username -Properties Title, OfficePhone
            if ($user.Title -eq $row.Title -and $user.OfficePhone -eq $row.OfficePhone) { $result = "Updated" } else { $result = "Failed" }
        }

        Write-Host "$($row.Username): $result"
        [PSCustomObject]@{ Username = $row.Username; Title = $row.Title; OfficePhone = $row.OfficePhone; Result = $result }
    }

    $results | Export-Csv "$ReportFolder\employee-updates-report.csv"
    Write-Host "Report saved to Reports\employee-updates-report.csv"
}

function Disable-EmployeeAccount {
    <#
    Disables an employee account after confirmation.
    #>
    param([string]$Username)

    $user = Get-ADUser -Filter "SamAccountName -eq '$Username'" -Properties Department, Title, MemberOf
    if (-not $user) { Write-Host "Account '$Username' not found."; return }

    # Show the account info and current groups
    $groups = ($user.MemberOf | ForEach-Object { (Get-ADGroup $_).Name }) -join "; "
    $previous = if ($user.Enabled) { "Enabled" } else { "Disabled" }
    Write-Host "Name:       $($user.Name)"
    Write-Host "Department: $($user.Department)"
    Write-Host "Title:      $($user.Title)"
    Write-Host "Status:     $previous"
    Write-Host "Groups:     $groups"

    # Ask before making the change
    if ((Read-Host "Disable this account? (Y/N)") -ne 'Y') { Write-Host "Cancelled. No changes made."; return }

    Disable-ADAccount $Username

    # Verify the account is disabled
    $current = if ((Get-ADUser $Username).Enabled) { "Enabled" } else { "Disabled" }
    Write-Host "Account is now: $current"

    [PSCustomObject]@{
        Username       = $Username
        Department     = $user.Department
        PreviousStatus = $previous
        CurrentStatus  = $current
        Groups         = $groups
        Date           = Get-Date -Format 'yyyy-MM-dd HH:mm'
    } | Export-Csv "$ReportFolder\offboarding-report.csv" -Append

    Write-Host "Report saved to Reports\offboarding-report.csv"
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
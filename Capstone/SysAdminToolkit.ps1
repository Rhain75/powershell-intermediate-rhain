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
    <#
    Creates CSV reports and a JSON summary about Active Directory
    #>

    # All users except the built in ones
    $users = @(Get-ADUser -Filter * -Properties Department, EmailAddress, OfficePhone |
        Where-Object { $_.DistinguishedName -notlike "*,CN=Users,DC=*" })

    # Disabled accounts
    $disabled = @($users | Where-Object { -not $_.Enabled } |
        Select-Object @{n='Username';e={$_.SamAccountName}}, Name, Department)

    # Accounts missing Department, EmailAddress, and OfficePhone
    $incomplete = @(foreach ($u in $users) {
        $missing = @()
        if (-not $u.Department)   { $missing += 'Department' }
        if (-not $u.EmailAddress) { $missing += 'EmailAddress' }
        if (-not $u.OfficePhone)  { $missing += 'OfficePhone' }
        if ($missing) { [PSCustomObject]@{ Username = $u.SamAccountName; Missing = $missing -join ', ' } }
    })

    # Security groups with no members
    $emptyGroups = @(Get-ADGroup -Filter "GroupCategory -eq 'Security'" -Properties Members |
        Where-Object { $_.Members.Count -eq 0 -and $_.DistinguishedName -notlike "*,CN=Builtin,DC=*" -and $_.DistinguishedName -notlike "*,CN=Users,DC=*" } |
        Select-Object @{n='GroupName';e={$_.Name}})

    # Computer inventory
    $computers = @(Get-ADComputer -Filter * -Properties OperatingSystem | Select-Object Name, OperatingSystem)

    # the four CSV reports
    $disabled    | Export-Csv "$ReportFolder\disabled-users.csv"
    $incomplete  | Export-Csv "$ReportFolder\incomplete-users.csv"
    $emptyGroups | Export-Csv "$ReportFolder\empty-groups.csv"
    $computers   | Export-Csv "$ReportFolder\computer-inventory.csv"

    # JSON summary with totals from AD
    [PSCustomObject]@{
        ReportDate          = Get-Date -Format 'yyyy-MM-dd'
        Domain              = (Get-ADDomain).DNSRoot
        TotalUsers          = $users.Count
        EnabledUsers        = @($users | Where-Object Enabled).Count
        DisabledUsers       = $disabled.Count
        IncompleteUsers     = $incomplete.Count
        EmptySecurityGroups = $emptyGroups.Count
        TotalComputers      = $computers.Count
    } | ConvertTo-Json | Set-Content "$ReportFolder\ad-audit-summary.json"

    Write-Host "Disabled users:   $($disabled.Count)"
    Write-Host "Incomplete users: $($incomplete.Count)"
    Write-Host "Empty groups:     $($emptyGroups.Count)"
    Write-Host "Computers:        $($computers.Count)"
    Write-Host "Reports saved to the Reports folder"
}

function Get-DiskReport {
    <#
    Reports free disk space and flags disks below the configured amount.
    ComputerName
    The computer to check it defaults to this computer
    #>
    param([string]$ComputerName = $env:COMPUTERNAME)

    #comes from the JSON config
    $threshold = $Config.HealthCheck.MinimumFreeDiskPercent

    $results = foreach ($disk in Get-CimInstance Win32_LogicalDisk -ComputerName $ComputerName -Filter "DriveType=3") {
        $percentFree = [math]::Round($disk.FreeSpace / $disk.Size * 100, 1)
        $status = "OK"
        if ($percentFree -lt $threshold) { $status = "LOW - below $threshold%" }

        [PSCustomObject]@{
            ComputerName = $ComputerName
            Drive        = $disk.DeviceID
            SizeGB       = [math]::Round($disk.Size / 1GB, 1)
            FreeGB       = [math]::Round($disk.FreeSpace / 1GB, 1)
            PercentFree  = $percentFree
            Status       = $status
        }
    }

    $results | Format-Table -AutoSize | Out-Host
    $results | Export-Csv "$ReportFolder\disk-report.csv"
    Write-Host "Report saved to Reports\disk-report.csv"
}

function Get-WindowsHealthAudit {
    <#
    makes a readable windows health report for this computer
    #>

    # How many processesto include comes from the JSON config
    $processCount = $Config.HealthCheck.ProcessCount
    $eventCount = $Config.HealthCheck.EventCount
    $line = "=" * 60

    $services  = Get-Service -ErrorAction SilentlyContinue | Sort-Object Status, Name | Select-Object Name, Status, StartType
    $processes = Get-Process | Sort-Object CPU -Descending | Select-Object -First $processCount Name, Id, @{n='CPUSeconds';e={[math]::Round($_.CPU, 1)}}
    $events    = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 2, 3 } -MaxEvents $eventCount -ErrorAction SilentlyContinue |
                 Select-Object TimeCreated, LevelDisplayName, ProviderName, Id, Message
    $tasks     = Get-ScheduledTask | Where-Object State -eq 'Ready' | Select-Object TaskName, TaskPath

    $report = @(
        $line
        "WINDOWS HEALTH AUDIT"
        $line
        "Computer Name: $env:COMPUTERNAME"
        "Report Date:   $(Get-Date)"
        ""
        "$line`nSERVICES (name, status, startup type)`n$line"
        ($services | Format-Table -AutoSize | Out-String -Width 200)
        "$line`nTOP $processCount PROCESSES BY CPU TIME`n$line"
        ($processes | Format-Table -AutoSize | Out-String -Width 200)
        "$line`nLAST $eventCount SYSTEM ERRORS AND WARNINGS`n$line"
        ($events | Format-List | Out-String -Width 200)
        "$line`nSCHEDULED TASKS IN READY STATE`n$line"
        ($tasks | Format-Table -AutoSize | Out-String -Width 200)
    )

    $report | Out-File "$ReportFolder\windows-health-check.txt"
    Write-Host "Report saved to Reports\windows-health-check.txt"
}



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
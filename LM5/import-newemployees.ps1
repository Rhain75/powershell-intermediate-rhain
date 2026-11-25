<#
.SYNOPSIS
Creates AD accounts for new employees and adds them to their department group.

.DESCRIPTION
Reads a CSV of new employees (FirstName, LastName, Department, Title, OfficePhone, EmailAddress)
Creates an enabled account in each employees dept. OU and adds them to the
matching Department_Users group. Accounts that already exist are skipped

#>

$employees = Import-Csv "$PSScriptRoot\newemployees.csv"
$pw = Read-Host "Password for new accounts" -AsSecureString

foreach ($emp in $employees) {
    $username = "$($emp.FirstName).$($emp.LastName)".ToLower()
    $group = "$($emp.Department)_Users"

    
    if (Get-ADUser -Filter "SamAccountName -eq '$username'") {
        Write-Output "$username already exists - skipped"
        continue
    }

    
    New-ADUser -Name "$($emp.FirstName) $($emp.LastName)" -SamAccountName $username -Department $emp.Department -Title $emp.Title -OfficePhone $emp.OfficePhone -EmailAddress $emp.EmailAddress -Path "OU=$($emp.Department),OU=Departments,DC=nwtc,DC=local" -AccountPassword $pw -Enabled $true

    
    Add-ADGroupMember -Identity $group -Members $username

    Write-Output "Created $username and added to $group"
}
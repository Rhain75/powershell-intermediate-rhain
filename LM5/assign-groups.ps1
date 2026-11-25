# assign-groups.ps1
# Adds each new employee to their departments group

$employees = Import-Csv .\LM5\newemployees.csv

foreach ($emp in $employees) {
    $username = "$($emp.FirstName).$($emp.LastName)".ToLower()
    $group = "$($emp.Department)_Users"
    Add-ADGroupMember -Identity $group -Members $username
    Write-Output "Added $username to $group"
}
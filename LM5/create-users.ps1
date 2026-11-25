# create-users.ps1
# Creates AD accounts from the csv

$employees = Import-Csv .\LM5\newemployees.csv
$pw = Read-Host "Password" -AsSecureString

foreach ($emp in $employees) {
    $username = "$($emp.FirstName).$($emp.LastName)".ToLower()
    New-ADUser -Name "$($emp.FirstName) $($emp.LastName)" -SamAccountName $username -Department $emp.Department -Title $emp.Title -OfficePhone $emp.OfficePhone -EmailAddress $emp.EmailAddress -Path "OU=$($emp.Department),OU=Departments,DC=nwtc,DC=local" -AccountPassword $pw -Enabled $true
    Write-Output "Created $username"
}
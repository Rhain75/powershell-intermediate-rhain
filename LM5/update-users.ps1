# update-users.ps1
# Updates department, title, and phone for employees in updateemployees.csv

$updates = Import-Csv .\LM5\updateemployees.csv

foreach ($user in $updates) {
    Set-ADUser -Identity $user.SamAccountName -Department $user.Department -Title $user.Title -OfficePhone $user.OfficePhone
    Write-Output "Updated $($user.SamAccountName)"
}
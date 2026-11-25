<#
.SYNOPSIS
Creates a report of Active Directory user accounts.

.DESCRIPTION
Gets every user in the Departments OU and exports their name,
department, status to lm5-user-accounts.csv.
#>

function Export-UserAccountReport {
    $reportPath = "$PSScriptRoot\lm5-user-accounts.csv"

      Get-ADUser -Filter * -SearchBase "OU=Departments,DC=nwtc,DC=local" -Properties Department, Title, OfficePhone |
        Select-Object Name, Department, Title, OfficePhone, Enabled |
        Export-Csv -Path $reportPath -NoTypeInformation

    Write-Output "Report saved to $reportPath"
}

Export-UserAccountReport
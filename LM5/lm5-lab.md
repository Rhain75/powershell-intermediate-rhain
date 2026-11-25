LM5 Lab

 Task 1 -Employee Data

Employee count: 15

Columns: FirstName, LastName, Department, Title, OfficePhone, EmailAddress

Departments identified: Executive 1, Finance 3, HR 3, IT 3, Marketing 3, Operations 2

Issue: Every line in the CSV files was wrapped in quotes so Import-Csv would read each line as one column. I removed the quotes before importing it

Commands used:

    (Get-Content .\LM5\newemployees.csv) -replace '^"|"$', '' | Set-Content .\LM5\newemployees.csv
    $employees = Import-Csv .\LM5\newemployees.csv
    $employees.Count
    $employees[0].PSObject.Properties.Name
    $employees | Group-Object Department | Select-Object Count, Name

Task 2- Create User Accounts from CSV

Number of accounts created: 14 (15 in the CSV but Jordan Bennett already existed from LM4)

Commands used: create-users.ps1

    $employees = Import-Csv .\LM5\newemployees.csv
    $pw = Read-Host "Password" -AsSecureString
    foreach ($emp in $employees) {
        $username = "$($emp.FirstName).$($emp.LastName)".ToLower()
        New-ADUser -Name "$($emp.FirstName) $($emp.LastName)" -SamAccountName $username -Department $emp.Department -Title $emp.Title -OfficePhone $emp.OfficePhone -EmailAddress $emp.EmailAddress -Path "OU=$($emp.Department),OU=Departments,DC=nwtc,DC=local" -AccountPassword $pw -Enabled $true
        Write-Output "Created $username"
    }

Errors

"The specified account already exists" for jordan.bennett because the account was created in LM4. The script still printed Created jordan.bennett because it prints after every attempt.
"Unable to find a default server with Active Directory Web Services running" the first time because I ran the script in a terminal that wasnt connected to DC01. Fixed by connecting that terminal and running it again.

Task 3 - Assign Group Memberships

Groups used: IT_Users, HR_Users, Finance_Users, Marketing_Users, Operations_Users, Executive_Users

Number of users assigned: 15 (IT 3, HR 3, Finance 3, Marketing 3, Operations 2, Executive 1)

Commands used: assign-groups.ps1

    $employees = Import-Csv .\LM5\newemployees.csv
    foreach ($emp in $employees) {
        $username = "$($emp.FirstName).$($emp.LastName)".ToLower()
        $group = "$($emp.Department)_Users"
        Add-ADGroupMember -Identity $group -Members $username
        Write-Output "Added $username to $group"
    }

The group name is built from the Department column for example IT becomes IT_Users

Task 4- Update Existing User Accounts

Number of users updated:10

Fields modified:Title and OfficePhone changed for all 10 users. Department was also set from the CSV but every users department stayed the same.

Commands used: update-users.ps1

    $updates = Import-Csv .\LM5\updateemployees.csv
    foreach ($user in $updates) {
        Set-ADUser -Identity $user.SamAccountName -Department $user.Department -Title $user.Title -OfficePhone $user.OfficePhone
        Write-Output "Updated $($user.SamAccountName)"
    }

Error: Before updating I checked that every username existed. pking5 in the CSV did not exist. The account for Parker King (Operations) is "pking15", so I fixxed the typo in the CSV before running the update.

Before and after values: saved in before-update.txt and after-update.txt

Task 6- Create a Reusable Provisioning Script

Script purpose:import-newemployees.ps1 onboards new employees in one step. It reads the new employee CSV creates an enabled account in each persons department OU and adds them to their department group (Department_Users). Accounts that already exist are skipped so the script is safe to run again.

Commands included:

- Import-Csv - reads the employee list
- Read-Host -AsSecureString - asks for the starting password without showing it
- Get-ADUser - checks if the account already exists
- New-ADUser - creates the account
- Add-ADGroupMember - adds the user to their department group
- Write-Output - reports what happened for each employee

Testing: Ran it after Tasks 2 and 3. All 15 employees showed "already exists - skipped" which means it wont make duplicates Im pretty sure

future improvements:

- Update existing accounts instead of just skipping them (Jordan Bennett kept his old LM4 phone number because his account was skipped)
- Let the CSV path be passed in as a parameter so it works with any file HR sends
- Check that the departments OU and group exist before creating the user
- Give each user a unique random password and force a password change at first sign-in
- Clean up messy CSVs automatically (like the extra quotes i had to remove)

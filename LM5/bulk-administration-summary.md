Bulk Administration Summary

Accounts Created

- Created 14 new user accounts from newemployees.csv using New-ADUser.
- Each account was enabled, given a starting password, and placed in the OU matching its department (IT 2, HR 3, Finance 3, Marketing 3, Operations 2, Executive 1).
- Jordan Bennett was in the CSV but was skipped because the account already existed from LM4.

Accounts Modified

- Updated 10 existing accounts from updateemployees.csv using Set-ADUser.
- Title and OfficePhone changed for all 10 users. Department was set from the CSV but stayed the same for everyone.
- Found and fixed a typo in the CSV pking5 did not exist so it was corrected to pking15

Groups Assigned

- Added all 15 new employees to their department security group using Add-ADGroupMember.
- Groups used: IT_Users, HR_Users, Finance_Users, Marketing_Users, Operations_Users, Executive_Users
- The group name was built automatically from the Department column

Automation Benefits

- 14 accounts, 15 group memberships, and 10 updates were done in seconds instead of clicking through each one in Active Directory Users and Computers
- Every account was created the same way, with the same username format and the correct OU and group.
- Checking the data first caught problems like extra quotes in the CSV, the pking5 typo, and Jordan already existing before they caused bad changes
- import-newemployees.ps1 can be run again whenever HR sends a new list
- The lm5-user-accounts.csv report and the before/after files show exactly what changed.
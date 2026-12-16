 SysAdminToolkit

 Purpose
One menu for common admin tasks: onboarding, updates, offboarding, AD audit, disk report, and health check.

 Requirements
- PowerShell
- ActiveDirectory module
- A domain account that can create and change users

 How to run
Run .\Capstone\SysAdminToolkit.ps1 then pick a number and type 0 to exit

 Functions
1. Onboard - creates accounts from new-employees.csv
2. Update - updates title and phone from employee-updates.csv
3. Offboard - disables an account
4. AD Audit - reports disabled users, incomplete users, empty groups, and computers
5. Disk Report - shows free space and alerts low disks
6. Health Audit - reports services, processes, events, and scheduled tasks

 Configuration
Edit toolkit-config.json to change the organization, email domain, departments, report limits, or report folder

 Files
- Input: new-employees.csv, employee-updates.csv
- Reports: saved in the Reports folder

 Known Limitations
- New accounts all get the same starting password
- Duplicate usernames get skipped
- Health audit only checks the local computer
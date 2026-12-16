testing results


 1. Valid menu selection
- Expected: the right function runs
- Actual: picked 1 and it did onboarding then picked 4 and it did the audit
- Result: Pass
 

 2. incorrect menu selection
- Expected: menu still works
- Actual: typed 9 and it said invalid option, then the menu came back
- Result: Pass


 3. Valid onboarding CSV
- Expected: accounts get created
- Actual: 8 accounts got created and added to their groups
- Result: Pass


 4. Duplicate employee
- Expected: existing account gets skipped
- Actual: the second Avery Parker said "Already exists"
- Result: Pass


 5. Invalid department
- Expected: record gets skipped
- Actual: Cameron Ellis got skipped then Wallace and Jordan Price got skipped for missing info
- Result: Pass


 6. Missing CSV file
- Expected: shows a message
- Actual: typed nofile.csv and it said "File not found"
- Result: Pass


 7. Valid employee update
- Expected: account info gets updated
- Actual: 6 accounts got their title and phone updated
- Result: Pass


 8. Nonexistent employee
- Expected: shows a message
- Actual: zzmissing99 said "Not found" and the rest still updated
- Result: Pass


 9. Employee offboarding
- Expected: account gets disabled
- Actual: cmorgan got disabled after I typed Y
- Result: Pass


 10. Active Directory audit
- Expected: CSV and JSON reports get made
- Actual: made all 4 CSVs and the JSON summary
- Result: Pass


 11. Disk usage report
- Expected: shows disk info and threshold status
- Actual: C: had 80.4% free so it said OK
- Result: Pass


 12. Windows health audit
- Expected: readable report gets made
- Actual: made windows-health-check.txt with all the sections
- Result: Pass


 13. Modified JSON configuration
- Expected: toolkit behavior changes
- Actual: changed ProcessCount to 3 and the report only showed 3 processes then I changed it back to 5 after
- Result: Pass

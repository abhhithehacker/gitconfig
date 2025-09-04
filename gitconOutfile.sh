#!/bin/bash

# Create an HTML file to output the results
HTML_FILE="githubConfigOutput.html"
echo "<html>" > $HTML_FILE
echo "<head><title>Branch Protection Rules Report</title>" >> $HTML_FILE

# Add CSS styling for the table
echo "<style>
    body {
        font-family: Arial, sans-serif;
        margin: 20px;
        background-color: #f9f9f9;
    }
    h1 {
        text-align: center;
        color: #333;
    }
    img {
        display: block;
        margin: 0 auto 20px;
    }
    table {
        width: 100%;
        border-collapse: collapse;
        margin: 20px 0;
    }
    th, td {
        padding: 12px;
        text-align: left;
        border: 1px solid #ddd;
    }
    th {
        background-color: #4CAF50;
        color: white;
    }
    tr:nth-child(even) {
        background-color: #f2f2f2;
    }
    tr:hover {
        background-color: #ddd;
    }
    td {
        color: #555;
    }
    .container {
        width: 80%;
        margin: 0 auto;
        background-color: #fff;
        padding: 20px;
        border-radius: 8px;
        box-shadow: 0 4px 8px rgba(0, 0, 0, 0.1);
    }
</style>" >> $HTML_FILE

echo "</head>" >> $HTML_FILE
echo "<body>" >> $HTML_FILE

# Add Logo at the top
echo "<div class='container'>
    <img src='https://accorian.com/wp-content/uploads/2024/10/Accorian-Logo.svg' alt='Accorian Logo' width='150'>
    <h1>Branch Protection Rules Report</h1>
    <table>" >> $HTML_FILE

# Table Headers
echo "<tr><th>Check</th><th>Repository</th></tr>" >> $HTML_FILE

# Not Protected Branches
echo "<tr><td colspan='2'><strong>Ensure branch protection is enforced on the default branch</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | jq | grep -i "Branch not protected"; then
    echo "<tr><td>Branch not protected</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# 2 Approval Required
echo "<tr><td colspan='2'><strong>Ensure any change to code receives approval of two strongly authenticated users</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | jq | grep '"required_approving_review_count": 1'; then
    echo "<tr><td>Approval Count 1</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Previous Approvals
echo "<tr><td colspan='2'><strong>Ensure previous approvals are dismissed when updates are introduced to a code change proposal</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep '"required_pull_request_reviews":.*"dismiss_stale_reviews":false'; then
    echo "<tr><td>Previous approvals not dismissed</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Who can Dismiss code
echo "<tr><td colspan='2'><strong>Ensure there are restrictions on who can dismiss code change reviews</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep '"dismissal_restrictions":.*"users":\[{'; then
    echo "<tr><td>Dismissal Restrictions Set</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Require CodeOwner review
echo "<tr><td colspan='2'><strong>Ensure code owner's review is required when a change affects owned code</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep '"require_code_owner_reviews":false'; then
    echo "<tr><td>CodeOwner Review Not Required</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# All checks are passed before merging
echo "<tr><td colspan='2'><strong>Ensure all checks have passed before merging new code</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep -v '"required_status_checks":{'; then
    echo "<tr><td>All checks not required</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Git Branches are up-to-date
echo "<tr><td colspan='2'><strong>Ensure open Git branches are up to date before they can be merged into the code base</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep -v '"required_status_checks":.*"required_linear_history":{"enabled":true'; then
    echo "<tr><td>Branches not up-to-date</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Verification Signed
echo "<tr><td colspan='2'><strong>Ensure verification of signed commits for new changes before merging</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep 'required_signatures":.*/required_signatures","enabled":false}'; then
    echo "<tr><td>Signed Commit Verification Not Enabled</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Rules for Admin
echo "<tr><td colspan='2'><strong>Ensure branch protection rules are enforced for administrators</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep 'enforce_admins":.*/enforce_admins","enabled":false}'; then
    echo "<tr><td>Admin Rules Not Enforced</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Deny force push
echo "<tr><td colspan='2'><strong>Ensure force push code to branches is denied</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep 'allow_force_pushes":{"enabled":true}'; then
    echo "<tr><td>Force Push Allowed</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Branch deletion
echo "<tr><td colspan='2'><strong>Ensure branch deletions are denied</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/br_protect.txt | grep 'allow_deletions":{"enabled":true}'; then
    echo "<tr><td>Branch Deletion Allowed</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Inactive Repositories
echo "<tr><td colspan='2'><strong>Ensure inactive repositories are reviewed and archived periodically</strong></td></tr>" >> $HTML_FILE
cat stale_repo.txt | awk -F ' '  '{print "<tr><td>Inactive Repository</td><td>" $4 "</td></tr>"}' >> $HTML_FILE

# Inactive Branches
echo "<tr><td colspan='2'><strong>Ensure inactive branches are periodically reviewed and removed</strong></td></tr>" >> $HTML_FILE
cat stale_branch.txt | awk -F ' ' '{print "<tr><td>Inactive Branch</td><td>" $1 "</td></tr>"}' >> $HTML_FILE

# Scanner for Sensitive info
echo "<tr><td colspan='2'><strong>Ensure scanners are in place to identify and prevent sensitive data in code</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/scanner_alerts.txt | grep 'Advanced Security must be enabled for this repository to use code scanning'; then
    echo "<tr><td>Scanner Not Enabled</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# Scanner for Code vulnerability
echo "<tr><td colspan='2'><strong>Ensure scanners are in place for code vulnerabilities</strong></td></tr>" >> $HTML_FILE
for i in $(cat repositories.txt); do
  if cat $i/scanner_alerts.txt | grep 'Advanced Security must be enabled for this repository to use code scanning'; then
    echo "<tr><td>Scanner Not Enabled</td><td>$i</td></tr>" >> $HTML_FILE
  fi
done

# CODEOWNERS
echo "<tr><td colspan='2'><strong>Ensure code owners are set for extra sensitive code or configuration</strong></td></tr>" >> $HTML_FILE
cat CodeOwners.txt  | grep NOT | awk -F ' ' '{print "<tr><td>Code Owner Missing</td><td>" $2 "</td></tr>"}' >> $HTML_FILE

# Workflow
echo "<tr><td colspan='2'><strong>Ensure any merging of code is automatically scanned for risks</strong></td></tr>" >> $HTML_FILE
cat workflow.txt | grep NOT | awk -F ' ' '{print $2}' | uniq | awk -F ' ' '{print "<tr><td>Workflow Not Set</td><td>" $1 "</td></tr>"}' >> $HTML_FILE

# Security.md
echo "<tr><td colspan='2'><strong>Ensure all public repositories contain a SECURITY.md file</strong></td></tr>" >> $HTML_FILE
cat SecurityMD.txt  | grep NOT | awk -F ' ' '{print "<tr><td>SECURITY.md Missing</td><td>" $2 "</td></tr>"}' >> $HTML_FILE

# Verified Artifacts
echo "<tr><td colspan='2'><strong>Ensure all versions of an existing artifact have their signatures validated</strong></td></tr>" >> $HTML_FILE
cat Artifacts_signature.txt | grep NOT | awk -F ' ' '{print $8}' | uniq | awk -F ' '  '{print "<tr><td>Artifact Signature Missing</td><td>" $1 "</td></tr>"}' >> $HTML_FILE

# Close the HTML table and file
echo "</table>" >> $HTML_FILE
echo "</div>" >> $HTML_FILE
echo "</body>" >> $HTML_FILE
echo "</html>" >> $HTML_FILE

echo "HTML report generated successfully at $HTML_FILE"
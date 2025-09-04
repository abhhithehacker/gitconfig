#!/bin/bash

function banner(){
    echo " ------------------------------------------------------------------   "
    echo "     ___                                        _                     "
    echo "    /   |     _____   _____   ____     _____   (_)  ____ _   ____     "
    echo "   / /| |    / ___/  / ___/  / __ \   / ___/  / /  / __ '/  / __ \    "
    echo "  / ___ |   / /__   / /__   / /_/ /  / /     / /  / /_/ /  / / / /    "
    echo " /_/  |_|   \___/   \___/   \____/  /_/     /_/   \__,_/  /_/ /_/     "
    echo " "
    echo " ------------------------------------------------------------------   "
    echo "                  True Security Starts Here                           "
    echo " ------------------------------------------------------------------   "
    echo " "
    echo " "
    echo " "
}

function configuration_audit() {
    # make Main directory to save all output
    mkdir -p $org
    six_months_ago=$(date -d "6 months ago" --utc +%Y-%m-%dT%H:%M:%SZ)
    cutoff_date=$(date -d "3 months ago" --utc +%Y-%m-%dT%H:%M:%SZ)

    # fetch all repositories in organization
    gh repo list $org -L 400 | awk -F ' ' '{print $1}'| awk -F '/' '{print $2}' > $org/repositories.txt

    cat $org/repositories.txt | while read repo_name; do
        mkdir -p $org/$repo_name

        #branch protection rules
        gh repo view $org/$repo_name --json defaultBranchRef --jq '.defaultBranchRef.name' | while read def_br; do
            echo "Checking repository: $repo_name & branch: $def_br"
            gh api repos/$org/$repo_name/branches/$def_br/protection | tee -a $org/$repo_name/br_protect.txt
        done
        
        #stale repositories
        echo "Checking for Stale Repositories ..."
        echo "Checking repository: $repo_name"
        last_update=$(gh  api repos/$org/$repo_name --jq '.updated_at')
        if [[ "$last_update" < "$six_months_ago" ]]; then
            echo "Stale REPO detected: $repo_name (Last commit: $last_update)" | tee -a $org/stale_repo.txt
        fi

        #Stale branches
        echo "Checking for Stale Branches ..."
        gh api repos/$org/$repo_name/branches -q '.[].name' | while read branch_name; do
            echo "Checking repository: $repo_name & branch: $branch_name"
            last_commit_date=$(gh api repos/$org/$repo_name/branches/$branch_name  --jq '.commit.commit.author.date')
            if [[ "$last_commit_date" < "$cutoff_date" ]]; then
                echo "Stale BRANCH detected: $branch_name for repo: $repo_name (Last commit: $last_commit_date)" | tee -a $org/stale_branch.txt
            fi        
        done

        # Code Scanner for individual repo for Code vulnerability & Secrets in Code
        echo "Checking Code vulnerability & Secrets in Code ALERTS"
        echo "Checking for Repo: $repo_name"
        gh api /repos/$org/$repo_name/code-scanning/alerts | tee -a $org/$repo_name/scanner_alerts.txt


        # CODEOWNERS
        echo "Checking for CodeOwners File"
        if $(gh api /repos/$org/$repo_name/contents --jq '.[]' | grep CODEOWNERS > /dev/null);then
            echo "Repo $repo_name contains CODEOWNERS file" | tee -a $org/CodeOwners.txt
        elif $(gh api /repos/$org/$repo_name/contents/docs --jq '.[]' | grep CODEOWNERS > /dev/null); then
                echo "Repo $repo_name contains CODEOWNERS file"  | tee -a $org/CodeOwners.txt
        elif $(gh api /repos/$org/$repo_name/contents/.github --jq '.[]' | grep CODEOWNERS > /dev/null); then
                echo "Repo $repo_name contains CODEOWNERS file"  | tee -a $org/CodeOwners.txt
        else
                echo "Repo: $repo_name does NOT contains CODEOWNERS file"  | tee -a $org/CodeOwners.txt
        fi

        # Security.md
        if $(gh api /repos/$org/$repo_name/contents/ --jq '.[]' | grep SECURITY.md > /dev/null);then
            echo "Repo $repo_name contains SECURITY.md file" | tee -a $org/SecurityMD.txt
        else 
            echo "Repo $repo_name does NOT contain SECURITY.md file" | tee -a $org/SecurityMD.txt
        fi

        # WorkFlow
        echo "workflow for repository $repo_name"
        gh api /repos/$org/$repo_name/actions/workflows  -q '.workflows[].id' | tee $org/$repo_name/workflow.txt | while read id;do
        echo "Checking for repo: $repo_name & workflow: $id"
        flow=$(gh workflow view $id -y -R $org/$repo_name | tee $org/$repo_name/workflow_$id)
        if echo $flow | grep -q 'on:.*push.*branches:.*main'; then
            if echo $flow | grep -q 'on:.*pull_request.*branches:.*main'; then
                echo "Repo: $repo_name is configured Workflow $id" | tee -a  $org/workflow.txt
            fi
        else
            echo "Repo: $repo_name Workflow is NOT configured Workflow $id" | tee -a  $org/workflow.txt
        fi
        done

        #Artifacts signature
        echo "Checking pull requests for repository: $repo_name"
            # Get all open pull requests for the repository
            prs=$(gh pr list -R $org/$repo_name --json number -q '.[].number')

            # Loop through each pull request
            for pr in $prs; do
                echo $pr > tee $org/$repo_name/pr_commit.txt
                echo "Checking commits for pull request #$pr"
                # Get all commits for the pull request
                commits=$(gh pr view $pr -R $org/$repo_name --json commits -q '.commits[].oid')
                # Check if each commit is signed
                for commit in $commits; do
                    echo $commit >> tee $org/$repo_name/pr_commit.txt
                    # Fetch commit details to check if it's signed
                    verified=$(gh api repos/$org/$repo_name/commits/$commit -q '.commit.verification.verified')
                    if [ "$verified" == "true" ]; then
                        echo "Commit $commit is signed (Verified) for repo $repo_name" | tee -a  $org/Artifacts_signature.txt
                    else
                        echo "Commit $commit is NOT signed for repo $repo_name" | tee -a  $org/Artifacts_signature.txt
                    fi
                done
            done
    done #closing repo while loop
    echo "[+] Script executed successfully!"
}

function compressing_files(){
    # creating zip file
    file = accorianXengine_GitReview_$(date +%Y%m%d%H%M%S).zip
    echo "[+] Compressing output in a zip file ..."
    zip -r  $file $org
    echo "[+] Compression done"
    echo " "
    echo " "
    echo " "
    echo "[+] Please share $file file with Accorian testing team!!!"
}


# Run all functions
banner

# Take user input - Organization name
read -p "Please enter your Organization Name: " org
# Check if the organization exists using the gh CLI
if $(gh api /orgs/$org > /dev/null 2>&1); then
    echo "The organization '$org' is valid."
    configuration_audit
else
    echo "The organization '$org' does not exist or is invalid."
    echo "Please rerun the program with Valid Organization Name"
    exit 1
fi
compressing_files

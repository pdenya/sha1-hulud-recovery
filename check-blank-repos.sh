#!/bin/bash

# Script to check which GitHub repos are blank/empty
# Detects repos hit by the Sha1-Hulud attack (empty tree with spoofed "torvalds" author)
# Usage: ./check-blank-repos.sh

set -e

# The well-known SHA for an empty tree in git
EMPTY_TREE_SHA="4b825dc642cb6eb9a060e54bf8d69288fbee4904"

echo "Fetching list of repositories..."
echo ""

# Get all repos for the authenticated user (up to 500)
repos=$(gh repo list --limit 500 --json nameWithOwner,isArchived,isFork --jq '.[] | select(.isArchived == false) | .nameWithOwner')

total_count=0
blank_count=0
blank_repos=()

echo "Checking each repository for content..."
echo "========================================"
echo ""

for repo in $repos; do
    total_count=$((total_count + 1))

    # Get the tree SHA from the latest commit
    tree_sha=$(gh api "repos/${repo}/commits?per_page=1" --jq '.[0].commit.tree.sha' 2>/dev/null || echo "ERROR")

    if [[ "$tree_sha" == "$EMPTY_TREE_SHA" ]]; then
        echo "❌ BLANK: $repo"
        blank_count=$((blank_count + 1))
        blank_repos+=("$repo")
    elif [[ "$tree_sha" == "ERROR" ]] || [[ -z "$tree_sha" ]] || [[ "$tree_sha" == "null" ]]; then
        echo "⚠️  EMPTY/ERROR: $repo (no commits or API error)"
        blank_count=$((blank_count + 1))
        blank_repos+=("$repo")
    else
        echo "✓  OK:    $repo"
    fi
done

echo ""
echo "========================================"
echo "Summary:"
echo "  Total repos checked: $total_count"
echo "  Blank repos found:   $blank_count"
echo ""

if [[ $blank_count -gt 0 ]]; then
    echo "Blank repositories:"
    for repo in "${blank_repos[@]}"; do
        echo "  - $repo"
    done
    echo ""
    echo "These repos may be recoverable using GitHub's activity history."

    # Write blank repos to file
    printf "%s\n" "${blank_repos[@]}" > repos-to-recover.txt
    echo ""
    echo "Wrote $blank_count repos to repos-to-recover.txt"
fi

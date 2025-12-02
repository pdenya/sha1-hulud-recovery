#!/bin/bash

# Script to recover a single GitHub repo from the Sha1-Hulud attack
# Usage: ./recover-repo.sh owner/repo
# Example: ./recover-repo.sh pdenya/kmeans

set -e

if [[ -z "$1" ]]; then
    echo "Usage: $0 owner/repo"
    echo "Example: $0 pdenya/kmeans"
    exit 1
fi

REPO="$1"
REPO_NAME=$(echo "$REPO" | cut -d'/' -f2)

echo "========================================"
echo "Recovering repository: $REPO"
echo "========================================"
echo ""

# Step 1: Get the default branch name
echo "Step 1: Getting default branch name..."
DEFAULT_BRANCH=$(gh api "repos/${REPO}" --jq '.default_branch')
echo "   Default branch: $DEFAULT_BRANCH"

# Step 2: Get the force push activity to find the "before" SHA
echo ""
echo "Step 2: Finding the last good commit from activity log..."
BEFORE_SHA=$(gh api "repos/${REPO}/activity" --jq '[.[] | select(.activity_type == "force_push")] | .[0].before')

if [[ -z "$BEFORE_SHA" ]] || [[ "$BEFORE_SHA" == "null" ]]; then
    echo "❌ Error: Could not find force_push event in activity log"
    exit 1
fi

echo "   Found good commit: $BEFORE_SHA"

# Verify the commit exists and has content
echo ""
echo "Step 3: Verifying the good commit has content..."
TREE_SHA=$(gh api "repos/${REPO}/commits/${BEFORE_SHA}" --jq '.commit.tree.sha' 2>/dev/null || echo "ERROR")

if [[ "$TREE_SHA" == "ERROR" ]] || [[ "$TREE_SHA" == "4b825dc642cb6eb9a060e54bf8d69288fbee4904" ]]; then
    echo "❌ Error: Good commit not found or is also empty"
    exit 1
fi

COMMIT_MSG=$(gh api "repos/${REPO}/commits/${BEFORE_SHA}" --jq '.commit.message' | head -1)
echo "   Commit message: $COMMIT_MSG"
echo "   Tree SHA: $TREE_SHA"

# Step 4: Clone the repo
echo ""
echo "Step 4: Cloning repository..."
WORK_DIR=$(mktemp -d)
cd "$WORK_DIR"
git clone "https://github.com/${REPO}.git"
cd "$REPO_NAME"

# Step 5: Fetch the old commit and checkout
echo ""
echo "Step 5: Fetching and checking out the good commit..."
git fetch origin "$BEFORE_SHA"
git checkout "$BEFORE_SHA"

# Step 6: Force push to default branch
echo ""
echo "Step 6: Restoring $DEFAULT_BRANCH branch..."
git push --force origin "HEAD:${DEFAULT_BRANCH}"

# Cleanup
echo ""
echo "Step 7: Cleaning up..."
cd /
rm -rf "$WORK_DIR"

echo ""
echo "========================================"
echo "✅ Successfully recovered $REPO"
echo "   Restored to commit: $BEFORE_SHA"
echo "========================================"

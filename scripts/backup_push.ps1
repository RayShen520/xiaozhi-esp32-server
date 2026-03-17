param(
    [string]$Message = "backup: runnable snapshot $(Get-Date -Format yyyy-MM-dd)"
)

# Simple backup script: commit current changes (if any), push a backup branch and tag.
try {
    git --version > $null 2>&1
} catch {
    Write-Error "git not found in PATH"
    exit 1
}

$ts = Get-Date -Format yyyyMMdd-HHmmss
$branch = "backup/runnable-$ts"
$tag = "backup-$ts"

Write-Host "Repository root: $(Get-Location)"

# Show status
git status --porcelain

# If there are changes, add and commit
$status = git status --porcelain
if ($status) {
    git add .
    git commit -m "$Message"
} else {
    Write-Host "No changes to commit. Using current HEAD."
}

# Push current HEAD to backup branch
git push origin HEAD:refs/heads/$branch

# Create and push tag
git tag -a $tag -m "backup runnable snapshot $ts"
git push origin $tag

Write-Host "Backup pushed: branch $branch, tag $tag"

<#
.SYNOPSIS
  Invites approved testers to the private builds repo.

.DESCRIPTION
  For each open issue on dfinlen/sitka labelled "approved tester" (the owner adds that label to a
  "Become a tester" application), invites its author to dfinlen/sitka-testers with read access, thanks them
  in a comment, labels the issue "invited" and closes it. Run it after approving; -DryRun only lists.

.EXAMPLE
  pwsh tools/invite-testers.ps1 -DryRun
  pwsh tools/invite-testers.ps1
#>
param([switch]$DryRun)
$ErrorActionPreference = 'Stop'

$public = 'dfinlen/sitka'
$builds = 'dfinlen/sitka-testers'
$env:GH_TOKEN = (gh auth token -u dfinlen)
if (-not $env:GH_TOKEN) { throw "No GitHub token for dfinlen: run 'gh auth login'." }

$apps = gh issue list -R $public --state open --label 'approved tester' --json number,author,title --limit 200 | ConvertFrom-Json
if (-not $apps) { Write-Host 'No approved applications waiting.'; return }

foreach ($a in $apps) {
    $user = $a.author.login
    if ($DryRun) { Write-Host "would invite $user (#$($a.number))"; continue }

    # 201: invitation sent; 204: already a collaborator. Either way the tester has (or will have) access.
    gh api -X PUT "repos/$builds/collaborators/$user" -f permission=pull --silent
    $body = @"
Thanks, @${user}: you're in. You've been invited to the testers' repo, where the test builds are.

Accept the invitation at https://github.com/$builds/invitations (it is also in your email and at https://github.com/notifications), then open its Releases page. Please play on a new save, and send what you find back here with the Test report and Bug forms.
"@
    gh issue comment $a.number -R $public --body $body | Out-Null
    gh issue edit $a.number -R $public --add-label invited | Out-Null
    gh issue close $a.number -R $public --reason completed | Out-Null
    Write-Host "invited $user (#$($a.number))"
}

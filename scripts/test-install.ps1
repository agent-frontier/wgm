#!/usr/bin/env pwsh
#
# wgm/test-install.ps1 — deterministic backpressure for the PowerShell installer.
#
# Runs scripts/install.ps1 against throwaway dirs and a fake wsl.exe so the build loop has a real
# pass/fail signal for the Windows-side behaviour. Covers:
#   A  native install lands SKILL.md, and a re-run idempotently updates it (no -Force).
#   B  an unrecognized directory is left intact without -Force (no clobber).
#   C  when WSL is "available" (fake wsl.exe), a user-scope install delegates to bash inside WSL.
#   D  -NoWsl forces a native install even when WSL is available.
#   E  bootstrap source-URL resolver: latest/tag -> release asset, a branch -> codeload (dry-run).
#   F  companion skills install as siblings with matching names, uninstall cleanly, and honor
#      -NoCompanions.
#   G  role-agent adapters land in ~/.copilot/agents and ~/.claude/agents, carry the ownership
#      marker, refresh only what wgm stamped, uninstall by marker (including a CRLF receipt, and
#      including walking past a receipt-listed file whose marker was removed), never adopt prose
#      that merely quotes the token or a file marked for the other host, never stale-prune from a
#      source that ships no roles at all, and honor -NoAgents.
#   H  -Dir installs the skill alone: a bare path names no host, so no agent dir is guessed.
#
# Exit 0 = green, 1 = red.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$installPs = Join-Path $root 'scripts/install.ps1'
if (-not (Test-Path $installPs)) { Write-Error "cannot find install.ps1 at $installPs"; exit 2 }

$script:pass = 0
$script:fail = 0
function Ok($m) { Write-Host "ok:   $m"; $script:pass++ }
function Bad($m) { Write-Warning "FAIL: $m"; $script:fail++ }

# A no-adapter install cannot waive correctness review; pin the handoff and the two distinct
# permitted fallbacks in actual installer output, not just in the source comments.
function HasReviewHandoff([string]$text) {
  return ($text.Contains('separate fresh non-author reviewers') -and
    $text.Contains('human handoff') -and $text.Contains('blocked if unavailable') -and
    $text.Contains('scripts/audit.sh') -and $text.Contains('ruggedness is separate') -and
    -not $text.Contains('inline sequential review'))
}

$work = Join-Path ([System.IO.Path]::GetTempPath()) ('wgm-pstest-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $work | Out-Null
$originalHome = $env:HOME
$originalUserProfile = $env:USERPROFILE
$fixtureHome = Join-Path $work 'home'
New-Item -ItemType Directory -Force -Path $fixtureHome | Out-Null
$env:HOME = $fixtureHome
$env:USERPROFILE = $fixtureHome

try {
  # ---- A: native install + idempotent re-run --------------------------------
  $dirA = Join-Path $work 'a'
  New-Item -ItemType Directory -Force -Path $dirA | Out-Null
  & pwsh -NoProfile -File $installPs -NoWsl -Dir $dirA -Client agents *> $null
  if (Test-Path (Join-Path $dirA 'wgm/SKILL.md')) { Ok 'A1 native install landed SKILL.md' }
  else { Bad 'A1 expected SKILL.md under the -Dir target' }

  $outA = (& pwsh -NoProfile -File $installPs -NoWsl -Dir $dirA -Client agents 2>&1 | Out-String)
  $rcA = $LASTEXITCODE
  if ($outA -match 'updating existing wgm install') { Ok 'A2 re-run idempotently updates a recognized install (no -Force)' }
  else { Bad 'A2 expected an "updating existing wgm install" line on re-run' }
  if ($rcA -eq 0 -and (HasReviewHandoff $outA)) { Ok 'A3 no-adapter install requires independent review or a blocked handoff' }
  else { Bad 'A3 no-adapter summary lost the independent-review boundary' }

  # ---- B: unrecognized directory is preserved without -Force ----------------
  $dirB = Join-Path $work 'b'
  New-Item -ItemType Directory -Force -Path (Join-Path $dirB 'wgm') | Out-Null
  Set-Content -Path (Join-Path $dirB 'wgm/SKILL.md') -Value 'name: not-wgm'
  Set-Content -Path (Join-Path $dirB 'wgm/sentinel.txt') -Value 'keep'
  $outB = (& pwsh -NoProfile -File $installPs -NoWsl -Dir $dirB -Client agents 2>&1 | Out-String)
  if (($outB -match 'skipping') -and (Test-Path (Join-Path $dirB 'wgm/sentinel.txt'))) { Ok 'B unrecognized directory left intact (skipped) without -Force' }
  else { Bad 'B a non-wgm directory must not be overwritten without -Force' }

  # ---- fake wsl.exe ---------------------------------------------------------
  $binDir = Join-Path $work 'bin'
  New-Item -ItemType Directory -Force -Path $binDir | Out-Null
  $fake = Join-Path $binDir 'wsl.exe'
  $fakeBody = @'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$WSL_FAKE_LOG"
a=("$@"); i=0
[[ "${a[0]:-}" == "-d" ]] && i=2
case "${a[$i]:-}" in
  -l) echo "Ubuntu" ;;
  wslpath) echo "/mnt/c/fake/scripts/install.sh" ;;
  bash) exit 0 ;;
  *) exit 0 ;;
esac
'@
  Set-Content -Path $fake -Value ($fakeBody -replace "`r`n", "`n") -NoNewline
  chmod +x $fake
  $savedPath = $env:PATH
  $savedHome = $env:HOME
  $savedUserProfile = $env:USERPROFILE

  # ---- C: WSL available -> delegate to bash ---------------------------------
  $logC = Join-Path $work 'wslC.log'
  $sandboxC = Join-Path $work 'homeC'
  New-Item -ItemType Directory -Force -Path $sandboxC | Out-Null
  $env:WSL_FAKE_LOG = $logC
  $env:PATH = $binDir + [IO.Path]::PathSeparator + $savedPath
  $env:HOME = $sandboxC
  $env:USERPROFILE = $sandboxC
  try { & pwsh -NoProfile -File $installPs -User -Client agents *> $null }
  finally { $env:PATH = $savedPath; $env:HOME = $savedHome; $env:USERPROFILE = $savedUserProfile }
  $loggedC = if (Test-Path $logC) { Get-Content -Raw $logC } else { '' }
  if ($loggedC -match '(^|\s)bash(\s|$)') { Ok 'C WSL detected -> delegated to the bash installer inside WSL' }
  else { Bad 'C expected a delegated "bash" call recorded by the fake wsl.exe' }

  # ---- D: -NoWsl forces a native install ------------------------------------
  $dirD = Join-Path $work 'd'
  $logD = Join-Path $work 'wslD.log'
  $env:WSL_FAKE_LOG = $logD
  $env:PATH = $binDir + [IO.Path]::PathSeparator + $savedPath
  try { & pwsh -NoProfile -File $installPs -NoWsl -Dir $dirD -Client agents *> $null }
  finally { $env:PATH = $savedPath }
  $loggedD = if (Test-Path $logD) { Get-Content -Raw $logD } else { '' }
  if (($loggedD -notmatch 'bash') -and (Test-Path (Join-Path $dirD 'wgm/SKILL.md'))) { Ok 'D -NoWsl forces a native install (no delegation)' }
  else { Bad 'D -NoWsl should bypass delegation and install natively' }

  # ---- E: bootstrap source-URL resolver picks release assets for tags/latest ----
  # A copied install.ps1 (no SKILL.md sibling) forces bootstrap mode; -DryRun echoes the URL it would
  # fetch without any network, so we can assert the resolver without a live release.
  $bootE = Join-Path $work 'e'
  New-Item -ItemType Directory -Force -Path $bootE | Out-Null
  Copy-Item $installPs (Join-Path $bootE 'install.ps1')
  $bootPs = Join-Path $bootE 'install.ps1'
  $env:WGM_REPO = 'acme/wgm'
  try {
    $env:WGM_REF = 'latest'
    $eLatest = (& pwsh -NoProfile -File $bootPs -NoWsl -Dir (Join-Path $work 'eL') -Client agents -DryRun 2>&1 | Out-String)
    $env:WGM_REF = 'v1.2.3'
    $eTag = (& pwsh -NoProfile -File $bootPs -NoWsl -Dir (Join-Path $work 'eT') -Client agents -DryRun 2>&1 | Out-String)
    $env:WGM_REF = 'main'
    $eMain = (& pwsh -NoProfile -File $bootPs -NoWsl -Dir (Join-Path $work 'eM') -Client agents -DryRun 2>&1 | Out-String)
  }
  finally { $env:WGM_REF = $null; $env:WGM_REPO = $null }
  if (($eLatest -match 'https://github\.com/acme/wgm/releases/latest/download/wgm\.tar\.gz') -and
      ($eTag -match 'https://github\.com/acme/wgm/releases/download/v1\.2\.3/wgm-v1\.2\.3\.tar\.gz') -and
      ($eMain -match 'https://codeload\.github\.com/acme/wgm/zip/main')) {
    Ok 'E source-URL resolver: release asset for latest/tag, codeload source for a branch'
  }
  else { Bad "E resolver picked the wrong URL (latest=$eLatest tag=$eTag main=$eMain)" }
  # ---- F: companion skills install as siblings, and -NoCompanions opts out ----
  $dirF = Join-Path $work 'f'
  New-Item -ItemType Directory -Force -Path $dirF | Out-Null
  & pwsh -NoProfile -File $installPs -NoWsl -Dir $dirF -Client agents -Force *> $null
  if ((Test-Path (Join-Path $dirF 'teach-me/SKILL.md')) -and (Test-Path (Join-Path $dirF 'quiz-me/SKILL.md')) -and (Test-Path (Join-Path $dirF 'rugged/SKILL.md'))) {
    Ok 'F1 companions install as sibling skill dirs next to wgm'
  }
  else { Bad 'F1 expected teach-me/, quiz-me/, and rugged/ beside wgm under the -Dir target' }

  $dirG = Join-Path $work 'g'
  New-Item -ItemType Directory -Force -Path $dirG | Out-Null
  & pwsh -NoProfile -File $installPs -NoWsl -Dir $dirG -Client agents -Force -NoCompanions *> $null
  if ((Test-Path (Join-Path $dirG 'wgm/SKILL.md')) -and
      -not (Test-Path (Join-Path $dirG 'teach-me')) -and
      -not (Test-Path (Join-Path $dirG 'quiz-me')) -and
      -not (Test-Path (Join-Path $dirG 'rugged'))) {
    Ok 'F2 -NoCompanions installs wgm without the companion skills'
  }
  else { Bad 'F2 -NoCompanions still installed companion skills' }

  # -Dir intentionally cannot be uninstalled because it may sit outside a skills/ path. Exercise
  # companion names and the uninstall allow-list through a sandboxed native user-scope install.
  $sandboxF = Join-Path $work 'homeF'
  New-Item -ItemType Directory -Force -Path $sandboxF | Out-Null
  $env:HOME = $sandboxF
  $env:USERPROFILE = $sandboxF
  try {
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client agents -Force *> $null
    $skillsF = Join-Path $sandboxF '.agents/skills'
    $namesMatch =
      ((Get-Content -Raw (Join-Path $skillsF 'teach-me/SKILL.md')) -match '(?m)^name:\s*teach-me\s*$') -and
      ((Get-Content -Raw (Join-Path $skillsF 'quiz-me/SKILL.md')) -match '(?m)^name:\s*quiz-me\s*$') -and
      ((Get-Content -Raw (Join-Path $skillsF 'rugged/SKILL.md')) -match '(?m)^name:\s*rugged\s*$')
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client agents -Uninstall *> $null
    $allRemoved =
      -not (Test-Path (Join-Path $skillsF 'wgm')) -and
      -not (Test-Path (Join-Path $skillsF 'teach-me')) -and
      -not (Test-Path (Join-Path $skillsF 'quiz-me')) -and
      -not (Test-Path (Join-Path $skillsF 'rugged'))
  }
  finally {
    $env:HOME = $savedHome
    $env:USERPROFILE = $savedUserProfile
  }
  if ($namesMatch -and $allRemoved) {
    Ok 'F3 user-scope companions have matching names and uninstall cleanly'
  }
  else { Bad 'F3 expected matching companion names and complete user-scope uninstall' }

  # ---- F4: Otto reads user skills from its own home only ----
  $sandboxOtto = Join-Path $work 'homeOtto'
  New-Item -ItemType Directory -Force -Path (Join-Path $sandboxOtto '.otto') | Out-Null
  $env:HOME = $sandboxOtto
  $env:USERPROFILE = $sandboxOtto
  try {
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client all *> $null
    $skipped = -not (Test-Path (Join-Path $sandboxOtto '.otto/skills'))
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client otto *> $null
    $named = (Test-Path (Join-Path $sandboxOtto '.otto/skills/wgm/SKILL.md')) -and
      -not (Test-Path (Join-Path $sandboxOtto '.otto/agents'))
    $env:OTTO_HOME = Join-Path $work 'ottoMoved'
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client otto *> $null
    $moved = Test-Path (Join-Path $env:OTTO_HOME 'skills/wgm/SKILL.md')
  }
  finally {
    $env:OTTO_HOME = $null
    $env:HOME = $savedHome
    $env:USERPROFILE = $savedUserProfile
  }
  if ($skipped -and $named -and $moved) { Ok 'F4 a native install includes Otto only when named, and OTTO_HOME moves it' }
  else { Bad 'F4 expected Otto only with -Client otto, in ~/.otto/skills or $OTTO_HOME/skills' }

  # ---- G: role-agent adapters land in the host dirs that are actually scanned ----
  # The canonical .github/agents tree used to be copied inside SKILLS_DIR/wgm, where no host looks.
  # These checks pin the real scan paths, the opt-out, and the marker-proved ownership rule.
  $marker = 'wgm-role-agent-adapter'
  $sandboxG = Join-Path $work 'homeG'
  New-Item -ItemType Directory -Force -Path $sandboxG | Out-Null
  $env:HOME = $sandboxG
  $env:USERPROFILE = $sandboxG
  try {
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client all *> $null
    $copilotG = Join-Path $sandboxG '.copilot/agents'
    $claudeG = Join-Path $sandboxG '.claude/agents'
    $g1 =
      (Test-Path (Join-Path $copilotG 'wgm-implementer.agent.md')) -and
      (Test-Path (Join-Path $claudeG 'wgm-implementer.md')) -and
      ((Get-Content -Raw (Join-Path $copilotG 'wgm-implementer.agent.md')) -match '(?m)^name:\s*WGM Implementer\s*$') -and
      ((Get-Content -Raw (Join-Path $claudeG 'wgm-implementer.md')) -match '(?m)^name:\s*wgm-implementer\s*$') -and
      ((Get-Content -Raw (Join-Path $copilotG 'wgm-implementer.agent.md')) -match "$marker host=copilot source=\.github/agents/wgm-implementer\.agent\.md version=\S+") -and
      ((Get-Content -Raw (Join-Path $claudeG 'wgm-implementer.md')) -match "$marker host=claude source=adapters/claude/agents/wgm-implementer\.md version=\S+")
    if ($g1) { Ok 'G1 role adapters land in ~/.copilot/agents and ~/.claude/agents, host-correct and stamped with the ownership marker' }
    else { Bad 'G1 expected stamped host-format role adapters in the user-scope agent dirs' }

    # A host agent directory is shared property: an unrelated agent, and even a foreign file that
    # happens to share a wgm role name, can predate wgm. Seed both BEFORE wgm installs here.
    $sandboxG2 = Join-Path $work 'homeG2'
    $copilotG2 = Join-Path $sandboxG2 '.copilot/agents'
    New-Item -ItemType Directory -Force -Path $copilotG2 | Out-Null
    Set-Content -Path (Join-Path $copilotG2 'my-team.agent.md') -Value "---`nname: My Own Agent`ndescription: not wgm`n---`nkeep me"
    Set-Content -Path (Join-Path $copilotG2 'wgm-validator.agent.md') -Value "---`nname: Someone Elses Validator`ndescription: not wgm`n---`nkeep me too"
    $env:HOME = $sandboxG2
    $env:USERPROFILE = $sandboxG2
    $outG = (& pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot 2>&1 | Out-String)
    # Then edit a file wgm DOES own, keeping its marker in the terminal position: that marker is
    # what makes it refreshable, so the edit goes into the body, above the comment.
    $implG2 = Join-Path $copilotG2 'wgm-implementer.agent.md'
    $linesG2 = @(Get-Content -LiteralPath $implG2)
    $editedG2 = $linesG2[0..($linesG2.Count - 2)] + 'local edit that will be overwritten' + $linesG2[-1]
    Set-Content -LiteralPath $implG2 -Value $editedG2
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot *> $null
    $canonImpl = Get-Content -Raw (Join-Path $root '.github/agents/wgm-implementer.agent.md')
    $installedImpl = Get-Content -Raw (Join-Path $copilotG2 'wgm-implementer.agent.md')
    $receiptG2 = @(Get-Content -LiteralPath (Join-Path $copilotG2 '.wgm-adapters'))
    $g2 =
      ($installedImpl.StartsWith($canonImpl)) -and
      (-not $installedImpl.Contains('local edit that will be overwritten')) -and
      ($installedImpl.Contains($marker)) -and
      ((Get-Content -Raw (Join-Path $copilotG2 'my-team.agent.md')) -match 'keep me') -and
      ((Get-Content -Raw (Join-Path $copilotG2 'wgm-validator.agent.md')) -match 'Someone Elses Validator') -and
      (-not ((Get-Content -Raw (Join-Path $copilotG2 'wgm-validator.agent.md')).Contains($marker))) -and
      ($receiptG2 -notcontains 'wgm-validator.agent.md') -and
      ($outG -match "exists and is not wgm's")
    if ($g2) { Ok 'G2 a re-run refreshes marked adapters and neither clobbers nor claims a foreign name collision' }
    else { Bad 'G2 re-run must refresh only the files wgm stamped as its own' }

    & pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot -Uninstall *> $null
    $g3 =
      -not (Test-Path (Join-Path $copilotG2 'wgm-implementer.agent.md')) -and
      -not (Test-Path (Join-Path $copilotG2 '.wgm-adapters')) -and
      (Test-Path (Join-Path $copilotG2 'my-team.agent.md')) -and
      (Test-Path (Join-Path $copilotG2 'wgm-validator.agent.md')) -and
      (Test-Path $copilotG2 -PathType Container)
    if ($g3) { Ok 'G3 uninstall removes only the marked adapters and leaves the directory intact' }
    else { Bad 'G3 uninstall removed files it did not stamp, or missed its own' }

    $sandboxH = Join-Path $work 'homeH'
    New-Item -ItemType Directory -Force -Path $sandboxH | Out-Null
    $env:HOME = $sandboxH
    $env:USERPROFILE = $sandboxH
    $outH = (& pwsh -NoProfile -File $installPs -NoWsl -User -Client all -NoAgents 2>&1 | Out-String)
    $rcH = $LASTEXITCODE
    $g4 =
      (Test-Path (Join-Path $sandboxH '.copilot/skills/wgm/SKILL.md')) -and
      -not (Test-Path (Join-Path $sandboxH '.copilot/agents')) -and
      -not (Test-Path (Join-Path $sandboxH '.claude/agents'))
    if ($g4) { Ok 'G4 -NoAgents installs the portable skill and no adapters' }
    else { Bad 'G4 -NoAgents still produced adapter directories' }
    if ($rcH -eq 0 -and (HasReviewHandoff $outH)) { Ok 'G4 opting out of adapters does not waive independent review' }
    else { Bad 'G4 -NoAgents summary lost the blocked independent-review handoff' }

    $dryH = (& pwsh -NoProfile -File $installPs -NoWsl -User -Client agents -DryRun 2>&1 | Out-String)
    if ($LASTEXITCODE -eq 0 -and (HasReviewHandoff $dryH)) { Ok 'G4 generic-client dry-run separates review, docs audit, and ruggedness' }
    else { Bad 'G4 dry-run note lost the blocked independent-review handoff' }

    # A receipt that travelled through Windows tooling has CRLF endings and may lose its final
    # newline. That must not strand wgm's own files or endanger anybody else's.
    $sandboxG5 = Join-Path $work 'homeG5'
    $copilotG5 = Join-Path $sandboxG5 '.copilot/agents'
    New-Item -ItemType Directory -Force -Path $copilotG5 | Out-Null
    $env:HOME = $sandboxG5
    $env:USERPROFILE = $sandboxG5
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot *> $null
    Set-Content -Path (Join-Path $copilotG5 'my-team.agent.md') -Value "---`nname: My Own Agent`ndescription: not wgm`n---`nkeep me"
    $receiptG5 = Join-Path $copilotG5 '.wgm-adapters'
    $entries = @(Get-Content -LiteralPath $receiptG5)
    [System.IO.File]::WriteAllText($receiptG5, (($entries -join "`r`n")))   # CRLF, no final newline
    $stampedBefore = @(Get-ChildItem -LiteralPath $copilotG5 -Filter '*.agent.md' -File |
        Where-Object { (Get-Content -Raw -LiteralPath $_.FullName).Contains($marker) }).Count
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot -Uninstall *> $null
    $g5 =
      ($stampedBefore -eq (Get-ChildItem -LiteralPath (Join-Path $root '.github/agents') -Filter '*.agent.md' -File).Count) -and
      (@(Get-ChildItem -LiteralPath $copilotG5 -Filter '*.agent.md' -File).Count -eq 1) -and
      (Test-Path (Join-Path $copilotG5 'my-team.agent.md')) -and
      -not (Test-Path $receiptG5)
    if ($g5) { Ok 'G5 a CRLF receipt with no trailing newline uninstalls exactly wgm stamped files' }
    else { Bad 'G5 CRLF receipt handling removed the wrong set' }

    # Ownership is structural: the marker must be the file's last non-blank line, name THIS host, and
    # name the canonical source for THIS basename. Two hazards are pinned here at once - a foreign
    # file that merely quotes the token in prose, and a Copilot-marked file sitting in the Claude
    # directory, which is what a shared or symlinked agent dir looks like from Claude's side (its
    # *.md filter also matches *.agent.md).
    $sandboxG6 = Join-Path $work 'homeG6'
    $claudeG6 = Join-Path $sandboxG6 '.claude/agents'
    New-Item -ItemType Directory -Force -Path $claudeG6 | Out-Null
    $env:HOME = $sandboxG6
    $env:USERPROFILE = $sandboxG6
    $proseG6 = Join-Path $claudeG6 'wgm-validator.md'
    Set-Content -LiteralPath $proseG6 -Value @(
      '---', 'name: our-validator', 'description: ours, not wgm', '---',
      "For reference, wgm stamps its files with a $marker comment like:",
      "<!-- $marker host=claude source=adapters/claude/agents/wgm-validator.md version=1 -->",
      'This file is ours and ends with this sentence.')
    $proseBeforeG6 = (Get-Content -Raw -LiteralPath $proseG6)
    $outG6 = (& pwsh -NoProfile -File $installPs -NoWsl -User -Client all 2>&1 | Out-String)
    $copilotG6 = Join-Path $sandboxG6 '.copilot/agents'
    Copy-Item -LiteralPath (Join-Path $copilotG6 'wgm-implementer.agent.md') `
      -Destination (Join-Path $claudeG6 'wgm-implementer.agent.md') -Force
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client claude -Uninstall *> $null
    $g6 =
      ($outG6 -match "exists and is not wgm's") -and
      (Test-Path (Join-Path $claudeG6 'wgm-implementer.agent.md')) -and
      (Test-Path $proseG6) -and
      ((Get-Content -Raw -LiteralPath $proseG6) -eq $proseBeforeG6) -and
      (@(Get-ChildItem -LiteralPath $claudeG6 -Filter '*.md' -File |
          Where-Object { -not $_.Name.EndsWith('.agent.md') }).Count -eq 1) -and
      (Test-Path $claudeG6 -PathType Container)
    if ($g6) { Ok 'G6 prose quoting the token is never adopted, and a Copilot-marked file in the Claude dir is never removed by Claude' }
    else { Bad 'G6 cross-host or prose-quoted marker handling claimed a file it did not write' }

    # The receipt is an index; the marker is the authority. Take a file wgm genuinely installed and
    # genuinely listed, remove ONLY its terminal marker - the operator's way of saying "this one is
    # mine now" - and uninstall must walk past it while still taking every file it did stamp.
    # Delete the ownership guard in Uninstall-Agents and this check goes red on the survivor.
    $sandboxG7 = Join-Path $work 'homeG7'
    $copilotG7 = Join-Path $sandboxG7 '.copilot/agents'
    New-Item -ItemType Directory -Force -Path $copilotG7 | Out-Null
    $env:HOME = $sandboxG7
    $env:USERPROFILE = $sandboxG7
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot *> $null
    $receiptG7 = @(Get-Content -LiteralPath (Join-Path $copilotG7 '.wgm-adapters'))
    $disownedG7 = Join-Path $copilotG7 'wgm-validator.agent.md'
    Set-Content -LiteralPath $disownedG7 -Value @(
      @(Get-Content -LiteralPath $disownedG7) | Where-Object { -not $_.Contains($marker) })
    $disownedBeforeG7 = (Get-Content -Raw -LiteralPath $disownedG7)
    $outG7 = (& pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot -Uninstall 2>&1 | Out-String)
    $g7 =
      ($receiptG7 -contains 'wgm-validator.agent.md') -and
      ($receiptG7 -contains 'wgm-implementer.agent.md') -and
      (Test-Path -LiteralPath $disownedG7) -and
      ((Get-Content -Raw -LiteralPath $disownedG7) -eq $disownedBeforeG7) -and
      (-not (Test-Path -LiteralPath (Join-Path $copilotG7 'wgm-implementer.agent.md'))) -and
      (@(Get-ChildItem -LiteralPath $copilotG7 -Filter '*.agent.md' -File).Count -eq 1) -and
      (-not (Test-Path -LiteralPath (Join-Path $copilotG7 '.wgm-adapters'))) -and
      ($outG7 -match "listed but not wgm's")
    if ($g7) { Ok 'G7 uninstall skips a receipt-listed file whose marker was removed, and still removes every file it did stamp' }
    else { Bad 'G7 uninstall deleted a disowned file, or failed to remove the ones it stamped' }

    # A truncated download, an interrupted extract, or a bad ref leaves the canonical directory
    # present and empty. That is an incomplete source, not a source that retired every role, so an
    # install from it must refuse to stale-prune the adapters already on disk - and say why.
    $sandboxG8 = Join-Path $work 'homeG8'
    $copilotG8 = Join-Path $sandboxG8 '.copilot/agents'
    New-Item -ItemType Directory -Force -Path $copilotG8 | Out-Null
    $env:HOME = $sandboxG8
    $env:USERPROFILE = $sandboxG8
    & pwsh -NoProfile -File $installPs -NoWsl -User -Client copilot *> $null
    $installedG8 = @(Get-ChildItem -LiteralPath $copilotG8 -Filter '*.agent.md' -File).Count
    $receiptG8 = (Get-Content -Raw -LiteralPath (Join-Path $copilotG8 '.wgm-adapters'))
    $srcG8 = Join-Path $work 'srcG8'
    New-Item -ItemType Directory -Force -Path $srcG8 | Out-Null
    Get-ChildItem -LiteralPath $root -Force | Where-Object { $_.Name -ne '.git' } |
      ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $srcG8 -Recurse -Force }
    $canonG8 = Join-Path $srcG8 '.github/agents'
    Get-ChildItem -LiteralPath $canonG8 -Filter '*.agent.md' -File | Remove-Item -Force
    $outG8 = (& pwsh -NoProfile -File (Join-Path $srcG8 'scripts/install.ps1') `
        -NoWsl -User -Client copilot 2>&1 | Out-String)
    $g8 =
      (Test-Path -LiteralPath $canonG8 -PathType Container) -and
      ($installedG8 -eq (Get-ChildItem -LiteralPath (Join-Path $root '.github/agents') -Filter '*.agent.md' -File).Count) -and
      (@(Get-ChildItem -LiteralPath $copilotG8 -Filter '*.agent.md' -File).Count -eq $installedG8) -and
      ((Get-Content -Raw -LiteralPath (Join-Path $copilotG8 'wgm-implementer.agent.md')).Contains($marker)) -and
      ((Get-Content -Raw -LiteralPath (Join-Path $copilotG8 '.wgm-adapters')) -eq $receiptG8) -and
      ($outG8 -match 'installing and pruning nothing')
    if ($g8) { Ok 'G8 a source whose canonical dir ships no roles installs and prunes nothing, leaving every marked adapter in place' }
    else { Bad 'G8 an empty role source pruned or rewrote installed adapters' }
  }
  finally {
    $env:HOME = $savedHome
    $env:USERPROFILE = $savedUserProfile
  }

  # ---- H: -Dir names no host, so it guesses no agent path -------------------
  $dirH = Join-Path $work 'h'
  New-Item -ItemType Directory -Force -Path $dirH | Out-Null
  $outH = (& pwsh -NoProfile -File $installPs -NoWsl -Dir $dirH -Client all 2>&1 | Out-String)
  if ((Test-Path (Join-Path $dirH 'wgm/SKILL.md')) -and
      -not (Test-Path (Join-Path $dirH 'agents')) -and
      ($outH -match '-Dir installs the skill only')) {
    Ok 'H -Dir installs the skill only and reports that no host agent path can be guessed'
  }
  else { Bad 'H -Dir should install the skill alone and explain the limit' }
}
finally {
  $env:WSL_FAKE_LOG = $null
  $env:HOME = $originalHome
  $env:USERPROFILE = $originalUserProfile
  Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "ps install tests: $script:pass passed, $script:fail failed"
if ($script:fail -eq 0) { Write-Host 'ps-install: GREEN'; exit 0 } else { Write-Error 'ps-install: RED'; exit 1 }

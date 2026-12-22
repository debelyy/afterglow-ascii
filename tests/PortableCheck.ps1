# Restricted to a fresh GitHub-hosted Windows runner. Never change the desktop.
$ErrorActionPreference='Stop'
if($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or !$env:RUNNER_TEMP){throw 'Requires a disposable GitHub runner.'}
$source=Split-Path $PSScriptRoot
$root=Join-Path $env:RUNNER_TEMP 'Afterglow CI\ACID'
. "$source\Setup.ps1" -Library
Copy-Edition $source $root
& "$root\Afterglow.ps1" Test
$wh=Join-Path $root Windhawk
$studio=Join-Path $root Generated
$cli=Join-Path $wh windhawk-cli.exe
. "$root\scripts\Install.ps1"
# Runner is a server image with an elevated account. Test only the portable payload.
function Assert-CleanHost { if(Get-Process windhawk -ErrorAction Ignore){throw 'Unexpected active engine'} }
Install-PrivateEngine
if(Get-Process windhawk -ErrorAction Ignore){throw 'Installer started Windhawk'}
$versions=@{'windows-11-start-menu-styler'='1.8';'windows-11-taskbar-styler'='1.11.2';'windows-11-file-explorer-styler'='1.7.2'}
foreach($mod in $versions.Keys){
 Write-Host "Checking $mod"
 Run-CLI mod install $mod $versions[$mod] --disabled
}
$mods=@((Run-CLI mod list --json|ConvertFrom-Json).data.mods)
if($mods.Count -ne 3 -or @($mods|Where-Object enabled).Count){throw 'Expected three disabled modules'}
foreach($m in $mods){if($m.version -ne $versions[$m.id]){throw "Unexpected version $($m.id)"}}
foreach($profileFile in Get-ChildItem "$studio\*\*.json"){
 $id=if($profileFile.Name -match '^Bar'){'windows-11-taskbar-styler'}elseif($profileFile.Name -eq 'Explorer.json'){'windows-11-file-explorer-styler'}else{'windows-11-start-menu-styler'}
 Run-CLI mod settings write $id $profileFile.FullName --dry-run --quiet
}
Write-Host 'PASS: signed Windhawk, three disabled mods, profile validation.'

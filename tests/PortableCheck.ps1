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
$checked=0
foreach($profileFile in Get-ChildItem "$studio\*\*.json"){
 $id=if($profileFile.Name -match '^Bar'){'windows-11-taskbar-styler'}elseif($profileFile.Name -eq 'Explorer.json'){'windows-11-file-explorer-styler'}else{'windows-11-start-menu-styler'}
 Run-CLI mod settings write $id $profileFile.FullName --dry-run --quiet
 $checked++
}
if($checked -ne 96){throw "Only validated $checked profiles"}
foreach($pair in @(@('start-menu','OrbitLive'),@('taskbar','BarLive'),@('file-explorer','Explorer'))){
 $id='windows-11-'+$pair[0]+'-styler'
 $file=Join-Path "$studio\Orbit" ($pair[1]+'.json')
 Run-CLI mod settings write $id $file --quiet
 $actual=(Run-CLI mod settings get $id --json|ConvertFrom-Json).data.settings
 foreach($prop in (Get-Content $file -Encoding UTF8 -Raw|ConvertFrom-Json).PSObject.Properties){
  if($actual.($prop.Name) -cne $prop.Value){throw "Readback mismatch $id $($prop.Name)"}
 }
}
Write-Host 'PASS: signed Windhawk, three disabled mods, 96 profiles and three settings round trips.'

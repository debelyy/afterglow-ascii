# Windows PowerShell 5.1. No downloads, no registry writes, no UI.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot
. "$repo\Setup.ps1" -Library
$blocked=$false
try{Test-InstallerFile "$repo\LICENSE"}catch{if($_.Exception.Message -like '*hash mismatch*'){$blocked=$true}else{throw}}
if(!$blocked){throw 'Untrusted installer passed'}
$blocked=$false
try{Copy-Edition $repo $repo}catch{if($_.Exception.Message -like '*already exists*'){$blocked=$true}else{throw}}
if(!$blocked){throw 'Overwrote an existing installation'}
$sandbox=Join-Path $env:TEMP ('ACID test '+[guid]::NewGuid())
& {
 function Assert-CleanHost {}
 function Confirm-QuickInstall {return $false}
 Start-QuickSetup $repo $sandbox
 if(Test-Path -LiteralPath $sandbox){throw 'Cancel created a destination'}
}
$blocked=$false
try{Copy-Edition "$repo\tests" $sandbox}catch{if($_.Exception.Message -like '*Incomplete release*'){$blocked=$true}else{throw}}
if(!$blocked -or (Test-Path -LiteralPath $sandbox)){throw 'Incomplete release was copied'}
& {
 function Assert-CleanHost {}
 function Confirm-QuickInstall {return $true}
 function Start-Process {throw 'Attempted UI launch during test'}
 try{Start-QuickSetup $repo $sandbox;throw 'Accepted nonstandard install root'}catch{
  if($_.Exception.Message -notlike '*Run Setup.cmd from the extracted release*'){throw}
 }
 if(!(Test-Path -LiteralPath "$sandbox\Generated\Orbit\OrbitLive.json")){throw 'Stage did not build profiles'}
 if(Test-Path -LiteralPath "$sandbox\Windhawk"){throw 'Unexpected engine install'}
}
& "$repo\Setup.ps1" -CheckOnly
Write-Host 'PASS: cancellation, incomplete archive, digest, existing files, install root guard and staging.'

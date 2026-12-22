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
& "$repo\Setup.ps1" -CheckOnly
Write-Host 'PASS: rejected wrong digest, protected existing files and validated clean staging.'

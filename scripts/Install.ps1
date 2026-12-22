# Intended for a separate, user-owned Windhawk portable directory.
$engine=Join-Path $wh 'windhawk.exe'
$link=Join-Path ([Environment]::GetFolderPath('Startup')) 'Afterglow ACID Windhawk.lnk'
$record=Join-Path $studio 'installation.json'
function Test-Engine {
 if(!(Test-Path -LiteralPath $cli) -or !(Test-Path -LiteralPath $engine) -or
   !(Select-String -LiteralPath "$wh\windhawk.ini" -Pattern '^\s*Portable\s*=\s*1\s*$' -Quiet)){
  throw 'Expected a separate portable Windhawk with windhawk-cli.exe in the Windhawk folder. See README.'
 }
 foreach ($binary in @($engine,$cli)) {
 $sig=Get-AuthenticodeSignature -LiteralPath $binary
 if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Michael Maltsev'){
  throw 'Cannot verify the signature of the Windhawk application. Check the official package.'
 }
 }
}
function Get-Engine {
 Get-Process -Name windhawk -ErrorAction SilentlyContinue | Where-Object Path -eq $engine
}
function Run-CLI {
 & $cli @args
 if ($LASTEXITCODE) {throw "Windhawk failed ($LASTEXITCODE). Check your CLI and mod versions."}
}
function Save-Install($data) {
 $data | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $record -Encoding UTF8
}
function Read-Install {
 if(!(Test-Path -LiteralPath $record)){throw 'No local installation record. See README.'}
 $data=Get-Content -LiteralPath $record -Raw | ConvertFrom-Json
 if ($data.Root -ne $root) {throw 'Return the folder to its original path before changing the installation.'}
 return $data
}
function Stop-Portable {
 if(Get-Engine){
  $exit=Start-Process -FilePath $engine -ArgumentList '-exit','-wait' -WorkingDirectory $wh -WindowStyle Hidden -PassThru
  if(!$exit.WaitForExit(20000)){throw 'Wait for portable Windhawk to exit and retry.'}
 }
}
function Remove-Edition {
 $data=Read-Install
 if(Get-ManagedJob){Unregister-ScheduledTask -TaskName $taskName -TaskPath '\' -Confirm:$false}
 if(Test-Path -LiteralPath $link) {
  $shortcut=(New-Object -ComObject WScript.Shell).CreateShortcut($link)
  if ($shortcut.TargetPath -eq $engine -and $shortcut.Arguments -eq '-tray-only') {Remove-Item -LiteralPath $link}
 }
 if (Test-Path -LiteralPath $engine) {
  Test-Engine
  Stop-Portable
  $mods=(Run-CLI mod list --json | ConvertFrom-Json).data.mods
  foreach($m in $mods){if ($m.id -in $ids.Values -and $m.enabled){Run-CLI mod disable $m.id}}
 }
 Import-Desktop
 if([Afterglow]::Theme('') -eq 'Afterglow ACID'){
  try {[Afterglow]::Theme($data.Previous)}
  catch {throw 'Please select the previous theme in Windows Personalization, then run Restore again. Your saved settings are in Generated.'}
  if([Afterglow]::Theme('') -eq 'Afterglow ACID'){throw 'Choose the previous Windows theme and retry Restore.'}
 }
 if((Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $dest).Hash -eq $data.ThemeHash){
  Remove-Item -LiteralPath $dest
 }
 $data.Active=$false
 Save-Install $data
 Write-Host 'Afterglow stopped. Keep this folder for reuse, or remove your dedicated portable copy after closing it.'
}
function Install-Edition {
 if($env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -or ![Environment]::Is64BitProcess -or [Environment]::OSVersion.Version.Build -lt 22000) {throw 'Use 64-bit Windows PowerShell on Windows 11.'}
 if ([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {throw 'Please run Install without elevation.'}
 if($QuickSetup){
  if($root -ne (Join-Path $env:LOCALAPPDATA 'Programs\Afterglow-ACID')){throw 'Run Setup.cmd from the extracted release.'}
  . "$root\Setup.ps1" -Library
  if(!(Confirm-QuickInstall)){Write-Host 'Cancelled before download.';return}
  Install-PrivateEngine
 }
 Test-Engine
 if(Get-Process windhawk -ErrorAction SilentlyContinue){throw 'Exit Windhawk first. Use a separate portable copy with no personal mods.'}
 if ((Test-Path -LiteralPath $link) -or (Test-Path -LiteralPath $dest) -or (Get-ManagedJob)) {throw 'Existing theme, link or task found. Restore it first.'}
 $reuse=$false
 if(Test-Path -LiteralPath $record){
  $old=Read-Install
  if ($old.Active){throw 'Installation already recorded. Run Restore first.'}
  $reuse=$true
 }
 $mods=(Run-CLI mod list --json | ConvertFrom-Json).data.mods
 foreach($m in $mods){
  if(!$reuse -or $m.id -notin $ids.Values -or $m.enabled){throw 'Use a dedicated portable Windhawk with no other mods.'}
 }
 Import-Desktop
 $previous=[Afterglow]::Theme('')
 if(!$previous -or $previous -eq 'Afterglow ACID'){throw 'Select and save a different Windows theme first.'}
 Write-Host "Previous theme: $previous"
 Write-Host 'Save any unsaved theme in Personalization first. Install downloads three Windhawk mods, changes the theme, adds one startup shortcut and one scheduled task.'
 if(!$QuickSetup -and (Read-Host 'Type INSTALL to continue') -cne 'INSTALL'){throw 'Cancelled before applying changes.'}
 $data=[pscustomobject]@{Root=$root;Previous=$previous;ThemeHash=(Get-FileHash -LiteralPath "$studio\Afterglow.theme").Hash;Active=$true}
 Save-Install $data
 try {
  $versions=@{'Start'='1.8';'Taskbar'='1.11.2';'Explorer'='1.7.2'}
  foreach($k in $ids.Keys){
   $mod=$ids[$k]
   if($mod -notin @($mods.id)){Run-CLI mod install $mod $versions[$k] --disabled}
  }
  Place-Theme "$studio\Afterglow.theme" $dest
  [Afterglow]::Theme('Afterglow ACID')
  $script:state.Pinned=$false
  $script:state.Rings=$false
  $script:state.Seen=@()
  $script:state.Strip=''
  Set-Palette 'Orbit' ($script:state.Static -or (Test-Power)) $true $true 'Orbit'
  foreach($id in $ids.Values){Run-CLI mod enable $id}
  Start-Process -FilePath $engine -ArgumentList '-tray-only' -WorkingDirectory $wh -WindowStyle Hidden
  Start-Sleep -Seconds 3
  if(!(Get-Engine)){throw 'Windhawk did not start.'}
  $entry=(New-Object -ComObject WScript.Shell).CreateShortcut($link)
  $entry.TargetPath=$engine
  $entry.WorkingDirectory=$wh
  $entry.Arguments='-tray-only'
  $entry.Save()
  Add-JobEntry
  Write-Host 'Afterglow installed. Use Control.cmd to switch scenes.'
 } catch {
  $err=$_
  Write-Warning 'Installation did not finish. Trying to restore the previous setup.'
  try {Remove-Edition} catch {Write-Warning $_}
  throw $err
 }
}

param([ValidateSet('Prepare','Install','Restore','Next','Tick','Switch','Check','Pin','Resume','Shuffle','Popups','Saturn','Test')][string]$Mode='Check',[switch]$QuickSetup)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$themeDir=Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Themes'
$dest=Join-Path $themeDir 'Afterglow-ACID.theme'
$wh=Join-Path $root 'Windhawk'
$cli=Join-Path $wh 'windhawk-cli.exe'
$taskName='Afterglow ACID Shuffle'
$wallDir=Join-Path $root Walls
$statePath=Join-Path $root 'Generated\Selection.json'
$names=@('Orbit','Flare','Helix','Vortex','Quasar','Phase')
$ids=[ordered]@{'Start'='windows-11-start-menu-styler';'Taskbar'='windows-11-taskbar-styler';'Explorer'='windows-11-file-explorer-styler'}
$psExe=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$taskArgs='-NoProfile -NonInteractive -WindowStyle Hidden -File "'+(Join-Path $root 'Afterglow.ps1')+'" Tick'
function Get-ManagedJob {
 $j=Get-ScheduledTask -TaskName $taskName -TaskPath '\' -ErrorAction SilentlyContinue
 if ($j -and ($j.Actions.Execute -ne $psExe -or $j.Actions.Arguments -ne $taskArgs)) {throw 'Another scheduled task owns this name'}
 return $j
}
function Add-JobEntry {
 if(Get-ManagedJob){return}
 $act=New-ScheduledTaskAction -Execute $psExe -Argument $taskArgs -WorkingDirectory $root
 $trig=New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(31) -RepetitionInterval (New-TimeSpan -Minutes 30)
 $who=New-ScheduledTaskPrincipal -UserId ([Security.Principal.WindowsIdentity]::GetCurrent().Name) -LogonType Interactive -RunLevel Limited
 $opt=New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -MultipleInstances IgnoreNew -StartWhenAvailable
 Register-ScheduledTask -TaskName $taskName -Action $act -Trigger $trig -Principal $who -Settings $opt -Description 'Match Afterglow Start, taskbar and Explorer to the Windows wallpaper. Runs once per 30 minutes.' | Out-Null
}
function Place-Theme($src,$target) {
 if(Test-Path -LiteralPath $target){
  if((Get-FileHash $target).Hash -ne (Get-FileHash $src).Hash){throw "Different theme already present: $target"}
 }else{Copy-Item -LiteralPath $src -Destination $target}
}
function Import-Desktop {
 if(!('Afterglow' -as [type])){Add-Type -Path (Join-Path $root 'scripts\Theme.cs')}
}
function Read-Scene {
 $data=Get-ItemPropertyValue 'HKCU:\Control Panel\Desktop' -Name TranscodedImageCache -ErrorAction SilentlyContinue
 if($data -and $data.Length -gt 24){
 $pic=[Text.Encoding]::Unicode.GetString($data,24,$data.Length-24).Split([char]0)[0]
 if($pic -and (Split-Path -Parent $pic) -eq $wallDir){return $pic}
 }
 Import-Desktop
 return [Afterglow]::Wall($false)
}
function Write-Profile($kind,$file) {
 & $cli mod settings write $ids[$kind] $file --quiet | Out-Null
 if ($LASTEXITCODE) {throw "Windhawk refused $kind"}
}
function Test-Power {
 Add-Type -AssemblyName System.Windows.Forms
 return ([System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus -eq 'Offline')
}
$studio=Join-Path $root 'Generated'
$palettes=Get-Content -LiteralPath "$root\Acid\palettes.json" -Raw | ConvertFrom-Json
function Sync-IndicatorColors($palette) {
 $path=Join-Path $root 'tray\Afterglow.ini'
 $lines=@('[Afterglow]',"CPU=$($palette.CPU)","RAM=$($palette.RAM)")
 if (!(Test-Path $path) -or ((Get-Content $path) -join ',') -ne ($lines -join ',')){
   $lines | Set-Content -LiteralPath $path -Encoding Ascii
 }
}
function Initialize-Deck {
 $props=@{Strip=$script:state.Scene;Seen=@();PopupArt=$true;BarKind='';Edition=1;Rings=$false}
 foreach($key in $props.Keys){
  if(!$script:state.PSObject.Properties[$key]){Add-Member -InputObject $script:state -NotePropertyName $key -NotePropertyValue $props[$key]}
 }
}
function Select-Strip($palette,[string]$favorite=''){
 $choices=@($palette.Strips)
 $prev=$script:state.Strip
 $used=@($script:state.Seen)
 $free=@($choices | Where-Object {$_ -notin $used})
 if(!$free.Count){
   $used=@($used | Where-Object {$_ -notin $choices})
   $free=$choices
 }
 $eligible=@($free | Where-Object { $_ -ne $prev })
 if(!$eligible.Count){$eligible=$free}
 if($favorite -and $favorite -in $eligible){$picked=$favorite}
 else{$picked=$eligible | Get-Random}
 $script:state.Seen=@($used)+@($picked)
 return $picked
}
function Set-Palette($scene,[bool]$still,[bool]$force,[bool]$rotate,[string]$favorite=''){
 if ($scene -notin $names){throw 'Unknown palette'}
 $palette=$palettes | Where-Object Name -eq $scene
 $dir=Join-Path $studio $scene
 $style=if($still){'Still'}else{'Live'}
 $bar=if(!$script:state.PopupArt){'Plain'}else{$style}
 $strip=$script:state.Strip
 if($script:state.Rings){$strip=$scene+'-Saturn'}
 elseif ($rotate -or $strip -notin $palette.Strips){
    $strip=Select-Strip $palette $favorite
 }
 $force=$force -or $script:state.Edition -ne 3
 $startFile="$dir\$strip$style.json"; $barFile="$dir\Bar$bar.json"
 foreach($file in @($startFile,$barFile,"$dir\Explorer.json")){if(!(Test-Path -LiteralPath $file)){throw "Missing $file"}}
 if ($force -or $strip -ne $script:state.Strip -or $still -ne $script:state.Still) {Write-Profile Start $startFile}
 if ($force -or $scene -ne $script:state.Scene -or $bar -ne $script:state.BarKind) {Write-Profile Taskbar $barFile}
 if ($force -or $scene -ne $script:state.Scene) {Write-Profile Explorer "$dir\Explorer.json"}
 Sync-IndicatorColors $palette
 $script:state.Edition=3
 $script:state.Scene=$scene
 $script:state.Strip=$strip
 $script:state.Still=$still
 $script:state.BarKind=$bar
 $script:state.Last=(Get-Date).ToString('s')
 $script:state | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $statePath -Encoding UTF8
 Write-Output "Afterglow $scene / $strip / $style / Popups $bar"
}
. "$root\scripts\Prepare.ps1"
. "$root\scripts\Install.ps1"
$lock=New-Object System.Threading.Mutex($false,'Local\AfterglowACIDProfileRotate1')
try {
 try{$entered=$lock.WaitOne(12000)}catch [System.Threading.AbandonedMutexException]{$entered=$true}
 if(!$entered){throw 'Afterglow is already switching themes'}
 $script:state=[pscustomobject]@{Scene='';Last='';Static=$false;Still=$false;Pinned=$false}
 if(Test-Path $statePath){$script:state=Get-Content $statePath -Raw | ConvertFrom-Json}
 Initialize-Deck
 if($Mode -in 'Install','Prepare','Test'){Build-LocalFiles}
 if($Mode -eq 'Prepare'){return}
 if($Mode -eq 'Test'){. "$root\tests\Verify.ps1";return}
 if($Mode -eq 'Install'){Install-Edition;return}
 if($Mode -eq 'Restore'){Remove-Edition;return}
 if ($Mode -eq 'Check'){
  Import-Desktop
  [Afterglow]::Theme('')
  [Afterglow]::Wall($false)
  [Afterglow]::Info()
  $script:state
  if(Get-ManagedJob){Get-ScheduledTaskInfo -TaskName $taskName | Select-Object NextRunTime,LastRunTime,LastTaskResult}
  if(Test-Path -LiteralPath $cli){& $cli mod list}
  return
 }
 $info=Read-Install
 if(!$info.Active){throw 'Run Install first.'}
 $pic=Read-Scene
 if(!$pic -or (Split-Path -Parent $pic) -ne $wallDir) {
  if ($Mode -eq 'Tick') {return}
  throw 'Afterglow wallpaper inactive'
 }
 if($Mode -eq 'Tick' -and $script:state.Pinned){
  $still=$script:state.Static -or (Test-Power)
  if($still -ne $script:state.Still){Set-Palette $script:state.Scene $still $false $false}
  return
 }
 if($Mode -eq 'Next'){Import-Desktop; $pic=[Afterglow]::Wall($true)}
 $n=[int][IO.Path]::GetFileNameWithoutExtension($pic)
 if($n -lt 1 -or $n -gt 30){throw 'Unknown wallpaper'}
 $scene=$names[($n-1)%$names.Count]
 $favorite=''
 $rotate=$Mode -in 'Tick','Next','Shuffle','Resume'
 if($Mode -in 'Tick','Next','Shuffle' -and ($scene -eq $script:state.Scene -or $Mode -eq 'Shuffle')){
  $scene=$names | Where-Object {$_ -ne $script:state.Scene} | Get-Random
 }
 if($Mode -eq 'Switch'){$script:state.Static=!$script:state.Static}
 if($Mode -eq 'Saturn'){$script:state.Rings=!$script:state.Rings}
 if($Mode -eq 'Popups'){$script:state.PopupArt=!$script:state.PopupArt}
 if($Mode -eq 'Pin'){$script:state.Pinned=$true}
 if($Mode -eq 'Resume'){$script:state.Pinned=$false}
 if(!$rotate){$scene=$script:state.Scene}
 $still=$script:state.Static -or (Test-Power)
 Set-Palette $scene $still $false $rotate $favorite
} finally {if($entered){$lock.ReleaseMutex()};$lock.Dispose()}

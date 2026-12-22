param([switch]$Library,[switch]$CheckOnly)
$ErrorActionPreference='Stop'
function Assert-CleanHost {
 if(![Environment]::Is64BitProcess -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -or [Environment]::OSVersion.Version.Build -lt 22000){throw 'Requires Windows 11 x64.'}
 if(([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Use a normal, non-elevated Windows account.'}
 if((Get-Process windhawk -ErrorAction SilentlyContinue) -or (Test-Path "$env:ProgramFiles\Windhawk\windhawk.exe") -or (Test-Path "$env:LOCALAPPDATA\Programs\Windhawk*\windhawk.exe")){
  throw 'Existing Windhawk detected. Keep it running and use the manual instructions in README.md.'
 }
 if((Test-Path "$env:LOCALAPPDATA\Microsoft\Windows\Themes\Afterglow-ACID.theme") -or (Test-Path (Join-Path ([Environment]::GetFolderPath('Startup')) 'Afterglow ACID Windhawk.lnk')) -or (Get-ScheduledTask -TaskName 'Afterglow ACID Shuffle' -ErrorAction SilentlyContinue)){throw 'An installation already exists. Use Control.cmd or Restore.cmd in the original installation.'}
}
function Confirm-QuickInstall {
 Assert-CleanHost
 Import-Desktop
 $theme=[Afterglow]::Theme('')
 if(!$theme -or $theme -eq 'Afterglow ACID'){throw 'Save your current theme in Windows Settings first.'}
 Add-Type -AssemblyName System.Windows.Forms
 $message=@"
Install Afterglow ACID for this account?

Your current theme is $theme. Save it under a unique name in Settings before continuing so Restore can find it.

Download portable Windhawk 2.0 beta 1 and three shell styling mods. Apply the theme, start Windhawk at sign-in and rotate scenes every 30 minutes. Windhawk runs in the background.

Restore.cmd in $root reverses the installation.
"@
 return [Windows.Forms.MessageBox]::Show($message,'Afterglow / ACID','YesNo','Question','Button2') -eq 'Yes'
}
function Test-InstallerFile($file){
 $hash='c1b437e0a4684966aafa19a61f74994d069f72d602df273d7ebf7b6bc0fce4f4'
 if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $hash){throw 'Installer hash mismatch. No installer was started.'}
 $sig=Get-AuthenticodeSignature -LiteralPath $file
 if($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Michael Maltsev'){throw 'Windhawk signature verification failed.'}
}
function Install-PrivateEngine {
 if(Test-Path -LiteralPath $wh){throw 'Dedicated Windhawk directory already exists. Check README.md before retrying.'}
 $url='https://github.com/ramensoftware/windhawk/releases/download/2.0.0-beta.1/windhawk_setup.exe'
 $file=Join-Path $env:TEMP ('afterglow-'+[guid]::NewGuid()+'.exe')
 $ProgressPreference='SilentlyContinue'
 try{
  Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $file
  Test-InstallerFile $file
  Assert-CleanHost
  $p=Start-Process -FilePath $file -ArgumentList "/S /PORTABLE /LANG=1033 /D=$wh" -Wait -PassThru
  if($p.ExitCode){throw "Windhawk setup error $($p.ExitCode)"}
 }finally{if(Test-Path -LiteralPath $file){Remove-Item -LiteralPath $file}}
 Test-Engine
}
function Copy-Edition($source,$folder){
 if(Test-Path -LiteralPath $folder){throw "Destination already exists: $folder. No files replaced."}
 $files=@('Afterglow.ps1','Setup.ps1','Setup.cmd','Control.cmd','Restore.cmd','Install.cmd','Test.cmd','Prepare.cmd','LICENSE','README.md','README.ru.md')
 foreach($sub in 'scripts','Acid','Walls','profiles','tests'){
  foreach($item in Get-ChildItem -LiteralPath "$source\$sub" -Recurse -File){
   if($item.Extension -in '.json','.ps1','.in','.cs','.gif','.png'){$files+=$item.FullName.Substring($source.Length+1)}
  }
 }
 [void](New-Item -ItemType Directory -Path $folder -ErrorAction Stop)
 foreach($f in $files){
  $dest=Join-Path $folder $f
  [void][IO.Directory]::CreateDirectory((Split-Path -LiteralPath $dest))
  [IO.File]::Copy((Join-Path $source $f),$dest,$false)
 }
 [void][IO.Directory]::CreateDirectory("$folder\tray")
 [void][IO.Directory]::CreateDirectory("$folder\Generated")
}
if($Library){return}
if(!$CheckOnly){Assert-CleanHost}
$folder=if($CheckOnly){Join-Path $env:TEMP ('Afterglow test '+[guid]::NewGuid())}else{Join-Path $env:LOCALAPPDATA 'Programs\Afterglow-ACID'}
if($CheckOnly -or $PSScriptRoot -ne $folder){
 Copy-Edition $PSScriptRoot $folder
}elseif((Test-Path "$folder\Generated\installation.json") -or (Test-Path "$folder\Windhawk")){
 throw 'Setup files already exist. Use the existing Control.cmd, Restore.cmd or manual Install.cmd.'
}
& "$folder\Afterglow.ps1" Test
if($CheckOnly){Write-Host "Validated in $folder";return}
& "$folder\Afterglow.ps1" Install -QuickSetup
if(Test-Path "$folder\Generated\installation.json"){Start-Process explorer.exe -ArgumentList ('"'+$folder+'"')}
else{Write-Host "Staged only. Files are in $folder"}

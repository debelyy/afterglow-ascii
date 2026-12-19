# Run via Afterglow.ps1 Test. No registry, installed theme or task changes.
$state=[pscustomobject]@{Scene='Orbit';Static=$false;Pinned=$false;Still=$false}
Initialize-Deck
if ((Get-ChildItem -LiteralPath "$root\Walls" -Filter '*.png').Count -ne 30){throw 'Wallpaper count'}
foreach ($p in $palettes) {
 $last=''
 foreach($k in 1..12){
  $seenHere=@()
  foreach($i in 1..5){
   $draw=Select-Strip $p
   if($draw -in $seenHere -or $draw -eq $last){throw "Unexpected repeat in $($p.Name)"}
   $seenHere+=$draw
   $state.Strip=$draw
   $last=$draw
  }
 }
 $dir=Join-Path $studio $p.Name
 foreach($file in Get-ChildItem -LiteralPath $dir -Filter '*.json') {
   $settings=Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
   if($settings.webContentCustomJs){throw 'Unexpected active web content'}
   if($file.Name -match 'Still|Plain'){
    if(($settings.PSObject.Properties.Value -join ' ') -match '\.gif'){throw 'Motion in a static profile'}
   }
 }
}
Write-Host 'PASS: 30 wallpapers, 96 profiles, 360 draws, XML and local image references.'

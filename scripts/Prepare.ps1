# Local rendering of template paths. No Windows settings are changed here.
function Build-LocalFiles {
 $utf8 = New-Object Text.UTF8Encoding($false)
 $media = ([Uri](Join-Path $root 'Acid\Art')).AbsoluteUri.TrimEnd('/').Replace('&','%26')
 if ($media -notlike 'file:///*') {throw 'Use a local folder, not a network share.'}
 foreach ($i in 1..30) {
  $wall = Join-Path $wallDir ('{0:D2}.png' -f $i)
  if (!(Test-Path -LiteralPath $wall -PathType Leaf)) {throw "Missing $wall"}
 }
 $count = 0
 foreach ($p in $palettes) {
  if ($p.Name -notin $names -or $p.Strips.Count -ne 5) {throw 'Unexpected palette'}
  $dir = Join-Path $studio $p.Name
  [void][IO.Directory]::CreateDirectory($dir)
  $templates = Get-ChildItem -LiteralPath (Join-Path "$root\profiles" $p.Name) -Filter '*.json' -File
  if ($templates.Count -ne 16) {throw "Incomplete profile for $($p.Name)"}
  foreach ($t in $templates) {
   $json = [IO.File]::ReadAllText($t.FullName).Replace('__ART__',$media)
   $data = $json | ConvertFrom-Json
   if (!$data.PSObject.Properties['controlStyles[0].target']) {throw "Invalid JSON profile $t"}
   foreach ($v in $data.PSObject.Properties.Value) {
    if ($v -is [string] -and $v.Contains(':=<')) {
     [xml]$xml = $v.Substring($v.IndexOf(':=<')+2)
     if ($xml.DocumentElement.Name -eq 'ImageBrush') {
      $src = [uri]$xml.DocumentElement.GetAttribute('ImageSource')
      if (!$src.IsFile -or !$src.AbsoluteUri.StartsWith($media+'/') -or !(Test-Path -LiteralPath $src.LocalPath -PathType Leaf)) {
       throw "Missing or nonlocal image in $t"
      }
     }
    }
   }
   [IO.File]::WriteAllText((Join-Path $dir $t.Name),$json,$utf8)
   $count++
  }
 }
 if($count -ne 96){throw 'Expected 96 profiles'}
 $theme = [IO.File]::ReadAllText("$root\scripts\Afterglow.theme.in").Replace('__WALLS__',$wallDir)
 [IO.File]::WriteAllText("$studio\Afterglow.theme",$theme.Replace([string][char]13,'').Replace([string][char]10,[Environment]::NewLine),[Text.Encoding]::Unicode)
 Write-Host "Prepared $count profiles in $studio"
}

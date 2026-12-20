# Headless single-file .mod release builder using NWN2:EE ModPacker.exe
# Stages only NWN2 module resources (excluding .git, docs, tools, Autosave, markdown),
# packs dist\Fighting Arena v<VERSION>.mod, and verifies the resulting ERF archive.
$ErrorActionPreference = "Stop"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$nwn2 = "C:\Program Files (x86)\Steam\steamapps\common\NWN2 Enhanced Edition"
$modDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ver = (Get-Content (Join-Path $modDir "VERSION") -Raw).Trim()

$distDir = Join-Path $modDir "dist"
New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$outMod = Join-Path $distDir "Fighting Arena v$ver.mod"
if (Test-Path $outMod) { Remove-Item $outMod -Force }

$stage = Join-Path $env:TEMP ("nwn2_stage_fa_" + [System.Guid]::NewGuid().ToString("N").Substring(0,8))
New-Item -ItemType Directory -Force -Path $stage | Out-Null

try {
    $validExts = @(".are",".git",".gic",".trn",".trx",".dlg",".ncs",".nss",".uti",".utc",".utp",".utd",".utt",".ute",".utm",".utw",".ifo",".jrl",".fac",".xml",".mdb",".2da",".tlk")
    $files = Get-ChildItem $modDir -File | Where-Object { $validExts -contains $_.Extension.ToLower() }
    foreach ($f in $files) {
        Copy-Item $f.FullName (Join-Path $stage $f.Name)
    }

    & "$nwn2\ModPacker.exe" $outMod $stage | Out-Null
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $outMod)) {
        throw "ModPacker.exe failed (exit=$LASTEXITCODE)"
    }

    # Verify ERF header & resource count directly from packed .mod
    $fs = [System.IO.File]::OpenRead($outMod)
    $br = New-Object System.IO.BinaryReader($fs)
    $sig = -join ($br.ReadChars(8))
    $null = $br.ReadUInt32() # lang count
    $null = $br.ReadUInt32() # localized string size
    $entryCount = $br.ReadUInt32()
    $br.Close(); $fs.Close()

    if (-not $sig.StartsWith("MOD ") -and -not $sig.StartsWith("ERF ")) {
        throw "Invalid packed module header: '$sig'"
    }
    if ($entryCount -ne $files.Count) {
        throw "Packed entry count mismatch: got $entryCount, expected $($files.Count)"
    }

    $sizeMB = (Get-Item $outMod).Length / 1MB
    $sw.Stop()
    Write-Output ("PACK PASS: '{0}' | Header='{1}' | Entries={2}/{3} | Size={4:N2} MB | Time={5} ms" -f (Split-Path $outMod -Leaf), $sig.Trim(), $entryCount, $files.Count, $sizeMB, $sw.ElapsedMilliseconds)
}
finally {
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue }
}

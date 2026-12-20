param(
    [switch]$Compile,
    [switch]$Pack
)
$ErrorActionPreference = "Stop"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$nwn2 = "C:\Program Files (x86)\Steam\steamapps\common\NWN2 Enhanced Edition"
$modDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

[System.Reflection.Assembly]::LoadFrom("$nwn2\OEIShared64.dll") | Out-Null
[System.Reflection.Assembly]::LoadFrom("$nwn2\NWN2Toolset64.dll") | Out-Null
[System.Reflection.Assembly]::LoadFrom("$nwn2\managednwscript64.dll") | Out-Null

$failures = New-Object System.Collections.ArrayList
$warnings = New-Object System.Collections.ArrayList
$checksPassed = 0

function Assert-Check {
    param([bool]$Cond, [string]$Msg)
    if ($Cond) { $script:checksPassed++ }
    else { $script:failures.Add($Msg) | Out-Null }
}

# 1. Compile all .nss scripts (if -Compile) or verify all have up-to-date .NCS
$compileMs = 0
$compiledCount = 0
$scripts = Get-ChildItem $modDir -Filter "*.nss" | Where-Object { $_.BaseName -notin @("arena_inc", "arena_items") } | Sort-Object Name
if ($Compile) {
    $csw = [System.Diagnostics.Stopwatch]::StartNew()
    Push-Location $nwn2
    $rm = New-Object NWN2Toolset.NWN2.IO.NWN2ResourceManager
    $rm.AddRepository((New-Object OEIShared.IO.ZIPResourceRepository("$nwn2\Data\scripts.zip")))
    $rm.AddRepository((New-Object OEIShared.IO.ZIPResourceRepository("$nwn2\Data\scripts_x1.zip")))
    $rm.AddRepository((New-Object OEIShared.IO.ZIPResourceRepository("$nwn2\Data\scripts_x2.zip")))
    $rm.AddRepository((New-Object OEIShared.IO.DirectoryResourceRepository($modDir)))
    $compiler = New-Object ManagedNWScript.ManagedScriptCompiler
    foreach ($s in $scripts) {
        $res = $compiler.CompileFile($s.BaseName, $modDir)
        if ([string]::IsNullOrWhiteSpace($res)) { $compiledCount++ }
        else { $failures.Add("COMPILE FAIL $($s.Name): $res") | Out-Null }
    }
    $compiler.Dispose()
    Pop-Location
    $csw.Stop()
    $compileMs = $csw.ElapsedMilliseconds
    Assert-Check ($compiledCount -eq $scripts.Count) "Compiled $compiledCount/$($scripts.Count)"
} else {
    foreach ($s in $scripts) {
        $ncs = Join-Path $modDir ($s.BaseName + ".NCS")
        Assert-Check (Test-Path $ncs) "Missing .NCS for $($s.Name)"
        if (Test-Path $ncs) { $compiledCount++ }
    }
}

# 2. GFF Binary Integrity across all module GFF files
$gffExts = @(".dlg", ".git", ".are", ".ifo", ".fac", ".uti", ".jrl", ".gic")
$gffFiles = Get-ChildItem $modDir -File | Where-Object { $gffExts -contains $_.Extension.ToLower() }
$gffOk = 0
foreach ($gf in $gffFiles) {
    try {
        $null = New-Object OEIShared.IO.GFF.GFFFile($gf.FullName)
        $gffOk++
    } catch {
        $failures.Add("CORRUPT GFF $($gf.Name): $($_.Exception.Message)") | Out-Null
    }
}
Assert-Check ($gffOk -eq $gffFiles.Count) "GFF integrity $gffOk/$($gffFiles.Count)"

# 3. Cross-reference: every .dlg ScriptList script exists as .NCS in module
$ncsSet = @{}
Get-ChildItem $modDir -Filter "*.ncs" | ForEach-Object { $ncsSet[$_.BaseName.ToLower()] = $true }
$dlgFiles = Get-ChildItem $modDir -Filter "*.dlg"
$dlgScriptRefs = 0
foreach ($df in $dlgFiles) {
    $dg = New-Object OEIShared.IO.GFF.GFFFile($df.FullName)
    foreach ($listName in @("EntryList", "ReplyList")) {
        foreach ($node in $dg.TopLevelStruct[$listName].ValueList.StructList) {
            if ($node.Contains("ScriptList")) {
                foreach ($sc in $node["ScriptList"].ValueList.StructList) {
                    $sn = $sc["Script"].ValueCResRef.Value.ToLower()
                    if ($sn -ne "") {
                        $dlgScriptRefs++
                        Assert-Check ($ncsSet.ContainsKey($sn)) "DLG $($df.Name) references missing script '$sn'"
                    }
                }
            }
        }
    }
}

# 4. Cross-reference: area1.GIT placeables (OnUsed, ARENA_DLG) and PlacedFXList SEFs
$git = New-Object OEIShared.IO.GFF.GFFFile("$modDir\area1.GIT")
$plcs = $git.TopLevelStruct["Placeable List"].ValueList.StructList
$lights = $git.TopLevelStruct["LightList"].ValueList.StructList
$pfx = $git.TopLevelStruct["PlacedFXList"].ValueList.StructList
$dlgSet = @{}
$dlgFiles | ForEach-Object { $dlgSet[$_.BaseName.ToLower()] = $true }

$stationCount = 0
foreach ($p in $plcs) {
    $ou = $p["OnUsed"].ValueCResRef.Value.ToLower()
    if ($ou -ne "") {
        $stationCount++
        Assert-Check ($ncsSet.ContainsKey($ou)) "Placeable $($p['Tag'].ValueCExoString.Value) OnUsed missing script '$ou'"
    }
    foreach ($v in $p["VarTable"].ValueList.StructList) {
        if ($v["Name"].ValueCExoString.Value -eq "ARENA_DLG") {
            $dn = $v["Value"].ValueCExoString.Value.ToLower()
            Assert-Check ($dlgSet.ContainsKey($dn)) "Placeable $($p['Tag'].ValueCExoString.Value) ARENA_DLG missing '$dn.dlg'"
        }
    }
}

# 5. Verify PlacedFX SEFs exist in NWN2 Data\nwn2_vfx*.zip
Add-Type -AssemblyName System.IO.Compression.FileSystem
$sefSet = @{}
Get-ChildItem "$nwn2\Data" -Filter "*vfx*.zip" | ForEach-Object {
    $z = [System.IO.Compression.ZipFile]::OpenRead($_.FullName)
    foreach ($e in $z.Entries) {
        if ($e.Name.ToLower().EndsWith(".sef")) {
            $sefSet[$e.Name.Substring(0, $e.Name.Length - 4).ToLower()] = $true
        }
    }
    $z.Dispose()
}
foreach ($fx in $pfx) {
    $ef = $fx["Effect"].ValueCResRef.Value.ToLower()
    Assert-Check ($sefSet.ContainsKey($ef)) "PlacedFX missing SEF '$ef'"
}

# 6. Verify all creature resrefs in arena_inc/boss/ladder/onenter exist in NWN2 Data\templates*.zip
$utcSet = @{}
Get-ChildItem "$nwn2\Data" -Filter "*template*.zip" | ForEach-Object {
    $z = [System.IO.Compression.ZipFile]::OpenRead($_.FullName)
    foreach ($e in $z.Entries) {
        if ($e.Name.ToLower().EndsWith(".utc")) {
            $utcSet[$e.Name.Substring(0, $e.Name.Length - 4).ToLower()] = $true
        }
    }
    $z.Dispose()
}
$checkedUtcs = 0
foreach ($sf in @("arena_inc.nss", "arena_boss.nss", "arena_gauntlet.nss", "arena_ladder.nss", "arena_onenter.nss")) {
    $txt = Get-Content (Join-Path $modDir $sf) -Raw
    $ms = [regex]::Matches($txt, '"(c_[a-z0-9_]+|n_[a-z0-9_]+)"')
    foreach ($m in $ms) {
        $rr = $m.Groups[1].Value.ToLower()
        $checkedUtcs++
        Assert-Check ($utcSet.ContainsKey($rr)) "Script $sf references missing creature resref '$rr'"
    }
}

# 7. Verify repute.FAC neutral audience invariant (Commoner=2 <-> 0,1,3,4 == 50)
$fac = New-Object OEIShared.IO.GFF.GFFFile("$modDir\repute.FAC")
foreach ($rep in $fac.TopLevelStruct["RepList"].ValueList.StructList) {
    $id1 = [int]$rep["FactionID1"].ValueDword
    $id2 = [int]$rep["FactionID2"].ValueDword
    $val = [int]$rep["FactionRep"].ValueDword
    if (($id1 -eq 2 -or $id2 -eq 2) -and $id1 -ne $id2) {
        Assert-Check ($val -eq 50) "repute.FAC Commoner ($id1->$id2) is $val, expected 50"
    }
}

# 8. Check for unreferenced/stale scripts & docs drift
$referencedScripts = @{}
foreach ($df in $dlgFiles) {
    $dg = New-Object OEIShared.IO.GFF.GFFFile($df.FullName)
    foreach ($ln in @("EntryList", "ReplyList")) {
        foreach ($node in $dg.TopLevelStruct[$ln].ValueList.StructList) {
            if ($node.Contains("ScriptList")) {
                foreach ($sc in $node["ScriptList"].ValueList.StructList) {
                    $referencedScripts[$sc["Script"].ValueCResRef.Value.ToLower()] = $true
                }
            }
        }
    }
}
foreach ($p in $plcs) {
    foreach ($ev in @("OnUsed","OnHeartbeat","OnDamaged","OnDeath","OnOpen","OnClosed","OnLeftClick")) {
        if ($p.Contains($ev)) {
            $v = $p[$ev].ValueCResRef.Value.ToLower()
            if ($v -ne "") { $referencedScripts[$v] = $true }
        }
    }
}
$area1 = New-Object OEIShared.IO.GFF.GFFFile("$modDir\area1.ARE")
foreach ($ev in @("OnEnter","OnExit","OnHeartbeat","OnUserDefined")) {
    if ($area1.TopLevelStruct.Contains($ev)) {
        $v = $area1.TopLevelStruct[$ev].ValueCResRef.Value.ToLower()
        if ($v -ne "") { $referencedScripts[$v] = $true }
    }
}
# Also check module.IFO event hooks so Mod_OnUnAqreItem etc. are counted as referenced
$ifo = New-Object OEIShared.IO.GFF.GFFFile("$modDir\module.IFO")
foreach ($ev in @("Mod_OnHeartbeat","Mod_OnModLoad","Mod_OnModStart","Mod_OnClientEntr","Mod_OnClientLeav","Mod_OnActvtItem","Mod_OnAcquirItem","Mod_OnUnAqreItem","Mod_OnPlrDeath","Mod_OnPlrDying","Mod_OnSpawnBtnDn","Mod_OnPlrRest","Mod_OnUsrDefined","Mod_OnPlrLvlUp","Mod_OnPlrChat")) {
    if ($ifo.TopLevelStruct.Contains($ev)) {
        $v = $ifo.TopLevelStruct[$ev].ValueCResRef.Value.ToLower()
        if ($v -ne "") { $referencedScripts[$v] = $true }
    }
}

# Static safety invariants on critical scripts
$csTxt = Get-Content (Join-Path $modDir "arena_clearsand.nss") -Raw
Assert-Check ($csTxt -match "ArenaRemoveTrialEffects") "arena_clearsand.nss must remove trial effects"
$betTxt = Get-Content (Join-Path $modDir "arena_bet.nss") -Raw
Assert-Check ($betTxt -match "if \(nAmt < 0\)") "arena_bet.nss must guard negative wagers"
Assert-Check ($betTxt -notmatch "ARENA_BUSY""\) && nOld > 0") "arena_bet.nss must block all mid-fight wagers"
$fjTxt = Get-Content (Join-Path $modDir "arena_firejet.nss") -Raw
Assert-Check ($fjTxt -match "ARENA_PARTY_HD") "arena_firejet.nss must scale damage with party level"
$duelTxt = Get-Content (Join-Path $modDir "arena_duel.nss") -Raw
Assert-Check ($duelTxt -match "GetArea\(oA\) != oArea \|\| GetIsDead\(oA\)") "arena_duel.nss must clear stale challengers"
Assert-Check ($duelTxt -match "if \(!GetLocalInt\(oArea, ""ARENA_BUSY""\)\)") "arena_duel.nss ArenaDuelTick must respect ARENA_BUSY"
$disTxt = Get-Content (Join-Path $modDir "arena_dismiss.nss") -Raw
Assert-Check ($disTxt -match 'if \(GetTag\(oAlly\) == "ARENA_ALLY"\)') "arena_dismiss.nss must only dismiss ARENA_ALLY henchmen"
$dumTxt = Get-Content (Join-Path $modDir "arena_dummy.nss") -Raw
Assert-Check ($dumTxt -match "SetCampaignInt\(ARENA_DB") "arena_dummy.nss must persist personal best in ARENA_DB"
$parTxt = Get-Content (Join-Path $modDir "arena_parity.nss") -Raw
Assert-Check ($parTxt -match "ARENA_BUSY") "arena_parity.nss must block mid-fight gear swaps"
$sgTxt = Get-Content (Join-Path $modDir "arena_stripgear.nss") -Raw
Assert-Check ($sgTxt -match "ARENA_BUSY") "arena_stripgear.nss must block mid-fight gear stripping"
$rmTxt = Get-Content (Join-Path $modDir "README.md") -Raw
foreach ($kw in @("Scales of Fairness", "REMATCH", "5-Minute", "verify_module.ps1")) {
    Assert-Check ($rmTxt -match [regex]::Escape($kw)) "README.md missing mention of '$kw'"
}
# Single-source-of-truth Version QC across VERSION, arena_inc.nss, and README.md
$verPath = Join-Path $modDir "VERSION"
Assert-Check (Test-Path $verPath) "Missing VERSION file"
$ver = if (Test-Path $verPath) { (Get-Content $verPath -Raw).Trim() } else { "" }
$incTxt = Get-Content (Join-Path $modDir "arena_inc.nss") -Raw
Assert-Check ($incTxt -match ('const string ARENA_VERSION = "' + [regex]::Escape($ver) + '";')) "arena_inc.nss ARENA_VERSION does not match VERSION ($ver)"
Assert-Check ($rmTxt -match ("v" + [regex]::Escape($ver))) "README.md does not display version v$ver"
$planPath = Join-Path $modDir "docs\arena_planner.html"
Assert-Check (Test-Path $planPath) "Missing docs/arena_planner.html companion tool"
if (Test-Path $planPath) {
    $planTxt = Get-Content $planPath -Raw
    Assert-Check ($planTxt -match ("v" + [regex]::Escape($ver))) "docs/arena_planner.html does not match VERSION v$ver"
}
Assert-Check ($incTxt -match "ArenaClearFoesIfFight") "arena_inc.nss must guard delayed ArenaClearFoes against quick-rematch races"

if ($Pack) {
    & (Join-Path $PSScriptRoot "pack_mod.ps1")
    Assert-Check ($LASTEXITCODE -eq 0) "pack_mod.ps1 failed"
}

# Also check arena_main.GIT placeables + ExecuteScript/SetEventHandler calls in .nss
$amGit = New-Object OEIShared.IO.GFF.GFFFile("$modDir\arena_main.GIT")
foreach ($p in $amGit.TopLevelStruct["Placeable List"].ValueList.StructList) {
    foreach ($ev in @("OnUsed","OnHeartbeat","OnDamaged","OnDeath")) {
        if ($p.Contains($ev)) {
            $v = $p[$ev].ValueCResRef.Value.ToLower()
            if ($v -ne "") { $referencedScripts[$v] = $true }
        }
    }
}
Get-ChildItem $modDir -Filter "*.nss" | ForEach-Object {
    $t = Get-Content $_.FullName -Raw
    foreach ($m in [regex]::Matches($t, '(?:ExecuteScript|SetEventHandler|ArenaRunStation)\([^)]*"([a-zA-Z0-9_]+)"')) {
        $referencedScripts[$m.Groups[1].Value.ToLower()] = $true
    }
}
$orphanScripts = @()
foreach ($s in $scripts) {
    if (-not $referencedScripts.ContainsKey($s.BaseName.ToLower())) {
        $orphanScripts += $s.Name
    }
}
if ($orphanScripts.Count -gt 0) {
    $warnings.Add("Unreferenced scripts: $($orphanScripts -join ', ')") | Out-Null
}

# Check handbook & help doc drift vs new features
$uti = New-Object OEIShared.IO.GFF.GFFFile("$modDir\arena_handbook.uti")
$hbText = $uti.TopLevelStruct["DescIdentified"].ValueCExoLocString.Strings[0].Value
foreach ($kw in @("Scales of Fairness", "5-Minute", "Challenge", "Strip")) {
    if ($hbText -notmatch $kw) {
        $warnings.Add("arena_handbook.uti missing mention of '$kw'") | Out-Null
    }
}

# Metrics
$nssLines = (Get-ChildItem $modDir -Filter "*.nss" | Get-Content | Measure-Object -Line).Lines
$rootFiles = (Get-ChildItem $modDir -File | Measure-Object -Property Length -Sum)
$sw.Stop()

Write-Output "=== FIGHTING ARENA VERIFY REPORT ==="
Write-Output ("Status:       {0}" -f ($(if ($failures.Count -eq 0) { "PASS" } else { "FAIL ($($failures.Count) failures)" })))
Write-Output ("Checks:       {0} passed, {1} failed, {2} warnings" -f $checksPassed, $failures.Count, $warnings.Count)
Write-Output ("Compile:      {0}/{1} scripts ({2} ms)" -f $compiledCount, $scripts.Count, $compileMs)
Write-Output ("GFF Files:    {0}/{1} valid" -f $gffOk, $gffFiles.Count)
Write-Output ("Cross-Refs:   {0} dlg scripts, {1} station hooks, {2} creature resrefs, {3} PlacedFX" -f $dlgScriptRefs, $stationCount, $checkedUtcs, $pfx.Count)
Write-Output ("Area1 Stats:  {0} placeables, {1} lights, {2} PlacedFX" -f $plcs.Count, $lights.Count, $pfx.Count)
Write-Output ("Footprint:    {0} root files ({1:N2} MB), {2} NWScript LOC" -f $rootFiles.Count, ($rootFiles.Sum / 1MB), $nssLines)
Write-Output ("Total Time:   {0} ms" -f $sw.ElapsedMilliseconds)
if ($failures.Count -gt 0) {
    Write-Output "`nFAILURES:"
    $failures | ForEach-Object { Write-Output "  [FAIL] $_" }
}
if ($warnings.Count -gt 0) {
    Write-Output "`nWARNINGS:"
    $warnings | ForEach-Object { Write-Output "  [WARN] $_" }
}
if ($failures.Count -gt 0) { exit 1 }

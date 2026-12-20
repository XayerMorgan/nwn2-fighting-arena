// arena_gauntlet  (Herald's Horn: [GAUNTLET] 3-Boss Rush)
// Face three escalating randomized Colosseum Champions back-to-back with a 40%
// breather heal between stages. Fastest clear time is recorded in the Hall of Fame.
#include "arena_inc"

const int GAUNTLET_STAGES = 3;

void GauntletStartStage(int nStage, object oLeader, int nStartTotalSecs);

string GauntletPickBoss(int nTier, int nRoll)
{
    if (nTier <= 2)
    {
        if (nRoll == 0) return "c_orcchief";
        if (nRoll == 1) return "c_ogre";
        if (nRoll == 2) return "c_beardire";
        return "c_skeletonwarrior";
    }
    if (nTier <= 4)
    {
        if (nRoll == 0) return "c_ogremagi";
        if (nRoll == 1) return "c_umber";
        if (nRoll == 2) return "c_wyvern";
        return "c_mummy";
    }
    if (nTier == 5)
    {
        if (nRoll == 0) return "c_giantfrost";
        if (nRoll == 1) return "c_mindflayer";
        if (nRoll == 2) return "c_erinyes";
        return "c_yuanti_abomination";
    }
    if (nTier == 6)
    {
        if (nRoll == 0) return "c_giantfire";
        if (nRoll == 1) return "c_s_vampire_warrior";
        if (nRoll == 2) return "c_lich";
        return "c_stonegolem";
    }
    if (nRoll == 0) return "c_deathknight";
    if (nRoll == 1) return "c_devilhorn";
    if (nRoll == 2) return "c_balor";
    if (nRoll == 3) return "c_blackdragon";
    if (nRoll == 4) return "c_bluedragon";
    return "c_reddragon";
}

string GauntletBossTitle(string sResRef)
{
    if (sResRef == "c_orcchief")           return "Gorgash the Blood-Tusk";
    if (sResRef == "c_ogre")               return "Krag the Bonecrusher";
    if (sResRef == "c_beardire")           return "Ursa the Dread Alpha";
    if (sResRef == "c_skeletonwarrior")    return "Centurion Mortis";
    if (sResRef == "c_ogremagi")           return "Vexis the Storm-Magi";
    if (sResRef == "c_umber")              return "Umbrox the Earth-Render";
    if (sResRef == "c_wyvern")             return "Venomwing the Sky-Terror";
    if (sResRef == "c_mummy")              return "Pharaoh Khem-Set";
    if (sResRef == "c_giantfrost")         return "Jarl Skadi the Frostborn";
    if (sResRef == "c_mindflayer")         return "Xylar the Mind-Flayer";
    if (sResRef == "c_erinyes")            return "Vespera the Crimson Fury";
    if (sResRef == "c_yuanti_abomination") return "Sszass the Scaled Tyrant";
    if (sResRef == "c_giantfire")          return "Ignis the Flame-Forged";
    if (sResRef == "c_s_vampire_warrior")  return "Lord Valerius the Undying";
    if (sResRef == "c_lich")               return "Archlich Malakor";
    if (sResRef == "c_stonegolem")         return "The Obsidian Colossus";
    if (sResRef == "c_deathknight")        return "Lord Sothren the Death Knight";
    if (sResRef == "c_devilhorn")          return "Kazzak the Horned Tyrant";
    if (sResRef == "c_balor")              return "Vorgath the Abyssal Flame";
    if (sResRef == "c_blackdragon")        return "Obsidian Fang";
    if (sResRef == "c_bluedragon")         return "Stormwing the Sovereign";
    if (sResRef == "c_reddragon")          return "Cindermaw the Great Wyrm";
    return "Colosseum Champion";
}

void GauntletTick(int nStage, object oLeader, int nAccumSecs)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (ArenaPCsInside() == 0)
    {
        ArenaDefeat("The Gauntlet claims another challenger on Boss " + IntToString(nStage) + " of " + IntToString(GAUNTLET_STAGES) + "!");
        return;
    }
    if (ArenaFoesAlive() > 0)
    {
        DelayCommand(2.0, GauntletTick(nStage, oLeader, nAccumSecs));
        return;
    }
    int nTotal = nAccumSecs + GetLocalInt(oArea, "ARENA_SECONDS");
    ArenaClearFoes();

    if (nStage >= GAUNTLET_STAGES)
    {
        if (GetIsObjectValid(oLeader))
        {
            int nBest = GetCampaignInt(ARENA_DB, "HOF_GAUNTLET_BEST");
            if (nBest == 0 || nTotal < nBest)
            {
                SetCampaignInt(ARENA_DB, "HOF_GAUNTLET_BEST", nTotal);
                SetCampaignString(ARENA_DB, "HOF_GAUNTLET_NAME", GetName(oLeader));
                DelayCommand(1.5, ArenaAnnounce("NEW GAUNTLET RECORD! " + GetName(oLeader) + " conquered all 3 bosses in " + IntToString(nTotal) + "s!"));
            }
        }
        ArenaVictory("THE 3-BOSS GAUNTLET IS CONQUERED in " + IntToString(nTotal) + "s! Glory and 2,000 gold!", 2000);
        return;
    }

    // 40% breather heal between bosses
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea && !GetIsDead(oPC))
        {
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC) * 40 / 100), oPC);
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_M), oPC);
        }
        oPC = GetNextPC();
    }
    ArenaCrowdCheer(TRUE);
    ArenaAnnounce("Champion " + IntToString(nStage) + " of " + IntToString(GAUNTLET_STAGES) + " defeated! Brace yourself for the next boss...");
    DelayCommand(8.0, GauntletStartStage(nStage + 1, oLeader, nTotal));
}

void GauntletSpawnBoss(int nStage, string sResRef, string sName, object oLeader, int nAccumSecs)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    location lLoc = ArenaLoc(0.0, 9.0, 0.0, 270.0);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_SCREEN_SHAKE), lLoc);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_GAS_EXPLOSION_FIRE), lLoc);
    object oBoss = ArenaSpawnFoe(sResRef, 0.0, 9.0, 270.0);
    if (!GetIsObjectValid(oBoss))
    {
        SetLocalInt(ArenaArea(), "ARENA_BUSY", FALSE);
        ArenaAnnounce("The Gauntlet champion failed to materialize.");
        return;
    }
    SetFirstName(oBoss, sName);
    SetLastName(oBoss, "");
    int nBonus = (GetMaxHitPoints(oBoss) * (15 + nStage * 10)) / 100 + 20;
    ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectTemporaryHitpoints(nBonus)), oBoss);
    ArenaCrowdCheer(TRUE);
    DelayCommand(3.0, GauntletTick(nStage, oLeader, nAccumSecs));
}

void GauntletStartStage(int nStage, object oLeader, int nAccumSecs)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    ArenaResetWaveClock();

    int nBaseTier = GetLocalInt(oArea, "ARENA_PARITY_TIER");
    if (nBaseTier < 1) nBaseTier = 2;
    // Stage 1: parity tier, Stage 2: +1 tier (capped), Stage 3: +1 tier with extra boss HP
    int nTier = ArenaTargetTier(nBaseTier + ((nStage >= 2) ? 1 : 0));
    int nRoll = (nTier >= 7) ? Random(6) : Random(4);
    string sRes = GauntletPickBoss(nTier, nRoll);
    string sName = GauntletBossTitle(sRes);

    ArenaAnnounce("GAUNTLET STAGE " + IntToString(nStage) + " OF " + IntToString(GAUNTLET_STAGES) + ": " + sName + "!", "as_pl_horngood1");
    DelayCommand(3.0, GauntletSpawnBoss(nStage, sRes, sName, oLeader, nAccumSecs));
}

void main()
{
    object oPC = ArenaUser();
    if (!GetIsPC(oPC)) return;
    object oArea = ArenaArea();
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        FloatingTextStringOnCreature("The sand is in use. Wait for the current contest to end.", oPC, FALSE);
        return;
    }
    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    SetLocalString(oPC, "ARENA_LAST_MODE", "gauntlet");
    PlaySound("as_sw_x2gong2");
    ArenaSendPartyIn(oPC);
    ArenaAnnounce(GetName(oPC) + " enters THE 3-BOSS GAUNTLET! Three champions stand between them and glory!");
    DelayCommand(4.0, GauntletStartStage(1, oPC, 0));
}

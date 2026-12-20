// arena_boss  (OnUsed: Champion's Stone)
// Summons a randomized Colosseum Champion scaled to the active Difficulty & Gear Parity.
// In Challenge Mode (Rank 2+), the champion arrives with themed honor guards.
#include "arena_inc"

string BossPickResRef(int nTier, int nRoll)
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
    // Tier 7 (Apex / Epic)
    if (nRoll == 0) return "c_deathknight";
    if (nRoll == 1) return "c_devilhorn";
    if (nRoll == 2) return "c_balor";
    if (nRoll == 3) return "c_blackdragon";
    if (nRoll == 4) return "c_bluedragon";
    return "c_reddragon";
}

string BossPickTitle(string sResRef)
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
    return "The Colosseum Champion";
}

void ArenaBossTick(int nGold)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    if (ArenaPCsInside() == 0)
    {
        ArenaDefeat("The champion stands unbeaten! The crowd jeers the fallen!");
        return;
    }
    if (ArenaFoesAlive() > 0)
    {
        DelayCommand(2.0, ArenaBossTick(nGold));
        return;
    }
    ArenaVictory("THE CHAMPION HAS FALLEN! A new legend is born in the Colosseum!", nGold);
}

void ArenaBossArrive(string sResRef, string sName, int nTier, int nGold)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    location lLoc = ArenaLoc(0.0, 9.0, 0.0, 270.0);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_SCREEN_SHAKE), lLoc);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_GAS_EXPLOSION_FIRE), lLoc);
    object oBoss = ArenaSpawnFoe(sResRef, 0.0, 9.0, 270.0);
    if (!GetIsObjectValid(oBoss))
    {
        SetLocalInt(ArenaArea(), "ARENA_BUSY", FALSE);
        ArenaAnnounce("...the champion failed to appear.");
        return;
    }
    SetFirstName(oBoss, sName);
    SetLastName(oBoss, "");
    // Extra boss toughness scaled to party size (clean 1v1 solo, meatier for parties)
    int nPartySize = GetLocalInt(ArenaArea(), "ARENA_PARTY_SIZE");
    if (nPartySize < 1) nPartySize = 1;
    int nBossBonus = (nPartySize == 1) ? (GetMaxHitPoints(oBoss) / 5 + 15) : (GetMaxHitPoints(oBoss) * 2 / 5 + 30);
    ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectTemporaryHitpoints(nBossBonus)), oBoss);

    // Honor guards only appear for parties (Rank 2+) or solo veterans (Rank 4+)
    if (ArenaGetDifficulty() == DIFF_CHALLENGE)
    {
        int nRank = ArenaGetChallengeRank(GetLocalObject(ArenaArea(), "ARENA_ACTIVE_LEADER"));
        int nGuards = 0;
        if (nPartySize >= 2 && nRank >= 4)      nGuards = 2;
        else if (nPartySize >= 2 && nRank >= 2) nGuards = 1;
        else if (nPartySize == 1 && nRank >= 4) nGuards = 1;
        int nGuardTier = nTier - 1;
        if (nGuardTier < 1) nGuardTier = 1;
        int g;
        for (g = 0; g < nGuards; g++)
        {
            float fGX = (g == 0) ? -4.0 : 4.0;
            ArenaSpawnFoe(ArenaPickRandomFoe(nGuardTier), fGX, 11.5, 270.0);
        }
    }

    ArenaCrowdCheer(TRUE);
    DelayCommand(3.0, ArenaBossTick(nGold));
}

void main()
{
    object oArea = ArenaArea();
    object oUser = ArenaUser();
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        FloatingTextStringOnCreature("The games are already under way.", oUser, FALSE);
        return;
    }

    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    SetLocalString(oUser, "ARENA_LAST_MODE", "boss");
    PlaySound("as_sw_x2gong2");
    ArenaSendPartyIn(oUser);

    // Pick a boss tier scaled to party power & difficulty
    int nBaseTier = GetLocalInt(oArea, "ARENA_PARITY_TIER");
    if (ArenaGetDifficulty() != DIFF_CHALLENGE)
    {
        // In Easy/Normal, base boss tier on raw party level rather than gear value
        int nHD = GetLocalInt(oArea, "ARENA_PARTY_HD");
        if (nHD >= 20)      nBaseTier = 7;
        else if (nHD >= 15) nBaseTier = 6;
        else if (nHD >= 11) nBaseTier = 5;
        else if (nHD >= 7)  nBaseTier = 4;
        else                nBaseTier = 2;
    }
    int nTier = ArenaTargetTier(nBaseTier);
    int nRoll = (nTier >= 7) ? Random(6) : Random(4);
    string sResRef = BossPickResRef(nTier, nRoll);
    string sName = BossPickTitle(sResRef);
    int nGold = GetLocalInt(OBJECT_SELF, "ARENA_BOSS_GOLD");
    if (nGold < 1) nGold = 400 + nTier * 150;

    ArenaAnnounce("Citizens! " + GetName(oUser) + " challenges a CHAMPION of the Colosseum!");
    DelayCommand(3.0, ArenaAnnounce("From the depths beneath the sand... " + sName + "!", "as_pl_horngood1"));
    DelayCommand(5.0, ArenaBossArrive(sResRef, sName, nTier, nGold));
}

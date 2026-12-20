// arena_ladder  (OnUsed: [LADDER] The Lanista's Ladder)
// Ten named gladiators of rising strength. Progress is saved per character.
// Beat rank 10 to be crowned Grand Champion and enter the Hall of Fame.
#include "arena_inc"

const int LADDER_TOP = 10;

string LadderName(int n)
{
    switch (n)
    {
        case 1: return "Spurius the Recruit";
        case 2: return "The Gnash Pack";
        case 3: return "Grumm and Brakka, Bugbear Brothers";
        case 4: return "Stoneclaw the Gargoyle";
        case 5: return "The Twin Ogres of Thar";
        case 6: return "Old Scar the Troll";
        case 7: return "The Burrower Beneath";
        case 8: return "Vessa, the Scarlet Erinyes";
        case 9: return "The Iron Sentinel";
        case 10: return "Malakar the Undying";
    }
    return "";
}

void LadderBuff(object oFoe, int nRank)
{
    ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackIncrease(nRank / 2 + 1)), oFoe);
    ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectTemporaryHitpoints(nRank * 8)), oFoe);
}

void LadderSpawn(string sResRef, float fX, float fY, string sName, int nRank)
{
    object oFoe = ArenaSpawnFoe(sResRef, fX, fY, 270.0);
    if (!GetIsObjectValid(oFoe)) return;
    SetFirstName(oFoe, sName);
    SetLastName(oFoe, "");
    LadderBuff(oFoe, nRank);
}

void LadderRelease(int nRank)
{
    string s = LadderName(nRank);
    if (nRank == 1) LadderSpawn("c_halforc", 0.0, 10.0, s, nRank);
    else if (nRank == 2) { LadderSpawn("c_gnoll", -2.5, 10.0, "Gnash", nRank); LadderSpawn("c_gnoll", 0.0, 11.5, "Snarl", nRank); LadderSpawn("c_gnoll", 2.5, 10.0, "Rip", nRank); }
    else if (nRank == 3) { LadderSpawn("c_bugbear", -1.5, 10.0, "Grumm", nRank); LadderSpawn("c_bugbear", 1.5, 10.0, "Brakka", nRank); }
    else if (nRank == 4) LadderSpawn("c_gargoyle", 0.0, 10.0, s, nRank);
    else if (nRank == 5) { LadderSpawn("c_ogre", -2.0, 10.0, "Thar the Elder", nRank); LadderSpawn("c_ogre", 2.0, 10.0, "Thar the Younger", nRank); }
    else if (nRank == 6) LadderSpawn("c_troll", 0.0, 10.0, s, nRank);
    else if (nRank == 7) LadderSpawn("c_umber", 0.0, 10.0, s, nRank);
    else if (nRank == 8) LadderSpawn("c_erinyes", 0.0, 10.0, s, nRank);
    else if (nRank == 9) LadderSpawn("c_stonegolem", 0.0, 10.0, s, nRank);
    else LadderSpawn("c_lich", 0.0, 10.0, s, nRank);

    // In Challenge Mode Rank 4+ (or Rank 3+ with allies), add randomized flankers
    if (ArenaGetDifficulty() == DIFF_CHALLENGE)
    {
        int nChalRank = ArenaGetChallengeRank(GetLocalObject(ArenaArea(), "ARENA_ACTIVE_LEADER"));
        int nPSize = GetLocalInt(ArenaArea(), "ARENA_PARTY_SIZE");
        if (nChalRank >= 4 || (nPSize >= 2 && nChalRank >= 3))
        {
            int nFlankTier = ArenaTargetTier(1 + (nRank / 2));
            ArenaSpawnFoe(ArenaPickRandomFoe(nFlankTier), -4.5, 12.0, 270.0);
            if (nChalRank >= 6 && nPSize >= 2)
                ArenaSpawnFoe(ArenaPickRandomFoe(nFlankTier), 4.5, 12.0, 270.0);
        }
    }
}

void LadderCrown(object oPC)
{
    // Victory ceremony in the emperor's box.
    location lBox = GetLocation(GetObjectByTag(ARENA_HERALD_TAG));
    AssignCommand(oPC, ClearAllActions(TRUE));
    AssignCommand(oPC, JumpToLocation(lBox));
    DelayCommand(1.0, ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_LOS_HOLY_30), oPC));
    DelayCommand(1.5, ArenaAnnounce("Citizens of the Colosseum! Kneel before your GRAND CHAMPION: " + GetName(oPC) + "!"));
    DelayCommand(2.0, ArenaCrowdCheer(TRUE));
    DelayCommand(4.5, ArenaCrowdCheer(TRUE));
    DelayCommand(7.0, ArenaCrowdCheer(TRUE));
    DelayCommand(3.0, ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_MYSTICAL_EXPLOSION), oPC));

    if (!GetCampaignInt(ARENA_DB, "LADDER_CROWNED", oPC))
    {
        SetCampaignInt(ARENA_DB, "LADDER_CROWNED", TRUE, oPC);
        int n = GetCampaignInt(ARENA_DB, "HOF_CHAMP_COUNT") + 1;
        SetCampaignInt(ARENA_DB, "HOF_CHAMP_COUNT", n);
        SetCampaignString(ARENA_DB, "HOF_CHAMP_" + IntToString(n), GetName(oPC));
        ArenaUpdateHallOfFame();
    }
    GiveGoldToCreature(oPC, 5000);
}

void LadderWatch(object oPC, int nRank)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (!GetIsObjectValid(oPC) || GetArea(oPC) != oArea || GetIsDead(oPC))
    {
        ArenaDefeat(LadderName(nRank) + " stands victorious! " + GetName(oPC) + " remains at rank " + IntToString(nRank) + ".");
        return;
    }
    if (ArenaFoesAlive() > 0)
    {
        DelayCommand(2.0, LadderWatch(oPC, nRank));
        return;
    }
    SetCampaignInt(ARENA_DB, "LADDER_RANK", nRank, oPC);
    if (nRank >= LADDER_TOP)
    {
        ArenaVictory(LadderName(nRank) + " is destroyed! The ladder is conquered!", 1000);
        DelayCommand(5.0, LadderCrown(oPC));
    }
    else
        ArenaVictory(GetName(oPC) + " defeats " + LadderName(nRank) + " and climbs to rank " + IntToString(nRank) + " of 10!", 100 * nRank);
}

void main()
{
    object oPC = ArenaUser();
    if (!GetIsPC(oPC)) return;
    object oArea = ArenaArea();
    int nDone = GetCampaignInt(ARENA_DB, "LADDER_RANK", oPC);
    int nNext = nDone + 1;
    if (nNext > LADDER_TOP)
    {
        FloatingTextStringOnCreature("You have conquered the ladder. The Lanista resets your record so you may climb again.", oPC, FALSE);
        SetCampaignInt(ARENA_DB, "LADDER_RANK", 0, oPC);
        return;
    }
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        FloatingTextStringOnCreature("The sand is in use. Wait for the current contest to end.", oPC, FALSE);
        return;
    }
    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    SetLocalString(oPC, "ARENA_LAST_MODE", "ladder");
    ArenaSendPartyIn(oPC);
    ArenaAnnounce("LADDER BOUT, rank " + IntToString(nNext) + " of 10! " + GetName(oPC) + " faces " + LadderName(nNext) + "!", "as_cv_gongring1");
    DelayCommand(3.0, LadderRelease(nNext));
    DelayCommand(3.5, ArenaCrowdCheer(TRUE));
    DelayCommand(6.0, LadderWatch(oPC, nNext));
}

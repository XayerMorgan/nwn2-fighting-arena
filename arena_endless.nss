// arena_endless  (OnUsed: [ENDLESS] Horn of Endless Waves)
// Waves keep coming, larger and deadlier, until every challenger falls.
// Each cleared wave pays gold; the best wave reached is recorded in the Hall of Fame.
#include "arena_inc"

void EndlessStart(int nWave, object oLeader);

string EndlessFoe(int nWave)
{
    int nTier = nWave / 3;
    int r = Random(3);
    if (nTier == 0) { if (r == 0) return "c_skeleton"; if (r == 1) return "c_zombie"; return "c_gnoll"; }
    if (nTier == 1) { if (r == 0) return "c_orc"; if (r == 1) return "c_bugbear"; return "c_dogwolfdire"; }
    if (nTier == 2) { if (r == 0) return "c_ogre"; if (r == 1) return "c_werewolf"; return "c_gargoyle"; }
    if (nTier == 3) { if (r == 0) return "c_troll"; if (r == 1) return "c_umber"; return "c_wyvern"; }
    if (nTier == 4) { if (r == 0) return "c_erinyes"; if (r == 1) return "c_giantfrost"; return "c_thayangolem"; }
    if (nTier == 5) { if (r == 0) return "c_giantfire"; if (r == 1) return "c_stonegolem"; return "c_lich"; }
    if (r == 0) return "c_felltroll"; if (r == 1) return "c_s_vampire_warrior"; return "c_devilhorn";
}

void EndlessRecord(object oLeader, int nWave)
{
    if (nWave > GetCampaignInt(ARENA_DB, "HOF_ENDLESS_BEST"))
    {
        SetCampaignInt(ARENA_DB, "HOF_ENDLESS_BEST", nWave);
        SetCampaignString(ARENA_DB, "HOF_ENDLESS_NAME", GetName(oLeader));
        ArenaAnnounce("A NEW COLOSSEUM RECORD! " + GetName(oLeader) + " survived to wave " + IntToString(nWave) + "!");
        ArenaUpdateHallOfFame();
    }
}

void EndlessTick(int nWave, object oLeader)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (ArenaPCsInside() == 0)
    {
        EndlessRecord(oLeader, nWave - 1);
        ArenaDefeat("The endless tide claims them at wave " + IntToString(nWave) + "!");
        return;
    }
    if (ArenaFoesAlive() > 0)
    {
        DelayCommand(2.0, EndlessTick(nWave, oLeader));
        return;
    }
    ArenaClearFoes();
    int nPay = (25 * nWave * ArenaTrialBonus()) / 100;
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea) GiveGoldToCreature(oPC, nPay);
        oPC = GetNextPC();
    }
    ArenaCrowdCheer(TRUE);
    ArenaAnnounce("Wave " + IntToString(nWave) + " falls! " + IntToString(nPay) + " gold each. The horn sounds again...");
    DelayCommand(8.0, EndlessStart(nWave + 1, oLeader));
}

void EndlessStart(int nWave, object oLeader)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    int nCount = 2 + nWave / 2;
    if (nCount > 10) nCount = 10;
    int i;
    for (i = 0; i < nCount; i++)
    {
        float fX = -6.0 + IntToFloat(i % 5) * 3.0;
        float fY = 13.0 - IntToFloat(i / 5) * 2.5;
        object oFoe = ArenaSpawnFoe(EndlessFoe(nWave), fX, fY, 270.0);
        if (GetIsObjectValid(oFoe) && nWave > 18)
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackIncrease(nWave - 18)), oFoe);
    }
    ArenaAnnounce("ENDLESS WAVE " + IntToString(nWave) + "!", "as_pl_horngood1");
    DelayCommand(3.0, EndlessTick(nWave, oLeader));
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
    ArenaSendPartyIn(oPC);
    int nBest = GetCampaignInt(ARENA_DB, "HOF_ENDLESS_BEST");
    ArenaAnnounce(GetName(oPC) + " sounds the Horn of Endless Waves! The record stands at wave " + IntToString(nBest) + ".", "as_pl_horngood1");
    DelayCommand(5.0, EndlessStart(1, oPC));
}

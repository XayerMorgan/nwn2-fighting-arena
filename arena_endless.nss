// arena_endless  (OnUsed: [ENDLESS] Horn of Endless Waves)
// Randomized waves keep coming, larger and deadlier, until every challenger falls.
// Every 5th wave brings a mini-boss squad. Best wave reached is recorded in the Hall of Fame.
#include "arena_inc"

void EndlessStart(int nWave, object oLeader);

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
    int nPay = (25 * nWave * ArenaRewardMultiplier(oLeader)) / 100;
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
        {
            GiveGoldToCreature(oPC, nPay);
            if (!GetIsDead(oPC))
            {
                ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC) / 4), oPC);
                ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_S), oPC);
            }
        }
        oPC = GetNextPC();
    }
    ArenaCrowdCheer(TRUE);
    ArenaAnnounce("Wave " + IntToString(nWave) + " falls! " + IntToString(nPay) + " gold each. The horn sounds again...");
    DelayCommand(8.0, EndlessStart(nWave + 1, oLeader));
}

void EndlessStart(int nWave, object oLeader)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    ArenaResetWaveClock();

    object oArea = ArenaArea();
    int nPartySize = GetLocalInt(oArea, "ARENA_PARTY_SIZE");
    if (nPartySize < 1) nPartySize = 1;
    int nBaseTier = 1 + (nWave - 1) / 3;
    int nTier = ArenaTargetTier(nBaseTier);
    int nTheme = Random(7);
    int bBossWave = (nWave % 5 == 0);

    // Scale Endless squad size to solo vs party so solo runs are fair and tactical
    int nCount = (nPartySize == 1) ? (2 + (nWave - 1) / 3) : (nPartySize + 1 + nWave / 2);
    int nCap = (nPartySize == 1) ? 5 : (4 + nPartySize * 2);
    if (nCap > 10) nCap = 10;
    if (nCount > nCap) nCount = nCap;
    if (bBossWave && nCount > 3 && nPartySize == 1) nCount = 2;
    else if (bBossWave && nCount > 5) nCount = 5;

    int i;
    for (i = 0; i < nCount; i++)
    {
        float fX = -6.0 + IntToFloat(i % 5) * 3.0;
        float fY = 13.0 - IntToFloat(i / 5) * 2.5;
        string sRes = (Random(3) == 0) ? ArenaPickRandomFoe(nTier) : ArenaPickThemedFoe(nTheme, nTier);
        if (bBossWave && i == 0)
            sRes = ArenaPickRandomFoe((nTier < 7) ? (nTier + 1) : 7);
        object oFoe = ArenaSpawnFoe(sRes, fX, fY, 270.0);
        if (GetIsObjectValid(oFoe))
        {
            if (bBossWave && i == 0)
                ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectTemporaryHitpoints(GetMaxHitPoints(oFoe) / 2 + 20)), oFoe);
            if (nWave > 18)
                ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackIncrease(nWave - 18)), oFoe);
        }
    }
    if (bBossWave)
        ArenaAnnounce("ENDLESS WAVE " + IntToString(nWave) + " (CHAMPION WAVE - " + ArenaThemeName(nTheme) + ")!", "as_pl_horngood1");
    else
        ArenaAnnounce("ENDLESS WAVE " + IntToString(nWave) + " - " + ArenaThemeName(nTheme) + "!", "as_pl_horngood1");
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
    SetLocalString(oPC, "ARENA_LAST_MODE", "endless");
    ArenaSendPartyIn(oPC);
    int nBest = GetCampaignInt(ARENA_DB, "HOF_ENDLESS_BEST");
    ArenaAnnounce(GetName(oPC) + " sounds the Horn of Endless Waves! The record stands at wave " + IntToString(nBest) + ".", "as_pl_horngood1");
    DelayCommand(5.0, EndlessStart(1, oPC));
}

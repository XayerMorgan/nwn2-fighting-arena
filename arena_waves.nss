// arena_waves  (OnUsed: Gong of the Games)
// Five escalating randomized themed waves. Foes pour in through the north gate.
#include "arena_inc"

const int ARENA_LAST_WAVE = 5;

void ArenaStartWave(int nWave);

void ArenaSpawnWave(int nWave, int nTheme)
{
    object oArea = ArenaArea();
    int nLevelTier = GetLocalInt(oArea, "ARENA_PARITY_TIER");
    if (nLevelTier < 1) nLevelTier = 1;
    // Anchor wave tier around party level: waves 1-2 slightly under, wave 3 on parity, waves 4-5 slightly up
    int nWaveBase = nLevelTier + ((nWave - 3) / 2);
    int nTier = ArenaTargetTier(nWaveBase);
    int nDiff = ArenaGetDifficulty();
    int nPartySize = GetLocalInt(oArea, "ARENA_PARTY_SIZE");
    if (nPartySize < 1) nPartySize = 1;

    // Fair squad sizing: 2-3 foes solo, scaling cleanly with hired allies/party members
    int nCount = 2 + Random(2); // 2-3 solo
    if (nPartySize >= 2) nCount = nPartySize + 1 + Random(2);
    if (nWave >= 4 && nPartySize == 1) nCount = 2; // Wave 4-5 solo: 2 tougher foes instead of a dogpile
    if (nDiff == DIFF_EASY && nCount > 2) nCount = nCount - 1;
    if (nDiff == DIFF_CHALLENGE)
    {
        int nRank = ArenaGetChallengeRank(GetLocalObject(oArea, "ARENA_ACTIVE_LEADER"));
        nCount = nCount + (nRank / 4);
    }
    int nMax = (nPartySize == 1) ? 4 : (4 + nPartySize);
    if (nMax > 8) nMax = 8;
    if (nCount > nMax) nCount = nMax;

    int i;
    for (i = 0; i < nCount; i++)
    {
        // Spread across the north gate with slight randomized stagger
        float fX = -4.5 + IntToFloat(i % 5) * 2.4 + IntToFloat(Random(10) - 5) / 10.0;
        float fY = 14.5 - IntToFloat(i / 5) * 2.5 + IntToFloat(Random(10) - 5) / 10.0;
        // 75% themed creatures, 25% wildcards from the same tier for extra variety
        string sRes = (Random(4) == 0) ? ArenaPickRandomFoe(nTier) : ArenaPickThemedFoe(nTheme, nTier);
        ArenaSpawnFoe(sRes, fX, fY, 270.0);
    }
}

void ArenaWaveTick(int nWave)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    if (ArenaPCsInside() == 0)
    {
        ArenaDefeat("The challengers have fallen or fled! The games are ended.");
        return;
    }
    if (ArenaFoesAlive() > 0)
    {
        DelayCommand(2.0, ArenaWaveTick(nWave));
        return;
    }
    ArenaClearFoes();
    if (nWave >= ARENA_LAST_WAVE)
    {
        ArenaVictory("VICTORY! The challengers have conquered all five waves! Glory and gold to them!", 500);
        return;
    }
    // Between-wave breather: restore 35% HP to challengers on the sand
    object oArea = ArenaArea();
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea && !GetIsDead(oPC))
        {
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC) * 35 / 100), oPC);
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_S), oPC);
        }
        oPC = GetNextPC();
    }
    ArenaCrowdCheer(TRUE);
    ArenaAnnounce("Wave " + IntToString(nWave) + " is broken! Catch your breath...");
    DelayCommand(10.0, ArenaStartWave(nWave + 1));
}

void ArenaStartWave(int nWave)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    ArenaResetWaveClock();
    int nTheme = Random(7);
    string sLine = "Wave " + IntToString(nWave) + " of " + IntToString(ARENA_LAST_WAVE) + "! " + ArenaThemeName(nTheme) + "!";

    ArenaAnnounce(sLine, "as_cv_gongring" + IntToString(Random(3) + 1));
    DelayCommand(1.0, ArenaCrowdCheer(FALSE));
    DelayCommand(2.5, ArenaSpawnWave(nWave, nTheme));
    DelayCommand(5.0, ArenaWaveTick(nWave));
}

void main()
{
    object oArea = ArenaArea();
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        FloatingTextStringOnCreature("The games are already under way.", ArenaUser(), FALSE);
        return;
    }
    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    SetLocalString(ArenaUser(), "ARENA_LAST_MODE", "waves");
    PlaySound("as_sw_x2gong1");
    ArenaAnnounce("The gong sounds! Let the games BEGIN!");
    ArenaSendPartyIn(ArenaUser());
    DelayCommand(4.0, ArenaStartWave(1));
}

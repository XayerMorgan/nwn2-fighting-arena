// arena_waves  (OnUsed: Gong of the Games)
// Five escalating waves. Foes pour in through the north gate.
#include "arena_inc"

const int ARENA_LAST_WAVE = 5;

void ArenaStartWave(int nWave);

void ArenaSpawnWave(int nWave)
{
    // Columns of foes at the north gate, facing south into the sand.
    if (nWave == 1)
    {
        ArenaSpawnFoe("c_skeleton", -3.0, 14.0, 270.0);
        ArenaSpawnFoe("c_skeleton",  3.0, 14.0, 270.0);
        ArenaSpawnFoe("c_skeleton", -1.5, 16.0, 270.0);
        ArenaSpawnFoe("c_skeleton",  1.5, 16.0, 270.0);
        ArenaSpawnFoe("c_zombie",   -4.5, 12.0, 270.0);
        ArenaSpawnFoe("c_zombie",    4.5, 12.0, 270.0);
    }
    else if (nWave == 2)
    {
        ArenaSpawnFoe("c_orc",   -3.0, 14.0, 270.0);
        ArenaSpawnFoe("c_orc",    3.0, 14.0, 270.0);
        ArenaSpawnFoe("c_orc",   -1.5, 16.0, 270.0);
        ArenaSpawnFoe("c_orc",    1.5, 16.0, 270.0);
        ArenaSpawnFoe("c_gnoll", -4.5, 12.0, 270.0);
        ArenaSpawnFoe("c_gnoll",  4.5, 12.0, 270.0);
    }
    else if (nWave == 3)
    {
        ArenaSpawnFoe("c_bugbear",      -3.0, 14.0, 270.0);
        ArenaSpawnFoe("c_bugbear",       0.0, 15.5, 270.0);
        ArenaSpawnFoe("c_bugbear",       3.0, 14.0, 270.0);
        ArenaSpawnFoe("c_dogwolfdire",  -4.5, 11.5, 270.0);
        ArenaSpawnFoe("c_dogwolfdire",   4.5, 11.5, 270.0);
    }
    else if (nWave == 4)
    {
        ArenaSpawnFoe("c_ogre",     -2.5, 14.0, 270.0);
        ArenaSpawnFoe("c_ogre",      2.5, 14.0, 270.0);
        ArenaSpawnFoe("c_werewolf", -4.5, 11.0, 270.0);
        ArenaSpawnFoe("c_werewolf",  4.5, 11.0, 270.0);
    }
    else
    {
        ArenaSpawnFoe("c_troll",  -3.0, 13.0, 270.0);
        ArenaSpawnFoe("c_troll",   3.0, 13.0, 270.0);
        ArenaSpawnFoe("c_wyvern",  0.0, 15.5, 270.0);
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
    ArenaCrowdCheer(TRUE);
    ArenaAnnounce("Wave " + IntToString(nWave) + " is broken! Catch your breath...");
    DelayCommand(10.0, ArenaStartWave(nWave + 1));
}

void ArenaStartWave(int nWave)
{
    string sLine = "Wave " + IntToString(nWave) + " of " + IntToString(ARENA_LAST_WAVE) + "! ";
    if (nWave == 1) sLine = sLine + "The restless dead!";
    else if (nWave == 2) sLine = sLine + "Raiders of the wastes!";
    else if (nWave == 3) sLine = sLine + "Bugbears and their hounds!";
    else if (nWave == 4) sLine = sLine + "Ogres and wolves of the full moon!";
    else sLine = sLine + "Trolls... and a wyvern on the wing!";

    ArenaAnnounce(sLine, "as_cv_gongring" + IntToString(Random(3) + 1));
    DelayCommand(1.0, ArenaCrowdCheer(FALSE));
    DelayCommand(2.5, ArenaSpawnWave(nWave));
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
    PlaySound("as_sw_x2gong1");
    ArenaAnnounce("The gong sounds! Let the games BEGIN!");
    ArenaSendPartyIn(ArenaUser());
    DelayCommand(4.0, ArenaStartWave(1));
}

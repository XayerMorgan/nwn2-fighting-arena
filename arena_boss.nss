// arena_boss  (OnUsed: Champion's Stone)
// Summons the champion named by local variables on this stone:
//   ARENA_BOSS_RESREF (string)  creature blueprint, default c_giantfire
//   ARENA_BOSS_NAME   (string)  name the herald announces
//   ARENA_BOSS_GOLD   (int)     reward per challenger
#include "arena_inc"

void ArenaBossTick(object oBoss, int nGold)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    if (ArenaPCsInside() == 0)
    {
        ArenaDefeat("The champion stands unbeaten! The crowd jeers the fallen!");
        return;
    }
    if (GetIsObjectValid(oBoss) && !GetIsDead(oBoss))
    {
        DelayCommand(2.0, ArenaBossTick(oBoss, nGold));
        return;
    }
    ArenaVictory("THE CHAMPION HAS FALLEN! A new legend is born in the Colosseum!", nGold);
}

void ArenaBossArrive(string sResRef, string sName, int nGold)
{
    location lLoc = ArenaLoc(0.0, 9.0, 0.0, 270.0);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_SCREEN_SHAKE), lLoc);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_GAS_EXPLOSION_FIRE), lLoc);
    object oBoss = ArenaSpawnFoe(sResRef, 0.0, 9.0, 270.0);
    if (!GetIsObjectValid(oBoss))
    {
        SetLocalInt(ArenaArea(), "ARENA_BUSY", FALSE);
        ArenaAnnounce("...the champion failed to appear. (Check ARENA_BOSS_RESREF on the Champion's Stone.)");
        return;
    }
    SetFirstName(oBoss, sName);
    SetLastName(oBoss, "");
    ArenaCrowdCheer(TRUE);
    DelayCommand(3.0, ArenaBossTick(oBoss, nGold));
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

    string sResRef = GetLocalString(OBJECT_SELF, "ARENA_BOSS_RESREF");
    string sName = GetLocalString(OBJECT_SELF, "ARENA_BOSS_NAME");
    int nGold = GetLocalInt(OBJECT_SELF, "ARENA_BOSS_GOLD");
    if (sResRef == "") sResRef = "c_giantfire";
    if (sName == "") sName = "The Champion";
    if (nGold < 1) nGold = 1000;

    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    PlaySound("as_sw_x2gong2");
    ArenaSendPartyIn(oUser);
    ArenaAnnounce("Citizens! " + GetName(oUser) + " challenges the CHAMPION of the Colosseum!");
    DelayCommand(3.0, ArenaAnnounce("From the depths beneath the sand... " + sName + "!", "as_pl_horngood1"));
    DelayCommand(5.0, ArenaBossArrive(sResRef, sName, nGold));
}

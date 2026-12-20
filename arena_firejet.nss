// arena_firejet  (run on the module) Burns combatants standing where the last fire jet erupts.
// Damage scales smoothly with party level so Vulcan's Breath stays fair from Lv 1 to Lv 30.
#include "arena_inc"
void main()
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    int nHD = GetLocalInt(oArea, "ARENA_PARTY_HD");
    int nDice = 1 + (nHD / 4);
    if (nDice < 1) nDice = 1;
    if (nDice > 8) nDice = 8;

    location lJet = GetLocalLocation(OBJECT_SELF, "ARENA_JET_LOC");
    object o = GetFirstObjectInShape(SHAPE_SPHERE, 2.5, lJet, FALSE, OBJECT_TYPE_CREATURE);
    while (GetIsObjectValid(o))
    {
        string sTag = GetTag(o);
        if (sTag != ARENA_SPECTATOR_TAG && sTag != ARENA_HERALD_TAG && sTag != "ARENA_TOWNSFOLK"
            && sTag != "ARENA_BOX_GUARD" && sTag != "ARENA_BOOKMAKER" && sTag != "ARENA_CAPTAIN"
            && !GetIsDead(o))
        {
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectDamage(d6(nDice), DAMAGE_TYPE_FIRE), o);
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_FLAME_S), o);
        }
        o = GetNextObjectInShape(SHAPE_SPHERE, 2.5, lJet, FALSE, OBJECT_TYPE_CREATURE);
    }
}

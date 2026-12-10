// arena_firejet  (run on the module) Burns everything standing where the last fire jet erupts.
#include "arena_inc"
void main()
{
    location lJet = GetLocalLocation(OBJECT_SELF, "ARENA_JET_LOC");
    object o = GetFirstObjectInShape(SHAPE_SPHERE, 2.5, lJet, FALSE, OBJECT_TYPE_CREATURE);
    while (GetIsObjectValid(o))
    {
        string sTag = GetTag(o);
        if (sTag != ARENA_SPECTATOR_TAG && sTag != ARENA_HERALD_TAG && sTag != "ARENA_TOWNSFOLK" && !GetIsDead(o))
        {
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectDamage(d6(4), DAMAGE_TYPE_FIRE), o);
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_FLAME_S), o);
        }
        o = GetNextObjectInShape(SHAPE_SPHERE, 2.5, lJet, FALSE, OBJECT_TYPE_CREATURE);
    }
}

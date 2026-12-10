// arena_restore  (conversation action) Full rest: hit points, spells, feats.
void main()
{
    object oPC = GetPCSpeaker();
    ForceRest(oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC)), oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_X), oPC);
}

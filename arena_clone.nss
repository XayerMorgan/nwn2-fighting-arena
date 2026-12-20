// arena_clone  (conversation action) The Mirror of Shadows.
// Creates a hostile copy of the speaker (same class, level, feats, spells and
// equipment) on the north side of the sand. Its gear cannot be looted.
#include "arena_inc"

void ArenaMakeShadow(object oPC)
{
    location lLoc = ArenaLoc(0.0, 9.0, 0.0, 270.0);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_SUMMON_UNDEAD), lLoc);
    object oShadow = CopyObject(oPC, lLoc, OBJECT_INVALID, ARENA_FOE_TAG);
    if (!GetIsObjectValid(oShadow))
    {
        SetLocalInt(ArenaArea(), "ARENA_BUSY", FALSE);
        ArenaAnnounce("The mirror clouds over... no shadow emerges.");
        return;
    }
    SetFirstName(oShadow, "Shadow of " + GetFirstName(oPC));
    SetLastName(oShadow, "");
    ChangeToStandardFaction(oShadow, STANDARD_FACTION_HOSTILE);
    SetCreatureScriptsToSet(oShadow, SCRIPTSET_NPC_DEFAULT);
    SetLootable(oShadow, FALSE);
    SetPlotFlag(oShadow, FALSE);
    AssignCommand(oShadow, SetIsDestroyable(TRUE, FALSE, FALSE));

    object oItem = GetFirstItemInInventory(oShadow);
    while (GetIsObjectValid(oItem))
    {
        SetDroppableFlag(oItem, FALSE);
        SetPickpocketableFlag(oItem, FALSE);
        oItem = GetNextItemInInventory(oShadow);
    }
    int nSlot;
    for (nSlot = 0; nSlot < NUM_INVENTORY_SLOTS; nSlot++)
    {
        oItem = GetItemInSlot(nSlot, oShadow);
        if (GetIsObjectValid(oItem))
        {
            SetDroppableFlag(oItem, FALSE);
            SetPickpocketableFlag(oItem, FALSE);
        }
    }

    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oShadow)), oShadow);
    ArenaPacifyCrowd(oShadow);
    ArenaScaleFoe(oShadow);
    AssignCommand(oShadow, ActionAttack(oPC));
    ArenaCrowdCheer(TRUE);
}

void main()
{
    object oPC = GetPCSpeaker();
    object oArea = ArenaArea();
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "The sand is in use. Ask the Pit Master to clear it first.");
        return;
    }
    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    SetLocalString(oPC, "ARENA_LAST_MODE", "mirror");
    ArenaSendPartyIn(oPC);
    ArenaAnnounce("Behold! " + GetName(oPC) + " must face the one foe who knows every move... THEMSELF!", "as_cv_gongring2");
    DelayCommand(4.0, ArenaMakeShadow(oPC));
    DelayCommand(7.0, ArenaWatchFoes(GetName(oPC) + " has conquered their own shadow!", 250));
}

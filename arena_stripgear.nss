// arena_stripgear  (conversation action on Quartermaster's Quick Kit)
// Strips and destroys all equipped and carried items on the PC (keeping the
// Gladiator's Handbook), resets gold to 1,000 gp, and restores the PC.
#include "arena_inc"

void main()
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) return;
    if (GetLocalInt(ArenaArea(), "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "Finish or clear the current bout before stripping your gear.");
        return;
    }

    // 1. Destroy all equipped items
    int nSlot;
    for (nSlot = 0; nSlot < NUM_INVENTORY_SLOTS; nSlot++)
    {
        object oEq = GetItemInSlot(nSlot, oPC);
        if (GetIsObjectValid(oEq))
        {
            SetPlotFlag(oEq, FALSE);
            DestroyObject(oEq);
        }
    }

    // 2. Destroy all inventory items except the Gladiator's Handbook
    object oItem = GetFirstItemInInventory(oPC);
    while (GetIsObjectValid(oItem))
    {
        if (GetTag(oItem) != "ARENA_HANDBOOK")
        {
            SetPlotFlag(oItem, FALSE);
            DestroyObject(oItem);
        }
        oItem = GetNextItemInInventory(oPC);
    }

    // 3. Reset gold to 1,000 gp
    int nGold = GetGold(oPC);
    if (nGold > 1000)
        TakeGoldFromCreature(nGold - 1000, oPC, TRUE);
    else if (nGold < 1000)
        GiveGoldToCreature(oPC, 1000 - nGold);

    // 4. Refresh health & spells
    ForceRest(oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC)), oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_DISPEL), oPC);

    FloatingTextStringOnCreature("<color=gold>All gear stripped! You have a clean slate (1,000 gp).</color>", oPC, FALSE);
    SendMessageToPC(oPC, "Your equipped and carried gear has been cleared (your Gladiator's Handbook was kept). Pick a Quick Kit or visit the Armory to re-equip.");
}

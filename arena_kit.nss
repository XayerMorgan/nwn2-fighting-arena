// arena_kit  (conversation action on the Quartermaster's Quick Kit, param: role)
// Gives a complete kit for the chosen role and equips it at once. Weapons and
// armor are enchanted to suit the character's level: +1 at levels 1-5, +2 at 6-9,
// +3 at 10-13, +4 at 14-17, +5 at 18 and up. Five Cure Critical Wounds potions included.
#include "arena_inc"

int ArenaKitBonus(object oPC)
{
    int n = (GetHitDice(oPC) + 2) / 4;
    if (n < 1) n = 1;
    if (n > 5) n = 5;
    return n;
}

object ArenaKitItem(object oPC, string sResRef, int nSlot, int nKind, int nStack = 1)
{
    // nKind: 0 = melee weapon (enhancement), 1 = armor or shield (AC), 2 = bow (attack), 3 = plain
    object oItem = CreateItemOnObject(sResRef, oPC, nStack);
    if (!GetIsObjectValid(oItem)) return oItem;
    SetIdentified(oItem, TRUE);
    int nBonus = ArenaKitBonus(oPC);
    if (nKind == 0) AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyEnhancementBonus(nBonus), oItem);
    else if (nKind == 1) AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyACBonus(nBonus), oItem);
    else if (nKind == 2) AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyAttackBonus(nBonus), oItem);
    if (nSlot >= 0) AssignCommand(oPC, ActionEquipItem(oItem, nSlot));
    return oItem;
}

void main(string sRole)
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) return;
    AssignCommand(oPC, ClearAllActions());
    if (sRole == "warrior")
    {
        ArenaKitItem(oPC, "nw_aarcl007", INVENTORY_SLOT_CHEST, 1);     // full plate
        ArenaKitItem(oPC, "nw_wswls001", INVENTORY_SLOT_RIGHTHAND, 0); // longsword
        ArenaKitItem(oPC, "nw_ashlw001", INVENTORY_SLOT_LEFTHAND, 1);  // large shield
    }
    else if (sRole == "barbarian")
    {
        ArenaKitItem(oPC, "nw_aarcl010", INVENTORY_SLOT_CHEST, 1);     // breastplate
        ArenaKitItem(oPC, "nw_wswgs001", INVENTORY_SLOT_RIGHTHAND, 0); // greatsword
    }
    else if (sRole == "archer")
    {
        ArenaKitItem(oPC, "nw_aarcl002", INVENTORY_SLOT_CHEST, 1);     // studded leather
        ArenaKitItem(oPC, "nw_wbwln001", INVENTORY_SLOT_RIGHTHAND, 2); // longbow
        ArenaKitItem(oPC, "nw_wamar001", INVENTORY_SLOT_ARROWS, 3, 99); // arrows
        ArenaKitItem(oPC, "nw_wswss001", -1, 0);                       // short sword, in the pack
    }
    else if (sRole == "rogue")
    {
        ArenaKitItem(oPC, "nw_aarcl002", INVENTORY_SLOT_CHEST, 1);     // studded leather
        ArenaKitItem(oPC, "nw_wswrp001", INVENTORY_SLOT_RIGHTHAND, 0); // rapier
        ArenaKitItem(oPC, "nw_wswdg001", INVENTORY_SLOT_LEFTHAND, 0);  // dagger
    }
    else if (sRole == "caster")
    {
        ArenaKitItem(oPC, "nw_cloth002", INVENTORY_SLOT_CHEST, 1);     // robes
        ArenaKitItem(oPC, "nw_wdbqs001", INVENTORY_SLOT_RIGHTHAND, 0); // quarterstaff
    }
    else if (sRole == "cleric")
    {
        ArenaKitItem(oPC, "nw_aarcl004", INVENTORY_SLOT_CHEST, 1);     // chainmail
        ArenaKitItem(oPC, "nw_wblml001", INVENTORY_SLOT_RIGHTHAND, 0); // mace
        ArenaKitItem(oPC, "nw_ashlw001", INVENTORY_SLOT_LEFTHAND, 1);  // large shield
    }
    else if (sRole == "monk")
    {
        ArenaKitItem(oPC, "nw_cloth002", INVENTORY_SLOT_CHEST, 1);     // robes
        ArenaKitItem(oPC, "nw_wspka001", INVENTORY_SLOT_RIGHTHAND, 0); // kama
    }
    else return;
    ArenaKitItem(oPC, "nw_it_mpotion003", -1, 3, 5);                   // cure critical wounds x5
    FloatingTextStringOnCreature("Outfitted: " + sRole + " kit, +" + IntToString(ArenaKitBonus(oPC)) + " gear.", oPC, FALSE);
}

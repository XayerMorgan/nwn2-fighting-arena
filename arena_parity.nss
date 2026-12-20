// arena_parity  (conversation action on [PARITY] The Scales of Fairness)
// Params:
//   "auto", "warrior", "barbarian", "archer", "rogue", "caster", "cleric", "monk"
//     -> stores chosen role on PC before confirmation node
//   "apply"
//     -> strips all equipped/carried gear (keeping Gladiator's Handbook) and equips
//        a complete, high-quality, level-appropriate D&D 3.5e Parity Loadout.
#include "arena_inc"

string ParityDetectRole(object oPC)
{
    int nCls = GetClassByPosition(1, oPC);
    if (nCls == CLASS_TYPE_BARBARIAN) return "barbarian";
    if (nCls == CLASS_TYPE_RANGER)    return "archer";
    if (nCls == CLASS_TYPE_ROGUE || nCls == CLASS_TYPE_BARD) return "rogue";
    if (nCls == CLASS_TYPE_WIZARD || nCls == CLASS_TYPE_SORCERER || nCls == CLASS_TYPE_WARLOCK) return "caster";
    if (nCls == CLASS_TYPE_CLERIC || nCls == CLASS_TYPE_DRUID) return "cleric";
    if (nCls == CLASS_TYPE_MONK) return "monk";
    return "warrior";
}

void ParityClearProps(object oItem)
{
    itemproperty ip = GetFirstItemProperty(oItem);
    while (GetIsItemPropertyValid(ip))
    {
        RemoveItemProperty(oItem, ip);
        ip = GetNextItemProperty(oItem);
    }
}

object ParityMakeItem(object oPC, string sResRef, int nSlot, string sName, int nStack = 1)
{
    object oItem = CreateItemOnObject(sResRef, oPC, nStack);
    if (!GetIsObjectValid(oItem)) return oItem;
    SetIdentified(oItem, TRUE);
    if (sName != "")
    {
        ParityClearProps(oItem);
        SetFirstName(oItem, sName);
    }
    if (nSlot >= 0) AssignCommand(oPC, ActionEquipItem(oItem, nSlot));
    return oItem;
}

void ParityApplyLoadout(object oPC, string sRole)
{
    if (sRole == "" || sRole == "auto") sRole = ParityDetectRole(oPC);
    int nHD = GetHitDice(oPC);

    // D&D 3.5e Wealth-by-Level Parity Curve
    int nWep = 1;    // weapon & armor enhancement
    int nShld = 0;   // shield enhancement
    int nRing = 0;   // deflection AC ring
    int nAmul = 0;   // natural armor amulet
    int nCloak = 0;  // universal saves cloak
    int nStat = 0;   // primary ability belt
    string sPot = "nw_it_mpotion001"; // Cure Light Wounds

    if (nHD >= 23)      { nWep = 5; nShld = 5; nRing = 5; nAmul = 5; nCloak = 5; nStat = 6; sPot = "nw_it_mpotion003"; }
    else if (nHD >= 18) { nWep = 5; nShld = 4; nRing = 4; nAmul = 4; nCloak = 4; nStat = 4; sPot = "nw_it_mpotion003"; }
    else if (nHD >= 14) { nWep = 4; nShld = 3; nRing = 3; nAmul = 3; nCloak = 3; nStat = 4; sPot = "nw_it_mpotion003"; }
    else if (nHD >= 10) { nWep = 3; nShld = 2; nRing = 2; nAmul = 2; nCloak = 2; nStat = 2; sPot = "nw_it_mpotion003"; }
    else if (nHD >= 7)  { nWep = 2; nShld = 1; nRing = 1; nAmul = 1; nCloak = 1; nStat = 2; sPot = "nw_it_mpotion002"; }
    else if (nHD >= 4)  { nWep = 1; nShld = 1; nRing = 1; nAmul = 0; nCloak = 1; nStat = 0; sPot = "nw_it_mpotion002"; }

    // 1. Strip all equipped & carried gear (preserve Gladiator's Handbook)
    AssignCommand(oPC, ClearAllActions(TRUE));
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
    object oInv = GetFirstItemInInventory(oPC);
    while (GetIsObjectValid(oInv))
    {
        if (GetTag(oInv) != "ARENA_HANDBOOK")
        {
            SetPlotFlag(oInv, FALSE);
            DestroyObject(oInv);
        }
        oInv = GetNextItemInInventory(oPC);
    }

    // 2. Equip role-specific weapon, armor, and shield/offhand
    int nPrimaryAbility = ABILITY_STRENGTH;
    string sTier = "+" + IntToString(nWep);
    object oArmor = OBJECT_INVALID;
    object oWep = OBJECT_INVALID;
    object oOff = OBJECT_INVALID;

    if (sRole == "warrior")
    {
        nPrimaryAbility = ABILITY_STRENGTH;
        oArmor = ParityMakeItem(oPC, "nw_aarcl007", INVENTORY_SLOT_CHEST, "Parity Full Plate " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wswls001", INVENTORY_SLOT_RIGHTHAND, "Parity Longsword " + sTier);
        oOff   = ParityMakeItem(oPC, "nw_ashlw001", INVENTORY_SLOT_LEFTHAND, "Parity Heavy Shield +" + IntToString(nShld));
        if (nShld > 0 && GetIsObjectValid(oOff))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyACBonus(nShld), oOff);
    }
    else if (sRole == "barbarian")
    {
        nPrimaryAbility = ABILITY_STRENGTH;
        oArmor = ParityMakeItem(oPC, "nw_aarcl010", INVENTORY_SLOT_CHEST, "Parity Breastplate " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wswgs001", INVENTORY_SLOT_RIGHTHAND, "Parity Greatsword " + sTier);
    }
    else if (sRole == "archer")
    {
        nPrimaryAbility = ABILITY_DEXTERITY;
        oArmor = ParityMakeItem(oPC, "nw_aarcl002", INVENTORY_SLOT_CHEST, "Parity Studded Leather " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wbwln001", INVENTORY_SLOT_RIGHTHAND, "Parity Longbow " + sTier);
        ParityMakeItem(oPC, "nw_wamar001", INVENTORY_SLOT_ARROWS, "", 99);
        object oSide = ParityMakeItem(oPC, "nw_wswss001", -1, "Parity Short Sword " + sTier);
        if (GetIsObjectValid(oSide))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyEnhancementBonus(nWep), oSide);
    }
    else if (sRole == "rogue")
    {
        nPrimaryAbility = ABILITY_DEXTERITY;
        oArmor = ParityMakeItem(oPC, "nw_aarcl002", INVENTORY_SLOT_CHEST, "Parity Studded Leather " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wswrp001", INVENTORY_SLOT_RIGHTHAND, "Parity Rapier " + sTier);
        oOff   = ParityMakeItem(oPC, "nw_wswdg001", INVENTORY_SLOT_LEFTHAND, "Parity Dagger " + sTier);
        if (GetIsObjectValid(oOff))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyEnhancementBonus(nWep), oOff);
    }
    else if (sRole == "caster")
    {
        int nCls = GetClassByPosition(1, oPC);
        nPrimaryAbility = (nCls == CLASS_TYPE_WIZARD) ? ABILITY_INTELLIGENCE : ABILITY_CHARISMA;
        oArmor = ParityMakeItem(oPC, "nw_cloth002", INVENTORY_SLOT_CHEST, "Parity Robes " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wdbqs001", INVENTORY_SLOT_RIGHTHAND, "Parity Quarterstaff " + sTier);
    }
    else if (sRole == "cleric")
    {
        nPrimaryAbility = ABILITY_WISDOM;
        oArmor = ParityMakeItem(oPC, "nw_aarcl004", INVENTORY_SLOT_CHEST, "Parity Chainmail " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wblml001", INVENTORY_SLOT_RIGHTHAND, "Parity Heavy Mace " + sTier);
        oOff   = ParityMakeItem(oPC, "nw_ashlw001", INVENTORY_SLOT_LEFTHAND, "Parity Heavy Shield +" + IntToString(nShld));
        if (nShld > 0 && GetIsObjectValid(oOff))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyACBonus(nShld), oOff);
    }
    else // monk
    {
        nPrimaryAbility = ABILITY_WISDOM;
        oArmor = ParityMakeItem(oPC, "nw_cloth002", INVENTORY_SLOT_CHEST, "Parity Monk Robes " + sTier);
        oWep   = ParityMakeItem(oPC, "nw_wspka001", INVENTORY_SLOT_RIGHTHAND, "Parity Kama " + sTier);
    }

    if (GetIsObjectValid(oArmor))
        AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyACBonus(nWep), oArmor);
    if (GetIsObjectValid(oWep))
    {
        if (sRole == "archer")
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyAttackBonus(nWep), oWep);
        else
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyEnhancementBonus(nWep), oWep);
    }

    // 3. Level-appropriate accessories (Ring, Amulet, Cloak, Primary Stat Belt)
    if (nRing > 0)
    {
        object oRing = ParityMakeItem(oPC, "n2_it_mring001", INVENTORY_SLOT_LEFTRING, "Parity Ring of Protection +" + IntToString(nRing));
        if (GetIsObjectValid(oRing))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyACBonus(nRing), oRing);
    }
    if (nAmul > 0)
    {
        object oAmul = ParityMakeItem(oPC, "n2_it_mneck001", INVENTORY_SLOT_NECK, "Parity Amulet of Natural Armor +" + IntToString(nAmul));
        if (GetIsObjectValid(oAmul))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyACBonus(nAmul), oAmul);
    }
    if (nCloak > 0)
    {
        object oCloak = ParityMakeItem(oPC, "n2_it_mcloak001", INVENTORY_SLOT_CLOAK, "Parity Cloak of Resistance +" + IntToString(nCloak));
        if (GetIsObjectValid(oCloak))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyBonusSavingThrowVsX(IP_CONST_SAVEVS_UNIVERSAL, nCloak), oCloak);
    }
    if (nStat > 0)
    {
        object oBelt = ParityMakeItem(oPC, "n2_it_mbelt001", INVENTORY_SLOT_BELT, "Parity Belt of Mastery +" + IntToString(nStat));
        if (GetIsObjectValid(oBelt))
            AddItemProperty(DURATION_TYPE_PERMANENT, ItemPropertyAbilityBonus(nPrimaryAbility, nStat), oBelt);
    }

    // 4. Five level-appropriate healing potions
    ParityMakeItem(oPC, sPot, -1, "", 5);

    // 5. Rest & heal so the challenger steps onto the sand fresh
    ForceRest(oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC)), oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_GOOD_HELP), oPC);

    FloatingTextStringOnCreature("<color=gold>Parity Loadout equipped (" + sRole + ", Level " + IntToString(nHD) + ")!</color>", oPC, FALSE);
    SendMessageToPC(oPC, "<color=cyan>[The Scales of Fairness] Stripped old gear and outfitted you for Level " + IntToString(nHD)
        + " (" + sRole + "): +" + IntToString(nWep) + " weapon & armor"
        + ((nRing > 0) ? (", +" + IntToString(nRing) + " ring") : "")
        + ((nAmul > 0) ? (", +" + IntToString(nAmul) + " amulet") : "")
        + ((nCloak > 0) ? (", +" + IntToString(nCloak) + " cloak") : "")
        + ((nStat > 0) ? (", +" + IntToString(nStat) + " primary stat belt") : "")
        + ", and 5 healing potions. You are now balanced for an honest fight!</color>");
}

void main(string sParam)
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) return;
    if (sParam == "apply")
    {
        if (GetLocalInt(ArenaArea(), "ARENA_BUSY"))
        {
            SendMessageToPC(oPC, "Finish or clear the current bout before swapping to a Parity Loadout.");
            return;
        }
        string sRole = GetLocalString(oPC, "ARENA_PARITY_ROLE");
        ParityApplyLoadout(oPC, sRole);
        DeleteLocalString(oPC, "ARENA_PARITY_ROLE");
        return;
    }
    SetLocalString(oPC, "ARENA_PARITY_ROLE", sParam);
    ArenaRefreshTokens(oPC);
}

// arena_givebook  (OnUsed: Handbook lectern, or conversation action)
// Gives the user one Gladiator's Handbook if they do not already carry one.
void main()
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) oPC = GetLastUsedBy();
    if (!GetIsPC(oPC)) return;
    if (GetIsObjectValid(GetItemPossessedBy(oPC, "ARENA_HANDBOOK")))
    {
        FloatingTextStringOnCreature("You already carry the Gladiator's Handbook. Examine it in your inventory to read it.", oPC, FALSE);
        return;
    }
    CreateItemOnObject("arena_handbook", oPC, 1);
    FloatingTextStringOnCreature("You take a copy of the Gladiator's Handbook. Examine it in your inventory to read it.", oPC, FALSE);
}

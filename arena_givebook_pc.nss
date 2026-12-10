// arena_givebook_pc  (run on a PC) Hands a new arrival the Gladiator's Handbook.
void main()
{
    object oPC = OBJECT_SELF;
    if (!GetIsPC(oPC)) return;
    if (GetIsObjectValid(GetItemPossessedBy(oPC, "ARENA_HANDBOOK"))) return;
    CreateItemOnObject("arena_handbook", oPC, 1);
    SendMessageToPC(oPC, "<color=gold>You receive the Gladiator's Handbook.</color> Examine it in your inventory for a full guide.");
}

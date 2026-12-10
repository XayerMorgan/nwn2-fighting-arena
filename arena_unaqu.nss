// arena_unaqu  (module OnUnAcquireItem)
// Guarantees at least 1 gp for anything sold to an arena armory store,
// then runs the standard handler.
const int ARENA_SELL_PERCENT = 10;

void main()
{
    object oItem = GetModuleItemLost();
    object oPC = GetModuleItemLostBy();
    object oNew = GetItemPossessor(oItem);
    if (GetIsPC(oPC) && GetIsObjectValid(oNew) && GetObjectType(oNew) == OBJECT_TYPE_STORE
        && GetStringLeft(GetTag(oNew), 12) == "ARENA_STORE_")
    {
        int nPaid = GetGoldPieceValue(oItem) * ARENA_SELL_PERCENT / 100;
        if (nPaid < 1) GiveGoldToCreature(oPC, 1 - nPaid);
    }
    ExecuteScript("x2_mod_def_unaqu", OBJECT_SELF);
}

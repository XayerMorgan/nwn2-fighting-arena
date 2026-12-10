// arena_openstore  (conversation action, param: category)
// Categories: blades, heavy, ranged, armor, attire, potions, scrolls.
// Each category is its own free store (stock blueprint n2_st_presell, markup 0)
// created on first use and stocked with infinite copies of every stock item.
#include "arena_inc"
#include "arena_items"

// Stores buy anything back at this percent of its value (minimum 1 gp, see arena_unaqu).
const int ARENA_SELL_PERCENT = 10;

void ArenaOpenFor(object oStore, object oPC)
{
    OpenStore(oStore, oPC, 0, ARENA_SELL_PERCENT);
}

void main(string sCat)
{
    object oPC = GetPCSpeaker();
    string sTag = "ARENA_STORE_" + sCat;
    object oStore = GetObjectByTag(sTag);
    if (GetIsObjectValid(oStore))
    {
        OpenStore(oStore, oPC, 0, ARENA_SELL_PERCENT);
        return;
    }
    oStore = CreateObject(OBJECT_TYPE_STORE, "n2_st_presell", ArenaLoc(0.0, -52.0, 0.0, 90.0), FALSE, sTag);
    if (!GetIsObjectValid(oStore))
    {
        SendMessageToPC(oPC, "The armory could not be opened (store blueprint n2_st_presell missing).");
        return;
    }
    SetStoreGold(oStore, -1);
    SetStoreMaxBuyPrice(oStore, -1);
    FloatingTextStringOnCreature("The quartermaster fetches the " + sCat + " racks...", oPC, FALSE);
    float fReady = ArenaStockCategory(oStore, sCat);
    DelayCommand(fReady + 0.5, ArenaOpenFor(oStore, oPC));
}

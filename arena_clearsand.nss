// arena_clearsand  (conversation action) Removes every arena foe, strips active
// trial debuffs from all challengers, and frees the sand cleanly.
#include "arena_inc"
void main()
{
    object oArea = ArenaArea();
    ArenaClearFoes();
    SetLocalInt(oArea, "ARENA_BUSY", FALSE);
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
            ArenaRemoveTrialEffects(oPC);
        oPC = GetNextPC();
    }
    ArenaAnnounce("Attendants clear the sand. Active trials are lifted and the arena is ready.");
}

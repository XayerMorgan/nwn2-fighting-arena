// arena_hof  (OnUsed: Hall of Fame obelisk) Refreshes the records and shows them.
#include "arena_inc"
void main()
{
    object oPC = GetLastUsedBy();
    ArenaUpdateHallOfFame();
    int nRank = GetCampaignInt(ARENA_DB, "LADDER_RANK", oPC);
    FloatingTextStringOnCreature("Your ladder rank: " + IntToString(nRank) + " of 10.", oPC, FALSE);
    AssignCommand(oPC, ActionExamine(OBJECT_SELF));
}

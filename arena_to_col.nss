// arena_to_col  (OnUsed: "To the Colosseum" in the prep hall)
// Sends the user and party members in the same area to the gladiators' yard.
#include "arena_inc"

void main()
{
    object oUser = GetLastUsedBy();
    if (!GetIsObjectValid(oUser)) return;
    object oHere = GetArea(oUser);
    location lYard = ArenaLoc(0.0, -40.0, 0.0, 90.0);

    object oMember = GetFirstFactionMember(oUser, FALSE);
    while (GetIsObjectValid(oMember))
    {
        if (GetArea(oMember) == oHere)
        {
            AssignCommand(oMember, ClearAllActions(TRUE));
            AssignCommand(oMember, JumpToLocation(lYard));
        }
        oMember = GetNextFactionMember(oUser, FALSE);
    }
}

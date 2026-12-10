// arena_to_prep  (OnUsed: "Return to the Prep Hall" in the Colosseum yard)
void main()
{
    object oUser = GetLastUsedBy();
    object oGate = GetObjectByTag("ARENA_PREP_GATE");
    if (!GetIsObjectValid(oUser) || !GetIsObjectValid(oGate)) return;
    location lDest = GetLocation(oGate);
    object oHere = GetArea(oUser);

    object oMember = GetFirstFactionMember(oUser, FALSE);
    while (GetIsObjectValid(oMember))
    {
        if (GetArea(oMember) == oHere)
        {
            AssignCommand(oMember, ClearAllActions(TRUE));
            AssignCommand(oMember, JumpToLocation(lDest));
        }
        oMember = GetNextFactionMember(oUser, FALSE);
    }
}

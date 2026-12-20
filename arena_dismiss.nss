// arena_dismiss  (conversation action) Dismisses only hired arena gladiators (ARENA_ALLY),
// leaving any other companions intact.
void main()
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) return;
    int nRemoved = 0;
    int nIdx = 1;
    object oAlly = GetHenchman(oPC, nIdx);
    while (GetIsObjectValid(oAlly))
    {
        if (GetTag(oAlly) == "ARENA_ALLY")
        {
            RemoveHenchman(oPC, oAlly);
            DestroyObject(oAlly, 0.5);
            nRemoved++;
            // Don't increment nIdx because remaining henchmen shift down
        }
        else
        {
            nIdx++;
        }
        oAlly = GetHenchman(oPC, nIdx);
    }
    if (nRemoved > 0)
        SendMessageToPC(oPC, "Your hired gladiators (" + IntToString(nRemoved) + ") return to the barracks.");
    else
        SendMessageToPC(oPC, "You have no hired arena gladiators to dismiss.");
}

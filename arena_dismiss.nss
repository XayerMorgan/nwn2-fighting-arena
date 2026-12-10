// arena_dismiss  (conversation action) Dismisses every hired gladiator.
void main()
{
    object oPC = GetPCSpeaker();
    object oAlly = GetHenchman(oPC, 1);
    while (GetIsObjectValid(oAlly))
    {
        RemoveHenchman(oPC, oAlly);
        if (GetTag(oAlly) == "ARENA_ALLY") DestroyObject(oAlly, 0.5);
        oAlly = GetHenchman(oPC, 1);
    }
    SendMessageToPC(oPC, "Your gladiators return to the barracks.");
}

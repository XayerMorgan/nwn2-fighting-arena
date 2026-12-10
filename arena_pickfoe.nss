// arena_pickfoe  (conversation action, param "resref|Display Name")
void main(string sChoice)
{
    object oPC = GetPCSpeaker();
    int nBar = FindSubString(sChoice, "|");
    string sResRef = sChoice;
    string sName = sChoice;
    if (nBar >= 0)
    {
        sResRef = GetStringLeft(sChoice, nBar);
        sName = GetStringRight(sChoice, GetStringLength(sChoice) - nBar - 1);
    }
    SetLocalString(oPC, "ARENA_PICK_RESREF", sResRef);
    SetLocalString(oPC, "ARENA_PICK_NAME", sName);
    SetCustomToken(4801, sName);
}

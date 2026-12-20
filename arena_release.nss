// arena_release  (conversation action, param: how many, e.g. "5")
// Releases the chosen opponents through the north gate and sends the party in.
#include "arena_inc"

void ArenaReleaseFoes(string sResRef, int nCount)
{
    int i;
    for (i = 0; i < nCount; i++)
    {
        float fX = -5.0 + IntToFloat(i % 5) * 2.5;
        float fY = 13.5 - IntToFloat(i / 5) * 2.5;
        ArenaSpawnFoe(sResRef, fX, fY, 270.0);
    }
}

void main(string sCount)
{
    object oPC = GetPCSpeaker();
    object oArea = ArenaArea();
    string sResRef = GetLocalString(oPC, "ARENA_PICK_RESREF");
    string sName = GetLocalString(oPC, "ARENA_PICK_NAME");
    int nCount = StringToInt(sCount);
    if (sResRef == "") { SendMessageToPC(oPC, "Choose an opponent first."); return; }
    if (nCount < 1) nCount = 1;
    if (nCount > 20) nCount = 20;
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "The sand is in use. Ask the Pit Master to clear it first.");
        return;
    }
    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    SetLocalString(oPC, "ARENA_LAST_MODE", "pit");
    ArenaSendPartyIn(oPC);
    PlaySound("as_n2_gateboom1");
    ArenaAnnounce(GetName(oPC) + " will face " + IntToString(nCount) + " x " + sName + "! Open the north gate!");
    DelayCommand(3.0, ArenaReleaseFoes(sResRef, nCount));
    DelayCommand(3.5, ArenaCrowdCheer(TRUE));
    DelayCommand(6.0, ArenaWatchFoes("The " + sName + " lie in the sand! " + GetName(oPC) + " is victorious!", 50 * nCount));
}

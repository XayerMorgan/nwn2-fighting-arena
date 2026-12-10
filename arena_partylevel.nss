// arena_partylevel  (conversation action, param: "mine", "highest", "lowest" or a level number)
// Puts every player in the speaker's party on the same level, for co-op play or fair duels.
#include "arena_inc"
void main(string sMode)
{
    object oPC = GetPCSpeaker();
    int nTarget = StringToInt(sMode);
    object oM;
    if (sMode == "mine") nTarget = GetHitDice(oPC);
    else if (sMode == "highest" || sMode == "lowest")
    {
        nTarget = GetHitDice(oPC);
        oM = GetFirstFactionMember(oPC, TRUE);
        while (GetIsObjectValid(oM))
        {
            int n = GetHitDice(oM);
            if (sMode == "highest" && n > nTarget) nTarget = n;
            if (sMode == "lowest" && n < nTarget) nTarget = n;
            oM = GetNextFactionMember(oPC, TRUE);
        }
    }
    if (nTarget < 1) nTarget = 1;
    if (nTarget > 30) nTarget = 30;

    int nCount = 0;
    oM = GetFirstFactionMember(oPC, TRUE);
    while (GetIsObjectValid(oM))
    {
        if (GetHitDice(oM) != nTarget || ArenaLevelForXP(GetXP(oM)) != nTarget)
        {
            ArenaSetLevel(oM, nTarget);
            SendMessageToPC(oM, GetName(oPC) + " set the whole party to level " + IntToString(nTarget) + ".");
        }
        nCount++;
        oM = GetNextFactionMember(oPC, TRUE);
    }
    ArenaAnnounce("The party of " + GetName(oPC) + " (" + IntToString(nCount) + " players) now stands at level " + IntToString(nTarget) + "!");
    ArenaRefreshTokens(oPC);
}

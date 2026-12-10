// arena_trial  (conversation action, param: trial number 1,2,4,8,16 or "0" to clear all)
#include "arena_inc"
void main(string sTrial)
{
    object oPC = GetPCSpeaker();
    object oArea = ArenaArea();
    int nBit = StringToInt(sTrial);
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "Trials cannot change while a contest is under way.");
        ArenaRefreshTokens(oPC);
        return;
    }
    int n = GetLocalInt(oArea, "ARENA_TRIALS");
    if (nBit == 0) n = 0;
    else if (n & nBit) n = n - nBit;
    else n = n + nBit;
    SetLocalInt(oArea, "ARENA_TRIALS", n);
    ArenaRefreshTokens(oPC);
}

// arena_trial  (conversation action)
// Params: trial bitmask ("1","2","4","8","16"), "0" (clear oaths),
//         "diff" (cycle Easy/Normal/Challenge), "timer" (toggle 5-min clock),
//         "reset_rank" (reset Challenge Rank to 1).
#include "arena_inc"
void main(string sTrial)
{
    object oPC = GetPCSpeaker();
    object oArea = ArenaArea();
    if (sTrial == "diff")       { ArenaCycleDifficulty(oPC); return; }
    if (sTrial == "timer")      { ArenaToggleTimer(oPC); return; }
    if (sTrial == "reset_rank") { ArenaResetChallengeRank(oPC); return; }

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

// arena_bet  (conversation action, param: amount, or "0" to withdraw)
// Wagers on the speaker's next contest. A win pays double, times the reward multiplier.
#include "arena_inc"
void main(string sAmount)
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) return;
    int nAmt = StringToInt(sAmount);
    if (nAmt < 0) return;

    int nOld = GetLocalInt(oPC, "ARENA_BET");
    if (GetLocalInt(ArenaArea(), "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "Wagers are locked once a contest is under way.");
        ArenaRefreshTokens(oPC);
        return;
    }
    if (nAmt == 0)
    {
        if (nOld > 0) GiveGoldToCreature(oPC, nOld);
        DeleteLocalInt(oPC, "ARENA_BET");
        ArenaRefreshTokens(oPC);
        return;
    }
    if (GetGold(oPC) + nOld < nAmt)
    {
        SendMessageToPC(oPC, "You do not have " + IntToString(nAmt) + " gold.");
        ArenaRefreshTokens(oPC);
        return;
    }
    if (nOld > 0) GiveGoldToCreature(oPC, nOld);
    TakeGoldFromCreature(nAmt, oPC, TRUE);
    SetLocalInt(oPC, "ARENA_BET", nAmt);
    ArenaRefreshTokens(oPC);
    AssignCommand(GetObjectByTag("ARENA_BOOKMAKER"), SpeakString(IntToString(nAmt) + " gold on " + GetName(oPC) + "! Don't disappoint me."));
}

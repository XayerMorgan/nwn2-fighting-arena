// arena_station  (OnUsed: any conversation station)
// Opens the conversation named in the station's ARENA_DLG local string.
#include "arena_inc"
void main()
{
    object oUser = GetLastUsedBy();
    if (!GetIsPC(oUser)) return;
    string sDlg = GetLocalString(OBJECT_SELF, "ARENA_DLG");
    if (sDlg == "") return;
    ArenaRefreshTokens(oUser);
    ActionStartConversation(oUser, sDlg, TRUE, FALSE, TRUE);
}

// arena_npctalk  (Creature OnDialogue handler)
// Opens the arena conversation stored in ARENA_DLG on the NPC (e.g. Lucius the Bookmaker,
// Captain Varro) when a player clicks/talks to the NPC directly.
#include "arena_inc"

void main()
{
    object oPC = GetLastSpeaker();
    if (!GetIsPC(oPC)) return;
    string sDlg = GetLocalString(OBJECT_SELF, "ARENA_DLG");
    if (sDlg == "") return;
    ArenaRefreshTokens(oPC);
    BeginConversation(sDlg, oPC);
}

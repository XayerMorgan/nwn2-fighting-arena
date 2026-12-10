// arena_setlevel  (conversation action, param: level, e.g. "10")
// Sets the speaker to that level. Their own XP is saved the first time so they can return to it.
#include "arena_inc"
void main(string sLevel)
{
    object oPC = GetPCSpeaker();
    ArenaSetLevel(oPC, StringToInt(sLevel));
    ArenaRefreshTokens(oPC);
}

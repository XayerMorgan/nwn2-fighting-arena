// arena_ownlevel  (conversation action) Returns the speaker to the XP they had before the arena changed it.
#include "arena_inc"
void main()
{
    object oPC = GetPCSpeaker();
    if (!GetCampaignInt(ARENA_DB, "OWN_XP_SAVED", oPC))
    {
        SendMessageToPC(oPC, "Your level has not been changed here, so there is nothing to restore.");
        return;
    }
    int nXP = GetCampaignInt(ARENA_DB, "OWN_XP", oPC);
    SetXP(oPC, nXP);
    SetCampaignInt(ARENA_DB, "OWN_XP_SAVED", FALSE, oPC);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_RESTORATION), oPC);
    FloatingTextStringOnCreature("<color=gold>Returned to your own experience (level " + IntToString(ArenaLevelForXP(nXP)) + ").</color>", oPC, FALSE);
    SendMessageToPC(oPC, "If you gained levels back, open your character sheet and press Level Up for each one.");
    ArenaRefreshTokens(oPC);
}

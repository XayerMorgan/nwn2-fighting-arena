// arena_hornact  (conversation action on the Herald's Horn, param: what to start)
// Runs a station on behalf of the speaker, from inside the arena.
// waves, boss, endless, ladder: run that station's script as if the player used it.
// pit, mirror: open that station's conversation. heal: full rest for the whole party.
#include "arena_inc"

void ArenaRunStation(object oPC, string sTag, string sScript)
{
    object oStation = GetObjectByTag(sTag);
    if (!GetIsObjectValid(oStation)) return;
    SetLocalObject(oStation, "ARENA_PROXY_USER", oPC);
    ExecuteScript(sScript, oStation);
    DeleteLocalObject(oStation, "ARENA_PROXY_USER");
}

void ArenaHornTalk(object oHorn, object oPC, string sDlg)
{
    ArenaRefreshTokens(oPC);
    AssignCommand(oHorn, ActionStartConversation(oPC, sDlg, TRUE, FALSE, TRUE));
}

void main(string sWhat)
{
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) return;
    if (sWhat == "waves")        ArenaRunStation(oPC, "ARENA_GONG", "arena_waves");
    else if (sWhat == "boss")    ArenaRunStation(oPC, "ARENA_CHAMPION_STONE", "arena_boss");
    else if (sWhat == "endless") ArenaRunStation(oPC, "ARENA_ST_ENDLESS", "arena_endless");
    else if (sWhat == "ladder")  ArenaRunStation(oPC, "ARENA_ST_LADDER", "arena_ladder");
    else if (sWhat == "pit")        DelayCommand(0.4, ArenaHornTalk(OBJECT_SELF, oPC, "arena_pit"));
    else if (sWhat == "mirror")     DelayCommand(0.4, ArenaHornTalk(OBJECT_SELF, oPC, "arena_mirror"));
    else if (sWhat == "kit")        DelayCommand(0.4, ArenaHornTalk(OBJECT_SELF, oPC, "arena_kit"));
    else if (sWhat == "parity")     DelayCommand(0.4, ArenaHornTalk(OBJECT_SELF, oPC, "arena_parity"));
    else if (sWhat == "diff")       ArenaCycleDifficulty(oPC);
    else if (sWhat == "timer")      ArenaToggleTimer(oPC);
    else if (sWhat == "reset_rank") ArenaResetChallengeRank(oPC);
    else if (sWhat == "heal")
    {
        object oMember = GetFirstFactionMember(oPC, FALSE);
        while (GetIsObjectValid(oMember))
        {
            if (GetArea(oMember) == GetArea(oPC))
            {
                ForceRest(oMember);
                ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oMember)), oMember);
                ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_X), oMember);
            }
            oMember = GetNextFactionMember(oPC, FALSE);
        }
    }
}

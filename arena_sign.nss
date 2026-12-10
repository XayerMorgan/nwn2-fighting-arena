// arena_sign  (OnUsed: station signposts)
// Walks the player to the station named in ARENA_FOR and uses it.
void main()
{
    object oPC = GetLastUsedBy();
    if (!GetIsPC(oPC)) return;
    object oStation = GetNearestObjectByTag(GetLocalString(OBJECT_SELF, "ARENA_FOR"), OBJECT_SELF);
    if (!GetIsObjectValid(oStation)) oStation = GetObjectByTag(GetLocalString(OBJECT_SELF, "ARENA_FOR"));
    if (!GetIsObjectValid(oStation)) return;
    AssignCommand(oPC, ClearAllActions());
    AssignCommand(oPC, ActionInteractObject(oStation));
}

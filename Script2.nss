void main()
{
    object oUser = GetLastUsedBy();
    if (!GetIsObjectValid(oUser)) return;

    string sResRef = GetLocalString(OBJECT_SELF, "ARENA_CREATURE_RESREF");
    int nLevel = GetLocalInt(OBJECT_SELF, "ARENA_CREATURE_LEVEL");
    if (sResRef == "")
    {
        SendMessageToPC(oUser, "Set ARENA_CREATURE_RESREF on this mirror first.");
        return;
    }
    if (nLevel < 1) nLevel = 1;
    if (nLevel > 40) nLevel = 40;

    location lSpawn = Location(GetArea(oUser), GetPosition(oUser) + Vector(5.0, 0.0, 0.0), GetFacing(oUser));
    object oEnemy = CreateObject(OBJECT_TYPE_CREATURE, sResRef, lSpawn, TRUE);
    if (!GetIsObjectValid(oEnemy))
    {
        SendMessageToPC(oUser, "The opponent could not be created. Check its creature resref.");
        return;
    }
    SetXP(oEnemy, 500 * nLevel * (nLevel - 1));
}

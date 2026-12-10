void main()
{
    object oUser = GetLastUsedBy();
    if (!GetIsObjectValid(oUser)) return;

    string sResRef = GetLocalString(OBJECT_SELF, "ARENA_CREATURE_RESREF");
    int nCount = GetLocalInt(OBJECT_SELF, "ARENA_CREATURE_COUNT");
    if (sResRef == "")
    {
        SendMessageToPC(oUser, "Set ARENA_CREATURE_RESREF on this mirror first.");
        return;
    }
    if (nCount < 1) nCount = 1;
    if (nCount > 25) nCount = 25;

    int nMade = 0;
    int nRow;
    int nCol;
    for (nRow = 0; nRow < 5 && nMade < nCount; nRow++)
    {
        for (nCol = 0; nCol < 5 && nMade < nCount; nCol++)
        {
            vector vOffset = Vector(7.0 + nCol * 2.5, -5.0 - nRow * 2.5, 0.0);
            location lSpawn = Location(GetArea(oUser), GetPosition(oUser) + vOffset, GetFacing(oUser));
            object oMonster = CreateObject(OBJECT_TYPE_CREATURE, sResRef, lSpawn, TRUE);
            if (GetIsObjectValid(oMonster)) nMade++;
        }
    }
    SendMessageToPC(oUser, "Monster group spawned: " + IntToString(nMade));
}

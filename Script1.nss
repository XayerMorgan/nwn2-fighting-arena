void main()
{
    object oUser = GetLastUsedBy();
    if (!GetIsObjectValid(oUser)) return;

    string sResRef = GetLocalString(OBJECT_SELF, "ARENA_ITEM_RESREF");
    int nCount = GetLocalInt(OBJECT_SELF, "ARENA_ITEM_COUNT");
    if (sResRef == "")
    {
        SendMessageToPC(oUser, "This mirror has no item resref configured.");
        return;
    }
    if (nCount < 1) nCount = 1;
    if (nCount > 20) nCount = 20;

    object oItem = CreateItemOnObject(sResRef, oUser, nCount);
    if (!GetIsObjectValid(oItem))
        SendMessageToPC(oUser, "The item could not be created. Check its resref.");
}

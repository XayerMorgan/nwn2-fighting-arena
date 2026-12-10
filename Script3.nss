void main()
{
    object oUser = GetLastUsedBy();
    if (!GetIsObjectValid(oUser)) return;

    int nLevel = GetLocalInt(OBJECT_SELF, "ARENA_PLAYER_LEVEL");
    if (nLevel < 1) nLevel = 1;
    if (nLevel > 40) nLevel = 40;

    SetXP(oUser, 500 * nLevel * (nLevel - 1));
    SendMessageToPC(oUser, "Player level set. Open the character sheet to choose any available level-up options.");
}

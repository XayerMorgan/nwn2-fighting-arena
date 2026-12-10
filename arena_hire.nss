// arena_hire  (conversation action, param "resref|Name")  Hires a gladiator ally (max 3).
#include "arena_inc"
void main(string sChoice)
{
    object oPC = GetPCSpeaker();
    int nHave = 0;
    while (GetIsObjectValid(GetHenchman(oPC, nHave + 1))) nHave++;
    if (nHave >= 3)
    {
        SendMessageToPC(oPC, "You already lead three gladiators. Dismiss one first.");
        return;
    }
    int nBar = FindSubString(sChoice, "|");
    string sResRef = GetStringLeft(sChoice, nBar);
    string sName = GetStringRight(sChoice, GetStringLength(sChoice) - nBar - 1);
    if (GetMaxHenchmen() < 3) SetMaxHenchmen(3);
    object oAlly = CreateObject(OBJECT_TYPE_CREATURE, sResRef, GetLocation(oPC), TRUE, "ARENA_ALLY");
    if (!GetIsObjectValid(oAlly)) return;
    SetFirstName(oAlly, sName);
    SetLastName(oAlly, "");
    SetCreatureScriptsToSet(oAlly, SCRIPTSET_NPC_ASSOCIATES);
    AddHenchman(oPC, oAlly);
    SetPlotFlag(oAlly, FALSE);
    int nTarget = GetHitDice(oPC) - 1;
    int nTries = 0;
    while (GetHitDice(oAlly) < nTarget && nTries < 40)
    {
        LevelUpHenchman(oAlly, CLASS_TYPE_INVALID, TRUE);
        nTries++;
    }
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_GOOD_HELP), oAlly);
    AssignCommand(oAlly, SpeakString("My blade is yours, " + GetFirstName(oPC) + "."));
}

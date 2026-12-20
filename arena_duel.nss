// arena_duel  (OnUsed: Duelist's Mark)
// First challenger touches the mark and waits; the second accepts. Both are
// placed on opposite marks, made enemies of each other only, and the duel ends
// when one falls (the loser is revived), leaves the Colosseum, or the sand is cleared.
#include "arena_inc"

void ArenaDuelEnd(object oStone, object oA, object oB)
{
    if (GetIsObjectValid(oA) && GetIsObjectValid(oB))
    {
        ClearPersonalReputation(oA, oB);
        ClearPersonalReputation(oB, oA);
    }
    DeleteLocalObject(oStone, "DUEL_A");
    DeleteLocalObject(oStone, "DUEL_B");
    SetLocalInt(ArenaArea(), "ARENA_BUSY", FALSE);
}

void ArenaDuelRevive(object oLoser)
{
    if (!GetIsObjectValid(oLoser)) return;
    if (GetIsDead(oLoser))
        ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectResurrection(), oLoser);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oLoser)), oLoser);
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_X), oLoser);
}

void ArenaDuelTick(object oA, object oB)
{
    object oStone = OBJECT_SELF;
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY"))
    {
        ArenaDuelEnd(oStone, oA, oB);
        return;
    }
    int bAOut = !GetIsObjectValid(oA) || GetArea(oA) != oArea;
    int bBOut = !GetIsObjectValid(oB) || GetArea(oB) != oArea;
    int bADead = !bAOut && GetIsDead(oA);
    int bBDead = !bBOut && GetIsDead(oB);

    if (!(bAOut || bBOut || bADead || bBDead))
    {
        DelayCommand(1.5, ArenaDuelTick(oA, oB));
        return;
    }

    ArenaDuelEnd(oStone, oA, oB);
    if (bADead && !bBDead)
    {
        ArenaAnnounce(GetName(oB) + " wins the duel!");
        DelayCommand(4.0, ArenaDuelRevive(oA));
    }
    else if (bBDead && !bADead)
    {
        ArenaAnnounce(GetName(oA) + " wins the duel!");
        DelayCommand(4.0, ArenaDuelRevive(oB));
    }
    else if (bADead && bBDead)
    {
        ArenaAnnounce("Both duelists have fallen! A draw!");
        DelayCommand(4.0, ArenaDuelRevive(oA));
        DelayCommand(4.0, ArenaDuelRevive(oB));
    }
    else
    {
        ArenaAnnounce("A duelist has fled the sand! The duel is void.", "as_pl_cwdsboo1");
        return;
    }
    ArenaCrowdCheer(TRUE);
}

void ArenaDuelFight(object oA, object oB)
{
    if (!GetLocalInt(ArenaArea(), "ARENA_BUSY")) return;
    SetIsTemporaryEnemy(oB, oA);
    SetIsTemporaryEnemy(oA, oB);
    ArenaAnnounce("FIGHT!", "as_cv_gongring1");
    ArenaCrowdCheer(TRUE);
    DelayCommand(2.0, ArenaDuelTick(oA, oB));
}

void main()
{
    object oUser = GetLastUsedBy();
    object oArea = ArenaArea();
    object oA = GetLocalObject(OBJECT_SELF, "DUEL_A");

    if (!GetIsPC(oUser)) return;

    // Clear stale challenger if they left the area or died
    if (GetIsObjectValid(oA) && (GetArea(oA) != oArea || GetIsDead(oA)))
    {
        DeleteLocalObject(OBJECT_SELF, "DUEL_A");
        oA = OBJECT_INVALID;
    }

    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        FloatingTextStringOnCreature("The sand is in use. Wait for the current contest to end.", oUser, FALSE);
        return;
    }

    if (!GetIsObjectValid(oA))
    {
        SetLocalObject(OBJECT_SELF, "DUEL_A", oUser);
        ArenaAnnounce(GetName(oUser) + " lays down a challenge! Who will answer at the Duelist's Mark?");
        return;
    }
    if (oA == oUser)
    {
        DeleteLocalObject(OBJECT_SELF, "DUEL_A");
        FloatingTextStringOnCreature("You withdraw your challenge.", oUser, FALSE);
        return;
    }

    // Fair-fight rule: levels must match within ARENA_DUEL_MAXDIFF (default 0 = identical),
    // and neither duelist may have unspent level-ups.
    int nDiff = GetLocalInt(OBJECT_SELF, "ARENA_DUEL_MAXDIFF");
    int nA = GetHitDice(oA);
    int nB = GetHitDice(oUser);
    if (ArenaLevelForXP(GetXP(oA)) > nA || ArenaLevelForXP(GetXP(oUser)) > nB)
    {
        ArenaAnnounce("A duelist has levels unspent! Both must finish leveling up before the duel.");
        return;
    }
    if (abs(nA - nB) > nDiff)
    {
        ArenaAnnounce("Unfair match! " + GetName(oA) + " is level " + IntToString(nA) + ", " + GetName(oUser) + " is level " + IntToString(nB)
                      + ". Visit the Statue of Ascension and choose 'Set my whole party to the same level', or pick any level.");
        return;
    }
    SetLocalObject(OBJECT_SELF, "DUEL_B", oUser);
    SetLocalInt(oArea, "ARENA_BUSY", TRUE);
    AssignCommand(oA, ClearAllActions(TRUE));
    AssignCommand(oUser, ClearAllActions(TRUE));
    AssignCommand(oA, JumpToLocation(ArenaLoc(0.0, -8.0, 0.0, 90.0)));
    AssignCommand(oUser, JumpToLocation(ArenaLoc(0.0, 8.0, 0.0, 270.0)));
    ArenaAnnounce(GetName(oA) + " versus " + GetName(oUser) + "! An honour duel at level " + IntToString(nA) + "!");
    DelayCommand(3.0, ArenaAnnounce("Three..."));
    DelayCommand(4.0, ArenaAnnounce("Two..."));
    DelayCommand(5.0, ArenaAnnounce("One..."));
    DelayCommand(6.0, ArenaDuelFight(oA, oUser));
}

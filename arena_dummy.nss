// arena_dummy  (OnDamaged: [DPS] Proving Dummy)
// Shows each hit and the total over each 6-second combat round, then heals itself.
void DummyReport(object oAttacker)
{
    int nTotal = GetLocalInt(OBJECT_SELF, "DPR_TOTAL");
    int nHits = GetLocalInt(OBJECT_SELF, "DPR_HITS");
    int nBest = GetLocalInt(oAttacker, "ARENA_DPR_BEST");
    string s = "Round total: " + IntToString(nTotal) + " damage in " + IntToString(nHits) + " hits.";
    if (nTotal > nBest)
    {
        SetLocalInt(oAttacker, "ARENA_DPR_BEST", nTotal);
        s = s + "  NEW PERSONAL BEST!";
    }
    else s = s + "  (best " + IntToString(nBest) + ")";
    FloatingTextStringOnCreature("<color=gold>" + s + "</color>", oAttacker, FALSE);
    SetLocalInt(OBJECT_SELF, "DPR_TOTAL", 0);
    SetLocalInt(OBJECT_SELF, "DPR_HITS", 0);
    SetLocalInt(OBJECT_SELF, "DPR_OPEN", FALSE);
}

void main()
{
    object oAttacker = GetLastDamager();
    int nDmg = GetTotalDamageDealt();
    SetLocalInt(OBJECT_SELF, "DPR_TOTAL", GetLocalInt(OBJECT_SELF, "DPR_TOTAL") + nDmg);
    SetLocalInt(OBJECT_SELF, "DPR_HITS", GetLocalInt(OBJECT_SELF, "DPR_HITS") + 1);
    if (GetIsPC(oAttacker)) FloatingTextStringOnCreature(IntToString(nDmg), oAttacker, FALSE);
    if (!GetLocalInt(OBJECT_SELF, "DPR_OPEN"))
    {
        SetLocalInt(OBJECT_SELF, "DPR_OPEN", TRUE);
        DelayCommand(6.0, DummyReport(oAttacker));
    }
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(nDmg), OBJECT_SELF);
}

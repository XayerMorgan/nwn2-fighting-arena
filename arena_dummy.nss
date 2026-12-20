// arena_dummy  (OnDamaged: [DPS] Proving Dummy)
// Tracks total damage over each 6-second combat round (attributing pet/ally hits
// to their PC master), persists Personal Best in ARENA_DB, then heals itself.
#include "arena_inc"

void DummyReport(object oPC)
{
    int nTotal = GetLocalInt(OBJECT_SELF, "DPR_TOTAL");
    int nHits = GetLocalInt(OBJECT_SELF, "DPR_HITS");
    if (GetIsObjectValid(oPC) && GetIsPC(oPC))
    {
        int nBest = GetCampaignInt(ARENA_DB, "DPR_BEST", oPC);
        string s = "Round total: " + IntToString(nTotal) + " damage in " + IntToString(nHits) + " hits.";
        if (nTotal > nBest)
        {
            SetCampaignInt(ARENA_DB, "DPR_BEST", nTotal, oPC);
            s = s + "  NEW PERSONAL BEST!";
        }
        else s = s + "  (best " + IntToString(nBest) + ")";
        if (nTotal > GetCampaignInt(ARENA_DB, "HOF_DPR_BEST"))
        {
            SetCampaignInt(ARENA_DB, "HOF_DPR_BEST", nTotal);
            SetCampaignString(ARENA_DB, "HOF_DPR_NAME", GetName(oPC));
            ArenaUpdateHallOfFame();
            s = s + "  NEW COLOSSEUM RECORD!";
        }
        FloatingTextStringOnCreature("<color=gold>" + s + "</color>", oPC, FALSE);
    }
    SetLocalInt(OBJECT_SELF, "DPR_TOTAL", 0);
    SetLocalInt(OBJECT_SELF, "DPR_HITS", 0);
    SetLocalInt(OBJECT_SELF, "DPR_OPEN", FALSE);
}

void main()
{
    object oAttacker = GetLastDamager();
    object oOwner = oAttacker;
    if (!GetIsPC(oOwner) && GetIsObjectValid(GetMaster(oOwner)))
        oOwner = GetMaster(oOwner);

    int nDmg = GetTotalDamageDealt();
    SetLocalInt(OBJECT_SELF, "DPR_TOTAL", GetLocalInt(OBJECT_SELF, "DPR_TOTAL") + nDmg);
    SetLocalInt(OBJECT_SELF, "DPR_HITS", GetLocalInt(OBJECT_SELF, "DPR_HITS") + 1);
    if (GetIsPC(oOwner)) FloatingTextStringOnCreature(IntToString(nDmg), oOwner, FALSE);
    if (!GetLocalInt(OBJECT_SELF, "DPR_OPEN"))
    {
        SetLocalInt(OBJECT_SELF, "DPR_OPEN", TRUE);
        DelayCommand(6.0, DummyReport(oOwner));
    }
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(nDmg), OBJECT_SELF);
}

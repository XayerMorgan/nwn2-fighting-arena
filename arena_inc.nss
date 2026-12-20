// arena_inc
// Shared helpers for the Colosseum (area tag "Area1").
// The coliseum placeable sits at ARENA_CX, ARENA_CY. If you move it in the
// Toolset, update these two values so spawns, duel marks and spectators follow.

const string ARENA_VERSION = "1.5.0";
const float ARENA_CX = 200.0;
const float ARENA_CY = 200.0;
const string ARENA_AREA_TAG = "Area1";
const string ARENA_SPECTATOR_TAG = "ARENA_SPECTATOR";
const string ARENA_HERALD_TAG = "ARENA_HERALD";
const string ARENA_FOE_TAG = "ARENA_FOE";
const string ARENA_DB = "ARENA_COLOSSEUM";
const string ARENA_TRIALS_TAG = "ARENA_ST_TRIALS";

// Trial flags (bitmask stored on the area as ARENA_TRIALS)
const int TRIAL_NOMAGIC = 1;   // challengers cannot cast arcane or divine spells
const int TRIAL_FIRE    = 2;   // fire jets erupt across the sand
const int TRIAL_IRON    = 4;   // foes gain bonus hit points
const int TRIAL_FRENZY  = 8;   // foes are hasted
const int TRIAL_BARE    = 16;  // challengers lose 5 AC

// Difficulty modes
const int DIFF_EASY      = 0;
const int DIFF_NORMAL    = 1;
const int DIFF_CHALLENGE = 2;

// Default 5-minute draw timer (300 seconds)
const int ARENA_DRAW_LIMIT = 300;

// Forward declarations
void ArenaDraw();
void ArenaScaleFoe(object oFoe);
void ArenaAssessPartyPower(object oUser);
void ArenaRefreshTokens(object oPC);
int ArenaTrialBonus();

object ArenaArea()
{
    return GetObjectByTag(ARENA_AREA_TAG);
}

// The player using a station. Stations run either from OnUsed or on behalf of a
// player via the Herald's Horn, which stores the player as ARENA_PROXY_USER.
object ArenaUser()
{
    object oProxy = GetLocalObject(OBJECT_SELF, "ARENA_PROXY_USER");
    if (GetIsObjectValid(oProxy)) return oProxy;
    return GetLastUsedBy();
}

// The walkmesh is cut into 10 m pathing tiles. A creature placed exactly on a tile
// seam (x or y a multiple of 10) cannot plan a path until something nudges it, so
// every arena position is kept at least 0.7 m off the nearest seam.
float ArenaOffSeam(float f)
{
    float r = f - IntToFloat(FloatToInt(f / 10.0)) * 10.0;
    if (r < 0.7) return f + (0.7 - r);
    if (r > 9.3) return f - (r - 9.3);
    return f;
}

// Location relative to the coliseum centre. fFacing in degrees.
location ArenaLoc(float fX, float fY, float fZ = 0.0, float fFacing = 90.0)
{
    return Location(ArenaArea(), Vector(ArenaOffSeam(ARENA_CX + fX), ArenaOffSeam(ARENA_CY + fY), fZ), fFacing);
}

// Facing (degrees) from a point toward the arena centre.
float ArenaFaceCentre(float fX, float fY)
{
    return VectorToAngle(Vector(-fX, -fY, 0.0));
}

void ArenaSound(string sSound)
{
    object oHerald = GetObjectByTag(ARENA_HERALD_TAG);
    if (GetIsObjectValid(oHerald))
        AssignCommand(oHerald, PlaySound(sSound));
    else
        PlaySound(sSound);
}

// Herald shouts a line; every PC in the arena also gets it as floating text.
void ArenaAnnounce(string sText, string sSound = "")
{
    object oHerald = GetObjectByTag(ARENA_HERALD_TAG);
    if (GetIsObjectValid(oHerald))
        AssignCommand(oHerald, SpeakString(sText, TALKVOLUME_SHOUT));

    object oArea = ArenaArea();
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
            FloatingTextStringOnCreature("<color=gold>" + sText + "</color>", oPC, FALSE);
        oPC = GetNextPC();
    }
    if (sSound != "") ArenaSound(sSound);
}

void ArenaSpectatorCheer(object oSpec)
{
    int nRoll = Random(4);
    int nAnim = ANIMATION_FIREFORGET_VICTORY1;
    if (nRoll == 1) nAnim = ANIMATION_FIREFORGET_VICTORY2;
    else if (nRoll == 2) nAnim = ANIMATION_FIREFORGET_VICTORY3;
    else if (nRoll == 3) nAnim = ANIMATION_FIREFORGET_TAUNT;
    AssignCommand(oSpec, ClearAllActions());
    AssignCommand(oSpec, ActionPlayAnimation(nAnim));

    if (Random(3) == 0)
    {
        string sBark = "Blood and glory!";
        switch (Random(6))
        {
            case 0: sBark = "Blood and glory!"; break;
            case 1: sBark = "Again! Again!"; break;
            case 2: sBark = "Did you see that?!"; break;
            case 3: sBark = "Show them steel!"; break;
            case 4: sBark = "Huzzah!"; break;
            case 5: sBark = "My coin is on the champion!"; break;
        }
        AssignCommand(oSpec, SpeakString(sBark));
    }
}

// Crowd roars and every spectator cheers with a short random stagger.
void ArenaCrowdCheer(int bBig = TRUE)
{
    if (bBig) ArenaSound("as_pl_crwdroar" + IntToString(Random(3) + 1));
    else ArenaSound("as_pl_cheeringm" + IntToString(Random(4) + 1));
    int i = 0;
    object oSpec = GetObjectByTag(ARENA_SPECTATOR_TAG, i);
    while (GetIsObjectValid(oSpec))
    {
        DelayCommand(IntToFloat(Random(15)) / 10.0, ArenaSpectatorCheer(oSpec));
        i++;
        oSpec = GetObjectByTag(ARENA_SPECTATOR_TAG, i);
    }
}

// Hostile arena foes must stay neutral with the crowd in the stands.
void ArenaPacifyCrowd(object oFoe)
{
    // Every creature in the area that is not a player, a player's ally or another
    // foe is kept neutral with the foe, both ways: spectators, townsfolk,
    // guards, the Bookmaker, the Captain and the herald stay out of the fight.
    object oArea = GetArea(oFoe);
    object o = GetFirstObjectInArea(oArea);
    while (GetIsObjectValid(o))
    {
        if (GetObjectType(o) == OBJECT_TYPE_CREATURE && o != oFoe
            && !GetIsPC(o) && !GetIsPC(GetMaster(o))
            && GetTag(o) != ARENA_FOE_TAG && GetTag(o) != "ARENA_ALLY")
        {
            ClearPersonalReputation(o, oFoe);
            ClearPersonalReputation(oFoe, o);
            SetIsTemporaryNeutral(o, oFoe, FALSE);
            SetIsTemporaryNeutral(oFoe, o, FALSE);
        }
        o = GetNextObjectInArea(oArea);
    }
}

object ArenaSpawnFoe(string sResRef, float fX, float fY, float fFacing)
{
    location lLoc = ArenaLoc(fX, fY, 0.0, fFacing);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_SUMMON_MONSTER_3), lLoc);
    object oFoe = CreateObject(OBJECT_TYPE_CREATURE, sResRef, lLoc, TRUE, ARENA_FOE_TAG);
    if (GetIsObjectValid(oFoe))
    {
        ChangeToStandardFaction(oFoe, STANDARD_FACTION_HOSTILE);
        ArenaPacifyCrowd(oFoe);
        ArenaScaleFoe(oFoe);
        int nTrials = GetLocalInt(ArenaArea(), "ARENA_TRIALS");
        if (nTrials & TRIAL_IRON)
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectTemporaryHitpoints(GetMaxHitPoints(oFoe) / 2 + 10)), oFoe);
        if (nTrials & TRIAL_FRENZY)
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectHaste()), oFoe);
    }
    return oFoe;
}

int ArenaFoesAlive()
{
    int nAlive = 0;
    int i = 0;
    object oFoe = GetObjectByTag(ARENA_FOE_TAG, i);
    while (GetIsObjectValid(oFoe))
    {
        if (!GetIsDead(oFoe)) nAlive++;
        i++;
        oFoe = GetObjectByTag(ARENA_FOE_TAG, i);
    }
    return nAlive;
}

int ArenaPCsInside()
{
    int n = 0;
    object oArea = ArenaArea();
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea && !GetIsDead(oPC)) n++;
        oPC = GetNextPC();
    }
    return n;
}

void ArenaRewardPCs(int nGold)
{
    object oArea = ArenaArea();
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
        {
            GiveGoldToCreature(oPC, nGold);
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_X), oPC);
            ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC)), oPC);
        }
        oPC = GetNextPC();
    }
}

// Remove leftover foes (used when a challenge is abandoned).
void ArenaClearFoes()
{
    int i = 0;
    object oFoe = GetObjectByTag(ARENA_FOE_TAG, i);
    while (GetIsObjectValid(oFoe))
    {
        DestroyObject(oFoe, 0.2);
        i++;
        oFoe = GetObjectByTag(ARENA_FOE_TAG, i);
    }
}

// Remove leftover foes only if no new fight has started since nFight.
void ArenaClearFoesIfFight(int nFight)
{
    object oArea = ArenaArea();
    if (GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (GetLocalInt(oArea, "ARENA_FIGHT_ID") != nFight) return;
    ArenaClearFoes();
}

// ===================================================================== DIFFICULTY, TIMER & GEAR PARITY

int ArenaTimerEnabled()
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_TIMER_LOADED"))
    {
        SetLocalInt(oArea, "ARENA_TIMER_LOADED", TRUE);
        SetLocalInt(oArea, "ARENA_TIMER_OFF", GetCampaignInt(ARENA_DB, "TIMER_DISABLED"));
    }
    return !GetLocalInt(oArea, "ARENA_TIMER_OFF");
}

void ArenaToggleTimer(object oPC)
{
    object oArea = ArenaArea();
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "Match timer cannot be changed while a contest is under way.");
        return;
    }
    int bNowOff = ArenaTimerEnabled();
    SetLocalInt(oArea, "ARENA_TIMER_LOADED", TRUE);
    SetLocalInt(oArea, "ARENA_TIMER_OFF", bNowOff);
    SetCampaignInt(ARENA_DB, "TIMER_DISABLED", bNowOff);
    if (bNowOff)
        FloatingTextStringOnCreature("<color=gold>5-Minute Match Clock: OFF (no time limit)</color>", oPC, FALSE);
    else
        FloatingTextStringOnCreature("<color=gold>5-Minute Match Clock: ON (draw & reset at 5:00)</color>", oPC, FALSE);
    ArenaRefreshTokens(oPC);
}

int ArenaGetDifficulty()
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_DIFF_LOADED"))
    {
        SetLocalInt(oArea, "ARENA_DIFF_LOADED", TRUE);
        if (GetCampaignInt(ARENA_DB, "DIFF_SAVED"))
            SetLocalInt(oArea, "ARENA_DIFF", GetCampaignInt(ARENA_DB, "DIFF_MODE"));
        else
            SetLocalInt(oArea, "ARENA_DIFF", DIFF_NORMAL);
    }
    return GetLocalInt(oArea, "ARENA_DIFF");
}

string ArenaDifficultyName(int nDiff)
{
    if (nDiff == DIFF_EASY) return "Easy";
    if (nDiff == DIFF_CHALLENGE) return "Challenge (Gear Parity)";
    return "Normal";
}

int ArenaGetChallengeRank(object oPC)
{
    if (!GetIsObjectValid(oPC)) return 1;
    int nRank = GetCampaignInt(ARENA_DB, "CHALLENGE_RANK", oPC);
    if (nRank < 1) nRank = 1;
    return nRank;
}

void ArenaCycleDifficulty(object oPC)
{
    object oArea = ArenaArea();
    if (GetLocalInt(oArea, "ARENA_BUSY"))
    {
        SendMessageToPC(oPC, "Difficulty cannot be changed while a contest is under way.");
        return;
    }
    int nDiff = ArenaGetDifficulty() + 1;
    if (nDiff > DIFF_CHALLENGE) nDiff = DIFF_EASY;
    SetLocalInt(oArea, "ARENA_DIFF_LOADED", TRUE);
    SetLocalInt(oArea, "ARENA_DIFF", nDiff);
    SetCampaignInt(ARENA_DB, "DIFF_SAVED", TRUE);
    SetCampaignInt(ARENA_DB, "DIFF_MODE", nDiff);
    string sMsg = "Difficulty set to: " + ArenaDifficultyName(nDiff);
    if (nDiff == DIFF_CHALLENGE)
        sMsg = sMsg + " [Rank " + IntToString(ArenaGetChallengeRank(oPC)) + "]";
    FloatingTextStringOnCreature("<color=gold>" + sMsg + "</color>", oPC, FALSE);
    ArenaRefreshTokens(oPC);
}

void ArenaResetChallengeRank(object oPC)
{
    if (!GetIsObjectValid(oPC)) return;
    SetCampaignInt(ARENA_DB, "CHALLENGE_RANK", 1, oPC);
    FloatingTextStringOnCreature("<color=gold>Challenge Rank reset to 1.</color>", oPC, FALSE);
    ArenaRefreshTokens(oPC);
}

int ArenaRewardMultiplier(object oPC)
{
    int nMult = ArenaTrialBonus();
    int nDiff = ArenaGetDifficulty();
    if (nDiff == DIFF_EASY)
        nMult = (nMult * 75) / 100;
    else if (nDiff == DIFF_CHALLENGE)
    {
        int nRank = ArenaGetChallengeRank(oPC);
        nMult = (nMult * (100 + 25 * nRank)) / 100;
    }
    return nMult;
}

string ArenaSettingsSummary(object oPC)
{
    int nDiff = ArenaGetDifficulty();
    string s = "Fighting Arena v" + ARENA_VERSION + " | Difficulty: " + ArenaDifficultyName(nDiff);
    if (nDiff == DIFF_CHALLENGE)
        s = s + " (Rank " + IntToString(ArenaGetChallengeRank(oPC)) + ")";
    s = s + "\n5-Minute Match Clock: ";
    if (ArenaTimerEnabled()) s = s + "ON (Draw & Reset at 5:00; wager lost on draw)";
    else s = s + "OFF (No time limit)";
    return s;
}

// Inspects the challenger's party (level, AB, AC, HP, estimated DPR, party size)
// for Tale-of-the-Tape reporting and balanced scaling across all difficulty modes.
void ArenaAssessPartyPower(object oUser)
{
    object oArea = ArenaArea();
    int nMaxHD = 1;
    int nMaxAC = 10;
    int nMaxAB = 1;
    int nTotalHP = 0;
    int nPCCount = 0;
    int nPartySize = 0;
    int nBestDPR = 8;

    object oM = GetFirstFactionMember(oUser, FALSE);
    while (GetIsObjectValid(oM))
    {
        if ((GetArea(oM) == oArea || GetArea(oM) == GetArea(oUser)) && !GetIsDead(oM))
        {
            nPartySize++;
            int nHD = GetHitDice(oM);
            int nAC = GetAC(oM);
            if (nHD > nMaxHD) nMaxHD = nHD;
            if (nAC > nMaxAC) nMaxAC = nAC;

            // Estimate effective Attack Bonus (BAB + best STR/DEX mod + weapon bonus)
            int nBAB = GetBaseAttackBonus(oM);
            int nStrMod = GetAbilityModifier(ABILITY_STRENGTH, oM);
            int nDexMod = GetAbilityModifier(ABILITY_DEXTERITY, oM);
            int nStatMod = (nStrMod > nDexMod) ? nStrMod : nDexMod;
            if (nStatMod < 0) nStatMod = 0;
            int nWepBonus = 0;
            object oWep = GetItemInSlot(INVENTORY_SLOT_RIGHTHAND, oM);
            if (GetIsObjectValid(oWep))
            {
                itemproperty ip = GetFirstItemProperty(oWep);
                while (GetIsItemPropertyValid(ip))
                {
                    int nType = GetItemPropertyType(ip);
                    if (nType == ITEM_PROPERTY_ENHANCEMENT_BONUS || nType == ITEM_PROPERTY_ATTACK_BONUS)
                    {
                        int nVal = GetItemPropertyCostTableValue(ip);
                        if (nVal > nWepBonus) nWepBonus = nVal;
                    }
                    ip = GetNextItemProperty(oWep);
                }
            }
            int nAB = nBAB + nStatMod + nWepBonus;
            if (nAB > nMaxAB) nMaxAB = nAB;

            // Estimate realistic Damage Per Round (attacks/round * avg hit dmg * ~65% hit rate)
            int nAPR = 1 + ((nBAB - 1) / 5);
            if (nAPR < 1) nAPR = 1;
            if (nAPR > 4) nAPR = 4;
            int nAvgHit = 6 + nStatMod + nWepBonus;
            int nDPR = (nAPR * nAvgHit * 65) / 100;
            if (nDPR < 6) nDPR = 6;
            if (nDPR > nBestDPR) nBestDPR = nDPR;

            if (GetIsPC(oM))
            {
                nPCCount++;
                nTotalHP = nTotalHP + GetMaxHitPoints(oM);
            }
        }
        oM = GetNextFactionMember(oUser, FALSE);
    }
    if (nPartySize < 1) nPartySize = 1;
    int nAvgHP = (nPCCount > 0) ? (nTotalHP / nPCCount) : GetMaxHitPoints(oUser);
    if (nAvgHP < 20) nAvgHP = 20;

    // Level-anchored monster tier (1..7) so foe base damage/spells stay fair for party HP
    int nLevelTier = 1;
    if (nMaxHD >= 23)      nLevelTier = 7;
    else if (nMaxHD >= 18) nLevelTier = 6;
    else if (nMaxHD >= 14) nLevelTier = 5;
    else if (nMaxHD >= 10) nLevelTier = 4;
    else if (nMaxHD >= 7)  nLevelTier = 3;
    else if (nMaxHD >= 4)  nLevelTier = 2;

    // Scale party DPR slightly for hired allies/companions
    int nPartyDPR = nBestDPR + ((nPartySize - 1) * nBestDPR) / 2;

    SetLocalInt(oArea, "ARENA_PARTY_HD", nMaxHD);
    SetLocalInt(oArea, "ARENA_PARTY_AC", nMaxAC);
    SetLocalInt(oArea, "ARENA_PARTY_AB", nMaxAB);
    SetLocalInt(oArea, "ARENA_PARTY_HP", nAvgHP);
    SetLocalInt(oArea, "ARENA_PARTY_DPR", nPartyDPR);
    SetLocalInt(oArea, "ARENA_PARTY_SIZE", nPartySize);
    SetLocalInt(oArea, "ARENA_PARITY_TIER", nLevelTier);
    SetLocalObject(oArea, "ARENA_ACTIVE_LEADER", oUser);
}

// Target monster tier (1-7) adjusted for current Difficulty Mode.
int ArenaTargetTier(int nBaseTier)
{
    int nDiff = ArenaGetDifficulty();
    int nTier = nBaseTier;
    object oArea = ArenaArea();
    int nLevelTier = GetLocalInt(oArea, "ARENA_PARITY_TIER");
    if (nLevelTier < 1) nLevelTier = 1;

    if (nDiff == DIFF_EASY)
    {
        nTier = nLevelTier - 1;
    }
    else if (nDiff == DIFF_CHALLENGE)
    {
        int nRank = ArenaGetChallengeRank(GetLocalObject(oArea, "ARENA_ACTIVE_LEADER"));
        // Stay strictly at LevelTier for Ranks 1-3 (true parity!), then +1 tier every 3 ranks (max +2)
        int nBonusTier = (nRank - 1) / 3;
        if (nBonusTier > 2) nBonusTier = 2;
        int nCap = nLevelTier + nBonusTier;
        if (nCap > 7) nCap = 7;
        int nChalTier = nLevelTier + nBonusTier;
        if (nBaseTier > nChalTier) nChalTier = nBaseTier;
        if (nChalTier > nCap) nChalTier = nCap;
        nTier = nChalTier;
    }
    if (nTier < 1) nTier = 1;
    if (nTier > 7) nTier = 7;
    return nTier;
}

// Applies Easy / Normal / Challenge DPR-calibrated scaling to a foe.
void ArenaScaleFoe(object oFoe)
{
    if (!GetIsObjectValid(oFoe)) return;
    int nDiff = ArenaGetDifficulty();
    object oArea = ArenaArea();
    int nPartyAC  = GetLocalInt(oArea, "ARENA_PARTY_AC");
    int nPartyAB  = GetLocalInt(oArea, "ARENA_PARTY_AB");
    int nPartyHP  = GetLocalInt(oArea, "ARENA_PARTY_HP");
    int nPartyHD  = GetLocalInt(oArea, "ARENA_PARTY_HD");
    int nPartyDPR = GetLocalInt(oArea, "ARENA_PARTY_DPR");
    if (nPartyAC < 12)  nPartyAC = 15;
    if (nPartyAB < 1)   nPartyAB = 5;
    if (nPartyHP < 20)  nPartyHP = 50;
    if (nPartyHD < 1)   nPartyHD = 5;
    if (nPartyDPR < 6)  nPartyDPR = 10;

    if (nDiff == DIFF_EASY)
    {
        // Fast, heroic pacing: lower foe AC/AB/saves, never a slog
        int nCurAC = GetAC(oFoe);
        int nMaxEasyAC = nPartyAB + 6;
        if (nCurAC > nMaxEasyAC)
        {
            int nDrop = nCurAC - nMaxEasyAC;
            if (nDrop > 15) nDrop = 15;
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectACDecrease(nDrop)), oFoe);
        }
        else
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectACDecrease(2)), oFoe);
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackDecrease(2)), oFoe);
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectSavingThrowDecrease(SAVING_THROW_ALL, 1)), oFoe);
        return;
    }

    if (nDiff == DIFF_NORMAL)
    {
        // Normal: honest level-matched feel with soft AC/AB safety rails so neither side gets steamrolled
        int nCurAC = GetAC(oFoe);
        int nMaxNormAC = nPartyAB + 9;
        if (nCurAC > nMaxNormAC)
        {
            int nDrop = nCurAC - nMaxNormAC;
            if (nDrop > 15) nDrop = 15;
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectACDecrease(nDrop)), oFoe);
        }
        int nFoeEstAB = GetBaseAttackBonus(oFoe) + (GetHitDice(oFoe) / 3) + 2;
        int nMaxNormAB = nPartyAC - 13;
        if (nFoeEstAB > nMaxNormAB + 2)
        {
            int nDropAB = nFoeEstAB - nMaxNormAB;
            if (nDropAB > 10) nDropAB = 10;
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackDecrease(nDropAB)), oFoe);
        }
        return;
    }

    // DIFF_CHALLENGE: Fair, Competitive 4-Dial Parity + Smooth Rank Escalation
    object oLeader = GetLocalObject(oArea, "ARENA_ACTIVE_LEADER");
    int nRank = ArenaGetChallengeRank(oLeader);
    int nPartySize = GetLocalInt(oArea, "ARENA_PARTY_SIZE");
    if (nPartySize < 1) nPartySize = 1;

    // DIAL 1 — Foe AC tuned to Player AB:
    // Rank 1 targets (Player AB + 6) -> player hits on 6+ (~75% hit rate, crisp combat).
    // Climbs +1 AC per rank (capped at Player AB + 12).
    int nTargetFoeAC = nPartyAB + 5 + nRank;
    if (nTargetFoeAC > nPartyAB + 12) nTargetFoeAC = nPartyAB + 12;
    int nCurFoeAC = GetAC(oFoe);
    int nACDiff = nTargetFoeAC - nCurFoeAC;
    if (nACDiff > 0)
    {
        if (nACDiff > 20) nACDiff = 20;
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectACIncrease(nACDiff)), oFoe);
    }
    else if (nACDiff < 0)
    {
        int nDrop = -nACDiff;
        if (nDrop > 20) nDrop = 20;
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectACDecrease(nDrop)), oFoe);
    }

    // DIAL 2 — Foe AB tuned to Player AC:
    // Solo Rank 1 targets (Player AC - 15) -> ~30% hit rate (competitive against 2-3 foes without melting you).
    // Party Rank 1 targets (Player AC - 14) -> ~35% hit rate. Climbs +1 AB per Challenge Rank.
    int nFoeEstAB = GetBaseAttackBonus(oFoe) + (GetHitDice(oFoe) / 3) + 2;
    int nABOffset = (nPartySize == 1) ? 16 : 15;
    int nTargetFoeAB = nPartyAC - nABOffset + nRank;
    int nABDiff = nTargetFoeAB - nFoeEstAB;
    if (nABDiff > 0)
    {
        if (nABDiff > 20) nABDiff = 20;
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackIncrease(nABDiff)), oFoe);
    }
    else if (nABDiff < -1)
    {
        int nDropAB = -nABDiff;
        if (nDropAB > 12) nDropAB = 12;
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectAttackDecrease(nDropAB)), oFoe);
    }

    // DIAL 3 — DPR-Calibrated HP (~2.3 rounds of player DPR per foe at Rank 1, scaling smoothly with Rank):
    int nTargetHP = (nPartyDPR * 2) + ((nPartyDPR * nRank) / 3);
    int nBaseHP = GetMaxHitPoints(oFoe);
    if (nTargetHP > nBaseHP)
    {
        int nBonusHP = nTargetHP - nBaseHP;
        if (nBonusHP > 300) nBonusHP = 300;
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectTemporaryHitpoints(nBonusHP)), oFoe);
    }

    // DIAL 4 — Gentle Damage & Saves (clean at Rank 1-3, ramps up Rank 4+):
    if (nRank >= 6 && nPartyHP >= 110)
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectDamageIncrease(DAMAGE_BONUS_2, DAMAGE_TYPE_BLUDGEONING)), oFoe);
    else if (nRank >= 4 && nPartyHP >= 75)
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectDamageIncrease(DAMAGE_BONUS_1, DAMAGE_TYPE_BLUDGEONING)), oFoe);

    int nSave = (nRank - 1) / 2;
    if (nSave > 8) nSave = 8;
    if (nSave > 0)
        ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectSavingThrowIncrease(SAVING_THROW_ALL, nSave)), oFoe);

    // Escalating affixes: clean at Rank 1-2, light at Rank 3-4, stronger at Rank 5+
    if (nRank >= 3)
    {
        int nAffix = (nRank >= 5) ? Random(4) : Random(2);
        if (nAffix == 0)
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectRegenerate(1 + nRank / 2, 6.0)), oFoe);
        else if (nAffix == 1)
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectDamageReduction(2 + nRank / 2, DAMAGE_POWER_PLUS_ONE, 0)), oFoe);
        else if (nAffix == 2)
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectHaste()), oFoe);
        else
            ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectSpellResistanceIncrease(10 + nPartyHD + nRank)), oFoe);
    }
}

// ===================================================================== RANDOMIZED MONSTER & BOSS POOLS

// Verified NWN2 creature resrefs across 7 power tiers (10 per tier).
string ArenaPickRandomFoe(int nTier)
{
    if (nTier < 1) nTier = 1;
    if (nTier > 7) nTier = 7;
    int r = Random(10);
    if (nTier == 1)
    {
        switch (r)
        {
            case 0: return "c_skeleton";
            case 1: return "c_zombie";
            case 2: return "c_goblin";
            case 3: return "c_kobold";
            case 4: return "c_gnoll";
            case 5: return "c_dogwolf";
            case 6: return "c_ratdire";
            case 7: return "c_badger";
            case 8: return "c_beetlefire";
            default: return "c_halforc";
        }
    }
    if (nTier == 2)
    {
        switch (r)
        {
            case 0: return "c_orc";
            case 1: return "c_bugbear";
            case 2: return "c_dogwolfdire";
            case 3: return "c_ghoul";
            case 4: return "c_worg";
            case 5: return "c_boardire";
            case 6: return "c_shadow";
            case 7: return "c_spidgiant";
            case 8: return "c_beetlebomb";
            default: return "c_orccleric";
        }
    }
    if (nTier == 3)
    {
        switch (r)
        {
            case 0: return "c_ogre";
            case 1: return "c_werewolf";
            case 2: return "c_gargoyle";
            case 3: return "c_wight";
            case 4: return "c_spidphase";
            case 5: return "c_beetlestag";
            case 6: return "c_drow";
            case 7: return "c_orcchief";
            case 8: return "c_skeletonwarrior";
            default: return "c_yuanti_pureblood";
        }
    }
    if (nTier == 4)
    {
        switch (r)
        {
            case 0: return "c_troll";
            case 1: return "c_umber";
            case 2: return "c_wyvern";
            case 3: return "c_mummy";
            case 4: return "c_beardire";
            case 5: return "c_ghast";
            case 6: return "c_ogremagi";
            case 7: return "c_gith";
            case 8: return "c_spidsword";
            default: return "c_claygolem";
        }
    }
    if (nTier == 5)
    {
        switch (r)
        {
            case 0: return "c_erinyes";
            case 1: return "c_giantfrost";
            case 2: return "c_thayangolem";
            case 3: return "c_mindflayer";
            case 4: return "c_dreadwraith";
            case 5: return "c_succubus";
            case 6: return "c_bladeling";
            case 7: return "c_vampirem";
            case 8: return "c_yuanti_abomination";
            default: return "c_fiendish_spider";
        }
    }
    if (nTier == 6)
    {
        switch (r)
        {
            case 0: return "c_giantfire";
            case 1: return "c_stonegolem";
            case 2: return "c_lich";
            case 3: return "c_felltroll";
            case 4: return "c_s_vampire_warrior";
            case 5: return "c_s_vampire_warlock";
            case 6: return "c_devilhorn";
            case 7: return "c_hezrou";
            case 8: return "c_bladegol";
            default: return "c_vampireelite";
        }
    }
    // Tier 7
    switch (r)
    {
        case 0: return "c_deathknight";
        case 1: return "c_demilich";
        case 2: return "c_balor";
        case 3: return "c_blackdragon";
        case 4: return "c_bluedragon";
        case 5: return "c_reddragon";
        case 6: return "c_devilhorn";
        case 7: return "c_felltroll";
        case 8: return "c_s_vampire_warrior";
        default: return "c_s_vampire_warlock";
    }
    return "c_s_vampire_warlock";
}

string ArenaThemeName(int nTheme)
{
    switch (nTheme)
    {
        case 0: return "The Restless Dead";
        case 1: return "Warband of the Wastes";
        case 2: return "Beasts of the Wild";
        case 3: return "Raiders of the Underdark";
        case 4: return "Giants and Constructs";
        case 5: return "Planar Incursion";
        default: return "Menagerie of Chaos";
    }
    return "Menagerie of Chaos";
}

// Picks a creature matching a wave theme (0..5) or mixed (6), scaled to tier (1..7).
string ArenaPickThemedFoe(int nTheme, int nTier)
{
    int r = Random(3);
    if (nTheme == 0) // Undead
    {
        if (nTier <= 1) return (r == 0) ? "c_skeleton" : ((r == 1) ? "c_zombie" : "c_skeleton7");
        if (nTier == 2) return (r == 0) ? "c_ghoul" : ((r == 1) ? "c_shadow" : "c_skeleton9");
        if (nTier == 3) return (r == 0) ? "c_wight" : ((r == 1) ? "c_skeletonwarrior" : "c_ghast");
        if (nTier == 4) return (r == 0) ? "c_mummy" : ((r == 1) ? "c_wraith" : "c_ghast");
        if (nTier == 5) return (r == 0) ? "c_dreadwraith" : ((r == 1) ? "c_vampirem" : "c_vampiref");
        if (nTier == 6) return (r == 0) ? "c_lich" : ((r == 1) ? "c_s_vampire_warrior" : "c_s_vampire_warlock");
        return (r == 0) ? "c_deathknight" : ((r == 1) ? "c_demilich" : "c_vampireelite");
    }
    if (nTheme == 1) // Greenskins & Raiders
    {
        if (nTier <= 1) return (r == 0) ? "c_goblin" : ((r == 1) ? "c_gnoll" : "c_kobold");
        if (nTier == 2) return (r == 0) ? "c_orc" : ((r == 1) ? "c_bugbear" : "c_orccleric");
        if (nTier == 3) return (r == 0) ? "c_ogre" : ((r == 1) ? "c_orcchief" : "c_bugbear");
        if (nTier == 4) return (r == 0) ? "c_troll" : ((r == 1) ? "c_ogremagi" : "c_ogre");
        if (nTier == 5) return (r == 0) ? "c_giantfrost" : ((r == 1) ? "c_felltroll" : "c_ogremagi");
        return (r == 0) ? "c_giantfire" : ((r == 1) ? "c_felltroll" : "c_giantfrost");
    }
    if (nTheme == 2) // Beasts & Spiders
    {
        if (nTier <= 1) return (r == 0) ? "c_dogwolf" : ((r == 1) ? "c_ratdire" : "c_beetlefire");
        if (nTier == 2) return (r == 0) ? "c_dogwolfdire" : ((r == 1) ? "c_spidgiant" : "c_worg");
        if (nTier == 3) return (r == 0) ? "c_werewolf" : ((r == 1) ? "c_spidphase" : "c_beetlestag");
        if (nTier == 4) return (r == 0) ? "c_wyvern" : ((r == 1) ? "c_beardire" : "c_spidsword");
        if (nTier == 5) return (r == 0) ? "c_umber" : ((r == 1) ? "c_fiendish_spider" : "c_wyvern");
        return (r == 0) ? "c_blackdragon" : ((r == 1) ? "c_bluedragon" : "c_reddragon");
    }
    if (nTheme == 3) // Underdark & Cult
    {
        if (nTier <= 2) return (r == 0) ? "c_spidgiant" : ((r == 1) ? "c_kobold" : "c_shadow");
        if (nTier == 3) return (r == 0) ? "c_drow" : ((r == 1) ? "c_yuanti_pureblood" : "c_spidphase");
        if (nTier == 4) return (r == 0) ? "c_yuanti_guardian" : ((r == 1) ? "c_gith" : "c_umber");
        if (nTier == 5) return (r == 0) ? "c_mindflayer" : ((r == 1) ? "c_yuanti_abomination" : "c_drow");
        return (r == 0) ? "c_mindflayer" : ((r == 1) ? "c_s_vampire_warlock" : "c_lich");
    }
    if (nTheme == 4) // Giants & Constructs
    {
        if (nTier <= 2) return (r == 0) ? "c_gargoyle" : ((r == 1) ? "c_ogre" : "c_beetlebomb");
        if (nTier == 3) return (r == 0) ? "c_gargoyle" : ((r == 1) ? "c_ogre" : "c_claygolem");
        if (nTier == 4) return (r == 0) ? "c_claygolem" : ((r == 1) ? "c_ogremagi" : "c_thayangolem");
        if (nTier == 5) return (r == 0) ? "c_thayangolem" : ((r == 1) ? "c_giantfrost" : "c_stonegolem");
        return (r == 0) ? "c_giantfire" : ((r == 1) ? "c_stonegolem" : "c_bladegol");
    }
    if (nTheme == 5) // Planar & Fiends
    {
        if (nTier <= 2) return (r == 0) ? "c_imp" : ((r == 1) ? "c_firemephit" : "c_impfire");
        if (nTier == 3) return (r == 0) ? "c_impice" : ((r == 1) ? "c_gargoyle" : "c_bladeling");
        if (nTier == 4) return (r == 0) ? "c_bladeling" : ((r == 1) ? "c_gith" : "c_erinyes");
        if (nTier == 5) return (r == 0) ? "c_erinyes" : ((r == 1) ? "c_succubus" : "c_fiendish_spider");
        if (nTier == 6) return (r == 0) ? "c_devilhorn" : ((r == 1) ? "c_hezrou" : "c_erinyes");
        return (r == 0) ? "c_balor" : ((r == 1) ? "c_devilhorn" : "c_hezrou");
    }
    return ArenaPickRandomFoe(nTier);
}

// ===================================================================== TRIALS, BETS, CROWD, HALL OF FAME

int ArenaTrialCount()
{
    int n = GetLocalInt(ArenaArea(), "ARENA_TRIALS");
    int c = 0;
    if (n & TRIAL_NOMAGIC) c++;
    if (n & TRIAL_FIRE) c++;
    if (n & TRIAL_IRON) c++;
    if (n & TRIAL_FRENZY) c++;
    if (n & TRIAL_BARE) c++;
    return c;
}

// Reward multiplier in percent: +50% per active trial.
int ArenaTrialBonus()
{
    return 100 + 50 * ArenaTrialCount();
}

string ArenaTrialsText()
{
    int n = GetLocalInt(ArenaArea(), "ARENA_TRIALS");
    string s = "";
    if (n & TRIAL_NOMAGIC) s = s + "  [ON] Silence of the Gods (no spellcasting)\n";
    if (n & TRIAL_FIRE) s = s + "  [ON] Vulcan's Breath (fire jets on the sand)\n";
    if (n & TRIAL_IRON) s = s + "  [ON] Iron Hides (foes +50% hit points)\n";
    if (n & TRIAL_FRENZY) s = s + "  [ON] Bloodfrenzy (foes hasted)\n";
    if (n & TRIAL_BARE) s = s + "  [ON] Naked Steel (challengers -5 AC)\n";
    if (s == "") s = "  No trials active.\n";
    object oPC = GetPCSpeaker();
    if (!GetIsObjectValid(oPC)) oPC = GetFirstPC();
    s = s + "\n" + ArenaSettingsSummary(oPC) + "\n";
    return s + "Reward multiplier: " + IntToString(ArenaRewardMultiplier(oPC)) + "%";
}

// ---------------------------------------------------------------- levels
int ArenaXPForLevel(int nLevel)
{
    if (nLevel < 1) nLevel = 1;
    if (nLevel > 30) nLevel = 30;
    return 500 * nLevel * (nLevel - 1);
}

int ArenaLevelForXP(int nXP)
{
    int n = 1;
    while (n < 30 && ArenaXPForLevel(n + 1) <= nXP) n++;
    return n;
}

// Remembers a character's own XP the first time the arena changes it, so they can return to it.
void ArenaSaveOwnXP(object oPC)
{
    if (!GetCampaignInt(ARENA_DB, "OWN_XP_SAVED", oPC))
    {
        SetCampaignInt(ARENA_DB, "OWN_XP", GetXP(oPC), oPC);
        SetCampaignInt(ARENA_DB, "OWN_XP_SAVED", TRUE, oPC);
    }
}

void ArenaSetLevel(object oPC, int nLevel)
{
    ArenaSaveOwnXP(oPC);
    SetXP(oPC, ArenaXPForLevel(nLevel));
    ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_RESTORATION), oPC);
    FloatingTextStringOnCreature("<color=gold>Experience set for level " + IntToString(nLevel) + ".</color>", oPC, FALSE);
    SendMessageToPC(oPC, "Open your character sheet and press Level Up for each new level. The Statue of Ascension can return you to your own level later.");
}

void ArenaRefreshTokens(object oPC)
{
    string sLv = "You are level " + IntToString(GetHitDice(oPC));
    int nXPLv = ArenaLevelForXP(GetXP(oPC));
    if (nXPLv > GetHitDice(oPC)) sLv = sLv + " (with experience for level " + IntToString(nXPLv) + ": press Level Up)";
    if (GetCampaignInt(ARENA_DB, "OWN_XP_SAVED", oPC))
        sLv = sLv + ". Your own level is saved: level " + IntToString(ArenaLevelForXP(GetCampaignInt(ARENA_DB, "OWN_XP", oPC)));
    SetCustomToken(4813, sLv + ".");
    SetCustomToken(4810, ArenaTrialsText());
    int nBet = GetLocalInt(oPC, "ARENA_BET");
    if (nBet > 0)
        SetCustomToken(4811, "Your wager: " + IntToString(nBet) + " gold on your next contest.");
    else
        SetCustomToken(4811, "You have no wager placed.");
    SetCustomToken(4812, IntToString(GetGold(oPC)));
    SetCustomToken(4814, ArenaSettingsSummary(oPC));
    int nHD = GetHitDice(oPC);
    int nWep = 1; int nAcc = 0; int nStat = 0;
    if (nHD >= 23)      { nWep = 5; nAcc = 5; nStat = 6; }
    else if (nHD >= 18) { nWep = 5; nAcc = 4; nStat = 4; }
    else if (nHD >= 14) { nWep = 4; nAcc = 3; nStat = 4; }
    else if (nHD >= 10) { nWep = 3; nAcc = 2; nStat = 2; }
    else if (nHD >= 7)  { nWep = 2; nAcc = 1; nStat = 2; }
    else if (nHD >= 4)  { nWep = 1; nAcc = 1; nStat = 0; }
    string sPar = "Level " + IntToString(nHD) + " (+" + IntToString(nWep) + " weapon & armor";
    if (nAcc > 0) sPar = sPar + ", +" + IntToString(nAcc) + " ring/amulet/cloak";
    if (nStat > 0) sPar = sPar + ", +" + IntToString(nStat) + " primary stat belt";
    sPar = sPar + ")";
    SetCustomToken(4815, sPar);
}

// Effects from trials are created by the Shrine so they can be removed cleanly.
void ArenaApplyTrialsToPC(object oPC)
{
    object oShrine = GetObjectByTag(ARENA_TRIALS_TAG);
    if (!GetIsObjectValid(oShrine)) return;
    int n = GetLocalInt(ArenaArea(), "ARENA_TRIALS");
    if (n & TRIAL_NOMAGIC)
        AssignCommand(oShrine, ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectSpellFailure(100)), oPC));
    if (n & TRIAL_BARE)
        AssignCommand(oShrine, ApplyEffectToObject(DURATION_TYPE_PERMANENT, SupernaturalEffect(EffectACDecrease(5)), oPC));
}

void ArenaRemoveTrialEffects(object oPC)
{
    object oShrine = GetObjectByTag(ARENA_TRIALS_TAG);
    effect e = GetFirstEffect(oPC);
    while (GetIsEffectValid(e))
    {
        if (GetEffectCreator(e) == oShrine) RemoveEffect(oPC, e);
        e = GetNextEffect(oPC);
    }
}

void ArenaFireJet()
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (!(GetLocalInt(oArea, "ARENA_TRIALS") & TRIAL_FIRE)) return;
    float fX = IntToFloat(Random(140) - 70) / 10.0;
    float fY = IntToFloat(Random(240) - 120) / 10.0;
    location lJet = ArenaLoc(fX, fY, 0.0, 0.0);
    ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_FLAME_M), lJet);
    DelayCommand(1.5, ApplyEffectAtLocation(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_FIREBALL), lJet));
    DelayCommand(1.6, ExecuteScript("arena_firejet", GetModule()));
    SetLocalLocation(GetModule(), "ARENA_JET_LOC", lJet);
    DelayCommand(IntToFloat(3 + Random(3)), ArenaFireJet());
}

// Resets the match clock (used between waves in multi-wave modes).
void ArenaResetWaveClock()
{
    SetLocalInt(ArenaArea(), "ARENA_SECONDS", 0);
}

// Fight clock: seconds since the current contest (or wave) began.
void ArenaClockTick(int nFight)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (GetLocalInt(oArea, "ARENA_FIGHT_ID") != nFight) return;
    int nSecs = GetLocalInt(oArea, "ARENA_SECONDS") + 1;
    SetLocalInt(oArea, "ARENA_SECONDS", nSecs);

    if (ArenaTimerEnabled())
    {
        if (nSecs == 180)
            ArenaAnnounce("Two minutes remain on the match clock!");
        else if (nSecs == 240)
            ArenaAnnounce("One minute remains! Finish the bout or it ends in a draw!", "as_cv_gongring1");
        else if (nSecs == 270)
            ArenaAnnounce("Thirty seconds remain!");
        else if (nSecs == 290)
            ArenaAnnounce("Ten seconds remain!", "as_cv_gongring2");
        else if (nSecs >= ARENA_DRAW_LIMIT)
        {
            ArenaDraw();
            return;
        }
    }
    DelayCommand(1.0, ArenaClockTick(nFight));
}

void ArenaFightBegin()
{
    object oArea = ArenaArea();
    int nFight = GetLocalInt(oArea, "ARENA_FIGHT_ID") + 1;
    SetLocalInt(oArea, "ARENA_FIGHT_ID", nFight);
    SetLocalInt(oArea, "ARENA_SECONDS", 0);
    AssignCommand(GetModule(), DelayCommand(1.0, ArenaClockTick(nFight)));
    if (GetLocalInt(oArea, "ARENA_TRIALS") & TRIAL_FIRE)
        AssignCommand(GetModule(), DelayCommand(6.0, ArenaFireJet()));

    int nDiff = ArenaGetDifficulty();
    object oLeader = GetLocalObject(oArea, "ARENA_ACTIVE_LEADER");
    int nHD   = GetLocalInt(oArea, "ARENA_PARTY_HD");
    int nAB   = GetLocalInt(oArea, "ARENA_PARTY_AB");
    int nAC   = GetLocalInt(oArea, "ARENA_PARTY_AC");
    int nHP   = GetLocalInt(oArea, "ARENA_PARTY_HP");
    int nTier = GetLocalInt(oArea, "ARENA_PARITY_TIER");
    string sMode = ArenaDifficultyName(nDiff);
    if (nDiff == DIFF_CHALLENGE)
        sMode = sMode + " Rank " + IntToString(ArenaGetChallengeRank(oLeader));

    // Always announce Tale of the Tape regardless of difficulty
    DelayCommand(0.8, ArenaAnnounce("[" + sMode + "] Lv " + IntToString(nHD)
        + " | AB +" + IntToString(nAB) + " | AC " + IntToString(nAC)
        + " | HP " + IntToString(nHP) + " | Tier " + IntToString(nTier)));

    // Practical pacing & build advice when armor/level mismatch could cause a slow fight
    if (GetIsObjectValid(oLeader) && GetIsPC(oLeader))
    {
        int nRecLv = (nAC - 14);
        if (nRecLv > 30) nRecLv = 30;
        if (nAC > 20 + nHD && nHD < 18)
        {
            DelayCommand(2.2, SendMessageToPC(oLeader, "<color=cyan>[Lanista's Advice] Your AC (" + IntToString(nAC)
                + ") is far above your level (" + IntToString(nHD) + "). Foes matched to your HP will struggle to pierce that armor, "
                + "while foes built to pierce AC " + IntToString(nAC) + " expect ~Level " + IntToString(nRecLv)
                + " HP. Try raising your level at the Statue of Ascension (or lightening your armor) for tighter, faster bouts!</color>"));
        }
        else if (nAC - nAB >= 22)
        {
            DelayCommand(2.2, SendMessageToPC(oLeader, "<color=cyan>[Lanista's Advice] Very high defense (AC " + IntToString(nAC)
                + ") paired with modest attack (+" + IntToString(nAB) + " AB) can lead to long fights. Consider boosting offense or level for faster kills.</color>"));
        }
        else if (nDiff == DIFF_CHALLENGE && nAC < 10 + nHD)
        {
            DelayCommand(2.2, SendMessageToPC(oLeader, "<color=cyan>[Lanista's Advice] Light armor (AC " + IntToString(nAC)
                + ") for Level " + IntToString(nHD) + " in Challenge Mode—stay mobile and keep healing ready!</color>"));
        }
    }

    if (ArenaTimerEnabled())
        DelayCommand(1.4, ArenaAnnounce("5-Minute Match Clock active: win before time runs out or the bout is a DRAW!"));
    if (ArenaTrialCount() > 0)
        DelayCommand(1.8, ArenaAnnounce("Trials in force: " + IntToString(ArenaTrialCount()) + ". The crowd expects blood!"));
}

// Sends the user and party (including hired allies) onto the sand and starts the contest.
void ArenaSendPartyIn(object oUser)
{
    ArenaAssessPartyPower(oUser);
    object oHere = GetArea(oUser);
    int i = 0;
    object oMember = GetFirstFactionMember(oUser, FALSE);
    while (GetIsObjectValid(oMember))
    {
        if (GetArea(oMember) == oHere || GetArea(oMember) == ArenaArea())
        {
            float fX = -2.0 + IntToFloat(i % 5);
            AssignCommand(oMember, ClearAllActions(TRUE));
            AssignCommand(oMember, JumpToLocation(ArenaLoc(fX, -10.0 - IntToFloat(i / 5), 0.0, 90.0)));
            if (GetIsPC(oMember)) ArenaApplyTrialsToPC(oMember);
            i++;
        }
        oMember = GetNextFactionMember(oUser, FALSE);
    }
    ArenaFightBegin();
}

// ---------------------------------------------------------------- Hall of Fame
void ArenaUpdateHallOfFame()
{
    object oBoard = GetObjectByTag("ARENA_HALL_OF_FAME");
    if (!GetIsObjectValid(oBoard)) return;
    string s = "THE HALL OF FAME  (Fighting Arena v" + ARENA_VERSION + ")\n\n== GRAND CHAMPIONS OF THE LADDER ==\n";
    int n = GetCampaignInt(ARENA_DB, "HOF_CHAMP_COUNT");
    int i;
    if (n == 0) s = s + "  (none yet - will you be the first?)\n";
    for (i = 1; i <= n && i <= 15; i++)
        s = s + "  " + IntToString(i) + ". " + GetCampaignString(ARENA_DB, "HOF_CHAMP_" + IntToString(i)) + "\n";
    s = s + "\n== ENDLESS WAVES RECORD ==\n";
    int nBest = GetCampaignInt(ARENA_DB, "HOF_ENDLESS_BEST");
    if (nBest == 0) s = s + "  (no record yet)\n";
    else s = s + "  Wave " + IntToString(nBest) + " - " + GetCampaignString(ARENA_DB, "HOF_ENDLESS_NAME") + "\n";
    s = s + "\n== GREATEST SINGLE WAGER WON ==\n";
    int nBet = GetCampaignInt(ARENA_DB, "HOF_BET_BEST");
    if (nBet == 0) s = s + "  (no record yet)\n";
    else s = s + "  " + IntToString(nBet) + " gold - " + GetCampaignString(ARENA_DB, "HOF_BET_NAME") + "\n";
    s = s + "\n== HIGHEST CHALLENGE RANK CLEARED ==\n";
    int nChal = GetCampaignInt(ARENA_DB, "HOF_CHALLENGE_BEST");
    if (nChal == 0) s = s + "  (none yet)\n";
    else s = s + "  Rank " + IntToString(nChal) + " - " + GetCampaignString(ARENA_DB, "HOF_CHALLENGE_NAME") + "\n";
    s = s + "\n== LONGEST WIN STREAK ==\n";
    int nStr = GetCampaignInt(ARENA_DB, "HOF_STREAK_BEST");
    if (nStr == 0) s = s + "  (none yet)\n";
    else s = s + "  " + IntToString(nStr) + " wins - " + GetCampaignString(ARENA_DB, "HOF_STREAK_NAME") + "\n";
    s = s + "\n== PROVING DUMMY DPR RECORD ==\n";
    int nDpr = GetCampaignInt(ARENA_DB, "HOF_DPR_BEST");
    if (nDpr == 0) s = s + "  (none yet)\n";
    else s = s + "  " + IntToString(nDpr) + " dmg/round - " + GetCampaignString(ARENA_DB, "HOF_DPR_NAME") + "\n";
    s = s + "\n== FASTEST 3-BOSS GAUNTLET ==\n";
    int nGnt = GetCampaignInt(ARENA_DB, "HOF_GAUNTLET_BEST");
    if (nGnt == 0) s = s + "  (none yet)\n";
    else s = s + "  " + IntToString(nGnt) + "s - " + GetCampaignString(ARENA_DB, "HOF_GAUNTLET_NAME") + "\n";
    s = s + "\n== TOTAL CONTESTS WON IN THE COLOSSEUM ==\n  " + IntToString(GetCampaignInt(ARENA_DB, "HOF_WINS"));
    SetDescription(oBoard, s);
}

// ---------------------------------------------------------------- outcomes
void ArenaSettlePC(object oPC, int nGold, int bWon)
{
    ArenaRemoveTrialEffects(oPC);
    int nBet = GetLocalInt(oPC, "ARENA_BET");
    if (nBet > 0)
    {
        DeleteLocalInt(oPC, "ARENA_BET");
        if (bWon)
        {
            int nPay = (nBet * 2 * ArenaRewardMultiplier(oPC)) / 100;
            GiveGoldToCreature(oPC, nPay);
            FloatingTextStringOnCreature("<color=gold>The Bookmaker pays out " + IntToString(nPay) + " gold!</color>", oPC, FALSE);
            if (nPay > GetCampaignInt(ARENA_DB, "HOF_BET_BEST"))
            {
                SetCampaignInt(ARENA_DB, "HOF_BET_BEST", nPay);
                SetCampaignString(ARENA_DB, "HOF_BET_NAME", GetName(oPC));
            }
        }
        else
            FloatingTextStringOnCreature("Your wager of " + IntToString(nBet) + " gold is lost.", oPC, FALSE);
    }
    if (bWon && nGold > 0)
    {
        GiveGoldToCreature(oPC, nGold);
        ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_HEALING_X), oPC);
        ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oPC)), oPC);
    }
}

void ArenaVictory(string sLine, int nGold)
{
    object oArea = ArenaArea();
    SetLocalInt(oArea, "ARENA_BUSY", FALSE);
    int nSecs = GetLocalInt(oArea, "ARENA_SECONDS");
    object oLeader = GetLocalObject(oArea, "ARENA_ACTIVE_LEADER");
    nGold = (nGold * ArenaRewardMultiplier(oLeader)) / 100;

    ArenaAnnounce(sLine);
    ArenaCrowdCheer(TRUE);
    DelayCommand(2.5, ArenaCrowdCheer(FALSE));

    // Escalate Challenge Rank on victory in Challenge Mode
    int bChal = (ArenaGetDifficulty() == DIFF_CHALLENGE);
    if (bChal)
    {
        object oCPC = GetFirstPC();
        while (GetIsObjectValid(oCPC))
        {
            if (GetArea(oCPC) == oArea)
            {
                int nCleared = ArenaGetChallengeRank(oCPC);
                SetCampaignInt(ARENA_DB, "CHALLENGE_RANK", nCleared + 1, oCPC);
                if (nCleared > GetCampaignInt(ARENA_DB, "HOF_CHALLENGE_BEST"))
                {
                    SetCampaignInt(ARENA_DB, "HOF_CHALLENGE_BEST", nCleared);
                    SetCampaignString(ARENA_DB, "HOF_CHALLENGE_NAME", GetName(oCPC));
                }
                DelayCommand(2.0, FloatingTextStringOnCreature("<color=gold>Challenge Rank cleared! Next Challenge Rank: " + IntToString(nCleared + 1) + "</color>", oCPC, FALSE));
            }
            oCPC = GetNextPC();
        }
    }

    // Crowd favour: fast wins earn thrown purses, slow ones earn jeers.
    int nFavour = 0;
    if (nSecs > 0 && nSecs <= 40)
    {
        nFavour = nGold / 2 + 25;
        DelayCommand(3.0, ArenaAnnounce("A swift kill! The crowd showers the sand with coins!"));
        DelayCommand(3.5, ArenaCrowdCheer(TRUE));
    }
    else if (nSecs >= 180)
        DelayCommand(3.0, ArenaAnnounce("The crowd jeers at such a slow, plodding contest!", "as_pl_cwdsboo1"));

    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
        {
            int nStreak = GetLocalInt(oPC, "ARENA_STREAK") + 1;
            SetLocalInt(oPC, "ARENA_STREAK", nStreak);
            if (nStreak > GetCampaignInt(ARENA_DB, "HOF_STREAK_BEST"))
            {
                SetCampaignInt(ARENA_DB, "HOF_STREAK_BEST", nStreak);
                SetCampaignString(ARENA_DB, "HOF_STREAK_NAME", GetName(oPC));
            }
            ArenaSettlePC(oPC, nGold + nFavour, TRUE);
            string sRecap = "Victory in " + IntToString(nSecs) + "s | Streak: " + IntToString(nStreak)
                + " | +" + IntToString(nGold + nFavour) + " gp";
            DelayCommand(1.2, SendMessageToPC(oPC, "<color=gold>[Colosseum] " + sRecap + "</color>"));
            if (nStreak == 3 || nStreak == 5 || nStreak == 10)
            {
                DelayCommand(1.5, ArenaAnnounce(GetName(oPC) + " is on a " + IntToString(nStreak) + "-WIN STREAK! The stands erupt!"));
                DelayCommand(1.6, ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_FNF_LOS_HOLY_20), oPC));
            }
            if (nFavour > 0) DelayCommand(3.2, ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_GOOD_HELP), oPC));
        }
        oPC = GetNextPC();
    }
    SetCampaignInt(ARENA_DB, "HOF_WINS", GetCampaignInt(ARENA_DB, "HOF_WINS") + 1);
    ArenaUpdateHallOfFame();
    int nDoneFight = GetLocalInt(oArea, "ARENA_FIGHT_ID");
    DelayCommand(6.0, ArenaClearFoesIfFight(nDoneFight));
}

void ArenaDraw()
{
    object oArea = ArenaArea();
    SetLocalInt(oArea, "ARENA_BUSY", FALSE);
    ArenaAnnounce("TIME! Five minutes have passed - the bout is a DRAW! The arena resets!", "as_sw_x2gong2");
    ArenaClearFoes();

    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
        {
            SetLocalInt(oPC, "ARENA_STREAK", 0);
            // Lose wager on a draw and clear trial effects
            ArenaSettlePC(oPC, 0, FALSE);
            // Restore the challenger and party so the arena is cleanly reset
            object oM = GetFirstFactionMember(oPC, FALSE);
            while (GetIsObjectValid(oM))
            {
                if (GetArea(oM) == oArea)
                {
                    AssignCommand(oM, ClearAllActions(TRUE));
                    if (!GetIsDead(oM))
                    {
                        ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectHeal(GetMaxHitPoints(oM)), oM);
                        ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_RESTORATION), oM);
                    }
                }
                oM = GetNextFactionMember(oPC, FALSE);
            }
        }
        oPC = GetNextPC();
    }
}

void ArenaDefeat(string sLine)
{
    object oArea = ArenaArea();
    SetLocalInt(oArea, "ARENA_BUSY", FALSE);
    ArenaAnnounce(sLine, "as_pl_cwdsboo1");
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea)
        {
            SetLocalInt(oPC, "ARENA_STREAK", 0);
            ArenaSettlePC(oPC, 0, FALSE);
        }
        oPC = GetNextPC();
    }
    int nLostFight = GetLocalInt(oArea, "ARENA_FIGHT_ID");
    DelayCommand(5.0, ArenaClearFoesIfFight(nLostFight));
}

// Watches the sand until every foe is down, then settles the contest.
void ArenaWatchFoes(string sVictory, int nGold)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;   // cleared by hand
    if (ArenaPCsInside() == 0)
    {
        ArenaDefeat("The challenger has fallen! The crowd jeers!");
        return;
    }
    if (ArenaFoesAlive() > 0)
    {
        DelayCommand(2.0, ArenaWatchFoes(sVictory, nGold));
        return;
    }
    ArenaVictory(sVictory, nGold);
}

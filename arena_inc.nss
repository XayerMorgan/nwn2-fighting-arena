// arena_inc
// Shared helpers for the Colosseum (area tag "Area1").
// The coliseum placeable sits at ARENA_CX, ARENA_CY. If you move it in the
// Toolset, update these two values so spawns, duel marks and spectators follow.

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
    return s + "Reward multiplier: " + IntToString(ArenaTrialBonus()) + "%";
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

// Fight clock: seconds since the current contest began.
void ArenaClockTick(int nFight)
{
    object oArea = ArenaArea();
    if (!GetLocalInt(oArea, "ARENA_BUSY")) return;
    if (GetLocalInt(oArea, "ARENA_FIGHT_ID") != nFight) return;
    SetLocalInt(oArea, "ARENA_SECONDS", GetLocalInt(oArea, "ARENA_SECONDS") + 1);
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
    if (ArenaTrialCount() > 0)
        DelayCommand(1.0, ArenaAnnounce("Trials in force: " + IntToString(ArenaTrialCount()) + ". The crowd expects blood!"));
}

// Sends the user and party (including hired allies) onto the sand and starts the contest.
void ArenaSendPartyIn(object oUser)
{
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
    string s = "THE HALL OF FAME\n\n== GRAND CHAMPIONS OF THE LADDER ==\n";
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
            int nPay = (nBet * 2 * ArenaTrialBonus()) / 100;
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
    nGold = (nGold * ArenaTrialBonus()) / 100;

    ArenaAnnounce(sLine);
    ArenaCrowdCheer(TRUE);
    DelayCommand(2.5, ArenaCrowdCheer(FALSE));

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
            ArenaSettlePC(oPC, nGold + nFavour, TRUE);
            if (nFavour > 0) DelayCommand(3.2, ApplyEffectToObject(DURATION_TYPE_INSTANT, EffectVisualEffect(VFX_IMP_GOOD_HELP), oPC));
        }
        oPC = GetNextPC();
    }
    SetCampaignInt(ARENA_DB, "HOF_WINS", GetCampaignInt(ARENA_DB, "HOF_WINS") + 1);
    ArenaUpdateHallOfFame();
    DelayCommand(6.0, ArenaClearFoes());
}

void ArenaDefeat(string sLine)
{
    object oArea = ArenaArea();
    SetLocalInt(oArea, "ARENA_BUSY", FALSE);
    ArenaAnnounce(sLine, "as_pl_cwdsboo1");
    object oPC = GetFirstPC();
    while (GetIsObjectValid(oPC))
    {
        if (GetArea(oPC) == oArea) ArenaSettlePC(oPC, 0, FALSE);
        oPC = GetNextPC();
    }
    DelayCommand(5.0, ArenaClearFoes());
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

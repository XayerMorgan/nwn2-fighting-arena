// arena_onenter  (Area OnEnter for The Colosseum / area1)
// First PC to arrive fills the stands, seats the herald and guards the box.
#include "arena_inc"

void ArenaSpawnSpectator(string sResRef, float fX, float fY, float fZ, float fFacing)
{
    object oSpec = CreateObject(OBJECT_TYPE_CREATURE, sResRef, ArenaLoc(fX, fY, fZ, fFacing), FALSE, ARENA_SPECTATOR_TAG);
    if (!GetIsObjectValid(oSpec)) return;
    ChangeToStandardFaction(oSpec, STANDARD_FACTION_COMMONER);
    SetPlotFlag(oSpec, TRUE);
    AssignCommand(oSpec, SetFacing(fFacing));
}

void ArenaTownsfolk(string sResRef, float fX, float fY, float fFacing, string sName, int bWander)
{
    object oNPC = CreateObject(OBJECT_TYPE_CREATURE, sResRef, ArenaLoc(fX, fY, 0.0, fFacing), FALSE, "ARENA_TOWNSFOLK");
    if (!GetIsObjectValid(oNPC)) return;
    ChangeToStandardFaction(oNPC, STANDARD_FACTION_COMMONER);
    SetPlotFlag(oNPC, TRUE);
    if (sName != "")
    {
        SetFirstName(oNPC, sName);
        SetLastName(oNPC, "");
    }
    if (bWander) AssignCommand(oNPC, ActionRandomWalk());
}

void ArenaPopulateGrounds()
{
    // merchants at their stalls
    ArenaTownsfolk("n_commoner", -58.0, 18.0, 270.0, "Armorer", FALSE);
    ArenaTownsfolk("n_commoner", -47.0, 18.0, 270.0, "Fruit Seller", FALSE);
    ArenaTownsfolk("c_halfling", -36.0, 18.0, 270.0, "Trinket Dealer", FALSE);
    ArenaTownsfolk("c_dwarf", -58.0, -8.0, 90.0, "Weaponsmith", FALSE);
    ArenaTownsfolk("n_commoner", -47.0, -8.0, 90.0, "Wine Merchant", FALSE);
    ArenaTownsfolk("c_elf", -36.0, -8.0, 90.0, "Spice Trader", FALSE);
    // strollers in the market, gardens and plaza
    ArenaTownsfolk("c_human", -45.0, 9.0, 0.0, "", TRUE);
    ArenaTownsfolk("c_halfelf", -50.0, 0.0, 0.0, "", TRUE);
    ArenaTownsfolk("c_elf", 41.0, 10.0, 0.0, "", TRUE);
    ArenaTownsfolk("c_human", 53.0, 2.0, 0.0, "", TRUE);
    ArenaTownsfolk("c_halfling", 47.0, -6.0, 0.0, "", TRUE);
    ArenaTownsfolk("n_commoner", 6.0, -78.0, 0.0, "", TRUE);
    // guards
    ArenaTownsfolk("n_watchman", -5.0, -96.0, 90.0, "Gate Guard", FALSE);
    ArenaTownsfolk("n_watchman", 5.0, -96.0, 90.0, "Gate Guard", FALSE);
    ArenaTownsfolk("n_royalguard", -7.5, -52.5, 270.0, "Arena Guard", FALSE);
    ArenaTownsfolk("n_royalguard", 7.5, -52.5, 270.0, "Arena Guard", FALSE);
    // trainees at the dummies and soldiers in the barracks
    ArenaTownsfolk("c_human", -58.0, -57.0, 270.0, "Trainee", FALSE);
    ArenaTownsfolk("c_halforc", -50.0, -57.0, 270.0, "Trainee", FALSE);
    ArenaTownsfolk("c_dwarf", 41.0, -63.0, 270.0, "Gladiator", FALSE);
    // the Bookmaker and the Barracks Captain stand behind their stations
    object oBook = CreateObject(OBJECT_TYPE_CREATURE, "n_commoner", ArenaLoc(-36.6, 0.0, 0.0, 180.0), FALSE, "ARENA_BOOKMAKER");
    SetFirstName(oBook, "Lucius the Bookmaker"); SetLastName(oBook, "");
    ChangeToStandardFaction(oBook, STANDARD_FACTION_COMMONER); SetPlotFlag(oBook, TRUE);
    SetLocalString(oBook, "ARENA_DLG", "arena_bookie");
    SetEventHandler(oBook, CREATURE_SCRIPT_ON_DIALOGUE, "arena_npctalk");

    object oCapt = CreateObject(OBJECT_TYPE_CREATURE, "n_royalguard", ArenaLoc(49.0, -50.2, 0.0, 270.0), FALSE, "ARENA_CAPTAIN");
    SetFirstName(oCapt, "Captain Varro"); SetLastName(oCapt, "");
    ChangeToStandardFaction(oCapt, STANDARD_FACTION_COMMONER); SetPlotFlag(oCapt, TRUE);
    SetLocalString(oCapt, "ARENA_DLG", "arena_captain");
    SetEventHandler(oCapt, CREATURE_SCRIPT_ON_DIALOGUE, "arena_npctalk");
    ArenaTownsfolk("c_human", 51.0, -63.0, 270.0, "Gladiator", FALSE);
}

// Copies the Gladiator's Handbook text onto the notice board so both always match.
void ArenaSyncHelpBoard()
{
    object oBoard = GetObjectByTag("ARENA_HELP_BOARD");
    if (!GetIsObjectValid(oBoard)) return;
    object oBook = CreateObject(OBJECT_TYPE_ITEM, "arena_handbook", ArenaLoc(0.0, -52.0, 0.0, 0.0));
    if (!GetIsObjectValid(oBook)) return;
    string sText = GetDescription(oBook);
    if (sText != "") SetDescription(oBoard, sText);
    DestroyObject(oBook);
}

void ArenaFillStands()
{
    ArenaSpawnSpectator("c_human", -11.30, -13.36, 2.83, 49.8);
    ArenaSpawnSpectator("c_dwarf", -11.25, -11.46, 2.83, 45.5);
    ArenaSpawnSpectator("c_elf", -11.31, -9.08, 2.84, 38.8);
    ArenaSpawnSpectator("c_dwarf", -11.32, -6.90, 2.84, 31.4);
    ArenaSpawnSpectator("c_human", -11.21, -4.79, 2.84, 23.1);
    ArenaSpawnSpectator("c_dwarf", -11.32, -2.21, 2.85, 11.1);
    ArenaSpawnSpectator("c_human", -11.27, -0.34, 2.85, 1.7);
    ArenaSpawnSpectator("c_human", -11.30, 1.80, 2.85, 350.9);
    ArenaSpawnSpectator("c_human", -11.40, 3.97, 2.85, 340.8);
    ArenaSpawnSpectator("c_elf", -11.30, 6.42, 2.84, 330.4);
    ArenaSpawnSpectator("n_commoner", -11.33, 8.69, 2.83, 322.5);
    ArenaSpawnSpectator("c_dwarf", -11.23, 10.94, 2.83, 315.8);
    ArenaSpawnSpectator("c_dwarf", -11.41, 13.12, 2.82, 311.0);
    ArenaSpawnSpectator("c_elf", 11.43, -13.77, 2.83, 129.7);
    ArenaSpawnSpectator("c_dwarf", 11.17, -11.13, 2.83, 135.1);
    ArenaSpawnSpectator("c_halfling", 11.43, -8.82, 2.84, 142.4);
    ArenaSpawnSpectator("c_human", 11.17, -6.88, 2.84, 148.4);
    ArenaSpawnSpectator("c_human", 11.19, 6.26, 2.84, 209.2);
    ArenaSpawnSpectator("c_elf", 11.18, 8.59, 2.84, 217.5);
    ArenaSpawnSpectator("c_elf", 11.44, 10.42, 2.83, 222.3);
    ArenaSpawnSpectator("c_dwarf", 11.27, 13.13, 2.82, 229.4);
    ArenaSpawnSpectator("c_human", -14.29, -13.24, 4.32, 42.8);
    ArenaSpawnSpectator("n_commoner", -14.14, -11.41, 4.32, 38.9);
    ArenaSpawnSpectator("c_dwarf", -14.10, -9.22, 4.33, 33.2);
    ArenaSpawnSpectator("n_commoner", -14.12, -6.98, 4.33, 26.3);
    ArenaSpawnSpectator("c_halfelf", -14.30, -4.94, 4.33, 19.1);
    ArenaSpawnSpectator("n_commoner", -14.24, -2.26, 4.34, 9.0);
    ArenaSpawnSpectator("c_human", -14.30, -0.50, 4.34, 2.0);
    ArenaSpawnSpectator("c_halfling", -14.08, 2.05, 4.34, 351.7);
    ArenaSpawnSpectator("n_commoner", -14.27, 3.81, 4.33, 345.0);
    ArenaSpawnSpectator("c_elf", -14.11, 6.06, 4.33, 336.8);
    ArenaSpawnSpectator("c_human", -14.29, 8.29, 4.33, 329.9);
    ArenaSpawnSpectator("n_commoner", -14.30, 10.93, 4.32, 322.6);
    ArenaSpawnSpectator("c_halfelf", -14.20, 12.93, 4.32, 317.7);
    ArenaSpawnSpectator("c_human", 14.19, -13.76, 4.32, 135.9);
    ArenaSpawnSpectator("c_human", 14.17, -11.06, 4.32, 142.0);
    ArenaSpawnSpectator("c_halfelf", 14.09, -8.82, 4.33, 147.9);
    ArenaSpawnSpectator("n_commoner", 14.20, -6.96, 4.33, 153.9);
    ArenaSpawnSpectator("c_human", 14.17, 6.56, 4.33, 204.8);
    ArenaSpawnSpectator("c_halfelf", 14.33, 8.78, 4.33, 211.5);
    ArenaSpawnSpectator("n_commoner", 14.15, 10.80, 4.32, 217.4);
    ArenaSpawnSpectator("c_human", 14.29, 12.70, 4.32, 221.6);
    ArenaSpawnSpectator("c_human", -7.92, -17.90, 3.59, 66.1);
    ArenaSpawnSpectator("c_human", -6.10, -17.90, 3.62, 71.2);
    ArenaSpawnSpectator("c_elf", -4.25, -17.90, 3.63, 76.6);
    ArenaSpawnSpectator("c_dwarf", 4.38, -17.90, 3.63, 103.7);
    ArenaSpawnSpectator("c_halfelf", 6.13, -17.90, 3.62, 108.9);
    ArenaSpawnSpectator("c_human", 7.61, -17.90, 3.61, 113.0);
    ArenaSpawnSpectator("c_human", -7.97, 17.90, 3.57, 294.0);
    ArenaSpawnSpectator("c_human", -6.09, 17.90, 3.62, 288.8);
    ArenaSpawnSpectator("c_elf", -4.41, 17.90, 3.62, 283.8);
    ArenaSpawnSpectator("c_halfling", 4.47, 17.90, 3.62, 256.0);
    ArenaSpawnSpectator("c_dwarf", 5.85, 17.90, 3.62, 251.9);
    ArenaSpawnSpectator("c_elf", 7.71, 17.90, 3.58, 246.7);
    ArenaSpawnSpectator("n_commoner", -7.75, -21.00, 5.04, 69.8);
    ArenaSpawnSpectator("n_commoner", -5.96, -21.00, 5.07, 74.2);
    ArenaSpawnSpectator("c_human", -4.34, -21.00, 4.63, 78.3);
    ArenaSpawnSpectator("n_commoner", 4.47, -21.00, 5.10, 102.0);
    ArenaSpawnSpectator("c_dwarf", 5.81, -21.00, 5.08, 105.5);
    ArenaSpawnSpectator("c_halfling", 7.65, -21.00, 5.05, 110.0);
    ArenaSpawnSpectator("n_commoner", -7.90, 21.00, 5.04, 290.6);
    ArenaSpawnSpectator("c_halfling", -5.83, 21.00, 5.07, 285.5);
    ArenaSpawnSpectator("c_halfling", -4.28, 21.00, 5.10, 281.5);
    ArenaSpawnSpectator("c_elf", 4.53, 21.00, 5.10, 257.8);
    ArenaSpawnSpectator("c_human", 6.10, 21.00, 5.07, 253.8);
    ArenaSpawnSpectator("n_commoner", 7.85, 21.00, 5.04, 249.5);
}

// Issues a short move order, the scripted equivalent of clicking the ground.
void ArenaKickStart(object oPC)
{
    if (!GetIsObjectValid(oPC)) return;
    vector v = GetPosition(oPC);
    float f = GetFacing(oPC);
    vector vStep = v + AngleToVector(f) * 0.8;
    AssignCommand(oPC, ClearAllActions());
    AssignCommand(oPC, ActionMoveToLocation(Location(GetArea(oPC), vStep, f)));
}

// Tops the PC up to 1000 gp once per character. The flag is only set after the
// gold is confirmed, and the payment is retried if the game was still loading.
void ArenaStartPurse(object oPC, int nTry)
{
    if (!GetIsObjectValid(oPC)) return;
    if (GetCampaignInt(ARENA_DB, "START_PURSE_V3", oPC)) return;
    if (GetGold(oPC) >= 1000)
    {
        SetCampaignInt(ARENA_DB, "START_PURSE_V3", TRUE, oPC);
        if (nTry > 1) SendMessageToPC(oPC, "<color=gold>The Colosseum grants you a starting purse: you now have " + IntToString(GetGold(oPC)) + " gp.</color>");
        return;
    }
    GiveGoldToCreature(oPC, 1000 - GetGold(oPC));
    if (nTry < 6) DelayCommand(1.5, ArenaStartPurse(oPC, nTry + 1));
}


void main()
{
    object oPC = GetEnteringObject();
    if (!GetIsPC(oPC)) return;

    // Keep the audience/commoner faction neutral to the player even in older saves.
    SetStandardFactionReputation(STANDARD_FACTION_COMMONER, 50, oPC);

    object oArea = OBJECT_SELF;
    if (!GetLocalInt(oArea, "ARENA_POPULATED"))
    {
        SetLocalInt(oArea, "ARENA_POPULATED", TRUE);

        object oHerald = CreateObject(OBJECT_TYPE_CREATURE, "n_commoner", ArenaLoc(10.2, 2.4, 5.14, 180.0), FALSE, ARENA_HERALD_TAG);
        SetFirstName(oHerald, "Arena Herald");
        SetLastName(oHerald, "");
        ChangeToStandardFaction(oHerald, STANDARD_FACTION_COMMONER);
        SetPlotFlag(oHerald, TRUE);

        object oGuard = CreateObject(OBJECT_TYPE_CREATURE, "n_watchman", ArenaLoc(11.6, -2.6, 5.14, 180.0), FALSE, "ARENA_BOX_GUARD");
        ChangeToStandardFaction(oGuard, STANDARD_FACTION_COMMONER);
        SetPlotFlag(oGuard, TRUE);
        oGuard = CreateObject(OBJECT_TYPE_CREATURE, "n_watchman", ArenaLoc(13.6, 2.2, 5.14, 180.0), FALSE, "ARENA_BOX_GUARD");
        ChangeToStandardFaction(oGuard, STANDARD_FACTION_COMMONER);
        SetPlotFlag(oGuard, TRUE);

        DelayCommand(0.5, ArenaFillStands());
        DelayCommand(1.5, ArenaPopulateGrounds());
        DelayCommand(2.0, ArenaUpdateHallOfFame());
        DelayCommand(2.5, ArenaSyncHelpBoard());
        DelayCommand(3.0, ArenaCrowdCheer(TRUE));
    }

    if (!GetIsObjectValid(GetItemPossessedBy(oPC, "ARENA_HANDBOOK")))
        DelayCommand(2.0, ExecuteScript("arena_givebook_pc", oPC));

    // After loading finishes: a short scripted step (same as a click) unsticks WASD,
    // then the starting purse is paid and confirmed.
    DelayCommand(2.5, ArenaKickStart(oPC));
    DelayCommand(3.0, ArenaStartPurse(oPC, 1));
    DelayCommand(6.0, SendMessageToPC(oPC, "<color=gray>Fighting Arena v" + ARENA_VERSION + "</color>"));
    DelayCommand(4.0, ArenaAnnounce("Citizens! A new challenger enters the Colosseum: " + GetName(oPC) + "!"));
    DelayCommand(7.5, SendMessageToPC(oPC, "<color=gold>NEW HERE?</color> The [QUICK KIT / RESET GEAR] rack stands right in front of you: grab a starter kit or strip & reset your gear anytime."));
    DelayCommand(7.6, SendMessageToPC(oPC, "For a true level-balanced fight, step through the gate to [PARITY] The Scales of Fairness. Inside the arena, the [NEXT FIGHT] Herald's Horn controls everything from the sand."));
    DelayCommand(8.0, SendMessageToPC(oPC, "<color=gold>THE COLOSSEUM STATIONS</color> (in the yard north of the Welcome Plaza, through the Gladiators' Gate):"));
    DelayCommand(8.1, SendMessageToPC(oPC, "  [PARITY] Scales of Fairness - strip & equip fair level-appropriate gear   [LEVEL UP] Statue of Ascension - level 1-30 or heal"));
    DelayCommand(8.2, SendMessageToPC(oPC, "  [ITEMS] Armory of Plenty - every item in the game, free   [OPPONENTS] The Pit Master - pick foe type & count"));
    DelayCommand(8.3, SendMessageToPC(oPC, "  [WAVES] Gong of the Games (7 random themes)   [BOSS] Champion's Stone (22 random bosses)   [CLONE] Mirror of Shadows"));
    DelayCommand(8.4, SendMessageToPC(oPC, "  [LADDER] 10 named champions   [ENDLESS] infinite waves   [PVP DUEL] Duelist's Mark"));
    DelayCommand(8.5, SendMessageToPC(oPC, "  [TRIALS] Shrine of Trials - 5 oaths, Easy/Normal/Challenge Mode, and 5-Minute Match Clock (default ON; draw forfeits wager)"));
    DelayCommand(8.6, SendMessageToPC(oPC, "  Also: talk directly to Lucius the Bookmaker (Market) & Captain Varro (Barracks), test DPS on the Proving Dummy, check the Hall of Fame."));
    DelayCommand(9.0, FloatingTextStringOnCreature("New here? Read the [START HERE] Welcome Placard in front of you, or your Gladiator's Handbook.", oPC, FALSE));
}

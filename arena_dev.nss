// arena_dev  (conversation action on the [DEV] Test Console, param: test)
// pos: report position. stations / grid: automated walking tests. hostile: who is an
// enemy of the current foes. Results go to chat as [WALK] lines and a summary.
#include "arena_inc"

const float DEV_POLL = 1.0;
const float DEV_TIMEOUT = 25.0;

void DevSay(object oPC, string s) { SendMessageToPC(oPC, s); }

string DevV(vector v) { return FloatToString(v.x, 0, 1) + "," + FloatToString(v.y, 0, 1) + "," + FloatToString(v.z, 0, 2); }

// target list kept on the PC as DEV_T<n> = "label|tag" or "label|x|y"
void DevStep(object oPC, int i);
void DevRun(object oPC, string sTest);
void DevJumpStep(object oPC, int i);

void DevPoll(object oPC, int i, location lStart, location lGoal, float fElapsed, int nMovedOnce)
{
    float fLeft = GetDistanceBetweenLocations(GetLocation(oPC), lGoal);
    float fMoved = GetDistanceBetweenLocations(GetLocation(oPC), lStart);
    string sLabel = GetLocalString(oPC, "DEV_L" + IntToString(i));
    int nObj = GetLocalInt(oPC, "DEV_OBJ" + IntToString(i));
    if (fLeft <= 2.5 || (nObj && fLeft <= 4.5 && fElapsed >= 3.0 && GetCurrentAction(oPC) == ACTION_INVALID))
    {
        SetLocalInt(oPC, "DEV_OK", GetLocalInt(oPC, "DEV_OK") + 1);
        DelayCommand(0.3, DevStep(oPC, i + 1));
        return;
    }
    if (fMoved > 0.3) nMovedOnce = TRUE;
    if ((fElapsed >= 4.0 && !nMovedOnce) || fElapsed >= DEV_TIMEOUT)
    {
        string sWhy = nMovedOnce ? "TIMEOUT" : "STUCK";
        DevSay(oPC, "<color=red>[WALK] " + sWhy + " " + sLabel + "</color> from " + DevV(GetPositionFromLocation(lStart))
            + " now " + DevV(GetPosition(oPC)) + " left " + FloatToString(fLeft, 0, 1));
        SetLocalInt(oPC, "DEV_FAIL", GetLocalInt(oPC, "DEV_FAIL") + 1);
        SetLocalString(oPC, "DEV_FAILS", GetLocalString(oPC, "DEV_FAILS") + sWhy + ":" + sLabel + " ");
        AssignCommand(oPC, ClearAllActions());
        AssignCommand(oPC, JumpToLocation(lGoal));
        DelayCommand(1.5, DevStep(oPC, i + 1));
        return;
    }
    DelayCommand(DEV_POLL, DevPoll(oPC, i, lStart, lGoal, fElapsed + DEV_POLL, nMovedOnce));
}

void DevStep(object oPC, int i)
{
    int n = GetLocalInt(oPC, "DEV_N");
    if (i >= n)
    {
        DevSay(oPC, "<color=gold>[WALK] DONE: " + IntToString(GetLocalInt(oPC, "DEV_OK")) + " ok, "
            + IntToString(GetLocalInt(oPC, "DEV_FAIL")) + " failed.</color> " + GetLocalString(oPC, "DEV_FAILS"));
        string sNext = GetLocalString(oPC, "DEV_QUEUE");
        if (sNext != "")
        {
            int nSemi = FindSubString(sNext, ";");
            string sGrid = nSemi < 0 ? sNext : GetSubString(sNext, 0, nSemi);
            SetLocalString(oPC, "DEV_QUEUE", nSemi < 0 ? "" : GetSubString(sNext, nSemi + 1, 999));
            DelayCommand(2.0, DevRun(oPC, sGrid));
            return;
        }
        AssignCommand(oPC, JumpToObject(GetObjectByTag("ARENA_DEV")));
        return;
    }
    string sT = GetLocalString(oPC, "DEV_T" + IntToString(i));
    location lStart = GetLocation(oPC);
    location lGoal;
    AssignCommand(oPC, ClearAllActions());
    int nBar = FindSubString(sT, "|");
    string sTag = GetSubString(sT, 0, nBar);
    string sRest = GetSubString(sT, nBar + 1, 99);
    int nBar2 = FindSubString(sRest, "|");
    if (nBar2 < 0)
    {
        object oT = GetNearestObjectByTag(sRest, oPC);
        if (!GetIsObjectValid(oT)) oT = GetObjectByTag(sRest);
        if (!GetIsObjectValid(oT)) { DevSay(oPC, "[WALK] missing " + sRest); DelayCommand(0.2, DevStep(oPC, i + 1)); return; }
        lGoal = GetLocation(oT);
        SetLocalInt(oPC, "DEV_OBJ" + IntToString(i), TRUE);
        AssignCommand(oPC, ActionMoveToObject(oT, TRUE, 1.5));
    }
    else
    {
        float fX = StringToFloat(GetSubString(sRest, 0, nBar2));
        float fY = StringToFloat(GetSubString(sRest, nBar2 + 1, 99));
        lGoal = Location(GetArea(oPC), Vector(fX, fY, 0.0), 0.0);
        SetLocalInt(oPC, "DEV_OBJ" + IntToString(i), FALSE);
        AssignCommand(oPC, ActionMoveToLocation(lGoal, TRUE));
    }
    SetLocalString(oPC, "DEV_L" + IntToString(i), sTag);
    DelayCommand(DEV_POLL, DevPoll(oPC, i, lStart, lGoal, DEV_POLL, FALSE));
}

void DevAdd(object oPC, string sT)
{
    int n = GetLocalInt(oPC, "DEV_N");
    SetLocalString(oPC, "DEV_T" + IntToString(n), sT);
    SetLocalInt(oPC, "DEV_N", n + 1);
}

void DevReset(object oPC)
{
    SetLocalInt(oPC, "DEV_N", 0); SetLocalInt(oPC, "DEV_OK", 0); SetLocalInt(oPC, "DEV_FAIL", 0);
    SetLocalString(oPC, "DEV_FAILS", "");
}

void DevRun(object oPC, string sTest)
{
    DevReset(oPC);
    if (sTest == "stations")
    {
        DevAdd(oPC, "kit|ARENA_ST_KIT");          DevAdd(oPC, "placard|ARENA_HELP_PLACARD");
        DevAdd(oPC, "lectern|ARENA_HANDBOOK_LECTERN"); DevAdd(oPC, "board|ARENA_HELP_BOARD");
        DevAdd(oPC, "hof|ARENA_HALL_OF_FAME");    DevAdd(oPC, "exit|ARENA_RETURN");
        DevAdd(oPC, "trials|ARENA_ST_TRIALS");    DevAdd(oPC, "endless|ARENA_ST_ENDLESS");
        DevAdd(oPC, "level|ARENA_ST_LEVEL");      DevAdd(oPC, "armory|ARENA_ST_ARMORY");
        DevAdd(oPC, "pit|ARENA_ST_PIT");          DevAdd(oPC, "duel|ARENA_DUEL_STONE");
        DevAdd(oPC, "gong|ARENA_GONG");           DevAdd(oPC, "boss|ARENA_CHAMPION_STONE");
        DevAdd(oPC, "mirror|ARENA_ST_MIRROR");    DevAdd(oPC, "ladder|ARENA_ST_LADDER");
        DevAdd(oPC, "horn|ARENA_HORN");           DevAdd(oPC, "bookie|ARENA_ST_BOOKIE");
        DevAdd(oPC, "captain|ARENA_ST_CAPTAIN");  DevAdd(oPC, "dummy|ARENA_DPS_DUMMY");
    }
    else
    {
        // sTest = "grid:x0:x1:y0:y1" in metres, step 10, serpentine
        string s = GetSubString(sTest, 5, 99);
        float x0 = StringToFloat(GetSubString(s, 0, 3)), x1 = StringToFloat(GetSubString(s, 4, 3));
        float y0 = StringToFloat(GetSubString(s, 8, 3)), y1 = StringToFloat(GetSubString(s, 12, 3));
        int row = 0; float y = y0;
        while (y <= y1)
        {
            float x = (row % 2 == 0) ? x0 : x1;
            while ((row % 2 == 0 && x <= x1) || (row % 2 == 1 && x >= x0))
            {
                DevAdd(oPC, FloatToString(x, 0, 0) + "," + FloatToString(y, 0, 0) + "|" + FloatToString(x, 0, 1) + "|" + FloatToString(y, 0, 1));
                x = (row % 2 == 0) ? x + 10.0 : x - 10.0;
            }
            y += 10.0; row++;
        }
    }
    DevSay(oPC, "<color=gold>[WALK] starting " + IntToString(GetLocalInt(oPC, "DEV_N")) + " legs</color>");
    DelayCommand(0.5, DevStep(oPC, 0));
}

// Jump test: jump to each point, wait 2 s, order a 5 m walk east, check movement after 4 s.
void DevJumpCheck(object oPC, int i, location lFrom)
{
    float d = GetDistanceBetweenLocations(GetLocation(oPC), lFrom);
    string sP = GetLocalString(oPC, "DEVJ" + IntToString(i));
    if (d > 1.0) DevSay(oPC, "<color=lime>[JUMP] OK   " + sP + " moved " + FloatToString(d, 0, 1) + "</color>");
    else DevSay(oPC, "<color=red>[JUMP] STUCK " + sP + " at " + DevV(GetPosition(oPC)) + "</color>");
    DelayCommand(1.0, DevJumpStep(oPC, i + 1));
}
void DevJumpWalk(object oPC, int i)
{
    location lHere = GetLocation(oPC);
    vector v = GetPosition(oPC);
    AssignCommand(oPC, ClearAllActions());
    AssignCommand(oPC, ActionMoveToLocation(Location(GetArea(oPC), Vector(v.x + 5.0, v.y, v.z), 0.0), TRUE));
    DelayCommand(4.0, DevJumpCheck(oPC, i, lHere));
}
void DevJumpStep(object oPC, int i)
{
    string sP = GetLocalString(oPC, "DEVJ" + IntToString(i));
    if (sP == "") { DevSay(oPC, "<color=gold>[JUMP] done</color>"); return; }
    int c = FindSubString(sP, ",");
    float fX = StringToFloat(GetSubString(sP, 0, c));
    float fY = StringToFloat(GetSubString(sP, c + 1, 20));
    AssignCommand(oPC, ClearAllActions());
    AssignCommand(oPC, JumpToLocation(Location(GetArea(oPC), Vector(fX, fY, 0.0), 0.0)));
    DelayCommand(2.5, DevJumpWalk(oPC, i));
}

void main(string sTest)
{
    object oPC = GetPCSpeaker();
    if (sTest == "pos")
    {
        DevSay(oPC, "[DEV] pos " + DevV(GetPosition(oPC)) + " facing " + FloatToString(GetFacing(oPC), 0, 0));
        return;
    }
    if (sTest == "hostile")
    {
        int nFoes = 0;
        object oFoe = GetObjectByTag(ARENA_FOE_TAG, 0);
        while (GetIsObjectValid(oFoe))
        {
            object o = GetFirstObjectInArea(GetArea(oPC));
            while (GetIsObjectValid(o))
            {
                if (GetObjectType(o) == OBJECT_TYPE_CREATURE && !GetIsPC(o) && o != oFoe && GetTag(o) != ARENA_FOE_TAG
                    && (GetIsEnemy(o, oFoe) || GetIsEnemy(oFoe, o)))
                    DevSay(oPC, "[HOSTILE] " + GetName(oFoe) + " vs " + GetName(o) + " tag=" + GetTag(o)
                        + " faction-enemy foe->npc " + IntToString(GetIsEnemy(o, oFoe)) + " npc->foe " + IntToString(GetIsEnemy(oFoe, o)));
                o = GetNextObjectInArea(GetArea(oPC));
            }
            nFoes++;
            oFoe = GetObjectByTag(ARENA_FOE_TAG, nFoes);
        }
        DevSay(oPC, "[HOSTILE] checked " + IntToString(nFoes) + " foes.");
        return;
    }
    if (sTest == "jump")
    {
        // seam points first, then the same spots 1.3 m off the seams
        string sL = "220.0,131.3;230.0,123.4;180.0,145.3;240.0,190.0;160.0,160.0;"
                  + "221.3,131.3;231.3,123.4;181.3,145.3;241.3,191.3;161.3,161.3;"
                  + "208.4,128.6;187.4,131.6;226.2,144.8;166.3,152.6;243.7,183.4";
        int n = 0;
        while (sL != "")
        {
            int k = FindSubString(sL, ";");
            SetLocalString(oPC, "DEVJ" + IntToString(n), k < 0 ? sL : GetSubString(sL, 0, k));
            sL = k < 0 ? "" : GetSubString(sL, k + 1, 999);
            n++;
        }
        SetLocalString(oPC, "DEVJ" + IntToString(n), "");
        DevJumpStep(oPC, 0);
        return;
    }
    if (sTest == "all")
    {
        SetLocalString(oPC, "DEV_QUEUE", "grid:155:245:185:255;grid:095:145:095:305;grid:255:305:095:305;grid:155:245:095:115;grid:155:245:265:305");
        DevRun(oPC, "grid:155:245:125:175");
        return;
    }
    SetLocalString(oPC, "DEV_QUEUE", "");
    DevRun(oPC, sTest);
}

// arena_clearsand  (conversation action) Removes every arena foe and frees the sand.
#include "arena_inc"
void main()
{
    ArenaClearFoes();
    SetLocalInt(ArenaArea(), "ARENA_BUSY", FALSE);
    ArenaAnnounce("Attendants clear the sand. The arena is ready.");
}

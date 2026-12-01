// Portal 2 Roguelite - Transition Override (Randomizer + Timer)
// Replaces Valve's sp_transition_list.nut while keeping @transition_script hooks intact.

DoIncludeScript("roguelite_manager.nut", this);

DBG <- 0
FORCE_GUN_AND_HALLWAY <- 0
FIRST_MAP_WITH_GUN <- "sp_a1_intro4"
FIRST_MAP_WITH_UPGRADE_GUN <- "sp_a2_laser_intro"
FIRST_MAP_WITH_POTATO_GUN <- "sp_a3_speed_ramp"
LAST_PLAYTEST_MAP <- "sp_a4_finale4"
LOOP_TIMER <- 0

initialized <- false
warpingFromIntro <- false

function DisplayChapterTitle() {}
function TryDisplayChapterTitle() {}
function DumpMapList() {}
function MakeBatFile() {}

function TransitionReady() {
    ::TransitionReady <- 1
}

function OnPostTransition() {
    EntFire("@elevator_entry_teleport", "Teleport", 0, 0);
    EntFire("@arrival_teleport", "Teleport", 0, 0);
}

function RunServerCmd(cmd, delay) {
    local srv = Entities.FindByName(null, "@roguelite_servercmd");
    if (srv == null || !srv.IsValid()) {
        srv = Entities.CreateByClassname("point_servercommand");
        srv.__KeyValueFromString("targetname", "@roguelite_servercmd");
    }
    EntFireByHandle(srv, "Command", cmd, delay, null, null);
}

function Think() {
    if (warpingFromIntro) {
        return;
    }

    if (!initialized) {
        initialized = true;

        local curMap = GetMapName();
        printl("[Roguelite] Map Think init: " + curMap);

        // SoloPlay launches sp_a1_intro1; immediately load a random pure puzzle
        if (curMap == "sp_a1_intro1") {
            warpingFromIntro = true;
            local firstPuzzle = RoguelitePickNextMap();
            printl("[Roguelite] Redirecting from intro -> " + firstPuzzle);
            RunServerCmd("map " + firstPuzzle, 0.0);
            return;
        }

        // Ensure the player always has the Dual Portal Gun in randomized chambers
        RunServerCmd("give_portalgun", 0.05);
        RunServerCmd("upgrade_portalgun", 0.2);

        RogueliteOnMapStart();
        return;
    }

    RogueliteThink();
}

function TransitionFromMap() {
    local next_map = RogueliteOnChamberComplete();
    printl("[Roguelite] Transitioning from " + GetMapName() + " -> " + next_map);

    if (Entities.FindByName(null, "@changelevel") == null) {
        RunServerCmd("map " + next_map, 0.0);
    } else {
        EntFire("@changelevel", "Changelevel", next_map, 0.0);
    }
}

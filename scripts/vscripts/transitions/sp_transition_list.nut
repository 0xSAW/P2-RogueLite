// Portal 2 Roguelite - Transition Override (Randomizer + Timer + Perks)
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

function ChoosePerk1() {
    RogueliteChoosePerk(0);
}

function ChoosePerk2() {
    RogueliteChoosePerk(1);
}

function ChoosePerk3() {
    RogueliteChoosePerk(2);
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
            RunModServerCmd("map " + firstPuzzle, 0.0);
            return;
        }

        // Re-apply autoexec aliases/binds and sv_cheats after Host_NewGame / config.cfg
        RunModServerCmd("exec autoexec.cfg", 0.0);
        RunModServerCmd("sv_cheats 1", 0.01);
        RunModServerCmd("bind 1 perk1", 0.02);
        RunModServerCmd("bind 2 perk2", 0.02);
        RunModServerCmd("bind 3 perk3", 0.02);

        // Ensure the player always has the Dual Portal Gun in randomized chambers
        RunModServerCmd("give_portalgun", 0.05);
        RunModServerCmd("upgrade_portalgun", 0.2);

        RogueliteOnMapStart();
        return;
    }

    RogueliteThink();
}

function TransitionFromMap() {
    local next_map = RogueliteOnChamberComplete();
    printl("[Roguelite] Transitioning from " + GetMapName() + " -> " + next_map);

    if (Entities.FindByName(null, "@changelevel") == null) {
        RunModServerCmd("map " + next_map, 0.0);
    } else {
        EntFire("@changelevel", "Changelevel", next_map, 0.0);
    }
}

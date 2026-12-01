// Portal 2 Roguelite - v0.1 Randomizer & Timer Manager
// Runs on official Valve signed DLLs.

DoIncludeScript("roguelite_seed.nut", this);

// 25 pure Portal 2 puzzle chambers (no story sections, all share @arrival_teleport + @changelevel)
ROGUELITE_CHAMBER_POOL <- [
    "sp_a2_laser_stairs",
    "sp_a2_dual_lasers",
    "sp_a2_laser_over_goo",
    "sp_a2_catapult_intro",
    "sp_a2_trust_fling",
    "sp_a2_pit_flings",
    "sp_a2_fizzler_intro",
    "sp_a2_sphere_peek",
    "sp_a2_ricochet",
    "sp_a2_bridge_intro",
    "sp_a2_bridge_the_gap",
    "sp_a2_turret_blocker",
    "sp_a2_laser_vs_turret",
    "sp_a2_column_blocker",
    "sp_a2_laser_chaining",
    "sp_a2_triple_laser",
    "sp_a4_tb_intro",
    "sp_a4_tb_trust_drop",
    "sp_a4_tb_wall_button",
    "sp_a4_tb_polarity",
    "sp_a4_tb_catch",
    "sp_a4_stop_the_box",
    "sp_a4_laser_catapult",
    "sp_a4_laser_platform",
    "sp_a4_jump_polarity"
]

::RogueliteRun <- {
    chamberNumber = 1,
    chamberStartTime = 0.0,
    totalElapsedBeforeChamber = 0.0,
    lastHudUpdate = -1.0,
    hudEnt = null,
    initialized = false
}

function FormatTimeMMSS(seconds) {
    if (seconds < 0.0) seconds = 0.0;
    local mins = (seconds / 60.0).tointeger();
    local secs = seconds - (mins * 60.0);
    local wholeSecs = secs.tointeger();
    local tenths = ((secs - wholeSecs) * 10.0).tointeger();
    local minStr = mins < 10 ? ("0" + mins) : ("" + mins);
    local secStr = wholeSecs < 10 ? ("0" + wholeSecs) : ("" + wholeSecs);
    return minStr + ":" + secStr + "." + tenths;
}

function FindLocalPlayer() {
    return Entities.FindByClassname(null, "player");
}

function RogueliteRandIndex(count) {
    if (count <= 1) return 0;
    local baseSeed = ("ROGUELITE_LAUNCH_SEED" in getroottable()) ? ::ROGUELITE_LAUNCH_SEED : 1337;
    local timeMix = (Time() * 1000.0).tointeger();
    local engineRand = RandomInt(0, 1000000);
    local mixed = (baseSeed ^ (timeMix * 1664525) ^ (::RogueliteRun.chamberNumber * 1103515245) ^ engineRand) & 0x7fffffff;
    return mixed % count;
}

function LoadPersistedStateFromPlayer() {
    local player = FindLocalPlayer();
    if (player == null) return false;

    player.ValidateScriptScope();
    local pscope = player.GetScriptScope();
    if ("rl_chamberNumber" in pscope) {
        ::RogueliteRun.chamberNumber = pscope.rl_chamberNumber;
        ::RogueliteRun.totalElapsedBeforeChamber = pscope.rl_totalElapsed;
    } else {
        pscope.rl_chamberNumber <- 1;
        pscope.rl_totalElapsed <- 0.0;
        pscope.rl_visited <- {};
        ::RogueliteRun.chamberNumber = 1;
        ::RogueliteRun.totalElapsedBeforeChamber = 0.0;
    }
    if (!("rl_visited" in pscope)) {
        pscope.rl_visited <- {};
    }
    pscope.rl_visited[GetMapName()] <- true;
    return true;
}

function SaveStateToPlayer(nextChamberNum, nextTotalElapsed) {
    local player = FindLocalPlayer();
    if (player == null) return;
    player.ValidateScriptScope();
    local pscope = player.GetScriptScope();
    pscope.rl_chamberNumber <- nextChamberNum;
    pscope.rl_totalElapsed <- nextTotalElapsed;
    if (!("rl_visited" in pscope)) {
        pscope.rl_visited <- {};
    }
    pscope.rl_visited[GetMapName()] <- true;
}

function EnsureHud() {
    if (::RogueliteRun.hudEnt == null || !::RogueliteRun.hudEnt.IsValid()) {
        local hud = Entities.CreateByClassname("game_text");
        hud.__KeyValueFromString("targetname", "@roguelite_hud");
        hud.__KeyValueFromString("x", "0.02");
        hud.__KeyValueFromString("y", "0.04");
        hud.__KeyValueFromString("color", "100 225 255 255");
        hud.__KeyValueFromString("color2", "255 255 255 255");
        hud.__KeyValueFromString("effect", "0");
        hud.__KeyValueFromString("fadein", "0.0");
        hud.__KeyValueFromString("fadeout", "0.0");
        hud.__KeyValueFromString("holdtime", "1.0");
        hud.__KeyValueFromString("channel", "1");
        hud.__KeyValueFromInt("spawnflags", 1);
        ::RogueliteRun.hudEnt = hud;
    }
}

function UpdateRogueliteHud() {
    if (!::RogueliteRun.initialized) {
        if (LoadPersistedStateFromPlayer()) {
            ::RogueliteRun.initialized = true;
        }
    }
    EnsureHud();
    if (::RogueliteRun.hudEnt == null || !::RogueliteRun.hudEnt.IsValid()) return;

    local chamberElapsed = Time() - ::RogueliteRun.chamberStartTime;
    local runElapsed = ::RogueliteRun.totalElapsedBeforeChamber + chamberElapsed;
    local text = "CHAMBER #" + ::RogueliteRun.chamberNumber +
                 "  [" + GetMapName() + "]\n" +
                 "Chamber: " + FormatTimeMMSS(chamberElapsed) +
                 "  |  Run: " + FormatTimeMMSS(runElapsed);

    EntFireByHandle(::RogueliteRun.hudEnt, "SetText", text, 0.0, null, null);
    EntFireByHandle(::RogueliteRun.hudEnt, "Display", "", 0.0, null, null);
}

function RogueliteOnMapStart() {
    ::RogueliteRun.chamberStartTime = Time();
    ::RogueliteRun.lastHudUpdate = -1.0;
    ::RogueliteRun.initialized = LoadPersistedStateFromPlayer();
    EnsureHud();
    UpdateRogueliteHud();
    printl("[Roguelite] Entered chamber #" + ::RogueliteRun.chamberNumber + " (" + GetMapName() + ")");
}

function RogueliteThink() {
    local now = Time();
    if (::RogueliteRun.lastHudUpdate < 0.0 || (now - ::RogueliteRun.lastHudUpdate) >= 0.2) {
        ::RogueliteRun.lastHudUpdate = now;
        UpdateRogueliteHud();
    }
}

function RoguelitePickNextMap() {
    local current = GetMapName();
    local visited = {};
    local player = FindLocalPlayer();
    if (player != null) {
        player.ValidateScriptScope();
        local pscope = player.GetScriptScope();
        if ("rl_visited" in pscope) {
            visited = pscope.rl_visited;
        }
    }

    local candidates = [];
    foreach (m in ROGUELITE_CHAMBER_POOL) {
        if (m != current && !(m in visited)) {
            candidates.append(m);
        }
    }

    // If all chambers were cleared in this run, reset visited list except current map
    if (candidates.len() == 0) {
        if (player != null) {
            player.GetScriptScope().rl_visited <- {};
        }
        foreach (m in ROGUELITE_CHAMBER_POOL) {
            if (m != current) {
                candidates.append(m);
            }
        }
    }

    if (candidates.len() == 0) return current;
    return candidates[RogueliteRandIndex(candidates.len())];
}

function RogueliteOnChamberComplete() {
    local chamberElapsed = Time() - ::RogueliteRun.chamberStartTime;
    local newTotal = ::RogueliteRun.totalElapsedBeforeChamber + chamberElapsed;
    local nextChamber = ::RogueliteRun.chamberNumber + 1;

    printl("[Roguelite] Cleared " + GetMapName() + " in " + FormatTimeMMSS(chamberElapsed) +
           " | Total Run: " + FormatTimeMMSS(newTotal));

    SaveStateToPlayer(nextChamber, newTotal);
    return RoguelitePickNextMap();
}

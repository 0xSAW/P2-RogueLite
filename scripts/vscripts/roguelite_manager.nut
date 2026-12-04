// Portal 2 Roguelite - v0.3 Randomizer, Timer & Perk System
// Driven by custom-compiled Portal 2 Source C++ VGUI & Server Bridge.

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

// Helpful gameplay perks rolled at the start of every chamber
ROGUELITE_PERK_DEFS <- {
    speed = {
        id = "speed",
        name = "Propulsion Boots",
        shortName = "Boots",
        desc = "+25% Move Speed",
        maxRank = 3
    },
    jump = {
        id = "jump",
        name = "Lunar Springs",
        shortName = "Jump",
        desc = "Higher Jumps (-18% Gravity)",
        maxRank = 3
    },
    rapid_portal = {
        id = "rapid_portal",
        name = "Overclocked Gun",
        shortName = "Rapid",
        desc = "Faster Portal Gate Firing",
        maxRank = 3
    },
    wide_portal = {
        id = "wide_portal",
        name = "Macro Portals",
        shortName = "Wide",
        desc = "+35% Larger Portal Gates",
        maxRank = 2
    },
    air_control = {
        id = "air_control",
        name = "Kinetic Thrusters",
        shortName = "Accel",
        desc = "Snappy Acceleration & Strafe",
        maxRank = 2
    },
    any_surface = {
        id = "any_surface",
        name = "Quantum Ink",
        shortName = "AnyWall",
        desc = "Place Portals on Any Surface",
        maxRank = 1
    }
}

ROGUELITE_PERK_ORDER <- ["speed", "jump", "rapid_portal", "wide_portal", "air_control", "any_surface"];

::RogueliteRun <- {
    chamberNumber = 1,
    chamberStartTime = 0.0,
    totalElapsedBeforeChamber = 0.0,
    lastHudUpdate = -1.0,
    hudEnt = null,
    perkHudEnt = null,
    speedModEnt = null,
    initialized = false,
    perks = {},
    draftOpen = false,
    draftPendingSend = false,
    draftSendAt = 0.0,
    draftChoices = [],
    toastText = "",
    toastUntil = 0.0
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

function RunModServerCmd(cmd, delay = 0.0) {
    local srv = Entities.FindByName(null, "@roguelite_servercmd");
    if (srv == null || !srv.IsValid()) {
        srv = Entities.CreateByClassname("point_servercommand");
        srv.__KeyValueFromString("targetname", "@roguelite_servercmd");
    }
    EntFireByHandle(srv, "Command", cmd, delay, null, null);
}

function RogueliteRandIndex(count, salt = 0) {
    if (count <= 1) return 0;
    local baseSeed = ("ROGUELITE_LAUNCH_SEED" in getroottable()) ? ::ROGUELITE_LAUNCH_SEED : 1337;
    local timeMix = (Time() * 1000.0).tointeger();
    local engineRand = RandomInt(0, 1000000);
    local mixed = (baseSeed ^ (timeMix * 1664525) ^ ((::RogueliteRun.chamberNumber + salt) * 1103515245) ^ engineRand) & 0x7fffffff;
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
        pscope.rl_perks <- {};
        ::RogueliteRun.chamberNumber = 1;
        ::RogueliteRun.totalElapsedBeforeChamber = 0.0;
    }

    if (!("rl_visited" in pscope)) pscope.rl_visited <- {};
    if (!("rl_perks" in pscope)) pscope.rl_perks <- {};

    pscope.rl_visited[GetMapName()] <- true;
    ::RogueliteRun.perks = pscope.rl_perks;
    return true;
}

function SaveStateToPlayer(nextChamberNum, nextTotalElapsed) {
    local player = FindLocalPlayer();
    if (player == null) return;
    player.ValidateScriptScope();
    local pscope = player.GetScriptScope();
    pscope.rl_chamberNumber <- nextChamberNum;
    pscope.rl_totalElapsed <- nextTotalElapsed;
    pscope.rl_perks <- ::RogueliteRun.perks;
    if (!("rl_visited" in pscope)) pscope.rl_visited <- {};
    pscope.rl_visited[GetMapName()] <- true;
}

function GetPerkRank(perkId) {
    if (perkId in ::RogueliteRun.perks) {
        return ::RogueliteRun.perks[perkId];
    }
    return 0;
}

function ApplyAllPerks() {
    local speedRank = GetPerkRank("speed");
    local jumpRank = GetPerkRank("jump");
    local rapidRank = GetPerkRank("rapid_portal");
    local wideRank = GetPerkRank("wide_portal");
    local airRank = GetPerkRank("air_control");
    local anyRank = GetPerkRank("any_surface");

    // 1. Speed via player_speedmod
    if (::RogueliteRun.speedModEnt == null || !::RogueliteRun.speedModEnt.IsValid()) {
        local sm = Entities.CreateByClassname("player_speedmod");
        sm.__KeyValueFromString("targetname", "@roguelite_speedmod");
        ::RogueliteRun.speedModEnt = sm;
    }
    local speedMult = 1.0 + (0.25 * speedRank);
    EntFireByHandle(::RogueliteRun.speedModEnt, "ModifySpeed", speedMult.tostring(), 0.05, FindLocalPlayer(), null);

    // 2. Gravity / Higher Jump
    local grav = 600;
    if (jumpRank == 1) grav = 490;
    else if (jumpRank == 2) grav = 400;
    else if (jumpRank >= 3) grav = 330;
    RunModServerCmd("sv_gravity " + grav, 0.05);

    // 3. Faster Portal Gate Firing
    local fireDelay = 0.20;
    if (rapidRank == 1) fireDelay = 0.10;
    else if (rapidRank == 2) fireDelay = 0.05;
    else if (rapidRank >= 3) fireDelay = 0.015;
    RunModServerCmd("portalgun_fire_delay " + fireDelay, 0.05);

    // 4. Macro Portals (half-width / half-height; default 32 x 54)
    local hw = 32;
    local hh = 54;
    if (wideRank == 1) { hw = 43; hh = 73; }
    else if (wideRank >= 2) { hw = 56; hh = 95; }
    RunModServerCmd("Portals_ResizeAll " + hw + " " + hh, 0.08);

    // 5. Snappy Acceleration & Strafe
    local accel = 10 + (14 * airRank);
    local airAccel = 10 + (16 * airRank);
    RunModServerCmd("sv_accelerate " + accel, 0.05);
    RunModServerCmd("sv_airaccelerate " + airAccel, 0.05);

    // 6. Any-Surface Portals
    RunModServerCmd("sv_portal_placement_never_fail " + (anyRank > 0 ? 1 : 0), 0.05);
}

function RollPerkDraft() {
    local available = [];
    foreach (pid in ROGUELITE_PERK_ORDER) {
        local def = ROGUELITE_PERK_DEFS[pid];
        if (GetPerkRank(pid) < def.maxRank) {
            available.append(pid);
        }
    }

    ::RogueliteRun.draftChoices.clear();
    for (local i = 0; i < 3 && available.len() > 0; i++) {
        local pickIdx = RogueliteRandIndex(available.len(), i * 17 + 3);
        ::RogueliteRun.draftChoices.append(available[pickIdx]);
        available.remove(pickIdx);
    }

    ::RogueliteRun.draftOpen = (::RogueliteRun.draftChoices.len() > 0);
    if (::RogueliteRun.draftOpen) {
        ::RogueliteRun.draftPendingSend = ("RogueliteOpenDraftUI" in getroottable());
        ::RogueliteRun.draftSendAt = Time() + 0.55;
        printl("[Roguelite] Perk draft opened with " + ::RogueliteRun.draftChoices.len() + " choices.");
    } else {
        ::RogueliteRun.draftPendingSend = false;
    }
}

function SendDraftToClientVGUI() {
    if (!::RogueliteRun.draftOpen || ::RogueliteRun.draftChoices.len() == 0) return;
    if (!("RogueliteOpenDraftUI" in getroottable())) return;

    local chamberElapsed = Time() - ::RogueliteRun.chamberStartTime;
    local runElapsed = ::RogueliteRun.totalElapsedBeforeChamber + chamberElapsed;
    local cardsCsv = "";
    for (local i = 0; i < ::RogueliteRun.draftChoices.len(); i++) {
        local pid = ::RogueliteRun.draftChoices[i];
        local nextRank = GetPerkRank(pid) + 1;
        if (i > 0) cardsCsv += ",";
        cardsCsv += pid + ":" + nextRank;
    }

    local payload = ::RogueliteRun.chamberNumber + "|" + GetMapName() + "|" + FormatTimeMMSS(runElapsed) + "|" + cardsCsv;
    ::RogueliteOpenDraftUI(payload);
}

function EnsureHuds() {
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

    if (::RogueliteRun.perkHudEnt == null || !::RogueliteRun.perkHudEnt.IsValid()) {
        local phud = Entities.CreateByClassname("game_text");
        phud.__KeyValueFromString("targetname", "@roguelite_perk_hud");
        phud.__KeyValueFromString("x", "0.02");
        phud.__KeyValueFromString("y", "0.18");
        phud.__KeyValueFromString("color", "255 220 90 255");
        phud.__KeyValueFromString("color2", "255 255 255 255");
        phud.__KeyValueFromString("effect", "0");
        phud.__KeyValueFromString("fadein", "0.0");
        phud.__KeyValueFromString("fadeout", "0.0");
        phud.__KeyValueFromString("holdtime", "1.0");
        phud.__KeyValueFromString("channel", "2");
        phud.__KeyValueFromInt("spawnflags", 1);
        ::RogueliteRun.perkHudEnt = phud;
    }
}

function FormatActivePerksSummary() {
    local parts = [];
    foreach (pid in ROGUELITE_PERK_ORDER) {
        local rank = GetPerkRank(pid);
        if (rank > 0) {
            parts.append(ROGUELITE_PERK_DEFS[pid].shortName + " Lv" + rank);
        }
    }
    if (parts.len() == 0) return "None";
    local out = "";
    for (local i = 0; i < parts.len(); i++) {
        if (i > 0) out += " | ";
        out += parts[i];
    }
    return out;
}

function UpdateRogueliteHud() {
    if (!::RogueliteRun.initialized) {
        if (LoadPersistedStateFromPlayer()) {
            ::RogueliteRun.initialized = true;
            ApplyAllPerks();
        }
    }
    EnsureHuds();

    if (::RogueliteRun.hudEnt != null && ::RogueliteRun.hudEnt.IsValid()) {
        local chamberElapsed = Time() - ::RogueliteRun.chamberStartTime;
        local runElapsed = ::RogueliteRun.totalElapsedBeforeChamber + chamberElapsed;
        local text = "CHAMBER #" + ::RogueliteRun.chamberNumber +
                     "  [" + GetMapName() + "]\n" +
                     "Chamber: " + FormatTimeMMSS(chamberElapsed) +
                     "  |  Run: " + FormatTimeMMSS(runElapsed) + "\n" +
                     "Perks: " + FormatActivePerksSummary();

        EntFireByHandle(::RogueliteRun.hudEnt, "SetText", text, 0.0, null, null);
        EntFireByHandle(::RogueliteRun.hudEnt, "Display", "", 0.0, null, null);
    }

    if (::RogueliteRun.perkHudEnt != null && ::RogueliteRun.perkHudEnt.IsValid()) {
        if (::RogueliteRun.draftOpen && ::RogueliteRun.draftChoices.len() > 0 && !("RogueliteOpenDraftUI" in getroottable())) {
            local draftText = "SELECT A PERK (Press 1, 2, or 3):\n";
            for (local i = 0; i < ::RogueliteRun.draftChoices.len(); i++) {
                local pid = ::RogueliteRun.draftChoices[i];
                local def = ROGUELITE_PERK_DEFS[pid];
                local nextRank = GetPerkRank(pid) + 1;
                draftText += "[" + (i + 1) + "] " + def.name + " Lv" + nextRank + " - " + def.desc + "\n";
            }
            EntFireByHandle(::RogueliteRun.perkHudEnt, "SetText", draftText, 0.0, null, null);
            EntFireByHandle(::RogueliteRun.perkHudEnt, "Display", "", 0.0, null, null);
        } else if (Time() < ::RogueliteRun.toastUntil && ::RogueliteRun.toastText != "") {
            EntFireByHandle(::RogueliteRun.perkHudEnt, "SetText", ::RogueliteRun.toastText, 0.0, null, null);
            EntFireByHandle(::RogueliteRun.perkHudEnt, "Display", "", 0.0, null, null);
        }
    }
}

function RogueliteChoosePerk(slotIndex) {
    if (!::RogueliteRun.draftOpen) return;
    if (slotIndex < 0 || slotIndex >= ::RogueliteRun.draftChoices.len()) return;

    local pid = ::RogueliteRun.draftChoices[slotIndex];
    local def = ROGUELITE_PERK_DEFS[pid];
    local newRank = GetPerkRank(pid) + 1;
    ::RogueliteRun.perks[pid] <- newRank;
    ::RogueliteRun.draftOpen = false;
    ::RogueliteRun.toastText = "PERK ACQUIRED: " + def.name + " Lv" + newRank + "!";
    ::RogueliteRun.toastUntil = Time() + 2.5;

    local player = FindLocalPlayer();
    if (player != null) {
        player.ValidateScriptScope();
        player.GetScriptScope().rl_perks <- ::RogueliteRun.perks;
    }
    SendToConsole("play ui/menu_accept.wav");

    ApplyAllPerks();
    UpdateRogueliteHud();
    printl("[Roguelite] Perk selected: " + def.name + " Lv" + newRank);
}

::RogueliteScope <- this;

function RogueliteChoosePerkDispatch(slotIndex) {
    if ("RogueliteScope" in getroottable() && ::RogueliteScope != null) {
        ::RogueliteScope.RogueliteChoosePerk(slotIndex);
    }
}
::RogueliteChoosePerkGlobal <- RogueliteChoosePerkDispatch;

function RogueliteOnMapStart() {
    ::RogueliteScope <- this;
    ::RogueliteChoosePerkGlobal <- RogueliteChoosePerkDispatch;

    ::RogueliteRun.chamberStartTime = Time();
    ::RogueliteRun.lastHudUpdate = -1.0;
    ::RogueliteRun.toastText = "";
    ::RogueliteRun.toastUntil = 0.0;
    ::RogueliteRun.draftPendingSend = false;
    ::RogueliteRun.initialized = LoadPersistedStateFromPlayer();
    ApplyAllPerks();
    RollPerkDraft();
    EnsureHuds();
    UpdateRogueliteHud();
    printl("[Roguelite] Entered chamber #" + ::RogueliteRun.chamberNumber + " (" + GetMapName() + ")");
}

function RogueliteThink() {
    local now = Time();
    if (::RogueliteRun.draftPendingSend && now >= ::RogueliteRun.draftSendAt && FindLocalPlayer() != null) {
        ::RogueliteRun.draftPendingSend = false;
        SendDraftToClientVGUI();
    }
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
    if ("RogueliteOpenDraftUI" in getroottable()) {
        ::RogueliteOpenDraftUI("CLOSE");
    }
    local chamberElapsed = Time() - ::RogueliteRun.chamberStartTime;
    local newTotal = ::RogueliteRun.totalElapsedBeforeChamber + chamberElapsed;
    local nextChamber = ::RogueliteRun.chamberNumber + 1;

    printl("[Roguelite] Cleared " + GetMapName() + " in " + FormatTimeMMSS(chamberElapsed) +
           " | Total Run: " + FormatTimeMMSS(newTotal));

    SaveStateToPlayer(nextChamber, newTotal);
    return RoguelitePickNextMap();
}

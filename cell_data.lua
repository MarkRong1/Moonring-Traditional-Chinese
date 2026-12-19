local tools = require ("library.tools")
local class = require "library.middleclass"
CCellData = class('CCellData')

CCellData.static.RANDOMISE_POSITION = true
CCellData.static.TRANSPARENT    = true
CCellData.static.RANDOM_CELL    = 999
CCellData.static.WAVE   = 998
---------------------------------------
function CCellData.populate()

  CCellData.static.rootToCol = {}
  CCellData.static.rootToCol["path"]        = {.7,.7,.7}
  CCellData.static.rootToCol["sea"]         = {.2,.2,.2}
  CCellData.static.rootToCol["mountains"]   = {1,1,1}
  CCellData.static.rootToCol["hills"]       = {.9,.9,.9}
  CCellData.static.rootToCol["swamp"]       = {.55,.55,.55}
  CCellData.static.rootToCol["bushes"]      = {.35,.35,.35}
  CCellData.static.rootToCol["trees"]       = {.3,.3,.3}

--------------------------------------------------------
  CCellData.static.unlockTileData = {}
  CCellData.static.unlockTileData["doorLocked"]       = {tile = "doorClosed",         text = "Gears turn beneath your feet as something on the level unlocks."}
  CCellData.static.unlockTileData["doorLocked2"]      = {tile = "doorClosed",         text = "Gears turn beneath your feet as something on the level unlocks."}
  CCellData.static.unlockTileData["doorMetal"]        = {tile = "doorOpen",           text = "Gears turn beneath your feet as something on the level opens."}
  CCellData.static.unlockTileData["doorBroken"]       = {tile = "junk",               text = "Gears grind as mechanism strains to move something broken!"}
  CCellData.static.unlockTileData["doorOpen"]         = {tile = "doorOpen",           text = "Gears grind as mechanism strains to move something already unlocked!"}
  CCellData.static.unlockTileData["gateLocked"]       = {tile = "gateClosed",         text = "Gears turn beneath your feet as something on the level unlocks."}
  CCellData.static.unlockTileData["lava"]             = {tile = "deadEmbers",         text = "Gears turn beneath your feet and you hear a hiss as, somewhere, a great heat is quenched."}
  CCellData.static.unlockTileData["sea"]              = {tile = "dungeonBridge",      text = "Gears turn beneath your feet as something drops into place elsewhere."}
  CCellData.static.unlockTileData["void"]             = {tile = "dungeonBridge",      text = "Gears turn beneath your feet as something drops into place elsewhere."}
  CCellData.static.unlockTileData["staticFire"]       = {tile = "deadEmbers",         text = "Gears turn beneath your feet and you hear a hiss as a flame dissipates."}
  CCellData.static.unlockTileData["ward"]             = {tile = "deadEmbers",         text = "Gears turn beneath your feet and you hear a hiss as a barrier dissipates."}
  CCellData.static.unlockTileData["chestLocked"]      = {tile = "chestClosed",        text = ""}
  CCellData.static.unlockTileData["caveSecretDoor"]   = {tile = "doorOpen",           text = ""}
  CCellData.static.unlockTileData["secretDoor"]       = {tile = "doorOpen",           text = ""}
  CCellData.static.unlockTileData["secretDoor2"]      = {tile = "doorOpen",           text = ""}
  CCellData.static.unlockTileData["secretDoor3"]      = {tile = "doorOpen",           text = ""}
  CCellData.static.unlockTileData["secretDoor3"]      = {tile = "doorOpen",           text = ""}
  -- While these are not technically 'unlocked' they are objects that altered by the player
  CCellData.static.unlockTileData["weaponRackFull"]   = {tile = "weaponRackEmpty",    text = ""}
  CCellData.static.unlockTileData["potionShelf"]      = {tile = "potionShelfEmpty",    text = ""}
  CCellData.static.unlockTileData["armourStandFull"]  = {tile = "armourStandEmpty",   text = ""}

  -- Tiles which have Triggers underneath stating what objects they hold
  CCellData.static.lootedTileData = {}
  CCellData.static.lootedTileData["chestClosed"]      = "chestOpen"
  CCellData.static.lootedTileData["chestLocked"]      = "chestOpen"
  CCellData.static.lootedTileData["crateClosed"]      = "crateOpen"
  CCellData.static.lootedTileData["barrelClosed"]     = "barrelOpen"
  CCellData.static.lootedTileData["bookshelf"]        = "bookshelfSearched"

  CCellData.static.cellTypeArray =
  {
    --        name                root                tiles                   col             high,blocksMissiles, walkable      swimmable,   flyable,  transparency     offset_mod  bucket_offset randomisePos lightRadius
    CCellData("blank",            "blank",            {"blank"},              WHITE,          0,   false,          true,         false,    true,    true,             0,          0),

    CCellData("mountains",        "mountains",        {"mountains", "mountains_2",  "mountains_3", "mountains_4"},
                                                                              WHITE,          3,   true,           false,        false,    false,    false,            CCellData.RANDOM_CELL,          24),

    CCellData("hills",            "hills",            {"hills", "hills_2", "hills_3","hills_4", "hills_5"},
                                                                              WHITE,          2,   false,          true,         false,    true,     true,             CCellData.RANDOM_CELL,          0),
    CCellData("swamp",            "swamp",            {"swamp", "swamp_2"},  WHITE,          0,   false,          true,         false,    true,     true,             CCellData.RANDOM_CELL,          0),

    CCellData("floor",            "floor",            {"floor", "floor_2", "floor_3"},
                                                                              WHITE,          0,   false,          true,         false,    true,     true,             CCellData.RANDOM_CELL,          0),

    CCellData("grass",            "grass",            {"grass", "grass_2", "grass_3"},
                                                                              WHITE,          0,   false,          true,         false,    true,     true,             CCellData.RANDOM_CELL,          0),

    CCellData("bushes",           "bushes",           {"bushes", "bushes_2"}, WHITE,          0,   false,          true,         false,    true,    true,             CCellData.RANDOM_CELL,          12),

    CCellData("trees",            "trees",            {"trees", "trees_2"},   WHITE,          1,   true,           true,         false,    true,   false,             CCellData.RANDOM_CELL,          12),

    CCellData("wall",             "wall",             {"wall"},               WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("doorClosed",       "doorClosed",       {"door_closed"},        WHITE,          3,   true,           true,         false,    true,    false,              0,          0),
    CCellData("doorOpen",         "doorOpen",         {"door_open"},          WHITE,          0,   false,          true,         false,    true,     true,              0,          0),

    CCellData("sea",              "sea",              {"wave_1"},
                                                                              WHITE,          0,   false,          false,         true,     true,     true,            0,          0, CCellData.RANDOMISE_POSITION),
    --        name                root                tiles                   col             high,blocksMissiles, walkable      swimmable,   flyable,  transparency     offset_mod  bucket_offset randomisePos lightRadius


    CCellData("sand",             "sand",             {"null"},               WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("window",           "window",           {"window"},             WHITE,          0,   true,           false,        false,    false,     true,             0,          24),

    CCellData("town",             "town",             {"town"},               WHITE,          0,   false,          true,         false,    true,      true,             0,          0, false, 1),

    CCellData("path",             "path",             {"path_ns"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("bridge",           "bridge",           {"bridge_ns"},          WHITE,          0,   false,          true,         false,    true,      true,              0,          0),

    CCellData("path_ns",          "path",             {"path_ns"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_ew",          "path",             {"path_ew"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_nw",          "path",             {"path_nw"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_ne",          "path",             {"path_ne"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_se",          "path",             {"path_se"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_sw",          "path",             {"path_sw"},            WHITE,          0,   false,          true,         false,    true,      true,             0,          0),

    CCellData("path_new",         "path",             {"path_new"},           WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_sew",         "path",             {"path_sew"},           WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_nse",         "path",             {"path_nse"},           WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_nsw",         "path",             {"path_nsw"},           WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    CCellData("path_nsew",        "path",             {"path_nsew"},          WHITE,          0,   false,          true,         false,    true,      true,             0,          0),
    --        name                root                tiles                   col                       high,  block_missiles,  walkable    swimmable, flyable,   transparency     offset_mod  bucket_offset randPos LightRadius
    CCellData("bridge_ns",        "bridge",           {"bridge_ns"},          WHITE,                    0,   false,          true,         false,      true,     true,              0,          0),
    CCellData("bridge_ew",        "bridge",           {"bridge_ew"},          WHITE,                    0,   false,          true,         false,      true,     true,              0,          0),

    CCellData("cave_entrance",    "cave_entrance",    {"cave_entrance"},      WHITE,                    3,    true,           true,         false,    true,      true,             0,          0),

    CCellData("wallTop",          "wallTop",           {"wall_top"},           WHITE,                  0,   true,           false,        false,    false,     false,            0,          24),

    CCellData("sea",                "sea",              {"sea", "sea_2"},    WHITE,                     0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_ns",             "sea",              {"sea_ns", "sea_ns_2"},WHITE,                   0,   false,          false,        true,     true,       true,              CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_ew",             "sea",              {"sea_ew", "sea_ew_2"},WHITE,                   0,   false,          false,        true,     true,       true,              CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_n",              "sea",              {"sea_n", "sea_n_2"},            WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_s",              "sea",              {"sea_s","sea_s_2"},            WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_e",              "sea",              {"sea_e","sea_e_2"},            WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_w",              "sea",              {"sea_w","sea_w_2"},            WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_ne",             "sea",              {"sea_ne","sea_ne_2"},           WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_se",             "sea",              {"sea_se","sea_se_2"},           WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nw",             "sea",              {"sea_nw","sea_nw_2"},           WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_sw",             "sea",              {"sea_sw","sea_sw_2"},           WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nse",            "sea",              {"sea_nse","sea_nse_2"},          WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsw",            "sea",              {"sea_nsw","sea_nsw_2"},          WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_new",            "sea",              {"sea_new","sea_new_2"},          WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_sew",            "sea",              {"sea_sew","sea_sew_2"},          WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew",           "sea",              {"sea_nsew","sea_nsew_2"},         WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_surrounded",     "sea",              {"null"},                           WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_ne_ne",          "sea",              {"sea_ne_ne","sea_ne_ne_2"},        WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_se_se",          "sea",              {"sea_se_se","sea_se_se_2"},        WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nw_nw",          "sea",              {"sea_nw_nw","sea_nw_nw_2"},        WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_sw_sw",          "sea",              {"sea_sw_sw","sea_sw_sw_2"},        WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nse_ne_se",      "sea",              {"sea_nse_ne_se", "sea_nse_ne_se_2"},WHITE,         0,  false,            false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsw_nw_sw",      "sea",              {"sea_nsw_nw_sw", "sea_nsw_nw_sw_2"},WHITE,         0,  false,            false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_new_nw_ne",      "sea",              {"sea_new_nw_ne", "sea_new_nw_ne_2"},WHITE,         0,  false,            false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_sew_se_sw",      "sea",              {"sea_sew_se_sw", "sea_sew_se_sw_2"},WHITE,         0,  false,            false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_nw",        "sea",              {"sea_nsew_nw","sea_nsew_nw_2"},      WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_ne",        "sea",              {"sea_nsew_ne","sea_nsew_ne_2"},      WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_se",        "sea",              {"sea_nsew_se","sea_nsew_se_2"},      WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_sw",        "sea",              {"sea_nsew_sw","sea_nsew_sw_2"},      WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_ne_se",     "sea",              {"sea_nsew_ne_se","sea_nsew_ne_se_2"},WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_nw_sw",     "sea",              {"sea_nsew_nw_sw","sea_nsew_nw_sw_2"},WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_nw_ne",     "sea",              {"sea_nsew_nw_ne","sea_nsew_nw_ne_2"},WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_se_sw",     "sea",              {"sea_nsew_se_sw","sea_nsew_se_sw_2"},WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_ne_se_sw",  "sea",              {"sea_nsew_ne_se_sw","sea_nsew_ne_se_sw_2"},WHITE,    0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_nw_se_sw",  "sea",              {"sea_nsew_nw_se_sw","sea_nsew_nw_se_sw_2"},WHITE,    0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_nw_ne_sw",  "sea",              {"sea_nsew_nw_ne_sw","sea_nsew_nw_ne_sw_2"},WHITE,    0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_nw_ne_se",  "sea",              {"sea_nsew_nw_ne_se","sea_nsew_nw_ne_se_2"},WHITE,    0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsw_sw",         "sea",              {"sea_nsw_sw","sea_nsw_sw_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsw_nw",         "sea",              {"sea_nsw_nw","sea_nsw_nw_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nse_se",         "sea",              {"sea_nse_se","sea_nse_se_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nse_ne",         "sea",              {"sea_nse_ne","sea_nse_ne_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_new_nw",         "sea",              {"sea_new_nw","sea_new_nw_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_new_ne",         "sea",              {"sea_new_ne","sea_new_ne_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_sew_se",         "sea",              {"sea_sew_se","sea_sew_se_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_sew_sw",         "sea",              {"sea_sew_sw","sea_sew_sw_2"},       WHITE,          0,   false,          false,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    --        name                  root                tiles                 col             high,  blocksMissiles,walkable      swimmable, flyable, transparency     offset_mod  bucket_offset randPos LightRadius
    CCellData("wallPeak",           "wallPeak",         {"wall_peak"},        WHITE,          3,   true,          false,        false,     false,   false,            0,          24),
    CCellData("wallPeakWindow",     "wallPeakWindow",   {"wall_peak_window"}, WHITE,          0,   true,          false,        false,     false,   false,            0,          24),
    CCellData("treeSingle",         "treeSingle",       {"tree_single", "tree_single_2", "tree_single_3", "tree_single_4", "tree_single_5", "tree_single_6"},
                                                                              WHITE,          3,   true,          false,        false,      false,    false,           CCellData.RANDOM_CELL, 24,  false, 0),

    CCellData("grassTorch",          "grassTorch",      {"grass_torch_1", "grass_torch_2", "grass_torch_3"},
                                                                              WHITE,          3,   true,          false,        false,    false,  true,            4,                    24,  false, 2),

    CCellData("woodFloor",          "woodFloor",        {"floor_wood", "floor_wood_2", "floor_wood_3"},
                                                                              WHITE,          0,   false,         true,         false,    true,    true,             CCellData.RANDOM_CELL,          0),

    CCellData("doorLocked",         "doorLocked",       {"door_locked"},      WHITE,          3,   true,          false,        false,    false,  false,            0,          0),
    CCellData("bed",                "bed",              {"bed"},              WHITE,          0,   false,         true,         false,    true,  true,             0,          0),
    CCellData("table",              "table",            {"table"},            WHITE,          0,   false,         false,        false,    false,  true,             0,          24),
    CCellData("chair",              "chair",            {"chair"},            WHITE,          0,   false,         true,         false,    true,  true,             0,          0),
    CCellData("stove",              "stove",            {"stove_1", "stove_2", "stove_3"},
                                                                              WHITE,          0,   false,         false,         false,    false,  true,            0,          0, false,       1),

    CCellData("wallRuinLeft",       "wallRuinLeft",     {"wall_ruin_left"},   WHITE,          3,   true,          false,         false,    false,  true,            0,          24),
    CCellData("wallRuinRight",      "wallRuinRight",    {"wall_ruin_right"},  WHITE,          3,   true,          false,         false,    false,  true,            0,          24),
    CCellData("barrelClosed",       "barrelClosed",     {"barrel_closed"},    WHITE,          0,   false,         false,         false,    false,  true,            0,          24),
    CCellData("crateClosed",        "crateClosed",      {"crate_closed"},     WHITE,          0,   false,         false,         false,    false,  true,            0,          24),
    CCellData("fenceHorizontal",    "fenceHorizontal",  {"fence_horizontal"},
                                                                                WHITE,          0,   false,         false,        false,    false,  true,            0,          24),
    CCellData("fenceVertical",      "fenceVertical",    {"fence_vertical"},   WHITE,          0,   false,         false,         false,    false,  true,            0,          24),
    CCellData("fenceCorner",        "fenceCorner",      {"fence_corner"},     WHITE,          0,   false,         false,         false,    false,  true,            0,          24),

    CCellData("gateClosed",         "gateClosed",        {"gate_closed"},     WHITE,          0,   false,         true,         false,    true,  true,            0,          24),

    CCellData("gateLocked",         "gateLocked",        {"gate_locked"},     WHITE,          0,   false,         false,         false,    false,  true,            0,          24),
    CCellData("gateOpen",           "gateOpen",          {"gate_open"},       WHITE,          0,   false,         true,          false,    true,   true,            0,          0),

    CCellData("bookshelf",          "bookshelf",          {"bookshelf"},      WHITE,          0,    true,         false,         false,    false,  true,            0,          0),
    CCellData("signWeapons",        "signWeapons",        {"sign_weapons"},   WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("signArmour",         "signArmour",         {"sign_armour"},    WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("signItems",          "signItems",          {"sign_items"},     WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("signMagic",          "signMagic",          {"sign_magic"},     WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("signPub",            "signPub",            {"sign_pub"},       WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("signInn",            "signInn",            {"sign_inn"},       WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("signFood",           "signFood",           {"sign_food"},      WHITE,          3,    true,         false,         false,    false,  false,           0,          24),
    CCellData("grave",              "grave",              {"grave", "grave_2"},
                                                                              WHITE,          0,    false,        false,         false,    false,  true,            CCellData.RANDOM_CELL,          24),
    --        name                  root                tiles                 col             high,  blocksMissiles, walkable    swimmable, flyable,transparency     offset_mod  bucket_offset randPos LightRadius
    CCellData("rocks",              "rocks",              {"rocks", "rocks_2"},
                                                                              WHITE,          0,    false,        false,         false,    false,  true,            CCellData.RANDOM_CELL,          24),
    CCellData("arrowSlit",          "arrowSlit",          {"arrow_slit"},     WHITE,          0,    false,        false,        false,    false,  true,             0,          24),
    CCellData("wallCrackHorizontal","wallCrackHorizontal",{"wall_crack_horizontal"},
                                                                              WHITE,          0,    false,        true,         false,      true,  true,             0,          24),
    CCellData("wallCrackVertical",  "wallCrackVertical",  {"wall_crack_vertical"},
                                                                              WHITE,          0,    false,        true,         false,      true,  true,             0,          0),
    CCellData("fern",               "fern",               {"fern", "fern_2","fern_3", "fern_4"},
                                                                              WHITE,          0,   false,          true,         false,    true,  true,             CCellData.RANDOM_CELL,          0),
    CCellData("bushSingle",         "fern",               {"bush_single", "bush_single_2"},
                                                                              WHITE,          0,   false,          true,         false,    true,  true,             CCellData.RANDOM_CELL,          0),
    CCellData("stairsDown",         "stairsDown",         {"steps_down"},
                                                                              WHITE,          0,   false,          true,        false,    true,  true,             0,          0),
    CCellData("stairsUp",           "stairsUp",           {"steps_up"},
                                                                              WHITE,          0,   true,          true,         false,    true,  true,             0,          0),

    CCellData("bridge_long_ns",     "bridge",             {"bridge_long_ns"},WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("bridge_long_ew",     "bridge",             {"bridge_long_ew"},WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("bridge_long_n",      "bridge",             {"bridge_long_n"}, WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("bridge_long_e",      "bridge",             {"bridge_long_e"}, WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("bridge_long_s",      "bridge",             {"bridge_long_s"}, WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("bridge_long_w",      "bridge",             {"bridge_long_w"}, WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("wallSign",           "wallSign",           {"wall_sign_words"}, WHITE,        0,   true,           false,        false,    false, false,           0,          24),
    CCellData("wildernessSign",     "wildernessSign",     {"wilderness_sign_words"}, WHITE,  0,   true,           false,        false,    false, true,           0,          24),
    CCellData("village",            "village",            {"village"},       WHITE,          0,   false,          true,         false,    true, true,             0,          0, false, 1),
    --        name                    root                tiles                                     col             high,  blocksMissiles, walkable    swimmable, flyable, transparency     offset_mod  bucket_offset randPos LightRadius
    CCellData("sea_nsew_nw_se",     "sea",              {"sea_nsew_nw_se", "sea_nsew_nw_se_2"},   WHITE,          0,   false,          false,        true,     true,    true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("sea_nsew_ne_sw",     "sea",              {"sea_nsew_ne_sw", "sea_nsew_ne_sw_2"},   WHITE,          0,   false,          false,        true,     true,    true,             CCellData.RANDOM_CELL,          0, false),

    CCellData("floorTorch",          "floorTorch",          {"floor_torch_1", "floor_torch_2", "floor_torch_3"},
                                                                                                    WHITE,          3,   true,          false,        false,    false, true,              4,                    24,  false, 2),
    CCellData("pavingTorch",         "pavingTorch",        {"paving_torch_1", "paving_torch_2", "paving_torch_3"},
                                                                                                    WHITE,          3,   true,          false,        false,    false, true,              4,                    24,  false, 2),

    CCellData("cave",                 "cave",               {"cave_single_wall", "cave_single_wall_2", "cave_single_wall_3", "cave_single_wall_4"},
                                                                                                      WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,                               24),

    CCellData("cliff",                "cliff",              {"cliff", "cliff_2"},                   WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_ns",             "cliff",              {"cliff_ns", "cliff_ns_2"},             WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_ew",             "cliff",              {"cliff_ew", "cliff_ew_2"},             WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_n",              "cliff",              {"cliff_n", "cliff_n_2"},               WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_s",              "cliff",              {"cliff_s","cliff_s_2"},                WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_e",              "cliff",              {"cliff_e","cliff_e_2"},                WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_w",              "cliff",              {"cliff_w","cliff_w_2"},                WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_ne",             "cliff",              {"cliff_ne","cliff_ne_2"},              WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_se",             "cliff",              {"cliff_se","cliff_se_2"},              WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nw",             "cliff",              {"cliff_nw","cliff_nw_2"},              WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_sw",             "cliff",              {"cliff_sw","cliff_sw_2"},              WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nse",            "cliff",              {"cliff_nse","cliff_nse_2"},            WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsw",            "cliff",              {"cliff_nsw","cliff_nsw_2"},            WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_new",            "cliff",              {"cliff_new","cliff_new_2"},            WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_sew",            "cliff",              {"cliff_sew","cliff_sew_2"},            WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew",           "cliff",              {"cliff_nsew","cliff_nsew_2"},          WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_surrounded",     "cliff",              {"blank"},                              WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_ne_ne",          "cliff",              {"cliff_ne_ne","cliff_ne_ne_2"},        WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_se_se",          "cliff",              {"cliff_se_se","cliff_se_se_2"},        WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nw_nw",          "cliff",              {"cliff_nw_nw","cliff_nw_nw_2"},        WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_sw_sw",          "cliff",              {"cliff_sw_sw","cliff_sw_sw_2"},        WHITE,            3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nse_ne_se",      "cliff",              {"cliff_nse_ne_se", "cliff_nse_ne_se_2"},WHITE,           3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsw_nw_sw",      "cliff",              {"cliff_nsw_nw_sw", "cliff_nsw_nw_sw_2"},WHITE,           3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_new_nw_ne",      "cliff",              {"cliff_new_nw_ne", "cliff_new_nw_ne_2"},WHITE,           3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_sew_se_sw",      "cliff",              {"cliff_sew_se_sw", "cliff_sew_se_sw_2"},WHITE,           3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw",        "cliff",              {"cliff_nsew_nw","cliff_nsew_nw_2"},      WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_ne",        "cliff",              {"cliff_nsew_ne","cliff_nsew_ne_2"},      WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_se",        "cliff",              {"cliff_nsew_se","cliff_nsew_se_2"},      WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_sw",        "cliff",              {"cliff_nsew_sw","cliff_nsew_sw_2"},      WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw_se",     "cliff",              {"cliff_nsew_nw_se", "cliff_nsew_nw_se_2"},   WHITE,      3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_ne_sw",     "cliff",              {"cliff_nsew_ne_sw", "cliff_nsew_ne_sw_2"},   WHITE,      3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_ne_se",     "cliff",              {"cliff_nsew_ne_se","cliff_nsew_ne_se_2"},WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw_sw",     "cliff",              {"cliff_nsew_nw_sw","cliff_nsew_nw_sw_2"},WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw_ne",     "cliff",              {"cliff_nsew_nw_ne","cliff_nsew_nw_ne_2"},WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_se_sw",     "cliff",              {"cliff_nsew_se_sw","cliff_nsew_se_sw_2"},WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_ne_se_sw",  "cliff",              {"cliff_nsew_ne_se_sw","cliff_nsew_ne_se_sw_2"},WHITE,    3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw_se_sw",  "cliff",              {"cliff_nsew_nw_se_sw","cliff_nsew_nw_se_sw_2"},WHITE,    3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw_ne_sw",  "cliff",              {"cliff_nsew_nw_ne_sw","cliff_nsew_nw_ne_sw_2"},WHITE,    3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsew_nw_ne_se",  "cliff",              {"cliff_nsew_nw_ne_se","cliff_nsew_nw_ne_se_2"},WHITE,    3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsw_sw",         "cliff",              {"cliff_nsw_sw","cliff_nsw_sw_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nsw_nw",         "cliff",              {"cliff_nsw_nw","cliff_nsw_nw_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nse_se",         "cliff",              {"cliff_nse_se","cliff_nse_se_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_nse_ne",         "cliff",              {"cliff_nse_ne","cliff_nse_ne_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_new_nw",         "cliff",              {"cliff_new_nw","cliff_new_nw_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_new_ne",         "cliff",              {"cliff_new_ne","cliff_new_ne_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_sew_se",         "cliff",              {"cliff_sew_se","cliff_sew_se_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
    CCellData("cliff_sew_sw",         "cliff",              {"cliff_sew_sw","cliff_sew_sw_2"},        WHITE,          3,   true,           false,        false,    false, false,            CCellData.RANDOM_CELL,          24),
      --        name                    root                tiles                                     col             high,  blocksMissiles, walkable    swimmable, flyable, transparency     offset_mod  bucket_offset randPos LightRadius

    CCellData("secretDoor",           "secretDoor",         {"secret_door"},                          WHITE,          3,   true,           false,        false,    false, false,            0,          24),
    CCellData("chestClosed",          "chestClosed",        {"chest_closed"},                         WHITE,          3,   false,           false,        false,    false, true,            0,          24),
    CCellData("chestOpen",            "chestOpen",          {"chest_open"},                           WHITE,          3,   false,           false,        false,    false, true,            0,          24),
    CCellData("plateOff",             "plateOff",           {"plate_off"},                            WHITE,          0,   false,          true,         false,    true,  true,             0,          0),
    CCellData("plateOn",              "plateOn",            {"plate_on"},                             WHITE,          0,   false,          true,         false,    true,  true,             0,          0),
    CCellData("trapSpikesOn",         "trapSpikesOn",       {"trap_spikes_on"},                      WHITE,           0,   false,          true,         false,    true,  true,             0,          0),
    CCellData("trapSpikesOff",        "trapSpikesOff",      {"trap_spikes_off"},                      WHITE,          0,   false,          true,         false,    true,  true,             0,          0),
    CCellData("longGrass",            "longGrass",          {"long_grass", "long_grass_2", "long_grass_3", "long_grass_4"},
                                                                                                      WHITE,          1,   true,           true,         false,    true,  false,            CCellData.RANDOM_CELL,          24),
    CCellData("dungeonBridge",        "dungeonBridge",      {"dungeon_bridge_ns"},                    WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("dungeonBridge_ns",     "dungeonBridge",      {"dungeon_bridge_ns"},                    WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("dungeonBridge_ew",     "dungeonBridge",      {"dungeon_bridge_ew"},                    WHITE,          0,   false,          true,         false,    true,  true,              0,          0),
    CCellData("rottenFloor",          "rottenFloor",        {"floor_rotten", "floor_rotten_2", "floor_rotten_3"},
                                                                                                        WHITE,          0,   false,         true,         false,    true,  true,             CCellData.RANDOM_CELL,          0),
    CCellData("barrelOpen",           "barrelOpen",         {"barrel_open"},                          WHITE,          0,   false,         false,         false,    false,  true,            0,          0),
    CCellData("crateOpen",            "crateOpen",          {"crate_open"},                           WHITE,          0,   false,         false,         false,    false,  true,            0,          0),
    CCellData("junk",                 "junk",               {"junk"},                                 WHITE,          0,   false,         true,           false,    true, true,             0,          0),
     --        name                    root                tiles                                 col             high,  blocksMissiles, walkable      swimmable, flyable, transparency     offset_mod                       bucket_offset randPos LightRadius
    CCellData("lava",                "lava",              {"lava", "lava_2"},                   WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_ns",             "lava",              {"lava_ns", "lava_ns_2"},             WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_ew",             "lava",              {"lava_ew", "lava_ew_2"},             WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_n",              "lava",              {"lava_n", "lava_n_2"},               WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_s",              "lava",              {"lava_s","lava_s_2"},                WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_e",              "lava",              {"lava_e","lava_e_2"},                WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_w",              "lava",              {"lava_w","lava_w_2"},                WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_ne",             "lava",              {"lava_ne","lava_ne_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_se",             "lava",              {"lava_se","lava_se_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nw",             "lava",              {"lava_nw","lava_nw_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_sw",             "lava",              {"lava_sw","lava_sw_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nse",            "lava",              {"lava_nse","lava_nse_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsw",            "lava",              {"lava_nsw","lava_nsw_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_new",            "lava",              {"lava_new","lava_new_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_sew",            "lava",              {"lava_sew","lava_sew_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew",           "lava",              {"lava_nsew","lava_nsew_2"},          WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_surrounded",     "lava",              {"null"},                              WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_ne_ne",          "lava",              {"lava_ne_ne","lava_ne_ne_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_se_se",          "lava",              {"lava_se_se","lava_se_se_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nw_nw",          "lava",              {"lava_nw_nw","lava_nw_nw_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_sw_sw",          "lava",              {"lava_sw_sw","lava_sw_sw_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nse_ne_se",      "lava",              {"lava_nse_ne_se", "lava_nse_ne_se_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsw_nw_sw",      "lava",              {"lava_nsw_nw_sw", "lava_nsw_nw_sw_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_new_nw_ne",      "lava",              {"lava_new_nw_ne", "lava_new_nw_ne_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_sew_se_sw",      "lava",              {"lava_sew_se_sw", "lava_sew_se_sw_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw",        "lava",              {"lava_nsew_nw","lava_nsew_nw_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_ne",        "lava",              {"lava_nsew_ne","lava_nsew_ne_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_se",        "lava",              {"lava_nsew_se","lava_nsew_se_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_sw",        "lava",              {"lava_nsew_sw","lava_nsew_sw_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw_se",     "lava",              {"lava_nsew_nw_se", "lava_nsew_nw_se_2"},   WHITE,     0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_ne_sw",     "lava",              {"lava_nsew_ne_sw", "lava_nsew_ne_sw_2"},   WHITE,      0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_ne_se",     "lava",              {"lava_nsew_ne_se","lava_nsew_ne_se_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw_sw",     "lava",              {"lava_nsew_nw_sw","lava_nsew_nw_sw_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw_ne",     "lava",              {"lava_nsew_nw_ne","lava_nsew_nw_ne_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_se_sw",     "lava",              {"lava_nsew_se_sw","lava_nsew_se_sw_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_ne_se_sw",  "lava",              {"lava_nsew_ne_se_sw","lava_nsew_ne_se_sw_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw_se_sw",  "lava",              {"lava_nsew_nw_se_sw","lava_nsew_nw_se_sw_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw_ne_sw",  "lava",              {"lava_nsew_nw_ne_sw","lava_nsew_nw_ne_sw_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsew_nw_ne_se",  "lava",              {"lava_nsew_nw_ne_se","lava_nsew_nw_ne_se_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsw_sw",         "lava",              {"lava_nsw_sw","lava_nsw_sw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nsw_nw",         "lava",              {"lava_nsw_nw","lava_nsw_nw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nse_se",         "lava",              {"lava_nse_se","lava_nse_se_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_nse_ne",         "lava",              {"lava_nse_ne","lava_nse_ne_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_new_nw",         "lava",              {"lava_new_nw","lava_new_nw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_new_ne",         "lava",              {"lava_new_ne","lava_new_ne_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_sew_se",         "lava",              {"lava_sew_se","lava_sew_se_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("lava_sew_sw",         "lava",              {"lava_sew_sw","lava_sew_sw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    --        name                    root                tiles                                 col               high,  blocksMissiles, walkable      swimmable, flyable,  transparency     offset_mod                       bucket_offset randPos LightRadius
    CCellData("void",                "void",              {"void", "void_2"},                   WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_ns",             "void",              {"void_ns", "void_ns_2"},             WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_ew",             "void",              {"void_ew", "void_ew_2"},             WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_n",              "void",              {"void_n", "void_n_2"},               WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_s",              "void",              {"void_s","void_s_2"},                WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_e",              "void",              {"void_e","void_e_2"},                WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_w",              "void",              {"void_w","void_w_2"},                WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_ne",             "void",              {"void_ne","void_ne_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_se",             "void",              {"void_se","void_se_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nw",             "void",              {"void_nw","void_nw_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_sw",             "void",              {"void_sw","void_sw_2"},              WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nse",            "void",              {"void_nse","void_nse_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsw",            "void",              {"void_nsw","void_nsw_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_new",            "void",              {"void_new","void_new_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_sew",            "void",              {"void_sew","void_sew_2"},            WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew",           "void",              {"void_nsew","void_nsew_2"},          WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_surrounded",     "void",              {"null"},                              WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_ne_ne",          "void",              {"void_ne_ne","void_ne_ne_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_se_se",          "void",              {"void_se_se","void_se_se_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nw_nw",          "void",              {"void_nw_nw","void_nw_nw_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_sw_sw",          "void",              {"void_sw_sw","void_sw_sw_2"},        WHITE,            0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nse_ne_se",      "void",              {"void_nse_ne_se", "void_nse_ne_se_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsw_nw_sw",      "void",              {"void_nsw_nw_sw", "void_nsw_nw_sw_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_new_nw_ne",      "void",              {"void_new_nw_ne", "void_new_nw_ne_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_sew_se_sw",      "void",              {"void_sew_se_sw", "void_sew_se_sw_2"},WHITE,           0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw",        "void",              {"void_nsew_nw","void_nsew_nw_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_ne",        "void",              {"void_nsew_ne","void_nsew_ne_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_se",        "void",              {"void_nsew_se","void_nsew_se_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_sw",        "void",              {"void_nsew_sw","void_nsew_sw_2"},      WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw_se",     "void",              {"void_nsew_nw_se", "void_nsew_nw_se_2"},   WHITE,     0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_ne_sw",     "void",              {"void_nsew_ne_sw", "void_nsew_ne_sw_2"},   WHITE,      0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_ne_se",     "void",              {"void_nsew_ne_se","void_nsew_ne_se_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw_sw",     "void",              {"void_nsew_nw_sw","void_nsew_nw_sw_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw_ne",     "void",              {"void_nsew_nw_ne","void_nsew_nw_ne_2"},WHITE,          0,   false,           false,        false,   true,   true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_se_sw",     "void",              {"void_nsew_se_sw","void_nsew_se_sw_2"},WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_ne_se_sw",  "void",              {"void_nsew_ne_se_sw","void_nsew_ne_se_sw_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw_se_sw",  "void",              {"void_nsew_nw_se_sw","void_nsew_nw_se_sw_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw_ne_sw",  "void",              {"void_nsew_nw_ne_sw","void_nsew_nw_ne_sw_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsew_nw_ne_se",  "void",              {"void_nsew_nw_ne_se","void_nsew_nw_ne_se_2"},WHITE,    0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsw_sw",         "void",              {"void_nsw_sw","void_nsw_sw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nsw_nw",         "void",              {"void_nsw_nw","void_nsw_nw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nse_se",         "void",              {"void_nse_se","void_nse_se_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_nse_ne",         "void",              {"void_nse_ne","void_nse_ne_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_new_nw",         "void",              {"void_new_nw","void_new_nw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_new_ne",         "void",              {"void_new_ne","void_new_ne_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_sew_se",         "void",              {"void_sew_se","void_sew_se_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),
    CCellData("void_sew_sw",         "void",              {"void_sew_sw","void_sew_sw_2"},        WHITE,          0,   false,           false,        false,    true,  true,            CCellData.RANDOM_CELL,          0, false),

    CCellData("secretDoor",          "secretDoor",        {"secret_door"},                        WHITE,           3,   true,           false,        false,    false,  false,            0,          0),
    CCellData("fire",                "fire",              {"fire_cell_1", "fire_cell_2", "fire_cell_3", "fire_cell_4"},
                                                                                                  WHITE,           3,   false,           true,        false,    true,  true,            7,          0, false, 1),
    CCellData("embers",              "embers",             {"embers_1", "embers_2", "embers_3", "embers_4"},
                                                                                                  WHITE,           0,   false,           true,        false,    true,   true,            7,          0, false, 1),

   CCellData("deadEmbers",           "deadEmbers",        {"embers_dead"},
                                                                                                  WHITE,           0,   false,           true,        false,    true,   true,            0,          0, false, 0),

    CCellData("rockFloor",           "rockFloor",        {"floor_rock_1", "floor_rock_2", "floor_rock_3", "floor_rock_4", "floor_rock_5", "floor_rock_6", "floor_rock_7", "floor_rock_8", "floor_rock_9"},
                                                                                                  WHITE,          0,   false,         true,         false,    true, true,             CCellData.RANDOM_CELL,          0),
    --        name                    root                tiles                                   col             high,  blocksMissiles, walkable      swimmable, flyable,  transparency     offset_mod             bucket_offset randPos LightRadius
    CCellData("fireTrapOff",          "fireTrapOff",      {"trap_fire_off"},                      WHITE,          0,   false,          true,         false,      true,     true,             0,                    0),
    CCellData("trapdoorClosed",       "trapdoorClosed",   {"trapdoor_closed"},                   WHITE,          0,   false,          true,         false,      true,     true,             0,                    0),
    CCellData("trapdoorOpen",         "trapdoorOpen",     {"trapdoor_open"},                     WHITE,          0,   false,          false,        false,      true,     true,             0,                    0),
    CCellData("amberTrapOff",         "amberTrapOff",     {"trap_amber_off"},                   WHITE,          0,   false,           true,         false,      true,     true,             0,                    0),
    CCellData("amberTrapOn",          "amberTrapOn",      {"trap_amber_on"},                    WHITE,          0,   false,           true,         false,      true,     true,             0,                    0),
    CCellData("warpOff",              "warpOff",          {"teleport_1"},
                                                                                                  WHITE,          0,   false,          true,         false,      true,     true,             0,                   0, false, 0),
    CCellData("warpOn",               "warpOn",           {"teleport_1", "teleport_2", "teleport_3","teleport_4" },
                                                                                                  WHITE,          0,   false,          true,         false,      true,     false,             0,                   0),
    CCellData("altar",                "altar",            {"altar_1", "altar_2", "altar_3", "altar_4"},
                                                                                                  WHITE,          0,    false,        false,         false,     false,  false,               0,                    24, 0, 2),
    CCellData("altarDead",            "altarDead",        {"altar_dead"},
                                                                                                  WHITE,          0,    false,        false,         false,     false,  true,               0,                    24, 0, 0),
    CCellData("mushrooms",            "mushrooms",          {"mushrooms_1", "mushrooms_2", "mushrooms_3"},
                                                                                                  WHITE,          0,   false,       true,         false,    true,  true,               CCellData.RANDOM_CELL,24),
    CCellData("mushroomsCut",          "mushroomsCut",      {"mushrooms_cut"},
                                                                                                  WHITE,          0,   false,       true,         false,    true,  true,                CCellData.RANDOM_CELL, 0),
    CCellData("staticFire",            "staticFire",        {"static_fire_1", "static_fire_2", "static_fire_3", "static_fire_4"},
                                                                                                  WHITE,           0,   false,           false,        false,    false,  true,               7,                      0,          false, 2),
    CCellData("bones",                  "bones",            {"bones", "bones_2", "bones_3"},
                                                                                                  WHITE,           0,   false,           true,        false,    true,  true,               CCellData.RANDOM_CELL,  0,          false, 0),
    CCellData("mushroomLight",          "mushroomLight",      {"mushroom_light_1", "mushroom_light_2"},
                                                                                                  WHITE,          0,   false,          true,        false,    true,  true,                 CCellData.RANDOM_CELL,  0,          false, 2),
    CCellData("crystalLight",           "crystalLight",      {"crystal_light_1", "crystal_light_2"},
                                                                                                  WHITE,          0,   false,          false,        false,    false,  true,                 2,                    24,          false, 2),

    CCellData("tileDiamond",            "tileDiamond",       {"tile_diamond_2", "tile_diamond_1"},
                                                                                                  WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),

    CCellData("tileSquare",             "tileSquare",       {"tile_square_2", "tile_square_1"},
                                                                                                  WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),

    CCellData("floorSpikesOn",          "floorSpikesOn",     {"trap_spikes_on"},                WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn2",         "floorSpikesOn2",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn3",         "floorSpikesOn3",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn4",         "floorSpikesOn4",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn5",         "floorSpikesOn5",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn6",         "floorSpikesOn6",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn7",         "floorSpikesOn7",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOn8",         "floorSpikesOn8",     {"trap_spikes_on"},               WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesRetracted",   "floorSpikesRetracted", {"floor_spikes_off"},            WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("floorSpikesOff",         "floorSpikesOff",      {"floor_spikes_off"},             WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),
    CCellData("teleport",                "teleport",           {"teleport_1", "teleport_2", "teleport_3","teleport_4" },
                                                                                                WHITE,          0,   false,          true,         false,      true,     true,             0,                   0),
    CCellData("cityLamp",               "cityLamp",           {"city_lamp_1"},
                                                                                                WHITE,          3,   false,          false,        false,    false, true,              4,                    24,  false, 2),
    CCellData("dungeonTorch",            "dungeonTorch",        {"dungeon_torch_1", "dungeon_torch_2", "dungeon_torch_3"},
                                                                                                WHITE,          3,   true,          false,        false,    false, true,              4,                    24,  false, 2),
    --        name                    root                tiles                                 col             high,  blocksMissiles, walkable      swimmable, flyable,  transparency     offset_mod             bucket_offset randPos LightRadius

    CCellData("web",                    "web",            {"web"},
                                                                                                WHITE,          2,   true,          true,         false,    true,     true,             CCellData.RANDOM_CELL,          0),
    CCellData("webBroken",              "webBroken",            {"web_broken"},
                                                                                                WHITE,          2,   false,          true,         false,    true,     true,             CCellData.RANDOM_CELL,          0),
    CCellData("well",                   "well",              {"well"},
                                                                                                WHITE,          1,    false,        false,         false,    false,  true,            CCellData.RANDOM_CELL,          24),
    CCellData("wallFaction1",             "wallFaction1",             {"wall_faction_1"},      WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("wallFaction2",             "wallFaction2",             {"wall_faction_2"},      WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("wallFaction3",             "wallFaction3",             {"wall_faction_3"},      WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("wallFaction4",             "wallFaction4",             {"wall_faction_4"},      WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("wallFaction5",             "wallFaction5",             {"wall_faction_5"},      WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("wallFaction6",             "wallFaction6",             {"wall_faction_6"},      WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("table2",                   "table2",                   {"table_2"},             WHITE,          0,   false,         false,        false,    false,  true,             0,          24),

    --        name                              root                tiles                       col             high,  blocksMissiles, walkable      swimmable, flyable,  transparency     offset_mod                         bucket_offset randPos LightRadius
    CCellData("shipRailUpper",                "shipRailUpper",        {"ship_rail_upper"},      WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipRailLower",                "shipRailLower",        {"ship_rail_lower"},      WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipRailLowerPorthole",        "shipRailLowerPorthole",{"ship_rail_lower_porthole"}, WHITE,      0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipProwLower1",               "shipProwLower1",       {"ship_prow_lower_1"},    WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipProwLower2",               "shipProwLower2",       {"ship_prow_lower_2"},    WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipProwLower3",               "shipProwLower3",       {"ship_prow_lower_3"},    WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipProwUpper1",               "shipProwUpper1",       {"ship_prow_upper_1"},    WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipProwUpper2",               "shipProwUpper2",       {"ship_prow_upper_2"},    WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipProwPoint",                "shipProwPoint",        {"ship_prow_point"},      WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("chestLocked",                  "chestLocked",          {"chest_locked"},         WHITE,          3,   true,           false,        false,    false,       true,            0,          24),

    CCellData("fountain",                     "fountain",            {"fountain_1", "fountain_2", "fountain_3"},
                                                                                                WHITE,          3,    false,          false,        false,     false,  true,               0,                    0, 0, 2),
    CCellData("shipRear",                     "shipRear",             {"ship_back"},            WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipRearTop",                  "shipRearTop",          {"ship_back_top"},        WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipRearBottom",               "shipRearBottom",       {"ship_back_bottom"},     WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("shipMast",                     "shipMast",             {"ship_mast"},            WHITE,          0,   true,           false,        false,     false,      false,             CCellData.RANDOM_CELL,          24, false),
    CCellData("shipSail",                     "shipSail",             {"ship_sail"},            WHITE,          0,   false,          true,        false,     true,       true,             CCellData.RANDOM_CELL,          24, false),
    CCellData("floorVerticalStripe",          "floorVerticalStripe",  {"plank_vertical_stripe"},WHITE,          0,   false,          true,         false,     true,       true,                   0, 0),
    CCellData("shipWheel",                    "shipWheel",           {"ship_wheel"},           WHITE,          0,   false,          false,        false,     true,       true,             CCellData.RANDOM_CELL,          24, false),
    CCellData("cityLamp2",                    "cityLamp2",           {"city_lamp_2"},
                                                                                                WHITE,          3,   true,          false,        false,    false,       true,              4,                    24,  false, 2),
    CCellData("crateHuge",                     "crateHuge",           {"crate_huge"},           WHITE,          0,   true,          false,        false,     true,       false,             CCellData.RANDOM_CELL,          24, false),
    CCellData("floorGrille",                  "floorGrille",        {"floor_grille"},
                                                                                                WHITE,          0,   false,         true,         false,    true,    true,             CCellData.RANDOM_CELL,          0),
    --        name                      root                tiles                                           col             high,  blocksMissiles, walkable      swimmable, flyable,  transparency     offset_mod                         bucket_offset randPos LightRadius
    CCellData("puddle",                "puddle",              {"puddle", "puddle_2"},                       WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_ns",             "puddle",              {"puddle_ns", "puddle_ns_2"},                 WHITE,          0,   false,          true,        true,     true,       true,              CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_ew",             "puddle",              {"puddle_ew", "puddle_ew_2"},                 WHITE,          0,   false,          true,        true,     true,       true,              CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_n",              "puddle",              {"puddle_n", "puddle_n_2"},                   WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_s",              "puddle",              {"puddle_s","puddle_s_2"},                    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_e",              "puddle",              {"puddle_e","puddle_e_2"},                    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_w",              "puddle",              {"puddle_w","puddle_w_2"},                    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_ne",             "puddle",              {"puddle_ne","puddle_ne_2"},                  WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_se",             "puddle",              {"puddle_se","puddle_se_2"},                  WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nw",             "puddle",              {"puddle_nw","puddle_nw_2"},                  WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_sw",             "puddle",              {"puddle_sw","puddle_sw_2"},                  WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nse",            "puddle",              {"puddle_nse","puddle_nse_2"},                WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsw",            "puddle",              {"puddle_nsw","puddle_nsw_2"},                WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_new",            "puddle",              {"puddle_new","puddle_new_2"},                WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_sew",            "puddle",              {"puddle_sew","puddle_sew_2"},                WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew",           "puddle",              {"puddle_nsew","puddle_nsew_2"},              WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_surrounded",     "puddle",              {"null"},                                     WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_ne_ne",          "puddle",              {"puddle_ne_ne","puddle_ne_ne_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_se_se",          "puddle",              {"puddle_se_se","puddle_se_se_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nw_nw",          "puddle",              {"puddle_nw_nw","puddle_nw_nw_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_sw_sw",          "puddle",              {"puddle_sw_sw","puddle_sw_sw_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nse_ne_se",      "puddle",              {"puddle_nse_ne_se", "puddle_nse_ne_se_2"},   WHITE,          0,  false,            true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsw_nw_sw",      "puddle",              {"puddle_nsw_nw_sw", "puddle_nsw_nw_sw_2"},   WHITE,          0,  false,            true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_new_nw_ne",      "puddle",              {"puddle_new_nw_ne", "puddle_new_nw_ne_2"},   WHITE,          0,  false,            true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_sew_se_sw",      "puddle",              {"puddle_sew_se_sw", "puddle_sew_se_sw_2"},   WHITE,          0,  false,            true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw",        "puddle",              {"puddle_nsew_nw","puddle_nsew_nw_2"},          WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_ne",        "puddle",              {"puddle_nsew_ne","puddle_nsew_ne_2"},          WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_se",        "puddle",              {"puddle_nsew_se","puddle_nsew_se_2"},          WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_sw",        "puddle",              {"puddle_nsew_sw","puddle_nsew_sw_2"},          WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_ne_se",     "puddle",              {"puddle_nsew_ne_se","puddle_nsew_ne_se_2"},    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw_sw",     "puddle",              {"puddle_nsew_nw_sw","puddle_nsew_nw_sw_2"},    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw_ne",     "puddle",              {"puddle_nsew_nw_ne","puddle_nsew_nw_ne_2"},    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_se_sw",     "puddle",              {"puddle_nsew_se_sw","puddle_nsew_se_sw_2"},    WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_ne_se_sw",  "puddle",              {"puddle_nsew_ne_se_sw","puddle_nsew_ne_se_sw_2"},WHITE,        0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw_se_sw",  "puddle",              {"puddle_nsew_nw_se_sw","puddle_nsew_nw_se_sw_2"},WHITE,        0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw_ne_sw",  "puddle",              {"puddle_nsew_nw_ne_sw","puddle_nsew_nw_ne_sw_2"},WHITE,        0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw_ne_se",  "puddle",              {"puddle_nsew_nw_ne_se","puddle_nsew_nw_ne_se_2"},WHITE,        0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsw_sw",         "puddle",              {"puddle_nsw_sw","puddle_nsw_sw_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsw_nw",         "puddle",              {"puddle_nsw_nw","puddle_nsw_nw_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nse_se",         "puddle",              {"puddle_nse_se","puddle_nse_se_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nse_ne",         "puddle",              {"puddle_nse_ne","puddle_nse_ne_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_new_nw",         "puddle",              {"puddle_new_nw","puddle_new_nw_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_new_ne",         "puddle",              {"puddle_new_ne","puddle_new_ne_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_sew_se",         "puddle",              {"puddle_sew_se","puddle_sew_se_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_sew_sw",         "puddle",              {"puddle_sew_sw","puddle_sew_sw_2"},            WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_nw_se",     "puddle",              {"puddle_nsew_nw_se", "puddle_nsew_nw_se_2"},   WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("puddle_nsew_ne_sw",     "puddle",              {"puddle_nsew_ne_sw", "puddle_nsew_ne_sw_2"},   WHITE,          0,   false,          true,        true,     true,       true,             CCellData.RANDOM_CELL,          0, false),
    CCellData("grassBlockingSight",    "grassBlockingSight",  {"grass", "grass_2", "grass_3"},
                                                                                                              WHITE,          0,   false,          true,         false,    true,     false,             CCellData.RANDOM_CELL,          0),

    CCellData("signAlchemy",           "signAlchemy",         {"sign_alchemy"},                               WHITE,          3,   true,          false,         false,    false,  false,               0,          24),
    CCellData("tileSqueak",             "tileSqueak",         {"tile_square_squeak"},                         WHITE,          0,   false,         true,         false,      true, true,                 0,          0),

    CCellData("tileSkull",              "tileSkull",          {"tile_skull"},                                 WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileGem",                "tileGem",            {"tile_gem"},                                   WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileDagger",             "tileDagger",         {"tile_dagger"},                                WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileLeaf",               "tileLeaf",           {"tile_leaf"},                                  WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileSnake",              "tileSnake",          {"tile_snake"},                                 WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileEye",                "tileEye",            {"tile_eye"},                                   WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileDoor",               "tileDoor",           {"tile_door"},                                  WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileHand",               "tileHand",           {"tile_hand"},                                  WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileGoblet",             "tileGoblet",         {"tile_goblet"},                                WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    --        name                      root                  tiles                                           col             high,  blocksMissiles, walkable   swimmable, flyable,  transparency     offset_mod                         bucket_offset randPos LightRadius
    CCellData("bucket",                 "bucket",             {"bucket"},                                     WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("weaponRackFull",         "weaponRackFull",     {"weapon_rack_full_1", "weapon_rack_full_2"},   WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("weaponRackEmpty",        "weaponRackEmpty",    {"weapon_rack_empty"},                          WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("gibbet",                 "gibbet",             {"gibbet_1", "gibbet_2"},                       WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("sarcophagusClosed",      "sarcophagusClosed",  {"sarcophagus_closed"},                         WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("sarcophagusOpen",        "sarcophagusOpen",    {"sarcophagus_open"},                           WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("statueNoman",            "statueNoman",        {"noman_statue"},                               WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("forge",                  "forge",              {"forge_1", "forge_2", "forge_3"},              WHITE,          0,   false,         false,        false,      false,  true,               0,                              0, false,       1),
    CCellData("anvil",                  "anvil",              {"anvil"},                                      WHITE,          0,   true,          false,        false,      false, true,                0,                              0),
    CCellData("chains",                 "chains",             {"chains", "chains_2", "chains_3"},             WHITE,          0,   false,         true,         false,      true, true,                 CCellData.RANDOM_CELL,          0),
    CCellData("bookshelfEmpty",         "bookshelfEmpty",     {"bookshelf_empty"},                            WHITE,          0,    true,         false,         false,     false,  true,               0,          0),
    CCellData("potionShelf",            "potionShelf",        {"potion_shelf_1", "potion_shelf_2"},           WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("potionShelfEmpty",       "potionShelfEmpty",   {"potion_shelf_empty"},                         WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("armourStandFull",        "armourStandFull",    {"armour_stand_full"},                          WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("armourStandEmpty",       "armourStandEmpty",   {"armour_stand_empty"},                         WHITE,          0,   true,          false,        false,      false, true,                CCellData.RANDOM_CELL,          0),
    CCellData("potClosed",              "potClosed",          {"pot_full"},                                   WHITE,          0,   true,          false,         false,    false,  true,                0,                              24),
    CCellData("potOpen",                "potOpen",            {"pot_empty"},                                  WHITE,          0,   true,          false,         false,    false,  true,                0,                              24),
    CCellData("crateHugeOpen",          "crateHugeOpen",      {"crate_huge_open"},                            WHITE,          0,   true,          false,        false,     true,  false,                CCellData.RANDOM_CELL,          24, false),
    CCellData("crateHugeBroken",        "crateHugeBroken",    {"crate_huge_broken"},                          WHITE,          0,   true,          false,        false,     true,  false,                CCellData.RANDOM_CELL,          24, false),
    CCellData("doorBroken",             "doorBroken",         {"door_broken"},                                WHITE,          0,   false,          true,         false,     true,  true,                CCellData.RANDOM_CELL,          24, false),
    CCellData("gateBroken",             "gateBroken",         {"gate_broken"},                                WHITE,          0,   false,          true,         false,     true,  true,                CCellData.RANDOM_CELL,          24, false),
    CCellData("signMercenary",          "signMercenary",      {"sign_mercenary"},                             WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("henge",                  "henge",              {"henge"},                                      WHITE,          3,    true,         true,          false,     true,  true,                0,          0),
    CCellData("ruin",                   "ruin",               {"ruin"},                                       WHITE,          0,   false,          true,         false,    true,   true,                0,          24, false, 1),
    CCellData("necropolis",             "necropolis",         {"necropolis"},                                 WHITE,          3,   false,          true,         false,    true,   true,                0,          0, false, 1),
    CCellData("tower",                  "tower",              {"tower"},                                      WHITE,          3,   false,          true,         false,    true,   true,                0,          0, false, 1),
    CCellData("temple",                 "temple",             {"temple_1","temple_2"},                        WHITE,          3,   false,          true,        false,    true,  false,                 7,          0, false, 1),
    CCellData("monolith1",              "monolith1",          {"monolith_1", "monolith_2", "monolith_3", "monolith_4", "monolith_3", "monolith_2"},
                                                                                                              WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    --        name                      root                  tiles                                           col             high,  blocksMissiles, walkable   swimmable, flyable,  transparency     offset_mod                         bucket_offset randPos LightRadius

    CCellData("treesDead",              "treesDead",          {"trees_dead_1", "trees_dead_2"},               WHITE,          1,   true,           true,         false,    true,   false,             CCellData.RANDOM_CELL,          12),
    CCellData("bushesDead",             "bushesDead",         {"bushes_dead_1", "bushes_dead_2"},             WHITE,          0,   false,          true,         false,    true,    true,             CCellData.RANDOM_CELL,          12),
    CCellData("monolith2",              "monolith2",          {"monolith_shard_1", "monolith_shard_2"},       WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("monolithBroken1",        "monolithBroken1",    {"monolith_ruin"},                              WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("monolithBroken2",        "monolithBroken2",    {"monolith_shard_ruin"},                        WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("wolfBanner",             "wolfBanner",         {"wolf_banner"},                                WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("weaponsmithBanner",      "weaponsmithBanner",  {"banner_weaponsmith"},                         WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("armourerBanner",         "armourerBanner",     {"banner_armourer"},                            WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("magicBanner",            "magicBanner",        {"banner_magic"},                               WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("foodBanner",             "foodBanner",         {"banner_food"},                                WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("itemsBanner",            "itemsBanner",        {"banner_items"},                               WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("hostelBanner",           "hostelBanner",       {"banner_hostel"},                              WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("mercenaryBanner",        "mercenaryBanner",    {"banner_mercenary"},                           WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("barmanBanner",           "barmanBanner",       {"banner_barman"},                              WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("alchemistBanner",        "alchemistBanner",    {"banner_potions"},                             WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("cityLamp3",              "cityLamp3",          {"city_lamp_3"},
                                                                                                              WHITE,          3,   false,          false,        false,    false, true,                 4,          24,  false, 2),
    CCellData("floorDoor",              "floorDoor",          {"floor_door"},                                 WHITE,          3,   false,           true,        false,    true, false,                 0,          24),

    CCellData("wallInscribed",          "wallInscribed",      {"wall_inscribed"},                             WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("campfire",               "campfire",           {"campfire_1", "campfire_2", "campfire_3", "campfire_4"},
                                                                                                              WHITE,          0,    false,        false,         false,    false,  true,               0,                    24, 0, 2),
    CCellData("bedroll",                "bedroll",            {"bedroll"},                                    WHITE,          0,   false,         true,          false,    true,  true,             0,          0),
    CCellData("donation",               "donation",           {"donation"},                                   WHITE,          0,   true,          false,         false,    true,  true,             0,          0),
    CCellData("bookshelfSearched",      "bookshelfSearched",  {"bookshelf_searched"},                         WHITE,          1,    true,         false,         false,    false,  true,            0,          0),
    CCellData("lesserRuin",             "lesserRuin",         {"ruin_2", "ruin_3"},                           WHITE,          1,   false,          true,         false,    true,   true,                CCellData.RANDOM_CELL,          24, false, 1),

    CCellData("monolith1Inert",         "monolith1Inert",     {"monolith_2"},                                 WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("monolith2Inert",         "monolith2Inert",     {"monolith_shard_2"},                           WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
    CCellData("monolithShielded",       "monolithShielded",   {"monolith_shielded_1", "monolith_shielded_2"}, WHITE,          3,    true,         false,         false,    false,  false,               0,          24),
-- Lectern
    CCellData("deadTreeSingle",         "deadTreeSingle",     {"dead_tree_single_1", "dead_tree_single_2"},   WHITE,          3,   true,          false,        false,      false,    false,           CCellData.RANDOM_CELL, 24,  false, 0),
    CCellData("bushSingle",             "bushSingle",         {"bush_single_1", "bush_single_2"},             WHITE,          0,   false,          false,         false,    true,    true,             CCellData.RANDOM_CELL,          12),
    CCellData("deadBushSingle",         "deadBushSingle",     {"dead_bush_single_1", "dead_bush_single_2"},   WHITE,          0,   false,          false,         false,    true,    true,             CCellData.RANDOM_CELL,          12),
    CCellData("ferryBuilding",          "ferryBuilding",      {"ferry_building"},                             WHITE,          0,   false,          true,         false,    true, true,             0,          0, false, 1),
    CCellData("signShipyard",           "signShipyard",       {"shipyard_sign"},                              WHITE,          3,   true,          false,         false,    false,  false,           0,          24),
    CCellData("ferryBanner",            "ferryBanner",        {"ferry_sign"},                                 WHITE,          3,   true,          false,         false,    false,  false,               0,          24),
    CCellData("doorLocked2",            "doorLocked2",        {"unpickable_door"},                            WHITE,          3,   true,          false,        false,    false,  false,            0,          0),
    CCellData("throne",                 "throne",             {"throne"},                                     WHITE,          0,   false,         true,         false,    true,  true,             0,          0),
    CCellData("witchHerbStone",         "witchHerbStone",     {"monolith_shard_ruin"},                        WHITE,          0,   false,         false,         false,    false,  true,            CCellData.RANDOM_CELL,          24),
    CCellData("singleHouse",            "singleHouse",        {"single_house"},                               WHITE,          0,   false,          true,         false,    true, true,             0,          0, false, 1),
    CCellData("playerTrapOff",          "playerTrapOff",      {"trap_player_off"},                            WHITE,          0,   false,           true,         false,      true,     true,             0,                    0),
    CCellData("summonSigilOn",          "summonSigilOn",      {"sigil_on"},                                   WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("summonSigilOff",         "summonSigilOff",     {"sigil_off"},                                  WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("floorBrazierOn",         "floorBrazierOn",    {"floor_brazier_on_1", "floor_brazier_on_2", "floor_brazier_on_3", "floor_brazier_on_4"},
                                                                                                              WHITE,          0,    false,        true,         false,     true,  true,               0,                    24, 0, 2),
    CCellData("floorBrazierOff",         "floorBrazierOff",        {"floor_brazier_off"},
                                                                                                              WHITE,          0,    false,        true,         false,     true,  true,               0,                    24, 0, 0),
    CCellData("junk2",                  "junk2",               {"junk2"},                                     WHITE,          0,   false,         true,           false,    true, true,             0,          0),
    CCellData("hiddenCamp",             "hiddenCamp",          {"trees"},                                     WHITE,          0,   false,          true,         false,    true, true,             0,          0, false, 1),
    CCellData("caveSecretDoor",         "caveSecretDoor",      {"cave_secret_door"},                          WHITE,          3,   true,           false,        false,    false, false,            0,          24),
    CCellData("caveArrowSlit",          "caveArrowSlit",       {"cave_arrow_slit"},                           WHITE,          0,    false,        false,        false,    false,  true,             0,          24),
    CCellData("wall2",                  "wall2",               {"wall2"},                                     WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("secretDoor2",            "secretDoor2",         {"secret_door2"},                              WHITE,          3,   true,           false,        false,    false, false,            0,          24),
    CCellData("arrowSlit2",             "arrowSlit2",          {"arrow_slit2"},                               WHITE,          0,    false,        false,        false,    false,  true,             0,          24),
    CCellData("wall3",                  "wall3",               {"wall3"},                                     WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("secretDoor3",            "secretDoor3",         {"secret_door3"},                              WHITE,          3,   true,           false,        false,    false, false,            0,          24),
    CCellData("arrowSlit3",             "arrowSlit3",          {"arrow_slit3"},                               WHITE,          0,    false,        false,        false,    false,  true,             0,          24),
    CCellData("wall4",                  "wall4",               {"wall4"},                                     WHITE,          3,   true,           false,        false,    false,    false,             0,          24),
    CCellData("secretDoor4",            "secretDoor4",         {"secret_door4"},                              WHITE,          3,   true,           false,        false,    false, false,            0,          24),
    CCellData("arrowSlit4",             "arrowSlit4",          {"arrow_slit4"},                               WHITE,          0,    false,        false,        false,    false,  true,             0,          24),
    CCellData("inertStatue",            "inertStatue",         {"inert_noman"},                               WHITE,          0,   true,          false,        false,      false, true,            CCellData.RANDOM_CELL,          0),
    CCellData("secretDoorTree",         "secretDoorTree",      {"secret_door_tree"},                          WHITE,          3,   true,           false,        false,    false, false,            0,          24),
    CCellData("doorMetal",              "doorMetal",           {"metal_door"},                                WHITE,          3,   true,          false,        false,    false,  false,            0,          0),
    CCellData("tileBleed",              "tileBleed",           {"tile_bleed"},                                WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileDeathly",            "tileDeathly",         {"tile_deathly"},                              WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileBlind",              "tileBlind",           {"tile_blind"},                                WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileTorpor",             "tileTorpor",          {"tile_torpor"},                               WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileNegation",           "tileNegation",        {"tile_negation"},                             WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tilePoison",             "tilePoison",          {"tile_poison"},                               WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileDeafness",           "tileDeafness",        {"tile_deafness"},                             WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("tileStun",               "tileStun",            {"tile_stun"},                                 WHITE,          0,   false,         true,         false,      true, true,                 0,          0),
    CCellData("wallPeakSign",           "wallPeakSign",        {"wall_peak_sign"},                            WHITE,          0,   true,          false,        false,     false,   false,            0,          24),

    CCellData("tileWolf",               "tileWolf",            {"tile_wolf"},                                 WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("tileHarlequin",          "tileHarlequin",       {"tile_harlequin"},                            WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("tileLady",               "tileLady",            {"tile_lady"},                                 WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("tileDust",               "tileDust",            {"tile_dust"},                                 WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("tileAngels",             "tileAngels",          {"tile_angels"},                               WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),

    CCellData("boss",                   "boss",                {"editor_boss"},                               WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("monsterGroup",           "monsterGroup",        {"editor_monster"},                            WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("trap",                   "trap",                {"editor_trap"},                               WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("turretEdge",             "turretEdge",          {"editor_turret_edge"},                        WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("turretCenter",           "turretCenter",        {"editor_turret_center"},                      WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("hive",                   "hive",                {"editor_hive"},                               WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("50PercentPerWall",       "50PercentPerWall",    {"editor_50_percent_per_wall"},                WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("50PercentPerChunk",      "50PercentPerChunk",   {"editor_50_percent_per_chunk"},               WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),
    CCellData("voidBump",               "voidBump",            {"editor_void_bump"},                          WHITE,          0,   false,         true,         false,    true, true,                   -2,                     0),

    --        name                      root                     tiles                                                                                        col             high, blocksMissiles, walkable   swimmable, flyable,  transparency     offset_mod   bucket_offset  randPos LightRadius

    CCellData("statusTurretBlind",      "statusTurretBlind",     {"status_turret_blind_1",      "status_turret_blind_2",      "status_turret_blind_3"},       WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretNegate",     "statusTurretNegate",    {"status_turret_negate_1",     "status_turret_negate_2",     "status_turret_negate_3"},      WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretTorpor",     "statusTurretTorpor",    {"status_turret_torpor_1",     "status_turret_torpor_2",     "status_turret_torpor_3"},      WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretPoison",     "statusTurretPoison",    {"status_turret_poison_1",     "status_turret_poison_2",     "status_turret_poison_3"},      WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretDeafness",   "statusTurretDeafness",  {"status_turret_deafness_1",   "status_turret_deafness_2",   "status_turret_deafness_3"},    WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretVulnerable", "statusTurretVulnerable",{"status_turret_vulnerable_1", "status_turret_vulnerable_2", "status_turret_vulnerable_3"},  WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretDeathly",    "statusTurretDeathly",   {"status_turret_deathly_1",    "status_turret_deathly_2",    "status_turret_deathly_3"},     WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),
    CCellData("statusTurretStun",       "statusTurretStun",      {"status_turret_stun_1",       "status_turret_stun_2",       "status_turret_stun_3"},        WHITE,          3,    false,          false,     false,     false,    true,            0,           0,             0,      2),

    --        name                      root                     tiles                                       col             high, blocksMissiles, walkable   swimmable, flyable,  transparency     offset_mod  bucket_offset  randPos LightRadius
    CCellData("ward",                   "ward",                  {"ward_1", "ward_2", "ward_3", "ward_4"},   WHITE,           0,   false,          false,     false,     false,    true,            CCellData.WAVE,          0,             false,  2),
    CCellData("jettyNorth",             "jettyNorth",            {"jetty_n"},                                WHITE,           0,   false,          false,     true,      true,     true,            0,          0,             false),
    CCellData("jettySouth",             "jettySouth",            {"jetty_s"},                                WHITE,           0,   false,          false,     true,      true,     true,            0,          0,             false),
    CCellData("jettyWest",              "jettyWest",             {"jetty_w"},                                WHITE,           0,   false,          false,     true,      true,     true,            0,          0,             false),
    CCellData("jettyEast",              "jettyEast",             {"jetty_e"},                                WHITE,           0,   false,          false,     true,      true,     true,            0,          0,             false),
    CCellData("bell",                   "bell",                  {"bell_2"},                                 WHITE,           0,   true,           false,     false,     false,    false,           0,          24),
    CCellData("bellRinging",            "bellRinging",           {"bell_1", "bell_1", "bell_1", "bell_2", "bell_2", "bell_3", "bell_3", "bell_3", "bell_2", "bell_2"},
                                                                                                             WHITE,           0,   true,           false,     false,     false,    false,           0,          24),
    CCellData("bellBroken",             "bellBroken",            {"bell_broken"},                            WHITE,           0,   true,           false,     false,     false,    false,           0,          24),

    CCellData("wall100Percent",         "wall100Percent",        {"wall_100"},                                WHITE,          0,   false,          true,      false,      true,     true,           -2,         0),
    CCellData("arrowSlit100Percent",    "arrowSlit100Percent",   {"arrow_slit_100"},                          WHITE,          0,   false,          true,      false,      true,     true,           -2,         0),
    CCellData("bigEgg",                 "bigEgg",                {"big_egg"},                                 WHITE,          3,   true,           false,     false,      false,    false,           CCellData.RANDOM_CELL,          24),
    CCellData("bigEggOpen",             "bigEggOpen",            {"big_egg_open"},                            WHITE,          0,   true,           true,      false,      true,     false,           CCellData.RANDOM_CELL,          24),

  }

  CCellData.static.isBell = {}
  CCellData.static.isBell["bell"] = true
  CCellData.static.isBell["bellRinging"] = true
  CCellData.static.isBell["bellBroken"] = true

  CCellData.static.isRootActiveTrap = {}
  CCellData.static.isRootActiveTrap["trapSpikesOff"] = true
  CCellData.static.isRootActiveTrap["fireTrapOff"] = true
  CCellData.static.isRootActiveTrap["trapdoorClosed"] = true
  CCellData.static.isRootActiveTrap["amberTrapOff"] = true

  CCellData.static.rootToStatusAlteration = {}
  CCellData.static.rootToStatusAlteration["tileBleed"]    = {status = "bleed",    amount = 0.02, changeText = "+Bleed"}
  CCellData.static.rootToStatusAlteration["tileDeathly"]  = {status = "deathly",  amount = 0.02, changeText = "+Deathly"}
  CCellData.static.rootToStatusAlteration["tileBlind"]    = {status = "blind",    amount = 0.02, changeText = "+Blindness"}
  CCellData.static.rootToStatusAlteration["tileTorpor"]   = {status = "torpor",   amount = 0.02, changeText = "+Torpor"}
  CCellData.static.rootToStatusAlteration["tileNegation"] = {status = "negation", amount = 0.02, changeText = "+Negation"}
  CCellData.static.rootToStatusAlteration["tilePoison"]   = {status = "poison",   amount = 0.02, changeText = "+Poison"}
  CCellData.static.rootToStatusAlteration["tileDeafness"] = {status = "deafness", amount = 0.02, changeText = "+Deafness"}
  CCellData.static.rootToStatusAlteration["tileStun"]     = {status = "stun",     amount = 0.02, changeText = "+Stun"}
  CCellData.static.rootToStatusAlteration["swamp"]        = {status = "rot",      amount = 0.02, changeText = "+Rot"}

  G_Globals.statusToTileEffect = {}
  G_Globals.statusToTileEffect["rot"]                = "Your skin itches"
  G_Globals.statusToTileEffect["mad"]                = "Sanity fades"
  G_Globals.statusToTileEffect["stun"]               = "You are dizzier"
  G_Globals.statusToTileEffect["torpor"]             = "You begin to slow"
  G_Globals.statusToTileEffect["blind"]              = "Your vision fades"
  G_Globals.statusToTileEffect["bleed"]              = "Your are cut"
  G_Globals.statusToTileEffect["flame"]              = "You feel hotter"
  G_Globals.statusToTileEffect["negation"]           = "The Gods recede"
  G_Globals.statusToTileEffect["deafness"]           = "Your hearing fades"
  G_Globals.statusToTileEffect["wet"]                = "You become wetter"
  G_Globals.statusToTileEffect["oily"]               = "You become slicker"
  G_Globals.statusToTileEffect["vulnerable"]         = "Your defenses reduce"
  G_Globals.statusToTileEffect["poison"]             = "You feel sicker"
  G_Globals.statusToTileEffect["grappled"]           = "Your vessel slows"
  G_Globals.statusToTileEffect["deathly"]            = "Death looms closer"

  CCellData.static.cellIsSecretDoor = {}
  CCellData.static.cellIsSecretDoor["secretDoor"] = true
  CCellData.static.cellIsSecretDoor["secretDoor2"] = true
  CCellData.static.cellIsSecretDoor["secretDoor3"] = true
  CCellData.static.cellIsSecretDoor["secretDoor4"] = true
  CCellData.static.cellIsSecretDoor["secretDoorTree"] = true
  CCellData.static.cellIsSecretDoor["caveSecretDoor"] = true

  CCellData.static.isFloor = {}
  CCellData.static.isFloor["floor"] = true
  CCellData.static.isFloor["tileDiamond"] = true
  CCellData.static.isFloor["tileSquare"] = true
  CCellData.static.isFloor["woodFloor"] = true
  CCellData.static.isFloor["rottenFloor"] = true
  CCellData.static.isFloor["rockFloor"] = true
  CCellData.static.isFloor["deadEmbers"] = true
  CCellData.static.isFloor["embers"] = true
  CCellData.static.isFloor["grass"] = true
  CCellData.static.isFloor["fern"] = true
  CCellData.static.isFloor["dungeonBridge"] = true
  CCellData.static.isFloor["tileWolf"] = true
  CCellData.static.isFloor["tileHarlequin"] = true
  CCellData.static.isFloor["tileWitch"] = true
  CCellData.static.isFloor["tileDust"] = true
  CCellData.static.isFloor["tileAngels"] = true
  CCellData.static.isFloor["floorGrille"] = true
  CCellData.static.isFloor["tileSqueak"] = true

  CCellData.static.isEmpty = {}
  CCellData.static.isEmpty["floor"] = true
  CCellData.static.isEmpty["tileDiamond"] = true
  CCellData.static.isEmpty["tileSquare"] = true
  CCellData.static.isEmpty["woodFloor"] = true
  CCellData.static.isEmpty["rottenFloor"] = true
  CCellData.static.isEmpty["rockFloor"] = true
  CCellData.static.isEmpty["deadEmbers"] = true
  CCellData.static.isEmpty["embers"] = true
  CCellData.static.isEmpty["grass"] = true
  CCellData.static.isEmpty["fern"] = true
  CCellData.static.isEmpty["dungeonBridge"] = true
  CCellData.static.isEmpty["tileWolf"] = true
  CCellData.static.isEmpty["tileHarlequin"] = true
  CCellData.static.isEmpty["tileWitch"] = true
  CCellData.static.isEmpty["tileDust"] = true
  CCellData.static.isEmpty["tileAngels"] = true
  CCellData.static.isEmpty["bones"] = true
  CCellData.static.isEmpty["floorGrille"] = true
  CCellData.static.isEmpty["web"] = true
  CCellData.static.isEmpty["webBroken"] = true
  CCellData.static.isEmpty["mushrooms"] = true
  CCellData.static.isEmpty["longGrass"] = true
  CCellData.static.isEmpty["junk"] = true
  CCellData.static.isEmpty["junk2"] = true
  CCellData.static.isEmpty["rottenFloor"] = true
  CCellData.static.isEmpty["mushroomsCut"] = true
  CCellData.static.isEmpty["tileWolf"] = true
  CCellData.static.isEmpty["tileHarlequin"] = true
  CCellData.static.isEmpty["tileLady"] = true
  CCellData.static.isEmpty["tileDust"] = true
  CCellData.static.isEmpty["tileAngels"] = true
  CCellData.static.isEmpty["tileSqueak"] = true

  CCellData.static.isWalkable = {}
  CCellData.static.isWalkable["floor"] = true
  CCellData.static.isWalkable["woodFloor"] = true
  CCellData.static.isWalkable["rottenFloor"] = true
  CCellData.static.isWalkable["rockFloor"] = true
  CCellData.static.isWalkable["tileSqueak"] = true
  CCellData.static.isWalkable["tileDiamond"] = true
  CCellData.static.isWalkable["tileSquare"] = true
  CCellData.static.isWalkable["embers"] = true
  CCellData.static.isWalkable["deadEmbers"] = true
  CCellData.static.isWalkable["grass"] = true
  CCellData.static.isWalkable["fern"] = true
  CCellData.static.isWalkable["swamp"] = true
  CCellData.static.isWalkable["bed"] = true
  CCellData.static.isWalkable["chair"] = true
  CCellData.static.isWalkable["puddle"] = true
  CCellData.static.isWalkable["bucket"] = true
  CCellData.static.isWalkable["dungeonBridge"] = true
  CCellData.static.isWalkable["bones"] = true
  CCellData.static.isWalkable["floorGrille"] = true
  CCellData.static.isWalkable["floorVerticalStripe"] = true
  CCellData.static.isWalkable["web"] = true
  CCellData.static.isWalkable["chains"] = true
  CCellData.static.isWalkable["webBroken"] = true
  CCellData.static.isWalkable["mushrooms"] = true
  CCellData.static.isWalkable["mushroomsCut"] = true
  CCellData.static.isWalkable["longGrass"] = true
  CCellData.static.isWalkable["junk"] = true
  CCellData.static.isWalkable["junk2"] = true
  CCellData.static.isWalkable["stairsUp"] = true
  CCellData.static.isWalkable["stairsDown"] = true
  CCellData.static.isWalkable["doorOpen"] = true
  CCellData.static.isWalkable["doorBroken"] = true
  CCellData.static.isWalkable["gateOpen"] = true
  CCellData.static.isWalkable["gateBroken"] = true
  CCellData.static.isWalkable["rottenFloor"] = true
  CCellData.static.isWalkable["trapSpikesOn"] = true
  CCellData.static.isWalkable["amberTrapOn"] = true
  CCellData.static.isWalkable["amberTrapOff"] = true
  CCellData.static.isWalkable["trapSpikesOn"] = true
  CCellData.static.isWalkable["trapSpikesOff"] = true
  CCellData.static.isWalkable["spikesTrapOff"] = true
  CCellData.static.isWalkable["mushroomLight"] = true
  CCellData.static.isWalkable["floorBrazierOn"] = true
  CCellData.static.isWalkable["floorBrazierOff"] = true
  CCellData.static.isWalkable["floorSpikesOn"] = true
  CCellData.static.isWalkable["floorSpikesOn2"] = true
  CCellData.static.isWalkable["floorSpikesOn3"] = true
  CCellData.static.isWalkable["floorSpikesOn4"] = true
  CCellData.static.isWalkable["floorSpikesOn5"] = true
  CCellData.static.isWalkable["floorSpikesOn6"] = true
  CCellData.static.isWalkable["floorSpikesOn7"] = true
  CCellData.static.isWalkable["floorSpikesOn8"] = true
  CCellData.static.isWalkable["floorSpikesRetracted"] = true
  CCellData.static.isWalkable["floorSpikesOff"] = true
  CCellData.static.isWalkable["plateOff"] = true
  CCellData.static.isWalkable["plateOn"] = true
  CCellData.static.isWalkable["grassBlockingSight"] = true
  CCellData.static.isWalkable["summonSigilOn"] = true
  CCellData.static.isWalkable["summonSigilOff"] = true

  CCellData.static.isWalkable["tileBleed"] = true
  CCellData.static.isWalkable["tileDeathly"] = true
  CCellData.static.isWalkable["tileBlind"] = true
  CCellData.static.isWalkable["tileTorpor"] = true
  CCellData.static.isWalkable["tileNegation"] = true
  CCellData.static.isWalkable["tilePoison"] = true
  CCellData.static.isWalkable["tileDeafness"] = true
  CCellData.static.isWalkable["tileStun"] = true
  CCellData.static.isWalkable["tileSkull"] = true
  CCellData.static.isWalkable["tileGem"] = true
  CCellData.static.isWalkable["tileDagger"] = true
  CCellData.static.isWalkable["tileLeaf"] = true
  CCellData.static.isWalkable["tileSnake"] = true
  CCellData.static.isWalkable["tileEye"] = true
  CCellData.static.isWalkable["tileDoor"] = true
  CCellData.static.isWalkable["tileHand"] = true
  CCellData.static.isWalkable["tileGoblet"] = true
  CCellData.static.isWalkable["tileWolf"] = true
  CCellData.static.isWalkable["tileHarlequin"] = true
  CCellData.static.isWalkable["tileLady"] = true
  CCellData.static.isWalkable["tileDust"] = true
  CCellData.static.isWalkable["tileAngels"] = true

  CCellData.static.isWalkable["boss"] = true
  CCellData.static.isWalkable["monsterGroup"] = true
  CCellData.static.isWalkable["trap"] = true
  CCellData.static.isWalkable["hive"] = true
  CCellData.static.isWalkable["voidBump"] = true


  CCellData.static.isJetty = {}
  CCellData.static.isJetty["jettyNorth"] = true
  CCellData.static.isJetty["jettySouth"] = true
  CCellData.static.isJetty["jettyWest"]  = true
  CCellData.static.isJetty["jettyEast"]  = true

  CCellData.static.isShip = {}
  CCellData.static.isShip["shipRailUpper"] = true
  CCellData.static.isShip["shipRailLower"] = true
  CCellData.static.isShip["shipRailLowerPorthole"] = true
  CCellData.static.isShip["shipProwLower1"] = true
  CCellData.static.isShip["shipProwLower2"] = true
  CCellData.static.isShip["shipProwLower3"] = true
  CCellData.static.isShip["shipProwUpper1"] = true
  CCellData.static.isShip["shipProwUpper2"] = true
  CCellData.static.isShip["shipProwPoint"] = true
  CCellData.static.isShip["shipRear"] = true
  CCellData.static.isShip["shipRearTop"] = true
  CCellData.static.isShip["shipRearBottom"] = true
  CCellData.static.isShip["shipMast"] = true
  CCellData.static.isShip["shipSail"] = true
  --CCellData("floorVerticalStripe",          "floorVerticalStripe",     {"plank_vertical_stripe"},                WHITE,          0,   false,          true,         false,    true,  true,                   0, 0),


  CCellData.static.theftType = {}
  CCellData.static.theftType["weaponRackFull"]  = "treasure_weapon_rack"
  CCellData.static.theftType["potionShelf"]     = "treasure_potions"
  CCellData.static.theftType["armourStandFull"] = "treasure_armour_stand"


  -- For cells that have a one-off stat largely unused by the other cell types, we add them to fix-up lists
  CCellData.static.cellChange = {}
  CCellData.static.cellChange["doorMetal"]          = "doorOpen"
  CCellData.static.cellChange["doorLocked2"]        = "doorClosed"
  CCellData.static.cellChange["doorLocked"]         = "doorClosed"
  CCellData.static.cellChange["doorClosed"]         = "doorOpen"

  CCellData.static.cellChange["campfire"]           = "junk"

  CCellData.static.cellChange["gateLocked"]         = "gateClosed"
  CCellData.static.cellChange["gateClosed"]         = "gateOpen"
  CCellData.static.cellChange["crateClosed"]        = "crateOpen"
  CCellData.static.cellChange["barrelClosed"]       = "barrelOpen"
  CCellData.static.cellChange["chestClosed"]        = "chestOpen"
  CCellData.static.cellChange["chestLocked"]        = "chestClosed"
  CCellData.static.cellChange["crateOpen"]          = "junk"
  CCellData.static.cellChange["barrelOpen"]         = "junk"
  CCellData.static.cellChange["potOpen"]            = "junk"
  CCellData.static.cellChange["potClosed"]          = "junk"
  CCellData.static.cellChange["chestOpen"]          = "junk"
  CCellData.static.cellChange["potOpen"]            = "junk"
  CCellData.static.cellChange["weaponRackFull"]     = "weaponRackEmpty"
  CCellData.static.cellChange["potionShelf"]        = "potionShelfEmpty"
  CCellData.static.cellChange["armourStandFull"]    = "armourStandEmpty"
  CCellData.static.cellChange["sarcophagusClosed"]  = "sarcophagusOpen"
  CCellData.static.cellChange["longGrass"]          = "grass"
  CCellData.static.cellChange["mushrooms"]          = "mushroomsCut"
  CCellData.static.cellChange["mushroomLight"]      = "rockFloor"
  CCellData.static.cellChange["web"]                = "webBroken"
  CCellData.static.cellChange["grassTorch"]         = "fire"
  CCellData.static.cellChange["floorTorch"]         = "fire"
  CCellData.static.cellChange["pavingTorch"]        = "fire"
  CCellData.static.cellChange["dungeonTorch"]       = "fire"
  CCellData.static.cellChange["crystalLight"]       = "rottenFloor"
  CCellData.static.cellChange["bellRinging"]        = "bellBroken"
  CCellData.static.cellChange["bell"]               = "bellBroken"
  CCellData.static.cellChange["bellBroken"]         = "junk"
  CCellData.static.cellChange["bookshelfEmpty"]     = "junk"
  CCellData.static.cellChange["weaponRackEmpty"]    = "junk"
  CCellData.static.cellChange["potionShelfEmpty"]   = "junk"
  CCellData.static.cellChange["armourStandEmpty"]   = "junk"
  CCellData.static.cellChange["bookshelfSearched"]  = "bookshelfEmpty"


--  CCellData.static.cellChange["grassTorch"]     = "grass"
--  CCellData.static.cellChange["floorTorch"]     = "woodFloor"
--  CCellData.static.cellChange["pavingTorch"]    = "floor"

  CCellData.static.breakWithMissile = {}
  CCellData.static.breakWithMissile["web"]          = "webBroken"

  -- THIS NEEDS TO BE SET FOR A TILE TO BECOME BREAKABLE!
  CCellData.static.cellBreakableData = {}
  CCellData.static.cellBreakableData["campfire"]       = {particle = "smoke"}
  CCellData.static.cellBreakableData["crateOpen"]       = {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["potClosed"]       = {particle = "pot_shards", fn = "fnExplodePot", fnData = "oil"}
  CCellData.static.cellBreakableData["potOpen"]         = {particle = "pot_shards"}
  CCellData.static.cellBreakableData["barrelOpen"]      = {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["chestOpen"]       = {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["grassTorch"]      = {particle = "torch_break_base"}
  CCellData.static.cellBreakableData["floorTorch"]      = {particle = "torch_break_base"}
  CCellData.static.cellBreakableData["pavingTorch"]     = {particle = "torch_break_base"}
  CCellData.static.cellBreakableData["dungeonTorch"]    = {particle = "torch_break_base"}
  CCellData.static.cellBreakableData["crystalLight"]    = {particle = {"smoke", "torch_break_base"}, fn = "fnCreateCreature", fnData = "corpselight" }
  CCellData.static.cellBreakableData["bell"]            = {particle = "pot_shards", fn = "fnCheckForNoMoreBells"}
  CCellData.static.cellBreakableData["bellRinging"]     = {particle = "pot_shards", fn = "fnCheckForNoMoreBells"}
  CCellData.static.cellBreakableData["bellBroken"]      = {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["bookshelfEmpty"]  =  {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["weaponRackEmpty"]  =  {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["potionShelfEmpty"]  =  {particle = "wood_chunks"}
  CCellData.static.cellBreakableData["armourStandEmpty"]   = {particle = "wood_chunks"}
--  CCellData.static.cellBreakableData["bookshelfSearched"]  = {particle = "wood_chunks"}

  CCellData.static.isMemorable = {}
  CCellData.static.isMemorable["stairsUp"] = true
  CCellData.static.isMemorable["stairsDown"] = true
  CCellData.static.isMemorable["trees"] = true
  CCellData.static.isMemorable["treeSingle"] = true
  CCellData.static.isMemorable["cave"] = true
  CCellData.static.isMemorable["wall"] = true
  CCellData.static.isMemorable["wallTop"] = true
  CCellData.static.isMemorable["wallRuinLeft"] = true
  CCellData.static.isMemorable["wallRuinRight"] = true
  CCellData.static.isMemorable["wallPeak"] = true
  CCellData.static.isMemorable["wallPeakWindow"] = true
  CCellData.static.isMemorable["wallPeakSign"] = true
  CCellData.static.isMemorable["wallFaction1"] = true
  CCellData.static.isMemorable["wallFaction2"] = true
  CCellData.static.isMemorable["wallFaction3"] = true
  CCellData.static.isMemorable["wallFaction4"] = true
  CCellData.static.isMemorable["wallFaction5"] = true
  CCellData.static.isMemorable["wallFaction6"] = true
  CCellData.static.isMemorable["bridge"] = true
  CCellData.static.isMemorable["bridge_ns"] = true
  CCellData.static.isMemorable["bridge_ew"] = true
  CCellData.static.isMemorable["town"] = true
  CCellData.static.isMemorable["ferryBuilding"] = true
  CCellData.static.isMemorable["village"] = true
  CCellData.static.isMemorable["mountains"] = true
  CCellData.static.isMemorable["cave_entrance"] = true
  CCellData.static.isMemorable["path"] = true
  CCellData.static.isMemorable["signWeapons"] = true
  CCellData.static.isMemorable["signArmour"] = true
  CCellData.static.isMemorable["signMagic"] = true
  CCellData.static.isMemorable["signItems"] = true
  CCellData.static.isMemorable["signFood"] = true
  CCellData.static.isMemorable["signInn"] = true
  CCellData.static.isMemorable["signPub"] = true
  CCellData.static.isMemorable["signAlchemy"] = true
  CCellData.static.isMemorable["signShipyard"] = true
  CCellData.static.isMemorable["wallSign"] = true
  CCellData.static.isMemorable["doorOpen"] = true
  CCellData.static.isMemorable["gateOpen"] = true
  CCellData.static.isMemorable["doorClosed"] = true
  CCellData.static.isMemorable["gateClosed"] = true
  CCellData.static.isMemorable["doorLocked"] = true
  CCellData.static.isMemorable["doorLocked2"] = true
  CCellData.static.isMemorable["doorMetal"] = true
  CCellData.static.isMemorable["gateLocked"] = true
  CCellData.static.isMemorable["chestClosed"] = true
  CCellData.static.isMemorable["chestLocked"] = true
  CCellData.static.isMemorable["plateOff"] = true
  CCellData.static.isMemorable["plateOn"] = true
  CCellData.static.isMemorable["bell"] = true
  CCellData.static.isMemorable["bellRinging"] = true
  CCellData.static.isMemorable["bellBroken"] = true

  CCellData.static.isWall = {}
  CCellData.static.isWall["cave"] = true
  CCellData.static.isWall["wall"] = true
  CCellData.static.isWall["wall2"] = true
  CCellData.static.isWall["wall3"] = true
  CCellData.static.isWall["wall4"] = true
  CCellData.static.isWall["arrowSlit"] = true
  CCellData.static.isWall["arrowSlit2"] = true
  CCellData.static.isWall["arrowSlit3"] = true
  CCellData.static.isWall["arrowSlit4"] = true
  CCellData.static.isWall["wallInscribed"] = true
  CCellData.static.isWall["wallTop"] = true
  CCellData.static.isWall["wallRuinLeft"] = true
  CCellData.static.isWall["wallRuinRight"] = true
  CCellData.static.isWall["wallPeak"] = true
  CCellData.static.isWall["wallPeakWindow"] = true
  CCellData.static.isWall["wallPeakSign"] = true
  CCellData.static.isWall["wallFaction1"] = true
  CCellData.static.isWall["wallFaction2"] = true
  CCellData.static.isWall["wallFaction3"] = true
  CCellData.static.isWall["wallFaction4"] = true
  CCellData.static.isWall["wallFaction5"] = true
  CCellData.static.isWall["wallFaction6"] = true
  CCellData.static.isWall["signWeapons"] = true
  CCellData.static.isWall["signArmour"] = true
  CCellData.static.isWall["signMagic"] = true
  CCellData.static.isWall["signItems"] = true
  CCellData.static.isWall["signFood"] = true
  CCellData.static.isWall["signInn"] = true
  CCellData.static.isWall["signPub"] = true
  CCellData.static.isWall["signAlchemy"] = true
  CCellData.static.isWall["signShipyard"] = true
  CCellData.static.isWall["signMercenary"] = true
  CCellData.static.isWall["wallSign"] = true
  CCellData.static.isWall["fenceHorizontal"] = true
  CCellData.static.isWall["fenceVertical"] = true
  CCellData.static.isWall["fenceCorner"] = true
  CCellData.static.isWall["secretDoor"] = true
  CCellData.static.isWall["secretDoor2"] = true
  CCellData.static.isWall["secretDoor3"] = true
  CCellData.static.isWall["secretDoor4"] = true
  CCellData.static.isWall["secretDoorTree"] = true
  CCellData.static.isWall["deadTreeSingle"] = true
  CCellData.static.isWall["deadBushSingle"] = true
  CCellData.static.isWall["treeSingle"] = true
  CCellData.static.isWall["bushSingle"] = true
  CCellData.static.isWall["window"] = true
  CCellData.static.isWall["wallPeakWindow"] = true


  CCellData.static.isPermanentWall = {}
  CCellData.static.isPermanentWall["cave"] = true
  CCellData.static.isPermanentWall["wall"] = true
  CCellData.static.isPermanentWall["wall2"] = true
  CCellData.static.isPermanentWall["wall3"] = true
  CCellData.static.isPermanentWall["wall4"] = true
  CCellData.static.isPermanentWall["arrowSlit"] = true
  CCellData.static.isPermanentWall["arrowSlit2"] = true
  CCellData.static.isPermanentWall["arrowSlit3"] = true
  CCellData.static.isPermanentWall["arrowSlit4"] = true
  CCellData.static.isPermanentWall["wallInscribed"] = true
  CCellData.static.isPermanentWall["wallTop"] = true
  CCellData.static.isPermanentWall["wallRuinLeft"] = true
  CCellData.static.isPermanentWall["wallRuinRight"] = true
  CCellData.static.isPermanentWall["wallPeak"] = true
  CCellData.static.isPermanentWall["wallPeakWindow"] = true
  CCellData.static.isPermanentWall["wallPeakSign"] = true
  CCellData.static.isPermanentWall["wallFaction1"] = true
  CCellData.static.isPermanentWall["wallFaction2"] = true
  CCellData.static.isPermanentWall["wallFaction3"] = true
  CCellData.static.isPermanentWall["wallFaction4"] = true
  CCellData.static.isPermanentWall["wallFaction5"] = true
  CCellData.static.isPermanentWall["wallFaction6"] = true
  CCellData.static.isPermanentWall["signWeapons"] = true
  CCellData.static.isPermanentWall["signArmour"] = true
  CCellData.static.isPermanentWall["signMagic"] = true
  CCellData.static.isPermanentWall["signItems"] = true
  CCellData.static.isPermanentWall["signFood"] = true
  CCellData.static.isPermanentWall["signInn"] = true
  CCellData.static.isPermanentWall["signPub"] = true
  CCellData.static.isPermanentWall["signAlchemy"] = true
  CCellData.static.isPermanentWall["signShipyard"] = true
  CCellData.static.isPermanentWall["signMercenary"] = true
  CCellData.static.isPermanentWall["wallSign"] = true
  CCellData.static.isPermanentWall["fenceHorizontal"] = true
  CCellData.static.isPermanentWall["fenceVertical"] = true
  CCellData.static.isPermanentWall["fenceCorner"] = true
  CCellData.static.isPermanentWall["deadTreeSingle"] = true
  CCellData.static.isPermanentWall["deadBushSingle"] = true
  CCellData.static.isPermanentWall["treeSingle"] = true
  CCellData.static.isPermanentWall["bushSingle"] = true
  CCellData.static.isPermanentWall["window"] = true
  CCellData.static.isPermanentWall["wallPeakWindow"] = true

  CCellData.static.isHuntingTerrain = {}
  CCellData.isHuntingTerrain["trees"] = true
  CCellData.isHuntingTerrain["bushes"] = true
  CCellData.isHuntingTerrain["grass"] = true
  CCellData.isHuntingTerrain["hills"] = true
  CCellData.isHuntingTerrain["swamp"] = true
  CCellData.isHuntingTerrain["path"] = true

  CCellData.static.doorClose = {}
  CCellData.static.doorClose["doorOpen"] = "doorClosed"
  CCellData.static.doorClose["gateOpen"] = "gateClosed"

  CCellData.static.isLocked = {}
  CCellData.static.isLocked["doorLocked"] = true
  CCellData.static.isLocked["doorLocked2"] = true
  CCellData.static.isLocked["doorMetal"] = true
  CCellData.static.isLocked["gateLocked"] = true
  CCellData.static.isLocked["chestLocked"] = true


  CCellData.static.isLightSource = {}
  CCellData.static.isLightSource["grassTorch"] = true
  CCellData.static.isLightSource["floorTorch"] = true
  CCellData.static.isLightSource["pavingTorch"] = true
  CCellData.static.isLightSource["crystalLight"] = true
  CCellData.static.isLightSource["dungeonTorch"] = true

  CCellData.static.cellNotBreakableDuringStealthData = {}
  CCellData.static.cellNotBreakableDuringStealthData["longGrass"]       = true
  CCellData.static.cellNotBreakableDuringStealthData["mushrooms"]       = true
  CCellData.static.cellNotBreakableDuringStealthData["mushroomLight"]   = true
  CCellData.static.cellNotBreakableDuringStealthData["web"]   = true

  CCellData.static.cellSlowdown = {}
  CCellData.static.cellSlowdown["hills"]    = 0.5
  CCellData.static.cellSlowdown["trees"]    = 0.65
  CCellData.static.cellSlowdown["swamp"]    = 0.75
  CCellData.static.cellSlowdown["web"]      = 0.15
  CCellData.static.cellSlowdown["puddle"]   = 0.25
  CCellData.static.cellSlowdown["longGrass"]   = 0.65
  CCellData.static.cellSlowdown["mushrooms"]   = 0.65

  CCellData.static.cellIsDoor = {}
  CCellData.static.cellIsDoor["doorOpen"] = true
  CCellData.static.cellIsDoor["gateOpen"] = true
  CCellData.static.cellIsDoor["doorClosed"] = true
  CCellData.static.cellIsDoor["gateClosed"] = true
  CCellData.static.cellIsDoor["doorLocked"] = true
  CCellData.static.cellIsDoor["doorLocked2"] = true
  CCellData.static.cellIsDoor["doorMetal"] = true
  CCellData.static.cellIsDoor["gateLocked"] = true
  CCellData.static.cellIsDoor["ward"] = true
  CCellData.static.cellIsDoor["staticFire"] = true

  CCellData.static.cellIsPassableDoor = {}
  CCellData.static.cellIsPassableDoor["doorOpen"] = true
  CCellData.static.cellIsPassableDoor["gateOpen"] = true
  CCellData.static.cellIsPassableDoor["doorClosed"] = true
  CCellData.static.cellIsPassableDoor["gateClosed"] = true


  CCellData.static.cellIsClosedDoor = {}
  CCellData.static.cellIsClosedDoor["doorClosed"] = true
  CCellData.static.cellIsClosedDoor["gateClosed"] = true
  CCellData.static.cellIsClosedDoor["doorLocked"] = true
  CCellData.static.cellIsClosedDoor["gateLocked"] = true

  CCellData.static.cellCanHaveRuins = {}
  CCellData.static.cellCanHaveRuins["lesserRuin"] = true
  CCellData.static.cellCanHaveRuins["trees"] = true
  CCellData.static.cellCanHaveRuins["bushes"] = true
  CCellData.static.cellCanHaveRuins["grass"] = true
  CCellData.static.cellCanHaveRuins["treesDead"] = true
  CCellData.static.cellCanHaveRuins["bushesDead"] = true

  CCellData.static.isRootIndestructible = {}
  CCellData.static.isRootIndestructible["sea"] = true
  CCellData.static.isRootIndestructible["stairsUp"] = true
  CCellData.static.isRootIndestructible["stairsDown"] = true
  CCellData.static.isRootIndestructible["warpOff"] = true
  CCellData.static.isRootIndestructible["warpOn"] = true
  CCellData.static.isRootIndestructible["teleport"] = true
  CCellData.static.isRootIndestructible["altarDead"] = true
  CCellData.static.isRootIndestructible["altar"] = true
  CCellData.static.isRootIndestructible["plateOn"] = true
  CCellData.static.isRootIndestructible["plateOff"] = true
  CCellData.static.isRootIndestructible["floorBrazierOn"] = true
  CCellData.static.isRootIndestructible["floorBrazierOff"] = true
  CCellData.static.isRootIndestructible["doorLocked"] = true
  CCellData.static.isRootIndestructible["doorMetal"] = true
  CCellData.static.isRootIndestructible["void"] = true
  CCellData.static.isRootIndestructible["wallPeakSign"] = true
  CCellData.static.isRootIndestructible["tileBleed"] = true
  CCellData.static.isRootIndestructible["tileDeathly"] = true
  CCellData.static.isRootIndestructible["tileBlind"] = true
  CCellData.static.isRootIndestructible["tileTorpor"] = true
  CCellData.static.isRootIndestructible["tileNegation"] = true
  CCellData.static.isRootIndestructible["tilePoison"] = true
  CCellData.static.isRootIndestructible["tileDeafness"] = true
  CCellData.static.isRootIndestructible["tileStun"] = true
  CCellData.static.isRootIndestructible["tileSkull"] = true
  CCellData.static.isRootIndestructible["tileGem"] = true
  CCellData.static.isRootIndestructible["tileDagger"] = true
  CCellData.static.isRootIndestructible["tileLeaf"] = true
  CCellData.static.isRootIndestructible["tileSnake"] = true
  CCellData.static.isRootIndestructible["tileEye"] = true
  CCellData.static.isRootIndestructible["tileDoor"] = true
  CCellData.static.isRootIndestructible["tileHand"] = true
  CCellData.static.isRootIndestructible["tileGoblet"] = true
  CCellData.static.isRootIndestructible["throne"] = true

  CCellData.static.cellCanHaveHerbs = {}
  CCellData.static.cellCanHaveHerbs["trees"] = true
  CCellData.static.cellCanHaveHerbs["bushes"] = true
  CCellData.static.cellCanHaveHerbs["grass"] = true
  CCellData.static.cellCanHaveHerbs["treesDead"] = true
  CCellData.static.cellCanHaveHerbs["bushesDead"] = true


  CCellData.static.cellKindlingMax = {}
  CCellData.static.cellKindlingMax["trees"] = 1
  CCellData.static.cellKindlingMax["bushes"] = 0
  CCellData.static.cellKindlingMax["grass"] = 0
  CCellData.static.cellKindlingMax["treesDead"] = 1
  CCellData.static.cellKindlingMax["bushesDead"] = 1

  CCellData.static.cellIsTeleport = {}
  CCellData.static.cellIsTeleport["teleport"] = true

  CCellData.static.cellIsChest = {}
  CCellData.static.cellIsChest["chestClosed"] = true
  CCellData.static.cellIsChest["chestLocked"] = true

  CCellData.static.cellIsContainer = {}
  CCellData.static.cellIsContainer["sarcophagusClosed"] = true
  CCellData.static.cellIsContainer["weaponRackFull"] = true
  CCellData.static.cellIsContainer["potionShelf"] = true
  CCellData.static.cellIsContainer["armourStandFull"] = true
  CCellData.static.cellIsContainer["crateClosed"] = true
  CCellData.static.cellIsContainer["potClosed"] = true
  CCellData.static.cellIsContainer["barrelClosed"] = true
  CCellData.static.cellIsContainer["chestClosed"] = true
  CCellData.static.cellIsContainer["chestLocked"] = true
  CCellData.static.cellIsContainer["potClosed"] = true

  CCellData.static.cellAlterStepOn = {}
  CCellData.static.cellAlterStepOn["mushroomLight"] = {particle = "mushroom_chunks", commotionSize = 2}
  CCellData.static.cellAlterStepOn["web"]           = {particle = nil, fn = "fnSetVulnerable", text = "The web makes you {col1}sticky{white}!"}
  CCellData.static.cellAlterStepOn["mushrooms"]     = {particle = "mushroom_chunks", commotionSize = 2}
  CCellData.static.cellAlterStepOn["longGrass"]     = {particle = "grass_slash", commotionSize = 4}

--  CCellData.static.cellAlterStepOn["mushrooms"]   = {particle = "spores", statusChanges = {{statusChange = "rot", amount = gGlobals.rotPerSporeHit}}}

CCellData.static.isFlammable = {}

CCellData.static.isFlammable["grass"] = true
CCellData.static.isFlammable["longGrass"] = true
CCellData.static.isFlammable["mushrooms"] = true
CCellData.static.isFlammable["crateClosed"] = true
CCellData.static.isFlammable["barrelClosed"] = true
CCellData.static.isFlammable["crateOpen"] = true
CCellData.static.isFlammable["barrelOpen"] = true
CCellData.static.isFlammable["junk"] = true
CCellData.static.isFlammable["junk2"] = true
CCellData.static.isFlammable["rottenFloor"] = true
CCellData.static.isFlammable["woodFloor"]   = true
CCellData.static.isFlammable["mushroomLight"] = true
CCellData.static.isFlammable["puddle"] = true
CCellData.static.isFlammable["bushSingle"] = true
CCellData.static.isFlammable["deadBushSingle"] = true
CCellData.static.isFlammable["fern"] = true
CCellData.static.isFlammable["web"] = true
CCellData.static.isFlammable["webBroken"] = true
CCellData.static.isFlammable["doorClosed"] = true
CCellData.static.isFlammable["openDoor"] = true
CCellData.static.isFlammable["grassTorch"]     = true
CCellData.static.isFlammable["floorTorch"]     = true
CCellData.static.isFlammable["pavingTorch"]    = true
CCellData.static.isFlammable["dungeonTorch"]   = true
CCellData.static.isFlammable["crystalLight"]   = true
CCellData.static.isFlammable["bones"]   = true
CCellData.static.isFlammable["doorOpen"]   = true
CCellData.static.isFlammable["floorBrazierOff"]   = true
CCellData.static.isFlammable["floorVerticalStripe"]   = true

  CCellData.static.isHighlyFlammable = {}

  CCellData.static.isHighlyFlammable["fern"] = true
  CCellData.static.isHighlyFlammable["longGrass"] = true
  CCellData.static.isHighlyFlammable["mushrooms"] = true
  CCellData.static.isHighlyFlammable["mushroomsCut"] = true
  CCellData.static.isHighlyFlammable["crateClosed"] = true
  CCellData.static.isHighlyFlammable["barrelClosed"] = true
  CCellData.static.isHighlyFlammable["junk"] = true
  CCellData.static.isHighlyFlammable["junk2"] = true
  CCellData.static.isHighlyFlammable["rottenFloor"] = true
  CCellData.static.isHighlyFlammable["puddle"] = true
  CCellData.static.isHighlyFlammable["bushSingle"] = true
  CCellData.static.isHighlyFlammable["deadBushSingle"] = true
  CCellData.static.isHighlyFlammable["web"] = true
  CCellData.static.isHighlyFlammable["webBroken"] = true

  CCellData.static.isComplex = {}
  CCellData.static.isComplex["path"] = true
  CCellData.static.isComplex["sea"] = true
  CCellData.static.isComplex["cliff"] = true
  CCellData.static.isComplex["bridge"] = true
  CCellData.static.isComplex["puddle"] = true

  CCellData.static.isRottable = {}
  CCellData.static.isRottable["grass"] = true
  CCellData.static.isRottable["fern"] = true
  CCellData.static.isRottable["floor"] = true
  CCellData.static.isRottable["woodFloor"] = true
  CCellData.static.isRottable["rottenFloor"] = true
  CCellData.static.isRottable["deadEmbers"] = true
  CCellData.static.isRottable["longGrass"] = true
  CCellData.static.isRottable["crateOpen"] = true
  CCellData.static.isRottable["barrelOpen"] = true
  CCellData.static.isRottable["junk"] = true
  CCellData.static.isRottable["junk2"] = true
  CCellData.static.isRottable["rockFloor"] = true
  CCellData.static.isRottable["rottenFloor"] = true
  CCellData.static.isRottable["trapSpikesOn"] = true
  CCellData.static.isRottable["amberTrapOn"] = true
  CCellData.static.isRottable["amberTrapOff"] = true
  CCellData.static.isRottable["trapSpikesOn"] = true
  CCellData.static.isRottable["trapSpikesOff"] = true
  CCellData.static.isRottable["spikesTrapOff"] = true
  CCellData.static.isRottable["mushroomsCut"] = true
  CCellData.static.isRottable["mushroomLight"] = true
  CCellData.static.isRottable["floorSpikesOn"] = true
  CCellData.static.isRottable["floorSpikesOn2"] = true
  CCellData.static.isRottable["floorSpikesOn3"] = true
  CCellData.static.isRottable["floorSpikesOn4"] = true
  CCellData.static.isRottable["floorSpikesOn5"] = true
  CCellData.static.isRottable["floorSpikesOn6"] = true
  CCellData.static.isRottable["floorSpikesOn7"] = true
  CCellData.static.isRottable["floorSpikesOn8"] = true
  CCellData.static.isRottable["floorSpikesRetracted"] = true
  CCellData.static.isRottable["floorSpikesOff"] = true
  CCellData.static.isRottable["web"] = true
  CCellData.static.isRottable["webBroken"] = true

  -- Match tile types to the base .png of their maps, and rotation (0 -> 3 = n -> w clockwise)
  CCellData.static.zoomMaps = {}
  CCellData.static.zoomMaps ["path_ns"] = {file = "path_ns.png", direction = 0}
  CCellData.static.zoomMaps ["path_ew"] = {file = "path_ns.png", direction = 1}

  CCellData.static.zoomMaps ["path_nw"] = {file = "path_ne.png", direction = 3}
  CCellData.static.zoomMaps ["path_ne"] = {file = "path_ne.png", direction = 0}
  CCellData.static.zoomMaps ["path_se"] = {file = "path_ne.png", direction = 1}
  CCellData.static.zoomMaps ["path_sw"] = {file = "path_ne.png", direction = 2}

  CCellData.static.zoomMaps ["path_new"]  = {file = "path_nse.png", direction = 3}
  CCellData.static.zoomMaps ["path_sew"]  = {file = "path_nse.png", direction = 1}
  CCellData.static.zoomMaps ["path_nse"]  = {file = "path_nse.png", direction = 0}
  CCellData.static.zoomMaps ["path_nsw"]  = {file = "path_nse.png", direction = 2}

  CCellData.static.zoomMaps ["path_nsew"] =  {file = "path_nsew.png", direction = 0}

  CCellData.static.zoomMaps ["bridge_ns"]       = {file = "bridge_ns.png", direction = 0}
  CCellData.static.zoomMaps ["bridge_ew"]       = {file = "bridge_ns.png", direction = 1}
  CCellData.static.zoomMaps ["bridge_long_ns"]  = {file = "bridge_ns.png", direction = 0}
  CCellData.static.zoomMaps ["bridge_long_ew"]  = {file = "bridge_ns.png", direction = 1}
  CCellData.static.zoomMaps ["bridge_long_n"]   = {file = "bridge_ns.png", direction = 0}
  CCellData.static.zoomMaps ["bridge_long_s"]   = {file = "bridge_ns.png", direction = 2}
  CCellData.static.zoomMaps ["bridge_long_e"]   = {file = "bridge_ns.png", direction = 1}
  CCellData.static.zoomMaps ["bridge_long_w"]   = {file = "bridge_ns.png", direction = 3}
  CCellData.static.zoomMaps ["henge"]           =  {file = "henge.png", direction = 0}


  CCellData.static.signs = {}
  CCellData.static.signs["signWeapons"] = "Weaponsmith"
  CCellData.static.signs["signArmour"] = "Armourer"
  CCellData.static.signs["signMagic"] = "Occultist Store"
  CCellData.static.signs["signItems"] = "Hardware Store"
  CCellData.static.signs["signFood"] = "Grocer"
  CCellData.static.signs["signInn"] = "Hostel"
  CCellData.static.signs["signMercenary"] = "Sellswords' Guild"
  CCellData.static.signs["signAlchemy"] = "Alchemy Store"
  CCellData.static.signs["signPub"] = "Pub"
  CCellData.static.signs["signShipyard"] = "Shipyard"
  CCellData.static.signs["weaponsmithBanner"] = "Weaponsmith"
  CCellData.static.signs["armourerBanner"] = "Armourer"
  CCellData.static.signs["magicBanner"] = "Occultist Store"
  CCellData.static.signs["itemsBanner"] = "Trade Goods"
  CCellData.static.signs["foodBanner"] = "Grocer"
  CCellData.static.signs["hostelBanner"] = "Hostel"
  CCellData.static.signs["mercenaryBanner"] = "Sellswords' Guild"
  CCellData.static.signs["alchemistBanner"] = "Alchemy Store"
  CCellData.static.signs["barmanBanner"] = "Pub"
  CCellData.static.signs["ferryBanner"] = "Ferry"


  CCellData.static.deadlySpikes = {}
  CCellData.static.deadlySpikes["floorSpikesOn"] = true
  CCellData.static.deadlySpikes["floorSpikesOn2"] = true
  CCellData.static.deadlySpikes["floorSpikesOn3"] = true
  CCellData.static.deadlySpikes["floorSpikesOn4"] = true
  CCellData.static.deadlySpikes["floorSpikesOn5"] = true
  CCellData.static.deadlySpikes["floorSpikesOn6"] = true
  CCellData.static.deadlySpikes["floorSpikesOn7"] = true
  CCellData.static.deadlySpikes["floorSpikesOn8"] = true

  CCellData.static.isSpike = {}
  CCellData.static.isSpike["floorSpikesOn"]         = true
  CCellData.static.isSpike["floorSpikesOn2"]        = true
  CCellData.static.isSpike["floorSpikesOn3"]        = true
  CCellData.static.isSpike["floorSpikesOn4"]        = true
  CCellData.static.isSpike["floorSpikesOn5"]        = true
  CCellData.static.isSpike["floorSpikesOn6"]        = true
  CCellData.static.isSpike["floorSpikesOn7"]        = true
  CCellData.static.isSpike["floorSpikesOn8"]        = true
  CCellData.static.isSpike["floorSpikesRetracted"]  = true
  CCellData.static.isSpike["floorSpikesOff"]        = true

  CCellData.static.isOpenFlame = {}
  CCellData.static.isOpenFlame["grassTorch"]      = true
  CCellData.static.isOpenFlame["floorTorch"]      = true
  CCellData.static.isOpenFlame["pavingTorch"]     = true
  CCellData.static.isOpenFlame["dungeonTorch"]    = true
  CCellData.static.isOpenFlame["fire"]            = true
  CCellData.static.isOpenFlame["altar"]           = true
  CCellData.static.isOpenFlame["floorBrazierOn"]  = true
  CCellData.static.isOpenFlame["campfire"]        = true
  CCellData.static.isOpenFlame["lava"]            = true

  CCellData.static.ignitionTurnsInto = {}
  CCellData.static.ignitionTurnsInto["altarDead"]         = "altar"
  CCellData.static.ignitionTurnsInto["floorBrazierOff"]   = "floorBrazierOn"
  CCellData.static.ignitionTurnsInto["puddle"]            = "fire"
  CCellData.static.ignitionTurnsInto["treeSingle"]        = "deadTreeSingle"
  CCellData.static.ignitionTurnsInto["deadTreeSingle"]    = "deadTreeSingle"

  CCellData.static.douseTurnsInto = {}
  CCellData.static.douseTurnsInto["altar"]            = "altarDead"
  CCellData.static.douseTurnsInto["floorBrazierOn"]   = "floorBrazierOff"
  CCellData.static.douseTurnsInto["fire"]             = "embers"
  CCellData.static.douseTurnsInto["puddle"]           = "deadEmbers"
  CCellData.static.douseTurnsInto["campfire"]         = "deadEmbers"

  -- Are these cells safe from attack? e.g. towns etc
  CCellData.static.isSafeFromAttack = {}
  CCellData.static.isSafeFromAttack ["town"] = true
  CCellData.static.isSafeFromAttack ["ferryBuilding"] = true
  CCellData.static.isSafeFromAttack ["village"] = true
  CCellData.static.isSafeFromAttack ["cave_entrance"] = true
  CCellData.static.isSafeFromAttack ["henge"] = true
  CCellData.static.isSafeFromAttack ["ruin"] = true
  CCellData.static.isSafeFromAttack ["temple"] = true
  CCellData.static.isSafeFromAttack ["necropolis"] = true
  CCellData.static.isSafeFromAttack ["hiddenCamp"] = true
  CCellData.static.isSafeFromAttack ["singleHouse"] = true
  CCellData.static.isSafeFromAttack ["tower"] = true

  CCellData.static.rootIsTraderPathEquivalent = {}
  CCellData.static.rootIsTraderPathEquivalent["path"]     = true
  CCellData.static.rootIsTraderPathEquivalent["bridge"]   = true
  CCellData.static.rootIsTraderPathEquivalent["village"]  = true
  CCellData.static.rootIsTraderPathEquivalent["town"]     = true

  CCellData.static.rootIsTraderEndPoint = {}
  CCellData.static.rootIsTraderEndPoint["village"]  = true
  CCellData.static.rootIsTraderEndPoint["town"]     = true

  CCellData.static.cellDictionary = {}
  for i, v in ipairs(CCellData.cellTypeArray) do
    CCellData.static.cellDictionary[v.name] = v -- Create dictionary entry

--    print("Tilename:" .. v.name .. " = " .. i)
    -- Add stats from 'fix up' lists above to the CCellData.static.cellTypeArray

    v.moveMultiplier    = CCellData.cellSlowdown[v.root]        or 1
    v.isDoorOrGate      = CCellData.cellIsDoor[v.root]          or false
    v.isSafeFromAttack  = CCellData.isSafeFromAttack[v.root]    or false
    v.isMemorable       = CCellData.isMemorable[v.root]         or false
    v.isWall            = CCellData.isWall[v.root]              or false

    v.isSea = v.root == "sea" or CCellData.isShip[v.name] or CCellData.isJetty[v.name]
    v.isVoid = v.root == "void" or v.root == "trapdoorOpen"
    v.isLava = v.root == "lava"
    v.isPuddle = v.root == "puddle"

    v.flags = 0
    if v.isSea            then v.flags = 1 end
    if v.isLava           then v.flags = v.flags + 2 end
    if v.isVoid           then v.flags = v.flags + 4 end
    if v.root == "cliff"  then v.flags = v.flags + 8 end
    if v.isPuddle         then v.flags = v.flags + 16 end

    -- Add stats from 'fix up' lists above to the CCellData.static.cellDictionary as well
    CCellData.static.cellDictionary[v.name].moveMultiplier    = CCellData.cellSlowdown[v.root]      or 1
    CCellData.static.cellDictionary[v.name].isDoorOrGate      = CCellData.cellIsDoor[v.root]        or false
    CCellData.static.cellDictionary[v.name].isSafeFromAttack  = CCellData.isSafeFromAttack[v.root]  or false
    CCellData.static.cellDictionary[v.name].isMemorable       = CCellData.isMemorable[v.root]       or false
    CCellData.static.cellDictionary[v.name].isWall            = CCellData.isWall[v.root]            or false
  end

  CCellData.static.nameToIndexDictionary = {}
  for i, v in ipairs(CCellData.cellTypeArray) do
    CCellData.static.nameToIndexDictionary[v.name] = i
  end

  for i, v in ipairs(CCellData.cellTypeArray) do
    if v.isWalkable and v.isFlyable == false then
      error("Tile: " .. v.name .. " claims to be walkable, but not flyable")
    end
  end

--  print("Number of cell types: " .. #CCellData.cellTypeArray)
end

---------------------------------------
function CCellData:initialize(name, root, tile_array, col, height, blocks_missiles, is_walkable, is_swimmable, is_flyable, is_transparent, offset_mod, bucket_offset, randomise_pos, light_radius)
  self.name               = name
  self.root               = root
  self.tileArray          = tile_array
  self.tileArrayLength    = #tile_array
  self.col                = col
  self.height             = height
  self.blocksMissiles     = blocks_missiles
  self.isWalkable         = is_walkable
  self.isSwimmable        = is_swimmable
  self.isFlyable          = is_flyable
  self.isTransparent      = is_transparent
  self.offsetMod          = offset_mod or 0 -- 0 is Random, 1 is stable, 2 is 'wave of two' 3 is 'wave of three'
  self.bucketOffset       = bucket_offset or 0
  self.randomisePosition  = randomise_pos or false
  self.lightRadius        = light_radius or 0
end

---------------------------------------
-- Static function
---------------------------------------
function CCellData.getCellIndexWithName(name)
  return CCellData.nameToIndexDictionary[name]
end
---------------------------------------
function CCellData.getCellRGTupleFromName(name)
  return tools.convertTileIndexToRGTuple(CCellData.nameToIndexDictionary[name])
end
---------------------------------------
function CCellData.getCellDataWithName(name)
  return CCellData.cellDictionary[name]
end

---------------------------------------
function CCellData.getCellDataWithIndex(i)
  return CCellData.cellTypeArray[i]
end

--------------------------------------------------------
function CCellData.isRootAHole(root)
  return root == "void" or root == "trapdoorOpen" or root == "trapdoorClosed"
end

CCellData.static.rootToText = {}
CCellData.static.rootToText["blank"] = "Nothing"
CCellData.static.rootToText["mountains"] = "Mountains"
CCellData.static.rootToText["hills"] = "Hills"
CCellData.static.rootToText["swamp"] = "Swamp"
CCellData.static.rootToText["floor"] = "Floor"
CCellData.static.rootToText["grass"] = "Grass"
CCellData.static.rootToText["bushes"] = "Bushes"
CCellData.static.rootToText["trees"] = "Trees"
CCellData.static.rootToText["wall"] = "Wall"
CCellData.static.rootToText["doorClosed"] = "Door"
CCellData.static.rootToText["doorOpen"] = "Doorway"
CCellData.static.rootToText["sea"] = "Water"
CCellData.static.rootToText["sand"] = "Sand"
CCellData.static.rootToText["window"] = "Window"
CCellData.static.rootToText["town"] = "Town"
CCellData.static.rootToText["path"] = "Path"
CCellData.static.rootToText["bridge"] = "Bridge"
CCellData.static.rootToText["cave_entrance"] = "Cave"
CCellData.static.rootToText["wallTop"] = "Wall"
CCellData.static.rootToText["wallPeak"] = "Wall"
CCellData.static.rootToText["wallPeakWindow"] = "Wall"
CCellData.static.rootToText["treeSingle"] = "Tree"
CCellData.static.rootToText["grassTorch"] = "Torch"
CCellData.static.rootToText["woodFloor"] = "Floor"
CCellData.static.rootToText["doorLocked"] = "Door (locked)"
CCellData.static.rootToText["bed"] = "Bed"
CCellData.static.rootToText["table"] = "Table"
CCellData.static.rootToText["chair"] = "Chair"
CCellData.static.rootToText["stove"] = "Stove"
CCellData.static.rootToText["wallRuinLeft"] = "Rubble"
CCellData.static.rootToText["wallRuinRight"] = "Rubble"
CCellData.static.rootToText["barrelClosed"] = "Barrel"
CCellData.static.rootToText["crateClosed"] = "Crate"
CCellData.static.rootToText["fenceHorizontal"] = "Fence"
CCellData.static.rootToText["fenceVertical"] = "Fence"
CCellData.static.rootToText["fenceCorner"] = "Fence"
CCellData.static.rootToText["gateClosed"] = "Gate"
CCellData.static.rootToText["gateLocked"] = "Gate (locked)"
CCellData.static.rootToText["gateOpen"] = "Gateway"
CCellData.static.rootToText["bookshelf"] = "Bookshelf"
CCellData.static.rootToText["signWeapons"] = "Sign"
CCellData.static.rootToText["signArmour"] = "Sign"
CCellData.static.rootToText["signItems"] = "Sign"
CCellData.static.rootToText["signMagic"] = "Sign"
CCellData.static.rootToText["signPub"] = "Sign"
CCellData.static.rootToText["signInn"] = "Sign"
CCellData.static.rootToText["signFood"] = "Sign"
CCellData.static.rootToText["grave"] = "Grave"
CCellData.static.rootToText["rocks"] = "Rocks"
CCellData.static.rootToText["arrowSlit"] = "Arrow slit"
CCellData.static.rootToText["wallCrackHorizontal"] = "Wall"
CCellData.static.rootToText["wallCrackVertical"] = "Wall"
CCellData.static.rootToText["fern"] = "Plant"
CCellData.static.rootToText["stairsDown"] = "Stairs"
CCellData.static.rootToText["stairsUp"] = "Stairs"
CCellData.static.rootToText["wallSign"] = "Sign"
CCellData.static.rootToText["wildernessSign"] = "Signpost"
CCellData.static.rootToText["village"] = "Village"
CCellData.static.rootToText["floorTorch"] = "Torch"
CCellData.static.rootToText["pavingTorch"] = "Torch"
CCellData.static.rootToText["cave"] = "Wall"
CCellData.static.rootToText["cliff"] = "Cliff"
CCellData.static.rootToText["bigEgg"] = "???"
CCellData.static.rootToText["bigEggOpen"] = "???"
CCellData.static.rootToText["chestClosed"] = "Chest"
CCellData.static.rootToText["chestOpen"] = "Chest"
CCellData.static.rootToText["plateOff"] = "Floor plate"
CCellData.static.rootToText["plateOn"] = "Floor plate"
CCellData.static.rootToText["trapSpikesOn"] = "Spikes"
CCellData.static.rootToText["trapSpikesOff"] = "Spikes"
CCellData.static.rootToText["longGrass"] = "Grass"
CCellData.static.rootToText["dungeonBridge"] = "Bridge"
CCellData.static.rootToText["rottenFloor"] = "Floor"
CCellData.static.rootToText["barrelOpen"] = "Barrel"
CCellData.static.rootToText["crateOpen"] = "Crate"
CCellData.static.rootToText["junk"] = "Junk"
CCellData.static.rootToText["lava"] = "Lava"
CCellData.static.rootToText["void"] = "Hole"
CCellData.static.rootToText["secretDoor"] = "Wall?"
CCellData.static.rootToText["fire"] = "Fire"
CCellData.static.rootToText["embers"] = "Embers"
CCellData.static.rootToText["deadEmbers"] = "Ash"
CCellData.static.rootToText["rockFloor"] = "Floor"
CCellData.static.rootToText["fireTrapOff"] = "Trap"
CCellData.static.rootToText["trapdoorClosed"] = "Trap"
CCellData.static.rootToText["trapdoorOpen"] = "Trap"
CCellData.static.rootToText["amberTrapOff"] = "Trap"
CCellData.static.rootToText["amberTrapOn"] = "Trap"
CCellData.static.rootToText["warpOff"] = "Warp"
CCellData.static.rootToText["warpOn"] = "Warp"
CCellData.static.rootToText["altar"] = "Altar"
CCellData.static.rootToText["altarDead"] = "Altar"
CCellData.static.rootToText["mushrooms"] = "磨菇"
CCellData.static.rootToText["mushroomsCut"] = "Mushroom stalks"
CCellData.static.rootToText["staticFire"] = "Warding Fire"
CCellData.static.rootToText["bones"] = "Bones"
CCellData.static.rootToText["mushroomLight"] = "Glowing mushroom"
CCellData.static.rootToText["crystalLight"] = "Deadlight"
CCellData.static.rootToText["tileDiamond"] = "Floor"
CCellData.static.rootToText["tileSquare"] = "Floor"
CCellData.static.rootToText["floorSpikesOn"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn2"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn3"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn4"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn5"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn6"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn7"] = "Spikes"
CCellData.static.rootToText["floorSpikesOn8"] = "Spikes"
CCellData.static.rootToText["floorSpikesRetracted"] = "Spikes"
CCellData.static.rootToText["floorSpikesOff"] = "Spikes"
CCellData.static.rootToText["teleport"] = "Warp"
CCellData.static.rootToText["cityLamp"] = "Lamp"
CCellData.static.rootToText["dungeonTorch"] = "Torch"
CCellData.static.rootToText["web"] = "Web"
CCellData.static.rootToText["webBroken"] = "Web"
CCellData.static.rootToText["well"] = "Well"
CCellData.static.rootToText["wallFaction1"] = "Sign"
CCellData.static.rootToText["wallFaction2"] = "Sign"
CCellData.static.rootToText["wallFaction3"] = "Sign"
CCellData.static.rootToText["wallFaction4"] = "Sign"
CCellData.static.rootToText["wallFaction5"] = "Sign"
CCellData.static.rootToText["wallFaction6"] = "Sign"
CCellData.static.rootToText["table2"] = "Table"
CCellData.static.rootToText["shipRailUpper"] = "Ship"
CCellData.static.rootToText["shipRailLower"] = "Ship"
CCellData.static.rootToText["shipRailLowerPorthole"] = "Ship"
CCellData.static.rootToText["shipProwLower1"] = "Ship"
CCellData.static.rootToText["shipProwLower2"] = "Ship"
CCellData.static.rootToText["shipProwLower3"] = "Ship"
CCellData.static.rootToText["shipProwUpper1"] = "Ship"
CCellData.static.rootToText["shipProwUpper2"] = "Ship"
CCellData.static.rootToText["shipProwPoint"] = "Ship"
CCellData.static.rootToText["chestLocked"] = "Chest (locked)"
CCellData.static.rootToText["fountain"] = "Fountain"
CCellData.static.rootToText["shipRear"] = "Ship"
CCellData.static.rootToText["shipRearTop"] = "Ship"
CCellData.static.rootToText["shipRearBottom"] = "Ship"
CCellData.static.rootToText["shipMast"] = "Ship"
CCellData.static.rootToText["shipSail"] = "Ship"
CCellData.static.rootToText["floorVerticalStripe"] = "Floor"
CCellData.static.rootToText["shipWheel"] = "Ship"
CCellData.static.rootToText["cityLamp2"] = "Lamp"
CCellData.static.rootToText["crateHuge"] = "Crate"
CCellData.static.rootToText["floorGrille"] = "Grille"
CCellData.static.rootToText["puddle"] = "Puddle"
CCellData.static.rootToText["grassBlockingSight"] = "Grass"
CCellData.static.rootToText["signAlchemy"] = "Sign"
CCellData.static.rootToText["tileSqueak"] = "Floor (squeaky)"
CCellData.static.rootToText["tileSkull"] = "Skull tile"
CCellData.static.rootToText["tileGem"] = "Gem tile"
CCellData.static.rootToText["tileDagger"] = "Dagger tile"
CCellData.static.rootToText["tileLeaf"] = "Leaf tile"
CCellData.static.rootToText["tileSnake"] = "Snake tile"
CCellData.static.rootToText["tileEye"] = "Eye tile"
CCellData.static.rootToText["tileDoor"] = "Door tile"
CCellData.static.rootToText["tileHand"] = "Hand tile"
CCellData.static.rootToText["tileGoblet"] = "Goblet tile"
CCellData.static.rootToText["bucket"] = "Bucket"
CCellData.static.rootToText["weaponRackFull"] = "Weapon rack"
CCellData.static.rootToText["weaponRackEmpty"] = "Weapon rack"
CCellData.static.rootToText["gibbet"] = "Gibbet"
CCellData.static.rootToText["sarcophagusClosed"] = "Sarcophagus"
CCellData.static.rootToText["sarcophagusOpen"] = "Sarcophagus"
CCellData.static.rootToText["statueNoman"] = "Statue"
CCellData.static.rootToText["forge"] = "Forge"
CCellData.static.rootToText["anvil"] = "Anvil"
CCellData.static.rootToText["chains"] = "Chains"
CCellData.static.rootToText["bookshelfEmpty"] = "Bookshelf"
CCellData.static.rootToText["potionShelf"] = "Potion shelf"
CCellData.static.rootToText["potionShelfEmpty"] = "Potion shelf"
CCellData.static.rootToText["armourStandFull"] = "Armour stand"
CCellData.static.rootToText["armourStandEmpty"] = "Wooden cross"
CCellData.static.rootToText["potClosed"] = "Pot"
CCellData.static.rootToText["potOpen"] = "Pot"
CCellData.static.rootToText["crateHugeOpen"] = "Crate"
CCellData.static.rootToText["crateHugeBroken"] = "Crate"
CCellData.static.rootToText["doorBroken"] = "Doorway"
CCellData.static.rootToText["gateBroken"] = "Gateway"
CCellData.static.rootToText["signMercenary"] = "Sign"
CCellData.static.rootToText["henge"] = "Henge"
CCellData.static.rootToText["ruin"] = "Ruin"
CCellData.static.rootToText["necropolis"] = "Necropolis"
CCellData.static.rootToText["tower"] = "Tower"
CCellData.static.rootToText["temple"] = "Temple"
CCellData.static.rootToText["monolith1"] = "Monolith"
CCellData.static.rootToText["treesDead"] = "Trees"
CCellData.static.rootToText["bushesDead"] = "Bushes"
CCellData.static.rootToText["monolith2"] = "Monolith"
CCellData.static.rootToText["monolithBroken1"] = "Monolith"
CCellData.static.rootToText["monolithBroken2"] = "Monolith"
CCellData.static.rootToText["wolfBanner"] = "Banner"
CCellData.static.rootToText["weaponsmithBanner"] = "Banner"
CCellData.static.rootToText["armourerBanner"] = "Banner"
CCellData.static.rootToText["magicBanner"] = "Banner"
CCellData.static.rootToText["foodBanner"] = "Banner"
CCellData.static.rootToText["itemsBanner"] = "Banner"
CCellData.static.rootToText["hostelBanner"] = "Banner"
CCellData.static.rootToText["mercenaryBanner"] = "Banner"
CCellData.static.rootToText["barmanBanner"] = "Banner"
CCellData.static.rootToText["alchemistBanner"] = "Banner"
CCellData.static.rootToText["cityLamp3"] = "Lamp"
CCellData.static.rootToText["floorDoor"] = "Hatch"
CCellData.static.rootToText["wallInscribed"] = "Inscription"
CCellData.static.rootToText["campfire"] = "Campfire"
CCellData.static.rootToText["bedroll"] = "Bedroll"
CCellData.static.rootToText["donation"] = "Donation slot"
CCellData.static.rootToText["bookshelfSearched"] = "Bookshelf"
CCellData.static.rootToText["lesserRuin"] = "Ruin (small)"
CCellData.static.rootToText["monolith1Inert"] = "Monolith"
CCellData.static.rootToText["monolith2Inert"] = "Monolith"
CCellData.static.rootToText["monolithShielded"] = "Monolith (glowing)"
CCellData.static.rootToText["deadTreeSingle"] = "Tree"
CCellData.static.rootToText["bushSingle"] = "Bush"
CCellData.static.rootToText["deadBushSingle"] = "Bush"
CCellData.static.rootToText["ferryBuilding"] = "Ferry"
CCellData.static.rootToText["signShipyard"] = "Sign"
CCellData.static.rootToText["ferryBanner"] = "Banner"
CCellData.static.rootToText["doorLocked2"] = "Door (locked)"
CCellData.static.rootToText["throne"] = "Throne"
CCellData.static.rootToText["witchHerbStone"] = "Stone"
CCellData.static.rootToText["singleHouse"] = "House"
CCellData.static.rootToText["playerTrapOff"] = "Trap"
CCellData.static.rootToText["summonSigilOn"] = "Floor?"
CCellData.static.rootToText["summonSigilOff"] = "Floor?"
CCellData.static.rootToText["floorBrazierOn"] = "Brazier"
CCellData.static.rootToText["floorBrazierOff"] = "Brazier"
CCellData.static.rootToText["junk2"] = "Junk"
CCellData.static.rootToText["hiddenCamp"] = "Camp"
CCellData.static.rootToText["caveSecretDoor"] = "Wall?"
CCellData.static.rootToText["caveArrowSlit"] = "Arrow slit"
CCellData.static.rootToText["wall2"] = "Wall"
CCellData.static.rootToText["secretDoor2"] = "Wall?"
CCellData.static.rootToText["arrowSlit2"] = "Arrow slit"
CCellData.static.rootToText["wall3"] = "Wall"
CCellData.static.rootToText["secretDoor3"] = "Wall?"
CCellData.static.rootToText["arrowSlit3"] = "Arrow slit"
CCellData.static.rootToText["wall4"] = "Wall"
CCellData.static.rootToText["secretDoor4"] = "Wall"
CCellData.static.rootToText["arrowSlit4"] = "Arrow slit"
CCellData.static.rootToText["inertStatue"] = "Statue"
CCellData.static.rootToText["secretDoorTree"] = "Tree?"
CCellData.static.rootToText["doorMetal"] = "Door (steel)"
CCellData.static.rootToText["tileBleed"] = "Cursed tile"
CCellData.static.rootToText["tileDeathly"] = "Cursed tile"
CCellData.static.rootToText["tileBlind"] = "Cursed tile"
CCellData.static.rootToText["tileTorpor"] = "Cursed tile"
CCellData.static.rootToText["tileNegation"] = "Cursed tile"
CCellData.static.rootToText["tilePoison"] = "Cursed tile"
CCellData.static.rootToText["tileDeafness"] = "Cursed tile"
CCellData.static.rootToText["tileStun"] = "Cursed tile"
CCellData.static.rootToText["wallPeakSign"] = "Wall"
CCellData.static.rootToText["tileWolf"] = "Wolf Tile"
CCellData.static.rootToText["tileHarlequin"] = "Harlequin Tile"
CCellData.static.rootToText["tileLady"] = "Lady Tile"
CCellData.static.rootToText["tileDust"] = "Dust Tile"
CCellData.static.rootToText["tileAngels"] = "Angels Tile"
CCellData.static.rootToText["statusTurretBlind"] = "Blind Pulser"
CCellData.static.rootToText["statusTurretNegate"] = "Negate Pulser"
CCellData.static.rootToText["statusTurretTorpor"] = "Torpor Pulser"
CCellData.static.rootToText["statusTurretPoison"] = "Poison Pulser"
CCellData.static.rootToText["statusTurretDeafness"] = "Silence Pulser"
CCellData.static.rootToText["statusTurretVulnerable"] = "Sticky Pulser"
CCellData.static.rootToText["statusTurretDeathly"] = "Deathly Pulser"
CCellData.static.rootToText["statusTurretStun"] = "Stun Pulser"
CCellData.static.rootToText["ward"] = "Ward Gate"
CCellData.static.rootToText["jettyNorth"] = "Ship jetty"
CCellData.static.rootToText["jettySouth"] = "Ship jetty"
CCellData.static.rootToText["jettyEast"] = "Ship jetty"
CCellData.static.rootToText["jettyWest"] = "Ship jetty"
CCellData.static.rootToText["bell"] = "Bell (silent)"
CCellData.static.rootToText["bellRinging"] = "Bell (ringing)"
CCellData.static.rootToText["bellBroken"] = "Bell (broken)"
CCellData.static.rootToText["wall100Percent"] = "wall (100)"
CCellData.static.rootToText["arrowSlit100Percent"] = "arrow slit (100)"

--------------------------------------------------------
CCellData.static.populate()
--------------------------------------------------------
return CCellData

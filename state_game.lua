--[[

  player.sav              --    inventory, skills, cooldowns, powers, notes, skillTree, statuses, playerStats, speech
  game.sav                --    overflowCreatures, turns, position, skillBindings, inventoryBindings, achievements, tutorials, weather, villageSim, calendar, commotions, economy, seed, worldName, Zoom details
  xxxxCreatures.sav       --    Creatures saved with each level
  xxxxTriggers.csv        --    The triggers for any specific level
  ZoomCreatures.sav       --    Creatues saved outside of a specific level context
  FollowerCreatures.sav   --    Follower details
  unlocked.sav            --
]]

--ADD A 'SAVING GAME' DISPLAY OF SOME SORT, SO PLAYERS KNOW WHEN IT HAS HAPPENED!!!
local prof = require "prof"
local fs = require "fs"
require "library.middleclass"
local colourList          = require "colour_list"
local CMap                = require "map"
local CActorManager       = require "actor_manager"
local CParticleManager    = require "particle_manager"
local CCellData           = require "cell_data"
local CActor              = require "actor"

local serialize           = require "library.ser"
local bitser              = require "library.bitser"
local serpent             = require "library.serpent"
local dungeonData         = require "dungeon_data"

require "library.ser"
local CTextBoxStack        = require "text_box_stack"
local CSpeechArea          = require "speech_area"
local treasureSets         = require "data.treasure_sets"
local dollData             = require "doll_data"

local fractal              = require "multifractal"
local calendar             = require "calendar"
local worldData            = require "world_data"
local achievements         = require "achievements"
local tutorials            = require "tutorials"
local animalCrossing       = require "animal_crossing"

local csv                  = require "library.csv"

local CWeather             = require "weather"
local CConfirmBox          = require "confirm_box"
local CTextInputBox        = require "text_input_box"

local CNumberBox           = require "number_box"

local CMultiChoiceBox      = require "multi_choice_box"
local CAlertBox            = require "alert_box"
local CTutorialBox         = require "tutorial_box"
local CCharacterPanel      = require "character_panel"
local CInventoryPanel      = require "inventory_panel"
local CNotePanel           = require "note_panel"
local CEconomy             = require "economy"
local CVillageSim          = require "village_sim"
local CSellPanel           = require "sell_panel"
local CBuyPanel            = require "buy_panel"
local GameState            = require "library.gamestate"
local multifractal         = require "multifractal"
local CSkillTree           = require "skill_tree"
local henges               = require "henges"
local ruins                = require "ruins"
local creatureGroupSetData = require "data.creature_group_set_data"
local CSlowTextDrawer      = require "slow_text_drawer"
local CSequencePlayer      = require "sequence_player"

local CTriggerData         = require "trigger_data"
local gRisingText          = require "rising_text"
local gFireworks           = require "fireworks"
local lume                 = require "library.lume"
local scrollbar_manager    = require "scrollbar"
local help                 = require "help"

G_dungeonChunks = require "dungeon_chunks"

local gSpells              = {}
local G_DebugHue1       = nil
local G_DebugHue2       = nil
local G_DebugHue3       = nil
local G_DebugSaturation = nil

require "library.vector"
require "player_stats"

----------------------------
local gUISprites                   = {}
----------------------------
local MAX_TOTAL_TEXT_STACK         = 200

----------------------------
G_Globals.cameraPosition           = CVector(0, 0)
G_Globals.cameraTilePosition       = CVector(0, 0)
G_Globals.scrollOffset             = { x = 0, y = 0 } -- What amount of a tile are we shifting the entire display by to create smooth scrolling?

gGameTurn                          = 0

gOverworldName      = "Overworld"
playerStats         = nil

----------------------------
-- The core functions
----------------------------
G_stateGame         = {}
require "state_game_triggers" -- All trigger responses in a separate file
require "state_game_zoom" -- Creation of zoomed-in areas
require "state_game_dungeon_chunks" -- Creation of Wang tile dungeons
require "state_game_gui" -- All UI elements

G_stateGame.UICategories = {}

-----------------------------------------
function G_stateGame:getName() -- Only used by MAIN to check if we should shake the screen or not
  return self.name
end

-----------------------------------------
function G_stateGame:enter(from_state, new_player_name, test_type, permadeath)
  LogInfo("Entering state game")

  self.turnsWithoutPlayerInput = 0
  tutorials.initialise()
  self.timeOfLastSave = love.timer.getTime()
  G_MouseHandler.killAllRegions()

  if G_ShaderRecolour == nil then
    G_ShaderRecolour = love.graphics.newShader("shaders/recolour.fs")
  end

  if G_ShaderDottedLine == nil then
    G_ShaderDottedLine = love.graphics.newShader("shaders/dotted_line.fs")
  end

  gFixedUpdateCycle = true
  G_updateCurrentStrobes(0)
  self.name = new_player_name
  self.permadeath = permadeath
  self.unlockedData = nil -- Items that were 'locked' and are no longer -- Contains location, key and potentially an x, y if it's just a picked lock or chest

  animalCrossing.initialise()
  -----------------
  if G_INCOMPATIBLE_SAVE then
--    love.filesystem.remove(G_DungeonKillFilename)
    self:deleteParticleSave()
  end

  self.worldEventManager  = require "world_event_manager"

  -----------------
  G_Console.addCommand("bell", G_stateGame, self, "Activate Bell effect")
  G_Console.addCommand("monsters", G_stateGame, self, "List monsters")
  G_Console.addCommand("tutorial", G_stateGame, self, "Show tutorial for <X>")
  G_Console.addCommand("rain", G_stateGame, self, "Set rain fraction to a value")
  G_Console.addCommand("doppelganger", G_stateGame, self, "Create a doppelganger")
  G_Console.addCommand("shop", G_stateGame, self, "<Town> <Shop> Get the stock of a specific shop type in a town")
  G_Console.addCommand("event", G_stateGame, self, "Create an event on the overworld")
  G_Console.addCommand("killdungeonsave", G_stateGame, self, "Kill a dungeon save")
  G_Console.addCommand("villager", G_stateGame, self, "Create a villager of type <t>")
  G_Console.addCommand("corpse", G_stateGame, self, "Create a corpse of type <t>")
  G_Console.addCommand("func", G_stateGame, self, "Perform a named function")
  G_Console.addCommand("who", G_stateGame, self, "Show all actors")
  G_Console.addCommand("dump_subchunks", G_stateGame, self, "Show a hint")
  G_Console.addCommand("hint", G_stateGame, self, "Show a hint")
  G_Console.addCommand("toggle_ui", G_stateGame, self, "Toggle off UI")
  G_Console.addCommand("nodraw", G_stateGame, self, "Turn off display update")
  G_Console.addCommand("auto", G_stateGame, self, "Auto Play in God mode")
  G_Console.addCommand("subchunks", G_stateGame, self, "Toggle sub_chunks on and off")
  G_Console.addCommand("forgetship", G_stateGame, self, "Forget about a ship you owned")
  G_Console.addCommand("spells", G_stateGame, self, "Get Yell for all spells")
  G_Console.addCommand("cast", G_stateGame, self, "Cast a hidden spell")
  G_Console.addCommand("wang", G_stateGame, self, "Create a Wang Tile dungeon")
  G_Console.addCommand("ruin", G_stateGame, self, "Create a fresh Ruin")
  G_Console.addCommand("killparticles", G_stateGame, self, "Kill all particles.")
  G_Console.addCommand("checkpoint", G_stateGame, self, "Find the checkpoint information.")
  G_Console.addCommand("dotask", G_stateGame, self, "Perform task with <name>. Enter nothing for a list of task names.")
  G_Console.addCommand("minireset", G_stateGame, self, "Reset mini dungeons")
  G_Console.addCommand("end", G_stateGame, self, "Show endgame")
  G_Console.addCommand("uniquedead", G_stateGame, self, "List all Unique Dead saved")
  G_Console.addCommand("wizardmode", G_stateGame, self, "Wizard Mode")
  G_Console.addCommand("alltuts", G_stateGame, self, "Give all tutorials")
  G_Console.addCommand("sin", G_stateGame, self, "Takes a god-number and an amount")
  G_Console.addCommand("walkable", G_stateGame, self, "Count walkable tiles in the local area")
  G_Console.addCommand("tile", G_stateGame, self, "Build a tile wih a specific root name")
  G_Console.addCommand("ships", G_stateGame, self, "List all lastShipLocations (not actors)")
  G_Console.addCommand("reveallocation", G_stateGame, self, "reveal a location on the main map")
  G_Console.addCommand("shiphealth", G_stateGame, self, "Set ship health")
  G_Console.addCommand("threats", G_stateGame, self, "List threats for target")
  G_Console.addCommand("givelore", G_stateGame, self, "Get random lore")
  G_Console.addCommand("givespell", G_stateGame, self, "Get random spell")
  G_Console.addCommand("enrage", G_stateGame, self, "Enrage the target, making to move 2x faster")
  G_Console.addCommand("colour", G_stateGame, self, "Set the colour based on Hue1, Hue2, Hue3, Saturation")
  G_Console.addCommand("dumpmap", G_stateGame, self, "Dump the overworld map to a human-visible WholeMap.png")
  G_Console.addCommand("overflow", G_stateGame, self, "Report all non-boss creatures waiting to be created")
  G_Console.addCommand("fix", G_stateGame, self, "Fix various values")
  G_Console.addCommand("listobjects", G_stateGame, self, "List all objects in this area.")
  G_Console.addCommand("checkworld", G_stateGame, self, "Check all world entrance tiles for suitable triggers")
  G_Console.addCommand("discard", G_stateGame, self, "Discard an item")
  G_Console.addCommand("rebuild", G_stateGame, self, "Remake all dungeons")
  G_Console.addCommand("addtext", G_stateGame, self, "Add text to the text box")
  G_Console.addCommand("removetext", G_stateGame, self, "Remove text from the text box")
  G_Console.addCommand("givenotes", G_stateGame, self, "Add all possible notes to the Notes area")

  G_Console.addCommand("moveby", G_stateGame, self, "Move creature <ID> by X and Y")
  G_Console.addCommand("moveto", G_stateGame, self, "Move creature <ID> to X and Y")
  G_Console.addCommand("killme", G_stateGame, self, "Kill yourself!")
  G_Console.addCommand("kill", G_stateGame, self, "Kill <x> = Remove creature with ID <x>")
  G_Console.addCommand("killa", G_stateGame, self, "Kill <x> = Remove all but player, target & those with ID <X>.")
  G_Console.addCommand("kille", G_stateGame, self, "Kill <x> = Remove all ENEMIES but target  & those with ID <X>.")
  G_Console.addCommand("killtype", G_stateGame, self, "Kill type <x>")
  G_Console.addCommand("killu", G_stateGame, self, "Kill unseen or offscreen creatures")
  G_Console.addCommand("curse", G_stateGame, self, "Curse = Become cursed by all gods")

  G_Console.addCommand("pkill", G_stateGame, self, "Kill all Particles")
  G_Console.addCommand("mon", G_stateGame, self, "Add a creature by name, x_off, y_off, carrying.")
  G_Console.addCommand("group", G_stateGame, self, "Add a group of creatures by creature group name, x_off, y_off")
  G_Console.addCommand("push", G_stateGame, self, "Toggles whether attacks always push or not.")
  G_Console.addCommand("cure", G_stateGame, self, "Cures the target's ailments.")
  G_Console.addCommand("cureme", G_stateGame, self, "Cures the player's ailments.")
  G_Console.addCommand("give", G_stateGame, self, "Give the player an item.")
  G_Console.addCommand("giveall", G_stateGame, self, "Give the player one of everything.")
  G_Console.addCommand("skills", G_stateGame, self, "Give the player all skills.")
  G_Console.addCommand("idall", G_stateGame, self, "Reveal the hidden information on all items.")
  G_Console.addCommand("map", G_stateGame, self, "Reveal the entire level map.")
  G_Console.addCommand("secrets", G_stateGame, self, "Reveal all secret doors.")
  G_Console.addCommand("gold", G_stateGame, self, "Add <x> gold, or 1000 by default")
  G_Console.addCommand("addsin", G_stateGame, self, "Add Y Sin to god X")
  G_Console.addCommand("hideskills", G_stateGame, self, "Toggle whether all skills are seen or not.")
  G_Console.addCommand("settargethealth", G_stateGame, self, "Set target's health to <x>.")
  G_Console.addCommand("sethealth", G_stateGame, self, "Set Player health to <x>.")
  G_Console.addCommand("setpoise", G_stateGame, self, "Set Player poise to <x>.")
  G_Console.addCommand("setfood", G_stateGame, self, "Set Player food to <x>.")
  G_Console.addCommand("setenergy", G_stateGame, self, "Set Player energy to <x>.")
  G_Console.addCommand("particle", G_stateGame, self, "Add particle <X>.")
  G_Console.addCommand("geometric", G_stateGame, self, "Add geometric particle <X>.")
  G_Console.addCommand("up", G_stateGame, self, "Move up in a dungeon")
  G_Console.addCommand("down", G_stateGame, self, "Move down in a dungeon.")
  G_Console.addCommand("devotion", G_stateGame, self, "Add devotion to all gods.")
  G_Console.addCommand("dig", G_stateGame, self, "Dig out walls in the NESW directions.")
  G_Console.addCommand("teleport", G_stateGame, self, "Teleport.")
  G_Console.addCommand("flame", G_stateGame, self, "Ignite your target")
  G_Console.addCommand("rt", G_stateGame, self, "Random Text")

  G_Console.addCommand("wet", G_stateGame, self, "Wet your target")
  G_Console.addCommand("oily", G_stateGame, self, "Oil your target")
  G_Console.addCommand("sleep", G_stateGame, self, "Make your target sleep")
  G_Console.addCommand("destroy", G_stateGame, self, "Destroy item <X> in your inventory")

  G_Console.addCommand("fire", G_stateGame, self, "Ignite the tile you are on (or add X Y offset)")

  G_Console.addCommand("statusme", G_stateGame, self, "Set the status of the player (e.g. mad, stun, etc)")
  G_Console.addCommand("status", G_stateGame, self, "Set creature status to <x> (e.g. madness, stun etc)")

  G_Console.addCommand("at", G_stateGame, self, "Toggle display of actors' Available Time.")
  G_Console.addCommand("trap", G_stateGame, self, "Create a trap of type <x>")
  G_Console.addCommand("trigger", G_stateGame, self, "Create a trigger of type<x> with data<y>")
  G_Console.addCommand("god", G_stateGame, self, "Toggle invincibility.")
  G_Console.addCommand("profilet", G_stateGame, self, "Toggle instrumented profiling for tagged")
  G_Console.addCommand("profilea", G_stateGame, self, "Toggle instrumented profiling for all.")
  G_Console.addCommand("profiles", G_stateGame, self, "Toggle sampling profiling.")
  G_Console.addCommand("profilej", G_stateGame, self, "Toggle jit profiling.")
  G_Console.addCommand("profilestop", G_stateGame, self, "Stop profiling.")
  G_Console.addCommand("wind", G_stateGame, self, "Set wind direction to N, E, S or W")
  G_Console.addCommand("shroom", G_stateGame, self, "Add mushrooms underfoot")
  G_Console.addCommand("grass", G_stateGame, self, "Add grass underfoot")
  G_Console.addCommand("set_tile", G_stateGame, self, "Add tile underfoot")
  G_Console.addCommand("noman", G_stateGame, self, "Add Noman underfoot")
  G_Console.addCommand("lava", G_stateGame, self, "Add lava underfoot")
  G_Console.addCommand("web", G_stateGame, self, "Add web underfoot")
  G_Console.addCommand("pot", G_stateGame, self, "Add pot underfoot")
  G_Console.addCommand("wall", G_stateGame, self, "Add wall underfoot")
  G_Console.addCommand("sea", G_stateGame, self, "Add sea underfoot")
  G_Console.addCommand("junk", G_stateGame, self, "Add junk underfoot")
  G_Console.addCommand("oil", G_stateGame, self, "Add Amberbane oil underfoot")
  G_Console.addCommand("box", G_stateGame, self, "Add box underfoot")
  G_Console.addCommand("warp", G_stateGame, self, "Warp to location in the Overworld")
  G_Console.addCommand("heal", G_stateGame, self, "Heal the target")
  G_Console.addCommand("starve", G_stateGame, self, "Starve")
  G_Console.addCommand("amber", G_stateGame, self, "Amber")
  G_Console.addCommand("props", G_stateGame, self, "Props <n>. Get a list of the player's Properties, or one named property")
  G_Console.addCommand("away", G_stateGame, self, "Send a target 'away' so it becomes invisible and inert")
  G_Console.addCommand("back", G_stateGame, self, "Bring all 'Away' creatures back")
  G_Console.addCommand("charm", G_stateGame, self, "Charm the target")
  G_Console.addCommand("engageslow", G_stateGame, self, "Engagement slows the player")
  G_Console.addCommand("engagepoise", G_stateGame, self, "Engagement stops the player's poise recharge")
  G_Console.addCommand("drop", G_stateGame, self, "Drop item <Z> at offset x, y")
  G_Console.addCommand("count", G_stateGame, self, "Count the # of actors with actoryType <X>")
  G_Console.addCommand("speech", G_stateGame, self, "Count the # of lines for <town> <actor>")
  G_Console.addCommand("meet", G_stateGame, self, "Teleport to creature with <uid>")
  G_Console.addCommand("camp", G_stateGame, self, "Sleep as if you were in a bed")
  G_Console.addCommand("cleartuts", G_stateGame, self, "Clear all tutorials")
  G_Console.addCommand("books", G_stateGame, self, "Read ALL books.")
  G_Console.addCommand("setproperty", G_stateGame, self, "Set a property, or clear it.")
  G_Console.addCommand("park", G_stateGame, self, "Move ship to a nearby 'park' trigger")
  G_Console.addCommand("where", G_stateGame, self, "Where<x> = Find the position of actor or object called <X>.")
  G_Console.addCommand("runs", G_stateGame, self, "Tells you how many runs have been done in this dungeon.")
  G_Console.addCommand("clearships", G_stateGame, self, "Clears the last ship position variable.")
  G_Console.addCommand("carrying", G_stateGame, self, "Checks what the current target is carrying.")
  G_Console.addCommand("reveal", G_stateGame, self, "Reveal location <X>")
  G_Console.addCommand("recipes", G_stateGame, self, "List recipes known")
  G_Console.addCommand("stats", G_stateGame, self, "List player stats")
  G_Console.addCommand("ihatefluttermind", G_stateGame, self, "Show me how much you really care")
  G_Console.addCommand("factions", G_stateGame, self, "Show all faction scores")

  G_Console.addAlias("se", "setenergy")
  G_Console.addAlias("sh", "sethealth")
  G_Console.addAlias("sp", "setpoise")
  G_Console.addAlias("sf", "setfood")
  G_Console.addAlias("gm", "geometric")
  G_Console.addAlias("tp", "teleport")
  G_Console.addAlias("mt", "meet")
  G_Console.addAlias("wp", "warp")
  G_Console.addAlias("ct", "cleartuts")
  G_Console.addAlias("wm", "wizardmode")
  G_Console.addAlias("ud", "uniquedead")

  -- Load globals from the CSV file
  local globals = csv.loadAndParse("data/Globals.csv") or {}
  for k, v in pairs(globals) do
    G_Globals[k] = v.Value
  end

  self.finalSequenceCloud                          = CFrontEndCloud(4, 927, 22, 120)

  self.deathCauseString                            = "Unknown"
  self.moonCanvas                                  = love.graphics.newCanvas(G_MoonDisplayWidth, G_MoonDisplayHeight) -- There are going to be 16 rows of 256 chars, 8 pix wide
  self.timeUntilNextHealthLowMessage               = 0
  self.timeUntilNextNoLampMessage                  = 0
  self.timeUntilNextNoFoodMessage                  = 0
  self.isGameOver                                  = false
  self.gameOverTime                                = 0
  self.isSleeping                                  = false
  self.sleepTime                                   = 0
  self.isOnFerry                                   = false
  self.ferryTime                                   = 0
  self.isVictorious                                = false
  self.victoryTime                                 = 0
  self.victoryActorType                            = ""
  self.slowTextDrawer                              = CSlowTextDrawer(G_Globals.mainFont, { 1, 1, 1, 1 }, { 0, 0, 0, 0 })
  self.sequencePlayer                              = CSequencePlayer()
  self.cursorOverValidLocation                     = false
  self.timeSinceLastAction                         = 0
  self.mainFadeText = {}
  self.mainFadeTextBoxes = {}
  self.timeSinceLastMove = 0
  self.activeTrapXYDictionary = {}
  local MAX_FADE_TEXT_BOXES = 5
  for _ = 1, MAX_FADE_TEXT_BOXES do
    self.mainFadeTextBoxes[#self.mainFadeTextBoxes + 1] = CPrettyText("", G_Globals.screenWidth, "center", G_Globals.mainFont)
  end

  self.leftHandUIFraction                          = 1

  self.targetVec = CVector(0, 0)

  self.finalSequenceCanvas                         = love.graphics.newCanvas(G_Globals.pixelWidth, 200)
  self.moonringTitleImage                          = love.graphics.newImage("assets/moonring_title.png")
  self.minimalistUIUnderlay                        = love.graphics.newImage("assets/minimalist_ui_underlay.png")
  self.helpImageFullScreenUI                       = love.graphics.newImage("assets/help_screen_minimal_ui.png"); --  self.helpImageFullScreenUI:setFilter("nearest", "nearest")
  self.helpImageOldSchoolUI                        = love.graphics.newImage("assets/help_screen_normal_ui.png");  --  self.helpImageOldSchoolUI:setFilter("nearest", "nearest")

  self.cassetteIcon = {}
  self.cassetteIcon[1] = love.graphics.newImage("assets/sprites/cassette_1.png")
  self.cassetteIcon[2] = love.graphics.newImage("assets/sprites/cassette_2.png")
  self.cassetteIcon[3] = love.graphics.newImage("assets/sprites/cassette_3.png")
  self.cassetteIcon[4] = love.graphics.newImage("assets/sprites/cassette_4.png")

  for _, v in ipairs(self.cassetteIcon) do
    v:setFilter("nearest", "nearest")
  end

  self.badEndingSequence                           = false
  self.badEndingSequenceTime                       = 0

  self.goodEndingSequence                          = false
  self.goodEndingSequenceTime                      = 0

  self.finalSequence                               = false
  self.finalSequenceTime                           = 0

  self.corruptionEffectLevel                       = 0

  self.currentWorldName                            = ""
  self.firstUpdate                                 = true
  self.firstUpdateInNewWorld                       = true
  self.forceFOVRecalculation                       = false
  self.ignoreFirstKeyPresses                       = true
  self.fixedUpdateTime                             = 0
  self.paused                                      = false
  self.lockedTarget                                = nil
  self.dungeonMapImage                             = nil
  self.listOfMapZoomPoints                         = nil
  self.zoomedWorldMapImage                         = nil
  self.massiveMapImage                             = nil
  self.playerLastMove                              = CVector(0, 0)
  self.mapHilightedData                            = nil
  self.worldMapZoom                                = 1

  self.pendingChangeLevel                          = nil
  self.isRunning                                   = true
  self.runningTime                                 = 0
  self.isRealtime                                  = false

  self.whiteFlashFraction                          = 0
  self.saveMessageFraction                         = 0
  self.checkpointMessageFraction                   = 0


  self.delayedAlertBoxText                         = nil
  self.blockingFrames                              = 0
  self.isAnimationBlocking                         = false

  self.ignoreFirstKeyPresses                       = false
  self.mapDataImage                                = nil
  self.mapDataImageLastSavedData                   = nil
  self.overworldMapImageData                           = nil
  self.mapDataImageDrawable                        = nil
  self.timeUntilReward                             = 0
  self.lights                                      = {}
  self.commotions                                  = {}
  self.badColour                                   = { 1, 1, 1, 1 }
  self.goodColour                                  = { 1, 1, 1, 1 }
  self.windVector                                  = CVector(0, 0)

  self.accumulatedSoundsDictionary                 = {}

  self.playerViewDistance                          = 0
  self.lightDistance                               = 0

  self.shaderIsRemembered                          = love.graphics.newShader("shaders/draw_editor_map_with_memory.fs")

  self.yelebaStartX                                = nil
  self.yelebaStartY                                = nil

  self.isReadyForZoomIn                            = false
  self.zoomInSpawnerType                           = nil
  self.zoomInMonsterGroupSpawnType                 = nil
  self.zoomExtraEnemies                            = nil
  self.zoomInMonsterUniqueID                       = nil
  self.zoomInSecondaryGroupToCreate                = nil
  self.zoomInMonsterStatusChanges                  = {}
  self.zoomInUniqueIDHealthFractions               = {}
  self.zoomInSecondaryMonsterStatusChanges         = {}
  self.zoomDirectionOfAttack                       = 0
  self.zoomExtraEnemies                            = 0
  self.zoomPirateBodies                            = 0
  self.lastZoomInMonsterGroupSpawnType             = nil
  self.lastZoomInMonsterUniqueID                   = nil
  self.zoomOutUniqueNameKillList                   = {}
  self.zoomOutUniqueNameAwayList                   = {}
  self.zoomOutUniqueNameHealthFractionDictionary   = {}
  self.zoomOutUniqueNameHatesPlayerDictionary      = {}

  self.mapCenterX                                  = 0
  self.mapCenterY                                  = 0
  self.mapCenterOffsetX                            = 0
  self.mapCenterOffsetY                            = 0
  self.idealMapCenterOffsetX                       = 0
  self.idealMapCenterOffsetY                       = 0

  self.creatingDungeon                             = nil

  self.mapFadeFraction                             = 0
  self.discreteTurns                               = 0
  self.playerTurns                                 = 0

  self.showCharacterPanel                          = false
  self.hilightPlayerPositionTime                   = 0
  self.timeSincePlayerAction                       = 99999999

  ---------------------------------------
  -- Set up when the world is changed
  self.minimapImage                                = nil
  self.miniParchmentImage                          = love.graphics.newImage("assets/mini_parchment.png")
  self.parchmentImage                              = love.graphics.newImage("assets/parchment.png")

  self.parchmentSizeX, self.parchmentSizeY         = self.parchmentImage:getDimensions()
  self.miniParchmentSizeX, self.miniParchmentSizeY = self.miniParchmentImage:getDimensions()

  self.characterPanel                              = nil
  self.inventoryPanel                              = nil

  self.isTargetingLocation                         = false
  self.isTargetingDirection                        = false

  self.isTopMenuOpen                       = false
  self.UICategoryIndex                             = 1

  self.blockTextInput                              = false -- Should keyboard inputs fall through to a text input box
  self.isMapOpen                                   = false
  self.targetCursorImage                           = love.graphics.newImage("assets/target_cursor.png")
  self:loadUISprites()

  self.fireTime             = 0
  self.spikeTime            = 0

  self.textBoxStack         = CTextBoxStack(G_Globals.textBoxStackFont, G_TextBoxStackDisplayWidth - 4, G_TextBoxStackDisplayHeight - 4, false, "left")

  self.isTotalTextStackOn   = false
  self.totalTextStack       = {}
  self.totalTextStackCursor = 0
  self.totalTextBoxStack    = CTextBoxStack(G_Globals.textBoxStackFont, G_Globals.totalTextBoxStackWidth, G_Globals.totalTextBoxStackHeight, false, "left")

  self.speechArea           = CSpeechArea(self, G_Globals.mainFont, G_Globals.speechBoxWidth, G_Globals.speechBoxHeight)

  --  local make_map            = gGlobals.forceMapRemake
  self.map                  = CMap(self, G_MapSize, G_MapSize) -- Create a nice blank map to dump sections of the world into

  -----------------------------------------------------------------
  G_WorldDisplayX       = 1
  G_WorldDisplayWidth   = (G_Globals.noUITilesWide-1) * G_Globals.tileSize
  G_WorldDisplayMidX    = G_WorldDisplayX + math.floor(G_WorldDisplayWidth / 2)
  self.leftHandUIFraction = 0
  -----------------------------------------------------------------
  self.tileScreenManager    = CTSM(self, self.map)

  self.actorManager         = CActorManager(self, self.map, self.tileScreenManager, self.textBoxStack, self.currentWorldName)
  self.particleManager      = CParticleManager(self, self.map, self.tileScreenManager)

  self.weather              = CWeather(self)

  self.rainSound            = love.audio.newSource("assets/sound/rain_loop.wav", "static") -- the "static" tells LÖVE to load the file into memory, good for short sound effects
  self.rainSound:setVolume(0)
  self.rainSound:setLooping(true)
  self.rainSound:play()

  self.statusTurretSound = love.audio.newSource("assets/sound/status_turret_loop.wav", "static")
  self.statusTurretSound:setVolume(0)
  self.statusTurretSound:setLooping(true)
  self.statusTurretSound:play()
  self.oldStatusTurretVolume = 0

  self.bellSound = love.audio.newSource("assets/sound/bell_loop.wav", "static")
  self.bellSound:setVolume(0)
  self.bellSound:setLooping(true)
  self.bellSound:play()
  self.oldBellVolume = 0

  self.seaSound = love.audio.newSource("assets/sound/sea_loop.wav", "static") -- the "static" tells LÖVE to load the file into memory, good for short sound effects
  self.seaSound:setVolume(0)
  self.seaSound:setLooping(true)
  self.seaSound:play()
  self.oldSeaVolume = 0

  self.corruptionSound = love.audio.newSource("assets/sound/corruption_loop.wav", "static") -- the "static" tells LÖVE to load the file into memory, good for short sound effects
  self.corruptionSound:setVolume(0)
  self.corruptionSound:setLooping(true)
  self.corruptionSound:play()
  self.oldCorruptionVolume = 0

  self.dungeonMapSpriteBatch = love.graphics.newSpriteBatch(self.tileScreenManager:getTextureAtlas().texture, 96 * 96)

  assert(not self.linkSoundData, "Link Sounds already exist!")
  self.linkSoundData = {}
  local link_data = self.tileScreenManager:getLinkData()
  for k, v in pairs(link_data) do
    local file = "assets/sound/" .. k .. "_loop.wav"
    local source = love.filesystem.getInfo(file)
    if source then
      self.linkSoundData[k] = {}
      self.linkSoundData[k].sound = love.audio.newSource(file, "static") -- the "static" tells LÖVE to load the file into memory, good for short sound effects
      self.linkSoundData[k].sound:setVolume(0)
      self.linkSoundData[k].sound:setLooping(true)
--      self.linkSoundData[k].sound:setPitch(0.5)
      self.linkSoundData[k].sound:play()
      self.linkSoundData[k].oldVolume = 0
    end
  end

  -----------------------------------------------------------------------------------------------
  -- Do this AFTER the levels have been copied to the data directory!
  self.objectData = csv.loadAndParse("data/ObjectData.csv")

  for k, v in pairs(self.actorManager.actorData) do
    if v.playerDeathPrize then
      assert(self:getObjectDataWithObjectType(v.playerDeathPrize), "Creature " .. k .. "'s prize: " .. v.playerDeathPrize .. " does not exist!")
    end

    if v.meat then
      assert(self:getObjectDataWithObjectType(v.meat), "Creature " .. k .. "'s meat: " .. v.meat .. " does not exist in ObjectData!")
    end

    if v.prizeSet then
      assert(treasureSets[v.prizeSet],
          "Treasure set: " .. v.prizeSet .. " used as prizeSet for creature: " .. k .. " does not exist!")
    end
  end

  self:createAdditionalKeys()
  self:createAdditionalHerbs()

  for k, v in pairs(treasureSets) do
    for k2, v2 in pairs(v) do
      assert(k2 == "nothing" or self:getObjectDataWithObjectType(k2), "Treasure set object: " .. k2 .. " does not exist! Please fix set: " .. k)
    end
  end

  -----------------------------------------------------------------------------------------------
  -- Give each object a reference to its own dictionary key
  for k, v in pairs(self.objectData) do
    v.objectType = k
  end

  -----------------------------------------------------------------------------------------------
  -- Give each item an alternative name
  self.alternativeNames = {}
  for _, v in pairs(self.objectData) do
    if v.category == "oil" then
      v.alternativeName = "Unknown Oil"
    elseif v.category == "potion" then
      v.alternativeName = "Unknown Potion"
    elseif v.category == "ointment" then
      v.alternativeName = "Unknown Ointment"
    elseif v.category == "scroll" then
      v.alternativeName = "Unknown Scroll"
    elseif v.category == "tool" or v.category == "wand" then
      v.alternativeName = "Unknown Device"
    else
      v.alternativeName = "Don't know"
    end
  end
  -- End: Give each item an alternative name
  -----------------------------------------------------------------------------------------------
  -- Check that weapons have an appropriate weapon sprite and effect sprite
  for k, v in pairs(self.objectData) do
    if v.rotInto and self.objectData[v.rotInto] == nil then
      error("Object:" .. v.name .. " rots into non-existant item: " .. v.rotInto)
    end

    if v.sprite then
      if type(v.sprite) == "table" then
        if #v.sprite == 0 then
          error("Object: " .. k .. " has an empty table for a sprite")
        else
          for _, sp in ipairs(v.sprite) do
            if self.tileScreenManager.tileQuads[sp] == nil then
              error("Object: " .. k .. " has unknown sprite definition: " .. sp)
            end
          end
        end
      elseif self.tileScreenManager.tileQuads[v.sprite] == nil then
        error("Object: " .. k .. " has unknown sprite definition: " .. v.sprite)
      end
    end
  end
  -- End: Check that weapons have an appropriate weapon sprite and effect sprite
  -----------------------------------------------------------------------------------------------
  -- Check that all uiSprites are legal
  for _, v in pairs(self.objectData) do
    if v.uiSprite then
      if type(v.uiSprite) ~= "table" then v.uiSprite = { v.uiSprite } end
      for _, spr in ipairs(v.uiSprite) do
        if self.tileScreenManager.tileQuads[spr] == nil then error("Object uiSprite: " .. spr .. " does not exist!") end
      end
    end
  end

  for k, v in pairs(self.objectData) do
    if v.category == "melee" and v.physicalMeleeDam == 0 and v.magicalMeleeDam == 0 and v.rotMelee == 0 and v.madMelee == 0 and v.stunMelee == 0 and v.torporMelee == 0 and v.blindMelee == 0 and v.bleedMelee == 0 and v.flameMelee == 0 and v.poisonMelee == 0 then
      error("Melee weapon: " .. k .. " has no melee effects") end
    if v.category == "ranged" and v.physicalRangedDam == 0 and v.magicalRangedDam == 0 and v.rotRanged == 0 and v.madRanged == 0 and v.stunRanged == 0 and v.torporRanged == 0 and v.blindRanged == 0 and v.bleedRanged == 0 and v.flameRanged == 0 and v.poisonRanged == 0 then
--      error("Ranged weapon: " .. k .. " has no ranged effects")
    end
  end

  -----------------------------------------------------------------------------------------------
  -- Setup the world
  -----------------------------------------------------------------------------------------------
  self.economy        = CEconomy(self)
  self.villageSim     = CVillageSim(self)
  self.notePanel      = CNotePanel(self)
  self.confirmBox     = CConfirmBox(self)
  self.textInputBox   = CTextInputBox(self)
  self.numberInputBox = CNumberBox(self)
  self.multiChoiceBox = CMultiChoiceBox(self)
  self.alertBox       = CAlertBox(self)
  self.tutorialBox    = CTutorialBox(self)

  calendar.reset()

  self.villageSim:randomiseNames()

  -- Load the image used for the MASK - in this case the actual pixel data for the level
  local map_data_filename   = SAVE_PATH .. "/Overworld.png"
  self.mapDataImage         = love.image.newImageData(map_data_filename)
  self.mapDataImageLastSavedData = self.mapDataImage:getString()
  self.overworldMapImageData    = love.image.newImageData(map_data_filename)
  self.mapDataImageDrawable = love.graphics.newImage(self.mapDataImage)

  -- Load the image used for the MAP itself. THIS DOES NOT CHANGE DURING PLAY
  local map_file_name       = "OverworldMap.png"
  if love.filesystem.getInfo(map_file_name) then
    self.minimapImage = love.graphics.newImage(map_file_name)
  else
    self.minimapImage = love.graphics.newImage("assets/" .. map_file_name) -- If no map in the save directory, go to the assets
  end

  playerStats = G_initPlayerStats()

  self:initPotionRecipes()
  self:setPlayerName(new_player_name)
  self:setPermadeath(permadeath)

  --  help.init()
  self.skillTree = CSkillTree(self, self.tileScreenManager)
  self.skillTree:addSelectionCallback(self.updateAttributesAfterEquipmentAndStatusAlteration, self)

  self.triggerData = CTriggerData(self) -- Load ALL trigger data for the entire game, NOT the current level!

  self.dungeonsCreatedCache = nil

  achievements.initialise(self)
  henges.initialise()

  local all_music = tools.convertArrayToDictionaryOfIndices(G_Globals.musicFiles)

  worldData.createLookups()
  -- Collect the XY position of every major location from the triggers and add them to the world map
  for _, v in ipairs(worldData.data) do
    if v.isTown or v.isTemple or v.isHenge or v.isGodsName or v.dummy then
      local entrances = self.triggerData:getAllTriggersOnLevelWithActionName(gOverworldName, v.name)
      assert(#entrances <= 1, "More than one Overworld entrance found for " .. v.name)
      if #entrances == 1 then
        worldData.addOverworldXYForWorldName(v.name, entrances[1].x, entrances[1].y)
      else
        LogInfo("NO ENTRANCE TO " .. v.name .. " FOUND ON OVERWORLD MAP.")
      end
    end

    if v.overworldRegionMusic then
      assert(all_music[v.overworldRegionMusic], "Music file: " .. v.overworldRegionMusic .. " does not exist!")
    end

    if v.maiden then
      for _, m in ipairs(v.maiden) do
        assert(self.actorManager.actorData[m], "No maiden called: " .. m)
      end
    end
  end

  G_dungeonChunks.loadTextFile("assets/chunks")   -- Note: the dungeonChunks.dungeonData set is NOT deterministically ordered!
  G_dungeonChunks.loadTextFile("assets/ruins")    -- Note: the dungeonChunks.ruinData set is NOT deterministically ordered!

  self:checkDungeonData() -- Checks that all the dungeons in dungeon_data are possible to create
  ------------------
  self.tradeRoutes = self:createTradeRoutes() -- each member has {fromTo = {"from", "to"}, path = {{x = x, y = y}}
--  self.isShoreImageData = self:createShorelineXYImageData()
  ------------------

  local new_game = false

  -- If we're playing back inputs, copy over the directories we saved at the start of the last run
  if G_Keyboard.isPreparedToPlay then
    self:copyKeyLogDirectoriesToDataDirectory()
    G_Keyboard.startPlayingBack()
  end

  self:setupSpells()
  --------------------------------------------------
  self.worldEventManager.initialise(self)
  --------------------------------------------------
  self.allObjectNames = {}
  for k, _ in pairs(self.objectData) do
    self.allObjectNames[#self.allObjectNames+1] = k
  end
  table.sort(self.allObjectNames)

  -- Make sure these directories exist
  love.filesystem.createDirectory(GAME_SAVE_PATH)
  love.filesystem.createDirectory(SAVE_PATH)
  love.filesystem.createDirectory(BACKUP_SAVE_PATH)
  love.filesystem.createDirectory(FAILED_SAVE_PATH)


  --------------------------------------------------
  -- Load Noise
  local noise_filename = "assets/noiseField256x2562D.txt"
  if not love.filesystem.getInfo(noise_filename) then
    LogError("No such file as: " .. noise_filename)
    return
  end
  local file = love.filesystem.read(noise_filename)
  local _, noiseField256x256 = serpent.load(file)
  self.perlinNoise256x256 = noiseField256x256
  --------------------------------------------------

  -- Check if there's a save game and create new world if not
  if not self:loadGame() then
    self:newGame(new_player_name, test_type)
    new_game = true

    playerStats.uniqueCode = tools.createNumericCodeFromString(playerStats.name)
    self.speechArea.properties = {}
  end

  if not playerStats.funStats then
    G_initialiseFunStats(playerStats)
  end

  --------------------------------------------------------------------------------
  -- IF you've loaded a game and have no access to certain buyable items, fix this
  if self.economy then
    if G_INCOMPATIBLE_SAVE then
      if BUILD == "0.0.662" then
        self.economy:fixShopStock()
      end

      self.economy:increaseAllShopStock()
      self:clearParticleSave()
    end
  end

  --------------------------------------------------------------------------------
  self:renameAdditionalKeysUsingNameAsSeed(playerStats.name)
  self:renameAdditionalHerbsUsingNameAsSeed(playerStats.name)

  if playerStats.isTestingBoss then
    LogInfo("TESTING, SO NO DUNGEONS!")
    G_NoDungeons = true
  end

  self:clearAllRememberedTilesIfRequired()

  self.sellPanel      = CSellPanel(self, self.economy, G_Globals.mainFont)
  self.buyPanel       = CBuyPanel(self, self.economy, G_Globals.mainFont)
  self.characterPanel = CCharacterPanel(self)

  self:updateAttributesAfterEquipmentAndStatusAlteration()

  self:updateColours()

  self:updateLampStatus(not playerStats.isSneaking)

  if new_game then
    self:saveGame() -- Start of a new game save
  end
  -- 415, 422
  self.yelebaStartX, self.yelebaStartY = self.triggerData:findTriggerXYOnLevelWithAction(gOverworldName, "Yeleba")
  assert(self.yelebaStartX, "No trigger on world map with action 'Yeleba'.")
  assert(self.yelebaStartY, "No trigger on world map with action 'Yeleba'.")

  gFixedUpdateCycle = false
  if G_DebugCheckSpawnRoutines then self:testSpawnRoutines() end

  G_MouseHandler.addRegionLabel("MainGame")

  if self.postDeathMessage then
    self:openAlertBox(self.postDeathMessage, nil, nil, 480)
    self.postDeathMessage = nil
  end

  self:setupRocheNote()
  ----------------------------------------------------
  if not G_LoadedArenaData then
    local chunk, err = love.filesystem.load("arena_data.lua")
    local raw = love.filesystem.read("arena_data.lua")
    if not err then
      G_LoadedArenaData = true
      G_arenaCreatures = chunk()

      -- if there's no arena level in the save directory, make one
      if love.filesystem.getRealDirectory("arena_data.lua") ~= love.filesystem.getSaveDirectory() then
        fs.write("arena_data.lua", raw)
      end
    end
  end

  ----------------------------------------------------
  -- Prep a new save game for saving with the new version number, so we can tell which version we last ran
  local last_version_played_file = {}
  last_version_played_file.lastVersionRun = BUILD
  local success = fs.write(LAST_VERSION_PLAYED_FILENAME, serialize(last_version_played_file)) -- puts the table as lua code table
  G_INCOMPATIBLE_SAVE = false
  G_Loading = false
end

function G_stateGame:newGame(new_player_name, test_type)
  prof.timeSection ("newGame", "1")
  if not fs.exists(SAVE_PATH .. "/checkpoint.txt") then
  -- if not love.filesystem.getInfo(SAVE_PATH .. "/checkpoint.txt") then
    self:saveCheckpoint(G_Globals.startLevel, G_Globals.startX, G_Globals.startY)
  end

  self:createAllRandomisedSpellsUsingSeed(tools.createNumericCodeFromString(new_player_name))

  -- Set all dungeons up for killing
  self:createDungeonKillFile(true)   -- Flag all dungeons for remake

  --    self:addText("Welcome to {col1}Moonring{white}.")
  prof.timeSection ("newGame", "2")

  --    print("Begin: Generating new world")
  if not G_NoAmber then
    local generate_amber = G_GenerateAmber or
      love.filesystem.getInfo(G_Globals.overworldNoise) == nil or
      love.filesystem.getInfo(G_Globals.zoomNoise) == nil

    if generate_amber then
      multifractal.createAmberLayer(G_Globals.overworldNoise, G_OverworldWidth, 1 / 16, 5)
      multifractal.createAmberLayer(G_Globals.zoomNoise, 128, 1 / 8, 5)
    -- else
    --   G_copyFileRaw("tiled_noise_overworld.png", "generated/data", "data")
    --   G_copyFileRaw("tiled_noise_zoom.png", "generated/data", "data")
    end
  end

  local loaded = false
  if test_type == "dungeon" then
    self:changeWorld(G_Globals.dungeonTestStartLevel, G_Globals.dungeonTestStartX, G_Globals.dungeonTestStartY)   -- Dungeon test
    loaded = true
  elseif test_type then
    local wd = worldData.getWorldDataWithName(test_type)
    if wd then
      local x, y = self.triggerData:findTriggerXYOnLevelWithAction(test_type, "playerStart")
      if x then
        self:changeWorld(test_type, x, y)   -- Different test
        loaded = true
      end
    end
  end

  local wd = worldData.getWorldDataWithName(test_type)
  if wd and wd.isTest then
    playerStats.isTestingBoss = true
    self:openAlertBox("You are testing a boss.\nYou have been given the equipment and abilities necessary for this difficult encounter. Please spend your Devotion (press 'G' for the Gods/Gifts screen), buy abilities and equip high-level gear before beginning the fight!", nil, nil, 400)
    self:addText("You have unspent Devotion. Press 'G' to buy Gifts.")
  end

  prof.timeSection("newGame", "3")

  if not loaded then
    self:changeWorld(G_Globals.startLevel, G_Globals.startX, G_Globals.startY, nil, true)   -- Starting game
  end

  self.map:clearAmber()

  self:setSafetyMode(true)
  self.inventoryPanel = CInventoryPanel(self, G_Globals.mainFont)
  self:setupInitialPlayerData()

  prof.timeSection("newGame", "4")
  -- Randomise all the spell elements
  if playerStats.isTestingBoss then
    LogInfo("TESTING, SO NO DUNGEONS!")
    G_NoDungeons = true
  end

  if test_type == "dungeon" or playerStats.isTestingBoss then
    local player = self.actorManager.player

    for _, v in ipairs(G_Globals.skillFactions) do
      self:alterDevotion(v, 10)
    end

    local id = player:addObjectToInventory("greatsword", 1, false)
    id = player:addObjectToInventory("club")   -- Keep the club for after the first dungeon!
    id = player:addObjectToInventory("courtblade", 1, false)
    id = player:addObjectToInventory("lightblade", 1, false)
    id = player:addObjectToInventory("greathammer", 1, false)
    id = player:addObjectToInventory("greatscythe", 1, false)
    id = player:addObjectToInventory("sword", 1, false)
    id = player:addObjectToInventory("longbow", 1, false)

    id = player:addObjectToInventory("plate_armour", 1, false)
    id = player:addObjectToInventory("platemail_gloves", 1, false)
    id = player:addObjectToInventory("platemail_greaves", 1, false)

    id = player:addObjectToInventory("steel_helmet", 1, false)
    id = player:addObjectToInventory("steel_helmet_norman", 1, false)
    id = player:addObjectToInventory("halfplate_armour", 1, false)
    id = player:addObjectToInventory("chainmail_gloves", 1, false)
    id = player:addObjectToInventory("chainmail_greaves", 1, false)

    id = player:addObjectToInventory("bleed_cloak", 1, false)

    id = player:addObjectToInventory("head_of_sleathen", 1, false)
    id = player:addObjectToInventory("tower_keys", 1, false)
    id = player:addObjectToInventory("locus_device", 1, false)
    id = player:addObjectToInventory("jest_key", 1, false)   -- No longer used
    id = player:addObjectToInventory("witch_solvent", 1, false)

    id = player:addObjectToInventory("great_key", 1, false)

    id = player:addObjectToInventory("arrow", 20, false)
    id = player:addObjectToInventory("throwing_daggers", 10, false)
    id = player:addObjectToInventory("throwing_pins", 10, false)

    local pickup_count = 5
    prof.timeSection("newGame", "5")

    playerStats.currentAttributes.maxHealth = playerStats.currentAttributes.maxHealth + G_Globals.maxHealthIncrease * pickup_count
    playerStats.maxHealth                   = playerStats.maxHealth + G_Globals.maxHealthIncrease * pickup_count
    player.maxHealth                        = player.maxHealth + G_Globals.maxHealthIncrease * pickup_count
    player:alterHealthAndDieIfAppropriate(G_Globals.maxHealthIncrease * 5)
    G_playSFXRSound("max_stat_up")
    G_playSFXRSound("max_stat_up_drone")
    local p = self.particleManager:addParticleEffect("max_health_up", player.position, 0)
    self:openAlertBox("Maximum health increased to {col1}" .. player.maxHealth .. "{white}!", nil, nil, 350)
  end
  prof.timeSection("newGame", "6")

  self.economy:reset()
  self:repopulateVillage()   -- Populate village
  tutorials.seen = {}

  self:addTicksToWeather(0)
  self:updateWeatherEffects()

  prof.timeSection("newGame", "7")
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:testSpawnRoutines()
  local cell_data = CCellData.cellTypeArray[5]
  for i = 1, 100 do
    if not self.actorManager:getMonsterGroupNameForLevelThatSpawnsOnCellData(i, cell_data) then error("No monsters spawn for player level: " .. i) end
  end
end

----------------------------------------------------------------------------------------------------------------
local gKeyAdjectives  = { "Small",      "Large",    "Tiny",       "Brittle",  "Heavy",        "Light",      "Carved",     "Simple",     "Jewelled", "Shiny",
                          "Dull",       "Pretty",   "Strange",    "Curved",   "Oblong",       "Circular",   "Triangular", "Primitive",  "Odd",      "Bright",
                          "Rough",      "Smooth",   "Polished",   "Huge",     "Ornate",       "Filigreed",  "Lacquered",  "Worn",       "Coiled",   "Spiked",
                          "Unusual",    "Ancient",  "Unsettling", "Runed",    "Articulated",  "Pointed",    "Rounded",    "Old",        "Jagged",   "Sturdy"}
local gKeyMaterials   = { "Pine",       "Glass",    "Oak",        "Maple",    "Iron",         "Steel",      "Silver",     "Bone",       "Stone",    "Lead",
                          "Tin",        "Copper",   "Wire",       "Chitin",   "Horn",         "Metal",      "Wooden",     "Glowing",    "Nacre",    "Shell",
                          "Fingerbone", "Snake",    "Skull",      "Eyed",     "Resin",        "Crystal",    "Pine",       "Ash",        "Enamel",   "Chrome"}

----------------------------------------------------------------------------------------------------------------
-- Add a bunch of unique keys to the ObjecctData
function G_stateGame:createAdditionalKeys()
  local key_data = self.objectData["key_dungeon_template"]
  local count = #gKeyAdjectives * #gKeyMaterials

  for i = 1, count do
    local id = "key_dungeon_" .. (i - 1) -- Subtract 1 because there is potentially a Key 0
    if self.objectData[id] == nil then
      self.objectData[id] = tools.deepcopy(key_data)
    end
  end
end

----------------------------------------------------------------------------------------------------------------
-- Rename all the new keys in the ObjectData
function G_stateGame:renameAdditionalKeysUsingNameAsSeed(name)
  assert(name, "Need a character name to use as a random seed")
  local descriptions = {}
  for _, adjective in ipairs(gKeyAdjectives) do
    for _, material in ipairs(gKeyMaterials) do
      descriptions[#descriptions + 1] = adjective .. " " .. material .. " Key"
    end
  end

  local code = tools.createNumericCodeFromString(name)
  love.math.setRandomSeed(code)
  descriptions = tools.getRandomisedArrayUsingNormalRandom(descriptions)

  local lookup_dict = {}
  for i, new_name in ipairs(descriptions) do
    local id = "key_dungeon_" .. (i - 1) -- Subtract 1 because there is potentially a Key 0
    lookup_dict[id] = new_name
    self.objectData[id].name = new_name
    local pre = "A "; if tools.isFirstLetterVowel(name) then pre = "An " end
    new_name = new_name:lower()

    if id == "key_dungeon_0" then
      self.objectData[id].description = "A large steel key for unlocking the stairway of a dungeon."
    else
      self.objectData[id].description = pre .. new_name .. " for unlocking doors in dungeons."
    end
  end

  -- Now clean up the player's inventory
  if self.actorManager.player and self.actorManager.player.inventory then
    for _, v in pairs(self.actorManager.player.inventory) do
      local new_name = lookup_dict[v.objectType]
      if new_name then
        v.name = new_name
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------
local gHerbAdjectives   = {"Holy", "Widow's", "Bitter", "Brittle", "Harrow", "Blood", "Bone", "Silver", "Moon", "Grave","Hog", "Dreams", "Curse", "Angel's", "White", "Black" }
local gHerbMaterials    = {"leaf", "root", "sap", "bane", "wort", "seed", "pod", "nectar", "oil", "berry", "needle", "cap","bark" }

----------------------------------------------------------------------------------------------------------------
-- Add a bunch of unique herbs to the ObjecctData
function G_stateGame:createAdditionalHerbs()
  local herb_data = self.objectData["sera_leaf"]

  local potions    = self:getAllObjectTypesWithStatAndValue("isBrewable", true)
  local max_needed = math.floor(#potions * (1 + G_Globals.extraPotionIngredientsFraction))

  for i = 1, max_needed do
    local id = "herb_" .. i
    if self.objectData[id] == nil then
      self.objectData[id]             = tools.deepcopy(herb_data)
      self.objectData[id].use         = "reagent"
    end
  end
end

--------------------------------------------------------
-- Rename all the unique herbs
function G_stateGame:renameAdditionalHerbsUsingNameAsSeed(name)
  assert(name, "Need a character name to use as a random seed")
  local descriptions = {}
  for _, adjective in ipairs(gHerbAdjectives) do
    for _, material in ipairs(gHerbMaterials) do
      descriptions[#descriptions + 1] = adjective .. "-" .. material
    end
  end

  local code = tools.createNumericCodeFromString(name)
  love.math.setRandomSeed(code)
  descriptions = tools.getRandomisedArrayUsingNormalRandom(descriptions)

  local potions    = self:getAllObjectTypesWithStatAndValue("isBrewable", true)
  local max_needed = math.floor(#potions * (1 + G_Globals.extraPotionIngredientsFraction))

  for i, name in ipairs(descriptions) do
    if i > max_needed then break end
    local id = "herb_" .. i
    self.objectData[id].name        = name
    self.objectData[id].description = "A medicinal herb for use in brewing potions."
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:setPlayerName(name)
  if name ~= nil then
    playerStats.name = name
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:setPermadeath(permadeath)
  if permadeath ~= nil then
    playerStats.permadeath = permadeath
  end
end


----------------------------------------------------------------------------------------------------------------
function G_stateGame:setupInitialPlayerData()
  local player = self.actorManager.player

  --  local a = self.actorManager:addActor("overworld_enemy", 202, 270)
  --  a:setMonsterGroupNameThisTurnsIntoOnContact("bats_1")

  --  if gAddDebugMonster then self.actorManager:addActor("turret", player.position.x+1, player.position.y) end
  --  if gAddDebugMonster then self.actorManager:addActor("gargoyle", player.position.x, player.position.y+1) end
  --    if gAddDebugMonster then self.actorManager:addActor("gargoyle", player.position.x, player.position.y - 2) end
  --   if gAddDebugMonster then
  --     local a = self.actorManager:addActor("overworld_enemy", player.position.x + 5, player.position.y)
  --     a:setMonsterGroupNameThisTurnsIntoOnContact("bandits")
  --   end
  --  if gAddDebugMonster then self.actorManager:addActor("test", player.position.x, player.position.y+2) end

  --  if gAddDebugMonster then self.actorManager:addActor("bandit", player.position.x+2, player.position.y-1) end
  --  if gAddDebugMonster then self.actorManager:addActor("bandit", player.position.x, player.position.y-3) end

  -- Debug: added notes
  --[[  self.notePanel:addNote("Jim",      "Wintersholl",     "The Mountain of Twibble are really far away.",                                    "Mountains of Twibble", "Location")
  self.notePanel:addNote("Jim",      "Wintersholl",     "The Mountains are beyond a massive cavern ringed by white stones.",               "Mountains of Twibble", "Location")
  self.notePanel:addNote("Jim",      "Wintersholl",     "Seek the yellow rose in a place known as {col1}Techsahs.",                        "The Horns of Numar")
  self.notePanel:addNote("Ned",      "Moon-upon-Thoss", "Do not enter without at least a decent sunscreen.",                               "The Horns of Numar")
  self.notePanel:addNote("William",  "The_Red_Grove",   "Do not enter while wearing {col1}armour{white}.",                                 "The Horns of Numar")
  self.notePanel:addNote("Temp",     "HarrowDus",       "1 Do not enter while wearing {col1}armour{white}.",                              "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "2 Do not enter while wearing {col1}armour{white}.",                              "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "3 Do not enter while wearing {col1}armour{white}.",                              "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "4 Do not enter while wearing {col1}red{white}.",                                   "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "5 Do not enter while wearing {col1}armour{white}.",                                "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "6 Do not enter while wearing {col1}red{white}.",                                   "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "7 Do not enter while wearing {col1}armour{white}.",                                "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "8 Do not enter while wearing {col1}armour{white}.",                                "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "9 Do not enter while wearing {col1}armour{white}.",                                "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "10 Do not enter while wearing {col1}armour{white}.",                               "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "11 Do not enter while wearing {col1}armour{white}.",                               "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "12 Do not enter while wearing {col1}armour{white}.",                               "The Horns of Numar")
  self.notePanel:addNote("Temp",      "HarrowDus", "13 There are three songs hidden within the {col1}heart{white}.",                   "A Singing Heart")
  self.notePanel:addNote("Temp",      "HarrowDus", "14 William lies about how many songs there {col1}are{white}.",                      "A Singing Heart")]]
  -- Notes

  local give_player_starting_inventory = true
  if give_player_starting_inventory then
    local id = nil
    id = player:addObjectToInventory("dagger")

    self.actorManager.player:equip(id) -- Arm the dagger

    --    id = player:addObjectToInventory("club") -- Keep the club for after the first dungeon!

    id = player:addObjectToInventory("lamp")
    id = player:addObjectToInventory("throwing_stones", 10)
    self.actorManager.player:equip(id) -- Arm the thrown items
    id = player:addObjectToInventory("wand_of_healing")

    id = player:addObjectToInventory("potion_oil", 2)
    id = player:addObjectToInventory("apple", 5)

    id = player:addObjectToInventory("camp_kit", 1)
    id = player:addObjectToInventory("kindling", 5)

    --    id = player:addObjectToInventory("key_exit")
    --    self.actorManager.player:equip(id)

    --    id = player:addObjectToInventory("shadow_pin")
    --    id = player:addObjectToInventory("moonlight_pin")

    --    id = player:addObjectToInventory("empty_flask")
    --    id = player:addObjectToInventory("blood_phial", 10)
    --    id = player:addObjectToInventory("herb_1", 10)
    --    id = player:addObjectToInventory("herb_2", 10)

    --    self.actorManager.player:equip(id) -- Arm the dagger
    --    id = player:addObjectToInventory("rapier")
    --    id = player:addObjectToInventory("greatsword")
    --    id = player:addObjectToInventory("sword")
    --    id = player:addObjectToInventory("maul")
    --    id = player:addObjectToInventory("greataxe")

    --    id = player:addObjectToInventory("longbow")
    --    id = player:addObjectToInventory("shortbow")
    --    id = player:addObjectToInventory("crossbow")

    --  self.actorManager.player:equip(id) -- Arm the bow
    id = player:addObjectToInventory("hat_cap")
    self.actorManager.player:equip(id) -- Arm the hood
    id = player:addObjectToInventory("leggings")
    self.actorManager.player:equip(id) -- Arm the leggings
    id = player:addObjectToInventory("tunic")
    self.actorManager.player:equip(id) -- Arm the tunic

    --    id = player:addObjectToInventory("rosetta")
    --    id = player:addObjectToInventory("wand_of_web")



    --    id = player:addObjectToInventory("shield_kite")
    --  self.actorManager.player:equip(id) -- Arm the tunic
    --    id = player:addObjectToInventory("woollen_cloak")
    --    self.actorManager.player:equip(id) -- Arm the cloak
    --    id = player:addObjectToInventory("shield_round")
    --  self.actorManager.player:equip(id) -- Arm the cloak
    --  player:addObjectToInventory("wand_of_tears")

    --    id = player:addObjectToInventory("wand_of_moonlight", 1)
    --    id = player:addObjectToInventory("potion_heal", 1)
  end

  --[[  player:addObjectToInventory("shortsword")
  player:addObjectToInventory("longsword")
  player:addObjectToInventory("rapier")
  player:addObjectToInventory("mace")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")
  player:addObjectToInventory("apple")

  player:addObjectToInventory("plate_armour")
  player:addObjectToInventory("leather_helmet")
  player:addObjectToInventory("leather_boots")
  player:addObjectToInventory("leather_gloves")
  player:addObjectToInventory("brittle_dagger")
  id = player:addObjectToInventory("dagger")
  self.actorManager.player:equip(id) -- Arm the bow
  id = player:addObjectToInventory("shortbow")
  self.actorManager.player:equip(id) -- Arm the bow
  id = player:addObjectToInventory("longbow")
  id = player:addObjectToInventory("leather_armour")
  self.actorManager.player:equip(id) -- Arm the bow
  player:addObjectToInventory("barley", 20)
  player:addObjectToInventory("wood", 20)

  player:addSkill("spell01")
  player:addSkill("spell02")
  player:addSkill("spell03")
  player:addSkill("spell04")
  player:addSkill("spell05")
  player:addSkill("spell06")
  player:addSkill("spell07")
  player:addSkill("spell08")
  player:addSkill("spell09")
  player:addSkill("spell10")
  player:addSkill("spell11")
  player:addSkill("spell12")
  player:addSkill("spell13")
  player:addSkill("spell14")
  player:addSkill("spell15")
  player:addSkill("spell16")
  player:addSkill("spell17")
  player:addSkill("spell18")
  player:addSkill("spell19")
  player:addSkill("spell20")
  player:addSkill("spell21")
  player:addSkill("spell22")
  player:addSkill("spell23")
  player:addSkill("spell24")
  player:addSkill("spell25")
  player:addSkill("spell26")
  player:addSkill("spell27")
  player:addSkill("spell28")
  player:addSkill("spell29")
  player:addSkill("spell30")
  player:addSkill("spell31")
  player:addSkill("spell32")
  player:addSkill("spell33")
  player:addSkill("spell34")
  player:addSkill("spell35")]]
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:initPotionRecipes()
  local reagents = self:getAllObjectTypesWithStatAndValue("use", "reagent")
  local potions  = self:getAllObjectTypesWithStatAndValue("isBrewable", true)

  assert(#reagents >= #potions, "Not enough reagents were generated to support the number of potions in the objectData")
  for i, v in ipairs(potions) do
    playerStats.ingredientToPotion["herb_" .. i] = v
  end
end

----------------------------------------------------------------------------------------------------------------
-- KeyLogs are associated with a particular play-session
-- This copying takes a snapshot of the game when you begin the session, and then uses THAT for any playbacks
function G_stateGame:copyDataDirectoryToKeyLogDirectories()
  -- Copy the ALL the save directories to the keylog directory
  if not love.filesystem.getInfo("keylog") then love.filesystem.createDirectory("keylog") end
  if not love.filesystem.getInfo("keylog/working") then love.filesystem.createDirectory("keylog/working") end
  if not love.filesystem.getInfo("keylog/temp") then love.filesystem.createDirectory("keylog/temp") end
  if not love.filesystem.getInfo("keylog/save") then love.filesystem.createDirectory("keylog/save") end

  G_copyDirectoryFromTo("data/temp", "keylog/temp")
  G_copyDirectoryFromTo("data/save", "keylog/save")

  -- Copy over the save if it exists
  if love.filesystem.getInfo("data/" .. LAST_VERSION_PLAYED_FILENAME) then
    local data, err = bitser.loads(love.filesystem.read("data/" .. LAST_VERSION_PLAYED_FILENAME))
    if err ~= nil then
      LogError("Could not load: " .. LAST_VERSION_PLAYED_FILENAME)
      return
    end
    fs.write("keylog", bitser.dumps(data))
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:copyKeyLogDirectoriesToDataDirectory()
  assert(love.filesystem.getInfo("keylog"), "Attempt to copy data from a non-existent keylog directory")

  G_copyDirectoryFromTo("keylog/temp", "data/temp") -- Copy the ALL the save directories to the current game
  G_copyDirectoryFromTo("keylog/save", "data/save") -- Copy the ALL the save directories to the current game

  if love.filesystem.getInfo("keylog/" .. LAST_VERSION_PLAYED_FILENAME) then
    local data, err = bitser.loads(love.filesystem.read("keylog/" .. LAST_VERSION_PLAYED_FILENAME))
    if err ~= nil then
      LogError("Could not load: " .. LAST_VERSION_PLAYED_FILENAME)
      return
    end
    fs.write(GAME_SAVE_PATH, bitser.dumps(data))
  end
end

----------------------------
function G_stateGame:getAllObjectTypesWithStatAndValue(stat, value)
  local list = {}
  for k, v in pairs(self.objectData) do
    if v[stat] then
      if v[stat] == value then
        list[#list + 1] = k
      end
    end
  end
  return list
end

----------------------------
function G_stateGame:getAllObjectTypesWithStatAndValues(stat, value_table)
  local list = {}
  for k, v in pairs(self.objectData) do
    if v[stat] then
      for _, val in ipairs(value_table) do
        if v[stat] == val then
          list[#list + 1] = k
          break
        end
      end
    end
  end
  return list
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:generateWorld(name, seed)
  fractal.init(name, seed)
  return fractal
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:createTestTown()
  self:createBlankImageForWorld("TestTown")
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:recordDungeonKeysCollected(name)
  local dungeon_name = self.currentWorldData.name
  dungeon_name = tostring(self:getDungeonRootNameFromFilename(dungeon_name))

  if not dungeon_name then return end
  if not self.currentWorldData.dungeonType then return end

  if playerStats.dungeonKeysCollected[dungeon_name] == nil then
    playerStats.dungeonKeysCollected[dungeon_name] = {}
  end

  local count = #playerStats.dungeonKeysCollected[dungeon_name]
  playerStats.dungeonKeysCollected[dungeon_name][count + 1] = name
  LogInfo("Storing record of key: " .. name .. " in dungeon: " .. dungeon_name)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:removeThisDungeonsKeysIfNecessary()
  assert(self.currentWorldData.dungeonType, "Must be a dungeon")
  local dungeon_name = self.currentWorldData.name
  dungeon_name = tostring(self:getDungeonRootNameFromFilename(dungeon_name))
  -- Each Dungeon keeps track of which keys you have picked up
  -- In cases where the dungeon resets, we can remove all keys associated with that dungeon
  local keys_per_dungeon = playerStats.dungeonKeysCollected[dungeon_name]

  if keys_per_dungeon == nil then return end -- There are no records of iems to delete

  local removed = false
  for _, v in ipairs(keys_per_dungeon) do
    local key = self.actorManager.player:findInventoryObjectWithName(v)
    if key then
      self.inventoryPanel:removeInventoryItemWithID(key.ID)
      LogInfo("Removing record of key: " .. v .. " in dungeon: " .. dungeon_name)
      removed = true
    end
  end

  for _, v in pairs(self.actorManager.player.inventory) do
    if v.objectType == "chest_key" or v.objectType == "prison_cell_key" then
      self.inventoryPanel:removeInventoryItemWithID(v.ID)
      removed = true
    end
  end

  assert(dungeon_name, "Cannot be nil")
  playerStats.dungeonKeysCollected[dungeon_name] = {}

  if removed then
    self:showDelayedAlertBox("You feel a shift in your pack as ancient keys turn to dust in the outside air.", 350)
  end
end

local serpent = require "library.serpent"

----------------------------------------------------------------------------------------------------------------
function G_stateGame:saveCheckpoint(name, x, y)
  local save = "return { "
  save = save .. "name = '" .. name .. "', "
  save = save .. "x = " .. x .. ", "
  save = save .. "y = " .. y

  local last_ship = nil
  if playerStats.lastShipPositions and playerStats.lastShipPositions[1] then
    last_ship = playerStats.lastShipPositions[1]
  end

  if last_ship then
    save = save .. ", "
    save = save .. "lastShipX = " .. last_ship.x .. ", "
    save = save .. "lastShipY = " .. last_ship.y
  end

  save = save .. " }"

  fs.write(SAVE_PATH .. "/checkpoint.txt", save)
  self:startCheckpointMessage()
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:loadCheckpoint()
  local t = fs.load(SAVE_PATH .. "/checkpoint.txt")
  if t == nil then return nil end
  t = t()
  return t
end

----------------------------------------------------------------------------------------------------------------
-- Returns whether the transition will produce a checkpoint after the new world has loaded
---@param old_world_data table | nil
---@param new_world_data table | nil
---@param entry_type boolean | nil
---@return boolean
function G_stateGame:isCheckpointAfterTransition(old_world_data, new_world_data, entry_type)
  if old_world_data == nil then return false end
  if new_world_data == nil then return false end

  -- Situations where you save AFTER entering a location
  ---- Leaving a town for the Overworld

  if (old_world_data.saveOnEntry and not old_world_data.dungeonType)
  or (old_world_data.isTown and new_world_data.isOverworld) then -- All town EXITS into the overworld are post-arrival checkpoints
    return true
  end

  return entry_type == "leave_dungeon" -- Okay, you've left a dungeon!
end

----------------------------------------------------------------------------------------------------------------
---@param old_world_data table | nil
---@param new_world_data table | nil
---@param entry_type boolean | nil
---@return boolean
function G_stateGame:isCheckpointBeforeTransition(old_world_data, new_world_data, entry_type)
  if not self.actorManager.player then return false end
  if not self.currentWorldName then return false end
  if not new_world_data then return false end

  if self:isCheckpointAfterTransition(old_world_data, new_world_data, entry_type) then return false end -- If we're going to save on arrival, don't save now!

  local is_entering_roguelike_dungeon = not self:isRoguelikeDungeon(old_world_data) and self:isRoguelikeDungeon(new_world_data)

  return (new_world_data.saveOnEntry and not new_world_data.dungeonType)
  or new_world_data.isTown
  or is_entering_roguelike_dungeon
end

----------------------------------------------------------------------------------------------------------------
-- Change to the named world
----------------------------------------------------------------------------------------------------------------
function G_stateGame:reloadCurrentBossLevel()
  -- This will save the current world,
  if self.currentWorldData and self.currentWorldData.dungeonType == "fixed" then
    local reset_stone_data = self.actorManager.player:getInventoryItemWithObjectType("reset_stone")
    local ideal_reset_stone_count = reset_stone_data.count - 1

    fs.remove(SAVE_PATH .. self.currentWorldName .. ".png")
    fs.remove(SAVE_PATH .. self.currentWorldName .. CREATURE_EXTENSION)
    fs.remove(SAVE_PATH .. self.currentWorldName .. "Triggers.csv")

    local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "playerStart")

    self.tileScreenManager:startZoomOut()
    self:changeWorld(self.currentWorldName, x, y, "reset", true) -- in saveCurrentWorldAndChangeWorld

    self:loadCreatures()
    self.actorManager:checkCreatureIDs()
    self.actorManager:moveFollowersCloseToPlayer()
    self.actorManager:moveOverlappingFollowers()
    self.actorManager:moveOverlappingNonFollowers()
    self.actorManager:postLoadSetup()

  --  print("DEBUG: LOADING PLAYER DATA WHILE CHANGING WORLD")

    self:loadPlayerData() -- THIS WIPES OUT THE PLAYER INFO
    self:loadUnlockedData()
    self:removeMercenariesNoLongerHired()

    self.actorManager.player:alterHealthAndDieIfAppropriate(self.actorManager.player.maxHealth)
    self.actorManager.player:alterEnergy(self.actorManager.player.maxEnergy)
    self.actorManager.player.poise = self.actorManager.player.maxPoise

    G_playSFXRSound("potion_success")
    self.tileScreenManager:addGeometricEffect("reset_mini_dungeon", x, y)

    if self.currentWorldData.isFinalBoss then
      self:setupTetherBossFightLevel()
    end

    -- Because this item messes with time, we have to do the reduction of items here rather than in the usual place
    local do_it = true
    while do_it do
      local reset_stone_data = self.actorManager.player:getInventoryItemWithObjectType("reset_stone")
      if reset_stone_data and reset_stone_data.count > ideal_reset_stone_count then
        self.inventoryPanel:reduceInventoryItemWithName("reset_stone", 1) -- Remove item HERE after the inventory has been rebuilt. If you do it earlier than loadPlayerData there's no inventory!
      else
        do_it = false
      end
    end
  end
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:getSafeModifiedPositionForPlayer(x, y)
  local cwd = self.currentWorldData
  for i = 1, #G_SpiralTable do
    local ofx = G_SpiralTable[i][1]
    local ofy = G_SpiralTable[i][2]
    local nx = x + ofx
    local ny = y + ofy

    if cwd.minX and not self:isXYInFleeZone(nx, ny) then
      local cell_data = self.map:getCellDataAtWorldXYZeroIndexed(nx, ny)
      if cell_data.isWalkable then
        return nx, ny
      end
    else
      LogInfo("Outside map")
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:testDungeons()
  G_playSound("chicken")
  G_Console.addLine("----------------------------------------------")

  for _, v in ipairs(worldData.data) do
    local dungeon_data = dungeonData.getData(v.dungeonType)
    if dungeon_data then
      fs.remove(SAVE_PATH .. "/" .. self.currentWorldName .. ".png")
      fs.remove(SAVE_PATH .. "/" .. self.currentWorldName .. "Triggers.csv" )
      fs.remove(SAVE_PATH .. "/" .. self.currentWorldName .. CREATURE_EXTENSION )
      local str = "Testing dungeon: " .. v.name
      G_Console.addLine(str)

      for seed = 0, 1000 do
        str = str .. " with Seed: " .. seed
        print(str)

        self.actorManager:clear()
        self.particleManager:clear()
        self.triggerData:deleteAllTriggersOnLevel(self.currentWorldName)
        self:createChunkDungeonLevel(dungeon_data, "Overworld", nil, 1, seed)
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:changeWorld(name, x, y, entry_type, do_not_save)
  local do_save = not do_not_save -- just for my own sanity
  local old_world_name = self.currentWorldName
  local old_world_data = nil
  if old_world_name then
    old_world_data = worldData.getWorldDataWithName(old_world_name)
  end
  local new_world_data = worldData.getWorldDataWithName(name)

  gRisingText.clear()

  self.tutorialBox:clear()
  self:clearSpellProperties() -- Reset all spell properties on entry to new level

  -- If you are currently in the Overworld Map
  -- SJC - second call to save
  if self.currentWorldName == gOverworldName then
    self:storeCurrentOverworldMapChunksToDisk() -- Store existing MAP tiles being explored over the world map.
  end

  -- If this is a key location, save a checkpoint in the current world before entering
  local requires_temp_directory = self:isRoguelikeDungeon(old_world_data) -- Don't save if you're leaving it!

  if do_save then
    -- Save a pre-entry checkpoint, for example, when entering the Jest from Harrowdus
    if self:isCheckpointBeforeTransition(old_world_data, new_world_data, entry_type) then
      self:saveCheckpoint(self.currentWorldName, self.actorManager.player.position.x, self.actorManager.player.position.y)
--      G_playSound("BellMid", 1.2, 0.5)
    end

    self:saveGame(requires_temp_directory) -- In changeWorld
    self:clearParticleSave()
  end

  local reset_level = (entry_type == "reset")
  or (old_world_data ~= nil and self:isWorldResetOnLeaving(old_world_data))
  or (new_world_data and new_world_data.dungeonType == nil and old_world_data and old_world_data.dungeonType == "fixed" and old_world_data.resetIfFlagNotSet == nil)

  -- This means SAVE IT IN ITS CURRENT STATE
  -- This deletes level data when you go UP stairs in a dungeon!
  if reset_level then -- We do this because creating levels actually WRITES to the TriggerData, and removes the creature generation
    if old_world_data then
      self:clearParticleSave()
      fs.remove(SAVE_PATH .. "/" .. old_world_data.name .. ".png")
      fs.remove(SAVE_PATH .. "/" .. old_world_data.name .. "Triggers.csv")
      fs.remove(SAVE_PATH .. "/" .. old_world_data.name .. CREATURE_EXTENSION)
      self.triggerData:reloadTriggersForLevelFromSaveDirectory(old_world_data.name) -- Reload the triggers from the main working directory (to fix Thief Camp bug?)
    end
  end

  if new_world_data and not new_world_data.isZoom then
    playerStats.currentZoomRawWorldName = nil
  end -- What is the REAL name of this level so we can use it for triggers later on?

  if new_world_data.isTown and name ~= "Yarrow" then
    self:tutorial("towns")
    self.tutorialBox:delay(5)
  end

  self.activeCreatureGenerators = {}
  LogInfo("Begin: changeWorld")
  self.firstUpdateInNewWorld = true
  self.timeSincePlayerAction = 99999

  self.tileScreenManager:killAllLinks()
  self.commotions = {}
  self.particleManager:clear() -- Destroy all particles used by the screen
  self.actorManager:clear() -- Destroy all actors including the player

  self.currentWorldName = name
  LogInfo(">>>>> " .. (playerStats.currentZoomRawWorldName or "No raw world name"))

  self.currentWorldData = new_world_data

  if new_world_data.canReturn == false and old_world_name == gOverworldName then
    local dungeon = self:getDungeonRootNameFromFilename(name)
    if dungeon == "dungeon6" or dungeon == "dungeon7" then
      self:showDelayedAlertBox("The vast doors lock behind you.\nThere is no way back, now.", 350)
    else
      self:showDelayedAlertBox("The vast doors lock behind you as you enter.\nYou will have to find the {col1}Master Key{white} somewhere in this dungeon.", 580)
    end
  end

  if new_world_data.dungeonType then
    self:tutorial("dungeon_map")
  end

  -- Load the map data as held in the picture file
  local map_data_filename = SAVE_PATH .. "/" .. self.currentWorldName .. ".png"
  local is_on_the_fly_dungeon = dungeonData.getData(new_world_data.dungeonType) and not love.filesystem.getInfo(map_data_filename)

  if not is_on_the_fly_dungeon then
    self.mapDataImage = love.image.newImageData(map_data_filename)
    self.mapDataImageLastSavedData = self.mapDataImage:getString()
  end

  self.actorManager:setWorld(self.currentWorldName)
  self.map:setCurrentViewDistance(self:getPlayerViewDistance())
  self.map:setCurrentLightDistance(self:getLightDistance())

  local world_entry_point_name_to_look_for = "" .. old_world_name
  if entry_type == "leave_dungeon" then
    world_entry_point_name_to_look_for = tools.splitString(world_entry_point_name_to_look_for, "-")[1] .. "-01"
  end
--  print("DEBUG: Creating fresh player")
  local world_exit_name_to_look_for = "" .. name
  local dungeon_name_split          = tools.splitString(world_exit_name_to_look_for, "-")
  local dungeon_family              = dungeon_name_split[1]
  local level_number                = tonumber(dungeon_name_split[2]) or 0
  local exit_to_level_name          = dungeon_family .. "-" .. string.format("%02d", (level_number + 1)) -- LEVEL MAY NOT EXIST!

  if not worldData.getWorldDataWithName(exit_to_level_name) then
    exit_to_level_name = nil
  end

  --------------------------------------
  if new_world_data.dungeonType then
    if G_TEST_DUNGEONS then
     self:testDungeons()
    end
  end
  --------------------------------------
  -- If this is supposed to create a dungeon
  local generate_a_wang_dungeon = is_on_the_fly_dungeon and old_world_data
  if generate_a_wang_dungeon and not G_TEST_DUNGEONS then
    local dungeon_data = dungeonData.getData(new_world_data.dungeonType)

    local seed = nil -- Can force a seed
    local dungeon_entry_name = world_entry_point_name_to_look_for
    -- Generate some dungeon data for the 100 level dungeon
    if new_world_data.is100LevelDungeon then
      local depth = self:getDungeonDepthFromFilename(new_world_data.name) or 1
      dungeon_entry_name = dungeon_family .. "-" .. string.format("%02d", (depth-1)) -- LEVEL MAY NOT EXIST!

      if seed == nil then
        local run_count = self:getRunCount() or 0
        seed = depth * 777 + tools.createNumericCodeFromString(playerStats.name) + run_count * 666
      end

      dungeon_data = self:createEndlessDungeonData(depth, seed)
    end

    -- Done when you enter the dungeon from the overworld
    -- Also done when you go down a level in a relic dungeon
    if dungeon_data then
      love.filesystem.remove(map_data_filename)
      fs.remove(SAVE_PATH .. "/" .. self.currentWorldName .. "Triggers.csv" )
      fs.remove(SAVE_PATH .. "/" .. self.currentWorldName .. CREATURE_EXTENSION )
      self.triggerData:deleteAllTriggersOnLevel(self.currentWorldName) -- Clear the loaded trigger data just in case

      self:createChunkDungeonLevel(dungeon_data, dungeon_entry_name, exit_to_level_name, new_world_data.difficulty, seed)
    end
  end

  local player = self:createPlayerAfterExitingWorldWithName(world_entry_point_name_to_look_for, x, y)

  if tools.getLengthOfTable(player.hasBeenAttackedBy) > 0 then
    error("You are reporting being attacked by these creatures when you haven't")
  end

  LogInfo("DEBUG: Loading chunks to map")

  if not generate_a_wang_dungeon then
    self:loadNearbyChunksAndDumpToMap()
  end

  -- Ensure the player is not in some weird, non-navigable area
  if self.currentWorldName ~= gOverworldName then
    x, y = self:getSafeModifiedPositionForPlayer(self.actorManager.player.position.x, self.actorManager.player.position.y)
    if x and y then
      self.actorManager.player:forceToXY(x, y)
    end
  end


  -- Create fixed monsters
  if not generate_a_wang_dungeon then
    if not fs.exists(SAVE_PATH .. "/" .. self.currentWorldName .. CREATURE_EXTENSION) then
      LogInfo("DEBUG: creating creatures for a level's creatures.sav file: %s", name)
      self:createNonDormantMonstersFromTriggers(name)
    end
  end

--  print("Creating particles from triggers")
  self:createParticlesFromTriggers(name)

  self.map:setBrightnessToZero()
  self.forceFOVRecalculation = true
  self:clearTownAmber()

  --  self:postWorldLoadGeneration()
  if self.currentWorldName == gOverworldName then
    self:updatePlayerAreaName(true)
  elseif self.currentWorldName ~= "Zoom" then
    if self.currentWorldData.displayName then
      self:addText("Entering {col2}" .. self.currentWorldData.displayName .. "{white}.")
    end
  end

  self:updateColours()
  self:playMusicIfPossible()

  self.weather:forceDrawText()

  if self.currentWorldName == gOverworldName or self.currentWorldData.isTown then
    self.skillTree:updateMinCosts()
    if self:canAffordGifts() then
      local str = G_getGodsScreenGlyphString():upper()
      self:addText("You have enough {col1}Devotion{white} to gain a {col1}Gift{white}.\nVisit the {col1}Gods{white} menu to buy one (press {col1}" .. str .. "{white})!")
    end
  end

  if entry_type == "fall" then
    self.forgivenessPeriod = 30
  end

  -- Place the player on a fall position if necessary
  if new_world_data.dungeonType ~= nil and (entry_type == "fall" or entry_type == "rise") then
    local fall_positions = self.triggerData:findTriggersXYOnLevelWithAction(self.currentWorldName, "fallPosition")
    if fall_positions ~= nil and #fall_positions > 0 then
      G_PreRandomFunctionName = "changeWorld: shuffle fall positions"
      local xy = tools.getRandomArrayEntryUsingToolRandom(fall_positions)
      assert(xy, "Must not be nil")
      self.actorManager.player:forceToXY(xy[1], xy[2])
    end
  end

  -- Neaten the cells in the new map
  local process_cells = not G_DoNotNeatenCells and G_PlatformType ~= PLATFORM_TYPE.switch
  if process_cells then
    self.map:neatenAllCells() -- THIS PROCESS IS VERY EXPENSIVE IN DEBUG!
  end

  tools.log("End: changeWorld")

  if new_world_data.isFamiliar then
    self.map:revealAll()
  elseif new_world_data.resetMemory then
    self.map:clearRemembered()
  end

  -- Grabbing all Transform triggers
  local list = self.triggerData:getAllTriggersOnLevelWithActionName(name, "transform")
  for _, v in ipairs(list) do
    assert(v.data, "transform triggers need a property")
    assert(v.data, "transform triggers need tile name")
    if self.speechArea:isPropertyNonZero(v.data) then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(v.x, v.y, v.data2)
    end
  end

  self:removePreviouslyOpenedLocks(name)
  self:removePreviouslyPickedUpObjects(name)
  -- Fudge the save games of the player
  if self:isCheckpointAfterTransition(old_world_data, new_world_data, entry_type) and not self:isRoguelikeDungeon(old_world_data) then -- Stops us saving before and after the transition
    self:saveCheckpoint(name, self.actorManager.player.position.x, self.actorManager.player.position.y)
    self:writeSaveGameStartPosition(name, self.actorManager.player.position.x, self.actorManager.player.position.y, requires_temp_directory)
    if requires_temp_directory then
      G_copyFileRaw("game.sav", TEMP_PATH, SAVE_PATH)
      G_copyFileRaw("player.sav", TEMP_PATH, SAVE_PATH)
      G_copyFileRaw(FOLLOWER_EXTENSION, TEMP_PATH, SAVE_PATH)
      self:clearTempSave()
    end

--    G_playSound("BellMid", 0.5, 0.5)
  end

  self.map:recordAllSpikes()
  self.map:recordAllStatusTurretTiles()
  self.map:recordAllBellTiles()

  self:clearFish()

  if self:thingExistsHere("devotional_tear") then
    player:say("There is something special around here!")
    self:addText("{col1}You feel there is {white}something very special{col1} around here somewhere!")
    G_playSound("devotional_tear_here")
  end

  self:addTicksToWeather(0)
  self:updateWeatherEffects()
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:createBlankImageForWorld(name)
  local world_data = worldData.getWorldDataWithName(name)
  local canvas     = love.graphics.newCanvas(world_data.width or G_MapSize, world_data.height or G_MapSize) -- There are going to be 16 rows of 256 chars, 8 pix wide

  love.graphics.setCanvas(canvas)
  local is_amber = 0
  love.graphics.setColor(0 / G_Globals.tileIndicesStoredInRed, 0, 0, is_amber) --
  love.graphics.rectangle("fill", 0, 0, world_data.width or G_MapSize, world_data.height or G_MapSize)
  love.graphics.setCanvas()
  return canvas:newImageData()
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:repopulateVillage()
  local data = self.currentWorldData
  if data.isTown then
    self.villageSim:populate()
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:isWorldOutside()
  local data = self.currentWorldData
  return not (data.isTown or data.isZoom)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:isWorldDungeon()
  return self.currentWorldData.dungeonType ~= nil
end

--------------------------------------------------------
function G_stateGame:isInTown()
  local data = self.currentWorldData
  return data.isTown
end

--------------------------------------------------------
function G_stateGame:townHasLawAndOrder(town_name)
  local data = worldData.getWorldDataWithName(town_name)
  return data.hasLaw
end

--------------------------------------------------------
function G_stateGame:locationHasLawAndOrder()
  local data = worldData.getWorldDataWithName(self.currentWorldName)
  if not data then return false end
  return data.hasLaw
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:getWorldData()
  return worldData.data
end


----------------------------------------------------------------------------------------------------------------
function G_stateGame:createPlayerAfterExitingWorldWithName(old_world, x, y)
  local world_data = worldData.getWorldDataWithName(self.currentWorldName)
  LogInfo("Creating player on level: " .. self.currentWorldName .. " after exiting at XY: " .. (x or " ") .. ", " .. (y or " "))
  -- If starting the game from nothing

  if playerStats.currentZoomRawWorldName == "ship-on-shore" or playerStats.currentZoomRawWorldName == "ship-on-ship" then
    x, y = self.triggerData:findTriggerXYOnLevelWithAction(playerStats.currentZoomRawWorldName, "playerStart") -- Look for a level entry point with only one name
  elseif tools.isStringBlank(old_world) then
    LogInfo("Starting afresh")
    if x == nil and y == nil then
      x, y = self.triggerData:findTriggerXYOnLevelWithActionAndData(self.currentWorldName, "playerStart", "Yarrow") -- Look for a level entry point with only one name
    end
  elseif x == nil or y == nil then
    if old_world == gOverworldName then
      x, y = self.triggerData:findTriggerXYOnLevelWithActionAndData(self.currentWorldName, "playerStart", old_world) -- Look for a level entry point with only one name

      -- NEW CODE: If things start breaking, blame this! But don't remove it or you end up starting off in stupid locations in 'thief_camp'
      if x == nil or y == nil then
        x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "playerStart") -- Look for a level entry point with only one name
      end

      if x == nil or y == nil then
        x, y = self.triggerData:findTriggerXYOnLevelWithActionAndData(self.currentWorldName, "playerStart", old_world .. "/" .. self.currentWorldName) -- Look for a level entry point with a paired name
        if x == nil or y == nil then
          x = math.floor((world_data.width or G_MapSize) / 2)
          y = math.floor((world_data.height or G_MapSize) / 2)
        end
      end
    else
      local xy_array = self.triggerData:findTriggersXYOnLevelWithActionAndData(self.currentWorldName, "playerStart", old_world) -- Look for a level entry point with only one name
      if xy_array and #xy_array > 0 then
        x = xy_array[1][1]
        y = xy_array[1][2]
      end

      if x == nil then
        x = G_Globals.defaultZoomX
        y = G_Globals.defaultZoomY
      end -- Just give it SOME kind of value that isn't nil
    end
  elseif world_data.name == "Zoom" then
    if playerStats.isOverworldLocationAGeneratedRuin then
      y = world_data.maxY
    end
  end

  local player_type = "player"
  if self:isWorldOutside() then
    player_type = "player_outside"
  end

  ------------------------------------
  -- Create the actual player mode

  local player = self.actorManager:addActor(player_type, x, y)
  player:setStatsFromPlayerData(playerStats)

  ------------------------------------
  if not G_NoWeatherParticles then
    local level_data = worldData.getWorldDataWithName(playerStats.currentZoomRawWorldName)
    if level_data == nil then level_data = world_data end
    if level_data.allowRain then
      player:attachParticleWithNameAndAngle("rain", 90)
      player:attachParticleWithNameAndAngle("wind", 90)
    end
  end
  self:initCameraXY(player.position.x, player.position.y)

  return player
end

----------------------------
function G_stateGame:loadNearbyChunksAndDumpToMap()
  prof.timeSection("loadNearbyChunksAndDumpToMap", "1")

  prof.instrumentSectionStart("loadNearbyChunksAndDumpToMap")

  --  print("Begin: loadNearbyChunksAndDumpToMap")
  local world = worldData.getWorldDataWithName(self.currentWorldName)

  local cam_x = math.floor(G_Globals.cameraPosition.x)
  local cam_y = math.floor(G_Globals.cameraPosition.y)

  local chunk_x = math.floor(cam_x / G_ChunkSize)
  local chunk_y = math.floor(cam_y / G_ChunkSize)

  if G_DebugChunkMove then
    LogInfo("Frame: " .. G_Frame .. " Loading chunk based on camera: " .. cam_x .. ", " .. cam_y .. " Chunk: " .. chunk_x .. ", " .. chunk_y)
  end

  self.map:copyFromWorldDataImageToLocalMap(self.mapDataImage, cam_x, cam_y)

  -- Clean up the weird edge lines that get generated all the damned time
  if world.name == gOverworldName then
    local root = nil

    for y = 0, 3 * G_ChunkSize - 1 do
      do
        local x = 2 * G_ChunkSize - 1
        root = self.map:getRootAtMapXYZeroIndexed(x, y)
        if CCellData.isComplex[root] then
          self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, root)
        end
      end

      do
        local x = G_ChunkSize-1
        root = self.map:getRootAtMapXYZeroIndexed(x, y)
        if CCellData.isComplex[root] then
          self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, root)
        end
      end
    end

    for x = 0, 3 * G_ChunkSize - 1 do
      do
        local y = 2 * G_ChunkSize - 1
        root = self.map:getRootAtMapXYZeroIndexed(x, y)
        if CCellData.isComplex[root] then
          self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, root)
        end
      end

      do
        local y = G_ChunkSize-1
        root = self.map:getRootAtMapXYZeroIndexed(x, y)
        if CCellData.isComplex[root] then
          self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, root)
        end
      end
    end
  end

  -- End: Clean up the weird edge lines that get generated all the damned time

  self.map:updateNavigationMaps()
  self.map:clearVisibility() -- When loaded, the cells have the visibility from their former state
  self.forceFOVRecalculation = true

  self.doorsAndGates = self.map:getAllDoorsAndGates()
  self:createActiveTrapDictionary()

  self:initialiseAllDoorsAndGates()
  --  print("End: loadNearbyChunksAndDumpToMap")
  prof.timeSection("loadNearbyChunksAndDumpToMap")
  prof.instrumentSectionEnd("loadNearbyChunksAndDumpToMap")
end
----------------------------------------------
function G_stateGame:createActiveTrapDictionary()
  local traps = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "fnTrap")
  if traps == nil then return end
  self.activeTrapXYDictionary = {}

  for _, v in ipairs(traps) do
    self.activeTrapXYDictionary[v.x .. ":" .. v.y] = v
  end
end

----------------------------
-- Commotions
----------------------------
function G_stateGame:addCommotionXYSize(x, y, s, creator_id, text, text_life, force_text_visible, force_geometric_effect)
  local player = self.actorManager.player
  text_life = text_life or 24
  x = math.round(x)
  y = math.round(y)
  --  assert(creator_id ~= nil, "A Commotion must be provided with an originator ID number in some way.")
  local COMMOTION_TIME = 12 -- This is 12 because otherwise characters may well miss this event

  if self.currentWorldName == gOverworldName then return end -- No commotions in overworld

  local creator = nil
  if creator_id then
    creator = self.actorManager:getActorWithID(creator_id)
  end

  if creator_id == 0 then
    local dx = math.abs(x - player.position.x) -- Get the distance to it from the player
    local dy = math.abs(y - player.position.y)

    if dx == 0 and dy == 0 then -- This one is right here on the player!
      self.tileScreenManager:setCommotionRadius(math.max(self.tileScreenManager.commotionRadius, s))
    end
  end

  local c = { x = x, y = y, size = s, time = COMMOTION_TIME, creatorID = creator_id, text = text }
  table.insert(self.commotions, c) -- Add the commotion to the list NOW, so we can find the longest one and use that for display purposes

  -- Add 'clop clop' visual sounds
  if text and creator and (creator:getIsVisibleToPlayer() == false or force_text_visible) then
    if creator.ticksSinceMoveSoundTextGenerated >= G_Globals.ticksBetweenMoveSoundTextGeneration or force_text_visible then
      creator.ticksSinceMoveSoundTextGenerated = 0
      if not G_PlayerDeaf then
        self:addRisingTextToActorWithID(creator_id, text, colourList[WHITE], 0, 0, text_life, "")
      end
    end
  end

  if force_geometric_effect then
    local use_rgb_not_colour_index = true
    if not G_PlayerDeaf then
      local comm = self.tileScreenManager:addGeometricEffect("commotion_dotted", x, y, 0.8 + s * 2, G_SecondaryColour, use_rgb_not_colour_index)
    end
  end
end

----------------------------
function G_stateGame:processAllCommotions(t)
  for i = #self.commotions, 1, -1 do
    local com = self.commotions[i]
    com.time = com.time - 1
    if com.time <= 0 then
      table.remove(self.commotions, i)
    end
  end
end

----------------------------
function G_stateGame:processTrackableAnimal(animal, t)
  if not self:isWorldOutside() then return end

  local is_special = animal.anchorPosition ~= nil

  assert(animal, "Must pass in an animal!")
  assert(type(animal) == 'table', "Animal data is not a table!")

  local player_pos = self.actorManager.player.position
  if animal.position.x == player_pos.x and animal.position.y == player_pos.y then return end

  if animal.cooldown > 0 then
    animal.cooldown = math.max(animal.cooldown - t, 0)
    if animal.cooldown <= 0 then
      if not self:repositionTrackableAnimal(animal) then
        animal.cooldown = 50 -- An arbitrary extra wait
      end
    end
    return
  end

  local player = self.actorManager.player
  animal.waitTimeBetweenMoves = animal.waitTimeBetweenMoves - 1

  if animal.waitTimeBetweenMoves <= 0 then
    animal.waitTimeBetweenMoves = G_Globals.foodAnimalWaitTimeBetweenMoves
    G_PreRandomFunctionName = "processTrackableAnimal: choose direction"

    if tools.random(100) > 90 then
      local dist = math.max(math.abs(animal.position.x - player.position.x), math.abs(animal.position.y - player.position.y))
      if self.actorManager.player and not self.actorManager.player.isSailing and dist < 2 then
        self:addRisingTextToActorWithID(player.ID, "Prey escaped!", colourList[ORANGE], nil, nil, nil, "")
        self:delayTrackableAnimalReappearance(animal)
        return
      end
    end

    local index = tools.random(4)
    for i = 1, 4 do
      local dir = index + i
      if dir > 4 then
        dir = dir - 4
      end

      local dir_xy = tools.aroundNESW[dir]
      local new_x = animal.position.x + dir_xy[1]
      local new_y = animal.position.y + dir_xy[2]

      local root = self.map:getRootAtWorldXYZeroIndexed(new_x, new_y)
      if CCellData.isHuntingTerrain[root] then
        animal.position.x = new_x
        animal.position.y = new_y
        self:reportAnimalMove(animal)
        break
      end
    end
  end

  -- If the quarry has gone out of range, consider it gone and choose another position
  local dist = self:getAnimalProximity(animal, player.position.x, player.position.y)

  local range = G_Globals.maxFoodAnimalRange -- Done this way rather than in setup so we don't invalidate any save games
  if is_special then range = 4 end
  if dist > range then
    self:delayTrackableAnimalReappearance(animal)
  end
end

----------------------------
function G_stateGame:repositionTrackableAnimal(animal)
  local player = self.actorManager.player
  local dist = math.max(math.abs(animal.position.x - player.position.x), math.abs(animal.position.y - player.position.y))

--  if self.actorManager.player and not self.actorManager.player.isSailing and dist < 2 then
--    self:addRisingTextToActorWithID(player.ID, "Prey lost!", colourList[RED], nil, nil, nil, "")
--  end

  local is_special = animal.anchorPosition ~= nil
  G_PreRandomFunctionName = "repositionTrackableAnimal: choose new location"

  local anchor_x = player.position.x
  local anchor_y = player.position.y

  if animal.anchorPosition then
    anchor_x = animal.anchorPosition.x
    anchor_y = animal.anchorPosition.y
  end

  local potential = {}

  local range = G_Globals.maxFoodAnimalRange
  if is_special then range = 4 end

  for y_off = -range, range do
    for x_off = -range, range do
      local x = anchor_x + x_off
      local y = anchor_y + y_off
      local root = self.map:getRootAtWorldXYZeroIndexed(x, y)
      if root then
        if CCellData.isHuntingTerrain[root] then
          potential[#potential + 1] = { x, y }
        end
      end
    end
  end

  if #potential > 0 then
    local pos_xy = tools.getRandomArrayEntryUsingToolRandom(potential)
    assert(pos_xy, "Cannot be nil")

    local limit = 10
    local tiles = self.map:getLocalWalkableCellArrayWithLimiterAtWorldXY(pos_xy[1], pos_xy[2], limit) -- REQUIRE 10 walkable cells for this thing to be present

    if not is_special and #tiles < limit then
      return false
    end

    animal.position.x = pos_xy[1]
    animal.position.y = pos_xy[2]
  end

  local root = self.map:getRootAtWorldXYZeroIndexed(animal.position.x, animal.position.y)
  if not root or not CCellData.isHuntingTerrain[root] then
    return false
  end

  return true
end

----------------------------
function G_stateGame:reportAnimalMove(animal)
  local is_sleathen = animal.anchorPosition ~= nil

  if not is_sleathen then return end
  local player = self.actorManager.player
  local vec = animal.position - self.actorManager.player.position
  local dist = math.floor(vec:magnitude())
  local max_dist = 8
  if dist >= 1 and dist < 8 then
    local shake = 1 - (dist / (max_dist - 1))
    G_startScreenShakeTimeAndPower(0.5, shake * 20)
    G_playSFXRSound("huge_creature_moves", shake)
    local ang = vec:angle()
    while ang < 0 do ang = ang + 360 end
    local text = tools.getTextDirection8FromAngle(ang)
    self:addRisingTextToActorWithID(player.ID, "Something is " .. text .. "!", colourList[RED], nil, nil, nil, nil)
  end
end

----------------------------
function G_stateGame:delayTrackableAnimalReappearance(animal)
  animal.position.x = 0 -- An 'out of the region' position
  animal.position.y = 0

  G_PreRandomFunctionName = "delayTrackableAnimalReappearance"
  animal.cooldown = G_Globals.timeBetweenFoodAnimalAppearances + tools.random(G_Globals.timeBetweenFoodAnimalAppearances)
end

----------------------------
function G_stateGame:processHunger(t)
  local player = self.actorManager.player
  -- Comment this line out if you want food to go down even when you're in cooldown
  --  if playerStats.currentAttributes.timeSinceLastInjured >= 0 then return end

  local food_loss = t * G_Globals.foodLossPerTick
  local health_gain = G_Globals.healFractionPerTick * playerStats.currentAttributes.maxHealth * t
  if G_FoodAltersMaxHealthRegain then
    food_loss = food_loss / 40
    --    health_gain = health_gain / 2
  end

  if G_PoiseShieldsHealth then
    food_loss   = food_loss / 100
    health_gain = health_gain / 2
  end

  if playerStats.foodTickPause and playerStats.foodTickPause > 0 then
    playerStats.foodTickPause = playerStats.foodTickPause - 1
  else
    self:alterFood( -food_loss)
  end

  -- Unexplored-style: food heals you over time
  if G_FoodMeansHealing then
    if playerStats.food > 0 then
      if playerStats.currentAttributes.timeSinceLastInjured >= G_Globals.healthRegainCooldown then
        local heal_amount = G_Globals.healFractionPerTick * playerStats.currentAttributes.maxHealth * t
        player:alterHealthAndDieIfAppropriate(heal_amount)
      end
    end
  end

  -- Halo style: food alters the max level your health regenerates to
  if G_FoodAltersMaxHealthRegain then
    if playerStats.currentAttributes.timeSinceLastInjured >= G_Globals.healthRegainCooldown then
      local frac       = playerStats.food / playerStats.maxFood
      local max_health = math.ceil(player.maxHealth * frac)
      if player.health < max_health then
        local heal_amount = health_gain
        player:alterHealthAndDieIfAppropriate(heal_amount, nil, max_health)
      end
    end
  end

  -- Reduce health while it exceeds the minimum value
  if G_StarvingAffectsMaxHealth then
    if playerStats.food == 0 then
      local max_health_fraction_while_starving = G_Globals.fractionOfMaxHealthRetainedWhenStarving
      local max_health                         = math.ceil(player.maxHealth * max_health_fraction_while_starving)
      if player.health > max_health then
        player:setHealth(player.health - G_Globals.starvingHealthLossAmount * t * player.maxHealth)
      end
    end
  end

  local has_wolf_boon = self:isDedicatedToGod("greatForestWolf") and not self:hasKilledGods()
  local poise_cooldown_time = G_Globals.poiseRegainCooldown

--  if has_wolf_boon then
--    poise_cooldown_time = math.ceil(poise_cooldown_time / 2)
--  end

  -- Increase poise if enough time has passed since your last injury
  if not G_StarvingAffectsPoise or playerStats.food > 0 then
    if G_PoiseShieldsHealth then
      if playerStats.currentAttributes.timeSinceLastInjured >= poise_cooldown_time then
        if not G_FoodAffectsPoise or playerStats.food > 0 then
          local food_frac = playerStats.food / playerStats.maxFood
          if not G_EngagementStopsPoiseRecharge or not player.isNextToEnemy or has_wolf_boon then
            if player.poise < player.maxPoise then
              local old_poise = player.poise
              local poise_gain = G_Globals.poiseFractionPerTick * food_frac * self.actorManager.player.maxPoise * t

              if player.isNextToEnemy and has_wolf_boon then
                poise_gain = math.floor(poise_gain * G_Globals.wolfPoiseRegenWhileEngagedFraction)
              end

              if self.particleManager:getParticleOfTypeNearXYWithRange("hallowed", player.position.x, player.position.y, 0.5) then
                poise_gain = poise_gain * G_Globals.hallowedPoiseGainMultiplier
              end

              if poise_gain and food_loss > 0 then
                self:alterFood( -food_loss) -- Lose more food while poise is increasing
              end

--              if has_wolf_boon and player.isNextToEnemy then
--                poise_gain = math.ceil(poise_gain / 2)
--              end

              player:alterPoise(poise_gain)
              local sound_interval = 10
              if math.floor(old_poise / sound_interval) ~= math.floor(self.actorManager.player.poise / sound_interval) then
                G_playSound("poise_rise", 0.1 + 0.2 * self.actorManager.player.poise / self.actorManager.player.maxPoise, 0.2)
              end
            end
          end
        end
      end
    end
  end

  -- If health is lower than this amount, increase it
  if G_HealthBarHasLowestLimit then
    if playerStats.currentAttributes.timeSinceLastInjured >= G_Globals.healthRegainCooldown then
      local frac       = self:getPlayerRegenFraction()
      local max_health = math.ceil(self.actorManager.player.maxHealth * frac)

      if self.actorManager.player.health < max_health then
        local heal_amount = health_gain
        self.actorManager.player:alterHealthAndDieIfAppropriate(heal_amount, nil, max_health)
      end

      if G_FoodCapCurrentHealthToMaxHealth then
        if self.actorManager.player.health > max_health then
          self.actorManager.player:setHealth(max_health)
        end
      end
    end
  end
end

----------------------------
function G_stateGame:getPlayerRegenFraction()
  return .5 + .5 * (playerStats.food / playerStats.maxFood)
  --  return math.min(1, gGlobals.baseHealthRegenerationFraction + (gGlobals.healthRegenerationPerEndurance * playerStats.endurance/5))
end

----------------------------
function G_stateGame:processAmberbane(t)
  local player = self.actorManager.player
  if true then -- player.lampInventoryID ~= 0 then
    local old_amberbane = playerStats.amberbane

    -- Don't burn amberbane if on a ship
    if not (self:isWorldOutside() and player.isSailing) then
      playerStats.amberbane = playerStats.amberbane - t * G_Globals.amberbaneLossPerTick
    end

    if playerStats.amberbane < 0 then
      playerStats.amberbane = 0
    end

    if old_amberbane > 0 and playerStats.amberbane == 0 then
      self:addRisingTextToActorWithID(player.ID, "Refill Ward!", colourList[WHITE], nil, nil, nil, nil)
      G_playSFXRSound("madness")
      self:addText("Your ward sputters as the last of the Amberbane Oil burns off. You are now {col1}vulnerable to {col1}Amber{col1}!")
    end
  end

  if playerStats.amberbane > 0 then
    self.speechArea.properties["lampOn"] = 1
  else
    self.speechArea.properties["lampOn"] = nil
  end
end

----------------------------
function G_stateGame:isAmberbaneInEffect()
  if self:isWorldOutside() and self.actorManager.player.isSailing then return true end
  if not self.actorManager.player then return false end
  return self.actorManager.player.lampInventoryID ~= 0 and playerStats.amberbane > 0
end

----------------------------
function G_stateGame:clearTownAmber()
  if self.currentWorldData.isOverworld then
    for _, v in ipairs(worldData.data) do
      if v.isTown and v.x and v.y then
        self.map:clearAmberAtWorldXYRange(v.x, v.y, 1)
      end
    end
  end
end

----------------------------
function G_stateGame:getCurrentAmberbane()
  return playerStats.amberbane
end

----------------------------
function G_stateGame:getMaxAmberbane()
  return playerStats.maxAmberbane
end

----------------------------
-- Doors
----------------------------
function G_stateGame:removeDoorOrGateAtXY(x, y)
  for i = #self.doorsAndGates, 1, -1 do
    local v = self.doorsAndGates[i]
    if (v.x-1) == x and (v.y-1) == y then -- The data held in this array is a CELL, which starts at 0, 0, hence the -1 elements
      table.remove(self.doorsAndGates, i)
    end
  end
end

----------------------------
function G_stateGame:initialiseAllDoorsAndGates()
  for _, cell in ipairs(self.doorsAndGates) do
    if cell.typeIndex == CCellData.nameToIndexDictionary["doorOpen"] or cell.typeIndex == CCellData.nameToIndexDictionary["gateOpen"] then
      cell.doorAndGateOpenTime = G_Globals.doorOrGateOpenTicks -- Add a timer for every open door
    else
      cell.doorAndGateOpenTime = 0
    end
  end
end

----------------------------
-- Count down an unoccluded door, and close it if we reach zero
function G_stateGame:processAllDoorAndGateTicks(t, is_dungeon)
  prof.instrumentSectionStart("processAllDoorAndGateTicks")
  for _, cell in ipairs(self.doorsAndGates) do
    self:processSingleDoorAndGateTick(cell, t, is_dungeon)
  end
  prof.instrumentSectionEnd("processAllDoorAndGateTicks")
end

----------------------------
-- Count down an unoccluded door, and close it if we reach zero
function G_stateGame:processSingleDoorAndGateTick(door_cell, t, is_dungeon)
  -- Don't close an occluded door
  if self.actorManager:getCreatureAtMapXY(door_cell.x - 1, door_cell.y - 1) then
    door_cell.doorAndGateOpenTime = G_Globals.doorOrGateOpenTicks
    return
  end

  local root = self.map:getRootAtMapXYZeroIndexed(door_cell.x - 1, door_cell.y - 1)

  if root == "doorBroken" or root == "gateBroken" then
    door_cell.doorAndGateOpenTime = G_Globals.doorOrGateOpenTicks
    return
  end

  -- Doors that have JUST been shut count UP toward zero
  if door_cell.doorAndGateOpenTime < 0 then
    door_cell.doorAndGateOpenTime = door_cell.doorAndGateOpenTime + t
    if door_cell.doorAndGateOpenTime > 0 then
      door_cell.doorAndGateOpenTime = 0
    end
  elseif not is_dungeon then -- Doors that have been opened count DOWN toward zero
    door_cell.doorAndGateOpenTime = door_cell.doorAndGateOpenTime - t
    if door_cell.doorAndGateOpenTime <= 0 then
      door_cell.doorAndGateOpenTime = 0
      if door_cell.typeIndex == CCellData.nameToIndexDictionary["doorOpen"] then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(door_cell.x - 1, door_cell.y - 1, "doorClosed")
      elseif door_cell.typeIndex == CCellData.nameToIndexDictionary["gateOpen"] then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(door_cell.x - 1, door_cell.y - 1, "gateClosed")
      end
    end
  end
end

----------------------------
-- End doors
----------------------------
function G_stateGame:addGameBlockingFrames(f)
  if f <= 0 then return end

  self.blockingFrames = self.blockingFrames + f
  if self.blockingFrames > 0 then
    self.isAnimationBlocking = true
  end
end

----------------------------
function G_stateGame:updateGameBlockingFrames()
  self.isAnimationBlocking = false

  if self.blockingFrames > 0 then
    self.blockingFrames = math.max(0, self.blockingFrames - 1)

    --    if self.blockingFrames == 0 then
    --      print("Finished blocking frames")
    --    end
  end

  if self.blockingFrames > 0 then
    self.isAnimationBlocking = true
  end
end

----------------------------
----------------------------
function G_stateGame:updateIsRunning()
  if self.runningTime > 0 then
    self.runningTime = math.max(0, self.runningTime - 1)
  end

  self.isRunning = self.runningTime > 0
end

----------------------------
function G_stateGame:addRunningTime(t)
  --  print("Added running time: " .. t .. " at " .. gFrame)
  self.runningTime = self.runningTime + t
  self.isRunning = true
end

----------------------------
-- Old test: no longer used
function G_stateGame:addDiscreteTurns(t)
  --  self.discreteTurns = self.discreteTurns + 1
  if self.discreteTurns >= 2 then self.discreteTurns = 0 end
end

----------------------------
function G_stateGame:addPlayerTurns(t)
  self.playerTurns = self.playerTurns + 1
  self.tutorialBox:tickDownMoves()
end

----------------------------
local acc = 0
local doneAllDungeons = false
function G_stateGame:update(dt)

  if G_EnableInstrumentation then
    self.update = prof.instrumentFunc("stateGame.update")
  end

--  if self.killAllDungeons == nil then self.killAllDungeons = {} end

  self.slowTextDrawer:update(dt)
  animalCrossing.update(dt)
  gFireworks.update(dt)

--  G_stateGame.UICategories = { "Character", "Inventory", "Notes", "Map", "Options" }

--  if self.speechArea:isPropertyNonZero("gods_panel_available") and not self:hasKilledGods() then
    G_stateGame.UICategories = { "Character", "Inventory", "Gods", "Notes", "Map", "Options" }
--  end

  -- Uncomment if players complain of frame-issues
  dt = math.min(dt, FIXED_UPDATE_TIME) -- Stop the weird runaway effect that occurs if the first frames take too long

  if self:updateQuitting() then return end

  if self.whiteFlashFraction > 0 then
    self.whiteFlashFraction = self.whiteFlashFraction - 4 * dt
    math.clamp(self.whiteFlashFraction)
  end

--  if not G_NoDungeons and not self.isGameOver then
--    local old_creating_dungeon = self.creatingDungeon
--    local old_dungeon_root_name = nil
--    local new_dungeon_root_name = nil

--    if self.creatingDungeon then
--      old_dungeon_root_name = self:getDungeonRootNameFromFilename(old_creating_dungeon)
--    end

    -- This creates a single dungeon level at a time so we get some kind of feedback
--    if not doneAllDungeons then
--      self.creatingDungeon = self:createAllMissingDungeonsAndReturnDungeonName()
--    end

--    if self.creatingDungeon then -- If we're still creating dungeons (because some are missing)
--      new_dungeon_root_name = self:getDungeonRootNameFromFilename(self.creatingDungeon)
--    else
--        doneAllDungeons = true
--    end

    -- Have we finished dealing with one dungeon root name, then? If so, remove it from the kill list
--    if old_dungeon_root_name and old_dungeon_root_name ~= new_dungeon_root_name then -- Have we changed dungeon?
--      self.killAllDungeons[old_dungeon_root_name] = false
--      fs.write(G_DungeonKillFilename, serialize(self.killAllDungeons))
--    end

--    if self.creatingDungeon then
--      return
--    end
--  end

  if self.firstUpdate then
    -- NOTE: Uncomment this to emulate a 'slow start'
    -- love.timer.sleep(2.0)

--    self:createDungeonKillFile(false) -- Blank the kill file. If we got here, all the dungeons exist

    -- If recording inputs then store the state of the game at the point where we're starting to play
    -- We do this HERE rather than in the 'load' section because the dungeons may not have been generated yet.
    if G_Keyboard.recordInputs then
      self:copyDataDirectoryToKeyLogDirectories()
      G_Keyboard.record()
    end
    self.firstUpdate = false
  end

  if G_NoUpdate then return end
  self:updateGoodAndBadColours()

  local start = love.timer.getTime()

  self.confirmBox:update(dt)
  self.textInputBox:update(dt)
  self.numberInputBox:update(dt)
  self.multiChoiceBox:update(dt)
  if self.victoryTime == 0 then --and self.badEndingSequenceTime == 0 and self.goodEndingSequenceTime == 0 and self.finalSequenceTime == 0 then
    self.alertBox:update(dt)
  end

  if not self.alertBox.isOpen then
    self.tutorialBox:update(dt)
  end
  self.inventoryPanel:update(dt)
  self.skillTree:update(dt)
  self.characterPanel:update(dt)
  self.notePanel:update(dt)
  self.sellPanel:update(dt)
  self.buyPanel:update(dt)
  self.textBoxStack:update(dt)
  self.speechArea:update(dt)

  local turns_taken = 0

  self.tileScreenManager:updateGeometricEffects(dt)
  self.tileScreenManager:updateLinks(dt)
  self.timeSinceLastAction = self.timeSinceLastAction + dt
  acc = acc + dt
  local num_fixed_frames = acc / FIXED_UPDATE_TIME
  local num_fixed_frames_int = math.floor(num_fixed_frames)
  acc = math.max(acc - (num_fixed_frames_int * FIXED_UPDATE_TIME), 0)

  -- Cap the maximum number of fixed updates per update.
  -- Too high, and on a slow machine the game will appear to lock up.
  -- Too low, and a slow machine will run into 'treacle', rathar than skipping draws to update.
  -- 3 or 4 should be about right.
  num_fixed_frames_int = math.min(num_fixed_frames_int, 3)

  -- NOTE: Uncomment this to emulate a 'slow update'
  -- love.timer.sleep(1.0/20.0)

  while num_fixed_frames_int > 0 do
    num_fixed_frames_int = num_fixed_frames_int - 1
    turns_taken = turns_taken + 1
    G_FixedFrame = G_FixedFrame + 1

    G_Keyboard.fixedUpdate()
    G_Input.fixedUpdate()

    G_VirtualKeyboard.fixedUpdate(self.tutorialBox.isOpen or self.alertBox.isOpen)

    -- I got rid of PAUSE
--[[    if false then -- G_Keyboard.isKeyPressed(G_Globals.keyPause) then
      if not self.textInputBox.isOpen and not self.numberInputBox.isOpen and not self.speechArea.isOpen and not G_Console.isOn then
        self.paused = not self.paused
        if self.paused then self:addText("Paused.") else self:addText("Unpaused.") end
      end
    end]]

    if not self.paused then
      self:fixedUpdate()
    end

    if self.saveMessageFraction > 0 then
      self.saveMessageFraction = self.saveMessageFraction - 0.5 * FIXED_UPDATE_TIME
      math.clamp(self.saveMessageFraction)
    end

    if self.checkpointMessageFraction > 0 then
      self.checkpointMessageFraction = self.checkpointMessageFraction - 0.5 * FIXED_UPDATE_TIME
      math.clamp(self.checkpointMessageFraction)
    end

    self:cleanupPlayerTargets()
  end

  --  print("Turns taken this frame:" .. turns_taken)

  self.fixedUpdateTime = (self.fixedUpdateTime * 0.9) + (love.timer.getTime() - start) * 0.1
end

----------------------------
function G_stateGame:isFreeToUpdateGameVisuals()
  if self.paused then return false end
  local player = self.actorManager.player
  if self:isMenuOfSomeSortOpen() and player and player.moveFraction == 1 then return false end -- Stop all processing if the player has come to rest and a menu is open
  return true
end

----------------------------
function G_stateGame:isUIBlockingPlayerMovement()
  if self.showCharacterPanel then return true end
  if self.alertBox.isOpen then return true end
  if self.confirmBox.isOpen then return true end
  if self.textInputBox.isOpen then return true end
  if self.numberInputBox.isOpen then return true end
  if self.multiChoiceBox.isOpen then return true end
  if self.sellPanel.isOpen then return true end
  if self.buyPanel.isOpen then return true end
  if self.speechArea.isOpen then return true end
  if self.isTopMenuOpen then return true end
  if self.inventoryPanel.isOpen then return true end
  if self.notePanel.isOpen then return true end
  if self.skillTree.isOpen then return true end
  if self.isMapOpen then return true end
  if self.isTotalTextStackOn then return true end
  if VirtualKeyboard.isOpen() then return true end
  return false
end

----------------------------
-- Update what is on disk with what is currently in memory
function G_stateGame:storeCurrentOverworldMapChunksToDisk()
  prof.instrumentSectionStart("storeCurrentOverworldMapChunksToDisk")
  local player = self.actorManager.player
  if not player then return end
  local old_camera_x = G_Globals.cameraPosition.x
  local old_camera_y = G_Globals.cameraPosition.y
  local px, py = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:rememberLitVisibleCells(px, py)
  self.map:copyMapChunksToImage(self.mapDataImage, old_camera_x, old_camera_y)
  self.overworldMapImageData = tools.deepcopy(self.mapDataImage)
  prof.instrumentSectionEnd("storeCurrentOverworldMapChunksToDisk")
end

------------------------------------
function G_stateGame:toggleMap()
  self.listOfMapZoomPoints = nil
  self.dungeonMapImage = nil
  self:setIsMapOpen(not self.isMapOpen)

  self.mapHilightedData = nil -- Make sure you start back at the beginning again

  if self.isMapOpen then
    self.massiveMapImage = nil -- Kill the existing idea of what the map looks like
    self:updateSavedOverworldMapIfNecessary()

    self.mapCenterOffsetX = 0
    self.mapCenterOffsetY = 0
    self.idealMapCenterOffsetX = 0
    self.idealMapCenterOffsetY = 0
    self.dungeonMapOffsetX = 0
    self.dungeonMapOffsetY = 0

    if self.currentWorldName == gOverworldName then
      playerStats.overworldPositionXY.x = self.actorManager.player.position.x
      playerStats.overworldPositionXY.y = self.actorManager.player.position.y

      self.mapCenterX = playerStats.overworldPositionXY.x
      self.mapCenterY = playerStats.overworldPositionXY.y

      -- Update the game's saved map with what is currently in memory
      self:storeCurrentOverworldMapChunksToDisk()
    elseif playerStats.overworldPositionXY.x == 0 and self.currentWorldData.x then
      playerStats.overworldPositionXY.x = self.currentWorldData.x
      playerStats.overworldPositionXY.y = self.currentWorldData.y
    end

    G_playSound("page_open") -- Opening the map
  else -- isMapOpen == false
    playerStats.newMapLocations = {}
    G_playSound("page_close")
  end
  self:stopShowingUICategories()
  self:setIsInventoryPanelOpen(false)
  self:setIsSkillTreeOpen(false)
  self:setIsNotePanelOpen(false)
end

----------------------------
function G_stateGame:canToggleLeftHandUI()
  return not self.inventoryPanel.isOpen and not self.isMapOpen and not self.skillTree.isOpen and not self.notePanel.isOpen
end
----------------------------
function G_stateGame:getUIInput()
  if self.tutorialBox.isOpen then
    self.tutorialBox:processKeyPresses();
  end -- No 'return' as we generally don't want tutorial boxes blocking input

  if self.showCharacterPanel then
    self.characterPanel:processKeyPresses()
    return true
  end
  if self.alertBox.isOpen then
    self.alertBox:processKeyPresses()
    return true
  end
  if self.confirmBox.isOpen then
    self.confirmBox:processKeyPresses()
    return true
  end
  if self.textInputBox.isOpen then
    self.textInputBox:processKeyPresses()
    return true
  end
  if self.numberInputBox.isOpen then
    self.numberInputBox:processKeyPresses()
    return true
  end
  if self.multiChoiceBox.isOpen then
    self.multiChoiceBox:processKeyPresses()
    return true
  end
  if self.sellPanel.isOpen then
    self.sellPanel:processKeyPresses()
    return true
  end
  if self.buyPanel.isOpen then
    self.buyPanel:processKeyPresses()
    return true
  end
  if self.speechArea.isOpen then
    self.speechArea:processKeyPresses()
    return true
  end
  if self.isTotalTextStackOn then
    self:processTotalTextStackKeyPresses()
    return true
  end

  -- A TRUE return value from these exits, but a FALSE allows us to continue with common actions like switching N/S/I screens using keyboard shortcuts
  if self.isTopMenuOpen then
    if self:processUICategoryKeys() then
      return true
    end
  end
  if self.inventoryPanel.isOpen then if self.inventoryPanel:processKeyPresses() then return true end end
  if self.notePanel.isOpen      then if self.notePanel:processKeyPresses()      then return true end end
  if self.skillTree.isOpen      then if self.skillTree:processKeyPresses()      then return true end end

  if G_Input.isPressed(IM_INPUT.toggle_gui) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", "toggleUI", 1)  then
    if self:canToggleLeftHandUI() then
      if G_Options.isLeftHandUIOpen then
        G_playSound("page_close")
      else
        G_playSound("page_open")
      end

      G_MouseHandler.eatClick(1)
      self:console_toggle_ui()
    end
  end

  if G_Input.isPressed(IM_INPUT.ranged) then
    if self.isTargetingLocation then
      self:stopTargetingLocation()
      self:addText("Canceled targeting.")
      G_playSound("button_click_80_percent")

      return true
    end

    if self.isTargetingDirection then
      self:stopTargetingDirection()
      self:addText("Canceled targeting.")
      G_playSound("button_click_80_percent")

      return true
    end
  end

  -- Allow pretty much any input to close the Help screen
  if self.isShowingHelp 
  and   (G_Input.isPressed(IM_INPUT.cancel) 
      or G_Input.isPressed(IM_INPUT.confirm) 
      or G_Input.isPressed(IM_INPUT.character) 
      or G_Input.isPressed(IM_INPUT.gods) 
      or G_Input.isPressed(IM_INPUT.inventory) 
      or G_Input.isPressed(IM_INPUT.notes) 
      or G_Input.isPressed(IM_INPUT.wait) 
      or G_Input.isPressed(IM_INPUT.map)
      or G_Input.isPressed(IM_INPUT.toggle_gui)
      or G_Input.isPressed(IM_INPUT.options)
      or G_Keyboard.isKeyPressed("escape") 
      or G_MouseHandler.getClick(2) 
      or G_MouseHandler.getClick(1)) then
    self.isShowingHelp = false
    G_playSound("page_close")
    return true
  end

  if G_Input.isPressed(IM_INPUT.cancel) or G_Keyboard.isKeyPressed("escape") or G_MouseHandler.getClick(2) then

    local right_clicked = G_MouseHandler.getClick(2)
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(2)

    if self.isTargetingLocation then
      self:stopTargetingLocation()
      self:addText("Canceled targeting.")
      G_playSound("button_click_80_percent")

      return true
    end

    if self.isTargetingDirection then
      self:stopTargetingDirection()
      self:addText("Canceled targeting.")
      G_playSound("button_click_80_percent")

      return true
    end

    if self.isMapOpen then
      self:setIsMapOpen(false)
      G_playSound("page_close")
      return true
    end

    if self.skillTree.isOpen then
      self:setIsSkillTreeOpen(false)
      G_playSound("page_close")
      return true
    elseif self.notePanel.isOpen then
      self:setIsNotePanelOpen(false)
      G_playSound("page_close")
      return true
    elseif right_clicked then
      self:toggleIsTopMenuOpen()
      G_playSound("button_click_120_percent")
      return true
    end
  end

  if G_Input.isPressed(IM_INPUT.toggle_top_menu) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", "esc", 1) then
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(2)
    self:stopTargetingLocation()
    self:stopTargetingDirection()
    self:setIsMapOpen(false)
    self:setIsSkillTreeOpen(false)
    self:setIsNotePanelOpen(false)

    self.isShowingHelp = false

    self:toggleIsTopMenuOpen()
    G_playSound("button_click_120_percent")
    return true
  end

  if not self.speechArea.isOpen and not self.isVictorious and not self.isSleeping and not self.isOnFerry then
    if (G_Input.isPressed(IM_INPUT.text) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyTotalTextStack, 1)) and not self.showCharacterPanel then
      if not self.characterPanel.isOpen then
        self.isTotalTextStackOn = not self.isTotalTextStackOn
        if self.isTotalTextStackOn then
          self:updateTotalTextStack()
          self.maxTotalTextStackCursorPosition = #self.totalTextStack - self.totalTextBoxStack:getMaxLinesDisplayed() + 1
          G_MouseHandler.addRegionLabel("TotalTextStack")
          local scrollbar_x        = G_Globals.totalTextBoxStackX + G_Globals.totalTextBoxStackWidth - G_Globals.scrollBarWidth - 6
          local scrollbar_top      = G_Globals.totalTextBoxStackY + 2 + G_CategoryDisplayBarHeight

          local total_lines        = #self.totalTextStack
          local window_lines       = self.totalTextBoxStack:getMaxLinesDisplayed() - 1
          self.scrollbar = scrollbar_manager.new("TotalTextStack", "scrollbar", scrollbar_x, scrollbar_top,  G_Globals.scrollBarWidth,  G_Globals.totalTextBoxStackHeight - 5 - G_CategoryDisplayBarHeight, total_lines, window_lines, "vertical")
        else
          G_MouseHandler.removeRegionWithLabel("TotalTextStack")
          self.scrollbar = nil
        end
        self.totalTextStackCursor = 0
        self:updateTotalTextStack()
        G_playSound("page_open") -- Total text stack opening
        return true
      end
    elseif G_Input.isPressed(IM_INPUT.map) then
      self:toggleMap()
      return true
    end

    if G_Input.isPressed(IM_INPUT.help) then
      self.dungeonMapImage = nil
      self.isShowingHelp = not self.isShowingHelp

      if self.isShowingHelp then
        G_playSound("page_open")
      else
        G_playSound("page_close")
      end
      self:setIsMapOpen(false)
      self:stopShowingUICategories()
      self:setIsInventoryPanelOpen(false)
      self:setIsSkillTreeOpen(false)
      self:setIsNotePanelOpen(false)
      return true
    end

    if G_Input.isPressed(IM_INPUT.gods) then
      if not self:hasKilledGods() then
        self:openGodsPanel()
      else
        G_playSFXRSound("error")
        self:openAlertBox("The {col1}Gods{white} screen is not available at this time.")
      end
      return true
    end

    if G_Input.isPressed(IM_INPUT.inventory) then
      self:setIsMapOpen(false)
      self:stopShowingUICategories()
      self:setIsInventoryPanelOpen(true)
      self:setIsSkillTreeOpen(false)
      self:setIsNotePanelOpen(false)
      return true
    end

    if G_Input.isPressed(IM_INPUT.options) then
      self:setIsMapOpen(false)
      self:stopShowingUICategories()
      self:setIsInventoryPanelOpen(false)
      self:setIsSkillTreeOpen(false)
      self:setIsNotePanelOpen(false)
      self:openOptionsScreen()
      return true
    end

    if G_Input.isPressed(IM_INPUT.notes) then
      self:setIsMapOpen(false)
      self:stopShowingUICategories()
      self:setIsNotePanelOpen(true)
      self:setIsSkillTreeOpen(false)
      self:setIsInventoryPanelOpen(false)
      return true
    end

    if G_Input.isPressed(IM_INPUT.character) then
      self:stopShowingUICategories()
      if not self.skillTree.isOpen and not self.notePanel.isOpen and not self.inventoryPanel.isOpen and not self.buyPanel.isOpen and not self.sellPanel.isOpen then
        self.showCharacterPanel = true
        self:setIsMapOpen(false)
        G_playSound("page_open")
        return true
      end
    end
  end

  if self:isUIBlockingPlayerMovement() then return true end

  return false
end

----------------------------
function G_stateGame:setIsMapOpen(b)
  if b then
    self.isMapOpen = true
    self.showCharacterPanel = false
    self:updateSavedOverworldMapIfNecessary()

    G_MouseHandler.addRegionLabel("Map")
    G_MouseHandler.addRegionWithLabelSubLabelAndRect("Map", "box", {x1 = 0, y1 = 0, x2 = G_Globals.screenWidth, y2 = G_Globals.screenHeight})
  else
    self.isMapOpen = false
    G_MouseHandler.removeRegionWithLabel("Map")
    playerStats.newMapLocations = {}
  end
end
----------------------------
-- Used when we want to update the saved Overworld map
function G_stateGame:updateSavedOverworldMapIfNecessary()
  if self:isWorldOutside() then
    self.map:copyMapChunksToImage(self.mapDataImage, G_Globals.cameraPosition.x, G_Globals.cameraPosition.y) -- Store the current map
  end
end

----------------------------
function G_stateGame:openGodsPanel()
  self:setIsSkillTreeOpen(true)
  self:setIsMapOpen(false)
  self:stopShowingUICategories()
  self:setIsInventoryPanelOpen(false)
  self:setIsNotePanelOpen(false)
  self:tutorial("gods_panel")
end

----------------------------
function G_stateGame:stopSoundSources()
  self.rainSound:stop()
  self.seaSound:stop()
  self.statusTurretSound:stop()
  self.bellSound:stop()
  self.corruptionSound:stop()

  if self.linkSoundData then
    for k, v in pairs(self.linkSoundData) do
      self.linkSoundData[k].sound:setVolume(0)
      self.linkSoundData[k].sound:stop()
      self.linkSoundData[k].oldVolume = 0
    end
  end
end

-------------------------------
function G_stateGame:resetSoundSources()
  self:stopSoundSources()

  if self.linkSoundData then
    for k, v in pairs(self.linkSoundData) do
      self.linkSoundData[k].sound = nil
      self.linkSoundData[k] = nil
    end
  end

  self.linkSoundData = nil
  self.rainSound = nil
  self.seaSound = nil
  self.corruptionSound = nil
  self.statusTurretSound = nil
  self.bellSound = nil
end

----------------------------
function G_stateGame:clearTempSave()
  gRisingText.clear()
  G_deleteDirectoryContents(TEMP_PATH)
end

----------------------------
function G_stateGame:resetGame()
  self:resetSoundSources()

  if playerStats.permadeath then
    G_deleteDirectoryContents(TEMP_PATH)
    G_deleteDirectoryContents(SAVE_PATH)
    G_deleteDirectoryContents(BACKUP_SAVE_PATH)
    G_deleteDirectoryContents(FAILED_SAVE_PATH)

    local KILL_SAVES = true

    fs.writeSaveFs() -- Commit the blanked save to disk, so only 'New Game' and 'New Permadeath Game' are valid options

    GameState.switch(G_stateTitleScreen, KILL_SAVES)
  else
    GameState.switch(G_stateGame)
  end
end

----------------------------
function G_stateGame:getPointOfInterestClosestToMapCursorWithinRange(snap_distance)
  local closest_dist = 9999999
  local nearby = nil
  for _, v in ipairs(self.triggerData.overworldEntryPoints) do
    if v.data and playerStats.knownLocations[v.data] and v.x and v.y then
      local x = self.mapCenterX + self.mapCenterOffsetX
      local y = self.mapCenterY + self.mapCenterOffsetY
      local dist = tools.getDistance(x, y, v.x, v.y)
      if dist < closest_dist and dist < snap_distance then
        closest_dist = dist
        nearby = v
      end
    end
  end
  return nearby
end

--------------------------------------------------------
function G_stateGame.keypressed(self, key, scancode, is_repeat)

end

--------------------------------------------------------
function G_stateGame:convertMousePositionToMapXY()
  local x = G_MouseHandler.x - G_NoGUIWorldOffsetX - 48 -- Undo the offset we use to draw the world

  if self:isMainUIOpen() then x = G_MouseHandler.x - G_WithGUIWorldOffsetX - 48 end

  local y = G_MouseHandler.y
  x, y = self.map:convertScreenXYToMapXY(self.tileScreenManager, x, y, G_WorldDisplayX , G_WorldDisplayY)

  x = math.floor(x)
  y = math.floor(y)

  return x, y
end
--------------------------------------------------------
function G_stateGame:getVectorFromClickNearToWorldDisplayEdge()
  if      G_MouseHandler.y > G_WorldDisplayHeight - G_Globals.tileSize / 2 then
    return {0, 1}
  elseif  G_MouseHandler.y < G_WorldDisplayY + G_Globals.tileSize / 2 then
    return {0, -1}
  elseif  G_MouseHandler.x < G_WorldDisplayX + G_Globals.tileSize / 2 then
    return {-1, 0}
  elseif  G_MouseHandler.x > G_WorldDisplayX + G_WorldDisplayWidth - G_Globals.tileSize / 2 then
    return {1, 0}
  end
end
---------------------------------------------------------
function G_stateGame:getMouseWorldXY()
  local tx, ty = self:convertMousePositionToMapXY()
  tx, ty = self.map:convertMapXYToWorldXY(tx, ty)

  tx = tx + 1
  ty = ty + 1
  return tx, ty
end
---------------------------------------------------------
--- @return table | nil -- Returns a pair of values representing a cardinal direction
function G_stateGame:getVectorFromCharacterRelativeScreenClick()
  if G_MouseHandler.x < G_WorldDisplayX then return {0,0} end
  local player  = self.actorManager.player
  local pos     = self.actorManager.player.position

  -- Check if we're clicking on the very edge of the map area
  local vec = self:getVectorFromClickNearToWorldDisplayEdge()
  if vec then return vec end  --

  -- Okay, deal with clicking near the player, then
  local tx, ty = self:getMouseWorldXY()

  local dx = tx - pos.x
  local dy = ty - pos.y

  if dx == 0 and dy == 0 then return {0,0} end

  -- Single, irrefutable step
  if (math.abs(dx) + math.abs(dy)) == 1 then return {dx, dy} end

  -- Okay, try a direct route to the location
  local sx, sy = self.map:convertWorldXYToMapXYZeroIndexed(math.floor(pos.x), math.floor(pos.y))
  local ex, ey = self.map:convertWorldXYToMapXYZeroIndexed(math.floor(tx),math.floor(ty))

  if sx == ex and sy == ey then return {0,0} end -- You clicked on the character?

  local closed_doors_block = false
  local pass_through_breakables = true
  local no_travel_out_out_bounds = false
  local pass_through_creatures = true

  if self.map:getLOSBetweenMapXY(sx, sy, ex, ey) then
    local line = tools.getSupercoverLine(0, 0, ex-sx, ey-sy)
    if line and #line > 1 then
      local step_x, step_y = line[2][1], line[2][2]
      if player:canTraverseMapXY(sx + step_x, sy + step_y, closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
        return {step_x, step_y}
      end
    end
  end

  -- Since we can't see where we want to go, let's bumble in the general direction
  dx = ex - sx
  dy = ey - sy

  if math.abs(dy) > math.abs(dx) then
    local step_x = 0
    local step_y = math.clamp(dy, -1, 1)

    if player:canTraverseMapXY(sx + step_x, sy + step_y, closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
      return {step_x, step_y}
    elseif dy ~= 0 then -- Walking into a wall, so choose an arbitrary direction
      local dir = 0
      if dy < 0 then dir = 1 else dir = 3 end

      if dx == 0 then -- Step to the left/right
        local left = tools.aroundNESWLeft[dir]
        local right = tools.aroundNESWRight[dir]

        if player:canTraverseMapXY(sx + left[1], sy + left[2], closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
          return nil -- left
        elseif player:canTraverseMapXY(sx + right[1], sy + right[2], closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
          return nil -- right
        end
      end

      step_x = math.clamp(dx, -1, 1)
      step_y = 0

      if player:canTraverseMapXY(sx + step_x, sy + step_y, closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
        return {step_x, step_y}
      end
      return nil
    end
  else--if math.abs(dx) > math.abs(dy) then
    local step_x = math.clamp(dx, -1, 1)
    local step_y = 0

    if player:canTraverseMapXY(sx + step_x, sy + step_y, closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
      return {step_x, step_y}
    elseif dx ~= 0 then
      local dir = 0
      if dx < 0 then dir = 4 else dir = 2 end

      if dy == 0 then -- Step up/down
        local up = tools.aroundNESWLeft[dir]
        local down = tools.aroundNESWRight[dir]

        if player:canTraverseMapXY(sx + up[1], sy + up[2], closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
          return nil -- up
        elseif player:canTraverseMapXY(sx + down[1], sy + down[2], closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
          return nil -- down
        end
      end

      step_x = 0
      step_y = math.clamp(dy, -1, 1)
      if player:canTraverseMapXY(sx + step_x, sy + step_y, closed_doors_block, pass_through_breakables, no_travel_out_out_bounds, pass_through_creatures) then
        return {step_x, step_y}
      end
      return nil
    end
  end

  -- This is actually impossible to reach!
  return nil
end

local _joystickConsoleMapping = {
  {"profilestop", "profilet"},
  {"profilestop", "profiles"},
  {"profilestop"},
}

local _joystickConsoleIndex = 0
----------------------------
function G_stateGame:getPlayerInput()
  if self.isShowingHelp then
    if G_Keyboard.isKeyPressed("f11")
    or G_Keyboard.isKeyPressed("return")
    or G_Keyboard.isKeyPressed("kpenter")
    or G_Input.isDown(IM_INPUT.up)
    or G_Input.isDown(IM_INPUT.down)
    or G_Input.isDown(IM_INPUT.left)
    or G_Input.isDown(IM_INPUT.right)
    or G_MouseHandler.getClick(1)
    or G_MouseHandler.getClick(2)
    then
      G_MouseHandler.eatClick(1)
      G_MouseHandler.eatClick(2)
      self.isShowingHelp = false
    end
  end

  --  print("The line below causes issues")
  if G_Keyboard.isKeyPressed("f11") or ((G_Keyboard.isKeyPressed("return") or G_Keyboard.isKeyPressed("kpenter")) and (G_Keyboard.isKeyPressed("lalt") or G_Keyboard.isKeyPressed("ralt"))) then
    self:setFullscreen(not G_Options.isFullscreen)
    -- Re-open the options screen to reflect the new changes
    if self.multiChoiceBox.isOpen and self.multiChoiceBox.bodyText == "Options" then
      self:openOptionsScreen()
    end
    return
  end

  if G_Keyboard.isKeyPressed("f6") then
    self:setScanlines(not G_Options.crtEmulation)
    -- Re-open the options screen to reflect the new changes
    if self.multiChoiceBox.isOpen and self.multiChoiceBox.bodyText == "Options" then
      self:openOptionsScreen()
    end
    return
  end

  if G_Console.isOn then return end

  if self:getDebugKeyInput() then return end

  -- Switch joystick debugging
  if G_EnableInstrumentation and G_Input.isPressed(IM_INPUT.dodebug) then
    _joystickConsoleIndex = _joystickConsoleIndex + 1
    if _joystickConsoleIndex > #_joystickConsoleMapping then
      _joystickConsoleIndex = 1
    end
    for _, v in ipairs(_joystickConsoleMapping[_joystickConsoleIndex]) do
      G_Console.setCurrentLine(v)
      G_Console.runCurrentLine()
    end
  end

  local player = self.actorManager.player

  -- Game Over
  if self.isGameOver then
    local died_in_location = "wilds"
    if self.currentWorldData and self.currentWorldData.dungeonType then
      died_in_location = "dungeon"
    elseif self.currentWorldData.isTown then
      died_in_location = "town"
    elseif self.currentWorldData.isShip or self.actorManager.player.isShip or self.actorManager.player.isSailing then
      died_in_location = "sea"
    end

    if G_Input.isPressed(IM_INPUT.confirm) or G_Input.isPressed(IM_INPUT.wait) or G_MouseHandler.getClick(1) then
      self:resetGame()

      if self:isWorldOutside() then
        if died_in_location == "dungeon" then
          self:openAlertBox("Time rewinds. Once again, you find yourself contemplating the entrance to this foul place.", nil, nil, 450)
        elseif died_in_location == "town" then
          self:openAlertBox("You were found outside the gates by a passing trader and nursed back to health!", nil, nil, 450)
        elseif died_in_location == "sea" then
          self:openAlertBox("You were found on the shores by a passing trader and nursed back to health!", nil, nil, 450)
        else
          self:openAlertBox("You were found in the wilds by a passing trader and nursed back to health!", nil, nil, 450)
        end
      end
    end
    return
  end

  -- LogInfo("Time Since Last Move: " .. self.timeSinceLastMove)

  if self.goodEndingSequence then return end
  if self.badEndingSequence then return end
  if self.finalSequence then return end

  if self.isVictorious then return end
  if self.isSleeping then return end
  if self.isOnFerry then return end
  if player == nil then return end

  if self.isAnimationBlocking then return end

  --------------------------------
  if self:getMapInput() then return end
  --------------------------------
  if self:getUIInput() then return end -- Note that this will not be reached if a menu is open!
  --------------------------------
  local vec = { 0, 0 }
  local move_vec = { 0, 0 }
  self.playerLastMove = CVector(0, 0)
  local sail_one_space = false -- Should we sail one space after this?

  if G_JoystickOn then
    self:selectTargetWithRightStick()
  end

  -- Stop anything being done while a creature is running through its animation
  if self.actorManager:isAnyNonPlayerActorStillSpendingTime() then
    return
  end

  self.timeSinceLastMove = math.min(99999, self.timeSinceLastMove + 1)

  if self.isRunning then
    self.turnsWithoutPlayerInput = self.turnsWithoutPlayerInput + 1

--  print("Turns without player input: " .. self.turnsWithoutPlayerInput)

    if self.turnsWithoutPlayerInput > 15 then
      LogInfo("Too long without player input")
      self.actorManager:setAllEnemyAvailableTime(-1)
      self.isRunning = false
      self.runningTime = 0
      self.turnsWithoutPlayerInput = 0
    end
  end

  if not self.isRunning then -- and self.discreteTurns ~= 0 or not self.actorManager:isAnyNonPlayerActorStillSpendingTime()  then
    self.turnsWithoutPlayerInput = 0
    if G_Input.isPressed(IM_INPUT.confirm) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", "enter", 1) then
      G_MouseHandler.eatClick(1)
      if self.isMapOpen then
        return
      end

      if self.pendingActionData ~= nil then
        if self.isTargetingLocation then
          self.actorManager.player:performPendingActionAtTargetLocation(self.pendingActionData)
        elseif self.isTargetingDirection then
          -- Uncomment line if you want to have to press RETURN before a direction is accepted
          --          self.actorManager.player:performPendingActionInTargetDirection(self.pendingActionData)
          return
        end
      end
      self:performDefaultEnterAction()
      return
    end

    -- Movement from cursor keys where there is no auto-repeat
    if G_Input.isPressedOrRepeating(IM_INPUT.up) then
      G_MouseHandler.setMouseMode(false)
      vec[2] = -1
    elseif G_Input.isPressedOrRepeating(IM_INPUT.down) then
      G_MouseHandler.setMouseMode(false)
      vec[2] = 1
    elseif G_Input.isPressedOrRepeating(IM_INPUT.left) then
      G_MouseHandler.setMouseMode(false)
      vec[1] = -1
    elseif G_Input.isPressedOrRepeating(IM_INPUT.right) then
      G_MouseHandler.setMouseMode(false)
      vec[1] = 1
    end

    -----------------------------------------------
    local dir = 0

    if G_Debug_AllowAutoPlay then
      if G_AutoPlay and player.moveFraction == 1 then
        G_TurnsOfAutoPlay = G_TurnsOfAutoPlay + 1

        move_vec = self.actorManager:getNextStepTowardNearestReachableEnemy(player)

        if not move_vec then
          move_vec = {0,0}
          LogInfo(G_Frame .. " Auto: random move")

          G_PreRandomFunctionName = "AutoPlay: Choose random start direction"
          local new_dir = tools.random(4)
          for _ = 1, 4 do
            local dir_xy = tools.aroundNESW[new_dir]
              if player:canMoveByXY(dir_xy[1], dir_xy[2]) then
              move_vec = dir_xy
              break
            end
            new_dir = new_dir + 1
            if new_dir > 4 then new_dir = 1 end
          end
        end

        if move_vec and #move_vec == 2
        and (move_vec[1] ~= 0 or move_vec[2] ~= 0) then
          dir = tools.getNESWDirFromXY(move_vec[1], move_vec[2])
        end

        LogInfo("Auto play:" .. G_TurnsOfAutoPlay)
      end
    end

    -----------------------------------------------
    -- Auto-repeated movement for things like moving a character
    if not self:isUIBlockingPlayerMovement() then
      if G_Input.isDown(IM_INPUT.up) then
      -- if G_Keyboard.testKey("up") or G_Keyboard.testKey(G_Globals.keyUp) then
        move_vec[2] = -1
        dir = 1
        G_MouseHandler.setMouseMode(false)
      elseif G_Input.isDown(IM_INPUT.down) then
      -- elseif G_Keyboard.testKey("down") or G_Keyboard.testKey(G_Globals.keyDown) then
        move_vec[2] = 1
        dir = 3
        G_MouseHandler.setMouseMode(false)
      elseif G_Input.isDown(IM_INPUT.left) then
      -- elseif G_Keyboard.testKey("left") or G_Keyboard.testKey(G_Globals.keyLeft) then
        move_vec[1] = -1
        dir = 4
        G_MouseHandler.setMouseMode(false)
      elseif G_Input.isDown(IM_INPUT.right) then
      -- elseif G_Keyboard.testKey("right") or G_Keyboard.testKey(G_Globals.keyRight) then
        move_vec[1] = 1
        dir = 2
        G_MouseHandler.setMouseMode(false)
      end
    end

    local wait = false
    local wait_from_mouse = false
    -- deal with mouse movement
    if G_MouseHandler.mouseOn then
      if G_MouseHandler.getClick(1) and G_MouseHandler.pressTime[1] < 5 and not G_MouseHandler.isMouseOverButton() then
        if self.isTargetingLocation then
          G_MouseHandler.eatClick(1)
          if G_MouseHandler.x >= G_WorldDisplayX then
            self.actorManager.player:performPendingActionAtTargetLocation(self.pendingActionData)
          end
          self:performDefaultEnterAction()
          return
        elseif self.isTargetingDirection then
        end

        -- Normal targeting
        if not self.isTargetingDirection and not self.speechArea.isOpen then
          local x, y = self:getMouseWorldXY()
          local actor = self.actorManager:getCreatureAtWorldXY(x, y)

          if not (actor and actor.actorType == "ship_player") then -- If this isn't done, this blocks you getting on board a non-Invulnerable ship (such as one docked at a non city dock)
            if actor and self:isValidTarget(actor) then -- Does NOT trigger if the actor is invulnerable
              player.target = actor
              self:interactWithActor(actor)
            end

            local allow_reclick = false
            if self:targetThingAtWorldXY(x, y, allow_reclick) then
              G_MouseHandler.eatClick(1)
            end
          end
        end
      end

      if not self.speechArea.isOpen and G_MouseHandler.getPress(1) then
        if G_MouseHandler.x > G_WorldDisplayX and not G_MouseHandler.isMouseOverButton() then
          local temp_vec = self:getVectorFromCharacterRelativeScreenClick() -- done to avoid the fact than move_vec has been defined as a TABLE, not a TABLE/NULL

          -- Ensure 'dir' is set from the move_vec so we can use it to calculate sailing information
          if temp_vec then
            move_vec = temp_vec
            if move_vec[1] < 0 then dir = 4 elseif move_vec[1] > 0 then dir = 2 elseif move_vec[2] < 0 then dir = 1 elseif move_vec[2] > 0 then dir = 3 end
          end

          if temp_vec and move_vec[1] == 0 and move_vec[2] == 0 then
            local x, y = self:getMouseWorldXY()
            if (x == player.position.x and y == player.position.y) then
              if G_MouseHandler.pressTime[1] < 8 then
                if self:performDefaultEnterAction(true) then
                  G_MouseHandler.eatClick(1)
                  return
                end
              end

              wait = true
              wait_from_mouse = true
            end
          end
        end
      end
    end
    -- End deal with mouse movement

    local sailing_in_deep_sea = self:isWorldOutside() and player.isSailing and player:isSurroundedByTile("sea")

    -- If sailing, allow turning and then implicitly wait
    if dir ~= 0 and sailing_in_deep_sea and not self.isTargetingDirection and not self.isTargetingLocation then
      sail_one_space = true
      player:setSailingFacingBasedOnInputDirection(dir)
    end

    wait = wait
    or G_Input.isPressed(IM_INPUT.wait)
    or ((G_Keyboard.testKey(G_Globals.keyWait) and G_Keyboard.getKeyPressTime(G_Globals.keyWait) == 1)
    or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyWait, 1))
    wait = wait and not self:isTargeting() and self.tutorialBox.fraction < 0.5 and not self.showCharacterPanel

    --------------------------------------------
    if wait then
      if not sailing_in_deep_sea then
        if not wait_from_mouse or G_MouseHandler.pressTime[1] <= 2 then -- Stops 'wait' at the end of a long run holding the mouse button down.
          G_playSound("footstep_50_percent", 1, G_Globals.footstepVolume)

          self.actorManager:performActionWithActor("wait", player)

          if not G_SilentWait then
            local label = nil
            self:addRisingTextToActorWithID(player.ID, "Wait", colourList[WHITE], nil,    nil,        nil,  label)
          end

          self:processAreaTriggers()
          self:processMiscSwitches()
          self:processPropertySpells()
          self:performWaitUpkeep()
          G_MouseHandler.eatClick(1) -- Stop mouse-waiting allowing a click and hold

          return
        end
      end

      sail_one_space = true -- We tried to 'wait' while manning a ship in the wind
    end

    --------------------------------------------
    if (G_Input.isPressed(IM_INPUT.quiet) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyStealth, 1))
    and not self:isTargeting()
    and not self.showCharacterPanel
    and not (self.actorManager.player.isSailing and self:isWorldOutside()) then
      self:toggleSneak()
      return
    end
  end

--------------------------------------------
  -- Drift if you're free to move
  if sail_one_space then move_vec = player:getSailVectorBasedOnFacingAndWindDirection() end

  --------------------------------------------
  -- Create the illusion of stunned
  local is_staggering = false
  if move_vec and (move_vec[1] ~= 0 or move_vec[2] ~= 0) and self.actorManager and player then
    if player.isStunned then
      G_PreRandomFunctionName = "process player being stunned: is stunned?"
      if tools.random() < G_Globals.stunnedEffectFraction then
        G_PreRandomFunctionName = "process player being stunned: choose what to do about it"
        if tools.random() < G_Globals.stunnedRandomMovementFraction then
          G_PreRandomFunctionName = "process player being stunned: choose random direction"
          local new_move_vec = tools.deepcopy(tools.getRandomArrayEntryUsingToolRandom(tools.aroundNESW))
          move_vec = new_move_vec
          is_staggering = true
        end
      end
    end

    if player.isMad then
      G_PreRandomFunctionName = "process player being mad"
      if tools.random() < G_Globals.madnessEffectFraction and player:getIsCooldownFinished("raving") then
        if playerStats.isSneaking then self:toggleSneak() end

        player:addCooldown("raving", tools.random(40))
        --        self:addText("You rant and rave!")
        G_PreRandomFunctionName = "process player being mad: choose random comment"
        local str = tools.getRandomArrayEntryUsingToolRandom(G_Globals.madnessStrings)
        if str then
          self:addRisingTextToActorWithID(player.ID, str, { 1, 1, 1, 1 })
        end
        self:addCommotionXYSize(player.position.x, player.position.y, G_Globals.madnessCommotionRadius, player.ID)
      end
    end
  end

  --------------------------------------------
  -- Targeting location
  if self.isTargetingLocation then
    if G_Input.isPressed(IM_INPUT.target) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyNextTarget, 1) and not self.showCharacterPanel then
      if not self:isWorldOutside() or player.isSailing then
        self:focusOnNextTarget()
        local x, y = self:getCurrentTargetXYAsOffset()
        player.targetedOffset:set(x, y)

        if player.target then
          G_playSound("change_target")
        else
          if self:isWorldOutside() then
            self:addRisingTextToActorWithID(player.ID, "No targeting in the Overworld", { 1, 1, 1, 1 })
            G_playSFXRSound("error")
          else
            self:addRisingTextToActorWithID(player.ID, "Targets cleared", { 1, 1, 1, 1 })
            G_playSound("change_target_to_none")
          end
        end
      end
    elseif G_MouseHandler.mouseOn then
      if G_MouseHandler.x >= G_WorldDisplayX then
        local x, y = self:getMouseWorldXY()

        vec[1] = x - player.position.x - player.targetedOffset.x
        vec[2] = y - player.position.y - player.targetedOffset.y
        player.targetedOffset:addXY(vec[1], vec[2])
      else
        player.targetedOffset.x = 0
        player.targetedOffset.y = 0
      end
    else
      if vec[1] ~= 0 or vec[2] ~= 0 then
        G_playSound("button_click")
      end
      player.targetedOffset:addXY(vec[1], vec[2])
    end

    -- Clamp to distance
    -- If drawing an arc, just clamp to the edges of the visible area
    if self.pendingActionData.showArc then
      local half_map_gamut = math.floor(G_Globals.tilesHigh / 2) - 2
      player.targetedOffset.x = math.clamp(player.targetedOffset.x, -half_map_gamut, half_map_gamut)
      player.targetedOffset.y = math.clamp(player.targetedOffset.y, -half_map_gamut, half_map_gamut)
    else
      -- Otherwise clamp to the range of the ability/spell/whatever
      player.targetedOffset.x = math.clamp(player.targetedOffset.x, -self.pendingActionData.distance, self.pendingActionData.distance)
      player.targetedOffset.y = math.clamp(player.targetedOffset.y, -self.pendingActionData.distance,self.pendingActionData.distance)
    end
    -- Clamp to world
    player:clampOffsetToWorld()
    return
  end

  -------------------------------
  -- Targeting direction
  if self.isTargetingDirection and G_MouseHandler.mouseOn and G_MouseHandler.getClick(1) and G_MouseHandler.x >= G_WorldDisplayX then
    G_MouseHandler.eatClick(1)
    local x, y = self:getMouseWorldXY()

    vec[1] = x - player.position.x
    vec[2] = y - player.position.y

    vec[1] = math.clamp(vec[1], -1, 1)
    vec[2] = math.clamp(vec[2], -1, 1)
    if (math.abs(vec[1]) + math.abs(vec[2])) ~= 1 then
      G_playSFXRSound("error")
      return
    end
    G_playSound("button_click")
  end

  --------------------------
  if (G_Input.isPressed(IM_INPUT.safety) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keySafetyMode, 1))
  and (self.currentWorldData.isOverworld or self:isSkillUsableByActorAndCooledDown("meleeWeapon", player))
  and not self.showCharacterPanel then
    self:setSafetyMode(not self.safetyModeOn)
    if self.safetyModeOn then G_playSFXRSound("safety_on") else G_playSFXRSound("safety_off") end
  end

  local nearby_jetty = self:getNearestJetty()
  if nearby_jetty then self:tutorial("jetty") end

  if (G_Input.isPressed(IM_INPUT.yell) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyYell, 1)) and not self.showCharacterPanel then -- and not self.currentWorldData.isOverworld then
    if not self:isWorldOutside() then
      G_MouseHandler.eatClick(1)
      self:openTextInputBox("What do you want to yell?", G_stateGame.fnShout, self, 27, 326, nil, false)
      return
    else -- World is outside
      G_MouseHandler.eatClick(1)
      if self.actorManager.player.isSailing or nearby_jetty == nil or self:isPlayerShipBeingBoarded() then
        self:openTextInputBox("What do you want to yell?", G_stateGame.fnShout, self, 27, 326, nil, false)
      elseif nearby_jetty then
        if not self:playerOwnsShip() then
          self:addRisingTextToActorWithID(player.ID, "No ship to call!", colourList[WHITE])
          G_playSFXRSound("error")
        else
          self:callShipToXY(nearby_jetty.x, nearby_jetty.y)
        end
      end
    end
    return
  end

  --------------------------
  -- If we've got a valid direction for a directional attack, do it!
  if self.isTargetingDirection then
    if vec[1] ~= 0 or vec[2] ~= 0 then
      player.targetDirection:set(vec[1], vec[2])
      player:performPendingActionInTargetDirection(self.pendingActionData)
      self:performDefaultEnterAction()
    end
    return
  end

  --------------------------
  -- Translate the move_vec into movement
  if not self.isRunning then
    if move_vec and player:moveOrMelee(move_vec) then
      if player.target and player.target:isFriend(player) then
        if not self.lockedTarget then
          player.target = nil
        end
      end

      self.forceFOVRecalculation = true
      G_Globals.playerMoves = G_Globals.playerMoves + 1

      if is_staggering then
        self:addRisingTextToActorWithID(player.ID, "?", { 1, 1, 1, 1 }, nil, nil, nil, "STUN")
      end

      -- Randomly save when safe
      if self:isWorldOutside() and self.actorManager.player:isSafe() then
        G_Globals.safeMoves = G_Globals.safeMoves or 0
        G_Globals.safeMoves = G_Globals.safeMoves + 1
        local AUTO_SAVE = 100
--        print("SafeMoves: " .. G_Globals.safeMoves)
        if G_Globals.safeMoves == AUTO_SAVE then
          G_Globals.safeMoves = 0
          self:saveGame() -- Randomly save when safe!
        end
      end

      return
    end
  end

  if (G_Input.isPressed(IM_INPUT.target) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyNextTarget, 1)) and not self.showCharacterPanel then
    self:focusOnNextTarget()

    if self.actorManager.player.target and self.actorManager.player.target and self.actorManager.player.target.generatorID then
      LogInfo("This creature's Generator ID is: " .. self.actorManager.player.target.generatorID)
    end

    if player.target then
      G_playSound("change_target")
    else
      if self:isWorldOutside() then
        self:addRisingTextToActorWithID(player.ID, "No targeting in the Overworld", { 1, 1, 1, 1 })
        G_playSFXRSound("error")
      else
        self:addRisingTextToActorWithID(player.ID, "Targets cleared", { 1, 1, 1, 1 })
        G_playSound("change_target_to_none")
      end
    end
  elseif not self.isRunning and (G_Input.isPressed(IM_INPUT.ranged) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyRanged, 1) or G_MouseHandler.getClick(3)) and not self:isTargeting() and not self.showCharacterPanel  then
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(3)
    local err = self:getFiringErrors()
    if err == nil then
      if player.isSailing and self:isWorldOutside() then
        self:playerInitiatingAction("playerCannon", 3)
      else
        self:playerInitiatingAction("rangedWeapon", player:getFinalPlayerRange())
      end
      --      self.actorManager:performActionWithActor("rangedWeapon", player, player.target)
    else
      if err == "safety" then
        self:openAlertBox("Press '" ..
        G_Globals.keySafetyMode .. "' to turn off Safety Mode if you want to fire at allies!")
      else
        self:addRisingTextToActorWithID(player.ID, err, colourList[WHITE])
        --        self:addText(err)
      end
      G_playSFXRSound("error")
    end
  elseif not self.isRunning
  and (G_Input.isPressed(IM_INPUT.swap) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keySwap, 1))
  and not self:isTargeting() and not self.showCharacterPanel then
    local skill = "switch"

    if self:isWorldOutside() and self.actorManager.player.isSailing then
      skill = "telescope"
    end

    local is_outside = self:isWorldOutside()
    local data = self.actorManager.actionClass:getActionDataWithName(skill)
    if (data.canUseInOverworld or not is_outside) or (player.isSailing and is_outside and data.canUseAsShip) then
      if self:isSkillUsableByPlayer(skill) then
        self:playerInitiatingAction(skill)
      else
        self:addRisingTextToActorWithID(player.ID, "Cooling down.", colourList[WHITE])
      end
      return
    else
      self:addRisingTextToActorWithID(player.ID, "Cannot use this ability in the Overworld view.", colourList[WHITE])
      G_playSFXRSound("error")
    end
  elseif not self.isRunning then
    self:processActionKeys()
  end
end

----------------------------
function G_stateGame:getMapInput()
  if not self.isMapOpen then return end

  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("Map", "exit", 1) then
    G_MouseHandler.eatClick(1)
    self:setIsMapOpen(false)
    return
  end

  if (G_Input.isPressed(IM_INPUT.add_icon_to_map) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", G_Globals.keyNextTarget, 1)) and not self.showCharacterPanel then
    self:cycleMapIcons()
    G_playSound("change_target")
  end

  if G_Input.isPressed(IM_INPUT.zoom) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("Map", "zoom", 1) then
    if self.worldMapZoom == 1 then self.worldMapZoom = 2 else self.worldMapZoom = 1 end
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatWheelMovedY()
    G_MouseHandler.eatTotalWheelMovedY()

    G_playSound("change_target")
    return true
  elseif self.worldMapZoom == 1 then
    if (G_Options.invertScroll and G_MouseHandler.getTotalWheelMovedY() <= -1) or (not G_Options.invertScroll and G_MouseHandler.getTotalWheelMovedY() >= 1 ) then
      G_playSound("change_target")
      self.worldMapZoom = 2
      G_MouseHandler.eatWheelMovedY()
      G_MouseHandler.eatTotalWheelMovedY()
      return true
    end

    G_MouseHandler.eatWheelMovedY()
    G_MouseHandler.eatTotalWheelMovedY()
  elseif self.worldMapZoom == 2 then
    if (G_Options.invertScroll and G_MouseHandler.getTotalWheelMovedY() >= 1) or (not G_Options.invertScroll and G_MouseHandler.getTotalWheelMovedY() <= -1 ) then
      G_playSound("change_target")
      self.worldMapZoom = 1
      G_MouseHandler.eatWheelMovedY()
      G_MouseHandler.eatTotalWheelMovedY()
      return true
    end
    G_MouseHandler.eatWheelMovedY()
    G_MouseHandler.eatTotalWheelMovedY()
  end

  local dead_zone = 8
  local fast_move_time = 20
  local fast_move_step = G_Globals.zoomMoveSteps[self.worldMapZoom]
  local mini_move_step = 1

  if self.worldMapZoom == 1 then mini_move_step = 2 end

  local key_u = G_Input.getPressedTime(IM_INPUT.up)
  local key_d = G_Input.getPressedTime(IM_INPUT.down)
  local key_l = G_Input.getPressedTime(IM_INPUT.left)
  local key_r = G_Input.getPressedTime(IM_INPUT.right)
  local shift = G_Input.getPressedTime(IM_INPUT.shift)

  local checks = { { key = key_u, x = 0, y = -1 }, { key = key_d, x = 0, y = 1 }, { key = key_l, x = -1, y = 0 }, { key = key_r, x = 1, y = 0 } }

  local dist = (CVector(self.mapCenterOffsetX, self.mapCenterOffsetY) - CVector(self.idealMapCenterOffsetX, self.idealMapCenterOffsetY)):magnitude()
  local fast = dist > 1

  local scale = 0.5
  if self.worldMapZoom == 2 then
    scale = 0.0625
  end

  if G_MouseHandler.isMouseOverRegionWithLabelAndSubLabel("Map", "box") then
    local release_x, release_y = G_MouseHandler.getReleaseXY(1)
    if release_x and release_y then
      self.idealMapCenterOffsetX = self.mapCenterOffsetX + (release_x - (G_Globals.halfScreenWidth))  * scale
      self.idealMapCenterOffsetY = self.mapCenterOffsetY + (release_y - (G_Globals.halfScreenHeight))  * scale
      G_MouseHandler.eatRelease(1)
    elseif G_MouseHandler.dragX and G_MouseHandler.dragY then
      if self.undraggedMapCenterOffsetX and self.undraggedMapCenterOffsetY then
        self.mapCenterOffsetX = self.undraggedMapCenterOffsetX - G_MouseHandler.dragX * scale
        self.mapCenterOffsetY = self.undraggedMapCenterOffsetY - G_MouseHandler.dragY * scale
        self.idealMapCenterOffsetX = self.mapCenterOffsetX
        self.idealMapCenterOffsetY = self.mapCenterOffsetY
      end
    else
      self.undraggedMapCenterOffsetX = self.mapCenterOffsetX
      self.undraggedMapCenterOffsetY = self.mapCenterOffsetY
    end
  end

  local moved = false
  for i = 1, 4 do
    local c = checks[i]

    if c.key > 0 then
      local move_step = math.lerp(mini_move_step, fast_move_step, math.max(0, c.key - dead_zone) / (fast_move_time - dead_zone))
      if not fast then if c.key == 1 then move_step = mini_move_step elseif c.key < dead_zone then move_step = 0 end end
      if move_step > 0 then moved = true end

      if shift > 0 then move_step = move_step * 3 end

      self.idealMapCenterOffsetX = self.idealMapCenterOffsetX + c.x * move_step
      self.idealMapCenterOffsetY = self.idealMapCenterOffsetY + c.y * move_step
    end
  end

  if moved then
    self.listOfMapZoomPoints = nil
  end
  ----------------
  local dist2 = (CVector(self.mapCenterOffsetX, self.mapCenterOffsetY) - CVector(self.idealMapCenterOffsetX, self.idealMapCenterOffsetY)):magnitude()
  if dist2 < 0.02 then
    self.mapCenterOffsetX = self.idealMapCenterOffsetX
    self.mapCenterOffsetY = self.idealMapCenterOffsetY
  end

  self.mapCenterOffsetX = math.lerp(self.idealMapCenterOffsetX, self.mapCenterOffsetX, 0.65)
  self.mapCenterOffsetY = math.lerp(self.idealMapCenterOffsetY, self.mapCenterOffsetY, 0.65)
  return
end
-------------------------------------------
function G_stateGame:selectTargetWithRightStick()
  local player = self.actorManager.player
  local target_vec = self.targetVec
  if target_vec and target_vec:magnitude() > 0 then
    local end_x = self.actorManager.player.position.x + G_JoystickTargetingLineSize * target_vec.x / G_Globals.tileSize
    local end_y = self.actorManager.player.position.y + G_JoystickTargetingLineSize * target_vec.y / G_Globals.tileSize

    local t = self.actorManager:choosePlayerTargetFromLine(self.actorManager.player.position.x, self.actorManager.player.position.y, end_x, end_y)

    local time = 3
    if t ~= self.rightStickTarget then
      self.rightStickTarget = t
      self.rightStickTargetTime = 0
    else
      if self.rightStickTargetTime < time then
        self.rightStickTargetTime = self.rightStickTargetTime + 1
        if self.rightStickTargetTime == time then
          if t ~= self.actorManager.player.target then
            self:forceNextTarget(t)
            local x, y = self:getCurrentTargetXYAsOffset()
            player.targetedOffset:set(x, y)
            G_playSound("change_target")
            return
          end
        end
      end
    end
  else
    self.rightStickTarget = nil
    self.rightStickTargetTime = 0
  end
end


-------------------------------------------
function G_stateGame:isTargeting()
  return self.isTargetingDirection or self.isTargetingLocation
end

-------------------------------------------
function G_stateGame:getObjectAtWorldXY(x, y)
  return self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "object")
end
-------------------------------------------
function G_stateGame:updateLampStatus(b)
  local lamp = self.inventoryPanel:getObjectFromObjectType("lamp")
  if not lamp then LogInfo("For some reason you have no AmberWard Ward") return end -- A kludge because this should never happen

  if b then
    self.actorManager.player.lampInventoryID = lamp.id
  else
    self.actorManager.player.lampInventoryID = 0
  end

  self:updatePlayerViewDistance()
  self:updateLightDistance()
  self.forceFOVRecalculation = true
end

-------------------------------------------
function G_stateGame:getFiringErrors()
  local player = self.actorManager.player
  if player.isSailing and self:isWorldOutside() then
    if self:isSkillUsableByPlayer("playerCannon") then
      return nil
    else
      return "Cannon still reloading"
    end
  elseif self:isSkillUsableByPlayer("rangedWeapon") then
    if player.rangedInventoryID ~= 0 then
      local ammo = player:getAmmoForCurrentRangedWeapon()
      if ammo and ammo > 0 then
        return nil
      else
        return "No ammunition!"
      end
    end
    return "No ranged weapon equipped."
  end

  local w = player:getAmmoObjectDataForCurrentRangedWeapon()
  if self:isWorldOutside() then
    return "Cannot use this ability in the Overworld view."
    --    return "Cannot use this ability " .. self:getModifiedObjectName(w) .. " in the Overworld view."
  end
  return "Still preparing " .. self:getModifiedObjectName(w, nil, nil)
end

------------------------------------------------------------------------------------
function G_stateGame:performWaitUpkeep()
   self.forceFOVRecalculation = true

  self.actorManager.player:showLocationDamageEffects()
  self:performPerceptionCheck()
  self:performOverworldFeatureCheck()
  self:performFishCheck()
  self:processAreaTriggers()
  self:processMiscSwitches()
  self:processPropertySpells()
end

------------------------------------------------------------------------------------
function G_stateGame:rollForPerception()
  local frac              = math.min(self:getPlayerCurrentAttributes().perception, G_Globals.statSoftCap) /G_Globals.statSoftCap
  local perception        = math.lerp(G_Globals.minChanceOfSpottingHidden, G_Globals.maxChanceOfSpottingHidden, frac) -- a value between 0 and (50 x base fraction e.g. 0.5 )
  G_PreRandomFunctionName = "roll for perception"
  local rand              = tools.random()
  return rand <= perception -- roll under your perception
end

------------------------------------------------------------------------------------
function G_stateGame:checkForTrapAtMapXYZeroIndexed(x, y, guaranteed)
  local trap = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "fnTrap")
  local spotted_new_trap = false
  local trap_name = ""
  if trap then
    local root = self.map:getRootAtMapXYZeroIndexed(x, y)

    if trap.data == "player_poison" or trap.data == "player_torpor" then return end

    if trap.data == "spikes" and root ~= "trapSpikesOn" and root ~= "trapSpikesOff" and (self:rollForPerception() or guaranteed) then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "trapSpikesOff")
      spotted_new_trap = true
      trap_name = "a spike trap"
    elseif trap.data == "trapdoor" and root ~= "trapdoorOpen" and root ~= "trapdoorClosed" and (self:rollForPerception() or guaranteed) then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "trapdoorClosed")
      spotted_new_trap = true
      trap_name = "a trapdoor"
    elseif trap.data == "flame" and root ~= "fireTrapOff" and root ~= "fire" and root ~= "embers" and root ~= "deadEmbers" and (self:rollForPerception() or guaranteed) then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "fireTrapOff")
      spotted_new_trap = true
      trap_name = "a fire trap"
    elseif trap.data == "amber" and root ~= "amberTrapOn" and root ~= "amberTrapOff" and (self:rollForPerception() or guaranteed) then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "amberTrapOff")
      spotted_new_trap = true
      trap_name = "an amber trap" -- The 'n' is to form the word
    else
      if root ~= "amberTrapOn" and root ~= "playerTrapOn" and root ~= "amberTrapOff" and (self:rollForPerception() or guaranteed) then
        for k, v in pairs(G_Globals.gasTrapTypeData) do
          if trap.data == k then
            self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "amberTrapOff")
            spotted_new_trap = true
            trap_name = "a " .. v.name .. " gas trap"
            break
          end
        end
      end
    end
  end

  if spotted_new_trap then
    local ex, ey = self.map:convertMapXYToWorldXY(x, y)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Trap spotted!", colourList[WHITE])
    self:startWhiteFlash()
    self:addText("You spot {col1}" .. trap_name .. "{white}!")
    return trap
  end
end

------------------------------------------------------------------------------------
-- A pixelly effect that sits on top of the main display
function G_stateGame:addCorruptionEffect()
  self.corruptionEffectLevel = self.corruptionEffectLevel + 0.2
end

------------------------------------------------------------------------------------
function G_stateGame:updateCorruptionEffect()
  self.corruptionEffectLevel = self.corruptionEffectLevel * 0.75

  if self.corruptionEffectLevel < 0.00001 then self.corruptionEffectLevel = 0 end
end

------------------------------------------------------------------------------------
function G_stateGame:checkForSecretDoorAtMapXYZeroIndexed(x, y, guaranteed)
  local data = self.map:getCellDataAtMapXYZeroIndexed(x, y)

  if CCellData.cellIsSecretDoor[data.name] then
    if guaranteed or self:rollForPerception() then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "doorOpen")
      G_playSFXRSound("spotted_hidden")
      self:recordUnlockedData({location = self.currentWorldName, x = x, y = y})

      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Secret door spotted!", colourList[WHITE])
      self:startWhiteFlash()
      self:addText("You spot a secret door!")
    end
  end
end

------------------------------------------------------------------------------------
-- Check for traps and secret doors based on perception
function G_stateGame:performPerceptionCheck(guaranteed, show_effects)
  if self.actorManager.player:isRevelationActive() then
    guaranteed = true
    show_effects = false
  end

  local player = self.actorManager.player
  if not guaranteed and player.isBlind then return end

  local wx, wy = player.position.x, player.position.y
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(wx, wy)

  local found_trap = false

  if guaranteed then
    local perception_distance = G_Globals.revelationSightDistance
    for y = my - perception_distance, my + perception_distance do
      for x = mx - perception_distance, mx + perception_distance do
--        if math.sqrt(math.pow(x - wx, 2) + math.pow(y - wy, 2)) < dist then
          if self:checkForTrapAtMapXYZeroIndexed(x, y, guaranteed) then
            found_trap = true
          end

          self:checkForSecretDoorAtMapXYZeroIndexed(x, y, guaranteed)
          if show_effects then
            local ex, ey = self.map:convertMapXYToWorldXY(x, y)
            self.particleManager:addParticleEffect("revealed", CVector(ex, ey))
          end
  --      end
      end
    end
  else
    guaranteed = true -- We've done away with fractional checks
    local max_dist = math.min(self:getPlayerViewDistance(), self:getLightDistance())

    local perception_distance = 1 + math.floor(playerStats.perception / 10)
    perception_distance = math.min(perception_distance, max_dist)

    for y = my - perception_distance, my + perception_distance do
      for x = mx - perception_distance, mx + perception_distance do
--        if math.sqrt(math.pow(x - wx, 2) + math.pow(y - wy, 2)) < dist then
          if self.map:getIsVisibleAndLitOrFeltXYZeroIndexed(x, y) then
            if self:checkForTrapAtMapXYZeroIndexed(x, y, guaranteed) then
              found_trap = true
            end
          end
--        end
      end
    end
  end

  -- Perform a 1-tile check around the player with GUARANTEED trap discovery
  guaranteed = true
  for y = my - 1, my + 1 do
    for x = mx - 1, mx + 1 do
      if self.map:getIsVisibleAndLitOrFeltXYZeroIndexed(x, y) then
        if self:checkForTrapAtMapXYZeroIndexed(x, y, guaranteed) then found_trap = true end
      end
    end
  end

  if found_trap then
    G_playSFXRSound("spotted_hidden")
  end
end

------------------------------------------------------------------------------------
function G_stateGame:performFishCheck()
  if not playerStats.isFishPresent then
    return
  end

  local pos = self.actorManager.player.position:clone()

  local max_dist = 4
  local dx = math.abs(pos.x - playerStats.fishPositionX)
  local dy = math.abs(pos.y - playerStats.fishPositionY)
  if dx < max_dist and dy < max_dist then
    self.particleManager:addParticleEffect("ripple", CVector(playerStats.fishPositionX, playerStats.fishPositionY), 0, nil)
    local volume = 1 - math.min(1, math.min(dx, dy) / max_dist)
    volume = math.max(0.1, volume)
    G_playSFXRSound("water_droplet", volume)
  end
end
------------------------------------------------------------------------------------
---
function G_stateGame:performOverworldFeatureCheck()
  local pos = self.actorManager.player.position:clone()
  if self:isWorldOutside() then
    local xys = {}
    local offset = CVector(.08, -.08)

    local found_ruin = false
    for _, dir_xy in ipairs(tools.around9) do
      local nx = pos.x + dir_xy[1]
      local ny = pos.y + dir_xy[2]
      if self:isMinorRuinAtWorldXY(nx, ny) then
        if self.map:getRootAtWorldXYZeroIndexed(nx, ny) ~= "lesserRuin" then
          LogInfo("Discovered Ruin at: " .. nx .. "," .. ny)
          local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(nx, ny)
          self.map:setCellOnlyByNameXYZeroIndexed(mx, my, "lesserRuin")

          if not self:hasVisitedRuin(nx, ny) then
            self:recordVisitingRuin(nx, ny)
            self.particleManager:addParticleEffect("revealed", CVector(nx, ny))
            self:increasePlayerFunStat("ruinsFound", 1)
          end

          found_ruin = true
        end
      end
    end

    if found_ruin then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Found Lesser Ruins!", colourList[WHITE])
      G_playSFXRSound("spotted_hidden")
    end

    local show_query = false
    show_query = show_query or self:isHerbAtWorldXY(pos.x, pos.y)

    -----------------------------------
    -- Detect kindling one tile away
    local found_kindling = false
    for _, dir_xy in ipairs(tools.aroundNSEW) do
      local nx = pos.x + dir_xy[1]
      local ny = pos.y + dir_xy[2]
      if self:isKindlingAtWorldXY(nx, ny) then
        xys[nx .. ":" .. ny] = CVector(nx, ny) -- Put this in a dictionary to remove repetitions
        found_kindling = true
      end
    end

    for _, xy in pairs(xys) do
      self.particleManager:addParticleEffect("kindling_exists", xy + offset, 0, nil)
    end

    if self:isKindlingAtWorldXY(pos.x, pos.y) then
      self:tutorial("kindling_here")
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Kindling here!", colourList[WHITE])
    elseif found_kindling then
      --      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Kindling nearby!", colourList[WHITE])
      self:tutorial("kindling_nearby")
    end

    -- Detect herbs one tile away
    xys = {}
    local found_herb = false
    for _, dir_xy in ipairs(tools.around8) do
      local nx = pos.x + dir_xy[1]
      local ny = pos.y + dir_xy[2]
      if self:isHerbAtWorldXY(nx, ny) then
        xys[nx .. ":" .. ny] = CVector(nx, ny)
        found_herb = true
      end
    end

    for _, xy in pairs(xys) do
      self.particleManager:addParticleEffect("herb_exists", xy + offset, 0, nil)
    end

    if self:isHerbAtWorldXY(pos.x, pos.y) then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Herb here!", colourList[WHITE])
    elseif found_herb then
      self:tutorial("herbs")
      --      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Herb nearby!", colourList[WHITE])
    end

    -- Detect herbs one tile away
    xys = {}
    local found_berry = false
    for _, dir_xy in ipairs(tools.around8) do
      local nx = pos.x + dir_xy[1]
      local ny = pos.y + dir_xy[2]
      if self:isBerryAtWorldXY(nx, ny) then
        xys[nx .. ":" .. ny] = CVector(nx, ny)
        found_berry = true
      end
    end

    for _, xy in pairs(xys) do
      self.particleManager:addParticleEffect("berry_exists", xy + offset, 0, nil)
    end

    if self:isBerryAtWorldXY(pos.x, pos.y) then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Berry here!", colourList[WHITE])
    elseif found_berry then
      self:tutorial("berries")
      --      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Herb nearby!", colourList[WHITE])
    end

    -- Devotional Tears
    xys = {}
    local found_tear = false
    local found_tear_here = false
    for i, dir_xy in ipairs(tools.around9) do
      local nx = pos.x + dir_xy[1]
      local ny = pos.y + dir_xy[2]

      if self:isTearAtWorldXY(nx, ny) then
        if i == 1 then
          found_tear_here = true
        end
        xys[nx .. ":" .. ny] = CVector(nx, ny)
        found_tear = true
      end
    end

    if found_tear then
      if found_tear_here then
        self:addRisingTextToActorWithID(self.actorManager.player.ID, "Something is here!", colourList[WHITE], nil, nil, nil, nil)
      else
        --        self:addRisingTextToActorWithID(self.actorManager.player.ID, "Something odd is nearby!", colourList[WHITE])
      end

      for _, xy in pairs(xys) do
        self.particleManager:addParticleEffect("question_mark", xy + offset, 0, nil)
      end
    end

    xys = {}
    local found_witch_herb = false
    local found_witch_herb_here = false

    for i, dir_xy in ipairs(tools.around9) do
      local nx = pos.x + dir_xy[1]
      local ny = pos.y + dir_xy[2]

      if self:isWitchesHerbAtWorldXY(nx, ny) then
        if i == 1 then
          found_witch_herb = true
        end
        xys[nx .. ":" .. ny] = CVector(nx, ny)
        found_witch_herb = true
      end
    end

    if found_witch_herb then
      if found_witch_herb_here then
        self:addRisingTextToActorWithID(self.actorManager.player.ID, "A strange plant is here!", colourList[WHITE], nil, nil, nil, nil)
      else
        --        self:addRisingTextToActorWithID(self.actorManager.player.ID, "You see a strange plant nearby!", colourList[WHITE])
      end

      for _, xy in pairs(xys) do
        self.particleManager:addParticleEffect("herb_exists", xy + offset, 0, nil)
      end
    end

    --------------------
    xys = {}
    -- local range = G_Globals.huntDetectionDistanceNormal
    local range = G_Globals.huntDetectionDistanceWolf

    local d = self:getAnimalProximity(playerStats.foodAnimal, pos.x, pos.y)
    if d == 0 then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Prey here!", colourList[WHITE])
      self:tutorial("prey_here")
    elseif d == 1 then
      --      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Prey nearby!", colourList[WHITE])
    end

    if d < range then
      if d < 3 then
        self:tutorial("hunting")
      end
      xys[playerStats.foodAnimal.position.x .. ":" .. playerStats.foodAnimal.position.y] = CVector(playerStats.foodAnimal.position.x, playerStats.foodAnimal.position.y)
    end

    if not self.speechArea:isPropertyNonZero("killed_sleathen") then
      if self:getAnimalProximity(playerStats.sleathen, pos.x, pos.y) < range then
        xys[playerStats.sleathen.position.x .. ":" .. playerStats.sleathen.position.y] = CVector(playerStats.sleathen.position.x, playerStats.sleathen.position.y)
      end
    end

    for _, xy in pairs(xys) do
      self.particleManager:addParticleEffect("pawprint", xy + offset, 0, nil)
    end
  end
end

------------------------------------------------------------------------------------
function G_stateGame:setSafetyMode(b, silent)
  self.safetyModeOn = b
  if not silent then
    if self.safetyModeOn then
      self:addText("{col1}Friendly: {white}Bumping allies is {col1}safe.")
    else
      self:addText("{col1}Unfriendly: {white}Bumping allies {col1}harms{white} them.")
    end
  end
end

--------------------------------------------------------
function G_stateGame:initialiseSafetyMode()
  self:setSafetyMode(true)
end

------------------------------------------------------------------------------------
function G_stateGame:isPlayerInTheMiddleOfTargeting()
  return self.isTargetingLocation or self.isTargetingDirection
end

------------------------------------------------------------------------------------
function G_stateGame:processActionKeys()
  local player = self.actorManager.player
  self.pendingActionData = nil
  local do_error = false
  for i, key in ipairs(G_ShortcutInputs) do
    if (G_Input.isPressed(key) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("MainGame", key, 1))
    and not self.showCharacterPanel  then
      G_MouseHandler.eatClick(1)
--      tools.log(LOG_NAME, G_FixedFrame .. " - UseShortcut:" .. key)
      local skill = self.skillTree.skillBindings[i]
      if skill ~= nil then
        if self.actorManager.player.isNegated then
          self:addRisingTextToActorWithID(self.actorManager.player.ID, "Negated!", colourList[WHITE])
          self:addText("Gifts not usable while {col1}Negated{white}!")
          G_playSFXRSound("error")
          return
        else
          local is_outside = self:isWorldOutside()
          local data = self.actorManager.actionClass:getActionDataWithName(skill)
          if (data.canUseInOverworld or not is_outside) or (player.isSailing and is_outside and data.canUseAsShip) then
            --          if self.actorManager.player:getIsCooldownFinished(skill) then
            self:playerInitiatingAction(skill)
            return
          end
        end
        do_error = true
      elseif self.inventoryPanel.inventoryBindings[i] ~= nil then
        local is_outside = self:isWorldOutside()
        local data = self.inventoryPanel:getInventoryObjectWithBinding(i)
        if (data.canUseInOverworld or not is_outside) or (player.isSailing and is_outside and data.canUseAsShip) then
          self.inventoryPanel:useInventoryObjectWithBinding(i)
          return
        end
        do_error = true
      end
    end
  end

  if do_error then
    --    self:openAlertBox("Can't do that in the overworld!")
    self:addRisingTextToActorWithID(player.ID, "Cannot use this ability in the Overworld view.", colourList[WHITE])
    G_playSFXRSound("error")
  end
end

------------------------------------------------------------------------------------
function G_stateGame:playerInitiatingAction(id, range_override, item_data)
  if self.isAnimationBlocking then return false end

  local action_data = self.actorManager.actionClass:getActionList()
  local data = action_data[id]

  G_playSound("button_click_120_percent")

  local distance = data.distance
  if range_override then
    distance = range_override
  end

  if data.god ~= nil then
    if playerStats.cursedByGods[data.god] then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "You are cursed by this God!", colourList[WHITE])
      G_playSFXRSound("error")
      return false
    end
  end


  if self.actorManager.actionClass:doesPlayerHaveEnoughEnergyForActionWithName(self.actorManager.player, id) then
    if data.targetingType == "location" then
      self.pendingActionData = { id = id, distance = distance or 1, radius = data.radius or 0, name = data.name,
          noPrediction = data.noPrediction, object = item_data, creatureBlocksTarget = data.creatureBlocksTarget,
          playerDoesNotBlockTarget = data.playerDoesNotBlockTarget, showArc = data.showArc, showLine = data.showLine,
          passThroughLockedDoors = data.passThroughLockedDoors, anyFloorTile = data.anyFloorTile, passThroughWater = data.passThroughWater}
      self:startTargetingLocation(distance)
    elseif data.targetingType == "direction" then
      self.pendingActionData = { id = id, distance = distance or 1, isBlockedByWalls = data.isBlockedByWalls,
          name = data.name, object = item_data, passThroughLockedDoors = data.passThroughLockedDoors,
          passThroughCreatures = data.passThroughCreatures, anyFloorTile = data.anyFloorTile, passThroughWater = data.passThroughWater}
      self:startTargetingDirection()
    else
      self.actorManager.player:performActionWithNameAndTargets(id, self.actorManager.player.target)
      self.actorManager.player:deteriorateItem(item_data)
    end
  else
    G_playSFXRSound("error")
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Not enough energy!", colourList[WHITE])
    self:addText("Not enough energy to use: {col1}" .. data.name .. "{white}!")
  end
end

------------------------------------------------------------------------------------
function G_stateGame:toggleSneak()
  local player = self.actorManager.player
  playerStats.isSneaking = not playerStats.isSneaking

  self.actorManager:performActionWithActor("wait", player) -- Done to stop people toggling it on just before an attack
  self:updateLampStatus(not playerStats.isSneaking)

  if playerStats.isSneaking then
    self:addRisingTextToActorWithID(player.ID, "Quiet: ON", colourList[WHITE])
    G_playSFXRSound("stealth_on")
  else
    self:addRisingTextToActorWithID(player.ID, "Quiet: OFF", colourList[WHITE])
    G_playSFXRSound("stealth_off")
  end
end

------------------------------------------------------------------------------------
function G_stateGame:processTotalTextStackKeyPresses()
  self.maxTotalTextStackCursorPosition = #self.totalTextStack - self.totalTextBoxStack:getMaxLinesDisplayed() + 1

  local step = 1

  if G_Input.isDown(IM_INPUT.speed_scroll) then
    step = 21
  end

--  print(G_Frame .. " Step: " .. step)

  local key_u = G_Input.getPressedTime(IM_INPUT.scroll_up)
  local key_d = G_Input.getPressedTime(IM_INPUT.scroll_down)

  if key_u > 8 or key_d > 8 then
    step = step + (math.max(key_u, key_d) - 8)
  end

  if G_Input.isPressedOrRepeating(IM_INPUT.scroll_up) then
    self.totalTextStackCursor = math.min(self.totalTextStackCursor + step, self.maxTotalTextStackCursorPosition)
    self:updateTotalTextStack()
    G_playSound("button_click_80_percent")
    return true
  elseif G_Input.isPressedOrRepeating(IM_INPUT.scroll_down) then
    self.totalTextStackCursor = math.max(self.totalTextStackCursor - step, 0)
    self:updateTotalTextStack()
    G_playSound("button_click_80_percent")
    return true
  elseif G_Input.isPressed(IM_INPUT.cancel) or G_Input.isPressed(IM_INPUT.text) or G_MouseHandler.getClick(2) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("TotalTextStack", "exit", 1) then
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(2)
    self.isTotalTextStackOn = false
    G_MouseHandler.removeRegionWithLabel("TotalTextStack")
    self.scrollbar = nil
    G_playSound("page_close_80_percent")
    return true
  end

  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CInventoryPanel", "left", 1) then
    G_MouseHandler.eatClick(1)
    return self:moveCategory(-1)
  end

  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CInventoryPanel", "right", 1) then
    G_MouseHandler.eatClick(1)
    return self:moveCategory(1)
  end

  self:processTotalTextStackMouse()
end
--------------------------------------------------------------
function G_stateGame:processTotalTextStackMouse()
  local new_scroll = scrollbar_manager.calculateScrollYFromPressedMousePosition(self.scrollbar)

  if not scrollbar_manager.isActive(self.scrollbar) then
    G_MouseHandler.eatWheelMovedY()
    G_MouseHandler.eatTotalWheelMovedY()
  end

  if not new_scroll then
    local wm = G_MouseHandler.getWheelMovedY()
    if wm ~= 0 then
      G_MouseHandler.eatWheelMovedY()
      self.totalTextStackCursor = math.clamp(self.totalTextStackCursor - wm, 0, self.maxTotalTextStackCursorPosition)
      self:updateTotalTextStack()
      return
    end
  end

  if new_scroll then
    self.totalTextStackCursor = self.maxTotalTextStackCursorPosition - new_scroll + 1
    self:updateTotalTextStack()
   end
end

------------------------------------------------------------------------------------
function G_stateGame:processUICategoryKeys()
  G_Keyboard.speedKeysInList({ "left", "right", G_Globals.keyLeft, G_Globals.keyRight}, G_Globals.keyFastRepeatFrameDelay)

  if G_Input.isPressedOrRepeating(IM_INPUT.left) then
    self.UICategoryIndex = tools.dec(self.UICategoryIndex)
    self:wrapUICategoryIndex()
    G_playSound("button_click_80_percent")
    return true
  elseif G_Input.isPressedOrRepeating(IM_INPUT.right) then
    self.UICategoryIndex = tools.inc(self.UICategoryIndex)
    self:wrapUICategoryIndex()
    G_playSound("button_click_80_percent")
    return true
  end

  local clicked_cat = false
  for i, v in ipairs(G_stateGame.UICategories) do
    if (G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("UICategories", v, 1)) and not self.showCharacterPanel then
      self.UICategoryIndex = i
      clicked_cat = true
      G_MouseHandler.eatClick(1)
      G_playSound("button_click")
      break
    end
  end

  if G_Input.isPressed(IM_INPUT.confirm) or clicked_cat then
    if G_stateGame.UICategories[self.UICategoryIndex] == "Inventory" and self.isAnimationBlocking then
      if self.isAnimationBlocking then
        G_playSFXRSound("error")
        self:openAlertBox("You cannot look in your pack while you are attacking or being attacked.")
        return true
      end
    else
      local cat = G_stateGame.UICategories[self.UICategoryIndex]

      self:toggleIsTopMenuOpen()

      if cat == "Character" then
        self.showCharacterPanel = true
        G_playSound("page_open")
        return true
      elseif cat == "Inventory" then
        self:setIsInventoryPanelOpen(not self.inventoryPanel.isOpen)
        return true
      elseif cat == "Notes" then
        self:setIsNotePanelOpen(not self.notePanel.isOpen)
        return true
      elseif cat == "Map" then
        if not self.isMapOpen then
          self:toggleMap()
          G_playSound("page_open") -- Opening map
          return true
        end
      elseif cat == "Gods" then
        self:setIsSkillTreeOpen(true)
        return true
      elseif cat == "Options" then
        self:openOptionsScreen()
        return true
      end
    end
  end

  if G_MouseHandler.getClick(1) then
    G_MouseHandler.eatClick(1)
    self:setIsTopMenuOpen(false)
    G_playSound("button_click_80_percent")
  end

end

----------------------------
G_DrawCycle = false
function G_stateGame:draw()
  if G_EnableInstrumentation then
    G_stateGame.draw = prof.instrumentFunc("stateGame.draw")
  end

  G_DrawCycle = true
  if G_NoDraw then return end

  -- Just draw a spinning cursor if we're adding levels
--  if self.creatingDungeon then
--   G_showDungeonGenerationInformation(self.creatingDungeon)
--    return
--  end
--  G_stopShowingDungeonGenerationInformation()

  -- love.graphics.clear(0, 0, 0, 1)

  local l = math.max(self.characterPanel.fraction, self.leftHandUIFraction)
  local wx = math.lerp(G_NoGUIWorldOffsetX, G_WithGUIWorldOffsetX, l)
  local wy = G_WorldDisplayY - 48

  self:drawWorldDisplay(wx, wy)

  local is_major_sequence_playing = self.badEndingSequence or self.goodEndingSequence or self.finalSequence

  if self.tileScreenManager.zoomFraction == 0 and not is_major_sequence_playing then
    if G_JoystickOn then
      local vec = G_Input.getVectorFromStick(2)

      if vec and (vec.x ~= 0 or vec.y ~= 0) then
        self.targetVec.x = (self.targetVec.x * 0.7) + (vec.x * 0.3)
        self.targetVec.y = (self.targetVec.y * 0.7) + (vec.y * 0.3)

        local size = G_JoystickTargetingLineSize
        local sx, sy = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, self.actorManager.player.drawPosition.x, self.actorManager.player.drawPosition.y, wx + 48, G_WorldDisplayY)

        sx = sx - G_Globals.halfTileSize
        sy = sy - G_Globals.halfTileSize
        local ex = sx + self.targetVec.x * size
        local ey = sy + self.targetVec.y * size
        love.graphics.setColor(1,1,1,1)
        local dash = 5
        local gap = 15
        local offset = math.floor(G_FixedFrame) % 20

        tools.rawDashLine(sx, sy, ex, ey, dash, gap, offset)
        love.graphics.draw(G_FourDotSprite, ex, ey, G_Frame / 20, 2, 2, 7, 7)
      else
        self.targetVec.x = 0
        self.targetVec.y = 0
      end
    else
      self.targetVec.x = 0
      self.targetVec.y = 0
    end


    self:drawTargetCursor(wx, wy)
    self:drawShipDirectionHintCursor(wx, wy)
    self:drawHealthBars(wx, wy)
    self:drawFineBars(wx, wy)
  end

  local buffer = 20
  if self.runningTime > buffer then
    local time = tools.roundTo1DP((math.max(0, self.runningTime - buffer)) / 10)
    local x = G_WorldDisplayX + 30
    local y = G_WorldDisplayHeight - 25
    local w = G_WorldDisplayWidth - 30

    if self.leftHandUIFraction < 1 then
      x = G_WorldDisplayX
      y = 0
      w = G_Globals.screenWidth - 30
    end
    love.graphics.printf("Slowed: " .. time, x, y, w, "center")
  end

  self:drawRisingText(wx, wy)
  if not self.isGameOver and not is_major_sequence_playing then
    local fine = self.villageSim:getFine(self.currentWorldName)
    local grievance_box_y = G_WorldDisplayY + 28
    if self.actorManager.player.target and self.actorManager.player.target.grievance > 0 then
      love.graphics.setColor(0, 0, 0, 0.7)
      love.graphics.rectangle("fill", wx, grievance_box_y, G_WorldDisplayWidth, 24)
      local col = tools.cloneRGBA(G_getStrobeColour(STROBE_RED_XY, G_FixedFrame / 10))

      love.graphics.setColor(col)
      love.graphics.printf("Aggrieved! Pay " .. self.actorManager.player.target.grievance .. " Guineas to make amends!", wx, G_WorldDisplayY + 30, G_WorldDisplayWidth, "center")
    elseif fine > 0 then
      love.graphics.setColor(0, 0, 0, 0.7)
      love.graphics.rectangle("fill", wx, grievance_box_y, G_WorldDisplayWidth, 24)
      local col = tools.cloneRGBA(G_getStrobeColour(STROBE_RED_XY, G_FixedFrame / 10))
      love.graphics.setColor(col)

      if fine < G_Globals.fineConsideredCapitalCrime then
        love.graphics.printf("Fined! Pay a guard " .. fine .. " Guineas to clear your name!", wx, grievance_box_y + 2, G_WorldDisplayWidth, "center")
      else
        love.graphics.printf("Wanted! Pay a guard " .. fine .. " Guineas to clear your bounty!", wx, grievance_box_y + 2, G_WorldDisplayWidth, "center")
      end
    end

    if not self.safetyModeOn then
      love.graphics.setColor(0, 0, 0, 0.7)
      love.graphics.rectangle("fill", wx, 0, G_WorldDisplayWidth, 24)

      love.graphics.setColor(G_getStrobeColour(STROBE_RED_XY, G_FixedFrame / 10))

      love.graphics.printf("Safety: Off!", wx, 0, G_WorldDisplayWidth, "center")
      self:tutorial("friendly_fire")
    elseif not self.isTopMenuOpen and not self.speechArea.isOpen and self.currentWorldData.hasLaw then
    end
  end

  if self.isTopMenuOpen == false and not self.speechArea.isOpen then
    local panel_x = G_CharacterDisplayWidth * math.max(self.leftHandUIFraction, self.characterPanel.fraction)
    self:drawLeftPanelKeyArc(panel_x, G_Globals.screenHeight - G_OpenLeftHandPanelIconHeight)

    if self:getDungeonRootNameFromFilename(self.currentWorldName) == "dungeon6" and not self.currentWorldData.isFinalBoss then
      local y = 3
      local str = "Next wave: " .. self:getTimeUntilNextArenaWave()
      love.graphics.setColor(0, 0, 0,1)
      love.graphics.printf(str, 0, y + 2, G_Globals.pixelWidth, "center")
      love.graphics.printf(str, -2, y, G_Globals.pixelWidth, "center")
      love.graphics.printf(str, 2, y, G_Globals.pixelWidth, "center")
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.printf(str, 0, y, G_Globals.pixelWidth, "center")
    end
  end


  if self.leftHandUIFraction > 0 then
    self:drawLeftHandGUI()
  else
     ---------------------------------------------------------------------
     if self.characterPanel.fraction == 0 and self.leftHandUIFraction == 0 then
      if not self.speechArea.isOpen then
          self:drawMinimalistUI()
      end
    end
    ---------------------------------------------------------------
    if not self.speechArea.isOpen then
        local bar_width = 20
        self:drawMinimalistStatusEffects(2, G_Globals.minimalistStatusEffectIconYStart, bar_width)
    end
  end

  self.characterPanel:draw()
  self:drawRightHandGUI()

  if G_WizardModeOn then
    if love.keyboard.isDown("]") then
      love.graphics.setColor(0, 0, 0, .7)
      love.graphics.rectangle("fill", 0, 0, G_Globals.pixelWidth, G_Globals.pixelHeight)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.setFont(G_Globals.beebTileFont)
      love.graphics.print(achievements.getAsText(), 5, 20)
      love.graphics.setFont(G_Globals.mainFont)
    end

    if love.keyboard.isDown("\\") or love.keyboard.isDown("/") then
      love.graphics.setColor(0, 0, 0, .7)
      love.graphics.rectangle("fill", 0, 0, G_Globals.pixelWidth, G_Globals.pixelHeight)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.setFont(G_Globals.beebTileFont)
      love.graphics.print(G_Globals.debugString, 5, 20)
      love.graphics.setFont(G_Globals.mainFont)

      if love.keyboard.isDown("\\") then
        self:drawDoorDebugInfo(wx, wy)
        self:drawTriggerDebugInfo(wx, wy)
        love.graphics.setColor(1, 1, 0, 1)
      else
        love.graphics.setColor(1, 1, 1, 1)
        self:drawActorDebugInfo(wx, wy)
        self:drawCommotionDebugInfo(wx, wy)
      end
    end

    self:drawActorAvailableTime(wx, wy)

    if love.keyboard.isDown("f2") then
      self:drawMapDebug(wx, wy)
    end
  end

  if self.sellPanel:isBlockingKeypresses() == false
      and self.buyPanel:isBlockingKeypresses() == false
      and self.inventoryPanel:isBlockingKeypresses() == false
      and self.skillTree:isBlockingKeypresses() == false
      and self.notePanel:isBlockingKeypresses() == false then

    self.speechArea:draw(wx, 0)
  end

  self.skillTree:draw()

  self.multiChoiceBox:draw(self.skillTree.isOpen)
  self.confirmBox:draw()
  self.textInputBox:draw()
  self.numberInputBox:draw()

  self.alertBox:draw()

  if not self.isTotalTextStackOn
  and not self.badEndingSequence
  and not self.goodEndingSequence
  and not self.finalSequence
  and not self.isGameOver then
    self.tutorialBox:draw(wx, wy)
  end

  love.graphics.setColor(1, 1, 1, 1)

  if G_DebugMode then
    if math.floor(G_FixedFrame / 50) % 2 == 0 then
      tools.drawOutlinedText("Debugging: " .. self.playerTurns, 0, 0)
    end
  end


  if self.badEndingSequence then
    self:drawBadEndingSequence()
  end

  if self.goodEndingSequence then
    self:drawGoodEndingSequence()
  end

  if self.finalSequence then
    self:drawFinalSequence()
  end

  if self.isGameOver then
    self:drawGameOver(wx, 0)
  end

  if self.isVictorious then
    self:drawVictory()
  end

  if self.isOnFerry then
    self:drawFerry()
  end

  if self.isSleeping then
    self:drawSleep()
  end

  --  if self.runningTime > 0 then love.graphics.print("RUNNING: " .. self.runningTime, 200, 200); print("Time:" .. self.runningTime) end

  love.graphics.setColor(1, 1, 1, self.whiteFlashFraction * 0.8)
  love.graphics.rectangle("fill", 0, 0, G_Globals.screenWidth, G_Globals.screenHeight)
  love.graphics.setColor(0, 0, 0, 1)

  self:drawCorruption()
  ------------------------------------------------------------------------

  love.graphics.setColor(1, 1, 1, 1)

  self.slowTextDrawer:draw()

  if G_showFPS then
    if self.fixedUpdateTime then
      if not G_maxFixedUpdateTime then G_maxFixedUpdateTime = self.fixedUpdateTime end
      if G_maxFixedUpdateTime < self.fixedUpdateTime  then G_maxFixedUpdateTime = self.fixedUpdateTime else G_maxFixedUpdateTime = math.max(0, G_maxFixedUpdateTime - 0.00001) end

      love.graphics.print("Fixed update time: " .. string.format("%.2f milliseconds, MAX: %2f", self.fixedUpdateTime * 1000, G_maxFixedUpdateTime * 1000), G_WorldDisplayX, 32)
    end
  end

  ------------------------------------------------------------------------
  -- Draw save message
  if self.checkpointMessageFraction > 0 then
    local index = G_Strobes[STROBE_WHITE_RED_X][1 + math.floor(G_FixedFrame / 4) % 4]

    local x = G_Globals.screenWidth - 36 -- math.floor(math.lerp(G_Globals.screenWidth - 100, G_CharacterDisplayWidth + (G_Globals.screenWidth - G_CharacterDisplayWidth) / 2, self.leftHandUIFraction))
    local y = G_Globals.screenHeight - 38

    local anim = 1 + math.floor(G_FixedFrame / 10) % #self.cassetteIcon
    love.graphics.setColor(0,0,0,1)
    love.graphics.rectangle("fill", x-28, y-30, 60, 40)

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.draw(self.cassetteIcon[anim], x, y, 0, 2, 2, 12, 12)
    love.graphics.setColor(1,1,1,1)
  end

  if not self.badEndingSequence and not self.goodEndingSequence and not self.finalSequence and not self.isGameOver then

    if self.leftHandUIFraction == 0 and self.characterPanel.fraction == 0 then
      self:drawMainFadeText(wx, -50)
    end

    self:drawCursor()
    G_VirtualKeyboard.draw()
  end

  love.graphics.setColor(1,1,1,1)

  if self.isShowingHelp then
    -- Set up a new coloured box
    if not self.tipTextBox then
      self.tipTextBox = CTextBox:new(G_Globals.mainFont, "", colourList[WHITE], {0,0,0,0}, 600, 400, false, "left")
--      self.tipTextBox:shrinkToFit()
    end

    if not self.helpTextObject then
      self.helpText = love.graphics.newText(G_Globals.mainFont, "")

      if self.leftHandUIFraction == 0 then
        self.helpText:addf({G_SecondaryColour, "Gods Status", {1,1,1,1}, ": Dots are unspent ", G_SecondaryColour, "Devotion", {1,1,1,1}, ", icons fill as ", G_SecondaryColour, "Sin", {1,1,1}, " rises"}, 1280, "left", 201, 3, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Health",      {1,1,1,1}, ": You die when it reaches zero"},                                             1280, "left", 41, 43, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Poise",       {1,1,1,1}, ": protects ", G_SecondaryColour, "Health"},                                   1280, "left", 41, 68, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Energy",      {1,1,1,1}, ": spent when using ", G_SecondaryColour, "Skills"},                           1280, "left", 41, 93, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Food",        {1,1,1,1}, ": alters the speed of ", G_SecondaryColour, "Poise", {1,1,1,1}, " recharge"}, 1280, "left", 41, 118, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Oil",         {1,1,1,1}, ": Fuel for the ", G_SecondaryColour, "Amberbane Ward"},                       1280, "left", 41, 142, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Ammo",        {1,1,1,1}, ": arrows, stones etc. for your ", G_SecondaryColour, "Ranged Weapon"},        1280, "left", 41, 166, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Moon-phase", {1,1,1,1}, " and ", G_SecondaryColour, "Clock"},                                           1280, "left", 70, 192, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Current\nStatus\nChanges"},                                                                             1280, "left", 30, 392, 0, 1, 1)

        self.helpText:addf({{1,1,1,1},          "Open ", G_SecondaryColour, "Top Menu"                                  }, 400, "right", 1162-405, 1, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour,  "Wait ", {1,1,1,1}, "a turn"                                            }, 400, "right", 1162-405, 32, 0, 1, 1)
        self.helpText:addf({{1,1,1,1},          "Fire ", G_SecondaryColour, "Ranged Weapon"                             }, 400, "right", 1162-405, 106, 0, 1, 1)
        self.helpText:addf({{1,1,1,1},          "Toggle ", G_SecondaryColour, "Quiet Mode\n", {1,1,1,1}, "(Move slowly and stealthily)"}, 400, "right", 1162-405, 183, 0, 1, 1)
        self.helpText:addf({{1,1,1,1},          "Cycle through ", G_SecondaryColour, "Targets"                          }, 400, "right", 1162-405, 261, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour,  "Safety\n", {1,1,1,1},"(Toggles hurting Allies)"                 }, 400, "right", 1162-405, 336, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour,  "Swap ", {1,1,1,1},"position with a neighbour"                          }, 400, "right", 1162-405, 413, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour,  "Yell ", {1,1,1,1}, "something"                                         }, 400, "right", 1162-405, 488, 0, 1, 1)
        self.helpText:addf({{1,1,1,1},          "View the ", G_SecondaryColour, "Text Log"                              }, 400, "right", 1162-405, 566, 0, 1, 1)
        self.helpText:addf({{1,1,1,1},          "Perform a", G_SecondaryColour, " Default Action"                        }, 400, "right", 1162-405, 644, 0, 1, 1)
        self.helpText:addf({{1,1,1,1}, "User Defined Shortcuts"                                                         }, 272, "center", 630-136, 682, 0, 1, 1)
      else
        self.helpText:addf({{1,1,1,1},          "Open ", G_SecondaryColour, "Top Menu"                                  }, 392, "right", 1162-405, 1, 0, 1, 1)

        self.helpText:addf({G_SecondaryColour, "Moon-phase", {1,1,1,1}, " and ", G_SecondaryColour, "Clock"}, 1280, "left", 148, 27, 0, 1, 1)

        self.helpText:addf({G_SecondaryColour, "Health"},1280, "left", 36,    58,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Poise"}, 1280, "left", 312,   58,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Energy"},1280, "left", 448,   58,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Food"},  1280, "left", 36,    86,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Oil"},   1280, "left", 174,   86,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Speed"}, 1280, "left", 312,   86,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Ammo"},  1280, "left", 448,   86,   0, 1, 1)

        self.helpText:addf({G_SecondaryColour, "Guineas", {1,1,1},  ": your money"},  1280, "left", 32,   114,   0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Gods Status", {1,1,1,1}, ": Dots are unspent ", G_SecondaryColour, "Devotion", {1,1,1,1}, ",\nicons fill as ", G_SecondaryColour, "Sin", {1,1,1}, " rises"}, 1280, "left", 150, 138, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Current Status Changes"}, 1280, "left", 174, 210, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Text Log"},               1280, "left", 228, 340, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "Main Action Shortcuts"},  1280, "left", 188, 480, 0, 1, 1)
        self.helpText:addf({G_SecondaryColour, "User Defined Shortcuts"}, 1280, "left", 184, 615, 0, 1, 1)

        -- Left half
        self.helpText:addf({G_SecondaryColour, "Health\nPoise\nEnergy\nFood\nOil\nSpeed\nAmmo"},80, "right", 672,   58,   0, 1, 1)
        -- Right half
        local str = {{1,1,1}, ": you die when this reaches 0\n: protects ", G_SecondaryColour, "Health\n", {1,1,1,1},
        ": spent when using ", G_SecondaryColour, "Skills\n", {1,1,1,1}, ": alters the speed of ", G_SecondaryColour, "Poise", {1,1,1,1}, " recharge\n",
        ": Fuel for the ", G_SecondaryColour, "Amberbane Ward\n", {1,1,1,1}, ": how quickly you perform actions\n: Ammunition for ", G_SecondaryColour, "Ranged Weapons"}
        self.helpText:addf(str, 2000, "left", 752, 58,   0, 1, 1)

        -- Left half
        self.helpText:addf({G_SecondaryColour, "Health\nPoise\nEnergy\nFood\nOil\nSpeed\nAmmo"},80, "right", 672,   58,   0, 1, 1)
        -- Right half
        local str2 = {{1,1,1}, ": you die when this reaches 0\n: protects ", G_SecondaryColour, "Health\n", {1,1,1,1},
        ": spent when using ", G_SecondaryColour, "Skills\n", {1,1,1,1}, ": alters the speed of ", G_SecondaryColour, "Poise", {1,1,1,1}, " recharge\n",
        ": Fuel for the ", G_SecondaryColour, "Amberbane Ward\n", {1,1,1,1}, ": how quickly you perform actions\n: Ammunition for ", G_SecondaryColour, "Ranged Weapons"}
        self.helpText:addf(str2, 2000, "left", 752, 58,   0, 1, 1)

        self.helpText:addf({G_SecondaryColour, "Ranged\nWait\nQuiet\nTarget\nSafety\nSwap\nYell"},180, "right", 572,   500,   0, 1, 1)
        local str3 = {{1,1,1}, ": fire your ", G_SecondaryColour, "Ranged Weapon\n", {1,1,1}, ": do nothing for a turn\n: toggle ", G_SecondaryColour, "Quiet Mode", {1,1,1}, " for stealth\n: cycle through", G_SecondaryColour, " Targets\n", {1,1,1},
        ": toggle ability to hurt allies\n: switch position with someone else\n: shout something out loud"}
        self.helpText:addf(str3, 2000, "left", 752, 500,   0, 1, 1)
      end
    end

    local tips_x = 196
    local tips_y = 300

    if G_PlatformType == PLATFORM_TYPE.switch or G_DebugForceToSwitchPlatform then
      self.tipTextBox:setText(G_Globals.helpTextSwitch, "left")
    elseif G_JoystickOn then
      self.tipTextBox:setText(G_Globals.helpTextJoystick, "left")
    elseif G_MouseHandler.mouseOn then
      self.tipTextBox:setText(G_Globals.helpTextMouse, "left")
    else
      self.tipTextBox:setText(G_Globals.helpTextKeyboard, "left")
    end

    if self.leftHandUIFraction == 0 then
      love.graphics.draw(self.helpImageFullScreenUI)
      love.graphics.draw(self.helpText)
    else
      love.graphics.draw(self.helpImageOldSchoolUI)
      love.graphics.draw(self.helpText)
      tips_x = 604
      tips_y = 252
    end

    self.tipTextBox:draw(tips_x, tips_y, 1, true)
  else
    self.tipTextBox = nil
    self.helpText = nil
  end

  love.graphics.setColor(1,1,1,1)

  G_DrawCycle = false
end

----------------------------------------------------------------------------------------------------------------
-- Draw the cursor over the display
function G_stateGame:drawCursor()
  if not self:isUIBlockingPlayerMovement() and not G_MouseHandler.isMouseOverButton() then
    if G_MouseHandler.mouseOn then
      local frame = G_FixedFrame

      if G_Options.photosensitivity then
        frame = math.floor(G_FixedFrame / 10)
      end

      local index = G_Strobes[STROBE_WHITE_RED_X][1 + math.floor(frame / 4) % 4]
      local rgba = tools.cloneRGBA(colourList[index])
      love.graphics.setColor(unpack(rgba))

      local x, y = self:convertMousePositionToMapXY()
      x, y = self.map:convertMapXYToWorldXY(x, y)
      x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, G_WorldDisplayX, G_WorldDisplayY)

      local x_limit = 0
      local ui_open = self:isMainUIOpen()
      if ui_open then x_limit = G_CharacterDisplayWidth end
      if G_MouseHandler.x > x_limit and G_MouseHandler.y > 0 and G_MouseHandler.x < G_Globals.pixelWidth-1 and G_MouseHandler.y < G_Globals.pixelHeight-1 then
        local size = (frame % 20) / 20
        size = math.sin(math.pi * size)
        size = size * 10

        local offset = G_NoGUIWorldOffsetX + 48
        if ui_open then offset = G_WithGUIWorldOffsetX + 48 end
        tools.drawCornerBox(x + offset, y, G_Globals.tileSize, G_Globals.tileSize, size)

        -- Draw an arrow near the player sprite if the mouse is next to the edge of the screen
        local vec = self:getVectorFromClickNearToWorldDisplayEdge()
        if vec then
          if self:isXYInFleeZone(self.actorManager.player.position.x + vec[1], self.actorManager.player.position.y + vec[2]) then
            local cx, cy = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, self.actorManager.player.drawPosition.x, self.actorManager.player.drawPosition.y, G_WorldDisplayX, G_WorldDisplayY)

            cx = cx - G_Globals.tileSize / 2
            cy = cy - G_Globals.tileSize / 2
            cx = cx + G_Globals.tileSize / 4 * vec[1]
            cy = cy + G_Globals.tileSize / 4 * vec[2]
            local ang = math.pi / 2 * (tools.getNESWDirFromXY(vec[1], vec[2]) - 1)
            self.tileScreenManager:directDrawXYIndexWithColRGB("arrow_up", cx, cy, rgba, ang, 4, 2, 4, 4)
          end
        end
      end
      love.graphics.setColor(1,1,1,1)
    end
  end
end

----------------------------------------------------------------------------------------------------------------
-- Draw the 'corruption' effect
function G_stateGame:drawCorruption()
  love.math.setRandomSeed(G_FixedFrame)
  local half_x = math.floor(G_Globals.screenWidth / 2)
  local half_y = math.floor(G_Globals.screenHeight / 2)
  love.graphics.setColor(G_PrimaryColour)
  if self.corruptionEffectLevel > 0 then
    local MAX_DOTS = 1000
    local count = math.floor(MAX_DOTS * self.corruptionEffectLevel)
    for _ = 1, count do
      local x = (love.math.random() * 2) - 1 -- Create as an offset from the center, -1 to 1
      local y = (love.math.random() * 2) - 1 -- Create as an offset from the center, -1 to 1

      local sx = math.abs(x) -- How strongly near an edge are we? 1 is strongest.
      local sy = math.abs(y) -- How strongly near an edge are we? 1 is strongest.
      local sign_x = x / sx
      local sign_y = y / sy

      sx = G_quarticEaseOut(sx)
      sy = G_quarticEaseOut(sy)

      x = half_x + sign_x * (sx * half_x)
      y = half_y + sign_y * (sy * half_y)

      love.graphics.rectangle("fill", x, y, 4, 4)
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:getNearestWanderingMonsterGroup()
  return self:getNearestWanderingMonsterGroupToXY(self.zoomX, self.zoomY)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:getNearestWanderingMonsterGroupToXY(x, y)
  local trigger, dist = self.triggerData:getNearestTriggerWithActionInRange(gOverworldName, "mon", x, y, 20)
  if trigger then
    local data = creatureGroupSetData[trigger.data]
    if data then
      return tools.getRandomArrayEntryUsingToolRandom(data)
    end
  end

  return tools.getRandomArrayEntryUsingToolRandom(creatureGroupSetData[1]) -- Beetles and bats as backup
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:createWanderingMonsters()
  local map_data_filename            = SAVE_PATH .. "/" .. gOverworldName .. ".png"
  local map_data_image               = love.image.newImageData(map_data_filename)
  local r, g, b                      = map_data_image:getPixel(self.zoomX, self.zoomY)
  local index                        = tools.convertRGToTileIndex(r, g)
  local cell_data                    = CCellData.cellTypeArray[index]
  local potential_monster_group_name = nil

  local trigger, dist                = self.triggerData:getNearestTriggerWithActionInRange(gOverworldName, "mon", self.zoomX, self.zoomY, 20)
  if trigger then
    local data = creatureGroupSetData[trigger.data]
    assert(data, "Monster Trigger: Overworld: " .. self.zoomX .. ", " .. self.zoomY .. " points to nothing.")
    potential_monster_group_name = self.actorManager:getRandomMonsterFromListCompatibleWithCellData(data, cell_data)
  end

  if potential_monster_group_name then
    local _ = self.actorManager:spawnGroupWithNameDirectionAndStatuses(potential_monster_group_name, 0, {}, nil, {}) or {}
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawSleep()
  local pos = self.actorManager.player.position
  local background_alpha = 1
  local main_delay = 0.0
  local alpha = math.clamp((self.sleepTime - main_delay) * 0.5) * background_alpha

  local end_start = 4.5
  local end_period = 3

  local col = { 0, 0, 0, 1 }
  col[4] = alpha
  love.graphics.setColor(col)
  love.graphics.rectangle("fill", G_WorldDisplayX-1, G_WorldDisplayY-1, G_WorldDisplayWidth+2, G_WorldDisplayHeight+2)

  local f = math.min(self.sleepTime, 2) / 2

  local frac = math.clamp(self.sleepTime - main_delay)
  frac = G_quinticEaseOut(frac)

  local potential_monster_group_name = nil

  if self.sleepTime > end_start + end_period then -- SLEEP TIME OVER!
    local sleep_was_safe = false
    local safety_chance = 0.8

    if self.zoomX == nil then sleep_was_safe = true end

    if self.currentWorldData.dungeonType then -- Halve the safety in dungeons
      safety_chance = safety_chance * 0.5
      sleep_was_safe = false
    end

    local safety_roll = tools.random()
    if safety_roll < safety_chance then sleep_was_safe = true end
    if self.currentWorldData.isTown then sleep_was_safe = true end

    -- Figure out where you are on the Overworld map and pick a monster group
    -- If you can't, then there are no monsters: you are safe!
    if not self.currentWorldData.isTown and self.zoomX then
      local map_data_filename = SAVE_PATH .. "/" .. gOverworldName .. ".png"
      local map_data_image    = love.image.newImageData(map_data_filename)
      local r, g, b           = map_data_image:getPixel(self.zoomX, self.zoomY)
      local index             = tools.convertRGToTileIndex(r, g)
      local cell_data         = CCellData.cellTypeArray[index]
      LogInfo(cell_data.name)

      local trigger, dist = self.triggerData:getNearestTriggerWithActionInRange(gOverworldName, "mon", self.zoomX, self.zoomY, 20)
      if trigger then
        local data = creatureGroupSetData[trigger.data]
        assert(data, "Monster Trigger: Overworld: " .. self.zoomX .. ", " .. self.zoomY .. " points to nothing.")
        potential_monster_group_name = self.actorManager:getRandomMonsterFromListCompatibleWithCellData(data, cell_data)
      end

      if not potential_monster_group_name then sleep_was_safe = true end -- Couldn't find enemies!
    end

    if self.currentWorldData.dungeonType then
      if safety_roll < 0.1 then
        potential_monster_group_name = tools.weightedChoice({black_slimes_0 = 1})--, great_gazers_1 = 1, reapers_1 = 1})
      else
        potential_monster_group_name = tools.weightedChoice(self.currentWorldData.groupProbs)
      end

      if not potential_monster_group_name then sleep_was_safe = true end -- Couldn't find enemies!
    end

    local ticks     = math.floor(calendar.ticksPerDay / 3)

    local cell      = self.map:getCellXYZeroIndexed(pos.x, pos.y)
    local cell_data = CCellData.cellTypeArray[cell.typeIndex]

    local was_player_bedroll = cell_data.root == "bedroll" and self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, pos.x, pos.y, "player_bed")

    if playerStats.currentSleepIsIllegal then
      local ignore_LOS = true
      local target, dist = self.actorManager:getNearestLivingActorOfType(self.actorManager.player, "villager", ignore_LOS)

      local MAX_SLEEP_SPOT_DISTANCE = 5
      if target and dist < 1 + tools.random(MAX_SLEEP_SPOT_DISTANCE) then
        target:addGrievanceOrFine(G_Globals.vagrancyFine)
        target:say("Guards! There's a vagrant!")
        self:addText("You awaken groggily, to the sound of someone calling for the guards!")
        self:increasePlayerFunStat("nightsSlept", 1)
        self:increasePlayerFunStat("rudeAwakenings", 1)
      else
        self:addText("You awaken refreshed!")
        self:addText("Somehow, nobody noticed your sneaky nap!")
        self:increasePlayerFunStat("nightsSlept", 1)
      end
    elseif sleep_was_safe then
      if was_player_bedroll then
        self:addText("You awaken refreshed and gather up your bedroll!")
        self:increasePlayerFunStat("nightsSlept", 1)
      else
        self:addText("You awaken refreshed!")
        self:increasePlayerFunStat("nightsSlept", 1)
      end
    else
      ticks = math.floor(ticks * (0.5 + tools.random() * 0.5)) -- Reduce the amount of sleep gained
      if cell_data.root == "bedroll" then
        self:addText("You sense danger and quickly gather up your bedroll!")
        self:increasePlayerFunStat("nightsSlept", 1)
        self:increasePlayerFunStat("rudeAwakenings", 1)
      else
        self:addText("You awaken, sensing danger!")
        self:increasePlayerFunStat("nightsSlept", 1)
        self:increasePlayerFunStat("rudeAwakenings", 1)
      end
      G_playSFXRSound("surprise")

      self.actorManager:spawnGroupWithNameDirectionAndStatuses(potential_monster_group_name, 0, {}, nil, {})
    end

    if was_player_bedroll  then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(self.actorManager.player.position.x, self.actorManager.player.position.y, "deadEmbers")
    end

    self:addTicksToCalendar(ticks)
    self:updateColours()
    self.actorManager.player:alterHealthAndDieIfAppropriate(self.actorManager.player.maxHealth)
    self.actorManager.player:alterEnergy(self.actorManager.player.maxEnergy)

    local player = self.actorManager.player
    local is_inn_bed = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "inn_bed")
    if not is_inn_bed or playerStats.currentSleepIsIllegal then
      local food_loss = (ticks / 50) * G_Globals.foodLossPerTick -- Fudge a good value for food loss
      self:alterFood(-food_loss)
    else
      local no_torpor = true
      self:alterFood(100, no_torpor)
    end

    self.sleepTime = 0
    self.isSleeping = false
    playerStats.currentSleepIsIllegal = nil
    self:playMusicIfPossible()
  end
end

---------------------------------------------------------------------------------------------------------------
local gFerryEnvelope =
{
    { mode = "START_FADE_OUT",         time = 0 }, -- START
    { mode = "START_FADE_OUT_END",     time = 1 }, -- FADE OUT
    { mode = "SAILING_FADE_IN_START",  time = 2 }, -- FADE IN TO SEAFARING
    { mode = "SAILING_FADE_IN_END",    time = 3 }, -- KEEP GOING!
    { mode = "SAILING_FADE_OUT_START", time = 6 }, -- FADE OUT SEAFARING
    { mode = "SAILING_FADE_OUT_END",   time = 7 }, -- END
    { mode = "LANDING_FADE_IN_START",  time = 7.1 }, -- END
    { mode = "LANDING_FADE_IN_END",    time = 8.1 }, -- END
}

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawFerry()
  local mode, frac = self:getModeAndFractionFromEnvelopeAndTime(gFerryEnvelope, self.ferryTime)
  local alpha = 0
  local sailing_alpha = 0

  local fe1 = gFerryEnvelope[3].time
  local fe2 = gFerryEnvelope[6].time
  local ferry_distance_frac = (self.ferryTime - fe1) / (fe2 - fe1)
  local scale_x = -2
  -- Swap direction of movement for non MuT journeys.
  if self.ferryDestination ~= 'Moon-upon-Thoss' then
    ferry_distance_frac = 1 - ferry_distance_frac
    scale_x = 2
  end

  if mode == "START_FADE_OUT" then
    alpha = frac
  elseif mode == "START_FADE_OUT_END" then
    alpha = 1
  elseif mode == "SAILING_FADE_IN_START" then
    alpha = 1
    sailing_alpha = frac
  elseif mode == "SAILING_FADE_IN_END" then
    alpha = 1
    sailing_alpha = 1
  elseif mode == "SAILING_FADE_OUT_START" then
    alpha = 1
    sailing_alpha = 1 - frac
  elseif mode == "SAILING_FADE_OUT_END" then
    alpha = 1
    sailing_alpha = 0
  elseif mode == "LANDING_FADE_IN_START" then
    alpha = 1 - frac
    sailing_alpha = 0
  else
    error("Incorrect envelope mode: " .. mode)
  end

  local col = { 0, 0, 0, 1 }
  col[4] = alpha
  love.graphics.setColor(col)
  love.graphics.rectangle("fill",0,0,G_Globals.screenWidth, G_Globals.screenHeight)

  local ship_col = { 1, 1, 1, 1 }
  ship_col[4] = sailing_alpha
  love.graphics.setColor(ship_col)

  -- Draw a bunch of random-ish waves nearby
  local waves = { "wave_1", "wave_2", "wave_3", "wave_4", "wave_5", "wave_6", "wave_7", "wave_8", "wave_8" }
  local wave_dist = 48

  if sailing_alpha > 0 then
    for wy = 0, G_Globals.tilesHigh do
      for wx = 0, G_Globals.noUITilesWide do
        local i = 1 + (wy * 15 + wx) % 8
        local anim_offset = math.floor(tools.getRandomFloatWithIndex(i * 17) * #waves)
        local ox = tools.getRandomFloatWithIndex(i) * 48
        local oy = tools.getRandomFloatWithIndex(i + 777) * 48
        local frame = math.floor(G_FixedFrame / 8)
        local sea_tile = waves[1 + (anim_offset + frame) % #waves]
        self.tileScreenManager:directDrawXYIndexWithColRGB(sea_tile, 5 + ox + wx * wave_dist, 12 + G_WorldDisplayY + oy + wy * wave_dist, ship_col, 0, scale_x, 2, 6, 6)
      end
    end
  end

  local bob_amount = math.sin(G_FixedFrame / 10) * 3
  local x = G_WorldDisplayX + G_WorldDisplayWidth * ferry_distance_frac
  local y = G_WorldDisplayHeight / 2
  self.tileScreenManager:directDrawXYIndexWithColRGB("ship_left", x, y + bob_amount, ship_col, 0, scale_x, 2, 6, 6)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawGameOver(x, y)
  local background_alpha = 1
  local main_delay = 0.8
  local bottom_text_delay = 1
  local alpha = math.clamp((self.gameOverTime - main_delay) * 2) * background_alpha

  x = G_CharacterDisplayWidth * self.leftHandUIFraction
  local w = G_Globals.screenWidth - x
  local hw = math.floor(w/2)

  local col = { 0.6, 0, 0, 1 }
  col[4] = alpha * 0.2
  love.graphics.setColor(col)
  love.graphics.rectangle("fill", 0, G_WorldDisplayY, G_WorldDisplayWidth, G_WorldDisplayHeight)

  local f = math.min(self.gameOverTime, 2) / 2
  local old_font = love.graphics.getFont()
  love.graphics.setFont(G_Globals.gameOverFont)

  local x_off = 0 -- -100
  local frac = math.clamp(self.gameOverTime - main_delay)
  frac = G_quinticEaseOut(frac)

  local y_off = -120 + math.lerp( -G_Globals.pixelHeight * 0.8, 0, frac)

  love.graphics.setColor(1, 1, 1, 1)
  local wid = G_YouDiedImage:getWidth() * 2
  love.graphics.draw(G_YouDiedImage, x + x_off + hw - math.floor(wid / 2), y_off + G_Globals.screenHeight / 2, 0, 2, 2)

  if playerStats.permadeath then
    love.graphics.draw(G_YouDiedImage, 100  + x + x_off + hw - math.floor(wid / 2), -150 + y_off + G_Globals.screenHeight / 2, 0, 2, 2)
    love.graphics.draw(G_YouDiedImage, -100 + x + x_off + hw - math.floor(wid / 2), -150 + y_off + G_Globals.screenHeight / 2, 0, 2, 2)
  end

  local y_offset = 32
  love.graphics.setColor(0, 0, 0, math.clamp((self.gameOverTime - main_delay - bottom_text_delay) * 2))
  love.graphics.rectangle("fill", x+2, y_offset + (G_Globals.screenHeight / 2), G_WorldDisplayWidth-4, 70)
  love.graphics.setColor(1, 1, 1, math.clamp((self.gameOverTime - main_delay - bottom_text_delay) * 2))

  love.graphics.setFont(old_font)
  local cause = self.deathCauseString or ""

  y_offset = y_offset + 8

  local str = G_getEnterGlyphString()
  if playerStats.permadeath then
    love.graphics.printf(cause .. "\nPress " .. str .. " to restart your quest", x, y_offset + (G_Globals.screenHeight / 2), w, "center")
  else
    love.graphics.printf(cause .. "\nPress " .. str .. " to reload last autosave", x, y_offset + (G_Globals.screenHeight / 2), w, "center")
  end
end

--------------------------
function G_stateGame:drawPine(x, y, size, branches, col, phase)
  local max_lean = 3
  local f = G_FixedFrame / 10
  local p = phase * math.pi * 2
  local wind1 = math.sin(p + f / 10)
  local wind2 = math.sin(p + f / 7)

  local wind = (wind1 + wind2) / 2 -- -1 to +1
  wind = wind + 1 / 2 -- 0 to 1

  local ang = math.lerp( -max_lean, max_lean, wind)
  love.graphics.translate(x, y)
  love.graphics.rotate(math.rad(ang))
  local r, g, b, a = love.graphics.getColor()
  love.graphics.setColor(col)

  love.graphics.line(0, 0, 0, -size)

  local section = math.floor(size * 5 / 8) -- Which section grows branches?
  local step = math.ceil(section / branches)

  local branch_length_mult = 0.5
  local min_length = 0.5
  local max_length = 2

  for i = 1, branches do
    local mult = math.lerp(min_length, max_length, (i - 1) / (branches - 1))
    local y1 = -size + (i - 1) * step
    local x1 = -step * mult
    local x2 = step * mult
    local y2 = y1 + step * mult

    love.graphics.line(0, y1, x1, y2)
    love.graphics.line(0, y1, x2, y2)
  end

  love.graphics.rotate(math.rad( -ang))
  love.graphics.translate( -x, -y)
  love.graphics.setColor(r, g, b, a)
end

--------------------------
-- This sequence will draw forever unless Esc is pressed
function G_stateGame:drawFinalSequence()
  local STAGE_1_TIME = 2 -- Doing nothing for 5 secs
  local STAGE_2_TIME = STAGE_1_TIME + 23 -- Doing graphical stuff for 15 secs
  local STAGE_3_TIME = STAGE_2_TIME + 5 -- Doing someting else for the remaining 2 seconds

  local old_font     = love.graphics.getFont()
  love.graphics.setFont(G_Globals.beebTileFont2x)

  local char_size = 16

  local stage_1_length = STAGE_1_TIME
  local stage_2_length = STAGE_2_TIME - STAGE_1_TIME
  local stage_3_length = STAGE_3_TIME - STAGE_2_TIME

  local stage = 1
  local frac = 0
  if self.finalSequenceTime > STAGE_2_TIME then
    stage = 3
    frac = math.min(1, (self.finalSequenceTime - STAGE_2_TIME) / stage_3_length)
  elseif self.finalSequenceTime > STAGE_1_TIME then
    stage = 2
    frac = (self.finalSequenceTime - STAGE_1_TIME) / stage_2_length
  else
    frac = self.finalSequenceTime / stage_1_length
  end

  --------------------------------------
  local width, height = self.moonringTitleImage:getDimensions()
  local x_off = (G_Globals.screenWidth - width) / 2

  local old_shader = love.graphics.getShader()

  love.graphics.setShader(G_ShaderRecolourTitleScreen)
  G_ShaderRecolourTitleScreen:send("darkCol", G_SecondaryColour)
  G_ShaderRecolourTitleScreen:send("lightCol", G_PrimaryColour)
  G_ShaderRecolourTitleScreen:send("darkestCol", G_TertiaryColour)

  love.graphics.clear(0, 0, 0, 1)

  do
    local old_canvas = love.graphics.getCanvas()
    love.graphics.setCanvas(self.finalSequenceCanvas)
    love.graphics.clear(0, 0, 0, 1)

    local fade = 1
    if stage == 1 then
      fade = frac
    end

    local moonring_title_height = 50

    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, G_Globals.screenWidth, G_Globals.screenHeight)
    local col = tools.cloneRGBA(G_TertiaryColour)
    col[4] = fade
    love.graphics.setColor(col)

    self.finalSequenceCloud:draw(600 + 50, moonring_title_height + 40, 3)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 715, moonring_title_height + 115, 40, 4)

    love.graphics.setColor(1, 1, 1, fade)
    love.graphics.draw(self.moonringTitleImage, x_off, moonring_title_height)
    love.graphics.setShader(old_shader)
    love.graphics.setCanvas(old_canvas)

    love.graphics.setBlendMode("add", "alphamultiply")
    love.graphics.draw(self.finalSequenceCanvas, 0, 20)
    love.graphics.setBlendMode("alpha")

    local str = [[
      - Ending One: "Submission" -


      Seated upon your throne, you note that the gods are true to their word.

      You feel little pain as tendrils of mycosis begin their work.

      Even as you are hollowed out the infestation whispers truths.

      The Cataclysm and amber were unleashed to provoke fear and devotion.

      For adulation and suffering are provender for the ravenous 'Gods'.

      You stare helplessly at your unwitting subjects.

      And you scream in silence as your 30-year 'reign' begins.
    ]]

    if self:hasKilledGods() then
      str = [[
        - Ending Two: "Sunlight" -


        The fireworks fade, and at dawn a great light rises in the sky.

        A 'sun' like those gazed upon by the Sibaroon in centuries past.

        For now, the people are fearful, but with time this will pass.

        Caldera is now Godless, dreamless, and free to forge its own destiny.

        To choose whether the land becomes paradise or purgatory.

        A new day has dawned. A day without Devotion, Gifts or Sin.

        And night will bring dreams of a different kind.

      ]]    end

    -- Draw weird tree landscape
    local woods_y = 310
    local tree_width = 100
    local trees_per_row = 13
    local woods_x = 75

    for y = 1, 5 do
      col = tools.cloneRGBA(G_SecondaryColour)
      col[4] = math.lerp(fade * .2, fade, (y - 1) / 4)
      love.graphics.setColor(col)

      local draw_y = woods_y + math.pow(y, 2) * 8
      for x = 0, trees_per_row-1 do
        local offset_x = (tools.getRandomFloatWithIndex(x + y) * 50) - 25
        if y % 2 == 0 then
          offset_x = offset_x - 25
        end

        local size = 60 + (y - 1) * 20 -- + y * 50

        self:drawPine(offset_x + woods_x + x * tree_width, draw_y, size, 5, col, ((x + y) % 3) / 3)
      end
    end

    love.graphics.setColor(0,0,0,1)

    love.graphics.printf(str, -2, 220, G_Globals.pixelWidth-100, "center")
    love.graphics.printf(str, 2, 220, G_Globals.pixelWidth-100, "center")
    love.graphics.printf(str, 0, 218, G_Globals.pixelWidth-100, "center")
    love.graphics.printf(str, 0, 222, G_Globals.pixelWidth-100, "center")

    col = tools.cloneRGBA(G_PrimaryColour)
    col[4] = fade
    love.graphics.setColor(col)

    love.graphics.printf(str, 0, 220, G_Globals.pixelWidth-100, "center")
  end

  do
    local fade = 0
    if stage == 2 then
      fade = math.min(1, (self.finalSequenceTime - STAGE_1_TIME) / 5)
    elseif stage == 3 then
      fade = 1
    end

    local col = tools.cloneRGBA(G_PrimaryColour)
    col[4] = fade
    love.graphics.setColor(col)

    love.graphics.printf("Thanks to the Fluttermind Discord Community:\n\n@Wimlach, @Funslinger, @H., @Knightmawk & @FuzzySocks.\n\nSpecial thanks to: Baddoar and Khand for helping with the music,\n\nmy wife, Kara, for making this ridiculous project possible,\n\nand all others who made this long journey more entertaining.", 0, G_Globals.pixelHeight - 190, G_Globals.pixelWidth, "center")
  end

  love.graphics.setFont(old_font)

  if stage == 3 then
    local fade = math.min(1, (self.finalSequenceTime - STAGE_2_TIME) / 5)
    local col = tools.cloneRGBA(G_TertiaryColour)
    col[4] = fade
    love.graphics.setColor(col)


    local escape = "Escape/" .. G_JoystickToGlyph("RMB")

    if G_JoystickOn then
        escape = G_JoystickToGlyph("Escape")
    end

    love.graphics.printf("- Press " .. escape .. " to end thy quest - ", 0, G_Globals.pixelHeight - 25, G_Globals.pixelWidth, "center")
  end

  --------------------------------------
  love.graphics.setShader(old_shader)

  if G_FadeType == nil and (G_Input.isPressed(IM_INPUT.cancel) or G_MouseHandler.getClick(2))then
    G_MouseHandler.eatClick(2)
    self:quitGame()
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawGoodEndingSequence()
  local old_font = love.graphics.getFont()
  love.graphics.setFont(G_Globals.beebTileFont2x)

  local char_size      = 16

  local STAGE_1_TIME   = 12 -- Doing nothing for 5 secs
  local STAGE_2_TIME   = STAGE_1_TIME + 15 -- Doing graphical stuff for 20 secs
  local STAGE_3_TIME   = STAGE_2_TIME + 5 -- Doing someting else for the remaining 2 seconds
  local TOTAL_TIME     = STAGE_3_TIME

  local stage_1_length = STAGE_1_TIME
  local stage_2_length = STAGE_2_TIME - STAGE_1_TIME
  local stage_3_length = STAGE_3_TIME - STAGE_2_TIME

  local x = 0
  local w = G_Globals.pixelWidth
  if self:isMainUIOpen() then
    x = G_CharacterDisplayWidth
    w = w - x
  end

  if self.goodEndingSequenceTime == 0 then
    self.screenEffectCanvas = love.graphics.newCanvas(w, G_Globals.pixelHeight)
  end

  if self.goodEndingSequenceTime > TOTAL_TIME then
    self.goodEndingSequenceTime = 0
    self.goodEndingSequence = false
    G_MusicHandler.resumeTrack()

    self.tileScreenManager:setScaleOverride(nil)
    self:startFinalSequence()
    return
  end

  local stage = 1
  local frac = 0
  if self.goodEndingSequenceTime > STAGE_2_TIME then
    stage = 3
    frac = (self.goodEndingSequenceTime - STAGE_2_TIME) / stage_3_length
  elseif self.goodEndingSequenceTime > STAGE_1_TIME then
    stage = 2
    frac = (self.goodEndingSequenceTime - STAGE_1_TIME) / stage_2_length
  else
    frac = self.goodEndingSequenceTime / stage_1_length
  end

  --------------------------------------
  local old_canvas = love.graphics.getCanvas()
  love.graphics.setCanvas(self.screenEffectCanvas)
  --  love.graphics.clear(0,0,0,1)
  love.graphics.setColor(0, 0, 0, 0.2)
  love.graphics.rectangle("fill", 0, 0, w, G_Globals.pixelHeight)
  gFireworks.draw()

  love.graphics.setCanvas(old_canvas)
  love.graphics.setColor(1, 1, 1, 1)

  love.graphics.setBlendMode("add", "alphamultiply")
  love.graphics.draw(self.screenEffectCanvas, x, G_WorldDisplayY)
  love.graphics.setBlendMode("alpha")

  if stage == 1 then
  elseif stage == 2 then
  elseif stage == 3 then
    love.graphics.setColor(0, 0, 0, frac)
    love.graphics.rectangle("fill", 0, 0, w, G_Globals.pixelHeight)
  end

  --------------------------------------
  love.graphics.setFont(old_font)
end

--------------------------------------
function G_stateGame:drawBadEndingSequence()
  local old_font = love.graphics.getFont()
  love.graphics.setFont(G_Globals.beebTileFont2x)

  local STAGE_1_TIME   = 20 -- Doing nothing for 20 secs while text is appearing
  local STAGE_2_TIME   = STAGE_1_TIME + 33 -- Doing graphical stuff for 15 secs
  local STAGE_3_TIME   = STAGE_2_TIME + 9 -- Doing someting else for the remaining 2 seconds
  local TOTAL_TIME     = STAGE_3_TIME

  local stage_1_length = STAGE_1_TIME
  local stage_2_length = STAGE_2_TIME - STAGE_1_TIME
  local stage_3_length = STAGE_3_TIME - STAGE_2_TIME

  local x = 0
  local w = G_Globals.pixelWidth
  if self:isMainUIOpen() then
    x = G_CharacterDisplayWidth
    w = w - x
  end

  if self.badEndingSequenceTime == 0 then
    self.screenEffectCanvas = love.graphics.newCanvas(w, G_Globals.pixelHeight)
  end

  if self.badEndingSequenceTime > TOTAL_TIME then
    self.badEndingSequenceTime = 0
    self.badEndingSequence = false
    G_MusicHandler.resumeTrack()

    self.tileScreenManager:setScaleOverride(nil)
    self:startFinalSequence()
    return
  end

  local stage = 1
  local frac = 0
  if self.badEndingSequenceTime > STAGE_2_TIME then
    stage = 3
    frac = (self.badEndingSequenceTime - STAGE_2_TIME) / stage_3_length
  elseif self.badEndingSequenceTime > STAGE_1_TIME then
    stage = 2
    frac = (self.badEndingSequenceTime - STAGE_1_TIME) / stage_2_length
  else
    frac = self.badEndingSequenceTime / stage_1_length
  end

  --------------------------------------
  if stage == 1 then
    local old_canvas = love.graphics.getCanvas()
    love.graphics.setCanvas(self.screenEffectCanvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setCanvas(old_canvas)
  elseif stage == 2 then
    local old_canvas = love.graphics.getCanvas()
    love.graphics.setCanvas(self.screenEffectCanvas)

    local max_radius = G_WorldDisplayHeight -- Start it out WAAAAY further than it needs to be
    local length = max_radius * (1 - frac)
    local step = math.pi * 2 / 100

    -- First draw a fairly solid ring around the area
    for i = 1, 100 do
      local ang = i * step
      local x2 = ((length + 60) * math.cos(ang)) + w / 2
      local y2 = ((length + 60) * math.sin(ang)) + G_WorldDisplayHeight / 2

      love.graphics.setColor(0, 0, 0, 1)
      love.graphics.circle("fill", x2, y2, 50)
    end
    -- Then draw more circles within that area
    for i = 1, 100 do
      local ang = love.math.random() * math.pi * 2
      local x2 = (length * math.cos(ang)) + w / 2
      local y2 = (length * math.sin(ang)) + G_WorldDisplayHeight / 2

      love.graphics.setColor(0, 0, 0, 0.1)
      love.graphics.circle("fill", x2, y2, math.random(5, 25))
    end

    love.graphics.setCanvas(old_canvas)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.screenEffectCanvas, x, G_WorldDisplayY)

    self.tileScreenManager:setScaleOverride(math.lerp(2, 0.5, frac))

    self.corruptionEffectLevel = 0.5 + frac * 0.5
  elseif stage == 3 then
    love.graphics.draw(self.screenEffectCanvas, x, G_WorldDisplayY)
    self.corruptionEffectLevel = 1 - frac
    love.graphics.setColor(0, 0, 0, frac)
    love.graphics.rectangle("fill", 0, 0, G_Globals.pixelWidth, G_Globals.pixelHeight)
  end

  --------------------------------------
  love.graphics.setFont(old_font)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawVictory()
  --  local old_font = love.graphics.getFont()
  --  love.graphics.setFont(gGlobals.gameOverFont)

  local initial_delay = 2
  local main_delay = 0.6
  local bottom_text_delay = 0.8

  local end_start = 3.5 -- How long does the Victory logo stay up?
  local end_period = 1 -- How quickly do things move off-screen once the victory screen has been shown?
  local background_alpha = 1
  local saw_speed = 2

  local image_start_y_offset = -G_Globals.pixelHeight * 0.8
  local image_end_y_offset = -300
  local text_end_y_offset = -150

  local text_alpha_speed = 20 -- Frames it takes to get to full alpha

  local t = self.victoryTime - initial_delay
  if t < 0 then return end

  if t > end_start + end_period then
    self.victoryTime = 0
    self.isVictorious = false
    self.victoryActorType = nil
    self.victoryDone = false
    return
  end

  if not self.victoryDone and t > end_start + end_period - 1 then
    self.victoryDone = true
    local actor_data = self.actorManager:getActorDataForActorType(self.victoryActorType)
    G_playSFXRSound("pickup")
    if actor_data.prize then
      local object_data = self:getObjectDataWithObjectType(actor_data.prize)
      self.actorManager.player:addObjectToInventory(actor_data.prize)
      self:openAlertBox("You gain an artifact:\nThe " .. object_data.name, nil, nil, 460)
--      self.alertBox:setXYOffset(3 + G_CharacterDisplayWidth / 2, -100)
      self.alertBox:setNoBackground()
      self:addText("You gain an artifact:\n{col1}The " .. object_data.name .. "{white}!")
    end
  end

  -- Draw the victory logo
  local frac = math.clamp(t - main_delay)

  if t >= end_start then
    local f = (t - end_start) / end_period
    frac = math.clamp(1 - math.clamp(f, 0, 1) * 2)
  end

  local image_final_y_off = image_end_y_offset + math.lerp(image_start_y_offset, 0, G_quinticEaseOut(frac))
  love.graphics.setColor(1, 1, 1, 1)
  local wid = G_VictoryImage:getWidth() * 2
  love.graphics.draw(G_VictoryImage, G_WorldDisplayX + (G_WorldDisplayWidth / 2) - math.floor(wid / 2),
      image_final_y_off + G_Globals.screenHeight / 2, 0, 2, 2)
  -- End draw image

  local text_alpha = math.clamp((t - main_delay - bottom_text_delay) * text_alpha_speed)
  if t >= end_start then
    text_alpha = frac
  end

  love.graphics.setColor(0, 0, 0, text_alpha)
  love.graphics.rectangle("fill", G_WorldDisplayX, text_end_y_offset + (G_Globals.screenHeight / 2) - 2,
      G_WorldDisplayWidth, 50)
  love.graphics.setColor(1, 1, 1, text_alpha)
  --  love.graphics.setFont(old_font)

  local offset = 10
  local actor_data = self.actorManager:getActorDataForActorType(self.victoryActorType)

  local name = tools.firstToUpper(actor_data.displayName)
  local link = " is"

  if self.victoryActorType == "bloody_twin_one" or self.victoryActorType == "bloody_twin_two" then
    name = "The Bloody Twins"
    link = " are"
  end

  local str = name .. link .. " defeated!"

  local cause = str or ""
  love.graphics.printf(cause, G_WorldDisplayX, text_end_y_offset + (G_Globals.screenHeight / 2) + offset, G_WorldDisplayWidth, "center")
end

----------------------------------------------------------------------------------------------------------------
-- Given a radius, which tile offsets are considered 'within' that radius
function G_stateGame:getOffsetPositionsWithinRadius(max)
  local locations = {}
  for y = -max, max do
    for x = -max, max do
      local d = math.max(math.abs(x) + math.abs(y))
      if d < max then
        locations[#locations + 1] = { x, y }
      end
    end
  end
  return locations
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawHealthBars(world_display_start_x, world_display_start_y)
  for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Draw health bars
    assert(v.health, "No health")
    assert(v.maxHealth, "No max health")

    if not v.isMimicking
    and not v.isAway
    and not v.isCorpse and
    ((v.health > 0 and v.health < v.maxHealth) or (v.poise and v.poise < v.maxPoise))
    and v:getIsVisibleToPlayer() then
      local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.drawPosition.x, v.drawPosition.y, world_display_start_x, world_display_start_y)

      local bar_width = 32
      local bar_x = x + G_Globals.halfTileSize - math.floor(bar_width / 2)

      local offset_y = G_Globals.tileSize - 6 ----10 - gGlobals.overallActorYOffset
      local bar_height = 2
      local f = v.health / v.maxHealth

      -- Draw Poise
      if v.isPlayer and (not self:isWorldOutside() or not v.isSailing) then
        love.graphics.setColor(0,0,0,1)
        love.graphics.rectangle("fill", bar_x, y + offset_y, bar_width, 2)

        love.graphics.setColor(G_PrimaryColour)
        love.graphics.rectangle("fill", bar_x, y + offset_y, bar_width * (v.poise / v.maxPoise), 2)
        offset_y = offset_y + 2
      end

      -- Draw the ship health, not the player health
      if v.isPlayer and v.isSailing and self:isWorldOutside() then
        f = playerStats.shipHealth / playerStats.shipMaxHealth
      end

      love.graphics.setColor(0, 0, 0, 0.5)
      love.graphics.rectangle("fill", bar_x - 1, y + offset_y, bar_width + 2, bar_height + 2)
      local c = tools.cloneRGBA(G_SecondaryColour)
      c[4] = 0.5
      love.graphics.setColor(c)
      love.graphics.rectangle("fill", bar_x, y + offset_y + 1, bar_width, bar_height)
      if f > 0.75 then
        love.graphics.setColor(0, 1, 0, 0.8)
      elseif f > 0.25 then
        love.graphics.setColor(1, 1, 0, 0.8)
      else
        love.graphics.setColor(1, 0, 0, 1)
      end
      love.graphics.rectangle("fill", bar_x, y + offset_y + 1, bar_width * f, bar_height)

      -- Now draw dots showing health segments
      love.graphics.setColor(0, 0, 0, 0.5)
      local pix_per_health_point = bar_width / v.maxHealth
      for i = 0, v.maxHealth, G_HealthBarDividerSize do
        if i ~= 0 then
          love.graphics.rectangle("fill", -1 + bar_x + pix_per_health_point * i, y + offset_y + 1, 1, bar_height)
        end
      end
    end
  end

end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawFineBars(world_display_start_x, world_display_start_y)
  love.graphics.setColor(1,0,0,1)

  if self:isWorldOutside() then
    local triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "playerStart")
    if triggers and #triggers > 0 then
      for _, v in ipairs(triggers) do
        local data = worldData.getWorldDataWithName(v.data)
        if data and data.hasLaw then
          local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(v.x, v.y)
          if mx ~= nil then
            if self.map:getIsVisibleXYZeroIndexed(mx, my) then
              local fine = self.villageSim:getFine(v.data)
              if fine and fine > 0 then
                local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.x, v.y, world_display_start_x, world_display_start_y)
                tools.drawFormattedOutlinedText(fine, x, y, 48, "center", { 1, 0, 0, 1 })
                love.graphics.draw(G_PadlockImage, x + 16, y + 22, 0, 2, 2)
              end
            end
          end
        end
      end
    end
  end
  love.graphics.setColor(1,1,1,1)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:getAllTilesInRangeAsXYDictionary(x, y, r)
  local valid_position_array = {}
  for ny = y - r, y + r do
    for nx = x - r, x + r do
      valid_position_array[nx .. ":" .. ny] = true
    end
  end
  return valid_position_array
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawShipDirectionHintCursor(world_display_start_x, world_display_start_y)
  local player = self.actorManager.player
  if (not player:findInventoryObjectWithName("ship_title") and not player:findInventoryObjectWithName("fake_ship_title")) then return end

  local ship_dir = 0
  local position = player.position
   for i, dir_xy in ipairs(tools.aroundNESW) do
    local nx = position.x + dir_xy[1]
    local ny = position.y + dir_xy[2] -- nx and ny now have four look around positions
    local actor = self.actorManager:getCreatureAtWorldXY(nx, ny)
    if actor and actor.actorType == "ship_player" then
      ship_dir = i
      break
    end
  end

  if ship_dir == 0 then return end

  love.graphics.setColor(1,1,1,1)
  local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, self.actorManager.player.drawPosition.x, self.actorManager.player.drawPosition.y, world_display_start_x, world_display_start_y)

  local dist = 30 + ((G_FixedFrame) % 20)
  local v = tools.aroundNESW[ship_dir]
  self.tileScreenManager:directDrawXYIndexWithColRGB("big_arrow_up", x + dist * v[1] + G_Globals.halfTileSize, y + G_Globals.halfTileSize + dist * v[2], {1,1,1,1}, ( -1 + ship_dir) * math.pi / 2, 1, 1, 16, 16)
end


----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawTargetCursor(world_display_start_x, world_display_start_y)
  if self.tileScreenManager.zoomFraction ~= 0 then return end

  local player_pos = self.actorManager.player.position
  local valid_position_array = self.legalTargetPositions

  if self.pendingActionData and self.pendingActionData.anyFloorTile then
    valid_position_array = self:getAllTilesInRangeAsXYDictionary(player_pos.x, player_pos.y, self.pendingActionData.distance or 0)
  end
  -----------------------------------------------
  -- Draw a location targeting cursor
  if self.isTargetingLocation then
    local r = self.pendingActionData.distance or 0
    local col = tools.cloneRGBA(G_PrimaryColour)
    col[4] = 0.25

    local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x - r, player_pos.y - r, world_display_start_x, world_display_start_y)
    local cx, cy = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x + 0.5, player_pos.y + 0.5, world_display_start_x, world_display_start_y)

    local pcol = tools.cloneRGBA(G_PrimaryColour);
    pcol[4] = 0.8

    love.graphics.setColor(pcol)

    --------------------------------------------------------------------
    -- Draw a circle defining the radius of the throwing range
    if self.pendingActionData.showArc then
      local mag = self.actorManager.player.targetedOffset:magnitude()
      if mag > r then
        love.graphics.setColor({ 1, 0, 0, 0.5 })
      end
      love.graphics.circle("line", cx, cy, G_Globals.tileSize * r)
    else -- Or draw a rectangle if it fits better
      love.graphics.rectangle("line", px, py, G_Globals.tileSize * (r * 2 + 1), G_Globals.tileSize * (r * 2 + 1))
    end
    --------------------------------------------------------------------
    local always_legal        = self.pendingActionData.noPrediction or false
    local ignore_move_limits  = self.pendingActionData.anyFloorTile or false

    local vec = self.actorManager.player.targetedOffset + self.actorManager.player.drawPosition
    local draw_x, draw_y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, vec.x, vec.y, world_display_start_x, world_display_start_y)

    local yes_col = tools.cloneRGBA(G_PrimaryColour)
    yes_col[4] = 0.6

    ------------------------------------------------------------
    -- Highlight tiles that are legal locations
    ------------------------------------------------------------
    local new_valid_locations = {}

    if not always_legal then
      for y = player_pos.y - r, player_pos.y + r do
        for x = player_pos.x - r, player_pos.x + r do
          local px2, py2 = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, world_display_start_x, world_display_start_y)
          local creature = self.actorManager:getCreatureBlockingPosition(CVector(x, y))
          local creature_blocking = self.pendingActionData.creatureBlocksTarget and creature and (not creature.isPlayer or not self.pendingActionData.playerDoesNotBlockTarget)
          local line_of_movement = (ignore_move_limits and self.map:isWalkableXYZeroIndexed(x, y)) or self.actorManager.player:getLOMToWorldXY(x, y)
          local is_visible = self.map:getIsVisibleAndLitOrFeltXYZeroIndexed(x, y)

          if not is_visible or creature_blocking or not line_of_movement or not valid_position_array[x .. ":" .. y] then
            love.graphics.setColor(0, 0, 0, 0.6)
            love.graphics.rectangle("fill", px2, py2, G_Globals.tileSize, G_Globals.tileSize)
          else
            love.graphics.setColor(yes_col)
            love.graphics.rectangle("line", px2, py2, G_Globals.tileSize - 1, G_Globals.tileSize - 1)
            new_valid_locations[x .. ":" .. y] = true
          end
        end
      end

      ------------------------------------------------------------
      -- Draw the final cursor area
      love.graphics.setColor(col)
    end

    ------------------------------------------------------------
    -- SUPER IMPORTANT LINE -- Without this line, the game will never allow you to perform an action!
    self.cursorOverValidLocation = new_valid_locations[player_pos.x + self.actorManager.player.targetedOffset.x .. ":" .. player_pos.y + self.actorManager.player.targetedOffset.y]  or false
    if self.pendingActionData.showArc or self.pendingActionData.showLine or always_legal then
      self.cursorOverValidLocation = true
    end

    ------------------------------------------------------------
    -- Draw the cursor position box
    if not self.pendingActionData.showArc and not self.pendingActionData.showLine then
      -- Draw hilighted squares showing the effect radius of the action
      if self.cursorOverValidLocation then
        local locations = self:getOffsetPositionsWithinRadius(self.pendingActionData.radius)
        for _, v in ipairs(locations) do
          local dx, dy = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, vec.x + v[1], vec.y + v[2], world_display_start_x, world_display_start_y)
          love.graphics.rectangle("fill", dx + 4, dy + 4, G_Globals.tileSize - 8, G_Globals.tileSize - 8)
        end
      end

      local outline_col = { 1, 1, 1, 0.5 }

      local r2 = math.floor(G_FixedFrame / 2) % 4
      if self.pendingActionData.noPrediction and self.pendingActionData.radius < 2 then
        love.graphics.setColor(col)
        love.graphics.rectangle("fill", draw_x + 4, draw_y + 4, G_Globals.tileSize - 8, G_Globals.tileSize - 8)
      else
        if not always_legal and not self.cursorOverValidLocation then
          love.graphics.setColor(1, 0, 0, 0.2)
          outline_col = { 1, 0, 0, 0.5 }
        end
        love.graphics.rectangle("fill", draw_x + r2, draw_y + r2, G_Globals.tileSize - r2 * 2, G_Globals.tileSize - r2 * 2)
      end

      love.graphics.setColor(outline_col)
      love.graphics.rectangle("line", draw_x + r2, draw_y + r2, G_Globals.tileSize - r2 * 2, G_Globals.tileSize - r2 * 2)
    end
    ------------------------------------------------------------
    -- Draw a line to the target position
    col = G_getStrobeColour(STROBE_WHITE_BLUE_Y, G_FixedFrame / 5)

    if G_Options.photosensitivity then
      col = G_PrimaryColour
    end

    love.graphics.setColor(col)

    local capped_vec = self.actorManager.player.targetedOffset:clone()
    capped_vec = capped_vec:normalize()
    capped_vec = capped_vec * self.pendingActionData.distance * G_Globals.tileSize

    if self.pendingActionData.showLine then
      local plx, ply = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x, player_pos.y, world_display_start_x, world_display_start_y)
      plx = plx + G_Globals.halfTileSize
      ply = ply + G_Globals.halfTileSize
      tools.rawDashLine(plx, ply, plx + capped_vec.x, ply + capped_vec.y, 5, 10, G_FixedFrame % 15) -- The only expensive line in the game, now
    end

    -------------------------------------------------------------
    -- Draw an arc for the target direction
    if self.pendingActionData.showArc then
      love.graphics.setColor(G_PrimaryColour)

      local plx, ply = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x, player_pos.y, world_display_start_x, world_display_start_y)
      local variance = self.actorManager.player:getRangedAngleVariance()
      local rx, ry = draw_x - plx, draw_y - ply
      plx = plx + G_Globals.halfTileSize
      ply = ply + G_Globals.halfTileSize

      if rx ~= 0 or ry ~= 0 then
        local vec0 = CVector(rx, ry)
        local ang = vec0:angle()
        love.graphics.arc("line", "pie", plx, ply, vec0:magnitude(), math.rad( -90 + ang - variance / 2), math.rad( -90 + ang + variance / 2), 10)
      end
    end

  -- Draw a cross over the player's position if it is illegal
    if not self.cursorOverValidLocation then
      love.graphics.setColor(1, 0, 0, 1)
      love.graphics.line(draw_x + 4, draw_y + 4, draw_x + 4 + G_Globals.tileSize - 8, draw_y + 4 + G_Globals.tileSize - 8)
      love.graphics.line(draw_x + 4 + G_Globals.tileSize - 8, draw_y + 4, draw_x + 4, draw_y + 4 + G_Globals.tileSize - 8)
    end

    love.graphics.setColor(col)
    local dx, dy = self.targetCursorImage:getDimensions()
    local scale = 1
    local divisor = 16
    if G_Options.photosensitivity then divisor = 32 end
    local ang = G_FixedFrame / divisor -- math.rad(45)
    love.graphics.draw(self.targetCursorImage, draw_x + G_Globals.halfTileSize, draw_y + G_Globals.halfTileSize, ang, scale, scale, dx / 2, dy / 2)
    -----------------------------------------------
  elseif self.isTargetingDirection then
    local divisor = 5
    if G_Options.photosensitivity then divisor = 10 end

    local col = tools.cloneRGBA(G_getStrobeColour(STROBE_WHITE_BLUE_XY, G_FixedFrame / divisor))
    col[4] = 0.5
    love.graphics.setColor(col)

    local player_pos = self.actorManager.player.position
    local r = self.pendingActionData.distance
    local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x - r, player_pos.y - r, world_display_start_x, world_display_start_y)
    love.graphics.rectangle("line", px, py, G_Globals.tileSize * (r * 2 + 1), G_Globals.tileSize * (r * 2 + 1))

    local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, self.actorManager.player.drawPosition.x, self.actorManager.player.drawPosition.y, world_display_start_x, world_display_start_y)

    local dist = 30 + ((G_FixedFrame) % 20)
    for i, v in ipairs(tools.aroundNESW) do
      self.tileScreenManager:directDrawXYIndexWithColRGB("big_arrow_up", x + dist * v[1] + G_Globals.halfTileSize, y + G_Globals.halfTileSize + dist * v[2], G_PrimaryColour, ( -1 + i) * math.pi / 2, 1, 1, 16, 16)
    end
  else
    local t = self.actorManager.player.target
    local divisor = 5
    if G_Options.photosensitivity then divisor = 10 end

    if t ~= nil and not self.actorManager.isBlind then
      local col = G_getStrobeColour(STROBE_WHITE_RAINBOW_XY, G_FixedFrame / divisor)

      local rot_speed = 40
      local scale = 1

      if self.lockedTarget ~= nil then
        col = G_getStrobeColour(STROBE_WHITE_BLUE_XY, G_FixedFrame / divisor)
        rot_speed = 20
        scale = 1.0 + 0.3 + 0.2 * math.sin(math.rad((G_FixedFrame * 20) % 360))
      end

      love.graphics.setColor(col)
      local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, t.drawPosition.x, t.drawPosition.y, world_display_start_x, world_display_start_y)
      y = y - G_Globals.overallActorYOffset

      if t.isFlying and t.sleepTime == 0 and not t.isCorpse and t.isAway ~= true and not self.actorManager.player.isBlind then -- Don't bob the icon if the player is blind
        local bob = t.bobY
        x = x
        y = y + bob + t.actorData.targetCursorYOffset
      end

      local dx, dy = self.targetCursorImage:getDimensions()
      love.graphics.draw(self.targetCursorImage, x + G_Globals.halfTileSize + 1, y + G_Globals.halfTileSize + 1, G_FixedFrame / rot_speed, scale, scale, dx / 2, dy / 2)

      -----------------------------------------------
      self:drawActorNameTag(t, x, y)
    end
  end

  -----------------------------------------
  -- Draw a pair of of crossed swords if the player is dangerous
  if not self.safetyModeOn then
    local col = tools.cloneRGBA(G_getStrobeColour(STROBE_RED_XY, G_FixedFrame / 10))
    col[4] = 0.7
    love.graphics.setColor(col)
    local player_pos = self.actorManager.player.drawPosition
    local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x, player_pos.y,
            world_display_start_x, world_display_start_y)
    local w, h = G_PlayerIsDangerousImage:getDimensions()
    local off_x = -12
    local off_y = -48 -- + math.sin((G_FixedFrame / 10) * math.pi) * 10

    love.graphics.draw(G_PlayerIsDangerousImage, G_Globals.halfTileSize + off_x + px - w / 2,
        G_Globals.halfTileSize + off_y + py - h / 2, 0, 2, 2, 0, 0)
    -- Draw an arrow hilighting the player's position (if necessary)
  elseif not self.isOnFerry and not self.isSleeping and not self.gameOver and not self.isVictorious and self.hilightPlayerPositionTime > 0 then
    love.graphics.setColor(1, 1, 1, 1)

    local player_pos = self.actorManager.player.drawPosition
    local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player_pos.x, player_pos.y, world_display_start_x, world_display_start_y)
    local image = gUISprites["down_arrow"]

    if playerStats.permadeath then
      image = gUISprites["permadeath_arrow"]
    end

    local w, h = image:getDimensions()
    local off_x = -3
    local off_y = -16 - 48 + math.sin((G_FixedFrame / 10) * math.pi) * 10
    love.graphics.draw(image, G_Globals.halfTileSize + off_x + px - w / 2, G_Globals.halfTileSize + off_y + py - h / 2, 0, 2, 2, 0, 0)
  end


  if G_MouseHandler.mouseOn then
    if G_MouseHandler.x > G_WorldDisplayX then
      local x, y = self:convertMousePositionToMapXY()
      local px, py = self.map:convertMapXYToScreenXYFloat(self.tileScreenManager, x, y, world_display_start_x + 72, world_display_start_y)

      self:drawTileNameUnderXY(px, py, x+1, y+1)
    end
  elseif G_JoystickOn then
    local target_vec = self.targetVec
    if target_vec and target_vec:magnitude() > 0 then
      local end_x = math.floor(0.5 + self.actorManager.player.position.x + G_JoystickTargetingLineSize * target_vec.x / G_Globals.tileSize)
      local end_y = math.floor(0.5 + self.actorManager.player.position.y + G_JoystickTargetingLineSize * target_vec.y / G_Globals.tileSize)


      local x, y = self.map:convertWorldXYToMapXYZeroIndexed(end_x, end_y)
      local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, end_x, end_y, world_display_start_x + 24, world_display_start_y-48)

      self:drawTileNameUnderXY(px, py, x, y)
    end
  end

  love.graphics.setColor(1, 1, 1, 1)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawActorNameTag(t, x, y)
  -- Draw actor name-tag
  if not self:isWorldOutside() then
    -- Draw the target's name
    local name = t:getDisplayName()

    -- A horrible, horrible hack
    if name == "Nevin" and not self.speechArea.properties["knowOfNevin"] then
      name = "Shell"
    end

    -- A horrible, horrible hack
    if name == "Roche" then
      name = "Hermit"
    end

    local role = t:getDisplayRoleName() -- This is displayed UNDER the name of the character

    if name ~= nil and t.villageName ~= nil then -- Override the villager name with their home town if you're outside any town
      -- Overrride null villager names
      if not self.currentWorldData.isTown then
        if (math.floor(G_Frame / 60) % 2) == 0 then
          local r = G_Globals.actorTypeToRole[t.actorType]
          if r then role = tools.firstToUpper(r) end
        else
          role = CEconomy.economyNames[t.villageName] or "Nowhere"
        end

        if role then
          role = "\n(" .. tools.firstToUpper(role) .. ")"
        end
      end

      love.graphics.setFont(G_Globals.mainFont)
      local y_offset = 48 ---10
      local h = G_Globals.mainFont:getHeight()
      local box_h = h
      local w = G_Globals.mainFont:getWidth(name)

      -- Flip the position of the name tag above the character if the player is below them
      if self.actorManager.player.position.y > t.position.y then
        y = y - 100
      end

      if role then
        w = math.max(w, G_Globals.mainFont:getWidth(role))
        box_h = 4 + h * 2
      end

      local name_x = math.floor(x + G_Globals.halfTileSize - w / 2)

      love.graphics.setColor(0, 0, 0, 0.5)
      love.graphics.rectangle("fill", name_x - 2, y - 2 + y_offset, w + 6, box_h)

      do
        love.graphics.setColor(1,1,1,1)
        love.graphics.printf(name, name_x, math.floor(y + y_offset), w, "center")
      end

      if role then
        local col = tools.cloneRGBA(G_SecondaryColour)
        love.graphics.setColor(col)
        love.graphics.printf(role, name_x, math.floor(y + y_offset), w, "center")
      end
    end
  end
end


----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawRisingText(world_display_start_x, world_display_start_y)
  love.graphics.setFont(G_Globals.risingTextFont)
  for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Draw rising text
    local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.drawPosition.x, v.drawPosition.y,
            world_display_start_x, world_display_start_y)
    gRisingText.draw(v.ID, x, y)
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setFont(G_Globals.mainFont)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawActorDebugInfo(world_display_start_x, world_display_start_y)
  local old_font = love.graphics.getFont()
  love.graphics.setFont(G_Globals.miniFont)
  local player = self.actorManager.player

  for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Draw debug info
    if v.isCorpse or v.isPlayer then goto skip end
    local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.drawPosition.x, v.drawPosition.y,
            world_display_start_x, world_display_start_y)

    local fac  = "--p"
    if v.faction == "enemy" then fac = "--e" elseif v.faction ~= "player" then fac = "--n" end
    if v.isBoss or v.actorData.isBoss then fac = "--BOSS" end

    if v.bossFightData then
      fac = fac .. " Stage: " .. v.bossFightData.stage
    end

    if v.isAway then fac = fac .. " AWAY " end
    fac = fac .. " ID:" .. v.ID --(v.uniqueName or "")
    fac = fac .. " AT:" .. v.availableTime

    fac = fac .. " D: " .. v.distanceToPlayer

    if v.uniqueName and v.uniqueName ~= "" then
      love.graphics.print(v.actorType .. ":" .. v.uniqueName .. fac, x, y - 8, 0)
    else
      love.graphics.print(v.actorType .. fac, x, y - 8, 0)
    end
    --[[    if not v.isPlayer and v.blockPosition ~= nil and v.blockPosition.x > 0 and v.blockPosition.y > 0 then
      local dest_x, dest_y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.blockPosition.x, v.blockPosition.y, world_display_start_x, world_display_start_y)
      love.graphics.line(x + gGlobals.halfTileSize, y + gGlobals.halfTileSize, dest_x + gGlobals.halfTileSize, dest_y + gGlobals.halfTileSize)
      love.graphics.print("Block", dest_x, dest_y + 18, 0)
    end]]
    x = x + 5
    love.graphics.setColor(colourList[WHITE])
    --    love.graphics.rectangle("fill", x, y, 20, 20)

    love.graphics.setColor(colourList[WHITE])
    local s = ""

    if v.isWalking then s = s .. "W" end
    if v.isSwimming then s = s .. "S" end
    love.graphics.print(s, x, y + 24)

    -- Draw line to target
    love.graphics.setColor(1, 0, 0, 1)
    if not v.isPlayer and v.target then
      local x2, y2 = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.target.drawPosition.x, v.target.drawPosition.y, world_display_start_x, world_display_start_y)
      love.graphics.line(x + G_Globals.halfTileSize + 4, y + G_Globals.halfTileSize + 4, x2 + G_Globals.halfTileSize + 4, y2 + G_Globals.halfTileSize + 4)
      love.graphics.rectangle("fill", x + G_Globals.halfTileSize - 4, y + G_Globals.halfTileSize - 4, 8, 8)
    end

    love.graphics.setColor(1, 1, 0, 0.05)
    if not v.isPlayer and v.target == nil and not v.isCorpse then
      local tx, ty = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, player.drawPosition.x, player.drawPosition.y, world_display_start_x, world_display_start_y)
      love.graphics.line(tx + G_Globals.halfTileSize, ty + G_Globals.halfTileSize, x + G_Globals.halfTileSize, y + G_Globals.halfTileSize)
    end

    love.graphics.setColor(0, 1, 1, 0.8)
    if v.homePosition and v.villageName == self.currentWorldName then
      local tx, ty = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.homePosition.x, v.homePosition.y, world_display_start_x, world_display_start_y)
      love.graphics.line(tx + G_Globals.halfTileSize, ty + G_Globals.halfTileSize, x + G_Globals.halfTileSize, y + G_Globals.halfTileSize)
    end

    love.graphics.setColor(1, 0.5, 1, 0.8)
    if v.lastDetectedTargetPosition then
      local tx, ty = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.lastDetectedTargetPosition.x, v.lastDetectedTargetPosition.y, world_display_start_x, world_display_start_y)
      love.graphics.line(tx + G_Globals.halfTileSize, ty + G_Globals.halfTileSize, x + G_Globals.halfTileSize, y + G_Globals.halfTileSize)
      love.graphics.circle("fill", tx + G_Globals.halfTileSize, ty + G_Globals.halfTileSize, 6)
    end

    love.graphics.setColor(1, 1, 1, 1)
    ::skip::
  end
  love.graphics.setColor(1, 1, 1, 1)

  --  love.graphics.print("Dest", player_x, player_y, 0)
  love.graphics.setFont(old_font)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawActorAvailableTime(world_display_start_x, world_display_start_y)
  if G_ShowActorAvailableTime then
    local old_font = love.graphics.getFont()
    love.graphics.setFont(G_Globals.miniFont)
    local player = self.actorManager.player

    for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Draw available time
      if not v.isPlayer then
        local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.drawPosition.x, v.drawPosition.y,
                world_display_start_x, world_display_start_y)
        local draw_x, draw_y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.drawPosition.x,
                v.drawPosition.y, world_display_start_x, world_display_start_y)

        local s = "ID: " .. v.ID .. "\n" .. "T=" .. v.availableTime
        if v.numberOfNonWaitActionsPerformed then
          s = s .. "\nA=" .. v.numberOfNonWaitActionsPerformed
        end
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.print(s, x, y - 2)
        love.graphics.print(s, x, y + 2)
        love.graphics.print(s, x - 2, y)
        love.graphics.print(s, x + 2, y)

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.print(s, x, y)
      end
    end
    love.graphics.setFont(old_font)
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawCommotionDebugInfo(world_display_start_x, world_display_start_y)
  local old_font = love.graphics.getFont()
  love.graphics.setFont(G_Globals.miniFont)

  for _, v in ipairs(self.commotions) do
    local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.x, v.y, world_display_start_x,
            world_display_start_y)
    x = x + G_Globals.halfTileSize
    y = y + G_Globals.halfTileSize
    local r = G_Globals.halfTileSize + v.size * G_Globals.tileSize
    love.graphics.setColor(colourList[WHITE])
    love.graphics.rectangle("line", x - r, y - r, r * 2, r * 2)

    if v.creatorID then
      love.graphics.print("CID:" .. v.creatorID, x, y)
    end
  end
  love.graphics.setFont(old_font)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawDoorDebugInfo(world_display_start_x, world_display_start_y)
  for _, v in ipairs(self.doorsAndGates) do
    local x, y = self.map:convertMapXYToScreenXYFloat(self.tileScreenManager, v.x - 1, v.y - 1, world_display_start_x, world_display_start_y)
    x = x + G_Globals.halfTileSize
    y = y + G_Globals.halfTileSize
    love.graphics.print("Door: " .. v.doorAndGateOpenTime, x, y)
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawTriggerDebugInfo(world_display_start_x, world_display_start_y)
  self.triggerData:drawDebug(self.currentWorldName, world_display_start_x, world_display_start_y)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:getAllCommotionEvents()
  return self.commotions
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawMapDebug(scrx, scry)
  love.graphics.setFont(G_Globals.beebTileFont)
  love.graphics.setColor(0, 0, 0, 0.7)
  local sx, sy = self.tileScreenManager:getDimensions()
  love.graphics.rectangle("fill", scrx, scry, G_Globals.tileSize * (sx - 1), G_Globals.tileSize * (sy - 1))
  love.graphics.setColor(1, 1, 1, 1)


  ------------------------------------------------------
  -- Convert the entire visible map area to debug nodes
  self:drawDebugNavMapBackgroundColours(self.map:createNavigator(self.map.navMapWalkOnly):getGrid(), scrx, scry, { 1, 0, 0, 0.3 }) -- offset the others slightly so they don't overlap
  self:drawDebugNavMapBackgroundColours(self.map:createNavigator(self.map.navMapSwimOnly):getGrid(), scrx, scry, { 0, 1, 0, 0.3 }) -- offset the others slightly so they don't overlap
  self:drawDebugNavMapBackgroundColours(self.map:createNavigator(self.map.navMapWalkOrSwim):getGrid(), scrx, scry, { 0, 0, 1, 0.3 }) -- offset the others slightly so they don't overlap
  self:drawDebugNavMapBackgroundColours(self.map:createNavigator(self.map.navMapFly):getGrid(), scrx, scry, { 1, 1, 1, 0.3 }) -- offset the others slightly so they don't overlap

  love.graphics.setColor(1, 1, 1, .5)

  self:drawDebugNavMap(self.map:createNavigator(self.map.navMapWalkOnly):getGrid(), scrx, scry, "W")
  self:drawDebugNavMap(self.map:createNavigator(self.map.navMapSwimOnly):getGrid(), scrx + 8, scry, "S") -- offset the others slightly so they don't overlap
  self:drawDebugNavMap(self.map:createNavigator(self.map.navMapWalkOrSwim):getGrid(), scrx + 16, scry, "B") -- offset the others slightly so they don't overlap
  self:drawDebugNavMap(self.map:createNavigator(self.map.navMapFly):getGrid(), scrx + 24, scry, "F") -- offset the others slightly so they don't overlap
  self:drawDebugNavMapPositions(self.map:createNavigator(self.map.navMapWalkOnly):getGrid(), scrx, scry + 8)
  self:drawRuinDebug(scrx, scry)
  self:drawHerbDebug(scrx, scry)
  --  self:drawAmberiteDebug(scrx, scry)
  -- Draw the nav debug 'line'
  love.graphics.setColor(colourList[WHITE])
  local offset_x = G_Globals.tileSize / 2 - 4
  local offset_y = G_Globals.tileSize / 2 - 4
  for _, v in ipairs(self.map.navDebugData) do
    local x, y = self.map:convertMapXYToScreenXYFloat(self.tileScreenManager, v.x, v.y, scrx, scry)
    love.graphics.print(v.str, x + offset_x, y + offset_y)
  end

  love.graphics.setColor(colourList[BLUE])
  for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Draw actor debug
    local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.drawPosition.x, v.drawPosition.y, scrx, scry)
    if v.isPlayer then
      love.graphics.print("P", x + 0, y + 22)
    end
  end

  love.graphics.setColor(colourList[WHITE])
  for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Draw actor debug
    if v.lastDetectedTargetPosition ~= nil and v.lastDetectedTargetPosition.x ~= nil and v.lastDetectedTargetPosition.y ~= nil then
      local x, y = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, v.lastDetectedTargetPosition.x, v.lastDetectedTargetPosition.y, scrx, scry)
      love.graphics.print("L", x + 16, y + 22)
    end
  end

  love.graphics.setColor(colourList[WHITE])
  love.graphics.setFont(G_Globals.mainFont)
end

--------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:drawDebugNavMap(nav_map, scrx, scry, char)
  local hw, hh = self.tileScreenManager:getHalfWidthAndHeight()

  local cx = G_Globals.cameraTilePosition.x
  local cy = G_Globals.cameraTilePosition.y

  local world_x1 = cx - hw + 1 -- The + 1 is because we're adding a column to the screen to allow for scrolling
  local world_x2 = cx + hw
  local world_y1 = cy - hh + 1 -- The + 1 is because we're adding a row to the screen to allow for scrolling
  local world_y2 = cy + hh

  for y = world_y1, world_y2 - 1 do
    for x = world_x1, world_x2 - 1 do
      local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
      local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, scrx, scry)
      local w = nav_map:isWalkableAt(mx + 1, my + 1)
      if w then
        love.graphics.print(char, px, py)
      else
        love.graphics.print(".", px, py)
      end
    end
  end
end

--------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:drawDebugNavMapBackgroundColours(nav_map, scrx, scry, col)
  love.graphics.setColor(col[1], col[2], col[3], col[4])
  local hw, hh = self.tileScreenManager:getHalfWidthAndHeight()

  local cx = G_Globals.cameraTilePosition.x
  local cy = G_Globals.cameraTilePosition.y

  local world_x1 = cx - hw + 1 -- The + 1 is because we're adding a column to the screen to allow for scrolling
  local world_x2 = cx + hw
  local world_y1 = cy - hh + 1 -- The + 1 is because we're adding a row to the screen to allow for scrolling
  local world_y2 = cy + hh

  for y = world_y1, world_y2 - 1 do
    for x = world_x1, world_x2 - 1 do
      local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
      local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, scrx, scry)
      local w = nav_map:isWalkableAt(mx + 1, my + 1)
      if w then
        love.graphics.rectangle("fill", px, py, 48, 48)
      end
    end
  end
end

--------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:drawRuinDebug(scrx, scry)
  local hw, hh = self.tileScreenManager:getHalfWidthAndHeight()

  local cx = G_Globals.cameraTilePosition.x
  local cy = G_Globals.cameraTilePosition.y

  local world_x1 = cx - hw + 1 -- The + 1 is because we're adding a column to the screen to allow for scrolling
  local world_x2 = cx + hw
  local world_y1 = cy - hh + 1 -- The + 1 is because we're adding a row to the screen to allow for scrolling
  local world_y2 = cy + hh

  for y = world_y1, world_y2 - 1 do
    for x = world_x1, world_x2 - 1 do
      local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, scrx, scry)

      if self:isMinorRuinAtWorldXY(x, y) then
        love.graphics.print("RUIN", px, py + 24)
      end
    end
  end
end

--------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:drawHerbDebug(scrx, scry)
  local hw, hh = self.tileScreenManager:getHalfWidthAndHeight()

  local cx = G_Globals.cameraTilePosition.x
  local cy = G_Globals.cameraTilePosition.y

  local world_x1 = cx - hw + 1 -- The + 1 is because we're adding a column to the screen to allow for scrolling
  local world_x2 = cx + hw
  local world_y1 = cy - hh + 1 -- The + 1 is because we're adding a row to the screen to allow for scrolling
  local world_y2 = cy + hh

  for y = world_y1, world_y2 - 1 do
    for x = world_x1, world_x2 - 1 do
      local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, scrx, scry)

      local str = ""
      if self:isHerbAtWorldXY(x, y) then
        str = str .. "HERB "
      end

      if self:isFoodAnimalAtWorldXY(x, y) then
        str = str .. "HUNT "
      end

      if self:isSleathenAtWorldXY(x, y) then
        str = str .. "SLEATHEN "
      end

      if str ~= "" then
        love.graphics.print(str, px, py + 24)
      end
    end
  end
end

--------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:drawDebugNavMapPositions(nav_map, scrx, scry)
  local hw, hh = self.tileScreenManager:getHalfWidthAndHeight()

  local cx = G_Globals.cameraTilePosition.x
  local cy = G_Globals.cameraTilePosition.y

  local world_x1 = cx - hw + 1 -- The + 1 is because we're adding a column to the screen to allow for scrolling
  local world_x2 = cx + hw
  local world_y1 = cy - hh + 1 -- The + 1 is because we're adding a row to the screen to allow for scrolling
  local world_y2 = cy + hh

  for y = world_y1, world_y2 - 1 do
    for x = world_x1, world_x2 - 1 do
      local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
      local px, py = self.map:convertWorldXYToScreenXYFloat(self.tileScreenManager, x, y, scrx, scry)
      --      love.graphics.print("x:" .. (mx) .. ",y:" .. (my), px, py) -- Chunk xy
      --      love.graphics.print("x:" .. (x) .. ",y:" .. (y), px, py+8) -- World xy
    end
  end
end

--------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:drawWorldDisplay(x, y)
  if G_EnableInstrumentation then
    G_stateGame.drawWorldDisplay = prof.instrumentFunc("stateGame.drawWorldDisplay")
  end

  local line_width = 0
  love.graphics.setColor(colourList[WHITE])
  self.tileScreenManager:draw(x + line_width, y + line_width)
  if G_ScreenCanvas then
    love.graphics.setCanvas(G_ScreenCanvas)
  end
  -- Draw a box around the main map display
  if line_width > 0 then
    local sx, sy = self.tileScreenManager:getDimensions()

    sx = (sx - 1) * G_Globals.tileSize + (line_width * 2)
    sy = (sy - 1) * G_Globals.tileSize + (line_width * 2)

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.rectangle("line", x, y, sx, sy)
  end
  love.graphics.setColor(colourList[WHITE])

  ------------------------------------------------------------
  local old_shader = love.graphics.getShader()
  love.graphics.setShader(G_ShaderDottedLine)
  local t = G_Frame
  if G_Options.photosensitivity then
    t = math.floor(t / 10)
  end
  G_ShaderDottedLine:send("iTime", t)

  for _, v in ipairs(G_AllDashLines) do
    love.graphics.setColor(v.col)
    love.graphics.line(v.x1 + x, v.y1 + y, v.x2 + x, v.y2 + y)
  end
  G_AllDashLines = {}
  love.graphics.setShader(old_shader)
  love.graphics.setColor(colourList[WHITE])
  ------------------------------------------------------------
end

----------------------------------------------------------------------------------------------------------------
-- UI Drawing Area
----------------------------------------------------------------------------------------------------------------
function G_stateGame:drawRightHandGUI()
  love.graphics.setColor(colourList[WHITE])

  if self.isTopMenuOpen then
    self:drawUICategories()
  else
    self:drawEscapeKeyArc(G_Globals.screenWidth - G_EdgeArcIconWidth, 0)
  end

  if self.mapFadeFraction ~= 0 then
    self:drawMap()
  end

  self.sellPanel:draw()
  self.buyPanel:draw()
  self.inventoryPanel:draw()
  self.notePanel:draw()

  if self.isTotalTextStackOn then
    self:drawTotalTextStack()
  end
end
------------------------------------------------------------------------------------------
function G_stateGame:drawTotalTextStack()
  love.graphics.setColor(0, 0, 0, 0.8)
  love.graphics.rectangle("fill", 0, G_Globals.totalTextBoxStackY, G_Globals.screenWidth, G_Globals.totalTextBoxStackHeight + 4)

  love.graphics.setColor(1, 1, 1, 1)

  local actual_text_box_height = self.totalTextBoxStack.totalTextHeight
  self.maxTotalTextStackCursorPosition = #self.totalTextStack - self.totalTextBoxStack:getMaxLinesDisplayed() + 1

  if self.totalTextStackCursor < self.maxTotalTextStackCursorPosition then
    self.totalTextBoxStack:draw(G_Globals.totalTextBoxStackX + 4, G_Globals.totalTextBoxStackHeight - actual_text_box_height + 2)
  else
    self.totalTextBoxStack:draw(G_Globals.totalTextBoxStackX + 4, G_Globals.totalTextBoxStackY + 2)
  end
  love.graphics.setColor(G_PrimaryColour)
  love.graphics.rectangle("line", G_Globals.totalTextBoxStackX, G_Globals.totalTextBoxStackY, G_Globals.totalTextBoxStackWidth, G_Globals.totalTextBoxStackHeight + 2)

  local tx = 0
  local ty = G_Globals.totalTextBoxStackY + 4 + G_Globals.totalTextBoxStackHeight

  -- Draw bottom instruction area
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", tx, ty, G_Globals.screenWidth, 30)

  if self.scrollbar then
    if scrollbar_manager.isActive(self.scrollbar) then
      scrollbar_manager.draw(self.scrollbar, 0, 0, G_PrimaryColour, G_SecondaryColour, (#self.totalTextStack - #self.totalTextBoxStack.lines) - self.totalTextStackCursor + 2)
    end
  end

  -- Show text at the bottom
  if self.maxTotalTextStackCursorPosition > 0 then
    love.graphics.setColor(G_PrimaryColour)
    if G_JoystickOn then
      love.graphics.printf(G_JoystickToGlyph("Escape") .. " = Close, " .. G_JoystickToGlyph("Stick") ..  " = Scroll Up/Down, +" .. G_JoystickToGlyph("FastScroll") .. " = Scroll by page", tx, ty, G_Globals.screenWidth, "center")
    elseif G_MouseHandler.mouseOn then
      love.graphics.printf("Escape/" .. G_JoystickToGlyph("RMB") .. " = Close, Cursors/Mouse Wheel = Scroll Up/Down, +Shift = Scroll by page", tx, ty, G_Globals.screenWidth, "center")
    else
      love.graphics.printf("Escape/" .. G_Globals.keyTotalTextStack:upper() .. " = Close, Cursors/Mouse Wheel = Scroll Up/Down, +Shift = Scroll by page", tx, ty, G_Globals.screenWidth, "center")
    end
  else
    love.graphics.setColor(G_PrimaryColour)
    if G_JoystickOn then
      love.graphics.printf(G_JoystickToGlyph("Escape") .. " = Close", tx, ty, G_Globals.screenWidth, "center")
    elseif G_MouseHandler.mouseOn then
      love.graphics.printf("Escape/" .. G_JoystickToGlyph("RMB") .. " = Close", tx, ty, G_Globals.screenWidth, "center")
    else
      love.graphics.printf("Escape/" .. G_Globals.keyTotalTextStack:upper() .. " = Close, Cursors/Mouse Wheel = Scroll Up/Down, +Shift = Scroll by page", tx, ty, G_Globals.screenWidth, "center")
    end
  end

  G_drawExitButtonOnPanel("TotalTextStack")
end

----------------------------
function G_stateGame:canZoomIn()
  if self.actorManager.player.isSailing and self:isWorldOutside() then
    return false
  end
  return self:isWorldOutside()
end

----------------------------
function G_stateGame:canZoomOut()
  local world_data = worldData.getWorldDataWithName(self.currentWorldName)
  return world_data.isZoom
end

--------------------------------------------------------
function G_stateGame:isPlayerCriminal()
  return self.villageSim:getFine(self.currentWorldName) > 0
end

--------------------------------------------------------
function G_stateGame:canForceZoomOut()
  local player = self.actorManager.player
  local data = worldData.getWorldDataWithName(self.currentWorldName)
  local root_under_player = self.map:getRootAtWorldXYZeroIndexed(player.position.x, player.position.y)

  if root_under_player == "stairsUp" or root_under_player == "stairsDown" or root_under_player == "floorDoor" then return false end

  if self:canZoomOut() and (not self:isNonAwayMovingEnemyPresent())
    and (self.actorManager.player.target == nil or self.actorManager.player.target.faction == "friend" or self.actorManager.player.target.faction == "none" or self.actorManager.player.target.actorData.moveSpeed == 0) then
    if data.isTown then
      return true
    end

    if data.dungeonType == nil then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:shouldHaveWeaponOut()
  local data = worldData.getWorldDataWithName(self.currentWorldName)

  if self:isWorldOutside() then return true end
  if data.dungeonType ~= nil then return true end
  if data.isTown then
    if not self.safetyModeOn then return true end
  elseif self:isEnemyPresent() then
    return true
  elseif not self.safetyModeOn then
    return true
  end
  return false
end

--------------------------------------------------------
function G_stateGame:getVisibleActorTargetingPlayerWithRouteToPlayer()
  local t = nil
  local player = self.actorManager.player

--  player:clearNavigationCostAtMapXY(player.position.x, player.position.y)
  for _, v in ipairs(player.subChunkNeighbours) do -- Used to test for cowardice
    v:clearNavigationCostAtMapXY(v.position.x, v.position.y)
  end

  for _, v in ipairs(player.subChunkNeighbours) do -- Used to test for cowardice
    if v.isCreature and not v.isAway and not v.isDead and not v.isCorpse and v.fallingTime == 0 and v.faction == "enemy" and v:getIsVisibleToPlayer() and v:isKillable() then
      if v.target == player then
        local steps = self.map:getNavStepsFromXYToXY(v.navigator, v.position.x, v.position.y, player.position.x, player.position.y, v)
        if steps and #steps > 0 then
          t = v
          break
        end
      end
    end
  end

--  player:blockNavigationAtMapXYIfNeeded(player.position.x, player.position.y)
  for _, v in ipairs(player.subChunkNeighbours) do -- Used to test for cowardice
    v:blockNavigationAtMapXYIfNeeded(v.position.x, v.position.y)
  end

  return t
end

--------------------------------------------------------
function G_stateGame:isEnemyPresent()
  -- Delay the reward until a suitable time after the last death
  for _, v in ipairs(self.actorManager.actorArray) do -- Check for the presence of ANY enemy
    if v.isCreature and not v.isDead and not v.isCorpse and v.fallingTime == 0 and (v.faction == "enemy" or (v.faction == "none" and v.target == self.actorManager.player and v.actorData.meleeWeapon)) then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:isNonAwayMovingEnemyPresent()
  for _, v in ipairs(self.actorManager.actorArray) do -- Check for the presence of ANY enemy (used for letting us know we can zoom out)
    if v.isCreature and not v.isDead and not v.isAway and not v.isCorpse and v.actorData.moveSpeed > 0 and v.fallingTime == 0
    and (v.faction == "enemy"
     or (v.faction == "none"  and v.target == self.actorManager.player and v.actorData.meleeWeapon)) then
      return true
    end
  end
  return false
end

----------------------------
function G_stateGame:isSkillUsableByPlayer(name)
  local player = self.actorManager.player
  local is_outside = self:isWorldOutside()
  local actions = self.actorManager.actionClass
  local data = actions:getActionDataWithName(name)
  if is_outside and not data.canUseInOverworld then return false end
--  if is_outside and player.isSailing and not data.canUseAsShip then return false end
  if self.isAnimationBlocking then return false end
  if self.speechArea.isOpen then return false end
  if actions:doesPlayerHaveEnoughEnergyForActionWithName(player, name) == false then return false end
  if player:isCooldownFinished(name) == false then return false end
  if player:isCooldownFinished("global") == false then return false end
  return true
end

----------------------------
function G_stateGame:isSkillUsableByActorAndCooledDown(name, actor)
  if self.speechArea.isOpen then return false end
  if self.actorManager.player:isCooldownFinished("global") == false then return false end
  if self.isAnimationBlocking then return false end
  if not actor.isPlayer and actor:isCooldownFinished(name) == false then return false end

  local actions = self.actorManager.actionClass
  if actor.isPlayer then
    if actions:doesPlayerHaveEnoughEnergyForActionWithName(actor, name) == false then
      return false
    end
  elseif actions:doesActorHaveEnoughEnergyForActionWithName(actor, name) == false then
    return false
  end

  local data = actions:getActionDataWithName(name)
  local is_outside = self:isWorldOutside()
  if is_outside and not data.canUseInOverworld then return false end
  if is_outside and actor.isSailing and not data.canUseAsShip then return false end

  return true
end

----------------------------
function G_stateGame:getCooldownFractionForActorUsingSkill(a, s)
  local cooldown = a.cooldowns[s]
  if a.cooldowns[s] == nil then return 0 end

  local actions = self.actorManager.actionClass
  local data = actions:getActionDataWithName(s)
  if data.cooldown == nil or data.cooldown == 0 then return 0 end

  return cooldown / data.cooldown
end

----------------------------
function G_stateGame:overloadCurrentAndHilightedWeaponsFromInventory()
  local hilighted_item = nil
  local current_weapon = nil
  local inv = self.inventoryPanel.sortedInventory
  for i, v in ipairs(inv) do
    if i == self.inventoryPanel.cursorPosition then
      hilighted_item = v
    end

    if self.actorManager.player.meleeInventoryID == v.ID then
      current_weapon = v
    end
  end
  return current_weapon, hilighted_item
end

----------------------------
function G_stateGame:overloadCurrentAndHilightedWeaponsFromSellPanel()
  local hilighted_item = nil
  local current_weapon = nil
  local inv = self.sellPanel.sortedInventory
  for i, v in ipairs(inv) do
    if i == self.sellPanel.cursorPosition then
      hilighted_item = v
    end

    if self.actorManager.player.meleeInventoryID == v.ID then
      current_weapon = v
    end
  end
  return current_weapon, hilighted_item
end

----------------------------
function G_stateGame:overloadCurrentAndHilightedWeaponsFromBuyPanel()
  local hilighted_item = nil
  local current_weapon = nil
  local inv = self.buyPanel.sortedInventory
  for i, v in ipairs(inv) do
    if i == self.buyPanel.cursorPosition then
      local dat = self:getObjectDataWithObjectType(v.ID)
      hilighted_item = dat
      if self.actorManager.player.meleeInventoryID == v.ID then
        current_weapon = dat
      end
      break
    end
  end
  return current_weapon, hilighted_item
end

---------------------------------------------------------
-- Record things that have been unlocked
function G_stateGame:recordUnlockedData(data)
  if data.location == "Zoom" then
    data.location = self.zoomX .. ":" .. self.zoomY
  else -- DO NOT RECORD
    if self.currentWorldData and self.currentWorldData.dungeonType ~= "fixed" then return end
  end

  if not self.unlockedData then self.unlockedData = {} end
  for _, v in ipairs(self.unlockedData) do
    if v.location == data.location and ((data.key and data.key == data.key) or (data.x and data.x == v.x and data.y and data.y == v.y)) then
      return -- already there
    end
  end

  self.unlockedData[#self.unlockedData + 1] = data
end

---------------------------------------------------------
  -- Go through all things that are supposed to be unlocked and ensure they are unlocked
function G_stateGame:removePreviouslyOpenedLocks(level)
  if level == "Zoom" then
    if self.zoomX then
      level = self.zoomX .. ":" .. self.zoomY
    elseif playerStats.preZoomWorldPositionX then
      level = playerStats.preZoomWorldPositionX .. ":" .. playerStats.preZoomWorldPositionY
    else
      return
    end
  end -- Don't open locks on temporary levels

  if not self.unlockedData then
    self.unlockedData = {}
    return
  end

  LogInfo("LOCKS TO REMOVE: " .. #self.unlockedData)

  for _, v in ipairs(self.unlockedData) do
    if v.location == level then
      local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAndData(level, "lock", v.key)
      if trigger then
        self.triggerData:deleteTriggerOnLevelWithID(level, trigger.ID)
      end

      -- Convert locked door into closed door etc.
      if v.x and v.y then
        local dmx, dmy = self.map:convertWorldXYToMapXYZeroIndexed(v.x, v.y)
        local current = self.map:getRootAtMapXYZeroIndexed(dmx, dmy)
        local unlock_tile_data = CCellData.unlockTileData[current]
        if unlock_tile_data then
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, unlock_tile_data.tile) -- Unlock the door
          local cell = self.map:getCellXYZeroIndexed(dmx, dmy)
          cell.doorAndGateOpenTime = 0
        end
      end
    end
  end
end
----------------------------------------------------------------------------------------------------------------

function G_stateGame:removePreviouslyPickedUpObjects(level)
  -- Now go through all things that are supposed to be picked up and ensure they are removed
  if playerStats.uniqueItemsCollected == nil then
    playerStats.uniqueItemsCollected = {}
  end

  if playerStats.fishFound == nil then
    playerStats.fishFound = {}
  end

  for _, v in ipairs(playerStats.uniqueItemsCollected) do
    if v.location == level then
      local t = self.triggerData:getTriggerWithID(level, v.ID) -- Get the trigger data
      if t then
        local x = t.x
        local y = t.y
        self.triggerData:deleteTriggerOnLevelWithID(level, v.ID)

        if x and y then
          local dmx, dmy = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
          local current = self.map:getRootAtMapXYZeroIndexed(dmx, dmy)
          local loot_tile_data = CCellData.lootedTileData[current]
          if loot_tile_data then
            self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, loot_tile_data) -- replace the looted item
            local cell = self.map:getCellXYZeroIndexed(dmx, dmy)
          end
        end
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------
-- Misc functions
----------------------------------------------------------------------------------------------------------------
function G_stateGame:clampXYToScreen(x, y)
  local dx, dy = self.tileScreenManager:getDimensions()
  x = math.min(math.max(0, x), (dx * G_Globals.tileSize) - 1)
  y = math.min(math.max(0, y), (dy * G_Globals.tileSize) - 1)
  return x, y
end

----------------------------------------------------------------------------------------------------------------
-- Fixed update functions
----------------------------------------------------------------------------------------------------------------
function G_stateGame:hasWalkedOffMapEdge()
  local player = self.actorManager.player
  if player.hasJustMoved and self:isWorldOutside() == false then
    local pos = player.position
    local data = worldData.getWorldDataWithName(self.currentWorldName)

    if self:isXYInFleeZone(pos.x, pos.y) then
      return true
    end
  end
  return false
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:hasFallenIntoHole()
  local player = self.actorManager.player
  if self:isWorldOutside() == false and player:isLocationHole() then
    if self.actorManager.player.fallingTime >= G_Globals.maxFallingTime then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:updateColours()
  if self.actorManager == nil or self.actorManager.player == nil then return end

  local world = self.currentWorldData

  if world.dungeonType then
    G_setPrimaryAndSecondaryColours(self:getWorldHue1Hue2Hue3AndSaturation())
  elseif world.isTown then
    G_setPrimaryAndSecondaryColours(self:getWorldHue1Hue2Hue3AndSaturation())
  else
    G_setPrimaryAndSecondaryColours(calendar.getHue1Hue2Hue3AndSaturation())
  end

  self:displayRevelationPalette()
  self:displayLifeSightPalette()
  self:displayMadnessPalette()
  self:displayBerserkPalette()

  self:displayGameOverPalette()
  self:displayFinalSequencePalette()

  if self.finalSequence then
    self.finalSequenceCloud:update(FIXED_UPDATE_TIME)
  end

  if G_DebugHue1 then
    G_setPrimaryAndSecondaryColours(G_DebugHue1, G_DebugHue2, G_DebugHue3, G_DebugSaturation)
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displayFinalSequencePalette()
  if not self.finalSequence then return end
  local gt = gGameTurn / 600
  gt = gt + 0.8
  local r, g, b = 0, 0, 0
  gt = gt % 1

  r, g, b = tools.HSL(gt, 0.6, 0.5)
  G_PrimaryColour = { r, g, b, 1 }

  gt = (gt + 0.3) % 1
  r, g, b = tools.HSL(gt, 0.5, 0.5)
  G_SecondaryColour = { r, g, b, 1 }

  gt = (gt + 0.6) % 1
  r, g, b = tools.HSL(gt, 0.5, 0.4)
  G_TertiaryColour = { r, g, b, 1 }
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displayMadnessPalette()
  local gt = gGameTurn / 60
  local r, g, b = 0, 0, 0
  gt = gt % 1

  if self.actorManager and self.actorManager.player then
    if self.actorManager.player.isMad then
      r, g, b = tools.HSL(gt, 0.5, 0.5)
      G_PrimaryColour = { r, g, b, 1 }

      gt = (gt + 0.3) % 1
      r, g, b = tools.HSL(gt, 0.5, 0.5)
      G_SecondaryColour = { r, g, b, 1 }

      gt = (gt + 0.3) % 1
      r, g, b = tools.HSL(gt, 0.5, 0.5)
      G_TertiaryColour = { r, g, b, 1 }
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displayLifeSightPalette()
  if self.actorManager and self.actorManager.player and self.actorManager.player:isLifeSightActive() then
    G_PrimaryColour   = { 0.7, 0.7, 0.7, 1 }
    G_SecondaryColour = { 0.5, 0.5, 0.5, 1 }
    G_TertiaryColour  = { 0.2, 0.2, 0.2, 1 }
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displayRevelationPalette()
  if self.actorManager and self.actorManager.player and self.actorManager.player:isRevelationActive() then
    G_PrimaryColour   = { 0, 0.8, 0.2, 1 }
    G_SecondaryColour = { 0, 0.6, 0.2, 1 }
    G_TertiaryColour  = { 0, 0.2, 0.2, 1 }
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displayBerserkPalette()
  if self.actorManager and self.actorManager.player and self.actorManager.player:isBerserkActive() then
    local f           = ((G_FixedFrame / 3) % 10) / 10
    f                 = math.sin(math.pi * 2 * f)
    f                 = 0.75 + (f * 0.25)

    G_PrimaryColour   = { .75 + 0.25 * f, 0 * f, 0, 1 }
    G_SecondaryColour = { 0.7 + 0.3 * f, 0.3 * f, 0, 1 }
    G_TertiaryColour  = { 0.3 + 0.2 * f, 0, 0, 1 }
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displayGameOverPalette()
  local f = math.min(1, self.gameOverTime / 1)
  if self.isGameOver then
    G_PrimaryColour   = tools.lerpColour(G_OldPrimaryColour, { 1, 0, 0, 1 }, f)
    G_SecondaryColour = tools.lerpColour(G_OldSecondaryColour, { 0.5, 0, 0, 1 }, f)
    G_TertiaryColour  = tools.lerpColour(G_OldTertiaryColour, { 0.25, 0, 0, 1 }, f)
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:displaySleepPalette()
  local f = math.min(1, self.sleepTime / 1)
  if self.isSleeping then
    G_PrimaryColour   = tools.lerpColour(G_OldPrimaryColour, { 1, 0, 0, 1 }, f)
    G_SecondaryColour = tools.lerpColour(G_OldSecondaryColour, { 0.5, 0, 0, 1 }, f)
    G_TertiaryColour  = tools.lerpColour(G_OldTertiaryColour, { 0.25, 0, 0, 1 }, f)
  end
end

------------------------------------------------------------------------------------
function G_stateGame:getLightLevel()
  if self.currentWorldData.dungeonType ~= nil then return 1 end
  return self:getCalendar().getLightLevel()
end

------------------------------------------------------------------------------------
--[[function stateGame:getIsInLightAtScreenPositionXY(x, y)
  if self:getLightLevel() > gGlobals.lightLevelConsideredDark then return true end

  for _, l in ipairs(self.lights) do
    local dx = (x - l.x) / gGlobals.tileSize
    local dy = (y - l.y) / gGlobals.tileSize
    local r2 = l.lightRadius
    r2 = r2 * r2
    if (dx * dx + dy * dy) <= r2 then
      return true
    end
  end
  return false
end]]
----------------------------------------------------------------------------------------------------------------
-- Go through the entire area and register which creature generators are in this overworld region
function G_stateGame:updateCurrentActiveMonsterGeneratorsAtRangeXY(x, y)
  prof.timeSection("updateCurrentActiveMonsterGeneratorsAtRangeXY", 1)
  local radius                = 10

  local x1                    = x - radius
  local y1                    = y - radius
  local x2                    = x + radius
  local y2                    = y + radius

  local list                  = self.triggerData:getAllTriggersWithActionInRange(self.currentWorldName, "mon", x1, y1, x2, y2)

  -- We now have a list of active creature generators in this area
  local new_active_generators = {}
  for _, v in ipairs(list) do
    local code = v.x .. ":" .. v.y

    -- If this code does not exist in the old list, then it is new...
    if not playerStats.activeCreatureGenerators[code] then -- Spawn a new monster!
      new_active_generators[code] = v.ID -- Build a new dictionary
      if not self.actorManager:getCreatureWithGeneratorID(v.ID) then -- Don't generate monsters twice
        LogInfo("Activating monster generator: " .. v.data)
        local monster = self.actorManager:spawnOverworldEnemyBasedOnOverworldGeneratorNumber(v.data, v.x, v.y)
        if monster then
          monster.roamRange = v.radius - 1 -- Radii on triggers defaults to '1', so if we don't want them to roam at all, we alter  the roam range by -1
          monster.generatorID = v.ID
        end
      end
    else
      new_active_generators[code] = playerStats.activeCreatureGenerators[code] -- Build a new dictionary
    end
  end
  -- And swap out the old list for the new list
  playerStats.activeCreatureGenerators = tools.deepcopy(new_active_generators)
  prof.timeSection("updateCurrentActiveMonsterGeneratorsAtRangeXY")
end

---------------------------------------------------------------------------------------------------------------
function G_stateGame:getModeAndFractionFromEnvelopeAndTime(envelope, time)
  assert(envelope, "Needs an envelope passed to it")
  if time >= envelope[#envelope].time then
    return envelope[#envelope].mode, 1
  end

  local index = nil
  for i = 1, #envelope do
    if time >= envelope[i].time then
      index = i
    end
  end

  assert(index, "Time does not correspond to any envelope period!")
  local t1 = envelope[index].time
  local t2 = envelope[index + 1].time
  local frac = (time - t1) / (t2 - t1) -- Get the fraction of how far through this mode we are
  return envelope[index].mode, frac
end

---------------------------------------------------------------------------------------------------------------
function G_stateGame:updateFerryTime(dt)
  local old_mode = self:getModeAndFractionFromEnvelopeAndTime(gFerryEnvelope, self.ferryTime)

  self.ferryTime = self.ferryTime + FIXED_UPDATE_TIME

  local mode, frac = self:getModeAndFractionFromEnvelopeAndTime(gFerryEnvelope, self.ferryTime)

  if old_mode ~= mode then
    if mode == "START_FADE_OUT" then
    elseif mode == "START_FADE_OUT_END" then
      self:zoomOut()
      G_MusicHandler.playImmediatelyWithNoLoop("music/Ferry.xm")

      local x2, y2 = self.triggerData:findTriggerXYOnLevelWithAction(gOverworldName, self.ferryDestination)
      assert(self.ferryDestination, "No teleport trigger found for: " .. self.ferryDestination)
      self:addText("You board the ferry and head to open sea!")

      playerStats.postFerryX = x2
      playerStats.postFerryY = y2
    elseif mode == "SAILING_FADE_IN_START" then
    elseif mode == "SAILING_FADE_IN_END" then
    elseif mode == "SAILING_FADE_OUT_START" then
    elseif mode == "SAILING_FADE_OUT_END" then
      self.actorManager.player:forceToXY(playerStats.postFerryX, playerStats.postFerryY)

      playerStats.postFerryX = nil
      playerStats.postFerryY = nil

      self:addText("You arrive at your destination.")

      local ticks = math.floor(calendar.ticksPerDay / 3)
      self:addTicksToCalendar(ticks)
      self:updateColours()
    elseif mode == "LANDING_FADE_IN_START" then
    elseif mode == "LANDING_FADE_IN_END" then
      self.ferryTime = 0
      self.isOnFerry = false
      self:playMusicIfPossible()
      self:saveCheckpoint(self.currentWorldName, self.actorManager.player.position.x, self.actorManager.player.position.y)
    else
      error("Incorrect envelope mode: " .. mode)
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:isMainUIOpen()
  return G_Options.isLeftHandUIOpen or self.characterPanel.isOpen
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:unlockArena()
  local depth = self:getDungeonDepth()

  self:removeWards()
  self:startWhiteFlash()
  self.actorManager.player:cureAll()
  self.actorManager.player:updateStatusEffects(0)

  G_MusicHandler.interruptTrack("music/VictoryShort.xm")
  local resume_music = self:getIdealMusicName() -- Quickly resume 'normal' music so that after the victory track has played, it will go back to that
  if resume_music then
    G_MusicHandler.setResumeTrack(resume_music, true)
  end

  G_startScreenShakeTimeAndPower(0.5, 20)
  playerStats.arenaStage = -1
  self:addText("Completed the {col1}Lament Gauntlet{white}: stage " .. depth .. "!")
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:checkForArenaEnd()
  local depth = self:getDungeonDepth()
  if depth and self:getDungeonRootNameFromFilename(self.currentWorldName) == "dungeon6" and not self.currentWorldData.isFinalBoss then
    -- See if we've come to the end of the arena
    local arena_stages = self:getArenaStageLengthFromDepth(depth)
    if playerStats.arenaStage ~= -1 and self.actorManager:getLivingArenaEnemyCount() == 0 and playerStats.arenaStage >= arena_stages then
      self:unlockArena()
      return true
    end
  end
end
---------------------------------------------------------------
G_LoadedArenaData = false
G_arenaCreatures = {}

function G_stateGame:getArenaStageLengthFromDepth(depth)
  if not G_LoadedArenaData then return 0 end
  return #G_arenaCreatures[depth] or 0
end
---------------------------------------------------------------
function G_stateGame:initialiseArena()
  playerStats.arenaTick = -1
  playerStats.arenaNextStageTick = 0
  playerStats.arenaStage = 0
end
---------------------------------------------------------------
function G_stateGame:processArena(tick)
  local depth = self:getDungeonDepth()

  if depth == nil or depth < 1 or self.currentWorldData.isFinalBoss then return end

  local array = G_arenaCreatures[depth]

  if playerStats.arenaStage == -1 then return end
  if array == nil then return end
  if playerStats.arenaStage >= #array then return end

  local current_tick = playerStats.arenaTick
  local new_total = playerStats.arenaTick + tick

  local keep_going = true

  local added_an_actor = false

  while current_tick < new_total do
    current_tick = current_tick + 1

    while keep_going do
      keep_going = false
      if current_tick == playerStats.arenaNextStageTick then
        playerStats.arenaStage = playerStats.arenaStage + 1

        local xys = self.triggerData:findTriggersXYOnLevelWithAction(self.currentWorldName, "spawn")
        local valid_positions = {}
        for _, v in ipairs(xys) do
          if not self.actorManager:getCreatureAtWorldXY(v[1], v[2]) then
            valid_positions[#valid_positions+1] = {x = v[1], y = v[2]}
          end
        end

        local pos = tools.getRandomArrayEntryUsingToolRandom(valid_positions)
        if pos and pos.x then
          local stage = math.min(playerStats.arenaStage, #array)

          local creature = array[stage][1] or "beetle"
          local tick_change = array[stage][2] or 80

          if playerStats.arenaStage < #array and tick_change == 0 then
            keep_going = true
          end

          playerStats.arenaNextStageTick = playerStats.arenaNextStageTick + tick_change
          self.actorManager:addActor(creature, pos.x, pos.y)
          self.actorManager:getActionClass().drawParticleTrail(CVector(0, -4) + pos, pos, "line")
          added_an_actor = true

        else
          break -- Can't find a safe place, so hold off for now
        end
      end
    end
  end

  if added_an_actor then
    G_playSFXRSound("teleport")
  end

  if self.actorManager:getLivingArenaEnemyCount() == 0 then
    playerStats.arenaNextStageTick = math.min(playerStats.arenaNextStageTick, playerStats.arenaTick + 50)
  end

  if playerStats.arenaStage == #array then
    self:unlockArena()
  end

  playerStats.arenaTick = new_total
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:getTimeUntilNextArenaWave()
  if playerStats.arenaStage and playerStats.arenaStage > -1 then
    return playerStats.arenaNextStageTick - playerStats.arenaTick
  end
  return 0
end

----------------------------------------------------------------------------------------------------------------
gFixedUpdateCycle = false
function G_stateGame:fixedUpdate()
  if G_EnableInstrumentation then
    self.fixedUpdate = prof.instrumentFunc("stateGame.fixedUpdate")
  end

  prof.instrumentSectionStart("fixedUpdate1")

  -- If there's a menu open, also open the left side
  if G_Options.isLeftHandUIOpen or self:isRightHandMenuOpen() then
    if self.leftHandUIFraction == 0 then
      G_MouseHandler.removeRegionSubLabels("MainGame") -- Reset the UI
    end

    self.leftHandUIFraction = self.leftHandUIFraction + 0.2
  else
    if self.leftHandUIFraction == 1 then
      G_MouseHandler.removeRegionSubLabels("MainGame") -- Reset the UI
    end

    self.leftHandUIFraction = self.leftHandUIFraction - 0.2
  end
  self.leftHandUIFraction = math.clamp(self.leftHandUIFraction, 0, 1)

  -- prof.tagFunc(G_stateGame.fixedUpdate, nil)
  if self.currentWorldName == gOverworldName then
    self:tutorial("overworld")
  end

  -- self:startProfile()

  if self.actorManager.player.isDeaf then G_PlayerDeaf = true else G_PlayerDeaf = false end

  gFixedUpdateCycle = true

  if not tutorials.seen["targeting"]
  and self.currentWorldName ~= "Yarrow"
  and not self:isWorldOutside()
  and self.actorManager:getNumberOfVisibleActors() > 3 then
    self:tutorial("targeting")
  end

  self:updateMainFadeText(FIXED_UPDATE_TIME)

  self:updatePlayerViewDistance()
  self:updateLightDistance()
  self:updateGameBlockingFrames()
  prof.instrumentSectionEnd("fixedUpdate1")

  local command = G_Console.fixedUpdate()
  if command ~= nil then
    return
  end
  if G_Keyboard.isKeyPressed(G_Globals.keyConsole1) or G_Keyboard.isKeyPressed(G_Globals.keyConsole2) or G_Keyboard.isKeyPressed(G_Globals.keyConsole3) then
    G_Console.turnOn()
  end
  prof.instrumentSectionStart("fixedUpdate2")

  self.sequencePlayer:fixedUpdate(FIXED_UPDATE_TIME)

  if self.finalSequence then
    self.finalSequenceTime = self.finalSequenceTime + FIXED_UPDATE_TIME
  elseif self.badEndingSequence then
    self.badEndingSequenceTime = self.badEndingSequenceTime + FIXED_UPDATE_TIME
  elseif self.goodEndingSequence then
    self.goodEndingSequenceTime = self.goodEndingSequenceTime + FIXED_UPDATE_TIME
  elseif self.isGameOver then
    self.gameOverTime = self.gameOverTime + FIXED_UPDATE_TIME
  elseif self.isVictorious then
    self.victoryTime = self.victoryTime + FIXED_UPDATE_TIME
  elseif self.isSleeping then
    self.sleepTime = self.sleepTime + FIXED_UPDATE_TIME
  elseif self.isOnFerry then
    self:updateFerryTime(FIXED_UPDATE_TIME)
  end

  if self.tileScreenManager.zoomFraction == 0 and not self.badEndingSequence then
    self:getPlayerInput()
  end

  if gGameTurn > 20 then -- Don't do this before the game's even started properly!
    self:tutorial("movement")
  end

  G_updateCurrentStrobes(gGameTurn)
  if not self.isGameOver then
    if self.actorManager:isABossAlive() then
      if self.currentWorldData.bossMusic then
        G_MusicHandler.play(G_Globals.musicFolder .. self.currentWorldData.bossMusic)
      else
        G_MusicHandler.play(G_Globals.musicFolder .. "BossBattle.xm")
      end
    else -- Deal with running away from Yeleba etc.
      if G_MusicHandler.pendingName == "music/BossBattle.xm" then
        self:playMusicIfPossible()
      end
    end
  end
  prof.instrumentSectionEnd("fixedUpdate2")
  prof.instrumentSectionStart("fixedUpdate3")

  self:updateColours()
  if self.curruptionSound then
    if G_PlayerDeaf then
      self.corruptionSound:setVolume(0)
    else
      self.corruptionSound:setVolume(0.1 * (G_SoundVolume * self.corruptionEffectLevel)) -- * self.oldCorruptionVolume)
    end
  end

  -- Deal with messages delayed until you've finished zooming
  if self.tileScreenManager.justFinishedZooming then
    if self.delayedAlertBoxText then
      self:openAlertBox(self.delayedAlertBoxText, nil, nil, self.delayedAlertBoxWidth)
      self.delayedAlertBoxText = nil
      self.delayedAlertBoxWidth = nil
    end

    for _, v in ipairs(self.actorManager.actorArray) do
      v:chooseEnemyTargetAndReturnIfVisible()
    end
  end

  self.hilightPlayerPositionTime = self.hilightPlayerPositionTime - 1
  if self.hilightPlayerPositionTime < 0 then self.hilightPlayerPositionTime = 0 end

  local tick = G_Globals.baseTick
  if self:isWorldOutside() then tick = tick * G_Globals.overworldTickMultiplier end

  if not self.inventoryPanel.isOpen and not self.skillTree.isOpen then -- Inventory panel messes around with the character panel's state, so don't do anything here
    if self.showCharacterPanel or self.sellPanel.isOpen or self.buyPanel.isOpen or self.skillTree.isOpen then
      self:setIsCharacterPanelOpen(true)
    else
      self:setIsCharacterPanelOpen(false)
    end
  end

  if self.isMapOpen then
    self.mapFadeFraction = self.mapFadeFraction + 0.2
  else
    self.mapFadeFraction = self.mapFadeFraction - 0.2
  end
  self.mapFadeFraction = math.clamp(self.mapFadeFraction, 0, 1)

  self.skillTree:fixedUpdate()
  prof.instrumentSectionEnd("fixedUpdate3")

  if not self:isFreeToUpdateGameVisuals() then -- BUG: THIS LINE STOPS THE PROCESSING OF ANY UI ELEMENTS!
    if self.alertBox.isOpen and self.alertBox.fraction == 1 then
      self.alertBox:processKeyPresses()
    end
    return
  end

  self:updateIsRunning()

  if G_TurnOffUpdate then
    gFixedUpdateCycle = false
    return
  end

  if self:isPlayerInTheMiddleOfTargeting() then
    gFixedUpdateCycle = false
    return
  end
  prof.instrumentSectionStart("fixedUpdate4")

  G_Globals.debugString = ""

  self:updateWeatherEffects()

  gRisingText.fixedUpdate()
  gGameTurn = gGameTurn + 1

  local player = self.actorManager.player
  local old_camera_x = G_Globals.cameraPosition.x
  local old_camera_y = G_Globals.cameraPosition.y
  local old_player_tile_x = player.position.x
  local old_player_tile_y = player.position.y

  self.forgivenessPeriod = self.forgivenessPeriod or 0
  self.forgivenessPeriod = math.max(0, self.forgivenessPeriod - 1)

  self.actorManager:fixedUpdate(tick) -- move actors to appropriate positions etc.
  prof.instrumentSectionEnd("fixedUpdate4")
  prof.instrumentSectionStart("fixedUpdate5")

  ------------------------------------------------------
  -- Property updates that can be used in spells etc.
  ------------------------------------------------------
  -- Property for each status
  for _, v in ipairs(G_Globals.statuses) do
    local status_change_name = G_Globals.statusNameToStatus[v]
    self.speechArea.properties[status_change_name] = self.actorManager.player[status_change_name]
  end
  ------------------------------------------------------
  -- Property for counting active enemies
  self.speechArea:clearProperty("activeEnemyCount")
  local count = self.actorManager:countActiveEnemies()
  self.speechArea:setProperty("activeEnemyCount", count)
  local count = self.actorManager:countActiveAllies()
  self.speechArea:setProperty("activeAllyCount", count)
  ------------------------------------------------------

  self:processAccumulatedSounds()
  self:updatePositionForMapUI()

  self:updateCameraToFollow(player.drawPosition.x, player.drawPosition.y)

  local new_player_tile_x  = player.position.x
  local new_player_tile_y  = player.position.y

  -------------------------------
  -- If you've changed chunk, save the old chunks and load new ones
  self:updateLoadedChunksFromCameraMovement(old_camera_x, old_camera_y, G_Globals.cameraPosition.x, G_Globals.cameraPosition.y)
  -------------------------------
  -- Update the MAP (not the screen) based on the player's position
  local new_tile = new_player_tile_x ~= old_player_tile_x or new_player_tile_y ~= old_player_tile_y
  if self.forceFOVRecalculation or new_tile then
    local camera_chunk_x = math.floor(G_Globals.cameraPosition.x / G_ChunkSize)
    local camera_chunk_y = math.floor(G_Globals.cameraPosition.y / G_ChunkSize)

    if not G_NoAmber and self:isWorldOutside() and not self:hasKilledGods() then
      self.map:setOverworldAmberStartingAtWorldCornerXY((camera_chunk_x - 1) * G_ChunkSize, (camera_chunk_y - 1) * G_ChunkSize, self.weather.amberOffsetFractionX, self.weather.amberOffsetFractionY, self.weather.amberFraction)
    end

    if not G_NoAmber and not self:hasKilledGods() then
      self:addAmberFromTriggers()
    end

    if self:isAmberbaneInEffect() then
      self.map:clearAmberAtWorldXYRange(self.actorManager.player.position.x, self.actorManager.player.position.y, 1)
    end

    self:clearTownAmber()

    -- Deal with overworld Amber
    self.map:setCurrentViewDistance(self:getPlayerViewDistance())
    self.map:setCurrentLightDistance(self:getLightDistance())

    local px, py = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)

    --    print("XY: " .. px .. ", " .. py)
    self.map:calculateVisibility(px, py)
    self.map:addTileLights(px, py)
    self.actorManager:addTileLights()
    self.particleManager:addTileLights()
    self.map:rememberLitVisibleCells(px, py)

    self.map:copyMapIsRememberedToMapImageDataAlphaChannelWorldXYMapXY(self.mapDataImage, player.position.x, player.position.y, self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y))

    if self.currentWorldName == gOverworldName then
      self.mapDataImageDrawable = love.graphics.newImage(self.mapDataImage)
    end
    self.forceFOVRecalculation = false
    self:updateSeenLocations()

    if self:isWorldOutside() and self:hasKilledGods() then
      self.map:clearAmber()
    end
  end
  prof.instrumentSectionEnd("fixedUpdate5")

  local ship_successfully_boarded = false
  if self:hasWalkedOffMapEdge() and self:canZoomOut() then
    prof.instrumentSectionStart("fixedUpdate6a")
    -- Check if you've just left behind a boarded vessel
    if playerStats.currentZoomRawWorldName == "ship-on-shore" then
      local enemies = self.actorManager.player:getAllEnemies()
      -- You left a boarded vessel!
      if #enemies > 0 then
        ship_successfully_boarded = true
      end
    end

    self.lastZoomInMonsterGroupSpawnType = nil -- Stops us generating a prize when we run from battle
    self.lastZoomInMonsterStatuses = nil -- Stops us generating a prize when we run from battle
    self.lastZoomInMonsterUniqueID       = nil
    self.zoomExtraEnemies                = nil
    self.zoomPirateBodies                = nil
    self:zoomOut()

    if ship_successfully_boarded then
      LogInfo("Leaving ship")
      local enemy_controlled = true
      self.actorManager.player:exitPlayerShip(enemy_controlled)
      -- Check if there's an enemy underfoot exactly where you're disembarking to. If so, attack it.
      local enemy = self.actorManager:getCreatureAtWorldXY(playerStats.preBoardingWorldX, playerStats.preBoardingWorldY)
      if enemy then
        self.actorManager:performActionWithActor("combatZoom", self.actorManager.player, enemy, 0, 0, 0, nil, enemy.position)
      else
        self.actorManager.player:moveTo(playerStats.preBoardingWorldX, playerStats.preBoardingWorldY)
      end
    end

    gFixedUpdateCycle = false
    prof.instrumentSectionEnd("fixedUpdate6a")
    return
  end

  -------------------------------
  if self:hasFallenIntoHole() then
    prof.instrumentSectionStart("fixedUpdate6b")
    self:fnFallDownHole()
    local player = self.actorManager.player
    local max_health = self:getPlayerCurrentAttributes().maxHealth
    G_PreRandomFunctionName = "fixedUpdate: fall down hole damage"
    local health_loss = math.floor(max_health * G_Globals.maxFallHealthFractionLoss)
    player:reduceHealthAndDieIfAppropriate(health_loss, nil, true)
    player.poise = 0
    playerStats.currentAttributes.poise = 0
    player:setRecoilTime(G_Globals.recoilTime * 3)
    self:addCommotionXYSize(player.position.x, player.position.y, 10, player.ID) -- BANG
    self:addText("You lose {col2}" .. health_loss .. "{white} health from the fall!")

    self:breakPotions(self.actorManager.player)

    player:reportDeathIfNecessary("Killed by falling!")

    G_playSFXRSound("hit")
    gFixedUpdateCycle = false
    prof.instrumentSectionEnd("fixedUpdate6b")
    return
  end

  -------------------------------
  if self.isReadyForZoomIn then
    self.isReadyForZoomIn = false
    self:zoomIn()
    gFixedUpdateCycle = false
    return
  end

  if self.isRunning then
    prof.instrumentSectionStart("fixedUpdate7a")
    self.timeSincePlayerAction     = 0
    self.hilightPlayerPositionTime = 0

    if self:getDungeonRootNameFromFilename(self.currentWorldName) == "dungeon6" then
      self:processArena(tick)
    end

    local is_dungeon = self.currentWorldData.dungeonType ~= nil or playerStats.isOverworldLocationAGeneratedRuin
    self:processAllDoorAndGateTicks(tick, is_dungeon)

    playerStats.currentAttributes.timeSinceLastInjured = playerStats.currentAttributes.timeSinceLastInjured + tick
    if playerStats.currentAttributes.timeSinceLastInjured > G_Globals.healthRegainCooldown + 1 then
      playerStats.currentAttributes.timeSinceLastInjured = G_Globals.healthRegainCooldown + 1
    end

    self.speechArea:addToProperty("yellTime", -tick)
    if not self.speechArea:isPropertyNonZero("yellTime") then
      self.speechArea:setProperty("yellString", nil)
    end

    self:updateCorruptionEffect()
    self.villageSim:tick(tick)

    if self.currentWorldName == "Zoom" then
      self:updateFish(tick)
    else
      self:clearFish()
    end
    prof.instrumentSectionEnd("fixedUpdate7a")
    prof.instrumentSectionStart("fixedUpdate7b")

    self.actorManager:countdownToSpawningMonsters(tick)
    local old_hour = math.floor(calendar.worldTimeInTicks / 1000)
    self:addTicksToCalendar(tick)
    self:addTicksToWeather(tick)
    self:decayInventoryItems(tick)
    self:processHunger(tick)
    self:processAmberbane(tick)
    self.actorManager:updateActorEnergy(tick)
    self:processAllCommotions(tick)
    self:processMap(tick)
    self:processBells(tick)

    if self:isWorldOutside() then
      self.worldEventManager.moveWorldEvents()
      self.worldEventManager.updateWorldEvents()
      self.worldEventManager.addWorldEventsToDrawList()
    end

    if not G_Debug_NoLava then
      self:createLavaParticles(tick, player.position.x, player.position.y)
    end

    if not G_Debug_NoSpores then
      self:createSporeParticles(tick, player.position.x, player.position.y)
    end

    self.economy:addTicks(tick)
    self.tileScreenManager:addTicks(tick)
    self:processTrackableAnimal(playerStats.foodAnimal, tick)

    if not self.speechArea:isPropertyNonZero("killed_sleathen") then
      self:processTrackableAnimal(playerStats.sleathen, tick)
    end
    self:updateStatueClocksNearXY(tick)

    local new_hour = math.floor(calendar.worldTimeInTicks / 1000)
    if old_hour ~= new_hour then
      self:payMercenaryBills()
    end
    prof.instrumentSectionEnd("fixedUpdate7b")
  else
    self.timeSincePlayerAction = self.timeSincePlayerAction + 1
    if self.timeSincePlayerAction >= G_Globals.maxTimeUntilHilightingPlayer then
      self.timeSincePlayerAction = 0
      self.hilightPlayerPositionTime = G_Globals.maxHilightPlayerPositionTime
    end
  end

  if self.actorManager.player.isCorpse then
    self:startGameOver()
  end
  prof.instrumentSectionStart("fixedUpdate8")

  --self:cleanupPlayerTargets()

  -- Update the chars and colours in the map
  if self.mapUpdateDisabled ~= true then self.map:fixedUpdate() end

  self:updateTileScreenFromMapWithCamXYHalfWidthHalfHeight(G_Globals.cameraTilePosition.x, G_Globals.cameraTilePosition.y)
  self.particleManager:fixedUpdate(self.isRunning)
  self.tileScreenManager:fixedUpdate()
  ------------------------------
  self.tileScreenManager:addTilesToDrawList()
  self.actorManager:addDeadActorsToDrawList()
  self.triggerData:addVisibleTriggersToDrawList()
  self.actorManager:addLivingActorsToDrawList()
  self.particleManager:addParticleEffectsToDrawList()
  self.worldEventManager.addWorldEventsToDrawList()
  self:addTownAmberbaneSpritesToDrawList()

  self:updateDebugString()

  local fluc = self.economy:getLocalEconomySineFluctuation()
  if fluc ~= nil then
    G_Globals.debugString = G_Globals.debugString .. "Economy: " .. self.currentWorldName .. " - " .. fluc
  end

  if self.firstUpdateInNewWorld then
    self:cleanupPlayerTargets()
    self.actorManager:firstUpdate()
    self.firstUpdateInNewWorld = false
  end
  prof.instrumentSectionEnd("fixedUpdate8")
  prof.instrumentSectionStart("fixedUpdate9")

  -- Process all triggers like traps etc.
  for _, actor in ipairs(self.actorManager.actorArray) do -- Check ALL actors who have just moved for stepping on a trap etc.
    if not actor.isDead and not actor.isCorpse and actor.hasJustMoved then
      actor:processCellsActorJustSteppedOn()
      --      if actor.isPlayer then self:processTriggersAtActorPosition(actor) end
      if not actor.isFlying then self:processTriggersAtActorPosition(actor) end
    end
  end

  -- Process things like scripted triggers
  if not self.actorManager.player.isCorpse and not self.actorManager.player.isDead and self.actorManager.player.hasJustMoved then
    self:updatePlayerAreaName()
    self:performWaitUpkeep()
    self.actorManager.player:reportSlowCellsUnderfoot()
    if self:isSleathenAtWorldXY(self.actorManager.player.position.x, self.actorManager.player.position.y) then
      self:addRisingTextToActorWithID(player.ID, "Sleathen is here!", colourList[RED], nil, nil, nil, nil)
      self:addCorruptionEffect()
      G_playSFXRSound("alerted", 1, "alert")
    end

    if self:getCallShipPosition() then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Jetty here!", {0,1,0,1})
    end

    -- Check if I've detected a world event
    local base_detection = 0.1
    local world_event = self.worldEventManager.getWorldEventAtXY(self.actorManager.player.position.x, self.actorManager.player.position.y)
    if world_event then
      local threshold = base_detection * playerStats.currentAttributes.strength
      local r = tools.getRandomFloatWithIndex(world_event.eventRandomNumber)
      if r <= threshold then
        local t = self:getEventType(world_event)
        local data = self.worldEventManager.getWorldEventDataForEventType(t)
        if data and data.text then
          self:addText(data.text)
          self:addRisingTextToActorWithID(self.actorManager.player.ID, "You sense something!", colourList[WHITE], nil, nil, nil, "?")
        end
      else
        self:addRisingTextToActorWithID(self.actorManager.player.ID, "?", colourList[WHITE], nil, nil, nil, "?")
      end
    end

    -- Don't report slow sailing ALL THE TIME
    if G_Globals.playerMoves % 4 == 1 then
      self.actorManager.player:reportSlowSailing()
    end
  end
  prof.instrumentSectionEnd("fixedUpdate9")
  -- self:stopProfile()

  gFixedUpdateCycle = false
end

----------------------------
function G_stateGame:updateDebugString()
  if not G_EnableDebugString then return end

  G_Globals.debugString = G_Globals.debugString .. "Version " .. BUILD .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "Game turn: " .. gGameTurn .. "\n"

  if self.currentWorldData.dungeonType ~= nil then
    local s = self:getDungeonRootNameFromFilename(self.currentWorldName)
    if s then
      if playerStats.successfulRunNumbers[s] == nil then playerStats.successfulRunNumbers[s] = 0 end
      G_Globals.debugString = G_Globals.debugString ..
          "Dungeon: " .. s .. " Run#: " .. playerStats.successfulRunNumbers[s] .. "\n"
    end
  end

  G_Globals.debugString = G_Globals.debugString .. "Sound sources:  " .. love.audio.getActiveSourceCount() .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "Pooled sources: " .. #G_SFXSources .. "\n"

--  if self.currentWorldData.isTown then
--    G_Globals.debugString = G_Globals.debugString .. "Town Opinion: " .. self:getCurrentTownAttitude() .. "\n"
--  end

  G_Globals.debugString = G_Globals.debugString .. "Fixed update time: " .. string.format("%.7fmilliseconds", self.fixedUpdateTime * 1000) .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "Current Seed: " .. tools.getSeed() .. "\n"

  G_Globals.debugString = G_Globals.debugString .. "Rain fraction: " .. string.format("%.3f", self.weather:getRainFraction()) .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "Amber fraction: " .. string.format("%.3f", self.weather.amberFraction) .. "\n"
  --  gGlobals.debugString = gGlobals.debugString .. "Time spent by player: " .. self.actorManager.timeSpentByPlayer .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "PLAYER POS:       " .. self.actorManager.player.position.x .. ", " .. self.actorManager.player.position.y .. "\n"

  local target = self.actorManager.player.target

  if target then
    G_Globals.debugString = G_Globals.debugString .. "TARGET:   ID: " .. target.ID .. " at " .. target.position.x .. ", " .. target.position.y .. "\n"
  end

  G_Globals.debugString = G_Globals.debugString .. "CHUNK POS:        " .. math.floor(G_Globals.cameraPosition.x / G_ChunkSize) .. ", " .. math.floor(G_Globals.cameraPosition.y / G_ChunkSize) .. "\n"

  G_Globals.debugString = G_Globals.debugString .. "PLAYER DRAW POS:  " .. self.actorManager.player.drawPosition.x .. ", " .. self.actorManager.player.drawPosition.y .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "PLAYER OLD POS:   " .. self.actorManager.player.oldPosition.x .. ", " .. self.actorManager.player.oldPosition.y .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "PLAYER DRAW OFFSET:   " .. self.actorManager.player.drawOffset.x .. ", " .. self.actorManager.player.drawOffset.y .. "\n"

  G_Globals.debugString = G_Globals.debugString .. "CAMERA POS:      " .. G_Globals.cameraPosition.x .. ", " .. G_Globals.cameraPosition.y .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "CAMERA TILE POS: " .. G_Globals.cameraTilePosition.x .. ", " .. G_Globals.cameraTilePosition.y .. "\n"

  local mx = tools.toInteger(self.mapCenterX + self.mapCenterOffsetX)
  local my = tools.toInteger(self.mapCenterY + self.mapCenterOffsetY)
  G_Globals.debugString = G_Globals.debugString .. "MAP POS:      " .. mx .. ", " .. my .. "\n"

  G_Globals.debugString = G_Globals.debugString .. "TILE UNDER PLAYER: " .. self.map:getTileNameUnderWorldPositionXYZeroIndexed(self.actorManager.player.position.x, self.actorManager.player.position.y) .. "\n"

  if self.worldEventManager and self.worldEventManager.events and #self.worldEventManager.events > 0 then
    local event = self.worldEventManager.events[1]
    G_Globals.debugString = G_Globals.debugString .. "WORLD EVENTS: XY: " .. event.x .. "," .. event.y .. " - " .. event.eventType .. "\n"
  end

  G_Globals.debugString = G_Globals.debugString .. "MONSTER COUNT: " .. self.actorManager.numberOfMonsters .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "STATIC MONSTER COUNT: " .. (self.actorManager.numberOfMonsters - self.actorManager.numberOfNonStaticMonsters) .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "LIVING MONSTER COUNT: " .. self.actorManager.numberOfLivingMonsters .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "CORPSE COUNT: " .. (self.actorManager.numberOfMonsters - self.actorManager.numberOfLivingMonsters) .. "\n"

  G_Globals.debugString = G_Globals.debugString .. "ACTUAL ACTOR COUNT: " .. #self.actorManager.actorArray .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "OVERFLOW ACTOR COUNT: " .. #self.actorManager.overflowCreatures .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "RECORDED ACTOR COUNT: " .. self.actorManager.numberOfActors .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "TIME UNTIL SPAWN: " .. self.actorManager.timeUntilNextMonster .. "\n"
  G_Globals.debugString = G_Globals.debugString .. "TIME FOR ACTOR UPDATE: " .. self.actorManager.timePerFixedUpdate * 1000 .. "\n"


  local str = ""
  for k, v in pairs(playerStats.mercenaryNames) do
    str = str .. self:getMercenaryNameWithUID(k) .. "\n"
  end
  G_Globals.debugString = G_Globals.debugString .. "Mercenaries: " .. str .. "\n"

  for k, v in pairs(G_Options.dungeonGenerationCount) do
    G_Globals.debugString = G_Globals.debugString .. "Total Generations: " .. k .. " = " .. v .. "\n"
  end

  for k, v in pairs(playerStats.successfulRunNumbers) do
    G_Globals.debugString = G_Globals.debugString .. "Successful Runs:  " .. k .. " = " .. v .. "\n"
  end

  G_Globals.debugString = G_Globals.debugString .. self.particleManager:getDebugString() .. "\n"

  G_Globals.debugString = G_Globals.debugString .. "Speech Properties:\n"
  for k, v in pairs(self.speechArea.properties) do
    if v ~= nil then
      if type(v) == "boolean" then
        if v == true then
          G_Globals.debugString = G_Globals.debugString .. "> " .. k .. " = " .. "true" .. "\n"
        else
          G_Globals.debugString = G_Globals.debugString .. "> " .. k .. " = " .. "false" .. "\n"
        end
      elseif type(v) == "string" then
        G_Globals.debugString = G_Globals.debugString .. "> " .. k .. " = '" .. v .. "'\n"
      else
        G_Globals.debugString = G_Globals.debugString .. "> " .. k .. " = " .. v .. "\n"
      end
    end
  end
end

function G_stateGame:updateLoadedChunksFromCameraMovement(oldx, oldy, newx, newy)
  local old_camera_chunk_x = math.floor(oldx / G_ChunkSize)
  local old_camera_chunk_y = math.floor(oldy / G_ChunkSize)
  local new_camera_chunk_x = math.floor(newx / G_ChunkSize)
  local new_camera_chunk_y = math.floor(newy / G_ChunkSize)

  if self:isWorldOutside() and
    (new_camera_chunk_x ~= old_camera_chunk_x or new_camera_chunk_y ~= old_camera_chunk_y) then
    self.map:copyMapChunksToImage(self.mapDataImage, oldx, oldy)
    self:loadNearbyChunksAndDumpToMap()
  end
end


----------------------------
function G_stateGame:breakPotions(actor)
  local items = self.inventoryPanel:getAllObjectsWithField("isFragile")
  local total_count = 0
  for _, v in pairs(items) do
    total_count = total_count + v
  end

  -- Get a normalised-ish distribution for the number of bottles that should break
  local break_count = tools.normalisedRandom(math.floor(total_count * G_Globals.fractionOfPotionsBreakingOnFall))

  if tools.getLengthOfTable(items) == 0 or break_count == 0 then return end

  break_count = math.min(break_count, G_Globals.maxPotionsToBreakDuringFall)
  for _ = 1, break_count do
    local t = tools.weightedChoice(items)
    assert(t, "Choice cannot be nil")
    local o = self.inventoryPanel:getObjectFromObjectType(t)
    items[t] = items[t] - 1 -- To make sure we don't try to take too many

    if actor.isPlayer then
      self:addText("Your " .. self:getModifiedObjectName(o) .. " shatters!")
    elseif actor:getIsVisibleToPlayer() then
      self:addText("The " .. actor:getDisplayName() .. "'s" .. actor:getModifiedObjectName(o) .. "shatters!")
    end

    -- Now add potion's effect
    self:explodePotion(actor.position.x, actor.position.y, o, actor.ID, G_Globals.potionEffectivenessBasedOnSmashing)

    self.inventoryPanel:reduceInventoryItemWithID(o.ID)
  end
end

----------------------------
function G_stateGame:addTownAmberbaneSpritesToDrawList()
  local h_dx, h_dy = self.tileScreenManager:getHalfWidthAndHeight()
  h_dx = h_dx - 1
  h_dy = h_dy - 1

  local screen_center_x = h_dx * G_Globals.tileSize + G_Globals.halfTileSize
  local screen_center_y = h_dy * G_Globals.tileSize + G_Globals.halfTileSize

  if self.currentWorldData.isOverworld then
    for _, v in ipairs(worldData.data) do
      if (v.x and v.y) and (v.isTown or v.isTemple or v.isHenge) then
        local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(v.x, v.y)
        if self.map:isPositionInMapXYZeroIndexed(cx, cy) and self.map:getIsVisibleAndLitOrFeltXYZeroIndexed(cx, cy) then
          local mx, my = self.map:convertWorldXYToCameraRelativeMapXY(v.x, v.y)
          mx = mx * G_Globals.tileSize + screen_center_x -
              G_Globals
              .halfTileSize -- Reduce by half tile size to center the particle. If we don't do this, it goes to the far right of the tile
          my = my * G_Globals.tileSize + screen_center_y - G_Globals.halfTileSize

          self.tileScreenManager:addToSpriteBatch("radiating_lines_1", TRANSPARENT, mx, my, G_FixedFrame, 1, 1, 0, 0, 100, G_Globals.ADDITIVE_BATCH, 1)
        end
      end
    end
  end
end

----------------------------
function G_stateGame:setMercenaryNameWithUID(uid, name)
  if uid == nil then return end
  playerStats.mercenaryNames[uid] = name
end

----------------------------
function G_stateGame:getMercenaryNameWithUID(uid)
  if uid == nil then return nil end
  if playerStats.mercenaryNames == nil then return nil end
  return playerStats.mercenaryNames[uid]
end

----------------------------
function G_stateGame:clearMercenaryNameWithUID(uid)
  if playerStats.mercenaryNames == nil then return nil end
  if uid then
    playerStats.mercenaryNames[uid] = nil
  end
end

----------------------------
function G_stateGame:payMercenaryBills()
  if playerStats.mercenaryNames == nil then return nil end
  local leaving_list = {}
  local price = G_Globals.mercenaryCost --self.economy:getNonObjectActualPrice(gGlobals.mercenaryCost)
  local altered_money = false
  local total_cost = 0
  for k, v in pairs(playerStats.mercenaryNames) do
    if not self:canAfford(price) then
      leaving_list[#leaving_list + 1] = k
    else
      altered_money = true
      self:alterMoney( -price)
      total_cost = total_cost + price
    end
  end

  if altered_money then
    if not G_PlayerDeaf then
      G_playSound("coins", 1, 0.6)
    end
end

  if #leaving_list > 0 then
    local str = "You were unable to pay your {col2}Sellswords{white}.\n"
    if #leaving_list == 1 then
      str = "You were unable to pay your {col2}Sellsword{white}.\n"
    end

    for _, v in ipairs(leaving_list) do
      str = str .. self:getMercenaryNameWithUID(v) .. " leaves.\n"
      self:clearMercenaryNameWithUID(v)
      local actor = self.actorManager:getActorWithUniqueName(v)
      if actor then actor:unFollow() end
    end

    self:openAlertBox(str, nil, nil, 400)
  end

  if total_cost ~= 0 then
    self.actorManager.player:sayWithoutQuotes("Paid " .. total_cost .. "G to Sellsword")
  end
end

------------------------------------------------------------------------------
-- Functions for the various Bell effects
------------------------------------------------------------------------------
function G_stateGame:bellSummonDoppelganger()
  local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "fnUp")
  if x and y then
    x, y = self.actorManager:findNearbyWorldXYForCreatureWithName("doppelganger", x, y)

    if x and y then
      self:addText("Something bad is coming...")
      self:createDoppelgangerAtXY(x, y)
    end
  end
end

------------------------------------------------------------------------------
function G_stateGame:bellSummonReapers()
  local x, y = self.actorManager.player.position.x, self.actorManager.player.position.y
  self:addText("Death has your scent...")

  for _ = 1, 3 do
    local near_x, near_y = self.actorManager:findNearbyWorldXYForCreatureWithName("reaper_enemy", x, y)

    if near_x and near_y then
      local actor = self.actorManager:addActor("reaper_enemy", near_x, near_y)
      if actor then actor:drawLineEffectToXY(near_x, near_y - 20, 0, -0.5) end
    end
  end
end
------------------------------------------------------------------------------
function G_stateGame:bellSummonEvilGoose()
  local x, y = self.actorManager.player.position.x, self.actorManager.player.position.y
  self:addText("Hooooonk!")

  local near_x, near_y = self.actorManager:findNearbyWorldXYForCreatureWithName("evil_goose", x, y)

  if near_x and near_y then
    local actor = self.actorManager:addActor("evil_goose", near_x, near_y)
    if actor then actor:drawLineEffectToXY(near_x, near_y - 20, 0, -0.5) end
  end
end

-----------------
function G_stateGame:bellRaiseDead()
  self:addText("Spirits rise...")
  self.actorManager:raiseAllDeadWithinRadius(50)
  G_playSFXRSound("last_rites_2")
  G_startScreenShakeTimeAndPower(0.5, 20)
end

function G_stateGame:bellAmberDungeon()
  self:addText("Laughter fills the air...")
  self.map:fillLevelWithRandomAmberBasedOnThreshold(0.5)
  G_playSFXRSound("last_rites_2")
  G_startScreenShakeTimeAndPower(0.5, 20)
end

function G_stateGame:bellDarkenDungeon()
  self:addText("Darkness falls...")
  self.weather:setDarknessTimeAndDistance(9999, 1)
  self.forceFOVRecalculation = true
  G_playSFXRSound("last_rites_2")
  G_startScreenShakeTimeAndPower(0.5, 20)
end

function G_stateGame:bellEnrageMonsters()
  self:addText("A shriek of rage echoes through the dungeon...")
  self.actorManager:enrageAllEnemies()
  G_playSFXRSound("last_rites_2")
  G_startScreenShakeTimeAndPower(0.5, 20)
end

function G_stateGame:bellWallsToLava()
  self:addText("There is a hiss as walls melt away...")
  self.map:changeAllWallsTo("lava")
  G_playSFXRSound("last_rites_2")
  G_startScreenShakeTimeAndPower(0.5, 20)
end


function G_stateGame:bellMemoryLoss()
  self:addText("The bell's ringing empties your mind...")
  self.map:forgetEverythingOutOfSight()
  G_playSFXRSound("potion_failure")
  G_startScreenShakeTimeAndPower(0.5, 20)
end

------------------------------------------------------------------------------
local gBellEffectArray = {
{name = "bellReaper",         totalCountdown = 14000, func = G_stateGame.bellSummonReapers,         destroyBellsOnActivation = true, warningText = "You sense {col2}death{white} waiting beyond sight!"},
{name = "bellGoose",          totalCountdown = 14000, func = G_stateGame.bellSummonEvilGoose,       destroyBellsOnActivation = true, warningText = "You sense {col2}feathered fury{white}!"},
{name = "bellDoppelganger",   totalCountdown = 14000, func = G_stateGame.bellSummonDoppelganger,    destroyBellsOnActivation = true, warningText = "You sense something {col2}familiar but evil{white}!"},
{name = "bellRaiseDead",      totalCountdown = 14000, func = G_stateGame.bellRaiseDead,             destroyBellsOnActivation = true, warningText = "You detect the {col2}stench of decay{white}!"},
{name = "bellAmber",          totalCountdown = 14000, func = G_stateGame.bellAmberDungeon,          destroyBellsOnActivation = true, warningText = "You detect the scent of nascent {col2}Amber{white}!"},
{name = "bellDarkness",       totalCountdown = 14000, func = G_stateGame.bellDarkenDungeon,         destroyBellsOnActivation = true, warningText = "You sense the {col2}air becoming thicker{white}!"},
{name = "bellEnrage",         totalCountdown = 14000, func = G_stateGame.bellEnrageMonsters,        destroyBellsOnActivation = true, warningText = "You sense {col2}bloodlust{white}!"},
{name = "bellWallsToLava",    totalCountdown = 14000, func = G_stateGame.bellWallsToLava,           destroyBellsOnActivation = true, warningText = "You sense {col2}heat{white} rising!"},
{name = "bellMemoryLoss",     totalCountdown = 14000, func = G_stateGame.bellMemoryLoss,            destroyBellsOnActivation = true, warningText = "You {col2}memory{white} becomes hazy!"},
}

------------------------------------------------------------------------------
function G_stateGame:getBellFraction()
  -- The bell stats are hidden within the playerStats
  if self.map.allBellTileData and #self.map.allBellTileData > 0 then
    if playerStats.bellTicks == nil then
      playerStats.bellTicks = {}
    end

    if playerStats.bellTicks[self.currentWorldName] == nil then
      playerStats.bellTicks[self.currentWorldName] = 0
    end

    local code = self:getDungeonCode()
    local index = 1 + (code % #gBellEffectArray)
    local bell_data = gBellEffectArray[index]
    return playerStats.bellTicks[self.currentWorldName] / bell_data.totalCountdown
  end
  return 0
end

------------------------------------------------------------------------------
function G_stateGame:console_bell(index)
  if index == nil then return "Needs a number between 1 and " .. #gBellEffectArray end
  index = tonumber(index)
  if index == nil then return "Needs a number between 1 and " .. #gBellEffectArray end

  if index < 1 or index > #gBellEffectArray then return end
  
  local bell_data = gBellEffectArray[index]
  bell_data.func(self)
  return "Bell Function Played: " .. gBellEffectArray[index].name
end

------------------------------------------------------------------------------
-- Note: the visual effects are handled in Map:processBellTileEffects()
function G_stateGame:processBells(t)
  if self.map.allBellTileData == nil or #self.map.allBellTileData == 0 then return end

  local code = self:getDungeonCode()
  local index = 1 + (code % #gBellEffectArray)
  local bell_data = gBellEffectArray[index]

  if playerStats.bellTicks == nil then playerStats.bellTicks = {} end
  if playerStats.bellTicks[self.currentWorldName] == nil then playerStats.bellTicks[self.currentWorldName] = 0 end

  local player = self.actorManager.player
  if player == nil then return end

  local player_pos = player.position
  local closest_bell_distance = 99999
  for _, v in ipairs(self.map.allBellTileData) do
    local dist = math.abs(v.x - player_pos.x) + math.abs(v.y - player_pos.y) -- Get the Manhattan distance
    closest_bell_distance = math.min(closest_bell_distance, dist)
  end

  local large_dungeon_manhattan_distance = 30 + 30
  local f = math.min(1, closest_bell_distance / large_dungeon_manhattan_distance) -- Gives us a value from 0 (close) to 1 (far)
  f = 1 - f -- Remaps close as 1 and far as 0
  t = t + f -- Will now go twice as fast if you are close, and less so if you are far

  local old_t = playerStats.bellTicks[self.currentWorldName]
  playerStats.bellTicks[self.currentWorldName] = playerStats.bellTicks[self.currentWorldName] + t

  -- Did we pass the threshold of the bells going off?
  if old_t <= bell_data.totalCountdown and playerStats.bellTicks[self.currentWorldName] > bell_data.totalCountdown then
    if bell_data.destroyBellsOnActivation then
      self:startWhiteFlash()
      G_playSound("bells_breaking")
      G_playSound("glass_break")

      bell_data.func(self)
      -- Explode all the remaining bells
      for _, v in ipairs(self.map.allBellTileData) do
        self:breakCellAtWorldXY(v.x-1, v.y-1)
      end
      self:openAlertBox("You hear the remaining {col2}bells{white} shatter, unleashing their doom upon you.\n" .. bell_data.warningText, nil, nil, 400)
    end
  end
end

--------------------------------------------------------------------------------
function G_stateGame:processMap(t)
  self.fireTime = self.fireTime + t
  self.fireTime = self.fireTime % 4
  local p_pos = self.actorManager.player.position

  if not G_Debug_NoFireSpread then
    self.map:spreadFire(t, p_pos.x, p_pos.y)
  end

  self.spikeTime = self.spikeTime + 1
  self.spikeTime = self.spikeTime % 24
  if self.spikeTime == 1 then
    self.map:flipSpikes(1) -- On spikes come on
  elseif self.spikeTime == 11 then
    self.map:flipSpikes(2) -- Off spikes come on
  elseif self.spikeTime == 3 or self.spikeTime == 13 then
    self.map:flipSpikes(0) -- All spikes turn off
  end
end

----------------------------
function G_stateGame:startVictory(actor_type)
  if self.isVictorious == false then
    self.isVictorious = true
    self.victoryTime = 0
    self.victoryActorType = actor_type

    if self.currentWorldData.dungeonType and self.currentWorldData.flagBossDeathAsASuccessfulRun then
      self:increaseSuccessfulRunNumberOfCurrentDungeon() -- Update the run number in playerStats
    end
  end
end

----------------------------
function G_stateGame:startFinalSequence()
  if self.finalSequence == false then
    self:stopSoundSources()
    self:clearTempSave()

    self.finalSequence = true
    self.finalSequenceTime = 0
    G_MusicHandler.interruptTrack("music/" .. G_Globals.finalMusic, 3, true, true)
    self.tileScreenManager:setScaleOverride(nil)
    self.corruptionEffectLevel = 0.0
  end
end

----------------------------
function G_stateGame:startBadEndingSequence()
  if self.badEndingSequence == false then
    G_Summons = 0
    self.badEndingSequence = true
    self.badEndingSequenceTime = 0
    G_MusicHandler.interruptTrack("music/" .. G_Globals.throneMusic, 3, true, true)

    local text_time = 1.2
    local box_width = G_WorldDisplayWidth
    local y_offset = 80

    self.tileScreenManager:setScaleOverride(1.1)

    G_playSFXRSound("door")
    G_playSound("cheer")

    local x = 0
    if self:isMainUIOpen() then
      x = G_CharacterDisplayWidth
      box_width = box_width - x
    end

    self.slowTextDrawer:setText("You sit upon the throne.",                               x, G_WorldDisplayY + y_offset, text_time, box_width)
    self.slowTextDrawer:setText("You, " .. playerStats.name .. ". Caldera's new Archon!", x, G_WorldDisplayY + y_offset + 20, text_time, box_width)
    self.slowTextDrawer:setText("But... something is... very wrong.",                     x, G_WorldDisplayY + y_offset + 40, text_time, box_width)

    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning, self, text_time * 6 + 1)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning, self, text_time * 6 + 3)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning, self, text_time * 6 + 3.1)

    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning2, self, text_time * 6 + 4.1)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning2, self, text_time * 6 + 4.2)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning2, self, text_time * 6 + 4.3)

    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning2, self, text_time * 6 + 4.4)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning2, self, text_time * 6 + 4.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning2, self, text_time * 6 + 4.6)

    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.lightning3, self, text_time * 6 + 4.8)
  end
end

----------------------------
function G_stateGame:lightning()
  self:startWhiteFlash()
  self.tileScreenManager:setScaleOverride(1.2)
  self.corruptionEffectLevel = 0.0
  G_playSFXRSound("hit")

  local archon = self.actorManager:getActorWithUniqueName("archon1")
  if archon then
    self.particleManager:addParticleEffect("burn_up_non_step_time", archon.position, 0, nil)
    archon:kill()
  end
end

----------------------------
function G_stateGame:lightning2()
  self:startWhiteFlash()
  self.tileScreenManager:setScaleOverride(1.5)
  self.corruptionEffectLevel = 0.2
  G_playSFXRSound("hit")
end

----------------------------
function G_stateGame:lightning3()
  self:startWhiteFlash()
  self.corruptionEffectLevel = 0.4
  self.tileScreenManager:setScaleOverride(2.0)
  G_playSFXRSound("game_over")
  G_MusicHandler.interruptTrack("music/" .. G_Globals.badEndingMusic, 3, true, true)

  local text_time = 1.2
  local box_width = G_WorldDisplayWidth
  local y_offset = 45
  local x = 0


  if self:isMainUIOpen() then
    x = G_CharacterDisplayWidth
    box_width = box_width - x
  end

  self.slowTextDrawer:setText("You hear... whispers.", x, G_WorldDisplayY + y_offset - 25, text_time, box_width)
  self.slowTextDrawer:setText('"Our thanks, sweetmeat, for the gift of your flesh."', x, G_WorldDisplayY + y_offset, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"We have waited long."', x, G_WorldDisplayY + y_offset + 25, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"And you have come to us, all ambition and pride."', x, G_WorldDisplayY + y_offset, text_time, box_width, { 1, 0, 0, 1 })

  self.slowTextDrawer:setText('"Your reward is to become our vessel."', x - 100, G_WorldDisplayY + y_offset + 25, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"Our eyes."', x + 100, G_WorldDisplayY + y_offset + 50, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"Our ears."', x - 100, G_WorldDisplayY + y_offset + 75, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"Our avatar."', x + 100, G_WorldDisplayY + y_offset + 100, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"Your mind will not survive."', G_WorldDisplayX, G_WorldDisplayY + y_offset, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"But be not afraid."', x, G_WorldDisplayY + y_offset + 50, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"It will be painless."', x, G_WorldDisplayY + y_offset + 100, text_time, box_width, { 1, 0, 0, 1 })
  self.slowTextDrawer:setText('"You will barely notice."', x, G_WorldDisplayY + y_offset + 150, text_time, box_width, { 1, 0, 0, 1 })

  self.slowTextDrawer:setText('"Goodnight, Archon."', x, G_WorldDisplayY + y_offset + 200, text_time, box_width, { 1, 0, 0, 1 })
end

----------------------------
function G_stateGame:startGoodEndingSequence()
  if self.goodEndingSequence == false then
    self.goodEndingSequence = true
    self.goodEndingSequenceTime = 0
    G_MusicHandler.interruptTrack("music/" .. G_Globals.throneMusic, 3, true, true)

    self.tileScreenManager:setScaleOverride(1.1)

    G_playSFXRSound("door")
    G_playSound("cheer")

    local text_time = 1.2
    local box_width = G_WorldDisplayWidth
    local y_offset = 45

    local x = 0
    if self:isMainUIOpen() then
      x = G_CharacterDisplayWidth
      box_width = box_width - x
    end

    self.slowTextDrawer:setText("", x, G_WorldDisplayY + y_offset, text_time, box_width)
    self.slowTextDrawer:setText("You sit upon the throne.", x, G_WorldDisplayY + y_offset, text_time, box_width)
    self.slowTextDrawer:setText("You, " .. playerStats.name .. ". Caldera's new... Archon?", x, G_WorldDisplayY + y_offset + 20, text_time, box_width)
    self.slowTextDrawer:setText("Ruler of a land with a sun and moon...", x, G_WorldDisplayY + y_offset + 40, text_time, box_width)
    self.slowTextDrawer:setText("...and no gods.", x, G_WorldDisplayY + y_offset + 60, text_time, box_width)
    self.slowTextDrawer:setText("'Archon' somehow seems an inappropriate title.", x, G_WorldDisplayY + y_offset + 20, text_time, box_width)
    self.slowTextDrawer:setText("But that is a problem for tomorrow.", x, G_WorldDisplayY + y_offset + 40, text_time, box_width)
    self.slowTextDrawer:setText("For now, it will have to do.", x, G_WorldDisplayY + y_offset + 60, text_time, box_width)

    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 0)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 0.01)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 0.02)

    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 1)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 3.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 6)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 8)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 9)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 10)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 12.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 13)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 15)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 15)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 16.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 17)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 18)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 19.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 20)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 21.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 22.5)
    self.sequencePlayer:addEvent("ENDGAME", G_stateGame.fireworks, self, text_time * 6 + 24)
  end
end

------------------
function G_stateGame:fireworks()
  local x = G_Globals.pixelWidth / 2
  if self:isMainUIOpen() then
    x = x - G_CharacterDisplayWidth / 2
  end

  local r = G_Globals.pixelHeight / 2

  local y = G_WorldDisplayHeight * 0.3

  local ang = math.random() * 2 * math.pi
  local size = math.random() * r * 0.3
  local fx = x + math.cos(ang) * size
  local fy = y + math.sin(ang) * size

  gFireworks.add(fx, fy)
  --  self:startWhiteFlash()
  G_playSFXRSound("firework")
end

----------------------------
function G_stateGame:startSleepingInBed(index, choice)
  local sleep_quality_mult = 1
  playerStats.currentSleepIsIllegal = false

  if choice == "Sleep sneakily (no food)" then
    sleep_quality_mult = 0.5
    playerStats.currentSleepIsIllegal = true
  elseif choice == "Pay" then
    local price = self.economy:getNonObjectActualPrice(G_Globals.innCost)
    self:alterMoney( -price)
--    self:alterFood(100)
  else
    -- No food for you!
  end

  self.actorManager.player:alterHealthAndDieIfAppropriate(math.floor(self.actorManager.player.maxHealth * sleep_quality_mult))
  self.actorManager:healAllFollowersByFraction(sleep_quality_mult)
  self.actorManager.player:cureAll()

  if self.isSleeping == false then
    self.isSleeping      = true
    self.sleepTime       = 0

    G_OldPrimaryColour   = tools.cloneRGBA(G_PrimaryColour)
    G_OldSecondaryColour = tools.cloneRGBA(G_SecondaryColour)
    G_OldTertiaryColour  = tools.cloneRGBA(G_TertiaryColour)
    G_MusicHandler.playImmediatelyWithNoLoop("music/Sleep.xm")

    self:addRisingTextToActorWithID(self.actorManager.player.ID, " Z  ", {1,1,1,1}, 20)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "   Z", {1,1,1,1}, 20)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Z   ", {1,1,1,1}, 20)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "   Z", {1,1,1,1}, 20)
  end
end

----------------------------
function G_stateGame:isRelicDungeon(wd)
  local dungeon_type = wd.dungeonType or "none"
--  local data = dungeonData.getData(dungeon_type) or {}
  return wd and wd.isRelicDungeon -- and not data.needsExitKey -- Relic dungeons do not require an exit key as they create their own via the Boss
end

----------------------------
function G_stateGame:isRoguelikeDungeon(wd) -- All dungeons are now roguelike!
  return wd and wd.dungeonType ~= nil
end

----------------------------
function G_stateGame:postDeathSaveFix()
  local t = self:loadCheckpoint()

  do -- Fix up the player.sav file
    local filename = SAVE_PATH .. "/player.sav"
    local file = fs.read(filename)
    if file == nil then return end

    local data, err = bitser.loads(file)
    if data == nil then return end
    assert(data, "Data cannot be nil")

    -- The following stops you reappearing on a ship
    data.playerStats.currentAttributes.isSailing  = false
    data.playerStats.currentAttributes.facingLeft = false
    data.playerStats.currentAttributes.facingDown = false
    data.playerStats.currentAttributes.facingUp   = false
    data.playerStats.lastShipPositions = tools.deepcopy(playerStats.lastShipPositions)
    self:increasePlayerFunStat("timesDied", 1)
    data.playerStats.funStats = tools.deepcopy(playerStats.funStats)

    data.playerStats.health = data.playerStats.maxHealth
    data.playerStats.currentAttributes.health = data.playerStats.currentAttributes.maxHealth


    -- Stops you respawning with status effects
    data.statusData = {}
    for _, v in ipairs(G_Globals.statuses) do
      local status_change_name = G_Globals.statusNameToStatus[v]
      data.statusData[v] = 0
      data.statusData[status_change_name] = false
    end

    data.powers = {} -- Stops you respawning with powers

    if t then
      if t.lastShipX and t.lastShipY then
        self:overwriteLastShipPosition(t.lastShipX, t.lastShipY)
      end
    end

    -- And now rewrite this save exactly as it was found
    fs.write(filename, bitser.dumps(data))
  end

  do -- Fudge the Game.sav data so it's suitable for a respawn
    local t = self:loadCheckpoint()
    if t then
      local temp_directory = false
      self:writeSaveGameStartPosition(t.name, t.x, t.y, temp_directory)
    end
  end
end

----------------------------

-- BUG:
-- 1) Start game in Harrowdus near the entrance to the Jest with a Mercenary (Temp is empty)
-- 2) Enter Jest.
-- 3) Die. Reappear outside the Jest with the Mercenary

-- 1) Start game in Harrowdus near the entrance to the Jest with a Mercenary (Temp is empty)
-- 2) Enter Jest.
-- 3) Quit. Reappear inside the Jest WITHOUT the Mercenary

function G_stateGame:startGameOver()
  if self.isGameOver == false then
    if G_AutoPlay then -- Turn off auto play
      self:console_auto()
    end

    self.isGameOver      = true
    self.gameOverTime    = 0
    playerStats.bellTicks = {} -- If you're dead, you're not dealing with bells, and all existing bells should be reset
    G_OldPrimaryColour   = tools.cloneRGBA(G_PrimaryColour)
    G_OldSecondaryColour = tools.cloneRGBA(G_SecondaryColour)
    G_OldTertiaryColour  = tools.cloneRGBA(G_TertiaryColour)
    G_playSFXRSound("game_over")
    G_MusicHandler.playImmediatelyWithNoLoop("music/GameOver.xm")

    self:clearTempSave()
    self:clearParticleSave()

    if self.permadeath then
      G_deleteDirectoryContents(TEMP_PATH)
      G_deleteDirectoryContents(SAVE_PATH)
      G_deleteDirectoryContents(BACKUP_SAVE_PATH)
      G_deleteDirectoryContents(FAILED_SAVE_PATH)
    end

    if not self.permadeath then
      if self:isRoguelikeDungeon(self.currentWorldData) then
        self:resetDungeonAndIncreaseRunCount(self.currentWorldData.name)
      end

    -- If you were sailing then put the ship somewhere appropriate
      self:rescueShip()
      -- Fixes up the player save
      self:postDeathSaveFix() -- First, fudge some details in the player.sav file which we don't want present upon respawn after death
    end
  end
end

----------------------------
function G_stateGame:writeSaveGameStartPosition(name, x, y, temp_directory)
  local filename = SAVE_PATH .. "/game.sav"

  if temp_directory then
    filename = TEMP_PATH .. "/game.sav"
  end

  local file = fs.read(filename)
  if file == nil then return end

  local data, err = bitser.loads(file)
  if data == nil then return end
  assert(data, "Data cannot be nil")

  -- Load up the X Y of the checkpoint location
  data.worldName = name
  data.position.x = x
  data.position.y = y

  -- And now rewrite this save exactly as it was found
  fs.write(filename, bitser.dumps(data))
end
---------------------------
local brewingPotionInfoStartChars = " ("
local brewingPotionInfoEndChars = ")"

function G_stateGame:startBrewingPotion(id)
  local non_reagent_potion_additions = {"thrasher_gland", "potion_energy", "sera_leaf"}
  if not playerStats.recipesKnown then playerStats.recipesKnown = {} end
  local list = self:getListOfAllInventoryObjectNamesWithUseType("reagent") -- A list of actual display names because they will be displayed in the list!

  for _, v in ipairs(non_reagent_potion_additions) do
    local obj = self.actorManager.player:getInventoryItemWithObjectType(v)
    if obj and obj.use ~= "reagent" then
      list[#list+1] = obj.name
    end
  end

  -- Go through the list of display names, convert them back to objects and add these to the display names
  for i, v in ipairs(list) do
    local original_item = self.inventoryPanel:getObjectFromDisplayName(v)
    assert(original_item)
    local result_name = playerStats.recipesKnown[original_item.objectType]
    if result_name then
      LogInfo("Original object type: " .. original_item.objectType .. "=" .. result_name)

      local result_object = self:getObjectDataWithObjectType(result_name)
      list[i] = v .. brewingPotionInfoStartChars .. "makes " .. result_object.name .. brewingPotionInfoEndChars
    end
  end

  if list and #list > 0 then
    --                                 id,        text,                                       choice_array, choice_function,                 choice_function_object, include_default_close, data, max_lines, width)
    self.multiChoiceBox:setActive(    "Brewing", "Choose an ingredient to add to the blood:", list,         G_stateGame.finishBrewingPotion, self,                   true,                  id, 20,          650)
  else
    self:openAlertBox("You have no {col1}herbs{white} to brew a potion with!")
  end
end
----------------------------
-- Assumes the player is on the correct cursor position!
function G_stateGame:finishBrewingPotion(index, item_display_name, flask_id)
  -- Item is the display name of an object
  -- flask_id is the inventory ID of the flask being filled, so we can destroy it and replace it with a filled one
  -- Since some of the elements in this list will have had " (makes Potion of Poison)" or similar appended, this splits the string and gets rid of the additional bracketed elements

  local stripped_name = tools.splitStringAfterString(item_display_name, "%(")
  stripped_name = tools.trimLeadingAndTrailingSpaces(stripped_name)

  local flask    = self.actorManager.player:getInventoryItemWithID(flask_id)
  local resource = self.inventoryPanel:getObjectFromDisplayName(stripped_name)

  assert(flask, "Attempting to finish brewing a potion with no flask!")
  assert(resource, "Attempting to finish brewing with no resource")

  self.inventoryPanel:reduceInventoryItemWithID(resource.ID, 1) -- Only ever requires 1 item
  self:useItemWithInventoryIndex(flask_id)
  self:createPotionFromIngredient(resource.objectType) -- Actually craft the potion!

  G_playSFXRSound("pickup")
end

----------------------------
function G_stateGame:startShatteringTear(id)
  if self.speechArea.properties["killed_tether"] then
    G_playSFXRSound("error")
    self:openAlertBox("You attempt to crush the tear, but nothing happens.", nil, nil, 600)
    return false
  end

  local list = {}
  for _, v in ipairs(G_Globals.skillFactions) do
    list[#list + 1] = G_Globals.godData[v].name .. " (" .. G_Globals.godData[v].shortStat .. ")"
  end
  self.multiChoiceBox:setActive("Offering", "Choose a god to offer this the tear to:", list, G_stateGame.finishShattering, self, true, id)
end

----------------------------
-- Finish shattering
function G_stateGame:finishShattering(index, item, item_id)
  local faction = G_Globals.skillFactions[index]
  self:alterDevotion(faction, 1)
  self:useItemWithInventoryIndex(item_id)
  self:addText("You now have more Devotion to {col1}" .. G_Globals.godData[faction].name .. "{white}!")
  G_playSFXRSound("bloodstone_explode")
  self.particleManager:addParticleEffect("shatter_tear", self.actorManager.player.position, 0, nil) --self.actorManager.player)

  if self:canAffordGifts() then
    local str = G_getGodsScreenGlyphString():upper()
    self:addText("You have enough {col1}Devotion{white} to gain a {col1}Gift{white}.\nVisit the {col1}Gods{white} menu to buy one (press {col1}" .. str .. "{white})!")
end
end

----------------------------
local gPotOptions          = {}
gPotOptions["fill_lamp"]   = "Refill ward"
gPotOptions["fill_bottle"] = "Fill empty bottle with oil"
gPotOptions["break"]       = "Break pot"
function G_stateGame:interactWithPot(x, y)
  local flask = self.inventoryPanel:getObjectFromObjectType("empty_flask")

  local list = nil
  if flask then
    list = { gPotOptions["fill_lamp"], gPotOptions["fill_bottle"], gPotOptions["break"] }
  else
    list = { gPotOptions["fill_lamp"], gPotOptions["break"] }
  end
  self.multiChoiceBox:setActive("Pot", "What do you want to do with the pot?", list, G_stateGame.finishWithPot, self, true, { x, y })
end

-----------------------------------------------------------------------------------------
local gWaterOptions          = {}
gWaterOptions["fill_bottle"]   = "Fill empty bottle with water"
gWaterOptions["splash"]        = "Splash water on yourself"
function G_stateGame:interactWithWater(x, y)
  local flask = self.inventoryPanel:getObjectFromObjectType("empty_flask")

  local list = nil
  if flask then
    list = { gWaterOptions["fill_bottle"], gWaterOptions["splash"]}
  else
    list = { gWaterOptions["splash"] }
  end
  self.multiChoiceBox:setActive("Water", "What do you want to do?", list, G_stateGame.finishWithWater, self, true, { x, y })
end

----------------------------
function G_stateGame:interactWithMonolith()
  if not self.currentWorldData.isHenge then return nil end

  local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "warp")
  if not x or not y then return nil end

  local pos = self.actorManager.player.position

  local dx = pos.x - x
  local dy = pos.y - y
  local dir = 0
  if math.abs(dx) > math.abs(dy) then -- Horizontal
    if dx < 0 then
      dir = 4
    else
      dir = 2
    end
  else
    if dy < 0 then
      dir = 1
    else
      dir = 3
    end
  end

  local next_henge = henges.getNextTeleportNameFromCurrentTeleportAndDirection(self.currentWorldData.name, dir)
  if next_henge then
    local text = G_Globals.hengeToDescription[next_henge]
    assert(text, "No text for henge: " .. next_henge)
    self:openAlertBox(text, nil, nil, 600)
    if not self:hasKnownLocation(next_henge) then
      self:knowLocation(next_henge)
      self:openAlertBox("You mark the location on your map as a '?'.", nil, nil, 400)
    end
  end
end

----------------------------
-- Assumes the player is on the correct cursor position!
function G_stateGame:finishWithPot(index, item, xy)
  local flask = self.inventoryPanel:getObjectFromObjectType("empty_flask")

  local x = xy[1]
  local y = xy[2]
  local actor = self.actorManager.player

  if item == gPotOptions["break"] then
    self:fnExplodePot(x, y, actor)
    return
  end

  if item == gPotOptions["fill_bottle"] then
    self.inventoryPanel:reduceInventoryItemWithID(flask.ID, 1) -- Only ever requires 1 item
    self.actorManager.player:addObjectToInventory("potion_oil")
    local count = self.inventoryPanel:getObjectCountFromObjectType("potion_oil")
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "You now have " .. count .. "x Amberbane Oil!",
        colourList[WHITE])
    self:addText("You now have " .. count .. "x {col1}Amberbane Oil{white}!")
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "potOpen")
    G_playSFXRSound("pickup")
  else
    self:alterAmberbane(playerStats.maxAmberbane)
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "potOpen")
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Filled!", colourList[WHITE])
    self:addText("Your Ward is filled.")
    G_playSFXRSound("pickup")
  end
end
---------------------------------------------------------------------------
function G_stateGame:finishWithWater(_, item, xy)
  local flask = self.inventoryPanel:getObjectFromObjectType("empty_flask")

  local player = self.actorManager.player

  local x = xy[1]
  local y = xy[2]

  local vec =  CVector(x, y)
  local angle = tools.getAngleFromXY(x, y)
  self.particleManager:addParticleEffect("ripple", vec, angle)

  G_playSFXRSound("water_droplet")

  if item == gWaterOptions["fill_bottle"] then
    self.inventoryPanel:reduceInventoryItemWithID(flask.ID, 1) -- Only ever requires 1 item
    self.actorManager.player:addObjectToInventory("potion_water")
    local count = self.inventoryPanel:getObjectCountFromObjectType("potion_water")
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "You now have " .. count .. "x Water!", colourList[WHITE])
    self:addText("You now have " .. count .. "x {col1}Water{white}!")
    G_playSFXRSound("pickup")
  else
    local doused = player:douseFlamesIfNecessary()
    local washed = player:washOffOilIfNecessary()

    if player and not doused and not washed then
      self:addText("You splash water on yourself.")
      player:alterStatusEffectFractionAndReturnIfAffected("wet", 0.3)
    end
  end
end

----------------------------
function G_stateGame:fnCheckForNoMoreBells()
  for i = #self.map.allBellTileData, 1, -1 do
    local v = self.map.allBellTileData[i]
    local x = v.x
    local y = v.y

    local cell = self.map.cells[y][x]
    local data = CCellData.cellTypeArray[cell.typeIndex]
    if data.name ~= "bellRinging" and data.name ~= "bell" then
      table.remove(self.map.allBellTileData, i)
    end
  end

  if self.map.allBellTileData and #self.map.allBellTileData == 0 then
    local ticks = playerStats.bellTicks[self.currentWorldName]
    local code = self:getDungeonCode()
    local index = 1 + (code % #gBellEffectArray)
    local bell_data = gBellEffectArray[index]

    if ticks < bell_data.totalCountdown then
      self:openAlertBox("All bells have been silenced!")
      self.alertBox:delay(1)
    end
  else
    self:addText("Bells continue to ring elsewhere")
    self.alertBox:delay(1)
  end
end

----------------------------
function G_stateGame:fnExplodePot(x, y, actor)
  self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "junk")
  local child = self.particleManager:addParticleEffect("potion_explode", CVector(x, y))
  for k, v in ipairs(tools.aroundNSEWCenter) do
    local x2 = x + v[1]
    local y2 = y + v[2]
    self.particleManager:addParticleEffect("potion_splash", CVector(x, y))
  end

  local volume = self:getVolumeOfSoundFromVector(CVector(x, y))
  G_playSound("pot_smash", 1, volume * 0.5)

  local show_geometric = true
  local id = nil
  if actor then id = actor.id end
  self:addCommotionXYSize(x, y, G_Globals.breakingThingsCommotionSize, id, nil, nil, nil, show_geometric)

  self:explodeCrossWithArmLength(x, y, 1, 0, "oil", nil, actor.ID, G_Globals.genericAttemptedMurderFine)
end

----------------------------
function G_stateGame:cannonballExplosion(x, y, weapon, cause_id)
  local wd = self:getObjectDataWithObjectType(weapon)
  for i, v in ipairs(tools.aroundNSEWCenter) do
    local pos = CVector(x + v[1], y + v[2])
    self.particleManager:addParticleEffect("smoke", pos, 0, nil)
    self.particleManager:addParticleEffect("burn_up", pos, 0, nil)

    local t = self.actorManager:getKillableActorAtWorldXY(pos.x, pos.y)
    if t then
      self.actorManager:getActionClass().weaponDamage(nil, nil, t, wd)
      local grapples = t:getLinksFromMeWithLabel("grappleLink")
      for _, link in ipairs(grapples) do
        self.tileScreenManager:showBreakLink(link)
        self.tileScreenManager:killLink(link)
      end
    end
  end

  local vol = self:getVolumeOfSoundFromVector(CVector(x, y))
  G_playSFXRSound("firebomb", vol)
  G_startScreenShakeTimeAndPower(0.5, 20 * vol)
  local show_geometric = true
  self:addCommotionXYSize(x, y, G_Globals.breakingThingsCommotionSize, cause_id, nil, nil, nil, show_geometric)
end
----------------------------
-- Create an explosion of the appropriate type, based on the object passed down
function G_stateGame:explodePotion(x, y, object, cause_id, multiplier, fine)
  if not object then return end

  multiplier = multiplier or 1

  local var = object.useVar1
  if var and var > 0 then var = var * multiplier else var = multiplier end

  for _, v in ipairs(tools.aroundNSEWCenter) do
    local x2 = x + v[1]
    local y2 = y + v[2]
    self.particleManager:addParticleEffect("potion_splash", CVector(x2, y2))
  end

  local volume = self:getVolumeOfSoundFromVector(CVector(x, y))
  G_playSound("glass_break", 1, volume * 0.5)

  self:explodeCrossWithArmLength(x, y, 1, 0, object.useFX1, var, cause_id, fine)

  local show_geometric = true
  self:addCommotionXYSize(x, y, G_Globals.breakingThingsCommotionSize, cause_id, nil, nil, nil, show_geometric)
end

----------------------------
function G_stateGame:createPotionFromIngredient(i)
  if not playerStats.recipesKnown then playerStats.recipesKnown = {} end

  local item = playerStats.ingredientToPotion[i]

  if item == nil then
    if i == "thrasher_gland" then
      item = "potion_oil"
    elseif i == "potion_energy" then
      item = "potion_energy1"
    elseif i == "sera_leaf" then
      item = "potion_cure_rot"
    end
  end

  if item == nil then
    item = "potion_poison"
    self:openAlertBox("Your brewing attempt fails, producing a noxious liquid.", nil, nil, 400)
    local id = self.actorManager.player:addObjectToInventory(item)
    G_playSFXRSound("potion_failure")
    playerStats.recipesKnown[i] = item

    local new_object = self:getObjectDataWithObjectType(item)
    self:addText("You made: {col2}" .. new_object.name .. "{white}.")
    return id
  end

  local id = self.actorManager.player:addObjectToInventory(item)
  local data = self.actorManager.player:getInventoryItemWithID(id)

  --  if self:isDedicatedToGod("ladyOfTheSanguineMoon") then
  self:increaseIdentification(data, 1) -- true = Override the usual partial increases
  playerStats.recipesKnown[i] = item
  --  end

  local name = self:getModifiedObjectName(data)
  local new_object = self:getObjectDataWithObjectType(item)
  self:addText("You made: {col2}" .. name .. "{white}.")


  self:openAlertBox("Your brewing attempt succeeds!\nYou create:\n{col2}" .. name .. "{white}!", nil, nil, 400)
  G_playSFXRSound("potion_success")
  return id
end

----------------------------
function G_stateGame:finishUsingPotion(index, item, id)
  G_playSound("page_close")
  --1 == Discard contents
  -- 2 == Throw
  -- 3 == Drink
  --
  if self.currentWorldName == gOverworldName then
    index = 3
  end

  if item == "Discard contents?" then
    -- Check if this potion is flammable, and if not, surround the area with the appropriate effect, quenching flames
    local player = self.actorManager.player
    self:explodeTile(player.position.x, player.position.y, item.useFX1, item.useVar1)
    player:douseFlamesIfNecessary()
    player:washOffOilIfNecessary()

    self:swapItemWithID(id, "empty_flask")
    G_playSFXRSound("pour_out")
  elseif item == "Throw?" then
    self:throwItemWithID(id)
  elseif item == "Ring?" then
    self:useItemWithInventoryIndex(id)
  elseif item == "Apply?" or item == "Drink?" then
    self:useItemWithInventoryIndex(id)
    self.actorManager.player:addObjectToInventory("empty_flask")
  elseif item == "Pour into Ward?" then
    self:useItemWithInventoryIndex(id)
    self.actorManager.player:addObjectToInventory("empty_flask")
  end
end

----------------------------
function G_stateGame:getListOfAllInventoryObjectNamesWithUseType(use_type)
  local dict = {}
  local list = {}
  for _, v in pairs(self.actorManager.player.inventory) do
    if not dict[v.name] then
      dict[v.name] = true
      if v.use == use_type then
        list[#list + 1] = v.name
      end
    end
  end
  return list
end

----------------------------
-- These are for sounds you don't want coming from 20 different sources (e.g. synched turrets)
-- We build a dictionary of the sound names and use those to ensure there's not more than one of the same kind per frame
function G_stateGame:addAccumulatedSound(s, v)
  self.accumulatedSoundsDictionary[s] = math.max(self.accumulatedSoundsDictionary[s] or 0, v)
end

----------------------------
function G_stateGame:processAccumulatedSounds()
  for k, v in pairs(self.accumulatedSoundsDictionary) do
    G_playSFXRSound(k, v)
    self.accumulatedSoundsDictionary[k] = nil
  end
end

----------------------------
function G_stateGame:resetDungeonAndIncreaseRunCount(name)
  self.dungeonsCreatedCache = nil -- Reset or else the dungeon won't rebuild
  local dungeon_name = self:getDungeonRootNameFromFilename(name)
  if dungeon_name == nil then return end

  ------------------------------------------------------------------------
  -- Record which dungeon will need to be nuked again if it's not fully rebuilt
  if self.killAllDungeons == nil then self.killAllDungeons = {} end
  self.killAllDungeons[dungeon_name] = true
  fs.write(G_DungeonKillFilename, serialize(self.killAllDungeons))
  ------------------------------------------------------------------------

  self:increaseRunNumberOfRootDungeonName(dungeon_name) -- This is shoved in options (for some reason I forget)
  G_deleteDirectoryContentsBeginningWith(SAVE_PATH, dungeon_name)
  G_deleteDirectoryContentsBeginningWith(BACKUP_SAVE_PATH, dungeon_name)
  G_deleteDirectoryContentsBeginningWith(FAILED_SAVE_PATH, dungeon_name)
end

----------------------------
function G_stateGame:checkForSecretDoorAndAddClue()
  local pos = self.actorManager.player.position
  local px = pos.x
  local py = pos.y
  local found_one = false
  local range = 1
  for r = 1, range do
    for y = py - r, py + r do
      for x = px - r, px + r do
        local cell = self.map:getCellAtWorldPositionIfPossibleXYZeroIndexed(x, y)
        if cell then
          local root = CCellData.cellTypeArray[cell.typeIndex].root
          if CCellData.cellIsSecretDoor[root] then
            found_one = true
          end
        end
      end
    end
  end

  if found_one then
    if self.gotFeelingAboutSecretDoor ~= true then
      self.gotFeelingAboutSecretDoor = true
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "???", colourList[YELLOW])
      G_playSFXRSound("suspicion")
      self:addText("You sense a {col1}Secret Door{white} nearby")
    end
  elseif self.gotFeelingAboutSecretDoor then
    self.gotFeelingAboutSecretDoor = false
  end
end

----------------------------
-- This just deletes the dungeon files!
function G_stateGame:deleteDungeonWithRootName(dungeon_name)
  self.dungeonsCreatedCache = nil -- Reset or else the dungeon won't rebuild
  G_deleteDirectoryContentsBeginningWith(SAVE_PATH, dungeon_name)
  G_deleteDirectoryContentsBeginningWith(BACKUP_SAVE_PATH, dungeon_name)
  G_deleteDirectoryContentsBeginningWith(FAILED_SAVE_PATH, dungeon_name)
end

----------------------------
function G_stateGame:getSuccessfulRunCount()
  local dungeon_name = self.currentWorldName
  local root_name = self:getDungeonRootNameFromFilename(dungeon_name)
  return self:getSuccessfulRunCountForDungeonWithRootName(root_name)
end

function G_stateGame:getSuccessfulRunCountForDungeonWithRootName(root_name)
  if root_name == nil then return end
  if playerStats.successfulRunNumbers[root_name] == nil then
    playerStats.successfulRunNumbers[root_name] = 0
    return 0
  end
  return playerStats.successfulRunNumbers[root_name]
end

----------------------------
function G_stateGame:getRunCount()
  local dungeon_name = self.currentWorldName
  local root_name = self:getDungeonRootNameFromFilename(dungeon_name)
  if root_name == nil then return end

  if G_Options.dungeonGenerationCount[root_name] == nil then return end
  return G_Options.dungeonGenerationCount[root_name]
end
----------------------------
function G_stateGame:increaseSuccessfulRunNumberOfCurrentDungeon()
  local dungeon_name = self.currentWorldName
  local root_name = self:getDungeonRootNameFromFilename(dungeon_name)
  if root_name == nil then return end
  self:increaseSuccessfulRunNumberOfRootDungeonName(root_name)
end

----------------------------
function G_stateGame:increaseSuccessfulRunNumberOfRootDungeonName(root_name)
  if root_name == nil then return end
  if playerStats.successfulRunNumbers[root_name] == nil then return end
  playerStats.successfulRunNumbers[root_name] = playerStats.successfulRunNumbers[root_name] + 1
  LogInfo("Run for dungeon: " .. root_name .. " now starts at:" .. playerStats.successfulRunNumbers[root_name])
end

----------------------------
function G_stateGame:increaseRunNumberOfRootDungeonName(root_name)
  if root_name == nil then return end
  if G_Options.dungeonGenerationCount[root_name] == nil then G_Options.dungeonGenerationCount[root_name] = 0 end
  G_Options.dungeonGenerationCount[root_name] = G_Options.dungeonGenerationCount[root_name] + 1
  local success = fs.write(G_OptionsFilename, serialize(G_Options)) -- puts the table as lua code table
end

----------------------------
function G_stateGame:getNearestRingingBellDistanceAsFraction()
  if self.map.allBellTileData == nil or #self.map.allBellTileData == 0 then return 0 end
  local player_pos = self.actorManager.player.position
  local min_dist = 99999
  for _, v in ipairs(self.map.allBellTileData) do
    if v.cellType == "bellRinging" then
      local d = tools.getOrthogonalDistance(player_pos.x, player_pos.y, v.x - 1, v.y - 1)
      min_dist = math.min(d, min_dist)
    end
  end

  local MAX_BELL_DISTANCE = 12
  local vol = math.max(1 - math.min(1, min_dist / MAX_BELL_DISTANCE), 0.1)
  return vol
end

----------------------------
function G_stateGame:getAmountOfSeaAsFraction()
  if not self:isWorldOutside() and self.actorManager.player.isSailing then
    return 1
  end
  if not G_SpiralTable or #G_SpiralTable == 0 then return 0 end
  local pos = self.actorManager.player.position
  local x, y = self.map:convertWorldXYToMapXYZeroIndexed(pos.x, pos.y)
  local tiles_to_check = 26
  local count = 0
  for a = 1, tiles_to_check do
    local xy = G_SpiralTable[a]
    local x2 = x + xy[1]
    local y2 = y + xy[2]

    local flags = self.map:getFlagsAtMapXYZeroIndexed(x2, y2)
    assert(flags, "No flags at: " .. x2 .. ", " .. y2)
    if tools.band(flags, 1) > 0 then -- 1 is the Sea flag
      count = count + 1
    end
  end
  return count / tiles_to_check
end

----------------------------
function G_stateGame:getDistanceToNearestSpike()
  if not G_SpiralTable or #G_SpiralTable == 0 then return 0 end
  local pos = self.actorManager.player.position
  local x, y = self.map:convertWorldXYToMapXYZeroIndexed(pos.x, pos.y)
  local tiles_to_check = 26
  local min_dist = 999
  for a = 1, tiles_to_check do
    local xy = G_SpiralTable[a]
    local x2 = x + xy[1]
    local y2 = y + xy[2]
    if self.map:isPositionInMapXYZeroIndexed(x2, y2) then
      local cell      = self.map:getCellXYZeroIndexed(x2, y2)
      local cell_data = CCellData.cellTypeArray[cell.typeIndex]
      local cell_name = cell_data.name
      if CCellData.isSpike[cell_name] then
        min_dist = math.min(math.max(math.abs(xy[1]), math.abs(xy[2])), min_dist)
      end
    end
  end
  return min_dist
end

----------------------------
function G_stateGame:updateWeatherEffects()
  if G_NoWeatherParticles then return end

  -- Change the wind vector nice and smoothly
  local xy = tools.aroundNESW[self.weather.windDirection]
  self.windVector = (self.windVector * 0.95) + CVector( -xy[1] * 0.1, -xy[2] * 0.05)

  local r = self.weather:getRainFraction()
  if self.currentWorldData.dungeonType ~= nil then -- Don't rain in dungeons
    r = 0
  end

  local rp = self.actorManager.player:getAttachedParticleWithName("rain")
  if rp == nil then
    rp = self.actorManager.player:attachParticleWithNameAndAngle("rain", 0, true)
  end
  if rp ~= nil then
    if r <= 0 then
      rp:setFramesBetweenParticles(0)
    else
      rp:setFramesBetweenParticles(math.lerp(4, 1, r))
    end
  end

  local wp = self.actorManager.player:getAttachedParticleWithName("wind")
  if wp == nil then
    wp = self.actorManager.player:attachParticleWithNameAndAngle("wind", 0, true)
  end

  if self.currentWorldData.dungeonType == nil then
    local s = self:getAmountOfSeaAsFraction()
    self.oldSeaVolume = self.oldSeaVolume * 0.5 + s * 0.5
    if wp then
      wp:setFramesBetweenParticles(4)
    end
  else
    self.oldSeaVolume = 0
    if wp then
      wp:setFramesBetweenParticles(0)
    end
  end

  if G_PlayerDeaf then
    if self.rainSound         then self.rainSound:setVolume(0) end
    if self.seaSound          then self.seaSound:setVolume(0) end
    if self.statusTurretSound then self.statusTurretSound:setVolume(0) end
    if self.bellSound         then self.bellSound:setVolume(0) end
  else
    if not G_NoSound then
      if self.rainSound then
        self.rainSound:setVolume(G_SoundVolume * G_Globals.rainVolume * r)
      end

      if self.seaSound then
        self.seaSound:setVolume(G_SoundVolume * G_Globals.seaVolume * self.oldSeaVolume)
      end

      if self.statusTurretSound then
        self.oldStatusTurretVolume = G_Globals.statusTurretVolume * 0.5 + self.oldStatusTurretVolume * 0.5
        self.statusTurretSound:setVolume(G_SoundVolume * G_Globals.statusTurretVolume * self.oldStatusTurretVolume * G_Globals.maxStatusTurretSoundVolume)
      end

      if self.bellSound then
        local s = self:getNearestRingingBellDistanceAsFraction()
        self.oldBellVolume = self.bellVolume or 0
        self.bellVolume = s * 0.5 + self.oldBellVolume * 0.5
        self.bellSound:setVolume(G_SoundVolume * self.bellVolume * G_Globals.maxBellSoundVolume)
      end
    end
  end
end

----------------------------
function G_stateGame:getWindAsVector()
  return self.windVector
end

----------------------------
function G_stateGame:updateCameraToFollow(x, y, lerp_amount)
  local player = self.actorManager.player
  if player == nil then return end

  if lerp_amount == nil then lerp_amount = 0.5 end

  if self.speechArea.isOpen then
    local t = self.actorManager.player.target
    if t then
      x = t.drawPosition.x
      y = t.drawPosition.y
    end
  end

  if self.speechArea:isVisible() then
    G_Globals.cameraPosition.x = math.lerp(G_Globals.cameraPosition.x, x + self.actorManager.secondaryCameraTargetRelativeOffset.x, lerp_amount)
    G_Globals.cameraPosition.y = math.lerp(G_Globals.cameraPosition.y, y + self.actorManager.secondaryCameraTargetRelativeOffset.y, lerp_amount)
  else
    local diff = CVector(x -  G_Globals.cameraPosition.x, y -  G_Globals.cameraPosition.y)
    local mag = diff:magnitude()

    if mag > 0.01 then -- Unless you're RIGHT NEXT to the eventual goal, limit the size of the movement vector
      diff:clamp(mag * 0.15)
    end

    -- Convert to fixed point
    G_Globals.cameraPosition.x = G_Globals.cameraPosition.x + diff.x
    G_Globals.cameraPosition.y = G_Globals.cameraPosition.y + diff.y
  end

  G_Globals.cameraTilePosition.x = math.floor(G_Globals.cameraPosition.x)
  G_Globals.cameraTilePosition.y = math.floor(G_Globals.cameraPosition.y)
  G_Globals.scrollOffset.x = G_Globals.cameraPosition.x - G_Globals.cameraTilePosition.x
  G_Globals.scrollOffset.y = G_Globals.cameraPosition.y - G_Globals.cameraTilePosition.y
end

----------------------------
-- Sets the camera position
function G_stateGame:initCameraXY(x, y)
  G_Globals.cameraPosition.x = x
  G_Globals.cameraPosition.y = y

  G_Globals.cameraTilePosition.x = math.floor(G_Globals.cameraPosition.x)
  G_Globals.cameraTilePosition.y = math.floor(G_Globals.cameraPosition.y)
  G_Globals.scrollOffset.x = G_Globals.cameraPosition.x - G_Globals.cameraTilePosition.x
  G_Globals.scrollOffset.y = G_Globals.cameraPosition.y - G_Globals.cameraTilePosition.y
end

----------------------------
-- Sets the camera position, and loads/saves chunks if needed
function G_stateGame:snapCameraToXY(x, y)
  local old_camera_x = G_Globals.cameraPosition.x
  local old_camera_y = G_Globals.cameraPosition.y
  self:initCameraXY(x, y)
  self:updateLoadedChunksFromCameraMovement(old_camera_x, old_camera_y, x, y)
end

----------------------------
function G_stateGame:setIsInventoryPanelOpen(b, name)
  local has_changed_wielded_items = self.inventoryPanel:setIsOpenAndReturnIfWieldedItemsChanged(b, name)

  if has_changed_wielded_items then
    if b == false then
      self.addExtraTimeAfterClosingInventory = true

      local speed = tools.roundTo2DP(self:getPlayerTickCostMultiplier())
      if speed > 1 then
        local mult = math.floor(1 / speed * 100)
        self:addText("{col1}Your equipped items are slowing you down. You are moving at {white}" ..
        mult .. "%{col1} normal speed!")
        self:addRisingTextToActorWithID(self.actorManager.player.ID, "Slowed to " .. mult .. "% speed!", colourList[WHITE])
      end
    end
  end

  if b then
    self.tutorialBox:closeTutorialWithTag("inventory")
    self.tutorialBox:closeTutorialWithTag("devotional_tear")
    self:tutorial("inventory2")
  end

  self:updateAttributesAfterEquipmentAndStatusAlteration()
  self.forceFOVRecalculation = true
end

----------------------------
function G_stateGame:setIsSellPanelOpen(b)
  self.sellPanel:setIsOpen(b, self.actorManager.player.target.role) --self.actorManager.player.target.name)
  self:updateAttributesAfterEquipmentAndStatusAlteration()
end

----------------------------
function G_stateGame:setIsBuyPanelOpen(b)
  self.buyPanel:setIsOpen(b, self.actorManager.player.target.role)
  self:updateAttributesAfterEquipmentAndStatusAlteration()
end

----------------------------
function G_stateGame:setIsNotePanelOpen(b)
  if b then
    self.tutorialBox:closeTutorialWithTag("notes")
    self:tutorial("notes2")
  end

  self.notePanel:setIsOpenAndReturnIfNoteChanged(b)
end

----------------------------
function G_stateGame:setIsSkillTreeOpen(b)
  self.skillTree:setIsOpen(b)
  self:updateAttributesAfterEquipmentAndStatusAlteration()
end

----------------------------
function G_stateGame:setIsCharacterPanelOpen(b)
  self.characterPanel:setIsOpen(b)
end

----------------------------
function G_stateGame:getDebugKeyInput()
  if not self:isAcceptingGameInput() then return false end

  if not G_WizardModeOn then return end

  if G_Keyboard.isKeyPressed("f7") then
    self.villageSim:printAllUniqueVillagerNames()
  end

  if love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift") then
    if G_Keyboard.isKeyPressed("g") then
      self:alterMoney(1000)
      return true
    end

    if G_Keyboard.isKeyPressed("e") then
      G_DebugEconomy = not G_DebugEconomy
      self:addText("Economy debugging: " .. tostring(G_DebugEconomy))
    end

    if G_Keyboard.isKeyPressed("m") then
      G_DebugMouse = not G_DebugMouse
      return true
    end

    if G_Keyboard.isKeyPressed("k") and self.actorManager.player.target ~= nil then
      self.actorManager.player.target:alterHealthAndDieIfAppropriate( -1000, self.actorManager.player)
      return true
    end

    if G_Keyboard.isKeyPressed("t") and self.actorManager.player.target ~= nil then
      local ac = self.actorManager:getActionClass()
      local ad = ac:getActionDataWithName("teleportToEnemy")
      ac.teleportToEnemy(ad, self.actorManager.player, self.actorManager.player.target)
    end

    if G_Keyboard.isKeyPressed("q") then
      self:console_killme()
    end

    if G_Keyboard.isKeyPressed("d") then
      self.actorManager.player:reduceHealthAndDieIfAppropriate(999)
      self.actorManager.player:reduceHealthAndDieIfAppropriate(999)
      return true
    end

    if G_Keyboard.isKeyPressed("w") then
      self:startWarp()
      return true
    end

    local keys = { ["1"] = "rot",["2"] = "mad",["3"] = "stun",["4"] = "torpor",["5"] = "blind",["6"] = "bleed",
        ["7"] = "flame",["8"] = "poison",["9"] = "wet",["0"] = "oily",["-"] = "vulnerable",[";"] = "negation",
        ["."] = "grappled",[","] = "deathly", ["up"] = "deafness", ["'"] = "frenzy"}
    for key, status in pairs(keys) do
      if G_Keyboard.isKeyPressed(key) then
        LogInfo(status)
        self.actorManager.player:alterStatusEffectFractionAndReturnIfAffected(status, 0.3)
        return true
      end
    end

    if G_Keyboard.isKeyPressed("a") then
      local player = self.actorManager.player

      self:addText("Performing bespoke debug operation")

      self:bellSummonEvilGoose()
      self.economy:test()

      if player.target then
        local max_length = 5
        if player.target then
          self.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength("label", "unblockedDeathGazeLink", player, player.target, max_length)
        end
      end

      return true
    end
  end

  if G_Keyboard.isKeyPressed("f3") then
    calendar.addMoons(1)
    self:updateColours()
    return true
  end

  if G_Keyboard.isKeyPressed("f5") then
    LogInfo("Debugging shop stock update")
    self.economy:increaseAllShopStock()
  end

  if G_Keyboard.isKeyPressed("f4") then
    self:addTicksToCalendar(2000)
    self:updateColours()
    return true
  end

  return false
end

--------------------------------------------------------
function G_stateGame:openOptionsScreen()
  local music_vol             = {text = "Music Volume",               leftRightFunction = self.setMusicVolume, minValue = 0, maxValue = 1, step = 0.2 }
  local sound_vol             = {text = "Sound Volume",               leftRightFunction = self.setSoundVolume, minValue = 0, maxValue = 1, step = 0.2 }
  local jukebox               = {text = "Jukebox Track:",             leftRightFunction = self.setJukeboxTrack, minValue = 0, maxValue = #G_Globals.musicFiles, step = 1 }
  local scanlines             = {text = "CRT Effect (F6)",            leftRightFunction = self.setScanlines }
  local scanlines_no_f6       = {text = "CRT Effect",                 leftRightFunction = self.setScanlines }

  local fullscreen            = {text = "Fullscreen",                 leftRightFunction = self.setFullscreen }
  local no_ui                 = {text = "Old School UI",              leftRightFunction = self.setIsLeftHandUIOpen}
  local tuts                  = {text = "Tutorials",                  leftRightFunction = self.setTutorials }
  local invert_scroll         = {text = "Invert Scroll",              leftRightFunction = self.setInvertScroll}
  local show_keyboard         = {text = "Always Show Keyboard",       leftRightFunction = self.setAlwaysShowKeyboard}
  local no_strobe             = {text = "Photosensitivity Reduction", leftRightFunction = self.setPhotosensitivity}
  local no_fade_shortcuts     = {text = "Opaque Shortcut Icons",      leftRightFunction = self.setDoNotFadeShortcuts}
  local no_edge_icons         = {text = "No Shortcut Icons",          leftRightFunction = self.setNoEdgeIcons}
  local show_help             = "Show Help"
  local show_stats            = "Show Statistics"

  local list = nil

  list = { music_vol, sound_vol, scanlines, fullscreen, no_ui, no_fade_shortcuts, no_edge_icons, tuts, invert_scroll, show_keyboard, no_strobe, jukebox, show_stats, show_help, "Save and Quit" }

  if G_PlatformType == PLATFORM_TYPE.switch then
    list = { music_vol, sound_vol, scanlines_no_f6, no_ui, no_fade_shortcuts, no_edge_icons, tuts, no_strobe, jukebox, show_help, show_stats, "Save and Quit" }
  end

  self.multiChoiceBox:setActive("Options", "Options", list, self.changeOptions, self, true, "no_data", 16)
  self.multiChoiceBox:setCloseKey(G_Globals.keyOptions)
  self.multiChoiceBox:addCloseCallback(self, G_stateGame.saveOptions)
end

------------------------------------------------------------------------------------
function G_stateGame:saveOptions()
  local success = fs.write(G_OptionsFilename, serialize(G_Options)) -- puts the table as lua code table
end

------------------------------------------------------------------------------------
function G_stateGame:setFullscreen(v)
  if v ~= nil then
    G_setFullscreen(v)
  end
  return G_getIsFullscreen()
end

------------------------------------------------------------------------------------
function G_stateGame:setTutorials(b)
  if b ~= nil then
    G_setTutorials(b)
  end
  return G_Options.tutorialsOn
end

--------------------------------------------------------
function G_stateGame:setAlwaysShowKeyboard(b)
  if b ~= nil then
    G_setAlwaysShowKeyboard(b)
  end
  return G_Options.alwaysShowKeyboard
end

--------------------------------------------------------

function G_stateGame:setInvertScroll(b)
  if b ~= nil then
    G_setInvertScroll(b)
  end
  return G_Options.invertScroll
end
--------------------------------------------------------
function G_stateGame:setPhotosensitivity(b)
  if b ~= nil then
    G_setPhotosensitivity(b)
  end
  return G_Options.photosensitivity
end


--------------------------------------------------------
function G_stateGame:setDoNotFadeShortcuts(b)
  if b ~= nil then
    G_setDoNotFadeShortcuts(b)
  end
  return G_Options.doNotFadeShortcuts
end

--------------------------------------------------------
function G_stateGame:setNoEdgeIcons(v)
  if v ~= nil then
    G_setNoEdgeIcons(v)
  end
  return G_getNoEdgeIcons()
end

--------------------------------------------------------
function G_stateGame:setIsLeftHandUIOpen(b)
  if b ~= nil then
    G_setIsLeftHandUIOpen(b)
  end

  return G_Options.isLeftHandUIOpen
end

--------------------------------------------------------
function G_stateGame:showStatistics()

  local str = "                     Pointless Statistics\n\n"
  str = str .. string.format("  {col2}Deaths:{white}               %6d {col1}| {col2}Creatures killed:{white}     %6d   \n", playerStats.funStats.timesDied,         playerStats.funStats.creaturesKilled)
  str = str .. string.format("  {col2}Steps taken:{white}          %6d {col1}| {col2}Leagues sailed:{white}       %6d   \n", playerStats.funStats.stepsTaken,        playerStats.funStats.leaguesSailed)
  str = str .. string.format("  {col2}Days passed:{white}          %6d {col1}| {col2}Moons passed:{white}         %6d   \n", playerStats.funStats.daysInGame,        playerStats.funStats.moonsInGame)
  str = str .. string.format("  {col2}Food eaten:{white}           %6d {col1}| {col2}Potions drunk:{white}        %6d   \n", playerStats.funStats.foodEaten,         playerStats.funStats.potionsDrunk)
  str = str .. string.format("  {col2}Ruins found:{white}          %6d {col1}| {col2}Ruins plundered:{white}      %6d   \n", playerStats.funStats.ruinsFound,        playerStats.funStats.ruinsPlundered)
  str = str .. string.format("  {col2}Herbs collected:{white}      %6d {col1}| {col2}Berries collected:{white}    %6d   \n", playerStats.funStats.herbsFound,        playerStats.funStats.berriesFound)
  str = str .. string.format("  {col2}Kindling collected:{white}   %6d {col1}| {col2}Fish caught:{white}          %6d   \n", playerStats.funStats.kindlingFound,     playerStats.funStats.fishCaught)
  str = str .. string.format("  {col2}Nights slept:{white}         %6d {col1}| {col2}Rude awakenings:{white}      %6d   \n", playerStats.funStats.nightsSlept,       playerStats.funStats.rudeAwakenings)
  str = str .. string.format("  {col2}Shield blocks:{white}        %6d {col1}| {col2}Spells cast:{white}          %6d   \n", playerStats.funStats.timesBlocked,      playerStats.funStats.spellsCast)
  str = str .. string.format("  {col2}Damage taken:{white}         %6d {col1}| {col2}Damage dealt:{white}         %6d   \n", playerStats.funStats.totalDamageTaken,  playerStats.funStats.totalDamageInflicted)
  str = str .. string.format("  {col2}Sins committed:{white}       %6d {col1}| {col2}Icons offered:{white}        %6d   \n", playerStats.funStats.sinsCommitted,     playerStats.funStats.iconsOffered)
  str = str .. string.format("  {col2}Gifts used:{white}           %6d {col1}| {col2}Wolf gifts used:{white}      %6d   \n", playerStats.funStats.giftsUsed,         playerStats.funStats.wolfGiftsUsed)
  str = str .. string.format("  {col2}Witch gifts used:{white}     %6d {col1}| {col2}Harlequin gifts used:{white} %6d   \n", playerStats.funStats.witchGiftsUsed,    playerStats.funStats.harlequinGiftsUsed)
  str = str .. string.format("  {col2}Angel gifts used:{white}     %6d {col1}| {col2}Dust gifts used:{white}      %6d   \n", playerStats.funStats.angelsGiftsUsed,   playerStats.funStats.dustGiftsUsed)

  self:openAlertBox(str, nil, nil, 710, "left", G_Globals.mainMonospaceFont)
end
--------------------------------------------------------
function G_stateGame:changeOptions(index, label, data)
  if label == "Save and Quit" then
    self:showQuitOption()
  end

  if label == "Show Help" then
    self.isShowingHelp = not self.isShowingHelp
    return
  end

  if label == "Show Statistics" then
    self:showStatistics()
    return
  end

  if not G_NoSound then
    local r = self.weather:getRainFraction()
    if self.currentWorldData.dungeonType ~= nil then r = 0 end -- Don't rain in dungeons

    if self.rainSound         then self.rainSound:setVolume(        G_SoundVolume * G_Globals.rainVolume          * r) end
    if self.seaSound          then self.seaSound:setVolume(         G_SoundVolume * G_Globals.seaVolume           * self.oldSeaVolume) end
    if self.statusTurretSound then self.statusTurretSound:setVolume(G_SoundVolume * G_Globals.statusTurretVolume  * self.oldStatusTurretVolume  * G_Globals.maxStatusTurretSoundVolume) end
    if self.bellSound         then self.statusTurretSound:setVolume(G_SoundVolume * G_Globals.bellVolume          * self.oldBellVolume          * G_Globals.maxBellSoundVolume) end
  end
end

------------------------------------------------------------------------------------
function G_stateGame:setMusicVolume(v)
  if v ~= nil then
    G_Options.musicVolume = v
    G_MusicHandler.setVolume(v)
  end
 
  return G_MusicHandler.baseVolume
end

------------------------------------------------------------------------------------
function G_stateGame:setSoundVolume(v)
  if v ~= nil then
    G_Options.soundVolume = v
    G_SoundVolume = (v) 
  end

  return G_SoundVolume
end

------------------------------------------------------------------------------------
function G_stateGame:setJukeboxTrack(v)
  if v ~= nil then
    G_setJukeboxTrack(v)
    self:playMusicIfPossible()
  end
  return G_getJukeboxTrack()
end

------------------------------------------------------------------------------------
function G_stateGame:setScanlines(v)
  if v ~= nil then
    G_setCRTEmulation(v)
  end
  return G_getCRTEmulation()
end


--------------------------------------------------------
function G_stateGame:toggleIsTopMenuOpen()
  self:setIsTopMenuOpen(not self.isTopMenuOpen)
end
--------------------------------------------------------
function G_stateGame:setIsTopMenuOpen(b)
  self.isTopMenuOpen = b

  if self.isTopMenuOpen then
--    G_Options.isLeftHandUIOpen = false

    G_MouseHandler.addRegionLabel("UICategories")
    if self:getTutorials().hasSeen("escape_menu") then
      self:tutorial("escape_menu2")
    end
  else
    G_MouseHandler.removeRegionWithLabel("UICategories")
  end
end

--------------------------------------------------------
function G_stateGame:showQuitOption()
--[[  local old_time = self.timeOfLastSave
  local new_time = love.timer.getTime()
  local time_in_seconds = math.floor(new_time - old_time)

  local str = ""
  if time_in_seconds < 60 then
    str = str .. time_in_seconds .. "s"
  else
    local mins = math.floor(time_in_seconds / 60)
    local secs = time_in_seconds - (mins * 60)
    str = str .. mins .. "m " .. secs .. "s"
  end
  self.confirmBox:setActive("Return to the {col2}Title Screen{white}?\nYou will lose all progress since the last {col1}autosave{white}!\n(Time since last {col1}autosave{white}: " .. str .. ")", "Yes", "No", self.quitGame, G_stateGame, nil, 480)
]]
  self.confirmBox:setActive("儲存並返回\n{col2}標題畫面{white}?", "Yes", "No", self.quitGame, G_stateGame, nil)
end

--------------------------------------------------------
function G_stateGame:showLeaveRelicDungeonOption()
  self.confirmBox:setActive("返回地表?\n{col1}(地城將會重新配置)", "Yes", "No", self.leaveRelicDungeon, G_stateGame, nil, 300)
end

--------------------------------------------------------
function G_stateGame:updateTileScreenFromMapWithCamXYHalfWidthHalfHeight(cx, cy)
  self.tileScreenManager:copyMapToTiles(self.map, cx, cy)
end

--------------------------------------------------------
function G_stateGame:addTicksToCalendar(t)
  calendar.addTicks(t, self)
end

--------------------------------------------------------
local _colourIndices = {"default", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17", "18", "19"}
function G_stateGame:getWorldHue1Hue2Hue3AndSaturation()
  local world = self.currentWorldData
  local label = "default"
  if world.colourLabel then
    label = world.colourLabel
  end

  local col = G_Globals.colourSets[label]

  -- Randomly colour the endless dungeon
  if world.dungeonType and world.colourLabel == nil then
    local depth = self:getDungeonDepth()
    local index = (depth or 1) % #_colourIndices
    index = _colourIndices[index + 1]
    col = G_Globals.colourSets[index]
  end

  assert(col.hue1, "Need hue1")
  assert(col.hue2, "Need hue2")
  assert(col.hue3, "Need hue3")
  return col.hue1, col.hue2, col.hue3, col.saturation
end

--------------------------------------------------------
function G_stateGame:addTicksToWeather(t)
  self.weather:addTicks(t)
end

--------------------------------------------------------
function G_stateGame:getPotentialPlayerStats()
  return self.potentialAttributes
end

--------------------------------------------------------
function G_stateGame:getObjectDataWithObjectType(thing)
  return self.objectData[thing]
end

--------------------------------------------------------
function G_stateGame:isHilightedItemUseSomethingThatCouldAlterStats(hilighted_item)
  return hilighted_item.use == "weapon" or hilighted_item.use == "armour" or hilighted_item.use == "artifact"
end

--------------------------------------------------------
function G_stateGame:getRawPlayerBurdenAndMaxBurden(hilighted_item, is_leveling_up)
  local endurance = self:getPlayerCurrentAttributes().endurance

  if hilighted_item ~= nil then
    if self:isHilightedItemUseSomethingThatCouldAlterStats(hilighted_item) then
      endurance = self:getPotentialPlayerStats().endurance
    else
      hilighted_item = nil
    end
  end

  if is_leveling_up then
    endurance = self:getPotentialPlayerStats().endurance
  end

  local weight = 0
  --  for k, v in pairs(self.actorManager.player.inventory) do -- Inventory carries actual, modified object data, so don't look at the 'main' static object data
  --    local count = v.count or 1
  --    weight = weight + v.weight * count
  --  end

  -- Count weight of carried items
  local ids = {}
  for location, locationID in pairs(G_Globals.categoryToLocationIDs) do
    ids[location] = self.actorManager.player[locationID]
  end

  -- Override the one that the Alt item belongs to
  if hilighted_item ~= nil then
    ids[hilighted_item.category] = hilighted_item
        .ID -- If this is from the Buy menu, then this will actually remove the location's item from the list
  end

  if hilighted_item ~= nil and hilighted_item.ID == nil then -- If this is something the player is NOT holding, we've probably overwritten the location item. This re-adds it in a useful way
    weight = weight + hilighted_item.weight
  end

  for _, id in pairs(ids) do
    if id ~= 0 then
      local obj = self.actorManager.player:getInventoryItemWithID(id)
      if obj then
        local count = obj.count or 1
        weight = weight + obj.weight * count
      end
    end
  end

  local f = endurance / G_Globals.statSoftCap

  local max_burden = math.lerp(G_Globals.minWeightCapacity, G_Globals.maxWeightCapacity, f)

  return weight, max_burden
end

----------------------------
function G_stateGame:isPlayerCarrying(object_type)
  return self.actorManager.player:findInventoryObjectWithName(object_type)
end

----------------------------
function G_stateGame:isPlayerStatSufficientToUse(v)
  assert(v ~= nil, "Cannot wield or wear a null item")
  if playerStats.currentAttributes.strength < v.strReq then return false end
  if playerStats.currentAttributes.finesse < v.finReq then return false end
  if playerStats.currentAttributes.intellect < v.intReq then return false end
  if playerStats.currentAttributes.endurance < v.endReq then return false end
  if playerStats.currentAttributes.perception < v.perReq then return false end

  return true
end

------------------------------------------------------------------------------------
function G_stateGame:hasEnoughHandsToUseMessage(object)
  assert(object ~= nil, "Cannot check if a null object requires more hands to use!")

  if object.category == "shield" then
    local melee = self.actorManager.player:getMeleeWeaponData()
    if melee.hands == 2 then
      return "Cannot wield a shield at the same time as a " .. melee.name .. "!"
    end
  end

  if object.category == "melee" and object.hands > 1 then
    if self.actorManager.player:getShieldData() ~= nil then
      return "Cannot wield the " .. object.name .. " at the same time as a shield!"
    end
  end


  return nil
end

--------------------------------------------------------
function G_stateGame:getPlayerTickCostMultiplier(hilighted_item, is_leveling_up)
  local player = self.actorManager.player

  if self:isWorldOutside() and player.isSailing then return 1 end

  local weight, max_burden = self:getRawPlayerBurdenAndMaxBurden(hilighted_item, is_leveling_up)

  -- At min burden, total multiplier should be 0.5
  if weight < max_burden then
    local mult = math.lerp(0.8, 1, (weight / max_burden))
    return mult
  end

  local mult = weight / max_burden
  return mult
end

--------------------------------------------------------
function G_stateGame:getPlayerTickCostMultiplierIncludingStealth(hilighted_item, is_leveling_up)
  local player = self.actorManager.player
  if self:isWorldOutside() and player.isSailing then return 1 end


  local weight, max_burden = self:getRawPlayerBurdenAndMaxBurden(hilighted_item, is_leveling_up)

  -- At min burden, total multiplier should be 0.5
  if weight < max_burden then
    local mult = math.lerp(0.8, 1, (weight / max_burden))
    if playerStats.isSneaking then mult = mult / G_Globals.sneakSpeedModifier end
    return mult
  end

  local mult = weight / max_burden

  if playerStats.isSneaking then mult = mult / G_Globals.sneakSpeedModifier end
  return mult
end

--------------------------------------------------------
function G_stateGame:getPlayerInventory()
  return self.actorManager.player.inventory
end

--------------------------------------------------------
function G_stateGame:getPlayerSkills()
  return self.actorManager.player.skills
end

--------------------------------------------------------
function G_stateGame:wrapUICategoryIndex()
  local l = tools.getLengthOfTable(G_stateGame.UICategories)
  if self.UICategoryIndex > l then
    self.UICategoryIndex = 1
    return
  end
  if self.UICategoryIndex < 1 then
    self.UICategoryIndex = l
    return
  end
end

--------------------------------------------------------
function G_stateGame:updateAttributesAfterEquipmentAndStatusAlteration()
  local potential_item = nil
  local use_level_up_stats = false

  if self.buyPanel and self.buyPanel:isBlockingKeypresses() then
    potential_item = self.buyPanel:getObjectDataAtCursorPosition()
  elseif self.sellPanel and self.sellPanel:isBlockingKeypresses() then
    potential_item = self.sellPanel:getObjectDataAtCursorPosition()
  elseif self.inventoryPanel and self.inventoryPanel:isBlockingKeypresses() then
    potential_item = self.inventoryPanel:getObjectDataAtCursorPosition()
  end

  -- THIS OVERWRITES 'CURRENT ATTRIBUTES' WITH 'ATTRIBUTES', SO ANY *CURRENT* ATTRIBUTES CHANGED BY USING INVENTORY ITEMS WILL BE LOST!!!
  -- TO MITIGATE THIS, ENSURE BOTH CURRENT AND BASE STATS ARE CHANGED
  playerStats.currentAttributes = self:getPlayerAttributesAfterEquipmentAndStatusAlteration()

  if self.skillTree.isOpen then
    use_level_up_stats = true
    potential_item = nil
  end

  self.potentialAttributes = self:getPlayerAttributesAfterEquipmentAndStatusAlteration(potential_item, use_level_up_stats)
end

--------------------------------------------------------
-- NOTE: Does not deal with raw item ARMOUR or DAMAGE values, which are NOT part of the player's attributes!
function G_stateGame:getPlayerAttributesAfterEquipmentAndStatusAlteration(prospective_item, use_level_up_stats)
  --  local stat_copy = deepcopy(playerStats.currentAttributes)
  -- Create a copy of the player's stats UNALTERED by temporary power-ups etc.
  -- This WILL include permanent power-ups.
  local stat_copy = {}
  for k, v in pairs(playerStats.currentAttributes) do
    stat_copy[k] = playerStats[k]
  end

  for stat_name, _ in pairs(G_Globals.statNameToEquipmentBonusName) do -- Go through all the main attributes
    local s = playerStats[stat_name]

    -- Override the stat if you're looking at the Level Up screen, and want the comparison stat
    if use_level_up_stats then
      local level_up_stat, amount = self.skillTree:getLockedStatAndAmountUnderCursor()
      if stat_name == level_up_stat then
        s = s + amount
        s = math.min(s, G_Globals.maxStatValue)
      end
    end

    -- Find the stat in the player with that name
    for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
      local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
      local inv_data = nil

      -- If you've got something equipped in this slot,
      if wielded_thing_id ~= 0 then
        inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
      end

      -- Overwrite with the prospective item if this wield location is the same as the object's wield location
      if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
        inv_data = prospective_item
      end

      if inv_data ~= nil then
        local attr_name  = G_Globals.statNameToEquipmentBonusName[stat_name].name
        local bonus_type = G_Globals.statNameToEquipmentBonusName[stat_name].bonusType
        local val        = inv_data[attr_name]

        if val ~= nil and val ~= 0 then
          if bonus_type == "add" then
            s = s + val
          else
            s = s * (1 + val)
          end
        end
      end
    end
    stat_copy[stat_name] = s
  end

  -- Allow changes of the max health and energy value to filter down to the player themselves
  if prospective_item == nil then
    -- Health
    self.actorManager.player.maxHealth = stat_copy.maxHealth
    self.actorManager.player.health = math.min(stat_copy.maxHealth, self.actorManager.player.health)
    assert(self.actorManager.player.health, "Player health just set to nil!")
    assert(self.actorManager.player.maxHealth, "Player maxHealth just set to nil!")

    -- Energy
    self.actorManager.player.maxEnergy = stat_copy.maxEnergy
    self.actorManager.player.energy = math.min(stat_copy.energy, self.actorManager.player.energy)
  end

  if use_level_up_stats then
    local level_up_stat, amount = self.skillTree:getLockedStatAndAmountUnderCursor()
    if level_up_stat == "health" then
      stat_copy.maxHealth = stat_copy.maxHealth + amount
    elseif level_up_stat == "energy" then
      stat_copy.maxEnergy = stat_copy.maxEnergy + amount
    end
  end

  return stat_copy
end

--------------------------------------------------------
function G_stateGame:getTotalPlayerMeleeAttackStatsAfterEquipmentDegradation(prospective_item, get_as_DPS)
  local p, m, var = 0, 0, 0

  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    elseif location_id_name == "meleeInventoryID" then -- Give the player Fists at the very least
      inv_data = self:getObjectDataWithObjectType("fists")
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
      inv_data = prospective_item
    end

    if inv_data ~= nil then
      local frac = 1 --self:getMultiplierFromDurability(inv_data)

      local speed = 1
      if get_as_DPS and inv_data.weaponTimeCost > 0 then
        speed = inv_data.weaponTimeCost / 24
      end

      p = p + (inv_data.physicalMeleeDam * frac) / speed
      m = m + (inv_data.magicalMeleeDam * frac) / speed

      var = var + inv_data.meleeVariance
    end
  end

  return p, m, var
end

--------------------------------------------------------
function G_stateGame:getMeleeCritChance(prospective_item)
  local c = 0

  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    elseif location_id_name == "meleeInventoryID" then -- Give the player Fists at the very least
      inv_data = self:getObjectDataWithObjectType("fists")
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
      inv_data = prospective_item
    end

    if inv_data ~= nil and inv_data.category == "melee" then
      c = c + self.actorManager:getActionClass().getCritChanceWithWeapon(self.actorManager.player, inv_data)
    end
  end

  return c
end

--------------------------------------------------------
function G_stateGame:getTotalPlayerMeleeStatusEffectStatsAfterEquipmentDegradation(prospective_item)
  local rot, madness, stun, torpor, blindness, bleeding, flame, poison = 0, 0, 0, 0, 0, 0, 0, 0

  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    elseif location_id_name == "meleeInventoryID" then -- Give the player Fists at the very least
      inv_data = self:getObjectDataWithObjectType("fists")
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
      inv_data = prospective_item
    end

    if inv_data ~= nil then
      local frac = 1 --self:getMultiplierFromDurability(inv_data)
      rot        = rot + inv_data.rotMelee * frac
      madness    = madness + inv_data.madMelee * frac
      stun       = stun + inv_data.stunMelee * frac
      torpor     = torpor + inv_data.torporMelee * frac
      blindness  = blindness + inv_data.blindMelee * frac
      bleeding   = bleeding + inv_data.bleedMelee * frac
      flame      = flame + inv_data.flameMelee * frac
      poison     = poison + inv_data.poisonMelee * frac
    end
  end

  return rot, madness, stun, torpor, blindness, bleeding, flame, poison
end

--------------------------------------------------------
function G_stateGame:getMultiplierFromDurability(inv_data)
  if inv_data.maxDurability == nil or inv_data.maxDurability == 0 then return 1 end
  local frac = math.ceil(inv_data.durability / inv_data.maxDurability)
  if frac >= G_Globals.durabilityLevelPristine then return 1 end
  if frac >= G_Globals.durabilityLevelNormal then return 0.75 end
  if frac >= G_Globals.durabilityLevelDull then return 0.5 end
  return 0.25
end

--------------------------------------------------------
function G_stateGame:getTotalPlayerRangedAttackStatsAfterEquipmentDegradation(prospective_item, get_as_DPS)
  local p, m, var = 0, 0, 0

  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    -- NOTE THE SPECIAL CASE FOR WANDS: We don't want wands ADDING their stats to ranged stats, despite wands using them
    -- If we don't do this then, as an example the wand's Moonlight Damage and your Bow's Moonlight Damage will be ADDED TOGETHER!
    if prospective_item ~= nil and (G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name or prospective_item.category == "wand") then
      inv_data = prospective_item
    end

    if inv_data ~= nil then
      local frac = 1 --self:getMultiplierFromDurability(inv_data)

      local speed = 1
      if get_as_DPS and inv_data.cooldown > 0 then
        speed = inv_data.cooldown / 24
      end

      p = p + (inv_data.physicalRangedDam * frac) / speed
      m = m + (inv_data.magicalRangedDam * frac) / speed

      var = var + inv_data.rangedVariance

      -- Since a wand does not have a wearable location name, we have to check to make sure we don't add its stats for EVERY wearable location!
      if prospective_item ~= nil and prospective_item.category == "wand" then
        break
      end
    end
  end

  return p, m, var
end

--------------------------------------------------------
function G_stateGame:getRangedCritChance(prospective_item)
  local c = 0

  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    -- NOTE THE SPECIAL CASE FOR WANDS: We don't want wands ADDING their stats to ranged stats, despite wands using them
    -- If we don't do this then, as an example the wand's Moonlight Damage and your Bow's Moonlight Damage will be ADDED TOGETHER!
    if prospective_item ~= nil and (G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name or prospective_item.category == "wand") then
      inv_data = prospective_item
    end

    if inv_data ~= nil and inv_data.category == "ranged" then
      c = c + self.actorManager:getActionClass().getCritChanceWithWeapon(self.actorManager.player, inv_data)
    end
  end

  return c
end

--------------------------------------------------------
---@param prospective_item table
---@return number, number, number, number, number, number, number, number
function G_stateGame:getTotalPlayerRangedStatusEffectStatsAfterEquipmentDegradation(prospective_item)
  local rot, madness, stun, torpor, blindness, bleeding, flame, poison = 0, 0, 0, 0, 0, 0, 0, 0
  if prospective_item and prospective_item.category == "wand" then
    local inv_data = prospective_item
    if inv_data ~= nil then
      local frac = 1 --self:getMultiplierFromDurability(inv_data)
      rot        = rot        + inv_data.rotRanged * frac
      madness    = madness    + inv_data.madRanged * frac
      stun       = stun       + inv_data.stunRanged * frac
      torpor     = torpor     + inv_data.torporRanged * frac
      blindness  = blindness  + inv_data.blindRanged * frac
      bleeding   = bleeding   + inv_data.bleedRanged * frac
      flame      = flame      + inv_data.flameRanged * frac
      poison     = poison     + inv_data.poisonRanged * frac
    end
  end

  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    -- NOTE THE SPECIAL CASE FOR WANDS: We don't want wands ADDING their stats to ranged stats, despite wands using them
    -- If we don't do this then, as an example the wand's Rot and your Bow's Rot will be ADDED TOGETHER!
    if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
      inv_data = prospective_item
    end

    -- If we're attacking with a wand, don't modify the results by the melee or ranged weapon being used
    if prospective_item and prospective_item.category == "wand" and (location_id_name == "meleeInventoryID" or location_id_name == "rangedInventoryID") then
      inv_data = nil
    end

    if inv_data ~= nil then
      local frac = 1 --self:getMultiplierFromDurability(inv_data)
      rot        = rot + inv_data.rotRanged * frac
      madness    = madness + inv_data.madRanged * frac
      stun       = stun + inv_data.stunRanged * frac
      torpor     = torpor + inv_data.torporRanged * frac
      blindness  = blindness + inv_data.blindRanged * frac
      bleeding   = bleeding + inv_data.bleedRanged * frac
      flame      = flame + inv_data.flameRanged * frac
      poison     = poison + inv_data.poisonRanged * frac
    end
  end

  return rot, madness, stun, torpor, blindness, bleeding, flame, poison
end

--------------------------------------------------------
function G_stateGame:getRangedDistanceAfterEquipmentAndStatusAlteration(prospective_item, is_levelling_up)
  -- Get the base range from the weapon being wielded
  local r = 0
  local ranged_item_id = self.actorManager.player.rangedInventoryID

  if prospective_item ~= nil and prospective_item.category == "ranged" then
    r = prospective_item.range
  elseif ranged_item_id ~= 0 then
    r = self.actorManager.player:getInventoryItemWithID(ranged_item_id).range
  end

  if r == 0 and (not prospective_item or prospective_item.rangedBonus == nil or prospective_item.rangedBonus == 0) then
    return nil
  end

  -- If valid, show how any item bonuses alter the range
  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
      inv_data = prospective_item
    end

    if inv_data ~= nil and inv_data.rangeBonus > 0 then
      r = r + inv_data.rangeBonus
    end
  end

  if is_levelling_up then
    r = r + math.floor(self:getPotentialPlayerStats().perception / 10)
  else
    r = r + math.floor(playerStats.currentAttributes.perception / 10)
  end

  return r
end

--------------------------------------------------------
function G_stateGame:modifyRadiusByStealth(s)
  local player = self.actorManager.player
  if not playerStats.isSneaking then return math.max(s, 1) end
  local stealth = self:getStealthAfterEquipmentAndStatusAlteration()
  s = math.max(0, s - math.floor(stealth * 1))

  -- Can't get more stealthy that '1 space' if you're not against a wall
  if player:isActorAgainstNonTransparentCell() then
    s = math.max(0, s - 1)
  elseif player:isActorStandingInCover() then
    s = math.max(0, s - 1)
  else
    s = math.max(s, 1)
  end

  -- The 7 is a magic number representing the general max detection radius
  if player:isNextToLight() then s = math.min(s + G_Globals.detectionIncreaseWhenNextToLight, 7) end

  return s
end


--------------------------------------------------------
function G_stateGame:getStealthAfterEquipmentAndStatusAlteration(prospective_item, is_levelling_up)
  local r = 0
  -- If valid, show how any item bonuses alter the range
  for _, location_id_name in ipairs(G_Globals.wearableItemLocationsIDs) do -- Go through all the wearable locations
    local wielded_thing_id = self.actorManager.player[location_id_name] -- convert the string into an actual ID, like "meleeInventoryID" or "headInventoryID"
    local inv_data = nil

    -- If you've got something equipped in this slot,
    if wielded_thing_id ~= 0 then
      inv_data = self.actorManager.player:getInventoryItemWithID(wielded_thing_id) -- find the object at that location
    end

    -- Overwrite with the prospective item if this wield location is the same as the object's wield location
    if prospective_item ~= nil and G_Globals.categoryToLocationIDs[prospective_item.category] == location_id_name then
      inv_data = prospective_item
    end

    if inv_data ~= nil then
      r = r + inv_data.stealth
    end
  end

  if self:getPlayerStats().isSneaking then
    r = r - G_Globals.sneakVisibilityModifier
  end

  if is_levelling_up then
    r = r + math.floor(self:getPotentialPlayerStats().finesse / 10)
  else
    r = r + math.floor(playerStats.currentAttributes.finesse / 10)
  end

  return r
end

--------------------------------------------------------
function G_stateGame:getIsMoonlit()
  local wd = self.currentWorldData
  return wd.minLightDistance ~= wd.maxLightDistance
end

--------------------------------------------------------
function G_stateGame:decayInventoryItems(t)
  local add_names = {}
  local delete_ids = {}
  for k, v in pairs(self.actorManager.player.inventory) do
    local change = false
    -- Rot things that automatically rot over time by the amount defined in the table
    if v.rotPerTick ~= 0 then
      G_PreRandomFunctionName = "decayInventoryItems: amount based on time"
      local rot_scaler = 0.9
      rot_scaler = rot_scaler + (tools.random() * (1 - rot_scaler)) -- Adds a random element to the rotting
      v.durability = math.max(0, v.durability - (t * v.rotPerTick * rot_scaler))
      if v.durability <= 0 then
        v.durability = 0
        if v.rotInto ~= nil then
          change = true
        end
      end
    end

    local rot_step_1 = G_Globals.rotFraction -- This is a way to scale all probabilistic rotting without going through every object
    if v.rotStyle == "probability" then
      G_PreRandomFunctionName = "decayInventoryItems: amount based on probability"
      if tools.random() < rot_step_1 then
        G_PreRandomFunctionName = "decayInventoryItems: amount based on durability"
        if tools.random() <= v.durability * t then
          change = true
        end
      end
    end

    if change then
      if v.rotInto ~= nil then
        table.insert(add_names, v.rotInto)
      else
        table.insert(add_names, "")
      end

      table.insert(delete_ids, k)
    end
  end

  for i = 1, #delete_ids do
    local add_name = add_names[i]
    local del_id   = delete_ids[i]

    local old_name = self.actorManager.player.inventory[del_id].name
    local new_name = ""

    if add_name ~= "" then
      local added_id = self.actorManager.player:addObjectToInventory(add_name) -- Add the object this turns into
      new_name = " into " .. self.actorManager.player.inventory[added_id].name
      if self.inventoryPanel:isObjectWithIDWornOrWielded(del_id) then -- And if it was wielded, swap the thing we're planning to add
        self.inventoryPanel:equipObjectWithID(del_id) -- Toggles the current thing
        self.inventoryPanel:equipObjectWithID(added_id)
      end
    end

    local count = self.inventoryPanel:reduceInventoryItemWithID(del_id)

    self:addText(old_name .. " decayed" .. new_name .. ".")
  end
end

----------------------------
function G_stateGame.compareDistances(a, b)
  assert(a ~= nil, "Compared thing A is nil")
  assert(b ~= nil, "Compared thing B is nil")
  assert(a.distanceToPlayer ~= nil, "Distance from A is nil")
  assert(b.distanceToPlayer ~= nil, "Distance from B is nil")

  if a.distanceToPlayer < b.distanceToPlayer then return true else return false end
end

----------------------------
function G_stateGame:clearLockedTarget()
  self.lockedTarget = nil
end
----------------------------
function G_stateGame:forceNoTarget()
  playerStats.noTargetsAllowed = true
end
----------------------------
function G_stateGame:clearNoTargetAllowed()
  playerStats.noTargetsAllowed = false
end

----------------------------
function G_stateGame:cleanupPlayerTargets()
  local player = self.actorManager.player

  if self:isWorldOutside() or playerStats.noTargetsAllowed then
    player.target = nil
    player.targetDistance = 99999
    self.lockedTarget = nil
    return
  end

  if player.target == nil then
    player.targetDistance = 99999
  elseif player.target.isCorpse or player.target.isDead then
    player.target = nil
    player.targetDistance = 99999
  end

  if self.lockedTarget ~= nil then
    if not self:isValidTarget(self.lockedTarget) then
      self:clearLockedTarget()
    else
      player:setTarget(self.lockedTarget)
      return
    end
  end

  if self:isWorldOutside() then
    return
  end

  local found_enemy  = self:updatePlayerTargetToNearestEnemy()

  -- No enemy found, so find a friend. Alter the range based on the situation you are in.
  if (not found_enemy or (player.target.faction == "none" and player.target.actorData.meleeWeapon == nil)) and not self.lockedTarget then
    local range = 0
    if self.currentWorldData.isTown or not self:isEnemyPresent() or (player.target and player.target.faction == "none") then range = 1 end

    _  = self:updatePlayerTargetToNearestFriendInRange(range)
  end
end

----------------------------
function G_stateGame:getPlayerCombatRange()
  local range = 1
  if self.actorManager.player.rangedInventoryID ~= 0 then
    range = self.actorManager.player:getFinalPlayerRange()
    if range == nil then range = 0 end
  end

  return math.max(1, range)
end

----------------------------
function G_stateGame:isValidTarget(v)
  local player = self.actorManager.player
  -- Fudge here for the player so he can remove mines
  if not v.isPlayer and not v.isAway and not v.isDead and not v.isCorpse and v.fallingTime == 0 and v:getIsVisibleToPlayer() then
    if player:isThingPlayerTargetableEnemy(v) then return true end
    if player:isThingPlayerTargetableFriend(v) then return true end
    if player:isThingPlayerTargetableNeutral(v) then return true end
  end
  return false
end

----------------------------
function G_stateGame:updatePlayerTargetToNearestEnemy()
  local player = self.actorManager.player
  local min_dist = 99999999
  local r = false
  for _, v in ipairs(player.subChunkNeighbours) do -- Updating player target
    if not v.isPlayer and v.isCreature and not v.isAway and not v.isDead and not v.isCorpse and v.fallingTime == 0 and v:getIsVisibleToPlayer() and self.actorManager.player:isThingPlayerTargetableEnemy(v) and v.distanceToPlayer <= min_dist then
      self.actorManager.player:setTarget(v)
      min_dist = v.distanceToPlayer
      r = true
    end
  end
  return r
end
----------------------------
function G_stateGame:updatePlayerTargetToNearestFriendInRange(min_dist)
  assert(min_dist, "requires a range")
  local player = self.actorManager.player
  min_dist = min_dist or 99999999
  local r = false
  for _, v in ipairs(player.subChunkNeighbours) do -- Updating player target
    if not v.isPlayer and v.isCreature and not v.isAway and not v.isDead and not v.isCorpse and v.fallingTime == 0 and v:getIsVisibleToPlayer() and self.actorManager.player:isThingPlayerTargetableFriend(v) and v.distanceToPlayer <= min_dist then
      self.actorManager.player:setTarget(v)
      min_dist = v.distanceToPlayer
      r = true
    end
  end
  return r
end

----------------------------
function G_stateGame:targetThingAtWorldXY(x, y, allowing_reclick)
  self:clearNoTargetAllowed()

  local v = self.actorManager:getCreatureAtWorldXY(x, y)

  if v == nil then self:clearLockedTarget() return end
  if v.isPlayer then self:clearLockedTarget() return end

  if v == self.lockedTarget and not allowing_reclick then return end
  if v and not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0
  and self.actorManager.player:isThingTargetableByPlayer(v) then
    self.actorManager.player:setTarget(v)
    if self.actorManager.player.target ~= nil then
      self.lockedTarget = self.actorManager.player.target
    end

    if self.lockedTarget and self.lockedTarget.gender and self.lockedTarget.uniqueName then LogInfo("Locked Target: " ..
      self.lockedTarget.uniqueName .. ": Presentation: " .. self.lockedTarget.gender)
    end

    G_playSound("change_target")
  else
    -- Let players know the one condition they can alter to make the untargetable thing targetable
    local player = self.actorManager.player
    if player:getOrthogonalDistanceToActor(v) >= G_Globals.maxTargetDistance then
      self:addRisingTextToActorWithID(v.ID, "Too far!", G_Globals.missColour)
      G_playSFXRSound("error")
      return true
    end
    return false
  end

  -- Don't re-target things when you are clicking on them and they are one space away. You probably wanna hit them instead!
  if not self.actorManager.player:isFriend(v) then
    local diff = self.actorManager.player.position - v.position
    if (math.abs(diff.x) + math.abs(diff.y)) == 1 then return false end
  end

  return true
end
----------------------------
function G_stateGame:focusOnNextTarget()
  self:clearNoTargetAllowed()
  if self:isWorldOutside() then
    self.actorManager.player:clearTarget()
    self.lockedTarget = nil
    return
  end

  if self.speechArea.isOpen then return end
  local all_actors = {}
  for _, v in ipairs(self.actorManager.player.subChunkNeighbours) do -- Used to update player target to nearest friend
    if not v.isPlayer then
      if not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0 then
        if self.actorManager.player:isThingTargetableByPlayer(v) then
          table.insert(all_actors, v)
        end
      end
    end
  end

  --  print("Turn:" .. gGameTurn)
  --  print("Number of valid actors: " ..#all_actors)
  assert(G_stateGame.compareDistances ~= nil, "Compare function is actually nil!")

  if #all_actors == 0 then
    self.actorManager.player:clearTarget()
    self.lockedTarget = nil
    return
  end

  all_actors = lume.sort(all_actors, G_stateGame.compareDistances)

  local current_index = 1
  if self.actorManager.player.target ~= nil then
    for i, v in ipairs(all_actors) do
      if v.ID == self.actorManager.player.target.ID then -- This is our current target
        current_index = i
        current_index = tools.inc(current_index)
        if current_index > #all_actors then
          --current_index = 1

          self:clearLockedTarget()
          self:forceNoTarget()
          self.actorManager.player.target = nil
          return
        end
        break
      end
    end
  end

  self.actorManager.player:setTarget(all_actors[current_index])
  if self.actorManager.player.target ~= nil then
    self.lockedTarget = self.actorManager.player.target
  end

  if self.lockedTarget and self.lockedTarget.gender and self.lockedTarget.uniqueName then LogInfo("Locked Target: " .. self.lockedTarget.uniqueName .. ": Presentation: " .. self.lockedTarget.gender) end
end

--------------------------------------------------------
function G_stateGame:forceNextTarget(t)
  if self.speechArea.isOpen then return end

  if t == nil then
    self.actorManager.player:clearTarget()
    self.lockedTarget = nil
    return
  end

  self.actorManager.player:setTarget(t)
  if self.actorManager.player.target ~= nil then
    self.lockedTarget = self.actorManager.player.target
  end

--  if self.lockedTarget and self.lockedTarget.gender then print("Locked Target: " .. self.lockedTarget.uniqueName .. ": Presentation: " .. self.lockedTarget.gender) end
end

--------------------------------------------------------
function G_stateGame:getLocationEntranceAndFineUnderPlayer()
  if not self:isWorldOutside() then return nil end
  local player       = self.actorManager.player
  local is_entrance  = false
  local trigger_dict = self.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(self.currentWorldName,
          player.position.x, player.position.y)
  local town         = nil
  local fine         = 0

  for k, v in pairs(trigger_dict) do
    local data = worldData.getWorldDataWithName(v.action)
    if data then
      if data.isTown then
        town = data.name
        if data.hasLaw then
          fine = self.villageSim:getFine(town)
        end
      end
      town = v.action
      is_entrance = true
      break
    end
  end

  return town, is_entrance, fine
end

--------------------------------------------------------
function G_stateGame:isArenaLevel(name)
  return name == "dungeon6-01"
      or name == "dungeon6-02"
      or name == "dungeon6-03"
      or name == "dungeon6-04"
      or name == "dungeon6-05"
      or name == "dungeon6-06"
end

--------------------------------------------------------
function G_stateGame:areEnemiesNearby()
  for _, v in ipairs(self.actorManager.actorArray) do
    if not v.isCorpse and not v.isAway and v.faction == "enemy" then
      if v.actorData.isBoss then return true end

      if v.distanceToPlayer ~= nil and v.distanceToPlayer < 10 then return true end
    end
  end
  return false
end
--------------------------------------------------------
function G_stateGame:isZoomTriggerAtWorldXY(x, y)
  return self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "playerStart") ~= nil
end


--------------------------------------------------------
function G_stateGame:performDefaultEnterAction(ignore_actors)
  local player = self.actorManager.player
  local t = player.target

  if self.isTargetingLocation then
    self:stopTargetingLocation()
    return true
  elseif self.isTargetingDirection then
    self:stopTargetingDirection()
    return true
  end

  -- Attempting to enter a Town with a fine
  local major_location, is_location_entrance, fine = self:getLocationEntranceAndFineUnderPlayer()
  if t == nil and fine and fine > 0 then
    self:openPayFineInOverworld(major_location, fine)
    return true
  end

  if major_location then
    self:parkShip()
  end

  -- Attempting to enter somewhere in the overworld, or a dungeon with an entrance in another map
  if (t == nil or t.faction ~= "player") and (is_location_entrance or self:isWorldOutside()) then
    -- Deal with locked entrances
    if self:checkLockedEntrances() then
      return true
    end
    -- End: deal with locked entrances

    -- Check if we're entering a one-way dungeon, and warn players if we are
    local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "playerStart")
    if trigger then
      local wd = worldData.getWorldDataWithName(trigger.data)
      if wd and wd.canReturn == false then
        if wd.isFinalBoss then
          self.confirmBox:setActive(G_Globals.tetherBossText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, trigger.data, 450)
        elseif trigger.data == "dungeon6-01" then
          if self:getSuccessfulRunCountForDungeonWithRootName("dungeon6") > 0 then
            self:openAlertBox(G_Globals.tetherDungeonDone, nil, nil, 300)
          else
            self.confirmBox:setActive(G_Globals.tetherDungeonText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, trigger.data, 450)
          end
        elseif self:isArenaLevel(trigger.data) then
          self.confirmBox:setActive(G_Globals.arenaText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, trigger.data, 480)
        elseif self:isRelicDungeon(wd) then
          self.confirmBox:setActive(G_Globals.relicDungeonText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, trigger.data, 450)
        else self:isRoguelikeDungeon(wd)
          local text = G_Globals.miniDungeonText
          if wd.is100LevelDungeon then text = G_Globals.endlessDungeonText end
          self.confirmBox:setActive(text, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, trigger.data, 450)
        end
        return true
      end
    end

    -- Nothing complicated about this dungeon. Just enter it!
    self.zoomX = player.position.x
    self.zoomY = player.position.y
    self:zoomIn()
    return true
  end

  -- Teleport DIRECTLY to another henge
  local wd = worldData.getWorldDataWithName(self.currentWorldName)
  if wd and wd.isHenge then
    local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "warp")

    if player.position.x == x and player.position.y == y then
      local next_level_name = henges.getNextTeleportNameFromCurrentTeleportAndDirection(self.currentWorldName, playerStats.lastMoveDirection) -- playerStats.lastOverworldDirection)

      if next_level_name then
        if G_MustVisitHengeToWarpThere and not playerStats.seenLocations[next_level_name] then
          G_playSFXRSound("error")
          self:addRisingTextToActorWithID(self.actorManager.player.ID, "?", colourList[WHITE], nil, nil, nil, nil)
          self:addText("A glow rises and fades. You see an image of another location, but you do not recognise it.")
          return true
        end

        local x2, y2 = self.triggerData:findTriggerXYOnLevelWithAction(gOverworldName, next_level_name)
        assert("No teleport trigger found for: " .. next_level_name)
        self:addText("You feel a wrenching sensation as the Wyrd takes you.")
        self:zoomOut()
        self.actorManager.player:forceToXY(x2, y2)
        self:startWhiteFlash()
        --        self:fnTeleport()
        G_playSFXRSound("teleport")
        self:saveGame() -- When teleporting across the world
        return true
      else
        self:addRisingTextToActorWithID(self.actorManager.player.ID, "?", colourList[WHITE])
        self:addText("You see nothing but darkness. Perhaps you are using the henge incorrectly?")
        G_playSFXRSound("error")
        return true
      end
      return false
    end
  end

  local root_under_player = self.map:getRootAtWorldXYZeroIndexed(player.position.x, player.position.y)
  local read              = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "read")
  local search            = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "search")
  local sleep             = root_under_player == "bed" or root_under_player == "bedroll"
  local throne            = root_under_player == "throne"
  -- Allow reading of text written underfoot, or even hidden in items
  if throne then
    if self:hasKilledGods() then
      self:startGoodEndingSequence()
      return true
    elseif self.speechArea:isPropertyNonZero("gotAllRelics") then
      self:startBadEndingSequence()
      return true
    else
      self:openAlertBox("Something about sitting here makes you deeply uncomfortable", nil, nil, 420)
      return true
    end
  end

  if read then
    self:readItem(read.data)
    return true
  end

  if search then
    self:collectPickupAtXY(player.position.x, player.position.y, search.data)
    self.triggerData:deleteTriggerOnLevelWithID(tonumber(search.ID))
    return true
  end

  -- Used for camping/beds
  if sleep then
    local is_player_bed = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "player_bed")
    local is_inn_bed    = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "inn_bed")

    if self.actorManager:getTotalGrievances() > 0 then
      self:openAlertBox("You cannot sleep while \nsomeone has a {col1}grievance{white} with you!\nPay them off or leave via the exit!", nil, nil, 420)
      return true
    elseif self:isPlayerCriminal() then
      self:openAlertBox("You cannot sleep while \n{col1}wanted by the guards{white}!\nPay your fine or leave via the exit!", nil, nil, 420)
      return true
    else
      local enemies = self.actorManager.player:getAllAggressors()
      if enemies and #enemies > 0 then
        self:openAlertBox("You cannot sleep while \n{col1}enemies are nearby{white}!", nil, nil, 420)
        return true
      end
    end

    if is_player_bed then
      self:startSleepingInBed()
      return true
    elseif is_inn_bed then
      local price    = self.economy:getNonObjectActualPrice(G_Globals.innCost)
      local currency = "Guineas"
      if price <= 1 then currency = "Guinea" end

      if self:canAfford(price) then
        self.multiChoiceBox:setActive("Rest", "A bed and a meal will cost you " .. price .. " " .. currency .. ".", { "Pay", "Sleep sneakily (no food)" }, G_stateGame.startSleepingInBed, self, true)
        return true
      else
        self.multiChoiceBox:setActive("Eat and Rest", "You cannot afford " .. price .. " " .. currency .. "\nfor a bed and a meal.", { "Sleep sneakily (no food)" }, G_stateGame.startSleepingInBed, self, true)
        return true
      end
    else
      if not self.currentWorldData.isTown then
        self.multiChoiceBox:setActive("Rest", "This is someone's bed!\nIt's very risky here!", { "Sleep sneakily" }, G_stateGame.startSleepingInBed, self, true)
      else
        self.multiChoiceBox:setActive("Rest", "This is someone's bed!\nYou risk commiting a crime!", { "Sleep sneakily (no food)" }, G_stateGame.startSleepingInBed, self, true)
      end
      return true
    end
  end

  -- Attempt to leave a zoomed in location
  if self:canForceZoomOut() and (not t or t.faction ~= "player") then
    if self:isPlayerCriminal() then
      self:openAlertBox("You cannot use this ability while \n{col1}wanted by the guards{white}!\nPay your fine or leave via the exit!", nil, nil, 420)
      return true
    elseif self.actorManager:getTotalGrievances() > 0 then
      self:openAlertBox("You cannot use this ability while \nsomeone has a {col1}grievance{white} with you!\nPay them off or leave via the exit!", nil, nil, 420)
      return true
    end

    self.confirmBox:setActive("Leave this area?", "Leave", "Cancel", self.zoomOut, G_stateGame, nil, 250)
    return true
  end

  -- Interact with one of the many interactable tiles
  local used_click = false
  local teleport   = self.actorManager.player:getCurrentTileRoot() == "teleport"
  local warp       = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "warp") and (root_under_player == "warpOn" or root_under_player == "warpOff")
  local shallower  = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "fnUp") or root_under_player == "stairsUp"
  local deeper     = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "fnDown") or root_under_player == "stairsDown" or root_under_player == "floorDoor"

  if self.currentWorldData.isTower then
    shallower    = root_under_player == "stairsDown"
    deeper       = root_under_player == "stairsUp"
  end

  local unlocked          = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "unlocked") ~= nil

  -- Up and Down will usually contain a table with the fnUp/fnDown trigger
  -- If neither exists, then it'll just contain a bool and need more info
  local deeper_trigger    = nil
  local shallower_trigger = nil
  local player_start = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "playerStart")
  if deeper then
    deeper_trigger = player_start
  elseif shallower then
    shallower_trigger = player_start
  end

  -- Go shallower into a dungeon... perhaps even leaving
  if shallower_trigger then
    if self:checkLockedEntrances() then return false end

    used_click = true
    if self.currentWorldData.canReturn == false and not unlocked then
      -- Text describing the direction of flow
      local exit = "top"
      local direction = "up"

      -- Fudge the exit text for towers
      if self.currentWorldData.isTower then
        exit = "bottom";
        direction = "down"
      end

      local key = self.actorManager.player:findInventoryObjectWithName("key_master")
      if not key then
        local dungeon_root_name = self:getDungeonRootNameFromFilename(self.currentWorldName)
        if dungeon_root_name == "dungeon6" then
          self:openAlertBox("There is no way back.", nil, nil, 300)
        else
          self:openAlertBox("The door at the " .. exit .. " of the staircase is locked.\nYou will have to find the {col1}Master Key{white}.", nil, nil, 450)
        end
        return true
      else
        local next_world = worldData.getWorldDataWithName(shallower_trigger.data)
        if next_world and not next_world.dungeonType then
          self:openAlertBox("You insert the {col1}Master Key{white} into the door at the " .. exit .. " of the stairs. The key turns to dust as the door opens to the outside world.", nil, nil, 450)
          self.inventoryPanel:removeInventoryItemWithID(key.ID)
          G_playSound("old-castle-door-open")
          self:leaveRelicDungeon()
          return true
        else
          self.triggerData:addToLevel(self.currentWorldName, player.position.x, player.position.y, 1, "unlocked")
          self:openAlertBox("You insert the {col1}Master Key{white} into the door at the " .. exit .. " of the stairs. It turns, allowing you to continue " .. direction .. ".", nil, nil, 450)
          G_playSound("old-castle-door-open")
          self:changeDungeonLevelShallower(shallower_trigger.data)
          return true
        end
      end
    else
      self:changeDungeonLevelShallower(shallower_trigger.data)
      return true
    end
    return
  end

  -- Go deeper into the dungeon
  if deeper_trigger then
    if self:checkLockedEntrances() then
      return false
    end

    used_click = true
    if deeper_trigger.data then
      local next_world = worldData.getWorldDataWithName(deeper_trigger.data)
      if next_world then
        local have_key = self.actorManager.player:findInventoryObjectWithName("key_master")
        if next_world.isFinalBoss then
          self.confirmBox:setActive(G_Globals.tetherBossText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, deeper_trigger.data, 450)
          return true
        elseif next_world.dungeonType and have_key then
          self:changeDungeonLevelDeeper(deeper_trigger.data)
        elseif self:isArenaLevel(deeper_trigger.data) then
          self.confirmBox:setActive(G_Globals.arenaText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, deeper_trigger.data, 450)
          return true
        elseif next_world.dungeonType == "fixed" and next_world.isBossLevel and not have_key then
          local text = G_Globals.bossText
          if self.currentWorldData.is100LevelDungeon then text = G_Globals.endlessBossText end
          if next_world.isFinalBoss then text = G_Globals.tetherBossText end
          self.confirmBox:setActive(text, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, deeper_trigger.data, 400)
          return true
        else
          if next_world.canReturn == false then
            if self.currentWorldData.dungeonType == nil then
              if self:isRelicDungeon(next_world) then
                self.confirmBox:setActive(G_Globals.relicDungeonText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, deeper_trigger.data, 450)
                return true
              elseif self.currentWorldData.dungeonType == nil and self:isRoguelikeDungeon(next_world) then
                self.confirmBox:setActive(G_Globals.miniDungeonText, "Yes!", "Maybe later", self.changeDungeonLevelDeeper, G_stateGame, deeper_trigger.data, 450)
                return true
              end
            end
          end

          self:changeDungeonLevelDeeper(deeper_trigger.data)
          return true
        end
        return false
      end
    end
  end

  -- Warp out of a dungeon
  if warp then
    if warp and root_under_player == "warpOff" then
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Not active!", colourList[WHITE])
      self:addText("The warp seems to be inactive.")
      return true
    end
    used_click = true
    if playerStats.isTestingBoss then
      self:openAlertBox("Thanks for testing this boss! Please use the Top Menu to quit this dungeon, delete your save and try another!", G_stateGame.resetGame, self, 450)
      return true
    end
    self:showLeaveRelicDungeonOption()
  elseif teleport then
    used_click = true
    self:fnTeleport()
    return true
  elseif t == nil then -- You're yelling!
  end

  if t and not used_click and not ignore_actors then
    self:interactWithActor(t)
    return true
  end

  return false
end
-------------------------------------------------------------------------------
function G_stateGame:pickLockAtWorldXY(actor, x, y, weapon_data)
  local map = self.map
  local dmx, dmy =  map:convertWorldXYToMapXYZeroIndexed(x, y)

  local cell = map:getRootAtMapXYZeroIndexed(dmx, dmy)
  local unlock_mechanism = self:getObjectDataWithObjectType(weapon_data.objectType).shortName
  if weapon_data.category == "wand" then
    unlock_mechanism = "Orb of " .. unlock_mechanism
  end
  unlock_mechanism = "{col1}" .. unlock_mechanism .. "{white}"

  if cell == "doorLocked2" or self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "unpickable") then
    return false, "This door requires a special key and cannot be unlocked with the " .. unlock_mechanism .. ".", "Cannot unlock!"
  end

  if actor.isPlayer then
    if cell == "doorLocked" or cell == "gateLocked" then
      if weapon_data.category == "wand" or self:isLockpickAttemptSuccessful() then -- Orbs always work
        local replacement_cell = CCellData.cellChange[cell]

        map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, replacement_cell) -- Unlock the door
        local cell2 = map:getCellXYZeroIndexed(dmx, dmy)
        cell2.doorAndGateOpenTime = 0
        self:recordUnlockedData({location = self.currentWorldName, x = dmx, y = dmy})
        return true, "The " .. unlock_mechanism .. " unlocks the door!", "Unlocked!"
      else
        return false, "Your {col1}Lockpick{white} breaks!", "Lockpick breaks!"
      end
    elseif map:getRootAtMapXYZeroIndexed(dmx, dmy) == "chestLocked" then
      if weapon_data.category == "wand" or self:isLockpickAttemptSuccessful() then
        map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, "chestClosed") -- Unlock the door
        self:recordUnlockedData({location = self.currentWorldName, x = dmx, y = dmy})
        return true, "The " .. unlock_mechanism .. " unlocks the chest!", "Unlocked!"
      else
        return false, "The {col1}Lockpick{white} breaks!", "Lockpick breaks!"
      end
    else
      return nil, "You cannot use " .. unlock_mechanism .. " to unlock this!", "Unpickable!"
    end
  end
end

-------------------------------------------------------------------------------
function G_stateGame:interactWithActor(t)
  local player = self.actorManager.player
  if player.isMad and player:isFriend(t) and not t.isShip then
    self:rant()
  elseif t.grievance > 0 then
    self:openPayGrievance(t)
  elseif t.actorType == "guard" and t:getFine() > 0 then
    self:openPayFine(t)
    --        self:addText(name .. " does not respond to your shout.")
  elseif t.wasPrisoner then
    if t.isFollowingPlayer then
      self:openFollowerScreen(t)
    elseif t:isEnemyOrNeutral(player) then
      if t.isMad then
        self:openAlertBox("This person is too {col2}insane{white} to interact!", nil, nil, 200)
      else
        self:openCalmFollower(t)
        t:say("You hurt me!")
        self:animalCrossingSpeech("You hurt me!", t.gender == "male", t.ID)
      end
    else
      self:openNonFollowerScreen(t)
    end
  elseif t.isPrisoner then
    t:say("Please release me!")
    self:animalCrossingSpeech("Please release me!", t.gender == "male", t.ID)
  elseif t.actorType == "mercenary" then
    if t.isFollowingPlayer then
      self:openMercenaryScreen(t)
    elseif t:isEnemyOrNeutral(player) then
      if t.isMad then
        self:openAlertBox("This person is too {col2}insane{white} to interact!", nil, nil, 200)
      else
        self:openCalmMercenary(t)
        t:say("You hurt me!")
        self:animalCrossingSpeech("You hurt me!", t.gender == "male", t.ID)
      end
    else
      self:attemptToPayForMercenary()
    end
  elseif t.actorType == "minor_construct_ally" then
    if t.isFollowingPlayer then
      local f = tools.fractionToPercentage(t.health / t.actorData.health)
      if f >= 100 or not self:isDedicatedToGod("lordsOfDust") then
        self:openAlertBox("The construct is at " ..  f .. "% health", nil, nil, 320)
      else
        self:openConstructScreen(t)
      end
    else
      self:addText("(No response)")
    end
  elseif t.faction == "player" and t:isOtherActorAThreat(player) then
    if t:isLivestock() then
      t:giveLivestockFleeResponse()
      return
    elseif t.isMad then
      t:say(tools.getRandomMemberUsingNormalRandom(G_Globals.traderMadTextArray), nil, colourList[YELLOW])
    else
      t:say(tools.getRandomMemberUsingNormalRandom(G_Globals.traderHateTextArray), nil, colourList[RED])
    end
    return
  elseif t:isEnemyOrNeutral(player) then
    if t.villageSim then
      if t:isLivestock() then
        t:giveLivestockFleeResponse()
        return
      elseif t.isMad and t.villageSim then
        t:sayWithoutQuotes("(Gibber gibber)")
        return
      else
        t:say(tools.getRandomMemberUsingNormalRandom(G_Globals.traderHateTextArray), nil, colourList[RED])
        self:addText("This person views you as a {col1}threat{white}.")
        return
      end
      self:addRisingTextToActorWithID(t.ID, "?", colourList[RED])
      G_playSFXRSound("error")
      self:addText("(No response)")
    end
  -- If a FRIEND faction
  else
    if t and not t:canSeeActor(self.actorManager.player) then
      self:addRisingTextToActorWithID(t.ID, "Cannot see you!", colourList[WHITE])
      G_playSFXRSound("error")
    elseif self.currentWorldData.isOverworld then
      if t.groupAttackingMe then
        self:addRisingTextToActorWithID(t.ID, "(Busy!)", colourList[WHITE])
      end
      -- If NOT overworld
    elseif t.actorType == "mercenary" then
      if t.isFollowingPlayer then
        self:openMercenaryScreen(t)
        self:animalCrossingSpeech("What's up?", t.gender == "male", t.ID)
      else
        self:attemptToPayForMercenary()
        self:animalCrossingSpeech("What's up?", t.gender == "male", t.ID)
      end
    elseif t.actorType == "guard" and not self.currentWorldData.isTown then
      self:addRisingTextToActorWithID(t.ID, "(On Duty!)", colourList[WHITE])
    elseif t:threatExistsInDictionary() or (t.target and t:isEnemy(t.target))then
      if t.villageSim then
        if t.isPrisoner then -- Just ignore anything with prisoner status
          t:say("Help!")
          return
        end
        self:addRisingTextToActorWithID(t.ID, "(Busy!)", colourList[WHITE])
      end
    elseif t.role ~= nil and t.role ~= "archon" then
 --     local name = t:getCapitalisedDisplayName()
      if t.role == "barman" then
        self:openBarmanScreen(t)
        self:animalCrossingSpeech("What's going on?", t.gender == "male", t.ID)
      else
        self:openBuySell(t.role)
        self:animalCrossingSpeech("What may I do for you?", t.gender == "male", t.ID)
      end
    else
      if t.actorType == "guard" then
        if self.currentWorldData.isTown then
          self:openGuardScreen(t)
        else
          self:addRisingTextToActorWithID(t.ID, "(On Duty!)", colourList[WHITE])
        end
      elseif t.actorType == "mercenary" then
        if t.isFollowingPlayer then
          self:openMercenaryScreen(t)
        else
          self:attemptToPayForMercenary()
        end
      elseif t.villageName then
        -- Switch off the virtual keyboard if the player uses a key to interact
        if G_Keyboard.isKeyPressed("return") or G_Keyboard.isKeyPressed("enter") or G_Keyboard.isKeyPressed(G_Globals.keyEnter) then
          G_setAlwaysShowKeyboard(false)
        end

        self:speakTo(t)
        G_playSound("button_click_120_percent")
      elseif t then
        local chats = {}

        chats["spectral_wolf_summon"] = {near = {you = '<Pat pat>',   them = '"Wuf!"'},             far = {you = '"Hey pup!"',    them = '"Arooo!"'}}
        chats["reaper"]               = {near = {you = '',            them = '"Heeee!"'},           far = {you = '',              them = '"Heeee!"'}}
        chats["angel"]                = {near = {you = '<bows head>', them = '<touches head>'},     far = {you = '<bows head>',   them = '"Child..."'}}
        chats["moonglow"]             = {near = {you = '<prod prod>', them = '<fizzes>'},           far = {you = '<stares>',      them = '<fizzes>'}}

        local response = nil
        local chat = chats[t.actorType]
        if chat then
          response = chat.near

          if player:getDistanceToActor(t) > 1 then
            response = chat.far
          end
        end

        if response then
          if response.you then
            player:sayWithoutQuotes(response.you)
          end

          if response.them then
            t:sayWithoutQuotes(response.them)
          end
        end
      end
    end
  end
end

------------------------------------------
function G_stateGame:warpToMainCity()
  local player = self.actorManager.player
  local next_level_name = "Moon-upon-Thoss"
  local x2, y2 = self.triggerData:findTriggerXYOnLevelWithAction(gOverworldName, next_level_name)
  self:addText("You feel a wrenching sensation as the Wyrd takes you.")
  player:forceToXY(x2, y2)
  self.actorManager:forceBoundsCheck()
  self:startWhiteFlash()
  G_playSFXRSound("teleport")
  self.particleManager:addParticleEffect("sparkle_circle", player.position, 0, player)
  return
end

--------------------------------------------------------
function G_stateGame:checkLockedEntrances()
  local player = self.actorManager.player
  local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y, "lock")
  if trigger then
    if trigger.data then
      local object = player:getInventoryItemWithObjectType(trigger.data)
      if object then
        self:openAlertBox("The door unlocks in the presence of the {col1}" .. object.name .. "{white}!", nil, nil, 320)
        G_playSFXRSound("unlock")
        self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
        self:recordUnlockedData({ location = self.currentWorldName, key = trigger.data })
        return true
      elseif self.speechArea.properties[trigger.data] then
        self:openAlertBox("The door unlocks!", nil, nil, 320)
        G_playSFXRSound("unlock")
        self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
        self:recordUnlockedData({ location = self.currentWorldName, key = trigger.data })
        return true
      else
        self:openAlertBox("The door remains unpassable.\nYou have no means to open it.", nil, nil, 320)
        return true
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:getIsAmberAtPlayerPosition()
  return self.actorManager.player:getIsInAmber()
end

--------------------------------------------------------
function G_stateGame:getScrapsNeededToRepairItems()
  return G_Globals.scrapsNeededToRepair - (playerStats.currentAttributes.intellect / 5), G_Globals.scrapsNeededToRepair
end

--------------------------------------------------------
function G_stateGame:useItemWithInventoryIndex(id)
  local item_data = self.actorManager.player.inventory[id]

  if item_data.reqID and not self:isObjectDataIdentified(item_data) then
    self:openAlertBox("You need to use a {col1}Rosetta{white} to divine this item's use!", nil, nil, 300)
    G_playSFXRSound("error")
    return
  end

  -- The Lords of Dust have a variety of ways to interact with technology that other devotees do not
  if item_data.maxDurability and item_data.durability == 0 then
    if self:isDedicatedToGod("lordsOfDust") and (item_data.category == "tool" or item_data.category == "wand") then
      local scrap_count = self.inventoryPanel:getObjectCountFromObjectType("ancient_scraps")
      local needed, raw = self:getScrapsNeededToRepairItems()
      local reduction = raw - needed
      if scrap_count >= needed then
        self.confirmBox:setActive("The " .. item_data.name .. " is out of charges.\nRepair it with {col1}" .. needed .. " Scraps of Ancient Metal{white}?\n(Cost reduced by {col1}" .. reduction .. " {white} due to {col1}Dust Devotion{white})", "Yes", "No", self.repairObjectWithID, self, item_data.ID, 440)
      else
        self.confirmBox:setActive("You need {col1}" .. needed .. " Scraps of Ancient Metal{white} to repair the {col1}" .. item_data.name .. "{white}.\n(Cost reduced by {col1}" .. reduction .. " {white} due to {col1}Dust Devotion{white})\nYou have {col1}" .. scrap_count .. "{white}.\nDiscard the item?", "Yes", "No", self.discardObjectWithID, self, item_data.ID, 440)
        G_playSFXRSound("error")
      end

      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Empty!", colourList[WHITE])
      return
    end

    if item_data.category == "tool" or item_data.category == "wand" then
      self.confirmBox:setActive("The {col1}" .. item_data.name .. "{white} is out of charges, and as you do not follow the {col1}Lords of Dust{white}, you cannot repair it.\nDiscard it?", "Yes", "No",
          self.discardObjectWithID, self, item_data.ID, 450)
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Empty!", colourList[WHITE])
    else
      self.confirmBox:setActive("The {col1}" .. item_data.name .. "{white} is broken.\nDiscard it?", "Yes", "No",
          self.discardObjectWithID, self, item_data.ID, 440)
      self:addRisingTextToActorWithID(self.actorManager.player.ID, "Broken!", colourList[WHITE])
    end
    G_playSFXRSound("error")
    return
  end

  local action_data = nil

  if item_data.category == "tool" or item_data.category == "wand" or item_data.category == "medicine" or item_data.category == "oil" then
    action_data = self.actorManager.actionClass:getActionDataWithName(item_data.useFX1)
  end

  self.inventoryPanel:cleanupInventoryPanelShortcutsBeforeUsingItemWithID(id)

  G_playSound("button_click_120_percent")

  if action_data and action_data.targetingType == "location" then
    self.pendingActionData = { id = item_data.useFX1, distance = action_data.distance or 1,
        radius = action_data.radius or 0, name = action_data.name, noPrediction = action_data.noPrediction,
        object = item_data, creatureBlocksTarget = action_data.creatureBlocksTarget,
        playerDoesNotBlockTarget = action_data.playerDoesNotBlockTarget, showArc = action_data.showArc,
        showLine = action_data.showLine, anyFloorTile = action_data.anyFloorTile, passThroughWater = action_data.passThroughWater }
    self:startTargetingLocation(self.pendingActionData.distance)
  elseif action_data and action_data.targetingType == "direction" then
    self.pendingActionData = { id = item_data.useFX1, distance = action_data.distance or 1,
        isBlockedByWalls = action_data.isBlockedByWalls, name = action_data.name, object = item_data,
        passThroughLockedDoors = action_data.passThroughLockedDoors,
        passThroughCreatures = action_data.passThroughCreatures,
        anyFloorTile = action_data.anyFloorTile, passThroughWater = action_data.passThroughWater }
    self:startTargetingDirection()
  else
    self.actorManager:performActionWithActor("use", self.actorManager.player, id)
  end

  self:setIsInventoryPanelOpen(false)
end

--------------------------------------------------------
function G_stateGame:throwItemWithID(id)
  local item_data        = self.actorManager.player.inventory[id]
  local action_data      = self.actorManager.actionClass:getActionDataWithName("throw")

  self.pendingActionData = { id = "throw", distance = action_data.distance or 1, radius = action_data.radius or 0,
      name = action_data.name, noPrediction = action_data.noPrediction, object = item_data,
      creatureBlocksTarget = action_data.creatureBlocksTarget,
      playerDoesNotBlockTarget = action_data.playerDoesNotBlockTarget, showArc = action_data.showArc,
      showLine = action_data.showLine,
      anyFloorTile = action_data.anyFloorTile,
      passThroughWater = action_data.passThroughWater}

      self:startTargetingLocation(self.pendingActionData.distance)
  self:setIsInventoryPanelOpen(false)
end

--------------------------------------------------------
function G_stateGame:swapItemWithID(id, other_item)
  self.inventoryPanel:cleanupInventoryPanelShortcutsBeforeUsingItemWithID(id)
  self.actorManager:performActionWithActor("swapItem", self.actorManager.player, id, nil, nil, nil, other_item) -- Send the 'other item' in what is usually the weapon data slot!
  self:setIsInventoryPanelOpen(false)
end

--------------------------------------------------------
function G_stateGame:rant()
  local player = self.actorManager.player
  --  self:addText("You rant and rave!")
  G_PreRandomFunctionName = "process player being mad: choose random comment"
  local str = tools.getRandomArrayEntryUsingToolRandom(G_Globals.madnessStrings)
  if str then
    self:addRisingTextToActorWithID(player.ID, str, { 1, 1, 1, 1 })
  end
  self:addCommotionXYSize(player.position.x, player.position.y, G_Globals.madnessCommotionRadius, player.ID)

  self:openAlertBox("You are too Amber-addled to speak coherently.", nil, nil, 500)
--  self.alertBox:setXYOffset(3 + G_CharacterDisplayWidth / 2, -100)
  self.alertBox:setNoBackground()
end

--------------------------------------------------------
function G_stateGame:speakTo(t)
  if self.speechArea.fraction > 0.5 then return end
  local player = self.actorManager.player
  if player.isMad then
    self:rant()
    return
  end

  if player.isDeaf then
    self:openAlertBox("You cannot converse. You are deaf!")
    return
  end

  if self.speechArea.isOpen ~= true then
    local is_livestock = self.villageSim:isLivestock(self.currentWorldName, t.uniqueName)
    self.speechArea:talkTo(t.uniqueName, t:getDisplayName(), is_livestock)
  end
end

--------------------------------------------------------
function G_stateGame:alterFood(t, no_torpor)
  if t > 0 then
    playerStats.foodTickPause = 10
  end

  local old_food = playerStats.food
  local old_torpid = self.actorManager.player["isTorpid"]

  if not no_torpor and t > 0 then
    self.actorManager.player:alterStatusEffectFractionAndReturnIfAffected("torpor", G_Globals.torporPerFoodUnit * t)

    if not old_torpid and self.actorManager.player["isTorpid"] then
     self:addText("(You ate too much)")
    end
  end

  playerStats.food = playerStats.food + t * self:getFoodEnduranceMultiplierValue()

  if playerStats.food > playerStats.maxFood then
    playerStats.food = playerStats.maxFood
    --   self:addText("You have over-eaten!")
  end

  if playerStats.food < 0 then playerStats.food = 0 end

  local threshold = playerStats.maxFood * 0.5
  if playerStats.food < threshold and old_food >= threshold then
    self:tutorial("food")
  end
end

--------------------------------------------------------
function G_stateGame:getFoodEnduranceMultiplierValue()
  return math.lerp(1, G_Globals.enduranceFoodValueMaxMultiplier, playerStats.currentAttributes.endurance / G_Globals.statSoftCap) -- Gives us a 0-1 fraction
end

--------------------------------------------------------
function G_stateGame:getFoodEnduranceMultiplierValueTo2DP()
  local v = math.lerp(1, G_Globals.enduranceFoodValueMaxMultiplier, playerStats.currentAttributes.endurance / G_Globals.statSoftCap) -- Gives us a 0-1 fraction
  return math.floor(v * 100) / 100
end

--------------------------------------------------------
function G_stateGame:alterAmberbane(t)
  local old_amberbane = playerStats.amberbane

  local was_empty = playerStats.amberbane == 0
  playerStats.amberbane = math.max(0, playerStats.amberbane + t)
  if playerStats.amberbane > playerStats.maxAmberbane then
    playerStats.amberbane = playerStats.maxAmberbane
  end
  if t > 0 then
    self:addText("Your {col2}Ward{white} flares as the {col2}Amberbane{white} hits the glowing Lumoscite stone.")
  elseif not was_empty and playerStats.amberbane == 0 then
    self:addText("The last of the oil dissipates, leaving you vulnerable to Amber's effects.")
  end
end

--------------------------------------------------------
function G_stateGame:updateQuitting()
  if G_getGlobalFadeScreenName() ~= "Game" then return false end
  local fade = G_getGlobalFadeType()
  if fade == "from_black" then
    self:actuallyQuitGame()
    return true
  end
  return fade ~= nil
end

--------------------------------------------------------
function G_stateGame:quitGame()
--  G_MouseHandler.removeRegionWithLabel("MainGame")
--  self:updatePlayerStatsFromPlayerActor()
--  self:saveGame(self:isRoguelikeDungeon(self.currentWorldData))
--  self:resetSoundSources()
--  love.filesystem.remove("game_started.sav") -- Remove dummy file that shows a valid save has not been performed

  G_startFade("Game")
end

--------------------------------------------------------
function G_stateGame:updatePlayerStatsFromPlayerActor()
  LogInfo("DEBUG: Updating playerStats")
  local player = self.actorManager.player

  if player and playerStats then
    playerStats.currentAttributes.health     = player.health
    playerStats.currentAttributes.poise      = player.poise
    playerStats.currentAttributes.energy     = player.energy
    playerStats.health                       = player.health
    playerStats.poise                        = player.poise
    playerStats.energy                       = player.energy

    playerStats.currentAttributes.isSailing  = player.isSailing
    playerStats.currentAttributes.facingLeft = player.facingLeft
    playerStats.currentAttributes.facingDown = player.facingDown
    playerStats.currentAttributes.facingUp   = player.facingUp
  end
end

--------------------------------------------------------
function G_stateGame:actuallyQuitGame()
  -- We want this to happen when the game is actually being SAVED, not when leaving the environment for another, where the player actor has already been set up
  G_MouseHandler.removeRegionWithLabel("MainGame")
  self:updatePlayerStatsFromPlayerActor()
  self:saveGame(self:isRoguelikeDungeon(self.currentWorldData))
  self:resetSoundSources()

  love.filesystem.remove("game_started.sav") -- Remove dummy file that shows a valid save has not been performed
  GameState.switch(G_stateTitleScreen)
end

--------------------------------------------------------
function G_stateGame:getActorManager()
  return self.actorManager
end

--------------------------------------------------------
function G_stateGame:getConfirmBox()
  return self.confirmBox
end

--------------------------------------------------------
function G_stateGame:getTextInputBox()
  return self.textInputBox
end

--------------------------------------------------------
function G_stateGame:getMultiChoiceBox()
  return self.multiChoiceBox
end

--------------------------------------------------------
function G_stateGame:getAlertBox()
  return self.alertBox
end

--------------------------------------------------------
function G_stateGame:getInventoryPanel()
  return self.inventoryPanel
end

--------------------------------------------------------
function G_stateGame:getSellPanel()
  return self.sellPanel
end

--------------------------------------------------------
function G_stateGame:getBuyPanel()
  return self.sellPanel
end

--------------------------------------------------------
function G_stateGame:addNote(speaker, location, note, tag, sub_tag)
  return self.notePanel:addNote(speaker, location, note, tag, sub_tag)
end

--------------------------------------------------------
function G_stateGame:addText(total_text, no_spam)
  if no_spam then
    if total_text == self.lastText then return end
  end

  self.lastText = total_text

  if total_text and total_text ~= "" then
    local lines = tools.splitString(total_text, "\n")
    for _, text in ipairs(lines) do
      self.textBoxStack:addText(text)

      self.totalTextStack[#self.totalTextStack + 1] = text
      if #self.totalTextStack > MAX_TOTAL_TEXT_STACK then
        table.remove(self.totalTextStack, 1) -- Remove the first member
      end
    end
  end

  self:addMainFadeText(total_text)
end
--------------------------------------------------------
-- Limited fade text box thing
--------------------------------------------------------
local MAX_MAIN_FADE_TEXT_LIFE = 6
function G_stateGame:addMainFadeText(t)
  self:createMainFadeText(t)
end

---------------------------------------
-- The most recent data is at the end of the array
-- The most recent data should be shown at the bottom of the screen
-- The most recent data should be in the first index of the text boxes shown
function G_stateGame:createMainFadeText(text)
  text = text:gsub("\n"," ")

  local t = {text = text, life = MAX_MAIN_FADE_TEXT_LIFE}
  self.mainFadeText[#self.mainFadeText + 1] = t

  self:dumpFadeTextIntoTextBoxes()
end

---------------------------------------
function G_stateGame:dumpFadeTextIntoTextBoxes()
  local text_box_index = 1
  for i = #self.mainFadeText, 1, -1 do -- Go from the newest first
    local data = self.mainFadeText[i]
    if data then
      self.mainFadeTextBoxes[text_box_index]:setText(data.text) -- Fill the first text box with the latest data
    end

    text_box_index = text_box_index + 1
    if text_box_index > #self.mainFadeTextBoxes then
      break -- We exceeded the number of boxes
    end
  end

  for i = text_box_index, #self.mainFadeTextBoxes do
    self.mainFadeTextBoxes[i]:setText("") -- Blank the unused ones
  end
end

---------------------------------------
function G_stateGame:updateMainFadeText(dt)
  local deleted = false
  for i = #self.mainFadeText, 1, -1 do
    local v = self.mainFadeText[i]
    v.life = v.life - dt
    if v.life <= 0 then
      table.remove(self.mainFadeText, i)
      deleted = true
    end
  end

  if deleted then
    self:dumpFadeTextIntoTextBoxes()
  end
end

---------------------------------------
local USE_SHADOW_ON_FADE_TEXT = true
function G_stateGame:drawMainFadeText(x, y)
  if self.isMapOpen then return end
  if self.notePanel.isOpen then return end
  if self.isTotalTextStackOn then return end

  local offset = 20
  local y = y + G_Globals.screenHeight - (offset + 4)
  if self.risingText == nil then self.risingText = {} end

  for i, v in ipairs(self.mainFadeTextBoxes) do
    local data_index = #self.mainFadeText - (i-1)
    local data = self.mainFadeText[data_index]
    if data == nil then break end

    local alpha = data.life / MAX_MAIN_FADE_TEXT_LIFE

    v:draw(x, y, math.min(alpha * 3, 1), USE_SHADOW_ON_FADE_TEXT)
    y = y - offset
  end
  love.graphics.setColor(1,1,1,1)
end

--------------------------------------------------------

--------------------------------------------------------
function G_stateGame:getMostRecentText()
  if not self.totalTextStack or #self.totalTextStack == 0 then return "" end
  return self.totalTextStack[#self.totalTextStack]
end

--------------------------------------------------------
function G_stateGame:removeText()
  self.textBoxStack:removeText()
  self.totalTextStackCursor = 1
  table.remove(self.totalTextStack, #self.totalTextStack)
end

-------------------------------------------------------------------
function G_stateGame:debugPrintTotalTextStack()
  for i, v in ipairs(self.totalTextStack) do
    print(i .. ": " .. v)
  end
end

-------------------------------------------------------------------
function G_stateGame:updateTotalTextStack()
  self.totalTextBoxStack:clear()
  local max_lines_displayed = self.totalTextBoxStack:getMaxLinesDisplayed()
  self.maxTotalTextStackCursorPosition = #self.totalTextStack - max_lines_displayed + 1
  if self.totalTextStackCursor >= self.maxTotalTextStackCursorPosition then
    for i = 1, self.totalTextBoxStack:getMaxLinesDisplayed() do
      if self.totalTextStack[i] then -- This line should NOT be necessary. No idea why it is, but when I'm testing removing lines the game crashes without it!
        self.totalTextBoxStack:addText(i .. " " .. self.totalTextStack[i])
      end
    end
    return
  end

  local bottom_position = #self.totalTextStack - self.totalTextStackCursor
  local visible_text_stack_height = self.totalTextBoxStack:getMaxLinesDisplayed() + 1

  for i = visible_text_stack_height, 0, -1 do
    local index = bottom_position - i
    if self.totalTextStack[index] then
      self.totalTextBoxStack:addText(index .. " " .. self.totalTextStack[index])
    end
  end
  self.totalTextBoxStack:update(0)
end

-------------------------------------------------------------------
function G_stateGame:levelUpStart()
  G_stateGame:levelUpWithGod()
end

-------------------------------------------------------------------
--[[function stateGame:useItemOnSomething()
  local str = "Use on whom?"

  for k, v in ipairs(self.actorMangaer)
  local names = {}
  for _, v in ipairs(gGlobals.skillFactions) do
    names[#names+1] = gGlobals.godData[v].name
  end

  self.multiChoiceBox:setActive("LevelUp", str, names, stateGame.levelUpWithGod, self, true)
end]]
-------------------------------------------------------------------
function G_stateGame:levelUpWithGod()
  self.skillTree:setIsOpen(true)
end

--------------------------------------------------------
function G_stateGame:repairObjectWithID(id)
  local object = self.actorManager.player.inventory[id]
  local needed = self:getScrapsNeededToRepairItems()
  local str = "You repair the " .. object.name .. ", using " .. needed .. " Scraps of Ancient Metal."
  self.alertBox:setActive(str, nil, nil, 400)
  object.durability = object.maxDurability
  G_playSFXRSound("potion_success")
  local scrap = self.actorManager.player:findInventoryObjectWithName("ancient_scraps")
  self.inventoryPanel:reduceInventoryItemWithID(scrap.ID, needed)

  self.actorManager:performActionWithActor("wait", self.actorManager.player)
end

--------------------------------------------------------
function G_stateGame:beginIdentificationWithObject(object)
  -- Create a list of unidentified things and present them in a list
  local list = self.actorManager.player:findAllUnidentifiedObjectsExcludingThis()
  local names = {}
  for _, v in ipairs(list) do
    local desc = self:getModifiedObjectDescription(v)
    names[#names + 1] = desc
  end

  if #names == 0 then
    self:openAlertBox("You have no unidentified objects.", nil, nil, 330)
  else
    self.multiChoiceBox:setActive(nil, "Identify which item?", names, self.identifyItemInMultiChoiceBox, self, true, object)
  end
end

--------------------------------------------------------
function G_stateGame:identifyItemInMultiChoiceBox(index, entry, data)
  local list = self.actorManager.player:findAllUnidentifiedObjectsExcludingThis()
  local object = list[index]
  self:increaseIdentification(object, 1) -- Increase the identification by 1
  self:openAlertBox("You identified:{col2}\n" .. self:getModifiedObjectName(object, true) .. "{white}!", nil, nil, 400)
  self:getInventoryPanel():reduceInventoryItemWithID(data.ID)
  G_playSFXRSound("revelation")
end

--------------------------------------------------------
function G_stateGame:addToAttributeWithName(stat_name, amount)
  local did_it = false
  local player = self.actorManager.player
  local action = self.actorManager.actionClass.getActionDataWithName(stat_name)
  if action then
    did_it = true
    player:addSkill(stat_name)
  elseif stat_name == "health" then
    did_it                                  = true
    local current_frac                      = math.min(1, player.health / playerStats.currentAttributes.maxHealth)
    local new_max                           = playerStats.currentAttributes.maxHealth + amount
    playerStats.currentAttributes.maxHealth = new_max
    self.potentialAttributes.maxHealth      = new_max
    self.actorManager.player.maxHealth      = new_max

    local new_health                        = math.ceil(current_frac * new_max)

    playerStats.health                      = new_health
    playerStats.currentAttributes.health    = new_health
    self.actorManager.player:setHealth(new_health)
  elseif stat_name == "energy" then
    did_it                                  = true
    local current_frac                      = math.min(1, player.energy / playerStats.currentAttributes.maxEnergy)

    local new_max                           = playerStats.currentAttributes.maxEnergy + amount
    playerStats.currentAttributes.maxEnergy = new_max
    self.potentialAttributes.maxEnergy      = new_max
    player.maxEnergy                        = new_max

    local new_energy                        = math.ceil(current_frac * new_max)
    playerStats.currentAttributes.energy    = new_energy
    self.actorManager.player.energy         = new_energy
  elseif playerStats[stat_name] < G_Globals.maxStatValue then
    did_it = true
    playerStats[stat_name] = playerStats[stat_name] + amount
    self:addText("Leveled up {col2}" .. stat_name .. "{white} by {col2}" .. amount .. "{white}.")
  else
    self:openAlertBox(stat_name .. " already at maximum value.")
  end

  if did_it then
    --    stateGame:increaseLevel()
    self.forceFOVRecalculation = true
  end
end
--------------------------------------------------------
function G_stateGame:canAffordGifts()
  for _, v in pairs(G_Globals.skillFactions) do
    if not playerStats.cursedByGods[v] then
      local dev  = self:getDevotion(v)
      local cost = self.skillTree:getMinCost(v)

      if dev > 0 and dev >= cost then
        return true
      end
    end
  end

  return false
end

--------------------------------------------------------
function G_stateGame:isAcceptingGameInput()
  if self.creatingDungeon then return false end
  if self.isAnimationBlocking then return false end
  if self:isMenuOfSomeSortOpen() then return false end
  if self.showCharacterPanel then return false end
  return true
end

--------------------------------------------------------
function G_stateGame:isMenuOfSomeSortOpen()
  if self.isMapOpen then return true end
  if self.isTopMenuOpen then return true end -- Changed to allow the game to continue while the top menu is open
  if self.confirmBox:isBlockingKeypresses() then return true end
  if self.textInputBox:isBlockingKeypresses() then return true end
  if self.alertBox:isBlockingKeypresses() then return true end
  if self.multiChoiceBox:isBlockingKeypresses() then return true end
  if self.sellPanel:isBlockingKeypresses() then return true end
  if self.buyPanel:isBlockingKeypresses() then return true end
  if self.inventoryPanel:isBlockingKeypresses() then return true end
  if self.notePanel:isBlockingKeypresses() then return true end
  if self.skillTree:isBlockingKeypresses() then return true end
  if self.speechArea:isBlockingKeypresses() then return true end
  return false
end

--------------------------------------------------------
function G_stateGame:isRightHandMenuOpen()
--  if self.isTopMenuOpen then return true end
  if self.sellPanel:isBlockingKeypresses() then return true end
  if self.buyPanel:isBlockingKeypresses() then return true end
  if self.inventoryPanel:isBlockingKeypresses() then return true end
  if self.skillTree:isBlockingKeypresses() then return true end
--  if self.speechArea:isBlockingKeypresses() then return true end
  return false
end

--------------------------------------------------------
--- @param id number            The ID of the creature
--- @param str string           The string to add
--- @param col table            A table of {r,g,b,a}
--- @param offset number|nil    The Y offset the text begins at
--- @param rise_rate number|nil The speed of rising
--- @param life number|nil      The number of ticks the text is shown for
--- @param tag string|nil       The tag used to identify this kind of message, so we can check we are npt spamming the same one
function G_stateGame:addRisingTextToActorWithID(id, str, col, offset, rise_rate, life, tag)
  gRisingText.add(id, str, col, offset, rise_rate, life, tag)
end

--------------------------------------------------------
function G_stateGame:getShopTitleFromRole(role)
  return CEconomy.shopToTitle[role]
end
--------------------------------------------------------
function G_stateGame:getMoneyAsString()
  local currency = "Guineas"
  if playerStats.money == 1 then currency = "Guinea" end
  return "\n(You currently have {col1}" .. playerStats.money .. "{white} " .. currency .. ")"
end

--------------------------------------------------------
function G_stateGame:openPayFineInOverworld(town, fine)
  if self:canAfford(fine) then
    self.multiChoiceBox:setActive("Pay fine", 'Pay {col1}' .. fine .. ' {white}Guineas to clear your bounty?\n', { "Pay" }, G_stateGame.payFineInOverworld, self, true)
  else
    self:openAlertBox("You do not have\n {col1}" .. fine .. " {white}Guineas to pay off your bounty!" .. self:getMoneyAsString(), nil, nil, 350)
  end
end

------------------------------------------------------------------------------------
function G_stateGame:payFineInOverworld()
  local trigger_dict = self.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(self.currentWorldName, self.actorManager.player.position.x, self.actorManager.player.position.y)
  local fine = 0
  local town = nil
  for k, v in pairs(trigger_dict) do
    local data = worldData.getWorldDataWithName(v.action)
    if data and data.isTown then
      town = data.name
      fine = self.villageSim:getFine(town)
      break
    end
  end

  if fine > 0 then
    self:alterMoney( -fine)
    self.villageSim:setFine(town, 0)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Fine paid!", colourList[WHITE]) --, 20)
  end
end

--------------------------------------------------------
function G_stateGame:openPayFine(actor)
  if actor.actorType == "guard" and actor.role ~= "mercenary" then
    local fine = actor:getFine()

    if self:canAfford(fine) then
      self.multiChoiceBox:setActive("Pay fine", '"Pay {col1}' .. fine .. ' {white}Guineas to clear your bounty?"\n' .. self:getMoneyAsString(), { "Pay" }, CActor.payFine, actor, true)
    else
      self:openAlertBox("You do not have\n {col1}" .. fine .. " {white}Guineas to pay off your bounty!" .. self:getMoneyAsString(), nil, nil, 350)
    end
  end
end

--------------------------------------------------------
function G_stateGame:openPayGrievance(actor)
  local fine = actor.grievance

  if self:canAfford(fine) then
    if self.currentWorldData.hasLaw then
      self.multiChoiceBox:setActive("Pay fine", '"Pay {col1}' .. fine .. ' {white}Guineas to make up for your misdeeds!" '.. self:getMoneyAsString(), { "Pay" }, CActor.payGrievance, actor, true, nil, nil, 480)
    else
      self.multiChoiceBox:setActive("Pay reparations", '"Pay {col1}' .. fine .. ' {white}Guineas, you hooligan!"' .. self:getMoneyAsString(), { "Pay" }, CActor.payGrievance, actor, true, nil, nil, 480)
    end
  else
    self:openAlertBox("You do not have {col1}" .. fine .. " {white}Guineas to make amends for your actions." .. self:getMoneyAsString(), nil, nil, 350)
  end
end

--------------------------------------------------------
function G_stateGame:calculateMercenaryGrievanceFee(actor)
  if actor.uniqueName == nil then actor.uniqueName = "Bob" end
  local index = tools.createNumericCodeFromString(actor.uniqueName)
  return G_Globals.mercenaryCalmDownFee + math.ceil(tools.getRandomFloatWithIndex(index) * G_Globals.mercenaryCalmDownFee)
end

--------------------------------------------------------
function G_stateGame:openCalmMercenary(actor)
  local fine = self:calculateMercenaryGrievanceFee(actor)

  if self:canAfford(fine) then
    local str1 = '"You hurt me! Pay me {col1}'
    local str2 = " {white}Guineas or you're dead!" .. '"'
    self.multiChoiceBox:setActive("Pay to calm", str1 .. fine .. str2 .. self:getMoneyAsString(), { "Pay" }, CActor.payMercenaryToCalmDown, actor, true, nil, nil, 450)
  else
    self:openAlertBox("You do not have {col1}" .. fine .. " {white}Guineas to make amends for your actions." .. self:getMoneyAsString(), nil, nil, 350)
  end
end

--------------------------------------------------------
function G_stateGame:openCalmFollower(actor)
  local fine = self:calculateMercenaryGrievanceFee(actor)

  if self:canAfford(fine) then
    local str1 = '"You hurt me! Pay me {col1}'
    local str2 = " {white}Guineas or you're dead!" .. '"'
    self.multiChoiceBox:setActive("Pay to calm", str1 .. fine .. str2 .. self:getMoneyAsString(), { "Pay" }, CActor.payFollowerToCalmDown, actor, true, nil, nil, 450)
  else
    self:openAlertBox("You do not have {col1}" .. fine .. " {white}Guineas to make amends for your actions." .. self:getMoneyAsString(), nil, nil, 350)
  end
end


--------------------------------------------------------
function G_stateGame:attemptToPayForMercenary()
  local price = G_Globals.mercenaryCost

  local currency = "Guineas"
  if price == 1 then currency = "Guinea" end

  if self:canAfford(price) then
    self.multiChoiceBox:setActive("Sellsword", "Hire a {col2}Sellsword{white} for {col1}" .. price .. " {white}" .. currency .. " an hour?" .. self:getMoneyAsString(), { "Hire" }, G_stateGame.attemptToHireTarget, self, true)
  else
  self:openAlertBox("The {col2}Sellsword{white} is disappointed to see that you don't have {col1}" .. price .. " {white}" .. currency .. " to pay for their services." .. self:getMoneyAsString(), nil, nil, 450)
  end
end

--------------------------------------------------------
function G_stateGame:attemptToPayFerryman()
  local price = self.economy:getNonObjectActualPrice(G_Globals.ferryCost)

  self.ferryDestination = "Barrow-Linn-Ferry"
  if self.currentWorldName == "Barrow-Linn-Ferry" then
    self.ferryDestination = "Moon-upon-Thoss"
    price = 0
  end

  local currency = "Guineas"
  if price == 1 then currency = "Guinea" end

  local destination = "Barrow-Linn"
  if self.currentWorldName == "Barrow-Linn-Ferry" then
    destination = "Moon-upon-Thoss"
  end

  if self:canAfford(price) then
    if price == 0 then
      self.multiChoiceBox:setActive("Ferryman", "Travel to " .. destination .. "?\nIt's free!", { "Sail" }, G_stateGame.takeFerry, self, true)
    else
      self.multiChoiceBox:setActive("Ferryman", "Travel to " .. destination .. " for " .. price .. " {white}" .. currency .. "?" .. self:getMoneyAsString(), { "Sail" }, G_stateGame.takeFerry, self, true)
    end
  else
    self:openAlertBox("The {col2}Ferryman{white} is disappointed to see that you don't have {col1}" .. price .. " {white}" .. currency .. " to pay for their services." .. self:getMoneyAsString(), nil, nil, 450)
  end
end

--------------------------------------------------------
function G_stateGame:attemptToPayForHostel()
  local price = self.economy:getNonObjectActualPrice(G_Globals.innCost)

  local currency = "Guineas"
  if price == 1 then currency = "Guinea" end

   if self:canAfford(price) then
    self.multiChoiceBox:setActive("Rest", "Would you like a bed and meal?\nIt'll cost you {col1}" .. price .. " {white}" .. currency .. "." .. self:getMoneyAsString(), { "Rest?" }, G_stateGame.attemptToRestAtInn, self, true)
  else
    self:openAlertBox("The {col2}Ostler{white} is disappointed to see that you do not have {col1}" .. price .. " {white}" .. currency .. " for a bed and a meal." .. self:getMoneyAsString(), nil, nil, 450)
  end
end

--------------------------------------------------------
function G_stateGame:openBuySell(role)
  local title = self:getShopTitleFromRole(role)

  if CEconomy.shopTypes[role] == nil then
    if role == "mercenary" then
      self:attemptToPayForMercenary()
    end

    if role == "hostel" then
      self:attemptToPayForHostel()
    end

    if role == "ferryman" then
      self:attemptToPayFerryman()
    end

    return
  end

  local str = 'The ' .. title .. ' asks:\n{col1}"What may I do for you?"'
  local w = 300

  if self:doesRoleHaveStock(role) then
    self.multiChoiceBox:setActive("BuySell", str, { "Buy", "Sell" }, G_stateGame.startBuyingAndSelling, self, true,   nil, nil, w)
  else
    if role == "ship_seller" then
      local deed_name = ""
      if self.actorManager.player:findInventoryObjectWithName("fake_ship_title") then
        deed_name = self:getModifiedObjectNameFromObjectType("fake_ship_title")
      elseif self.actorManager.player:findInventoryObjectWithName("ship_title") then
        deed_name = self:getModifiedObjectNameFromObjectType("ship_title")
      end

      if deed_name ~= "" then
        str = 'The ' .. title .. ' looks at your {col2}' .. deed_name.. '{white} and says:\n{col1}"You have a deed! Just leave the city and walk onto your new ship!\nNeed anything else?"'
        w  = 600
      end
    end
  --                              id,     text, choice_array,     choice_function,                choice_function_object, include_default_close,  data, max_lines, width)
    self.multiChoiceBox:setActive("Sell", str, { "Sell" },        G_stateGame.startSelling,       self,                   true,                   nil,  nil,       w)
  end
end

--------------------------------------------------------
function G_stateGame:attemptToRestAtInn()
--  local price = self.economy:getNonObjectActualPrice(G_Globals.innCost)
--  self:alterMoney( -price)
--  self.actorManager.player:setHealth(self.actorManager.player.maxHealth)

  local beds = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "inn_bed")

  local found_bed = false
  for _, v in pairs(beds) do
    self.actorManager.player:teleportTo(v.x, v.y, true)
    found_bed = true
    break
  end

  assert(found_bed, "Could not find bed with tag: inn_bed")
  self:startSleepingInBed(nil, "Pay")
end

-------------------------------------------------
function G_stateGame:takeFerry()
  if self.ferryDestination ~= "Moon-upon-Thoss" then
    local price = G_Globals.ferryCost
    self:alterMoney( -price)
  end
  --  self.actorManager.player:forceToXY(x2,y2)
  --        self:fnTeleport()
  --  playSFXRSound("teleport")

  if self.isOnFerry == false then
    self.isOnFerry = true
    self.ferryTime = 0
  end
end

--------------------------------------------------------
function G_stateGame:attemptToHireTarget()
  if self.actorManager.player.target then
    self.actorManager.player.target:hireMercenary()
  end
end

--------------------------------------------------------
function G_stateGame:openBarmanScreen(barkeep)
  if not self:canAfford(G_Globals.barmanTownStandingCost) then
    self:openAlertBox("The {col2}Barkeep{white} is disappointed to see that you don't have {col1}" .. G_Globals.barmanTownStandingCost .. " {white}Guineas to pay for their services." .. self:getMoneyAsString(), nil, nil, 450)
    return
  end

  local str = "Buy a {col2}drink{white} and a {col2}hint{white} for {col1}" .. G_Globals.barmanTownStandingCost .. " {white}Guineas?\n(You have {col1}" .. playerStats.money .. "{white} Guineas)"

  self:animalCrossingSpeech(str, barkeep.gender == "male", barkeep.ID)

  local helps = help.getCurrentHintTableUsingProperies(self.speechArea.properties, playerStats, self.notePanel:getTagsAsDictionaryOfValues())
  local options = {}
  for _, v in ipairs(helps) do
    options[#options+1] = v[1]
  end

  if #options > 0 then
    self.multiChoiceBox:setActive("Barkeep", str, options, G_stateGame.barmanOptions, self, true)
  else
    self:addRisingTextToActorWithID(barkeep.ID, "(Busy!)", colourList[WHITE])
  end
end

--------------------------------------------------------
function G_stateGame:barmanOptions(index, label)
  self:alterMoney( -G_Globals.barmanTownStandingCost)
  local helps = help.getCurrentHintTableUsingProperies(self.speechArea.properties, playerStats, self.notePanel:getTagsAsDictionaryOfValues())
  local h = helps[index][2]
  self:openAlertBox('The {col1}barkeep{white} listens and says: \n' .. '"' .. h .. '"', nil, nil, 400)
end

--------------------------------------------------------
function G_stateGame:openGuardScreen(guard)
  local str = '"Need directions?"'

  self:animalCrossingSpeech(str, guard.gender == "male", guard.ID)

  local shops = self.villageSim:getShopsInTown(self.currentWorldName)
  local options = {}
  for _, v in ipairs(shops) do
    options[#options + 1] = CEconomy.shopToShopTitle[v]
  end

  if #options > 0 then
    self.multiChoiceBox:setActive("Guard", str, options, G_stateGame.guardOptions, self, true)
  else
    self:addRisingTextToActorWithID(guard.ID, "(On Duty!)", colourList[WHITE])
  end
end

--------------------------------------------------------
function G_stateGame:guardOptions(index, label)
  local shop = nil
  for k, v in pairs(CEconomy.shopToShopTitle) do
    if v == label then
      shop = k
      break
    end
  end

  if shop then
    local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, shop)
    if x then
      local vec = CVector(x, y) - self.actorManager.player.position
      local dist = math.floor(vec:magnitude()) - 1
      self:openAlertBox('"The ' .. label .. " is " .. dist .. " paces to the " .. vec:getCompassDirection() .. '."', nil, nil, 300)
      return
    else
      self:openAlertBox("The guard has no information about this area", nil, nil, 300)
      return
    end
  end

  self:openAlertBox("The guard has no information about this.", nil, nil, 300)
end

--------------------------------------------------------
function G_stateGame:getFollowerStatTable(merc)
  -- returns a table with a string and a bunch of flags
  local tab            = {}
  tab.str              = "\nThey are at {col1}" .. math.floor((merc.health / merc.maxHealth) * 100) .. "%{white} health."
  tab.useMajorHeal     = merc.health < merc.maxHealth * 0.2 and
      self.inventoryPanel:getObjectCountFromObjectType("potion_heal_major") > 0
  tab.useHeal          = merc.health < merc.maxHealth * 0.6 and
      self.inventoryPanel:getObjectCountFromObjectType("potion_heal") > 0
  tab.useCureBleeding  = false
  tab.useCureFlame     = false
  tab.useCureMadness   = false
  tab.useCureBlindness = false
  tab.useCureStun      = false
  tab.useCureTorpor    = false
  tab.useCureRot       = false
  tab.useCurePoison    = false
  tab.useCureall       = false
  tab.calmMercenary    = false

  if merc.isBleeding then
    tab.str = tab.str .. "\nThey are bleeding."
    tab.useCureBleeding = self.inventoryPanel:getObjectCountFromObjectType("bandage") > 0
  end

  if merc.isAflame then
    tab.str = tab.str .. "\nThey are on fire."
    tab.useCureFlame = self.inventoryPanel:getObjectCountFromObjectType("potion_water") > 0
  end

  if merc.isBlind then
    tab.str = tab.str .. "\nThey are blind."
    tab.useCureBlindness = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_blindness") > 0
  end

  if merc.isMad then
    tab.str = tab.str .. "\nThey are insane."
    tab.useCureMadness = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_madness") > 0
  end

  if merc.isDeaf then
    tab.str = tab.str .. "\nThey are deaf."
    tab.useCureDeafness = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_deafness") > 0
  end

  if merc.isStunned then
    tab.str = tab.str .. "\nThey are stunned."
    tab.useCureStun = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_stun") > 0
  end

  if merc.isTorpid then
    tab.str = tab.str .. "\nThey are torpid."
    tab.useCureTorpor = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_torpor") > 0
  end

  if merc.isRotting then
    tab.str = tab.str .. "\nThey are rotting."
    tab.useCureRot = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_rot") > 0
  end

  if merc.isPoisoned then
    tab.str = tab.str .. "\nThey are poisoned."
    tab.useCureRot = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_poison") > 0
  end

  if merc.isNegated then
    tab.str = tab.str .. "\nThey are negated."
    tab.useCureMadness = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_negation") > 0
  end

  if merc.isDeaf then
    tab.str = tab.str .. "\nThey are deaf."
    tab.useCureMadness = self.inventoryPanel:getObjectCountFromObjectType("potion_cure_deafness") > 0
  end

  for _, v in pairs(G_Globals.statusNameToStatus) do
    if merc[v] then
      tab.useCureall = self.inventoryPanel:getObjectCountFromObjectType("potion_cureall") > 0
      break
    end
  end

  return tab
end

------------------------------------------------------------------
function G_stateGame:openNonFollowerScreen(follower)
  local tab = self:getFollowerStatTable(follower)

  local str = "{col1}" .. follower:getDisplayName() .. "{white} is following you."
  if follower.actorType ~= "mercenary" then str = "The " .. str end
  str = str .. tab.str

  local options = self:addOptionsBasedOnTable({ "Ask to follow" }, tab)
  self.multiChoiceBox:setActive("Merc", str, options, CActor.nonFollowerOptionsFunction, follower, true)
end

------------------------------------------------------------
function G_stateGame:openFollowerScreen(follower)
  local tab = self:getFollowerStatTable(follower)
  local str = "{col1}" .. follower:getDisplayName() .. "{white} is following you."

  if follower.actorType ~= "mercenary" then str = "The " .. str end

  str = str .. tab.str

  local options = self:addOptionsBasedOnTable({ "Send away" }, tab)
  self.multiChoiceBox:setActive("Merc", str, options, CActor.followerOptionsFunction, follower, true)
end

------------------------------------------------------------------
function G_stateGame:openMercenaryScreen(merc)
  local price = G_Globals.mercenaryCost --self.economy:getNonObjectActualPrice(gGlobals.mercenaryCost)
  local tab = self:getFollowerStatTable(merc)

  local currency = "Guineas"
  if price == 1 then currency = "Guinea" end

  local str = "This {col2}Sellsword{white} costs {col1}" .. price .. " {white}" .. currency .. " per hour." .. self:getMoneyAsString() .. tab.str

  local options = self:addOptionsBasedOnTable({ "Fire Sellsword" }, tab)
  self.multiChoiceBox:setActive("Merc", str, options, CActor.mercenaryOptionsFunction, merc, true)
end

------------------------------------------------------------------
function G_stateGame:openConstructScreen(construct)
  local scraps = self.inventoryPanel:getObjectFromObjectType("ancient_scraps")
  local f = tools.fractionToPercentage(construct.health / construct.actorData.health)
  local final_health = math.min(construct.health + construct.actorData.health * G_Globals.minorHealFraction, construct.actorData.health) -- Give the final health figure
  local final_p = tools.fractionToPercentage(final_health / construct.actorData.health)

  local str = "The construct is at {col1}" .. f .. "%{white} health."

  local f2 = math.min(1, self:getPlayerStats().currentAttributes.intellect / G_Globals.statSoftCap)
  local amount = math.ceil(math.lerp(G_Globals.scrapsNeededToRepairActiveConstruct, 1, f2)) -- adjust amount needed by intellect
  local deduction = math.ceil(self:getPlayerStats().intellect / 5)

  if scraps == nil or scraps.count < amount then
    self:openAlertBox(str .. "\nYou need {col1}".. amount .. "x Scraps of Ancient Metal{white}\nto repair it to {col1}" .. final_p .. "%{white}!\n(Cost reduced by {col1}" .. deduction .. "{white} due to {col1}Dust Devotion{white})", nil, nil, 360)
    return
  end

  local options = {G_Globals.healWithMetalScrapsString}
  --                            id,          text,                                                                                                                                                                                                  choice_array, choice_function,                 choice_function_object, include_default_close, data, max_lines, width)
  self.multiChoiceBox:setActive("Construct", str .. "\nRepair it to {col1}" .. final_p .. "%{white} with {col1}" .. amount .. "x Scraps of Ancient Metal{white}?\n(Cost reduced by {col1}" .. deduction .. "{white} due to {col1}Dust Devotion{white})", options,      CActor.constructOptionsFunction, construct,              true,                  nil, nil,        460)
end

------------------------------------------------------------------
function G_stateGame:addOptionsBasedOnTable(options, tab)
  if tab.useMajorHeal then options[#options + 1] = G_Globals.giveMajorHealPotionString end
  if tab.useHeal then options[#options + 1] = G_Globals.giveHealPotionString end
  if tab.useCureBleeding then options[#options + 1] = G_Globals.giveBandageString end
  if tab.useCureFlame then options[#options + 1] = G_Globals.douseWithWaterString end
  if tab.useCureMadness then options[#options + 1] = G_Globals.cureMadnessWithPotionString end
  if tab.useCureBlindness then options[#options + 1] = G_Globals.cureBlindnessWithPotionString end
  if tab.useCureStun then options[#options + 1] = G_Globals.cureStunWithPotionString end
  if tab.useCureTorpor then options[#options + 1] = G_Globals.cureTorporWithPotionString end
  if tab.useCureRot then options[#options + 1] = G_Globals.cureRotWithPotionString end
  if tab.useCurePoison then options[#options + 1] = G_Globals.curePoisonWithPotionString end
  if tab.useCureall then options[#options + 1] = G_Globals.cureAllWithPotionString end
  if tab.calmMercenary then options[#options + 1] = G_Globals.calmMercenary end

  return options
end

--------------------------------------------------------
function G_stateGame:doesRoleHaveStock(role)
  local location = self.economy:getLocalEconomyLocationName()
  local stock = self.economy.shopStockLevels[location][role]
  for _, v in ipairs(stock) do
    if v.amount > 0 then return true end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:startSelling(index)
  if index == 1 then
    self:setIsSellPanelOpen(true)
  end
end

--------------------------------------------------------
function G_stateGame:startBuyingAndSelling(index)
  if index == 1 then
    self:setIsBuyPanelOpen(true)
  elseif index == 2 then
    self:setIsSellPanelOpen(true)
  end
end

--------------------------------------------------------
function G_stateGame:alterMoney(m)
  if not G_PlayerDeaf then
    G_playSound("coins", 1, 0.6)
  end
  playerStats.money = playerStats.money + m
  if playerStats.money < 0 then playerStats.money = 0 end
end

--------------------------------------------------------
function G_stateGame:canAfford(m)
  if playerStats.money >= m then return true end
  return false
  --  if playerStats.experience >= m then return true end
  --  return false
end

--------------------------------------------------------
function G_stateGame:howManyCanIAffordAtThisPrice(price)
  return math.floor(playerStats.money / price)
  --  return math.floor(playerStats.experience / price)
end

--------------------------------------------------------
function G_stateGame:openConfirmBox(title, item1, item2, func, object, data, width)
  self.confirmBox:setActive(title, item1, item2, func, object, data, width)
end

--------------------------------------------------------
function G_stateGame:openAlertBox(text, close_function, close_object, width, alignment, font)
  self.alertBox:setActive(text, close_function, close_object, width, alignment, font)
end

--------------------------------------------------------
function G_stateGame:openTutorialBox(text, width, alignment, font)
  self.tutorialBox:setActive(text, width, alignment, font)
end

--------------------------------------------------------
---@param title string
---@param func function
---@param object table
---@param str_len number
---@param width number
---@param font any
---@param numbers_only boolean
function G_stateGame:openTextInputBox(title, func, object, str_len, width, font, numbers_only)
  self.textInputBox:setActive(title, func, object, str_len, width, font, numbers_only)
end

--------------------------------------------------------
function G_stateGame:openNumberBox(title, func, object, current, max)
  self.numberInputBox:setActive(title, func, object, current, max)
end

--------------------------------------------------------
function G_stateGame:addObjectToInventory(id, count)
  count = count or 1
  local data = self:getObjectDataWithObjectType(id)
  self:addText("You got " .. count .. "x " .. data.name .. ".")
  self.actorManager.player:addObjectToInventory(id, count)
  self:updateAttributesAfterEquipmentAndStatusAlteration()
end

--------------------------------------------------------
function G_stateGame:getNumberBox()
  return self.numberInputBox
end

--------------------------------------------------------
function G_stateGame:stopShowingUICategories()
  self:setIsTopMenuOpen(false)
end

--------------------------------------------------------
function G_stateGame:startWarp()
  local levels = {}
  for _, v in ipairs(worldData.data) do
    table.insert(levels, v.name)
  end

  self.multiChoiceBox:setActive("LevelChoice", "Choose area to edit:", levels, G_stateGame.chooseLevel, self, true)
end

--------------------------------------------------------
function G_stateGame:chooseLevel(_, level_name)
  self:changeWorld(level_name)
end

--------------------------------------------------------
function G_stateGame:addTriggerToCurrentLevel(str)
  str = tools.stripString(str)
  local split = tools.splitString(str, ",")
  local r = tonumber(split[1]) -- Radius
  local d = "NA" -- Data
  local t = "NA"
  if r == nil then
    r = 1
    t = split[1]
    d = split[2]
  else
    r = tonumber(split[1])
    t = split[2]
    d = split[3]
  end

  local trigger = self.triggerData:addToLevel(self.currentWorldName, self.actorManager.player.position.x, self.actorManager.player.position.y, r, t, d)

  if trigger == nil then
    self:addText("Invalid trigger added")
  else
    local str = "Added trigger to world: " ..
        self.currentWorldName ..
        " X:" .. trigger.x .. " Y:" .. trigger.y .. " Radius: " .. trigger.radius .. " Action: " .. trigger.action
    if trigger.data ~= nil then str = str .. " Data: " .. trigger.data end
    self:addText(str)
  end
end

--------------------------------------------------------
function G_stateGame:menuDeleteTrigger(_, entry)
  -- entry is in the form ID, Action, Data
  entry = tools.stripString(entry)
  local split = tools.splitString(entry, ",")
  local ID = tonumber(split[1])
  if self.triggerData:deleteTriggerOnLevelWithID(tostring(ID), self.currentWorldName) == false then
    self:addText("Could not delete trigger with ID: " .. ID)
  end
end

--------------------------------------------------------
function G_stateGame:menuChangeWorld(_, entry)
  self:changeWorld(entry) -- From test menu
end

--------------------------------------------------------
function G_stateGame:clearAllMercenaryStatus()
  if playerStats.mercenaryNames == nil then return end
  for k, v in pairs(playerStats.mercenaryNames) do
    local actor = self.actorManager:getActorWithUniqueName(k)
    if actor then
      actor:cureAll()
    end
  end
end

function G_stateGame:reportFormerPrisonersLeaving()
  -- Get former prisoners to respond to your leaving
  local visible_rescued = 0
  local invisible_rescued = 0
  local enemies_rescued = 0
  local p = self.actorManager.player
  if not p then return end
  for _, v in ipairs(self.actorManager.actorArray) do
    if not v.isCorpse and v.wasPrisoner then
      if self.actorManager.player and v:getDistanceToActor(p) < 10 then
        if not v:isEnemy(p) then
          if v:getIsVisibleToPlayer() then
            visible_rescued = visible_rescued + 1
          else
            invisible_rescued = invisible_rescued + 1
          end
        else
          enemies_rescued = enemies_rescued + 1
        end
      end
    end
  end

  local str = nil
  if visible_rescued == 1 and invisible_rescued == 0 then
    str = "As you leave the level the prisoner you rescued presses something into your hand and walks away."
  elseif visible_rescued > 1 then
    str = "As you leave the level the prisoners you rescued press something into your hand and walk away."
  elseif invisible_rescued > 0 then
    str = "As you leave the level you feel someone press something into your hand and hear them walk away."
  elseif enemies_rescued > 0 then
    str = "As you leave the level you hear cursing as the prisoner you rescued vanishes into the gloom."
    self.alertBox:setActive(str, nil, nil, 350)
    self:addText(str)
    return
  end

  if str then
    local name = nil
    if tools.random() >= 0.1 then
      name = "scrying_stone"
    else
      name = "rosetta"
    end

    p:addObjectToInventory(name)
    local object_data = self:getObjectDataWithObjectType(name)
    local display_name = self:getModifiedObjectName(object_data)

    str = str .. "\n\nYou received:\n{col2}" .. display_name .. "{white}!"
    self.alertBox:setActive(str, nil, nil, 350)
    self:addText(str)
  end
end
--------------------------------------------------------
function G_stateGame:changeDungeonLevelShallower(name)
  if playerStats.bellTicks == nil then
    playerStats.bellTicks = {}
  end

  playerStats.currentZoomRawWorldName = nil
  local current_world_data = self.currentWorldData
  playerStats.bellTicks[current_world_data.name] = 0

  if playerStats.isTestingBoss then
    self:openAlertBox("Thanks for testing this boss! Please use the Top Menu to quit this dungeon, delete your save and try another!", G_stateGame.resetGame, self, 450)
    return
  end

  self.runningTime = 0

  self:reportFormerPrisonersLeaving()

  if self.currentWorldData.isTower then
    G_playSFXRSound("zoom_in")
    self.tileScreenManager:startZoomIn()
  else
    G_playSFXRSound("zoom_out")
    self.tileScreenManager:startZoomOut()
  end

  local reset_level = false
  if current_world_data.resetIfFlagNotSet and not self.speechArea.properties[current_world_data.resetIfFlagNotSet] then
    reset_level = true
  end

  if current_world_data.dungeonType == "fixed" and not current_world_data.resetIfFlagNotSet then
    reset_level = true
  end

  -- If the dungeon says do not reset then do not reset!
  if current_world_data.doNotReset then
    reset_level = false
  end

  -- A kludge for the fact that moving from level 2 to level 1 of the tower triggered the 'do a full save' code
  if current_world_data.isTower and not current_world_data.hasExit then
    reset_level = true
  end

  local data = self:getWorldDataWithName(name)
  assert(data, "No world named: " .. name)

  if data.dungeonType == nil and reset_level then
    LogInfo("Exiting the dungeon")
    -- Resets the dungeon
    self:clearParticleSave()

    if data.isOverworld then
      self:zoomOut()
    else
      self:clearParticleSave()
      self:saveCurrentWorldAndChangeWorld(name)
      self:clearTempSave()
    end
  else
    -- This path exits the level without destroying it!
    -- Usually this is changing level in a dungeon
    self:clearParticleSave()
    self:saveCurrentWorldAndChangeWorld(name)

    self.map:neatenAllCells()
  end
end
--------------------------------------------------------
function G_stateGame:clearBellData(name)
  if playerStats.bellTicks == nil then playerStats.bellTicks = {} end
  local root = self:getDungeonRootNameFromFilename(name)
  if root == nil then return end
  for i = 1, 999 do
    local padded = "-" .. string.format("%02i", i)
    local full_name = root .. padded
    if worldData.getWorldDataWithName(full_name) then
      playerStats.bellTicks[full_name] = 0
    else
      break
    end
  end
end
--------------------------------------------------------
function G_stateGame:changeDungeonLevelDeeper(name)
  playerStats.currentZoomRawWorldName = nil
  local data = self:getWorldDataWithName(name)
  assert(data, "No world named: " .. name)

  self:reportFormerPrisonersLeaving()

  local next_world_data = self:getWorldDataWithName(name)

  if self.currentWorldName == gOverworldName or self.currentWorldData.leadsTo then -- The two places that have entrances to the Relic Dungeons
    self:clearBellData(name)

    if next_world_data.canReturn == false then
      G_playSound("old-castle-door-open")
    end
  end

  if self.currentWorldData.isTower then
    self.tileScreenManager:startZoomOut()
    G_playSFXRSound("zoom_out")
  else
    self.tileScreenManager:startZoomIn()
    G_playSFXRSound("zoom_in")
  end

  self:clearParticleSave()
  self:saveCurrentWorldAndChangeWorld(name)
  self.map:neatenAllCells()

  if self.currentWorldData and self.currentWorldData.canReturn == false then
    G_playSound("old-castle-door-close")
  end

  if self.triggerData:findTriggerXYOnLevelWithActionAndData(self.currentWorldName, "hidden_creature", "sack_goblin") then
    self:addText("You sense a {col1}mischievous presence{white}!")
    G_playSound(tools.getRandomMemberUsingNormalRandom({"giggle1", "giggle2"}), 1, 0.8)
  end
end
-----------------------------------------------------------------------------
-- Must be called AFTER the playerStats table has been set up, or else the name is wrong
function G_stateGame:setupTetherBossFightLevel()
  local names             = {"Tarthus", "Caryon", "Anun", "Balatoth", "Hezreh"}
  local tile_replacements = {}
  tile_replacements["Tarthus"]  = "tileWolf"
  tile_replacements["Caryon"]   = "tileHarlequin"
  tile_replacements["Anun"]     = "tileDust"
  tile_replacements["Balatoth"] = "tileLady"
  tile_replacements["Hezreh"]   = "tileAngels"

  local seed = tools.getSeed()
  local run_count = self:getRunCount() or 0
  local new_seed = tools.createNumericCodeFromString(playerStats.name) + run_count
  tools.setSeed(new_seed)
  local altars = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "altar")
  altars = tools.getRandomisedArrayUsingToolRandom(altars)

  -- Get rid of all existing yells
  local yells = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "yell")
  for _, v in ipairs(yells) do
    self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, v.ID)
  end

  for i, v in ipairs(altars) do
    self.triggerData:addToLevel(self.currentWorldName, v.x, v.y, 2, "yell", names[i], "fnYellDouseAltar")

    for _, dir_xy in ipairs(tools.aroundNESW) do
      self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x + dir_xy[1], v.y + dir_xy[2], tile_replacements[names[i]])
    end
  end
  tools.setSeed(seed)
end


--------------------------------------------------------
-- You only get this flag if you killed the Tether and left the dungeon
function G_stateGame:hasKilledGods()
  return self.speechArea:isPropertyNonZero("killedGods")
end

--------------------------------------------------------
function G_stateGame:leaveRelicDungeon()
  -- Did a boss death already increase the successful run number? If not, do it now.
  if not self.currentWorldData.flagBossDeathAsASuccessfulRun then
    self:increaseSuccessfulRunNumberOfCurrentDungeon() -- Update the run number in playerStats
  end

  local just_killed_tether_and_left_dungeon = false
  if self.speechArea:isPropertyNonZero("killed_tether") and not self:hasKilledGods() then
    self.speechArea:setProperty("killedGods", 1)
    just_killed_tether_and_left_dungeon = true
  end

  local dungeon_name = self.currentWorldName
  local root_name = self:getDungeonRootNameFromFilename(dungeon_name)
  if root_name == nil then return end

  self:clearTempSave()
--  self:resetDungeonAndIncreaseRunCount(dungeon_name)
  self.runningTime = 0
  self.tileScreenManager:startZoomOut()

  local exit_to = worldData.getWorldDataWithName(root_name .. "-01")
  assert(exit_to, "Could not find dungeon based on root name: " .. root_name)
  local exit_to_name = exit_to.entrance or gOverworldName

  if just_killed_tether_and_left_dungeon then
    self:setEndgameWorld()
  end

  self:clearParticleSave()
  self:saveCurrentWorldAndChangeWorld(exit_to_name, nil, nil, "leave_dungeon")
  self:resetDungeonAndIncreaseRunCount(dungeon_name) -- Do AFTER the level change, because otherwise the save undoes the killing of the completed level

  -- Leave a major dungeon with your stats reset
--  self.actorManager.player:setHealth(playerStats.maxHealth)
  self.actorManager.player.poise    = playerStats.maxPoise
  self.actorManager.player.energy   = playerStats.maxEnergy
  self.actorManager.player.isAflame = false
  self.actorManager.player.flame = 0
  self.actorManager.player.isBleeding = false
  self.actorManager.player.bleed = 0

  if not self.currentWorldData.isTown then
    self:killAllNonPlayerActors()
  end

  self:startWhiteFlash()
  self.tileScreenManager:addGeometricEffect("warp_out", self.actorManager.player.position.x, self.actorManager.player.position.y)
  G_playSFXRSound("zoom_out")

  if just_killed_tether_and_left_dungeon then
    self:openAlertBox("As you emerge from the gloom, you notice the Amber has gone.\nAnd something strange and bright hangs upon the horizon.", nil, nil, 400)
    self.alertBox:delay(2)
    self:openAlertBox("Could this be the 'Sun' of ancient times?\nYou wonder what else might have changed in the world!", nil, nil, 400)
  else
    self:updatePlayerStatsFromPlayerActor()
    self.alertBox:delay(2)
  end
end

--------------------------------------------------------
function G_stateGame:setEndgameWorld()
  calendar.worldDay = 0
  calendar.worldMoon = 0
  calendar.hasSunMoonCycle = true
  -- Remove all god-skills from the skill panel
  self.skillTree:removeAllSkillsFromShortcuts()
end

--------------------------------------------------------
-- TRIGGER EFFECTS
--------------------------------------------------------
function G_stateGame:teleportToBacktrackPosition()
  local teleports = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "backtrackPosition")
  local origin = nil
  for _, v in ipairs(teleports) do
    if v.data == 1 then
      origin = v
    end
  end

  if origin then
    local player = self.actorManager.player
    local x, y = self.actorManager:findNearbyWorldXYForCreatureWithName(self.actorManager.player.actorType, origin.x,
            origin.y)
    if x ~= nil then
      player:teleportTo(x, y, true)
      self.forceFOVRecalculation = true
      G_playSFXRSound("teleport")
    end
  end
end

--------------------------------------------------------
function G_stateGame:fnPotSmash(x, y, contents)
  self.particleManager:addParticleEffect("potion_splash", CVector(x, y))
  self.particleManager.game:explodeCrossWithArmLength(x, y, 1, 0, self.weaponData.useFX1, self.weaponData.useVar1) --, cause_id, gGlobals.genericAttemptedMurderFine)
end

--------------------------------------------------------
function G_stateGame:fnFallDownHole()
  self.runningTime = 0
  self.tileScreenManager:startZoomIn()

  G_playSFXRSound("zoom_in")

  local split = tools.splitString(self.currentWorldName, "-")
  assert(#split == 2, "Level name for dungeons needs to be hyphenated with a value at the end")
  local base_name = split[1]
  local level     = tonumber(split[2])
  local change    = 1
  if self.currentWorldData.isTower then change = -1 end

  local next_level_name = base_name .. "-" .. string.format("%02d", level + change)

  self:clearParticleSave()
  self:saveCurrentWorldAndChangeWorld(next_level_name, nil, nil, "fall") -- True at the end forces a randomisation of position
end

--------------------------------------------------------
function G_stateGame:fnDescend()
  self.runningTime = 0
  self.tileScreenManager:startZoomIn()

  G_playSFXRSound("zoom_in")

  local change = 1
  if self.currentWorldData.isTower then change = -1 end

  local split = tools.splitString(self.currentWorldName, "-")
  assert(#split == 2, "Level name for dungeons needs to be hyphenated with a value at the end")
  local base_name       = split[1]
  local level           = tonumber(split[2]) + change
  local next_level_name = ""

  if level == 0 then -- this should NEVER happen! You should not FALL OUT OF A DUNGEON!
    self:leaveRelicDungeon()
    return
  else
    next_level_name = base_name .. "-" .. string.format("%02d", level + change)
  end

  self:clearParticleSave()
  self:saveCurrentWorldAndChangeWorld(next_level_name, nil, nil, "fall") -- True at the end forces a randomisation of position
end

--------------------------------------------------------
function G_stateGame:fnRise()
  if self.currentWorldData.dungeonType == nil then
    self:addText("For some reason the scroll has no effect. Could it be your location?")
    return
  end

  local split = tools.splitString(self.currentWorldName, "-")
  assert(#split == 2, "Level name for dungeons needs to be hyphenated with a value at the end")
  local change = -1
  if self.currentWorldData.isTower then change = 1 end

  local base_name       = split[1]
  local level           = tonumber(split[2]) + change
  local next_level_name = ""
  if level == 0 then
    self:leaveRelicDungeon()
    return
  else
    next_level_name = base_name .. "-" .. string.format("%02d", level)
  end

  self.runningTime = 0
  self.tileScreenManager:startZoomOut()

  G_playSFXRSound("zoom_out")
  self:clearParticleSave()
  self:saveCurrentWorldAndChangeWorld(next_level_name, nil, nil, "rise") -- True at the end forces a randomisation of position
end

--------------------------------------------------------
function G_stateGame:fnCreateCreature(x, y, mon, item)
  if mon == nil then return "Addmon needs a monster name" end

  x, y, _ = self.actorManager:findNearbyWorldXYForCreatureWithName(mon, x, y)

  if x == nil then return "No room for monster: " .. mon end

  local actor = self.actorManager:addActor(mon, x, y, nil, nil)
  if actor == nil then
    return "Could not create monster: " .. mon
  end

  actor.availableTime = -12 -- pause the creature, briefly
  local found_enemy = actor:chooseEnemyTargetAndReturnIfVisible()

  if item and item ~= "" then
    if self:getObjectDataWithObjectType(item) then
      actor.carryingObject = item
    else
      return "No item named: " .. item
    end
  end
  return actor
end

--------------------------------------------------------
function G_stateGame:fnMap()
  self.tileScreenManager:addGeometricEffect("warp_turning_on", self.actorManager.player.position.x, self.actorManager.player.position.y)

  if self.currentWorldName == gOverworldName then
    self.map:revealWorldAreaAtXYWithRadius(self.actorManager.player.position.x, self.actorManager.player.position.y, 10)
    self.forceFOVRecalculation = true
    self:addText("The local area has been revealed!")
    return
  end

  self.map:revealWorldAreaAtXYWithRadius(self.actorManager.player.position.x, self.actorManager.player.position.y, 15)
  self.forceFOVRecalculation = true
  self:addText("The area has been revealed!")
end

------------------------------------------------------------
function G_stateGame:fnHealingStone()
  local x, y = self.actorManager.player.position.x, self.actorManager.player.position.y
  local targets = {}
  targets[#targets+1] = self.actorManager.player

  self.particleManager:addParticleEffect("healing", self.actorManager.player.position)

  if not self:isWorldOutside() then
    for _, dir_xy in ipairs(tools.aroundNESW) do
      local x2, y2 = x + dir_xy[1], y + dir_xy[2]

      self.particleManager:addParticleEffect("healing", CVector(x2, y2), 0)

      local target = self.actorManager:getKillableActorAtWorldXY(x2, y2)
      if target then
        targets[#targets+1] = target
      end
    end
  end

  for _, target in ipairs(targets) do
    target:alterHealthAndDieIfAppropriate(math.floor(target.maxHealth * 0.75))
    target:forceAwake()
  end

  G_playSFXRSound("healing")
end
------------------------------------------------------------
function G_stateGame:fnEMP()
  local x, y = self.actorManager.player.position.x, self.actorManager.player.position.y
  local targets = {}

  if not self:isWorldOutside() then
    for _, dir_xy in ipairs(tools.aroundNESW) do
      local x2, y2 = x + dir_xy[1], y + dir_xy[2]

      self.particleManager:addParticleEffect("sparks", CVector(x2, y2), 0)

      local target = self.actorManager:getCreatureAtMapXY(x2, y2)

      if target and target.actorData.isMachine then
        targets[#targets+1] = target
      end
    end
  end

  local ignore_resistance = true
  for _, target in ipairs(targets) do
    target:alterStatusEffectFractionAndReturnIfAffected("stun", 1, nil, nil, ignore_resistance)
  end

  self:startWhiteFlash()
  G_playSound("sparks_long", 1, 1)
end

------------------------------------------------------------
function G_stateGame:revealTallThingsOnMap(pos, r)
  local min_height = 3
  self.tileScreenManager:addGeometricEffect("peer", pos.x, pos.y)

  if self.currentWorldName == gOverworldName then
    self.map:revealWorldAreaOverHeightAtXYWithRadius(pos.x, pos.y, min_height, r)
    self.forceFOVRecalculation = true
    self:addText("You peer into the ship's {col1}Lens{white}.")
    return
  end
end


--------------------------------------------------------
function G_stateGame:fnTeleport()
  local teleported = false
  local teleports = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "teleportPosition")
  G_PreRandomFunctionName = "fnTeleport"

  if teleports == nil or #teleports == 0 then return end

  for i, v in ipairs(teleports) do
    if v.x == self.actorManager.player.position.x and v.y == self.actorManager.player.position.y then
      table.remove(teleports, i) -- Yes, doing this is bad, but I'm breaking out immediately, so relax
      break
    end
  end

  local t = tools.getRandomArrayEntryUsingToolRandom(teleports)

  local x, y = nil, nil

  if t ~= nil then
    x, y = self.actorManager:findNearbyWorldXYForCreatureWithName(self.actorManager.player.actorType, t.x, t.y)

    if t.x ~= x or t.y ~= y then -- We've been offset for some reason: presumably because a creature is here
      local blocker = self.actorManager:getCreatureAtWorldXY(t.x, t.y)
      if blocker then
        blocker:forceToXY(x, y) -- Force the blocker to the position we were going to teleport the player to
        x = t.x -- Re-establish the teleporter as the desired teleport position
        y = t.y
      end
    end

    if x then teleported = true end
  end

  -- Not sure when this 'teleport in town only' is *ever* used!
  if not teleported then
    if self.currentWorldData.isTown then
      x, y = self.actorManager:findRandomTeleportXYWithinArea(self.actorManager.player, self.currentWorldData.minX, self.currentWorldData.minY, self.currentWorldData.maxX, self.currentWorldData.maxY)

      if x and y and (x ~= self.actorManager.player.position.x or y ~= self.actorManager.player.position.y) then
        teleported = true
      end
    end
  end

  if teleported then
    self.actorManager.actionClass.drawParticleTrail(self.actorManager.player.position, CVector(x, y), "line")
    self.actorManager.player:teleportTo(x, y)
    G_playSFXRSound("teleport")
    self:startWhiteFlash()
    self.forceFOVRecalculation = true

    self.actorManager:performActionWithActor("wait", self.actorManager.player)
  end
end

--------------------------------------------------------
function G_stateGame:fnAmberActor(actor)
  actor:alterStatusEffectFractionAndReturnIfAffected("mad", 1.2)
  self:explodeRandomAreaAroundXY(self.actorManager.player.position.x, self.actorManager.player.position.y, 4, "mad", nil,
      nil, nil)
end

--------------------------------------------------------
function G_stateGame:fnGas(actor, trap_type)
  self.particleManager:addParticleEffect("dust", CVector(actor.position.x, actor.position.y), 0, nil)

  local positions = tools.around9
  local target_array = {}
  for _, v in ipairs(positions) do
    local wx, wy = actor.position.x + v[1], actor.position.y + v[2]

    local w, s, f = self.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(wx, wy)
    if w or s or f then
      target_array[#target_array + 1] = self.actorManager:getCreatureAtWorldXY(wx, wy)
    end
  end

  local wd = self:getObjectDataWithObjectType(G_Globals.gasTrapTypeData[trap_type].weapon)
  if target_array ~= nil and #target_array ~= 0 then
    for _, target in ipairs(target_array) do
      self.actorManager.actionClass.weaponDamage(nil, nil, target, wd, 0)
    end
  end

  local volume = self.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("dust", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

--------------------------------------------------------
function G_stateGame:fnPoison(actor, trap_type)
  local positions = tools.around9
  local target_array = {}
  for _, v in ipairs(positions) do
    local wx, wy = actor.position.x + v[1], actor.position.y + v[2]

    local w, s, f = self.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(wx, wy)
    if w or s or f then
      target_array[#target_array + 1] = self.actorManager:getCreatureAtWorldXY(wx, wy)
      self.particleManager:addParticleEffect("poison", CVector(wx, wy), 0, nil)
    end
  end

  local wd = self:getObjectDataWithObjectType("poison_element")

  if trap_type == "player_poison" then
    wd = self:getObjectDataWithObjectType("player_poison_trap_element")
  end

  if target_array ~= nil and #target_array ~= 0 then
    for i, target in ipairs(target_array) do
      self.actorManager.actionClass.weaponDamage(nil, nil, target, wd, 0)
    end
  end

  local volume = self.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("dust", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

--------------------------------------------------------
-- Only used via console
function G_stateGame:fnAmberXY(x, y)
  self:explodeRandomAreaAroundXY(x, y, G_Globals.amberTrapEffectRadius, "mad", nil, nil, nil)
  G_playSFXRSound("hit", self:getVolumeOfSoundFromVector(CVector(x, y)))
end

--------------------------------------------------------
function G_stateGame:fnFlameActor(actor)
  actor:alterStatusEffectFractionAndReturnIfAffected("flame", 1.2)
end

---------------------------------------------
function G_stateGame:fnSetProperty(data, actor)
  if not actor.isPlayer then return end
  if data == nil then return end
  self.speechArea:setProperty(data, true)
end
---------------------------------------------
function G_stateGame:fnUnlockWithPlate(data, actor)
  if not actor.isPlayer then return end
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(actor.position.x, actor.position.y)
  local root = self.map:getRootAtMapXYZeroIndexed(mx, my)
  if root ~= "plateOff" then return end

  self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "plateOn")

  local unlock_tile_data = nil
  local lock_exists = true
  local doors = self.triggerData:findTriggerDataOnLevelWithActionAndData(self.currentWorldName, "locked_door", data)
  for _, v in ipairs(doors) do
    local dmx, dmy = v.x, v.y

    if dmx then
      dmx, dmy = self.map:convertWorldXYToMapXYZeroIndexed(dmx, dmy)
      local current = self.map:getRootAtMapXYZeroIndexed(dmx, dmy)
      unlock_tile_data = CCellData.unlockTileData[current]
      if unlock_tile_data then
        lock_exists = true
        assert(unlock_tile_data, "No unlock data for tile type: " .. current)
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, unlock_tile_data.tile) -- Unlock the door
        local cell = self.map:getCellXYZeroIndexed(dmx, dmy)
        cell.doorAndGateOpenTime = 0
      end
    end
    -- And now delete the trigger, too
    self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, v.ID)
  end

  if not lock_exists then
    if not actor.isDeaf then
      self:addText("You hear gears grind, but nothing more.")
    end
    return
  end

  if actor.isPlayer then
    if unlock_tile_data then
      self:addText(unlock_tile_data.text)
    else
      self:addText("You feel gears turn beneath the floor.")
    end
  elseif actor:getIsVisibleToPlayer() then
    self:addText("YOu feel gears turn beneath the floor.")
  end

  actor:sayWithoutQuotes("<Clank!>") -- +1 on the countdown because we want it to go 3, 2, 1, and not 2, 1, 0

  G_playSFXRSound("door")
end

--------------------------------------------------------
function G_stateGame:fnUnlockWhenAllEnemiesDead(data)
  if data == nil then return end
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(data.x, data.y)
  local root = self.map:getRootAtMapXYZeroIndexed(mx, my)

  self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, data.ID)

  local unlock_data = CCellData.unlockTileData[root]
  if unlock_data == nil then return end
  self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, unlock_data.tile)
  return true
end

--------------------------------------------------------
function G_stateGame:isThisATrapType(t)
  if t == "summon" then return true end

  for k, v in pairs(G_Globals.trapTypeChoices) do
    if k == t then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:getDungeonDepth()
  local name_and_level = tools.splitString(self.currentWorldData.name, "-")

  if #name_and_level == 2 then
    local n = tonumber(name_and_level[2])
    if n then return n end
  end
  return 0
end

function G_stateGame:getDungeonDepthFromFilename(name)
  local name_and_level = tools.splitString(name, "-")

  if #name_and_level == 2 then
    local n = tonumber(name_and_level[2])
    if n then return n end
  end
  return 0
end

--------------------------------------------------------
-- Look around for other summon sigils
local gSummonTrapCreatures = { albino_beetle = 5, bug_eye = 5, lightwarden = 5, gazer = 5, amberghast = 5 }

function G_stateGame:fnActivateSummonSigils(actor, max_number)
  local summon_positions = {}
  for i = 1, 25 do
    local ofx = G_SpiralTable[i][1] + actor.position.x
    local ofy = G_SpiralTable[i][2] + actor.position.y

    if self.map:isPositionInMapXYZeroIndexed(ofx, ofy) and self.map:getRootAtMapXYZeroIndexed(ofx, ofy) == "summonSigilOff" then
      local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAndDataAtXYZeroIndexed(self.currentWorldName, ofx, ofy, "fnTrap", "summon")
      if trigger then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(ofx, ofy, "summonSigilOn")
        self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
        self.activeTrapXYDictionary[ofx .. ":" .. ofy] = nil

        if not self.actorManager:getCreatureAtWorldXY(ofx, ofy) then
          summon_positions[#summon_positions + 1] = { x = ofx, y = ofy }
        end
      end
    end
  end

  max_number = max_number or #summon_positions
  local count = 0

  local difficulty = self:getDungeonDepth() or 1

  for _, v in ipairs(summon_positions) do
    count = count + 1
    if count > max_number then break end

    local val = tools.random() * 0.25 + difficulty * 0.1
    local creature = tools.weightedChoiceWithNonRandom(gSummonTrapCreatures, val)
    local child = self.actorManager:addActor(creature, v.x, v.y)
    if not child then
      error("Could not summon via trap")
    end

    self.particleManager:addParticleEffect("bash_circle", child.position, 0, nil)
  end
  local volume = self.actorManager:getVolumeOfSoundFromActor(actor)

  if count > 0 then
    G_playSFXRSound("roar", 1)
  else
    G_playSFXRSound("buff_ends", 1)
  end
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

--------------------------------------------------------
function G_stateGame:fnTrap(data, actor, trigger, cannot_avoid)
  assert(trigger, "Requres trigger data")
  if actor.isFlying then return end
  if actor.isPlayer and actor:isSneaking() then return end

--  if not actor.isPlayer and trigger.data2 ~= "player" then return end

  local x, y   = actor.position.x, actor.position.y
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
  -- Don't worry about it if the trap is already tripped
  local root   = self.map:getRootAtMapXYZeroIndexed(mx, my)
  if root == "trapSpikesOn" or root == "trapdoorOpen" or root == "fire" or root == "deadEmbers" or root == "amberTrapOn" then return end

  local is_avoided = false
  local trap_name  = G_Globals.trapNames[data]

  -- Make allies avoid traps
  if actor.isFollowingPlayer and actor.faction == "player" then
    is_avoided = true
  end

  -- Make offscreen enemies avoid traps
  if actor.faction ~= "player" and not actor:getIsOnScreen() then
    is_avoided = true
  end

  if G_Globals.isTrapAvoidable[data] then
    is_avoided = is_avoided or actor:didAvoidTrap()
    if is_avoided and not cannot_avoid then
      if actor.isPlayer then
        self:addText("You narrowly avoid {col1}" .. trap_name .. "{white}!")
      elseif actor:getIsVisibleToPlayer() then
        self:addText(actor:getCapitalisedDisplayName() .. " narrowly avoids {col1}" .. trap_name .. "{white}!")
      end
      G_playSFXRSound("miss", self.actorManager:getVolumeOfSoundFromActor(actor))
      return
    end
  end

  if cannot_avoid then is_avoided = false end

  if data == "spikes" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "trapSpikesOn" then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "trapSpikesOn")
    if not is_avoided then
      if actor.isPlayer then
        self:addText("You trigger a {col1}spike trap{white}!")
      elseif actor:getIsVisibleToPlayer() then
        self:addText(actor:getCapitalisedDisplayName() ..  " triggers a {col1}spike trap{white}!")
      elseif not self.actorManager.player.isDeaf then
        self:addText("You hear a distant click")
      end
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
      self.activeTrapXYDictionary[mx .. ":" .. my] = nil
      actor:hitBySpikes()
      return
    end
  end

  if data == "trapdoor" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "trapdoorOpen" and not self.actorManager.player:isSneaking() then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "trapdoorOpen")
    G_playSFXRSound("door", self.actorManager:getVolumeOfSoundFromActor(actor))
    if actor.fallingTime == 0 then
      if actor.isPlayer then
        self:addText("You fall through a trapdoor!")
      elseif actor:getIsVisibleToPlayer() then
        self:addText(actor:getCapitalisedDisplayName() ..  " falls through a {col1}trapdoor{white}!")
      elseif not self.actorManager.player.isDeaf then
        self:addText("You hear a distant whoosh of air")
      end

      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
      self.activeTrapXYDictionary[mx .. ":" .. my] = nil
      actor.fallingTime = 1

      if actor and not (actor.isCorpse and actor.actorData.corpse) then
        G_playSFXRSound("fall", self.actorManager:getVolumeOfSoundFromActor(actor))
      end
      return
    end
  end

  if data == "flame" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "fire" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "embers" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "deadEmbers" then
    if not is_avoided then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "fire")
      if actor.isPlayer then
        self:addText("You trigger {col1}a flame trap{white}!")
      elseif actor:getIsVisibleToPlayer() then
        self:addText(actor:getCapitalisedDisplayName() ..  " triggers a {col1}flame trap{white}!")
      elseif not self.actorManager.player.isDeaf then
        self:addText("You hear a distant whoosh of flame")
      end
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
      self.activeTrapXYDictionary[mx .. ":" .. my] = nil
      self:explodeCrossWithArmLength(x, y, 1, 0, "flame", nil, nil, nil)

      G_playSFXRSound("dust", self.actorManager:getVolumeOfSoundFromActor(actor))
    end
    return
  end

  if data == "amber" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "amberTrapOn" then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "amberTrapOn")
    if not is_avoided then
      if actor.isPlayer then
        self:addText("You trigger {col1}an amber trap{white}!")
      elseif actor:getIsVisibleToPlayer() then
        self:addText(actor:getCapitalisedDisplayName() ..  " triggers an {col1}amber trap{white}!")
      elseif not self.actorManager.player.isDeaf then
        self:addText("You hear a distant hiss of gas")
      end
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
      self.activeTrapXYDictionary[mx .. ":" .. my] = nil
      self:explodeRandomAreaAroundXY(x, y, G_Globals.amberTrapEffectRadius, "mad", nil, nil, nil)
    end
    return
  end

  if (data == "poison" or data == "player_poison") and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "amberTrapOn" then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "amberTrapOn")
    if not is_avoided then
      if actor.isPlayer then
        self:addText("You trigger {col1}a poison trap{white}!")
      elseif actor:getIsVisibleToPlayer() then
        self:addText(actor:getCapitalisedDisplayName() ..  " triggers a {col1}poison trap{white}!")
      elseif not self.actorManager.player.isDeaf then
        self:addText("You hear a distant hiss of gas")
      end

      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
      self.activeTrapXYDictionary[mx .. ":" .. my] = nil
      self:fnPoison(actor, data)
    end
    return
  end

  if data == "summon" and self.map:getRootAtMapXYZeroIndexed(mx, my) == "summonSigilOff" then
    self:fnActivateSummonSigils(actor)
    return
  end

  -- Gas traps
  local gas_trap_on_graphic = "amberTrapOn"
  for k, v in pairs(G_Globals.gasTrapTypeData) do
    if data == k then
      local name = G_Globals.gasTrapTypeData[data].name
      if self.map:getRootAtMapXYZeroIndexed(mx, my) ~= gas_trap_on_graphic then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, gas_trap_on_graphic)

        if not is_avoided then
          self:fnGas(actor, data)
          self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
          self.activeTrapXYDictionary[mx .. ":" .. my] = nil
        end
        break
      end
    end
  end
end

---------------------------------------------------------------------------------------------
function G_stateGame:cleanUpNomanStatues()
  local kill_list = {}
  local all_triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "statue")
  for _, t in ipairs(all_triggers) do
    local actor = self.actorManager:getCreatureAtWorldXY(t.x, t.y) -- there should only be one
    if not actor then
      self.map:setCellAndNavigationAtWorldPositionXYIfPossible(t.x, t.y, "floor")
      self.map:setVisibilityAtWorldXYZeroIndexed(t.x, t.y, true)
      kill_list[#kill_list + 1] = t
    end
  end

  while #kill_list > 0 do
    self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, kill_list[#kill_list].ID)
    table.remove(kill_list, #kill_list)
  end
end

---------------------------------------------------------------------------------------------
function G_stateGame:updateStatueClocksNearXY(tick)
  local waking_distance_to_statue = 2
  local player = self.actorManager.player
  local x, y = player.position.x, player.position.y
  -- CHANGE THIS TO LOOK FOR NOMAN ACTORS INSTEAD
  local all_triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "statue")
  local kill_list = {}
  for _, t in ipairs(all_triggers) do
    local dx = math.abs(x - t.x)
    local dy = math.abs(y - t.y)
    if dx <= waking_distance_to_statue and dy <= waking_distance_to_statue then
      if not t.data then t.data = 0 end
      t.data = t.data + tick
      local actor = self.actorManager:getCreatureAtWorldXY(t.x, t.y) -- there should only be one

      if actor then
        local countdown = (G_Globals.ticksUntilStatueAwakens - t.data) / 8 -- Convert the 'counting up' to a 'count down'
        if countdown == math.floor(countdown) then
          G_playSFXRSound("blorp")
          actor:say(countdown) -- +1 on the countdown because we want it to go 3, 2, 1, and not 2, 1, 0
        end

        if t.data >= G_Globals.ticksUntilStatueAwakens then
          self:addText("The statue comes to life!")
          self.map:setCellAndNavigationAtWorldPositionXYIfPossible(t.x, t.y, "deadEmbers")
          self.map:setVisibilityAtWorldXYZeroIndexed(t.x, t.y, true)
          actor.isAway = false
          actor:setRecoilTime(12) -- Make it judder a bit
          actor.isVisible = true
          actor.fade = 100
          self.particleManager:addParticleEffect("big_smoke", CVector(t.x, t.y), nil)
          G_playSFXRSound("machine_activates")
          kill_list[#kill_list + 1] = t
        end
      end
    else
      t.data = 0 -- Reset the statue
    end
  end

  local trap = 100 -- Stop this trying to run infinitely for some bizarre reason (I'm getting infinite loops somewhere in Noman code)
  while #kill_list > 0 do
    trap = trap - 1
    self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, kill_list[#kill_list].ID)
    table.remove(kill_list, #kill_list)
    if trap == 0 then break end
  end
end

---------------------------------------------------------------------------------------------
function G_stateGame:revealHiddenCreatureFromTriggerAtXY(wx, wy, id)
  local trigger = self:getTriggerWithActionAtXYZeroIndexed(wx, wy, "hidden_creature")
  if trigger then
    local actor = self.actorManager:addActor(trigger.data, wx, wy)

    assert(actor, "Actor failed to generate!")
    self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)

    local str = tools.getRandomMemberUsingNormalRandom(actor.actorData.alertStrings or {})
    if str then
      actor:say(str, nil, {1,1,1,1})
    end

    self.particleManager:addParticleEffect("wood_chunks", CVector(wx, wy))

    if id and id == 0 then
      G_playSFXRSound("surprise")
      self:startWhiteFlash()
      self:addText("Something bursts out of the container!")
    end

    return true
  end
  return false
end

-------------------------------------------------------
function G_stateGame:breakCellAtWorldXY(wx, wy, id)
  local x, y = self.map:convertWorldXYToMapXYZeroIndexed(wx, wy)
  local c = self:revealHiddenCreatureFromTriggerAtXY(wx, wy, id)
  local r = self:breakCellAtMapXY(x, y, id)

  -- If a creature is in a closed barrel, you want to DESTROY the barrel completely and reveal the creature, NOT merely open it and have the creature sitting on top
  if c and r then -- If we changed the tile and a creature was revealed, break the cell again
    r = self:breakCellAtMapXY(x, y, id)
  end

  return r
end

---------------------------------------------------------------------------------------------
function G_stateGame:breakCellAtMapXY(x, y, id)
  local wx, wy = self.map:convertMapXYToWorldXY(x, y)
  local cell   = self.map:getCellXYZeroIndexed(x, y)
  assert(cell ~= nil, "No cell at position: " .. x .. ", " .. y)
  local cell_data      = CCellData.cellTypeArray[cell.typeIndex]
  local cell_name      = cell_data.name
  local breakable_data = CCellData.cellBreakableData[cell_name]
  if not breakable_data then return false end
  local change = CCellData.cellChange[cell_data.name]
  if change == nil then return false end

  if self.currentWorldName == "Zoom" and not self.worldEventManager.isWorldEventAtThisZoomPosition() then
    local index = self:getIndexCodeFromZoomPosition()
    if cell_name == "chestOpen" then
      playerStats.artifactChestPositionsState[index] = "broken"
    elseif cell_name == "crateOpen" or cell_name == "barrelOpen" then
      if playerStats.ruinContainerPositionsStates == nil then playerStats.ruinContainerPositionsStates = {} end
      if playerStats.ruinContainerPositionsStates[index] == nil then playerStats.ruinContainerPositionsStates[index] = {} end
      playerStats.ruinContainerPositionsStates[index][x .. ":" .. y] = "broken"
    end
  end

  local force_geometric = true
  self:addCommotionXYSize(wx, wy, G_Globals.breakingThingsCommotionSize, id, nil, nil, nil, force_geometric)

  if change == "fire" then
    self.map:setFireAtMapXYZeroIndexed(x, y)
  else
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, change)
  end

  local particles = breakable_data.particle
  if type(particles) ~= "table" then particles = { particles } end

  for _, v in ipairs(particles) do
    self.particleManager:addParticleEffect(v, CVector(wx, wy), nil)
  end

  local status_changes = breakable_data.statusChanges
  if status_changes and #status_changes > 0 then
    for _, s in ipairs(status_changes) do
      self.actorManager:alterStatusChangesInSquaresNearWorldXY(wx, wy, s.statusChange, s.amount)
    end
  end

  local fn      = breakable_data.fn
  local fn_data = breakable_data.fnData

  if fn then
    assert(G_stateGame[fn], "Could not find function referred to in cellBreakableData: " .. fn)
    G_stateGame[fn](self, wx, wy, fn_data)
  end

  self.forceFOVRecalculation = true

  return true
end

----------------------------------------
function G_stateGame:flameLocation(x, y)
  self.particleManager:addParticleEffect("burn_up_non_step_time", CVector(x, y))
  self.actorManager:alterStatusChangesInSquaresNearWorldXY(x, y, "flame", 1)
  self.map:setFireAtMapXYZeroIndexed(x, y)
end

----------------------------
function G_stateGame:getVolumeOfSoundFromVector(v)
  if v == nil then return 0 end
  local dist = (self.actorManager.player.position - v):magnitude()
  return math.pow(1 - math.min(1, dist / 16), 2)
end

--------------------------------------------------------
function G_stateGame:forceTriggerTrapAtXY(data, x, y)
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)

  if data == "spikes" then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "trapSpikesOn")
    return true
  elseif data == "trapdoor" then
    if self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "trapdoorOpen" then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "trapdoorOpen")
    end
    return false -- do not remove trap
  elseif data == "flame" then
    if self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "fire" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "embers" and self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "deadEmbers" then
      self:explodeCrossWithArmLength(x, y, 1, 0, "flame", nil, nil, nil)
      return true
    end
  elseif data == "amber" then
    if self.map:getRootAtMapXYZeroIndexed(mx, my) ~= "amberTrapOn" then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "amberTrapOn")
      self:explodeRandomAreaAroundXY(x, y, G_Globals.amberTrapEffectRadius, "mad", nil, nil, nil)
      return true
    end
  end
  return false -- do not remove trap
end

--------------------------------------------------------
-- Find all the doors here and swap them out with BossDoors (trigger id = 0)
function G_stateGame:lockWithBoss()
  G_playSFXRSound("door")
  -- Lock all doors in this room and teleport every follower to a blank space nearby if they are on a door
  local list = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "firewall")
  for _, v in ipairs(list) do
    self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, "ward")
  end
end
--------------------------------------------------------
function G_stateGame:removeWards()
  for y = self.currentWorldData.minY, self.currentWorldData.maxY do
    for x = self.currentWorldData.minX, self.currentWorldData.maxX do
      local root = self.map:getRootAtMapXYZeroIndexed(x, y)
      if root == "ward" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "embers")
        self.tileScreenManager:addGeometricEffect("warp_turning_on", x, y)
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:unlockWithBoss()
  local unlocked_things = false

  local fires = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "firewall")
  for _, v in ipairs(fires) do
    self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, "embers")
  end

  for y = self.currentWorldData.minY, self.currentWorldData.maxY do
    for x = self.currentWorldData.minX, self.currentWorldData.maxX do
      local root = self.map:getRootAtMapXYZeroIndexed(x, y)
      if root == "staticFire" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "embers")
      end

      if root == "ward" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "embers")
      end
    end
  end

  self.actorManager:killAllEnemies()

  -- Get a list of all triggers in the area
  local list = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "locked_door")
  for _, v in ipairs(list) do
    local dmx, dmy = v.x, v.y
    if dmx then
      dmx, dmy = self.map:convertWorldXYToMapXYZeroIndexed(dmx, dmy)
      local root = self.map:getRootAtMapXYZeroIndexed(dmx, dmy)
      if root == "doorLocked" or root == "doorLocked2" or root == "doorMetal" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, "doorClosed") -- Unlock the door
      end
      local cell = self.map:getCellXYZeroIndexed(dmx, dmy)
      cell.doorAndGateOpenTime = 0
      unlocked_things = true
    else
      assert("Cannot find trigger of type 'locked_door' and tag '0'.")
    end
  end

  list = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "container")
  for _, v in ipairs(list) do
    local dmx, dmy = v.x, v.y

    if not self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, dmx, dmy, "locked_chest") then
      if dmx then
        dmx, dmy = self.map:convertWorldXYToMapXYZeroIndexed(dmx, dmy)
        if self.map:getRootAtMapXYZeroIndexed(dmx, dmy) == "chestLocked" then
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, "chestClosed") -- Unlock the chest
          unlocked_things = true
        end
      end
    end
  end

  if unlocked_things then
    self:addText("You hear something unlock nearby!")
    G_playSFXRSound("door")
  end
end

--------------------------------------------------------
function G_stateGame:removeShipPosition(x, y)
  if playerStats.lastShipPositions == nil then
    playerStats.lastShipPositions = {}
    return
  end

  for i, v in ipairs(playerStats.lastShipPositions) do
    if v.x == x and v.y == y then
      table.remove(playerStats.lastShipPositions, i)
      return -- Safe, as we only do one!
    end
  end
end

--------------------------------------------------------
function G_stateGame:setLastShipPosition(x, y)
  playerStats.lastShipPositions = {}
  playerStats.lastShipPositions[1] = {x = x, y = y }
  playerStats.shipOwned = true
end

--------------------------------------------------------
function G_stateGame:overwriteLastShipPosition(x, y)
  -- Fix up ship positions that accidentally began on zero
  if playerStats.lastShipPositions[0] then
    playerStats.lastShipPositions[1] = tools.deepcopy(playerStats.lastShipPositions[0])
    playerStats.lastShipPositions[0] = nil
    return
  end

  playerStats.lastShipPositions[1] = {x = x, y = y }
end

--------------------------------------------------------
function G_stateGame:parkShip()
  local ship = self.actorManager:getNearestPlayerShip() -- Only works on Overworld
  if not ship then
    return
  end

  self.actorManager:destroyAllEnemyShips() -- Fixes the bug where a ship can be parked in YOUR slot, which is just rude

  local pos = self.actorManager.player.position

  local trig = self:getNearestValidParkTrigger(pos.x, pos.y) --  self:calculateOverworldXYPosition())
  if trig then
    self:removeShipPosition(ship.position.x, ship.position.y)
    ship:forceToXY(trig.x, trig.y)
    ship.isBeingBoarded = false
    self:setLastShipPosition(trig.x, trig.y)

    if self:isXYNextToTown(trig.x, trig.y) then
      if playerStats.shipHealth < playerStats.shipMaxHealth then
        ship.health = ship.actorData.health
        playerStats.shipHealth = playerStats.shipMaxHealth
        self:addText("Your ship will be repaired while docked here.")
      else
  --      self:addText("Your ship is docked.")
      end
    end
    return true
  end
  return false
end

--------------------------------------------------------------------------------
function G_stateGame:isXYNextToTown(x, y)
  for _, v in ipairs(worldData.data) do
    if v.x and v.isTown then
      local d = math.abs(v.x - x) + math.abs(v.y - y)
      if d == 1 then
        return true
      end
    end
  end
  return false
end

--------------------------------------------------------------------------------
function G_stateGame:calculateOverworldXYPosition()
  local x = self.actorManager.player.position.x
  local y = self.actorManager.player.position.y

  local t = self:loadCheckpoint()
  if t and t.name == gOverworldName then
    x = t.x
    y = t.y

    if t.lastShipX and t.lastShipY then
      self:overwriteLastShipPosition(t.lastShipX, t.lastShipY)
    end
  end

  assert(x, "Could not find valid location in overworld for returning player")

  return x, y
end

--------------------------------------------------------------------------------
function G_stateGame:getNearestValidParkTrigger(x, y)
  local all_park_positions = self.triggerData:getAllTriggersWithAction(gOverworldName, "park")

  local nearest_dist  = 9999999
  local nearest_index = nil

  for i, v in ipairs(all_park_positions) do
    local dist = math.abs(v.x - x) + math.abs(v.y - y)
    if dist < nearest_dist then
      nearest_dist = dist
      nearest_index = i
    end
  end

  if nearest_index == nil then return nil end
  return all_park_positions[nearest_index]
end

--------------------------------------------------------
-- This looks for the nearest parking spot in the Overworld to a given position and updates the LastShipPosition
function G_stateGame:rescueShip()
  -- First find where the player is in the outside world
  local x = nil
  local y = nil

  local do_it = false
  -- Only needs to add a ship to the lastShipPositions array if you're IN one (because currently aren't in the array)
  if self:isWorldOutside() and self.actorManager.player.isSailing then
    do_it = true
    if playerStats.lastShipPositions == nil or #playerStats.lastShipPositions == 0 then -- No parked ships
      x = self.actorManager.player.position.x
      y = self.actorManager.player.position.y
      self.alertBox:delay(2)
    end
  end

  local t = self:loadCheckpoint()
  if t and t.name == gOverworldName then
    if t.lastShipX and t.lastShipY then
      self:overwriteLastShipPosition(t.lastShipX, t.lastShipY)
      return true
    end

    -- Plonk in the values of the last known world coordinate
    x = t.x
    y = t.y
  end

  -- You were killed while zoomed into a ship
  if not self:isWorldOutside() and self.actorManager.player.isSailing then
    do_it = true
  end

  if playerStats.lastShipPositions ~= nil and #playerStats.lastShipPositions > 0 then -- No parked ships
    self.postDeathMessage = "You died with an anchored ship.\nShip locations may be found by checking your {col1}Map{white}, or reset to a dock by entering a coastal {col1}Town{white}."
  end

  if not do_it then return false end

  if playerStats.lastShipPositions == nil or #playerStats.lastShipPositions == 0 then -- No parked ships
    self.postDeathMessage = "Your ship may have drifted after your defeat!\nYou can find it by checking your {col1}Map{white} for a ship icon, using {col1}Call{white} at a {col1}Jetty{white}, or {col1}Exiting a town{white}."
  end

  local trig = self:getNearestValidParkTrigger(x, y)

  if trig then
    self:setLastShipPosition(trig.x, trig.y)
    return true
  end
  return false
end

--------------------------------------------------------
-- Note: entering a dungeon does not use this!
function G_stateGame:zoomIn(silent)
  self:clearParticleSave()

  playerStats.currentZoomRawWorldName = nil

  self.runningTime = 0
  self.tileScreenManager:startZoomIn()
  --  local is_same_as_last_zoom = playerStats.preZoomWorldPositionX == self.zoomX and playerStats.preZoomWorldPositionY == self.zoomY

  LogInfo("Zoom: " .. self.zoomX .. "," .. self.zoomY)
  playerStats.preZoomWorldName      = self.currentWorldName
  playerStats.preZoomWorldPositionX = self.zoomX
  playerStats.preZoomWorldPositionY = self.zoomY
  LogInfo("Setting pre-zoom: " .. playerStats.preZoomWorldPositionX .. ", " .. playerStats.preZoomWorldPositionY)

  local is_amber                    = self:getIsAmberAtPlayerPosition()
  if not silent then
    G_playSFXRSound("zoom_in")
  end

  if self.currentWorldName == gOverworldName then
    playerStats.isOverworldLocationAGeneratedRuin = self:isMinorRuinAtWorldXY(self.zoomX, self.zoomY)
  end

  local tear_exists = self:isTearAtWorldXY(self.zoomX, self.zoomY)

  -- A pre-built zoom location
  if self:zoomToLocationTriggerAtPositionXYIfFound(self.zoomX, self.zoomY) then
    if not G_NoAmber and not self:hasKilledGods() then
      if is_amber and self.currentWorldData.allowAmber then
        self.map:setZoomMapAmber(self.zoomX, self.zoomY, self.weather.amberFraction)
      elseif self.currentWorldData.dungeonType == nil then
        self.map:clearAmber()
      else
        -- A dungeon, so leave amber alone
        if self.currentWorldData.canReturn == false then
          self:addText("The dungeon entrance locks behind you.")
        end
      end
    end

    -- Add specific enemies to guard tears
    if tear_exists then
      -- TODO: Make this enemy dormant if the puzzle has not been solved
      local is_dormant = true
      if not self:spawnEnemyOnTileTypeFromSetOnZoomedInMap("tear_guardian", { "bones" }, is_dormant) then
        self:spawnEnemyOnTriggerOnZoomedInMap("tear_guardian", "areaTrigger", "spawnDormant", is_dormant)
      end
    end
  else -- Not a pre-built zoom location
    local cell_root = self.map:getRootAtWorldXYZeroIndexed(self.actorManager.player.position.x, self.actorManager.player.position.y)

    local filename = SAVE_PATH .. "/" .. ZOOM_CREATURE_EXTENSION
    fs.remove(filename)
    self:createZoomedWorld(self.zoomX, self.zoomY)
    local herb_exists        = self:isHerbAtWorldXY(self.zoomX, self.zoomY)
    local berry_exists       = self:isBerryAtWorldXY(self.zoomX, self.zoomY)
    local food_animal_exists = self:isFoodAnimalAtWorldXY(self.zoomX, self.zoomY)
    local sleathen_exists    = self:isSleathenAtWorldXY(self.zoomX, self.zoomY)
    local kindling_exists    = self:isKindlingAtWorldXY(self.zoomX, self.zoomY)
    local ruin_exists        = G_DebugForceRuin or playerStats.isOverworldLocationAGeneratedRuin
    local world_event_here   = self.worldEventManager.getWorldEventAtXY(self.zoomX, self.zoomY)

    self:saveCurrentWorldAndChangeWorld("Zoom", G_Globals.zoomedWorldStartX, G_Globals.zoomedWorldStartY)

    local world_data = worldData.getWorldDataWithName(playerStats.currentZoomRawWorldName)
    if world_data and world_data.isFamiliar then
      self.map:revealAll()
    end

    self.map:neatenAllCells()

    if world_event_here then
      self:createWorldEventScene(world_event_here)
    else
      -- Stop enemies being surprised when you're on a ship!
      if not self:spawnEnemiesOnZoomedInMap() then
        if not self.actorManager.player.isSailing and not ruin_exists and not self.actorManager.player:isNearPath() and tools.random() < G_Globals.wanderingMonsterChance then
          self:createWanderingMonsters()
          self:addText("Ambushed!")
          G_playSFXRSound("surprise")
        end
      end
    end

    local is_at_sea = false
    if playerStats.currentZoomRawWorldName == "ship-on-ship" or playerStats.currentZoomRawWorldName == "ship" or playerStats.currentZoomRawWorldName == "ship-on-shore" then
      self.actorManager:setAllEnemyTargets()
      self.actorManager.player.isGrappled = false
      self.actorManager.player.grappled = 0
      is_at_sea = true
    end

    if cell_root ~= "sea" and cell_root ~= "puddle" then
      -- Find all positions in this area that are walkable from the center
      local walkable_positions = self.map:getPositionsNavigableFromXY(G_Globals.defaultZoomX, G_Globals.defaultZoomY)
      if #walkable_positions < 6 then
        LogError("Could not find enough navigable positions for spawning herbs and kindling")
        return
      end

      if kindling_exists then
        local max_amount = CCellData.cellKindlingMax[cell_root] or 0
        if max_amount > 0 then
          self:spawnKindlingOnZoomedInMap(walkable_positions, self.zoomX, self.zoomY, max_amount)
        end
      end

      if herb_exists then
        self:spawnHerbsOnZoomedInMap(walkable_positions)
      end

      if berry_exists then
        self:spawnBerryOnZoomedInMap(walkable_positions)
      end

      if ruin_exists then
        local difficulty = 1
        local clone_ruin_data = tools.deepcopy(dungeonData["ruin"])
        local index = self:getIndexCodeFromZoomPosition()
        -- Remove monsters if the chest has been opened here
        local treasure_collected = (playerStats.artifactChestPositionsState[index] ~= nil)
        if treasure_collected then
          clone_ruin_data.monsterGroups = nil
          clone_ruin_data.miniBossProbs = nil
          clone_ruin_data.barracksMonsterGroup = nil
        end

        self.triggerData:deleteAllTriggersOnLevel(self.currentWorldName) -- Clear the loaded trigger data just in case
        local clip_rect = self:createChunkDungeonLevel(clone_ruin_data, nil, nil, difficulty)
        self:removePreviouslyOpenedLocks(self.currentWorldName)
        self:removePreviouslyPickedUpObjects(self.currentWorldName)
        if playerStats.bellTicks then playerStats.bellTicks[self.currentWorldName] = 0 end
        self:clearExitRow(clip_rect)
        self:processChestOnZoomedMap()      -- Remove treasure if it has already been collected
        self:processContainersOnZoomedMap() -- Remove crates and barrels if they have already been collected
        if treasure_collected then
          self:removeAllLockedDoors()
        end
      end

      if not is_at_sea then
        -- Spawn geese if you carry too many fish
        local fish = self.inventoryPanel:getObjectFromObjectType("fish")
        if fish then
          self:increasePlayerFunStat("fishCaught", 1)
          local amount = 1 + fish.count - G_Globals.fishGooseSummonAmount
          if amount > 0 then
            self:spawnWildlifeFromSetOnZoomedInMap({"evil_goose"}, math.min(5, amount))
          end
        end

        -- Spawn normal wildlife
        if not ruin_exists then
          G_PreRandomFunctionName = "spawning wildlife"
          self:spawnWildlifeFromSetOnZoomedInMap({ "hedgehog", "badger" }, math.max(0, tools.random(8) - 5))
        end

        -- Spawn fish positions
        if cell_root ~= "bridge" then
          self:spawnFishOnZoomedInMap()
        end

        if food_animal_exists then
          self:spawnWildlifeFromSetOnZoomedInMap({ "silverwolf", "doe", "buck", "boar", }, 1)
        end

        if sleathen_exists then
          self:spawnWildlifeFromSetOnZoomedInMap({ "sleathen" }, 1)
        end
      end
    end

    --  end
    if not G_NoAmber then
      if is_amber and self.currentWorldData.allowAmber and not self:hasKilledGods() then
        self.map:setZoomMapAmber(self.zoomX, self.zoomY, self.weather.amberFraction)
      else
        self.map:clearAmber()
      end
    end

    if not self.currentWorldData.isTown and self.currentWorldData.dungeonType == nil then
      self:tutorial("leave")
    end
  end

  -- Add fire if the player ship is on fire
  if playerStats.currentZoomRawWorldName == "ship" or playerStats.currentZoomRawWorldName == "ship-on-ship" then
    if self.actorManager.player.isAflame then
      local list = self.triggerData:findTriggersXYOnLevelWithAction(playerStats.currentZoomRawWorldName, "fire")
      list = tools.getRandomisedArrayUsingToolRandom(list)
      list = tools.getFirstElementsOfArray(list, 5)
      self.map:setAllCellsInXYArrayToTile(list, "fire")
    end
  end

  -- Add fire if the enemy ship is on fire
  if playerStats.currentZoomRawWorldName == "ship-on-ship" then
    if self.lastZoomInMonsterStatuses and table.contains(self.lastZoomInMonsterStatuses, "isAflame") then
      local list = self.triggerData:findTriggersXYOnLevelWithAction(playerStats.currentZoomRawWorldName, "fire2")
      list = tools.getRandomisedArrayUsingToolRandom(list)
      list = tools.getFirstElementsOfArray(list, 5)
      self.map:setAllCellsInXYArrayToTile(list, "fire")
    end
  end

  -- Ring the world in navigable, neutral material where appropriate
  if not self:isWorldOutside() and self.currentWorldData.dungeonType == nil and not self.currentWorldData.isTown then
    for x = self.currentWorldData.minX, self.currentWorldData.maxX do
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, self.currentWorldData.minY - 2, "deadEmbers")
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, self.currentWorldData.maxY + 2, "deadEmbers")
    end

    for y = self.currentWorldData.minY, self.currentWorldData.maxY do
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(self.currentWorldData.minX - 2, y, "deadEmbers")
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(self.currentWorldData.maxX + 2, y, "deadEmbers")
    end
  end
end

---------------------------------------------------------------------------------------------
local edge_tiles = {}
edge_tiles["treeSingle"] = true
edge_tiles["deadTreeSingle"] = true
edge_tiles["mountains"] = true
edge_tiles["sea"] = true
edge_tiles["lava"] = true

function G_stateGame:clearExitRow(rect)
  local _, potential_player_y = self:getSafeModifiedPositionForPlayer(G_Globals.defaultZoomX,  self.currentWorldData.maxY)
  if potential_player_y then
    for y = rect.y2, potential_player_y do
      for x = self.currentWorldData.minX, self.currentWorldData.maxX do
        local root = self.map:getRootAtMapXYZeroIndexed(x, y)
        if not CCellData.isFloor[root] and not edge_tiles[root] then
          self.map:setCellRootAndNeighboursAtWorldPositionIfPossibleXYZeroIndexed(x,y, "grass")
        end
      end
    end
  end

  for y = self.currentWorldData.minY, potential_player_y do
    local root = nil
    local x = nil
    x = rect.x1 - 1
    root = self.map:getRootAtMapXYZeroIndexed(x, y)
    if not CCellData.isFloor[root] and not edge_tiles[root] then
      self.map:setCellRootAndNeighboursAtWorldPositionIfPossibleXYZeroIndexed(x,y, "grass")
    end

    x = rect.x2
    root = self.map:getRootAtMapXYZeroIndexed(x, y)
    if not CCellData.isFloor[root] and not edge_tiles[root] then
      self.map:setCellRootAndNeighboursAtWorldPositionIfPossibleXYZeroIndexed(x,y, "grass")
    end
  end
end

---------------------------------------------------------------------------------------------
function G_stateGame:turnOnWarpGates()
  local teleports = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "warp")
  for k, v in ipairs(teleports) do
    self.map:setCellAndNavigationAtWorldPositionXYIfPossible(v.x, v.y, "warpOn")
    self.tileScreenManager:addGeometricEffect("warp_turning_on", v.x, v.y)
  end
end

--------------------------------------------------------
function G_stateGame:spawnEnemiesOnZoomedInMap()
  --  assert(self.zoomInMonsterGroupSpawnType,  "zoomInMonsterGroupSpawnType not set up prior to calling spawnEnemiesOnZoomedInMap")
  --  assert(self.zoomDirectionOfAttack,        "zoomDirectionOfAttack not set up prior to calling spawnEnemiesOnZoomedInMap")

  self.lastZoomInMonsterStatuses = {}
  local dir = self.zoomDirectionOfAttack
  local did1, did2 = nil, nil
  -- Create the monsters attacking this tile if there is a trader on it
  if self.zoomInSecondaryGroupToCreate then
    did1 = self.actorManager:spawnGroupWithNameDirectionAndStatuses(self.zoomInSecondaryGroupToCreate, dir, self.zoomInSecondaryMonsterStatusChanges, nil, self.zoomInUniqueIDHealthFractions)
    self.lastZoomInMonsterStatuses = tools.deepcopy(self.zoomInSecondaryMonsterStatusChanges)
    dir = 0
  end

  -- Otherwise just create the standard spawn
  if self.zoomInMonsterGroupSpawnType then
    self.lastZoomInMonsterStatuses = tools.joinArrays(self.lastZoomInMonsterStatuses, self.zoomInMonsterStatusChanges)
    did2 = self.actorManager:spawnGroupWithNameDirectionAndStatuses(self.zoomInMonsterGroupSpawnType, dir, self.zoomInMonsterStatusChanges, self.zoomInMonsterUniqueID, self.zoomInUniqueIDHealthFractions, self.zoomExtraEnemies)
  end

  if self.zoomPirateBodies then
    local locations = self.triggerData:getAllTriggersOnLevelWithActionName(self:getPlayerStats().currentZoomRawWorldName, "monster") or {}
    for i = 1, math.min(#locations, self.zoomPirateBodies) do
      local trigger = locations[i]
      self.actorManager:createCorpseOfTypeAtWorldXY("bandit_swordsman", trigger.x, trigger.y)
    end
  end

  self.lastZoomInMonsterGroupSpawnType     = self.zoomInMonsterGroupSpawnType
  self.zoomInSpawnerType                   = nil
  self.lastZoomInMonsterUniqueID           = self.zoomInMonsterUniqueID
  self.zoomInSecondaryGroupToCreate        = nil
  self.zoomInMonsterGroupSpawnType         = nil -- Forget that we were spawning these
  self.zoomExtraEnemies                    = nil
  self.zoomPirateBodies                    = nil
  self.zoomInMonsterStatusChanges          = {}
  self.zoomInSecondaryMonsterStatusChanges = {}
  self.zoomInUniqueIDHealthFractions       = {}

  return did1 or did2
end

--------------------------------------------------------
function G_stateGame:spawnWildlifeFromSetOnZoomedInMap(animals, count)
  if count <= 0 then return end
  local locations = self.map:getNonIllegalSpawnLocationsLinkedTo(self.actorManager.player.position.x, self.actorManager.player.position.y, 6)
  local location_xy = {}
  for xy_as_text, _ in pairs(locations) do
    local str_pair = tools.splitString(xy_as_text, ":")
    assert(str_pair, "No key!")
    assert(#str_pair == 2, "The key in the spawn dictionary is not in the form x:y!")
    local x = tonumber(str_pair[1])
    local y = tonumber(str_pair[2])
    assert(x, "Needs an X");
    assert(y, "Needs a Y")
    -- Remove anything outside of the map's designated XY max/min bounds
    if x > self.currentWorldData.minX and y > self.currentWorldData.minY and x < self.currentWorldData.maxX and y < self.currentWorldData.maxY then
      location_xy[#location_xy + 1] = {x = x, y = y}
    end
  end

  if #location_xy == 0 then return end

  table.sort(location_xy, function(a, b)
    if a.x == b.x then return a.y < b.y end
    return a.x < b.x
  end) -- Sort into some semblance of an order for repeatability

  location_xy = tools.getRandomisedArrayUsingToolRandom(location_xy)

  for _ = 1, 100 do
    if #location_xy == 0 then return end

    local xy = location_xy[#location_xy]    -- Get the last one
    table.remove(location_xy, #location_xy) -- ...and remove the last one

    G_PreRandomFunctionName = "spawnWildlifeFromSetOnZoomedInMap: randomise breed"
    local creature_name = tools.getRandomArrayEntryUsingToolRandom(animals)

    if self.actorManager:canCreatureWithNameSpawnAtWorldXY(creature_name, xy.x, xy.y) then
      self.actorManager:addActor(creature_name, xy.x, xy.y)
      count = count - 1
    end
    if count == 0 then break end
  end
end

--------------------------------------------------------
function G_stateGame:findRandomWaterByShore()
  if self.currentWorldData.minX == nil then return nil end
  local seas = {}
  local locations = {}

  -- Draw rings around the environment and look for water in those concentric rings
  local ring_count = 5 -- How many rings will we look at?
  for i = 2, ring_count+1 do
    locations = tools.tableConcat(locations, tools.getRingPositionArrayBasedOnRect( self.currentWorldData.minX + i,
                                                                        self.currentWorldData.minY + i,
                                                                        self.currentWorldData.maxX - i,
                                                                        self.currentWorldData.maxY - i))
  end

  for _, location in ipairs(locations) do
    local x = location.x
    local y = location.y
    if self.map:getRootAtMapXYZeroIndexed(x, y) == "sea" then
      for _, dir_xy in ipairs(tools.aroundNESW) do
        local x2 = x + dir_xy[1]
        local y2 = y + dir_xy[2]
        if self.map:getRootAtMapXYZeroIndexed(x2, y2) ~= "sea" then
         seas[#seas + 1] = {x = x, y = y}
        end
      end
    end
  end

  return seas
end

--------------------------------------------------------
function G_stateGame:recordFishFound()
  if self.zoomX then
    playerStats.fishFound[self.zoomX .. ":" .. self.zoomY] = true
  end
end

--------------------------------------------------------
function G_stateGame:spawnFishOnZoomedInMap()
  if playerStats.fishFound == nil then playerStats.fishFound = {} end

  local clear = false
  if self.zoomX == nil then clear = true end

  if playerStats.fishFound[self.zoomX .. ":" .. self.zoomY] then clear = true end
  if ((self.zoomX + self.zoomY * 13) % 10) > 5 then clear = true end

  if clear then
    self:clearFish()
    return
  end

  local xys = self:findRandomWaterByShore()
  if xys and #xys > 0 then
    local position = tools.getRandomArrayEntryUsingToolRandom(xys)
    if position then
      playerStats.isFishPresent = true
      playerStats.fishMoveTimer = G_Globals.fishMoveTime
      playerStats.fishPositionX = position.x
      playerStats.fishPositionY = position.y

      self:addText("You hear splishing somewhere nearby")
      G_playSFXRSound("water_droplet", 1)
    end
  end
end

--------------------------------------------------------
function G_stateGame:clearFish()
  playerStats.isFishPresent = false
  playerStats.fishMoveTimer = G_Globals.fishMoveTime
  playerStats.fishPositionX = nil
  playerStats.fishPositionY = nil
end

--------------------------------------------------------
function G_stateGame:updateFish(t)
  if playerStats.isFishPresent then
    playerStats.fishMoveTimer = playerStats.fishMoveTimer - t
    if playerStats.fishMoveTimer <= 0 then
      playerStats.fishMoveTimer = G_Globals.fishMoveTime + math.random(math.floor(G_Globals.fishMoveTime / 2))

      local start = tools.random(4)
      for i = 0, 3 do
        local dir_xy = tools.aroundNESWWithWrap[i + start]
        local x2 = playerStats.fishPositionX + dir_xy[1]
        local y2 = playerStats.fishPositionY + dir_xy[2]
        if self.map:getRootAtMapXYZeroIndexed(x2, y2) == "sea" then
          playerStats.fishPositionX = x2
          playerStats.fishPositionY = y2

          if self:isXYInFleeZone(x2, y2) then
            self:addText("You can no longer hear splishing. Any fish have left!")
            self:clearFish()
          end

          return
        end
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:spawnEnemiesOnTileTypeFromSetOnZoomedInMap(animals, count, tile_types)
  if type(tile_types) ~= "table" then tile_types = { tile_types } end

  local positions = {}
  for y = self.currentWorldData.minY, self.currentWorldData.maxY do
    for x = self.currentWorldData.minX, self.currentWorldData.maxX do
      local root = self.map:getRootAtMapXYZeroIndexed(x, y)
      for _, t in ipairs(tile_types) do
        if root == t then
          positions[#positions + 1] = { x, y }
        end
      end
    end
  end

  positions = tools.getRandomisedArrayUsingToolRandom(positions)
  for i = 1, count do
    if i > #positions then break end

    G_PreRandomFunctionName = "spawnWildlifeFromSetOnZoomedInMap: randomise breed"
    local creature_name = tools.getRandomArrayEntryUsingToolRandom(animals)

    G_PreRandomFunctionName = "spawnWildlifeFromSetOnZoomedInMap: randomise x"
    G_PreRandomFunctionName = "spawnWildlifeFromSetOnZoomedInMap: randomise y"

    local xy = positions[i]
    if self.actorManager:canCreatureWithNameSpawnAtWorldXY(creature_name, xy[1], xy[2]) then
      local actor = self.actorManager:addActor(creature_name, xy[1], xy[2])
    end
  end
end

--------------------------------------------------------
function G_stateGame:spawnEnemyOnTileTypeFromSetOnZoomedInMap(enemy, tile_types, is_away)
  local done = false
  if type(tile_types) ~= "table" then tile_types = { tile_types } end

  local positions = {}
  for y = self.currentWorldData.minY, self.currentWorldData.maxY do
    for x = self.currentWorldData.minX, self.currentWorldData.maxX do
      local root = self.map:getRootAtMapXYZeroIndexed(x, y)
      for _, t in ipairs(tile_types) do
        if root == t then
          positions[#positions + 1] = { x, y }
        end
      end
    end
  end

  positions = tools.getRandomisedArrayUsingToolRandom(positions)
  for i = 1, #positions do
    local xy = positions[i]
    if self.actorManager:canCreatureWithNameSpawnAtWorldXY(enemy, xy[1], xy[2]) then
      local actor = self.actorManager:addActor(enemy, xy[1], xy[2])
      assert(actor, "Need actor to spawn!")
      actor.isAway = is_away
      done = true
    end
  end
  return done
end

--------------------------------------------------------
function G_stateGame:spawnEnemyOnTriggerOnZoomedInMap(enemy, action, data, is_away)
  local done = false

  local pos_x, pos_y = self.triggerData:findTriggerXYOnLevelWithActionAndData(self.currentWorldName, action, data)

  if pos_x and self.actorManager:canCreatureWithNameSpawnAtWorldXY(enemy, pos_x, pos_y) then
    local actor = self.actorManager:addActor(enemy, pos_x, pos_y)
    assert(actor, "Need actor to spawn!")
    actor.isAway = is_away
    done = true
  end
  return done
end


--------------------------------------------------------
function G_stateGame:getIndexCodeFromZoomPosition()
  return self:getIndexCodeFromWorldXY(self.zoomX, self.zoomY)
end

--------------------------------------------------------
function G_stateGame:getIndexCodeFromWorldXYMapPositionXY(wx, wy, x, y)
  return wx .. ":" .. wy .. ":" .. x .. ":" .. y
end

--------------------------------------------------------
function G_stateGame:getIndexCodeFromWorldXY(x, y)
  return x .. ":" .. y
end

--------------------------------------------------------
function G_stateGame:processChestOnZoomedMap()
  local zoom_data = self.currentWorldData

  -- Collect an array of all chest tiles
  local xy = nil
  for y = zoom_data.minY + 1, zoom_data.maxY - 1 do
    for x = zoom_data.minX + 1, zoom_data.maxX - 1 do
      local cell = self.map:getCellXYZeroIndexed(x, y)
      local cell_data = CCellData.cellTypeArray[cell.typeIndex]
      if cell_data.name == "chestClosed" then
        xy = { x, y }
      end
    end
  end

  if xy then
    local lookup_index = self:getIndexCodeFromZoomPosition()
    local state = playerStats.artifactChestPositionsState[lookup_index]
    local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, xy[1], xy[2], "container")

    local tile = "chestClosed"
    if state == "broken" then
      tile = "junk"
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
    elseif state == "opened" then
      tile = "chestOpen"
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
    end

    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(xy[1], xy[2], tile)
  end
end

--------------------------------------------------------
function G_stateGame:processContainersOnZoomedMap()
  local zoom_data = self.currentWorldData

  -- Collect an array of all container tiles
  local container_data = {}
  for y = zoom_data.minY + 1, zoom_data.maxY - 1 do
    for x = zoom_data.minX + 1, zoom_data.maxX - 1 do
      local cell = self.map:getCellXYZeroIndexed(x, y)
      local cell_data = CCellData.cellTypeArray[cell.typeIndex]
      if cell_data.name == "barrelClosed" or cell_data.name == "crateClosed" then
        container_data[#container_data + 1] = { x = x, y = y, name = cell_data.name }
      end
    end
  end

  if #container_data > 0 then
    local lookup_index = self:getIndexCodeFromZoomPosition()
    if playerStats.ruinContainerPositionsStates == nil then playerStats.ruinContainerPositionsStates = {} end
    if playerStats.ruinContainerPositionsStates[lookup_index] == nil then playerStats.ruinContainerPositionsStates[lookup_index] = {} end

    local state_dictionary = playerStats.ruinContainerPositionsStates[lookup_index]
    for _, v in ipairs(container_data) do
      local state = state_dictionary[v.x .. ":" .. v.y]
      if state then
        local tile = v.name
        if state == "broken" then
          tile = "junk"
        elseif state == "opened" then
          if v.name == "barrelClosed" then
            tile = "barrelOpen"
          else
            tile = "crateOpen"
          end
        end

        local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, v.x, v.y, "container")
        self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID)
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(v.x, v.y, tile)
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:removeAllLockedDoors()
  local zoom_data = self.currentWorldData

  for y = zoom_data.minY + 1, zoom_data.maxY - 1 do
    for x = zoom_data.minX + 1, zoom_data.maxX - 1 do
      local cell = self.map:getCellXYZeroIndexed(x, y)
      local cell_data = CCellData.cellTypeArray[cell.typeIndex]
      if cell_data.name == "doorLocked" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "doorOpen")
      elseif cell_data.name == "staticFire" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "deadEmbers")
      elseif cell_data.name == "ward" then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "deadEmbers")
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:hasPickedKindlingAtWorldXYMapXY(wx, wy, x, y)
  local index = self:getIndexCodeFromWorldXYMapPositionXY(wx, wy, x, y)
  if playerStats.kindlingPositionsPicked[index] then return true end
  return false
end

--------------------------------------------------------
function G_stateGame:spawnKindlingOnZoomedInMap(positions, wx, wy, max_amount)
  local zoom_data = self.currentWorldData
  local index = self:getIndexCodeFromWorldXY(wx, wy)
  -- Create random herb
  local new_positions = tools.deepcopy(positions)

  local seed = self.zoomX + self.zoomY * 377
  love.math.setRandomSeed(seed)
  new_positions = tools.getRandomisedArrayUsingNormalRandom(new_positions) -- This ensures the positions chosen are spread around rather than the result of the bread-first search

  for i = 1, math.min(max_amount, #new_positions) do -- have 10 goes!
    local nx = new_positions[i][1]
    local ny = new_positions[i][2]

    if not self:hasPickedKindlingAtWorldXYMapXY(wx, wy, nx, ny) then
      local trigger = self.triggerData:addToLevel(self.currentWorldName, nx, ny, 0, "object", "kindling", "kindling") -- That last 'kindling' tells the object what kind of spawning it uses
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(nx, ny, "grass") -- Ensure that the kindling isn't under long grass
    end

    -- We don't want subsequent things using 'positions' to use this position!
    for j, v in ipairs(positions) do
      if v[1] == nx and v[2] == ny then
        table.remove(positions, j) -- the break below is very important, or else this would go horribly wrong
        break;
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:spawnHerbsOnZoomedInMap(positions)
  local zoom_data = self.currentWorldData
  -- Create random herb
  local herb_types = self:getAllObjectTypesWithStatAndValue("category", "reagent")

  local seed = self.zoomX + self.zoomY * 977
  love.math.setRandomSeed(seed)
  local herb = tools.getRandomMemberUsingNormalRandom(herb_types)

  local new_positions = tools.deepcopy(positions)
  new_positions = tools.getRandomisedArrayUsingNormalRandom(new_positions) -- This ensures the positions chosen are spread around rather than the result of the bread-first search

  local index = (seed % #new_positions) + 1

  local nx = new_positions[index][1]
  local ny = new_positions[index][2]

  -- We don't want subsequent things using 'positions' to use this exact position!
  for i, v in ipairs(positions) do
    if v[1] == nx and v[2] == ny then
      table.remove(positions, i) -- the break below is very important, or else this would go horribly wrong
      break;
    end
  end

  local trigger = self.triggerData:addToLevel(self.currentWorldName, nx, ny, 0, "object", herb, "herb") -- the second 'herb' is a tag used to identify and add the item to the 'picked' list
  self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(nx, ny, "grass") -- Ensure that the herb isn't under long grass
end

--------------------------------------------------------
function G_stateGame:spawnBerryOnZoomedInMap(positions)
  local new_positions = tools.deepcopy(positions)

  local seed = self.zoomX + self.zoomY * 667
  love.math.setRandomSeed(seed)
  new_positions = tools.getRandomisedArrayUsingNormalRandom(new_positions) -- This ensures the positions chosen are spread around rather than the result of the bread-first search

  local index = (seed % #new_positions) + 1
  local nx = new_positions[index][1]
  local ny = new_positions[index][2]

  -- We don't want subsequent things using 'positions' to use this exact position!
  for i, v in ipairs(positions) do
    if v[1] == nx and v[2] == ny then
      table.remove(positions, i) -- the break below is very important, or else this would go horribly wrong
      break;
    end
  end

  local trigger = self.triggerData:addToLevel(self.currentWorldName, nx, ny, 0, "object", "berry", "berry") -- The second 'berry' is a tag used to identify and add the item to the 'picked' list
  self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(nx, ny, "grass") -- Ensure that the herb isn't under long grass
end

--------------------------------------------------------
-- DOES NOT COVER LEAVING A MINI_DUNGEON FOR THE OVERWORLD
function G_stateGame:zoomOut()
  G_playSFXRSound("zoom_out")
  self:clearParticleSave()

  if self.currentWorldData and self.currentWorldData.isZoom and not self.currentWorldData.isTown then
    local list = self.actorManager:getAllCreaturesOfType("trader")
    if list and #list > 0 then
      self:openAlertBox("The trader goes on their way.", nil, nil, 300)
    end
  end

  if playerStats.isSneaking then
    self:toggleSneak()
  end

  --  print("********* EXITING A SHIP: " .. playerStats.currentZoomRawWorldName )
  if self:getCurrentWorldData().isTown then
    self.actorManager:removeAllCorpses()
  end

  if self.currentWorldName == "Zoom" then
    self.triggerData:deleteAllTriggersOnLevelWithAction(self.currentWorldName, "object")  -- Kill off all the dropped items from enemies
    self.triggerData:saveTriggersForLevelName(self.currentWorldName)                      -- And overwrite the saved triggers so they don't come back

    local traders = self.actorManager:getActorsWithActorType("trader")
    if traders and #traders > 0 and self:getPlayerHelpedInBattle() then
      local trader = traders[1]

      -- First, remove 'madness' as a factor in whether you are friendly or not
      local player_mad = self.actorManager.player.isMad
      local trader_mad = trader.isMad
      self.actorManager.player.isMad = false
      trader.isMad = false

      if trader.villageName and not trader.isCorpse and not trader:isEnemy(self.actorManager.player) then
        local text = trader.villageSim:alterFactionStanding(trader.villageName, G_Globals.saveTraderTownAttitudeAlteration)
        if text then
          self:openAlertBox(text, nil, nil, 500)
        end
      end
      self.actorManager.player.isMad = player_mad
      trader.isMad = trader_mad

      self:setPlayerHelpedInBattle(false)
    end
  end

  if self.currentWorldData.isWitchesHerb then
    LogInfo("ZoomOut: Saving current herb level data")
    self:saveCurrentLevel()
  end

  local old_world_data = self:getCurrentWorldData()

  self.runningTime = 0
  self.tileScreenManager:startZoomOut()

  self.worldEventManager.clear()

  -- If we're leaving a zoomed in location, then save
  if playerStats.preZoomWorldName == self.currentWorldName then
    LogInfo("Clearing pre-zoom stats")
    playerStats.preZoomWorldName = nil
    playerStats.preZoomWorldPositionX = nil
    playerStats.preZoomWorldPositionY = nil
    LogInfo("Clearing pre-zoom")
  end

  -- Need to alter pre-zoom position
  self:saveCurrentWorldAndChangeWorld(playerStats.preZoomWorldName or gOverworldName, playerStats.preZoomWorldPositionX, playerStats.preZoomWorldPositionY)

  self.actorManager:setAllEnemyAvailableTime(0)

  if playerStats.lastEnemyCombatActorType == "ship_enemy_1" then
    -- Also drop stuff
    local particle = self.particleManager:addParticleEffect("ship_sink", CVector(playerStats.lastEnemyCombatZoomX, playerStats.lastEnemyCombatZoomY - 0.5))
    self:addText("You scupper the enemy ship!")
    if tools.random() < G_Globals.chanceOfHullPatch then
      self:addText("You find materials you can use to repair the hull!")
      self.actorManager.player:addObjectToInventory("hull_patch", 1)
    end
  end

  -- If we've just left a dungeon then recreate the whole thing
  if self:isRoguelikeDungeon(old_world_data) then
    self:clearTempSave()
    self:clearParticleSave()

    self:resetDungeonAndIncreaseRunCount(old_world_data.name)
  end

  if self.currentWorldName == gOverworldName then
    self.actorManager.player:clearRevelation()
  end

  playerStats.lastEnemyCombatActorType = nil
end

--------------------------------------------------------
function G_stateGame:getMap()
  return self.map
end

--------------------------------------------------------
function G_stateGame:getTSM()
  return self.tileScreenManager
end

--------------------------------------------------------
function G_stateGame:addToUniqueItemTriggerIDsCollected(id)
  if self:isRoguelikeDungeon(self.currentWorldData) then return end
  if self:isWorldResetOnLeaving(self.currentWorldData) then return end
  if self.currentWorldName == "Zoom" then return end
  if playerStats.uniqueItemsCollected == nil then playerStats.uniqueItemsCollected = {} end
  playerStats.uniqueItemsCollected[#playerStats.uniqueItemsCollected + 1] = {location = self.currentWorldName, ID = id}
end

--------------------------------------------------------
-- Process the triggers that work automatically
function G_stateGame:processTriggersAtActorPosition(actor)
  local delete_list = {}

  -- Get a list of triggers for a specific one-tile locatiton
  local x, y = actor.position.x, actor.position.y -- self.map:convertWorldXYToMapXYZeroIndexed(self.actorManager.player.position.x, self.actorManager.player.position.y)
  local dict = self.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(self.currentWorldName, x, y)
  if dict ~= nil then
    for k, v in pairs(dict) do
      if v.action ~= nil then
        -- Attempt to run a command by the name of the trigger
        if G_stateGame[v.action] ~= nil and actor.isPlayer or (v.action == "fnTrap" and not actor.isFlying) then
          G_stateGame[v.action](self, v.data, actor, v) -- This is usually 'fnTrap' but sometimes it's a pressure plate or boss trigger
        else
          if actor.isPlayer then
            if v.action == "object" then
              local count = tonumber(v.data2) or 1
              local picked_up
              if v.data2 == "herb" then
                count = tools.random(1, math.floor(playerStats.perception/5))
              end

              self:collectPickupAtXY(x, y, v.data, count, v.data3)
              if v.data2 == "herb" then
                local index = self:getIndexCodeFromZoomPosition()
                playerStats.herbPositionsPicked[index] = true
                self:addRisingTextToActorWithID(self.actorManager.player.ID, "All herbs found!", colourList[WHITE])
                self:addText("All herbs found.")
                self:increasePlayerFunStat("herbsFound", count)
                picked_up = true
              end

              if v.data2 == "berry" then
                local index = self:getIndexCodeFromZoomPosition()
                playerStats.berryPositionsPicked[index] = true

                self:addRisingTextToActorWithID(self.actorManager.player.ID, "All berries found!", colourList[WHITE])
                self:addText("All berries found.")
                self:increasePlayerFunStat("berriesFound", 1)
                picked_up = true
              end

              if v.data2 == "kindling" then
                local index = self:getIndexCodeFromWorldXYMapPositionXY(self.zoomX, self.zoomY, actor.position.x, actor.position.y)
                playerStats.kindlingPositionsPicked[index] = true

                local objects = self.triggerData:findTriggersXYOnLevelWithActionAndData(self.currentWorldName, "object", "kindling")
                if objects and #objects == 1 then
                  self:addRisingTextToActorWithID(self.actorManager.player.ID, "All kindling found!", colourList[WHITE])
                  self:addText("All kindling found.")
                  self:increasePlayerFunStat("kindlingFound", 1)
                  picked_up = true
                end
              end

              if picked_up then
                self:startWhiteFlash()
                G_playSFXRSound("enemies_dead")
              else
                if not self.currentWorldData.dungeonType then
                  self:addToUniqueItemTriggerIDsCollected(v.ID)
                end
              end

              delete_list[#delete_list + 1] = k
            end
          end
        end
      end
    end
  end

  for _, v in ipairs(delete_list) do
    self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, v)
  end
end

------------------------------------------------------
function G_stateGame:processMiscSwitches()
  local player = self.actorManager.player
  local x, y = player.position.x,
      player.position
      .y -- self.map:convertWorldXYToMapXYZeroIndexed(self.actorManager.player.position.x, self.actorManager.player.position.y)

  local triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "switch")
  for i, v in ipairs(triggers) do
    if v.x == x and v.y == y then
      if v.data == "changeTriggerToTile" then
        self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, "plateOn")

        local trigger_to_find = v.data2
        local root_to_set     = v.data3
        assert(trigger_to_find, "changeTriggerToTile needs a trigger name in field data4")
        assert(root_to_set, "changeTriggerToTile needs a tile root name in field data5")
        local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, trigger_to_find)
        assert(x, "Could not find a trigger with name: " .. trigger_to_find)
        local root = self.map:getRootAtMapXYZeroIndexed(x, y)
        if root ~= root_to_set then
          G_playSFXRSound("switch")
          self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(x, y, root_to_set)
        end
      end
    else
      self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, "plateOff")
    end
  end
end

------------------------------------------------------
function G_stateGame:processAreaTriggers()
  local player = self.actorManager.player
  local x, y = player.position.x, player.position.y

  local triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "areaTrigger")
  for _, v in ipairs(triggers) do
    local x1, y1, x2, y2 = v.data4, v.data5, v.data6, v.data7

    if x1 == nil then
      x1 = v.x - v.radius + 1
      x2 = v.x + v.radius - 1
      y1 = v.y - v.radius + 1
      y2 = v.y + v.radius - 1
    end

    local trigger = false
    if not v.isTriggered and x >= x1 and y >= y1 and x <= x2 and y <= y2 then
      trigger = true
    end

    if trigger then
      self:triggerArea(v)
    end
  end
end

------------------------------------------------------
function G_stateGame:triggerArea(v)
  -- Sometimes switches have a form, like onEntry
  -- For those that do not, just assume we trigger any time you move into the area, and shuffle around the data
  local trigger_type = v.data
  local thing_to_do = v.data3
  if trigger_type ~= "onEntry" then
    thing_to_do = v.data
    trigger_type = "always"
  end

  if trigger_type == "onEntry" or trigger_type == "always" then -- The trigger gives the range of the INSIDE of the room
    -- Expand this trigger to include the *outside* perimeter of the room
    if thing_to_do == "addFireRingAndSpawnDormant" then
      local x1, y1, x2, y2 = v.data4 - 1, v.data5 - 1, v.data6 + 1, v.data7 + 1
      self:createRingOfStaticFire(x1, y1, x2, y2)
      self:createDormantMonstersWithinArea(self.currentWorldName, x1, y1, x2, y2)
    elseif thing_to_do == "spawnDormant" then
      local x1, y1, x2, y2 = v.data4, v.data5, v.data6, v.data7
      if x1 == nil then x1, y1, x2, y2 = v.x - v.radius, v.y - v.radius, v.x + v.radius, v.y + v.radius end
      x1, y1, x2, y2 = x1 - 1, y1 - 1, x2 + 1, y2 + 1

      -- First look for creatures only defined as triggers
      local summoned = self:createDormantMonstersWithinArea(self.currentWorldName, x1, y1, x2, y2)

      -- Now look for creatures who are 'away'
      if not summoned or #summoned == 0 then
        summoned = self.actorManager:bringBackAllAwayCreatures() -- Should return a list of creatures
      end

      -- Okay, now look for creaturs who are actually 'dormant' i.e. only exist as triggers right now
      if summoned then
        for _, v in ipairs(summoned) do
          if v.actorData.isBoss then
            self:lockWithBoss()
          end
        end
      end
    end
  end

  -- Don't flag 'Always' triggers or they won't work
  if trigger_type == "onEntry" then
    v.isTriggered = true
  end
end

------------------------------------------------------
function G_stateGame:createRingOfStaticFire(x1, y1, x2, y2)
  local edges = tools.getEdgePositionsOfSquare(x1, y1, x2, y2)

  for _, v in ipairs(edges) do
    --      self.actorManager:moveAlliesIntoArea(v.x, v.y, x1+1, y1+1, x2-1, y2-1)           -- Allies move IN to the area with you
    --      self.actorManager:moveEnemiesOutOfArea(v.x, v.y, x1, y1, x2, y2)                 -- Enemies are shoved OUT of the area
    local root = self.map:getRootAtMapXYZeroIndexed(v.x, v.y)
    if root ~= "wall" and root ~= "doorLocked" then
      self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, "staticFire")
    end
  end
end

------------------------------------------------------
function G_stateGame:removeRingOfStaticFire(x1, y1, x2, y2)
  local edges = tools.getEdgePositionsOfSquare(x1, y1, x2, y2)

  for _, v in ipairs(edges) do
    --      self.actorManager:moveAlliesIntoArea(v.x, v.y, x1+1, y1+1, x2-1, y2-1)           -- Allies move IN to the area with you
    --      self.actorManager:moveEnemiesOutOfArea(v.x, v.y, x1, y1, x2, y2)                 -- Enemies are shoved OUT of the area
    if self.map:getRootAtMapXYZeroIndexed(v.x, v.y) == "staticFire" then
      self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, "embers")
    end
  end
end

------------------------------------------------------
function G_stateGame:unTriggerArea(v)
  --  v.isTriggered = false
  local x1, y1, x2, y2 = v.data4 - 1, v.data5 - 1, v.data6 + 1, v.data7 + 1

  if v.data3 == "addFireRingAndSpawnDormant" then
    self:removeRingOfStaticFire(x1, y1, x2, y2)
  end
end

------------------------------------------------------
function G_stateGame:logTileRootsTroddenOn(t)
  assert(t, "Tile cannot be nil")
  for i = 1, G_Globals.maxTilesRecorded - 1 do
    self.speechArea.properties["tile" .. i] = self.speechArea.properties["tile" .. (i + 1)]
  end
  self.speechArea.properties["tile" .. G_Globals.maxTilesRecorded] = t
end

------------------------------------------------------
function G_stateGame:logDirectionsMoved(t)
  assert(t, "Direction cannot be nil")
  for i = 1, G_Globals.maxDirectionsRecorded - 1 do
    self.speechArea.properties["direction" .. i] = self.speechArea.properties["direction" .. (i + 1)]
  end
  self.speechArea.properties["direction" .. G_Globals.maxDirectionsRecorded] = t
end

------------------------------------------------------
-- This is used to check which order we killed things in
-- We hide them in speech properties, because there's already code to look for weird patterns in there
function G_stateGame:logEnemyKill(t)
  assert(t, "Kill cannot be nil")

  if self.speechArea.properties["enemyKill5"] then -- Okay, this one is an overflow
    self.speechArea.properties["enemyKill1"] = self.speechArea.properties["enemyKill2"]
    self.speechArea.properties["enemyKill2"] = self.speechArea.properties["enemyKill3"]
    self.speechArea.properties["enemyKill3"] = self.speechArea.properties["enemyKill4"]
    self.speechArea.properties["enemyKill4"] = self.speechArea.properties["enemyKill5"]
    self.speechArea.properties["enemyKill5"] = t
  elseif self.speechArea.properties["enemyKill4"] then
    self.speechArea.properties["enemyKill5"] = t
  elseif self.speechArea.properties["enemyKill3"] then
    self.speechArea.properties["enemyKill4"] = t
  elseif self.speechArea.properties["enemyKill2"] then
    self.speechArea.properties["enemyKill3"] = t
  elseif self.speechArea.properties["enemyKill1"] then
    self.speechArea.properties["enemyKill2"] = t
  else
    self.speechArea.properties["enemyKill1"] = t
  end

  self:processPropertySpells()
end

------------------------------------------------------
function G_stateGame:collectPickupAtXY(x, y, data, count, extra_data) -- Extra_data is only used by 'Notes' picked up from the ground
  local width1 = 550
  local width2 = 400
  local player = self.actorManager.player

  -- Pick up and record notes if necessary
  local s = G_Strings[data] -- Gets us G_Strings.lore or G_Strings.spell

  -- 'Lore' entries are fragmented, and thus do not really warrant recording for posterity
  if data == "lore" then
    s = "You briefly make out words upon the parchment before it crumbles to dust:\n\n{col2}" .. tools.decayString(tools.getRandomArrayEntryUsingToolRandom(s), 0.1)
  end

  if data == "spell" then
    if s and type(s) == "table" then
      s = tools.getRandomArrayEntryUsingToolRandom(s)
    end
  end

  -- For notes in the forms of a piece of paper than can be picked up
  if data == "note" then
    assert(extra_data, "Note added to Triggers without data3 being defined to show which note should be shown")
    s = G_Strings[extra_data]
  end

  if s then
    if type(s) == 'table' then
      if #s > 1 then
        if data == "spell" then
          self:showSpellAlertBox(s)
        else
          self:openAlertBox(s[1], nil, nil, width1)
        end

        self:addNote(s[2], self.currentWorldName, s[1], s[3])
        self:openAlertBox("You scribble the message in your {col1}Notebook{white}", nil, nil, width2)
        self:tutorial("notes")

        self:addRisingTextToActorWithID(player.ID, "New note!", colourList[WHITE], nil, nil, nil, nil)
        self.alertBox:delay(0.5)
      else
        self.alertBox:setActive(s[1], nil, nil, 400)
      end
    else
      self.alertBox:setActive(s, nil, nil, 400)
    end
    G_playSFXRSound("pickup")
    return
  end

  -- Okay, pick up normal stuff
  local code = tools.createNumericCodeFromString(self.currentWorldName)
  local f = tools.getRandomFloatWithIndex((code + x) + (y * 257))
  local amount = 1

  if data == "nothing" then
    self:addRisingTextToActorWithID(player.ID, "Nothing useful!", colourList[WHITE], nil, nil, nil, nil)
    return
  end

  -- Some objects are actually plurals
  local object = self:getObjectDataWithObjectType(data)
  if object == nil then
    error("No object with name: " .. data)
  end

  if count then
    amount = count
  elseif object.minAmountFound and object.maxAmountFound then
    local min, max = object.minAmountFound, object.maxAmountFound
    amount = math.floor(f * (max - min) + min)
  end

  if G_Globals.moneyToMinMax[data] then
    local lookup = G_Globals.moneyToMinMax[data]
    local min, max = lookup[1], lookup[2]
    local num  = math.floor(f * (max - min) + min)
    self:addRisingTextToActorWithID(player.ID, num .. " Guineas", colourList[WHITE], nil, nil, nil, nil)
    self:addText("{col1}Picked up: {white}" .. num .. " Guineas")
    self:alterMoney(num)
    return
  end

  if data == "max_health" then
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Max Health Up!", colourList[WHITE], nil, nil, nil, nil)
    playerStats.currentAttributes.maxHealth = playerStats.currentAttributes.maxHealth + G_Globals.maxHealthIncrease
    playerStats.maxHealth                   = playerStats.maxHealth + G_Globals.maxHealthIncrease
    player.maxHealth                        = player.maxHealth + G_Globals.maxHealthIncrease
    player:alterHealthAndDieIfAppropriate(9999)
    G_playSFXRSound("max_stat_up")
    G_playSFXRSound("max_stat_up_drone")
    local p = self.particleManager:addParticleEffect("max_health_up", player.position, 0)
    self:openAlertBox("Maximum health increased to {col1}" .. player.maxHealth .. "{white}!", nil, nil, 350)
    self.alertBox:delay(1)
    return
  end

  if data == "max_energy" then
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Max Energy Up!", colourList[WHITE], nil, nil, nil, nil)
    playerStats.currentAttributes.maxEnergy = playerStats.currentAttributes.maxEnergy + G_Globals.maxEnergyIncrease
    playerStats.maxEnergy                   = playerStats.maxEnergy + G_Globals.maxEnergyIncrease
    player.maxEnergy                        = player.maxEnergy + G_Globals.maxEnergyIncrease
    player:alterEnergy(G_Globals.maxEnergyIncrease)
    local p = self.particleManager:addParticleEffect("max_energy_up", player.position, 0)
    G_playSFXRSound("max_stat_up")
    G_playSFXRSound("max_stat_up_drone")
    self:openAlertBox("Maximum Energy increased to {col1}" .. player.maxEnergy .. "{white}!", nil, nil, 350)
    self.alertBox:delay(1)
    return
  end

  if G_Globals.devotionToMinMax[data] then
    local lookup = G_Globals.devotionToMinMax[data]
    local min, max = lookup[1], lookup[2]
    local num = math.floor(f * (max - min) + min)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, num .. " Devotion", colourList[WHITE], nil, nil, nil, nil)
    self:addText("{col1}Picked up: {white}" .. num .. " Devotion")
    self:alterXP(num)
    return
  end

  local alt_name = self:getModifiedObjectName(object)

  if amount > 1 then
    alt_name = amount .. "x " .. alt_name
  end

  G_playSFXRSound("pickup")
  self.actorManager.player:addObjectToInventory(data, amount)

  if self.currentWorldData.name == "Zoom" and self.currentWorldData.dungeonType == nil and self.currentWorldData.isTown == false then
    if object.use == "reagent" then
      self:processAchievement("herbs_found", 1)
    end
  end

  local current_count = self.inventoryPanel:getObjectCountFromObjectType(data)
  self:addRisingTextToActorWithID(self.actorManager.player.ID, alt_name, colourList[WHITE], nil, nil, nil, nil)
  if current_count > 1 then
    self:addText("{col1}Picked up: {white}" .. alt_name .. " (Holding " .. current_count .. ")")
  else
    self:addText("{col1}Picked up: {white}" .. alt_name)
  end

  if self.actorManager.player.target == nil and not self.tutorialBox.isOpen then
    self:tutorial("inventory")
  end
end

--------------------------------------------------------
function G_stateGame:zoomToLocationTriggerAtPositionXYIfFound(x, y)
  self:clearParticleSave()

  local dict = self.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(self.currentWorldName, x, y)
  if dict ~= nil then
    for _, v in pairs(dict) do
      local level = v.action
      if level ~= nil then
        local level_data = worldData.getWorldDataWithName(level)
        if level_data and not level_data.dummy then
          -- This zooms us into dungeons, towns etc.
          self.pendingChangeLevel = { level = level, x = nil, y = nil, entryType = nil }
          self:saveCurrentWorldAndChangeWorld(level)

          if level_data.isTown then
            self:repopulateVillage()
            self.actorManager:clearFollowerThreats()
          end

          return true
        end
      end
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:isWorldResetOnLeaving(old_world_data)
  local reset_level = false
  local enemies = self.actorManager.player:getAllEnemies()

  if old_world_data.resetOnLeaving then
    reset_level = true
  end

  if old_world_data.resetIfEnemiesLeftAlive and #enemies > 0 then
    reset_level = true
  end

  if old_world_data.resetIfEnemyLeftAlive and #self.actorManager:getLivingActorsWithActorType(old_world_data.resetIfEnemyLeftAlive) > 0 then
    reset_level = true
  end

  if old_world_data.resetIfFlagNotSet and not self.speechArea.properties[old_world_data.resetIfFlagNotSet] then
    reset_level = true
  end

  return reset_level
end
--------------------------------------------------------
-- Save a snapshot of the game to the CURRENT directory
function G_stateGame:saveCurrentWorldAndChangeWorld(level, x, y, entry_type)
  self.corruptionEffectLevel = 0
  LogInfo("------ START SAVE AND CHANGE WORLD")
  prof.timeSection("saveCurrentWorldAndChangeWorld", "1")
  if level == gOverworldName then
    self:clearAllMercenaryStatus()
    if self.currentWorldData.isTown then
      self.economy:cleanupShopStock()
    end
    self.actorManager.player:clearRevelation()
  end

  self:setPlayerHelpedInBattle(false)

  local new_world_data = self:getWorldDataWithName(level) -- Then check what we're going into

  local entering_xy = self.actorManager.player.position.x .. "," .. self.actorManager.player.position.y
  self.actorManager:cleanupDeadActors() -- Clean up anything in the process of dying

  -- Check if any enemies were left alive, and if the area will respawn them upon repeat-entry
  local old_world_data = self.currentWorldData
  local reset_level = self:isWorldResetOnLeaving(old_world_data) and new_world_data.dungeonType == nil -- This means SAVE IT IN ITS CURRENT STATE

  if reset_level then
    if old_world_data.dungeonType then
      self:resetDungeonAndIncreaseRunCount(old_world_data.name)
    end
  end

  -- Delete all temp files on ENTRY to the dungeon
  local entering_a_roguelike_dungeon = self.currentWorldData.dungeonType == nil and self:isRoguelikeDungeon(new_world_data)
  if entering_a_roguelike_dungeon then
    self:clearTempSave()
  end

  if entry_type ~= "reset" and self.currentWorldName ~= gOverworldName then
    if self:getVisibleActorTargetingPlayerWithRouteToPlayer() and entry_type ~= "fall" then
      self:reportCowardice()
    end
  end

  -- change all grievances into a fine if the player leaves
  if self.currentWorldData.hasLaw then
    local total_grievances = self.actorManager:getTotalGrievances()
    self.villageSim:alterFine(self.currentWorldName, total_grievances)
    self.actorManager:clearAllGrievances()
  end

  -- Update the map's image so that explored areas still show up as explored when you exit and return
  -- SJC - first call to save
  if entry_type ~= "reset" and entry_type ~= "leave_dungeon" and not reset_level then
    -- The Overworld gets a special-cased saved later
    if self.currentWorldName ~= gOverworldName then
      self:saveCurrentWorldAsImage()
    end
  end

  -- Major dungeons are differentiated by NOT saving on entry, so we remove their keys when you leave
  local is_next_level_dungeon = worldData.getWorldDataWithName(level).dungeonType ~= nil

  local save_game_on_exiting_dungeon = false
  if not is_next_level_dungeon and self.currentWorldData.dungeonType then
    self:removeThisDungeonsKeysIfNecessary()
    if not self.currentWorldData.saveOnEntry then
      save_game_on_exiting_dungeon = true
    end
  end

  if not reset_level then
    self:saveUnlockedData()
  end

  self:clearParticleSave()

  local requires_temp_directory = self:isRoguelikeDungeon(new_world_data)

  if entry_type ~= "reset" and entry_type ~= "leave_dungeon" and not reset_level then
    -- Remove threats from creatures before saving them
    if new_world_data.isOverworld and old_world_data.isTown then -- If moving from a town to a
      self.actorManager:removeAllThreats()
    end

    self:saveCreatures() -- Save the current creatures before saving the world
    self:saveFollowerCreatures(requires_temp_directory) -- Save followers to SAVE directory, or TEMP if needed
  end

  if entry_type == "leave_dungeon" then
    self.actorManager:removeAllThreats()
    self:saveFollowerCreatures() -- Save followers to SAVE directory, or TEMP if needed
  end

  -- This will save the current world,
  self:changeWorld(level, x, y, entry_type) -- in saveCurrentWorldAndChangeWorld
  self:loadCreatures()

  -- And remove threats when entering towns
  if old_world_data.isOverworld and new_world_data.isTown then
    self.actorManager:removeAllThreats()
  end

  self.actorManager:removeAllTempNonFollowerCreatures()

  self.actorManager:checkCreatureIDs()
  self.actorManager:stopCreaturesStandingOnPlayer()
  self.actorManager:moveFollowersCloseToPlayer()
  self.actorManager:moveOverlappingFollowers()
  self.actorManager:moveOverlappingNonFollowers()

--  print("DEBUG: LOADING PLAYER DATA WHILE CHANGING WORLD")
  self:loadPlayerData() -- THIS WIPES OUT THE PLAYER INFO

  self:loadUnlockedData()
  self:removeMercenariesNoLongerHired()
  self:cleanupPlayerShips()
  self.actorManager:postLoadSetup()

  self.actorManager:redressAllDoppelgangers() -- Now we've loaded the player data, redress all doppelgangers

  self:delayTrackableAnimalReappearance(playerStats.foodAnimal)
--  self:delayTrackableAnimalReappearance(playerStats.sleathen)

  -- Force all entities to calm down if there is no fine
  if self.currentWorldData.isTown then
    self:initialiseSafetyMode()
    self:repopulateVillage()
    self.actorManager:clearFollowerThreats()

    LogInfo(">>>>> REPOPULATING: " .. #self.actorManager.actorArray)

    local fine = self.villageSim:getFine(self.currentWorldName)
    if fine == 0 then
      self.actorManager:removeThreats(self.actorManager.player)
      self.actorManager:resetAllNonPlayerHealth()
      self.actorManager:resetAllLastDetectedTargetPositions()
    end
  end

  self:updatePlayerViewDistance()
  self:updateLightDistance()

  if self.currentWorldData.isHomeTown then
    if self.currentWorldData.god == G_Globals.skillFactions[1] then self:processAchievement("homeTown1", 1) end
    if self.currentWorldData.god == G_Globals.skillFactions[2] then self:processAchievement("homeTown2", 1) end
    if self.currentWorldData.god == G_Globals.skillFactions[3] then self:processAchievement("homeTown3", 1) end
    if self.currentWorldData.god == G_Globals.skillFactions[4] then self:processAchievement("homeTown4", 1) end
    if self.currentWorldData.god == G_Globals.skillFactions[5] then self:processAchievement("homeTown5", 1) end
  end

  if self.currentWorldData.isBossLevel then self:processAchievement("reachedABoss", 1) end

  if self.currentWorldData.isHenge then
    self:processAchievement(entering_xy, 1) -- Record the precise locations we've entered

    -- Check if I've visited a henge this one leads to. If so, activate this henge.
    local tx, ty = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "warp")
    assert(tx, "No warp found on henge level!")
    assert(ty, "No warp found on henge level!")
    for i = 1, 4 do
      local dir_xy = tools.aroundNESW[i]
      local mx = dir_xy[1] * 4
      local my = dir_xy[2] * 4
      local next_henge = henges.getNextTeleportNameFromCurrentTeleportAndDirection(self.currentWorldData.name, i)
      local root = self.map:getRootAtWorldXYZeroIndexed(tx + mx, ty + my)
      if root ~= "monolithBroken1" and root ~= "monolithShielded" and root ~= "monolith1" then
        if next_henge then
          if playerStats.seenLocations[next_henge] then
            self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(tx + mx, ty + my, "monolith1")
          end
        else
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(tx + mx, ty + my, "monolithBroken1")
        end
      end
    end
  end

  self:setLocationVisited(level)

  -- Check containers for errors
  self:checkContainersForErrors()
  self:moveArchonIfNecessary()

  if old_world_data.dungeonType and not self.currentWorldData.dungeonType then
    self:clearTempSave()
  end

  if save_game_on_exiting_dungeon then
    self:saveGame()
  end

  LogInfo("Creatures loaded: " .. #self.actorManager.actorArray) -- 248 243, 247, 244
  LogInfo("----- END SAVE AND CHANGE WORLD")

  if self.currentWorldName and self.currentWorldName == gOverworldName and old_world_data and old_world_data.name ~= "Yarrow" then
    self:tutorial("map")
  end
  prof.timeSection("saveCurrentWorldAndChangeWorld")
  self.actorManager:stopCreaturesStandingOnPlayer()
  self.actorManager:clearFollowerStatusChanges()

  -- Can't believe this kludge...
  if self:getDungeonRootNameFromFilename(self.currentWorldName) == "dungeon6" then
    if self.currentWorldData.isFinalBoss then
      self:setupTetherBossFightLevel()
    else
      self:initialiseArena()
    end
  end

  self:setupRocheNote()
  self:cleanupPlayerTargets()
end

--------------------------------------------------------
local _gCheckedMapForMinorRuins = false
function G_stateGame:cleanupDiscoveredMinorRuins(world_name)
  if _gCheckedMapForMinorRuins then return end
  local path = SAVE_PATH .. "/Overworld.png"
  local image_data = love.image.newImageData(path)

  local new_index = CCellData.getCellIndexWithName("lesserRuin") -- The 'opened' tile
  local new_r, new_g = tools.convertTileIndexToRG(new_index)

  for k, _ in pairs(playerStats.visitedRuinXY) do
    local bits = tools.splitString(k, ":")                    -- Splits into worldx, worldy, zoomedx and zoomedy
    local wx = tonumber(bits[1]) or 0                         -- We only require the worldx/worldy from the key
    local wy = tonumber(bits[2]) or 0                         -- because we don't care WHERE on the Zoomed map they are

    local _, _, b, a = image_data:getPixel(wx, wy)
    image_data:setPixel(wx, wy, new_r, new_g, b, a) -- Mix the old and new pixel elements to create a new, partially explored map
  end
  love.filesystem.remove(path)
  image_data:encode("png", path)
  if world_name == "Overworld" then
    self.mapDataImage = love.image.newImageData(path)
    self.mapDataImageLastSavedData = self.mapDataImage:getString()
  end
  _gCheckedMapForMinorRuins = true
end

--------------------------------------------------------
function G_stateGame:moveArchonIfNecessary()
  if self.speechArea.properties["gotAllRelics"] then
    if self.actorManager:getActorWithUniqueName("archon1") then
      self.speechArea:moveActorWithName({"archon1"})
    end
  end
end

--------------------------------------------------------
-- THIS SHOULD NEVER BE NECESSARY, but a bug appears to have crept in!
function G_stateGame:checkContainersForErrors()
  -- Check all containers of objects and ensure they are SHUT
  if not self:isWorldOutside() then
    local object_containers = self.triggerData:getAllTriggersOnLevelWithActionName("container") or {}
    for _, v in ipairs(object_containers) do
      local root = self.map:getRootAtMapXYZeroIndexed(v.x, v.y)
      if not CCellData.cellIsContainer[root] then
        LogInfo("NO CONTAINER FOR ITEM AT " .. v.x .. ", " .. v.y)
        for cell_from, cell_to in pairs(CCellData.cellChange) do -- Check what this cell would have transformed FROM and set it back!
          if cell_to == root then
            self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, cell_from)
            return
          end
        end
      end
    end
  end
end

--------------------------------------------------------
-- This is used when changing regions to ensure we get the same player
function G_stateGame:savePlayer(temp)
  self:updatePlayerStatsFromPlayerActor()

  local player    = self.actorManager.player
  local save      = {}

  save.inventory  = tools.deepcopy(player.inventory) or {}
  save.skills     = tools.deepcopy(player.skills) or {}
  save.cooldowns  = tools.deepcopy(player.cooldowns) or {}
  save.powers     = tools.deepcopy(player.powers)
  save.notes      = self.notePanel:getSaveData()
  save.skillTree  = self.skillTree:getAsData()

  save.statusData = {}
  for _, v in ipairs(G_Globals.statuses) do
    save.statusData[v]           = player[v] -- "bleeding" fraction etc
    local status_name            = G_Globals.statusNameToStatus[v] -- "isAflame" style flags
    save.statusData[status_name] = player[status_name]
  end

  save.playerStats = tools.deepcopy(playerStats)

  -- This is needed or else the ship you are sailing on disappears!
  save.playerStats.currentAttributes.isSailing  = player.isSailing
  save.playerStats.currentAttributes.facingLeft = player.facingLeft
  save.playerStats.currentAttributes.facingDown = player.facingDown
  save.playerStats.currentAttributes.facingUp   = player.facingUp

  save.wielded                                  = {}
  for _, v in pairs(G_Globals.categoryToLocationIDs) do
    save.wielded[v] = player[v]
  end

  save.speechProperties                       = tools.deepcopy(self.speechArea.properties)
  save.speakerLineIDsSeen                     = tools.deepcopy(self.speechArea.speakerLineIDsSeen)
  save.hasSpokenToThisCharacter               = tools.deepcopy(self.speechArea.hasSpokenToThisCharacter)
  save.speakerKeywordsSeenDictionary          = tools.deepcopy(self.speechArea.speakerKeywordsSeenDictionary)
  save.speakerKeywordsUsedDictionary          = tools.deepcopy(self.speechArea.speakerKeywordsUsedDictionary)

  save.commotionRadius                        = self.tileScreenManager.commotionRadius
  save.commotionFraction                      = self.tileScreenManager.commotionFraction

  save.speakerLineIDTotallyFinishedDictionary = tools.deepcopy(self.speechArea.speakerLineIDTotallyFinishedDictionary)

  local path                                  = SAVE_PATH

  if temp then
    path = TEMP_PATH
  else
    LogInfo("Not temp!")
  end

  local filename = path .. "/player.sav"
  LogInfo("WRITING PLAYER.SAV TO " .. filename)
  fs.write(filename, bitser.dumps(save))
  -- fs.write_save_fs()
end

--------------------------------------------------------
function G_stateGame:removeMercenariesNoLongerHired()
  self.actorManager:removeMercenariesNoLongerHired()
end

--------------------------------------------------------
function G_stateGame:saveParticlesAndLinks()
  local save        = {}
  save.particleData = self.particleManager:getParticleManagerAsData()
  save.linkData     = self.tileScreenManager:getLinksAsData()

  local path        = SAVE_PATH
  local filename    = path .. "/particles.sav"
  fs.write(filename, bitser.dumps(save))
end

--------------------------------------------------------
function G_stateGame:clearParticleSave()
  self.particleManager:clear()
  local save = {}
  local filename = SAVE_PATH .. "/particles.sav"
  fs.write(filename, bitser.dumps(save))
end
--------------------------------------------------------
function G_stateGame:deleteParticleSave()
  local filename = SAVE_PATH .. "/particles.sav"
  fs.remove(filename)
end

--------------------------------------------------------
function G_stateGame:loadPlayerStatsOnly()
  local path     = TEMP_PATH
  local filename = path .. "/player.sav"
  if not fs.exists(filename) then
    path = SAVE_PATH
    filename = path .. "/player.sav"
  end

  local file     = fs.read(filename)

  if file == nil then return end
  local data, err = bitser.loads(file)
  if data == nil then return end
  assert(data, "Data cannot be nil")
  return tools.deepcopy(data.playerStats)
end

--------------------------------------------------------
-- This is used when changing regions to ensure we get the same player
function G_stateGame:loadPlayerData()
  local path     = TEMP_PATH
  local filename = path .. "/player.sav"
  if not fs.exists(filename) then
    path = SAVE_PATH
    filename = path .. "/player.sav"
  end

  local file     = fs.read(filename)

  if file == nil then return end
  local data, err = bitser.loads(file)
  if data == nil then return end
  assert(data, "Data cannot be nil")
  local player     = self.actorManager.player
  player.inventory = tools.deepcopy(data.inventory)

  ----------------------------------------------------
  -- Update inventory object data from current object data
  for _, v in pairs(player.inventory) do
    local object_data = self:getObjectDataWithObjectType(v.objectType)
    if object_data and object_data.objectType ~= "key_dungeon_template" and object_data.category ~= "reagent" then -- Don't touch reagents or dungeon keys, or they go wrong
      v.name = object_data.name
    end
  end
  ----------------------------------------------------

  playerStats      = tools.deepcopy(data.playerStats)

  player:setHealth(playerStats.currentAttributes.health) -- This is what actually sets the player's health upon loading

  player.poise      = playerStats.currentAttributes.poise
  player.energy     = playerStats.currentAttributes.energy
  player.maxHealth  = playerStats.currentAttributes.maxHealth
  player.maxEnergy  = playerStats.currentAttributes.maxEnergy

  player.skills     = tools.deepcopy(data.skills) or {}
  player.cooldowns  = tools.deepcopy(data.cooldowns) or {}
  player.powers     = tools.deepcopy(data.powers)

  player.isSailing  = playerStats.currentAttributes.isSailing

  player.facingLeft = playerStats.currentAttributes.facingLeft
  player.facingDown = playerStats.currentAttributes.facingDown
  player.facingUp   = playerStats.currentAttributes.facingUp

  for _, stat in ipairs(G_Globals.statuses) do
    player[stat]        = data.statusData[stat] -- "bleeding" fraction etc
    local status_name   = G_Globals.statusNameToStatus[stat] -- "isAflame" styleflags
    player[status_name] = data.statusData[status_name]
  end

  self.notePanel:setFromLoadedData(data.notes)

  for _, v in pairs(G_Globals.categoryToLocationIDs) do
    player[v] = data.wielded[v]
  end

  self.speechArea.properties                             = tools.deepcopy(data.speechProperties) or {}
  self.speechArea.speakerLineIDsSeen                     = tools.deepcopy(data.speakerLineIDsSeen)
  self.speechArea.hasSpokenToThisCharacter               = tools.deepcopy(data.hasSpokenToThisCharacter)
  self.speechArea.speakerKeywordsSeenDictionary          = tools.deepcopy(data.speakerKeywordsSeenDictionary)
  self.speechArea.speakerKeywordsUsedDictionary          = tools.deepcopy(data.speakerKeywordsUsedDictionary)
  self.speechArea.speakerLineIDTotallyFinishedDictionary = tools.deepcopy(data.speakerLineIDTotallyFinishedDictionary)

  self.speechArea:patchForNewDialogueAdditions()

  self.skillTree:loadFromData(data.skillTree)

  self.tileScreenManager.commotionRadius   = data.commotionRadius or 0
  self.tileScreenManager.commotionFraction = data.commotionFraction or 0

  self:updateAttributesAfterEquipmentAndStatusAlteration()

  self.actorManager:fixedUpdate(0)
end

--------------------------------------------------------
function G_stateGame:loadUnlockedData()
  self.unlockedData = {}
  local filename = SAVE_PATH .. "/unlocked.sav"
  local file     = fs.read(filename)
  if file == nil then
    return
  end
  local result, err = bitser.loads(file)
  if result == nil then
    return
  end

  assert(type(result) == "table", "unlocked.sav did not contain a table")
  self.unlockedData = result

  for i = #self.unlockedData, 1, -1 do
    local unlock_data = self.unlockedData[i]
    local wd = worldData.getWorldDataWithName(unlock_data.location)
    if wd then
      if wd.dungeonType and wd.dungeonType ~= "fixed" then
        table.remove(self.unlockedData, i)
      end
    end
  end

  -- Print a log of discrepencies found between the new level info and the current save state. This is usually 'I've already opened this dungeon' style discrepencies
--  for _, v in ipairs(self.unlockedData) do print("Discrepancy: " .. v.location, v.key or "No key") end
end

--------------------------------------------------------
function G_stateGame:saveUnlockedData()
  local filename = SAVE_PATH .. "/unlocked.sav"
  fs.write(filename, bitser.dumps(self.unlockedData))
end

--------------------------------------------------------
function G_stateGame:loadParticlesAndLinks()
  local path     = SAVE_PATH
  local filename = path .. "/particles.sav"
  if fs.exists(filename) then
    local file = fs.read(filename)
    if file == nil then return end
    local data, err = bitser.loads(file)
    if data == nil then return end

    assert(data, "Data cannot be nil")

    if data.particleData then
      self.particleManager:setUpFromData(data.particleData)
    end

    if data.linkData then
      self.tileScreenManager:setupLinksFromData(data.linkData)
    end
  end
end

--------------------------------------------------------
function G_stateGame:saveCurrentWorldAsImage()
  self.map:copyMapChunksToImage(self.mapDataImage, G_Globals.cameraPosition.x, G_Globals.cameraPosition.y)
  self:saveMapDataImage()
end
--------------------------------------------------------
function G_stateGame:saveMapDataImage()
  prof.timeSection("SaveMapDataImage", 1)
  local path = SAVE_PATH
  local filename = path .. "/" .. self.currentWorldName .. ".png"

  local mapDataString = self.mapDataImage:getString()
  local skipSave = false

  if G_Globals.compareFilesBeforeWrite then
    local exists = fs.exists(filename)
    skipSave = exists and mapDataString == self.mapDataImageLastSavedData
  end

  if skipSave then
    LogInfo("!Skipping writing map image: " .. filename)
  else
    LogInfo("!Writing map image: " .. filename)
    self.mapDataImage:encode("png", filename)
  end

  self.mapDataImageLastSavedData = mapDataString
  prof.timeSection("SaveMapDataImage")
end

--------------------------------------------------------
-- Save all non-follower creatures with the level
function G_stateGame:saveCreatures()
  local data     = self.actorManager:getNonPlayerNonFollowerActorsAsData()
  local path     = SAVE_PATH

  local filename = path .. "/" .. self.currentWorldName .. CREATURE_EXTENSION
  fs.write(filename, bitser.dumps(data))
end

--------------------------------------------------------
-- Follower creatures might die in a temp dungeon, so we may need to record them as a Temp file
function G_stateGame:saveFollowerCreatures(temp)
  if self.currentWorldName ~= gOverworldName then
    local data = self.actorManager:getNonPlayerFollowerActorsAsData()
    local path     = SAVE_PATH
    if temp then path = TEMP_PATH end

    local filename = path .. "/" .. FOLLOWER_EXTENSION
    fs.write(filename, bitser.dumps(data))
  end
end

--------------------------------------------------------
function G_stateGame:loadCreatures()
  local path                = TEMP_PATH
  local filename            = path .. "/" .. self.currentWorldName .. CREATURE_EXTENSION
  local file                = fs.read(filename)

  if file == nil then
    path                    = SAVE_PATH
    filename                = path .. "/" .. self.currentWorldName .. CREATURE_EXTENSION
    file                    = fs.read(filename)
  end

  -- Kill the dictionary
  self.actorManager.actorIDDictionary = {}

  -- Load the creatures
  if file ~= nil then
    local data, err = bitser.loads(file)
    if data ~= nil then
      self.actorManager:setActorsFromData(data or {})
    end
  end

  -- Load any persistent followers
  if self.currentWorldName ~= gOverworldName then
    path = TEMP_PATH
    filename = path .. "/" .. FOLLOWER_EXTENSION
    file = fs.read(filename)

    if file == nil then
      path = SAVE_PATH
      filename = path .. "/" .. FOLLOWER_EXTENSION
    end

    file = fs.read(filename)
    if file ~= nil then
      local data, err = bitser.loads(file)
      if data ~= nil then
        local override_id = true
        self.actorManager:setActorsFromData(data or {}, override_id)
      end
    end
  end

  -- Re-create actorDictionary
  self.actorManager:recreateActorIDDictionary()
  self.actorManager:checkIDs()
  self.actorManager:cleanAnimations()

  if not self:isWorldOutside() then
    self:cleanUpNomanStatues()
  end

  self.actorManager:patchHomesForVillagers()

--  self.actorManager:moveFollowersCloseToPlayer()
  self.actorManager:moveOverlappingFollowers()
  self.actorManager:moveOverlappingNonFollowers()
end

---------------------------
-- Ideally we'd do this slightly differently with double-buffering. e.g.
-- = Direct the saving to NEW_SAVE_PATH
-- = If the saving succeeds, rename SAVE_PATH to OLD_SAVE_PATH and then rename NEW_SAVE_PATH to SAVE_PATH.
-- This way we'd always have 2 copies of the save, and the only point of failure would be the rename.
-- However:
-- = Saving is currently somewhat hard-wired to SAVE_PATH.
-- = Love2d's support for directory renaming is unclear.
--
-- This is probably solvable with mount points, but will be a bigger change. Therefore the approach taken is:
-- = Make a backup of SAVE_PATH to BACKUP_SAVE_PATH.
-- = Wrap the existing saving in a pcall, to capture errors.
-- = If the save fails, copy SAVE_PATH to FAILED_SAVE_PATH.
-- = And then copy BACKUP_SAVE_PATH over SAVE_PATH.
--
-- This has more points of failure and is slower - but should still be a safety increase.
---------------------------

-- Backup SAVE_PATH to BACKUP_SAVE_PATH
-- function G_backupSaveDirectory()
--   if not love.filesystem.getInfo(BACKUP_SAVE_PATH, "directory") then
--     love.filesystem.createDirectory(BACKUP_SAVE_PATH)
--   end

--   G_deleteDirectoryContents(BACKUP_SAVE_PATH)
--   G_copyDirectoryFromTo(SAVE_PATH, BACKUP_SAVE_PATH)
-- end
---------------------------
-- Backs up SAVE path to FAILED_SAVE_PATH, then restores SAVE_PATH from BACKUP_SAVE_PATH.
-- function G_restoreSaveDirectory()
--   if love.filesystem.getInfo(BACKUP_SAVE_PATH, "directory") then
--     local save_success, save_result = pcall(
--       function ()
--         G_deleteDirectoryContents(FAILED_SAVE_PATH)
--         if not love.filesystem.getInfo(FAILED_SAVE_PATH, "directory") then
--           love.filesystem.createDirectory(FAILED_SAVE_PATH)
--         end

--         G_copyDirectoryFromTo(SAVE_PATH, FAILED_SAVE_PATH)
--         G_deleteDirectoryContents(SAVE_PATH)
--         G_copyDirectoryFromTo(BACKUP_SAVE_PATH, SAVE_PATH)
--     end)

--     if save_success then
--       LogInfo("Successfully restored backup")
--       G_deleteDirectoryContents(BACKUP_SAVE_PATH)
--     else
--       LogError("Failed to resore backup.\n" .. save_result)
--     end
--   end
-- end

--------------------------------------------------------
-- Only really called by the Witches Herb dungeon
function G_stateGame:saveCurrentLevel()
--  G_backupSaveDirectory()
  -- Try and save. If we fail for any reason, print the error and restore the previous save.
  local save_success, save_result = pcall(
    function()
      self:saveUnlockedData()
      self:saveParticlesAndLinks()
      self:saveCreatures()
      self:saveFollowerCreatures()
      self:saveCurrentWorldAsImage()
      self.triggerData:saveTriggersForLevelName(self.currentWorldName)
  end)

  if save_success then
    LogInfo("Save current level - success")
  else
    LogError("Save current level - failed.")
    LogInfo(save_result)
    -- G_restoreSaveDirectory()
  end
end

--------------------------------------------------------
function G_stateGame:saveGame(temp)
  LogInfo(G_Frame .. " Saving game!")

  -- Try and save. If we fail for any reason, print the error and restore the previous save.
  -- local success, message = pcall(function()
  local save_success, save_result = pcall(
    function()
      self:savePlayer(temp)
      self:saveUnlockedData()
      self:saveParticlesAndLinks()
      -- if clearParticles then
      --   self:clearParticleSave()
      -- else
      --   self:saveParticlesAndLinks()
      -- end

      self:saveCreatures()
      self:saveFollowerCreatures(temp)
      self:saveCurrentWorldAsImage()
      -- SJC - third call to save
      self.triggerData:saveTriggersForLevelName(self.currentWorldName)

      local save                                     = {}
      save.overflowCreatures                         = tools.deepcopy(self.actorManager.overflowCreatures) or {}
      save.discreteTurns                             = self.discreteTurns
      save.playerTurns                               = self.playerTurns or 0

      save.worldName                                 = self.currentWorldName
      save.position                                  = { x = self.actorManager.player.position.x,
                                                         y = self.actorManager.player.position.y }
      if temp then
        LogInfo("Save to TEMP: " .. save.worldName .. " at " .. save.position.x .. ", " .. save.position.y)
      else
        LogInfo("Save to SAVE: " .. save.worldName .. " at " .. save.position.x .. ", " .. save.position.y)
      end

      save.skillBindings                             = tools.deepcopy(self.skillTree.skillBindings)
      save.inventoryBindings                         = tools.deepcopy(self.inventoryPanel.inventoryBindings)
      save.achievements                              = tools.deepcopy(achievements.getAsData())
      save.corruptionEffectLevel                     = self.corruptionEffectLevel or 0

      save.tutorialsSeen                             = tutorials.getTutorialsSeen()

      save.fireTime                                  = self.fireTime
      save.spikeTime                                 = self.spikeTime

      save.weather                                   = self.weather:getSaveData()
      save.villageSim                                = self.villageSim:getSaveData()

      save.calendar                                  = calendar.getSaveData()
      save.commotions                                = tools.deepcopy(self.commotions)
      save.economy                                   = self.economy:getSaveData()
      save.seed                                      = tools.getSeed()

      save.zoomX                                     = self.zoomX
      save.zoomY                                     = self.zoomY
      save.zoomInSpawnerType                         = self.zoomInSpawnerType
      save.zoomInMonsterGroupSpawnType               = self.zoomInMonsterGroupSpawnType
      save.zoomInMonsterUniqueID                     = self.zoomInMonsterUniqueID
      save.zoomInMonsterStatusChanges                = tools.deepcopy(self.zoomInMonsterStatusChanges)
      save.zoomInSecondaryMonsterStatusChanges       = tools.deepcopy(self.zoomInSecondaryMonsterStatusChanges)
      save.zoomInUniqueIDHealthFractions             = tools.deepcopy(self.zoomInUniqueIDHealthFractions)

      save.lastZoomInMonsterGroupSpawnType           = self.lastZoomInMonsterGroupSpawnType
      save.lastZoomInMonsterUniqueID                 = self.lastZoomInMonsterUniqueID
      save.zoomOutUniqueNameKillList                 = tools.deepcopy(self.zoomOutUniqueNameKillList)
      save.zoomOutUniqueNameAwayList                 = tools.deepcopy(self.zoomOutUniqueNameAwayList or {})

      save.zoomOutUniqueNameHealthFractionDictionary = tools.deepcopy(self.zoomOutUniqueNameHealthFractionDictionary)
      save.zoomOutUniqueNameHatesPlayerDictionary    = tools.deepcopy(self.zoomOutUniqueNameHatesPlayerDictionary)

      save.totalTextStack                            = tools.deepcopy(self.totalTextStack)
      save.forgivenessPeriod                          = self.forgivenessPeriod or 0
      save.helpedInBattle = self.helpedInBattle or false

      save.worldEventManager = {}
      if self.worldEventManager then
        save.worldEventManager = self.worldEventManager.getWorldEventsAsData()
      end

      local path                                     = SAVE_PATH

      if temp then
        path = TEMP_PATH
      end

      local filename = path .. "/game.sav"
      LogInfo("WRITING GAME.SAV TO " .. filename)
      fs.write(filename, bitser.dumps(save))
      fs.writeSaveFs()
  end)

  if save_success then
    self:startSaveMessage()
  else
    LogError("Saving game to working path failed:\n")
    LogInfo(save_result)
    -- LogInfo("Restoring previous save.")
    -- G_restoreSaveDirectory()
  end
end

--------------------------------------------------------
function G_stateGame:cleanupPlayerShips()
  if self.currentWorldName == gOverworldName then
    local all_player_ships = self.actorManager:getAllCreaturesOfType("ship_player")
    for _, v in ipairs(all_player_ships) do
      self.actorManager:removeActorWithID(v.ID)
    end
    self:cleanupPlayerTargets()

    local no_ship_owned = true

    if self.actorManager.player.isSailing then
      return
    end
        -- And recreate a ship where the map thinks there is one
    do
      if playerStats.lastShipPositions == nil then
        playerStats.lastShipPositions = {}
      else
        local v = playerStats.lastShipPositions[1]
        if v then
          local actor = self.actorManager:getCreatureAtWorldXY(v.x, v.y)
          if actor == nil then
            local ship = self.actorManager:spawnSpecificOutsideEnemy("ship_player", v.x, v.y)
            ship.isUnclaimed = false
            no_ship_owned = false

            local player_pos = self.actorManager.player.position
            if playerStats.shipHealth < playerStats.shipMaxHealth and self:isXYNextToTown(v.x, v.y) and (math.abs(player_pos.x - v.x) + math.abs(player_pos.y - v.y) == 1 ) then
--              self:openAlertBox("Your ship has been docked and repaired.")
              playerStats.shipHealth = playerStats.shipMaxHealth
            end

            ship.health = playerStats.shipHealth
            ship.maxHealth = playerStats.shipMaxHealth
          end
        end
      end
    end

    -- Create ship in the shipyard if there isn't one
    do
      if no_ship_owned then
        if self.actorManager.player:findInventoryObjectWithName("ship_title") or self.actorManager.player:findInventoryObjectWithName("fake_ship_title") then
          local actor = self.actorManager:getCreatureAtWorldXY(G_Globals.shipyardX, G_Globals.shipyardY)
          if actor == nil then
            local ship = self.actorManager:spawnSpecificOutsideEnemy("ship_player", G_Globals.shipyardX, G_Globals.shipyardY)
            ship.isUnclaimed = true
          end
        end
      end
    end
  end
end

--------------------------------------------------------
function G_stateGame:loadGame()
  if G_INCOMPATIBLE_SAVE then
    LogInfo("Incompatible save found: recovering details about previously opened levels etc")
    G_copyAlteredWorldToSave() -- Alters triggers
    G_UpdateOverworldJettyTriggers() -- Alters triggers
    self.triggerData = CTriggerData(self) -- You've just altered all the triggers! Re-load ALL trigger data for the entire game, NOT the current level!
  end

  local filename = TEMP_PATH .. "/game.sav"
  if not fs.exists(filename) then
    filename = SAVE_PATH .. "/game.sav"
  end

  local file = fs.read(filename)
  if file == nil then return end

  local data, err = bitser.loads(file)
  if data == nil then return end
  assert(data, "Data cannot be nil")
  --  print("Begin: loading game from save")
  LogInfo("Loading game")
  LogInfo("Loaded pos: " .. data.worldName .. ": " .. data.position.x .. ", " .. data.position.y)

  if data.tutorialsSeen then
    tutorials.setFromData(data.tutorialsSeen)
  end

  ------------------------------------
  -- Check if this world name is valid: note that levels ALWAYS come from the save directory
  -- ONLY DO THIS ON DEATH
  local t = self:loadCheckpoint()

  if not t then
    local temp_player_stats = self:loadPlayerStatsOnly()
    if temp_player_stats then
      if temp_player_stats.preZoomWorldName == gOverworldName then
        self:saveCheckpoint(gOverworldName, temp_player_stats.preZoomWorldPositionX, temp_player_stats.preZoomWorldPositionY)
        data.position.x = temp_player_stats.preZoomWorldPositionX
        data.position.y = temp_player_stats.preZoomWorldPositionY
      else
        self:saveCheckpoint(G_Globals.startLevel, G_Globals.startX, G_Globals.startY)
        data.position.x = G_Globals.startX
        data.position.y = G_Globals.startY
      end
    end
  end

  local map_data_filename = SAVE_PATH .. "/" .. data.worldName .. ".png"

  local d = love.filesystem.getInfo(map_data_filename)
  local borked = false
  if d == nil then
    local root = self:getDungeonRootNameFromFilename(data.worldName)
    local last_data = worldData.getWorldDataWithName(data.worldName)
    data.worldName = gOverworldName

    -- Look for where this location leads out to
    if last_data and last_data.entrance then
      data.worldName = last_data.entrance
    end

    data.position.x, data.position.y = self.triggerData:findTriggerXYOnLevelWithAction(data.worldName, root .. "-01")
    borked = true
  end

  -------------------------------------
  local do_not_save = true
  self:changeWorld(data.worldName, data.position.x, data.position.y, nil, do_not_save) -- In loadGame

  self.inventoryPanel = CInventoryPanel(self, G_Globals.mainFont)
  self.characterPanel = CCharacterPanel(self)

  self:loadCreatures()
  self:loadPlayerData()

  self.actorManager:postLoadSetup()

  self:cleanupDiscoveredMinorRuins(data.worldName)
  self:cleanupPlayerShips()

  self.permadeath = playerStats.permadeath
  if self.permadeath then
    self:addText("*** PERMADEATH MODE ***")
  end

  self:createAllRandomisedSpellsUsingSeed(tools.createNumericCodeFromString(playerStats.name))

  self:playMusicIfPossible()

  self:loadUnlockedData()
  self:loadParticlesAndLinks()
  self.actorManager:cleanupShields() -- Stop temporarily shielded monsters retaining their shields

  self:synchObjectsInInventoriesWithNewObjectData() -- Ensure that items in inventory match those in the actual object data after update

  self:setSafetyMode(true, true)

  LogInfo("Creatures loaded: " .. #self.actorManager.actorArray)

  local player = self.actorManager.player

  -- Horrible kludge!
  if data.position ~= nil and #data.position > 0 then
    player:forceToXY(data.position.x, data.position.y)
  end
  self:loadNearbyChunksAndDumpToMap()
  self.forceFOVRecalculation = true

  -- Special cleanup code that should never be called
  if borked then
    LogError("Save borked! Fixing as best I can!")
    self:console_cureme()
    player:setHealth(player.maxHealth)
  end

  self:clearTownAmber()

  self.weather:setFromSaveData(data.weather)
  self:addTicksToWeather(0)
  self:updateWeatherEffects()
  calendar.setFromSaveData(data.calendar)
  self.zoomInSpawnerType                         = data.zoomInSpawnerType
  self.lastZoomInMonsterGroupSpawnType           = data.lastZoomInMonsterGroupSpawnType
  self.lastZoomInMonsterUniqueID                 = data.lastZoomInMonsterUniqueID
  self.zoomInMonsterStatusChanges                = tools.deepcopy(data.zoomInMonsterStatusChanges)
  self.zoomInMonsterUniqueID                     = data.zoomInMonsterUniqueID
  self.zoomInSecondaryMonsterStatusChanges       = tools.deepcopy(data.zoomInSecondaryMonsterStatusChanges)
  self.zoomInMonsterStatusHealths                = tools.deepcopy(data.zoomInMonsterStatusHealths)

  self.zoomOutUniqueNameKillList                 = tools.deepcopy(data.zoomOutUniqueNameKillList)
  self.zoomOutUniqueNameAwayList                 = tools.deepcopy(data.zoomOutUniqueNameAwayList or {})
  self.zoomOutUniqueNameHealthFractionDictionary = tools.deepcopy(data.zoomOutUniqueNameHealthFractionDictionary)
  self.zoomOutUniqueNameHatesPlayerDictionary    = tools.deepcopy(data.zoomOutUniqueNameHatesPlayerDictionary)

  self.zoomX                                     = data.zoomX
  self.zoomY                                     = data.zoomY
  self.corruptionEffectLevel                     = data.corruptionEffectLevel or 0

  self.totalTextStack                            = tools.deepcopy(data.totalTextStack) or {}
  --  self:debugPrintTotalTextStack()

  if self.worldEventManager and data.worldEventManager then
    self.worldEventManager.setWorldEventsFromData(data.worldEventManager)
  end

  achievements.setFromData(tools.deepcopy(data.achievements))
  self.actorManager.overflowCreatures   = tools.deepcopy(data.overflowCreatures) or {}

  self.discreteTurns                    = data.discreteTurns
  self.playerTurns                      = data.playerTurns or 0

  self.skillTree.skillBindings          = tools.deepcopy(data.skillBindings) or {}
  self.inventoryPanel.inventoryBindings = tools.deepcopy(data.inventoryBindings) or {}
  self.commotions                       = tools.deepcopy(data.commotions) or {}
  self.economy:setFromSaveData(data.economy)

  self.fireTime = data.fireTime
  self.spikeTime = data.spikeTime

  self.villageSim:setFromSaveData(data.villageSim)
  self:repopulateVillage() -- Populate village
  self.actorManager:clearFollowerThreats()
  self.helpedInBattle = data.helpedInBattle or false
  self.forgivenessPeriod = data.forgivenessPeriod or 0


  tools.setSeed(data.seed)

  -- Did we load the game dead?
  if self.actorManager.player.health <= 0 then
    self.actorManager.player:setToCorpse(true)
    self:startGameOver()
  end

  self.actorManager:recreateActorIDDictionary()

  -- Now we've loaded the old text stack, silently add the last few elements on the general text box stack
  local stack_length = #self.totalTextStack
  if stack_length > 0 then
    local AMOUNT_TO_REPEAT = 20
    local index = math.max(1, stack_length - AMOUNT_TO_REPEAT)
    for i = index, stack_length do
      local str = self.totalTextStack[i]
      self.textBoxStack:addText(str)
    end
  end

  self:removePreviouslyOpenedLocks(self.currentWorldName)

  -- Check for old style 'dictionary' lastPlayerShipPositions
  -- if found, remove this and start again
  if self.currentWorldName == gOverworldName then
    if playerStats and playerStats.lastShipPositions then
      for _, v in pairs(playerStats.lastShipPositions) do
        if #v == 3 then
          playerStats.lastShipPositions = nil
          break
        end
      end
    end
  end

  if self:hasKilledGods() then
    self:setEndgameWorld()
  end

  self:cleanupUniqueItemsCollected()

  self:moveArchonIfNecessary() -- Move the archon if we've achieved the endgame
  self:fixPropertiesCreatedByInventory()
  self:fixShipOwnership()
  self:cleanupResettingLevels()
  self.map:neatenAllCells()

  return true
end

--------------------------------------------------------
-- Some levels are supposed to reset when you leave them
function G_stateGame:cleanupResettingLevels()
  local kill_list = {}
  for _, v in ipairs(worldData.data) do
    -- Reset any levels with data in the form 'reset if this flag is not set'
    if self.currentWorldName ~= v.name and v.resetIfFlagNotSet then
      local flag = self.speechArea.properties[v.resetIfFlagNotSet]
      if flag == nil or flag == 0 then
        kill_list[#kill_list + 1] = v.name
      end
    end
  end

  for _, v in ipairs(kill_list) do
    LogInfo("Resetting level: " .. v)

    fs.remove(SAVE_PATH .. "/" .. v .. ".png")
    fs.remove(SAVE_PATH .. "/" .. v .. "Triggers.csv")
    fs.remove(SAVE_PATH .. "/" .. v .. CREATURE_EXTENSION)

    -- The existing triggers are already filled with old data, so need to be expunged
    self.triggerData:reloadTriggersForLevelFromSaveDirectory(v) -- This directory needs to be updated with the new information
  end
end

--------------------------------------------------------
function G_stateGame:fixPropertiesCreatedByInventory()
  for v, count in pairs(self.speechArea.properties) do
    if self:getObjectDataWithObjectType(v) and count and type(count) == "number" and count > 0 then
      local c = self.inventoryPanel:getObjectCountFromObjectType(v)
      if c ~= count then
--        print("Fixing Property: " .. v .. " from " .. count .. " to " .. c)
        self.speechArea.properties[v] = c
      end
    end
  end
end

--------------------------------------------------------
-- If things end up being tagged as 'collected' in levels that are impermanent, this should fix them
function G_stateGame:cleanupUniqueItemsCollected()
  if not playerStats.uniqueItemsCollected then return end
  for i = #playerStats.uniqueItemsCollected, 1, -1 do
    local v = playerStats.uniqueItemsCollected[1]
    local delete = false
    local wd = worldData.getWorldDataWithName(v.location)
    if wd == nil                      then delete = true end
    if v.location == "Zoom"           then delete = true end
    if self:isRoguelikeDungeon(wd)    then delete = true end
    if self:isWorldResetOnLeaving(wd) then delete = true end

    if delete then
      if wd then
        LogInfo("Removing 'unique item collected' data from: " .. wd.name)
      end
      table.remove(playerStats.uniqueItemsCollected, i)
    end
  end
end
--------------------------------------------------------
-- This fixes the issue where a saved-game object's data does not match up with newly defined object data
function G_stateGame:synchObjectsInInventoriesWithNewObjectData()
  for _, v in ipairs(self.actorManager.actorArray) do -- Fix ALL actors' held objects
    for _, item in pairs(v.inventory) do
      self:synchInventoryObjectInInventoryWithNewObjectData(item)
    end
  end
end

--------------------------------------------------------
function G_stateGame:synchInventoryObjectInInventoryWithNewObjectData(inventory_item)
  local object_data = self:getObjectDataWithObjectType(inventory_item.objectType)
  if object_data == nil then return end
  for k, v in pairs(object_data) do
    if k ~= "name" and k ~= "description" and k ~= "objectType" and k ~= "alternativeName" and k ~= "durability" and k ~= "maxDurability" then
      if inventory_item[k] ~= v then -- If the new definition is different, favour the new definition
        --        print("Updating inventory item definition: " .. inventory_item.objectType .. " --> " .. k)
        inventory_item[k] = v
      end
    end
  end
end

--------------------------------------------------------
-- ONLY CALL WHEN PERFORMING EDITOR OPERATIONS, NOT USUAL GAME FLOW
function G_stateGame:copyEditedCurrentDataToAllOtherDirectories()
  LogInfo("Copying Current to Local: Performing OS copy rather than LOVE2D copy.")
  local os_type = love.system.getOS()

  if os_type == "OS X" then
    os.execute('cp -R ' .. G_Globals.macSaveWorld .. "/*.png " .. G_Globals.macLocalWorld)
    os.execute('cp -R ' .. G_Globals.macSaveWorld .. "/*.csv " .. G_Globals.macLocalWorld)
    return
  end

  if os_type == "Windows" then
    os.execute('copy ' .. G_Globals.windowsSaveWorld .. "\\*.png " .. G_Globals.windowsLocalWorld)
    os.execute('copy ' .. G_Globals.windowsSaveWorld .. "\\*.csv " .. G_Globals.windowsLocalWorld)
    return
  end
end

--------------------------------------------------------
function G_stateGame:clearAllRememberedTilesIfRequired()
  if not G_ClearAllRememberedTiles then return end
  local dx, dy = self.mapDataImage:getDimensions()
  for y = 0, dy - 1 do
    for x = 0, dx - 1 do
      local r, _, _ = self.mapDataImage:getPixel(x, y)
      self.mapDataImage:setPixel(x, y, r, 0, 0, 0)
    end
  end

  if self.currentWorldName == gOverworldName then
    self.mapDataImageDrawable = love.graphics.newImage(self.mapDataImage)
  end
  self.map:clearRemembered()
end

--------------------------------------------------------
function G_stateGame:getAllWorldDataWithProperty(property)
  local list = {}
  for _, v in ipairs(worldData.data) do
    if v[property] and (v[property] == true or v[property] > 0) then
      list[#list + 1] = v
    end
  end
  return list
end

--------------------------------------------------------
function G_stateGame:getCurrentWorldData()
  return worldData.getWorldDataWithName(self.currentWorldName)
end

--------------------------------------------------------
function G_stateGame:isXYInFleeZone(x, y)
  local world = self.currentWorldData
  return world.isZoom and (x < world.minX - 1 or y < world.minY - 1 or x > world.maxX + 1 or y > world.maxY + 1)
end

--------------------------------------------------------
function G_stateGame:isXYValid(x, y)
  local world = self.currentWorldData
  if not world then return false end

  if world.minX == nil then
    return x < self.map.width-1 and y < self.map.height-1 and x >= 0 and y >= 0
  end

  return world.isZoom and (x >= world.minX - 1 and y >= world.minY - 1 and x <= world.maxX + 1 and y <= world.maxY + 1)
end

--------------------------------------------------------
function G_stateGame:updatePlayerViewDistance()
  local additional = 0
  local player = self.actorManager.player
  if player ~= nil then
    local cell_name = self.map:getTileNameUnderWorldPositionXYZeroIndexed(player.position.x, player.position.y)
    if cell_name ~= "None" and CCellData.cellDictionary[cell_name].height > 0 then
      additional = G_Globals.highGroundViewAddition
    end
  end

  additional = additional + math.floor(playerStats.currentAttributes.perception / 10)

  local ideal = math.min(self.map.maxViewDistance, worldData.getWorldDataWithName(self.currentWorldName).viewDistance + additional)

  if player ~= nil and player.isBlind then
    ideal = 0
    if player:isRevelationActive() then
      ideal = G_Globals.revelationSightDistance
    end
  end

  if player and self:isWorldOutside() and player.lampInventoryID == 0 then
    ideal = ideal - 1
  end

  self.playerViewDistance = math.max(ideal, G_Globals.minSight)
end

--------------------------------------------------------
function G_stateGame:getPlayerViewDistance()
  return self.playerViewDistance
end

--------------------------------------------------------
function G_stateGame:updateLightDistance()
  local player = self.actorManager.player
  local additional = 0
  local zoom_lamp_light_radius = 6

  -- Add view distance based on height
  if player ~= nil then
    local cell_name = self.map:getTileNameUnderWorldPositionXYZeroIndexed(player.position.x, player.position.y)
    if cell_name ~= "None" and CCellData.cellDictionary[cell_name].height > 0 then
      additional = G_Globals.highGroundViewAddition
    end
  end

  local world_data = worldData.getWorldDataWithName(self.currentWorldName)

  local frac = calendar.getLightLevel()
  local ideal = math.lerp(world_data.minLightDistance, world_data.maxLightDistance, frac) -- NOTE: THIS LERP COMES BACK WITH A FLOATING POINT VALUE, EVEN WHEN GIVEN INTEGERS

  ideal = math.floor(ideal)
  ideal = math.min(self.map.maxViewDistance,
          ideal + math.floor(playerStats.currentAttributes.perception / G_Globals.perceptionPointsPerExtraTileSeen))
  local dark_time, dark_dist = self.weather:getDarknessTimeAndDistance()
  if dark_time > 0 then
    ideal = dark_dist
  end

  --  if self.currentWorldData.darkDist then
  --    ideal = self.currentWorldData.darkDist
  -- end

  if player ~= nil then
    if player.isBlind then
      ideal = 0
    end

    -- Dungeons are dark, so make them super dark if you turn off your lamp
    if world_data.dungeonType then
      if player.lampInventoryID == 0 then
        ideal = 2 + math.floor(playerStats.currentAttributes.perception / 10)
      end
      -- Combat-zoom regions get dark, but the lamp helps
    elseif world_data.isZoom then
      if not world_data.isTown then
        if player.lampInventoryID ~= 0 then
          if ideal < zoom_lamp_light_radius then
            ideal = math.max(ideal, zoom_lamp_light_radius)
          else
            ideal = ideal + 1
          end
        end
      end
    else -- This is the outside world
      if player.lampInventoryID == 0 then
        ideal = ideal - 1 -- math.max(ideal, 2)
      end
    end
  end

  self.lightDistance = math.max(ideal, G_Globals.minSight)
end

--------------------------------------------------------
function G_stateGame:getLightDistance()
  return self.lightDistance
end

--------------------------------------------------------
function G_stateGame:setReadyForZoomInXYWithMonsterGroupSpawnTypeAndDirectionOfAttackAndStatuses(x, y, spawner,
                                                                                                 direction_of_attack,
                                                                                                 status_changes,
                                                                                                 secondary_group_to_create,
                                                                                                 secondary_group_status_changes,
                                                                                                 unique_id,
                                                                                                 monster_health_fractions)
  local group_type = spawner.monsterGroupThisTurnsInto
  local group_data = self.actorManager:getMonsterGroupWithName(group_type)
  if group_data == nil then return end

  -- Spawn ship crew based on how much health the ship currently has
  local extra_enemies = 0
  if spawner.isShip then
    local f = spawner.health / spawner.maxHealth
    if f <= 0.25 then
      extra_enemies = 1
    elseif f <= 0.5 then
      extra_enemies = 2
    elseif f <= 0.75 then
      extra_enemies = 3
    else
      extra_enemies = 4
    end

    self.zoomPirateBodies = math.max(0, 4 - extra_enemies)
  end

  if group_data.subGroup then
    group_type = group_data.subGroup
  end

  assert(spawner ~= nil, "This creature should have a monsterGroupThisTurnsInto variable")

  self.zoomInSpawnerType                   = spawner.actorType
  self.zoomInMonsterGroupSpawnType         = group_type
  self.zoomInMonsterUniqueID               = unique_id -- Used when we're creating a SINGLE monster (like a trader, for example)
  self.zoomDirectionOfAttack               = direction_of_attack
  self.zoomInSecondaryGroupToCreate        = secondary_group_to_create
  self.zoomInMonsterStatusChanges          = status_changes or {}
  self.zoomInSecondaryMonsterStatusChanges = secondary_group_status_changes or {}
  self.zoomInUniqueIDHealthFractions       = monster_health_fractions or {}
  self.zoomExtraEnemies                    = extra_enemies

  self.isReadyForZoomIn                    = true
  self.zoomX                               = x
  self.zoomY                               = y
end

--------------------------------------------------------
-- Auto-target your main target if you have one
function G_stateGame:getCurrentTargetXYAsOffset()
  if self.actorManager.player.target then
    local diff = self.actorManager.player.target.position - self.actorManager.player.position
    local dist = 0
    if self.pendingActionData then dist = self.pendingActionData.distance end
    if math.abs(diff.x) <= dist and math.abs(diff.x) <= dist then
      return diff.x, diff.y
    end
  end

  return 0, 0
end

--------------------------------------------------------
function G_stateGame:startTargetingLocation(distance)
  self.isTargetingLocation = true
  self.isTargetingDirection = false

  self.legalTargetPositions = self.map:getNonIllegalSpawnLocationsLinkedTo(self.actorManager.player.position.x, self.actorManager.player.position.y, distance)
  local x, y = self:getCurrentTargetXYAsOffset()

  self.actorManager.player.targetedOffset:set(x, y)
  if G_JoystickOn then
    self:addText("Use {col1}" .. G_JoystickToGlyph("Stick") .. "{white} to choose a location. Press {col1}" .. G_JoystickToGlyph("Enter/E") .. "{white} to commit, or {col1}" .. G_JoystickToGlyph("Escape") .. "{white} to cancel.")
  else
    self:addText("Use the {col1}Cursor keys{white} or {col1}Mouse{white} to choose a location. Press {col1}Enter{white}/{col1}" .. G_JoystickToGlyph("LMB") .. "{white} to commit, or {col1}Esc{white}/{col1}" .. G_JoystickToGlyph("RMB") .. "{white} to cancel.")
  end
end
--------------------------------------------------------
function G_stateGame:startTargetingDirection()
  self.isTargetingDirection = true
  self.isTargetingLocation = false
  self.actorManager.player.targetDirection:set(0, 0)
  if G_JoystickOn then
    self:addText("Use {col1}" .. G_JoystickToGlyph("Stick") .. "{white} to choose a direction, or {col1}" .. G_JoystickToGlyph("Escape") .. "{white} to cancel.")
  else
    self:addText("Use the {col1}Cursor keys{white}/{col1}" .. G_JoystickToGlyph("LMB") .. "{white} to choose a direction, or {col1}Esc{white}/{col1}" .. G_JoystickToGlyph("RMB") .. "{white} to cancel.")
  end
end

--------------------------------------------------------
function G_stateGame:stopTargetingLocation()
  self.legalTargetPositions = {}
  self.isTargetingLocation = false
end

--------------------------------------------------------
function G_stateGame:stopTargetingDirection()
  self.isTargetingDirection = false
end

--------------------------------------------------------
function G_stateGame:getCalendar()
  return calendar
end

--------------------------------------------------------
function G_stateGame:getHenges()
  return henges
end

--------------------------------------------------------
function G_stateGame:getPlayerStats()
  return playerStats
end

--------------------------------------------------------
function G_stateGame:getPlayerCurrentAttributes()
  return playerStats.currentAttributes
end

--------------------------------------------------------
function G_stateGame:getDevotion(god)
  return playerStats.currentDevotion[god]
end

--------------------------------------------------------
function G_stateGame:reduceDevotion(faction, amount)
  self:alterDevotion(faction, -amount)
end
--------------------------------------------------------
function G_stateGame:clearDevotion(faction, amount)
  self:alterDevotion(faction, -playerStats.currentDevotion[faction])
end

--------------------------------------------------------
function G_stateGame:alterDevotion(faction, amount)
  if faction == nil or amount == nil then return end

  local s = playerStats.currentDevotion[faction]

  s = math.max(s + amount, 0)
  playerStats.currentDevotion[faction] = s

  if playerStats.currentDevotion[faction] > 0 then
    if not self.speechArea:isPropertyNonZero("gods_panel_available") then
      self.speechArea:setProperty("gods_panel_available", 1)
      --      self:openGodsPanel()
    end
  end
end

--------------------------------------------------------
function G_stateGame:reduceSin(faction, amount)
  self:alterSin(faction, -amount)
end

--------------------------------------------------------
function G_stateGame:alterSin(faction, amount)
  if faction == nil or amount == nil then return end

  local s = playerStats.currentSin[faction]
  local old_s = s

  if amount > 0 then
    self:tutorial("sin")
    self:increasePlayerFunStat("sinsCommitted", 1)
  end

  s = s + amount
  s = math.clamp(s, 0, 1)
  playerStats.currentSin[faction] = s

  if old_s < 1 and s == 1 then
    local sinned = true
    self:becomeCursed(faction, sinned)
  end
end

--------------------------------------------------------
function G_stateGame:getCurrentTownAttitude()
  return self.villageSim:getFactionStanding(self.currentWorldName)
end

--------------------------------------------------------
function G_stateGame:getRandomFactionTownNameFromID(id)
  local towns = { "Moon-upon-Thoss", "The_Red_Grove", "Barrow-Linn", "Hearthaven", "Harrowdus" }
  local r = tools.getRandomFloatWithIndex(id)
  r = 1 + math.floor(r * #towns)
  return towns[r]
end

--------------------------------------------------------
function G_stateGame:playMusicIfPossible()
  local filename = self:getIdealMusicName()
  if filename then
    LogInfo("Playing music: " .. filename)
    G_MusicHandler.play(filename)
  end
end

--------------------------------------------------------

--------------------------------------------------------
function G_stateGame:getIdealMusicName()
  local name = nil
  if G_jukeboxTrack and G_jukeboxTrack > 0 then
    name = G_Globals.musicFiles[G_jukeboxTrack]
    self:addText("Playing: " .. name)
  else
    local wd = self.currentWorldData
    if playerStats.currentZoomRawWorldName then
      local raw_data = worldData.getWorldDataWithName(playerStats.currentZoomRawWorldName)
      if raw_data and raw_data.music then wd = raw_data end
    end

    name = wd.music

    if wd.is100LevelDungeon then
      local depth = self:getDungeonDepth()
      local index = 1 + (depth % #G_Globals.dungeonMusicFiles)
      name = G_Globals.dungeonMusicFiles[index]
    end

    if self:isWorldOutside() then
      wd = worldData.getWorldDataWithName(G_nearestMajorLocationForMusic)
      name = wd.overworldRegionMusic
      if name == nil then
        name = wd.music
      end
    end

    if self.actorManager.player.isSailing then
      name = "AtSea.xm"
    end
  end

  if name then
    local filename = "music/" .. name -- pick file
    if love.filesystem.getInfo(filename) then
      if love.filesystem.getInfo(filename) ~= nil then
        return filename
      end
    else
      LogInfo("****** Could not find music file for " .. filename)
    end
  end
end

--------------------------------------------------------
-- Records where we were last on the Overworld map
function G_stateGame:updatePositionForMapUI()
  if self.currentWorldName == gOverworldName then
    local o_pos = G_Globals.cameraPosition:clone()
    playerStats.overworldPositionXY = { x = o_pos.x, y = o_pos.y }
  end
end

--------------------------------------------------------
function G_stateGame:getDurabilityDisplayText(v)
  local f = 0
  if v.maxDurability and v.maxDurability > 0 then
    f = v.durability / v.maxDurability
  end
  local fp = math.ceil(f * 100)
  local wear = 100 - fp
  if f >= G_Globals.durabilityLevelPristine then return "Pristine!" end -- (" .. wear .. "%)"; end
  if f >= G_Globals.durabilityLevelNormal then return "Good" end --  (" .. wear .. "%)"; end
  if f >= G_Globals.durabilityLevelDull then return "Damaged" end --  (" ..wear .. "%)"; end

  if v.use == "weapon" or v.use == "armour" then
    return "Worthless" -- (" .. wear .. "%)"
  end

  return "Broken!" --  (" .. wear .. "%)"
end

--------------------------------------------------------
function G_stateGame:madnessEffect()
  self:addRisingTextToActorWithID(self.actorManager.player.ID, "Amber!", colourList[YELLOW]) --, 20)
  G_playSFXRSound("madness")
  --  startScreenShakeTimeAndPower(0.5, 5)
end

--------------------------------------------------------
function G_stateGame:heatEffect()
  self:addRisingTextToActorWithID(self.actorManager.player.ID, "Hot!", colourList[WHITE]) --, 20)
  G_playSFXRSound("too_hot")
end

--------------------------------------------------------
function G_stateGame:isItemUsable(v)
  if v == nil then return false end
  if v.reqID and not self:isObjectDataIdentified(v) then return false end
  if v.use == "weapon"
      or v.use == "hold"
      or v.use == "armour"
      or v.use == "eat"
      or v.use == "drink"
      or v.use == "apply"
      or v.use == "affix"
      or v.use == "ring"
      or v.use == "wrap"
      or v.use == "dry"
      or v.use == "take"
      or v.use == "use"
      or v.use == "activate"
      or v.use == "lockpick"
      or v.use == "fishing"
      or v.use == "repair"
      or v.use == "complete"
      or v.use == "brew"
      or v.use == "base"
      or v.use == "shatter"
      or v.use == "offer"
      or v.use == "read" then
    return true
  end
  return false
end

--------------------------------------------------------
function G_stateGame:isItemInert(v)
  if v == nil then return false end
  return v.category == "key" or v.category == "trade" or v.category == "reagent" or v.category == "lamp" or
      v.category == "quest"
end

--------------------------------------------------------
function G_stateGame:isObjectWornOrWielded(v)
  for _, location_id in pairs(G_Globals.categoryToLocationIDs) do
    if v.ID == self.actorManager.player[location_id] then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:loadUISprites()
  gUISprites = {}
  local sprites = love.filesystem.getDirectoryItems("assets/sprites")
  for _, name in ipairs(sprites) do
    local split = tools.splitString(name, ".")
    if split[2] == "png" then
      gUISprites[split[1]] = love.graphics.newImage("assets/sprites" .. "/" .. name)
      gUISprites[split[1]]:setFilter("nearest", "nearest")
    end
  end
end

--------------------------------------------------------
function G_stateGame:getUISprite(name)
  return gUISprites[name]
end

--------------------------------------------------------
function G_stateGame:getTriggerDictionaryOnLevelAtXYZeroIndexed(x, y)
  return self.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(self.currentWorldName, x, y)
end

--------------------------------------------------------
function G_stateGame:getTriggerWithActionAtXYZeroIndexed(x, y, action)
  return self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, action)
end

--------------------------------------------------------
function G_stateGame:getAdjustedGamePriceForObjectData(data)
  if self:isObjectDataIdentified(data) then return data.price end

  if data.category == "potion" then return G_Globals.unknownPotionPrice end
  if data.category == "ointment" then return G_Globals.unknownPotionPrice end
  if data.category == "tool" then return G_Globals.unknownToolPrice end
  if data.category == "oil" then return G_Globals.unknownPotionPrice end
  if data.category == "wand" then return G_Globals.unknownWandPrice end
  LogInfo("Do not know price of " .. data.name)
  return 0
end

--------------------------------------------------------
function G_stateGame:isObjectIdentified(id)
  local data = self.actorManager.player.inventory[id]
  return self:isObjectDataIdentified(data)
end

--------------------------------------------------------
function G_stateGame:isObjectDataIdentified(data)
  return not data.reqID
      or self:isDedicatedToGod("lordsOfDust")
      or (playerStats.discoveries[data.objectType] and playerStats.discoveries[data.objectType] >= 1)
end

--------------------------------------------------------
---@param t string
---@return string
function G_stateGame:getModifiedObjectNameFromObjectType(t)
  assert(t, "Need object type")
  local o = self.inventoryPanel:getObjectFromObjectType(t)
  return self:getModifiedObjectName(o)
end


--------------------------------------------------------
---@param data table
---@param with_id_percentage boolean | nil
---@param with_count number | nil
---@return string
function G_stateGame:getModifiedObjectName(data, with_id_percentage, with_count)
  if data == nil then return "Unknown" end
  local str = data.alternativeName

  if not self:isObjectDataIdentified(data) then
    if with_id_percentage then
      local d_percent = playerStats.discoveries[data.objectType] or 0
      d_percent = math.floor(d_percent * 100)
      str = str .. " (ID: " .. d_percent .. "%)"
    end

    if with_count then
      if data.count > 1 then
        str = str .. " x" .. data.count
      end
    end

    return str
  end
  return data.name
end

--------------------------------------------------------
function G_stateGame:getInventoryObjectName(id)
  local data = self.actorManager.player.inventory[id]
  return G_stateGame:getModifiedObjectName(data)
end

--------------------------------------------------------
function G_stateGame:getModifiedObjectDescription(data)
  if not playerStats.recipesKnown then playerStats.recipesKnown = {} end

  if not self:isObjectDataIdentified(data) then
    local description = tools.replaceString(data.unknownDescription, "\\n", "\n")
    return description or "Unknown", true
  end

  local description = data.description

  description = tools.replaceString(data.description, "\\n", "\n")

  local recipe = playerStats.recipesKnown[data.objectType]
  if recipe then
    local recipe_result = self:getObjectDataWithObjectType(recipe)
    if recipe_result then
      description = "A herb used to brew " .. recipe_result.name .. "."
    end
  end

  return description
end

--------------------------------------------------------
function G_stateGame:getModifiedObjectShortName(data)
  if not self:isObjectDataIdentified(data) then
    return "?"
  end

  return data.shortName
end

--------------------------------------------------------
--------------------------------------------------------
function G_stateGame:updateGoodAndBadColours()
  self.badColour = { 1, 0, 0, 1 }
  self.goodColour = { 0, 1, 0, 1 }
--[[  if (math.floor(G_FixedFrame / 5) % 2) == 0 then
    self.badColour  = G_TertiaryColour
    self.goodColour = G_TertiaryColour
  end]]
end

--------------------------------------------------------
function G_stateGame:isPlayerNearTileWithRootName(root)
  local x2, y2 = self.map:convertWorldXYToMapXYZeroIndexed(self.actorManager.player.position.x,
          self.actorManager.player.position.y)
  for _, v in ipairs(tools.aroundNSEWCenter) do
    local nx = x2 + v[1]
    local ny = y2 + v[2]
    if self.map:getRootAtMapXYZeroIndexed(nx, ny) == root then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function G_stateGame:createLavaParticles(tick, px, py)
  if self.currentWorldData.isTown or self:isWorldOutside() then return end

  local is_in_flee_zone = self.isXYInFleeZone
  local get_root = self.map.getRootAtMapXYZeroIndexed
  local get_nsew = self.map.getNSEWAndSameFlagsAtMapXYZeroIndexed

  local map = self.map
  local tiles = {}

  local r = 8
  local div = r / self.map.width

  local min_x = math.max(2, px - r)
  local min_y = math.max(2, py - r)
  local max_x = math.min(self.map.width-1, px + r)
  local max_y = math.min(self.map.height-22, py + r)

  local number_of_tests_per_tick = 15
  for _ = 1, math.floor(number_of_tests_per_tick * tick * div) do
    G_PreRandomFunctionName = "createLavaParticles: X"
    local x = tools.random(min_x, max_x)
    G_PreRandomFunctionName = "createLavaParticles: Y"
    local y = tools.random(min_y, max_y)

    if not is_in_flee_zone(self, x, y) then
      local root = get_root(map, x, y)
      if root == "lava" then
        local dirs = {}
        local surround = get_nsew(map, x, y, 2) -- 1 = sea, 2 = lava, 3 = void
        if surround ~= 15 then
          if tools.band(surround, 1) == 0 then dirs[#dirs + 1] = 0 end
          if tools.band(surround, 2) == 0 then dirs[#dirs + 1] = 180 end
          if tools.band(surround, 4) == 0 then dirs[#dirs + 1] = 90 end
          if tools.band(surround, 8) == 0 then dirs[#dirs + 1] = 270 end

          G_PreRandomFunctionName = "createLavaParticles: get random direction"
          tiles[x .. ":" .. y] = { x = x, y = y, ang = tools.getRandomArrayEntryUsingToolRandom(dirs) }
        end
      end
    end
  end

  -- From the tiles we've hilighted, add lavaSpit
  for _, v in pairs(tiles) do
    G_PreRandomFunctionName = "createLavaParticles: lava spit chance"
    if tools.random() <= G_Globals.lavaSpitChance then
      local p = self.particleManager:addParticleEffect("lava_bubble", CVector(v.x, v.y), v.ang)
      p.damageAction = "rangedDamage"
      p.damageActionStopOnceHitActor = true
      local weapon_data = self:getObjectDataWithObjectType("lava")
      assert(weapon_data, "Lava particle has not been given weapon data")
      p.weaponData = tools.deepcopy(weapon_data)
    end
  end
end

--------------------------------------------------------
function G_stateGame:createSporeParticles(tick, px, py)
  if self.currentWorldName == gOverworldName then return end
  local is_in_flee_zone = self.isXYInFleeZone
  local get_root = self.map.getRootAtMapXYZeroIndexed
  local map = self.map
  local tiles = {}

  local dirs = { 0, 90, 180, 270 }

  local r = 8
  local edge = r
  local min_x = math.max(edge, px - r)
  local min_y = math.max(edge, py - r)
  local max_x = math.min(self.map.width  - edge, px + r)
  local max_y = math.min(self.map.height - edge, py + r)

  for _ = 1, math.floor(G_Globals.sporeSpitTestsPerTick * tick) do
    G_PreRandomFunctionName = "createSporeParticles: Chance of Spawning"
    if tools.random() < 0.1 then
      G_PreRandomFunctionName = "createSporeParticles: X"
      local x = tools.random(min_x, max_x)
      G_PreRandomFunctionName = "createSporeParticles: Y"
      local y = tools.random(min_y, max_y)
      if not is_in_flee_zone(self, x, y) then
        local root = get_root(map, x, y)
        if root == "mushrooms" then
          G_PreRandomFunctionName = "createSporeParticles: get random direction"
          tiles[x .. ":" .. y] = { x = x, y = y, ang = tools.getRandomArrayEntryUsingToolRandom(dirs) }
        end
      end
    end
  end

  -- From the tiles we've hilighted, add sporeSpit
  for _, v in pairs(tiles) do
    self:addRotSporeAtXYWithAngle(v.x, v.y, v.ang)
  end
end
--------------------------------------------------------
function G_stateGame:addRotSporeAtXYWithAngle(x, y, ang)
  if not ang then
    ang = tools.random() * 360.0
  end

  local p = self.particleManager:addParticleEffect("mushroom_bubble", CVector(x, y), ang)
  p.damageAction = "rangedDamage"
  p.damageActionStopOnceHitActor = true

  local weapon_data = self:getObjectDataWithObjectType("spore")
  assert(weapon_data, "Spore particle has not been given weapon data")
  p.weaponData = tools.deepcopy(weapon_data)
end

--------------------------------------------------------
function G_stateGame:rotXYIfAppropriate(x, y, creature_causing_this)
  -- Create rotling?
  local c = self.actorManager:getCorpseAtWorldXY(x, y)
  if c and c:canBecomeRotling() then
    self.actorManager:addActor("rotling", x, y)
    G_playSFXRSound("spores", self.actorManager:getVolumeOfSoundFromActor(c))
    c:kill()
    self.actorManager:removeActorWithID(c.ID)
    return
  end

  local root = self.map:getRootAtWorldXYZeroIndexed(x, y)
  if root and CCellData.isRottable[root] then
    -- Reveal hidden traps!
    local trap = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "fnTrap")
    if trap then
      if self:forceTriggerTrapAtXY(trap.data, x, y) then
        self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trap.ID)
      end
      return
    end
    ------------------------
    self.map:setCellAndNavigationAtWorldPositionXYIfPossible(x, y, "mushrooms")
    return true
  end
  return false
end

--------------------------------------------------------
function G_stateGame:boneXYIfAppropriate(x, y, creature_causing_this)
  local root = self.map:getRootAtWorldXYZeroIndexed(x, y)
  if root and CCellData.isFloor[root] then
    local trap = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "fnTrap")
    if trap then
      if self:forceTriggerTrapAtXY(trap.data, x, y) then
        self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trap.ID)
      end
      return
    end
    ------------------------
    self.map:setCellAndNavigationAtWorldPositionXYIfPossible(x, y, "bones")
    return true
  end
  return false
end

--------------------------------------------------------
function G_stateGame:addAmberFromTriggers()
  local trigger_data = self.triggerData
  local amber_triggers = trigger_data:getAllTriggersOnLevelWithActionName(self.currentWorldName, "amber")
  for _, v in ipairs(amber_triggers) do
    self.map:addAmberToWorldXYZeroIndexed(v.x, v.y, v.radius)
  end
end

--------------------------------------------------------
function G_stateGame:toggleDevotionGod(god)
  playerStats.currentlyFollowingGods[god] = not playerStats.currentlyFollowingGods[god]
end

--------------------------------------------------------
function G_stateGame:setDevotionGod(god, b)
  playerStats.currentlyFollowingGods[god] = b
end

--------------------------------------------------------
function G_stateGame:showDelayedAlertBox(text, width)
  self.delayedAlertBoxText = text
  self.delayedAlertBoxWidth = width
end

--------------------------------------------------------
function G_stateGame:killAllNonPlayerActors()
  for _, v in ipairs(self.actorManager.actorArray) do -- Kill ALL non-player actors
    if not v.isPlayer and v.actorType ~= "ship_player" and not v.isFollowingPlayer then
      v:kill()
    end
  end
end

--------------------------------------------------------
function G_stateGame:killAllParticles()
  self.particleManager:killAllExistingParticlesButNotParticleEmitters()
end

--------------------------------------------------------
function G_stateGame:discardObjectWithID(id)
  local item = self.actorManager.player:getInventoryItemWithID(id)
  local str = "You discard the " .. item.name .. "."
  self.alertBox:setActive(str, nil, nil, 400)
  self:addText(str)
  self.inventoryPanel:reduceInventoryItemWithID(id, 1)
  G_playSFXRSound("door_smash")
end

--------------------------------------------------------
-- Console support
--------------------------------------------------------
-- Can't use the "..." = "arg" thing because arg is already set up in Main for parameters passed to Love2d!
--------------------------------------------------------
function G_stateGame:console_monsters(r)
  local str = ""
  for _, v in ipairs(self.actorManager.actorArray) do
    if not v.isCorpse then
      str = str .. "\n" .. v.actorType .. ": at " .. v.position.x .. ", " .. v.position.y
    end
  end
  return str
end
----------------------------------------------------------------------------------------------------------------

function G_stateGame:console_rain(r)
  r = tonumber(r) or 1
  self.weather:setRainFraction(r)
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:console_tutorial(r)
  if r then
    tutorials.seen[r] = nil
  end

  self:tutorial(r)
end


----------------------------------------------------------------------------------------------------------------
function G_stateGame:console_dump_subchunks()
  local str = ""
  for y = 1, #self.actorManager.creatureSubChunkArray do
    for x = 1, #self.actorManager.creatureSubChunkArray[1] do
      for _, v in ipairs(self.actorManager.creatureSubChunkArray[y][x]) do
        local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(v.position.x, v.position.y)
        str = str .. "Subchunk " .. x .. ", " .. y .. " = " .. v.actorType .. " at WorldPosition " .. v.position.x .. ", " .. v.position.y .. " MapPosition " .. mx .. ", " .. my .. "\n"
      end
    end
  end
  return str
end

----------------------------------------------------------------------------------------------------------------
function G_stateGame:console_hint()
  local hints = help.getCurrentHintTableUsingProperies(self.speechArea.properties, playerStats, self.notePanel:getTagsAsDictionaryOfValues())
  local str = "Hints:"
  for _, v in ipairs(hints) do
    str = str .. "\n" .. v[1] .. " = " .. v[2]
  end

  return str
end
----------------------------------------------------------------------------------------------------------------
function G_stateGame:console_toggle_ui()
  G_Options.isLeftHandUIOpen = not G_Options.isLeftHandUIOpen
  return "Left hand UI Open: " .. tostring(G_Options.isLeftHandUIOpen)
end

----------------------------------------------------------------------------------------------------------------

function G_stateGame:console_spells()
  local str = ""
  if gSpells then
    for _, v in pairs(gSpells) do
      if v.properties.yellString then
        local tag = v.name
        if tag == nil then tag = v.location end
        if tag == nil then tag = "unknown" end
        str = str .. tag .. " = " .. v.properties.yellString .. "\n"
      end
    end
  end

  return str
end
--------------------------------------------------------
function G_stateGame:console_cast(name)
  if name ~= nil then
    local spell = nil
    for _, v in ipairs(gSpells) do
      if v.name == name then
        v.func(self)
        return
      end
    end
  end

  return "Spell must be one of: Raise, Mutate, Cool, Firewater, Dampen, Firewall, Destruction, Mist, Mirror, Bounty, Sluggish, Enshroud, Apostasy, Kindle, Avian, Shake"
end

--------------------------------------------------------
local test_dungeon_data = {}
test_dungeon_data = {chunkArray = {"cave_w_formation", "cave_01", "cave_02",  "cave_03",  "cave_04",  "cave_05",  "cave_06",  "cave_07",  "cave_08",  "cave_09",  "cave_10",  "cave_11",  "cave_12",  "cave_13",  "cave_14",  "cave_15", "cave_curvy_01", "cave_entry_exit_01", "cave_lake_01", "cave_stairs_01"},
                        torchChance = 0.5,
                        mushroomChance = 0.1,
                        grassChance = 0.1,
                        arrowSlitChance = 0,
                        chestTreasureSet = "treasure_chest_basic",
                        dungeonTreasureSet = "treasure_basic",
                        mainTreasureSet = {["flame_cloak"] = 1},
                        isTower = false,
                        needsExitKey = true,
                        junkCells = {"web", "bones"},
                        replaceCells  = {wall = "treeSingle", arrowSlit = "bushSingle", cave = "treeSingle", secretDoor = "secretDoorTree", woodFloor = "grass"},
                        miniBossProbs = {wildman_champion = 1; ripper = 1},
                        monsterGroups = {hornets_3 = 10, beetles_2 = 10, wildmen_1 = 5},
                        barracksMonsterGroup = "bandits_3",
                        trapWeights = {spikes = 1},
                        dungeonMask = DUNGEON_MASK_LAYOUT.generate ,
                      }

function G_stateGame:console_wang()
  local entry = "Overworld"
  local exit = "dungeon1-02"
  local difficulty = 1
  self.triggerData:deleteAllTriggersOnLevel(self.currentWorldName) -- Clear the loaded trigger data just in case
  self:createChunkDungeonLevel(test_dungeon_data, entry, exit, difficulty)

--  self:console_map()
--  self:console_teleport(40, 40)
  return "wanged"
end

local test_ruin_data = {}
test_ruin_data = {
  chunkArray = {"ruin_blank", "ruin_chest_1", "ruin_monster_1", "ruin_turret_1"},
  torchChance = 0.5,
  mushroomChance = 0.1,
  grassChance = 0.1,
  arrowSlitChance = 0,
  chestTreasureSet = "ruin_treasure_set",
  isTower = false,
  needsExitKey = false,
  junkCells = {"web", "bones"},
  replaceCells  = {},
  normalChestCount = 1,
  miniBossProbs = {noman = 1, tank_cardinal = 1, tank_diagonal = 1, tank_alternating = 1, tank_tracker = 1},
  monsterGroups = {constructs_3 = 1},
  trapWeights = {spikes = 1},
}

function G_stateGame:console_ruin()
  local difficulty = 1
  local seed = G_Frame
  self.triggerData:deleteAllTriggersOnLevel(self.currentWorldName) -- Clear the loaded trigger data just in case
  self:createChunkDungeonLevel(test_ruin_data, nil, nil, difficulty, seed)
  self:console_map()
--  self:console_teleport(40, 40)
  return "ruined"
end


--------------------------------------------------------
function G_stateGame:console_killparticles()
  self.particleManager:clear()
end
--------------------------------------------------------
function G_stateGame:console_checkpoint(name, x, y)
  if name == nil then
    local t = self:loadCheckpoint()
    if t then
      return t.name .. " " .. " x = " .. t.x .. " y = " .. t.y
    end
  end

  if name and x and y then
    x = tonumber(x)
    y = tonumber(y)
    self:setCheckpoint(name, x, y)
    return "checkpoint set"
  end
  return "Need name, x and y for this command"
end
--------------------------------------------------------
function G_stateGame:console_dotask(name)
  if name == nil then
    local str = achievements.getAllAchievementNamesAndState()
    return str
  end

  local did_task = false
  local var, val = achievements.getVarAndValRequirementsForAchievementWithName(name)
  if var and val then
    -- Perform any combo tasks if they exist
    for _, combo in pairs(achievements.combinations) do
      if combo.variable == var then
        for _, check in ipairs(combo.checks) do
          if self:processAchievement(check, 1) then
            did_task = true
          end
        end
      end
    end

    -- Perform any non-combo tasks if they exist
    if not did_task then
      self:processAchievement(var, tonumber(val))
    end

    return "Performed: " .. name .. ": " .. var .. " = " .. val
  end

  return "No task with label: " .. name
end
--------------------------------------------------------
function G_stateGame:console_minireset()
  self:updateAllMiniDungeons()
end
--------------------------------------------------------
function G_stateGame:console_end()
  self:startFinalSequence()
  return "Ending"
end
--------------------------------------------------------
function G_stateGame:console_uniquedead()
  if playerStats.uniqueEnemiesKilled == nil then return "No unique enemies killed" end
  local t = ""
  for location, enemies in pairs(playerStats.uniqueEnemiesKilled) do
    for e, v in pairs(enemies) do
      t = t .. "{" .. location .. "," .. e .. "},"
    end
  end

  return "Enemies killed: " .. t
end

--------------------------------------------------------
function G_stateGame:console_wizardmode()
  G_WizardModeOn = not G_WizardModeOn
  return "WizardMode: " .. tostring(G_WizardModeOn)
end
--------------------------------------------------------
function G_stateGame:console_alltuts()
  local tuts = {}
  for k, v in pairs(tutorials.data) do
    tuts[#tuts + 1] = k
  end

  table.sort(tuts, function (a, b) return a < b end)

  for _, v in ipairs(tuts) do
    self:tutorial(v)
  --    self.notePanel:addNote("Tutorial", self.currentWorldData.displayName, v.text, v.title)
  end

end

function G_stateGame:console_rt()
  local ss =
  {
    "Time passes",
    "You are hit for {col1}10{white}!",
    "You are hit for {col1}12{white}!",
    "{col2}Critical Hit!",
    "You are blocked!",
    "You sense the weather change.",
    "Something growls nearby",
    "One of your potions breaks!",
    "You hear a {col1}terrifying{white} song!",
    "You begin to feel hungry.",
    "Your ward begins to flicker",
    "You have {col1}Sinned!{white}.",
    "The gods are pleased.",
    "One of your {col1}rations{white} rots away.",
    "Time passes. It is a {col1}new moon{white}!",
    "You sense something hostile nearby.",
    "You hear the sound of breaking wood.",
    "You can now afford a new {col1}Gift{white}!",
    "You pick up {col1}67 {white}Guineas!",
    "You pick up {col1}32 {white}Guineas!",
    "You pick up {col1}19 {white}Guineas!",
    "You shift your pack on your back.",
    "You cannot move there!",
    "Amber!",
    "You lack the skill to wield that.",
    "New note added.",
    "You wait.",
    "You begin to feel better.",
    "You are no longer {col1}blind{white}.",
    "You are no longer {col1}mad{white}.",
    "You are no longer {col1}bleeding{white}.",
    "You are no longer {col1}stunned{white}.",
    "You are no longer {col1}enraged{white}.",
    "You are no longer {col1}wet{white}.",
    "You are no longer {col1}oily{white}.",
    "Invalid target.",
    "You wipe off the oil",
    "You rant and rave.",
    "Nothing.",
  }

  for i = 1, 10 do
    self:addText(ss[tools.random(#ss)])
  end
end
--------------------------------------------------------
function G_stateGame:console_sin(god_number)
  if god_number == nil then return "Needs a god number" end
  god_number = tonumber(god_number)
  if god_number == nil then return "Needs a god *number*, not a string!" end

  local faction = G_Globals.skillFactions[god_number]
  if faction == nil then return "Not a valid faction number: " .. god_number end
  self:alterSin(faction, 1)
  return "Sinned against: " .. faction
end
--------------------------------------------------------
function G_stateGame:console_walkable(limiter) -- The Limiter is the number of cells we give up on checking if they are walkable
  local tiles = self.map:getLocalWalkableCellArrayWithLimiterAtWorldXY(self.actorManager.player.position.x, self.actorManager.player.position.y, limiter)
  LogInfo("Walkable tiles", #tiles)
end

--------------------------------------------------------
function G_stateGame:console_threats()
  local t = self.actorManager.player.target or self.actorManager.player
  local str = "Threat IDs: "

  if t then
    for k, v in pairs(t.threatDictionary) do
      str = str .. k .. ", "
    end
  end

  return str
end
--------------------------------------------------------

function G_stateGame:console_givelore(x)
  return tools.decayString(tools.getRandomArrayEntryUsingToolRandom(G_Strings.lore), 0.1)
end
--------------------------------------------------------
function G_stateGame:console_givenotes()
  for k, v in pairs(tutorials.data) do
    self.notePanel:addNote("Tutorial", self.currentWorldData.displayName, v.text, v.title)
  end
  return "Done"
end
--------------------------------------------------------
function G_stateGame:console_givespell(x)
  local s = G_Strings.spell
  local r = tools.getRandomArrayEntryUsingToolRandom(s)
  if r ~= nil then
    return r[3] .. ":" .. r[1]
  else
    return "Nothing"
  end
end

--------------------------------------------------------
function G_stateGame:console_enrage()
  if self.actorManager.player.target == nil then return "Needs a target!" end
  self.actorManager.player.target:startEnrage(100)
  return "Target enraged"
end

--------------------------------------------------------
function G_stateGame:console_colour(h1, h2, h3, sat)
  if h1 and h2 == nil then
    local set = G_Globals.colourSets[h1]
    if set == nil then return "No colour set with name: " .. h1 end

    h1 = set.hue1
    h2 = set.hue2
    h3 = set.hue3
    sat = set.sat
  elseif h1 == nil then
    h1 = math.random()
    if math.random() > 0.5 then
      h2 = h1 - 0.1 - math.random() * .8
      h3 = h2 - 0.1 - math.random() * .8
    else
      h2 = h1 + 0.1 + math.random() * .8
      h3 = h2 + 0.1 + math.random() * .8
    end

    sat = 0.5

    h1 = tools.roundTo2DP(h1)
    h2 = tools.roundTo2DP(h2)
    h3 = tools.roundTo2DP(h3)
  end

  h1 = tonumber(h1)
  h2 = tonumber(h2)
  h3 = tonumber(h3)
  sat = tonumber(sat or 0.5)

  while h1 > 1 do h1 = h1 - 1 end
  while h2 > 1 do h2 = h2 - 1 end
  while h3 > 1 do h3 = h3 - 1 end

  while h1 < 0 do h1 = h1 + 1 end
  while h2 < 0 do h2 = h2 + 1 end
  while h3 < 0 do h3 = h3 + 1 end

  G_DebugHue1 = h1
  G_DebugHue2 = h2
  G_DebugHue3 = h3
  G_DebugSaturation = sat

  return "Colour: " .. h1 .. "," .. h2 .. "," .. h3 .. "," .. sat
end
--------------------------------------------------------
function G_stateGame:console_dumpmap()
  self:createMassiveOverworldMap()
--  self:dumpMap()
  return "Dumped map to WholeMap.png"
end
--------------------------------------------------------
function G_stateGame:console_fix()
  self.actorManager.player.maxPoise   = G_MAX_POISE
  self.actorManager.player.poise      = G_MAX_POISE
  self.actorManager.player.maxHealth  = G_MAX_HEALTH
  self.actorManager.player.health     = G_MAX_HEALTH
  playerStats.maxHealth               = G_MAX_HEALTH
  playerStats.currentAttributes.maxHealth = G_MAX_HEALTH
  playerStats.lastShipPositions = {}
end

--------------------------------------------------------
function G_stateGame:console_overflow()
  return self.actorManager:getOverflowCreaturesAsString()
end
--------------------------------------------------------
function G_stateGame:console_checkworld()
  local entrances = {
      "cave_entrance",
      "town",
      "village",
      "ferryBuilding",
      "singleHouse",
      "henge",
      "ruin",
      "lesserRuin",
      "temple",
      "necropolis",
      "tower",
      "stairsUp",
      "stairsDown",
      "warpOff",
      "floorSpikesOn",
      "floorSpikesOff",
      "web",
      "secretDoor",
      "floorDoor",
      "chestClosed",
      "chestLocked",
      "fountain",
      "plateOff",
      "plateOn",
  }

  local str = ""
  local path = SAVE_PATH .. "/Overworld.png"
  local image_data = love.image.newImageData(path)
  assert(image_data, "Cannot find image data on path" .. path)

  --Go through the main world map, get the tiles and fill map with ONLY paths and bridges
  for y = 0, G_OverworldHeight - 1 do
    for x = 0, G_OverworldWidth - 1 do
      local r, g, b = image_data:getPixel(x, y)
      local index   = tools.convertRGToTileIndex(r, g)
      local cell    = CCellData.cellTypeArray[index]

      for _, v in ipairs(entrances) do
        if cell.root == v then
          local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(gOverworldName, x, y, "playerStart")
          if trigger == nil then
            str = str .. "No playerStart at: " .. x .. "," .. y .. "\n"
            break
          end
        end
      end
    end
  end

  for k, v in pairs(self.triggerData.data[gOverworldName]) do
    if v.action == "mon" then
      local r, g, b = image_data:getPixel(v.x, v.y)
      local index   = tools.convertRGToTileIndex(r, g)
      local cell    = CCellData.cellTypeArray[index]
      if cell.root == "mountains" then
        str = str .. "Monster generator in mountain at: " .. v.x .. "," .. v.y .. "\n"
      end
    end
  end

  return str
end

--------------------------------------------------------
function G_stateGame:console_discard(x, n)
  if not x then return "Need an item to discard" end
  n = n or 1
  local data = self:getObjectDataWithObjectType(x)
  if not data then return "Cannot discard an item that does not exist" end
  local item = self.actorManager.player:getInventoryItemWithObjectType(x)
  if not item then return "You are not holding any '" .. x .. "'!" end
  self.inventoryPanel:reduceInventoryItemWithID(item.ID, n)
  return "Discarded " .. x
end

--------------------------------------------------------
function G_stateGame:console_rebuild(level)
  if self.currentWorldData.dungeonType then return "Cannot reset dungeon while you are in one!" end

  if level then
    if worldData.getWorldDataWithName(level) then
      self:deleteDungeonWithRootName(level)
      return "Okay"
    else
      return "No world found with name: " .. level
    end
  end


  self.killAllDungeons = self:createDungeonKillFile(true)
  -----------------
  -- Go through all the 'true' dungeons and delete them completely, so they don't cause issues due to the png and csv files not matching
  for k, v in pairs(self.killAllDungeons) do
    if v then
      self:deleteDungeonWithRootName(k)
    end
  end

  return "Overworld reloaded and Dungeons rebuilt"
end

--------------------------------------------------------
function G_stateGame:console_recipes()
  local str = ""
  if not playerStats.recipesKnown then return "No recipe list" end
  for k, v in pairs(playerStats.recipesKnown) do
    str = str .. k .. " = " .. v .. ", "
  end
  return "Recipes known: " .. str
end

--------------------------------------------------------
function G_stateGame:console_stats()
  local stats = {
  "stepsTaken",
  "creaturesKilled",
  "foodEaten",
  "daysPassed",
  "moonsPassed",
  "yearsPassed",
  "leaguesSailed",
  "ruinsFound",
  "ruinsPlundered",
  "fishCaught",
  "herbsFound",
  "berriesFound",
  "potionsDrunk",
  "nightsSlept",
  "rudeAwakenings",
  "giftsUsed",

  "wolfGiftsUsed",
  "witchGiftsUsed",
  "dustGiftsUsed",
  "harlequinGiftsUsed",
  "angelsGiftsUsed",

  "timesDied",
  "timesBlocked",
  "totalDamageTaken",
  "totalDamageInflicted",
  "sinsCommitted",
  "spellsCast",
  }
  local str = ""
  for _, v in ipairs(stats) do
    local val = 0
    if playerStats.funStats[v] then val = playerStats.funStats[v] end
    str = str .. "\n" .. v .. " = " .. val
  end
  return str
end

--------------------------------------------------------
function G_stateGame:console_factions()
  local fs = self.villageSim.factionStanding
  local str = ""
  for k, v in pairs(fs) do
    local wd = self:getWorldDataWithName(k)
    if wd.isTown then
      str = str .. k .. " " .. v .. "\n"
    end
  end
  return str
end
--------------------------------------------------------
function G_stateGame:console_ihatefluttermind()
  G_isDXVersion = not G_isDXVersion
  if G_isDXVersion then
    return("That makes me sad. :-(")
  end
  return("Okay, that's really weird.")
end

--------------------------------------------------------
function G_stateGame:console_tile(tile, x, y)
  if not tile then return end
  local px = self.actorManager.player.position.x
  local py = self.actorManager.player.position.y
  x = x or 0
  y = y or 0

  if CCellData.getCellDataWithName(tile) then
    local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(px + x, py + y)
    self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(cx, cy, tile)
    return "Placed"
  end

  return "No cell type with name: " .. tile
end
--------------------------------------------------------

function G_stateGame:console_ships()
  if not playerStats.lastShipPositions then return "No ship locations" end
  local str = ""
  for _, v in ipairs(playerStats.lastShipPositions) do
    str = str .. v.x .. " " .. v.y .. "\n"
  end

  if str == "" then return "No anchored ships" end
  return str
end
--------------------------------------------------------
function G_stateGame:console_nodraw()
  G_NoDraw = not G_NoDraw
  return "G_NoDraw: " .. tostring(G_NoDraw)
end
--------------------------------------------------------
function G_stateGame:console_auto()
  G_AutoPlay = not G_AutoPlay
  G_TurnsOfAutoPlay = 0
  self:console_god()
--  G_NoDraw = true

  return "AutoPlay: " .. tostring(G_AutoPlay)
end
--------------------------------------------------------
function G_stateGame:console_subchunks()
  G_DebugTurnOffActorSubChunkArraySpeedup = not G_DebugTurnOffActorSubChunkArraySpeedup
  if G_DebugTurnOffActorSubChunkArraySpeedup then return "No sub-chunks: processing entire ActorManager.actorArray" end
  return "Using sub-chunks instead of the whole CActorManager.actorArray"
end
--------------------------------------------------------
function G_stateGame:console_forgetship()
  playerStats.shipOwned = false
end

--------------------------------------------------------
function G_stateGame:console_reveal(x)
  if not x then return "Needs a location" end
  self.speechArea:revealLocation({ x })
  return "revealed ", x
end

--------------------------------------------------------
function G_stateGame:console_carrying()
  local t = self.actorManager.player.target
  if not t then return "No target" end

  if t.carryingObject then return t.carryingObject else return "Carrying nothing" end
end

--------------------------------------------------------
function G_stateGame:console_clearships()
  playerStats.lastShipPositions = {}
  return "Cleared ship position records"
end

--------------------------------------------------------
function G_stateGame:console_runs()
  if not self:isDungeonName(self.currentWorldName) then return "Not a dungeon" end

  local success = self:getSuccessfulRunCount() or "None"
  local runs    = self:getRunCount() or "None"

  return "Runs: " .. runs .. " Successes:" .. success
end

--------------------------------------------------------
function G_stateGame:console_park()
  if self:parkShip() then
    return "Ship parked"
  end
  return "No ship to park, or no location to park it"
end

--------------------------------------------------------
function G_stateGame:console_curse(n)
  for i, v in ipairs(G_Globals.skillFactions) do
    --    if v ~="deathsHarlequin" then
    --    end
    self:becomeCursed(v, true)
  end -- remove Deaths Harlequin from the list
  return "Cursed by all gods"
end

--------------------------------------------------------
function G_stateGame:console_setproperty(p, q)
  if p == nil then return ("Needs a property name.") end
  if q ~= nil and tonumber(q) == nil then return ("The parameter should be a value") end
  self.speechArea.properties[p] = q
  return "Property: " .. p .. " set."
end

--------------------------------------------------------
function G_stateGame:console_books()
  local str = ""
  for _, w in ipairs(worldData.data) do
    local triggers = self.triggerData:getAllTriggersOnLevelWithActionName(w.name, "book")
    if triggers ~= nil and #triggers > 0 then
      LogInfo("World: " .. w.name)

      for _, v in ipairs(triggers) do
        LogInfo("Book: " .. v.data)
        if G_Strings[v.data] == nil then return "No book for trigger: " .. v.data .. " in " .. w.name end

        self:readItem(v.data)
      end

      str = str .. "Read " .. #triggers .. " books.\n"
    end
  end

  return str
end

--------------------------------------------------------
function G_stateGame:console_cleartuts()
  tutorials.seen = {}
  return "Tutorial history cleared"
end

--------------------------------------------------------
function G_stateGame:console_engageslow()
  G_EngagementReducesSpeed       = true
  G_EngagementStopsPoiseRecharge = false
  return "Being next to enemies now slows you"
end

--------------------------------------------------------
function G_stateGame:console_engagepoise()
  G_EngagementReducesSpeed       = false
  G_EngagementStopsPoiseRecharge = true
  return "Being next to enemies now stops poise rechage"
end

--------------------------------------------------------
function G_stateGame:console_drop(item, x, y)
  x = tonumber(x or 0)
  y = tonumber(y or 0)

  if item == nil then return "You need to pass in an item name" end
  local data = self:getObjectDataWithObjectType(item)
  if data == nil then
    return "No such object as " .. item
  end

  x = self.actorManager.player.position.x + x
  y = self.actorManager.player.position.y + y
  self.triggerData:addToLevel(self.currentWorldName, x, y, 0, "object", item, 1)

  return "Being next to enemies now stops poise rechage"
end

--------------------------------------------------------
function G_stateGame:console_count(actor_type)
  if actor_type == nil then return "You need to pass in an actorType: e.g. beetle" end
  local count = 0
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if v.actorType == actor_type then
      count = count + 1
    end
  end

  return "Found " .. count .. " of " .. actor_type
end

--------------------------------------------------------
function G_stateGame:console_speech(town, actor, tag)
  if tag then
    tag = tag:lower()
  end

  if town == nil then
    local towns = ""
    for k, v in pairs(self.speechArea.speakerDialogueSets) do
      towns = towns .. ", " .. k
    end
    return "You need to pass in a town: e.g. " .. towns
  end

  if actor == nil then return "You need to pass in an actor: e.g. villager1" end

  local lines = self.speechArea.speakerDialogueSets[town]
  if lines == nil then return "No dialogue found for town: " .. town end
  if lines[actor] == nil then return "No dialogue found for actor: " .. actor .. " in town: " .. town end
  local count = tools.getLengthOfTable(lines[actor])

  local town_data = self.speechArea.speakerKeywords[town]
  assert(town_data, "No speakerKeywords for town: " .. town)
  local actor_data = self.speechArea.speakerKeywords[town][actor]
  assert(actor_data, "No speakerKeywords for actor: " .. actor)

  local tags = ""
  for i, v in ipairs(actor_data) do
    tags = v .. ", " .. tags
    if v == tag then return "Found keyword!" end
  end

  if tag == nil then
    return "Found tags: " .. tags .. " for " .. actor .. " in " .. town
  end

  return "Could not find keyword: " .. tag .. " for speaker " .. actor .. " in town " .. town
end

--------------------------------------------------------


--------------------------------------------------------
function G_stateGame:console_charm()
  if self.actorManager.player.target then
    self.actorManager.player.target.charmedByID = self.actorManager.player.ID
  end
end

--------------------------------------------------------
function G_stateGame:console_warp(city, a, b, c, d, e, f)
  if not self:isWorldOutside() then return "warp command only works in the Overworld" end

  if city == nil then city = "Moon-upon-Thoss" end

  -- Allow cities with more than one word in the name
  if a then city = city .. " " .. a end
  if b then city = city .. " " .. b end
  if c then city = city .. " " .. c end
  if d then city = city .. " " .. d end
  if e then city = city .. " " .. e end
  if f then city = city .. " " .. f end

  local x, y = self.triggerData:findTriggerXYOnLevelWithActionAndData(self.currentWorldName, "playerStart", city)
  if x == nil then
    x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, city)
  end

  if x == nil then
    local list = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "playerStart")
    local str = "City with name: " .. city .. " not found. Try:\n"
    if list ~= nil then
      for i, v in ipairs(list) do
        str = str .. v.data .. ", "
      end
    end
    return str
  end

  self.actorManager.player:forceToXY(x, y)
  self.actorManager:forceBoundsCheck()
end

--------------------------------------------------------
function G_stateGame:console_wind(dir)
  if not dir then return "Needs a wind direction in letter form" end
  local num_dir = tools.NESWToDirection[dir]
  if not num_dir then return "Needs a wind direction in letter form" end
  self.weather:forceWindDirection(num_dir)
  return "Set wind to: " .. dir
end

--------------------------------------------------------
function G_stateGame:console_heal()
  if not self.actorManager.player.target then return "Heal needs a target" end

  self.actorManager.player.target:setHealth(self.actorManager.player.target.maxHealth)
  return "Healed"
end

--------------------------------------------------------
function G_stateGame:console_starve()
  playerStats.food = 0
  return "Starving"
end

--------------------------------------------------------
function G_stateGame:console_amber()
  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.actorManager.player.position.x, self.actorManager.player.position.y)
  self:explodeRandomAreaAroundXY(map_x, map_y, G_Globals.amberTrapEffectRadius, "mad", nil, nil, nil)
end

--------------------------------------------------------
function G_stateGame:console_pkill()
  self.particleManager:clear()
  return "All particles killed!"
end

--------------------------------------------------------
function G_stateGame:console_killme()
  self.actorManager.player:reduceHealthAndDieIfAppropriate(100000, nil, true)
  return "Dead"
end

--------------------------------------------------------
function G_stateGame:console_kill(id)
  if id == nil then return "Kill requires and ID. Find it by pressing '//'." end

  local live_count = 0
  local dead_count = 0
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if v.ID == tonumber(id) then
      v:kill()
      return "Removed creature: " .. id
    end
  end
  return "No creatures found with ID: " .. id
end

--------------------------------------------------------
function G_stateGame:console_killa(n)
  if n then n = tonumber(n) end
  local live_count = 0
  local dead_count = 0
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if not v.isPlayer and (self.actorManager.player.target ~= v) then
      if v.ID ~= n then
        if v.isDead or v.isCorpse then
          dead_count = dead_count + 1
        else
          live_count = live_count + 1
        end
        v:kill()
      end
    end
  end
  return live_count .. " live creatures killed. " .. dead_count .. " dead creatures cleared."
end

--------------------------------------------------------
function G_stateGame:console_kille(n)
  if n then n = tonumber(n) end
  local live_count = 0
  local dead_count = 0
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if v.faction == "enemy" and (self.actorManager.player.target ~= v) and v.charmedByID ~= self.actorManager.player.ID then
      if v.ID ~= n then
        if v.isDead or v.isCorpse then
          dead_count = dead_count + 1
        else
          live_count = live_count + 1
        end
        v:kill()
      end
    end
  end
  return live_count .. " live creatures killed. " .. dead_count .. " dead creatures cleared."
end

--------------------------------------------------------
function G_stateGame:console_killtype(t)
  local live_count = 0
  local dead_count = 0
  local list = self.actorManager:getAllCreaturesOfType(t)
  for _, v in ipairs(list) do
    if v.isDead or v.isCorpse then
      dead_count = dead_count + 1
    else
      live_count = live_count + 1
    end
    v:kill()
  end
  return live_count .. " live creatures killed. " .. dead_count .. " dead creatures cleared."
end

--------------------------------------------------------
function G_stateGame:console_killu()
  local live_count = 0
  local dead_count = 0
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if not v:getIsVisibleToPlayer() then
      if v.isDead or v.isCorpse then
        dead_count = dead_count + 1
      else
        live_count = live_count + 1
      end
        v:kill()
    end
  end
  return live_count .. " live creatures killed. " .. dead_count .. " dead creatures cleared."
end

--------------------------------------------------------
function G_stateGame:console_skills()
  local skills = self.skillTree:activateAllSkillsInGrid()
  local skills_added = ""

  for i, v in ipairs(skills) do
    skills_added = skills_added .. v

    if i < #skills then
      skills_added = skills_added .. ", "
    end
  end
  return "Added Skills: " .. skills_added
end

--------------------------------------------------------
function G_stateGame:console_mon(mon, offset_x, offset_y, item)
  if mon == nil then return "'mon' needs a monster name" end

  offset_x = tonumber(offset_x) or 0
  offset_y = tonumber(offset_y) or 0

  local x = self.actorManager.player.position.x + offset_x
  local y = self.actorManager.player.position.y + offset_y

  return self:createCreatureAtXYWithItem(mon, x, y, item)
end

--------------------------------------------------------
function G_stateGame:console_group(group_name)
  if group_name == nil then return "'group' needs a monster group name" end

  local group_data = self.actorManager:getMonsterGroupWithName(group_name)
  if group_data == nil then return "Monster Group name: " .. group_name .. " does not exist." end

  self.actorManager:spawnGroupWithNameDirectionAndStatuses(group_name, 1)
  return "Created: " .. group_name
end

--------------------------------------------------------
function G_stateGame:console_addtext(t)
  if t == nil then return "You need to say what you want added to the text box!" end
  self:addText(t)
  return "Added text"
end

--------------------------------------------------------
function G_stateGame:console_removetext(t)
  self:removeText()
  return "Removed the most recent line of text"
end

--------------------------------------------------------
function G_stateGame:console_moveby(id, x, y)
  if id == nil or x == nil or y == nil then return "Needs a creature ID, plus x and y movement" end

  id = tonumber(id)
  if id == nil or x == nil or y == nil then return "Needs a creature ID, plus x and y movement" end

  x = tonumber(x)
  y = tonumber(y)

  local actor = self.actorManager:getActorWithID(id)
  if actor == nil then
    self.actorManager:getActorWithUniqueName(id)
    if actor == nil then
      return "No actor with ID or Unique Name: " .. id
    end
  end

  actor:teleportTo(actor.position.x + x, actor.position.y + y)
  return "Moved creature"
end

--------------------------------------------------------
function G_stateGame:console_moveto(id, x, y)
  if id == nil or x == nil or y == nil then return "Needs a creature ID, plus x and y movement" end

  id = tonumber(id)
  if id == nil or x == nil or y == nil then return "Needs a creature ID, plus x and y movement" end

  x = tonumber(x)
  y = tonumber(y)

  local actor = self.actorManager:getActorWithID(id)
  if actor == nil then
    self.actorManager:getActorWithUniqueName(id)
    if actor == nil then
      return "No actor with ID or Unique Name: " .. id
    end
  end

  actor:teleportTo(x, y)
  return "Moved creature"
end


--------------------------------------------------------
function G_stateGame:createCreatureAtXYWithItem(mon, x, y, item)
  if self.currentWorldName == gOverworldName then
    if mon ~= "trader_outside" and mon ~= "ship_player" and mon ~= "sea_monster" and self.actorManager:getMonsterGroup(mon) == nil then
      return "No such monster group as: '" .. mon .. "!"
    end
  else
    if self.actorManager.actorData[mon] == nil then
      local monster_names = ""
      local i = 0
      for k, v in pairs(self.actorManager.actorData) do
        i = i + 1
        monster_names = monster_names .. k .. ", "
        if i % 10 == 0 then -- 10 names per line
          monster_names = monster_names .. "\n"
        end
      end

      return "No such monster as: '" .. mon .. "'!\nValid monsters are:" .. monster_names
    end
  end

  if self.currentWorldName == gOverworldName and mon ~= "trader_outside" and mon ~= "ship_player" and mon ~= "sea_monster" then
    local cell_data = self.actorManager.map:getCellDataAtWorldXYZeroIndexed(x, y)
    --    x, y, _ = self.actorManager:findNearbyWorldXYForCreatureWithName("overworld_enemy", x, y)
    if x == nil then return "No room for monster: " .. mon end

    self.actorManager:spawnSpecificOutsideEnemy(mon, x, y)
    return "Spawned outside enemy"
  end

  x, y, _ = self.actorManager:findNearbyWorldXYForCreatureWithName(mon, x, y)

  if x == nil then return "No room for monster: " .. mon end

  local actor = self.actorManager:addActor(mon, x, y, nil, nil)
  if actor == nil then
    return "Could not create monster: " .. mon
  end

  if item and item ~= "" then
    if self:getObjectDataWithObjectType(item) then
      actor.carryingObject = item
    else
      return "No item named: " .. item
    end
  end

  return "Created: " .. mon
end

--------------------------------------------------------
-- Find all objects, in chests, on the floor, or on creatures
function G_stateGame:console_listobjects()
  local strs = {}
  local array = nil
  array = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "container")
  for _, v in ipairs(array) do
    local obj = self:getObjectDataWithObjectType(v.data)
    strs[#strs+1] = "In container: Name: " .. obj.name .. " type:".. obj.objectType .." x: " .. v.x .. " y: " .. v.y
  end

  array = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "object")
  for _, v in ipairs(array) do
    local obj = self:getObjectDataWithObjectType(v.data)
    strs[#strs+1] = "On floor: Name: " .. obj.name .. " type:" .. obj.objectType .. " x: " .. v.x .. " y: " .. v.y
  end

  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if v.carryingObject then
      local obj = self:getObjectDataWithObjectType(v.carryingObject)
      strs[#strs+1] = "On " .. v.actorType .. ": Name: " .. obj.name .. " type:" .. obj.objectType .. " x: " .. v.position.x .. " y: " .. v.position.y
    end
  end

  return table.concat(strs, "\n")
end
--------------------------------------------------------
function G_stateGame:thingExistsHere(name)
  if name == nil then return nil end

  local thing = self.actorManager:getActorWithUniqueName(name)
  if thing == nil then
    thing = self.actorManager:getActorWithDisplayName(name)
  end

  if thing then return true end

  for _, v in ipairs(self.actorManager.actorArray) do
    if v.actorType == name then
      return true
    end

    if v.carryingObject == name then
      return true
    end
  end

  for _, v in pairs(self.triggerData.data[self.currentWorldName]) do
    if v.data == name then
      if v.action == "object" then
        return true
      end

      if v.action == "container" then
        return true
      end
    end
  end

  return nil
end

--------------------------------------------------------
function G_stateGame:console_where(name)
  if name == nil then return "'Where' needs a name." end

  local thing = self.actorManager:getActorWithUniqueName(name)
  if thing == nil then
    thing = self.actorManager:getActorWithDisplayName(name)
  end

  if thing then return name .. " is at: " .. thing.position.x .. ", " .. thing.position.y end

  for _, v in ipairs(self.actorManager.actorArray) do
    if v.actorType == name then
      return name .. " at " .. v.position.x .. ", " .. v.position.y
    end

    if v.carryingObject == name then
      return name .. " being carried by " .. v.actorType .. " at " .. v.position.x .. ", " .. v.position.y
    end
  end

  for _, v in pairs(self.triggerData.data[self.currentWorldName]) do
    if v.data == name then
      if v.action == "object" then
        return name .. " is on the floor at " .. v.x .. ", " .. v.y
      end

      if v.action == "container" then
        return name .. " is in a container at " .. v.x .. ", " .. v.y
      end
    end
  end

  local all_tiles_with_specified_name_xy = self.map:getTileXYsWithRootName(name)

  if #all_tiles_with_specified_name_xy > 0 then
    local str = "Tile positions: \n"
    for _, v in ipairs(all_tiles_with_specified_name_xy) do
      str = str .. " at " .. v.x .. ", " .. v.y .. "\n"
    end
    return str
  end

  return name .. " not found!"
end

--------------------------------------------------------
function G_stateGame:console_reveallocation(h)
  if not h then return "Need a location" end
  self.speechArea:revealLocation({h})
  return
end

--------------------------------------------------------
function G_stateGame:console_shiphealth(h)
  playerStats.shipHealth = tonumber(h) or playerStats.shipMaxHealth
  return "Set ship health"
end
--------------------------------------------------------

function G_stateGame:console_shroom(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx,wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y,
      "mushrooms")
  return "Added mushrooms"
end

--------------------------------------------------------
function G_stateGame:console_grass(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx,wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y,
      "longGrass")
  return "Added grass"
end
--------------------------------------------------------
function G_stateGame:console_set_tile(tile, offset_x, offset_y)
  offset_x = tonumber(offset_x) or 0
  offset_y = tonumber(offset_y) or 0
  local player = self.actorManager.player
  local wx,wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, tile)
  return tile
end


--------------------------------------------------------
function G_stateGame:console_noman(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player

  local wx,wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y,   "statueNoman")
  self.triggerData:addToLevel(self.currentWorldName, wx + offset_x, wy + offset_y, 0, "statue")
  local a = self.actorManager:addActor("noman", player.position.x + offset_x, player.position.y + offset_y)
  a.isAway = true

  return "Added Noman"
end

--------------------------------------------------------
function G_stateGame:console_lava(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player

  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "lava")
  return "Added lava"
end

--------------------------------------------------------
function G_stateGame:console_pot(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "potClosed")
  return "Added pot"
end

--------------------------------------------------------
function G_stateGame:console_web(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "web")
  return "Added web"
end

--------------------------------------------------------
function G_stateGame:console_wall(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "wall")
  return "Added wall"
end

--------------------------------------------------------
function G_stateGame:console_sea(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "sea")
  return "Added sea"
end

--------------------------------------------------------
function G_stateGame:console_junk(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "junk2")
  return "Added junk"
end
--------------------------------------------------------
function G_stateGame:console_oil(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "puddle")
  return "Added oil puddle"
end

--------------------------------------------------------
function G_stateGame:console_fire(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "fire")
  return "Added wall"
end

--------------------------------------------------------
function G_stateGame:console_box(offset_x, offset_y)
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player
  local wx, wy = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(wx + offset_x, wy + offset_y, "crateOpen")
  return "Added crate"
end

--------------------------------------------------------
function G_stateGame:console_flame()
  if not self.actorManager.player.target then
    for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
      if not v.isPlayer then
        v:alterStatusEffectFractionAndReturnIfAffected("flame", 1)
        v:updateStatusEffects(0)
      end
    end
    return "Ignited all creatures"
  end

  self.actorManager.player.target:alterStatusEffectFractionAndReturnIfAffected("flame", 1)
  self.actorManager.player.target:updateStatusEffects(0)

  return "Ignited target"
end

--------------------------------------------------------
function G_stateGame:console_wet()
  if not self.actorManager.player.target then
    for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
      if not v.isPlayer then
        v:alterStatusEffectFractionAndReturnIfAffected("wet", 1)
        v:updateStatusEffects(0)
      end
    end
    return "Moistened all creatures"
  end

  self.actorManager.player.target:alterStatusEffectFractionAndReturnIfAffected("wet", 1)
  self.actorManager.player.target:updateStatusEffects(0)

  return "Wet target"
end

--------------------------------------------------------
function G_stateGame:console_oily()
  if not self.actorManager.player.target then
    for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
      if not v.isPlayer then
        v:alterStatusEffectFractionAndReturnIfAffected("oily", 1)
        v:updateStatusEffects(0)
      end
    end
    return "Oiled all creatures"
  end

  self.actorManager.player.target:alterStatusEffectFractionAndReturnIfAffected("oily", 1)
  self.actorManager.player.target:updateStatusEffects(0)

  return "Oiled target"
end

--------------------------------------------------------
function G_stateGame:console_destroy(x)
  if x == nil then return "Need an item name to destroy" end

  local item = self.inventoryPanel:getObjectFromObjectType(x)
  if not item then return "No such item as: " .. x .. " in your inventory." end

  self.inventoryPanel:removeInventoryItemWithID(item.ID)
  return "Removed " .. x
end

--------------------------------------------------------
function G_stateGame:console_sleep()
  if not self.actorManager.player.target then
    for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
      if not v.isPlayer then
        v.sleepTime = G_Globals.maxMonsterSleepTime
        v.target = nil
        v.targetDistance = 999999
      end
    end
    return "Slept all creatures"
  end

  self.actorManager.player.target.sleepTime = G_Globals.maxMonsterSleepTime

  return "Slept target"
end

--------------------------------------------------------
function G_stateGame:console_away()
  if not self.actorManager.player.target then
    for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
      if not v.isPlayer then
        v.isAway = true
      end
    end
    return "sent all creatures Away"
  end

  self.actorManager.player.target.isAway = true
  return "Sent target Away"
end

--------------------------------------------------------
function G_stateGame:console_back()
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if not v.isPlayer then
      v.isAway = false
    end
  end
  return "Sent target Back"
end

--------------------------------------------------------
function G_stateGame:console_statusme(s)
  if s == nil then
    for k, v in pairs(G_Globals.statusNameToStatus) do
      self.actorManager.player:alterStatusEffectFractionAndReturnIfAffected(k, 1)
      self.actorManager.player:updateStatusEffects(0)
    end


    return "Added all status effects to player"
  end


  if G_Globals.statusNameToStatus[s] == nil then
    local str = "Status unknown. Choose one of the following:"
    for k, v in pairs(G_Globals.statusNameToStatus) do
      str = str .. " " .. k
    end

    return str
  end
  self.actorManager.player:alterStatusEffectFractionAndReturnIfAffected(s, 1)
  self.actorManager.player:updateStatusEffects(0)

  return s .. "ed self"
end

--------------------------------------------------------
function G_stateGame:console_push()
  if G_AlwaysPushOnAttack then
    G_AlwaysPushOnAttack = false
    return "Pushing stopped."
  end

  G_AlwaysPushOnAttack = true
  return "Each attack will now push."
end

--------------------------------------------------------
function G_stateGame:console_give(item)
  if item == nil then return "You need to pass in an item name" end
  local data = self:getObjectDataWithObjectType(item)
  if data == nil then
    return "No such object as " .. item
  end
  self.actorManager.player:addObjectToInventory(item)
  return "You got: " .. data.name
end

--------------------------------------------------------
function G_stateGame:console_giveall(cat)
  local str = "Adding: "
  for k, v in pairs(self.objectData) do
    if cat == nil or v.category == cat then
      if v.price > 0 then
        self.actorManager.player:addObjectToInventory(k)
        str = str .. v.name
      end
    end
  end
  return str
end

--------------------------------------------------------
function G_stateGame:console_idall()
  local str = "Discovering: "
  for _, v in pairs(self.objectData) do
    if v.reqID and not playerStats.discoveries[v.objectType] then
      playerStats.discoveries[v.objectType] = 1
      str = str .. "- " .. v.name .. "\n"
    end
  end
  return str
end

--------------------------------------------------------
function G_stateGame:console_addsin(god_index, amount)
  god_index = tonumber(god_index)
  amount = tonumber(amount)
  if god_index == nil then return "Needs a god index (1-5)" end
  local god = G_Globals.skillFactions[god_index]
  if god == nil then return "God not recognised." end
  return self:alterSin(god, amount)
end

--------------------------------------------------------
function G_stateGame:console_map()
  self.map:revealAll()
  self.forceFOVRecalculation = true
  return "The map has been revealed"
end

--------------------------------------------------------
function G_stateGame:console_hideskills()
  G_HideSkills = G_HideSkills or false
  G_HideSkills = not G_HideSkills

  if G_HideSkills then
    return "Gifts hidden in skill tree"
  end
  return "Gifts revealed in skill tree"
end

--------------------------------------------------------
function G_stateGame:console_sethealth(a)
  if a == nil then a = self.actorManager.player.maxHealth end
  a = tonumber(a)
  if a == nil then return "setheatlh requires a value" end

  if a < 0 then return "sethealth value must be positive" end
  playerStats.currentAttributes.health = a
  playerStats.health                   = a
  self.actorManager.player.health      = a

  return "Player health set to : " .. a
end

--------------------------------------------------------
function G_stateGame:console_settargethealth(a)
  if self.actorManager.player.target == nil then return "settargethealth requires a targeted enemy" end
  if a == nil then
    self.actorManager.player.target:setHealth(self.actorManager.player.target.maxHealth)
    return "Target health set to : " .. self.actorManager.player.target.maxHealth
  end
  a = tonumber(a)
  if a == nil then return "settargethealth requires a value" end

  if a < 0 then return "settargethealth value must be positive" end

  self.actorManager.player.target:setHealth(a)
  return "Target health set to : " .. a
end

--------------------------------------------------------
function G_stateGame:console_setpoise(a)
  if a == nil then
    self.actorManager.player.poise = self.actorManager.player.maxPoise
    return "Player poise set to : " .. self.actorManager.player.maxPoise
  end
  a = tonumber(a)
  if a == nil then return "setpoise requires a value" end

  if a < 0 then return "setpoise value must be positive" end
  playerStats.currentAttributes.poise = a
  self.actorManager.player.poise      = a

  return "Player poise set to : " .. a
end

--------------------------------------------------------
function G_stateGame:console_setfood(a)
  if a == nil then
    playerStats.food = playerStats.maxFood
    return "Player food set to : " .. playerStats.maxFood
  end
  a = tonumber(a)
  if a == nil then return "setfood requires a value" end

  if a < 0 then return "setfood value must be positive" end
  playerStats.food = a

  return "Player food set to : " .. a
end

--------------------------------------------------------
function G_stateGame:console_setenergy(a)
  if a == nil then
    self.actorManager.player.energy = 100
    return "Player energy set to : 100"
  end
  a = tonumber(a)
  if a == nil then return "setenergy requires a value" end

  if a < 0 then return "setenergy value must be positive" end
  playerStats.currentAttributes.energy = a
  self.actorManager.player.energy      = a

  return "Player energy set to : " .. a
end

--------------------------------------------------------
function G_stateGame:console_cure()
  local player = self.actorManager.player
  if player.target then
    player.target:cureAll()
    return "Target cured"
  end
  player:cureAll()
  return "Player cured."
end

--------------------------------------------------------
function G_stateGame:console_cureme()
  local player = self.actorManager.player
  player:cureAll()
  self.tileScreenManager:killLinksWithActor(player)
  player:updateStatusEffects(0)
  return "Player cured."
end

--------------------------------------------------------
function G_stateGame:console_up()
  self:clearParticleSave()

  local change = -1
  if self.currentWorldData.isTower then
    change = 1
  end
  playerStats.currentZoomRawWorldName = nil
  self.tileScreenManager:startZoomOut()
  local split = tools.splitString(self.currentWorldName, "-")
  if #split == 2 then
    local base_name       = split[1]
    local level           = tonumber(split[2])
    local next_level_name = base_name .. "-" .. string.format("%02d", level + change)
    if worldData.getWorldDataWithName(next_level_name) == nil then next_level_name = gOverworldName end
    if worldData.getWorldDataWithName(next_level_name) ~= nil then
      self:saveCurrentWorldAndChangeWorld(next_level_name, nil, nil) -- True at the end forces a randomisation of position
      return ("Moving up to level: " .. next_level_name)
    end
  end
  return "Could not go up"
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:console_down(amount)
  self:clearParticleSave()

  playerStats.currentZoomRawWorldName = nil
  local change = 1
  if self.currentWorldData.isTower then
    change = -1
  end
  self.tileScreenManager:startZoomIn()
  local split = tools.splitString(self.currentWorldName, "-")
  if #split == 2 then
    local base_name       = split[1]
    local level           = tonumber(split[2])
    local next_level_name = base_name .. "-" .. string.format("%02d", level + change)

    LogInfo("DOWN: " .. self.currentWorldName .. " -> " .. next_level_name)
    if worldData.getWorldDataWithName(next_level_name) == nil then next_level_name = gOverworldName end

    if worldData.getWorldDataWithName(next_level_name) ~= nil then
      self:saveCurrentWorldAndChangeWorld(next_level_name, nil, nil) -- True at the end forces a randomisation of position
      return ("Moving down to level: " .. next_level_name)
    end
  end
  return "Could not go down"
end

--------------------------------------------------------
function G_stateGame:console_gold(x)
  if x then x = tonumber(x) else x = 1000 end
  if x == nil then return "Gold requires a number" end
  self:alterMoney(x)
  return "Added " .. x .. " Guineas"
end

--------------------------------------------------------
function G_stateGame:console_secrets()
  for y = 1, self.map.height do
    for x = 1, self.map.width do

      local data = self.map:getCellDataAtMapXYZeroIndexed(x, y)
      if CCellData.cellIsSecretDoor[data.name] then
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "doorOpen")
      end

      local trap = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "fnTrap")
      if trap then
        local root = self.map:getRootAtMapXYZeroIndexed(x, y)

        if trap.data == "spikes" and root ~= "trapSpikesOn" and root ~= "trapSpikesOff" then
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "trapSpikesOff")
        elseif trap.data == "trapdoor" and root ~= "trapdoorOpen" and root ~= "trapdoorClosed" then
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "trapdoorClosed")
        elseif trap.data == "flame" and root ~= "fireTrapOff" and root ~= "fire" and root ~= "embers" and root ~= "deadEmbers" then
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "fireTrapOff")
        elseif trap.data == "amber" and root ~= "amberTrapOff" and root ~= "amberTrapOff" then
          self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "amberTrapOff")
        end
      end
    end
  end

  self.forceFOVRecalculation = true
  return "All secret doors and traps have been revealed"
end

--------------------------------------------------------
local gParticleIndex = 101
function G_stateGame:console_particle(n, x, y)
  x = x or 0
  y = y or 0

  local str = self.particleManager:getAllParticleNamesAsString()
  local list = self.particleManager:getAllParticleNames()

  str = ""
  for i, v in ipairs(list) do
    str = str .. ", " .. v
  end
  LogInfo(str)

  --  if n == nil then return "particle <X> -> requires a particle name from one of the following:\n" .. str end
  --  local data = self.particleManager:getParticleData()
  --  if data[n] == nil then return "particle <X> -> requires a particle name from one of the following:\n" .. str end

  if n == nil then
    n = list[gParticleIndex]
    gParticleIndex = gParticleIndex + 1
    if gParticleIndex > #list then
      gParticleIndex = 1
    end
  end

  -- Skip over the function values
  if n == "populate" then
    n = list[gParticleIndex]
    gParticleIndex = gParticleIndex + 1;
    if gParticleIndex > #list then gParticleIndex = 1 end
  end

  LogInfo("Adding particle: " .. gParticleIndex - 1 .. " => " .. n)
  local p = self.particleManager:addParticleEffect(n, self.actorManager.player.position + CVector(x, y), 0,
          self.actorManager.player)
  p:setAttractorActorID(0)
  return "Added particle: " .. n
end

--------------------------------------------------------
function G_stateGame:console_geometric(n, x, y, final)
  x = x or 0
  y = y or 0
  local str = self.tileScreenManager:getAllGeometricEffectNamesAsString()

  if n == nil then return "geometric <X> -> requires a particle name from one of the following:\n" .. str end
  if G_GeometricEffects[n] == nil then return "geometric <X> -> requires a particle name from one of the following:\n" ..
        str end

  local p = self.tileScreenManager:addGeometricEffect(n, self.actorManager.player.position.x + x,
          self.actorManager.player.position.y + y, final)
  return "Added geometric particle: " .. n
end

--------------------------------------------------------
function G_stateGame:console_dig()
  local player = self.actorManager.player
  for _, v in ipairs(tools.aroundNESW) do
    self.map:setCellAndNavigationAtWorldPositionXYIfPossible(player.position.x + v[1], player.position.y + v[2],
        "rottenFloor")
  end
  return "Walls dug."
end

--------------------------------------------------------
function G_stateGame:console_trap(t, offset_x, offset_y)
  if t == nil then return "Trap needs a trap name" end
  local txt = "Legal trap names are: "
  for k, v in pairs(G_Globals.trapTypeChoices) do
    txt = txt .. ", " .. k
  end
  txt = txt .. ", " .. "summon"

  if self:isThisATrapType(t) == false then return t .. " is not a trap type. " .. txt end
  offset_x = offset_x or 0
  offset_y = offset_y or 0
  local player = self.actorManager.player

  if G_Globals.trapToTile[t] then
    self.map:setCellAndNavigationAtWorldPositionXYIfPossible(player.position.x + offset_x, player.position.y + offset_y,
        G_Globals.trapToTile[t])
  end

  self.triggerData:addToLevel(self.currentWorldName, player.position.x + offset_x, player.position.y + offset_y, 0, "fnTrap", t)
  return "Added trap: " .. t
end

--------------------------------------------------------
function G_stateGame:console_trigger(action, data)
  local player = self.actorManager.player
  self.triggerData:addToLevel(self.currentWorldName, player.position.x, player.position.y, 0, action, data)
end

--------------------------------------------------------
function G_stateGame:console_god()
  G_GodMode = not G_GodMode
  if G_GodMode then
    self:console_setenergy()
    self:console_sethealth()
    self:console_setpoise()
    return "God mode: on"
  end
  return "God mode: off"
end

--------------------------------------------------------
function G_stateGame:console_profilet()
  if prof.isProfiling() then
    prof.stop()
  return "Profiling: off"
  else
    prof.start(PROFILE_TYPE.instrumentTagged)
    return "Profiling: tagged on"
  end
end

--------------------------------------------------------
function G_stateGame:console_profilea()
  if prof.isProfiling() then
    prof.stop()
  return "Profiling: off"
  else
    prof.start(PROFILE_TYPE.instrumentAll)
    return "Profiling: all on"
  end
end

--------------------------------------------------------
function G_stateGame:console_profiles()
  if prof.isProfiling() then
    prof.stop()
  return "Profiling: off"
  else
    prof.start(PROFILE_TYPE.sample)
    return "Profiling: sampling on"
  end
end

--------------------------------------------------------
function G_stateGame:console_profilej()
  if prof.isProfiling() then
    prof.stop()
    return "Profiling: off"
  else
    prof.start(PROFILE_TYPE.jit)
    return "Profiling: jit on"
  end
end

--------------------------------------------------------
function G_stateGame:console_profilestop()
  if prof.isProfiling() then
    prof.stop()
    return "Profiling: off"
  end
end

--------------------------------------------------------
function G_stateGame:console_status(s)
  if s == nil then return "You need to give a status" end
  local player = self.actorManager.player
  if player.target == nil then return "No target" end

  if s == "enrage" then
    player.target:startEnrage(G_Globals.baseEnrageTime)
    return "Enraged"
  end

  for _, v in ipairs(G_Globals.statuses) do
    if s == v then
      player.target:alterStatusEffectFractionAndReturnIfAffected(s, 2)
      return "Status: " .. G_Globals.statusNameToStatus[s]
    end
  end
  return "No such status as: " .. s
end

--------------------------------------------------------
function G_stateGame:console_at()
  G_ShowActorAvailableTime = not G_ShowActorAvailableTime
  if G_ShowActorAvailableTime then
    return "Showing actor's available time"
  end
  return "No longer showing actor's available time"
end

--------------------------------------------------------
function G_stateGame:console_props(p, s)
  if s and p then
    self.speechArea.properties[p] = s
    local str = self.speechArea.properties[p]
    return "Set: " .. p .. " = " .. tostring(str)
  end

  if p then
    local str = self.speechArea.properties[p]
    if str == nil then return "No property: " .. p .. " found." end

    return p .. " = " .. tostring(str)
  end

  local str = ""
  local i = 0
  for k, v in pairs(self.speechArea.properties) do
    v = tostring(v)
    str = str .. k .. " = " .. v
    if i < 8 then
      str = str .. ", "
    else
      str = str .. "\n"
      i = 0
    end
    i = i + 1
  end

  if str == "" then
    return "No properties"
  end

  LogInfo(str)

  return "Properties: \n" .. str
end

--------------------------------------------------------
function G_stateGame:console_teleport(x, y)
  if x == nil and y == nil then
    self:fnTeleport()
    return "Teleported to random Teleport marker."
  end

  x = tonumber(x)
  y = tonumber(y)

  if not x then return "Input two numbers!" end
  if not y then return "Input two numbers!" end

  x = math.floor(x) or 0
  y = math.floor(y) or 0

  self.actorManager.player:forceToXY(x, y)
  return "Teleported to: " .. x .. ", " .. y
end

--------------------------------------------------------
function G_stateGame:console_camp()
  self:startSleepingInBed(nil)
  return "Camping"
end

--------------------------------------------------------
function G_stateGame:console_doppelganger(x, y)
  x = tonumber(x) or 0
  y = tonumber(y) or 0

  self:createDoppelgangerAtXY(self.actorManager.player.position.x + x, self.actorManager.player.position.y + y)
  return "Created"
end

--------------------------------------------------------

function G_stateGame:console_shop(location, shop)
  if location == nil then return "Give a location" end
  if shop == nil then return "Give a shop type" end

  local location_stock = self.economy.shopStockLevels[location]
  if location_stock == nil then return "There is no stock in location: " .. location end
  local list = location_stock[shop]
  if list == nil then return "There is no shop stock for this shop: " .. shop end

  local str = ""
  for _, v in ipairs(list) do
    str = str .. v.ID .. " = " .. v.amount .. "\n"
  end
  return str
end
--------------------------------------------------------
function G_stateGame:console_event(name)
  if not self:isWorldOutside() then return "Only available outside" end

  self.worldEventManager.events = {}

  --[[
  eventTraderAlone                        -- Checked
  eventTraderWithGuards                   -- Checked
  eventTraderAloneUnderAttack             -- Checked
  eventTraderWithGuardsUnderAttack        -- Checked
  eventLostTrader                         -- Checked
  eventTraderCorpse                       -- Checked
  eventTraderCorpsePlusKillers            -- Checked
  eventTraderCorpsePlusKillersAndGuards   -- Checked
  eventBugInfestation                     -- Checked
  eventCorpsePartySpecial                 -- Checked
  eventCorpsePartyLocal                   -- Checked
  eventEngineers                          -- Checked
  eventReaperAndShimmershee               -- Checked
  eventHuntingParty                       -- Checked
  eventGooseAttack                        -- Checked
  eventSuspiciousChestGood                -- Checked
  eventSuspiciousChestBad                 -- Checked
  eventCurseRetribution                   -- Checked
  eventArchaeologistInfo                  --
  eventPetitioner                         --
  eventLorePage                           --
  ]]

  local str = "Default event created"
  local event_type = WORLD_EVENT_TYPES.eventTraderWithGuards
  for k, v in pairs(WORLD_EVENT_TYPES) do
    if v == name then
      event_type = k
      str = name .. " Event created!"
      break
    end
  end

  if not self:isZoomTriggerAtWorldXY(self.actorManager.player.position.x, self.actorManager.player.position.y)
  and not self:isMinorRuinAtWorldXY(self.actorManager.player.position.x, self.actorManager.player.position.y) then
    local event = self.worldEventManager.createEventAtXY(event_type, self.actorManager.player.position.x, self.actorManager.player.position.y)
    self.worldEventManager.events[#self.worldEventManager.events + 1] = event
    return str
  else
    return "Cannot create event here"
  end
end
--------------------------------------------------------

function G_stateGame:console_killdungeonsave()
  G_deleteDirectoryContents(TEMP_PATH)
  G_MouseHandler.removeRegionWithLabel("MainGame")
  self:resetSoundSources()
  love.filesystem.remove("game_started.sav") -- Remove dummy file that shows a valid save has not been performed
  GameState.switch(G_stateTitleScreen)
end
--------------------------------------------------------
function G_stateGame:console_villager(t)
  if t == nil then t = "Moon-upon-Thoss" end
  local _ = self.actorManager:createVillagerFromVillageAtWorldXY(t, self.actorManager.player.position.x, self.actorManager.player.position.y)
  return "Created"
end

--------------------------------------------------------
function G_stateGame:console_corpse(t)
  if not t then return "Corpse needs a type" end
  if self.actorManager.actorData[t] == nil then return t .. "is not a valid monster name" end

  t = self.actorManager:createCorpseOfTypeAtWorldXY(t, self.actorManager.player.position.x, self.actorManager.player.position.y)
  self.worldEventManager.forceDropAllStuff(t, "Moon-upon-Thoss")
  return "Corpse created"
end
--------------------------------------------------------
function G_stateGame:console_func(str)
  if str == nil then return "Requires a function name" end
  if G_stateGame[str] then
    G_stateGame[str](self)
    return "Ran " .. str
  end
  return "No function named " .. str
end
function G_stateGame:console_who()
  local str = ""
  local wide = 5
  local count = 0
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    str = str .. v.actorType .. "(" .. v.position.x .. ", " .. v.position.y .. "),  "
    wide = wide - 1
    count = count + 1
    if wide == 0 then
      wide = 5
      str = str .. "\n"
    end
  end

  str = str .. "Total count: " .. count
  return str
end
--------------------------------------------------------
function G_stateGame:console_meet(u_id)
  local x, y = -1, -1
  if u_id == nil then return "Requires a uniqueName." end
  for _, v in ipairs(self.actorManager.actorArray) do -- Console command checks ALL actors
    if v.uniqueName == u_id then
      x = v.position.x
      y = v.position.y
    end
  end

  if x == -1 then return "Cannot find position for actor with unique name " .. u_id end

  x = math.floor(x) or 0
  y = math.floor(y) or 0

  local exclude_centre_from_spiral = true
  x, y = self.actorManager:findNearbyWorldXYForActor(self.actorManager.player, x, y, exclude_centre_from_spiral)

  if x == nil then return "After spiral search, cannot find position for actor with unique name " .. u_id end

  self.actorManager.player:forceToXY(x, y)
  return "Teleported to: " .. x .. ", " .. y
end

--------------------------------------------------------
function G_stateGame:console_devotion(amount)
  local amount = tonumber(amount) or 1
  for _, v in ipairs(G_Globals.skillFactions) do
    self:alterDevotion(v, amount)
  end
  return "Devotion added"
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function G_stateGame:isDedicatedToGod(god)
  return playerStats.currentlyFollowingGods[god]
end

--------------------------------------------------------
function G_stateGame:isCursedByGod(god)
  return playerStats.cursedByGods[god]
end

--------------------------------------------------------
function G_stateGame:getNumberOfCurses()
  local count = 0
  for _, v in ipairs(G_Globals.skillFactions) do
    if playerStats.cursedByGods[v] then
      count = count + 1
    end
  end
  return count
end

--------------------------------------------------------
function G_stateGame:getCurrentGod()
  for k, v in pairs(playerStats.currentlyFollowingGods) do
    if v then
      return k
    end
  end
end

--------------------------------------------------------
function G_stateGame:reportUseOfMedicine()
  if self:hasKilledGods() then return end

  LogInfo(">>>>>>>>>>>>>>> Reporting Use of Medicines")
  local god = "lordsOfDust"
  if self:getPlayerStats().currentlyFollowingGods[god] then
    self:addText("The {col1}Lords of Dust{white} are offended by your {col1}use of medicines{white}.")
    self:addText("Sin increased.")
    self:alterSin(god, .25)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Taboo!", colourList[WHITE])
    G_playSFXRSound("sin")
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
end

--------------------------------------------------------
function G_stateGame:reportUseOfFood()
  if self:hasKilledGods() then return end

  LogInfo(">>>>>>>>>>>>>>> Reporting Use of Food")

  local god = "ladyOfTheSanguineMoon"
  if self:getPlayerStats().currentlyFollowingGods[god] then
    self:addText("The {col1}Lady of the Sanguine Moon{white} is offended by your {col1}consumption of food{white}.")
    self:addText("Sin increased.")
    self:alterSin(god, .25)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Taboo!", colourList[WHITE])
    G_playSFXRSound("sin")
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
end

--------------------------------------------------------
function G_stateGame:reportUseOfTechnology()
  if self:hasKilledGods() then return end
  LogInfo(">>>>>>>>>>>>>>> Reporting Use of Technology")
  local god = "ladyOfTheSanguineMoon"
  if self:getPlayerStats().currentlyFollowingGods[god] then
    self:addText("The {col1}Lady of the Sanguine Moon{white} is offended by your {col1}use of technology{white}.")
    self:addText("Sin increased.")
    self:alterSin(god, .25)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Taboo!", colourList[WHITE])
    G_playSFXRSound("sin")
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
end

--------------------------------------------------------
function G_stateGame:reportCowardice()
  if self:hasKilledGods() then return end
  LogInfo(">>>>>>>>>>>>>>> Reporting Cowardice")
  local god = "greatForestWolf"
  if self:getPlayerStats().currentlyFollowingGods[god] then
    self:addText("The {col1}Great Forest Wolf{white} is offended by your {col1}cowardice{white}.")
    self:addText("Sin increased.")
    self:alterSin(god, .1)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Taboo!", colourList[WHITE])
    G_playSFXRSound("sin")
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
end

--------------------------------------------------------
function G_stateGame:reportInjustice()
  if self:hasKilledGods() then return end

  LogInfo(">>>>>>>>>>>>>>> Reporting Injustice")
  local god = "blindAngels"
  if self:getPlayerStats().currentlyFollowingGods[god] then
    self:addText("The {col1}Blind Angels{white} are offended by your {col1}act of injustice{white}.")
    self:addText("Sin increased.")
    self:alterSin(god, .1)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Taboo!", colourList[WHITE])
    G_playSFXRSound("sin")
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
end

--------------------------------------------------------
function G_stateGame:reportUseOfHeavyWeapon()
  if self:hasKilledGods() then return end

  LogInfo(">>>>>>>>>>>>>>> Reporting Use of Heavy Weapons")
  local god = "deathsHarlequin"
  if self:getPlayerStats().currentlyFollowingGods[god] then
    self:addText("{col1}Death's Harlequin{white} is offended by your {col1}use of an inelegant weapon{white}.")
    self:addText("Sin increased.")
    self:alterSin(god, .25)
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Taboo!", colourList[WHITE])
    G_playSFXRSound("sin")
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
end

--------------------------------------------------------
function G_stateGame:resetAfterTetherDeath()
  for k, _ in pairs(G_Globals.godData) do
    if k ~= "balance" then
      self:clearDevotion(k)
      playerStats.currentlyFollowingGods[k] = false
      playerStats.cursedByGods[k] = true
    end
  end

  self.skillTree:removeAllSkillsFromShortcuts()
  self.skillTree:unpurchaseAllSkills()
end
--------------------------------------------------------
function G_stateGame:becomeCursed(v, sinned)
  self:setDevotionGod(v, false)
  self:getPlayerStats().currentSin[v] = 1
  self:getPlayerStats().cursedByGods[v] = true

  for _, world in ipairs(worldData.data) do
    if world.god and world.god == v then
      local f = self.villageSim.factionStanding[world.name]
      f = math.max(0, f - G_Globals.factionStandingAlliedGodCurseDecrease)
      self.villageSim.factionStanding[world.name] = f
    end
  end

  local str2 = "\nYou are now {col1}Cursed{white} by {col1}" .. G_Globals.godData[v].name .. "{white}.\nThis god's {col1}Gifts{white} are no longer available."
  local str = "Forsaking your old god is sacrilege." .. str2
  if sinned then
    str = "You have {col1}Sinned{white} too many times. This is sacrilege!" .. str2
  end

  self:processAchievement(v, 1) -- Add a stat for 'deathsHarlequin' etc.

  self:openAlertBox(str, nil, nil, 550)
  G_playSFXRSound("cursed")
  G_startScreenShakeTimeAndPower(0.5, 5)

  self:tutorial("cursed")
end

--------------------------------------------------------
function G_stateGame:removeCurse(v)
  if v == "balance" then return false end
  if self:getPlayerStats().currentSin[v] == 0 then
    self:openAlertBox("Though you have not sinned against this God, your offering is appreciated.", nil, nil, 550)
    return true
  end

  self:getPlayerStats().currentSin[v] = 0
  self:getPlayerStats().cursedByGods[v] = false

  -- For a singular god, like 'The Great Forest Wolf'
  local str = G_Globals.godData[v].name .. " absolves you of your Sins.\nYou may now re-dedicate yourself, and all their Gifts are available to use."

  -- Some gods are plurals, like 'The Blind Angels'!
  if v == "lordsOfDust" or v == "blindAngels" then str = G_Globals.godData[v].name .. " absolve you of your Sins.\nYou may now re-dedicate yourself, and all their Gifts are available to use." end

  self:openAlertBox(str, nil, nil, 550)
  G_playSFXRSound("level_up")
  G_startScreenShakeTimeAndPower(0.5, 5)
  return true
end

------------------------------------------------
function G_stateGame:increaseIdentification(data, override)
  local id_status = playerStats.discoveries[data.objectType] or 0
  local old_percentage = math.floor(id_status * 100)
  if data.reqID and id_status < 1 then
    local int_f                           = playerStats.currentAttributes.intellect / G_Globals.statSoftCap -- what proportion of max intellect do you have?
    local base_discovery_increase         = G_Globals.baseDiscoveryIncreasePerUse
    local discovery_due_to_int            = int_f * (1 - base_discovery_increase)
    local guaranteed_discovery_due_to_int = discovery_due_to_int * G_Globals.fractionOfDiscoveryGuaranteedByIntelligence
    local random_discovery_due_to_int     = (discovery_due_to_int - guaranteed_discovery_due_to_int) * tools.random()
    local increase                        = base_discovery_increase +
        (guaranteed_discovery_due_to_int + random_discovery_due_to_int)
    id_status                             = math.min(id_status + increase, 1)
    if override then id_status = math.min(id_status + override, 1) end
    playerStats.discoveries[data.objectType] = id_status
    if id_status == 1 then
      self:addText("Identified: {col2}" .. data.name .. "{white}!")
    else
      self:addText("Understanding of {col2}" .. self:getInventoryObjectName(data.ID) .. "{white} increases from {col1}" .. old_percentage .. "%{white} to {col1}" .. math.floor(id_status * 100) .. "%{white}.")
    end
  end
end

------------------------------------------------
function G_stateGame:itemIsDisposable(v)
  return not self:isObjectWornOrWielded(v) and v.price > 0 and not v.isUnique and
      not (v.objectType == "ship_title" or v.objectType == "fake_ship_title")
end

------------------------------------------------
function G_stateGame:getFinalMercyCashToHealthValue()
  return math.floor(self.actorManager.player.maxHealth *
      (playerStats.money / G_Globals.costOfFullHealthRegenViaFinalMercy))
end

------------------------------------------------
function G_stateGame:getNumberOfSacrificialItems()
  local count = 0
  for k, v in pairs(self.actorManager.player.inventory) do
    if self:itemIsDisposable(v) then
      count = count + 1
    end
  end
  return count
end

--------------------------------------------------------
function G_stateGame:canBegForMercy()
  local player = self.actorManager.player

  if self:isWorldOutside() then
    return true
  end

  if self:canZoomOut() and (not self:isEnemyPresent()) and (self.actorManager.player.target == nil or self.actorManager.player.target.faction == "friend") then
    return true
  end

  return false
end

------------------------------------------------
-- You are praying to a god who has cursed you
function G_stateGame:begForMercy(god)
  self.actorManager.player:setHealth(100)
  self.actorManager.player:alterPoise( -99999)
  self:alterFood( -9999)
  self.actorManager.player:cureAll()
  self.actorManager.player:updateStatusEffects(0)

  G_playSFXRSound("healing")

  for k, v in pairs(self.actorManager.player.inventory) do
    if self:itemIsDisposable(v) then
      self.inventoryPanel:reduceInventoryItemWithID(k, 999)
    end
  end

  G_playSFXRSound("potion_failure")
  self:openAlertBox("Your backpack is lighter!", nil, nil)
  self:setIsSkillTreeOpen(false)
  G_playSound("page_close")
end

------------------------------------------------
-- You are praying to a god who has cursed you
function G_stateGame:sacrificeGoldForMercy(god)
  local name = G_Globals.godData[god].name
  self.actorManager.player:alterHealthAndDieIfAppropriate(self:getFinalMercyCashToHealthValue())
  self:alterMoney( -9999999999999999999999)
  self.actorManager.player:cureAll()
  self.actorManager.player:updateStatusEffects(0)

  G_playSFXRSound("healing")
  G_playSFXRSound("potion_failure")

  self:setIsSkillTreeOpen(false)
  G_playSound("page_close")
  self:openAlertBox("All your gold has vanished!", nil, nil)
end

------------------------------------------------
function G_stateGame:pray(god)
  local no_torpor = true
  self:alterFood(playerStats.maxFood - playerStats.food, no_torpor)
  self:alterSin(god, 0.5)

  self.actorManager.player:alterHealthAndDieIfAppropriate(9999)
  self.actorManager.player:alterPoise(9999)
  self.actorManager.player:cureAll()
  self.actorManager.player:updateStatusEffects(0)

  self:setIsSkillTreeOpen(false)
  G_playSound("page_close")

  G_playSFXRSound("healing")
end

------------------------------------------------
function G_stateGame:devoteToGod(god)
  if self:isCursedByGod(god) then
    self:openAlertBox("You cannot Dedicate to a god who abhors you")
    return
  end

  local name        = G_Globals.godData[god].name
  local taboo       = G_Globals.godData[god].restrictions
  local current_god = self:getCurrentGod()
  if current_god ~= nil and current_god ~= god then
    self.confirmBox:setActive(
        "Forsake your old god for another?\n(You will be cursed, but your new deity will reward you with health, food and poise)",
        "Yes", "No", self.commitApostasy, G_stateGame, god, 400)
    return
  end

  self.confirmBox:setActive(
      "Dedicate yourself to{col1}\n" .. name .. "\n{white}and abstain from:\n{col2}" .. taboo .. "{white}?\n(As a gift for your dedication, your health, food and poise will reset)",
      "Yes", "No", self.actuallyDedicateToGod, G_stateGame, god, 400)
end

------------------------------------------------
function G_stateGame:steal(xy)
  playerStats.isStealing = true
  self.actorManager.player:interactWithMapCellAtMapPositionXYZeroIndexed(xy[1], xy[2])
end

------------------------------------------------
function G_stateGame:commitApostasy(god)
  local name  = G_Globals.godData[god].name
  local taboo = G_Globals.godData[god].restrictions
  self.confirmBox:setActive("Dedicate yourself to\n{col1}" .. name .. "\n{white}and abstain from {col2}\n" .. taboo .. "{white}?", "Yes", "No",self.actuallyDedicateToGod, G_stateGame, god, 400)
end

------------------------------------------------
function G_stateGame:getCurrentGodIndex()
  for i, v in ipairs(G_Globals.skillFactions) do
    if playerStats.currentlyFollowingGods[v] then
      return i
    end
  end
  return nil
end

------------------------------------------------
function G_stateGame:actuallyDedicateToGod(god)
  G_playSound("dedication_50_percent")
  local percent = math.floor(G_Globals.devotionToGodEnergyDiscount * 100)

  if self:getPlayerStats().currentlyFollowingGods[god] ~= true then
    self:setDevotionGod(god, true)
    self:openAlertBox(
        "You vow to Dedicate yourself to{col1}\n" ..
        G_Globals.godData[god].name ..
        "{white}.\nThis god's Gifts are now " ..
        percent ..
        "% cheaper to use.\nBoon: " ..
        G_Globals.godData[god].boon .. ".\n" .. G_Globals.godData[god].restrictions .. " is now a {col2}Sin{white}!", nil, nil, 550)
  else
    self:openAlertBox("You renew your Dedication to:\n" .. G_Globals.godData[god].name)
  end

  --  self:getPlayerStats().currentDevotion[god] = gGlobals.godInitialXPGift
  --  self:alterDevotion(god, gGlobals.godInitialXPGift)

  -- Give gifts for joining a god
  self.actorManager.player:alterHealthAndDieIfAppropriate(9999)
  self.actorManager.player:alterPoise(9999)
  local no_torpor = true
  self:alterFood(9999, no_torpor)

  for _, v in ipairs(G_Globals.skillFactions) do
    if god ~= v and self:getPlayerStats().currentlyFollowingGods[v] then
      self:becomeCursed(v)
    end
  end

  for _, world in ipairs(worldData.data) do
    -- Increase your popularity with a faction based on devotion
    if world.god and world.god == god then
      local f = self.villageSim.factionStanding[world.name]
      f = math.max(0, f + G_Globals.factionStandingAlliedGodDevotionIncrease)
      self.villageSim.factionStanding[world.name] = f
    end

    -- Decrease your popularity with an 'enemy' faction based on devotion
    local enemy = G_Globals.godEnemies[god]
    if world.god and world.god == enemy then
      local f = self.villageSim.factionStanding[world.name]
      f = f - G_Globals.factionStandingEnemyGodDevotionDecrease
      self.villageSim.factionStanding[world.name] = f
    end
  end
end

--------------------------------------------------------------
function G_stateGame:teleportPlayerToXY(x, y)
  local player               = self.actorManager.player
  local old_map_x, old_map_y = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  player:clearNavigationCostAtMapXY(old_map_x, old_map_y)

  player.position:set(x, y)

  player.moveFraction = 0

  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
  player.positionInChunk:set(mx, my)
  player:setBlockWorldPosition(player.position)

  player.drawPosition.x = player.position.x
  player.drawPosition.y = player.position.y
  player.moveFraction = 1
end

--------------------------------------------------------------
function G_stateGame:getVillageSim()
  return self.villageSim
end

--------------------------------------------------------------
function G_stateGame:addToZoomOutUniqueNameKillList(id)
  self.zoomOutUniqueNameKillList[#self.zoomOutUniqueNameKillList + 1] = id
end

--------------------------------------------------------------
function G_stateGame:addToZoomOutUniqueNameAwayList(id)
  self.zoomOutUniqueNameAwayList[#self.zoomOutUniqueNameAwayList + 1] = id
end

--------------------------------------------------------------
function G_stateGame:updateZoomOutUniqueNameHealthFractionDictionary(actor)
  self.zoomOutUniqueNameHealthFractionDictionary[actor.uniqueName] = actor.health / actor.maxHealth
end

--------------------------------------------------------------
function G_stateGame:updateHealthOfUniqueIDCreaturesAfterZoomOut()
  for _, v in ipairs(self.actorManager.actorArray) do -- Process all creatures who may have been affected by what happened in a Zoom (probably Traders)
    local f = self.zoomOutUniqueNameHealthFractionDictionary[v.uniqueName]
    if f then v.health = math.floor(v.maxHealth * f) end
  end

  self.zoomOutUniqueNameHealthFractionDictionary = {}
end

--------------------------------------------------------------
function G_stateGame:removeOverworldCreaturesThatWereRemovedDuringZoomIn()
  for _, v in ipairs(self.zoomOutUniqueNameKillList) do
    local a = self.actorManager:getActorWithUniqueName(v)
    if a then
      self:addText("{col1}" .. a:getCapitalisedDisplayName() .. "{white} is killed!")
      self:addText("The {col1}Economy{white} shifts!")

      self.particleManager:addParticleEffect("skull_and_crossbones", a.position)
      self.actorManager:removeActorWithUniqueName(v)
    end
  end

  for _, v in ipairs(self.zoomOutUniqueNameAwayList) do
    local a = self.actorManager:getActorWithUniqueName(v)
    if a then
      self.actorManager:removeActorWithUniqueName(v)
    end
  end

  self.zoomOutUniqueNameAwayList = {}
  self.zoomOutUniqueNameKillList = {}
end

--------------------------------------------------------------
function G_stateGame:recordUniqueObjectFound(name)
  playerStats.uniqueObjectsFound[name] = true
end

--------------------------------------------------------------
function G_stateGame:hasUniqueObjectWithNameBeenFound(name)
  return self:getObjectDataWithObjectType(name).isUnique and (playerStats.uniqueObjectsFound[name] or false)
end


--------------------------------------------------------------
function G_stateGame:recordUniqueEnemyKilled(actor_type)
  if self.currentWorldName == "Zoom" then return end    -- Don't record creatures dying in random areas
  if self.currentWorldData.dungeonType then return end  -- Don't record dungeon bosses dying - it's handled elsewhere
  if self.currentWorldData.isVillage then return end    -- Don't record villagers dying - it's handled by the village sim

  if not playerStats.uniqueEnemiesKilled then playerStats.uniqueEnemiesKilled = {} end
  if not playerStats.uniqueEnemiesKilled[self.currentWorldName] then playerStats.uniqueEnemiesKilled[self.currentWorldName] = {} end
  LogInfo("Recording the death of a UNIQUE CREATURE: " .. actor_type)
  playerStats.uniqueEnemiesKilled[self.currentWorldName][actor_type] = true
end
--------------------------------------------------------------
function G_stateGame:hasUniqueEnemyWithNameBeenKilled(name)
  if self.currentWorldName == "Zoom" then return false end
  if not playerStats.uniqueEnemiesKilled then return false end
  if not playerStats.uniqueEnemiesKilled[self.currentWorldName] then return false end
  return playerStats.uniqueEnemiesKilled[self.currentWorldName][name]
end



----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:startWhiteFlash()
  if not G_Options.photosensitivity then
    self.whiteFlashFraction = 1
  end
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:startSaveMessage()
  self.timeOfLastSave = love.timer.getTime()
  self.saveMessageFraction = 1
end
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:startCheckpointMessage()
    self.checkpointMessageFraction = 1
  end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:getPlayerDodge(hilighted_item, is_leveling_up)
  local player_stats = self:getPlayerCurrentAttributes()
  local player = self.actorManager.player

  if is_leveling_up or hilighted_item ~= nil then
    player_stats = self:getPotentialPlayerStats()
  end

  local dodge = math.min(1, player_stats.finesse / G_Globals.statSoftCap)
  dodge = dodge * G_Globals.playerDodgeMax --Stop making it so nothing can hit him
  dodge = math.lerp(G_Globals.dodgeMin, 1, dodge) / self:getPlayerTickCostMultiplierIncludingStealth(hilighted_item, is_leveling_up) -- reduce for Torpor, increase for faster movement

  return dodge
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:isLockpickAttemptSuccessful()
  local player_stats = self:getPlayerCurrentAttributes()
  local frac         = player_stats.finesse / G_Globals.statSoftCap
  local chance       = math.lerp(G_Globals.minLockpickChance, G_Globals.maxLockpickChance, frac)

  return tools.random() < chance
end

----------------------------------------------------------------------------------------------------------------------------
local madDeaths =
{
  "Killed by ambivalence!",
  "Squawked to death by cheese!",
  "You fell off your high-chair!",
  "Qwertyed by a Uiop!",
  "Oh Gods, make it stop!",
  "Your front fell off!",
  "You gibbled the niblets!",
  "You irked a goose-shaman!",
  "You decide to have a little lie down!",
  "Ouch!",
  "You were pied in the face. To death.",
  "You undid your bellybutton and your butt fell off!",
  "You are bread.",
  "An invisible rat bit you. The bite was infected. To death",
  "Suffered from Wombat Syndrome",
  "You spontaneously explode into bunnies. Dead bunnies",
  "Have you tried using the cheat code? Its 'SpamPants'. Honest",
  "Fatality!!!",
  "Nooooooooooo... do not want!",
  "Got wrecked",
  "Naaailll....Gather the Dragonbaaaalls. We got to make a wiiish!",
  "Baa!",
  "You got some red on you!",
  "Die or die not. There is no try",
  "Splat!",
  "Criminy!",
  "Insert a sad face emoji",
  "Help! I'm trapped in the 'death messages' factory!",
  "Whoopsie-doodle!",
  "You tripped on a banana peel!",
  "Your session expired!",
  "Woah",
  "Snake? Snake!? Snaaaaaake!",
  "Insert coin to continue",
  "You have been derezzed. End of line",
  "Monsters invited you to play Twister. It went badly",
  "Your free trial to living has expired",
  "Have you tried turning it off and back on again?",
  "Do you have a thing for death? Never mind, wrong franchise",
  "Oh look confetti! Oh wait.. that's you",
  "NO! Not the BEEEEES!",
}

local stupidDeaths =
{
    "You done a die!",
    "You pooped it!",
    "Your terrible horoscope turned out to be true!",
    "Ooh, globbits!",
    "The worms are celebrating!",
    "Your blood fell out!",
    "You joined the choir invisible!",
    "You were kicked from existence!",
    "You da ded!",
    "You and Life are taking a break",
    "Death says Hi!",
    "You took a long walk off a short plank",
    "There is no life after death. Sorry",
    "You fail to find a witty last word",
    "Symptoms of a beating include death. This one, to be precise",
    "You see a tunnel of light. You are hit by a train. Figuratively",
    "Ow! Your skeleton!",
    "Life gave you lemons and you made... death",
    "That'll leave a mark. To death",
    "A loser is you",
    "Deadness",
    "You had an adverse reaction to blood loss",
    "That was a big boo-boo",
    "You hope they feel bad for what they did",
    "Overconfidence wins!",
    "You was killed, innit?",
    "You leave a nasty mark on the ground",
    "Your ass is dead. As is the rest of you",
    "Welcome to die!",
    "You can haz deathburger",
    "All your Death are belong to us!",
    "You did not live long enough to see yourself become the villain",
    "You skipped to the part where you died",
    "You were deathly allergic to whatever just happened",
    "Your health is zero. Did you have any food or potions? Too late",
    "Well, that could have gone better",
    "You shuffled off this mortal coil!",
    "You're just having a rest, right? Right?!",
    "And the wave returns to the ocean... or something",
    "Ding dong, the you is dead",
    "You weren't hoarding potions. Right?",
    "Well, that wasn't ideal",
    "Sigh. Here we go again",
    "Maybe you shouldn't have laughed in the face of death",
    "Awww. You missed staying alive by THAT much",
    "If at first you don't succeed, die, die again",
    "Tip: When your HP reaches 0, you die",
    "Life was soup, but you were a fork",
    "See, this is what we mean when we say 'Roguelikes'",
    "It's not that you failed, it's just that others were more successful",
    "As Sun Tzu said, 'Ack! I'm dying!'",
    "Sometimes death is only the beginning, but for you... not so much",
    "All good things must come to an end. Rubbish things too, apparently",
    "You will be remembered. At least until the monsters' next meal arrives",
    "The worms have to eat SOMETHING",
    "The foot bone's connected to the leg bone and it's... waaay over there",
    "You have been diagnosed with death. It's terminal",
    "Oh no, you're dead. How terrible. Not like you can... respawn or anything",
}
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:setDeathCauseString(cause)
  if self.actorManager.player.isMad then
    self.deathCauseString = cause -- .. "\n(" .. madDeaths[love.math.random(#madDeaths)] .. ")"
    return
  end
  self.deathCauseString = cause -- .. "\n(" .. stupidDeaths[love.math.random(#stupidDeaths)] .. ")"
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:getEconomy()
  return self.economy
end

-------------------------------------------------------------------
function G_stateGame:transformAllTriggersWithActionToTileTypeAndAmberFlag(action, tile, amber)
  local triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, action)
  if triggers and #triggers > 0 then
    for _, v in ipairs(triggers) do
      if tile then
        self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, tile)
      end

      if amber then
        self.map:setZoomMapAmberXYZeroIndexed(v.x, v.y, amber)
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
local Jumper = require "library.jumper" -- The library for navigation
function G_stateGame:createTradeRoutes()
  local route_filename = "data/trade_routes.dat"

  if G_RecalculateTradeRoutes then
    love.filesystem.remove(route_filename)
  end

  if love.filesystem.getInfo(route_filename) then
    local file = love.filesystem.read(route_filename)
    if file == nil then return end

    local routes, err = bitser.loads(file)
    if type(routes) == "table" then return routes end

    return {}
  end

  LogInfo("No trade-route data found. Creating trade routes from scratch!")
  local roads = {}
  roads.townXYDictionary = {}
  for _, v in ipairs(worldData.data) do
    if v.isTown then
      roads.townXYDictionary[v.name] = { x = v.x, y = v.y }
      LogInfo(v.name .. ": " .. v.x .. ", " .. v.y)
    end
  end

  local routes =
  {
      { fromTo = { "The_Red_Grove", "Moon-upon-Thoss" }, path = {} },
      { fromTo = { "Hearthaven", "Moon-upon-Thoss" },    path = {} },
      { fromTo = { "Yarrow", "Moon-upon-Thoss" },        path = {} },
      { fromTo = { "Harrowdus", "Moon-upon-Thoss" },     path = {} },
      { fromTo = { "Wintersholl", "Moon-upon-Thoss" },   path = {} },

      --    {fromTo = {"Moon-upon-Thoss", "Barrow-Linn"}, path = {}},
      --    {fromTo = {"Barrow-Linn",     "The_Red_Grove"}, path = {}},
      --    {fromTo = {"Wintersholl",     "Harrowdus"}, path = {}},
      --    {fromTo = {"Harrowdus",       "Moon-upon-Thoss"}, path = {}},
  }

  local nav_map = {}
  for y = 1, G_OverworldHeight do
    nav_map[y] = {}
    for x = 1, G_OverworldWidth do
      nav_map[y][x] = 1
    end
  end

  local path = SAVE_PATH .. "/Overworld.png"
  local image_data = love.image.newImageData(path)
  assert(image_data, "Cannot find image data on path" .. path)

  --Go through the main world map, get the tiles and fill map with ONLY paths and bridges
  for y = 0, G_OverworldHeight - 1 do
    for x = 0, G_OverworldWidth - 1 do
      local r, g, b = image_data:getPixel(x, y)
      local index   = tools.convertRGToTileIndex(r, g)
      local cell    = CCellData.cellTypeArray[index]
      if cell.root == "path"
          or cell.root == "bridge" then
        nav_map[y + 1][x + 1] = 0
      end
    end
  end

  -- Also make the towns themselves trade-route points
  for k, v in pairs(roads.townXYDictionary) do
    nav_map[v.y + 1][v.x + 1] = 0

    local found_path = false
    for _, dir in ipairs(tools.aroundNESW) do
      local xx = v.x + dir[1]
      local yy = v.y + dir[2]
      if nav_map[yy + 1][xx + 1] == 0 then
        found_path = true
      end
    end

    if not found_path then
      LogInfo("Cannot find a path next to town: " .. k)
    end
  end
  -------------------------------------------------
  --[[  local trader_nav_map = love.image.newImageData(gOverworldWidth, gOverworldHeight)
  for y = 0, gOverworldHeight-1 do
    for x = 0, gOverworldWidth-1 do
      local pix = nav_map[y+1][x+1]
      trader_nav_map:setPixel(x, y, pix, pix, pix,1)
    end
  end

  trader_nav_map:encode("png", "TraderRoutes.png")]]
  -------------------------------------------------
  -- Now with the nav-map properly seeded, we can find routes between the various places

  local navigator = Jumper(nav_map, 0) -- Inits a pathfinder
  navigator:setMode('ORTHOGONAL')
  navigator:setAutoFill(true)

  for i = 1, #routes do
    local pos1 = roads.townXYDictionary[routes[i].fromTo[1]]
    local pos2 = roads.townXYDictionary[routes[i].fromTo[2]]
    local path_length = 0
    routes[i].path, path_length = navigator:getPath(pos1.x + 1, pos1.y + 1, pos2.x + 1, pos2.y + 1) -- Gets the path
    if path_length > 0 then
      for j, v in ipairs(routes[i].path) do
        routes[i].path[j] = { x = v.x - 1, y = v.y - 1 } -- A steamroll, due to the fact that our visual map and world map use different coordinate systems
      end
    end
    assert(routes[i].path and #routes[i].path > 0 and path_length and path_length > 0, "No path between: " .. routes[i].fromTo[1] .. " and " .. routes[i].fromTo[2])
  end

  -- DEBUGGING
  for _, v in ipairs(routes) do
    LogInfo(v.fromTo[1] .. "->" .. v.fromTo[2])
    for _, v2 in ipairs(v.path) do
      LogInfo(v2.x .. ", " .. v2.y)
    end
  end
  -- END
  fs.write(route_filename, bitser.dumps(routes))

  return routes
end

-------------------------------------------------
function G_stateGame:getPositionOnRouteWithIndex(actor, index)
  local route = self.tradeRoutes[actor.tradeRouteID]
  return route.path[index]
end

-------------------------------------------------
function G_stateGame:getNextLegalIndexOnRoute(actor)
  local route = self.tradeRoutes[actor.tradeRouteID]
  local index = actor.tradeRouteStepIndex + actor.tradeRouteDirection
  return math.clamp(index, 1, #route.path)
end

-------------------------------------------------
function G_stateGame:updatePositionIndexOnRouteAndReturnIfAtEnd(actor)
  local route = self.tradeRoutes[actor.tradeRouteID]
  actor.tradeRouteStepIndex = self:getNextLegalIndexOnRoute(actor)
  return actor.tradeRouteStepIndex == 1 or actor.tradeRouteStepIndex == #route.path
end

-------------------------------------------------
function G_stateGame:hasReachedEndOfRoute(actor)
  if actor.tradeRouteID == nil then return false end
  local route = self.tradeRoutes[actor.tradeRouteID]
  return actor.tradeRouteStepIndex <= 1 or actor.tradeRouteStepIndex >= #route.path
end

-------------------------------------------------
function G_stateGame:isXYOnTradeRoute(x, y)
  for route_id, v in ipairs(self.tradeRoutes) do
    for i, v2 in ipairs(v.path) do
      --      print("Route: " .. route_id .. ": " .. v2.x .. "," .. v2.y)
      if v2.x == x and v2.y == y then
        return true
      end
    end
  end
  return false
end

-------------------------------------------------
function G_stateGame:getRandomRouteAndIndexFromXY(x, y)
  local possible_routes = {}
  for route_id, v in ipairs(self.tradeRoutes) do
    for i, v2 in ipairs(v.path) do
      if v2.x == x and v2.y == y then
        possible_routes[#possible_routes + 1] = { id = route_id, index = i }
        break
      end
    end
  end

  if #possible_routes > 0 then
    G_PreRandomFunctionName = "getRandomRouteAndIndexFromXY: choosing a random trade route"
    local route = tools.getRandomArrayEntryUsingToolRandom(possible_routes)
    LogInfo("Placing Trader PRECISELY on route")
    assert(route, "Route needed")
    return route.id, route.index
  end

  -- Location not on route, find the nearest route instead
  local nearest_route_id = nil
  local min_distance     = 99999
  local nearest_index    = -1
  for route_id, v in ipairs(self.tradeRoutes) do
    for i, v2 in ipairs(v.path) do
      local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(v2.x, v2.y)
      if self.map:isPositionInMapXYZeroIndexed(mx, my) then
        local d = math.abs(v2.x - x) + math.abs(v2.y - y)
        if d < min_distance then
          min_distance = d
          nearest_route_id = route_id
          nearest_index = i
        end
      end
    end
  end

  if nearest_route_id then
    LogInfo("Placing Trader on NEARBY route")
    return nearest_route_id, nearest_index
  end

  --  error("No trade route at: " .. x .. ", " .. y)
end
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:getRandomRouteAndIndexOnRouteFromXY(x, y)
  local possible_routes = {}
  for route_id, v in ipairs(self.tradeRoutes) do
    for i, v2 in ipairs(v.path) do
      if v2.x == x and v2.y == y then
        possible_routes[#possible_routes + 1] = { id = route_id, index = i }
        break
      end
    end
  end

  if #possible_routes > 0 then
    local route = tools.getRandomArrayEntryUsingToolRandom(possible_routes)
    return route.id, route.index
  end
end
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:getRoutesAndIndicesAndXYsAtDistanceOfXY(x, y, distance)
  local list = {}
  for route_id, v in ipairs(self.tradeRoutes) do
    for i, v2 in ipairs(v.path) do
      local dx = (v2.x - x)
      local dy = (v2.y - y)
      local dist = math.ceil(math.sqrt((dx * dx) + (dy * dy)))
      if dist == distance then
        list[#list + 1] = {id = route_id, index = i, x = v2.x, y = v2.y}
      end
    end
  end
  return list
end


----------------------------------------------------------------------------------------------------------------------------
local function floodeast2west(x, y, grid, from_val, to_val)
--[[  for y = 1, 511 do
    for x = 1, 511 do
      if grid[y][x] == from_val then grid[y][x] = to_val end
    end
  end

  return grid]]

  local stack = {}
  local v = grid[y][x]
  if v and v == from_val then
    stack[#stack+1] = {x = x, y = y}
  end

  while #stack > 0 do
    local p = stack[#stack]
    x, y = p.x, p.y
    stack[#stack] = nil

    if grid[y][x] == from_val then
      local w, e = p.x, p.x
      while grid[y][w] == from_val do
        w = w - 1
      end

      while grid[y][e] == from_val do
        e = e + 1
      end

      for i = w+1, e-1, 1 do -- No idea why I have to do the -1 and +1 here
        grid[y][i] = to_val
        if grid[y-1][i] == from_val then stack[#stack+1] = {y = y-1, x = i} end
        if grid[y+1][i] == from_val then stack[#stack+1] = {y = y+1, x = i} end
      end
    end
  end
  return grid
end
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:createShorelineXYImageData()
  local shore_filename = "data/shore.png"

  if G_RecalculateShoreImageData then
    love.filesystem.remove(shore_filename)
  end

  if love.filesystem.getInfo(shore_filename) then

    local file = love.image.newImageData(shore_filename)
    if file then return file end
    error("Shore file is unreadable")
  end

  local path = SAVE_PATH .. "/Overworld.png"
  local image_data = love.image.newImageData(path)
  assert(image_data, "Cannot find image data on path" .. path)

  local land_val = 0
  local sea_val = 1

  local sea_map = {}
  --Go through the main world map, get the tiles and fill map with ONLY paths and bridges
  for y = 1, G_OverworldHeight do
    sea_map[y] = {}
    for x = 1, G_OverworldWidth do
      local r, g, b = image_data:getPixel(x-1, y-1)
      local index   = tools.convertRGToTileIndex(r, g)
      local cell    = CCellData.cellTypeArray[index]
      sea_map[y][x] = land_val
      if cell.root == "sea" then
        sea_map[y][x] = sea_val
      end
    end
  end

  -- We now have a sea map of 1s and zeroes
  -- Find a known start position for the sea
  local init_x = 246
  local init_y = 244

  assert(sea_map[init_y][init_x] == sea_val, "Cannot calculate sea shore without initial, trusted sea position")


  -- Now flood fill all the known seas with '2'

  local data = love.image.newImageData(512, 512)
  local shore_val = 2

  sea_map = floodeast2west(init_x, init_y, sea_map, sea_val, shore_val) -- Floods all sea with '2'

  -- The area should now contain 0s (land), 1s (internal seas) and 2s (the external sea)
  for y = 2, G_OverworldHeight-1 do
    for x = 2, G_OverworldWidth-1 do
      data:setPixel(x-1, y-1, 0,0,0,1) -- First make the sea a 'not shore'

      if sea_map[y][x] == land_val then -- This is the kind of sea shore we like!
        for _, dir_xy in ipairs(tools.aroundNESW) do
          local x2 = x + dir_xy[1]
          local y2 = y + dir_xy[2]
          if sea_map[y2][x2] == shore_val then
            data:setPixel(x-1, y-1, 1,1,1,1)
            break
          end
        end
      end
    end
  end

  data:encode("png", shore_filename)

  return data
end
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:playUseFXSound(use_fx, volume, tag)
  volume = volume or 1
  if use_fx == "flame"  then G_playSFXRSound("firebomb", volume, tag) end
  if use_fx == "poison" then G_playSFXRSound("firebomb", volume, tag) end
  if use_fx == "rot"    then G_playSFXRSound("dust", volume, tag) end
  if use_fx == "spikes" then G_playSFXRSound("spikes", volume, tag) end
  if use_fx == "poison" then G_playSFXRSound("hit", volume, tag) end
  if use_fx == "basic"  then G_playSFXRSound("firebomb", volume, tag) end
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:explodeAreaInRadius(wx, wy, outer_radius, inner_radius, use_fx, use_amount, attacker_id, fine)
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local creature = self.actorManager:getCreatureAtWorldXY(wx + dir_xy[1], wy + dir_xy[2])
    if creature and not creature.isDead and not creature.isCorpse and not creature.isAway then
--      creature:alterStatusEffectFractionAndReturnIfAffected("deafness", 1, true)
    end
  end

  local x, y = self.map:convertWorldXYToMapXYZeroIndexed(wx, wy)

  if use_fx == nil then return end

  local volume = self:getVolumeOfSoundFromVector(CVector(wx, wy))
  self:playUseFXSound(use_fx, volume, use_fx)

  local tile_xys = self.map:getExplosionAreaXYListNotBlockedByWalls(x, y, outer_radius, inner_radius)
  for _, v in ipairs(tile_xys) do
    local root = self.map:getRootAtWorldXYZeroIndexed(v.x, v.y)
    local result = CCellData.ignitionTurnsInto[root]
    if result then
      self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, result)
    end

    self:explodeTile(v.x, v.y, use_fx, use_amount, attacker_id, fine)
  end

  self.forceFOVRecalculation = true
end

----------------------------------------------------------------------------------------------------------------------------
-- Explode a circular area, blocked by things the player can't move through
function G_stateGame:explodeAreaInRadiusWithLOS(wx, wy, outer_radius, inner_radius, use_fx, use_amount, attacker_id, fine)
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local creature = self.actorManager:getCreatureAtWorldXY(wx + dir_xy[1], wy + dir_xy[2])
    if creature and not creature.isShip and not creature.isDead and not creature.isCorpse and not creature.isAway then
--      creature:alterStatusEffectFractionAndReturnIfAffected("deafness", 1, true)
    end
  end

  local relight_map = false
  local map = self.map
  local outer_radius_sq = outer_radius * outer_radius
  local inner_radius_sq = inner_radius * inner_radius
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(wx, wy)

  if use_fx == nil then return end
  -- Alter this by the stats of the attacker
  local location_dict = {}
  local result = nil
  for y = my - outer_radius, my + outer_radius do
    for x = mx - outer_radius, mx + outer_radius do
      if not map:existsXYZeroIndexed(x, y) then break end

      local line = tools.getBresenhamLine(mx, my, x, y)

      for _, xy in ipairs(line) do
        local x2 = xy[1]
        local y2 = xy[2]
        local dx = x - mx
        local dy = y - my
        local d = (dx * dx) + (dy * dy)

        if d > outer_radius_sq then break end

        if d >= inner_radius_sq then
          location_dict[x2 .. ":" .. y2] = { x = x2, y = y2 }
          if not map:isTransparentXYZeroIndexed(x2, y2) then break end
        end
      end
    end
  end

  for k, v in pairs(location_dict) do
    if use_fx == "flame" then
      local root = self.map:getRootAtWorldXYZeroIndexed(v.x, v.y)
      result = CCellData.ignitionTurnsInto[root]
      if result then
        self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(v.x, v.y, result)
        relight_map = true
      end
    end
    self:explodeTile(v.x, v.y, use_fx, use_amount, attacker_id, fine)
  end

  local volume = self:getVolumeOfSoundFromVector(CVector(wx, wy))
  self:playUseFXSound(use_fx, volume, use_fx)
  if relight_map then
    self.forceFOVRecalculation = true
  end
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:explodeRandomAreaAroundXY(wx, wy, radius, use_fx, use_amount, attacker_id, fine)
  if radius == nil then radius = 1 end

  for _, dir_xy in ipairs(tools.aroundNESW) do
    local creature = self.actorManager:getCreatureAtWorldXY(wx + dir_xy[1], wy + dir_xy[2])
    if creature and not creature.isShip and not creature.isDead and not creature.isCorpse and not creature.isAway then
--      creature:alterStatusEffectFractionAndReturnIfAffected("deafness", 1, true)
    end
  end

  local w = radius
  local min_x = wx - w
  local max_x = wx + w
  local min_y = wy - w
  local max_y = wy + w

  for y = min_y, max_y do
    for x = min_x, max_x do
      local dx, dy = math.abs(wx - x), (wy - y)
      local dist = (radius - math.sqrt(dx * dx + dy * dy)) / radius
      if tools.random() < dist * 2 then
        self:explodeTile(x, y, use_fx, attacker_id, fine)
      end
    end
  end

  self.forceFOVRecalculation = true
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:summonOnTiles(creature, tile, count)
  assert(tile, "Needs a tile type")
  assert(creature, "Needs a creature type")
  local locations = {}
  local d = self.currentWorldData

--  for y = d.minY, d.maxY do
--    for x = d.minX, d.maxX do

local pos = self.actorManager.player.position
local range = 5
local min_x = math.max(pos.x - range, d.minX)
local min_y = math.max(pos.y - range, d.minY)
local max_x = math.min(pos.x + range, d.maxX)
local max_y = math.min(pos.y + range, d.maxY)

 for y = min_y, max_y do
    for x = min_x, max_x do
      if self.map:getRootAtMapXYZeroIndexed(x, y) == tile and not self.actorManager:getCreatureAtWorldXY(x, y) then
        locations[#locations + 1] = { x = x, y = y }
      end
    end
  end

  locations = tools.getRandomisedArrayUsingNormalRandom(locations)

  local creatures = {}
  if #locations > 0 then
    for _, v in ipairs(locations) do
      if count < 1 then break end
      count = count - 1
      creatures[#creatures + 1] = self.actorManager.actionClass.createCreatureXY(nil, creature, v.x, v.y)
      self.particleManager:addParticleEffect("bash_circle", creatures[#creatures].position, 0, nil)
    end
  end

  if #creatures > 0 then
    local volume = 1
    G_playSFXRSound("summon_angel", volume, "summon_tag")
    G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  end
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:explodeCrossWithArmLength(wx, wy, outer_length, inner_length, use_fx, use_amount, attacker_id, fine)
--  for _, dir_xy in ipairs(tools.aroundNESW) do
--    local creature = self.actorManager:getCreatureAtWorldXY(wx + dir_xy[1], wy + dir_xy[2])
--    if creature and not creature.isDead and not creature.isCorpse and not creature.isAway then
--      creature:alterStatusEffectFractionAndReturnIfAffected("deafness", 1, true)
--    end
--  end

  local closed_doors_block = true
  local breakables_do_not_block = false

  if inner_length == nil then inner_length = 0 end

  if inner_length == 0 and outer_length > 0 then
    local cell_data = self.map:getCellDataAtWorldXYZeroIndexed(wx, wy)
    local will_be_blocked = not self.actorManager.player:canTraverseWorldXY(wx, wy, closed_doors_block, breakables_do_not_block) or CCellData.isRootIndestructible[cell_data.name]

    if not self.actorManager.player:canTraverseWorldXY(wx, wy, closed_doors_block, breakables_do_not_block) then
      return
    end

    local burn = not will_be_blocked or self.map:isFlammableXYZeroIndexed(wx, wy) or self.map:isIgnitableXYZeroIndexed(wx, wy)

    if burn then
      self:explodeTile(wx, wy, use_fx, use_amount, attacker_id, fine)
    end
  end

  if inner_length == 0 then inner_length = 1 end -- We don't ever want to do all four directions at distance 0, so we skip the '0' step because it's been done above

  for _, dir in ipairs(tools.aroundNESW) do
    for i = inner_length, outer_length do
      local x               = wx + dir[1] * i
      local y               = wy + dir[2] * i
      local will_be_blocked = false
      local burn            = false
      if not self.actorManager.player:canTraverseWorldXY(x, y, closed_doors_block, breakables_do_not_block) then
        will_be_blocked = true
      end

      local cell_data = self.map:getCellDataAtWorldXYZeroIndexed(x, y)
      if CCellData.isRootIndestructible[cell_data.name] then will_be_blocked = true end

      burn = not will_be_blocked or self.map:isFlammableXYZeroIndexed(x, y) or self.map:isIgnitableXYZeroIndexed(x, y)

      if burn then
        self:explodeTile(x, y, use_fx, use_amount, attacker_id, fine)
      end

      if will_be_blocked then
        break
      end
    end
  end

  self.forceFOVRecalculation = true
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:explodeAreaAroundXY(wx, wy, dist, use_fx, use_amount, attacker_id, fine, attacker_is_immune)
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local creature = self.actorManager:getCreatureAtWorldXY(wx + dir_xy[1], wy + dir_xy[2])
    if creature and not creature.isDead and not creature.isCorpse and not creature.isAway then
--      creature:alterStatusEffectFractionAndReturnIfAffected("deafness", 1, true)
    end
  end

  local x, y = self.map:convertWorldXYToMapXYZeroIndexed(wx, wy)
  if use_fx == nil then return end
  -- Alter this by the stats of the attacker
  local y_top = y - dist
  local y_bot = y + dist
  local x_left = x - dist
  local x_right = x + dist

  for x2 = x - dist, x + dist do
    self:explodeTile(x2, y_top, use_fx, use_amount, attacker_id, fine, attacker_is_immune)
    self:explodeTile(x2, y_bot, use_fx, use_amount, attacker_id, fine, attacker_is_immune)
  end

  for y2 = y - dist + 1, y + dist - 1 do
    self:explodeTile(x_left, y2, use_fx, use_amount, attacker_id, fine, attacker_is_immune)
    self:explodeTile(x_right, y2, use_fx, use_amount, attacker_id, fine, attacker_is_immune)
  end

  local volume = self:getVolumeOfSoundFromVector(CVector(x, y))
  self:playUseFXSound(use_fx, volume, use_fx)
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:emptyContainerAtXY(mx, my)
  local t = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, mx, my, "container")
  local root = self.map:getRootAtMapXYZeroIndexed(mx, my)
  if t and CCellData.cellIsContainer[root] then
    local data = self:getObjectDataWithObjectType(t.data)
    if data ~= nil then
      self.triggerData:addToLevel(self.currentWorldName, mx, my, 0, "object", t.data, t.data2)
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, t.ID)
    end
  end
end
----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:explodeTile(x, y, use_fx, amount, attacker_id, fine, attacker_is_immune)
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
  if not self.map:isPositionInMapXYZeroIndexed(mx, my) then return end

  local root = self.map:getRootAtMapXYZeroIndexed(mx, my)

  local closed_doors_block      = true
  local breakables_do_not_block = false
  if use_fx == nil then return end

  local blocked = false

  if self.actorManager.player then
    blocked = not self.actorManager.player:canTraverseWorldXY(x, y, closed_doors_block, breakables_do_not_block) and root ~= "lava" -- Allow lava to ignite Amber
  end

  if blocked and not self.map:isFlammableXYZeroIndexed(x, y) and not self.map:isIgnitableXYZeroIndexed(x, y) then return end

  -- HITTING A CREATURE
  local is_dousing = use_fx ~= "basic" and use_fx ~= "flame" and use_fx ~= "mad" and use_fx ~= "oil"
  local creature   = self.actorManager:getCreatureAtWorldXY(x, y)
  if creature and (not attacker_is_immune or attacker_id == nil or attacker_id ~= creature.ID) then
    creature:hitWithSpecialAttackType(use_fx, amount, attacker_id, fine)
  end

  if creature and is_dousing then
    creature:douseFlamesIfNecessary()
    creature:washOffOilIfNecessary()
  end

  -- HITTING A TILE
  if mx == nil then return end

  local cell      = self.map:getCellXYZeroIndexed(mx, my)
  local cell_data = CCellData.cellTypeArray[cell.typeIndex]

  ---- FLAME ----
  if use_fx == "flame" then
    local result = CCellData.ignitionTurnsInto[root]
    if result then
      self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(mx, my, result)
      self:emptyContainerAtXY(mx, my)
    elseif CCellData.isFlammable[cell_data.root] then
      self:breakCellAtWorldXY(x, y, attacker_id)
      self.map:setFireAtMapXYZeroIndexed(mx, my)
      self:emptyContainerAtXY(mx, my)
    end
    self:removeDoorOrGateAtXY(mx, my)
    self.map:clearAmberAtMapXYZeroIndexed(mx, my)
  end
  ----- ROT -----
  if use_fx == "rot" then
    local cr = self.actorManager:getCreatureAtWorldXY(x, y)
    if cr and cr.ID ~= attacker_id then
      return
    end --  Quit if you've rotted a creature

    -- Create a rotling?
    local corpse = self.actorManager:getCorpseAtWorldXY(x, y)

    if (not cr or cr.isDead) and corpse and corpse:canBecomeRotling() then
      self.actorManager:addActor("rotling", x, y)
      G_playSFXRSound("spores", self.actorManager:getVolumeOfSoundFromActor(corpse))
      corpse:kill()
      self.actorManager:removeActorWithID(corpse.ID)
      return -- Quit after creating a Rotling
    end

    if root and CCellData.isRottable[root] then
      -- Reveal hidden traps!
      local trap = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "fnTrap")
      if trap then
        if self:forceTriggerTrapAtXY(trap.data, x, y) then
          self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trap.ID)
        end
        return
      end
      ------------------------
      if not CCellData.isRootIndestructible[root] then
        self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, "mushrooms")
        self:emptyContainerAtXY(mx, my)
      end
    end
  end

  ----- AMBER -----
  if use_fx == "mad" then
    self.map:addAmberToXYZeroIndexed(x, y) -- Note that this call may re-call *this* function, recursively, with 'flame'
  end

  --- AMBERBANE ---
  if use_fx == "oil" then
    if not CCellData.isOpenFlame[root] then
      self.map:clearAmberAtWorldXY(x, y)
      if not CCellData.isRootIndestructible[root] then
        if self.map:isOpenFlameNearby(mx, my) then
          self:explodeTile(x, y, "flame", 1, attacker_id, fine, attacker_is_immune)
        else
          self:emptyContainerAtXY(mx, my)
          self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(mx, my, "puddle")
        end
      end
    end
  end

  ----- WEB -----
  if use_fx == "web" then
    if cell_data.isWalkable and not cell_data.isPuddle then
      if not CCellData.isRootIndestructible[root] then
        self.map:addWebToXYZeroIndexed(x, y)
      end
    end
  end

  -- DOUSING FIRE --
  if is_dousing then
    local doused = CCellData.douseTurnsInto[cell_data.root]
    if doused then
      self:emptyContainerAtXY(mx, my)
      self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, doused)
    end
  end

  local particle = "smoke"
  if use_fx == "flame" then particle = "burn_up" end
  if use_fx == "rot" then particle = "spores" end
  if use_fx == "spikes" then particle = "spikes" end
  if use_fx == "poison" then particle = "poison" end
  if use_fx == "torpor" then particle = "torpor" end
  if use_fx == "blind" then particle = "blind" end
  if use_fx == "basic" then particle = "smoke" end

--  function CParticleManager:addParticleEffect(name, position, angle, actor_parent, sprite_override, initial_state, do_not_populate)
  local attacker = self.actorManager:getActorWithID(attacker_id)
  local effect = self.particleManager:addParticleEffect(particle, CVector(x, y))
  effect:setCausalActor(attacker)
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:getLinksFromActorWithID(id)
  return self.tileScreenManager:getLinksFromActorWithID(id)
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:getLinksToActorWithID(id)
  return self.tileScreenManager:getLinksToActorWithID(id)
end

----------------------------------------------------------------------------------------------------------------------------
function G_stateGame:statusChangeToFine(status_change)
  if status_change == "rot" then return G_Globals.rotFine end
  if status_change == "mad" then return G_Globals.madnessFine end
  if status_change == "stun" then return G_Globals.stunFine end
  if status_change == "torpor" then return G_Globals.torporFine end
  if status_change == "blind" then return G_Globals.blindnessFine end
  if status_change == "bleed" then return G_Globals.bleedingFine end
  if status_change == "flame" then return G_Globals.flameFine end
  if status_change == "negation" then return G_Globals.negateFine end
  if status_change == "deafness" then return G_Globals.deafnessFine end
  if status_change == "poison" then return G_Globals.poisonFine end
  return 0
end

----------------------------------------------------------------------------------------------------------------------------
-- Summon a thing if there is blood on bones
function G_stateGame:processCorpseOnBones(actor)
  G_PreRandomFunctionName = "processCorpseOnBones: choose whether bones are summoned or not"
  if actor.actorData.isUndead or actor.corpseWillNotCreateRevenantOnBones or tools.random() >= G_Globals.summonOnBonesFraction then
    actor.corpseWillNotCreateRevenantOnBones = true
    return
  end

  if not self.actorManager:getCreatureAtWorldXY(actor.position.x, actor.position.y)
  and self.map:getCellNameAtWorldXYZeroIndexed(actor.position.x, actor.position.y)  == "bones" then
    local mx, my    = self.map:convertWorldXYToMapXYZeroIndexed(actor.position.x, actor.position.y)
    local is_amber  = self.map:getIsAmberOnMapXYZeroIndexed(mx, my)

    local summon = "flaming_skull"
    if is_amber then
      summon = "amberghast"
    end
    self.actorManager.actionClass.createCreatureXY(actor, summon, actor.position.x, actor.position.y)
    self.particleManager:addParticleEffect("boss_death_1", actor.position, 0, nil)
    G_playSFXRSound("last_rites", self.actorManager:getVolumeOfSoundFromActor(actor))
    local volume = self.actorManager:getVolumeOfSoundFromActor(actor)
    G_startScreenShakeTimeAndPower(0.5, 20 * volume)
    if actor:getIsVisibleToPlayer() then
      self:addText("The corpse reacts with the bones, raising a wrathful spirit!")
    end
    actor:kill()
  end
end

-------------------------------------------------------
function G_stateGame:updateSeenLocations()
  if not self.currentWorldData.isOverworld then return end
  for _, v in ipairs(self.triggerData.overworldEntryPoints) do
    if v.x and v.y then
      local name = v.data
      if not v.data then name = v.action end

      if not playerStats.seenLocations[name] then
        local xx, yy = self.map:convertWorldXYToMapXYZeroIndexed(v.x, v.y)
        if self.map:isPositionInMapXYZeroIndexed(xx, yy) then
          local cell = self.map.cells[yy + 1][xx + 1]
          if cell.isVisible and (cell.isLit or cell.isFelt) then
            self:seeLocation(name)
          end
        end
      end
    end
  end
end

-------------------------------------------------------
function G_stateGame:cycleMapIcons()
  local pos_x = math.floor(self.mapCenterOffsetX + self.mapCenterX)
  local pos_y = math.floor(self.mapCenterOffsetY + self.mapCenterY)

  if not playerStats.mapAnnotations then playerStats.mapAnnotations = {} end

  local annotation = playerStats.mapAnnotations[pos_x .. ":" .. pos_y]
  local len = tools.getLengthOfTable(playerStats.mapAnnotations)

  -- Find the smallest and largest indices, as well as the key for the smallest
  local largest = 1
  local smallest = 9999999999999
  local smallest_key = nil
  for k, v in pairs(playerStats.mapAnnotations) do
    if v.index > largest then largest = v.index end
    if v.index < smallest then
      smallest = v.index;
      smallest_key = k
    end
  end

  -- If we have too many, delete the oldest
  if len >= G_MaxMapAnnotations and smallest_key ~= nil then
    playerStats.mapAnnotations[smallest_key] = nil
  end

  if annotation == nil then
    playerStats.mapAnnotations[pos_x .. ":" .. pos_y] = { type = 1, x = pos_x, y = pos_y, index = largest + 1 }
  elseif annotation.type == 1 then
    playerStats.mapAnnotations[pos_x .. ":" .. pos_y] = { type = 2, x = pos_x, y = pos_y, index = largest + 1 }
  elseif annotation.type == 2 then
    playerStats.mapAnnotations[pos_x .. ":" .. pos_y] = nil
  end
end

-------------------------------------------------------
function G_stateGame:goToNextMapHilightPosition()
  local pos_x = self.mapCenterOffsetX + self.mapCenterX
  local pos_y = self.mapCenterOffsetY + self.mapCenterY

  if self.listOfMapZoomPoints == nil then
    self.listOfMapZoomPoints = self:getSortedPointsOfInterestClosestToMapCursor()
  end

  if self.listOfMapZoomPoints == nil or #self.listOfMapZoomPoints == 0 then return end

  -- Work out where I am in this list
  local closest_distance = 999
  local nearest_index = 0
  for i, v in ipairs(self.listOfMapZoomPoints) do
    local dist = tools.getDistance(pos_x, pos_y, v.x, v.y)
    if dist < closest_distance then
      closest_distance = dist
      nearest_index = i
    end
  end

  while tools.getDistance(pos_x, pos_y, self.listOfMapZoomPoints[nearest_index].x, self.listOfMapZoomPoints[nearest_index].y) < 1 do
    nearest_index = nearest_index + 1
    if nearest_index > #self.listOfMapZoomPoints then
      nearest_index = 1
      break
    end
  end

  self.idealMapCenterOffsetX = self.listOfMapZoomPoints[nearest_index].x - self.mapCenterX
  self.idealMapCenterOffsetY = self.listOfMapZoomPoints[nearest_index].y - self.mapCenterY
  self.mapCenterOffsetX = self.idealMapCenterOffsetX
  self.mapCenterOffsetY = self.idealMapCenterOffsetY
end

-------------------------------------------------------
function G_stateGame:hasSeenLocation(location_name)
  return playerStats.seenLocations[location_name]
end

-------------------------------------------------------
function G_stateGame:hasKnownLocation(location_name)
  return playerStats.knownLocations[location_name]
end

-------------------------------------------------------
function G_stateGame:hasVisitedLocation(location_name)
  return playerStats.visitedLocations[location_name]
end

-------------------------------------------------------
function G_stateGame:knowLocation(location_name)
  playerStats.knownLocations[location_name] = true
end

-------------------------------------------------------
function G_stateGame:seeLocation(location_name)
  playerStats.knownLocations[location_name] = true
  playerStats.seenLocations[location_name] = true
end

-------------------------------------------------------
function G_stateGame:setLocationVisited(location_name)
--  print("Visiting: " .. location_name)
  playerStats.visitedLocations[location_name] = true
  playerStats.knownLocations[location_name] = true
  playerStats.seenLocations[location_name] = true
end

-------------------------------------------------------
function G_stateGame:showMajorCollectionAlert(name, y_offset)
  y_offset = y_offset or -100
  local str = "You received:\n{col1}" .. name .. "{white}!"
  self.alertBox:setActive(str)
--  self.alertBox:setXYOffset(3 + G_CharacterDisplayWidth / 2, y_offset)
  self.alertBox:setNoBackground()
  self.alertBox:delay(1)
  self:addText(str)
end

-------------------------------------------------------
function G_stateGame:getAchievements()
  return achievements
end

-------------------------------------------------------
function G_stateGame:processAchievement(tag, value)
  local did_it = false
  local achieved_table = achievements.addVariableAndReportDevotionIncreases(tag, value)
  for _, v in ipairs(achieved_table) do
    --     {name = k, text = a.text, reward = a.reward, delay = a.delay}
    G_playSFXRSound("max_stat_up")
    G_playSFXRSound("max_stat_up_drone")

    self:openAlertBox(
        "You completed a Devotional Task:\n-{col1} " .. v.text .. "{white} -" ..
        "\nYour actions please " .. G_Globals.godData[v.god].name .. "!" ..
        "\nReward: {col1}" .. v.reward .. " Devotion{white}!", nil, nil, 460)
    self.alertBox:setNoBackground()
    if v.delay then
--      self.alertBox:delay(v.delay)
      G_playDelayedSampledSound("page_open", 1, 1, v.delay)
    else
      self.alertBox:delay(0.5)
      G_playDelayedSampledSound("page_open", 1, 1, 0.5)
    end
    self:alterDevotion(v.god, v.reward)
    did_it = true
  end
  return did_it
end

-------------------------------------------------------
function G_stateGame:showSpellAlertBox(data)
  self.alertBox:setActive("You learn about the spell '{col1}" .. data[3] .. "{white}':\n" .. "{col2}" .. data[1] .. "{white}", nil, nil, 400)
end
-------------------------------------------------------
function G_stateGame:readItem(tag, delay)
  local alert_box = false
  local is_spell = false
  local data = G_Strings[tag]

  -- Okay, this is a spell which requires slightly different formatting
  if data == nil then
    data = G_Strings.spell[tag]
    is_spell = true
  end

  if data then
    if type(data) == 'table' then
      if #data > 1 then
        if is_spell then
          self:showSpellAlertBox(data)
        else
          self.alertBox:setActive(data[1], nil, nil, 400)
        end
        --        gStrings["key"]         = {"text", "Speaker", "Tag"}
        self:addNote(data[2] or "Book", self.currentWorldName, data[1], data[3])
        self:addText("New Note added with tag:\n- {col2}" .. data[3] .. "{white}.")
        alert_box = true

        if data[4] == "revealLocation" and data[5] then
          self.speechArea:revealLocation({data[5]})
        end
      else
        self.alertBox:setActive(data[1], nil, nil, 400)
        alert_box = true
      end
    else
      self.alertBox:setActive(data, nil, nil, 400)
      alert_box = true
    end
  end

  if alert_box and delay then
    self.alertBox:delay(delay)
  end
end

-------------------------------------------------------
function G_stateGame:fnShout(data)
  assert(data, "Must yell something!")

  local underlined_data = data:gsub("%s", "_")

  self.textInputBox:setInactive()

  local player = self.actorManager.player
  self:addText('You yell: "' .. data .. '"')

  self:addCommotionXYSize(player.position.x, player.position.y, G_Globals.commotionSizeScream, player.ID)
  self.speechArea:setProperty("yellString", tools.stripString(data:lower()))
  self.speechArea:setProperty("yellTime", G_Globals.maxYellTime)

  self:addRisingTextToActorWithID(self.actorManager.player.ID, data, colourList[WHITE])
  self:animalCrossingSpeech(data, false, player.ID, 0.35)

  -- Check if any triggers in range should react to this
  -- Note that these Yell triggers squash words into a NO SPACE version!
  local triggers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "yell")
  for _, v in ipairs(triggers) do
    local dx = math.abs(v.x - player.position.x)
    local dy = math.abs(v.y - player.position.y)

    if dx <= v.radius and dy <= v.radius then
      if v.data and self[v.data2] then
        local success = v.data:lower() == underlined_data:lower()
        G_stateGame[v.data2](self, data, v, success)
      end
    end
  end

  self.actorManager:performActionWithActor("wait", self.actorManager.player)
  self:processAreaTriggers()
  self:processMiscSwitches()
  self:processPropertySpells()
  self:performWaitUpkeep()
end

------------------------------------------------
-- Yell responses
function G_stateGame:fnYellUnlock(phrase, responding_trigger, success)
  if not success then return end
  local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName,
          responding_trigger.x, responding_trigger.y, "lock")

  if trigger then
    if trigger.data then
      self:openAlertBox("The lock responds to the words!", nil, nil, 320)
      self.particleManager:addParticleEffect("revealed", CVector(responding_trigger.x, responding_trigger.y))
      G_playSFXRSound("spotted_hidden")
      G_playSFXRSound("unlock")

      self:recordUnlockedData({ location = self.currentWorldName, key = trigger.data,             x = responding_trigger.x, y = responding_trigger.y })
      self:recordUnlockedData({ location = self.currentWorldName, key = responding_trigger.data,  x = responding_trigger.x, y = responding_trigger.y })

      local property = "unlocked_" .. trigger.data
      self.speechArea.properties[property] = true
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, trigger.ID) -- Delete the shout responder
      self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, responding_trigger.ID) -- Delete the actual lock
      return
    end
  end
end

------------------------------------------------
function G_stateGame:fnYellDouseAltar(phrase, responding_trigger, success)
  local bosses = self.actorManager:getAllCreaturesOfType("tether")
  if bosses == nil then return end
  if #bosses == 0 then return end

  local boss = bosses[1]
  if boss == nil then return end

  local dist = (boss.position - self.actorManager.player.position):magnitude()
  if dist > 5 then
    self:addText("Your foe hears you shout!")
    boss:bossTeleportToXY(responding_trigger.x, responding_trigger.y)
  end

  G_startScreenShakeTimeAndPower(0.5, 20)

  if success then
    self.particleManager:addParticleEffect("burn_up_non_step_time", CVector(responding_trigger.x, responding_trigger.y))
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(responding_trigger.x, responding_trigger.y, "altarDead")
    G_playSFXRSound("dust")
    self:addRisingTextToActorWithID(self.actorManager.player.ID, "Success!", colourList[WHITE])
    self:addText("The altar goes dark! Your foe weakens.")
    return
  end

  -- Failure means something BAD happens
  self:addText("Nothing happens. The incantation must have been incorrect.")
  self.actorManager.player:say("Oh no!")
end

------------------------------------------------
-- Yell responses
function G_stateGame:fnYellRemove(phrase, responding_trigger, success)
  if not success then return end

  self:openAlertBox("The wall responds to the words!", nil, nil, 320)
  self.particleManager:addParticleEffect("revealed", CVector(responding_trigger.x, responding_trigger.y))
  G_playSFXRSound("spotted_hidden")
  G_playSFXRSound("unlock")
  self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(responding_trigger.x, responding_trigger.y,
      "deadEmbers")
  self.triggerData:deleteTriggerOnLevelWithID(self.currentWorldName, responding_trigger.ID)
end

------------------------------------------------
function G_stateGame:fnYellTest(data)
  -- When something is yelled
  error("Yell test successful")
end

------------------------------------------------
function G_stateGame:getTriggerData()
  return self.triggerData
end

------------------------------------------------
function G_stateGame:tutorial(tag)
  if not G_Options.tutorialsOn then return end

  assert(tag, "Cannot show a tutorial with a null tag!")

  local tut = tutorials.data[tag]
  assert(tut, "No tutorial with tag: " .. tag)

  if not tutorials.seen[tag] then
    local text = tut.text
    -- If we're using the joystick, override the text
    if G_JoystickOn and tut.joystickText then
      text = tut.joystickText
    end

    tutorials.setSeen(tag)
    self.tutorialBox.currentTag = tag

--    print("Setting tutorial as seen: " .. tag)

    if tut.priority then
      self.tutorialBox.isOpen = false
    end

    self:openTutorialBox("{col2}" .. tut.title .. "{white}" .. "\n" .. text)

    if not tut.setBackground then
      self.tutorialBox:setNoBackground()
    end

    self.tutorialBox:setXYOffset(0, tut.yOffset or 0 )

    if tut.screenRegions then
      for _, v in ipairs(tut.screenRegions) do
        local region = tutorials.screenRegions[v]
        if region then
          self.tutorialBox:addHilightArea(region)
        end
      end
    end

    if tut.keyChecks then
      self.tutorialBox:setKeyArray(tut.keyChecks) -- Add extra keys which may close this box
    end

    if tut.inputChecks then
      self.tutorialBox:setInputArray(tut.inputChecks) -- Add extra keys which may close this box
    end

    if (self.currentWorldData and self.currentWorldData.displayName) then
      self.notePanel:addNote("Tutorial", self.currentWorldData.displayName, text, tut.title)
    else
      LogInfo("Attempted to print tutorial: " .. tag .. " but we don't know where we are!")
    end
  end
end

------------------------------------------------
function G_stateGame:donateMoney(amount)
  amount = tonumber(amount) or 0
  if amount > playerStats.money then
    local currency = "Guineas"
    if amount == 1 then currency = "Guinea" end

    self:openAlertBox("{col2}You do not have {white}" .. amount .. " {col2}" .. currency .. "{white}!" .. self:getMoneyAsString(), nil, nil, 450)
    return
  end

  if amount > 0 then
    self.textInputBox:setInactive()
    self:alterMoney(-amount)

    if not G_PlayerDeaf then
      G_playSound("coins", 1, 0.6)
    end

    -- Alter opinion
    local faction_standing = self.villageSim:getFactionStanding(self.currentWorldName)
    if faction_standing then
      if faction_standing == 1 then
        self:openAlertBox("Though your generosity is appreciated, your {col1}Reputation{white} here is already at maximum!", nil, nil, 400)
      else
        local new = self.villageSim:increaseFactionStandingToNextLevel(self.currentWorldName)
        self:openAlertBox("Your new {col1}Reputation{white} here is " .. self.villageSim:getSpecificFactionStandingAsText(new), nil, nil, 450)
      end
    end

    self:processAchievement("donate", amount)
    self.economy:addTicks(0)
  end
end

------------------------------------------------
function G_stateGame:getPositionOfNamedLocationInOverworld(name)
  local wd = worldData.getWorldDataWithName(name)
  assert(wd, "Attempt to find distance to non-existent world: " .. name)

  assert(wd.x, "Attempt to find distance to world with no XY coords: " .. name)
  assert(wd.y, "Attempt to find distance to world with no XY coords: " .. name)

  return wd.x, wd.y
end

function G_stateGame:getOverworldDistanceToWorldWithName(name)
  local wd = worldData.getWorldDataWithName(name)
  assert(wd, "Attempt to find distance to non-existent world: " .. name)

  assert(wd.x, "Attempt to find distance to world with no XY coords: " .. name)
  assert(wd.y, "Attempt to find distance to world with no XY coords: " .. name)

  if self.currentWorldName == name then return 0 end

  return self:getOverworldDistanceToOverworldXY(wd.x, wd.y)
end

------------------------------------------------
function G_stateGame:getOverworldDistanceToOverworldXY(wx, wy)
  assert(wx, "Attempt to find distance to world with no X coord")
  assert(wy, "Attempt to find distance to world with no Y coord")

  local x = self.actorManager.player.position.x
  local y = self.actorManager.player.position.y

  if not self:isWorldOutside() and self.currentWorldData.x == nil then
    x = self.zoomX
    y = self.zoomY

    assert(x, "zoomX does not exist")
    assert(y, "zoomY does not exist")
  end

  local dx = math.abs(x - wx)
  local dy = math.abs(y - wy)
  return math.sqrt(dx * dx + dy * dy)
end

------------------------------------------------
function G_stateGame:ringGodfinderBell()
  local god_finder_status_changes = {"rot", "mad", "stun", "torpor", "blind", "bleed", "flame", "poison", "wet", "oily", "negation", "deafness", "vulnerable", "deathly"}

  local player = self.actorManager.player

  if player.isDeaf then
    return
  end

  if self.actorManager:actorExistsWithType("forlorn_spirit_1")
  or self.actorManager:actorExistsWithType("forlorn_spirit_2")
  or self.actorManager:actorExistsWithType("forlorn_spirit_3")
  or self.actorManager:actorExistsWithType("forlorn_spirit_4") then
    self:addRisingTextToActorWithID(player.ID, "The bell is silent", colourList[WHITE])
    return
  end

  local status = tools.getRandomArrayEntryUsingToolRandom(god_finder_status_changes)
  player:alterStatusEffectFractionAndReturnIfAffected(status, 0.5)

  -- Forlorn souls:
  -- One in Yarrow
  -- One in the sea
  -- One in a swamp
  -- One near the crater edge

  local same_level_divisor = 256 -- A value used to get LOCAL area distances in a form that are < 1
  local spirit_to_summon = nil
  local spirit_x = nil
  local spirit_y = nil
  local distances = {}
  local locations = {}
  if self.speechArea.properties["killed_forlorn_spirit_1"] == nil then
    local dist = self:getOverworldDistanceToWorldWithName("Yarrow")
    local wx, wy = self:getPositionOfNamedLocationInOverworld("Yarrow")
    locations[#locations + 1] = {x = wx, y = wy}

    if self.currentWorldName == "Yarrow" then
      local x, y = self.triggerData:findTriggerXYOnLevelWithAction("Yarrow", "forlorn_spirit_1")
      dist = self.actorManager.player:getDistanceToXY(x, y) / same_level_divisor
      spirit_to_summon = "forlorn_spirit_1"
      spirit_x = x
      spirit_y = y
    end
    distances[#distances + 1] = dist
  end

  if self.speechArea.properties["killed_forlorn_spirit_2"] == nil then
    local dist = self:getOverworldDistanceToWorldWithName("forlorn_spirit_sea_location")
    local wx, wy = self:getPositionOfNamedLocationInOverworld("forlorn_spirit_sea_location")
    locations[#locations + 1] = {x = wx, y = wy}

    if self.currentWorldName == "forlorn_spirit_sea_location" then
      local x, y = self.triggerData:findTriggerXYOnLevelWithAction("forlorn_spirit_sea_location", "forlorn_spirit_2")
      dist = self.actorManager.player:getDistanceToXY(x, y) / same_level_divisor
      spirit_to_summon = "forlorn_spirit_2"
      spirit_x = x
      spirit_y = y
    end
    distances[#distances + 1] = dist
  end

  if self.speechArea.properties["killed_forlorn_spirit_3"] == nil then
    local dist = self:getOverworldDistanceToWorldWithName("forlorn_spirit_swamp_location")
    local wx, wy = self:getPositionOfNamedLocationInOverworld("forlorn_spirit_swamp_location")
    locations[#locations + 1] = {x = wx, y = wy}

    if self.currentWorldName == "forlorn_spirit_swamp_location" then
      local x, y = self.triggerData:findTriggerXYOnLevelWithAction("forlorn_spirit_swamp_location", "forlorn_spirit_3")
      dist = self.actorManager.player:getDistanceToXY(x, y) / same_level_divisor
      spirit_to_summon = "forlorn_spirit_3"
      spirit_x = x
      spirit_y = y
    end
    distances[#distances + 1] = dist
  end

  if self.speechArea.properties["killed_forlorn_spirit_4"] == nil then
    local dist = self:getOverworldDistanceToWorldWithName("forlorn_spirit_crater_edge_location")
    local wx, wy = self:getPositionOfNamedLocationInOverworld("forlorn_spirit_crater_edge_location")
    locations[#locations + 1] = {x = wx, y = wy}

    if self.currentWorldName == "forlorn_spirit_crater_edge_location" then
      local x, y = self.triggerData:findTriggerXYOnLevelWithAction("forlorn_spirit_crater_edge_location", "forlorn_spirit_4")
      dist = self.actorManager.player:getDistanceToXY(x, y) / same_level_divisor
      spirit_to_summon = "forlorn_spirit_4"
      spirit_x = x
      spirit_y = y
    end
    distances[#distances + 1] = dist
  end

  local min = 99999
  local min_pos = nil
  for i, v in ipairs(distances) do
    if v < min then
      min = v
      min_pos = locations[i]
    end
  end

  local max_dist = 256

  if min >= max_dist or self.currentWorldData.dungeonType then
    self:addRisingTextToActorWithID(player.ID, "The bell is silent.", colourList[WHITE])
    return
  end

  local player_pos = player.position:clone()
  local effect_pos = player.position:clone()
  if self:isWorldOutside() and min_pos then
    effect_pos.x = min_pos.x - effect_pos.x
    effect_pos.y = min_pos.y - effect_pos.y

    if not effect_pos:isZero() then
      effect_pos = effect_pos:normalize()
      effect_pos = effect_pos * math.min(5, min) + player.position
    else
      effect_pos = player.position:clone()
    end
  end

  if min < 1 then
    if min == 0 then
      self.tileScreenManager:addGeometricEffect("godfinder_very_close", player_pos.x, player_pos.y)
      self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)

      self:addRisingTextToActorWithID(player.ID, "The bell shakes! Something is here!", colourList[WHITE])
      self:addText("A spirit is at this spot! Zoom in!")
    else
      if min < 10 / same_level_divisor then
        self.tileScreenManager:addGeometricEffect("godfinder_very_close", player_pos.x, player_pos.y)
        self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)
        self:addRisingTextToActorWithID(player.ID, "The bell vibrates strongly.", colourList[WHITE])
        self:addText("A spirit manifests!")
        assert(spirit_to_summon, "We somewhow got here without a spirit to summon!")
        self.actorManager:addActor(spirit_to_summon, spirit_x, spirit_y)
      else
        self.tileScreenManager:addGeometricEffect("godfinder_very_close", player_pos.x, player_pos.y)
        self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)
        self:addRisingTextToActorWithID(player.ID, "The bell vibrates.", colourList[WHITE])
        self:addText("You sense a {col1}presence{white} nearby.")
      end
    end
  elseif min < 5 then
    self.tileScreenManager:addGeometricEffect("godfinder_close", player_pos.x, player_pos.y)
    self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)
    local str = "The bell rings loudly!"
    self:addText(str)
    self:addRisingTextToActorWithID(player.ID, str, colourList[WHITE])
    self:addText("A spirit is somewhere nearby!")
  elseif min < 25 then
    self.tileScreenManager:addGeometricEffect("godfinder_medium", player_pos.x, player_pos.y)
    self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)
    local str = "The bell rings"
    self:addText(str .. ".")
    self:addRisingTextToActorWithID(player.ID, str, colourList[WHITE])
    self:addText("A spirit is not too far away.")
  elseif min < 50 then
    local str = "The bell rings weakly"
    self:addText(str .. ".")
    self.tileScreenManager:addGeometricEffect("godfinder_far", player_pos.x, player_pos.y)
    self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)
    self:addRisingTextToActorWithID(player.ID, str, colourList[WHITE])
  elseif min < max_dist then
    local str = "The bell is barely audible"
    self:addText(str .. ".")
    self.tileScreenManager:addGeometricEffect("godfinder_far", player_pos.x, player_pos.y)
    self.tileScreenManager:addGeometricEffect("small_circle", effect_pos.x, effect_pos.y)
    self:addRisingTextToActorWithID(player.ID, str, colourList[WHITE])
  else
    local str = "The bell is silent"
    self:addText(str .. ".")
    self:addRisingTextToActorWithID(player.ID, str, colourList[WHITE])
  end

  G_playSFXRSound("bell", 0.2 * (1 - (min / max_dist)))
end

--------------------------------------------------------------------
function G_stateGame:revealHenge()
  local pos = self.actorManager.player.position
  self:setLocationVisited("henge7")
  self.tileScreenManager:addGeometricEffect("warp_turning_on", pos.x, pos.y, 5, { DARK_GREY })
  G_playSFXRSound("potion_success")

  local name = worldData.getWorldDataWithName("henge7").displayName

  self:openAlertBox("As the Locus Device shatters, you see a vision of a place named '" .. name .. "'. You know where it lies, and quickly mark the location on your map as the {col1}Locus Box{white} shatters.", nil, nil, 600)
  self.alertBox:delay(1.5)

  if self.currentWorldName == "henge1" then
    self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(48, 38, "monolith1")
    self.particleManager:addParticleEffect("rising_sparkles", CVector(48, 38), 0, nil)
  end
end
--------------------------------------------------------------------
function G_stateGame:revealRuin(v)
  local ruin_name = "ruin" .. v
  local complain_if_seen = true
  self.speechArea:revealLocation({ruin_name}, complain_if_seen) -- Needs braces because the function expects a table
  G_playSFXRSound("henge_sigil_good")
end

--------------------------------------------------------------------
function G_stateGame:revealHerb(v)
  local ruin_name = "witches_herb_" .. v

  if v == 5 then ruin_name = "herb-01" end
  local complain_if_seen = true
  self.speechArea:revealLocation({ruin_name}, complain_if_seen) -- Needs braces because the function expects a table
  G_playSFXRSound("henge_sigil_good")
end

--------------------------------------------------------------------
function G_stateGame:addHengeFeedback()
  if not self.currentWorldData.isHenge then return end

  local player = self.actorManager.player
  local root = self.map:getRootAtWorldXYZeroIndexed(player.position.x, player.position.y)
  local n = playerStats.lastMoveDirection
  local dir_xy = tools.aroundNESW[n]

  local x, y = self.triggerData:findTriggerXYOnLevelWithAction(self.currentWorldName, "warp")
  if x then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "warpOff")
  end

  if root == "warpOff" then
    local next_level_name = henges.getNextTeleportNameFromCurrentTeleportAndDirection(self.currentWorldName, n) -- playerStats.lastOverworldDirection)

    if next_level_name then
      if playerStats.seenLocations[next_level_name] then
        self.particleManager:addParticleEffect("sigil_line", CVector(player.position.x, player.position.y), 90 + 90 * n)
        G_playSFXRSound("henge_sigil_good")
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "warpOn")
        self.tileScreenManager:addGeometricEffect("warp_turning_on", x, y, 5, { DARK_GREY })
        return
      else
        self.particleManager:addParticleEffect("sigil_error",
            CVector(player.position.x + dir_xy[1], player.position.y + dir_xy[2]), 0)
        G_playSFXRSound("teleport_fail")
        return
      end
    end

    G_playSFXRSound("error")
  end
end

------------------------------------
function G_stateGame:getRuins()
  return ruins
end

------------------------------------
function G_stateGame:getTutorials()
  return tutorials
end

------------------------------------
function G_stateGame:animalCrossingSpeech(str, masc, id, forced_pitch)
  if str ~= G_Globals.noCommentResponse then
    animalCrossing.say(str, masc, id, forced_pitch)
  end
end

------------------------------------
-- Show some kind of feedback for when an overflow monster
-- is introduced to the dungeon
function G_stateGame:overflowMonsterSummoningFeedbackAtXY(x, y)
  local vec = self.actorManager.player.position - CVector(x, y)
  local deadzone = 20
  local mag = math.max(1, 20 - (vec:magnitude() - deadzone))
  self:addText("You sense a {col1}new presence{white} in the dungeon.")
  G_startScreenShakeTimeAndPower(0.5, mag)
  G_playSFXRSound("huge_creature_moves", 0.2)
end

------------------------------------
function G_stateGame:getWorldDataWithName(name)
  return worldData.getWorldDataWithName(name)
end

------------------------------------------------------
-- A simple method of getting the distance between the major cities
function G_stateGame:updatePlayerAreaName(force)
  if not self.currentWorldData.isOverworld then return end -- Don't try to get a music 'region' if we're not outside

  local pos = self.actorManager.player.position
  -- calculate which region we are in

  local MAX_DISTANCE_OF_REGION = G_Globals.regionMusicRadius -- What is the radius of each circle around major towns etc
  local nearest_locale = nil
  local closest = 9999999
  for _, v in ipairs(worldData.data) do
    if (v.isTown or v.dummy) and v.name ~= "Barrow-Linn-Ferry" then
      local entrances = self.triggerData:getAllTriggersOnLevelWithActionName(gOverworldName, v.name)
      if #entrances == 1 then
        local d = tools.getDistance(pos.x, pos.y, entrances[1].x, entrances[1].y)
        if d <= MAX_DISTANCE_OF_REGION and d < closest then
          closest = d
          nearest_locale = v
        end
      end
    end
  end

  if not nearest_locale then
    if  G_nearestMajorLocationForMusic ~= "Overworld" then
      G_nearestMajorLocationForMusic = "Overworld"
      if self.actorManager.player.isSailing then
        self:addText("Sailing {col2}The Great Calderan Sea{white}.")
      else
        self:addText("Wandering {col2}The Calderan Wilderness{white}.")
      end
      self:playMusicIfPossible()
    end
    return
  end

  if force or (nearest_locale and nearest_locale.name ~= G_nearestMajorLocationForMusic) then
    G_nearestMajorLocationForMusic = nearest_locale.name
    if nearest_locale.overworldRegionName then
      self:addText("Entering {col2}" .. nearest_locale.overworldRegionName .. "{white}.")
      self:playMusicIfPossible()
    end
  end
end

------------------------------------
function G_stateGame:createDungeonKillFile(default)
  if default == nil then default = true end
  self.killAllDungeons = {}
  for _, v in ipairs(worldData.data) do
    if not v.isTest and v.dungeonType and (v.dungeonType ~= "fixed" or v.isArena) then
      local n = self:getDungeonRootNameFromFilename(v.name)
      if n then
        self.killAllDungeons[n] = default
      end
    end
  end

  fs.write(G_DungeonKillFilename, serialize(self.killAllDungeons))
  return self.killAllDungeons
end

---------------------------------------------------------
-- Collects brazier sets into properties with the name
-- allBraziersLit1, allBraziersLit2, etc for use as spell components
function G_stateGame:collectAllLitBrazierFlagsAndSetProperties()
  for i = 1, G_Globals.maxBrazierSets do
    self.speechArea:setProperty("allBraziersLit" .. i, nil)
  end

  local braziers = self.triggerData:getAllTriggersOnLevelWithActionName(self.currentWorldName, "brazier")
  local counts = {}
  local lit = {}
  for _, v in ipairs(braziers) do
    local id = v.data
    local root = self.map:getRootAtWorldXYZeroIndexed(v.x, v.y)
    if counts[id] == nil then counts[id] = 1 else counts[id] = counts[id] + 1 end

    if root == "floorBrazierOn" or root == "altar" then
      if lit[id] == nil then lit[id] = 1 else lit[id] = lit[id] + 1 end
    end
  end

  for k, v in pairs(counts) do
    if counts[k] == lit[k] then
      self.speechArea:setProperty("allBraziersLit" .. k, true)
    end
  end
end

---------------------------------------------------------
function G_stateGame:spellSetWindDirection(d)
  self.weather:forceWindDirection(d)
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  return true
end

---------------------------------------------------------
function G_stateGame:spellRaiseAllDead()
  self.actorManager:raiseAllDeadWithinRadius(5)
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  return true
end

---------------------------------------------------------
function G_stateGame:spellMutate()
  local choices = {"hedgehog", "goose", "doe", "buck", "badger", "cat", "dog", "horse", "cow", "sheep"}

  local new_list = {}
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if v:getIsVisibleToPlayer() and not v.isDead and not v.isCorpse and v.fallingTime == 0 and not v.isAway and not v.isPlayer then
      local new_thing = {x = v.position.x, y = v.position.y, carrying = v.carryingObject, boss = (v.isBoss or v.actorData.isBoss)}
      v.carryingObject = nil -- Remove this before it can be dropped
      v:kill()
      new_list[#new_list+1] = new_thing
    end
  end

  if #new_list > 0 then
    for _, v in ipairs(new_list) do
      local actor = self.actorManager:addActor(tools.getRandomMemberUsingNormalRandom(choices), v.x, v.y)
      if actor then
        actor.isBoss = (v.boss or actor.actorData.isBoss)
        actor.carryingObject = v.carrying
      end
    end

    self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
    return true
  end

  return false
end

---------------------------------------------------------
function G_stateGame:spellLavaToWater()
  if self:isWorldOutside() then return false end
  self.map:changeAllTilesOfOneTypeToAnother("lava", "sea")
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)

  return true
end

---------------------------------------------------------
function G_stateGame:spellWaterToLava()
  if self:isWorldOutside() then return false end
  self.map:changeAllTilesOfOneTypeToAnother("sea", "lava")
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)

  return true
end

---------------------------------------------------------
function G_stateGame:spellWallsToWater()
  if self:isWorldOutside() then return false end
  self.map:changeAllWallsTo("sea")
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)

  return true
end

---------------------------------------------------------
function G_stateGame:spellWallsToLava()
  if self:isWorldOutside() then return false end
  self.map:changeAllWallsTo("lava")
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)

  return true
end

---------------------------------------------------------
function G_stateGame:spellStatusAll(status)
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if not v.isDead and not v.isAway then
      v:alterStatusEffectFractionAndReturnIfAffected(status, 999, true)
    end
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)

  return true
end

---------------------------------------------------------
function G_stateGame:dressActorAsPlayer(actor)
  if actor == nil then return false end
  local player = self.actorManager.player

  local dolls = {}
  do
    dolls["weapon"] = "NA"
    actor.meleeWeaponType = nil
    local wd = player:getMeleeWeaponData()
    if wd then
      local name = wd.objectType
      local id = actor:addObjectToInventory(name)
      assert(id, "ID for weapon is nil: " .. name)
      actor:equip(id)
      dolls["weapon"] = wd.dollSprite
    end
  end

  do
    dolls["ranged"] = "NA"
    actor.rangedWeaponType = nil
    local wd = player:getRangedWeaponData()
    if wd then
      local name = wd.objectType
      local id = actor:addObjectToInventory(name)
      assert(id, "ID for ranged is nil: " .. name)
      actor:equip(id)
      dolls["ranged"] = wd.dollSprite
    end
  end

  do
    dolls["shield"] = "NA"

    local wd = player:getShieldData()
    actor.shieldType = nil
    if wd then
      local name = wd.objectType
      local id = actor:addObjectToInventory(name)
      assert(id, "ID for shield is nil: " .. name)
      actor:equip(id)
      dolls["shield"] = wd.dollSprite
    end
  end

  local size = "_medium"
  do
    dolls["body"] = "body_male" .. size
  end

  do dolls["head"] = "head_male_bald" end

  do
    dolls["hat"] = "NA"
    local wd = player:getHelmetData()
    if wd then dolls["hat"] = wd.dollSprite end
  end

  do
    dolls["legs"] = "NA"
    local wd = player:getLegData()
    if wd then
      dolls["legs"] = wd.dollSprite .. size
    else
      dolls["legs"] = "legs_bare" .. size
    end
  end

  do
    dolls["top"] = "NA"
    local wd = player:getTopData()
    if wd then dolls["top"] = wd.dollSprite .. size end
  end

  do
    dolls["cloak"] = "NA"
    local wd = player:getCloakData()
    if wd then dolls["cloak"] = wd.dollSprite .. size end
  end

  actor.humanSprites = {}

  actor.gender = "male"
  actor.flipHorizontalForMovement = true -- Allow all humanoids to flip direction
  actor.humanSprites.size            = "medium"
  actor.humanSprites.weaponYOffset   = dollData.yOffsets.weapon[actor.humanSprites.size]
  actor.humanSprites.shieldYOffset   = dollData.yOffsets.shield[actor.humanSprites.size]
  actor.humanSprites.hatYOffset      = dollData.yOffsets.hat[actor.humanSprites.size]
  actor.uniqueName = nil
  actor.villageName = nil

  actor.faction = "enemy"
  actor.target = player

  actor.health = player.maxHealth
  actor.maxHealth = player.maxHealth

  for k, v in pairs(dolls) do
    if v == "NA" then
      actor.humanSprites[k] = nil
    else
      actor.humanSprites[k] = v
    end
  end
  return actor
end
---------------------------------------------------------
function G_stateGame:createDoppelgangerAtXY(x, y)
  local actor = self.actorManager:addActor("doppelganger", x, y)

  return self:dressActorAsPlayer(actor)
end

---------------------------------------------------------
function G_stateGame:spellMirror()
  local x, y = self.actorManager:findNearbyWorldXYWithinMovementPossibilityForCreatureWithName("doppelganger", self.actorManager.player.position.x, self.actorManager.player.position.y, self.actorManager.player.position.x, self.actorManager.player.position.y)

  if x and y then
    local actor = self:createDoppelgangerAtXY(x, y)

    if actor then
      actor:setFollowPlayer(true)
      actor.faction = "player"
      self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
      return true
    end
  end
  return false
end

---------------------------------------------------------
function G_stateGame:spellDestruction()
  local pos = self.actorManager.player.position

  local MAX_DESTRUCTION_DISTANCE = 5

  local size = MAX_DESTRUCTION_DISTANCE
  local min_x = self.currentWorldData.minX
  local min_y = self.currentWorldData.minY
  local max_x = self.currentWorldData.maxX
  local max_y = self.currentWorldData.maxY

  local burn = false
  for y = -size, size do
    for x = -size, size do
      local x2 = pos.x + x
      local y2 = pos.y + y
      if x2 > min_x and x2 < max_x-1 and y2 > min_y and y2 < max_y-1 then
        local explode = self:breakCellAtWorldXY(x2, y2, self.actorManager.player)
        local cell_data = self.map:getCellDataAtWorldXYZeroIndexed(x2, y2)
        burn = not CCellData.isFloor[cell_data.name] and not CCellData.isRootIndestructible[cell_data.name] and (self.map:isFlammableXYZeroIndexed(x2, y2) or self.map:isIgnitableXYZeroIndexed(x2, y2))

        if burn then
          self:explodeTile(x2, y2, "flame", 1, self.actorManager.player.ID, 0)
          local p1 = self.particleManager:addParticleEffect("bloodstone_explode", CVector(x2, y2), 0, nil, "bloodstone_shard")
          p1.damageAction = "rangedDamage"
          p1.damageActionStopOnceHitActor = true
          p1.weaponData   = tools.deepcopy(self:getObjectDataWithObjectType("bloodstone_shard"))
        end
      end
    end
  end

  if burn then
    G_playSFXRSound("bloodstone_explode", 1)
    G_startScreenShakeTimeAndPower(0.5, 20 * 1)
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  return true
end

---------------------------------------------------------
function G_stateGame:spellAmber()
  local r = 10
  local pos = self.actorManager.player.position
  for y = pos.y - r, pos.y + r do
    for x = pos.x - r, pos.x + r do
      self.map:addAmberToWorldXY(x, y)
    end
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)

  return true
end
----------------------------------------------
function G_stateGame:spellBounty()
  local items = {"deer_meat", "bread", "jerky"}
  local item = tools.getRandomArrayEntryUsingToolRandom(items)
  local x, y = self.actorManager.player:findUnoccupiedNearbySafeTileXY()
  local _ = self.triggerData:addToLevel(self.currentWorldName, x, y, 0, "object", item)
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  return true
end

----------------------------------------------
function G_stateGame:spellGifting()
  local items = {"potion_poison", "potion_heal", "potion_heal_major"}
  local item = tools.getRandomArrayEntryUsingToolRandom(items)
  local x, y = self.actorManager.player:findUnoccupiedNearbySafeTileXY()
  local _ = self.triggerData:addToLevel(self.currentWorldName, x, y, 0, "object", item)
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  return true
end


----------------------------------------------
function G_stateGame:spellFear()
  self.actorManager.player.powers["scary"] = G_Globals.baseScaryTime
  G_playSFXRSound("scream")
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  return true
end

----------------------------------------------
function G_stateGame:spellTorpor()
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if v:isActive() and self.actorManager.player:canSeeActor(v) then
      self.actorManager:getActionClass().drawParticleTrail(self.actorManager.player.position, CVector(v.position.x, v.position.y), "red_line")
      v:alterStatusEffectFractionAndReturnIfAffected("torpor", 1)
    end
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  G_playSFXRSound("potion_success")
  return true
end

----------------------------------------------
function G_stateGame:spellBlinding()
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if v:isActive() and self.actorManager.player:canSeeActor(v) then
      self.actorManager:getActionClass().drawParticleTrail(self.actorManager.player.position, CVector(v.position.x, v.position.y), "red_line")
      v:alterStatusEffectFractionAndReturnIfAffected("blind", 1)
    end
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  G_playSFXRSound("potion_success")
  return true
end

----------------------------------------------
function G_stateGame:spellNegation()
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if v:isActive() and self.actorManager.player:canSeeActor(v) then
      self.actorManager:getActionClass().drawParticleTrail(self.actorManager.player.position, CVector(v.position.x, v.position.y), "red_line")
      v:alterStatusEffectFractionAndReturnIfAffected("negation", 1)
    end
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  G_playSFXRSound("potion_success")
  return true
end

----------------------------------------------
function G_stateGame:spellEnflame()
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if v:isActive() and self.actorManager.player:canSeeActor(v) then
      self.actorManager:getActionClass().drawParticleTrail(self.actorManager.player.position, CVector(v.position.x, v.position.y), "red_line")
      v:alterStatusEffectFractionAndReturnIfAffected("flame", 1)
    end
  end
  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  G_playSFXRSound("potion_success")
  return true
end

----------------------------------------------
function G_stateGame:spellAvian()
  local chickens = {}
  for _, v in ipairs(self.actorManager.actorArray) do -- Spell effect on ALL actors
    if v.actorType == "chicken" and not v.isCorpse and not v.isDead then
      chickens[#chickens + 1] = v
    end
  end

  chickens = tools.getRandomisedArrayUsingToolRandom(chickens)

  local creature_list = {"chicken"}
  local count = 3 -- tools.random(3)+1

  -- Kill off existing chickens
  local number_to_remove = count
  for _, v in ipairs(chickens) do
    if number_to_remove == 0 then break end
    number_to_remove = number_to_remove - 1
    v:kill()
  end

  -- And make some new ones
  if count > 0 then
    local summon_list = {}
    for i = 1, count do
      summon_list[i] = tools.getRandomArrayEntryUsingToolRandom(creature_list)
    end
    local creatures = self.actorManager.player:summonCreaturesNearActor(summon_list, self.actorManager.player, 1, nil)

    for _, v in ipairs(creatures) do
      v:setFollowPlayer(nil)
      v.charmedByID = nil
    end
  end
  G_playSound("chicken_scroll")
  return true
end

----------------------------------------------
function G_stateGame:spellShake()
  G_startScreenShakeTimeAndPower(5, 50)
  local pos = self.actorManager.player.position
  local size = 4
  local min_x = self.currentWorldData.minX
  local min_y = self.currentWorldData.minY
  local max_x = self.currentWorldData.maxX
  local max_y = self.currentWorldData.maxY

  for y = -size, size do
    for x = -size, size do
      local x2 = pos.x + x
      local y2 = pos.y + y
      if x2 > min_x and x2 < max_x-1 and y2 > min_y and y2 < max_y-1 then
        local creature = self.actorManager:getCreatureAtWorldXY(x2, y2)
        if creature and creature.fallingTime == 0 and not creature.isAway and not creature.isCorpse and not creature.isDead and creature.uniqueName ~= "archon1" then
          local dir_xy = tools.aroundNESW[tools.random(4)]
          if creature.actorData.moveSpeed > 0 then
            creature:forceMoveToward(creature.position.x + dir_xy[1], creature.position.y + dir_xy[2])
          end
          creature.availableTime = 12
        end

        local cell = self.map:getCellXYZeroIndexed(x2, y2)
        local cell_data = CCellData.cellTypeArray[cell.typeIndex]
        -- Damage the environment
        if tools.random() < 0.25 then
          if CCellData.isWall[cell_data.name] or cell_data.name == "treeSingle" or cell_data.name == "deadTreeSingle" then
            -- Bring down walls
            self.map:setCellRootAndNeighboursAtMapXYZeroIndexed(x2, y2, "rockFloor")
            self.particleManager:addParticleEffect("smoke", pos, 0, nil)
            -- And damage creatures
            local creature = self.actorManager:getCreatureAtWorldXY(x2, y2)
            if creature then
              creature:reduceHealthAndDieIfAppropriate(tools.random(50, 100))
            end
          end
        end
      end
    end
  end

  self.tileScreenManager:addGeometricEffect("big_effect", self.actorManager.player.position.x, self.actorManager.player.position.y)
  self.particleManager:addParticleEffect("quake", pos, 0, nil)

  G_playSFXRSound("quake")
  return true
end

---------------------------------------------------------
-- This system abuses the speechArea property dictionary
-- to cause specific 'magical' changes under certain circumstances
---------------------------------------------------------
------------------------------------------------------
function G_stateGame:setupSpells()
  -- We have to set up spells here as we want to access THIS instance of G_gameState
  gSpells =
  {
    -- Spells for giving devotional tears
    -- All values are 'EXCEED THIS VALUE' and *NOT* 'EQUAL THIS VALUE'
    { name = nil,           location = "tear2",  notInOverworld = true, clearOnWorldChange = true, properties = { lampOn = 1 },                                                                                                                                                        func = CActorManager.spellBringBackAllAwayCreatures, data = 8,          object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear3",  notInOverworld = true, clearOnWorldChange = true, properties = { yellString = "ovenoss" },                                                                                                                                            func = CActorManager.spellBringBackAllAwayCreatures, data = 8,          object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear4",  notInOverworld = true, clearOnWorldChange = true, properties = { enemyKill1 = "shimmershee_dagger", enemyKill2 = "shimmershee_dagger", enemyKill3 = "shimmershee_dagger", enemyKill4 = "shimmershee_dagger", enemyKill5 = "shimmershee_dagger"},
                                                                                                                                                                                                                                                                func = CActorManager.spellBringBackAllAwayCreatures, data = nil,        object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear5",  notInOverworld = true, clearOnWorldChange = true, properties = { allBraziersLit1 = true },                                                                                                                                            func = CActorManager.spellBringBackAllAwayCreatures, data = 8,          object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear6",  notInOverworld = true, clearOnWorldChange = true, properties = { moonImage = "moon_0" },                                                                                                                                              func = CActorManager.spellBringBackAllAwayCreatures, data = 8,          object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear7",  notInOverworld = true, clearOnWorldChange = true, properties = { tile1 = "tileGoblet", tile2 = "tileEye", tile3 = "tileGem", tile4 = "tileLeaf", tile5 = "tileHand", tile6 = "tileSnake", tile7 = "tileDagger", tile8 = "tileSkull" },func = CActorManager.spellBringBackAllAwayCreatures, data = nil,        object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear8",  notInOverworld = true, clearOnWorldChange = true, properties = { activeAllyCount = 4 },                                                                                                                                               func = CActorManager.spellBringBackAllAwayCreatures, data = 8,          object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear9",  notInOverworld = true, clearOnWorldChange = true, properties = { enemyKill1 = "albino_beetle", enemyKill2 = "silverwolf", enemyKill3 = "moonbear" },                                                                                  func = CActorManager.spellBringBackAllAwayCreatures, data = nil,        object = G_stateGame.actorManager, sound = "potion_success" },
    { name = nil,           location = "tear10", notInOverworld = true, clearOnWorldChange = true, properties = { isMad = true },                                                                                                                                                      func = CActorManager.spellBringBackAllAwayCreatures, data = 8,          object = G_stateGame.actorManager, sound = "potion_success" },

    -- Spells for altering the wind
    { name = nil,           location = nil,      clearOnWorldChange = true, properties = { yellString = "ferr",           direction8 = 1, direction7 = 2, direction6 = 3, direction5 = 4}, bloodLoss = 0, sin = 0.1, func = G_stateGame.spellSetWindDirection,            data = 3,          object = self,                     sound = "potion_success" },
    { name = nil,           location = nil,      clearOnWorldChange = true, properties = { yellString = "ferr",           direction8 = 2, direction7 = 3, direction6 = 4, direction5 = 1}, bloodLoss = 0, sin = 0.1, func = G_stateGame.spellSetWindDirection,            data = 4,          object = self,                     sound = "potion_success" },
    { name = nil,           location = nil,      clearOnWorldChange = true, properties = { yellString = "ferr",           direction8 = 3, direction7 = 4, direction6 = 1, direction5 = 2}, bloodLoss = 0, sin = 0.1, func = G_stateGame.spellSetWindDirection,            data = 1,          object = self,                     sound = "potion_success" },
    { name = nil,           location = nil,      clearOnWorldChange = true, properties = { yellString = "ferr",           direction8 = 4, direction7 = 1, direction6 = 2, direction5 = 3}, bloodLoss = 0, sin = 0.1, func = G_stateGame.spellSetWindDirection,            data = 2,          object = self,                     sound = "potion_success" },

    -- Spells for doing other things
    { name = "Raise",       location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellRaiseAllDead,                data = nil,        object = self,                     sound = "potion_success" },
    { name = "Mutate",      location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellMutate,                      data = nil,        object = self,                     sound = "potion_success" },
    { name = "Cool",        location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellLavaToWater,                 data = nil,        object = self,                     sound = "potion_success" },
    { name = "Firewater",   location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellWaterToLava,                 data = nil,        object = self,                     sound = "potion_success" },
    { name = "Dampen",      location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellWallsToWater,                data = nil,        object = self,                     sound = "potion_success" },
    { name = "Firewall",    location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellWallsToLava,                 data = nil,        object = self,                     sound = "potion_success" },
    { name = "Destruction", location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellDestruction,                 data = nil,        object = self,                     sound = "potion_success" },
    { name = "Mist",        location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellAmber,                       data = nil,        object = self,                     sound = "potion_success" },
    { name = "Mirror",      location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellMirror,                      data = nil,        object = self,                     sound = "potion_success" },
    { name = "Bounty",      location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellBounty,                      data = nil,        object = self,                     sound = "potion_success" },
    { name = "Gifting",     location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellGifting,                     data = nil,        object = self,                     sound = "potion_success" },
    { name = "Sluggish",    location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellTorpor,                      data = nil,        object = self,                     sound = "potion_success" },
    { name = "Enshroud",    location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellBlinding,                    data = nil,        object = self,                     sound = "potion_success" },
    { name = "Apostasy",    location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellNegation,                    data = nil,        object = self,                     sound = "potion_success" },
    { name = "Kindle",      location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellEnflame,                     data = nil,        object = self,                     sound = "potion_success" },
    { name = "Avian",       location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellAvian,                       data = nil,        object = self,                     sound = "potion_success" },
    { name = "Shake",       location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellShake,                       data = nil,        object = self,                     sound = "potion_success" },
    { name = "Fear",        location = nil,      notInOverworld = true, clearOnWorldChange = true, properties = { yellString = ""},  itemCost = "", bloodLoss = 0, sin = 0.25, func = G_stateGame.spellFear,                        data = nil,        object = self,                     sound = "potion_success" },

  }

  for i, v in ipairs(gSpells) do
    assert(v.func, "Every spell needs a function")
    if v.name then
      v.index = i
    end
  end
end

local gYellParts =
{
  {"Ama", "Ana", "Alu", "Be", "Bo", "Be", "Ce", "Cla", "Da", "Do", "De", "Efa", "Ela", "Ea", "Fa", "Fe", "Fla", "Fu", "Ge", "Go", "Hi", "Ho", "Hu", "Le", "Me", "Mo", "Mu", "Ne", "No", "Ola", "Re", "Ro", "Se", "Sho", "Scri", "So", "Ta", "Thu", "Vo", "Ve", "Yo", "Yu"},
  {"ba", "be", "bi", "bo", "bu", "cha", "che", "cki", "cko", "cku", "da", "de", "di", "do", "du", "fe", "fi", "fo", "fu", "ge", "ge", "gi", "go", "gu", "ha", "he", "hi", "ho", "hu", "la", "le", "li", "lo", "lu", "ma", "me", "mi", "mo", "mu", "na", "ne", "ni", "ssa", "ss", "tha"}
}

local gSpellItemCosts  = {"rosetta", "potion_heal", "potion_heal_major", "potion_oil", "potion_cureall", "emp", "scrying_stone", "warpstone", "silverwolf_hide", "deer_meat", "broken_minor_construct", "minor_construct"}
------------------------------------------------------
function G_stateGame:getNamedSpellArray()
  local valid_spells = {}
  for _, v in ipairs(gSpells) do
    if v.name then
      valid_spells[#valid_spells + 1] = v
    end
  end
  return valid_spells
end

------------------------------------------------------
function G_stateGame:getRandomisedItemCostForSpell(spell, seed)
  local randomised_array = tools.getRandomisedArrayUsingNormalRandom(gSpellItemCosts)
  return randomised_array[1 + (spell.index % #gSpellItemCosts)]
end

--------------------------------------------------
function G_stateGame:createAllRandomisedSpellsUsingSeed(seed)
  LogInfo("Spell Seed:" .. seed)
  love.math.setRandomSeed(seed * 17 + 7)

  -- Create an array of Yell Pairs
  local yell_pairs = {}
  for _, v in ipairs(gYellParts[1]) do
    for _, w in ipairs(gYellParts[2]) do
      yell_pairs[#yell_pairs+1] = {v, w}
    end
  end
  yell_pairs = tools.getRandomisedArrayUsingNormalRandom(yell_pairs)

  -- The format for Spell Notes is: gStrings.spell["spell_1"]           = {"", "Book", "A curious spell"}
  local note_number = 0
  local valid_spells  = self:getNamedSpellArray()
  local MAX_SPELL_PARTS = 3
  local SPELL_PART_SYLLABLE_1 = 1
  local SPELL_PART_SYLLABLE_2 = 2
  local SPELL_PART_OBJECT     = 3

  local syllable = {"first", "second"}

  for _, spell in ipairs(valid_spells) do
    local yell_parts = {}

    for part = 1, MAX_SPELL_PARTS do
      if part == SPELL_PART_OBJECT and gSpells[spell.index].itemCost then
        local item = self:getRandomisedItemCostForSpell(spell)
        if item ~= "nothing" then
          local object_data = self:getObjectDataWithObjectType(item)
          assert(object_data, "No object data for item: " .. item)
          G_Strings.spell["spell" .. note_number] = {"The cost is 1x " .. object_data.name, "Spell", spell.name}
          note_number = note_number + 1
          gSpells[spell.index].itemCost = item
        end
      elseif part == SPELL_PART_SYLLABLE_1 or part == SPELL_PART_SYLLABLE_2 then -- Go through both syllables of the spell
        yell_parts[part] = yell_pairs[1 + (spell.index % #yell_pairs)][part] -- 'part' at this point is 1 or 2
        G_Strings.spell["spell" .. note_number] = {"The " .. syllable[part] .. " syllable is '" .. yell_parts[part] .. "'.", "Spell", spell.name}
        note_number = note_number + 1
      end
    end

    local incantation = table.concat(yell_parts)
    gSpells[spell.index].properties["yellString"] = incantation

    LogInfo(spell.name .. " = Yell: " .. gSpells[spell.index].properties["yellString"] .. ", Object: " .. (gSpells[spell.index].itemCost or ""))
  end

  assert(tools.getLengthOfTable(G_Strings.spell) == (#valid_spells * MAX_SPELL_PARTS), "Spell parts and potential scroll count do not match")
end
------------------------------------------------------
function G_stateGame:clearSpellProperties()
  for _, v in ipairs(gSpells) do
    if v.clearOnWorldChange then
      for key, _ in pairs(v.properties) do
        self.speechArea:clearProperty(key)
      end
    end
  end
end

------------------------------------------------------
-- Check for specific properties, and then perform actions based on these, e.g. G_stateGame:bringBackAllAwayCreatures
function G_stateGame:processPropertySpells()
  local player = self.actorManager.player
  self:collectAllLitBrazierFlagsAndSetProperties()
  self:fixPropertiesCreatedByInventory()
  local is_overworld = self:isWorldOutside()

  for _, v in ipairs(gSpells) do -- Go through all the spells and look for which properties they want
    local count = 0

    for key, property_val in pairs(v.properties) do
      local pv        = tonumber(property_val)
      local spell_val = self.speechArea.properties[key] -- The value the spell is looking for
      local sv        = tonumber(spell_val)             -- Get the numeric value of the actual property
      local sstr      = tostring(spell_val):lower()
      local pstr      = tostring(property_val):lower()

      if property_val == true and spell_val == true then
        count = count + 1
      elseif pv and sv and sv >= pv then
        count = count + 1
      elseif sstr and pstr and sstr == pstr then
        count = count + 1
      end
    end

    if count == tools.getLengthOfTable(v.properties) then
      if v.notInOverworld and is_overworld then

      elseif  (not v.location or self.currentWorldName == v.location) and
              (not v.itemCost or (self.speechArea.properties[v.itemCost] and self.speechArea.properties[v.itemCost] > 0)) then
        local success = v.func(v.object, v.data)
        if success then
          self:startWhiteFlash()
          G_playSFXRSound(v.sound)
          self.speechArea.properties["yellString"] = nil

          if v.bloodLoss then
            player:reduceHealthAndDieIfAppropriate(player.maxHealth * v.bloodLoss, nil, true)
            G_playSFXRSound("bloodloss", 1)
            self.particleManager:addParticleEffect("gash_blood", player.position, 0, nil)
          end

          -- Earn the ire of ALL gods with spell casting
          if v.sin and not self.speechArea.properties["killedGods"] then
            for _, god in ipairs(G_Globals.skillFactions) do
              self:alterSin(god, v.sin)
            end
          end
          -- Remove the material component from the player's pack
          -- and tell them it happened in both rising text and also the main text box
          if v.itemCost then
            local item = self.actorManager.player:getInventoryItemWithObjectType(v.itemCost)
            if item then
              self:addRisingTextToActorWithID(self.actorManager.player.ID, "1x " .. item.name .. " vanishes!", colourList[YELLOW])
              self:addText("1x {col1}" .. item.name .. "{white} vanishes from your pack!")
              self.inventoryPanel:reduceInventoryItemWithID(item.ID)
              self:increasePlayerFunStat("spellsCast", 1)
            end
          end
        end
      end
    end
  end
end
-------------------------------------------------------------------------
function G_stateGame:getGameTurn()
  return gGameTurn
end

-------------------------------------------------------------------------
function G_stateGame:showLeavePrompt()
  self:addText("All clear: no enemies remain.")

  local str = "Press {col1}Enter/E"
  if G_JoystickOn then
    str = "Press {col1}" .. G_JoystickToGlyph("Enter/E")
  elseif G_MouseHandler.mouseOn then
    str = "Click yourself with {col1}" .. G_JoystickToGlyph("LMB")
  end

  self:addText(str .. "{white} to leave.")
end

------------------------------------------------------------------------------------------------
function G_stateGame:fixShipOwnership()
  --local hull_patch_now_owned      = self.speechArea.properties["hull_patch"]      and tonumber(self.speechArea.properties["hull_patch"]) > 0
  local ship_title_now_owned      = self.speechArea.properties["ship_title"]      and tonumber(self.speechArea.properties["ship_title"]) > 0
  local fake_ship_title_now_owned = self.speechArea.properties["fake_ship_title"] and tonumber(self.speechArea.properties["fake_ship_title"]) > 0
  local ship_title_was_owned      = self.speechArea.properties["ship_title"]      and tonumber(self.speechArea.properties["ship_title"]) == 0
  local fake_ship_title_was_owned = self.speechArea.properties["fake_ship_title"] and tonumber(self.speechArea.properties["fake_ship_title"]) == 0

  -- Fixup ship ownership
  local ship = self.actorManager:getNearestPlayerShip() -- Only works on Overworld
  if (not ship and (ship_title_now_owned or fake_ship_title_now_owned))
  or (ship and (ship_title_was_owned or fake_ship_title_was_owned)) then
    playerStats.shipOwned = true
  end
end

------------------------------------------------------------------------------------------------
function G_stateGame:playerOwnsShip()
  return playerStats.shipOwned
end

------------------------------------------------------------------------------------------------
function G_stateGame:isPlayerShipBeingBoarded()
  local ship = self.actorManager:getNearestPlayerShip() -- Only works on Overworld
  if ship and ship.isBeingBoarded then return nil end
end

------------------------------------------------------------------------------------------------
function G_stateGame:getNearestJetty()
  local summon_position = nil
  local position = self.actorManager.player.position

  for _, dir_xy in ipairs(tools.aroundNESW) do
    local nx = position.x + dir_xy[1]
    local ny = position.y + dir_xy[2] -- nx and ny now have four look around positions
    local root = self.map:getRootAtWorldXYZeroIndexed(nx, ny)
    if CCellData.isJetty[root] and not self.actorManager:getCreatureAtWorldXY(nx, ny) then
      summon_position = {x = nx, y = ny}
      break
    end
  end
  return summon_position
end

------------------------------------------------------------------------------------------------
-- Look around the player for the sea tile surrounded by the most sea tiles
function G_stateGame:getCallShipPosition()
  if self.actorManager.player.isSailing
  or not self:isWorldOutside()
  or not self:playerOwnsShip() then return nil end

  if self:isPlayerShipBeingBoarded() then return end



--[[  local r,g,b,a = self.isShoreImageData:getPixel(x, y)
  if r > 0 then
    for _, dir_xy in ipairs(tools.aroundNESW) do
      local nx = position.x + dir_xy[1]
      local ny = position.y + dir_xy[2] -- nx and ny now have four look around positions
      if self.map:getRootAtWorldXYZeroIndexed(nx, ny) == "sea" and self.actorManager:getCreatureAtWorldXY(nx, ny) == nil then
        summon_position = {x = nx, y = ny}
        break
      end
    end
  end]]

  return self:getNearestJetty()
end
---------------------------------------------------------------------------------
---@param x number
---@param y number
function G_stateGame:callShipToXY(x, y)
  local ship = self.actorManager:getNearestPlayerShip() -- Only works on Overworld

  if ship then
    self:removeShipPosition(ship.position.x, ship.position.y)
    ship:forceToXY(x, y)
    ship.isLit            = false
    ship.isOnVisibleTile  = false
    ship.fade = 0
    ship.isBeingBoarded = false
  else
    ship = self.actorManager:addActor("ship_player", x, y, nil, nil)
    ship.isLit            = false
    ship.isOnVisibleTile  = false
    ship.fade = 0
  end
  G_playSound("horn")
  self:setLastShipPosition(x, y)
  self:addText("Your ship is summoned.")
end
---------------------------------------------------------------------------------
function G_stateGame:getPlayerHelpedInBattle()
  return self.helpedInBattle
end
---------------------------------------------------------------------------------
function G_stateGame:setPlayerHelpedInBattle(b)
  self.helpedInBattle = b
end

---------------------------------------------------------------------------------
function G_stateGame:hasLetGoOfMovementSinceMoving()
  if self.timeSinceLastMove > G_Globals.ticksConsideredLettingGoOfMovement then
    return true
  end

  return false
end

---------------------------------------------------------------------------------
-- If items are Unique then they are pushed first
-- Once unique items have been collected and are exhausted, anything with probability 0 is pushed
-- Once probability 0 items have been collected, they are done
function G_stateGame:alterWeightedPrizeSetBasedOnSuccessfulDungeonRuns(dungeon_name, weighted_prize_set)
  assert(dungeon_name, "Dungeon rewards need to be linked to a dungeon")
  if weighted_prize_set == nil then return end
  -- If a VITAL item (like the Tooth of Sleathen) is supposed to be in this dungeon, and it HAS NOT BEEN FOUND, then just send back that item, by itself
  -- This is more of a fix-up than anything else
  local unfound_critical_prize_array = {}
  for k, _ in pairs(weighted_prize_set) do
    local data = self:getObjectDataWithObjectType(k)
    if data and data.isCritical and data.isUnique then
      local had_item = playerStats.uniqueItemsCollected and playerStats.uniqueItemsCollected[k] -- This only checks for TRIGGERS picked up
      if not had_item then
        if self.speechPanel and not self.speechPanel.properties[k] then -- Check if you ever had one of these, and if NOT, add the item to the list
          unfound_critical_prize_array[#unfound_critical_prize_array + 1] = k
        end
      end
    end
  end

  if #unfound_critical_prize_array > 0 then
    table.sort(unfound_critical_prize_array)
    local key = tools.getRandomArrayEntryUsingToolRandom(unfound_critical_prize_array)
    local dict = {}
    dict[key] = 1
    return dict -- Send back a prize table with only one entry
  end

  ---------------------------------------------------------------------------------------
  -- Alter the prize set based on items being unique (where their probability weight in the prize set is zero)
  local root_name       = self:getDungeonRootNameFromFilename(dungeon_name)
  local successful_runs = self:getSuccessfulRunCountForDungeonWithRootName(root_name) or 0
  local prize_set = tools.deepcopy(weighted_prize_set) -- We're going to mess with this!

  if successful_runs == 0 then -- REMOVE THIS LINE IF YOU WANT MULTIPLE UNIQUE ITEMS TO BE EXHAUSTED BEFORE FATESTONES ARE GIVEN
    local unfound_unique_prizes = {}
    for k, _ in pairs(prize_set) do
      if k ~= "nothing" and self:getObjectDataWithObjectType(k).isUnique and not self:hasUniqueObjectWithNameBeenFound(k) then -- this is code for 'a sure thing... if it's not been found
        unfound_unique_prizes[#unfound_unique_prizes + 1] = k
      end
    end

    if #unfound_unique_prizes > 0 then
      table.sort(unfound_unique_prizes)
      local key = tools.getRandomArrayEntryUsingToolRandom(unfound_unique_prizes)
      local dict = {}
      dict[key] = 1
      return dict
    end
  end
  ---------------------------------------------------------------------------------------
  if successful_runs > 0 then
    -- Remove ALL 'probability zero items' as one has been found
    for k, v in pairs(prize_set) do
      if k ~= "nothing" and (v == 0 or self:getObjectDataWithObjectType(k).isUnique) then-- this is code for 'a sure thing... if it's not been found
        prize_set[k] = nil -- Remove the prize, as it's already been found
      end
    end
  else -- First time here! Force a nice prize
    local guaranteed_prizes = {}
    for k, v in pairs(prize_set) do
      if v == 0 and not self:hasUniqueObjectWithNameBeenFound(k) then
        guaranteed_prizes[#guaranteed_prizes + 1] = k
      end
    end

    if #guaranteed_prizes > 0 then
      table.sort(guaranteed_prizes)
      local key = tools.getRandomArrayEntryUsingToolRandom(guaranteed_prizes)
      local dict = {}
      dict[key] = 1
      return dict
    end
  end

  ---------------------------------------------------------------------------------------
  if  tools.getLengthOfTable(prize_set) == 0 then
    return {["reset_stone"] = 1}
  end

  return prize_set
end

---------------------------------------------------------------------------------
function G_stateGame:getEventType(event)
  local index     = event.eventRandomNumber or 9999 -- Done so we can detect if you're gonna get a cursed event

  -- See if we should overwrite this event with a Doppelganger
  if not self:hasKilledGods() then
    local sin_frac  = self:getNumberOfCurses() / #G_Globals.skillFactions -- 0->1
    local r         = tools.getRandomFloatWithIndex(index)
    if r <= sin_frac then
      return WORLD_EVENT_TYPES.eventCurseRetribution
    end
  end

  return event.eventType
end

---------------------------------------------------------------------------------
-- Create a World Event scene
---------------------------------------------------------------------------------
function G_stateGame:createWorldEventScene(event)
  local t = self:getEventType(event)

  love.math.setRandomSeed(event.uniqueID)

  local location_dict = self.map:getNonIllegalSpawnLocationsLinkedTo(self.actorManager.player.position.x, self.actorManager.player.position.y, 6)

  local monster_group = nil
  local trader = nil
  local new_actors = {}
  local used = {}

  local data = self.worldEventManager.getWorldEventDataForEventType(t)
  ---------------------------------------------------------------
  -- Is there a trader in this scenario?
  local y_offset = -3 -- Shift the focus up just a little

  if data.trader then
    local location_array = self.map:convertXYDictionaryToArrayOfLocationsSortedByDistanceToXY(location_dict, self.actorManager.player.position.x, self.actorManager.player.position.y + y_offset)
    local viable_locations = {}
    for _, v in ipairs(location_array) do
      if v.x ~= self.actorManager.player.position.x or v.y ~= self.actorManager.player.position.y then
        if v.dist > 2 and v.dist < 7 then
          viable_locations[#viable_locations + 1] = v
        end
      end
    end

    viable_locations = tools.getRandomisedArrayUsingNormalRandom(viable_locations)

    local xy = viable_locations[#viable_locations]    -- Get the end one and...
    table.remove(viable_locations, #viable_locations) -- ...remove the end one
    trader = self.actorManager:addActor("trader", xy.x, xy.y)
    used[xy.x .. ":" .. xy.y] = true
    if trader then
      new_actors[#new_actors + 1] = trader
      trader:forceToTraderZoomedWithRandomiser("trader" .. event.uniqueID)
      trader:forceTarget(self.actorManager.player)
    end
  end
  ---------------------------------------------------------------
  -- Cluster the remaining positions around either a trader or the player
  local focal_position_x = self.actorManager.player.position.x
  local focal_position_y = self.actorManager.player.position.y
  if trader then
    focal_position_x = trader.position.x
    focal_position_y = trader.position.y
  end

  -- Find trader-centric positions to place elements in
  local location_array = self.map:convertXYDictionaryToArrayOfLocationsSortedByDistanceToXY(location_dict, focal_position_x, focal_position_y)
  local viable_locations = {}
  for _, v in ipairs(location_array) do
    if (v.x ~= self.actorManager.player.position.x or v.y ~= self.actorManager.player.position.y)
    and (not trader or (v.x ~= trader.position.x or v.y ~= trader.position.y))
    and v.dist > 1 and v.dist < 5 and not used[v.x .. ":" .. v.y] then
      viable_locations[#viable_locations + 1] = v
    end
  end
  viable_locations = tools.getRandomisedArrayUsingNormalRandom(viable_locations)

  --------------------------------------------
  -- Are there guards in this scenario?
  if data.guards and #viable_locations > 0 then
    for _ = 1, love.math.random(2) + 1 do
      local xy = viable_locations[#viable_locations] -- Get the last one
      if not used[xy.x .. ":" .. xy.y] then
        local monster_type = "guard"
        local guard = self.actorManager:addActor(monster_type, xy.x, xy.y)

        if guard then
          new_actors[#new_actors + 1] = guard
          used[xy.x .. ":" .. xy.y] = true
          table.remove(viable_locations, #viable_locations) -- Remove the end one
          if #viable_locations == 0 then goto skip_guards end
        end
      end
    end
  end
  ::skip_guards::

  --------------------------------------------
  -- Are there enemies in this scenario?
  if not data.monsterGroup and not data.localMonsters then goto skip_monsters end

  --------------------------------------------
  if data.monsterGroup then monster_group = data.monsterGroup
  elseif event.monsterGroup then monster_group = event.monsterGroup end

  if not monster_group then monster_group = self:getNearestWanderingMonsterGroup() end -- Should never happen, except on old saves

  if monster_group and #viable_locations > 0 then
    local array = self.actorManager:getMonsterArrayFromGroupWithName(monster_group)
    local quit = false
    local MAX_EVENT_SPAWN = math.min(#array * 2, math.floor(#viable_locations * 0.75)) -- Don't allow event monsters to take up ALL slots
    array = tools.padArrayWithSelf(array, MAX_EVENT_SPAWN) -- Make sure the spawn list is big enough

    if not array then goto skip_monsters end

    local index = #viable_locations -- Get the end one's index

    for _, monster_type in ipairs(array) do -- WE WANT MORE THAN A SINGLE MONSTER GROUP HERE!
      if index == 0 then goto skip_monsters end

      index = math.min(index, #viable_locations)

      local xy = viable_locations[index]

      -- Look for a viable location ABOVE the player, so the player is not overwhelmed
      while xy.y > self.actorManager.player.position.y do
        index = index - 1
        if index == 0 then goto skip_monsters end
        xy = viable_locations[index]
      end

      if not used[xy.x .. ":" .. xy.y] then
        used[xy.x .. ":" .. xy.y] = true
        table.remove(viable_locations, index) -- Remove the index which was set to the last member

        if monster_type == "doppelganger" then
          local doppelganger = self:createDoppelgangerAtXY(xy.x, xy.y)
          if doppelganger then
            new_actors[#new_actors + 1] = doppelganger
            quit = true
          end
        else
          local actor = self.actorManager:addActor(monster_type, xy.x, xy.y)
          if actor then
            new_actors[#new_actors + 1] = actor
            if trader then
              actor:forceTarget(trader)
            else
              actor:forceTarget( self.actorManager.player)
            end
          end
        end
        if #viable_locations == 0 then goto skip_monsters end
      end

      if quit then break end
    end
  end

  ::skip_monsters::
  --------------------------------------------
  -- Add a whole collection of monsters that have been killed
  local corpse_party = nil
  if data.localCorpseParty then corpse_party = self:getNearestWanderingMonsterGroup() end
  if data.corpseParty then
    if type(data.corpseParty) == "string" then corpse_party = data.corpseParty end
    if type(data.corpseParty) == "table" and #data.corpseParty > 0 then corpse_party = tools.getRandomArrayEntryUsingToolRandom(data.corpseParty) end
  end

  if corpse_party and #viable_locations > 0 then
    local array = self.actorManager:getMonsterArrayFromGroupWithName(corpse_party)
    local MAX_EVENT_SPAWN = #array * 2
    array = tools.padArrayWithSelf(array, MAX_EVENT_SPAWN) -- Make sure the spawn list is big enough

    if not array then goto skip_corpse_party end

    for _, monster_type in ipairs(array) do
      local xy = viable_locations[#viable_locations] -- Get the end one
      if not used[xy.x .. ":" .. xy.y] then
        local corpse = self.actorManager:createCorpseOfTypeAtWorldXY(monster_type, xy.x, xy.y)
        self.worldEventManager.forceDropAllStuff(corpse, nil)

        used[xy.x .. ":" .. xy.y] = true
        table.remove(viable_locations, #viable_locations) -- Remove the end one
        if #viable_locations == 0 then goto skip_corpse_party end
      end
    end
  end
  ::skip_corpse_party::

  --------------------------------------------
  -- Add specific corpses
  if data.specificCorpses and #viable_locations > 0 then
    for _, v in ipairs(data.specificCorpses) do
      local xy = viable_locations[#viable_locations] -- Get the end one
      if not used[xy.x .. ":" .. xy.y] then

        local corpse = self.actorManager:createCorpseOfTypeAtWorldXY(v, xy.x, xy.y)
        local trader_origin = nil
        if v == "trader" then
          trader_origin = "Overworld"
        end
        self.worldEventManager.forceDropAllStuff(corpse, trader_origin)

        used[xy.x .. ":" .. xy.y] = true
        table.remove(viable_locations, #viable_locations) -- Remove the end one
        if #viable_locations == 0 then goto skip_specific_corpses end
      end
    end
  end
  ::skip_specific_corpses::

  --------------------------------------------
  -- Add specific villagers
  local MAX_VILLAGERS = 4
  if data.villagerTown and #viable_locations > 0 then
    for _ = 1, love.math.random(MAX_VILLAGERS) do
      local xy = viable_locations[#viable_locations] -- Get the end one
      if not used[xy.x .. ":" .. xy.y] then
        local villager = self.actorManager:createVillagerFromVillageAtWorldXY(data.villagerTown, xy.x, xy.y)
        if villager then
          new_actors[#new_actors + 1] = villager
          used[xy.x .. ":" .. xy.y] = true
          table.remove(viable_locations, #viable_locations) -- Remove the end one
          if #viable_locations == 0 then goto skip_creating_villagers end
        end
      end
    end
  end

  ::skip_creating_villagers::
  --------------------------------------------
  -- Add chest
  if data.chestTreasureSet then
    local xy = viable_locations[#viable_locations] -- Get the end one
    local prize = tools.weightedChoiceUsingNormalRandom(treasureSets[data.chestTreasureSet])

    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(xy.x, xy.y, "chestClosed") -- A closed chest, regardless of whether it was a locked chest or not

    local _ = self.triggerData:addToLevel(self.currentWorldName, xy.x, xy.y, 0, "container", prize)

    used[xy.x .. ":" .. xy.y] = true
    table.remove(viable_locations, #viable_locations) -- Remove the end one
  end

  --------------------------------------------
  -- Add mimic
  if data.mimic then
    local xy = viable_locations[#viable_locations] -- Get the end one
    local actor = self.actorManager:addActor("mimic", xy.x, xy.y)
    actor.animation = {"chest_closed"}
    used[xy.x .. ":" .. xy.y] = true
    table.remove(viable_locations, #viable_locations) -- Remove the end one
  end

  ---------------------------------------------------------------
  -- Add some random amberghasts... possibly
  local AMBERGHAST_FRACTION = 0.2
  local MAX_AMBERGHASTS = 5
  if love.math.random() < AMBERGHAST_FRACTION then
    local amberghast_count = math.ceil((love.math.random(1, MAX_AMBERGHASTS) + love.math.random(1, MAX_AMBERGHASTS)) * 0.5) -- Get a bell curve for these
    if #viable_locations > 0 then
      for _ = 1, amberghast_count do
        local xy = viable_locations[#viable_locations] -- Get the end one
        local amberghast = self.actorManager:addActor("amberghast", xy.x, xy.y)
        if amberghast then
          new_actors[#new_actors + 1] = amberghast
          used[xy.x .. ":" .. xy.y] = true
          table.remove(viable_locations, #viable_locations) -- Remove the end one
          if #viable_locations == 0 then break end
        end
      end
    end
  end

  for _, v in ipairs(new_actors) do
    self.actorManager:updateActorSubChunkNeighbourArray(v)
    v:updateIsVisibleAndLit()
  end
end

--------------------------------------------------------------------
function G_stateGame:setupRocheNote()
  if self.currentWorldName == "Roche" then
    if self.speechArea.properties["killedGods"] then
      local tags = self.notePanel:getTagsAsDictionaryOfValues()
      local x, y = 46, 46
      if not tags["Roche's Hut Note"] and not self.triggerData:getFirstTriggerOnLevelWithActionNameAndDataAtXYZeroIndexed(self.currentWorldName, x, y, "object", "note") then
        self.triggerData:addToLevel(self.currentWorldName, x, y, 1, "object", "note", nil, "noteRocheLeaves")
      end
      local a = self.actorManager:getActorWithUniqueName("villager1")
      if a then
        a:kill()
      end
    end
  end
end
--------------------------------------------------------------------
--- Alter the params for fun stuff
--- @param stat string
--- @param amount number
function G_stateGame:increasePlayerStat(stat, amount)
  amount = math.floor(amount)
  if playerStats == nil then playerStats = {} end
  if playerStats[stat] == nil then playerStats[stat] = 0 end
  playerStats[stat] = playerStats[stat] + amount
end

--------------------------------------------------------------------
--- Alter the params for fun stuff
--- @param stat string
--- @param amount number
function G_stateGame:increasePlayerFunStat(stat, amount)
  amount = math.floor(amount)
  if playerStats.funStats == nil then playerStats.funStats = {} end
  if playerStats.funStats[stat] == nil then playerStats.funStats[stat] = 0 end
  playerStats.funStats[stat] = playerStats.funStats[stat] + amount
end
--------------------------------------------------------------------
-- Moves items that are vital to the top of this stock list
function G_stateGame:moveVitalStockItemsToTopOfListAndReturnLastCriticalStockIndex(stock)
  local new_stock = {}
  local critical_stock_index = 0 -- where is the last critical stock item?
  for i = #stock, 1, -1 do
    local old_item = stock[i]
    local obj_data = self:getObjectDataWithObjectType(old_item.ID)
    if obj_data.dropOnDeathIfSelling then
      critical_stock_index = critical_stock_index + 1
      table.insert(new_stock, 1, old_item)          -- Put it at the top
    else
      table.insert(new_stock, #new_stock, old_item) -- Put it at the bottom
    end
  end
  return new_stock, critical_stock_index
end

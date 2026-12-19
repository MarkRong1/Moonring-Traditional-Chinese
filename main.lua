-- Add "compress" to Project->Command Line Parameters... to make releases on MacOS
G_DEV_BUILD           = true

--*************************************************************************************************************************--
G_UseFatSave                   = false   -- SIMON'S NEW SAVE SYSTEM FOR SWITCH. SHOULD ALWAYS BE OFF FOR NON SWITCH BUILDS
G_NoConsole                    = false
G_DebugForceToSwitchPlatform   = false
G_DebugForceDebuggingOnSwitch  = false
--*************************************************************************************************************************--

G_DebugForceRuin               = false -- Guarantees that every location is a ruin
G_DebugNoBossDeaths            = false -- true
G_isDXVersion                  = false
G_DebugTurnOffActorSubChunkArraySpeedup = false -- Turns off the chunk-map for processing actors, so we don't trawl all actors so much
G_WizardModeOn                 = false
G_PreRandomFunctionName        = ""
G_DebugMode                    = false   -- Turn off lots of features to allow faster debugging
G_DebugEconomy                 = false
G_DebugMouse                   = false
G_FakeNewBuild                 = false   -- Pretends this is a new build
G_ForceCompatibility           = false   -- Override the 'this is a new' version code so it never runs
G_DoNotDeleteTempDirectory     = false   -- *****************
G_PrintDungeonData             = false

G_DebugDrawTutorialAreas       = false

G_LoggingRandom                = false
G_Debug_TryBothCollisionTypes  = false
G_DebugTestForCreatureOverlap  = false
G_NoSound                      = false

G_RecalculateTradeRoutes       = false
G_RecalculateShoreImageData    = false

G_showFPS                      = false
G_EnableMouse                  = true
G_JoystickOn                   = false
G_SilentWait                   = false
G_ProductionBuild              = false
G_EnableProfiling              = false
G_EnableInstrumentation        = false
G_EnableDebugString            = true
G_EnableGCManagement           = false

G_DebugDrawWorldMap            = true

G_AllDashLines                 = {}

--require "filesystem_debug"   -- Uncomment to debug the filesystem
local utf8 = require("utf8")

require("library.log")
SetLogLevel(LOG_LEVEL.info)
---@enum EPlatformType
PLATFORM_TYPE = {
  windows = 0,
  macos = 1,
  linux = 2,
  steamdeck = 3,
  switch=4,
  ios=5,
}

-- ---@type EPlatformType
G_PlatformType = PLATFORM_TYPE.win32

G_NoStrobe  = true

G_Debug_NoBrains                = false
G_Debug_NoFireSpread            = false
G_Debug_NoLava                  = false
G_Debug_NoSpores                = false
G_Debug_AllowAutoPlay           = true
G_AutoPlay                      = false
G_MustVisitHengeToWarpThere    = true
G_RecordKeyLog                 = false
G_NoMonsterSpawns              = false -- DEBUG ONLY false
G_Logging                      = false
G_DebugKeypressDisplay         = false -- Displays keys pressed at the bottom of the screen
G_NoParticles                  = false
G_AlwaysFlee                   = false
G_EngagementReducesSpeed       = false -- This and the one below are mutually exclusive
G_EngagementStopsPoiseRecharge = true  -- This and the one above are mutually exclusive
G_UseStatsToScaleDamage        = false -- Alters whether weapon damage scales with stats as well as allowing different weapons to be carried
G_NoAmber                      = false
G_GenerateAmber                = false
G_BloodDrainIsHealth           = false
G_BloodDrainIsFood             = true
G_BloodFeastIsHealth           = true
G_BloodFeastIsFood             = false
G_GeneratingDungeonName        = ""
G_Loading                      = false
G_DoNotAllowDevMode             = true

if not G_DEV_BUILD then G_isDXVersion = false; G_DebugNoBossDeaths = false; G_DoNotAllowDevMode = true; G_FakeNewBuild = false; G_ForceCompatibility = false; G_DoNotNeatenCells = false; G_DebugMode = false; G_DoNotDeleteTempDirectory = false; G_NoMonsterSpawns = false; G_LoggingRandom = false; G_RecordKeyLog = false; G_PrintDungeonData = false end -- A fix for accidentally uploading a build with 'gDebugMode' set to 'true'

G_GodMode                    = false

G_FoodMeansHealing                 = false
G_FoodAltersMaxHealthRegain        = false
G_HealthBarHasLowestLimit          = false
G_FoodCapCurrentHealthToMaxHealth  = false
G_PoiseShieldsHealth               = true
G_FoodAffectsPoise                 = false
G_StarvingAffectsMaxHealth         = false
G_StarvingAffectsPoise             = true
G_AllPotionsAreIdentified          = true


--G_DebugForceImmediateCreatureNonMelee = "pierce"
G_NoDungeons                 = false
G_CheatsOn                   = false -- Allows shortcut keys
G_DebugDungeon               = false
G_DebugCheckSpawnRoutines    = false

G_AlwaysPushOnAttack         = false -- Does each melee hit force the victim back

G_HideSkills                 = false -- Are skills all revealed on the SkillTree or hidden until available
G_DoNotNeatenCells           = false
G_ShowActorAvailableTime     = false
G_NoDraw                     = false
G_NoUpdate                   = false
G_SaveDisabled               = false
G_AddDebugMonster            = false
G_PlayerLOSDisabled          = false
G_LOSDisabled                = false
G_NoWeatherParticles         = false
G_NoPersistentActorParticles = false
G_ClearAllRememberedTiles    = false
G_FastDungeon                = false
G_DebugChunkMove             = false
G_TurnOffUpdate              = false
G_SoundVolume                = 0.8
G_OptionsFilename            = "moonring_options.sav"
-- SJC
G_ProductionLogfile          = "moonring_log.txt"
-- END SJC

G_TriggersToUnlock = {}


G_FadeType = nil
local gFadeFraction = 0
local G_FadeGameScreenName = nil

G_MonsterPalette = nil

if G_DebugMode then
--  G_ForceDungeonSeed = 2479
--  G_NoDungeons                 = true

--  G_NoDraw                     = true
--  G_NoUpdate                   = true
--  G_SaveDisabled               = true
  G_DebugDungeon               = true
  G_DoNotDeleteTempDirectory   = true
--  G_AddDebugMonster            = false
--  G_NoMonsterSpawns            = true
--  G_PlayerLOSDisabled          = true
--  G_LOSDisabled                = false
  G_NoSound                    = true
  G_NoWeatherParticles         = true
  G_DebugDrawWorldMap          = true
--  G_NoPersistentActorParticles = true
  G_NoAmber                    = true
  G_DoNotNeatenCells           = true
  G_ClearAllRememberedTiles    = false
--  gFastDungeon                = true
  G_DebugChunkMove                  = true
  G_TurnOffUpdate              = false
end

if G_NoParticles then
  G_NoPersistentActorParticles = true
end

G_CreaturesBlockNav          = true
--G_TurnOffUpdate            = true

-- More globals. DO NOT EDIT
G_PlayingOldVersion = false
G_OfficialVersion = ""
G_VersionConfirmed = false

-- require "library.strict"
G_Globals              = require "globals"
require "tile_screen_manager"
BUILD               = "0.0.0"
LAST_VERSION_PLAYED_FILENAME             = "moonring.sav"
PROJECT_NAME          = "Moonring"
LOG_NAME              = "MoonringLog.txt"
LOCAL_WORLD_PATH      = "data/save"
SAVE_PATH             = "data/save" -- Where the save-game version of the world resides
EDITOR_PATH           = "data/editor" -- Where the save-game version of the world resides
OLD_WORKING_PATH      = "data/working" -- Where the save-game version of the world resides
SFXR_GEN_ASSETS_DIR   = "generated/sfxr"
MUSIC_GEN_ASSETS_DIR  = "generated/music"
DATA_GEN_ASSETS_DIR   = "generated/data"
CREATURE_EXTENSION    = "Creatures.sav"
FOLLOWER_EXTENSION    = "FollowerCreatures.sav"
ZOOM_CREATURE_EXTENSION = "ZoomCreatures.sav"

DLC1_MARKER_PATH = "data/dlc1_marker"

-- SJC
BACKUP_SAVE_PATH   = "data/save_backup"  -- Where backups are stored during saves
FAILED_SAVE_PATH   = "data/save_failed"  -- Where failed saves are backed up.
-- END SJC

TEMP_PATH             = "data/temp"

GAME_SAVE_PATH        = "data"
GAME_SAVE_FAT_FILE    = "data/FatSave.db"

local fs = require "fs"
local prof = require "prof"
require "library.tools"
G_MusicHandler         = require "library.music_handler"
G_Strings              = require "data.strings"
SanitiseGlobalString() -- Removes illegal "'" variants
G_GeometricEffects     = require "data.geometric_effects"

local serialize       = require "library.ser"
local GameState       = require "library.gamestate"
local sfxr            = require "library.sfxr"
local worldData       = require "world_data"
local bitser          = require "library.bitser"
local csv             = require "library.csv"
local sfxrEdit        = require "sfxr_edit"
local CCellData       = require "cell_data"
G_MouseHandler        = require "mouse_handler"
G_Console             = require "console"

require "library.tesound"
require "state_game"
require "state_editor"
require "state_title_screen"

require "library.perlin"
require "library.vector"


FIXED_UPDATE_TIME = 1 / 40

local G_ShaderCRTEmulation

local gDrawScale = 1

G_SFXRAlwaysWav = false
G_AlwaysPregenerateSFXR = false
G_SFXREditOn = false
G_Frame = 0
G_StrobeFrame = 0
G_FixedFrame = 0
G_SpiralTable = {}
G_PrimaryColour    = {0, 0.8, 1.0, 1}
G_SecondaryColour  = {0, 0.5, 0.6, 1}
G_TertiaryColour   = {0, 0.2, 0.3, 1}

G_SFXRSounds = {}
G_ScreenCanvas = nil
G_Perlin = nil
G_DrawOffsetHorizontal = nil
G_DrawOffsetVertical   = nil

G_SFXRSoundsPlaying = {}

G_EscapeBackgroundIconTopRight = nil
G_ToggleUIBackgroundIcon = nil

function G_dumpTable(t, tab)
  if tab == nil then
    tab = 1
  end

  for k, v in pairs(t) do
    if v == nil then
      LogInfo("")
    elseif type(v) == "table" then
      LogInfo("Sub table: " .. k)
      local str = ""
      for i = 1, tab do
        str = str .. "-"
      end
      LogInfo(str .. "{")
      G_dumpTable(v, tab + 1)
      LogInfo(str .. "}")
    else
      local str = ""
      for i = 1, tab do
        str = str .. "-"
      end
      LogInfo(str .. v)
    end
  end
end

---------------------------------------------------------
local gLastButton = nil
function love.gamepadpressed(joystick, button)
  gLastButton = button
end

function love.conf(t)
  t.console = true
end

---------------------------------
local function confirmBuildNumber(ver)
  if G_DebugMode then
    G_PlayingOldVersion  = false
    G_OfficialVersion    = ""
    G_VersionConfirmed   = true
    return
  end
  if G_PlatformType == PLATFORM_TYPE.switch then
    G_PlayingOldVersion  = false
    G_OfficialVersion    = ""
    G_VersionConfirmed   = true
    return
  end

  local http             = require 'socket.http'
  local url = 'http://www.denecarter.com/official_build_number.txt'
	local v, err = http.request(url)
  G_PlayingOldVersion  = false
  G_OfficialVersion    = ""
  G_VersionConfirmed   = false

  G_OfficialVersion = v
  if v ~= nil and err ~= 404 then
    if v == ver then
      G_VersionConfirmed = true
    else
      G_PlayingOldVersion = true
    end
  end
end

----------------------------
local function updateBuildNumber()
  local f, err = love.filesystem.read("build_number.txt")
  if f ~= nil then
    local splits = tools.splitString(f, ".")
    splits[3] = splits[3] + 1 -- Increase the build number by one
    f = splits[1] .. "." .. splits[2] .. "." .. splits[3]
  else
    f = "0.0.0"
  end

  fs.write("build_number.txt", f) -- Write to the data directory (you can't write to the game's directory

  -- Copy this build number file over to the current app directory automatically so it can be part of the .zip
  local os_type = love.system.getOS( )
  if os_type == "OS X" then
    os.execute("rm build_number.txt")
    os.execute('cp ~/Library/"Application Support"/LOVE/Moonring/build_number.txt build_number.txt')
    -- Run a batch script to update the OFFICIAL version number for the game
    os.execute('sh upload_build_number.sh')
  end

  if os_type == "Windows" then
    os.execute("cd C:\\Users\\denec\\Dropbox\\DeneDev\\LUA\\Moonring")
    os.execute("del build_number.txt")
    os.execute("copy_build_number.bat") -- Safer than trying to directly get the OS to do it!
    os.execute('sh upload_build_number.sh')
  end
end

-----------------------------
local function loadBuildNumber()
  local f, err = love.filesystem.read("build_number.txt")
  if f ~= nil then
    local lines = tools.splitString(f, "\n")
    return tools.stripString(lines[1]) -- Strip string to get rid of the newline
  end
end

-----------------------------
function G_UpdateOverworldJettyTriggers()
  local old_trigger_data = {}
  local world_save_path   = SAVE_PATH .. "/Overworld.png"

  local saved_trigger_path =  SAVE_PATH .. "/OverworldTriggers.csv"
  -- if love.filesystem.getInfo(saved_trigger_path) then
  if fs.exists(saved_trigger_path) then
    old_trigger_data["Overworld"] = csv.loadAndParse(saved_trigger_path) or {} -- Load up the csv file in the Love directory
  end
  if old_trigger_data == nil then return end

  local image_data = love.image.newImageData(world_save_path)
  local width, height = image_data:getDimensions()

  local highest_ID = 0
  for k, v in pairs(old_trigger_data["Overworld"]) do
    highest_ID = math.max(highest_ID, v.ID)
    if v.action == "park" then
      LogInfo("Deleting parking spot")
      old_trigger_data["Overworld"][k] = nil
    end
  end

  if image_data then
    for y = 0, height-1 do
      for x = 0, width-1 do
        local r, g, _, _ = image_data:getPixel(x, y)
        local index = tools.convertRGToTileIndex(r, g)
        local cell_data = CCellData.getCellDataWithIndex(index)
        if CCellData.isJetty[cell_data.name] then
          highest_ID = highest_ID + 1
          local entry = {}
          entry.x       = x
          entry.y       = y
          entry.radius  = 1
          entry.action  = "park"
          entry.data    = nil
          entry.data2   = nil
          entry.data3   = nil
          entry.data4   = nil
          entry.data5   = nil
          entry.data6   = nil
          entry.data7   = nil
          entry.isTriggered = false
          old_trigger_data["Overworld"][highest_ID] = entry
        end
      end
    end
  end

  local str = tools.convertTriggerDictionaryToString(old_trigger_data["Overworld"])
  if str == nil then return end
  fs.write(SAVE_PATH    .. "/" .. "OverworldTriggers.csv",     str)
  LogInfo("Updating parking")
end
-----------------------------
-- The game's internal level directory and the save game level directory share the same name
-- Love2D also tries loading from the save game first, and if that fails, defaults to the internal one
local function G_UpdateWorldWithNameAndPreserveGreenAndAlpha(name)
  local world_save_path   = SAVE_PATH .. "/" .. name .. ".png"
  if G_isFileInGameDirectory(world_save_path) then return end -- This file does not have a saved version yet!

  local old_image_data  = love.image.newImageData(world_save_path)
  fs.remove(world_save_path) -- Remove this we can load from the internal level directory

  local new_image_data = love.image.newImageData(world_save_path) -- Load from the game's data directory, NOT the save (which we just destroyed)
  local width, height = new_image_data:getDimensions()

  -- This will overwrite the Blue and Alpha channels on the .png file, resetting the player's 'explored' flags for each tile
    if old_image_data and new_image_data then
    for y = 0, height-1 do
      for x = 0, width-1 do
        local _, _, old_b, old_a = old_image_data:getPixel(x, y)
        local new_r, new_g, _, _ = new_image_data:getPixel(x, y)
        new_image_data:setPixel(x, y, new_r, new_g, old_b, old_a) -- Mix the old and new pixel elements to create a new, partially explored map
      end
    end
  end
  LogInfo("Writing the updated SAVE_PATH Overworld")
  new_image_data:encode("png", world_save_path)
end

----------------------------------------------------------------------------------------------------------------
function G_RGBToMonsterPaletteIndex(r,g,b)
  if not G_MonsterPalette then return end

  for i, v in ipairs(G_MonsterPalette) do
    if v[1] == r and v[2] == g and v[3] == b then return i end
  end
end
----------------------------------------------------------------------------------------------------------------
function G_getDungeonRootNameFromFilename(filename)
  local data = worldData.getWorldDataWithName(filename)

  if data.dungeonType == nil then return nil end

  assert(data, "No such world as: " .. filename)
  if data.isTest then return nil end
  local split = tools.splitString(filename, "-")
  return split[1]
end


----------------------------
-- After an update, the levels in LOCAL_WORLD_PATH will have been updated with the latest information
-- However, the areas you have explored and unlocked should be preserved
-- This function remembers all the old Overworld level exploration RGBA (Alpha is 'explored')
-- It also records all the 'unlocked' triggers
-- Then it copies all the 'new' levels over all the save directories...
-- ...and uses the stored information to 'patch' the save directories
function G_copyAlteredWorldToSave()
--  G_deleteDirectoryContents(TEMP_PATH)          -- Ensure we kill any 'dungeon' style saves
  G_deleteDirectoryContents(OLD_WORKING_PATH)   -- Kill off deprecated data
  love.filesystem.remove(OLD_WORKING_PATH)      -- Remove deprecated save folder

  G_deleteDirectoryContents(BACKUP_SAVE_PATH)
  G_deleteDirectoryContents(FAILED_SAVE_PATH)

  ----------------------------------------------------------------------------------
  -- Load the SAVED Triggers for every level and then delete them so they don't interfere with loading from the Love file
  local old_trigger_data = {}
  for _, world_data in ipairs(worldData.data) do
    if not world_data.dungeonType and not world_data.dummy then
      local name = world_data.name

      local saved_trigger_path =  SAVE_PATH .. "/" .. name .. "Triggers.csv"
      if fs.exists(saved_trigger_path) then
      -- if love.filesystem.getInfo(saved_trigger_path) then
        old_trigger_data[name] = csv.loadAndParse(saved_trigger_path) or {} -- Load up the csv file in the Love directory
        -- love.filesystem.remove(saved_trigger_path) -- Kill the csv file in the Save directory
        fs.remove(saved_trigger_path) -- Kill the csv file in the Save directory
      else
        old_trigger_data[name] = {}
      end
    end
  end

  ----------------------------------------------------------------------------------
  -- Load the NEW Triggers for every level from the Love directory, not the save directory
  -- We ensure loading from the Love file by having deleted the saved CSV files from the save directory above
  local new_trigger_data = {}
  for _, world_data in ipairs(worldData.data) do
    if not world_data.dungeonType and not world_data.dummy then
      local name = world_data.name
      local new_trigger_path = LOCAL_WORLD_PATH .. "/" .. name .. "Triggers.csv"
      if fs.exists(new_trigger_path) then
        new_trigger_data[name] = csv.loadAndParse(new_trigger_path) or {}
      else
        new_trigger_data[name] = {}
      end
    end
  end

  -- Deal with the trigger deltas.
  -- Some triggers may no longer exist where there were some before
  -- We check for actions in the new, untouched .csv Trigger data that have vanished, or do not exist in the old one

  local unlock_tile_xys = {}

  -- Go through all the worlds and look for missing triggers attached to locks etc.
  -- E.G. the opening to relic dungeons which may have been removed
  for world_name, level_trigger_data in pairs(new_trigger_data) do
    for key, new_trigger in pairs(level_trigger_data) do
      if new_trigger.action == "lock" -- This kind of lock exists in the overworld and Harrowdus, they are removed and should STAY removed
      or new_trigger.action == "locked_door"
      or new_trigger.action == "locked_chest"
      or new_trigger.action == "container"
      or new_trigger.action == "object"
      then -- Found a potentially removed thing in the new file
        local found_untouched_lock = false
        for _, old_trigger in pairs(old_trigger_data[world_name]) do
          if new_trigger.action == old_trigger.action then
            if new_trigger.data == old_trigger.data then -- We found a matching lock in the OLD file. If the keys match, we've found an unlocked door or similar
              if new_trigger.action == "lock" or (new_trigger.ID == old_trigger.ID) then -- 'Lock' IDs sometimes change. Items tend not to, so much
                found_untouched_lock = true
                break
              end
            end
          end
        end

        -- If NOT found, then we've got a delta. Delete it from the NEW data and save it.
        if not found_untouched_lock then
          LogInfo("Found something in new triggers not present in the old triggers. Trigger data field = " .. new_trigger.data)
          if unlock_tile_xys[world_name] == nil then
            unlock_tile_xys[world_name] = {}
          end
          local tiles_here = unlock_tile_xys[world_name]
          tiles_here[#tiles_here+1] = {name = new_trigger.data, x = new_trigger.x, y = new_trigger.y}
          level_trigger_data[key] = nil -- Kill the trigger!
        end
      end
    end

    local str = tools.convertTriggerDictionaryToString(level_trigger_data)
    assert(str, "Triggers for: " .. world_name .. "did not convert to a string!")
    fs.write(SAVE_PATH    .. "/" .. world_name .. "Triggers.csv",     str)
  end

  ---- RECORD THE OVERWORLD MAP BEFORE WE OVERWRITE IT ----
  local tile_changes = {}
  tile_changes["doorLocked"]       = {tile = "doorClosed"}
  tile_changes["doorLocked2"]      = {tile = "doorClosed"}
  tile_changes["gateLocked"]       = {tile = "gateClosed"}
  tile_changes["doorMetal"]        = {tile = "doorOpen"}
  tile_changes["lava"]             = {tile = "deadEmbers"}
  tile_changes["sea"]              = {tile = "dungeonBridge"}
  tile_changes["void"]             = {tile = "dungeonBridge"}
  tile_changes["staticFire"]       = {tile = "deadEmbers"}
  tile_changes["chestLocked"]      = {tile = "chestClosed"}
  tile_changes["ward"]             = {tile = "deadEmbers"}

  ------------------- Copy ALL the new map and trigger data to existing save directory ----------------------
  for _, world_data in ipairs(worldData.data) do
    if not world_data.dungeonType and not world_data.dummy then -- Ignore dungeons and fake levels used for map-purposes only
      local name = world_data.name
      local saved_level_path = SAVE_PATH .. "/" .. name .. ".png"

      -- Now ensure that the new copies of the level retain their unlocked areas
      local unlocks = unlock_tile_xys[world_data.name]
      if not world_data.dungeonType or world_data.alwaysCopy then
        if unlocks and #unlocks > 0 then
          local image_data = love.image.newImageData(saved_level_path)

          for _, v in ipairs(unlocks) do
            -- Go through the locations and unlock the locks
            local r, g, b, a = image_data:getPixel(v.x, v.y)
            local index = tools.convertRGToTileIndex(r, g)
            local cell_data = CCellData.getCellDataWithIndex(index)
            local change_data = tile_changes[cell_data.name] -- Look up the unlocked tile for each tile that remains locked here
            if change_data then
              local new_index = CCellData.getCellIndexWithName(change_data.tile) -- The 'opened' tile
              local new_r, new_g = tools.convertTileIndexToRG(new_index)
              image_data:setPixel(v.x, v.y, new_r, new_g, b, a) -- Mix the old and new pixel elements to create a new, partially explored map
            end
          end

          love.filesystem.remove(saved_level_path)
          image_data:encode("png", saved_level_path)
        end
      end
    end
  end

  -- Grab player's SAVE PATH world images, so we can plunder its Green and Alpha pixel elements
  G_UpdateWorldWithNameAndPreserveGreenAndAlpha("Overworld")
  ----------------------- END OVERWORLD PROCESSING ----------------------
end

----------------------------------------------------------------------------------
-- Override print and assert to also log stdout to the production log file.
function G_overrideStdOut()
  local old_print = print
  local old_assert = assert

  print = function(...)
    old_print(...)
    local printResult = ""
    -- print receives everything as varargs, which in Lua is a table.
    for i,v in ipairs({...}) do
        printResult = printResult .. tostring(v) .. "\t"
    end
    printResult = printResult .. "\n"
    love.filesystem.append(G_ProductionLogfile, printResult)
  end

  assert = function(v, msg)
    -- If we fail the condition, log to the file.
    if not v then
      local output = "Failed assert: \r" .. tostring(v) .. debug.traceback(tostring(msg)) .. "\r"
      love.filesystem.append(G_ProductionLogfile, output)
    end

    -- Do the assert last, as it will stop execution if it fails.
    old_assert(v, msg)
  end
end

-- If there is a fatal error, capture it in the log file.
function love.errorhandler(msg)
  if not BUILD then BUILD = 1 end -- Kludge
  love.filesystem.append(G_ProductionLogfile, debug.traceback("Fatal error: \r" .. msg))

  local logfile = love.filesystem.getSaveDirectory() .. "/" .. G_ProductionLogfile;
  local full_msg = "Sorry, Moonring v" .. BUILD.. " has encountered challenging digital conditions.\nPlease send us the following log file and we'll get our druids to fix it.\n"
  full_msg = full_msg .. "==================\n" .. logfile .. "\n==================\n\n\n" .. msg

  -- Forward the error on to the default log handler.
---@diagnostic disable-next-line: undefined-field
  return love.errhand("Moonring v" .. BUILD .. ":\n\n" .. msg)
end
-- END SJC

------------------------------------------------------------------------------------
function G_createDirectoryOnSavePathIfNecessary(path)
  if G_isFileInGameDirectory(path) then -- Oops, the location was not found, or only found in the Love file
    love.filesystem.createDirectory(path)
  end
end
------------------------------------------------------------------------------------
function G_isFileInGameDirectory(path)
  local dir = love.filesystem.getRealDirectory(path) -- Checks for the current location for this file (the save system is checked first, then the internal files)
  local dir2 = love.filesystem.getSaveDirectory()    -- Gets the save directory
  return dir == nil or dir ~= dir2
end

------------------------------------------------------------------------------------
local _steam = nil

-- Returns an active Steam table if successful, otherwise 'nil'.
local function try_init_steam()
  local require_success, steam = pcall(require, "luasteam")
  if not require_success or steam == nil then
    LogInfo("Unable to load Steam")
    return nil
  end

  print("Loaded steam")
  if steam.init() then
    LogInfo("Steam successfully initialised")
    return steam
  end

  LogInfo("Steam failed to initialise")
  return nil
end

------------------------------------------------------------------------------------
-- Love has its own platform detection, but it's limited.
local function detect_platform()
  if G_DebugForceToSwitchPlatform then
    return PLATFORM_TYPE.switch
  end

  if _steam ~= nil and _steam.utils.isSteamRunningOnSteamDeck() then
    return PLATFORM_TYPE.steamdeck
  end

  local system_os = love.system.getOS()
  if system_os == "OS X" then
    return PLATFORM_TYPE.macos
  elseif system_os == "iOS" then
    return PLATFORM_TYPE.ios
  elseif system_os == "Linux" then
    return PLATFORM_TYPE.linux
  elseif system_os == "Nintendo Switch" then
    return PLATFORM_TYPE.switch
  else
    return PLATFORM_TYPE.windows
  end
end

------------------------------------------------------------------------------------
local function check_dlc1()
  local marker_exists = love.filesystem.getInfo(DLC1_MARKER_PATH) ~= nil

  -- If steam is online, believe what it tells us even if there is a marker file.
  if _steam ~= nil then
      if _steam.apps.isDlcInstalled(3498040) then
        if not marker_exists then
          fs.write(DLC1_MARKER_PATH, "t")
        end
        LogInfo("DLC1 detected from steam")
        return true
      else
        LogInfo("DLC1 not detected from steam")
        -- If steam says we don't have the DLC but we have a marker file, delete it (e.g. refunded)
        if marker_exists then
          LogInfo("Removing dlc marker")
          fs.remove(DLC1_MARKER_PATH)
        end
        return false
      end
  elseif marker_exists then
      -- If steam is not online, but we have a marker file, say DLC is on
    LogInfo("DLC1 detected from marker")
    return true
  end

  if detect_platform() == PLATFORM_TYPE.switch then
    return true -- The Switch version has an implicit marker file
  end

  LogInfo("DLC1 not detected")
  return false
end

------------------------------------------------------------------------------------
local function init_SFXR_sounds()
  -- Pre-load sounds
  local wav_dir = SFXR_GEN_ASSETS_DIR

  -- Load the sfxr settings files
  if G_SFXRAlwaysWav then
    for i, name in ipairs(G_Globals.soundIndices) do
      G_SFXRSounds[name] = ""
    end
  else
  for i, v in ipairs(G_Globals.soundIndices) do
    local fname = sfxrEdit.path .. sfxrEdit.filename .. i .. ".lua"
    G_SFXRSounds[v] = love.filesystem.load (fname)()
  end
  end

  for name, str in pairs(G_SFXRSounds) do
    local wav_name = name .. ".wav"
    local wav_path = wav_dir .. "/" .. wav_name
    -- local export_path = love.filesystem.getSource() .. "/" .. path
    local sound_data
    if love.filesystem.getInfo(wav_path) then
      sound_data = love.sound.newSoundData(wav_path)
    elseif G_AlwaysPregenerateSFXR then
      LogInfo("Generating " .. name)
      local sound = sfxr.newSound()
      if str == nil then
        assert(type(name) == "table", "Cannot generate sound: " .. name .. " - playSFXRSound reqiuires a label or a table")
        str = name
      end
      sound:loadString(str, 1)
      sound_data = sound:generateSoundData()
    end
    if sound_data then
      G_SFXRCache[name] = sound_data
      -- print("Caching new sound " .. name)
    end
  end
end

------------------------------------------------------------------------------------
------------------------------------------------------------------------------------
--                START OF MAIN CODE
------------------------------------------------------------------------------------
------------------------------------------------------------------------------------
function love.load()
--  print("Running")
  G_DEV_BUILD = love.filesystem.getInfo("allowDebugBuild.txt") ~= nil

  -- For running on Macs with M2 chip
  if jit.os == "OSX" and jit.arch == "arm64" then jit.off() end

  -- For debugging with VSCode
  if os.getenv("LOCAL_LUA_DEBUGGER_VSCODE") == "1" then
    print("Initialising lldebugger")
    require("lldebugger").start()
  end

--  package.cpath = package.cpath .. ';C:/Users/denec/AppData/Roaming/JetBrains/Rider2025.1/plugins/EmmyLua/debugger/emmy/windows/x64/?.dll'
--  local dbg = require('emmy_core')
--  dbg.tcpListen('localhost', 9966)
  
  local major, minor, revision, codename = love.getVersion()
  LogInfo(string.format("Love version: %d.%d.%d - %s", major, minor, revision, codename))
  -- For debugging with ZeroBrane
  if arg[#arg] == "-debug" then
    require("mobdebug").start()
    G_DoNotNeatenCells = true
  end
  if arg[#arg] == "-build_sfxr" then
    print("building sfxr")
    dofile("build_sfxr.lua")
    love.event.quit(1)
  end


  LogInfo("Effects: " .. tostring(love.audio.isEffectsSupported()))
  -- Create data directories
  G_createDirectoryOnSavePathIfNecessary(GAME_SAVE_PATH)
  G_createDirectoryOnSavePathIfNecessary(SAVE_PATH)
  G_createDirectoryOnSavePathIfNecessary(TEMP_PATH)

  -- Not used, but might be a good way of turning stuff off in production builds.
  G_ProductionBuild = love.filesystem.isFused()

  -- Log everything to a special log file, for bug reporting.
  love.filesystem.remove(G_ProductionLogfile)

  -- This will cleanly fail if Steam isn't detected.
  _steam = try_init_steam()
  G_PlatformType = detect_platform()
  G_Dlc1_Installed = check_dlc1()
  G_isDXVersion = G_Dlc1_Installed
--  print("Platform is: " .. tostring(table.find(PLATFORM_TYPE, G_PlatformType))) -- NOTE: table.find does not exist in this build of Lua

  if G_PlatformType == PLATFORM_TYPE.linux then
    SetLogLevel(0)
  end

  if G_PlatformType ~= PLATFORM_TYPE.switch then
    -- Don't buffer up print statements
    -- Does the opposite on Switch!
    io.stdout:setvbuf("no")
    G_overrideStdOut()
  end

  if G_PlatformType == PLATFORM_TYPE.switch and not G_DebugForceDebuggingOnSwitch then
    G_EnableDebugString = false
    G_EnableGCManagement = true
    LogInfo("Managing GC")
    G_UseFatSave = true
    G_SFXRAlwaysWav = true
    G_NoConsole = true
  end

  if G_UseFatSave then
    LogInfo("Using Fat Saves")
    fs.initSaveFs(GAME_SAVE_FAT_FILE)
  end

  G_Console.init()
  G_Input.init()
  --temp = csv.loadAndParse("data/DialogueData.csv") -- A test

  G_MonsterPalette = {}
  local palette = love.image.newImageData("assets/aap-64-1x.png")
  local wid = palette:getWidth()
  for i = 1, wid do
    local r,g,b,a = palette:getPixel(i-1, 0)
    G_MonsterPalette[i] = {r,g,b}
  end

  if G_PlatformType == PLATFORM_TYPE.switch then
    G_MusicHandler.setUseMP3(true)
  end

  G_setPrimaryAndSecondaryColours(0, 0.1, 0.15, 0.5)

  tools.initLog(LOG_NAME)

  G_SpiralTable = tools.generateSpiralTable(math.floor(G_ChunkSize*1.5), math.floor(G_ChunkSize*1.5))

  if arg[2] == "compress" then
    updateBuildNumber()
    local temp = loadBuildNumber()
    if temp then
      BUILD = temp
    end
    G_copyDataDirectoryToLocal()
    love.filesystem.remove("build_number.txt") -- Just in case it stuck around!

    local os_type = love.system.getOS( )
    if os_type == "OS X" then
      local fn = PROJECT_NAME .. ".love"
      os.execute("rm " .. fn)       -- Remove the previous .love file and create a new one
      os.execute("zip -r " .. fn .. " *.lua build_number.txt assets music data library shaders RawArt")
    end

    if os_type == "Windows" then
      os.execute("zip.bat")
    end
  else
    love.filesystem.remove("build_number.txt") -- Just in case it stuck around!
    local temp = loadBuildNumber()
    if temp then
      BUILD = temp
    end
  end

--  confirmBuildNumber(BUILD) -- Checks onlineto see if this version matches the 'official' build number
--  local gammacorrect = love.graphics.isGammaCorrect()

  ----------------------------------------------------
  love.keyboard.setKeyRepeat(false)
  ----------------------------------------------------
  -- Check if there's an incompatible save version
  if not G_ForceCompatibility then
    local save_game_func = love.filesystem.load(LAST_VERSION_PLAYED_FILENAME) -- Load from either the save or the game directory
    local last_version_played_file = {}
    if save_game_func ~= nil then
      local t = save_game_func() -- Makes a table called 't'
      last_version_played_file = t

      if t.lastVersionRun then
        local s = tools.splitString(t.lastVersionRun, ".")
        if s[3] then 
--          if tonumber(s[3]) < 954 then -- This is the format for patching specific versions
--            Add a global flag here for later use
--          end
        end
      end

      if not G_isLastVersionRunCompatibleWithVersionVariable(last_version_played_file) or G_FakeNewBuild then
        LogInfo("Incompatible save version found. Doing tricksy things to ensure the new build works on old data!")
        G_INCOMPATIBLE_SAVE = true
      end
    end
  end
  --------------------------------
  love.window.setMode(0, 0, {fullscreentype = "desktop"}) -- FAKE set the window to a full-screen window

	local arx = love.graphics.getWidth()
	local ary = love.graphics.getHeight()
	arx = love.graphics.getWidth() / G_Globals.screenWidth
	ary = love.graphics.getHeight() / G_Globals.screenHeight
	local s = math.min(arx, ary)
  s = math.floor(s * 6) / 6
	-- Use the stats to create a 'big' window (but not quite full screen)
	G_Globals.screenWidth 	= math.floor(G_Globals.pixelWidth)-- * s * gGlobals.windowScale)
	G_Globals.screenHeight = math.floor(G_Globals.pixelHeight)-- * s * gGlobals.windowScale)
	-- And finally set the screen to the appropriate size
  love.window.setMode(G_Globals.screenWidth, G_Globals.screenHeight, {fullscreentype = "desktop", resizable=true, vsync=true, minwidth=G_Globals.pixelWidth/2, minheight=G_Globals.pixelHeight/2})
  love.window.setTitle("Moonring")

  G_VirtualKeyboard.setResolution(G_Globals.screenWidth, G_Globals.screenHeight)

  G_ScreenCanvas             = love.graphics.newCanvas(G_Globals.pixelWidth, G_Globals.pixelHeight)

  G_YouDiedImage             = love.graphics.newImage("assets/YouDied.png"); G_YouDiedImage:setFilter("nearest", "nearest")
  G_PlayerIsDangerousImage   = love.graphics.newImage("assets/PlayerIsDangerous.png"); G_PlayerIsDangerousImage:setFilter("nearest", "nearest")
  G_VictoryImage             = love.graphics.newImage("assets/Victory.png"); G_VictoryImage:setFilter("nearest", "nearest")
  G_PadlockImage             = love.graphics.newImage("assets/padlock.png"); G_PadlockImage:setFilter("nearest", "nearest")
  G_KeyboardIcon             = love.graphics.newImage("assets/keyboard_icon.png"); G_KeyboardIcon:setFilter("nearest", "nearest")
  G_NoKeyboardIcon           = love.graphics.newImage("assets/no_keyboard_icon.png"); G_NoKeyboardIcon:setFilter("nearest", "nearest")
  G_FourDotSprite            = love.graphics.newImage("assets/sprites/four_dot_sprite.png"); G_FourDotSprite:setFilter("nearest", "nearest")

  G_TitleScreenEgg           = love.graphics.newImage("assets/sprites/title_screen_egg.png"); G_TitleScreenEgg:setFilter("nearest", "nearest")
  G_TitleScreenEggText       = love.graphics.newImage("assets/sprites/title_screen_egg_text.png"); G_TitleScreenEgg:setFilter("nearest", "nearest")


  G_EscapeBackgroundIconTopRight = love.graphics.newImage("assets/sprites/escape_background_icon_top_right.png"); G_EscapeBackgroundIconTopRight:setFilter("nearest", "nearest")
  G_ToggleUIBackgroundIcon = love.graphics.newImage("assets/sprites/toggle_ui_background_icon.png"); G_ToggleUIBackgroundIcon:setFilter("nearest", "nearest")

  G_JoystickSprites = {}
  G_JoystickSprites["A"]            = love.graphics.newImage("assets/sprites/joystick_a.png")
  G_JoystickSprites["B"]            = love.graphics.newImage("assets/sprites/joystick_b.png")
  G_JoystickSprites["X"]            = love.graphics.newImage("assets/sprites/joystick_x.png")
  G_JoystickSprites["Y"]            = love.graphics.newImage("assets/sprites/joystick_y.png")
  G_JoystickSprites["LB"]           = love.graphics.newImage("assets/sprites/joystick_lb.png")
  G_JoystickSprites["RB"]           = love.graphics.newImage("assets/sprites/joystick_rb.png")
  G_JoystickSprites["LT"]           = love.graphics.newImage("assets/sprites/joystick_lt.png")
  G_JoystickSprites["RT"]           = love.graphics.newImage("assets/sprites/joystick_rt.png")
  G_JoystickSprites["Start"]        = love.graphics.newImage("assets/sprites/joystick_start.png")
  G_JoystickSprites["+"]            = love.graphics.newImage("assets/sprites/joystick_plus.png")
  G_JoystickSprites["-"]            = love.graphics.newImage("assets/sprites/joystick_minus.png")
  G_JoystickSprites["ZL"]           = love.graphics.newImage("assets/sprites/joystick_zl.png")
  G_JoystickSprites["ZR"]           = love.graphics.newImage("assets/sprites/joystick_zr.png")
  G_JoystickSprites["L"]            = love.graphics.newImage("assets/sprites/joystick_l.png")
  G_JoystickSprites["R"]            = love.graphics.newImage("assets/sprites/joystick_r.png")
  G_JoystickSprites["RT+A"]         = love.graphics.newImage("assets/sprites/joystick_rt_a.png")
  G_JoystickSprites["RT+B"]         = love.graphics.newImage("assets/sprites/joystick_rt_b.png")
  G_JoystickSprites["RT+X"]         = love.graphics.newImage("assets/sprites/joystick_rt_x.png")
  G_JoystickSprites["RT+Y"]         = love.graphics.newImage("assets/sprites/joystick_rt_y.png")
  G_JoystickSprites["ZR+A"]         = love.graphics.newImage("assets/sprites/joystick_zr_a.png")
  G_JoystickSprites["ZR+B"]         = love.graphics.newImage("assets/sprites/joystick_zr_b.png")
  G_JoystickSprites["ZR+X"]         = love.graphics.newImage("assets/sprites/joystick_zr_x.png")
  G_JoystickSprites["ZR+Y"]         = love.graphics.newImage("assets/sprites/joystick_zr_y.png")
  G_JoystickSprites["LT+STICK_1+A"] = love.graphics.newImage("assets/sprites/joystick_lt_joystick_1_a.png")
  G_JoystickSprites["ZL+STICK_1+B"] = love.graphics.newImage("assets/sprites/joystick_zl_joystick_1_b.png")
  G_JoystickSprites["ZL+STICK_1"]   = love.graphics.newImage("assets/sprites/joystick_zl_joystick_1.png")
  G_JoystickSprites["LT+STICK_1"]   = love.graphics.newImage("assets/sprites/joystick_lt_joystick_1.png")
  G_JoystickSprites["LT+Y"]   = love.graphics.newImage("assets/sprites/joystick_lt_y.png")
  G_JoystickSprites["LT+B"]   = love.graphics.newImage("assets/sprites/joystick_lt_b.png")
  G_JoystickSprites["LT+A"]   = love.graphics.newImage("assets/sprites/joystick_lt_a.png")
  G_JoystickSprites["LT+X"]   = love.graphics.newImage("assets/sprites/joystick_lt_x.png")
  G_JoystickSprites["LT+LB"]   = love.graphics.newImage("assets/sprites/joystick_lt_lb.png")
  G_JoystickSprites["LT+DPUP"]   = love.graphics.newImage("assets/sprites/joystick_lt_dpup.png")
  G_JoystickSprites["LT+DPRIGHT"]   = love.graphics.newImage("assets/sprites/joystick_lt_dpright.png")
  G_JoystickSprites["LT+DPDOWN"]   = love.graphics.newImage("assets/sprites/joystick_lt_dpdown.png")
  G_JoystickSprites["LT+DPLEFT"]   = love.graphics.newImage("assets/sprites/joystick_lt_dpleft.png")
  G_JoystickSprites["LT+RB"]   = love.graphics.newImage("assets/sprites/joystick_lt_rb.png")
  G_JoystickSprites["ZL+Y"]   = love.graphics.newImage("assets/sprites/joystick_zl_y.png")
  G_JoystickSprites["ZL+B"]   = love.graphics.newImage("assets/sprites/joystick_zl_b.png")
  G_JoystickSprites["ZL+A"]   = love.graphics.newImage("assets/sprites/joystick_zl_a.png")
  G_JoystickSprites["ZL+X"]   = love.graphics.newImage("assets/sprites/joystick_zl_x.png")
  G_JoystickSprites["ZL+LB"]   = love.graphics.newImage("assets/sprites/joystick_zl_l.png")
  G_JoystickSprites["ZL+DPUP"]   = love.graphics.newImage("assets/sprites/joystick_zl_dpup.png")
  G_JoystickSprites["ZL+DPRIGHT"]   = love.graphics.newImage("assets/sprites/joystick_zl_dpright.png")
  G_JoystickSprites["ZL+DPDOWN"]   = love.graphics.newImage("assets/sprites/joystick_zl_dpdown.png")
  G_JoystickSprites["ZL+DPLEFT"]   = love.graphics.newImage("assets/sprites/joystick_zl_dpleft.png")
  G_JoystickSprites["ZL+RB"]   = love.graphics.newImage("assets/sprites/joystick_zl_r.png")
  G_JoystickSprites["Stick"]                 = love.graphics.newImage("assets/sprites/joystick_1.png")


  for _, v in pairs(G_JoystickSprites) do
    v:setFilter("nearest", "nearest")
  end

  G_YouDiedImage:setFilter("nearest", "nearest")
  G_VictoryImage:setFilter("nearest", "nearest")
  G_PlayerIsDangerousImage:setFilter("nearest", "nearest")
  G_PadlockImage:setFilter("nearest", "nearest")


--  G_ScreenCanvas:setFilter("nearest", "nearest")
  G_ScreenCanvas:setFilter("linear", "linear")

  local image_data = love.image.newImageData("assets/sprites/cursor.png")

  if G_PlatformType ~= PLATFORM_TYPE.switch and G_PlatformType ~= PLATFORM_TYPE.ios then
    local cursor = love.mouse.newCursor(image_data, 1, 1)
    love.mouse.setCursor(cursor)
    love.mouse.setVisible(false)
  end

  G_ShaderCRTEmulation         = love.graphics.newShader("shaders/crt_emulation.fs")
--  G_ShaderSpellrazor           = love.graphics.newShader("shaders/spellrazor.fs")
--  G_ShaderBloom                = love.graphics.newShader("shaders/bloom.fs")
--  G_ShaderChromaticAbberation  = love.graphics.newShader("shaders/chromatic_abberation.fs")

  --------------------------------
  tools.setSeed(os.time())
  G_Perlin = newPerlin()
  --------------------------------
  local dim_x, dim_y = love.graphics.getDimensions()
--  print("Dimensions " .. dim_x .. "," .. dim_y)

  G_calculateScreenResizeValues(dim_x, dim_y)
  --------------------------------
  -- Load font
  G_Globals.supportedCharacters       = ' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`' .. 'abcdefghijklmnopqrstuvwxyz{|}~'
  G_Globals.beebTileFont       = love.graphics.newFont("assets/Cubic_11.ttf", 14)
  G_Globals.beebTileFont2x     = love.graphics.newFont("assets/Cubic_11.ttf", 28)
  G_Globals.atariMonospaceFont = love.graphics.newFont("assets/Cubic_11.ttf", 14)

  G_Globals.extendedsupportedCharacters  = ' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`' .. 'abcdefghijklmnopqrstuvwxyz{|}~'
  local glyph_start_value = 0xe0
  G_Globals.specialStringForDrawingJoystickInput = {}
  local glyph_order = {"ButtonA", "ButtonB", "ButtonX", "ButtonY", "ButtonLB", "ButtonRB", "ButtonLT", "ButtonRT", "L", "R", "ZL", "ZR", "Stick", "Start", "Back", "DPUP", "DPRIGHT", "DPDOWN", "DPLEFT", "+", "-", "LMB", "RMB", "Stick2", "Stick1Down", "Stick2Down", "Tick"}
  for i, v in ipairs(glyph_order) do
    local char = utf8.char( glyph_start_value + i - 1)
    G_Globals.specialStringForDrawingJoystickInput[v] = char
    G_Globals.extendedsupportedCharacters = G_Globals.extendedsupportedCharacters .. char -- Extend the 'Supported characters' for the main font
  end

  G_Globals.specialStringForDrawingJoystickInput["LMB"]  = "[左鍵]"
  G_Globals.specialStringForDrawingJoystickInput["RMB"]  = "[右鍵]"
  G_Globals.specialStringForDrawingJoystickInput["Tick"] = "✓"

  G_Globals.atariFont = love.graphics.newFont("assets/Cubic_11.ttf", 14)
  G_Globals.beebTileFont:setLineHeight(0.85)
  G_Globals.beebTileFont2x:setLineHeight(0.85)
  G_Globals.atariMonospaceFont:setLineHeight(0.85)
  G_Globals.atariFont:setLineHeight(0.85)

  -- After setting up the font using this table, re-use the table for index lookups later on
  if G_PlatformType == PLATFORM_TYPE.switch then
    G_Globals.specialStringForDrawingJoystickInput["ButtonB"]   = utf8.char(0xE1)
    G_Globals.specialStringForDrawingJoystickInput["ButtonA"]   = utf8.char(0xE0)
    G_Globals.specialStringForDrawingJoystickInput["ButtonX"]   = utf8.char(0xE3)
    G_Globals.specialStringForDrawingJoystickInput["ButtonY"]   = utf8.char(0xE2)
    G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]  = G_Globals.specialStringForDrawingJoystickInput["L"]
    G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]  = G_Globals.specialStringForDrawingJoystickInput["R"]
    G_Globals.specialStringForDrawingJoystickInput["ButtonLT"]  = G_Globals.specialStringForDrawingJoystickInput["ZL"]
    G_Globals.specialStringForDrawingJoystickInput["ButtonRT"]  = G_Globals.specialStringForDrawingJoystickInput["ZR"]
    G_Globals.specialStringForDrawingJoystickInput["Back"]      = G_Globals.specialStringForDrawingJoystickInput["-"]
    G_Globals.specialStringForDrawingJoystickInput["Start"]     = G_Globals.specialStringForDrawingJoystickInput["+"]
  end

  -- This uses the ADJUSTED special characters, so that they are correct for Switch

  G_Globals.specialStringForDrawingJoystickInput["Enter/E"]           = G_Globals.specialStringForDrawingJoystickInput["ButtonA"]
  G_Globals.specialStringForDrawingJoystickInput["Escape"]            = G_Globals.specialStringForDrawingJoystickInput["ButtonB"]

  G_Globals.specialStringForDrawingJoystickInput["Confirm"]           = G_Globals.specialStringForDrawingJoystickInput["ButtonA"]

  G_Globals.specialStringForDrawingJoystickInput["R"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
  G_Globals.specialStringForDrawingJoystickInput["Q"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonA"]

  if G_PlatformType == PLATFORM_TYPE.switch then
    G_Globals.specialStringForDrawingJoystickInput["R"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonA"]
    G_Globals.specialStringForDrawingJoystickInput["Q"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
  end

  G_Globals.specialStringForDrawingJoystickInput["Space"]             = --[[G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. ]]G_Globals.specialStringForDrawingJoystickInput["ButtonY"]
  G_Globals.specialStringForDrawingJoystickInput["SpaceAndTrigger"]   = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonY"]
  G_Globals.specialStringForDrawingJoystickInput["Tab"]               = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonX"]
  G_Globals.specialStringForDrawingJoystickInput["F"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPUP"]
  G_Globals.specialStringForDrawingJoystickInput["X"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPRIGHT"]
  G_Globals.specialStringForDrawingJoystickInput["Y"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPDOWN"]
  G_Globals.specialStringForDrawingJoystickInput["T"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPLEFT"]

  G_Globals.specialStringForDrawingJoystickInput["DeleteLetter"]      = G_Globals.specialStringForDrawingJoystickInput["ButtonX"]
  G_Globals.specialStringForDrawingJoystickInput["TypeSpace"]         = G_Globals.specialStringForDrawingJoystickInput["ButtonY"]
  G_Globals.specialStringForDrawingJoystickInput["CompleteWord"]      = G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]
  G_Globals.specialStringForDrawingJoystickInput["CompleteSpeech"]    = G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]
  G_Globals.specialStringForDrawingJoystickInput["AssignShortcuts"]   = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"]
  G_Globals.specialStringForDrawingJoystickInput["Zoom"]              = G_Globals.specialStringForDrawingJoystickInput["ButtonA"]

  G_Globals.specialStringForDrawingJoystickInput["Options"]           = G_Globals.specialStringForDrawingJoystickInput["Back"]
  G_Globals.specialStringForDrawingJoystickInput["Inventory"]         = G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
  G_Globals.specialStringForDrawingJoystickInput["FastScroll"]        = G_Globals.specialStringForDrawingJoystickInput["ButtonRT"]
  G_Globals.specialStringForDrawingJoystickInput["TopMenu"]           = G_Globals.specialStringForDrawingJoystickInput["Start"]

  G_Globals.specialStringForDrawingJoystickInput["scrollKeywordsLeft"]  = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]
  G_Globals.specialStringForDrawingJoystickInput["scrollKeywordsRight"] = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]

  G_Globals.specialStringForDrawingJoystickInput["1"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonY"]
  G_Globals.specialStringForDrawingJoystickInput["2"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
  G_Globals.specialStringForDrawingJoystickInput["3"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonA"]
  G_Globals.specialStringForDrawingJoystickInput["4"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonX"]
  G_Globals.specialStringForDrawingJoystickInput["5"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]
  G_Globals.specialStringForDrawingJoystickInput["6"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPUP"]
  G_Globals.specialStringForDrawingJoystickInput["7"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPRIGHT"]
  G_Globals.specialStringForDrawingJoystickInput["8"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPDOWN"]
  G_Globals.specialStringForDrawingJoystickInput["9"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["DPLEFT"]
  G_Globals.specialStringForDrawingJoystickInput["0"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. "+" .. G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]

  G_Globals.specialStringForDrawingShortcutKey = {}
  G_Globals.specialStringForDrawingShortcutKey["1"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonY"]
  G_Globals.specialStringForDrawingShortcutKey["2"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
  G_Globals.specialStringForDrawingShortcutKey["3"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonA"]
  G_Globals.specialStringForDrawingShortcutKey["4"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonX"]
  G_Globals.specialStringForDrawingShortcutKey["5"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]
  G_Globals.specialStringForDrawingShortcutKey["6"]                 = G_Globals.specialStringForDrawingJoystickInput["DPUP"]
  G_Globals.specialStringForDrawingShortcutKey["7"]                 = G_Globals.specialStringForDrawingJoystickInput["DPRIGHT"]
  G_Globals.specialStringForDrawingShortcutKey["8"]                 = G_Globals.specialStringForDrawingJoystickInput["DPDOWN"]
  G_Globals.specialStringForDrawingShortcutKey["9"]                 = G_Globals.specialStringForDrawingJoystickInput["DPLEFT"]
  G_Globals.specialStringForDrawingShortcutKey["0"]                 = G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]

  G_Globals.beebTileFont:setFilter("nearest", "nearest") -- Pixel perfect
  G_Globals.beebTileFont2x:setFilter("nearest", "nearest") -- Pixel perfect

  G_Globals.atariFont:setFilter("nearest", "nearest") -- Pixel perfect
  G_Globals.atariMonospaceFont:setFilter("nearest", "nearest") -- Pixel perfect


	love.graphics.setFont(G_Globals.beebTileFont)

  G_Globals.pixelFont           = G_Globals.beebTileFont
  G_Globals.mainFont            = G_Globals.atariFont
  G_Globals.mainMonospaceFont   = G_Globals.atariMonospaceFont

  G_Globals.miniFont            = G_Globals.beebTileFont
  G_Globals.titleFont           = love.graphics.newFont("assets/Fantasy One.ttf", 200)
  G_Globals.gameOverFont        = love.graphics.newFont("assets/Fantasy One.ttf", 120)
  G_Globals.textBoxStackFont    = G_Globals.mainFont
  G_Globals.risingTextFont      = G_Globals.mainFont

  G_Globals.debugFont = love.graphics.newImageFont("assets/beeb.png", G_Globals.supportedCharacters)
  love.graphics.setFont(G_Globals.mainFont)

  --------------------
  GameState.switch(G_stateTitleScreen)

  sfxrEdit.init()
  init_SFXR_sounds()

  -- TESTING THE CACHE
--[[  local file1 = G_getFromCacheIfPossible("TestPath1/Test.csv")

  G_copyCacheFromPathToPath("TestPath1", "TestPath2")
  G_deleteCacheItem("TestPath1/Test.csv")

  local file2 = G_getFromCacheIfPossible("TestPath2/Test.csv")

  G_syncCache()]]
 -- local dungeonChunks = require "dungeon_chunks"
 --  dungeonChunks.loadAndCheck("assets/chunks")

  G_MouseHandler.initialise(G_DrawOffsetHorizontal + G_Globals.screenShakeX, G_DrawOffsetVertical + G_Globals.screenShakeY, gDrawScale)

  G_Globals.helpTextKeyboard = [[
    {col2}-----------------------------------------------------{white}
    Tips:
    1) Fill the {col1}Amberbane Ward{white} to dispel {col1}Amber Fog{white}
    2) Bump the walls beside open doors to close them
    3) Access {col1}C{white}haracter, {col1}I{white}nventory, {col1}N{white}otes, {col1}M{white}ap, {col1}G{white}ods and
       {col1} O{white}ptions screens via the {col1}Top Menu{white} (or initial key shortcuts)
    4) {col1}]] .. G_Globals.keyTopMenu:upper() .. [[{white} = Open {col1}Top Menu{white}/Close window
    5) {col1}]] .. G_Globals.keyHelp:upper() .. [[{white} to show this screen
    {col2}-----------------------------------------------------{white}
    ]]

  G_Globals.helpTextMouse = [[
    {col2}-----------------------------------------------------{white}
    Tips:
    1) Fill the {col1}Amberbane Ward{white} to dispel {col1}Amber Fog{white}
    2) Bump the walls beside open doors to close them
    3) Access {col1}C{white}haracter, {col1}I{white}nventory, {col1}N{white}otes, {col1}M{white}ap, {col1}G{white}ods and
       {col1} O{white}ptions screens via the {col1}Top Menu{white} (or initial key shortcuts)
    4) {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["RMB"] .. [[{white} = Open {col1}Top Menu{white}/Close window
    5) {col1}]] .. G_Globals.keyHelp:upper() .. [[{white} to show this screen
    {col2}-----------------------------------------------------{white}
    ]]

  G_Globals.helpTextJoystick = [[
    {col2}-----------------------------------------------------{white}
    Tips:
    1) Fill the {col1}Amberbane Ward{white} to dispel {col1}Amber Fog{white}
    2) Bump the walls beside open doors to close them
    3) Access {col1}C{white}haracter, {col1}I{white}nventory, {col1}N{white}otes, {col1}M{white}ap, {col1}G{white}ods and
       {col1} O{white}ptions screens via the {col1}Top Menu{white} (or initial key shortcuts)
    4) {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["Start"] .. [[{white} = Open {col1}Top Menu{white}
    5) Use {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["Stick2"] .. [[{white} for targeting and looking around
    6) {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. [[+]].. G_JoystickToGlyph("ButtonRT") .. [[{white} to show this screen
    {col2}-----------------------------------------------------{white}
    ]]

    G_Globals.helpTextSwitch = [[
      {col2}-----------------------------------------------------{white}
      Tips:
      1) Fill the {col1}Amberbane Ward{white} to dispel {col1}Amber Fog{white}
      2) Bump the walls beside open doors to close them
      3) Access Character, Inventory, Notes, Map, Gods and
          Options screens via the {col1}Top Menu{white}
      4) {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["Start"] .. [[{white} = Open {col1}Top Menu{white}
      5) Use {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["Stick2"] .. [[{white} for targeting and looking around
      6) {col1}]] .. G_Globals.specialStringForDrawingJoystickInput["ButtonLT"] .. [[+]].. G_JoystickToGlyph("ButtonRT") .. [[{white} to show this screen
      {col2}-----------------------------------------------------{white}
      ]]
end
-------------------------------------------
function G_getEnterGlyphString()
  local str = "Enter/E"
  if G_JoystickOn then
    str = G_JoystickToGlyph("Enter/E")
  elseif G_MouseHandler.mouseOn then
    str = G_JoystickToGlyph("LMB")
  end
  return str
end

function G_getGodsScreenGlyphString()
  local str = G_Globals.keyGods
  if G_JoystickOn then
    str = G_JoystickToGlyph("ButtonX")
  end
  return str
end

-------------------------------------------
function G_getMapButtonGlyphString()
  local str = G_Globals.keyMap:upper()

  if G_JoystickOn then
    str = G_JoystickToGlyph("Stick2Down")
  end

  return str
end



function G_JoystickToGlyph(str)
  return G_Globals.specialStringForDrawingJoystickInput[str]
end

function love.mousepressed(x, y, button)
  G_MouseHandler.mousePressed(x, y, button)
end

function love.mousereleased(x, y, button)
  G_MouseHandler.mouseReleased(x, y, button)
end

function love.mousemoved(x, y, dx, dy)
  if G_EnableMouse then
    G_MouseHandler.mouseMoved(x, y, dx, dy)
  end
end

function love.wheelmoved(x, y)
  G_MouseHandler.wheelmoved(x, y)
end

---------------------------------
function G_isLastVersionRunCompatibleWithVersionVariable(s)
  return s.lastVersionRun == BUILD
end
---------------------------------
function love.resize(w,h)
  G_calculateScreenResizeValues(w,h)
end

---------------------------------
function G_calculateScreenResizeValues(sx, sy)
  local aspect_game   = G_Globals.pixelWidth / G_Globals.pixelHeight
  local aspect_screen = G_Globals.screenWidth / G_Globals.screenHeight

  local sw = sx / G_Globals.pixelWidth
  local sh = sy / G_Globals.pixelHeight

  if sw < sh then gDrawScale = sw else gDrawScale = sh end

  local h_space = sx - (G_Globals.pixelWidth   * gDrawScale)
  local v_space = sy - (G_Globals.pixelHeight  * gDrawScale)
  G_DrawOffsetHorizontal = h_space / 2
  G_DrawOffsetVertical   = v_space / 2
end
----------------------------
function G_updateDelayedSFXRSounds(dt)
  if G_DelayedSFXRSounds == nil then G_DelayedSFXRSounds = {} end
  for i = #G_DelayedSFXRSounds, 1, -1 do
    local v = G_DelayedSFXRSounds[i]
    v.delay = v.delay - dt
    if v.delay <= 0 then
      G_playSFXRSound(v.name, v.volume, v.tag)
      table.remove(G_DelayedSFXRSounds, i)
    end
  end
end

----------------------------
function G_updateDelayedSampledSounds(dt)
  if G_DelayedSampledSounds == nil then G_DelayedSampledSounds = {} end
  for i = #G_DelayedSampledSounds, 1, -1 do
    local v = G_DelayedSampledSounds[i]
    v.delay = v.delay - dt
    if v.delay <= 0 then
      G_playSound(v.name, v.pitch, v.volume)
      table.remove(G_DelayedSampledSounds, i)
    end
  end
end
----------------------------
local acc = 0
local function gameUpdate(dt)
  acc = acc + dt
  if acc >= FIXED_UPDATE_TIME then
    acc = acc - FIXED_UPDATE_TIME
    G_MouseHandler.fixedUpdate()
  end

  -- Do 'every draw frame' preparation
  -- Prepare fixed update

  G_SoundLastPlayed = nil           -- Reset, so we can use it to check for multiple identical sounds played at the same time later on
  G_updateSFXRSoundsPlaying()       -- Ensure any tagged SFXR sounds are removed when they stop
  G_updateDelayedSFXRSounds(dt)     -- Check if any SFXR sounds were designed to be delayed for some reason
  G_updateDelayedSampledSounds(dt)  -- Check if any sampled sounds were designed to be delayed for some reason

  local fade_speed = 0.05
  if G_FadeType == "from_black" then
    if G_GeneratingDungeonName == "" then
      gFadeFraction = gFadeFraction - fade_speed
      if gFadeFraction <= 0 then
        G_FadeType = nil
      end
    end
  elseif G_FadeType == "to_black" then
    gFadeFraction = gFadeFraction + fade_speed
    if gFadeFraction >= 1 then
      G_FadeType = "from_black"
    end
  end
  fade_speed = math.clamp(gFadeFraction)

  GameState.update(dt)
  G_MusicHandler.update(dt)

  if not G_Console.isOn then
    G_Frame = G_Frame + 1
    if not G_NoStrobe then
      G_StrobeFrame = G_StrobeFrame + 1
    end
  end

  G_updateScreenShake(FIXED_UPDATE_TIME)
  G_updateChromaticAberration(FIXED_UPDATE_TIME)
  G_VirtualKeyboard.setColors({1,1,1,1}, {0,0,0,1}, G_TertiaryColour, G_SecondaryColour, G_PrimaryColour)

  TEsound.cleanup()
end

function love.update(dt)
  -- prof.startTick()
  -- prof.instrumentSectionStart("love.update")
  gameUpdate(dt)
  -- prof.instrumentSectionEnd("love.update")

  -- love.update will resume this
  -- prof.pauseTick()
end


----------------------------
--function love.textinput(t)
--  GameState:textinput(t)
--end
----------------------------
function love.joystickpressed(joystick,button)
  G_JoystickOn = true
  G_MouseHandler.mouseOn = false
--  G_setAlwaysShowKeyboard(true)
end

function love.keypressed(key, scancode, is_repeat)
  G_JoystickOn = false

  if G_WizardModeOn and key == "f1" then
    G_SFXREditOn = not G_SFXREditOn
    if G_SFXREditOn then G_MusicHandler.setVolume(0) else G_MusicHandler.setVolume(0.5) end
  end

  if G_SFXREditOn then
    sfxrEdit.keypressed(key)
    return
  end

  if key == "f12" then
    G_takeScreenshot()
  end

  if GameState.keypressed(key, scancode, is_repeat) then return end
end

--------------------------------
function G_toggleResize()
  G_setFullscreen(not G_Options.isFullscreen)
end
--------------------------------------------
function G_setIsLeftHandUIOpen(b)
  G_Options.isLeftHandUIOpen = b
end

--------------------------------------------
function G_getIsLeftHandUIOpen()
  return G_Options.isLeftHandUIOpen
end
--------------------------------------------
-- OPTIONS
--------------------------------------------
function G_setFullscreen(v)
  if love.window.getFullscreen() ~= v then
    G_Options.isFullscreen = v
    love.window.setFullscreen(G_Options.isFullscreen)
    local sx, sy = love.graphics.getDimensions()
    G_calculateScreenResizeValues(sx, sy)
  end
end

---------------------------------
function G_setTutorials(b)
  G_Options.tutorialsOn = b
end
---------------------------------
function G_getIsFullscreen()
  return G_Options.isFullscreen
end

-------------------------------------------
function G_setInvertScroll(b)
  G_Options.invertScroll = b
end
--------------------------------------------
function G_getInvertScroll()
  return G_Options.invertScroll
end

--------------------------------------------
function G_setPhotosensitivity(b)
  G_Options.photosensitivity = b
end

--------------------------------------------
function G_setDoNotFadeShortcuts(b)
  G_Options.doNotFadeShortcuts = b
end

function G_setAlwaysShowKeyboard(b)
  G_Options.alwaysShowKeyboard = b
end

--------------------------------------------
function G_getPhotosensitivity()
  return G_Options.photosensitivity
end
--------------------------------------------
function G_getDoNotFadeShortcuts()
  return G_Options.doNotFadeShortcuts
end

--------------------------------------------
function G_setCRTEmulation(b)
  G_Options.crtEmulation = b
end

--------------------------------------------
function G_getCRTEmulation()
  return G_Options.crtEmulation
end

--------------------------------------------
function G_setNoEdgeIcons(b)
  G_Options.noEdgeIcons = b
end
--------------------------------------------
function G_getNoEdgeIcons()
  return G_Options.noEdgeIcons
end

----------------------------
function G_setJukeboxTrack(b)
  G_jukeboxTrack = b
end
----------------------------
function G_getJukeboxTrack()
  return G_jukeboxTrack
end

----------------------------
function G_drawDiamond(px, py, size)
  local vertices = {px,py-size/2, px+size/2, py, px,py+size/2, px-size/2, py}
  love.graphics.polygon('fill', vertices)
end

----------------------------
function G_startFade(game_state)
  if G_FadeType ~= nil then return end
  G_FadeType = "to_black"
  G_FadeGameScreenName = game_state
  G_FadeColour = tools.cloneRGBA(G_TertiaryColour)
  G_playSound("game_start")
end
----------------------------
function G_getGlobalFadeType()
  return G_FadeType
end
----------------------------
function G_getGlobalFadeScreenName()
  return G_FadeGameScreenName
end

----------------------------
--G_oldScreenW = 0
--G_oldScreenH = 0
local function gameDraw()
  if _steam ~= nil then
    _steam.runCallbacks()
  end

  -- Auto-rescale if the TV size changes
--  local sx, sy = love.graphics.getDimensions()
--  if sx ~= G_oldScreenH or sy ~= G_oldScreenH then
--    G_oldScreenW = sx
--    G_oldScreenH = sy

--    G_calculateScreenResizeValues(sx, sy)
--  end

  G_MouseHandler.setXYAndScale(G_DrawOffsetHorizontal + G_Globals.screenShakeX, G_DrawOffsetVertical + G_Globals.screenShakeY, gDrawScale)
  -- NOTE: Uncomment this to emulate a 'slow draw'
  -- love.timer.sleep(1/20)

  love.graphics.setLineWidth(2)

  if G_ScreenCanvas then
    love.graphics.setCanvas(G_ScreenCanvas)
  end

  GameState:draw()

  -- Draw diamonds
  G_drawScreenTransitionEffect()
  G_drawLoadingText()
--  G_drawDungeonGenerationText()
  --
--  if gDebugColourTest then colourTest() end
  love.graphics.setCanvas()

  -- kludgey way to avoid all the complicated shader nonsense of the main game display
  if not G_Options.crtEmulation and GameState:getName() == "TitleScreen" then
    love.graphics.setShader()
    if G_ScreenCanvas then
      love.graphics.draw(G_ScreenCanvas, G_DrawOffsetHorizontal + G_Globals.screenShakeX, G_DrawOffsetVertical + G_Globals.screenShakeY, 0, gDrawScale, gDrawScale)
    end
    return
  end

  local ca = G_Globals.defaultChromaticAbberation
  if not G_Options.crtEmulation then ca = 0; end

  if G_Globals.totalChromaticAberrationTime > 0 then
    ca = ca + (0.0002 * G_Globals.currentChromaticAberrationAmount)
  end

  if G_Options.crtEmulation then
  G_ShaderCRTEmulation:send("iTime", G_Frame)
    love.graphics.setShader(G_ShaderCRTEmulation)
  end

  if G_ScreenCanvas then
    love.graphics.draw(G_ScreenCanvas, G_DrawOffsetHorizontal + G_Globals.screenShakeX, G_DrawOffsetVertical + G_Globals.screenShakeY, 0, gDrawScale, gDrawScale)
  end
  love.graphics.setShader()

  if G_SFXREditOn == true then
    sfxrEdit.draw(0,0)
  end

  G_Console.draw()

  love.graphics.setColor(1,1,1,1)
  if G_Keyboard.playInputs   then love.graphics.printf("PLAYING BACK LOG: " .. G_Keyboard.frame, 0, G_Globals.screenHeight - 20, G_Globals.screenWidth, "right") end
  if G_Keyboard.recordInputs then love.graphics.printf("RECORDING INPUTS: " .. G_Keyboard.frame, 0, G_Globals.screenHeight - 20, G_Globals.screenWidth, "right") end

  if G_DebugKeypressDisplay then
    love.graphics.print(G_Keyboard.getAllPressedKeysAsString(), G_WorldDisplayX,  G_Globals.screenHeight - 20)
  end

  if G_DebugMouse then
    G_MouseHandler.drawZones()
  end

--  if gLastButton then
--    love.graphics.print("Last gamepad button pressed: "..gLastButton, 10, 10)
--  end
end

----------------------------
function love.draw()
  -- prof.startTick()
  -- prof.instrumentSectionStart("love.draw")
  gameDraw()
  -- prof.instrumentSectionEnd("love.draw")
  -- prof.endTick()
  -- prof.draw()
end


---------------------------------------------------------------------------------------------------
function G_drawScreenTransitionEffect()
  if G_FadeType then
    love.graphics.setColor(G_FadeColour)--0,0,0,1)
    local sq_sz = 40
    local sq_x = math.ceil(G_Globals.screenWidth / sq_sz)
    local sq_y = math.ceil(G_Globals.screenHeight / sq_sz)
    for y = 0, sq_y do
      for x = 0, sq_x do
        if (x + y) % 2 == 0 then
          local px = x * sq_sz
          local py = y * sq_sz
          local offset = (x+y)
          if G_FadeType == "from_black" then
            offset = (sq_x-x) + (sq_y-y)
          end

          local f = math.clamp((offset * -0.1) + (gFadeFraction*6.4))
          G_drawDiamond(px, py, sq_sz * f * 2)
        end
      end
    end
  end
  love.graphics.setColor(1,1,1,1)
end

---------------------------------
function G_startScreenShakeTimeAndPower(time, power)
  if G_Options.photosensitivity then
    return
  end

  if time < G_Globals.currentScreenShakeTime then return end

  if power < G_Globals.currentScreenShakePower then return end

	G_Globals.currentScreenShakeTime = time
	G_Globals.totalScreenShakeTime = G_Globals.currentScreenShakeTime
	G_Globals.currentScreenShakePower = power or 0.25
end

---------------------------------
function G_startChromaticAberrationTimeAndPower(time, power)
	G_Globals.currentChromaticAberrationTime = time
	G_Globals.totalChromaticAberrationTime = G_Globals.currentChromaticAberrationTime
	G_Globals.chromaticAberrationPower = power or 0.25
end

---------------------------------
function G_updateScreenShake(dt)
  if G_Globals.currentScreenShakeTime > 0 then
    G_Globals.currentScreenShakeTime = G_Globals.currentScreenShakeTime - (1 * dt)
    if G_Globals.currentScreenShakeTime < 0 then G_Globals.currentScreenShakeTime = 0 end
    local size = G_Globals.currentScreenShakePower * G_Globals.currentScreenShakeTime / G_Globals.totalScreenShakeTime

    size = size * 0.75 -- Reduce it a bit!

    G_Globals.screenShakeX = ((math.random() * size) - size / 2) -- <-- Using 'math.random' and not 'love.math.random' because it is purely visual
    G_Globals.screenShakeY = ((math.random() * size) - size / 2)
  end
end

---------------------------------
function G_updateChromaticAberration(dt)
  if G_Globals.currentChromaticAberrationTime > 0 then
    G_Globals.currentChromaticAberrationTime = G_Globals.currentChromaticAberrationTime - (1 * dt)
    if G_Globals.currentChromaticAberrationTime < 0 then G_Globals.currentChromaticAberrationTime = 0 end
    G_Globals.currentChromaticAberrationAmount = G_Globals.chromaticAberrationPower * G_Globals.currentChromaticAberrationTime / G_Globals.totalChromaticAberrationTime
  end
end
-----------------------
G_SoundLastPlayed = nil
G_SoundCache = {}

function G_playSound(name, pitch, volume)
  if G_NoSound then return end
  if G_PlayerDeaf and not G_Globals.alwaysPlay[name] then return end

  if G_SoundLastPlayed ~= name then
    G_SoundLastPlayed = name
  else
    return
  end

  local sound_path = "assets/sound/" .. name .. ".wav"
  local sound = G_SoundCache[name]

  if sound == nil then
    sound = love.sound.newSoundData(sound_path)
    G_SoundCache[name] = sound
  end

  pitch = pitch or 1
  volume = volume or 1
  volume = volume * G_SoundVolume
  TEsound.play(sound, 1, volume, pitch)
end

-----------------------
function G_playDelayedSampledSound(name, pitch, volume, delay)
  assert("Needs delay as 4th parameter")
  if not G_DelayedSampledSounds then G_DelayedSampledSounds = {} end
  G_DelayedSampledSounds[#G_DelayedSampledSounds + 1] = {name = name, pitch = pitch, volume = volume, delay = delay}
end

-----------------------
G_MaxSourceIndices = 6
G_SourceIndex = 1
G_SFXSources = {}
G_SFXRCache = {}

function G_playSFXRSound(name, volume, tag)
  if G_NoSound then return end
  if G_PlayerDeaf and not G_Globals.alwaysPlay[name] then return end

  if volume == 0 then return end
--  print("Playing SFXR:" .. name)
  volume = volume or 1
  volume = volume * G_SoundVolume

  if G_SoundLastPlayed ~= name then
    G_SoundLastPlayed = name
  else
    return
  end

  if tag then
    if G_SFXRSoundsPlaying[tag] then
      return
    end
  end

  local sounddata = G_SFXRCache[name]
  if sounddata == nil then
    local sound = sfxr.newSound()
    local str = G_SFXRSounds[name]
    if str == nil then
      assert(type(name) == "table", "Cannot play sound: " .. name .. " - playSFXRSound reqiuires a label or a table")
      str = name
    end
    sound:loadString(str, 1)
    sounddata = sound:generateSoundData()
    G_SFXRCache[name] = sounddata
    LogInfo("Caching new sound " .. name)
  end

  -- If this reusable source is blank, create a new one
  if G_SFXSources[G_SourceIndex] == nil then
    G_SFXSources[G_SourceIndex] = love.audio.newSource(sounddata)
  else
    G_SFXSources[G_SourceIndex]:release()
  end

  G_SourceIndex = G_SourceIndex + 1
  if G_SourceIndex > G_MaxSourceIndices then
    G_SourceIndex = 1
  end

  local source = love.audio.newSource(sounddata)
  source:setVolume(volume)
  source:play()
  if tag then
    G_SFXRSoundsPlaying[tag] = source
  end
end

-----------------------
function G_playDelayedSFXRSound(name, volume, tag, delay)
  assert("Needs delay as 4th parameter")
  if not G_DelayedSFXRSounds then G_DelayedSFXRSounds = {} end
  G_DelayedSFXRSounds[#G_DelayedSFXRSounds + 1] = {name = name, volume = volume, tag = tag, delay = delay}
end

--------------------------------
function G_updateSFXRSoundsPlaying()
  for tag, v in pairs(G_SFXRSoundsPlaying) do
    if not v:isPlaying() then
      G_SFXRSoundsPlaying[tag] = nil
    end
  end
end

--------------------------------
function G_takeScreenshot()
	love.graphics.captureScreenshot(PROJECT_NAME .. os.time() .. '.png')
	G_playSound("camera_click")
end

----------------------------------------------------------------------------------------------------------------
function G_fileIsFromLove(filename)
  return fs.pathIsFromLove(filename)
end

----------------------------------------------------------------------------------------------------------------
-- This is a weird function that looks to make sure it knows where a file has been loaded from
-- If a filename is identical in the Save and Game paths, it'll look for one in the Save path first
function G_copyFileRaw(filename, from_directory, to_directory)
  local src_path = from_directory .. "/" .. filename
  local dst_path = to_directory .. "/" .. filename

  if not G_fileIsFromLove(src_path) then
    -- Read it as data, rather than as a string
    local blob = fs.readData(src_path)
    fs.write(dst_path, blob)
  end
end

----------------------------------------------------------------------------------------------------------------
function G_copyDirectoryFromTo(from_directory, to_directory)
  assert(from_directory,  "Need a 'from' directory")
  assert(to_directory,    "Need a 'to' directory")
  if love.filesystem.getInfo(from_directory) == nil then return end

  LogInfo("Copying from " .. from_directory .. " to " .. to_directory)
  local st = love.timer.getTime()

  G_deleteDirectoryContents(to_directory)   -- Clear the target directory first

  local contents = love.filesystem.getDirectoryItems(from_directory)
  for _i, v in ipairs(contents) do
    G_copyFileRaw(v, from_directory, to_directory)
  end
  local et = love.timer.getTime()
  LogInfo("??? Copying took " .. tostring(et-st))
end

----------------------------------------------------------------------------------------------------------------
function G_copyFileFromTo(fn, from_directory, to_directory)
--  print("Copying " .. fn .. " from " .. from_directory .. " to " .. to_directory)
  local filename = from_directory .. "/" .. fn

  assert(love.filesystem.getInfo(filename), "No such filename as:" .. filename)

  local extension = tools.getFileExtension(filename)
  if extension == ".csv" or extension == ".png" or extension == ".sav" then
    G_copyFileRaw(fn, from_directory, to_directory)
  end
end
----------------------------------------------------------------------------------------------------------------
function G_copyFileFromToIfMissing(fn, from_directory, to_directory)
  if love.filesystem.getInfo(to_directory .. "./" .. fn) then return end
  G_copyFileFromTo(fn, from_directory, to_directory)
end

--------------------------------------------------------
-- Used purely by the editor
function G_copyDataDirectoryToLocal()
  local os_type = love.system.getOS( )
--  print("Copying Data Directory to Local")
  local dir = "data/currentworld/"
  local contents = love.filesystem.getDirectoryItems(dir)

  if #contents == 0 then
    LogInfo("No world data in 'current' directory to copy over 'local' directory")
    return
  end

  -- Clean out exploration and 'brightness' data before copying over
  for i, v in ipairs(worldData.data) do
    local filename = dir .. v.name .. ".png"
    if love.filesystem.getInfo(filename) then
      local image_data = love.image.newImageData(filename)
      -- Ensure the new images' GREEN channels ('has been seen' data) are all blanked appropriately when copied
      local w,h = image_data:getDimensions()
      for y=1, h do
        for x=1, w do
          local r,g,b = image_data:getPixel(x-1, y-1)
          image_data:setPixel(x-1, y-1, r,0,0,0)
        end
      end
      image_data:encode("png", dir .. v.name .. ".png")
    end
  end

  -- OSX
  if os_type == "OS X" then
    local str = ""
    str = 'cp -R '  .. G_Globals.macCurrentWorld         .. "/*.png " .. G_Globals.macLocalWorld  -- Copy the map files
    os.execute(str)
    str = 'cp -R '  .. G_Globals.macCurrentWorld         .. "/*.csv " .. G_Globals.macLocalWorld  -- Copy the table files
    os.execute(str)

    os.execute( 'cp -R '  .. G_Globals.macData         .. "/tile_atlas.png "       .. G_Globals.macLocal)  -- Copy the atlas files
    os.execute( 'cp -R '  .. G_Globals.macData         .. "/tile_atlas_data.txt "  .. G_Globals.macLocal)  -- Copy the atlas files

    -- Kill off the old dungeons so that they are NOT copied when a player starts a new game
    for i, v in ipairs(worldData.data) do
      if v.dungeonType ~= "fixed" then
        os.execute('rm '.. G_Globals.macLocalWorld.. "/" .. v.name .. ".png")
        os.execute('rm '.. G_Globals.macLocalWorld.. "/" .. v.name .. "Triggers.csv")
      end
    end
  end

  -- WINDOWS
  if os_type == "Windows" then
    local str = ""
    str = 'copy /Y '  .. G_Globals.windowsCurrentWorld         .. "\\*.png " .. G_Globals.windowsLocalWorld  -- Copy the map files
    os.execute(str)
    str = 'copy /Y '  .. G_Globals.windowsCurrentWorld         .. "\\*.csv " .. G_Globals.windowsLocalWorld  -- Copy the table files
    os.execute(str)

    os.execute('copy /Y '  .. G_Globals.windowsData         .. "\\tile_atlas.png "       .. G_Globals.windowsLocal)  -- Copy the atlas files
    os.execute('copy /Y '  .. G_Globals.windowsData         .. "\\tile_atlas_data.txt "  .. G_Globals.windowsLocal)  -- Copy the map files

    -- Kill off the old dungeons so that they are NOT copied when a player starts a new game
    for i, v in ipairs(worldData.data) do
      if v.dungeonType ~= "fixed" then
        os.execute('del '.. G_Globals.windowsLocalWorld.. "\\" .. v.name .. ".png")
        os.execute('del '.. G_Globals.windowsLocalWorld.. "\\" .. v.name .. "Triggers.csv")
      end
    end
  end
end

--------------------------------------------------------
function G_deleteDirectoryContents(dir)
  fs.removeDirectoryContents(dir)
end
---------------------------------
function G_deleteDirectoryContentsBeginningWith(dir, beginning)
  fs.removeDirectoryContents(dir, beginning)
end

---------------------------------
function G_setPrimaryAndSecondaryColours(hue1, hue2, hue3, sat)
  local r,g,b = tools.HSL(hue1, sat, 0.6)
  G_PrimaryColour = {r,g,b, 1}

  r,g,b = tools.HSL(hue2, sat, 0.5)
  G_SecondaryColour = {r,g,b, 1}

  r,g,b = tools.HSL(hue3, sat, 0.4)
  G_TertiaryColour = {r, g, b, 1}
end

---------------------------------
function G_drawExitButtonOnPanel(panel)
  local height = G_CategoryDisplayBarHeight
  local x = G_Globals.screenWidth - G_EdgeArcIconWidth
  local y = 0

--  G_ToggleUIBackgroundIcon = love.graphics.newImage("assets/sprites/toggle_ui_background_icon.png"); G_ToggleUIBackgroundIcon:setFilter("nearest", "nearest")

  love.graphics.setColor(G_SecondaryColour)
  love.graphics.draw(G_EscapeBackgroundIconTopRight, x, y)

  local x_offset = 0
  local y_offset = 2

  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.setFont(G_Globals.mainFont)

  local cap = "Esc"

  if G_JoystickOn then
      cap = G_JoystickToGlyph("Escape")
      x_offset = 0
      y_offset = 2
  end

   cap = cap .. " >"
  
  tools.drawFormattedOutlinedText(cap, x + x_offset, y_offset + y, G_EdgeArcIconWidth, "center")

  if G_MouseHandler.hasLabel(panel) then
      G_MouseHandler.addRegionWithLabelSubLabelAndRect(panel, "exit", {x1 = x, y1 = y, x2 = x + G_EdgeArcIconWidth, y2 = y + height})
  end
end


--------------------------------------------
function G_initialiseOptions()
  local sg = {}

  local default_show_keyboard = false
  if G_PlatformType == PLATFORM_TYPE.steamdeck or G_PlatformType == PLATFORM_TYPE.switch then
    default_show_keyboard = true
  end

  if G_PlatformType == PLATFORM_TYPE.switch then
    G_Options.isLeftHandUIOpen = false
  end

  sg.musicVolume        = G_MusicHandler.baseVolume or 0.8
  sg.soundVolume        = G_SoundVolume or 0.8
  sg.crtEmulation       = G_getCRTEmulation()
  sg.isFullscreen       = G_getIsFullscreen()
  sg.invertScroll       = G_getInvertScroll()
  sg.alwaysShowKeyboard = default_show_keyboard
  sg.photosensitivity   = G_getPhotosensitivity()
  sg.doNotFadeShortcuts = G_getDoNotFadeShortcuts()
  sg.isLeftHandUIOpen   = G_getIsLeftHandUIOpen()
  sg.tutorialsOn        = true
  sg.jukeboxTrack       = G_getJukeboxTrack()
  sg.noEdgeIcons        = G_getNoEdgeIcons()
  return sg
end
--------------------------------------------
function G_initialiseDungeonRunNumbers()
  local sg = love.filesystem.load(G_OptionsFilename)
  assert(sg, "No " .. G_OptionsFilename .. " file present")
  sg = sg()
  sg.dungeonGenerationCount = {}

  local root_dict = {}
  for _, world_data in ipairs(worldData.data) do
    if world_data.dungeonType then
      local split = tools.splitString(world_data.name, "-")
      local name = split[1]
      if #split == 2 then
        root_dict[name] = true
      end
    end
  end

  local root_names = {}
  for k, _ in pairs(root_dict) do
    root_names[#root_names + 1] = k
  end

  for _, v in ipairs(root_names) do
    sg.dungeonGenerationCount[v]           = 1
  end
  fs.write(G_OptionsFilename, serialize(sg)) -- puts the table as lua code table
end

--------------------------------------------
--function G_showDungeonGenerationInformation(name)
--  local wd = worldData.getWorldDataWithName(name)
--  if wd then
--    G_GeneratingDungeonName = wd.displayName or name
--  end
--end
--------------------------------------------
--function G_stopShowingDungeonGenerationInformation()
--  G_GeneratingDungeonName = ""
--end

--------------------------------------------
function G_drawLoadingText()
  if G_Loading then
    love.graphics.setColor(0,0,0,0.3)
    love.graphics.rectangle("fill", 0, -20 + G_Globals.screenHeight / 2, G_Globals.screenWidth, 44)
    love.graphics.setColor(1,1,1,1)
    love.graphics.printf("Loading..." , 0, -10 + G_Globals.screenHeight / 2, G_Globals.screenWidth, "center")
  end
end

--------------------------------------------
function G_getGlobalFadeFraction()
  return gFadeFraction
end
--------------------------------------------
function love.quit()
  if _steam ~= nil then
    _steam.shutdown()
  end
  if not G_SaveDisabled then
    GameState.current():quitGame() -- Edited to save the game as you quit
  end
  print("Thanks for playing Moonring! Come back soon!")
end

function love.run()
  -- Taken from https://love2d.org/wiki/love.run

	if love.load then love.load(love.arg.parseGameArguments(arg), arg) end

	-- We don't want the first frame's dt to include time taken by love.load.
	if love.timer then love.timer.step() end

	local dt = 0

  prof.startTick()

	-- Main loop time.
  return function()
    -- Process events.
    prof.instrumentSectionStart("love.run")
    if G_EnableGCManagement then
        -- print("Stopping GC")
        collectgarbage("stop")
        -- jit_gc.pause()
    end
    if love.event then
      love.event.pump()
      for name, a,b,c,d,e,f in love.event.poll() do
        if name == "quit" then
          if not love.quit or not love.quit() then
            return a or 0
          end
        end
        love.handlers[name](a,b,c,d,e,f)
      end
    end

    -- Update dt, as we'll be passing it to update
    if love.timer then dt = love.timer.step() end

    prof.instrumentSectionStart("love.update")
    -- Call update and draw
    if love.update then love.update(dt) end -- will pass 0 if love.timer is disabled

    prof.instrumentSectionEnd("love.update")

    if love.graphics and love.graphics.isActive() then
      love.graphics.origin()
      love.graphics.clear(love.graphics.getBackgroundColor())

      prof.instrumentSectionStart("love.draw")
      if love.draw then love.draw() end
      prof.instrumentSectionEnd("love.draw")

      prof.endTick()
      prof.draw()
      prof.startTick()
      prof.instrumentSectionStart("love.present")
      love.graphics.present()
      prof.instrumentSectionEnd("love.present")
    end

    if G_EnableGCManagement then
      prof.instrumentSectionStart("GC")
      local gc_mem = collectgarbage("count") / 1024
      if gc_mem > 300 then
          print("Full GC collection")
          collectgarbage("collect")
      else
          collectgarbage("step", 20)
      end
      prof.instrumentSectionEnd("GC")
    end

    if love.timer then love.timer.sleep(0.001) end
    prof.instrumentSectionEnd("love.run")
	end
end

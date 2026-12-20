G_Globals = {}

local fs = require "fs"

----------------------------------------------------------------------------
local bitser = require "library.bitser"

G_cache = {}
G_cacheKills = {}
function G_getFromCacheIfPossible(path)
  local extension = tools.getFileExtension(path)

  if G_cache[path] == nil then
    if extension == ".csv" then
      local alt_filename = string.sub(path, 1, -5) .. " - Sheet1.csv"
      local file = fs.read(alt_filename)
      if file == nil then
        file = fs.read(path)
      end

      G_cache[path] = file -- This will need to be translated into a table using the CSVLoader
    elseif extension == ".png" then
      G_cache[path] = love.image.newImageData(path)
    elseif extension == ".sav" then
      local f = fs.read(path)
      assert(f, "No such file as: " .. path)
      local data,err = bitser.loads(f)
      if err ~= nil then
        LogInfo("Could not load: " .. path)
        return
      end
      G_cache[path] = data
    end
  end

  if extension == ".csv" then
    return G_cache[path]
  elseif extension == ".png" then
    return G_cache[path]:clone()
  end

  return G_cache[path]
end
---------------------------------------------
function G_putIntoCacheIfPossible(path, data)
  local extension = tools.getFileExtension(path)
  if extension == ".csv" then
    G_cache[path] = data
  elseif extension == ".png" then
    G_cache[path] = data:clone()
  else -- Usually .sav files
    G_cache[path] = data
  end
end

---------------------------------------------
-- Dumps the cache to disk
-- Does NOT delete items that were removed from the cache, but perhaps it should?
function G_syncCache()
  for filename, data in pairs(G_cache) do
    local extension = tools.getFileExtension(filename)
    if extension == ".csv" then
      fs.write(filename, data)
    elseif extension == ".png" then
      data:encode("png", filename)
    elseif extension == ".sav" then
      fs.write(filename, bitser.dumps(data))
    end
  end

  for k, _ in pairs(G_cacheKills) do
    fs.remove(k)
  end
end
--------------------------------------------
function G_copyCacheFromPathToPath(path1, path2)
  for filename, data in pairs(G_cache) do
    if filename:match(path1) == path1 then -- Found a match
      local new_filename = filename:sub(#path1+1)
      new_filename = path2 .. new_filename

      G_putIntoCacheIfPossible(new_filename, data)
    end
  end
end
--------------------------------------------
function G_deleteCachePath(path)
  for filename, data in pairs(G_cache) do
    if filename:match(path) == path then -- Found a match
      G_cache[path] = nil
      G_cacheKills[path] = nil
    end
  end
end

--------------------------------------------
function G_deleteCacheItem(path)
  G_cache[path] = nil
  G_cacheKills[path] = true
end

--------------------------------------------
G_Keyboard        = require "library.keyboard_handler"
G_Input           = require "library.input_manager"
G_VirtualKeyboard = require "virtual_keyboard"

G_MAX_HEALTH  = 400
G_MAX_POISE   = 200
G_TEST_DUNGEONS = false

G_DungeonKillFilename = "levelKillList.txt"
G_KeyRemapFilename = "key_remap.txt"

-------------------------------------------
G_Options = {}
G_Options.isFullscreen = false
G_Options.crtEmulation = true
G_Options.tutorialsOn = true
G_Options.invertScroll = true
G_Options.photosensitivity = false
G_Options.doNotFadeShortcuts = true
G_Options.isLeftHandUIOpen = false
G_Options.noEdgeIcons = false
G_Options.alwaysShowKeyboard = false
-------------------------------------------

G_Globals.minimalistStatusEffectIconYStart = 236
G_Globals.sneakSpeedModifier = 0.5
G_Globals.screenOffsetKludge = 0

G_Globals.musicFolder = "music/"

G_Globals.stairKeyText = "Stair Key"
G_Globals.endlessDungeonLength = 100

-- The FIRST track here is very important: it becomes the main theme of the game!
G_Globals.musicFiles = {"TitleScreen.xm", "LordOfTreesBoss.xm", "BloodyTwinsBoss.xm", "JesterBoss.it",
                        "Westrim.xm", "Darkmere.xm", "Stormwood.xm", "Northrim.xm", "Wolfwood.xm",
                        "Sleathenwood.xm", "ValleyOfDust.xm", "Roche.it", "RocheIsle.xm",
                        "Ambient.it", "Ambient2.it", "Thought.it", "Depths.it", "Mystery.it",
                        "Aura.it", "Creep.it", "Mirror.it", "Thrones.xm", "BadEnding.xm",
                        "FinalSequence.xm","Overworld.xm", "Henge.xm", "Ruins.xm",
                        "Temples.xm", "Capital.xm", "Witches.xm", "Dust.xm",
                        "Yarrow.xm", "Dungeon01.xm", "Dungeon02.xm", "Dungeon03.xm",  "Dungeon04.xm",
                        "Dungeon05.xm", "Dungeon06.xm", "Dungeon07.xm", "Dungeon08.xm", "Dungeon09.it",
                        "Dungeon10.xm","BossBattle.xm", "GameOver.xm", "Victory.xm", "VictoryShort.xm",
                        "AtSea.xm", "Steps.it", "Fog.it", "nothing.it",
                        "sampledungeon.it", "downbelow.it", "Glory.it", "Boss.it"}

G_Globals.dungeonMusicFiles = {
                        "Ambient.it", "Ambient2.it", "Thought.it", "Depths.it", "Mystery.it",
                        "Aura.it", "Creep.it", "Mirror.it",
                        "Dungeon01.xm", "Dungeon02.xm", "Dungeon03.xm",  "Dungeon04.xm",
                        "Dungeon05.xm", "Dungeon06.xm", "Dungeon07.xm", "Dungeon08.xm", "Dungeon09.it",
                        "Dungeon10.xm",
                        "Steps.it", "Fog.it", "nothing.it",
                        "sampledungeon.it", "downbelow.it", "Glory.it"}



G_Globals.finalMusic     = "FinalSequence.xm"
G_Globals.badEndingMusic = "BadEnding.xm"
G_Globals.throneMusic    = "Thrones.xm"


---@enum EDungeonMaskLayout
DUNGEON_MASK_LAYOUT   = {
  clear               = "clear",
  generate            = "generate",
  generateMedium      = "generateMedium",
  complex             = "complex",
  centerHole          = "centerHole",
  centerHoleMedium    = "centerHoleMedium",
  mediumRing          = "mediumRing",
  largeRing           = "largeRing",
  smallCircle         = "smallRing",
  mediumCircle        = "mediumCircle",
  largeCircle         = "largeCircle",
  noCorners           = "noCorners",
  small               = "small",
  smallNibbled01      = "smallNibbled01",
  smallNibbled02      = "smallNibbled02",
  smallNibbled03      = "smallNibbled03",
  smallNibbled04      = "smallNibbled04",
  tiny                = "tiny",
  test                = "test",
  cross               = "cross",
  crossMedium         = "crossMedium",
  asymmetric01        = "asymmetric01",
  asymmetric02        = "asymmetric02",
  asymmetric03        = "asymmetric03",
  asymmetric04        = "asymmetric04",
  asymmetric05        = "asymmetric05",
  asymmetric06        = "asymmetric06",
  asymmetric07        = "asymmetric07",
  asymmetric08        = "asymmetric08",
  asymmetric09        = "asymmetric09",
  asymmetric10        = "asymmetric10",
  asymmetricMedium01  = "asymmetricMedium01",
  asymmetricMedium02  = "asymmetricMedium02",
  asymmetricMedium03  = "asymmetricMedium03",
  asymmetricMedium04  = "asymmetricMedium04",
  asymmetricMedium05  = "asymmetricMedium05",
  asymmetricMedium06  = "asymmetricMedium06",
  asymmetricMedium07  = "asymmetricMedium07",
  asymmetricMedium08  = "asymmetricMedium08",
  asymmetricMedium09  = "asymmetricMedium09",
  asymmetricMedium10  = "asymmetricMedium10",
}

G_Globals.compareFilesBeforeWrite = true

G_Globals.actorTypeToRole = {}
G_Globals.actorTypeToRole["priest"]     = "priest"
G_Globals.actorTypeToRole["guard"]      = "guard"
G_Globals.actorTypeToRole["trader"]     = "trader"
G_Globals.actorTypeToRole["mercenary"]  = "sellsword"
G_Globals.actorTypeToRole["villager"]   = "villager"
G_Globals.actorTypeToRole["doppelganger"]   = "petitioner"

G_Globals.economyKludge = 32
G_Globals.maxYellTime = 30
G_Globals.maxBrazierSets = 8 -- How many sets of braziers are there? This is used in situations where multiple braziers must be on for an event to occur
G_Globals.maxTilesRecorded = 8
G_Globals.maxDirectionsRecorded = 8
G_Globals.playerMoves = 0
G_Globals.startLevel = "Yarrow"
G_Globals.startX = 26
G_Globals.startX = 26
G_Globals.startY = 58

G_Globals.noCommentResponse = "No response."

G_Globals.overworldNoise = "data/tiled_noise_overworld.png"
G_Globals.zoomNoise = "data/tiled_noise_zoom.png"

G_Globals.songs = {}
G_Globals.songs["deathly"]   = "a {col1}deadly {white}song"
G_Globals.songs["flame"]     = "a song of {col1}fire{white}"
G_Globals.songs["mad"]       = "a {col1}maddening {white}song"
G_Globals.songs["torpor"]    = "a {col1}depressing {white}song"
G_Globals.songs["bleed"]     = "a {col1}bloody {white}song"
G_Globals.songs["blind"]     = "a {col1}dark {white}song"
G_Globals.songs["stun"]      = "a {col1}confusing {white}song"
G_Globals.songs["poison"]    = "a {col1}venomous {white}song"
G_Globals.songs["negation"]  = "a {col1}debilitating {white}song"
G_Globals.songs["rot"]       = "a {col1}rotten {white}song"

G_Globals.songStatusEffectStrength = {}
G_Globals.songStatusEffectStrength["deathly"]  = 0.06 -- Ignored, as it is handled elsewhere due to not being a status effect
G_Globals.songStatusEffectStrength["flame"]    = 0.06
G_Globals.songStatusEffectStrength["rot"]      = 0.07
G_Globals.songStatusEffectStrength["blind"]    = 0.06
G_Globals.songStatusEffectStrength["mad"]      = 0.1
G_Globals.songStatusEffectStrength["torpor"]   = 0.06
G_Globals.songStatusEffectStrength["bleed"]    = 0.06
G_Globals.songStatusEffectStrength["stun"]     = 0.12
G_Globals.songStatusEffectStrength["poison"]   = 0.06
G_Globals.songStatusEffectStrength["negation"] = 0.12

G_Globals.colourSets = {}
G_Globals.colourSets["default"] = {hue1 = .50,  hue2 = 0.08,  hue3 = 0.00, saturation = 0.7}
G_Globals.colourSets["1"]       = {hue1 = .60,  hue2 = 0.30,  hue3 = 0.79, saturation = 0.5} -- Purple-Green/Blue
G_Globals.colourSets["2"]       = {hue1 = .50,  hue2 = 0.08,  hue3 = 0.00, saturation = 0.7} -- Red-Orange/Cyan
G_Globals.colourSets["3"]       = {hue1 = .02,  hue2 = 0.16,  hue3 = 0.73, saturation = 0.5} -- Indigo-Yellow/Pink
G_Globals.colourSets["4"]       = {hue1 = .93,  hue2 = 0.82,  hue3 = 0.67, saturation = 0.5} -- Blue-Magenta/Pink
G_Globals.colourSets["5"]       = {hue1 = .71,  hue2 = 0.43,  hue3 = 0.97, saturation = 0.5} -- Pink-Turquoise/Indigo
G_Globals.colourSets["6"]       = {hue1 = .46,  hue2 = 0.78,  hue3 = 0.60, saturation = 0.4} -- Red-Orange/Cyan
G_Globals.colourSets["7"]       = {hue1 = .59,  hue2 = 0.83,  hue3 = 0.21, saturation = 0.5} -- Green-Purple/Blue
G_Globals.colourSets["8"]       = {hue1 = .73,  hue2 = 0.54,  hue3 = 0.18, saturation = 0.6} -- Blue-Yellow/Purple
G_Globals.colourSets["9"]       = {hue1 = .18,  hue2 = 0.31,  hue3 = 0.57, saturation = 0.5} -- Blue-Green/Yellow
G_Globals.colourSets["10"]      = {hue1 = .15,  hue2 = 0.60,  hue3 = 0.00, saturation = 0.5} -- Red-Blue/Yellow
G_Globals.colourSets["11"]      = {hue1 = .15,  hue2 = 0.49,  hue3 = 0.68, saturation = 0.5} -- Indigo-Cyan/Yellow -- Yarrow Dungeon
G_Globals.colourSets["12"]      = {hue1 = .92,  hue2 = 0.36,  hue3 = 0.58, saturation = 0.5} -- Blue-Green/Pink
G_Globals.colourSets["13"]      = {hue1 = .13,  hue2 = 0.90,  hue3 = 0.16, saturation = 0.5} -- Blue-Green/Cyan

G_Globals.colourSets["14"]      = {hue1 = .51,  hue2 = 0.24,  hue3 = 0.74, saturation = 0.5} -- Garden of Lorelei
G_Globals.colourSets["15"]      = {hue1 = .06,  hue2 = 0.35,  hue3 = 0.85, saturation = 0.5} -- Necropolis
G_Globals.colourSets["16"]      = {hue1 = .12,  hue2 = 0.78,  hue3 = 0.58, saturation = 0.9} -- Jest
G_Globals.colourSets["17"]      = {hue1 = .37,  hue2 = 0.06,  hue3 = 0.71, saturation = 0.5} -- Repository
G_Globals.colourSets["18"]      = {hue1 = .74,  hue2 = 0.44,  hue3 = 0.87, saturation = 0.5} -- Tower of Veils
G_Globals.colourSets["19"]      = {hue1 = .89,  hue2 = 0.43,  hue3 = 0.73, saturation = 0.8} -- Lament


--gGlobals.startX = 57 -- Start over the top of the dungeon in Yarrow
--gGlobals.startY = 35

G_Globals.maxBasicDungeonCreatures = 30 --125 -- 25
G_Globals.chanceOfOverflowCreatureBeingSummoned = 0.1
G_Globals.sleathenX = 294
G_Globals.sleathenY = 206

G_Globals.defaultZoomX = 48
G_Globals.defaultZoomY = 48

G_Globals.dungeonTestStartLevel = "Overworld"
G_Globals.dungeonTestStartX = 335--238--335 -- 265
G_Globals.dungeonTestStartY = 226--169--226 --242

-- gGlobals.dungeonTestStartX, gGlobals.dungeonTestStartY = 61,   154 -- Near a henge

G_Globals.bossTestStartLevel = "dungeon1-07" --"Overworld"
G_Globals.bossTestStartX = 48
G_Globals.bossTestStartY = 61

G_ChunkSize = 32
G_MapSize = 3 * G_ChunkSize
G_OverworldWidth = 512
G_OverworldHeight = 512

G_Globals.creatureSubChunkSize = 12 -- How large are the ghetto-quad-tree chunks? Needs to be large enough to NOT have creatures we need to act off-screen going dormant
G_Globals.creatureSubChunkMaxX = math.ceil(G_MapSize / G_Globals.creatureSubChunkSize)
G_Globals.creatureSubChunkMaxY = math.ceil(G_MapSize / G_Globals.creatureSubChunkSize)

G_MaxAchievementValue = 100000
G_Globals.supportedCharacters       = ' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`' .. 'abcdefghijklmnopqrstuvwxyz{|}~'

G_Globals.keyConsole1    = "`"
G_Globals.keyConsole2    = "="
G_Globals.keyConsole3    = "f8"
G_Globals.keySafetyMode  = "f"
G_Globals.keyMap         = "m"
G_Globals.keyCharacter   = "c"
G_Globals.keyInventory   = "i"
G_Globals.keyNotes       = "n"
G_Globals.keyGods        = "g"
G_Globals.keyHelp        = "h"
G_Globals.keyWait        = "space"
G_Globals.keyRanged      = "r"
G_Globals.keyStealth     = "q"
G_Globals.keyOptions     = "o"
G_Globals.keySwap        = "x"
G_Globals.keyNextTarget  = "tab"
G_Globals.keyPause       = "p"
G_Globals.keyYell        = "y"
G_Globals.keyTotalTextStack = "t"
G_Globals.keyEnter       = "e"
G_Globals.keyUp          = "w"
G_Globals.keyDown        = "s"
G_Globals.keyLeft        = "a"
G_Globals.keyRight       = "d"
G_Globals.keyToggleUI    = "u"
G_Globals.keyStartGame   = "space"
G_Globals.keyTopMenu     = "escape"

G_Globals.madnessStrings =
{
  "那些樹在盯著我看！",
  "咕咕噠！我聽起來像隻母雞。",
  "起司！現在就要！",
  "我就是死神！吼嗚！",
  "哎咿。嘻嘻嘻嘻。啊哈——",
  "一切都不是表面看起來那樣。",
  "不要水！不！水！",
  "別過來，小鴨子！不要！",
  "我瘋了嗎？瘋了嗎我？",
  "愛並不是答案。",
  "閉嘴，青苔。給我閉嘴！",
  "風在啃食我的骨頭！",
  "我的頭骨嚐起來美味嗎？",
  "我從來沒撫摸過自己的內臟。",
  "神明？不。你蹦蹦跳跳地跑走了。",
  "一隻蒼蠅！真美味。",
  "啊哈哈哈 哈哈哈哈 哈！",
  "放我出這個木桶！",
  "到處都是小雞！",
  "我的泰迪熊在哪裡？",
  "克蘇魯發糖！",
  "伊阿·潘神！",
  "這是什麼怪物？",
  "呱？",
  "吃綠色果凍的時間到了！",
  "給我來份大份的！",
  "舔那隻獾！",
  "嗚—— 嗚—— 嗚——！",
  "我的手好臭！",
  "哎呀呀呀！",
  "你就在那兒啊，我的宿敵！",
  "我看見眾神了！",
  "我的身體被蒼蠅控制了！",
  "派！我願用整個王國換一個派！",
  "嘿。你。就是你！",
  "我沒瘋。瘋的是你！",
  "我到底是怎麼把那個塞進去的？",
  "我的手看起來扭來扭去的！",
  "這顏色聞起來真臭！",
  "原來如此！我現在全明白了！",
  "還有別人聞到烤吐司的味道嗎？",
  "鳥類根本不是真的！",
  "你其實並不存在！",
  "米姆西·泥巴褲先生！",
  "跳吧跳吧跳吧……",
  "這真是史上最好笑的笑話，死神先生！",
  "我們絕不容許這種事，嘎嘎先生。",
  "呱呱呱！",
  "我的腳熟透了！",
  "這個世界是真的嗎？",
  "來啊，想單挑嗎？！",
  "你們全部一起上吧！",
  "哇哈哈哈哈哈！",
}

G_MaxMapAnnotations = 100
G_jukeboxTrack = 0

G_Globals.endlessDungeonText    = "{col1}警告！{white}\n此處為{col2}巨卵（The Egg）{white}。\n一旦進入，大門將會上鎖。\n前方有 {col2}100 層{white}試煉等著你！\n你必須擊敗其{col2}守護者{white}才能離開！\n若你不幸陣亡，地城將會重新構築。\n\n你確定要進入嗎？"
G_Globals.miniDungeonText       = "{col1}警告！{white}\n此處為一座{col2}地城{white}。\n一旦進入，大門將會上鎖。\n你必須找到一把{col2}萬能鑰匙{white}才能離開！\n若你不幸陣亡，地城將會重新構築。\n\n你確定要進入嗎？"
G_Globals.relicDungeonText      = "{col1}警告！{white}\n此處為一座{col2}聖物地城{white}。\n一旦進入，大門將會上鎖。\n你必須擊敗其{col2}聖物守護者{white}才能離開！\n若你不幸陣亡，地城將會重新構築。\n\n你確定要進入嗎？"
G_Globals.tetherDungeonText     = "{col1}警告！{white}\n此處為{col2}繫縛地城{white}。\n一旦進入，大門將會上鎖。\n你必須擊敗{col2}繫縛者{white}才能離開！\n\n你確定要進入嗎？"
G_Globals.tetherDungeonDone     = "{col1}警告！{white}\n隨著{col2}繫縛者{white}被擊敗，\n入口已不再開啟。"

G_Globals.arenaText             = "{col1}警告！{white}\n這道活板門會讓你墜入下一層。\n這是一趟{col2}單程之旅{white}！\n\n無論如何都要繼續前進嗎？"
G_Globals.bossText              = "{col1}警告！{white}\n這座階梯通往一位{col2}聖物守護者{white}。\n一旦進入，大門將會上鎖，唯有使用地城的\n{col2}萬能鑰匙{white}才能重新開啟！\n\n你確定要進入嗎？"
G_Globals.endlessBossText       = "{col1}警告！{white}\n這道艙門通往本座地城的\n{col2}最終試煉{white}。\n一旦下去便無法回頭。\n\n你確定要進入嗎？"

G_Globals.tetherBossText        = "{col1}警告！{white}\n這道活板門將引領你走向{col2}厄運{white}。\n\n你確定要進入嗎？"
G_Globals.traderHateTextArray   = {"滾開！", "我不會跟你做任何買賣！", "惡犬！", "蠢豬！", "混帳！", "山羊養的雜種！", "……"}
G_Globals.traderMadTextArray   = {"呱！", "鵝群！", "濕漉漉！", "？？？", "發生什麼事了？", "咻——！", "咚！", "嗚——！"}

G_Globals.trapTypeChoices = {["trapdoor"] = 20, ["spikes"] = 20, ["flame"] = 20, ["amber"] = 20, ["stun"] = 20, ["torpor"] = 20, ["rot"] = 20, ["blind"] = 20, ["poison"] = 10 }--, ["explosion"] = 20}
G_Globals.gasTrapTypeData = {}
G_Globals.gasTrapTypeData["stun"]          = {name = "stun",     weapon = "stun_element"}
G_Globals.gasTrapTypeData["torpor"]        = {name = "torpor",   weapon = "torpor_element"}
G_Globals.gasTrapTypeData["blind"]         = {name = "blinding", weapon = "blind_element"}
G_Globals.gasTrapTypeData["rot"]           = {name = "cloud of spores",    weapon = "rot_gas_element"}
G_Globals.gasTrapTypeData["poison"]        = {name = "poison",   weapon = "poison_element"}
G_Globals.gasTrapTypeData["player_poison"] = {name = "poison",   weapon = "poison_element"}
G_Globals.gasTrapTypeData["player_torpor"] = {name = "torpor",   weapon = "torpor_element"}

--gGlobals.gasTrapTypeData["flame"]  = {name = "burn_up",  weapon = "rot_element"}

G_Globals.trapNames = {}
G_Globals.trapNames["trapdoor"]  = "a trapdoor"
G_Globals.trapNames["spikes"]    = "a spike trap"
G_Globals.trapNames["flame"]     = "a flame trap"
G_Globals.trapNames["amber"]     = "an amber trap"
G_Globals.trapNames["stun"]      = "a stun trap"
G_Globals.trapNames["torpor"]    = "a torpor trap"
G_Globals.trapNames["rot"]       = "a rot trap"
G_Globals.trapNames["blind"]     = "a blind trap"
G_Globals.trapNames["poison"]    = "a poison trap"
G_Globals.trapNames["player_poison"]    = "a poison trap"
G_Globals.trapNames["player_torpor"]    = "a torpor trap"
G_Globals.trapNames["summon"]     = "a summoning sigil trap"

G_Globals.isTrapAvoidable = {}
G_Globals.isTrapAvoidable["trapdoor"]  = false
G_Globals.isTrapAvoidable["spikes"]    = true
G_Globals.isTrapAvoidable["flame"]     = true
G_Globals.isTrapAvoidable["amber"]     = true
G_Globals.isTrapAvoidable["stun"]      = true
G_Globals.isTrapAvoidable["torpor"]    = true
G_Globals.isTrapAvoidable["rot"]       = true
G_Globals.isTrapAvoidable["blind"]     = true
G_Globals.isTrapAvoidable["poison"]       = true
G_Globals.isTrapAvoidable["player_poison"] = false
G_Globals.isTrapAvoidable["player_torpor"] = false
G_Globals.isTrapAvoidable["summon"] = false

G_Globals.trapToTile = {}
G_Globals.trapToTile["trapdoor"]  = nil
G_Globals.trapToTile["spikes"]    = nil
G_Globals.trapToTile["flame"]     = nil
G_Globals.trapToTile["amber"]     = nil
G_Globals.trapToTile["stun"]      = nil
G_Globals.trapToTile["torpor"]    = nil
G_Globals.trapToTile["rot"]       = nil
G_Globals.trapToTile["blind"]     = nil
G_Globals.trapToTile["poison"]       = nil
G_Globals.trapToTile["player_poison"] = nil
G_Globals.trapToTile["player_torpor"] = nil
G_Globals.trapToTile["summon"] = "summonSigilOff"

G_Globals.keystrokeVolume = 0.6

G_Globals.amberLowThresholdFraction      = 0.75 -- 89 --0.999999--89 -- 0.8  -- How 'bright' does a pixel have to be before it is considered 'Amber' (higher means less amber)
G_Globals.amberHighThresholdFraction     = 0.7 -- 0.75
G_Globals.amberZoomLowThresholdFraction  = 0.55 -- How 'bright' does a pixel have to be before it is considered 'Amber' (higher means less amber)
G_Globals.amberZoomHighThresholdFraction = 0.49

G_Globals.maxFallingTime = 6
G_Globals.fallingSpeed = 0.15
G_Globals.numberOfNonSkeletonKeys = 9

----------------------------------------------------
G_Globals.healthIncreaseAmount = 5
G_Globals.energyIncreaseAmount = 5
G_Globals.statIncreaseAmount = 5

----------------------------------------------------
G_Globals.overallActorYOffset = 8
G_Globals.spriteScale = 2
G_Globals.tilesWide = 18
G_Globals.tilesHigh = 18
G_Globals.tileSize = 24 * G_Globals.spriteScale
G_Globals.halfTileSize = G_Globals.tileSize / 2
G_Globals.halfTileScreenWidth  = math.floor(G_Globals.tilesWide / 2)
G_Globals.halfTileScreenHeight = math.floor(G_Globals.tilesHigh / 2)
G_Globals.noUITilesWide = 28
G_Globals.noUIHalfTileScreenWidth = math.floor(G_Globals.noUITilesWide / 2)

G_Globals.highGroundViewAddition = 2
G_Globals.monsterCullDistance = math.floor((G_Globals.tilesWide / 2) * 1.5)
G_Globals.zoomLevels           = {2, 16}--, 16}
G_Globals.zoomMoveSteps        = {10, 2}--, 2}
G_Globals.snapDistanceForZoom  = {10, 4}

G_Globals.skillFactions   = {            "greatForestWolf", "deathsHarlequin", "lordsOfDust", "ladyOfTheSanguineMoon", "blindAngels", }

G_Globals.godData = {}
G_Globals.godData["balance"]                =   {name = "The Law of Balance",                icon = "faction_1", restrictions = "", boon = ""}
G_Globals.godData["greatForestWolf"]        =   {name = "The Great Forest Wolf",             icon = "faction_4", restrictions = "Fleeing from enemies",                                       stat = "Strength - suffer fewer knockbacks and gain heavy-weapon use",          boon = "Rage - Poise still regenerates when Engaged and grants Frenzy at zero",             shortStat = "Strength"}
G_Globals.godData["deathsHarlequin"]        =   {name = "Death's Harlequin",                 icon = "faction_5", restrictions = "Using melee weapons that aren't a pin, dagger or rapier",    stat = "Finesse - improves stealth, dodging, lockpicking and trap avoidance",   boon = "Frolic - move faster when Mad",                                                     shortStat = "Finesse"}
G_Globals.godData["lordsOfDust"]            =   {name = "The Lords of Dust",                 icon = "faction_6", restrictions = "Using potions or ointments",                                 stat = "Intellect - boosts wand damage and reduces item repair costs",          boon = "Tinkering - all magical items are identified, more durable, and repairable",        shortStat = "Intellect"}
G_Globals.godData["ladyOfTheSanguineMoon"]  =   {name = "Our Lady of the Sanguine Moon",     icon = "faction_3", restrictions = "Using anything other than blood to sate your hunger",        stat = "Perception - increases trap detection, sight, range and accuracy",      boon = "Witchcraft - blood phials are food and potion brewing costs are halved",          shortStat = "Perception"}
G_Globals.godData["blindAngels"]            =   {name = "The Blind Angels",                  icon = "faction_2", restrictions = "Attacking allies or the unprepared",                         stat = "Endurance - carry and wear more without slowing down",                  boon = "Blind Faith - Automatic LifeSight and increased Block when blind",                   shortStat = "Endurance"}

G_Globals.godEnemies = {}
G_Globals.godEnemies ["greatForestWolf"]        = "deathsHarlequin"
G_Globals.godEnemies ["deathsHarlequin"]        = "lordsOfDust"
G_Globals.godEnemies ["lordsOfDust"]            = "ladyOfTheSanguineMoon"
G_Globals.godEnemies ["ladyOfTheSanguineMoon"]  = "blindAngels"
G_Globals.godEnemies ["blindAngels"]            = "greatForestWolf"

-- These flags being set alters your standing with towns allied to these gods by a certain amount
G_Globals.factionImprovingProperties = {}
G_Globals.factionImprovingProperties["greatForestWolf"]       = {"relic_1",   "killed_sleathen"}
G_Globals.factionImprovingProperties["deathsHarlequin"]       = {"relic_2",   "unlocked_jest_key"}
G_Globals.factionImprovingProperties["lordsOfDust"]           = {"relic_3",   "locus_device"}
G_Globals.factionImprovingProperties["ladyOfTheSanguineMoon"] = {"relic_4",   "witch_solvent"}
G_Globals.factionImprovingProperties["blindAngels"]           = {"relic_5",   "tower_keys"}

G_Globals.baseTick                   = 1
G_Globals.doorOrGateOpenTicks        = 60

G_Globals.meleeRecoilShudderSize = 0.5

G_Globals.bobAmount                        = 5
G_Globals.leftDirectionHandWeaponXOffset   = -24
G_Globals.rightDirectionHandWeaponXOffset  = 4
G_Globals.handWeaponYOffset = -4
G_Globals.helmetYOffset = -23

G_Globals.hueOffsetFraction = 0.3
G_Globals.primarySaturation = 0.5
G_Globals.secondarySaturation = 0.4
G_Globals.primaryValue = 0.5
G_Globals.secondaryValue = 0.5

G_Globals.scale               = 1
G_FontStep                    = 24

G_FactionIconY                    = 136
G_FactionIconHeight               = 52--54
G_FactionIconWidth                = 54

G_StatusIconWidth                 = 54
G_StatusIconHeight                = 64

G_NumberOfSkillBindings = 10

G_Globals.skillIconTextBottomDistance = 9
G_Globals.skillIconWidth = 58
G_Globals.skillIconHeight = 88

G_StatusLineHeight           = 0--24

-- Standard is 1920/1080

G_Kludge = 36 + 100

G_BigScreen = true

G_ScreenWidthExpansionKludge = 0
G_Globals.pixelWidth          = 1026 + G_Kludge

if G_BigScreen then
  G_Globals.pixelWidth          = 1280 -- 1026 + G_Kludge
  G_ScreenWidthExpansionKludge  = 118
end

G_Globals.pixelHeight         = math.floor(720 + G_StatusLineHeight + 1)
G_Globals.screenWidth         = G_Globals.pixelWidth -- Overwritten at some point
G_Globals.screenHeight        = G_Globals.pixelHeight

G_Globals.halfScreenWidth         = math.floor(G_Globals.pixelWidth / 2) -- Overwritten at some point
G_Globals.halfScreenHeight        = math.floor(G_Globals.pixelHeight / 2)

G_Globals.statusIconY = G_FactionIconY + G_FactionIconHeight + 2

G_Globals.skillIconY = -12 +  G_Globals.pixelHeight - G_Globals.skillIconHeight * 3

G_Globals.totalTextBoxStackX = 3
G_Globals.totalTextBoxStackY = 1
G_Globals.totalTextBoxStackHeight = G_Globals.screenHeight - 30
G_Globals.totalTextBoxStackWidth = G_Globals.screenWidth - 6

G_Globals.panelTitleBoxDepth = 26

G_Globals.maxInventoryLines = 28

G_Globals.scrollBarWidth = 20

G_Globals.rainVolume = 0.06
G_Globals.seaVolume = 0.1
G_Globals.statusTurretVolume = 0
G_Globals.bellVolume = 0

G_Globals.maxStatusTurretSoundVolume = 0.5
G_Globals.maxBellSoundVolume = 1

G_JoystickTargetingLineSize = 300

G_EdgeArcIconWidth = 68
G_CategoryDisplayBarHeight = 28

G_OpenLeftHandPanelIconWidth = 54
G_OpenLeftHandPanelIconHeight = 50

G_BottomIconHeight = 44
G_RightHandIconWidth = 64

G_WorldDisplayX      = G_ScreenWidthExpansionKludge + 307 + G_Kludge--270
G_WorldDisplayY      = G_StatusLineHeight + 1
G_WorldDisplayWidth  = (G_Globals.tilesWide-3) * G_Globals.tileSize
G_WorldDisplayHeight = (G_Globals.tilesHigh-3) * G_Globals.tileSize
G_WorldDisplayPadding = 0
G_WorldDisplayMidX = G_WorldDisplayX + math.floor(G_WorldDisplayWidth / 2)
G_WorldDisplayMidY = G_WorldDisplayY + math.floor(G_WorldDisplayHeight / 2)

G_FullMapDisplayX            = G_WorldDisplayX + G_WorldDisplayWidth + G_WorldDisplayPadding
G_FullMapDisplayY            = G_WorldDisplayY

G_CharacterDisplayWidth    = G_WorldDisplayX-3
G_CharacterDisplayHeight   = G_Globals.pixelHeight-2
G_MiniMapDisplayWidth      = G_TextBoxStackDisplayWidth
G_MiniMapDisplayHeight     = G_TextBoxStackDisplayWidth

G_NoGUIWorldOffsetX = -8
G_WithGUIWorldOffsetX = math.floor(G_CharacterDisplayWidth/2)-9

G_PanelPadding = 4
G_CharacterDisplayX        = 1
G_CharacterDisplayY        = 1

G_MoonDisplayWidth = G_CharacterDisplayWidth - 2
G_MoonDisplayHeight = 26

G_TextBoxStackDisplayWidth       = G_CharacterDisplayWidth - 6--gGlobals.pixelWidth - (gWorldDisplayX + gWorldDisplayWidth)-5
G_TextBoxStackDisplayHeight      = 255 - 64
G_EditorTextBoxStackDisplayHeight = 208
G_TextBoxStackDisplayX           = 4
G_TextBoxStackDisplayY           = 189 + 64

G_InventoryDisplayX        = G_WorldDisplayX
G_InventoryDisplayY        = 1
G_InventoryDisplayWidth    = 360
G_InventoryDisplayHeight   = G_Globals.screenHeight-2
G_RightPanelWidth          = G_Globals.screenWidth - (G_CharacterDisplayWidth+2)

G_Globals.linesOfInventoryDescription = 8

G_ItemInfoDisplayX        = G_InventoryDisplayX + G_InventoryDisplayWidth + 2 -- G_InventoryDisplayX + G_InventoryDisplayWidth + 2
G_ItemInfoDisplayY        = 1
G_ItemInfoDisplayWidth    = G_Globals.screenWidth - G_CharacterDisplayWidth - G_InventoryDisplayWidth - 6
G_ItemInfoDisplayHeight   = G_Globals.screenHeight-2

G_NoteDisplayX = 2
G_NoteListWidth = 360
G_NoteTextDisplayX = G_NoteListWidth + 4
G_NoteTextDisplayWidth = G_Globals.screenWidth - G_NoteTextDisplayX - 2


G_Globals.tileIndicesStoredInRed = 255
--gGlobals.forceMapRemake             = false
G_Globals.forceMapCopyOverwriteData  = false
G_Globals.forceRemakeTextureAtlas    = false

G_Globals.zoomedWorldStartX = 96/2
G_Globals.zoomedWorldStartY = 96/2

G_Globals.minimalUIFadeTime = 1

G_Globals.shipyardX = 247 -- First ship
G_Globals.shipyardY = 244

G_Globals.isInputtingText = false
G_Globals.windowScale = 0.95
G_Globals.hitDamageColour         = {1,0,0,1}
G_Globals.missColour              = {1,1,1,1}
G_Globals.listTextHilightColour   = {1,1,1,1}
G_Globals.disabledColour          = {1,1,1,0.3}

G_Globals.maxViewDistance         = 9 -- NOT used to define the character's FOV. Those values are in the WorldData
G_Globals.maxTargetDistance       = 8 -- Only used for target picking

G_Globals.windowsData             = "c:\\Users\\denec\\AppData\\Roaming\\LOVE\\Moonring\\"
G_Globals.windowsSaveWorld        = "c:\\Users\\denec\\AppData\\Roaming\\LOVE\\Moonring\\data\\save"
G_Globals.windowsEditorWorld      = "c:\\Users\\denec\\AppData\\Roaming\\LOVE\\Moonring\\data\\editor"

G_Globals.windowsLocal            = "c:\\Users\\denec\\Dropbox\\DeneDev\\Lua\\Moonring\\data\\"
G_Globals.windowsLocalWorld       = "c:\\Users\\denec\\Dropbox\\DeneDev\\Lua\\Moonring\\data\\save"
G_Globals.windowsAssets           = "c:\\Users\\denec\\Dropbox\\DeneDev\\Lua\\Moonring\\assets\\"

G_Globals.macData                 = '~/Library/"Application Support"/LOVE/Moonring/'
G_Globals.macSaveWorld            = '~/Library/"Application Support"/LOVE/Moonring/data/save'
G_Globals.macEditorWorld          = '~/Library/"Application Support"/LOVE/Moonring/data/editor'
G_Globals.macAssets               = '~/Library/"Application Support"/LOVE/Moonring/assets'

G_Globals.macLocal                = '~/Dropbox/DeneDev/Lua/Moonring/data'
G_Globals.macLocalWorld           = '~/Dropbox/DeneDev/Lua/Moonring/data/save'

G_Globals.speechBoxWidth          = 500
G_Globals.speechBoxHeight         = 80

G_Globals.defaultChromaticAbberation = 0.0003
G_Globals.tileAnimationMultiplier = 0.1

G_Globals.currentChromaticAberrationTime = 0
G_Globals.totalChromaticAberrationTime = 0
G_Globals.chromaticAberrationPower = 0
G_Globals.currentChromaticAberrationAmount = 0

G_Globals.currentScreenShakeTime = 0
G_Globals.totalScreenShakeTime = 0
G_Globals.currentScreenShakePower = 0
G_Globals.screenShakeX = 0
G_Globals.screenShakeY = 0
G_Globals.defaultPlayerDetectionRadius = 4

G_Globals.keyFastRepeatFrameDelay         = 2 -- How fast do we scan through menus
G_Globals.letterKeyRepeatDelayTime        = 4 -- How fast do we repeat character input
G_Globals.scrollMenuRepeatTime            = 60 -- How many frames before we start scrolling at an advanced rate?
G_Globals.scrollMenuRepeatStep            = 5

-- Being in this table also tells the game code to treat collection of this object differently
G_Globals.moneyToMinMax = {}
G_Globals.moneyToMinMax["money_small"]   = {100, 250}
G_Globals.moneyToMinMax["money_normal"]  = {250, 500}
G_Globals.moneyToMinMax["money_medium"]  = {500, 1000}
G_Globals.moneyToMinMax["money_large"]   = {1000, 2000}
G_Globals.moneyToMinMax["money_huge"]    = {2000, 5000}

G_Globals.devotionToMinMax = {}
G_Globals.devotionToMinMax["devotion_small"]   = {5, 10}
G_Globals.devotionToMinMax["devotion_normal"]  = {10, 100}
G_Globals.devotionToMinMax["devotion_medium"]  = {100, 250}
G_Globals.devotionToMinMax["devotion_large"]   = {500, 1000}
G_Globals.devotionToMinMax["devotion_huge"]    = {1000, 3000}

G_Globals.devotionToMinMax["devotion_5"]   = {5, 5}
G_Globals.devotionToMinMax["devotion_10"]  = {10, 10}
G_Globals.devotionToMinMax["devotion_25"]  = {25, 25}
G_Globals.devotionToMinMax["devotion_50"]  = {50, 50}
G_Globals.devotionToMinMax["devotion_100"]  = {100, 100}

G_Globals.doubleTriggerDataSpriteSize = {}
G_Globals.doubleTriggerDataSpriteSize["devotion_small"]   = true
G_Globals.doubleTriggerDataSpriteSize["devotion_normal"]  = true
G_Globals.doubleTriggerDataSpriteSize["devotion_medium"]  = true
G_Globals.doubleTriggerDataSpriteSize["devotion_large"]   = true
G_Globals.doubleTriggerDataSpriteSize["devotion_huge"]    = true
G_Globals.doubleTriggerDataSpriteSize["devotion_5"]   = true
G_Globals.doubleTriggerDataSpriteSize["devotion_10"]  = true
G_Globals.doubleTriggerDataSpriteSize["devotion_25"]  = true
G_Globals.doubleTriggerDataSpriteSize["devotion_50"]  = true
G_Globals.doubleTriggerDataSpriteSize["devotion_100"]  = true
G_Globals.doubleTriggerDataSpriteSize["money_small"]   = true
G_Globals.doubleTriggerDataSpriteSize["money_normal"]  = true
G_Globals.doubleTriggerDataSpriteSize["money_medium"]  = true
G_Globals.doubleTriggerDataSpriteSize["money_large"]   = true
G_Globals.doubleTriggerDataSpriteSize["money_huge"]    = true

-- The bonuses given by objects
G_Globals.statuses     =   {"rot", "mad", "stun", "torpor", "blind", "bleed", "flame", "poison", "wet", "oily", "negation", "deafness", "vulnerable", "grappled", "deathly", "frenzy"}
G_Globals.defenceTypes =   {"rot", "mad", "stun", "torpor", "blind", "bleed", "flame", "poison", "physical", "magical"}

G_Globals.statusNameToStatus = {}
G_Globals.statusNameToStatus["rot"]          = "isRotting"
G_Globals.statusNameToStatus["mad"]          = "isMad"
G_Globals.statusNameToStatus["stun"]         = "isStunned"
G_Globals.statusNameToStatus["torpor"]       = "isTorpid"
G_Globals.statusNameToStatus["blind"]        = "isBlind"
G_Globals.statusNameToStatus["bleed"]        = "isBleeding"
G_Globals.statusNameToStatus["flame"]        = "isAflame"
G_Globals.statusNameToStatus["negation"]     = "isNegated"
G_Globals.statusNameToStatus["deafness"]     = "isDeaf"
G_Globals.statusNameToStatus["wet"]          = "isWet"
G_Globals.statusNameToStatus["oily"]         = "isOily"
G_Globals.statusNameToStatus["vulnerable"]   = "isVulnerable"
G_Globals.statusNameToStatus["poison"]       = "isPoisoned"
G_Globals.statusNameToStatus["grappled"]     = "isGrappled"
G_Globals.statusNameToStatus["deathly"]      = "isDeathly"
G_Globals.statusNameToStatus["frenzy"]       = "isFrenzied"


G_Globals.statusToStatusName = {}
G_Globals.statusToStatusName["isRotting"]          = "rot"
G_Globals.statusToStatusName["isMad"]              = "mad"
G_Globals.statusToStatusName["isStunned"]          = "stun"
G_Globals.statusToStatusName["isTorpid"]           = "torpor"
G_Globals.statusToStatusName["isBlind"]            = "blind"
G_Globals.statusToStatusName["isBleeding"]         = "bleed"
G_Globals.statusToStatusName["isAflame"]           = "flame"
G_Globals.statusToStatusName["isWet"]              = "wet"
G_Globals.statusToStatusName["isOily"]             = "oily"
G_Globals.statusToStatusName["isVulnerable"]       = "vulnerable"
G_Globals.statusToStatusName["isPoisoned"]         = "poison"
G_Globals.statusToStatusName["isNegated"]          = "negation"
G_Globals.statusToStatusName["isDeaf"]             = "deafness"
G_Globals.statusToStatusName["isGrappled"]         = "grappled"
G_Globals.statusToStatusName["isDeathly"]          = "deathly"
G_Globals.statusToStatusName["isFrenzied"]         = "frenzy"

G_Globals.statusToStatusName["rot"]          = "Rot"
G_Globals.statusToStatusName["mad"]          = "Madness"
G_Globals.statusToStatusName["stun"]         = "Stun"
G_Globals.statusToStatusName["torpor"]       = "Torpor"
G_Globals.statusToStatusName["blind"]        = "Blind"
G_Globals.statusToStatusName["bleed"]        = "Bleed"
G_Globals.statusToStatusName["flame"]        = "Flame"
G_Globals.statusToStatusName["negation"]     = "Negated"
G_Globals.statusToStatusName["deafness"]     = "Deaf"
G_Globals.statusToStatusName["wet"]          = "Wet"
G_Globals.statusToStatusName["oily"]         = "Oily"
G_Globals.statusToStatusName["vulnerable"]   = "Sticky"
G_Globals.statusToStatusName["poison"]       = "Poison"
G_Globals.statusToStatusName["grappled"]     = "Grapple"
G_Globals.statusToStatusName["deathly"]      = "Death"
G_Globals.statusToStatusName["frenzy"]       = "Frenzy"



G_Globals.statusToLongStatusName = {}
G_Globals.statusToLongStatusName["rot"]                = "腐朽"
G_Globals.statusToLongStatusName["mad"]                = "瘋狂"
G_Globals.statusToLongStatusName["stun"]               = "暈眩"
G_Globals.statusToLongStatusName["torpor"]             = "遲緩"
G_Globals.statusToLongStatusName["blind"]              = "失明"
G_Globals.statusToLongStatusName["bleed"]              = "流血"
G_Globals.statusToLongStatusName["flame"]              = "燃燒"
G_Globals.statusToLongStatusName["negation"]           = "無效化"
G_Globals.statusToLongStatusName["deafness"]           = "耳聾"
G_Globals.statusToLongStatusName["wet"]                = "潮濕"
G_Globals.statusToLongStatusName["oily"]               = "油膩"
G_Globals.statusToLongStatusName["vulnerable"]         = "黏滯"
G_Globals.statusToLongStatusName["poison"]             = "中毒"
G_Globals.statusToLongStatusName["grappled"]           = "擒抱"
G_Globals.statusToLongStatusName["deathly"]            = "死氣"
G_Globals.statusToLongStatusName["frenzy"]             = "狂暴"

G_Globals.statusToLongStatusName["isRotting"]          = "腐朽"
G_Globals.statusToLongStatusName["isMad"]              = "瘋狂"
G_Globals.statusToLongStatusName["isStunned"]          = "暈眩"
G_Globals.statusToLongStatusName["isTorpid"]           = "遲緩"
G_Globals.statusToLongStatusName["isBlind"]            = "失明"
G_Globals.statusToLongStatusName["isBleeding"]         = "流血"
G_Globals.statusToLongStatusName["isAflame"]           = "燃燒"
G_Globals.statusToLongStatusName["isWet"]              = "潮濕"
G_Globals.statusToLongStatusName["isOily"]             = "油膩"
G_Globals.statusToLongStatusName["isVulnerable"]       = "黏滯"
G_Globals.statusToLongStatusName["isPoisoned"]         = "中毒"
G_Globals.statusToLongStatusName["isNegated"]          = "無效化"
G_Globals.statusToLongStatusName["isDeaf"]             = "耳聾"
G_Globals.statusToLongStatusName["isGrappled"]         = "擒抱"
G_Globals.statusToLongStatusName["isDeathly"]          = "死氣"
G_Globals.statusToLongStatusName["isFrenzied"]         = "狂暴"

G_Globals.statusToTrapName = {}
G_Globals.statusToTrapName["rot"]                = "腐朽"
G_Globals.statusToTrapName["mad"]                = "琥珀迷霧"
G_Globals.statusToTrapName["stun"]               = "暈眩"
G_Globals.statusToTrapName["torpor"]             = "遲緩"
G_Globals.statusToTrapName["blind"]              = "致盲閃光"
G_Globals.statusToTrapName["bleed"]              = "撕裂"
G_Globals.statusToTrapName["flame"]              = "火焰"
G_Globals.statusToTrapName["negation"]           = "無效化"
G_Globals.statusToTrapName["deafness"]           = "巨響"
--G_Globals.statusToTrapName["wet"]                = "水陷阱"
G_Globals.statusToTrapName["oily"]               = "油漬"
G_Globals.statusToTrapName["vulnerable"]         = "蛛網"
G_Globals.statusToTrapName["poison"]             = "劇毒"
G_Globals.statusToTrapName["grappled"]           = "擒抱"
G_Globals.statusToTrapName["deathly"]            = "死氣之力"

-- POWER stuff
G_Globals.powerToPowerName = {}
G_Globals.powerToPowerName["bloodDrain"] = "汲血"
G_Globals.powerToPowerName["blindFury"]  = "盲信"
G_Globals.powerToPowerName["lifeSight"]  = "生命視界"
G_Globals.powerToPowerName["berserk"]    = "狂暴"
G_Globals.powerToPowerName["revelation"] = "啟示"
G_Globals.powerToPowerName["irritate"]   = "激怒"
G_Globals.powerToPowerName["retribution"]= "報應"
G_Globals.powerToPowerName["revelation"] = "啟示"
G_Globals.powerToPowerName["luck"]       = "幸運"
G_Globals.powerToPowerName["battlecharge"] = "衝鋒"

G_Globals.powerTiles = {}
G_Globals.powerTiles["bloodDrain"]       = "blood_drain"
G_Globals.powerTiles["blindFury"]        = "blind_fury"
G_Globals.powerTiles["lifeSight"]        = "life_sight"
G_Globals.powerTiles["berserk"]          = "berserk"
G_Globals.powerTiles["revelation"]       = "revelation"
--gGlobals.powerTiles["irritate"]         = "irritate"
G_Globals.powerTiles["retribution"]      = "retribution"
G_Globals.powerTiles["revelation"]       = "revelation"
G_Globals.powerTiles["luck"]             = "luck"
G_Globals.powerTiles["battlecharge"]     = "battlecharge"

G_Globals.powerWearingOffText = {}
G_Globals.powerWearingOffText["bloodDrain"]      = "{col2}血雨{white}消退了。"
G_Globals.powerWearingOffText["blindFury"]       = "{col2}盲信{white}消退了。"
G_Globals.powerWearingOffText["lifeSight"]       = "{col2}生命視界{white}消退了。"
G_Globals.powerWearingOffText["berserk"]         = "{col2}狂暴{white}消退了。"
G_Globals.powerWearingOffText["revelation"]      = "{col2}啟示{white}消退了。"
G_Globals.powerWearingOffText["irritate"]        = "{col2}激怒{white}消退了。"
G_Globals.powerWearingOffText["retribution"]     = "{col2}懲戒{white}消退了。"
G_Globals.powerWearingOffText["luck"]            = "{white}你不再處於{col2}幸運{white}狀態。"
G_Globals.powerWearingOffText["bomb"]            = "{white}你不再處於{col2}易爆{white}狀態。"
G_Globals.powerWearingOffText["battlecharge"]    = "{col2}衝鋒{white}消退了。"
G_Globals.powerWearingOffText["scary"]           = "你不再令人{col2}畏懼{white}。"
G_Globals.powerWearingOffText["enrage"]          = "你不再處於{col2}狂怒{white}狀態。"

G_Globals.statusNameToDescription = {}
G_Globals.statusNameToDescription["rot"]           = {noun = "腐朽",     description = "你因腐敗孢子而變得虛弱！"}
G_Globals.statusNameToDescription["mad"]           = {noun = "瘋狂",     description = "你陷入了瘋狂！"}
G_Globals.statusNameToDescription["stun"]          = {noun = "暈眩",     description = "你暈眩了！"}
G_Globals.statusNameToDescription["torpor"]        = {noun = "遲緩",     description = "你感到行動遲緩！"}
G_Globals.statusNameToDescription["blind"]         = {noun = "失明",     description = "你看不見了！"}
G_Globals.statusNameToDescription["bleed"]         = {noun = "流血",     description = "你正在流血！"}
G_Globals.statusNameToDescription["flame"]         = {noun = "燃燒",     description = "你著火了！"}
G_Globals.statusNameToDescription["wet"]           = {noun = "潮濕",     description = "你渾身濕透了！"}
G_Globals.statusNameToDescription["oily"]          = {noun = "沾油",     description = "你身上沾滿了油！"}
G_Globals.statusNameToDescription["negation"]      = {noun = "魔力封禁", description = "你的力量遭到封禁！"}
G_Globals.statusNameToDescription["deafness"]      = {noun = "耳聾",     description = "你聽不見聲音了！"}
G_Globals.statusNameToDescription["vulnerable"]    = {noun = "黏膩",     description = "你全身黏糊糊的！"}
G_Globals.statusNameToDescription["poison"]        = {noun = "中毒",     description = "你中毒了！"}
G_Globals.statusNameToDescription["grappled"]      = {noun = "遭鉤爪鎖定", description = "你的船隻被鉤爪鉤住了！"}
G_Globals.statusNameToDescription["deathly"]       = {noun = "病入膏肓", description = "你感到病入膏肓！"}
G_Globals.statusNameToDescription["frenzy"]        = {noun = "狂亂",     description = "你陷入了狂亂！"}

G_Globals.cureText = {}
G_Globals.cureText["cure_rot"]               = "你不再腐朽了！"
G_Globals.cureText["cure_mad"]               = "現實似乎變得穩定多了！"
G_Globals.cureText["cure_stun"]              = "你重拾了平衡與專注！"
G_Globals.cureText["cure_torpor"]            = "你嘔吐了一番，遲緩感隨之消失！"
G_Globals.cureText["cure_blind"]             = "你能看見了！"
G_Globals.cureText["cure_bleed"]             = "血止住了！"
G_Globals.cureText["cure_fire"]              = "火焰熄滅了！"
G_Globals.cureText["cure_wet"]               = "你不再潮濕了！"
G_Globals.cureText["cure_oily"]              = "你不再沾油了！"
G_Globals.cureText["cure_vulnerable"]        = "你不再黏膩了！"
G_Globals.cureText["cure_poison"]            = "你不再中毒了！"
G_Globals.cureText["cure_flame"]             = "你身上的火焰熄滅了！"
G_Globals.cureText["cure_negation"]          = "你再次聽見了眾神的低語！"
G_Globals.cureText["cure_deafness"]          = "你再次聽見聲音了！"
G_Globals.cureText["cure_grappled"]          = "鉤住你船隻的鐵鍊斷裂了！"
G_Globals.cureText["cure_deathly"]           = "你不再感到病入膏肓！"
G_Globals.cureText["cure_frenzy"]            = "你的狂亂平息了。"
G_Globals.cureText["cure_wet_and_oily"]      = "你不再潮濕或沾油了。"

-- Options for companions
G_Globals.giveMajorHealPotionString          = "給予強力治療藥水"
G_Globals.giveHealPotionString               = "給予治療藥水"
G_Globals.giveBandageString                  = "給予繃帶"
G_Globals.douseWithWaterString               = "潑水滅火"
G_Globals.cureBlindnessWithPotionString      = "使用藥水治療失明"
G_Globals.cureMadnessWithPotionString        = "使用藥水治療瘋狂"
G_Globals.cureStunWithPotionString           = "使用藥水解除暈眩"
G_Globals.cureTorporWithPotionString         = "使用藥水解除遲緩"
G_Globals.cureRotWithPotionString            = "使用藥膏治療腐朽"
G_Globals.curePoisonWithPotionString         = "使用解毒劑解毒"
G_Globals.cureAllWithPotionString            = "使用萬靈藥治療所有狀態"
G_Globals.calmMercenary                      = "安撫傭兵（50% 機率）"
G_Globals.healWithMetalScrapsString          = "修理"

G_Globals.statusChangeNeverOccurs = {}
G_Globals.statusChangeNeverOccurs["cure_poison"] = true

G_Globals.cureStates = {}
G_Globals.cureStates["cure_rot"]                = {"isRotting",   "rot"}
G_Globals.cureStates["cure_mad"]                = {"isMad",       "mad"}
G_Globals.cureStates["cure_stun"]               = {"isStunned",   "stun"}
G_Globals.cureStates["cure_torpor"]             = {"isTorpid",    "torpor"}
G_Globals.cureStates["cure_blind"]              = {"isBlind",     "blind"}
G_Globals.cureStates["cure_bleed"]              = {"isBleeding",  "bleed"}
G_Globals.cureStates["cure_flame"]              = {"isAflame",    "flame"}
G_Globals.cureStates["cure_wet"]                = {"isWet",       "wet"}
G_Globals.cureStates["cure_oily"]               = {"isOily",      "oily"}
G_Globals.cureStates["cure_negation"]           = {"isNegated",   "negation"}
G_Globals.cureStates["cure_deafness"]           = {"isDeaf",      "deafness"}
G_Globals.cureStates["cure_vulnerable"]         = {"isVulnerable","vulnerable"}
G_Globals.cureStates["cure_poison"]             = {"isPoisoned",  "poison"}
G_Globals.cureStates["cure_grappled"]           = {"isGrappled",  "grappled"}
G_Globals.cureStates["cure_deathly"]            = {"isDeathly",   "deathly"}
G_Globals.cureStates["cure_wet_and_oily"]       = {"isWet",       "wet",          "isOily", "oily"}


--------------------------------------------------------
G_Globals.powerToMaxTime = {}
G_Globals.powerToMaxTime["bloodDrain"]   = G_Globals.baseBloodDrainTime
G_Globals.powerToMaxTime["blindFury"]    = G_Globals.baseBlindFuryTime
G_Globals.powerToMaxTime["lifeSight"]    = G_Globals.baseLifeSightTime
G_Globals.powerToMaxTime["berserk"]      = G_Globals.baseBerserkTime
G_Globals.powerToMaxTime["revelation"]   = G_Globals.baseRevelationTime
G_Globals.powerToMaxTime["irritate"]     = G_Globals.baseIrritatingTime
G_Globals.powerToMaxTime["retribution"]  = G_Globals.baseRetributionTime
G_Globals.powerToMaxTime["luck"]         = G_Globals.baseLuckTime
G_Globals.powerToMaxTime["berserk"]      = G_Globals.baseBattlechargeTime
--------------------------------------------------------
-- Categories for the inventory
G_Globals.categoryTypes = {"All", "Melee", "Ranged", "Wearable", "Food", "Alchemy", "Reagents", "Devices", "Tools", "Trade",  "Quest"}
G_Globals.categorySellTypes = {"All", "Melee", "Ranged", "Wearable", "Food", "Alchemy", "Reagents", "Devices", "Tools", "Trade"}

G_Globals.categoryOrder = {}
G_Globals.categoryOrder["All"]          = {"melee", "ranged", "head", "body", "hands", "feet", "neck", "cloak", "shield", "lamp", "food", "poultice", "towel", "potion", "ointment", "medicine", "reagent", "base", "alchemy", "oil", "tool", "scroll", "wand", "artifact", "trade", "key", "quest", "ammo", "deed"}
G_Globals.categoryOrder["Melee"]        = {"melee"}
G_Globals.categoryOrder["Ranged"]       = {"ranged", "ammo"}
G_Globals.categoryOrder["Wearable"]       = {"head", "body", "hands", "feet", "neck", "cloak", "shield"}
G_Globals.categoryOrder["Food"]         = {"food"}
G_Globals.categoryOrder["Alchemy"]      = {"potion", "ointment", "medicine", "alchemy", "oil"}
G_Globals.categoryOrder["Reagents"]     = {"base", "reagent"}

G_Globals.categoryOrder["Devices"]      = {"wand"}
--G_Globals.categoryOrder["Scrolls"]      = {"scroll"}
G_Globals.categoryOrder["Tools"]        = {"tool", "poultice", "towel", "lamp"}
G_Globals.categoryOrder["Trade"]        = {"trade", "deed"}
G_Globals.categoryOrder["Quest"]        = {"key", "quest"}

G_Globals.useStrings = {}
G_Globals.useStrings = {}
G_Globals.useStrings["use"]      = "使用"
G_Globals.useStrings["activate"] = "啟動"
G_Globals.useStrings["lockpick"] = "使用"
G_Globals.useStrings["repair"]   = "修理"
G_Globals.useStrings["brew"]     = "釀造"
G_Globals.useStrings["fire"]     = "開火"
G_Globals.useStrings["eat" ]     = "食用"
G_Globals.useStrings["drink"]    = "使用"
G_Globals.useStrings["apply"]    = "塗抹"
G_Globals.useStrings["affix"]    = "鑲嵌"
G_Globals.useStrings["ring"]     = "敲響"
G_Globals.useStrings["wrap"]     = "使用"
G_Globals.useStrings["dry"]      = "塗抹"
G_Globals.useStrings["take"]     = "服用"
G_Globals.useStrings["read"]     = "閱讀"
G_Globals.useStrings["hold"]     = "舉起"
G_Globals.useStrings["base"]     = "飲用"
G_Globals.useStrings["offer"]    = "獻祭"
G_Globals.useStrings["shatter"]  = "獻祭"
G_Globals.useStrings["complete"]   = "完成"

G_Globals.hitLocations = {}
G_Globals.hitLocations["headInventoryID"] = 10
G_Globals.hitLocations["bodyInventoryID"] = 100
G_Globals.hitLocations["feetInventoryID"] = 5
G_Globals.hitLocations["handsInventoryID"] = 5
G_Globals.hitLocations["cloakInventoryID"]   = 0 -- Cloaks block nothing
G_Globals.hitLocations["shieldInventoryID"]  = 0 -- Nope. Shields don't count as armour

--------------------------------------------------------
-- Player stat modifier tables
G_Globals.statNameToEquipmentBonusName = {}
G_Globals.statNameToEquipmentBonusName["strength"]                = {name = "strBonus",               bonusType = "add"}
G_Globals.statNameToEquipmentBonusName["intellect"]               = {name = "intBonus",               bonusType = "add"}
G_Globals.statNameToEquipmentBonusName["finesse"]                 = {name = "finBonus",               bonusType = "add"}
G_Globals.statNameToEquipmentBonusName["perception"]              = {name = "perBonus",               bonusType = "add"}
G_Globals.statNameToEquipmentBonusName["endurance"]               = {name = "endBonus",               bonusType = "add"}
G_Globals.statNameToEquipmentBonusName["luck"]                    = {name = "luckBonus",              bonusType = "add"}
G_Globals.statNameToEquipmentBonusName["maxEnergy"]               = {name = "energyMult",             bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["maxHealth"]               = {name = "healthMult",             bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["physicalMeleeDamMult"]    = {name = "physicalMeleeDamMult",      bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["magicalMeleeDamMult"]     = {name = "magicalMeleeDamMult",      bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["physicalRangedDamMult"]   = {name = "physicalRangedDamMult",     bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["magicalRangedDamMult"]    = {name = "magicalRangedDamMult",     bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["physicalDefMult"]         = {name = "physicalDefMult",           bonusType = "mult"}
G_Globals.statNameToEquipmentBonusName["magicalDefMult"]          = {name = "magicalDefMult",           bonusType = "mult"}

G_Globals.levelUpStatArray = {"strength", "finesse", "intellect", "endurance", "perception", "luck"}

--------------------------------------------------------
G_Globals.wearableItemLocationsIDs = {
  "meleeInventoryID", "rangedInventoryID",
  "headInventoryID",  "bodyInventoryID",
  "handsInventoryID", "feetInventoryID",
  "neckInventoryID",  "cloakInventoryID", "shieldInventoryID", "lampInventoryID"
}
--------------------------------------------------------
G_Globals.categoryToLocationIDs = {}
G_Globals.categoryToLocationIDs["melee"]         = "meleeInventoryID"
G_Globals.categoryToLocationIDs["ranged"]        = "rangedInventoryID"
G_Globals.categoryToLocationIDs["head"]          = "headInventoryID"
G_Globals.categoryToLocationIDs["body"]          = "bodyInventoryID"
G_Globals.categoryToLocationIDs["hands"]         = "handsInventoryID"
G_Globals.categoryToLocationIDs["feet"]          = "feetInventoryID"
G_Globals.categoryToLocationIDs["neck"]          = "neckInventoryID"
G_Globals.categoryToLocationIDs["cloak"]         = "cloakInventoryID"
G_Globals.categoryToLocationIDs["shield"]        = "shieldInventoryID"
G_Globals.categoryToLocationIDs["lamp"]          = "lampInventoryID"

G_Globals.debugString = ""

G_ShortcutKeys = {"1","2","3","4","5","6","7","8","9","0"}

G_Globals.DEFAULT_BATCH    = 1
G_Globals.ADDITIVE_BATCH   = 2
G_Globals.XRAY_BATCH       = 3

G_Globals.hengeToDescription = {}
G_Globals.hengeToDescription["henge1"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n湖畔的樹林、一座小農莊，以及遠方的一座大城。"
G_Globals.hengeToDescription["henge2"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n燃燒的岩石，以及遠方在峽谷深處散發微光的小鎮。"
G_Globals.hengeToDescription["henge3"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n俯瞰大海的崎嶇山丘，以及一對如驕傲哨兵般矗立的高聳巨石。"
G_Globals.hengeToDescription["henge4"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n被河流劈開的巍峨群山，以及一座蜷縮在岩石間的小鎮。"
G_Globals.hengeToDescription["henge5"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n茂密的森林、飄散在空中的柴煙，以及無聲奔襲的狼群。"
G_Globals.hengeToDescription["henge6"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n腐朽的孢子、陰冷潮濕的泥土，以及遠處閃爍的微光。"
G_Globals.hengeToDescription["henge7"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n一座四面環山的島嶼，以及遠方大海泛起的波光。"
G_Globals.hengeToDescription["henge8"] = "當你將雙手按在巨石上時，你在織網中看見了一幅幻象：\n那是一片模糊且變幻不定的影像。是迷霧……抑或是暗影？"
G_Globals.hengeToDescription["henge9"] = "當你將雙手按在巨石上時，你有一瞬間什麼也沒看見。緊接著你猛然退縮，因為你感覺到某種可怕而邪惡的存在正穿過黑暗朝你摸索而來。"

G_Globals.shouts = {"Hey!", "Hallooo!", "Oi!", "Hellooo!", "Aaaaarrgh!", "Heeeeeeyyyy!"}

G_HealthBarDividerSize = 200

---------------------------------------------------------------------------------------------
G_Globals.LinkEffectData = {}
G_Globals.LinkEffectData["flameGazeLink"]             = {isLOS = true, effect = "flame", amount = 0.01}
G_Globals.LinkEffectData["rotGazeLink"]               = {isLOS = true, effect = "rot", amount = 0.01}
G_Globals.LinkEffectData["madGazeLink"]               = {isLOS = true, effect = "mad", amount = 0.01}
G_Globals.LinkEffectData["bleedGazeLink"]             = {isLOS = true, effect = "bleed", amount = 0.01}
G_Globals.LinkEffectData["torporGazeLink"]            = {isLOS = true, effect = "torpor", amount = 0.01}
G_Globals.LinkEffectData["stunGazeLink"]              = {isLOS = true, effect = "blind", amount = 0.01}
G_Globals.LinkEffectData["blindGazeLink"]             = {isLOS = true, effect = "stun", amount = 0.01}
G_Globals.LinkEffectData["poisonGazeLink"]            = {isLOS = true, effect = "poison", amount = 0.01}
G_Globals.LinkEffectData["deathGazeLink"]             = {isLOS = true, effect = "deathly", amount = 0.01}
G_Globals.LinkEffectData["negateGazeLink"]            = {isLOS = true, effect = "negation", amount = 0.01}

G_Globals.LinkEffectData["unblockedFlameGazeLink"]    = {isLOS = false, effect = "flame", amount = 0.005}
G_Globals.LinkEffectData["unblockedRotGazeLink"]      = {isLOS = false, effect = "rot", amount = 0.005}
G_Globals.LinkEffectData["unblockedMadGazeLink"]      = {isLOS = false, effect = "mad", amount = 0.005}
G_Globals.LinkEffectData["unblockedBleedGazeLink"]    = {isLOS = false, effect = "bleed", amount = 0.005}
G_Globals.LinkEffectData["unblockedTorporGazeLink"]   = {isLOS = false, effect = "torpor", amount = 0.005}
G_Globals.LinkEffectData["unblockedStunGazeLink"]     = {isLOS = false, effect = "blind", amount = 0.005}
G_Globals.LinkEffectData["unblockedBlindGazeLink"]    = {isLOS = false, effect = "stun", amount = 0.005}
G_Globals.LinkEffectData["unblockedPoisonGazeLink"]   = {isLOS = false, effect = "poison", amount = 0.005}
G_Globals.LinkEffectData["unblockedDeathGazeLink"]    = {isLOS = false, effect = "deathly", amount = 0.003}

G_Globals.LinkEffectData["negateGazeLink"]            = {isLOS = true, effect = "negation", amount = 0.01}
G_Globals.LinkEffectData["drainGazeLink"]             = {isLOS = true, effect = nil}
G_Globals.LinkEffectData["grappleLink"]               = {isLOS = false, effect = "grappled", amount = 1}

G_Globals.alwaysPlay = {}
G_Globals.alwaysPlay["coins"] = true
G_Globals.alwaysPlay["page_open"] = true
G_Globals.alwaysPlay["page_close"] = true
G_Globals.alwaysPlay["button_click"] = true
G_Globals.alwaysPlay["game_start"] = true
G_Globals.alwaysPlay["camera_click"] = true
G_Globals.alwaysPlay["note_added"] = true
G_Globals.alwaysPlay["poise_rise"] = true
G_Globals.alwaysPlay["change_target"] = true
G_Globals.alwaysPlay["change_target"] = true
G_Globals.alwaysPlay["change_target"] = true
G_Globals.alwaysPlay["starving"] = true
G_Globals.alwaysPlay["deathly"] = true
G_Globals.alwaysPlay["select"] = true
G_Globals.alwaysPlay["error"] = true
G_Globals.alwaysPlay["zoom_in"] = true
G_Globals.alwaysPlay["zoom_out"] = true
G_Globals.alwaysPlay["potion_failure"] = true
G_Globals.alwaysPlay["immune"] = true
G_Globals.alwaysPlay["buff_ends"] = true
G_Globals.alwaysPlay["energy_up"] = true
G_Globals.alwaysPlay["spell_fails"] = true
G_Globals.alwaysPlay["safety_on"] = true
G_Globals.alwaysPlay["safety_off"] = true
G_Globals.alwaysPlay["switch"] = true
G_Globals.alwaysPlay["shield_down"] = true
G_Globals.alwaysPlay["game_over"] = true
G_Globals.alwaysPlay["level_up"] = true
G_Globals.alwaysPlay["health_low"] = true
G_Globals.alwaysPlay["delete_save"] = true
G_Globals.alwaysPlay["spotted_hidden"] = true
G_Globals.alwaysPlay["buy_skill"] = true
G_Globals.alwaysPlay["got_key_item"] = true
G_Globals.alwaysPlay["sin"] = true
G_Globals.alwaysPlay["cursed"] = true
G_Globals.alwaysPlay["potion_success"] = true
G_Globals.alwaysPlay["poise_broken"] = true

G_Globals.soundIndices = require("sound_list")

G_Globals.stupidCreatureNames =
{
  "piglet", "duckling", "nerd", "cheese", "God", "Mr Ed", "chicken", "jam-jar", "echidna", "demon", "Cthulhu", "spam", "bunny", "chair", "coypu", "smurf", "dampness", "spongo", "flibble",
  "penguin", "cow", "Mr Quackers", "Teddy", "Meep", "Bongo", "clown", "balloon", "taxi", "Kevin", "Kenneth", "Jacob", "Hannah", "Simon", "gremlin", "panda", "sandgoose", "giraffe",
  "fuzzy sock", "hamster", "potted plant", "sandwich", "big toe", "nose"
}

return G_Globals

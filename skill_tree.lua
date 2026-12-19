local class           = require "library.middleclass"
local colourList      = require "colour_list"
local gTextureAtlas   = require "all_tiles"
CTextBox            = require  "text_box"


local gFlashTime = 100

local cellOrder = {
  {"faction_5", "ach1", "slam",         "battlecharge", "hurl",           "shockwave",    "hallowed_ground",  "berserk",        "howl"},        -- Wolf
  {"faction_4", "ach2", "pierce",       "luck",         "betrayal",       "doll",         "puppet",           "gamble",         "reaper"},      -- Harlequins
  {"faction_3", "ach3", "trap",         "revelation",   "lensing",        "bloodstone",   "conversion",       "escape",         "sabotage"},    -- Dust
  {"faction_2", "ach4", "gash",         "blood_feast",  "tunneling_shot", "star_shot",    "curse",            "sacrifice",      "moonlight"},   -- Witches
  {"faction_1", "ach5", "retribution",  "leap_of_faith","life_sight",     "consecrate",   "expel",            "purging_cross",  "summon_angel"},-- Angels
}

local skillTileData = {}
skillTileData["faction_5"]        = {tileIndex = "faction_4",   stat = nil, title = "巨林之狼",                   description = "每項神賜都會提升力量，讓你能夠使用更兇殘的武器。\n神賜著重於戰鬥與狩獵的樂趣。\n信徒們兇猛、公正，且熱愛荒野生活。\n\n據點：    冬肖爾（Wintersholl）\n屬性：    " .. G_Globals.godData["greatForestWolf"].stat        .. "\n恩惠：    " .. G_Globals.godData["greatForestWolf"].boon              .. "\n禁忌：    怯懦（在被鎖定時離開地點）\n箴言：    「各取所需，萬物歸於森林。」",                 ox = -4, oy = -4}
skillTileData["faction_4"]        = {tileIndex = "faction_5",   stat = nil, title = "死亡丑角",                   description = "每項神賜都會提升靈巧，讓你能夠使用更鋒利的細劍、別針與匕首。\n神賜著重於欺瞞與詭計。\n信徒們有著黑暗的幽默感，沉溺於享樂主義與殘酷的機鋒。\n\n據點：    哈羅杜斯（Harrowdus）\n屬性：    "     .. G_Globals.godData["deathsHarlequin"].stat        .. "\n恩惠：    " .. G_Globals.godData["deathsHarlequin"].boon              .. "\n禁忌：    野蠻（使用斧、劍、棍棒、釘頭錘或鐮刀）\n箴言：    「死亡終將降臨於眾人，但我們可以選擇迎接祂的方式。」",  ox = -4, oy = -4}
skillTileData["faction_2"]        = {tileIndex = "faction_3",   stat = nil, title = "猩紅之月聖母",               description = "每項神賜都會提升感知，讓你能夠使用更強力的遠程武器並提高草藥採集量。\n神賜著重於透過鮮血轉移能量。\n信徒們高傲、冷漠，且精通藥水煉製。\n\n據點：    猩紅林地（The Red Grove）\n屬性：    "                .. G_Globals.godData["ladyOfTheSanguineMoon"].stat  .. "\n恩惠：    " .. G_Globals.godData["ladyOfTheSanguineMoon"].boon        .. "\n禁忌：    暴食（進食鮮血以外的任何東西）\n箴言：    「鮮血即是一切，我們別無所求。」",                           ox = -4, oy = -2}
skillTileData["faction_1"]        = {tileIndex = "faction_2",   stat = nil, title = "盲眼天使之道",               description = "每項神賜都會提升耐力，讓你能夠穿戴更沉重的護甲與武器。\n神賜著重於防禦、超感官知覺與空間轉移。\n信徒們富於自我犧牲精神、愛評斷他人，且不信任自己的雙眼。\n\n據點：    爐港（Hearthaven）\n屬性：    "      .. G_Globals.godData["blindAngels"].stat            .. "\n恩惠：    " .. G_Globals.godData["blindAngels"].boon                  .. "\n禁忌：    不義（攻擊盟友或毫無防備之人）\n箴言：    「光芒照耀之處，正義便得以興盛。」",                            ox = -4, oy = -2}
skillTileData["faction_3"]        = {tileIndex = "faction_6",   stat = nil, title = "塵埃領主",                   description = "每項神賜都會提升智力，讓你能夠使用更多魔法武器。\n神賜著重於修復與使用古代希巴倫（Sibaroon）神器。\n信徒們周遊世界，尋找隱藏的科技密藏。\n\n據點：    巴羅林（Barrow-Linn）\n屬性：    "              .. G_Globals.godData["lordsOfDust"].stat            .. "\n恩惠：    " .. G_Globals.godData["lordsOfDust"].boon                  .. "\n禁忌：    巫術（使用藥水／藥膏）\n箴言：    「無知只是尚未抵達的知識。」",                        ox = 0, oy = -4}

skillTileData["healthMin"]        = {tileIndex = "lu_health_min",  stat = "health",    amount = G_Globals.statIncreaseAmount,    title = "Health + " .. G_Globals.statIncreaseAmount,        description = "Increase maximum Health by " .. G_Globals.statIncreaseAmount .. "."}
skillTileData["energyMin"]        = {tileIndex = "lu_energy_min",  stat = "energy",    amount = G_Globals.statIncreaseAmount,    title = "Energy + " .. G_Globals.statIncreaseAmount,        description = "Increase maximum Energy by " .. G_Globals.statIncreaseAmount .. "."}
skillTileData["health"]           = {tileIndex = "lu_health",      stat = "health",    amount = G_Globals.healthIncreaseAmount,  title = "Health + " .. G_Globals.healthIncreaseAmount,      description = "Increase maximum Health by " .. G_Globals.healthIncreaseAmount .. "."}
skillTileData["energy"]           = {tileIndex = "lu_energy",      stat = "energy",    amount = G_Globals.energyIncreaseAmount,  title = "Energy + " .. G_Globals.energyIncreaseAmount,      description = "Increase maximum Energy by " .. G_Globals.energyIncreaseAmount .. "."}

skillTileData["ach1"]              = {tileIndex = "lu_scroll",      stat = nil,   title = "Devotional Tasks",   description = nil}
skillTileData["ach2"]              = {tileIndex = "lu_scroll",      stat = nil,   title = "Devotional Tasks",   description = nil}
skillTileData["ach3"]              = {tileIndex = "lu_scroll",      stat = nil,   title = "Devotional Tasks",   description = nil}
skillTileData["ach4"]              = {tileIndex = "lu_scroll",      stat = nil,   title = "Devotional Tasks",   description = nil}
skillTileData["ach5"]              = {tileIndex = "lu_scroll",      stat = nil,   title = "Devotional Tasks",   description = nil}
-- Actually 'Luck'

-- All abilities add up to the same for each God: 17
skillTileData["slam"]             = {cost = 2, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount}
skillTileData["battlecharge"]     = {cost = 3, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount}
skillTileData["hurl"]             = {cost = 2, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount }
skillTileData["shockwave"]        = {cost = 2, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount}
skillTileData["hallowed_ground"]  = {cost = 2, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount}
skillTileData["berserk"]          = {cost = 1, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount}
skillTileData["howl"]             = {cost = 5, tileIndex = nil, stat = "strength",   amount = G_Globals.statIncreaseAmount}

skillTileData["pierce"]           = {cost = 3, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}
skillTileData["luck"]             = {cost = 1, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}
skillTileData["betrayal"]         = {cost = 2, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}
skillTileData["doll"]             = {cost = 2, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}
skillTileData["puppet"]           = {cost = 1, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}
skillTileData["gamble"]           = {cost = 3, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}
skillTileData["reaper"]           = {cost = 5, tileIndex = nil, stat = "finesse",   amount = G_Globals.statIncreaseAmount}

skillTileData["trap"]             = {cost = 2, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}
skillTileData["revelation"]       = {cost = 1, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}
skillTileData["lensing"]          = {cost = 3, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}
skillTileData["bloodstone"]       = {cost = 2, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}
skillTileData["conversion"]       = {cost = 2, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}
skillTileData["escape"]           = {cost = 3, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}
skillTileData["sabotage"]         = {cost = 3, tileIndex = nil, stat = "intellect",   amount = G_Globals.statIncreaseAmount}

skillTileData["gash"]             = {cost = 1, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}
skillTileData["blood_feast"]      = {cost = 2, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}
skillTileData["tunneling_shot"]   = {cost = 2, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}
skillTileData["curse"]            = {cost = 2, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}
skillTileData["sacrifice"]        = {cost = 2, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}
skillTileData["star_shot"]        = {cost = 3, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}
skillTileData["moonlight"]        = {cost = 5, tileIndex = nil, stat = "perception",   amount = G_Globals.statIncreaseAmount}

skillTileData["retribution"]      = {cost = 2, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}
skillTileData["leap_of_faith"]    = {cost = 2, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}
skillTileData["life_sight"]       = {cost = 1, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}
skillTileData["purging_cross"]    = {cost = 2, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}
skillTileData["expel"]            = {cost = 3, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}
skillTileData["consecrate"]       = {cost = 3, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}
skillTileData["summon_angel"]     = {cost = 4, tileIndex = nil, stat = "endurance",   amount = G_Globals.statIncreaseAmount}

CSkillTree = class('CSkillTree')
function CSkillTree:initialize(game, tile_screen_manager)
  self.skillBindings         = {}
  self.hasChangedSkills      = false

--  print("Begin: Initialising CSkillTree")
  self.game = game

  self.mouseRegionNames = {}

  self.borderWidth = 1
  self.borderHeight = 32

  self.minCosts = {}
  for _, v in pairs(G_Globals.skillFactions) do
    self.minCosts[v] = 99999 -- What is the cost of the cheapest unbought skill for this god
  end

  for k, v in pairs(skillTileData) do
    v.name = k  -- Set up names for each tile
    -- Set up tileData members that are actions
    local action_data = self.game.actorManager.actionClass:getActionDataWithName(k)
    if action_data then
      v.tileIndex   = k -- The name and the tile name are the same for skills
      v.title       = action_data.name
      v.description = action_data.description
      v.god         = action_data.school
    end
  end

  for k, v in pairs(skillTileData) do
    if v.tileIndex == nil then error("No quad given to tile: " .. k) end
    if tile_screen_manager.tileQuads[v.tileIndex] == nil then
      error("No quad for skill tile index:" ..  v.tileIndex)
    end
  end

  self.currentFaction = G_Globals.skillFactions[1]
  self.currentCellText = ""
  self.gridWidth = 9
  self.gridHeight = 5
  self.tileScreenManager = tile_screen_manager
  self.tileBatch = love.graphics.newSpriteBatch(tile_screen_manager:getTextureAtlas().texture, 100)
  self.fraction = 0
  self.cursorPos = {x = 0, y = 0}
  self.newSelectionCallback = nil
  self.newSelectionCallbackObject = nil

  self.cells = {}
  for y = 1, self.gridHeight do
    self.cells[y] = {}
    for x = 1, self.gridWidth do
      local cell = {}
      cell.tileDataName = "null"
      cell.isOpen       = false
      cell.isBlocked    = false
      cell.isAvailable  = false
      cell.justBoughtFlashTime = 0
      self.cells[y][x] = cell
    end
  end

  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local skill = cellOrder[y][x]
      if x == 1 then
        self:setCellWithData(       x, y, skill,      true,         true)
      elseif x == 2 then
        self:setCellWithData(       x, y, skill,      false, true)
      else
        self:setCellWithData(       x, y, skill,      false)
      end
    end
  end

  --
  self.cursorOffsetX = 4
  self.cursorOffsetY = 4

  self.cursor = self.tileScreenManager:getQuadFromIndex("lu_cursor")
  self.backing = self.tileScreenManager:getQuadFromIndex("lu_backing_dark")
  self.hilightedBacking = self.tileScreenManager:getQuadFromIndex("lu_backing_light")

  self.isOpen = false

  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]
      cell.isAvailable = true
    end
  end

  self:updateMinCosts()
end
---------------------------------------------------------------
function CSkillTree:resetAfterTetherDeath()
  self.cells = {}
  for y = 1, self.gridHeight do
    self.cells[y] = {}
    for x = 1, self.gridWidth do
      local cell = {}
      cell.tileDataName = "null"
      cell.isOpen       = false
      cell.isBlocked    = false
      cell.isAvailable  = false
      cell.justBoughtFlashTime = 0
      self.cells[y][x] = cell
    end
  end
end

---------------------------------------------------------------
function CSkillTree:updateMinCosts()
  for y = 1, self.gridHeight do
    local god = G_Globals.skillFactions[y]
    self.minCosts[god] = 99999
    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]
      local tile_data = skillTileData[cell.tileDataName]

      if cell.isAvailable and not cell.isBlocked and not cell.isOpen then
        local cost = tile_data.cost
        if cost then
          local m = math.min(self.minCosts[god], cost)
          self.minCosts[god] = m
        end
      end
    end
  end
end

---------------------------------------------------------------
function CSkillTree:getMinCost(god)
  return self.minCosts[god]
end

---------------------------------------------------------------
function CSkillTree:setCellWithData(x, y, data_name, force_open, is_available)
  is_available = is_available or false
  if skillTileData[data_name] == nil then error("SkillTree Cell " .. data_name .. " set to a nil data type") end

  local cell = self.cells[y][x]
  cell.isOpen = force_open or false
  cell.isAvailable = is_available
  cell.isBlocked = (data_name == "block")
  cell.tileDataName = data_name
end

---------------------------------------------------------------
function CSkillTree:getPixelXYArrayFromImageWithRGB(image, cr, cg, cb)
  local tilelist = {}
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local r,g,b,a = image:getPixel(x-1, y-1)
      if r == cr and g == cg and b == cb then
        tilelist[#tilelist + 1] = {x, y}
      end
    end
  end
  return tilelist
end
---------------------------------------------------------------
function CSkillTree:countBlankCells()
  local blanks = 1
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]
      local tile_data = skillTileData[cell.tileDataName]
      if tile_data  and (tile_data.title == nil or tile_data.title == "Patience") then
        blanks = blanks + 1
      end
    end
  end
  return blanks
end
---------------------------------------------------------------
function CSkillTree:setIsOpen(b)
  self.isOpen = b

  if self.isOpen then
    G_MouseHandler.addRegionLabel("CSkillTree")

    self:updateMinCosts()
    self:updateCurrentTileText()
    local cell = self:getCellAtCursor()
    local tile_data = skillTileData[cell.tileDataName]
    local stat = tile_data.stat
    self:updateCurrentTileText()
    if self.newSelectionCallback then self.newSelectionCallback(self.newSelectionCallbackObject, stat) end
  else
    G_MouseHandler.removeRegionWithLabel("CSkillTree")
  end
end

---------------------------------------------------------------
function CSkillTree:removeAllSkillsFromShortcuts()
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]
      self:clearBindingsForSkillWithID(cell.tileDataName)
    end
  end
end

---------------------------------------------------------------
function CSkillTree:unpurchaseAllSkills()
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]
      cell.isAvailable = false
      cell.isOpen = false
    end
  end
end

---------------------------------------------------------------
function CSkillTree:activateTileAtCursor()
  local god = G_Globals.skillFactions[self.cursorPos.y + 1] -- If you are on the furthest left position on the grid, choose a god to follow or beg for favour from

  if self.game:isCursedByGod(god) then
    self.game.alertBox:setActive("你正受此神明詛咒！", nil, nil, 400)
    G_playSFXRSound("error")
    return false
  end

   if self.cursorPos.x == 0 then
     local name = G_Globals.godData[god].name

--[[     if not self.game:isCursedByGod(god) then
       if not self.game:isWorldOutside() and self.game:isEnemyPresent() then
         self.game.alertBox:setActive("附近有敵人時，你的神明無視了你的求援！", nil, nil, 400)
         G_playSFXRSound("error")
         return true
       else
         local f = self.game:getFinalMercyCashToHealthValue()
         if f > 0 then
           self.game.confirmBox:setActive("要將你所有的金錢獻祭給\n" .. name .. " 以換取 " .. f .. " 點生命值嗎？", "是", "否", self.game.sacrificeGoldForMercy, self.game, god, 440)
           return true
         else
           if self.game:getNumberOfSacrificialItems() > 0 then
             self.game.confirmBox:setActive("要將你所有的身外之物獻祭給\n" .. name .. " 以換取生命值嗎？", "是", "否", self.game.begForMercy, self.game, god, 420)
           else
             self.game.alertBox:setActive(G_Globals.godData[god].name .. " 無視了你的求援！", nil, nil, 400)
             G_playSFXRSound("error")
           end
           return true
         end
       end
     end]]

     if self.game:isDedicatedToGod(god) then
       self.game.confirmBox:setActive("要向 {col1}" .. name .. "{white} 祈求救贖嗎？\n（你的生命值、飽食度與平衡值將會重置，\n但這將被視為一項{col1}重罪{white}！）", "是", "否", self.game.pray, self.game, god, 400)
       return false
     end

     self.game:devoteToGod(god)
     return true
   elseif self.cursorPos.x == 1 then
     return true
   end

   local cell = self:getCellAtCursor()

   -- If the player can't afford the ability, tell them
   if self:canActivateCellAtCursor() or G_GodMode then
     local tile_data = skillTileData[cell.tileDataName]
     local cost = tile_data.cost
     if self.game:getDevotion(god) < cost then
       self.game:openAlertBox("你需要更多{col1}虔誠值{white} (`) 才能購買此項！\n替神明完成{col1}虔誠任務{white}\n（查看左側的卷軸）、\n尋找隱藏的{col1}虔誠之淚{white}，\n或深入探索{col1}遺物地城{white}以獲取更多！", nil, nil, 420)
       G_playSFXRSound("error")
     else
       self:activateCellAtCursor()
       G_playSFXRSound("buy_skill")

      local count = self:countSkillsBought()
      if count >= 2 then
        self.game:tutorial("dedication")
      end
     end
   else
     -- Is there a skill here?
     local s = self:getSkillDataAtCursor()
     if not s then
       if cell.isOpen then
         G_playSFXRSound("error")
         self.game:openAlertBox("這不是能在此選單中使用的神賜！", nil, nil, 350)
         return false
       end
       G_playSFXRSound("error")
       self.game:openAlertBox("你無法使用此神賜！", nil, nil, 350)
       return false
     end

     -- No skill, so presumably a bonus to a stat?
     if not cell.isOpen then
       G_playSFXRSound("error")
       self.game:openAlertBox("你無法使用此神賜！", nil, nil, 350)
       return false
     end

     if s and self.game:isSkillUsableByActorAndCooledDown(s.ID, self.game.actorManager.player) then
       self.game:playerInitiatingAction(s.ID)
       self.game:setIsSkillTreeOpen(false)
       G_playSound("page_close")
     else
       self.game.alertBox:setActive("目前無法使用此神賜！")
       G_playSFXRSound("error")
       return false
     end
     return true
   end
end


---------------------------------------------------------------
function CSkillTree:countSkillsBought()
  local r = 0
  for y = 1, #G_Globals.skillFactions do
    for x = 3, self.gridWidth do
      local cell = self.cells[y][x]
      if cell.isOpen then
        r = r + 1
      end
    end
  end
  return r
end

---------------------------------------------------------------
function CSkillTree:clearAllSkillBindings()

end
---------------------------------------------------------------
function CSkillTree:processKeyPresses()
  local close = false
  close = close or G_Input.isPressed(IM_INPUT.cancel) or G_Input.isPressed(IM_INPUT.gods) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CSkillTree", "exit", 1)

  if close then
    G_MouseHandler.eatClick(1)
    G_playSound("page_close")
    self:setIsOpen(false)
    return true
  end

  local cell = self:getCellAtCursor()
  if cell.isOpen then
    local skill_data = self:getSkillDataAtCursor()
    if skill_data then
      local skill_id = self:getSkillNameAtCursor()
      for i, k in ipairs(G_ShortcutInputs) do
        if G_Input.isPressed(k) then
          G_Input.eatInput(k)
          if  G_Input.isPressed(G_ShortcutInputs[self:getBindingForSkillID(skill_id)]) then -- toggle it!
            self.skillBindings[i] = nil
            G_playSFXRSound("select")
          else
            self:clearBindingsForSkillWithID(skill_id)
            self.game.inventoryPanel.inventoryBindings[i] = nil
            self.skillBindings[i] = skill_id
            G_playSFXRSound("select")
          end
          return true
        end
      end
    end
  end

  local moved_cursor = false
  local label = G_MouseHandler.getRegionWithLabelFromSubLabelArrayClickedWithButton("CSkillTree", self.mouseRegionNames, 1)
  if label then
    local s = tools.splitString(label, ":")
    local x = tonumber(s[1])
    local y = tonumber(s[2])
    if self.cursorPos.x ~= x or self.cursorPos.y ~= y then
      self.cursorPos.x = x
      self.cursorPos.y = y
      moved_cursor = true
    else
      G_MouseHandler.eatClick(1)
      self:activateTileAtCursor()
    end
  elseif G_Input.isPressedOrRepeating(IM_INPUT.left) then
    self.cursorPos.x = self.cursorPos.x - 1
    moved_cursor = true
  elseif G_Input.isPressedOrRepeating(IM_INPUT.right) then
    self.cursorPos.x = self.cursorPos.x + 1
    moved_cursor = true
  elseif G_Input.isPressedOrRepeating(IM_INPUT.up) then
    self.cursorPos.y = self.cursorPos.y - 1
    moved_cursor = true
  elseif G_Input.isPressedOrRepeating(IM_INPUT.down) then
    self.cursorPos.y = self.cursorPos.y + 1
    moved_cursor = true
  elseif G_Input.isPressed(IM_INPUT.confirm) then
    self:activateTileAtCursor()
    G_Input.eatInput(IM_INPUT.confirm) -- Stops the input falling through into targeting etc
  end

  if self.cursorPos.x < 0 then self.cursorPos.x = self.gridWidth-1 end
  if self.cursorPos.x >= self.gridWidth then self.cursorPos.x = 0 end
  if self.cursorPos.y < 0 then self.cursorPos.y = self.gridHeight-1 end
  if self.cursorPos.y >= self.gridHeight then self.cursorPos.y = 0 end

  if moved_cursor then
    local cell = self:getCellAtCursor()
    local tile_data = skillTileData[cell.tileDataName]
    local stat = tile_data.stat
    self:updateCurrentTileText()
--    if true then stat = nil end
    if self.newSelectionCallback then self.newSelectionCallback(self.newSelectionCallbackObject, stat) end
    G_playSound("button_click_120_percent")
    return true
  end

  return false
end
---------------------------------------------------------------
function CSkillTree:canActivateCellAtCursor()
  local cell = self.cells[self.cursorPos.y+1][self.cursorPos.x+1]
  return cell.isAvailable and cell.isBlocked == false and cell.isOpen == false
end

---------------------------------------------------------------
function CSkillTree:getLockedStatAndAmountUnderCursor()
  local cell = self.cells[self.cursorPos.y+1][self.cursorPos.x+1]
  if not cell.isOpen then
    local tile_data = skillTileData[cell.tileDataName]
    return tile_data.stat, tile_data.amount
  end
end

---------------------------------------------------------------
function CSkillTree:getCellAtCursor()
  return self.cells[self.cursorPos.y+1][self.cursorPos.x+1]
end

---------------------------------------------------------------
function CSkillTree:getSkillNameAtCursor()
  local cell        = self.cells[self.cursorPos.y+1][self.cursorPos.x+1]
  local tile_data   = skillTileData[cell.tileDataName]
  local action_data = self.game.actorManager.actionClass:getActionDataWithName(tile_data.name)
  if action_data == nil then return nil end
  return cell.tileDataName
end
---------------------------------------------------------------
function CSkillTree:getSkillDataAtCursor()
  local cell        = self:getCellAtCursor()
  local tile_data   = skillTileData[cell.tileDataName]
  local action_data = self.game.actorManager.actionClass:getActionDataWithName(tile_data.name)
  if action_data == nil then return nil end
  return action_data
end

---------------------------------------------------------------
function CSkillTree:activateCellAtCursor()
  self:activateCellForGridFactionAtXY(self.cursorPos.x+1, self.cursorPos.y+1)
end
---------------------------------------------------------------
function CSkillTree:activateCellForGridFactionAtXY(x, y)
  local faction = G_Globals.skillFactions[y]
  local cell = self.cells[y][x]
  local tile_data = skillTileData[cell.tileDataName]
  local stat = tile_data.stat

  if stat ~= nil then
    self.game:addToAttributeWithName(stat, tile_data.amount)
    self.game:updateAttributesAfterEquipmentAndStatusAlteration()
  end

  self.game:alterDevotion(faction, -tile_data.cost)
--  self.game:increaseLevel(tile_data.cost) -- Increase the idea of the player's potency by what they have bought

  cell.isOpen       = true
  cell.justBoughtFlashTime = gFlashTime
  self:updateMinCosts()
end

---------------------------------------------------------------
function CSkillTree:addSelectionCallback(callback, callback_object)
  self.newSelectionCallback = callback
  self.newSelectionCallbackObject = callback_object
end
---------------------------------------------------------------
function CSkillTree:updateCurrentTileText()
  local cell = self:getCellAtCursor()
  local tile_data = skillTileData[cell.tileDataName]

  self.currentTileTitle = tile_data.title
  self.currentTileText = tile_data.description
end

---------------------------------------------------------------
function CSkillTree:update(dt)
  if self:isBlockingKeypresses() == false then return end

  local data = self:getSkillDataAtCursor()
  local cell = self:getCellAtCursor()
  if data and cell.isOpen then
    if self.game.characterPanel.isOpen then
      self.game:setIsCharacterPanelOpen(false)
    end
  else
    if self.game.characterPanel.isOpen == false then
      self.game:setIsCharacterPanelOpen(true)
    end
  end
end

---------------------------------------------------------------
function CSkillTree:fixedUpdate()
  local old_f = self.fraction

  if self.isOpen then
    self.fraction = self.fraction + 0.2
  else
    self.fraction = self.fraction - 0.2
  end
  self.fraction = math.clamp(self.fraction, 0, 1)

  if old_f < 0.1 and self.fraction >= 0.1 then
    G_playSound("page_open")
  end


  if self.fraction > 0 then
    for i, f in ipairs(G_Globals.skillFactions) do
      local faction = G_Globals.godData[f].name
      for y = 1, self.gridHeight do
        for x = 1, self.gridWidth do
          local cell = self.cells[y][x]
          cell.justBoughtFlashTime = cell.justBoughtFlashTime - 1
          cell.justBoughtFlashTime = math.max(cell.justBoughtFlashTime, 0)
        end
      end
    end
  end
end
---------------------------------------------------------------
function CSkillTree:tileIndexToXOffset(x)
  local tile_scale        = 2
  local right_edge_border = 30
  local tile_size_x       = tile_scale * (24 + 2) + 3
  tile_size_x = tile_size_x + right_edge_border
  local step = (G_RightPanelWidth-tile_size_x-5) / (self.gridWidth-1)
  return (x-1) * step
end

---------------------------------------------------------------
function CSkillTree:draw()
  local inner_sprite_x = 8

  local tile_scale        = 2
  local tile_size_x       = tile_scale * (24 + 2) + 3
  local base_tile_size_y  = tile_scale * (24 + 2) + 3
  local tile_size_y       = base_tile_size_y + 21

  if self.isOpen == false and self.fraction <= 0 then
    return
  end

  local f = self.fraction
--  if self.isOpen then
--    f = G_cubicEaseOut(f)
--  else
--    f = G_cubicEaseOut(f)
--  end

  self.tileBatch:clear()
  local px = math.lerp(G_Globals.pixelWidth, G_InventoryDisplayX, f) -- start drawing position

  love.graphics.setColor(0,0,0,1)
  love.graphics.rectangle("fill", px, 0, G_RightPanelWidth + G_ItemInfoDisplayWidth, G_InventoryDisplayHeight)
  love.graphics.setColor(1,1,1,1)

  tools.drawEdgedBox(px, 1, G_RightPanelWidth-1, 26, G_SecondaryColour, {0,0,0,0.8})
  love.graphics.setColor(G_PrimaryColour)

  local faction = G_Globals.skillFactions[self.cursorPos.y + 1]
  local text = G_Globals.godData[faction].name
  love.graphics.printf(text:upper(), px , 2, G_RightPanelWidth, "center")
  love.graphics.setColor(1,1,1,1)

  local ox = self.borderWidth   + math.lerp(G_Globals.pixelWidth,   G_InventoryDisplayX,    f)
  local oy = self.borderHeight  + G_ItemInfoDisplayY

  -- Tiles are shown in 4 states.
  ---- Lit, as they have been bought
  ---- Unlit, but CAN be bought because you have enough XP
  ---- Unlit, but CANNOT be bought as you have insufficient XP
  ---- Unlit and not within the area that can be lit right now

  local backing                 = self.tileScreenManager:getQuadFromIndex("lu_backing_dark")
  local edge                    = self.tileScreenManager:getQuadFromIndex("lu_backing_light")
  local num_backing             = self.tileScreenManager:getQuadFromIndex("shortcut_number_backing")
  local num_backing_horizontal  = self.tileScreenManager:getQuadFromIndex("shortcut_number_backing_horizontal")

  for y = 1, self.gridHeight do
    local god = G_Globals.skillFactions[y]
    local stats = self.game:getPlayerStats()
    local cursed = stats.cursedByGods[god]
    local blessed = stats.currentlyFollowingGods[god]

    local first_cell        = self.cells[y][3] -- Get the first action cell in the row
    local first_tile_data   = skillTileData[first_cell.tileDataName]
    local first_action_data = self.game.actorManager.actionClass:getActionDataWithName(first_tile_data.name)

    local is_moon_phase_compatible = self.game.actorManager.actionClass:getMoonPhaseCompatibility(first_action_data)

    local mult = 0.8

    local backing_col = {G_SecondaryColour[1] * mult, G_SecondaryColour[2] * mult, G_SecondaryColour[3] * mult, mult * 0.8}
    if blessed then backing_col = {G_PrimaryColour[1] * mult, G_PrimaryColour[2] * mult, G_PrimaryColour[3] * mult, mult * 0.8} end
    love.graphics.setColor(backing_col)

    love.graphics.rectangle("fill", ox,                         oy + (y-1) * tile_size_y-1, tile_size_x*2.45 - 3, base_tile_size_y + 4, 5, 5, 20) -- Draw backing under left side
    love.graphics.rectangle("fill", ox+tile_size_x*3 - 10,      oy + (y-1) * tile_size_y-1, G_RightPanelWidth-160, base_tile_size_y + 4, 5, 5, 10) -- Draw backing under Gifts
    love.graphics.draw(gTextureAtlas.texture, backing,  px + 4, oy + (y-1) * tile_size_y-1 + 5, 0, tile_scale + .1, tile_scale + .1)   -- Draw backing under God's heads

    if blessed then
      love.graphics.setColor(G_PrimaryColour)
      love.graphics.rectangle("line", ox,                       oy + (y-1) * tile_size_y-1, tile_size_x*2.45 - 3, base_tile_size_y + 4, 5, 5, 20)
      love.graphics.rectangle("line", ox+tile_size_x*3 - 10,    oy + (y-1) * tile_size_y-1, G_RightPanelWidth-160, base_tile_size_y + 4, 5, 5, 10)
    end

    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]

      local tile_data   = skillTileData[cell.tileDataName]
      local cost        = tile_data.cost
      local devotion    = self.game:getDevotion(god)

      local alpha = 1
      if not cell.isOpen and cost and devotion < cost then
        alpha = 0.7
      end

      if not cell.isBlocked then
        local flash_on  = false
        local base_colour = tools.cloneRGBA(G_SecondaryColour)

        if blessed then
          base_colour = tools.cloneRGBA(G_PrimaryColour)
        end

        local edge_colour = {1,1,1,1}
        local top_colour = {1,1,1,1}
        if  x == 1 then
          if blessed then
            local cols = {G_TertiaryColour, G_SecondaryColour, G_PrimaryColour, {1,1,1,1}}
            local index = math.floor(G_FixedFrame / 4)
            index = 1 + index % #cols
            top_colour = tools.deepcopy(cols[index])
          elseif cursed then
            top_colour = {0,0,0,1}
          end
        elseif x == 2 then
          top_colour = tools.cloneRGBA(G_SecondaryColour)
        end

        if cell.isOpen then
          if cell.justBoughtFlashTime == 0 or (cell.justBoughtFlashTime > 0 and cell.justBoughtFlashTime % 4 < 2) then
            flash_on = true
          end
        end

        if cell.isOpen then
          if flash_on then
            base_colour = tools.cloneRGBA(G_PrimaryColour)
          end
        elseif cell.isAvailable then
          top_colour[1] = top_colour[1] * alpha
          top_colour[2] = top_colour[2] * alpha
          top_colour[3] = top_colour[3] * alpha
          top_colour[4] = alpha
        else
          base_colour[4] = alpha* 0.3
          top_colour[1] = top_colour[1] * alpha * 0.8
          top_colour[2] = top_colour[2] * alpha * 0.8
          top_colour[3] = top_colour[3] * alpha * 0.8
          top_colour[4] = top_colour[4] * alpha * 0.8
        end

        if cursed then
--          base_colour[4] = alpha* 0.7
          top_colour[1] = top_colour[1] * 0
          top_colour[2] = top_colour[2] * 0
          top_colour[3] = top_colour[3] * 0
        end

        local px = ox + self:tileIndexToXOffset(x)
        local py = oy + (y-1) * tile_size_y

        if self.fraction >= 1 then
          if G_MouseHandler.hasLabel("CSkillTree") then
            local label = (x-1) .. ":" .. (y-1) -- Since this will be used to get the x and y position, we need to take into account that these cursor positions start from ZERO
            self.mouseRegionNames[#self.mouseRegionNames + 1] = label
            G_MouseHandler.addRegionWithLabelSubLabelAndRect("CSkillTree", label, {x1 = px, y1 = py, x2 = px + tile_size_x, y2 = py + tile_size_y})
          end
        end

        love.graphics.setColor(G_SecondaryColour)

        local bx = px + tile_size_x / 2 - 4
        local by = py + tile_size_y - 24
        local tile_data   = skillTileData[cell.tileDataName]
        assert(tile_data, "No tile data for:" ..  cell.tileDataName)
        local action_data = self.game.actorManager.actionClass:getActionDataWithName(tile_data.name)
        if action_data then
          local binding_for_skill = self:getBindingForSkillID(cell.tileDataName)
          if binding_for_skill ~= nil then
            love.graphics.setColor(base_colour)
            love.graphics.draw(gTextureAtlas.texture, num_backing_horizontal,  px + 48, by - 40, 0, tile_scale, tile_scale)

            local str = binding_for_skill
            if G_JoystickOn then
              str = G_Globals.specialStringForDrawingShortcutKey[binding_for_skill] -- Get the key displayed (Which may be as complex as 'Escape/E' and map it to a joystick input)
            end

            -- Draw outlined text
            local tw = G_Globals.mainFont:getWidth(str)
            tools.drawOutlinedText(str, px + 66 - tw / 2, by - 36, {1,1,1,1})
          end
        end

        if x > 2 and not cell.isOpen then
          love.graphics.setColor(G_TertiaryColour)
          if blessed then
            love.graphics.setColor(G_PrimaryColour)
          end
          love.graphics.draw(gTextureAtlas.texture, num_backing,  px + 12, by, 0, tile_scale, tile_scale)

          if cost and devotion < cost then
            if blessed then
              love.graphics.setColor(G_PrimaryColour[1] * 0.5,G_PrimaryColour[2]*0.5,G_PrimaryColour[3]*0.5,1)
            else
              love.graphics.setColor(0,0,0,1)
            end
          else
            love.graphics.setColor(1,1,1,1)
          end
          if cost then
            love.graphics.printf(cost .. "`", bx-14, by-1, 40, "center")
          end
        end

        if cost and devotion < cost then
          local r = base_colour[1] * alpha
          local g = base_colour[2] * alpha
          local b = base_colour[3] * alpha

          love.graphics.setColor({r,g,b,alpha})
        else
          love.graphics.setColor(base_colour)
        end

        -- Draw the backing
        if x > 2 then
          love.graphics.draw(gTextureAtlas.texture, backing,  px + 4, py + 4, 0, tile_scale, tile_scale)

          if cell.isOpen and flash_on then
            love.graphics.setColor(edge_colour)
            love.graphics.draw(gTextureAtlas.texture, edge,  px + 2, py + 2, 0, tile_scale, tile_scale)
          end
          -- If on the God's head, draw the devotion
        elseif x == 1 then
          love.graphics.setColor(0,0,0,1)
          local dev = self.game:getDevotion(god)
          love.graphics.printf(dev .. "`", px + 58, 2 + 16 + py, 50, "left")
          if dev > 0 and (G_FixedFrame % 20) > 10 then
            love.graphics.setColor(G_SecondaryColour)
          else
            love.graphics.setColor(1,1,1,1)
          end
          love.graphics.printf(dev .. "`", px + 58, 16 + py, 50, "left")
        elseif x == 2 and is_moon_phase_compatible then
          self.game:drawTinyRotatingMoon(px + 58, 22 + py, {1,1,1,1}, G_SecondaryColour, 1)
        end

        if cell.isAvailable or not G_HideSkills then
          local tile_data = skillTileData[cell.tileDataName]
          local sx = inner_sprite_x + px + 20
          local sy = inner_sprite_x + py + 20
          local quad = self.tileScreenManager:getQuadFromIndex(tile_data.tileIndex)
          local origin_x, origin_y  = self.tileScreenManager:getOriginXYFromIndex(tile_data.tileIndex)

          love.graphics.setColor(top_colour)
          love.graphics.draw(gTextureAtlas.texture, quad, sx, sy, 0, tile_scale, tile_scale, origin_x, origin_y)
        end
        love.graphics.setColor(1,1,1,1)
      end
    end
  end

  local cols = {G_TertiaryColour, G_SecondaryColour, G_PrimaryColour, {1,1,1,1}}
  local index = math.floor(G_FixedFrame / 4)
  index = 1 + index % #cols

  local scale_offset = (1-((G_FixedFrame % 40) / 40)) * 0.4
  local scale = tile_scale + scale_offset

  local cursor_colour = tools.deepcopy(cols[index])
  love.graphics.setColor(cursor_colour)
  local cx = ox - self.cursorOffsetX + self:tileIndexToXOffset(self.cursorPos.x + 1)
  local cy = oy - self.cursorOffsetY + self.cursorPos.y * tile_size_y
  love.graphics.draw(gTextureAtlas.texture, self.cursor, cx + tile_size_x / 2, cy + tile_size_x / 2, 0, scale, scale, 14, 14)
  love.graphics.setColor(1,1,1,1)

  ---------------------------------------------------------------
  local ox2 = math.lerp(G_Globals.pixelWidth,   G_InventoryDisplayX,    f)

  self:drawTextBox(ox2, oy + tile_size_y * self.gridHeight + 3)

  G_drawExitButtonOnPanel("CSkillTree")

  love.graphics.setColor(1,1,1,1)
end

---------------------------------------------------------------
function CSkillTree:drawTextBox(x, y)
  if self.currentTileTitle == nil or self.currentTileTitle == "Block" then return end

  local box_w = G_Globals.screenWidth - G_InventoryDisplayX - 1
  local box_h = G_Globals.screenHeight - y - 1
  tools.drawEdgedBox(x, y, box_w, box_h, G_SecondaryColour, {0,0,0,0.8})

  local font = love.graphics.getFont()
  local title_text_height = tools.getTextHeightGivenFontStringAndWidth(font,  self.currentTileTitle,  box_w)

  love.graphics.setColor(G_SecondaryColour)

  love.graphics.line(x, y + title_text_height + 2, x + box_w, y + title_text_height + 2)

  love.graphics.setColor(1,1,1,1)
  love.graphics.printf(self.currentTileTitle, x, y, box_w, "center")

  local x2 = x + 4
  local y2 = y + 32

  local action_data   = self:getSkillDataAtCursor()
  local name          = self:getSkillNameAtCursor()
  local cell          = self:getCellAtCursor()

  local bottom_y = (G_ItemInfoDisplayHeight - G_FontStep * 1) - 2

  local joystick_enter_string = nil
  if G_JoystickOn then
    joystick_enter_string =  G_Globals.specialStringForDrawingJoystickInput["Confirm"]
  end

  if action_data then
    local binding_for_skill       = self:getBindingForSkillID(name)

    local moon_phase_compatible   = self.game.actorManager.actionClass:getMoonPhaseCompatibility(action_data)
    local god_compatibility       = self.game.actorManager.actionClass:getGodDevotionCompatibility(action_data)
    local god_offended            = self.game.actorManager.actionClass:getGodOffenceCompatibility(action_data)
    local energy_cost             = self.game.actorManager.actionClass:getPlayerEnergyCost(action_data)

    local col2 = tools.cloneRGBA(G_PrimaryColour)
    if god_compatibility then -- Flash this text
      if G_FixedFrame % 20 > 10 then
        col2 = colourList[WHITE]
      end
    end

    self.game:drawIconAndValue("energy", energy_cost,  x2, y2, -24, G_PrimaryColour, col2)

    local moon_cost_text_offset = 60
    if god_compatibility and moon_phase_compatible then
      love.graphics.setColor(G_SecondaryColour)
      love.graphics.printf("（獻身 + 月相消耗減免：50% 與 -10）", x + moon_cost_text_offset, y2, box_w - moon_cost_text_offset, "left"); y = y + G_FontStep
    elseif god_offended then
      love.graphics.setColor(G_SecondaryColour)
      love.graphics.printf("- 遭詛咒：無法使用神賜", x + moon_cost_text_offset, y2, box_w - moon_cost_text_offset, "left"); y = y + G_FontStep
--      love.graphics.printf("- Cursed cost penalty: 200%", x + moon_cost_text_offset, y2, box_w - moon_cost_text_offset, "left"); y = y + G_FontStep
    elseif god_compatibility then
      love.graphics.setColor(G_SecondaryColour)
      love.graphics.printf(" 獻身消耗減免：50%", x + moon_cost_text_offset, y2, box_w - moon_cost_text_offset, "left"); y = y + G_FontStep
    elseif moon_phase_compatible then
      love.graphics.setColor(G_SecondaryColour)
      love.graphics.printf(" 月相消耗減免：-10", x + moon_cost_text_offset, y2, box_w - moon_cost_text_offset, "left"); y = y + G_FontStep
    else
      love.graphics.setColor(G_SecondaryColour)
      love.graphics.printf(" 無獻身消耗修正", x + moon_cost_text_offset, y2, box_w - moon_cost_text_offset, "left"); y = y + G_FontStep
    end

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.line(x, y + G_FontStep + 12, x+box_w+2, y+ G_FontStep + 12)
    y = y + 12

    -----------------------------
    y = y + G_FontStep
    self:drawTargetData(action_data, x2, y, box_w)

    -----------------------------
    y = y + G_FontStep
    self:drawValidUseArea(action_data, x2, y, box_w)

    -----------------------------
    y = y + G_FontStep
    y = y + G_FontStep
    love.graphics.printf(self.currentTileText, x2, y, box_w - 5, "left")

    local bottom_y  = (G_ItemInfoDisplayHeight - G_FontStep * 1) - 2
    local bottom_y2 = (G_ItemInfoDisplayHeight - G_FontStep * 2) - 3
    local bottom_y3 = (G_ItemInfoDisplayHeight - G_FontStep * 3) - 3

    -----------------------------
    if cell.isOpen then
      local is_outside = self.game:isWorldOutside()
      love.graphics.setColor(G_PrimaryColour)

      local w = G_RightPanelWidth - 8
      if G_JoystickOn then
        local t = nil
        if G_Input.isDown(IM_INPUT.view_shortcut) then
          t = "Choose a shortcut: " ..
          G_Globals.specialStringForDrawingShortcutKey["1"] ..
          G_Globals.specialStringForDrawingShortcutKey["2"] ..
          G_Globals.specialStringForDrawingShortcutKey["3"] ..
          G_Globals.specialStringForDrawingShortcutKey["4"] ..
          G_Globals.specialStringForDrawingShortcutKey["5"] ..
          G_Globals.specialStringForDrawingShortcutKey["6"] ..
          G_Globals.specialStringForDrawingShortcutKey["7"] ..
          G_Globals.specialStringForDrawingShortcutKey["8"] ..
          G_Globals.specialStringForDrawingShortcutKey["9"] ..
          G_Globals.specialStringForDrawingShortcutKey["0"]
        else
          t = "Hold " .. G_Globals.specialStringForDrawingJoystickInput["AssignShortcuts"] .. " to assign a shortcut"
        end
        love.graphics.printf(t, x, bottom_y2, box_w, "center")
      else
        -- We don't show which things to press
        love.graphics.printf("Press 1-0 to assign to a key", x, bottom_y2, box_w, "center")
      end

      love.graphics.setColor(colourList[WHITE])
      if (is_outside == false or action_data.canUseInOverworld) or (is_outside and self.game.actorManager.player.isSailing and action_data.canUseAsShip) then
        self:printEnterDetails("Use Now", x, bottom_y, box_w, joystick_enter_string)
      else
        love.graphics.printf("[Cannot use here!]", x, bottom_y, box_w, "center");
      end

      if binding_for_skill == nil then
        love.graphics.setColor(colourList[WHITE])
        love.graphics.printf("Shortcut: None", x, bottom_y3, box_w, "center"); y = y + G_FontStep
      else
        local str = binding_for_skill
        if G_JoystickOn then
          str = G_Globals.specialStringForDrawingJoystickInput[binding_for_skill]
        end
        love.graphics.printf("Shortcut key: " .. str, x, bottom_y3, box_w, "center");
      end
    else

    end
  else
    if self.currentTileText then
      y = y2
      love.graphics.printf(self.currentTileText, x2, y, box_w, "left")
    end
  end

  ---------------------------------------------
  love.graphics.setColor(G_PrimaryColour)
  local god = G_Globals.skillFactions[self.cursorPos.y + 1]
  if self.cursorPos.x == 0 then
    if self.game:isDedicatedToGod(god) then
      self:printEnterDetails("祈求救贖（你已獻身於此神祇）", x, bottom_y, box_w, joystick_enter_string)
    elseif self.game:isCursedByGod(god) then
      love.graphics.printf("你已遭此神祇詛咒。焚燒其聖像以解除此苦痛。", x, bottom_y, box_w, "center")
    else
      self:printEnterDetails("獻身於此神祇（使用此神祇的神賜時精力消耗降低 50%）", x, bottom_y, box_w, joystick_enter_string)
    end
  elseif self.currentTileTitle == "Devotional Tasks" then
    local achievements = self.game:getAchievements()
    local task_strings = achievements.getTaskStringsForGod(god)

    -- Draw achievements
    for i = 1, #task_strings do
      if not task_strings[i][1] then
        love.graphics.setColor(G_PrimaryColour)
      else
        love.graphics.setColor(G_TertiaryColour)
      end

      local str = task_strings[i][2]
      if not str then break end
      love.graphics.printf(str, x2, y2, box_w, "left")

      str = task_strings[i][3]
      love.graphics.printf(str, x2 + 500, y2, box_w, "left")

      str = task_strings[i][4]
      love.graphics.printf(str, x2 + 600, y2, box_w, "left")

      y2 = y2 + G_FontStep * 1
    end
  end

  if cell.isOpen == false and cell.isAvailable and --[[self.currentTileTitle ~= "Initiation" and ]]self.currentTileTitle ~= "Block" then
--    love.graphics.printf('("' .. gGlobals.godData[self.currentFaction].name .. '")', x , y + box_h - 54, box_w, "center")
    local devotion = self.game:getDevotion(god) -- self.game:getPlayerStats().experience
    local tile_data = skillTileData[cell.tileDataName]
    local cost = tile_data.cost
    local y3 = G_ItemInfoDisplayHeight - G_FontStep * 1 - 2

    if cost then
      if devotion < cost then
        love.graphics.setColor(self.game.badColour)
        love.graphics.printf("Insufficient Devotion. Cost: " ..  cost .. "` (you need " .. cost-devotion .. "` more)", x2, y3, box_w, "center")
      else
        love.graphics.setColor(self.game.goodColour)
        self:printEnterDetails("Attain for " ..  cost .. "` (you have " .. devotion .. "`)", x2, y3, box_w, joystick_enter_string)
      end
    end
  end
end

--------------------------------------------------------
function CSkillTree:printEnterDetails(detail_text, x, y, w, special_string)
  local str = G_getEnterGlyphString()

  love.graphics.printf(str .. " = " .. detail_text, x, y, w, "center")
end

--------------------------------------------------------------
function CSkillTree:drawTargetData(action_data, x2, y, box_w)
  local font = love.graphics.getFont()
  love.graphics.setColor(G_PrimaryColour)
  local tt = "目標類型："
  local rt = "射程："
  local dt = "範圍："
  local third = math.floor(box_w / 3)
  love.graphics.printf(tt, x2 + third * 0,    y, third, "left")
  love.graphics.printf(rt, x2 + third * 1.2,  y, third, "left")
  love.graphics.printf(dt, x2 + third * 2,    y, third, "left")
  love.graphics.setColor(colourList[WHITE])

  local targeting = ""
  local range = 0
  local radius = 0
  if action_data.targetingType == "target" then
    targeting = "敵方目標"
  elseif action_data.targetingType == "location" then
    targeting = "游標指定"
    range =   action_data.distance or 0
    radius =  action_data.radius or 0
  elseif action_data.targetingType == "direction" then
    targeting = "指定方向"
    range = action_data.distance
  else
    targeting  = "無"
  end

  local tt_x_off = font:getWidth(tt) + 6
  local rt_x_off = font:getWidth(rt) + 6
  local dt_x_off = font:getWidth(dt) + 6

  love.graphics.printf(targeting, x2 + tt_x_off + third * 0, y, third, "left");
  love.graphics.printf(tostring(range),     x2 + rt_x_off + third * 1.2, y, third, "left");
  love.graphics.printf(tostring(radius),    x2 + dt_x_off + third * 2, y, third, "left");
end

--------------------------------------------------------------
function CSkillTree:drawValidUseArea(action_data, x2, y, box_w)
  local font = love.graphics.getFont()
  local ca = "可使用區域："
  local ca_x_off = font:getWidth(ca) + 6
  love.graphics.setColor(G_PrimaryColour)
  love.graphics.printf(ca, x2, y, box_w, "left");

  love.graphics.setColor(colourList[WHITE])
  if action_data.canUseInOverworld then
    love.graphics.printf("任何地點", x2 + ca_x_off, y, box_w, "left");
  else
    love.graphics.printf("僅限區域地圖", x2 + ca_x_off, y, box_w, "left");
  end
end

----------------------------
function CSkillTree:clearBindingsForSkillWithID(id)
  for i, v in pairs(self.skillBindings) do
    if v == id then self.skillBindings[i] = nil end
  end
end

----------------------------
function CSkillTree:getBindingForSkillID(id)
  for i, v in pairs(self.skillBindings) do
    if v == id then return G_ShortcutKeys[i] end
  end
  return nil
end

---------------------------------------------------------------
function CSkillTree:isBlockingKeypresses()
  return self.isOpen or self.fraction > 0
end

---------------------------------------------------------------
function CSkillTree:getAsData()
  local data = {}
  data.currentFaction = self.currentFaction
  data.cursorPos = self.cursorPos
  data.cells = tools.deepcopy(self.cells)
  return data
end
---------------------------------------------------------------
function CSkillTree:getCellXYFromTableWithName(t, n)
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local skill = t[y][x]
      if skill.tileDataName == n then
        return x, y
      end
    end
  end
end

---------------------------------------------------------------
function CSkillTree:loadFromData(data)
  self.currentFaction = data.currentFaction
  self.cursorPos = data.cursorPos
  local cells = tools.deepcopy(data.cells) -- This has the order that cells were saved in

  -- Now we have to go through the names they were saved under, and ensure that the cells with the same NAMES get the right data, not those with the same XY posiiton
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local saved_cell = cells[y][x]
      local x2, y2 = self:getCellXYFromTableWithName(cells, saved_cell.tileDataName) -- Find the CURRENT position of the cell with the name saved with this cell

      -- Set the cell in whatever position it now lives in
      local cell = self.cells[y2][x2]
      cell.isOpen = saved_cell.isOpen
      cell.isAvailable = saved_cell.isAvailable
    end
  end
end

---------------------------------------------------------------
function CSkillTree:activateAllSkillsInGrid()
  local skills = {}
  for y = 1, self.gridHeight do
    for x = 1, self.gridWidth do
      local cell = self.cells[y][x]
      local tile_data = skillTileData[cell.tileDataName]
      if tile_data and self.game.actorManager.actionClass:getActionDataWithName(cell.tileDataName) then
        self:activateCellForGridFactionAtXY(x, y)
        skills[#skills+1] = cell.tileDataName
      end
    end
  end
  return skills
end
---------------------------------------------------------------
return CSkillTree

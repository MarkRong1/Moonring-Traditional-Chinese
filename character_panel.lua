local class         = require "library.middleclass"
local colourList    = require "colour_list"
local easing        = require "library.easing"

CCharacterPanel = class('CCharacterPanel')

function CCharacterPanel:initialize(game)
  self.isOpen = false
  self.game = game
  self.actorManager = game.actorManager
  self.fraction = 0

  self.inventoryPanel   = self.game.inventoryPanel
  self.buyPanel         = self.game.buyPanel
  self.sellPanel        = self.game.sellPanel
  self.skillTree        = self.game.skillTree
end

--------------------------------------------------------
function CCharacterPanel:processKeyPresses()
  if G_Input.isPressed(IM_INPUT.map) then
    self.game.showCharacterPanel = false
    if not self.game.isMapOpen then
      self.game:toggleMap()
    end
  elseif G_Input.isPressed(IM_INPUT.toggle_top_menu) then
    self.game.showCharacterPanel = false
    self.game:toggleIsTopMenuOpen()
  elseif G_Input.isPressed(IM_INPUT.inventory) then
    self.game.showCharacterPanel = false
    self.game:setIsInventoryPanelOpen(true)
    self.game:setIsNotePanelOpen(false)
  elseif G_Input.isPressed(IM_INPUT.gods) then
    if not self.game:hasKilledGods() then
      self.game.showCharacterPanel = false
      self.game:setIsSkillTreeOpen(true)
    elseif not self.game.alertBox.isOpen then
      G_playSFXRSound("error")
      self.game:openAlertBox("The {col1}Gods{white} screen is not available at this time.")
    end
    return true
  elseif G_Input.isPressed(IM_INPUT.inventory) then
    self.game:setIsMapOpen(true)
  elseif G_Input.isPressed(IM_INPUT.notes) then
    self.game:setIsNotePanelOpen(not self.game.notePanel.isOpen)
  elseif G_Input.isPressed(IM_INPUT.cancel) or G_Input.isPressed(IM_INPUT.character) or G_Input.isPressed(IM_INPUT.toggle_gui) then
    self.game.showCharacterPanel = false
    G_playSound("page_close")
    return true
  elseif (G_Input.isPressed(IM_INPUT.confirm)
          or G_Keyboard.isKeyPressed("space")
          or G_Input.isPressed(IM_INPUT.up) or G_Input.isPressed(IM_INPUT.down) or G_Input.isPressed(IM_INPUT.left) or G_Input.isPressed(IM_INPUT.right)
          or G_MouseHandler.getClick(1))
    and (self.fraction == 1 and self.game.inventoryPanel.isOpen == false and self.game.sellPanel.isOpen == false and self.game.buyPanel.isOpen == false)
  then
    if not self.game.alertBox:isBlockingKeypresses() then
      G_MouseHandler.eatClick(1)
      self.game.showCharacterPanel = false
      G_playSound("page_close")
      return true
    end
  end

  return false
end


----------------------------
function CCharacterPanel:isBlockingKeypresses()
  return self.isOpen or self.fraction > 0
end

------------------------------------------------------------------------------------
function CCharacterPanel:draw()
  if self.isOpen == false and self.fraction <= 0 then
    return
  end

  self:drawCharacterArea(math.lerp(-G_CharacterDisplayWidth,    G_CharacterDisplayX,    self.fraction), G_CharacterDisplayY)
end

----------------------------
function CCharacterPanel:checkIfIgnoringProspectiveItems()
  if self.inventoryPanel:isBlockingKeypresses() == false and self.buyPanel:isBlockingKeypresses() == false and self.sellPanel:isBlockingKeypresses() == false and self.skillTree:isBlockingKeypresses() == false then
    return true
  end
  return false
end -- We don't care about prospective values until the inventory is open


------------------------------------------------------------------------------------
function CCharacterPanel:update(dt)
    local old_f = self.fraction
  if self.isOpen then
    self.fraction = self.fraction + dt * 10
  else
    self.fraction = self.fraction - dt * 10
  end
  self.fraction = math.clamp(self.fraction, 0, 1)
end

------------------------------------------------------------------------------------
function CCharacterPanel:drawCharacterArea(x, y)
  local game                  = self.game
  local player                = game.actorManager.player
  local player_stats          = game:getPlayerStats()
  local w                     = G_CharacterDisplayWidth - 10

  tools.drawEdgedBox(x, y, G_CharacterDisplayWidth, G_CharacterDisplayHeight, G_SecondaryColour, colourList[BLACK])
  tools.drawEdgedBox(x, y, G_CharacterDisplayWidth, G_Globals.panelTitleBoxDepth, G_SecondaryColour, colourList[BLACK])

  x = x + 4

  love.graphics.setColor(1,1,1,1)
  love.graphics.printf(player_stats.name .. ": 角色面板",              x, y, w, "center")

  y = y + G_Globals.panelTitleBoxDepth + 2

  local mini_step = math.ceil(G_FontStep * 0.32)

  -- Find the current weapon and selected weapon in the inventory
  local hilighted_item = nil
  if self.inventoryPanel.isOpen then
    _, hilighted_item = game:overloadCurrentAndHilightedWeaponsFromInventory()
  elseif self.buyPanel.isOpen then
    _, hilighted_item = game:overloadCurrentAndHilightedWeaponsFromBuyPanel()
  elseif self.sellPanel.isOpen then
    _, hilighted_item = game:overloadCurrentAndHilightedWeaponsFromSellPanel()
  end

  -- Don't show the stat alterations of things we need to identify
  if hilighted_item and not self.game:isObjectDataIdentified(hilighted_item) then
    hilighted_item = nil
  end

  if self:checkIfIgnoringProspectiveItems() then hilighted_item = nil end

  local current_player_attrs        = player_stats.currentAttributes
  local potential_player_attrs      = tools.deepcopy(game.potentialAttributes)

  local gap_between_line_and_icon = 4
  local x2 = math.floor((math.floor(x+(w/2)+gap_between_line_and_icon) * 2) / 2)
  love.graphics.setColor(G_SecondaryColour)

  local w3 = math.floor((w/2)-2)
  local w4 = math.floor(w3 - gap_between_line_and_icon) - 2

  -- Draw main stats
  ------------------------------
  love.graphics.setColor(G_SecondaryColour)
  local y3 = y + G_FontStep * 2 + 6
  love.graphics.line(x-2, y3, x+w+6, y3)
  love.graphics.line(x2 - gap_between_line_and_icon, y, x2-gap_between_line_and_icon, y3)
  love.graphics.line(x2 - gap_between_line_and_icon, y3, x2-gap_between_line_and_icon, y3+G_FontStep)

  ------------------------------
  y = y + 2
  local gap = 30

  self:printIconSlashStat("health",  math.ceil(player.health),  current_player_attrs.maxHealth, potential_player_attrs.maxHealth,  x, y, -gap);
  self:printIconSlashStat("energy",  current_player_attrs.energy,  current_player_attrs.maxEnergy, potential_player_attrs.maxEnergy, x2, y, -gap);
  -- Draw money
  y = y + G_FontStep

  -----------------------------------
  -- Draw weight
  local current_weight,   current_max_weight    = game:getRawPlayerBurdenAndMaxBurden()
  local potential_weight, potential_max_weight  = game:getRawPlayerBurdenAndMaxBurden(hilighted_item, game.skillTree.isOpen)

  self:printWeight("weight", math.ceil(current_weight), math.ceil(current_max_weight),  math.ceil(potential_weight),  math.ceil(potential_max_weight), x, y, -gap);

  local speed             = game:getPlayerTickCostMultiplier()
  local potential_speed   = game:getPlayerTickCostMultiplier(hilighted_item, game.skillTree.isOpen)

  if G_EngagementReducesSpeed and player.isNextToEnemy then
    speed           = speed / G_Globals.engagementSpeedMultiplier
    potential_speed = potential_speed / G_Globals.engagementSpeedMultiplier
  end

  if player.isSailing and self.game:isWorldOutside() then
    if player.isGrappled then
      speed = speed * G_Globals.grappledTimeMultiplier
    end
  elseif player.isTorpid then -- Torpor does not affect people sailing
    speed = speed * G_Globals.torporTimeMultiplier
    potential_speed = potential_speed * G_Globals.torporTimeMultiplier
  end

  speed           = 1 / speed--roundTo2DP(1 / speed) * 100
  potential_speed = 1 / potential_speed --roundTo2DP(1 / potential_speed) * 100

  game.tileScreenManager:directDrawXYIndexWithColRGB("speed", x2, y+2, G_PrimaryColour, 0, 2, 2)
  love.graphics.setColor(G_PrimaryColour)
  self:printStatAsPercentage("",    speed,     potential_speed,      x2,    y, -gap); y = y + G_FontStep

  -- Draw the Gold/XP bar
  y = y + 6

  self:drawIconAndValue("guineas",  player_stats.money,     nil,  x,  y-1, -gap, false,  game.skillTree.isOpen)

  y   = y + G_FontStep
  love.graphics.setColor(G_SecondaryColour)
  love.graphics.line(x-2, y, x+w+6, y)
  love.graphics.setColor(1,1,1,1)
  -- End drawing XP bar

  y = y + 7

  x2  = math.floor(x+(w/2)+10)

  local old_gFontStep = G_FontStep
  G_FontStep = G_FontStep - 2
  ---------------------------------------------------------------------------------------------------------------------------------------
  self:printStat("力量:",     current_player_attrs.strength,      potential_player_attrs.strength,      x,    y, w3, false, "+");
  self:printStat("靈巧:",      current_player_attrs.finesse,       potential_player_attrs.finesse,       x2,   y, w4, false, "+"); y = y + G_FontStep
  self:printStat("智力:",    current_player_attrs.intellect,     potential_player_attrs.intellect,     x,    y, w3, false, "+");
  self:printStat("感知:",   current_player_attrs.perception,    potential_player_attrs.perception,    x2,    y, w4, false, "+"); y = y + G_FontStep
  self:printStat("耐力:",    current_player_attrs.endurance,     potential_player_attrs.endurance,     x,   y, w3, false, "+");

  local f_luck = current_player_attrs.luck
  local p_luck = potential_player_attrs.luck

  if player.powers.luck and player.powers.luck > 0 then
    f_luck = f_luck + G_Globals.luckPowerBonus
    p_luck = p_luck + G_Globals.luckPowerBonus
  end
  self:printStat("幸運:",         f_luck,         p_luck,           x2,   y, w4, false, "+"); y = y + G_FontStep
  y = y + mini_step
  ---------------------------------------------------------------------------------------------------------------------------------------
  -- Prep stats
  ---------------------------------------------------------------------------------------------------------------------------------------
  local f_physical,  f_magical, f_var = 0,0,0
  local p_physical,  p_magical, p_var = 0,0,0
  local f_critical,  p_critical = 0, 0
  local f_rot, f_madness, f_stun, f_torpor, f_blindness, f_bleeding, f_flame, f_poison = 0, 0, 0, 0, 0, 0, 0, 0
  local p_rot, p_madness, p_stun, p_torpor, p_blindness, p_bleeding, p_flame, p_poison = 0, 0, 0, 0, 0, 0, 0, 0

   ---------------------------------------------------------------------------------------------------------------------------------------
  -- Display melee stats of current and prospective other weapons
  ---------------------------------------------------------------------------------------------------------------------------------------
  love.graphics.setColor(colourList[WHITE])
  love.graphics.printf("近戰", x, y+3, G_CharacterDisplayWidth, "center"); y = y + G_FontStep
  love.graphics.setColor(G_SecondaryColour)--colourList[WHITE])
  love.graphics.line(x-3, y + 1,          x + w + 6, y + 1)
  love.graphics.line(x-3, y - G_FontStep, x + w + 6, y - G_FontStep)

  love.graphics.setColor(colourList[WHITE])

  f_physical, f_magical, f_var = player:getFinalMeleeStats(nil, nil, true)
  p_physical, p_magical, p_var = player:getFinalMeleeStats(hilighted_item, game.skillTree.isOpen, true)
  f_critical = player:getFinalMeleeCrit()
  p_critical = player:getFinalMeleeCrit(hilighted_item, game.skillTree.isOpen)
  y = y + 5
  self:printDamageStat("物理DPS:",        f_physical,  p_physical, f_var, p_var, x,  y, w3)
  self:printDamageStat("魔法DPS:",         f_magical,   p_magical,  f_var, p_var, x2, y, w4); y = y + G_FontStep
  self:printStatAsPercentage("暴擊機率:",      f_critical,  p_critical,        x,  y, w3)

  local current_weapon = player:getInventoryItemWithID(player.meleeInventoryID)
  local bonus = math.floor(G_Globals.oneHandedCritBonus * 100)

  if hilighted_item then
    love.graphics.setColor(0,1,0,1)--colourList[WHITE])
  else
    love.graphics.setColor(G_PrimaryColour)--colourList[WHITE])
  end

  local bonus_str = "(+" .. bonus .. "% Free Hand Bonus!)"
  local extra = ""
  if hilighted_item and (hilighted_item.category == "shield" or hilighted_item.category == "melee") then
    if  (hilighted_item.category ~= "shield" and not player:hasShield())
    and (hilighted_item.category == "melee" and hilighted_item.hands == 1) and hilighted_item.category ~= "shield" then
      extra = bonus_str
    end
  elseif current_weapon and not player:hasShield() and current_weapon.hands == 1 then
      extra = bonus_str
  end
  love.graphics.printf(extra, x2, y, w4, "left")
  love.graphics.setColor(colourList[WHITE])

  y = y + G_FontStep

  f_rot, f_madness, f_stun, f_torpor, f_blindness, f_bleeding, f_flame, f_poison = player:getFinalMeleeStatusEffectStats()
  p_rot, p_madness, p_stun, p_torpor, p_blindness, p_bleeding, p_flame, p_poison = player:getFinalMeleeStatusEffectStats(hilighted_item, game.skillTree.isOpen)
  
  self:printStatAsPercentage("腐爛:",          f_rot,        p_rot,        x,  y, w3)
  self:printStatAsPercentage("狂亂:",      f_madness,    p_madness,    x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("昏迷:",         f_stun,       p_stun,       x,  y, w3);
  self:printStatAsPercentage("癱瘓:",       f_torpor,     p_torpor,     x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("失明:",    f_blindness,  p_blindness,  x,  y, w3);
  self:printStatAsPercentage("流血:",        f_bleeding,   p_bleeding,   x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("火焰:",        f_flame,      p_flame,      x,  y, w3);
  self:printStatAsPercentage("毒素:",       f_poison,     p_poison,     x2,  y, w4); y = y + G_FontStep
  y = y + mini_step

  ---------------------------------------------------------------------------------------------------------------------------------------
  -- Display ranged stats of current and prospective other weapons
  ---------------------------------------------------------------------------------------------------------------------------------------
  love.graphics.setColor(colourList[WHITE])
  love.graphics.printf("遠距", x, y+3, G_CharacterDisplayWidth, "center"); y = y + G_FontStep
  love.graphics.setColor(G_SecondaryColour)--colourList[WHITE])
  love.graphics.line(x-3, y + 1,          x + w + 6, y + 1)
  love.graphics.line(x-3, y - G_FontStep, x + w + 6, y - G_FontStep)

  love.graphics.setColor(colourList[WHITE])

  f_physical, f_magical, f_var = player:getFinalRangedStats(nil, nil, true)
  p_physical, p_magical, p_var = player:getFinalRangedStats(hilighted_item, game.skillTree.isOpen, true)

  f_critical = player:getFinalRangedCrit()
  p_critical = player:getFinalRangedCrit(hilighted_item, game.skillTree.isOpen)
  y = y + 5
  self:printDamageStat("物理DPS:",    f_physical, p_physical,  f_var, p_var, x,  y, w3)
  self:printDamageStat("魔法DPS:",     f_magical, p_magical,    f_var, p_var, x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("暴擊機率:",      f_critical,  p_critical,        x,  y, w3)
  local f_range = player:getFinalPlayerRange()
  local p_range = player:getFinalPlayerRange(hilighted_item, game.skillTree.isOpen)

  if p_range == nil then
    tools.printTwoThings("射程:", "無", x2,  y, w4, G_PrimaryColour, G_SecondaryColour)
  else
    f_range = f_range or 0
    self:printStat("射程:",         f_range, p_range, x2,  y, w4)
  end

  y = y + G_FontStep

  f_rot, f_madness, f_stun, f_torpor, f_blindness, f_bleeding, f_flame, f_poison = player:getFinalRangedStatusEffectStats()
  p_rot, p_madness, p_stun, p_torpor, p_blindness, p_bleeding, p_flame, p_poison = player:getFinalRangedStatusEffectStats(hilighted_item, game.skillTree.isOpen)

  self:printStatAsPercentage("腐爛:",          f_rot,        p_rot,        x,  y, w3)
  self:printStatAsPercentage("狂亂:",      f_madness,    p_madness,    x2, y, w4); y = y + G_FontStep
  self:printStatAsPercentage("昏迷:",         f_stun,       p_stun,       x,  y, w3);
  self:printStatAsPercentage("癱瘓:",       f_torpor,     p_torpor,     x2, y, w4); y = y + G_FontStep
  self:printStatAsPercentage("失明:",    f_blindness,  p_blindness,  x,  y, w3);
  self:printStatAsPercentage("流血:",        f_bleeding,   p_bleeding,   x2, y, w4); y = y + G_FontStep
  self:printStatAsPercentage("火焰:",        f_flame,      p_flame,      x,  y, w3);
  self:printStatAsPercentage("毒素:",        f_poison,     p_poison,    x2, y, w4); y = y + G_FontStep

  y = y + mini_step

  ---------------------------------------------------------------------------------------------------------------------------------------
  -- Display armour stats of current and prospective other weapons
  ---------------------------------------------------------------------------------------------------------------------------------------
  love.graphics.setColor(colourList[WHITE])
  love.graphics.printf("防禦", x, y+3, G_CharacterDisplayWidth, "center"); y = y + G_FontStep
  love.graphics.setColor(G_SecondaryColour)--colourList[WHITE])
  love.graphics.line(x-3, y + 1,          x + w + 6, y + 1)
  love.graphics.line(x-3, y - G_FontStep, x + w + 6, y - G_FontStep)

  love.graphics.setColor(colourList[WHITE])

  local action_class = self.game.actorManager:getActionClass()

  f_physical, f_magical = player:getAllDefStats()
  p_physical, p_magical = player:getAllDefStats(hilighted_item, game.skillTree.isOpen)

  f_physical  = action_class.getDefenceValueAsInverseFraction(f_physical)
  f_magical   = action_class.getDefenceValueAsInverseFraction(f_magical)
  p_physical  = action_class.getDefenceValueAsInverseFraction(p_physical)
  p_magical   = action_class.getDefenceValueAsInverseFraction(p_magical)
  y = y + 5
  self:printStatAsPercentage("物理: ",  f_physical , p_physical, x,  y, w3);-- y = y + gFontStep
  self:printStatAsPercentage("魔法: ",   f_magical,  p_magical,  x2,  y, w4); y = y + G_FontStep

  f_rot, f_madness, f_stun, f_torpor, f_blindness, f_bleeding, f_flame, f_poison = player:getAllStatusEffectDefStats()
  p_rot, p_madness, p_stun, p_torpor, p_blindness, p_bleeding, p_flame, p_poison = player:getAllStatusEffectDefStats(hilighted_item, game.skillTree.isOpen)

  f_rot       = f_rot / 100
  f_madness   = f_madness / 100
  f_stun      = f_stun / 100
  f_torpor    = f_torpor / 100
  f_blindness = f_blindness / 100
  f_bleeding  = f_bleeding / 100
  f_flame     = f_flame / 100
  f_poison    = f_poison / 100

  p_rot       = p_rot / 100
  p_madness   = p_madness / 100
  p_stun      = p_stun / 100
  p_torpor    = p_torpor / 100
  p_blindness = p_blindness / 100
  p_bleeding  = p_bleeding / 100
  p_flame     = p_flame / 100
  p_poison    = p_poison / 100

  self:printStatAsPercentage("腐爛:",          f_rot,        p_rot,        x,  y, w3)
  self:printStatAsPercentage("狂亂:",      f_madness,    p_madness,    x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("昏迷:",         f_stun,       p_stun,       x,  y, w3)
  self:printStatAsPercentage("癱瘓:",       f_torpor,     p_torpor,     x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("失明:",    f_blindness,  p_blindness,  x,  y, w3)
  self:printStatAsPercentage("流血:",        f_bleeding,   p_bleeding,   x2,  y, w4); y = y + G_FontStep
  self:printStatAsPercentage("火焰:",        f_flame,      p_flame,      x,  y, w3)
  self:printStatAsPercentage("毒素:",       f_poison,     p_poison,   x2,  y, w4); y = y + G_FontStep

  y = y + mini_step
  ---------------------------------------------------------------------------------------------------------------------------------------

  love.graphics.setColor(colourList[WHITE])
  love.graphics.printf("雜項", x, y+3, G_CharacterDisplayWidth, "center"); y = y + G_FontStep
  love.graphics.setColor(G_SecondaryColour)--colourList[WHITE])
  love.graphics.line(x-3, y + 1,          x + w + 6, y + 1)
  love.graphics.line(x-3, y - G_FontStep, x + w + 6, y - G_FontStep)

  ---------------------------------------------------------------------------------------------------------------------------------------
  local f_blocking  = 0
  local shield = player:getShieldData()
  if shield ~= nil then
    f_blocking = player:getDeterioratedShieldValueOfObject(shield)
  end

  local p_blocking  = 0
  if hilighted_item ~= nil then
    if hilighted_item.category ~= "shield" then p_blocking = f_blocking else
      p_blocking = player:getDeterioratedShieldValueOfObject(hilighted_item)
    end
  end

  if game.skillTree.isOpen then
    p_blocking = f_blocking
  end

  if player:isBlindFaithActive() then
    p_blocking = p_blocking + G_Globals.blindFaithParryFraction
    f_blocking = f_blocking + G_Globals.blindFaithParryFraction
  end

  local f_visibility = game:getStealthAfterEquipmentAndStatusAlteration()
  local p_visibility = game:getStealthAfterEquipmentAndStatusAlteration(hilighted_item, game.skillTree.isOpen)
  y = y + 5
  self:printStat(             "潛行:",    f_visibility,  p_visibility,  x,  y, w3);
  self:printStatAsPercentage( "格擋:",      f_blocking, p_blocking,       x2,   y, w4); y = y + G_FontStep

  local current_dodge   = game:getPlayerDodge()
  local potential_dodge = game:getPlayerDodge(hilighted_item, game.skillTree.isOpen)

  if player:isLuckActive() then
    current_dodge = 1
  end

  if player.isVulnerable and G_FixedFrame % 40 < 20 then
    tools.printTwoThings("閃避:", "黏性!", x, y, w3, G_PrimaryColour, {1,1,1,1})
  else
    self:printDodgeAsPercentage( "閃避:",      current_dodge, potential_dodge,        x,  y, w3, hilighted_item)
  end

  G_FontStep = old_gFontStep
end

----------------------------
-- Print a formatted stat based on its actual and prospective new value
function CCharacterPanel:printStat(label,current, prospective, x, y, width, smaller_is_better, preceding_char)
  local game = self.game
  preceding_char = preceding_char or ""
  current = tools.roundTo2DP(current)

  if self:checkIfIgnoringProspectiveItems() then prospective = nil end -- We don't care about prospective values until the inventory is open

  local add = ""
  local col2 = colourList[WHITE]
  if prospective ~= nil then
    prospective = tools.roundTo2DP(prospective)
    col2 = tools.cloneRGBA(G_SecondaryColour)
    if smaller_is_better then
      if prospective < current then
        col2 = game.badColour
        add = " (-" ..current-prospective .. ")"
      elseif prospective > current then
        col2 =  game.goodColour
        add = " (+" ..prospective-current .. ")"
      end
    else
      if prospective > current then
        col2 = game.goodColour
        add = " (+" .. (prospective-current) .. ")"
      elseif prospective < current then
        col2  = game.badColour
        add = " (-" .. (current-prospective) .. ")"
      end
    end
  end

  local main_col = tools.cloneRGBA(G_PrimaryColour)
  tools.printTwoThings(label, preceding_char .. (prospective or current) .. add,  x, y, width, main_col, col2)
end

----------------------------------------------------------------------------------------------------------------
function CCharacterPanel:drawIconAndValue(icon, current, prospective, x,y, width, smaller_is_better, force_inactive)
  local game = self.game
  game.tileScreenManager:directDrawXYIndexWithColRGB(icon, x, y + 2, G_PrimaryColour, 0, 2, 2)

  if self:checkIfIgnoringProspectiveItems() then prospective = nil end -- We don't care about prospective values until the inventory is open

  local col2 = colourList[WHITE]

  local add = ""
  if force_inactive then
    col2 = tools.cloneRGBA(G_SecondaryColour)
  else
    if prospective ~= nil then
      col2 = tools.cloneRGBA(G_SecondaryColour)

      if smaller_is_better then
        if prospective < current then
          col2 = game.badColour
--          if current > 0 then
            add = " (-" ..(current-prospective) .. ")"
--          end
        elseif prospective > current then
          col2 = game.goodColour
--          if current > 0 then
            add = " (+" ..(prospective-current) .. ")"
--          end
        end
      else
        if prospective > current then
          col2 = game.goodColour
--          if current > 0 then
            add = " (+" .. (prospective-current) .. ")"
--          end
        elseif prospective < current then
          col2 = game.badColour
 --         if current > 0 then
            add = " (-" .. (current-prospective) .. ")"
 --         end
        end
      end
    end
  end

  local val = prospective or current

  love.graphics.setColor(col2)
  if width < 0 then
    x = x - width
    love.graphics.print(val .. add, x, y)
  else
    love.graphics.printf(val .. add, x, y, width, "right")
  end

  love.graphics.setColor(1,1,1,1)
end
----------------------------------------------------------------------------------------------------------------
function CCharacterPanel:printStatAsPercentage(label,current, prospective, x, y, width, smaller_is_better)
  local game = self.game
  if self:checkIfIgnoringProspectiveItems() then prospective = nil end -- We don't care about prospective values until the inventory is open

  current = tools.roundTo2DP(current)

  local add = ""
  local col2 = colourList[WHITE]
  if prospective ~= nil then
    prospective = tools.roundTo2DP(prospective)
    col2 = G_SecondaryColour

    if smaller_is_better then
      if prospective < current then
        col2 = game.badColour
        if current > 0 then
          add = " (-" .. (math.round(current-prospective, 2)) * 100 .. ")"
        end
      elseif prospective > current then
        col2 = game.goodColour
        if current > 0 then
          add = " (+" .. (math.round(prospective-current, 2)) * 100 .. ")"
        end
      end
    else
      if prospective > current then
        col2 = game.goodColour
        if current > 0 then
          add = " (+" .. (math.round(prospective-current, 2)) * 100 .. ")"
        end
      elseif prospective < current then
        col2 = game.badColour
        if current > 0 then
          add = " (-" .. (math.round(current-prospective, 2)) * 100 .. ")"
        end
      end
    end
  end

--  local main_col = {1,1,1,1}
--  if prospective == nil then main_col = gPrimaryColour end
  local main_col = tools.cloneRGBA(G_PrimaryColour)

  if width < 0 then
    x = x - width
    love.graphics.setColor(col2)
    love.graphics.print(((prospective or current) * 100) .. "%" .. add,  x, y)
  else
    tools.printTwoThings(label, ((prospective or current) * 100) .. "%" .. add,  x, y, width, main_col, col2)
  end
end
--------------------------------------------------------------------------------------------------------------
function CCharacterPanel:printDodgeAsPercentage(label,current, prospective, x, y, width, prospective_item)
  local game = self.game
  local player = game.actorManager.player
  if self:checkIfIgnoringProspectiveItems() then prospective = nil end -- We don't care about prospective values until the inventory is open

  current = tools.roundTo2DP(current)

  local add = ""
  local col2 = colourList[WHITE]
  if prospective ~= nil then
    prospective = tools.roundTo2DP(prospective)
    col2 = G_SecondaryColour

    if prospective > current then
      col2 = game.goodColour
      if current > 0 then
        add = " (+" .. (math.round(prospective-current, 2)) * 100 .. ")"
      end
    elseif prospective < current then
      col2 = game.badColour
      if current > 0 then
        add = " (-" .. (math.round(current-prospective, 2)) * 100 .. ")"
      end
    end
  end

--[[  local further_add = " (+" .. math.floor(G_Globals.oneHandedDodgeBonus * 100) .. "% Bonus: one-handed!)"

  local current_weapon = player:getInventoryItemWithID(player.meleeInventoryID)
  if prospective_item then
    if prospective_item.shieldBlockFraction > 0 or prospective_item.hands == 2 then
      further_add = " (No bonus: both hands used!)"
    end
  else
    if player:hasShield() or current_weapon and current_weapon.hands == 2 then
      further_add = " (No bonus: both hands used!)"
    end
  end
  ]]

  local main_col = tools.cloneRGBA(G_PrimaryColour)

  if width < 0 then
    x = x - width
    love.graphics.setColor(col2)
    love.graphics.print(((prospective or current) * 100) .. "%" .. add,  x, y)
  else
    tools.printTwoThings(label, ((prospective or current) * 100) .. "%" .. add,  x, y, width, main_col, col2)
  end

  --  love.graphics.print(further_add,  x + width, y)
end



----------------------------
function CCharacterPanel:printDamageStat(label, current, prospective, current_var, prospective_var, x, y, width)
  local game = self.game
  if self:checkIfIgnoringProspectiveItems() then prospective = nil; prospective_var = nil end -- We don't care about prospective values until the inventory is open

  local col1 = tools.cloneRGBA(G_PrimaryColour) -- The text colour
  local col2 = colourList[WHITE]

  local val = prospective or current
  local var = prospective_var or current_var

  local new_damage = game:convertDamageAndVarianceToAverageDamage(val, var)
  local old_damage = game:convertDamageAndVarianceToAverageDamage(current, current_var) or 0

  local change = math.ceil(new_damage - old_damage)
  local add = ""

  if prospective ~= nil then
    col2 = tools.cloneRGBA(G_SecondaryColour) -- The text colour
  end

  if val ~= nil then
    if new_damage > old_damage then
      col2 = game.goodColour
      add = " (+" .. change .. ")"
    elseif new_damage < old_damage then
      col2 = game.badColour
      add = " (-" .. math.abs(change) .. ")"
    end
  end

  tools.printTwoThings(label, game:convertDamageAndVarianceToAverageDamage(val, var) .. add,  x, y, width, col1, col2)
end

----------------------------
-- Print a formatted stat based on its actual and prospective new value
function CCharacterPanel:printIconSlashStat(label, current, max, prospective_max, x, y, width, force_hilight)
  local game = self.game
  love.graphics.setColor(G_PrimaryColour)

  game.tileScreenManager:directDrawXYIndexWithColRGB(label, x, y + 2, G_PrimaryColour, 0, 2, 2)

  local col2 =  colourList[WHITE]

  if self:checkIfIgnoringProspectiveItems() then -- We don't care about prospective values until the inventory is open
    prospective_max = nil
  end

  local add = ""
  if prospective_max ~= nil then
    col2 = G_SecondaryColour
    prospective_max = tools.roundTo2DP(prospective_max)

    if prospective_max > max then
      col2 = game.goodColour
  --    if current > 0 then
        add = " (+" .. (prospective_max - max) .. ")"
  --    end
    elseif prospective_max < max then
      col2 = game.badColour
  --    if current > 0 then
        add = " (-" .. (max - prospective_max ) .. ")"
  --    end
    end
  end

  if force_hilight then
    col2 = game.goodColour
  end

  love.graphics.setColor(col2)
  if width > 0 then
    love.graphics.printf(current .. "/" .. (prospective_max or max) .. add, x, y, width, "right")
  else
    love.graphics.print(current .. "/" .. (prospective_max or max) .. add, x - width, y)
  end

end

----------------------------
function CCharacterPanel:printWeight(label, current, max, prospective, prospective_max, x, y, width)
  local game = self.game
  if self:checkIfIgnoringProspectiveItems() then prospective_max = nil; prospective = nil end -- We don't care about prospective values until the inventory is open
  local col1 = {1,1,1,1}
  local col2 = {1,1,1,1}
  local col3 = {1,1,1,1}

  current = tools.roundTo2DP(current)
  max     = tools.roundTo2DP(max)

  love.graphics.setColor(G_PrimaryColour)
  game.tileScreenManager:directDrawXYIndexWithColRGB(label, x, y + 2, G_PrimaryColour, 0, 2, 2) -- Draw the icon

  local add_left = ""
  local add_right = ""

  if prospective ~= nil then
    prospective = tools.roundTo2DP(prospective)
    col1 = tools.cloneRGBA(G_SecondaryColour) -- The text colour
    col2 = tools.cloneRGBA(G_SecondaryColour) -- The text colour
    col3 = tools.cloneRGBA(G_SecondaryColour) -- The text colour

    if prospective < current then
      col1 = game.goodColour
      add_left = " (-" .. (current - prospective) .. ")"
    elseif prospective > current then
      col1 = game.badColour
      add_left = " (+" .. (prospective - current) .. ")"
    end
  end

  if prospective_max ~= nil then
    prospective_max = tools.roundTo2DP(prospective_max)

    if prospective_max > max then
      col2 = game.goodColour
      add_right = " (+" .. prospective_max - max  .. ")"
    elseif prospective_max > max then
      col1 = game.badColour
      add_right = " (-" .. max- prospective_max .. ")"
    end

    prospective_max = tools.roundTo2DP(prospective_max)
  end

  local left_val    = (prospective or current)
  local right_val   = (prospective_max or max)

  if width < 0 then
    x = x - width
  end

  left_val = left_val .. add_left
  love.graphics.setColor(col1)
  love.graphics.print(left_val, x, y)

  x = x + love.graphics.getFont():getWidth(left_val)
  love.graphics.setColor(col3)
  love.graphics.print("/", x, y)
  x = x + 10
  love.graphics.setColor(col2)
  love.graphics.print(right_val .. add_right, x, y)

  love.graphics.setColor(1,1,1,1)
end

------------------------------------------------------------------------
function CCharacterPanel:setIsOpen(b, silent)
  self.isOpen = b
end


return CCharacterPanel

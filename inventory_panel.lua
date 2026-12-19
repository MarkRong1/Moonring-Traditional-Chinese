local class             = require "library.middleclass"
local colourList        = require "colour_list"
local scrollbar_manager = require "scrollbar"
CTextBox    = require  "text_box"

CInventoryPanel = class('CInventoryPanel')

--THE INVENTORY IS OFTEN NOT BEING SET AS THE TOP PRIORITY MENU

function CInventoryPanel:initialize(game, font)
  assert(font, "Font must be passed in")
  self.font = font
  self.isOpen = false
  self.game = game
  self.actorManager = game:getActorManager()
  self.fraction = 0

  self.scrollTopPosition = 1

  self.cursorPosition  = 1
  self.fraction        = 0
  self.categoryIndex   = 1
  self.sortedInventory          = {}
  self.hasChangedInventory      = false
  self.oldSelectedID = nil

  self.inventoryBindings = {}

  self.sortedInventory = self:getSortedInventory()

  self.game.badColour = {1,0,0,1}

  self.textBox = CTextBox:new(self.font, "Test text", colourList[WHITE], {0,0,0,0}, G_ItemInfoDisplayWidth-6, G_Globals.linesOfInventoryDescription * G_FontStep, false, "left")
end
----------------------------
function CInventoryPanel:clearBindingsForObjectWithID(id)
  for i, v in pairs(self.inventoryBindings) do
    if v.ID == id then
      self.inventoryBindings[i] = nil
    end
  end
end

----------------------------
-- Return the Key required to toggle this
function CInventoryPanel:getBindingForObject(obj)
  for i, v in pairs(self.inventoryBindings) do
    if v.ID == obj.ID then
      return G_ShortcutKeys[i]
    end
  end
  return nil
end

----------------------------
function CInventoryPanel:isBlockingKeypresses()
  return self.isOpen or self.fraction > 0
end

----------------------------
function CInventoryPanel:update(dt)
  local old_f = self.fraction
  if self.isOpen then
    self.fraction = self.fraction + dt * 10
  else
    self.fraction = self.fraction - dt * 10
  end
  self.fraction = math.clamp(self.fraction, 0, 1)
  if old_f < 0.1 and self.fraction >= 0.1 then
    G_playSound("page_open")
  end

  if self:isBlockingKeypresses() == false then return end
  local data = self:getObjectDataAtCursorPosition()
  if not data then return end

  if self:isBindable(data) or data.category == "lamp" then
    if self.game.characterPanel.isOpen then
      self.game:setIsCharacterPanelOpen(false)
    end
  elseif G_Globals.categoryToLocationIDs[data.category] and data.category ~= "lamp" then
    if self.game.characterPanel.isOpen == false then
      self.game:setIsCharacterPanelOpen(true)
    end
  end
end

--------------------------------------------------------
function CInventoryPanel:getSortedInventory()
  local player_inv = self.game:getPlayerInventory()

  local inv = {}
  local category  = G_Globals.categoryTypes[self.categoryIndex]
  local cats      = G_Globals.categoryOrder[category]

  for _, v in ipairs(cats) do
    local sub_cat_list = {}

    for _, v2 in pairs(player_inv) do
      if v2.category == v then
        table.insert(sub_cat_list, v2)
      end
    end

    -- Sub-sort the inventory, first by name and then by durability so that things with MORE durability (or charges) are shown first
    -- If this is not what is wanted, swap the > to a < at the durability comparison
    if #sub_cat_list > 0 then
      table.sort(sub_cat_list, function(a,b) return a.name < b.name or (a.name == b.name and a.durability > b.durability) end)
      inv = tools.tableConcat(inv, sub_cat_list)
    end
  end

  if self.scrollbar then
    self.scrollbar.isGrabbed = false
    scrollbar_manager.setItemCountAndWindowCount(self.scrollbar, #inv, G_Globals.maxInventoryLines)
  end

  return inv
end

--------------------------------------------------------
function CInventoryPanel:isBindable(data)
  if data == nil then return false end

  return data.use == "base"
  or data.use == "eat"
  or data.use == "drink"
  or data.use == "affix"
  or data.use == "ring"
  or data.use == "apply"
  or data.use == "wrap"
  or data.use == "dry"
  or data.use == "take"
  or data.use == "read"
  or data.use == "activate"
  or data.use == "lockpick"
  or data.use == "fishing"
  or data.use == "repair"
  or data.use == "shatter"
  or data.use == "complete"
  or data.use == "brew"
end
--------------------------------------------------------
function CInventoryPanel:moveCursor(dir)
  self.cursorPosition = self.cursorPosition + dir
  self:wrapCursorPosition(self.sortedInventory)

  -- We scrolled off the bottom
  if dir > 0 and self.cursorPosition == 1 then
    self.scrollTopPosition = 1
    G_playSound("button_click")
    return
  end

  if dir < 0 and self.cursorPosition == #self.sortedInventory then
    self.scrollTopPosition = math.max(1, #self.sortedInventory - G_Globals.maxInventoryLines + 1)
    G_playSound("button_click")
    return
  end

  if self.cursorPosition < self.scrollTopPosition then
    self.scrollTopPosition = self.scrollTopPosition - math.abs(dir)
  end

  if self.cursorPosition >= self.scrollTopPosition + G_Globals.maxInventoryLines then
    self.scrollTopPosition = self.scrollTopPosition + math.abs(dir)
  end

  self.scrollTopPosition = math.clamp(self.scrollTopPosition, 1, #self.sortedInventory - G_Globals.maxInventoryLines + 1)

  self.game:updateAttributesAfterEquipmentAndStatusAlteration()
  G_playSound("button_click")

  return true
end

-----------------------------------------------------------
function CInventoryPanel:getAllItemButtonLabels()
  local mouse_test_array = {}
  for i = 1, G_Globals.maxInventoryLines do
    mouse_test_array[#mouse_test_array + 1] = i
  end
  return mouse_test_array
end
--------------------------------------------------------
--- @param change number Which direction to move in the list of categories, either -1 or 1
function CInventoryPanel:moveCategory(change)
  assert(change == -1 or change == 1, "Category can only change by +1 or -1")
  self.categoryIndex = self.categoryIndex + change
  self:wrapCategoryIndex()

  self.sortedInventory = self:getSortedInventory()
  self.scrollTopPosition = math.min(1, #self.sortedInventory)
  self.cursorPosition = self.scrollTopPosition

  self.game:updateAttributesAfterEquipmentAndStatusAlteration()
  G_MouseHandler.removeRegionSubLabelsUsingArray("CInventoryPanel", self:getAllItemButtonLabels())
  G_playSound("button_click_80_percent")
  self.game.tutorialBox:closeTutorialWithTag("inventory2")
end

-----------------------------------------------------------
function CInventoryPanel:selectItemUnderCursor()
  local data = self:getObjectDataAtCursorPosition()

  if data == nil then return end
  if self.cursorPosition ~= 0 and self.cursorPosition <= #self.sortedInventory then
    local thing = self:getObjectDataAtCursorPosition()
    tools.log(LOG_NAME, G_FixedFrame .. " - InventoryUse:" .. data.ID)
    if self:equipObject(thing) then
      self:removeAllItemsNoLongerWieldableOrWearable()
      return true
    end
  end
end

--------------------------------------------------------
function CInventoryPanel:removeAllItemsNoLongerWieldableOrWearable()
  self.game:updateAttributesAfterEquipmentAndStatusAlteration()
  local player = self.game.actorManager.player
  local worn_object_defs = {}
  for location, locationID in pairs(G_Globals.categoryToLocationIDs) do
    worn_object_defs[location] = player:getInventoryItemWithID(player[locationID])
  end

  local list = {}

  for _, c in pairs(worn_object_defs) do
    if not self.game:isPlayerStatSufficientToUse(c)  then
      list[#list+1] = c
    end
  end

  for _, v in ipairs(list) do
    local lack = ""
    if playerStats.currentAttributes.strength < v.strReq then lack = "Strength" end
    if playerStats.currentAttributes.finesse < v.finReq then lack = "Finesse" end
    if playerStats.currentAttributes.intellect < v.intReq then lack = "Intellect" end
    if playerStats.currentAttributes.endurance < v.endReq then lack = "Endurance" end
    if playerStats.currentAttributes.perception < v.perReq then lack = "Perception" end

    self.game.alertBox:setActive("Warning: unequipping {col1}" .. v.name .. "{white}.\nYou lack the {col1}" .. lack .. "{white} to use it.", nil, nil, 420)
    self:useInventoryObject(v) -- This will unequip it
    self.game:updateAttributesAfterEquipmentAndStatusAlteration()
    self.hasChangedInventory = true
  end
end
--------------------------------------------------------
function CInventoryPanel:processKeyPresses()
  if self.fraction < 1 then return false end

  G_Keyboard.speedKeysInList({"up", "down", G_Globals.keyUp, G_Globals.keyDown}, G_Globals.keyFastRepeatFrameDelay)

  local step = 1;
  if G_Input.getPressedTime(IM_INPUT.up) > G_Globals.scrollMenuRepeatTime or G_Input.getPressedTime(IM_INPUT.down) > G_Globals.scrollMenuRepeatTime then step = step * G_Globals.scrollMenuRepeatStep end

  -- Moving cursors
  if G_Input.isPressedOrRepeating(IM_INPUT.up) and not G_Input.isDown(IM_INPUT.view_shortcut) then
    G_MouseHandler.mouseOn = false
    return self:moveCursor(-step)
  elseif G_Input.isPressedOrRepeating(IM_INPUT.down) and not G_Input.isDown(IM_INPUT.view_shortcut) then
    G_MouseHandler.mouseOn = false
    return self:moveCursor(step)
  elseif G_Input.isPressedOrRepeating(IM_INPUT.left) and not G_Input.isDown(IM_INPUT.view_shortcut) then
    G_MouseHandler.mouseOn = false
    return self:moveCategory(-1)
  elseif G_Input.isPressedOrRepeating(IM_INPUT.right) and not G_Input.isDown(IM_INPUT.view_shortcut) then
    G_MouseHandler.mouseOn = false
    return self:moveCategory(1)
  end

  local data = self:getObjectDataAtCursorPosition()

  -- Using shortcut keys
  if self.game:isItemUsable(data) then
    if self:isBindable(data) then
      for i, shortcut_key in ipairs(G_ShortcutInputs) do
        if G_Input.isPressed(shortcut_key) then
          G_Input.eatInput(shortcut_key)
          if self:getBindingForObject(data) == tostring(i) then -- toggle it!
            self.inventoryBindings[i] = nil
          else
            assert(data, "Data cannot be nil")
            self:clearBindingsForObjectWithID(data.ID)
            self.game.skillTree.skillBindings[i] = nil
            self.inventoryBindings[i] = data

            G_playSound("button_click_120_percent")
--            tools.log(LOG_NAME, G_FixedFrame .. " - Bind:" .. data.name .. "," .. shortcut_key)
          end
          return true
        end
      end
    end
  end

  -- pressing 'Enter' on the item
  if G_Input.isPressed(IM_INPUT.confirm) and not self.game:isItemInert(data) then
    self:selectItemUnderCursor()
    self.game.tutorialBox:closeTutorialWithTag("inventory2")
    return true
  end

  -- Exiting
  local close = false
  close = close or G_Input.isPressed(IM_INPUT.cancel) or G_Input.isPressed(IM_INPUT.inventory) or G_MouseHandler.getClick(2) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CInventoryPanel", "exit", 1)

  if G_Input.isPressed(IM_INPUT.toggle_top_menu) then
    self.game:toggleIsTopMenuOpen()
    close = true
  end


  if close then
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(2)
    self.game:setIsInventoryPanelOpen(false)
    G_playSound("page_close")
    return true
  end

  if self:processMouse(self.sortedInventory) then return true end

  return false
end

  ------------------------------------------------
function CInventoryPanel:processMouse(inv)
  local clicked = G_MouseHandler.getClick(1)

  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CInventoryPanel", "left", 1) then
    G_MouseHandler.eatClick(1)
    return self:moveCategory(-1)
  end

  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CInventoryPanel", "right", 1) then
    G_MouseHandler.eatClick(1)
    return self:moveCategory(1)
  end

  if not scrollbar_manager.isActive(self.scrollbar) then
    G_MouseHandler.eatWheelMovedY()
    G_MouseHandler.eatTotalWheelMovedY()
  end

  local new_scroll = nil
  if #inv >= G_Globals.maxInventoryLines then
    new_scroll = scrollbar_manager.calculateScrollYFromPressedMousePosition(self.scrollbar)

    if not new_scroll then
      local wm = G_MouseHandler.getWheelMovedY()
      if wm ~= 0 then
        G_MouseHandler.eatWheelMovedY()
        new_scroll = math.clamp(self.scrollTopPosition + wm, 1, #inv - G_Globals.maxInventoryLines + 1)
        new_scroll = math.max(1, new_scroll)
      end
    end
  end

  if new_scroll then
    self.scrollTopPosition = new_scroll
    self:fixCursorPosition(self.sortedInventory)
    self.game:updateAttributesAfterEquipmentAndStatusAlteration()
    self.game.tutorialBox:closeTutorialWithTag("inventory2")

    return true
  else
    local max_clickable_lines = math.min(#inv, G_Globals.maxInventoryLines)
    local data = self:getObjectDataAtCursorPosition()
    for i = 1, max_clickable_lines do
      if G_MouseHandler.isMouseOverRegionWithLabelAndSubLabel("CInventoryPanel", i) then
        if clicked then
          if not self.game:isItemInert(data) then
            G_MouseHandler.eatClick(1)
            self:selectItemUnderCursor()
            self.game.tutorialBox:closeTutorialWithTag("inventory2")

            return true
          end
        else
          local new_cursor_pos = (i + self.scrollTopPosition - 1)
          if self.cursorPosition ~= new_cursor_pos then
            self.cursorPosition = new_cursor_pos
            self.game:updateAttributesAfterEquipmentAndStatusAlteration()
            G_playSound("button_click")
            self.game.tutorialBox:closeTutorialWithTag("inventory2")

            return true
          end
        end
      end
    end
  end
  return false
end

--------------------------------------------------------
function CInventoryPanel:equipObjectWithID(id)
  local data = self.game.actorManager.player.inventory[id]
  self:equipObject(data)
end
--------------------------------------------------------
function CInventoryPanel:equipObject(c)
  if c.reqID and not self.game:isObjectDataIdentified(c) then
    self.game:openAlertBox("You need to use a {col1}Rosetta{white} to divine this item's use!", nil, nil, 300)
    G_playSFXRSound("error")
  end


  local location_id = G_Globals.categoryToLocationIDs[c.category]
  if location_id ~= nil then
    if self.actorManager.player[location_id] ~= c.ID then
      -- Check if you've enough hands
      local mess = self.game:hasEnoughHandsToUseMessage(c)
      if mess ~= nil then
        self.game.alertBox:setActive(mess)
        return false
      end

      -- Check if you've sufficient stats
      if self.game:isPlayerStatSufficientToUse(c) == false then
        self.game.alertBox:setActive("Cannot equip {col1}" .. c.name .. "{white}.\nTo use this you must earn and spend {col1}Devotion{white} to improve your attributes!\n{col1}Devotion{white} is earned by performing {col1}Tasks{white} for the {col1}Gods{white}, or using any {col1}Devotional Tears{white} you find.", nil, nil, 430)
        self.game:tutorial("stats")
        return false
      end
    end
  end

  if not self.game:isItemUsable(c) then
    return
  end

  self:useInventoryObject(c)
  self.game:updateAttributesAfterEquipmentAndStatusAlteration()
  self.hasChangedInventory = true

  -- Make 'wearing' and 'removing' make a click noise
  if location_id then
    G_playSound("button_click_120_percent")
  end
  return true
end

--------------------------------------------------------
function CInventoryPanel:getObjectFromDisplayName(name)
  local player_inv = self.game:getPlayerInventory()
  for _, v in pairs(player_inv) do
    if v.name == name then
      return v
    end
  end
end

--------------------------------------------------------
function CInventoryPanel:getObjectFromObjectType(name)
  local player_inv = self.game:getPlayerInventory()
  for _, v in pairs(player_inv) do
    if v.objectType == name then
      return v
    end
  end
end

--------------------------------------------------------
function CInventoryPanel:getAllObjectsWithField(field_name)
  local objects = {}
  local player_inv = self.game:getPlayerInventory()
  for _, v in pairs(player_inv) do
    if v[field_name] then
      objects[v.objectType] = v.count
    end
  end
  return objects
end
--------------------------------------------------------
function CInventoryPanel:getObjectTypesAndCountsWithCategories(cats)
  local objects = {}
  for _, c in ipairs(cats) do
    local player_inv = self.game:getPlayerInventory()
    for _, v in ipairs(player_inv) do
      if v.category == c then
        objects[v.objectType] = v.count
      end
    end
  end
  return objects
end

--------------------------------------------------------
function CInventoryPanel:getObjectCountFromObjectType(name)
  local obj = self:getObjectFromObjectType(name)
  if obj == nil then return 0 end
  return obj.count
end
--------------------------------------------------------
function CInventoryPanel:getItemCountFromID(id)
  local player_inv = self.game:getPlayerInventory()
  local item = player_inv[id]
  if item then return item.count end
  return 0
end

----------------------------
function CInventoryPanel:getObjectDataAtCursorPosition()
  local inv = self.sortedInventory
  for i, v in pairs(inv) do
    if i == self.cursorPosition then return v end
  end
  return nil
end

----------------------------
function CInventoryPanel:draw()
  if self.isOpen == false and self.fraction <= 0 then
    return
  end

  local f = self.fraction
--  if self.isOpen then
--    f = G_cubicEaseOut(f)
--  else
--    f = G_cubicEaseOut(f)
--  end

  self:drawItemInfoArea(math.lerp(G_Globals.pixelWidth,   G_ItemInfoDisplayX,    f), G_ItemInfoDisplayY)
  self:drawInventoryArea(math.lerp(G_Globals.pixelWidth,  G_InventoryDisplayX,   f), G_InventoryDisplayY)
  G_drawExitButtonOnPanel("CInventoryPanel")
end
----------------------------
function CInventoryPanel:drawInventoryArea(x, y)
  local original_x = x
  local original_y = y
  tools.drawEdgedBox(original_x, original_y, G_InventoryDisplayWidth, G_InventoryDisplayHeight,  G_SecondaryColour, colourList[BLACK])
  tools.drawEdgedBox(original_x, original_y, G_InventoryDisplayWidth, G_Globals.panelTitleBoxDepth, G_SecondaryColour, colourList[BLACK])

  if self.fraction == 1 then
    if G_MouseHandler.hasLabel("CInventoryPanel") then
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CInventoryPanel", "box", {x1 = x, y1 = y, x2 = x + G_InventoryDisplayWidth, y2 = y + G_InventoryDisplayHeight})
    end
  end

  local l_cat = self:getWrappedCategoryIndex(self.categoryIndex-1)
  local r_cat = self:getWrappedCategoryIndex(self.categoryIndex+1)
  love.graphics.setColor(colourList[WHITE])
  love.graphics.printf(G_Globals.categoryTypes[l_cat], x+10, y, G_InventoryDisplayWidth, "left")
  love.graphics.printf(G_Globals.categoryTypes[r_cat], x-10, y, G_InventoryDisplayWidth, "right")
  love.graphics.setColor(G_PrimaryColour)
  love.graphics.printf(" < " .. G_Globals.categoryTypes[self.categoryIndex] .. " > ", x, y, G_InventoryDisplayWidth, "center")

  if self.fraction == 1 then
    if G_MouseHandler.hasLabel("CInventoryPanel") then
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CInventoryPanel", "left",   {x1 = x,                                   y1 = y, x2 = x + G_InventoryDisplayWidth / 3, y2 = y + G_Globals.panelTitleBoxDepth})
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CInventoryPanel", "right",  {x1 = x + G_InventoryDisplayWidth / 3 * 2, y1 = y, x2 = x + G_InventoryDisplayWidth - 2,     y2 = y + G_Globals.panelTitleBoxDepth})
    end
  end

  y = y + G_Globals.panelTitleBoxDepth + 3

  x = x + 4
  local x2 = x-- + 10
  local sprite_width = 30
  local w = G_InventoryDisplayWidth-20
  local inv = self.sortedInventory

  y = y + 8

  local current_scrollbar_width = 0
  if #inv > G_Globals.maxInventoryLines then
    current_scrollbar_width = G_Globals.scrollBarWidth
  end

  local line = 0
  for i, v in ipairs(inv) do
    if i >= self.scrollTopPosition + G_Globals.maxInventoryLines then break end -- Stop when we reach the end of available space in the list
    if i >= self.scrollTopPosition then
      line = line + 1
      local add_x = 0
      local col = G_SecondaryColour
      local col2 = colourList[WHITE]
      if self.game:isPlayerStatSufficientToUse(v) == false then col = G_TertiaryColour; col2 = G_TertiaryColour end

      if self.fraction == 1 then
        if G_MouseHandler.hasLabel("CInventoryPanel") then
          G_MouseHandler.addRegionWithLabelSubLabelAndRect("CInventoryPanel", line, {x1 = x, y1 = y+1, x2 = x + G_InventoryDisplayWidth - current_scrollbar_width - 8, y2 = y + 25-1})
        end
      end

      if i == self.cursorPosition then
        love.graphics.setColor(G_TertiaryColour)
        col   = G_Globals.listTextHilightColour
        col2  = G_Globals.listTextHilightColour
        if self.game:isPlayerStatSufficientToUse(v) == false then col = colourList[BLACK] end

        love.graphics.rectangle("fill", x, y, G_InventoryDisplayWidth-8, 25 )
        add_x = 4
      end

      -- Draw the icon
      local spr = nil
      if v.uiSprite then
        spr = v.uiSprite[1];
        if not self.game:isDedicatedToGod("lordsOfDust") and self.game:getPlayerStats().discoveries[v.objectType] ~= 1 and v.reqID then spr = "icon_object_unknown" end
      end

      if spr == nil then spr = "question_mark"
      elseif self.game.tileScreenManager:getQuadFromIndex(spr) == nil then spr = "question_mark" end
      if spr ~= nil then
        local originx, originy = self.game.tileScreenManager:getOriginXYFromIndex(spr)
        self.game.tileScreenManager:directDrawXYIndex(spr, 10-originx + x2+add_x-1, 10-originy + y + 2, WHITE)
      end

      local dead = false
      local dead_string = ""
      -- Draw the durability
      local dura_col = {1,1,1,1}
      if not v.stacks and v.rotStyle then
        local f = v.durability / v.maxDurability
        if i == self.cursorPosition then
          love.graphics.setColor(0,0,0,1)
        else
          love.graphics.setColor(G_TertiaryColour)
        end
        love.graphics.rectangle("fill", x2 + add_x + 22, y + 3, 2, 4)
        love.graphics.rectangle("fill", x2 + add_x + 22, y + 10, 2, 4)
        love.graphics.rectangle("fill", x2 + add_x + 22, y + 17, 2, 4)

        love.graphics.setColor(dura_col)

        if f >= G_Globals.durabilityLevelPristine then love.graphics.rectangle("fill", x2 + add_x + 22, y + 3, 2, 4) end
        if f >= G_Globals.durabilityLevelNormal   then love.graphics.rectangle("fill", x2 + add_x + 22, y + 10, 2, 4) end
        if f >= G_Globals.durabilityLevelDull     then love.graphics.rectangle("fill", x2 + add_x + 22, y + 17, 2, 4) end
        if f == 0 and v.use ~= "weapon" and v.use ~= "armour" then dead = true end
      end

      local left = self.game:getModifiedObjectName(v)--, true)

      if v.count ~= 1 then
        left = left .. " x" .. v.count
      end

      local binding_for_item = self:getBindingForObject(v)
      local numeric_binding = binding_for_item
      if binding_for_item == nil then binding_for_item = "" else binding_for_item = "'" .. binding_for_item .. "'" end

      if self:isObjectWornOrWielded(v) then
        binding_for_item = G_JoystickToGlyph("Tick")
      end

      if dead then
        if i == self.cursorPosition then
          col = {0,0,0,1}
        else
          col = G_TertiaryColour
        end
        dead_string = " (broken)"
      else
        if i == self.cursorPosition then
          col = {1,1,1,1}
        else
          col = G_SecondaryColour
        end

        dead_string = ""
      end

      local joystick_input_str = nil

      if G_JoystickOn then
        love.graphics.setColor(1,1,1,1)
        if numeric_binding then
          binding_for_item = ""
          joystick_input_str = G_Globals.specialStringForDrawingShortcutKey[numeric_binding] -- Get the key displayed (Which may be as complex as 'Escape/E' and map it to a joystick input)
          if joystick_input_str then
            tools.printTwoThings(left .. dead_string, joystick_input_str, x2 + add_x + sprite_width, y, w-add_x-sprite_width-current_scrollbar_width, col, col2)
          end
        end
      end

      if not joystick_input_str then
        tools.printTwoThings(left .. dead_string, binding_for_item, x2 + add_x + sprite_width, y, w-add_x-sprite_width-current_scrollbar_width, col, col2)
      end
      y = y + G_FontStep
    end
  end

  if self.scrollbar then
    if scrollbar_manager.isActive(self.scrollbar) then
      scrollbar_manager.draw(self.scrollbar, x - G_InventoryDisplayX - 3, 0, G_PrimaryColour, G_SecondaryColour, self.scrollTopPosition)
    end
  end

  love.graphics.setColor(G_SecondaryColour)
  love.graphics.rectangle("line", original_x, original_y, G_InventoryDisplayWidth, G_InventoryDisplayHeight)
  love.graphics.setColor({1,1,1,1})
end

----------------------------
function CInventoryPanel:drawItemInfoArea(x, y)
  local printed_one = false
  local col = nil
  local player_current_attrs = self.game:getPlayerCurrentAttributes()

  tools.drawEdgedBox(x, y, G_ItemInfoDisplayWidth, G_ItemInfoDisplayHeight,       G_SecondaryColour, colourList[BLACK])
  tools.drawEdgedBox(x, y, G_ItemInfoDisplayWidth, G_Globals.panelTitleBoxDepth,  G_SecondaryColour, colourList[BLACK])

  local mini_step = math.floor(G_FontStep * 0.3)
  local w = G_ItemInfoDisplayWidth-10
  local v = self:getObjectDataAtCursorPosition()

  if v == nil then return end -- If there's nothing hilighted in this inventory, then don't show anything

  local action_class = self.game.actorManager:getActionClass()
  local rot_def, mad_def, stun_def, torpor_def, blind_def, bleed_def, flame_def, poison_def, wet_def = "","","","","","","","",""

  local physical_defence  = tools.roundTo2DP(action_class.getDefenceValueAsInverseFraction(v.physicalDef)) * 100 .. "%"
  local magical_defence   = tools.roundTo2DP(action_class.getDefenceValueAsInverseFraction(v.magicalDef)) * 100 .. "%"

  rot_def     = tools.roundTo2DP(v.rotDef) .. "%"
  mad_def     = tools.roundTo2DP(v.madDef) .. "%"
  stun_def    = tools.roundTo2DP(v.stunDef) .. "%"
  torpor_def  = tools.roundTo2DP(v.torporDef) .. "%"
  blind_def   = tools.roundTo2DP(v.blindDef) .. "%"
  bleed_def   = tools.roundTo2DP(v.bleedDef) .. "%"
  flame_def   = tools.roundTo2DP(v.flameDef) .. "%"
  poison_def  = tools.roundTo2DP(v.poisonDef) .. "%"
  wet_def     = tools.roundTo2DP(v.wetDef) .. "%"
  local int_f = math.min(1, self.game:getPlayerStats().currentAttributes.intellect / G_Globals.statSoftCap)
  int_f = math.lerp(1, G_Globals.maxIntellectWandBuff, int_f)

  love.graphics.printf(self.game:getInventoryObjectName(v.ID), x, y, w, "center");

  y = y + G_Globals.panelTitleBoxDepth + 3
  x = x + 4

  local x3 = x-1
  tools.drawEdgedBox(x3, y, G_ItemInfoDisplayWidth-6, G_FontStep * G_Globals.linesOfInventoryDescription, G_SecondaryColour, colourList[BLACK])

if self.oldSelectedID ~= v.ID then
    self.oldSelectedID = v.ID
    local str, unidentified = self.game:getModifiedObjectDescription(v)
    if unidentified then str = str .. "。使用 {col1}羅塞塔{white} 來顯示更多細節。" end
    self.textBox:setText(str)
  end

  self.textBox:draw(x3 + 3, y, self.fraction)  -- Self.x and self.y are the offsets from this window
   y = y + G_FontStep
  y = y + G_FontStep * (G_Globals.linesOfInventoryDescription-1)

  if not self.actorManager.game:isDedicatedToGod("lordsOfDust") and self.game:getPlayerStats().discoveries[v.objectType] ~= 1 and v.reqID then
    goto skip
  end

  if v.hands > 0 then
    if v.isWideSwing then
      tools.printTwoThings("攻擊多個目標：",     "是", x, y, w, G_PrimaryColour, {1,1,1,1}); y = y + G_FontStep
    else
      tools.printTwoThings("攻擊多個目標：",     "否", x, y, w, G_PrimaryColour, {1,1,1,1}); y = y + G_FontStep
    end
  end


  if v.hands > 1 then
    tools.printTwoThings("所需手數：",     "雙手", x, y, w, G_PrimaryColour, {1,1,1,1}); y = y + G_FontStep
  elseif v.hands > 0 then
    tools.printTwoThings("所需手數：",     "單手", x, y, w, G_PrimaryColour, {1,1,1,1}); y = y + G_FontStep
  end


  if v.category == "melee" or v.category == "ranged" or v.category == "head" or v.category == "body" or  v.category == "hands" or  v.category == "feet" or  v.category == "neck" or v.category == "shield" then
    if player_current_attrs.strength < v.strReq   then col = self.game.badColour; tools.printTwoThings("力量需求：",  "+" .. v.strReq, x, y, w,   G_PrimaryColour, col);  printed_one = true; y = y + G_FontStep; end
    col = nil
    if player_current_attrs.finesse < v.finReq    then col = self.game.badColour; tools.printTwoThings("靈巧需求：",   "+" .. v.finReq, x, y, w,    G_PrimaryColour, col);  printed_one = true; y = y + G_FontStep; end
    col = nil
    if player_current_attrs.intellect < v.intReq  then col = self.game.badColour; tools.printTwoThings("智力需求：", "+" .. v.intReq, x, y, w,  G_PrimaryColour, col);  printed_one = true; y = y + G_FontStep; end
    col = nil
    if player_current_attrs.perception < v.perReq  then col = self.game.badColour; tools.printTwoThings("感知需求：", "+" .. v.perReq, x, y, w,  G_PrimaryColour, col);  printed_one = true;  y = y + G_FontStep; end
    col = nil
    if player_current_attrs.endurance < v.endReq    then col = self.game.badColour; tools.printTwoThings("耐力需求：",   "+" .. v.endReq, x, y, w,    G_PrimaryColour, col);  printed_one = true; y = y + G_FontStep; end
  end

  if v.useFX1 == "heal" then
    tools.printTwoThings("治療：",     v.useVar1, x, y, w, G_SecondaryColour, colourList[WHITE]);  y = y + G_FontStep;
  end

  if v.useFX2 == "heal" then
    tools.printTwoThings("治療：",     v.useVar2, x, y, w, G_SecondaryColour, colourList[WHITE]);  y = y + G_FontStep;
  end

  if v.useFX1 == "feed" then
    tools.printTwoThings("食物：",     (v.useVar1) .. " (x" .. self.game:getFoodEnduranceMultiplierValueTo2DP() .. " 耐力加成)", x, y, w, G_SecondaryColour, colourList[WHITE]);  y = y + G_FontStep;
  end

  if v.useFX2 == "feed" then
    tools.printTwoThings("食物：",     (v.useVar2) .. " (x" .. self.game:getFoodEnduranceMultiplierValueTo2DP() .. " 耐力加成)", x, y, w, G_SecondaryColour, colourList[WHITE]);  y = y + G_FontStep;
  end

  if printed_one then printed_one = false; y = y + mini_step end

  if v.physicalMeleeDam ~= 0 then tools.printTwoThings("基礎物理傷害：",    self.game:convertDamageToString(v.physicalMeleeDam, v.meleeVariance), x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.magicalMeleeDam ~= 0 then tools.printTwoThings("基礎魔法傷害：",      self.game:convertDamageToString(v.magicalMeleeDam, v.meleeVariance), x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

  if v.category == "wand" then
    if int_f > 0 then
      local prd = math.floor(v.physicalRangedDam * int_f)
      local mrd = math.floor(v.magicalRangedDam * int_f)

      int_f = tools.roundTo2DP(int_f)

      if prd ~= 0 then tools.printTwoThings("物理傷害：",    prd .. " (x" .. int_f .. " 來自智力)", x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
      if mrd ~= 0 then tools.printTwoThings("魔法傷害：",     mrd .. " (x" .. int_f .. " 來自智力)", x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

    else
      if v.physicalRangedDam ~= 0 then tools.printTwoThings("基礎物理傷害：",   v.physicalRangedDam, x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
      if v.magicalRangedDam ~= 0 then tools.printTwoThings("基礎魔法傷害：",     v.magicalRangedDam, x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
    end
  else
    if v.physicalRangedDam ~= 0 then tools.printTwoThings("基礎物理傷害：",   self.game:convertDamageToString(v.physicalRangedDam, v.rangedVariance), x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
    if v.magicalRangedDam ~= 0 then tools.printTwoThings("基礎魔法傷害：",     self.game:convertDamageToString(v.magicalRangedDam, v.rangedVariance), x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  end

  if v.meleeCritChance ~= 0 then tools.printTwoThings("近戰暴擊率：",  (v.meleeCritChance * 100) .. "%", x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.rangedCritChance ~= 0 then tools.printTwoThings("遠程暴擊率：", (v.rangedCritChance * 100) .. "%", x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

  if v.weaponTimeCost ~= 0 then
    tools.printTwoThings("攻擊時間：",     tools.roundToDecimalPlacesAndReturnString(v.weaponTimeCost / 24, 1) .. " 秒", x,      y, w, G_SecondaryColour, colourList[WHITE]); y = y + G_FontStep
  end

  if v.cooldown ~= 0 then
    tools.printTwoThings("裝填時間：",     tools.roundToDecimalPlacesAndReturnString(v.cooldown / 24, 1) .. " 秒", x,      y, w, G_SecondaryColour, colourList[WHITE]); y = y + G_FontStep
  end


--     printed_one = true;  y = y + mini_step
  if v.rotMelee ~= 0     then tools.printTwoThings("基礎腐蝕效果：",          v.rotMelee,    x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.stunMelee ~= 0    then tools.printTwoThings("基礎暈眩效果：",         v.stunMelee,   x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.torporMelee ~= 0  then tools.printTwoThings("基礎昏睡效果：",       v.torporMelee, x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.blindMelee ~= 0   then tools.printTwoThings("基礎致盲效果：",    v.blindMelee,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.bleedMelee ~= 0   then tools.printTwoThings("基礎流血效果：",        v.bleedMelee,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.flameMelee ~= 0   then tools.printTwoThings("基礎火焰效果：",        v.flameMelee,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

  if v.rotRanged ~= 0     then tools.printTwoThings("基礎腐蝕效果：",          v.rotRanged,    x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.stunRanged ~= 0    then tools.printTwoThings("基礎暈眩效果：",         v.stunRanged,   x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.torporRanged ~= 0  then tools.printTwoThings("基礎昏睡效果：",       v.torporRanged, x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.blindRanged ~= 0   then tools.printTwoThings("基礎致盲效果：",    v.blindRanged,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.bleedRanged ~= 0   then tools.printTwoThings("基礎流血效果：",        v.bleedRanged,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.flameRanged ~= 0   then tools.printTwoThings("基礎火焰效果：",        v.flameRanged,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.rangeBonus  ~= 0   then tools.printTwoThings("射程加成：",             v.rangeBonus,   x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

  if v.strBonus  ~= 0  then tools.printTwoThings("力量加成：",     v.strBonus,         x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.finBonus   ~= 0  then tools.printTwoThings("靈巧加成：",     v.finBonus,         x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.intBonus ~= 0    then tools.printTwoThings("智力加成：",   v.intBonus,         x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.perBonus ~= 0 then tools.printTwoThings("感知加成：",     v.perBonus,         x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.endBonus ~= 0  then tools.printTwoThings("耐力加成：",     v.endBonus,         x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.luckBonus ~= 0  then tools.printTwoThings("幸運加成：",         v.luckBonus,        x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

  if v.physicalDef ~= 0  then tools.printTwoThings("物理防禦：",   physical_defence, x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.magicalDef ~= 0  then tools.printTwoThings("魔法防禦：",     magical_defence,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

  if v.rotDef ~= 0      then tools.printTwoThings("腐蝕抗性：",           rot_def,      x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.madDef ~= 0      then tools.printTwoThings("瘋狂抗性：",       mad_def,      x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.stunDef ~= 0     then tools.printTwoThings("暈眩抗性：",          stun_def,     x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.torporDef ~= 0   then tools.printTwoThings("昏睡抗性：",        torpor_def,   x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.blindDef ~= 0    then tools.printTwoThings("致盲抗性：",     blind_def,    x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.bleedDef ~= 0    then tools.printTwoThings("流血抗性：",         bleed_def,    x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.flameDef ~= 0    then tools.printTwoThings("火焰抗性：",         flame_def,    x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.poisonDef ~= 0   then tools.printTwoThings("毒素抗性：",        poison_def,   x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end
  if v.wetDef ~= 0      then tools.printTwoThings("防水性：",         wet_def,      x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep; end

--     printed_one = true;  y = y + mini_step
  if v.physicalMeleeDamMult > 0 then tools.printTwoThings("物理近戰倍率：",    1 + v.physicalMeleeDamMult,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep end
  if v.magicalMeleeDamMult > 0 then tools.printTwoThings("魔法近戰倍率：",      1 + v.magicalMeleeDamMult,   x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep end

  if v.physicalRangedDamMult > 0 then tools.printTwoThings("物理遠程倍率：",  1 + v.physicalRangedDamMult, x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep end
  if v.magicalRangedDamMult > 0 then tools.printTwoThings("魔法遠程倍率：",    1 + v.magicalRangedDamMult,  x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep end

  if v.physicalDefMult > 0 then tools.printTwoThings("物理防禦倍率：",       1 + v.physicalDefMult,       x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep end
  if v.magicalDefMult > 0 then tools.printTwoThings("魔法防禦倍率：",         1 + v.magicalDefMult,        x, y, w, G_SecondaryColour, colourList[WHITE]);printed_one = true;  y = y + G_FontStep end

  if printed_one then printed_one = false; y = y + mini_step end

  if v.shieldBlockFraction ~= 0 then
    tools.printTwoThings("盾牌格擋機率：",     math.floor(v.shieldBlockFraction * 100) .. "%", x,      y, w, G_SecondaryColour, colourList[WHITE]); y = y + G_FontStep
  end

  if v.stealth ~= 0 then
    tools.printTwoThings("潛行修正：",     v.stealth .. " 格", x,      y, w, G_PrimaryColour, colourList[WHITE]); y = y + G_FontStep
  end

  if not v.stacks then
    if v.use == "activate" or v.use == "lockpick" then
      local rot = v.rotPerUse -- Normal 'rot' for these items is 2. As a Dusty, you can reduce this to half!

      if self.game:isDedicatedToGod("lordsOfDust") then
        rot = math.ceil(rot / 2)
      end

      local uses      = math.ceil(v.durability / rot)
      local max_uses  = math.ceil(v.maxDurability / rot)
      local text      =  uses .. "/" .. max_uses

      tools.printTwoThings("剩餘使用次數：", text   , x,      y, w, G_PrimaryColour, colourList[WHITE]); y = y + G_FontStep
    elseif v.rotStyle then
      tools.printTwoThings("狀態：",     self.game:getDurabilityDisplayText(v), x,      y, w, G_PrimaryColour, colourList[WHITE]); y = y + G_FontStep
--      tools.printTwoThings("Max Durability:",         math.ceil(v.maxDurability / 100),     x,      y, w, G_PrimaryColour, colourList[WHITE]); y = y + G_FontStep
    end
  end

  ::skip::

  if v.weight and v.weight > 0 then
    tools.printTwoThings("重量：",         v.weight * v.count, x,      y, w, G_SecondaryColour, colourList[WHITE]); y = y + G_FontStep
  end

  tools.printTwoThings("基礎價格：",      v.price,            x,      y, w, G_SecondaryColour, colourList[WHITE]); y = y + G_FontStep

  local joystick_enter_str = nil
  if G_JoystickOn then
    joystick_enter_str = G_JoystickToGlyph("Confirm")
  end

  local y_offset = 26
  if self.game:isItemUsable(v) then
    local is_bindable = false
    love.graphics.setColor(colourList[WHITE])
    if v.use == "fishing" then
      self:printEnterDetails("開始釣魚", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
    elseif v.use == "weapon" then
      if self.game:isPlayerStatSufficientToUse(v) == false then
        love.graphics.setColor(G_PrimaryColour)
        love.graphics.printf("[目前屬性無法裝備！]", x, G_ItemInfoDisplayHeight - y_offset, w, "center")
      elseif self:isObjectWornOrWielded(v) then
        self:printEnterDetails("收起", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
      else
        self:printEnterDetails("裝備", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
      end
    elseif v.use == "armour" then
      if self.game:isPlayerStatSufficientToUse(v) == false then
        love.graphics.setColor(G_PrimaryColour)
        love.graphics.printf("[目前屬性無法裝備！]", x, G_ItemInfoDisplayHeight - y_offset, w, "center")
      else
        if self:isObjectWornOrWielded(v) then
          self:printEnterDetails("卸下", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
        else
          self:printEnterDetails("穿戴", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
        end
      end
    elseif v.useFX1 == "offer" then
      self:printEnterDetails("Burn as Offering", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
    elseif v.use == "hold" then
      if self:isObjectWornOrWielded(v) then
        self:printEnterDetails("收起", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
      else
        self:printEnterDetails("手持", x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
      end
    elseif self:isBindable(v) then
--      print(v.name)
      is_bindable = true
      local verb = G_Globals.useStrings[v.use]
      local is_outside = self.game:isWorldOutside()
      if not v.canUseInOverworld and is_outside then
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.printf("無法在大地圖使用！", x, G_ItemInfoDisplayHeight - y_offset, w, "center")
        love.graphics.setColor(colourList[WHITE])
      elseif v.canOnlyUseInOverworld and not self.game:isWorldOutside() then
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.printf("僅限於大地圖使用！", x, G_ItemInfoDisplayHeight - y_offset, w, "center")
        love.graphics.setColor(colourList[WHITE])
      elseif v.canOnlyUseWhileSailing and not self.game.actorManager.player.isSailing then
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.printf("僅限於大地圖航行時使用！", x, G_ItemInfoDisplayHeight - y_offset, w, "center")
        love.graphics.setColor(colourList[WHITE])
      elseif not v.canUseAsShip and is_outside and self.game.actorManager.player.isSailing then
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.printf("大地圖航行時無法使用！", x, G_ItemInfoDisplayHeight - y_offset, w, "center")
        love.graphics.setColor(colourList[WHITE])
      else
        self:printEnterDetails(verb, x, G_ItemInfoDisplayHeight - y_offset, w, joystick_enter_str)
      end
    end

    love.graphics.setColor(G_PrimaryColour)
    if is_bindable then
      local binding_for_item = self:getBindingForObject(v)
      if G_JoystickOn then
        if G_Input.isDown(IM_INPUT.view_shortcut) then
          local t = "Choose: " ..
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
          love.graphics.printf(t, x + 16, G_ItemInfoDisplayHeight - y_offset - 22, w, "left")
        else
          love.graphics.setColor(1,1,1,1)
          local t =  G_JoystickToGlyph("AssignShortcuts") .. " = to assign a shortcut"
          love.graphics.printf(t, x, G_ItemInfoDisplayHeight - y_offset - 22, w, "center")
        end
      else
        love.graphics.printf("按 1-0 賦予快捷鍵", x, G_ItemInfoDisplayHeight - y_offset - 22, w, "center")
      end

      if binding_for_item == nil then
        love.graphics.setColor(colourList[WHITE])
        love.graphics.printf("快捷鍵: 無", x, G_ItemInfoDisplayHeight - y_offset - 44, w, "center"); y = y + G_FontStep
      else
        love.graphics.setColor(colourList[WHITE])
        local str = binding_for_item
        if G_JoystickOn then
          str = G_Globals.specialStringForDrawingShortcutKey[binding_for_item] -- Get the key displayed (Which may be as complex as 'Escape/E' and map it to a joystick input)
        end
        love.graphics.printf("快捷鍵: " .. str, x, G_ItemInfoDisplayHeight - y_offset - 44, w, "center");
      end
    end

    love.graphics.setColor(1,1,1,1)
  end
end

--------------------------------------------------------
function CInventoryPanel:printEnterDetails(detail_text, x, y, w, special_string)
  local str = "Enter/E = "

  if G_MouseHandler.mouseOn then
    str = G_JoystickToGlyph("LMB") .. " = "
  end

  if special_string then
    str = special_string .. " = "
  end

  love.graphics.printf(str .. detail_text, x, y, w, "center")
end

--------------------------------------------------------
function CInventoryPanel:isObjectWornOrWielded(v)
  return self:isObjectWithIDWornOrWielded(v.ID) and not self.game:isItemInert(v)
end

--------------------------------------------------------
function CInventoryPanel:isObjectWithIDWornOrWielded(id)
  for k, v in ipairs(G_Globals.wearableItemLocationsIDs) do
    if self.actorManager.player[v] == id then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function CInventoryPanel:wrapCursorPosition(inv)
  G_MouseHandler.eatTotalWheelMovedY()

  local l = tools.getLengthOfTable(inv)
  if self.cursorPosition > l then self.cursorPosition = 1 return end
  if self.cursorPosition < 1 then self.cursorPosition = l return end
end
--------------------------------------------------------
function CInventoryPanel:fixCursorPosition(inv)
  local l = tools.getLengthOfTable(inv)
  if l == 0 then self.cursorPosition = 0 end

  if self.cursorPosition == 0 and l > 0 then self.cursorPosition = 1 end

  if self.cursorPosition > l then
    self.cursorPosition = l
    self.scrollTopPosition = math.max(1, 1 + self.cursorPosition - G_Globals.maxInventoryLines)
    return
  end

  if self.cursorPosition < 1 then
    self.cursorPosition = 1
    self.scrollTopPosition = 1
    return
  end
end

--------------------------------------------------------
function CInventoryPanel:wrapCategoryIndex()
  self.categoryIndex = self:getWrappedCategoryIndex(self.categoryIndex)
end

--------------------------------------------------------
function CInventoryPanel:getWrappedCategoryIndex(i)
  local l = tools.getLengthOfTable(G_Globals.categoryTypes)
  if i > l then return 1 end
  if i < 1 then return l end
  return i
end

--------------------------------------------------------
function CInventoryPanel:reduceInventoryItemWithName(name, reduction)
   local item = self.game.actorManager.player:getInventoryItemWithObjectType(name)
   assert(item, "No such item as: " .. name)
   self:reduceInventoryItemWithID(item.ID, reduction)
end
--------------------------------------------------------
function CInventoryPanel:reduceInventoryItemWithID(id, reduction)
  reduction = reduction or 1
  local fix_cursor = false
  if self.cursorPosition ~= 0 then
    local data = self:getObjectDataAtCursorPosition()

    if data ~= nil and data.ID == id then
      fix_cursor = true
    end
  end

  local data = self.actorManager.player.inventory[id]

  assert(data, "Something nuked the ID before we got to remove the object. Suspect is: cleanupInventoryPanelShortcutsBeforeUsingItemWithID. Solution: alter the item's data to destroyOnUse = FALSE and handle the object removal elsewhere.")
  local name = data.objectType

  if self.actorManager.player.inventory[id].count <= reduction then
    self:clearBindingsForObjectWithID(id)
    self:setInventoryObjectSpeechProperties(name, 0)
    self.actorManager.player.inventory[id] = nil
    self.sortedInventory = self:getSortedInventory()
  else
    self.actorManager.player.inventory[id].count = self.actorManager.player.inventory[id].count - reduction
    self:setInventoryObjectSpeechProperties(name, self.actorManager.player.inventory[id].count)
  end

  -- Ensure the cursor is over the new item, or moves back one if the item has gone rather than being replaced
  if fix_cursor then
    if #self.sortedInventory < self.cursorPosition then
      self.cursorPosition = self.cursorPosition - 1
    end
  end
end
--------------------------------------------------------
function CInventoryPanel:setInventoryObjectSpeechProperties(object, count)
  self.game.speechArea:setProperty(object, count)
end
--------------------------------------------------------
function CInventoryPanel:removeInventoryItemWithID(id)
  self:cleanupInventoryPanelShortcutsBeforeUsingItemWithID(id)
  local fix_cursor = false
  if self.cursorPosition ~= 0 then
    local data = self:getObjectDataAtCursorPosition()

    if data ~= nil and data.ID == id then
      fix_cursor = true
    end
  end

  local name = self.actorManager.player.inventory[id].objectType
  self:setInventoryObjectSpeechProperties(name, 0)

  LogInfo("Removing Item: " .. self.actorManager.player.inventory[id].name)
  self.actorManager.player.inventory[id] = nil
  self.sortedInventory = self:getSortedInventory()

  -- Ensure the cursor is over the new item, or moves back one if the item has gone rather than being replaced
  if fix_cursor then
    if #self.sortedInventory < self.cursorPosition then
      self.cursorPosition = self.cursorPosition - 1
    end
  end
end

----------------------------
function CInventoryPanel:useInventoryObjectAtCursorPosition()
  local data = self:getObjectDataAtCursorPosition()
  return self:useInventoryObject(data)
end

----------------------------
function CInventoryPanel:useInventoryObjectWithBinding(i)
  local data = self.inventoryBindings[i]
  return self:useInventoryObject(data)
end

----------------------------
function CInventoryPanel:getInventoryObjectWithBinding(i)
  return self.inventoryBindings[i]
end


----------------------------
function CInventoryPanel:useInventoryObjectWithID(id)
  return self:useInventoryObject(self.actorManager.player.inventory[id])
end

----------------------------
function CInventoryPanel:useInventoryObject(data)
  local glyph_str = G_getEnterGlyphString()
  local is_outside =  self.game:isWorldOutside()
  local location_id = G_Globals.categoryToLocationIDs[data.category]
  if location_id ~= nil then
    self.actorManager.player:toggleInventoryID(location_id, data.ID)
    return
  end

  if data.canOnlyUseInOverworld and not is_outside then
    self.game:openAlertBox("此物品僅限於大地圖使用！", nil, nil, 420)
    return
  end

  if not data.canUseInOverworld and is_outside then
    self.game:openAlertBox("此物品無法在大地圖使用！{col1}" .. glyph_str .. "{white}地點以使用。", nil, nil, 420)
    return
  end

  if data.useFX1 == "warp" and self.game.actorManager.player.isSailing then
    self.game:openAlertBox("此物品僅限於陸地使用！", nil, nil, 350)
    return
  end

  if is_outside and data.canOnlyUseWhileSailing and not self.game.actorManager.player.isSailing then
    self.game:openAlertBox("此物品僅限於大地圖航行時使用！", nil, nil, 420)
    return
  end

  if is_outside and not data.canUseAsShip and self.game.actorManager.player.isSailing then
    self.game:openAlertBox("此物品無法在大地圖航行時使用！{col1}" .. glyph_str .. "{white}地點以使用。", nil, nil, 420)
    return
  end

if data.use then
    local name = self.game:getInventoryObjectName(data.ID)
    if data.use == "complete" then
      self:processCompleteRequestOfObjectData(data)
    elseif data.use == "repair" then
      self:processRepairRequestOfObjectData(data)
    elseif data.use == "brew" then
      self:processBrewRequestOfObjectData(data)
    elseif data.use == "shatter" then
      self:processShatterRequestOfObjectData(data)
    elseif data.use == "drink" then
      local list = {"倒掉內容物？", "投擲？", "飲用？"}
      if self.game.currentWorldName == gOverworldName then list = {"飲用？"} end
      self.game.multiChoiceBox:setActive(nil, "你拔開了" .. name .. "的軟木塞。", list, self.game.finishUsingPotion, self.game, true, data.ID)
    elseif data.objectType == "potion_oil" then
      local list = {"倒掉內容物？", "投擲？", "倒入結界中？"}
      if self.game.currentWorldName == gOverworldName then list = {"倒入結界中？"} end
      self.game.multiChoiceBox:setActive(nil, "你拔開了" .. name .."的軟木塞。", list, self.game.finishUsingPotion, self.game, true, data.ID)
    elseif data.use == "affix" then
      self.game:useItemWithInventoryIndex(data.ID)
      G_playSound("page_open")
    elseif data.use == "apply" then
      local list = {"倒掉內容物？", "投擲？", "塗抹？"}
      if self.game.currentWorldName == gOverworldName then list = {"塗抹？"} end
      self.game.multiChoiceBox:setActive(nil, "你拔開了" .. name .."的軟木塞。", list, self.game.finishUsingPotion, self.game, true, data.ID)
    elseif data.confirmOnUse then
      self.game:getConfirmBox():setActive("要" .. G_Globals.useStrings[data.use] .. name .. "嗎？", "是", "否", self.game.useItemWithInventoryIndex, self.game, data.ID)
    else
      self.game:useItemWithInventoryIndex(data.ID)
    end
  end
end

----------------------------
-- This is for camp fires
function CInventoryPanel:processCompleteRequestOfObjectData(data)
  local name            = self.game:getInventoryObjectName(data.ID)
  local resource        = self.game:getObjectDataWithObjectType(data.useFX2)
  assert(resource,      "'Complete' items require a resource to be defined in the object data's useFX2 field. This has none.")
  local count           = self:getObjectCountFromObjectType(resource.objectType)
  local amount_needed, raw_amount   = self:getAmountOfItemNeededToCompleteObjectData(data)

  local reduction = raw_amount - amount_needed

  if count < amount_needed then
    self.game:openAlertBox("你需要 {col2}" .. amount_needed .. "x " .. resource.name .. "{white} 來 " .. G_Globals.useStrings[data.use]:lower() .. " 這個物品。\n你有 {col2}" .. count .. "{white}。\n(成本因你的 {col2}力量{white} 減少 {col2}" .. reduction .. "{white})", nil, nil, 450)
  else
    self.game:getConfirmBox():setActive("要使用\n" .. amount_needed .. "x " .. resource.name.. " 來" .. G_Globals.useStrings[data.use] .. name .. "嗎？\n(成本因你的 {col2}力量{white} 減少 {col2}" .. reduction .. "{white})", "是", "否", self.game.useItemWithInventoryIndex, self.game, data.ID, 400)
  end
end

----------------------------
function CInventoryPanel:processRepairRequestOfObjectData(data)
  local name            = self.game:getInventoryObjectName(data.ID)
  local resource        = self.game:getObjectDataWithObjectType(data.useFX2)
  assert(resource,      "Repairs require a resource to be defined in the object data's useFX2 field. This has none.")
  local count           = self:getObjectCountFromObjectType(resource.objectType)
  local amount_needed, raw_amount = self:getAmountOfItemNeededToRepairObjectData(data)

  local reduction = raw_amount - amount_needed
  if count < amount_needed then
    self.game:openAlertBox("你需要 {col2}" .. amount_needed .. "x " .. resource.name .. "{white} 來 " .. G_Globals.useStrings[data.use]:lower() .. " 這個物品。你有 {col2}" .. count .. "{white}。\n(成本因你的 {col2}智力{white} 減少 {col2}" .. reduction .. "{white})", nil, nil, 450)
  else
    self.game:getConfirmBox():setActive("要使用\n" .. amount_needed .. "x " .. resource.name.. " 來" .. G_Globals.useStrings[data.use] .. name .. "嗎？\n(成本因你的 {col2}智力{white} 減少 {col2}" .. reduction .. "{white})", "是", "否", self.game.useItemWithInventoryIndex, self.game, data.ID, 470)
  end
end

----------------------------
function CInventoryPanel:getRepairMaterialData(data)
  return self.game:getObjectDataWithObjectType(data.useFX2)
end

----------------------------
function CInventoryPanel:getAmountOfItemNeededToCompleteObjectData(data)
  local amount_needed = data.useVar2
  local f = 0
  if data.useFX2 == "kindling" then
    f = math.min(1, self.game:getPlayerStats().currentAttributes.strength / G_Globals.statSoftCap)
  end

  return math.ceil(math.lerp(amount_needed, G_Globals.minKindlingNeededToCamp, f)), data.useVar2 -- adjust amount needed by intellect
end

----------------------------
function CInventoryPanel:getAmountOfItemNeededToRepairObjectData(data)
  local amount_needed   = data.useVar2
  assert(amount_needed, "Repairs require a resource amount to be defined in the object data's useVar2 field. This has none.")

  local f = math.min(1, self.game:getPlayerStats().currentAttributes.intellect / G_Globals.statSoftCap)
  return math.ceil(math.lerp(amount_needed, 1, f)), data.useVar2 -- adjust amount needed by intellect
end

----------------------------
function CInventoryPanel:processBrewRequestOfObjectData(data)
  local name            = self.game:getInventoryObjectName(data.ID)
  local resource        = self.game:getObjectDataWithObjectType(data.useFX2)
  assert(resource,      "Brewing require a resource to be defined in the object data's useFX2 field. This has none.")
  local count           = self:getObjectCountFromObjectType(resource.objectType)
  local amount_needed, raw   = self:getAmountOfItemNeededToBrewObjectData(data)
  local reduction = raw - amount_needed

  local other_ingredients = self.game:getListOfAllInventoryObjectNamesWithUseType("reagent")
  other_ingredients[#other_ingredients+1] = "Thrasher Gland"
  other_ingredients[#other_ingredients+1] = "Staria Root"

  if count < amount_needed then
    self.game:openAlertBox("你需要 {col2}" .. amount_needed .. "x " .. resource.name .. "{white} 來 " .. G_Globals.useStrings[data.use]:lower() .. " 這個物品。\n(成本因你的 {col2}感知{white} 減少 {col2}" .. reduction.. "{white})\n你有 {col2}" .. count .. "{white}。\n從 {col1}煉金術師{white} 購買更多或使用 {col2}Gash{white}。", nil, nil, 500)
  elseif #other_ingredients == 0 then
    self.game:openAlertBox("你沒有用來調製藥水的材料。血液 alone 是不夠的！")
  else
    self.game:getConfirmBox():setActive("要使用\n" .. amount_needed .. "x " .. resource.name.. " 來" .. G_Globals.useStrings[data.use] .. name .. "嗎？\n(成本因你的 {col2}感知{white} 減少 {col2}" .. reduction.. "{white})", "是", "否", self.game.startBrewingPotion, self.game, data.ID, 450)
  end
end

----------------------------
function CInventoryPanel:processShatterRequestOfObjectData(data)
  self.game:startShatteringTear(data.ID)
end

----------------------------
function CInventoryPanel:getAmountOfItemNeededToCreateObjectData(data)
  return data.useVar2
end

----------------------------
function CInventoryPanel:getAmountOfItemNeededToBrewObjectData(data)
  local amount_needed   = data.useVar2
  assert(amount_needed, "Brewing require a resource amount to be defined in the object data's useVar2 field. This has none.")

  if self.game:isDedicatedToGod("ladyOfTheSanguineMoon") then
    amount_needed = math.floor(amount_needed / 2)
  end

--  local f = math.min(1, self.game:getPlayerStats().currentAttributes.perception / gGlobals.statSoftCap)
  return amount_needed, data.useVar2 --math.ceil(lerp(amount_needed, 1, f)) -- adjust amount needed by perception
end

----------------------------
function CInventoryPanel:cleanupInventoryPanelShortcutsBeforeUsingItemWithID(id, force_remove)
  local inv = self.game.actorManager.player.inventory

  if inv[id] == nil or inv[id].count == 1 then
    local obj = self.actorManager.player.inventory[id]
    if obj ~= nil and (force_remove or obj.destroyOnUse) then
      self:clearBindingsForObjectWithID(id)
    end
  end
end

----------------------------
function CInventoryPanel:setIsOpenAndReturnIfWieldedItemsChanged(b)
  self.isOpen = b
  self.sortedInventory = self:getSortedInventory() -- Update the sorted inventory

  if b then
    G_MouseHandler.addRegionLabel("CInventoryPanel")
    local scrollbar_x        = G_InventoryDisplayX + G_InventoryDisplayWidth - G_Globals.scrollBarWidth - 4
    local scrollbar_top      = G_Globals.panelTitleBoxDepth + 6
    self.scrollbar = scrollbar_manager.new("CInventoryPanel", "scrollbar", scrollbar_x, scrollbar_top,  G_Globals.scrollBarWidth, G_InventoryDisplayHeight - 36, #self.sortedInventory, G_Globals.maxInventoryLines, "vertical")
  else
    G_MouseHandler.removeRegionWithLabel("CInventoryPanel")
  end

  if b == false and self.hasChangedInventory then
    self.hasChangedInventory  = false
    return true
  end

  return false
end


----------------------------
return CInventoryPanel

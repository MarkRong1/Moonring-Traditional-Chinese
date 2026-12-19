local class             = require "library.middleclass"
local colourList        = require "colour_list"
local scrollbar_manager = require "scrollbar"

CMultiChoiceBox = class('CMultiChoiceBox')

CMultiChoiceBox.static.lineSpacing = 22
CMultiChoiceBox.static.windowOpenTime = 0.2
CMultiChoiceBox.baseAlpha = 0.6

CMultiChoiceBox.topPadding = 8
CMultiChoiceBox.centerPadding = 8
CMultiChoiceBox.bottomPadding = 6
CMultiChoiceBox.textXPadding = 8
CMultiChoiceBox.barXPadding = 4

CMultiChoiceBox.maxLines = 14

function CMultiChoiceBox:initialize(game)
  self.isOpen = false
  self.fraction = 0
  self.game = game
  self.closeKey = nil
end
-------------------------------------------------
---@param id string
---@param text string
---@param choice_array table
---@param choice_function function | nil
---@param choice_function_object table | nil
---@param include_default_close boolean | nil
---@param data table | nil
---@param max_lines number | nil
---@param width number | nil
function CMultiChoiceBox:setActive(id, text, choice_array, choice_function, choice_function_object, include_default_close, data, max_lines, width)
  self.ID = id
  self.closeKey = nil
  self.isOpen = true
  self.bodyText = text
  self.data = data
  self.choices = choice_array
  self.isLastChoiceClose = false
  self.font = G_Globals.mainFont
  self.width = width or 400

  if include_default_close then
    table.insert(self.choices, "Close")
    self.isLastChoiceClose = true
  end

  self.choiceFunction = choice_function
  self.choiceFunctionObject = choice_function_object
  self.fraction = 0

  self.textWidth        = self.width - (CMultiChoiceBox.textXPadding * 2)
  self.bodyTextHeight   = tools.getTextHeightGivenFontStringAndWidth(G_Globals.mainFont, self.bodyText, self.textWidth)

  self.scrollTopPosition = 1

  self.maxLines = max_lines or CMultiChoiceBox.maxLines
  self.visibleLines = math.min(#self.choices, self.maxLines)

  self.textBox = CTextBox:new(self.font, "", colourList[WHITE], {0,0,0,0}, self.textWidth, self.bodyTextHeight, false, "center")
  self.textBox:setText(self.bodyText, "center")
  self.textBox:shrinkToFit()
  self.bodyTextHeight = self.textBox.height

  self.height = CMultiChoiceBox.topPadding + self.bodyTextHeight + CMultiChoiceBox.centerPadding + (self.visibleLines * CMultiChoiceBox.static.lineSpacing) + CMultiChoiceBox.bottomPadding

  -- Add a scrollbar
  local height = self.height
  local h_width = math.floor(self.width / 2)
  local h_height = math.floor(height / 2)
  self.x = math.floor(G_Globals.pixelWidth/2 - h_width)
  self.y = math.floor(G_Globals.pixelHeight/2 - h_height)

--  if (self.game and self.game.inventoryPanel and self.game.skillTree and self.game.buyPanel and self.game.sellPanel) and not self.game.inventoryPanel.isOpen and not self.game.skillTree.isOpen and not self.game.buyPanel.isOpen and not self.game.sellPanel.isOpen then
--    self.x = G_WorldDisplayMidX - h_width
--  end

  G_MouseHandler.addRegionLabel("CMultiChoiceBox")
  self.scrollbarX = self.x + self.width - G_Globals.scrollBarWidth - 4
  self.scrollbarY = self.y + CMultiChoiceBox.topPadding + self.bodyTextHeight + 10
  self.scrollbar = scrollbar_manager.new("CMultiChoiceBox", "scrollbar", self.scrollbarX, self.scrollbarY,  G_Globals.scrollBarWidth, self.visibleLines * CMultiChoiceBox.static.lineSpacing, #self.choices, self.maxLines, "vertical")

  self.newSelectionCallback = nil
  self.newSelectionCallbackObject = nil

  self.closeCallback = nil
  self.closeCallbackObject = nil

  self.offset = 0
  -- Set to hilight the first choice, unless the last one in 'close', in which case hilight that
  self.cursorPosition  = 1
  if self.isLastChoiceClose then
    self.cursorPosition = #self.choices
    self.scrollTopPosition = self.cursorPosition - self.visibleLines + 1
  end

  -- To make a multi-choice box have a 'left/right' option to change something like music volume
  -- you can pass in a table instead of text
  -- Parse special text fields of the form: {text, minValue, maxValue, step}
  self.specialChoiceDictionary = {}
  for i, v in ipairs(self.choices) do
    if type(v) == "table" then
      local current_value = v.leftRightFunction(choice_function_object) --
      if v.minValue == nil then
        self.specialChoiceDictionary[i] = {leftRightFunction = v.leftRightFunction, currentValue = current_value, isBoolean = true}
      else
        self.specialChoiceDictionary[i] = {leftRightFunction = v.leftRightFunction, currentValue = current_value, minValue = v.minValue, maxValue = v.maxValue, step = v.step}
      end
      self.choices[i] = v.text -- strip out the special value so we just have a safe field left
    end
  end

  self.tooltipDictionary = nil

  G_MouseHandler.eatClick(1)
  G_MouseHandler.eatClick(2)
end

-------------------------------------------------
function CMultiChoiceBox:setCloseKey(key)
  self.closeKey = key
end
-------------------------------------------------
function CMultiChoiceBox:addTooltips(d)
  self.tooltipDictionary = d
end
-------------------------------------------------
function CMultiChoiceBox:addSelectionCallback(callback, callback_object)
  self.newSelectionCallback = callback
  self.newSelectionCallbackObject = callback_object
end

-------------------------------------------------
function CMultiChoiceBox:addCloseCallback(callback_object, callback)
  self.closeCallback = callback
  self.closeCallbackObject = callback_object
end

-------------------------------------------------
function CMultiChoiceBox:update(dt)
  local old_frac = self.fraction
  if self.isOpen then
    self.fraction = self.fraction + (dt / CMultiChoiceBox.windowOpenTime)
  else
    self.fraction = self.fraction - (dt / CMultiChoiceBox.windowOpenTime)
  end
  self.fraction = math.clamp(self.fraction, 0, 1)
  if old_frac < 0.5 and self.fraction >= 0.5 then
    G_playSound("page_open")
  end
end
-------------------------------------------------
function CMultiChoiceBox:draw(only_mask_part)
  if self.fraction <= 0 then return end

  love.graphics.setColor(0,0,0, CMultiChoiceBox.baseAlpha * self.fraction)

  if only_mask_part then
    love.graphics.rectangle("fill", G_InventoryDisplayX, 0, G_Globals.screenWidth, G_Globals.screenHeight)
  else
    love.graphics.rectangle("fill", 0,0, G_Globals.screenWidth, G_Globals.screenHeight)
  end

  local x = self.x
  local y = self.y

  local h_width = math.floor(self.width / 2)

--  if (self.game and self.game.inventoryPanel and self.game.skillTree and self.game.buyPanel and self.game.sellPanel) and not self.game.inventoryPanel.isOpen and not self.game.skillTree.isOpen and not self.game.buyPanel.isOpen and not self.game.sellPanel.isOpen then
--    x = G_WorldDisplayMidX - h_width
--  end

  local total_offset = (G_Globals.pixelHeight/2 + self.height/2)
  if self.isActive then
    total_offset = total_offset * G_cubicEaseIn(1.0 - self.fraction)
  else
    total_offset = total_offset * G_cubicEaseOut(1.0 - self.fraction)
  end
  y = y - total_offset

  tools.drawEdgedBox(x, y, self.width, self.height, G_PrimaryColour, colourList[BLACK], true)
  if self.fraction == 1 then
    if G_MouseHandler.hasLabel("CMultiChoiceBox") then
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CMultiChoiceBox", "box", {x1 = x, y1 = y, x2 = x + self.width, y2 = y + self.height})
    end
  end
  local ox = x

  x = x + CMultiChoiceBox.textXPadding
  y = y + CMultiChoiceBox.topPadding

  love.graphics.setColor(colourList[WHITE])

  self.textBox:draw(x, y, self.fraction)  -- Self.x and self.y are the offsets from this window

  y = y + CMultiChoiceBox.centerPadding + self.bodyTextHeight
  love.graphics.setColor(colourList[WHITE])

  local tooltip_y = 0

  local current_scrollbar_width = 0
  if #self.choices > self.maxLines then
    current_scrollbar_width = G_Globals.scrollBarWidth
  end

  local line = 0
  for i, v in ipairs(self.choices) do
    if i >= self.scrollTopPosition + self.maxLines then break end -- Stop when we reach the end of available space in the list
    if i >= self.scrollTopPosition then
      line = line + 1

      local y2 = y + CMultiChoiceBox.lineSpacing * (line-1) + 5
      local col = G_SecondaryColour

      -- Register mouse areas
      if self.fraction == 1 then
        if G_MouseHandler.hasLabel("CMultiChoiceBox") then
          G_MouseHandler.addRegionWithLabelSubLabelAndRect("CMultiChoiceBox", line, {x1 = ox + CMultiChoiceBox.barXPadding, y1 = y2+2, x2 = ox + CMultiChoiceBox.barXPadding + self.width - (CMultiChoiceBox.barXPadding * 2) - current_scrollbar_width, y2 = y2 + 2 + 22})
        end
      end

      if i == self.cursorPosition then
        love.graphics.setColor(G_TertiaryColour)
        love.graphics.rectangle("fill", ox + CMultiChoiceBox.barXPadding, y2+2, self.width - (CMultiChoiceBox.barXPadding * 2) - current_scrollbar_width, 22)

        col = colourList[WHITE]
        love.graphics.setColor(col)
        tooltip_y = y2
      end
      love.graphics.setColor(col)

      if self.specialChoiceDictionary[i] then
        local sc = self.specialChoiceDictionary[i]

        if sc.isBoolean then
          local cv = sc.currentValue -- A boolean
          if cv then
            v = v .. ": On"
          else
            v = v .. ": Off"
          end

          if cv == false then
            love.graphics.printf(">", x, y2 + 5, self.textWidth - G_Globals.scrollBarWidth, "right")
          else
            love.graphics.printf("<", x + G_Globals.scrollBarWidth, y2 + 5, self.textWidth, "left")
          end
        else
          local cv = sc.currentValue

          -- Used for large values that round weirdly
          if cv > 1 and cv ~= math.floor(cv) then 
            cv = math.floor(cv * 100) / 100   
          end
 
          -- Used for fractional values 0->1 that are kind of weird to expose to the player
          local print_cv = cv
          if print_cv >= 0 and print_cv <= 1 and sc.maxValue == 1 then
            print_cv = math.floor(print_cv * 100) .. "%"
          end

          v = v .. " " .. print_cv

          if cv > sc.minValue then
            love.graphics.printf("<", x + G_Globals.scrollBarWidth, y2 + 5, self.textWidth, "left")
          end
          if cv < sc.maxValue then
            love.graphics.printf(">", x, y2 + 5, self.textWidth - G_Globals.scrollBarWidth, "right")
          end
        end
      end

      love.graphics.printf(v, x, y2 + 5, self.textWidth, "center")
    end
  end

  if self.tooltipDictionary ~= nil then
    local choice_name = self.choices[self.cursorPosition]
    local tooltip = self.tooltipDictionary[choice_name]
    if tooltip ~= nil then self:drawTooltip(x + self.width, tooltip_y, tooltip) end
  end

  if self.scrollbar then
    if scrollbar_manager.isActive(self.scrollbar) then
      scrollbar_manager.draw(self.scrollbar, 0, -total_offset, G_PrimaryColour, G_SecondaryColour, self.scrollTopPosition)
    end
  end

  G_drawExitButtonOnPanel("CMultiChoiceBox")
  love.graphics.setColor(1,1,1,1)
end

-------------------------------------------------
function CMultiChoiceBox:drawTooltip(x, y, text)
  love.graphics.printf("<-----", x-150, y, self.textWidth, "center")
  love.graphics.printf(text, x, y, 300, "left")
end

function CMultiChoiceBox:shiftChoiceLeft()
  local c = self.specialChoiceDictionary[self.cursorPosition]
  if c then
    if c.isBoolean then
      if c.currentValue == true then
        local v = not c.currentValue
        c.currentValue = c.leftRightFunction(self.choiceFunctionObject, v)
        G_playSound("button_click_120_percent")
      end
    else
      local v = math.clamp(c.currentValue - c.step, c.minValue, c.maxValue)
      c.currentValue = c.leftRightFunction(self.choiceFunctionObject, v)
      G_playSound("button_click_120_percent")
    end
  end
end
-------------------------------------------------
function CMultiChoiceBox:shiftChoiceRight()
  local c = self.specialChoiceDictionary[self.cursorPosition]
  if c then
    if c.isBoolean then
      if c.currentValue == false then
        local v = not c.currentValue
        c.currentValue = c.leftRightFunction(self.choiceFunctionObject, v)
        G_playSound("button_click_120_percent")
      end
    else
      if c.currentValue < c.maxValue then
        local v = math.clamp(c.currentValue + c.step, c.minValue, c.maxValue)
        c.currentValue = c.leftRightFunction(self.choiceFunctionObject, v)
        G_playSound("button_click_120_percent")
      end
    end
  end
end

-------------------------------------------------
function CMultiChoiceBox:processKeyPresses()
  local REPEAT_THRESHOLD = 80
  G_Keyboard.speedKeysInList({"up", "down", G_Globals.keyUp, G_Globals.keyDown}, G_Globals.keyFastRepeatFrameDelay)

  local closed = G_Input.isPressed(IM_INPUT.cancel) or G_Input.isPressed(IM_INPUT.options) or G_MouseHandler.getClick(2) or G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CMultiChoiceBox", "exit", 1)
  if G_Input.isPressedOrRepeating(IM_INPUT.up) then
    G_MouseHandler.mouseOn = false
    return self:moveCursor(-1)
  elseif G_Input.isPressedOrRepeating(IM_INPUT.down) then
    G_MouseHandler.mouseOn = false
    return self:moveCursor(1)
  end

  if G_Input.isPressedOrRepeating(IM_INPUT.left) then
    G_MouseHandler.mouseOn = false
    self:shiftChoiceLeft()
    return true
  elseif G_Input.isPressedOrRepeating(IM_INPUT.right) then
    G_MouseHandler.mouseOn = false
    self:shiftChoiceRight()
    return true
  elseif G_Input.isPressed(IM_INPUT.confirm) then
    return self:selectItemAtCursor()
  elseif closed and self.isLastChoiceClose then
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(2)
    self:setInactive()
    G_playSound("page_close")
    return true
  elseif closed then -- Yes, Options closes this box because Options are just a multichoicebox
    G_MouseHandler.eatClick(1)
    G_MouseHandler.eatClick(2)
    self:setInactive()
    G_playSound("page_close")
    return true
  elseif G_MouseHandler.getClick(1) then
    if not self.scrollbar.isGrabbed and not G_MouseHandler.isMouseOverRegionWithLabelAndSubLabel("CMultiChoiceBox", "box") then
      G_MouseHandler.eatClick(1)
      self:setInactive()
      G_playSound("page_close")
      return true
    end
  end

  if self:processMouse() then return true end

  return false
end
-------------------------------------------------

function CMultiChoiceBox:selectItemAtCursor()
  if not self.isLastChoiceClose or self.cursorPosition ~= #self.choices then
    self:setInactive() -- Must do FIRST or it'll nullify chained opening of multi_choice_boxes
    if self.choiceFunction ~= nil then
      self.choiceFunction(self.choiceFunctionObject, self.cursorPosition, self.choices[self.cursorPosition], self.data) -- Send the choice number and the choice text
    end
  else
    self:setInactive()
  end
  G_playSound("page_close")
  return true
end

-------------------------------------------------
function CMultiChoiceBox:processMouse()
  local clicked = G_MouseHandler.getClick(1)

  if clicked and not self.scrollbar.isGrabbed and not G_MouseHandler.isMouseOverRegionWithLabelAndSubLabel("CMultiChoiceBox", "box") then return false end -- you clicked outside the box, so close

  local new_scroll = scrollbar_manager.calculateScrollYFromPressedMousePosition(self.scrollbar)

  if not scrollbar_manager.isActive(self.scrollbar) then
    G_MouseHandler.eatWheelMovedY()
    G_MouseHandler.eatTotalWheelMovedY()
  end

  if not new_scroll then
    local wm = G_MouseHandler.getWheelMovedY()
    if wm ~= 0 then
      G_MouseHandler.eatWheelMovedY()
      new_scroll = math.clamp(self.scrollTopPosition + wm, 1, #self.choices - self.maxLines + 1) -- NEW
    end
  end

  if new_scroll then
    self.scrollTopPosition = new_scroll
    local max_cursor_pos  = self.scrollTopPosition + self.visibleLines - 1
    self.cursorPosition = math.clamp(self.cursorPosition, self.scrollTopPosition, max_cursor_pos)
    self:fixCursorPosition(self.choices)
    return true
  else -- Select stuff if we've not clicked on it
    local max_cursor_pos  = self.scrollTopPosition + self.visibleLines - 1
    for i = 1, max_cursor_pos do
      if G_MouseHandler.isMouseOverRegionWithLabelAndSubLabel("CMultiChoiceBox", i) then
        -- Deal with special buttons, with +/- arrows
        if clicked then
          if self.isLastChoiceClose and self.cursorPosition == #self.choices then
            G_playSound("page_close")
            G_MouseHandler.eatClick(1)
            self:setInactive()
            return true
          end

          if self.specialChoiceDictionary[self.cursorPosition] then
            local x = self.x + math.floor(self.width / 2)

            if G_MouseHandler.x < x then
              self:shiftChoiceLeft()
              G_MouseHandler.eatClick(1)
              return true
            end

            if G_MouseHandler.x > x then
              self:shiftChoiceRight()
              G_MouseHandler.eatClick(1)
              return true
            end

            return false
          end

          G_MouseHandler.eatClick(1)
          return self:selectItemAtCursor()
        else
          local new_cursor_pos = (i + self.scrollTopPosition - 1)
          if self.cursorPosition ~= new_cursor_pos then
            self.cursorPosition = new_cursor_pos
            if self.newSelectionCallback then self.newSelectionCallback(self.newSelectionCallbackObject, self.choices[self.cursorPosition], self.data) end
            G_playSound("button_click")
            return true
          end
        end
      end
    end
  end
end

--------------------------------------------------------
function CMultiChoiceBox:moveCursor(dir)
  self.cursorPosition = self.cursorPosition + dir
  self:wrapCursorPosition(self.choices)

  -- We scrolled off the bottom
  if dir == 1 and self.cursorPosition == 1 then
    self.scrollTopPosition = 1
    G_playSound("button_click")
    return
  end

  if dir == -1 and self.cursorPosition == #self.choices then
    self.scrollTopPosition = #self.choices - self.maxLines + 1
    G_playSound("button_click")
    return
  end

  if self.cursorPosition < self.scrollTopPosition then
    self.scrollTopPosition = self.scrollTopPosition - 1
  end

  if self.cursorPosition >= self.scrollTopPosition + self.maxLines then
    self.scrollTopPosition = self.scrollTopPosition + 1
  end

  self.mouseOverRegionDictionary = {}
  G_playSound("button_click")
  if self.newSelectionCallback then self.newSelectionCallback(self.newSelectionCallbackObject, self.choices[self.cursorPosition], self.data) end

  return true
end

--------------------------------------------------------
function CMultiChoiceBox:wrapCursorPosition(choices)
  G_MouseHandler.eatTotalWheelMovedY()

  local l = tools.getLengthOfTable(choices)
  if self.cursorPosition > l then self.cursorPosition = 1 return end
  if self.cursorPosition < 1 then self.cursorPosition = l return end
end
--------------------------------------------------------
function CMultiChoiceBox:fixCursorPosition(choices)
  local l = tools.getLengthOfTable(choices)
  if l == 0 then self.cursorPosition = 0 end

  if self.cursorPosition == 0 and l > 0 then self.cursorPosition = 1 end
  if self.cursorPosition > l then self.cursorPosition = l; self.scrollTopPosition = math.max(1, self.cursorPosition - self.visibleLines)  return end
  if self.cursorPosition < 1 then self.cursorPosition = 1; self.scrollTopPosition = 1; return end
end

-------------------------------------------------
function CMultiChoiceBox:setInactive()
  G_MouseHandler.removeRegionWithLabel("CMultiChoiceBox")
  self.isOpen = false
  if self.closeCallback then
    self.closeCallback(self.closeCallbackObject)
  end
end
-------------------------------------------------
function CMultiChoiceBox:isBlockingKeypresses()
  return self.isOpen or self.fraction > 0
end

function CMultiChoiceBox:canBeOpened()
  return not self.isOpen and self.fraction == 0
end

-------------------------------------------------
function CMultiChoiceBox:getCurrentIndexAndChoice()
  return self.cursorPosition, self.choices[self.cursorPosition]
end

-------------------------------------------------
function CMultiChoiceBox:forceChoice(i)
  self.cursorPosition = 1
end

-------------------------------------------------

return CMultiChoiceBox

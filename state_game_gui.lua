local colourList = require "colour_list"
local calendar   = require "calendar"
local worldData  = require "world_data"
local henges     = require "henges"
local CCellData  = require "cell_data"
local CActions   = require "actions"
local prof       = require "prof"
local utf8       = require "utf8"

local COL_WHITE = {1, 1, 1, 1}

--------------------------------------------------------
function G_stateGame:printSlashStat(label, current, max, prospective_max, x, y, width)
    local col2 = colourList[WHITE]
    tools.printTwoThings(label, current .. " / " .. max, x, y, width, nil, col2)
end

----------------------------
-- Print a formatted stat based on its actual and prospective new value
function G_stateGame:printIconSlashStat(label, current, max, prospective_max, x, y, width, col, col2)
    col = col or {1,1,1,1}
    col2 = col2 or G_PrimaryColour
    self.tileScreenManager:directDrawXYIndexWithColRGB(label, x, y + 2, col2, 0, 2, 2)
    love.graphics.setColor(col)
    if width > 0 then
        love.graphics.printf(current .. "/" .. max, x, y, width, "right")
    else
        love.graphics.print(current .. "/" .. max, x - width, y)
    end

    --  printTwoThings("", current .. " / " .. max,  x, y, width, nil, col2)
end

----------------------------
--[[function stateGame:printEnergy(label, current, max, prospective_max, x, y, width)
    self.tileScreenManager:directDrawXYIndexWithColRGB(label, x, y + 2, gPrimaryColour, 0, 2, 2)
    x = x + 24
    local count = math.ceil(max / 10)
    local f2 = current / count
    local pip_width = 3
    local pip_height = 20
    for j = 0, count-1 do
      self:drawPip(3 + x + j * (pip_width + 3), y + 3, pip_width, pip_height, math.max(0, math.min(f2, 1)), colourList[WHITE], gSecondaryColour)
      f2 = f2 - 1
    end
    love.graphics.setColor(1,1,1,1)
  end]]
function G_stateGame:drawHealth(icon, health, max_health, x, y, width)
    local thing2 = math.ceil(health) .. "/" .. math.ceil(max_health)
    local sprite_x = x
    local sprite_y = y
    local health_colour = {1,1,1,1}
    local scale = 2
    if health < 50 then
        local l = math.sin(math.pi * ((G_Frame / 5) % 20) / 20)
        health_colour = tools.lerpColour(health_colour, {1,0,0,1}, l)

        l = math.max(0, l - 0.95) * (1/0.05)
        sprite_x = sprite_x - 2 * l
        sprite_y = sprite_y - 2 * l

        scale = 2 + (l * 0.5) -- For scaling
    end

    local text_col = { 1, 1, 1, 1 }

    self.tileScreenManager:directDrawXYIndexWithColRGB(icon, sprite_x, sprite_y + 2, health_colour, 0, scale, scale)
    love.graphics.setColor(text_col)
    if width > 0 then
        love.graphics.printf(thing2, x, y, width, "right")
    else
        love.graphics.print(thing2, x - width, y)
    end
    love.graphics.setColor(1, 1, 1, 1)
end


----------------------------------------------------------------------------------------------------------------
-- A -ve width offsets the text by the inverted width, so "-5" would offset the text to 5 pixels right of the icon
function G_stateGame:drawIconAndValue(icon, thing2, x, y, width, col1, col2, scale)
    scale = scale or 2
    col1 = col1 or COL_WHITE
    col2 = col2 or COL_WHITE

    self.tileScreenManager:directDrawXYIndexWithColRGB(icon, x, y + 2, col1, 0, scale, scale)
    love.graphics.setColor(col2)
    if width > 0 then
        love.graphics.printf(thing2, x, y, width, "right")
    else
        love.graphics.print(thing2, x - width, y)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
----------------------------------------------------------
function G_stateGame:drawPoise(x, y, gap, text_colour)
    local icon = "poise"
    local icon2 = nil
    local divisor = 20
    local time_until_healing = math.max(0, G_Globals.poiseRegainCooldown - playerStats.currentAttributes.timeSinceLastInjured)
    text_colour = text_colour or G_SecondaryColour

    local no_poise_regen = (G_StarvingAffectsPoise and playerStats.food <= 0) or (G_EngagementStopsPoiseRecharge and self.actorManager.player.isNextToEnemy)

    local poise           = math.ceil(self.actorManager.player.poise)
    local max_poise       = math.ceil(self.actorManager.player.maxPoise)

    if poise ~= max_poise and not no_poise_regen then
        love.graphics.setColor(1, 1, 1, 1)

        if time_until_healing == 0 then
            if G_FixedFrame % divisor >= 10 then
                icon2 = "poise_recharge"
            end
        end
    end

    local shield_col = G_SecondaryColour
    if self.actorManager.player.isNextToEnemy then
        if G_EngagementStopsPoiseRecharge and G_FixedFrame % 40 < 20 then
            shield_col = G_TertiaryColour
        end
    end

    if self.actorManager.player.isSailing and self:isWorldOutside() then
        self:drawIconAndValue(icon, "No Poise", x, y, -gap, shield_col, text_colour)
    else
        self:drawIconAndValue(icon, math.ceil(poise) .. "/" .. math.ceil(max_poise), x, y, -gap, shield_col, text_colour)
        if icon2 then
            self.tileScreenManager:directDrawXYIndexWithColRGB(icon2, x + 2, y + 5, COL_WHITE, 0, 2, 2)
        end
        -- Draw the number or 'X' inside the heart
        if no_poise_regen or (poise ~= max_poise and time_until_healing > 0) then
            love.graphics.setColor(COL_WHITE)
            local val = math.ceil(time_until_healing / 10)
            local val_str = tostring(val)
            if no_poise_regen then val_str = "X" end
            if G_FixedFrame % 20 >= 10 then
                tools.drawFormattedOutlinedText(val_str, x, y, 20, "center", COL_WHITE)
            end
        end
    end
end

--------------------------------------------------------
function G_stateGame:drawMinimalistUI()
  if G_EnableInstrumentation then
    self.drawMinimalistUI = prof.instrumentFunc("drawMinimalistUI")
  end

  prof.getInstrumentedFunction(parent, name, make)
    if self.badEndingSequence or self.goodEndingSequence or self.finalSequence or self.isGameOver then
        return
    end

    if not self.isTopMenuOpen then
        love.graphics.setColor(0,0,0,0.6)
        love.graphics.draw(self.minimalistUIUnderlay)

        love.graphics.setColor(G_TertiaryColour)
        love.graphics.line(4, 44, 4, 218)

        local health          = math.ceil(self.actorManager.player.health)
        local max_health      = math.ceil(self.actorManager.player.maxHealth)
        local off_w = -30 --(x2 - x) - 8--   -132

        local x = 4
        local y = 0
        local health_icon = "health"
        if self.actorManager.player.isSailing and self:isWorldOutside() then
            health_icon = "ship_health"
            health     = math.ceil(playerStats.shipHealth)
            max_health = math.ceil(playerStats.shipMaxHealth)
        end

        local small_icon_step = 25

        --------------------------------------------------------------------
        y = y + 3
        self:drawMiniGods(x, y)
        y = y + small_icon_step + 16
        x = x + 6
        --------------------------------------------------------------------
        self:drawHealth(health_icon, health, max_health, x-2, y, off_w - 2);
        y = y + small_icon_step
        self:drawPoise(x, y, 30, COL_WHITE)
        y = y + small_icon_step

        ----------------------------------
        self:printIconSlashStat("energy", math.floor(self.actorManager.player.energy), self.actorManager.player.maxEnergy, self.potentialAttributes.maxEnergy, x+4, y, -26, COL_WHITE, nil);
        y = y + small_icon_step
        ----------------------------------
        -- Draw food
        self:drawIconAndValue("food", string.format("%.0f", math.ceil(math.min(1, playerStats.food / playerStats.maxFood) * 10000) / 100) .. "%", x + 1, y, off_w+1, tools.cloneRGBA(G_PrimaryColour), nil)
        y = y + small_icon_step
        ----------------------------------
        -- Draw oil
        if self:isWorldOutside() and self.actorManager.player.isSailing then
            self:drawIconAndValue("oil", "N.A.", x + 1, y-2, off_w, G_PrimaryColour, nil)
        else
            self:drawIconAndValue("oil", string.format("%.0f", math.ceil(playerStats.amberbane / playerStats.maxAmberbane * 10000) / 100) .. "%", x + 1, y -2, off_w, tools.cloneRGBA(G_PrimaryColour), nil)
        end

        ----------------------------------
        -- Draw speed
        local speed = self:getPlayerTickCostMultiplierIncludingStealth()
        if G_EngagementReducesSpeed and self.actorManager.player.isNextToEnemy then
            speed = speed / G_Globals.engagementSpeedMultiplier
        end

        if self.actorManager.player.isSailing and self:isWorldOutside() then
            if self.actorManager.player.isGrappled then
                speed = speed * G_Globals.grappledTimeMultiplier
            end
        elseif self.actorManager.player.isTorpid then -- Torpor does not affect people sailing
            speed = speed * G_Globals.torporTimeMultiplier
        end

--        local current_speed = tools.roundTo2DP(1 / speed) * 100
--        local col = { 1, 1, 1, 1 }
--        if self.actorManager.player.isNextToEnemy then
--            if G_EngagementReducesSpeed and G_FixedFrame % 20 < 10 then col = G_SecondaryColour end
--        end
--        self:drawIconAndValue("speed", current_speed .. "%", x + 208, y, -24, G_PrimaryColour, nil);
        y = y + small_icon_step
        ----------------------------------
        ----------------------------------
        local ammo = self.actorManager.player:getAmmoForCurrentRangedWeapon() or "NA"
        self:drawIconAndValue("ammo", ammo, x, y-2, off_w-1, tools.cloneRGBA(G_PrimaryColour), nil)
--        self:drawIconAndValue("guineas", playerStats.money, x + 108, y, off_w, {1,1,1,1}, {1,1,1,1}); y = y + small_icon_step
        y = y + small_icon_step
        --------------------------------------------------------------------
        -- Draw moons
        self:drawMiniMoons(x-3, y-2)
        --------------------------------------------------------------------
        -- Now draw clickable icons
        local interaction_col   = {1, 1, 1, 1}
        local sprite_col = {1, 1, 1, 1}

        local sprite = "blank"

        local number_of_potential_bottom_icons = 10
        local mid_x = math.floor(G_Globals.screenWidth / 2)

        local icon_width    = G_Globals.screenWidth / (number_of_potential_bottom_icons + 1) - 1
        local icon_height   = G_BottomIconHeight

        x = mid_x - math.floor(number_of_potential_bottom_icons * icon_width / 2) - 5

        ------------------------------------------------------
        local bottom_fade   = self:getMinimalistBottomUIPanelFraction(G_Globals.screenHeight - icon_height * 2, G_Globals.screenHeight - icon_height)
        local side_fade     = self:getMinimalistSideUIPanelFraction(G_Globals.screenWidth - icon_width * 2, G_Globals.screenWidth - icon_width)

        if G_getDoNotFadeShortcuts() then
            bottom_fade = 1
            side_fade = 1
        end

        if self:isTargeting() then
            bottom_fade = 0
            side_fade = 0
        end

        if self.isShowingHelp then
            bottom_fade = 1
            side_fade = 1
        end

        if G_getNoEdgeIcons() then
            bottom_fade = 0
            side_fade = 0
        end

        ------------------------------------------------------
        self:drawMinimalistShortcuts(x, G_Globals.screenHeight - icon_height - 3, icon_width, icon_height, bottom_fade) -- The user defined shortcuts

        ------------------------------------------------------
        -- And now draw the OTHER shortcuts
        ------------------------------------------------------
        icon_width = G_RightHandIconWidth
        icon_height = math.floor((G_Globals.screenHeight - G_CategoryDisplayBarHeight - 8) / 9) - 4
        x = G_Globals.screenWidth - icon_width - 3
        y = G_CategoryDisplayBarHeight + 3--G_Globals.screenHeight - ((icon_height + 4) * 9) --G_CategoryDisplayBarHeight + 4
        local y_step = icon_height + 4
        ------------------------------------------------------
        ---Wait
        sprite, sprite_col, _, _ = self:getWaitIconSpriteAndColourAndTextAndFraction()
        local override_text_col = {1, 1, 1, 1} -- always show text as white
        local key = G_Globals.keyWait
        if G_JoystickOn and G_Input.isDown("view_complex_inputs") then
            key = "SpaceAndTrigger"
        end

        self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, key, side_fade, nil, override_text_col); y = y + y_step        ------------------------------------------------------
        ------------------------------------------------------
        ---Ranged
        do
            local fraction = nil
            local f = side_fade
            if self:isTargeting() and not G_MouseHandler.mouseOn then f = 1 end

            sprite, sprite_col, _, fraction = self:getRangedIconSpriteAndColourAndTextAndFraction()
            self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, G_Globals.keyRanged, f, fraction); y = y + y_step
        end
        ------------------------------------------------------
        ---Quiet
        sprite, sprite_col, _, _ = self:getSneakIconSpriteAndColourAndTextAndFraction()
        self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, G_Globals.keyStealth, side_fade); y = y + y_step
        ------------------------------------------------------
        ---Target
        sprite_col = tools.cloneRGBA(interaction_col)
        local f2 = side_fade
        if self:isTargeting() and not G_MouseHandler.mouseOn then f2 = 1 end
        do
            sprite, sprite_col, _, _ = self:getNextTargetSafetyIconSpriteAndColourAndTextAndFraction()
            self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, G_Globals.keyNextTarget, f2); y = y + y_step
        end
        ------------------------------------------------------
        ---Safety
        sprite, sprite_col, _, _ = self:getSafetyIconSpriteAndColourAndTextAndFraction()
        self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, G_Globals.keySafetyMode, side_fade); y = y + y_step
        ------------------------------------------------------
        ---Swap
        do
            local fraction = nil
            sprite, sprite_col, _, fraction = self:getSwapIconSpriteAndColourAndTextAndFraction()
            self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, G_Globals.keySwap, side_fade, fraction); y = y + y_step
        end
        ------------------------------------------------------
        ---Yell
        sprite, sprite_col, _, _ = self:getYellIconSpriteAndColourAndTextAndFraction()
        self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, sprite, G_Globals.keyYell, side_fade); y = y + y_step
        ------------------------------------------------------
        ---Text
        sprite_col = tools.cloneRGBA(interaction_col)
        self:drawGenericMinimalistIcon(x, y, icon_width, icon_height, sprite_col, "icon_text", G_Globals.keyTotalTextStack, side_fade); y = y + y_step
        ------------------------------------------------------
        -- Now draw the trigger shift buttons
        ------------------------------------------------------
        if G_JoystickOn and not G_getNoEdgeIcons() then
            love.graphics.setColor(G_SecondaryColour)
            local fade_x = 30 * side_fade
            love.graphics.print(G_JoystickToGlyph("ButtonRT"), G_Globals.screenWidth - 28 + fade_x, y-25)
            local fade_y = 28 * bottom_fade
            love.graphics.print(G_JoystickToGlyph("ButtonLT"), G_Globals.screenWidth - icon_width - 32, y + 59 + fade_y)
        end

        ------------------------------------------------------
        -- Now draw the default interaction icon
        ------------------------------------------------------
        love.graphics.setColor(1,1,1,1)

        if not (self:isTargeting() and G_MouseHandler.mouseOn) then
            sprite_col = tools.cloneRGBA(interaction_col)
            self:drawMinimalistInteractionIcon(G_Globals.screenWidth - icon_width - 3, y, icon_width, icon_height+7, sprite_col)

            if G_JoystickOn then
                if not G_getNoEdgeIcons() then
                    if G_Input.isDown(IM_INPUT.view_shortcut) or G_Input.isDown(IM_INPUT.view_complex_inputs) then
                        local inactive_col = tools.cloneRGBA(G_TertiaryColour)
                        inactive_col[4] = 0.5
                        love.graphics.setColor(inactive_col)
                    end
                end

                love.graphics.print(G_JoystickToGlyph("ButtonA"), G_Globals.screenWidth - 25, G_Globals.screenHeight - 27)
            else
                love.graphics.printf("Enter", G_Globals.screenWidth - G_RightHandIconWidth - 4, G_Globals.screenHeight - 27, G_RightHandIconWidth, "right")
            end
        end
    end
end
--------------------------------------------------------------------------------
function G_stateGame:drawMinimalistStatusEffects(x, y, bar_width)
    if self.isTopMenuOpen then return end
    if self.badEndingSequence or self.goodEndingSequence or self.finalSequence or self.isGameOver then
        return
    end

    local count = 0
    local active_statuses = {}

    -- Go through all possible statuses and see which ones are valid
    for _, v in ipairs(G_Globals.statuses) do
        local t = self.actorManager.player[v]
        if t and t > 0 then
            count = count + 1
            local text = G_Globals.statusToLongStatusName[v]
            local active_status_name = G_Globals.statusNameToStatus[v]
            local status_active = self.actorManager.player[active_status_name]
            if status_active then
                text = G_Globals.statusToLongStatusName[active_status_name]
            end

            active_statuses[#active_statuses + 1] = { name = v, displayText = text, frac = t, isActive = status_active, tile = "status_" .. v }
        end
    end

    -- Add in all the possible POWERS and see if they are active
    for k, v in pairs(self.actorManager.player.powers) do
        if v > 0 then
            local tile = G_Globals.powerTiles[k]
            if tile then
                count = count + 1
                local f = 1
                local max = CActions.powerMaxTime[k]

                if k == "luck" then
                    max = max + math.ceil(G_Globals.baseLuckTime * self.actorManager.player.mad)
                end

                if max then
                    f = math.clamp(v / max, 0, 1)
                end
                local name = G_Globals.powerToPowerName[k]
                if name then name = tools.firstToLower(name) else name = "unknown" end
                active_statuses[#active_statuses + 1] = { name = name, displayText = G_Globals.powerToPowerName[k], time = v, frac = f, isActive = false, tile = tile }
            end
        end
    end

    local f = self:getBellFraction()
    active_statuses[#active_statuses + 1] = { name = "bell", displayText = "Bell", frac = f, isActive = false, tile = "status_bell"}

    local y_step = 30
    local sprite_x = x + math.floor(bar_width/2) + 4
    for j, status in ipairs(active_statuses) do
        local py = y + (j-1) * y_step
        local f = status.frac or 1
        local is_power = false
        if status.time then is_power = true end -- Only POWERS use the TIME field rather than the FRAC field

        if f > 0 then
            local ox, oy = self.tileScreenManager:getOriginXYFromIndex(status.tile)

            local offset_y = 0
            if is_power then
                offset_y = -2;
            end

            local col = tools.cloneRGBA(G_PrimaryColour)
            ------------------------
            -- Flash the colour for the sprite
            local divisor = 4
            if G_Globals.photosensitivity then divisor = 10 end
            if status.isActive and math.floor(gGameTurn / divisor) % math.floor(divisor/2) ~= 0 then
                col = tools.cloneRGBA(G_TertiaryColour)
            end
            love.graphics.setColor(1,1,1,1)
            tools.drawVerticalBar(x+2, py - 16, f, y_step-2, 24, tools.cloneRGBA(G_SecondaryColour), tools.cloneRGBA(G_TertiaryColour))
            self.tileScreenManager:directDrawXYIndexWithColRGB(status.tile, sprite_x, py + offset_y, col, 0, 1, 1, ox, oy)

            love.graphics.setColor(1,1,1,1)
            if not status.isActive then
                love.graphics.setColor(G_SecondaryColour)
            end

            love.graphics.print(status.displayText, x + bar_width + 12, py - 14)
        end
    end
    love.graphics.setColor(1,1,1,1)
end

--------------------------------------------------------------------------------
function G_stateGame:drawGenericMinimalistIcon(x, y, button_width, button_height, sprite_col, icon, key, fade, fraction_of_wait_left, text_col_override)
    if fraction_of_wait_left ~= nil and fraction_of_wait_left > 0 then fade = 1 end

    local text_y = y + button_height - 24
    local half_button_width = math.floor(button_width/2)
    local half_button_height = math.floor(button_height/2)
    local box_col = tools.cloneRGBA(G_TertiaryColour)

    love.graphics.setFont(G_Globals.mainFont)

    local text_col = nil

    sprite_col[4]   = sprite_col[4] * fade
    box_col[4]      = fade
    if G_Input.isDown(IM_INPUT.view_shortcut) then
        -- Do nothing
    elseif text_col_override then
        text_col = tools.cloneRGBA(text_col_override)
    else
        if G_JoystickOn and G_Input.isDown("view_complex_inputs") then
            text_col = {1, 1, 1, 1}
        end
    end

    -- Only do the expensive clone if needed
    if text_col == nil then
        text_col = tools.cloneRGBA(G_PrimaryColour)
    end

    text_col[4]  = text_col[4] * fade

    if icon ~= "blank" then
        love.graphics.setColor(0,0,0,0.5 * fade)
        love.graphics.rectangle("fill", x, y, button_width, button_height, 5, 5)
        if fraction_of_wait_left and fraction_of_wait_left > 0 then
            local y_offset = 4 -- Offset the fill by a little so the first pixels aren't over-ridden by the surround
            local inner_height = button_height - y_offset
            local other_box_col = tools.cloneRGBA(box_col)
            other_box_col[4] = 0.5
            love.graphics.setColor(other_box_col)
            local frac_y = (y+math.floor(y_offset/2)) + inner_height * fraction_of_wait_left
            local h = inner_height - (inner_height * fraction_of_wait_left)
            love.graphics.rectangle("fill", x, frac_y, button_width, h)
        end
        love.graphics.setColor(box_col)
        love.graphics.rectangle("line", x, y, button_width, button_height, 5, 5)
        local text = tools.firstToUpper(key)

        local joystick_key = G_JoystickToGlyph(text)
        if G_JoystickOn and joystick_key then
            text = joystick_key
        end

        love.graphics.setColor(text_col)
        love.graphics.printf(text, x, text_y, button_width, "center")
    end

    if icon then
        local ox, oy = self.tileScreenManager:getOriginXYFromIndex(icon)
        self.tileScreenManager:directDrawXYIndexWithColRGB(icon, x + half_button_width, y + half_button_height - 10, sprite_col, 0, 2, 2, ox, oy)
        G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", key, {x1 = x, y1 = y, x2 = x + button_width, y2 = y + button_height})
    end

    love.graphics.setColor(1,1,1,1)
end

----------------------------
function G_stateGame:drawMinimalistInteractionIcon(x, y, button_width, button_height, override_col)
    local text_height = 26
    local icon_y_offset = -6

    local half_button_width = math.floor(button_width/2)
    local half_button_height = math.floor(button_height/2)

    local text_y = y + button_height - text_height

    love.graphics.setFont(G_Globals.mainFont)

    local zoom_icon, sprite_col, small_text = self:getInteractionIconSpriteAndColourAndText()
    sprite_col = {1, 1, 1, 1}
    if override_col[4] ~= 1 then
        sprite_col = override_col
    end

    if zoom_icon then
        local backing_col = tools.cloneRGBA(G_TertiaryColour)
        backing_col[4] = backing_col[4] * override_col[4]
        love.graphics.setColor(0,0,0,0.5)
        love.graphics.rectangle("fill", x, y, button_width, button_height, 5, 5)
        love.graphics.setColor(backing_col)
        love.graphics.rectangle("line", x, y, button_width, button_height, 5, 5)

        local ox, oy = self.tileScreenManager:getOriginXYFromIndex(zoom_icon)

        if zoom_icon ~= "blank" then
            self.tileScreenManager:directDrawXYIndexWithColRGB(zoom_icon, x + half_button_width, y + half_button_height + icon_y_offset, sprite_col, 0, 2, 2, ox, oy)
        else
            love.graphics.printf("N.A.", x+4, text_y - 30, button_width, "center")
        end
        G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", "enter", {x1 = x, y1 = y, x2 = x + button_width, y2 = y + button_height})
    end
    love.graphics.setColor(1,1,1,1)

end
--------------------------------------------------------
function G_stateGame:getMinimalistLeftPanelFraction(threshold)
    if self.tutorialBox:isScreenAreaHilighted() then return 1 end
    if G_MouseHandler.mouseOn then
        return 1 - math.clamp((G_MouseHandler.x - threshold) / 200, 0, 1)
    elseif G_JoystickOn then
        return G_Input.getAxis("triggerleft")
    end
    return 1
end

--------------------------------------------------------
function G_stateGame:getMinimalistBottomUIPanelFraction(low, high)
    if self.tutorialBox:isScreenAreaHilighted() then return 1 end
    if G_MouseHandler.mouseOn then
        local fade = math.clamp((G_MouseHandler.y - low) / (high - low), 0, 1)
        return math.max(fade, math.clamp((((self.timeSinceLastAction / G_Globals.minimalUIFadeTime) - 0.5) * 2), 0, 1))
    elseif G_JoystickOn then
        return G_Input.getAxis("triggerleft")
    end

    if G_getNoEdgeIcons() then return 0 end
    return math.clamp((((self.timeSinceLastAction / G_Globals.minimalUIFadeTime) - 0.5) * 2), 0, 1)
end
--------------------------------------------------------
function G_stateGame:getMinimalistSideUIPanelFraction(low, high)
    if self.tutorialBox:isScreenAreaHilighted() then return 1 end
    if self.leftHandUIFraction > 0 then return 1 end

    if G_MouseHandler.mouseOn then
        local fade = math.clamp((G_MouseHandler.x - low) / (high - low), 0, 1)
        return math.max(fade, math.clamp((((self.timeSinceLastAction / G_Globals.minimalUIFadeTime) - 0.5) * 2), 0, 1))
    elseif G_JoystickOn then
        return G_Input.getAxis("triggerright")
    end
    if G_getNoEdgeIcons() then return 0 end

    return math.clamp((((self.timeSinceLastAction / G_Globals.minimalUIFadeTime) - 0.5) * 2), 0, 1)
end



--------------------------------------------------------
function G_stateGame:drawMinimalistShortcuts(x_orig, y_orig, button_width, button_height, fade)
    local player = self.actorManager.player
    local is_outside = self:isWorldOutside()
    local text_height = 26
    local x_padding = 4
    local scale = 2
    local step_size = button_width
    button_width = button_width - x_padding
    local half_button_height = math.floor(button_height/2)

    local x = x_orig-- + (1-fade) * -(button_width+x_orig)
    local y = y_orig --+ (1-fade) * (button_height + 4)
    local text_y = y + button_height - text_height + 2
    local moon_col = tools.cloneRGBA(G_SecondaryColour)
    moon_col[4] = fade
    for i = 1, G_NumberOfSkillBindings do
        local skill_id   = self.skillTree.skillBindings[i]
        local item       = self.inventoryPanel.inventoryBindings[i]
        local item_count = nil
        local uses       = nil
        local max_uses   = nil

        local col       = {1,1,1, fade}
        local text_col  = {G_PrimaryColour[1], G_PrimaryColour[2], G_PrimaryColour[3], fade}

        if G_JoystickOn and G_Input.isDown("view_shortcut") then
            text_col = {1,1,1,fade}
        end

        local skill     = self.actorManager:getActionWithName(skill_id)
        local negated = false

        local moon_phase_compatible   = nil
        local energy_cost = nil

        if skill ~= nil then
            if player.isNegated or self:isSkillUsableByPlayer(skill_id) == false or self:isTargeting() then col = tools.cloneRGBA(G_Globals.disabledColour) end
            if self.tileScreenManager:getQuadFromIndex(skill_id) == nil then skill_id = "question_mark" end
            energy_cost = self.actorManager.actionClass:getPlayerEnergyCost(skill)

            if energy_cost and self.actorManager.player.isNegated then
                negated = true
            end

            -- Alter the colour for the icon if it is YOUR god's
            if skill then
                moon_phase_compatible   = self.actorManager.actionClass:getMoonPhaseCompatibility(skill)
            end
        else -- It's an item, not a skill
            if item == nil then
                col = tools.cloneRGBA(G_Globals.disabledColour)
                skill_id = "question_mark"
            else
                local object = self.actorManager.player.inventory[item.ID]
                item_count   = self.inventoryPanel:getItemCountFromID(item.ID)

                if is_outside then
                    if not item.canUseInOverworld or (player.isSailing and not item.canUseAsShip) then
                        col = tools.cloneRGBA(G_Globals.disabledColour)
                    end
                else -- Not outside
                    if item.canOnlyUseInOverworld then
                        col = tools.cloneRGBA(G_Globals.disabledColour)
                    end
                end

                if item_count <= 0 or self:isTargeting() then
                    col = tools.cloneRGBA(G_Globals.disabledColour)
                end

                local rot = object.rotPerUse
                if self:isDedicatedToGod("lordsOfDust") then rot = math.ceil(rot / 2) end

                if object.durability ~= object.maxDurability or object.rotStyle == "use" then
                    uses            = math.ceil(object.durability / rot)
                    max_uses        = math.ceil(object.maxDurability / rot)
                end

                if uses == 0 and max_uses then col = tools.cloneRGBA(G_Globals.disabledColour)
                end

                skill_id = item.uiSprite[1];
                if not self:isDedicatedToGod("lordsOfDust") and playerStats.discoveries[item.objectType] ~= 1 and item.reqID then skill_id = "icon_object_unknown" end
                if item_count < 2 then item_count = nil end

                if not self:isDedicatedToGod("lordsOfDust") and item.reqID and playerStats.discoveries[item.objectType] ~= 1 then
                    uses = nil
                    max_uses = nil
                end
            end

            if self.tileScreenManager:getQuadFromIndex(skill_id) == nil then skill_id = "question_mark" end
        end

        local ox, oy = self.tileScreenManager:getOriginXYFromIndex(skill_id)

        col[4] = col[4] * fade
        text_col[4] = text_col[4] * fade

        local sprite_x = x + 24
        local sprite_y = y + half_button_height
        local shortcuts = {"1","2","3","4","5","6","7","8","9","0"}
        local text = shortcuts[i]

        if skill_id ~= "blank" then
            local box_col = tools.cloneRGBA(G_TertiaryColour)
            box_col[4] = box_col[4] * fade
            love.graphics.setColor(0,0,0,0.5 * fade)
            love.graphics.rectangle("fill", x, y, button_width, button_height, 5, 5)
            love.graphics.setColor(box_col)
            love.graphics.rectangle("line", x, y, button_width, button_height, 5, 5)

            if fade == 1 then
                G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", G_KeyToShortcutInputDictionary[text], {x1 = x, y1 = y, x2 = x + button_width, y2 = y + button_height})
            end
            self.tileScreenManager:directDrawXYIndexWithColRGB(skill_id, sprite_x, sprite_y, col, 0, scale, scale, ox, oy)
            local text_x = x
            if G_JoystickOn then
                text = G_JoystickToGlyph(text)
                text_x = text_x - 2
            end

            love.graphics.setColor(text_col)
            love.graphics.printf(text, text_x, text_y, button_width, "right")
        end

        if negated then
            self.tileScreenManager:directDrawXYIndexWithColRGB("status_negation", sprite_x - 16, sprite_y - 18, {1,0,0,fade}, 0, scale, scale, 0, 0)
        end

        local spend_text = ""
        if uses then
            spend_text = "x" .. uses
        elseif item_count then
            spend_text = "x" .. item_count
        else spend_text = energy_cost or "" end

        -------------------------------------------------------
        -- Draw the energy icon
        local energy_text_col = {1, 1, 1, 1}
        if moon_phase_compatible then
            energy_text_col = tools.cloneRGBA(G_SecondaryColour)
        end

        if energy_cost and energy_cost > 0 and energy_cost > self.actorManager.player.energy then
            energy_text_col = {0.3, 0.3, 0.3, 1}
        end

        energy_text_col[4] = fade

        love.graphics.setColor(energy_text_col)

        if energy_cost and energy_cost > 0 then
            local energy_symbol_x_offset = G_Globals.mainFont:getWidth(spend_text)
            self.tileScreenManager:directDrawXYIndexWithColRGB("energy_outlined", x + button_width - energy_symbol_x_offset - 16, y + 3, energy_text_col, 0, 2, 2)

            if moon_phase_compatible then
                self:drawRotatingMoon(x + button_width - energy_symbol_x_offset - 30, y + 6, moon_col, {0,0,0,fade}, 1)
            end
        end

        -------------------------------------------------------
        love.graphics.printf(spend_text, x, y, button_width, "right")

        love.graphics.setColor(1,1,1,1)
        x = x + step_size
    end
end

--------------------------------------------------------
function G_stateGame:drawLeftHandGUI()
    if G_EnableInstrumentation then
        G_stateGame.drawLeftHandGUI = prof.instrumentFunc("stateGame.drawLeftHandGUI")
    end

    local off_w = -30 --(x2 - x) - 8--   -132

    local player_stats = self:getPlayerStats()
    if player_stats == nil then return end

    local health          = math.ceil(self.actorManager.player.health)
    local max_health      = math.ceil(self.actorManager.player.maxHealth)
    local poise           = math.ceil(self.actorManager.player.poise)
    local max_poise       = math.ceil(self.actorManager.player.maxPoise)

    local is_ship = self.actorManager.player.isSailing and self:isWorldOutside()
    if is_ship then
        assert(playerStats.shipHealth, "playerStats.shipHealth should not be nil")
        health     = math.ceil(playerStats.shipHealth)
        max_health = math.ceil(playerStats.shipMaxHealth)
    end

    ---------------------------------------------------------------
--    if self.characterPanel.isOpen and self.characterPanel.fraction == 1 then return end

    local x = G_CharacterDisplayX
    local y = G_CharacterDisplayY
    local w = G_CharacterDisplayWidth - 10

    local x_offset = -(1 - self.leftHandUIFraction) * w

    x = x + x_offset

    tools.drawEdgedBox(x + 1, y, G_CharacterDisplayWidth, G_CharacterDisplayHeight, colourList[BLACK], colourList[BLACK])

    love.graphics.setColor(0, 0, 0, 1)

    love.graphics.rectangle("fill", G_TextBoxStackDisplayX + 2 + x_offset, G_TextBoxStackDisplayY, G_TextBoxStackDisplayWidth, G_TextBoxStackDisplayHeight)

    love.graphics.setColor(1, 1, 1, 1)
    local actual_text_box_height = self.textBoxStack.totalTextHeight
    local bottom_of_text_stack = G_TextBoxStackDisplayY + 2 + self.textBoxStack.height -- THIS IS A STABLE VALUE
    local box_y = 1 + bottom_of_text_stack - actual_text_box_height

    self.textBoxStack:draw(G_TextBoxStackDisplayX + 4 + x_offset, box_y) -- math.max(actual_text_box_height, ideal_text_box_height))

    -- Block off the top of the scrolling text
    love.graphics.setColor(0, 0, 0, 1)
    local blocking_rect_size = 246
    love.graphics.rectangle("fill", G_TextBoxStackDisplayX + 2 + x_offset, G_TextBoxStackDisplayY - blocking_rect_size, G_CharacterDisplayWidth - 6, blocking_rect_size + 1)

    local arc = 20
    local hint_x = G_TextBoxStackDisplayX + G_TextBoxStackDisplayWidth - 1 + x_offset
    local hint_y = G_TextBoxStackDisplayY + 1

    self:drawTextExpansionKeyArc(hint_x, hint_y, arc)

    tools.drawEmptyBox(G_TextBoxStackDisplayX + x_offset, G_TextBoxStackDisplayY + 2, G_TextBoxStackDisplayWidth, G_TextBoxStackDisplayHeight, G_SecondaryColour)
    tools.drawEmptyBox(x, y, G_CharacterDisplayWidth, G_Globals.panelTitleBoxDepth, G_SecondaryColour)

    if player_stats then
        love.graphics.printf(player_stats.name, x + 4, y, G_CharacterDisplayWidth - 10, "center")
    end

    y = y + G_FontStep

    y = y + 4
    self:drawMoons(x + 2, y)

    y = y + G_MoonDisplayHeight
    love.graphics.setColor(G_SecondaryColour)
    love.graphics.line(x, y, x + G_CharacterDisplayWidth, y) -- Line under moons
    love.graphics.line(x, 6 + y + G_FontStep * 2, x + G_CharacterDisplayWidth, 6 + y + G_FontStep * 2) -- Line between the two main stat-sets

    x = x + 4
    local gap_between_line_and_icon = 4
    local x_step = w / 4
    local x2 = math.floor(x + x_step * 1 + 4)
    local x3 = math.floor(x + x_step * 2 + 4)
    local x4 = math.floor(x + x_step * 3 + 4)

    love.graphics.line(x3 - gap_between_line_and_icon, y, x3 - gap_between_line_and_icon, y + G_FontStep * 2 + 4) -- Vertical line between health and poise
    love.graphics.line(x4 - gap_between_line_and_icon, y, x4 - gap_between_line_and_icon, y + G_FontStep * 2 + 4) -- Vertical line between Poise and Energy

    love.graphics.setColor(1, 1, 1, 1)

    y = y + 2
    -------------------------------
    local gap             = 30 -- gap between icon left hand side and the text
    local bar_len         = (x3 - x) - 4
    local y_offset        = -4
    local bar_height      = G_FontStep + 8
    local padding         = 4
    local mini_bar_height = bar_height - padding * 2

    local bar_len_2       = bar_len / 2
    local energy_len      = math.ceil((bar_len_2 + 2) * self.actorManager.player.energy / self.actorManager.player.maxEnergy)

    local bar_x_start     = x - 2
    local poise_len       = math.ceil((bar_len_2 - 5) * poise / max_poise)
    if is_ship then
        poise_len  = 0
    end

    local health_len = math.ceil(bar_len * health / max_health)

    love.graphics.setColor(COL_WHITE)
    love.graphics.rectangle("fill", bar_x_start, y + padding + y_offset, health_len, mini_bar_height)

    -- Draw the health bar
    local lx = nil
    love.graphics.setColor(G_SecondaryColour)
    local max_health_fraction_while_starving = G_Globals.fractionOfMaxHealthRetainedWhenStarving
    local altered_max_health = math.ceil(self.actorManager.player.maxHealth * max_health_fraction_while_starving)

    if G_StarvingAffectsMaxHealth then
        love.graphics.setColor(0, 0, 0, 0.35)
        lx = math.floor((altered_max_health / max_health) * 90) + x + 26
        love.graphics.line(lx, y + padding + y_offset + 4, lx, y + padding + y_offset + 4 + mini_bar_height - 7)
    end
    love.graphics.setColor(1, 1, 1, 1)

    --------------------------------------------------
    -- Draw the health icon
    local health_icon = "health"
    if self.actorManager.player.isSailing and self:isWorldOutside() then
        health_icon = "ship_health"
    end

    self:drawIconAndValue(health_icon, math.ceil(health) .. "/" .. math.ceil(max_health), x - 1, y, off_w, G_SecondaryColour, G_SecondaryColour)

    --------------------------------------------------
    -- Draw Poise
    bar_x_start              = x3 - 2
    love.graphics.setColor(COL_WHITE)
    love.graphics.rectangle("fill", bar_x_start, y + padding + y_offset, poise_len, mini_bar_height)

    self:drawPoise(x3, y, 30)

    --------------------------------------------------
    -- Draw Energy
    bar_x_start = x4 - 2
    love.graphics.setColor(G_TertiaryColour)
    love.graphics.rectangle("fill", bar_x_start, y + padding + y_offset, energy_len, mini_bar_height)
    self:printIconSlashStat("energy", math.floor(self.actorManager.player.energy), self.actorManager.player.maxEnergy, self.potentialAttributes.maxEnergy, x4 + 4, y, -gap + 4)
    y = y + G_FontStep

    --------------------------------------------------
    -- Draw separators
    y = y + 2
    love.graphics.setColor(G_SecondaryColour)
    love.graphics.line(x_offset, y, G_CharacterDisplayWidth + x_offset, y)
    love.graphics.line(x + x_step, y, x + x_step, y + G_FontStep + 2) -- Separator between food and oil
    --  love.graphics.line(x + x_step*2, y, x + x_step*2, y + gFontStep + 2)
    --  love.graphics.line(x + x_step*2, y + gFontStep, x + x_step * 2, y + gFontStep * 2 + 2)

    y = y + 2

    ----------------------------------
    -- Draw food
    local f

    f = math.min(1, playerStats.food / playerStats.maxFood)
    love.graphics.setColor(G_TertiaryColour)
    love.graphics.rectangle("fill", x - 2, y, f * x_step, 22)
    love.graphics.setColor(G_PrimaryColour)

    local food_col = tools.cloneRGBA(G_PrimaryColour)
    local text_col = {1, 1, 1, 1}
    if G_FixedFrame % 20 >= 10 and playerStats.food <= 0 then
        food_col = tools.cloneRGBA(G_TertiaryColour)
        text_col = tools.cloneRGBA(G_PrimaryColour)
    end

    local food_str = string.format("%.0f", math.ceil(math.min(1, playerStats.food / playerStats.maxFood) * 10000) / 100) .. "%"
    self:drawIconAndValue("food", food_str, x + 2, y, -gap + 2, food_col, text_col); --y = y + gFontStep
    ----------------------------------
    -- Draw oil
    if self:isWorldOutside() and self.actorManager.player.isSailing then
        self:drawIconAndValue("oil", "N.A.", x2, y, -gap, G_PrimaryColour, nil)
    else
        f = playerStats.amberbane / playerStats.maxAmberbane
        love.graphics.setColor(G_TertiaryColour)
        love.graphics.rectangle("fill", x2 - 2, y, f * x_step, 22)

        local oil = math.ceil(f * 10000) / 100
        love.graphics.setColor(G_PrimaryColour)
        self:drawIconAndValue("oil", string.format("%.2f", oil) .. "%", x2, y, -gap, G_PrimaryColour, nil)
    end
    ----------------------------------
    -- Draw speed
    local speed = self:getPlayerTickCostMultiplierIncludingStealth()
    if G_EngagementReducesSpeed and self.actorManager.player.isNextToEnemy then
        speed = speed / G_Globals.engagementSpeedMultiplier
    end

    if self.actorManager.player.isSailing and self:isWorldOutside() then
        if self.actorManager.player.isGrappled then
            speed = speed * G_Globals.grappledTimeMultiplier
        end
    elseif self.actorManager.player.isTorpid then -- Torpor does not affect people sailing
        speed = speed * G_Globals.torporTimeMultiplier
    end

    local current_speed = tools.roundTo2DP(1 / speed) * 100

    local col = COL_WHITE
    if self.actorManager.player.isNextToEnemy then
        if G_EngagementReducesSpeed and G_FixedFrame % 20 < 10 then col = G_SecondaryColour end
    end

    self:drawIconAndValue("speed", current_speed .. "%", math.floor(x3 - 2), y, -gap - 2, G_PrimaryColour, col);
    ----------------------------------
    -- Draw ammo
    local ammo = self.actorManager.player:getAmmoForCurrentRangedWeapon() or "NA"
    self:drawIconAndValue("ammo", ammo, math.floor(x + x_step * 3 + 4), y, -gap, G_PrimaryColour, nil);
    y = y + G_FontStep

    ------------------------------------
    -- Draw money
    local str = player_stats.money
    love.graphics.setColor(G_TertiaryColour)
    self.tileScreenManager:directDrawXYIndexWithColRGB("guineas", x + 2, y + 4, G_PrimaryColour, 0, 2, 2)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print(tostring(str), x + 28, y + 2)

    y = y + G_FontStep
    ----------------------------------
    -- Draw the Skill Icons
    y = y + 1
    love.graphics.setColor(G_SecondaryColour)
    --  love.graphics.line(0, y, gCharacterDisplayWidth, y) -- Line between Gold and Factions
    y = y + 2
    self:drawDevotionSprites(G_CharacterDisplayX + 2 + x_offset , G_FactionIconY)
    y = y + G_FactionIconHeight + 2
    self:drawStatusIcons(G_CharacterDisplayX + 2 + x_offset, G_Globals.statusIconY)
    self:drawSkillIcons()

    love.graphics.setColor({ 0, 0, 0, 1 })
    love.graphics.rectangle("line", G_CharacterDisplayX - 1 + x_offset, G_CharacterDisplayY, G_CharacterDisplayWidth + 1, G_CharacterDisplayHeight)
    love.graphics.setColor(G_SecondaryColour)
    love.graphics.rectangle("line", G_CharacterDisplayX + x_offset, G_CharacterDisplayY, G_CharacterDisplayWidth, G_CharacterDisplayHeight)
    love.graphics.setColor(COL_WHITE)
end

--------------------------------------------------------
function G_stateGame:drawTextExpansionKeyArc(x, y, arc)
    if self.badEndingSequence or self.goodEndingSequence or self.finalSequence or self.isGameOver then
        return
    end

    local cap = G_Globals.keyTotalTextStack:upper()
    local text_col = tools.cloneRGBA(G_SecondaryColour)
    if G_JoystickOn then
        if G_Input.isDown(IM_INPUT.view_complex_inputs) then
            text_col = {1, 1, 1, 1}
        end
        cap = G_JoystickToGlyph("T")
    end

    local w = G_Globals.mainFont:getWidth(cap) + 4

    love.graphics.setColor(0,0,0,1)
    love.graphics.rectangle("fill", (x - w - 4) - 2, y + 2, w+4, 27, 5, 5)
    love.graphics.rectangle("fill", x - w + 8, y +2, w-10, 27) -- Cover up the curves on the right hand side of the arc

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.rectangle("fill", x - w - 4, y, w+4, 27, 5, 5)
    love.graphics.rectangle("fill", x - w + 10, y, w-10, 27) -- Cover up the curves on the right hand side of the arc

    local y_offset = 2

    local shadow_col = {0,0,0,1}

    if self.speechArea.isOpen then
        text_col[1] = text_col[1] * 0.5
        text_col[2] = text_col[2] * 0.5
        text_col[3] = text_col[3] * 0.5
        text_col[4] = 0.5
        shadow_col = {0,0,0,0}
    end

    -- Draw the text
    tools.drawFormattedOutlinedText(cap, x-w, y_offset + y, w, "center", text_col, shadow_col)

    if self.leftHandUIFraction == 1 and G_MouseHandler.hasLabel("MainGame") then
        G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", G_Globals.keyTotalTextStack, {x1 = x - arc, y1 = y, x2 = x, y2 = y + 27})
    end

    love.graphics.setColor(1, 1, 1, 1)
end

--------------------------------------------------------
function G_stateGame:drawEscapeKeyArc(x, y)
    if self.badEndingSequence or self.goodEndingSequence or self.finalSequence or self.isGameOver then
        return
    end

    if G_getNoEdgeIcons() then
        if G_MouseHandler.hasLabel("MainGame") then
            G_MouseHandler.removeRegionSubLabelsUsingArray("MainGame", {"esc"})
        end
        return
    end

    local height = G_CategoryDisplayBarHeight
    if self.speechArea.isOpen then return end

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.draw(G_EscapeBackgroundIconTopRight, x, y)

    local x_offset = 0
    local y_offset = 2

    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.setFont(G_Globals.mainFont)

    local cap = "Esc"

    if G_JoystickOn then
        cap = G_JoystickToGlyph("Start")
        x_offset = 0
        y_offset = 2
    end

    if self.isTopMenuOpen then
        cap = cap .. " >"
    else
        cap = "< " .. cap
    end

    tools.drawFormattedOutlinedText(cap, x + x_offset, y_offset + y, G_EdgeArcIconWidth, "center")

    if G_MouseHandler.hasLabel("MainGame") then
        G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", "esc", {x1 = x, y1 = y, x2 = x + G_EdgeArcIconWidth, y2 = y + height})
    end
end

--------------------------------------------------------
function G_stateGame:drawLeftPanelKeyArc(x, y)
    if self.badEndingSequence or self.goodEndingSequence or self.finalSequence or self.isGameOver then
        return
    end

    if G_getNoEdgeIcons() then
        if G_MouseHandler.hasLabel("MainGame") then
            G_MouseHandler.removeRegionSubLabelsUsingArray("MainGame", {"toggleUI"})
        end
        return
    end

    local height = G_OpenLeftHandPanelIconHeight

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.draw(G_ToggleUIBackgroundIcon, x, y)

    local x_offset = 10
    local y_offset = math.floor(height/2) - 12

    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.setFont(G_Globals.mainFont)

    local cap = tools.firstToUpper(G_Globals.keyToggleUI)

    if G_JoystickOn then
        cap = G_JoystickToGlyph("Stick1Down")
        x_offset = 9
    end

    if self:isMainUIOpen() or self:isRightHandMenuOpen() then
        cap = "< " .. cap
    else
        cap = cap .. " >"
    end
    tools.drawFormattedOutlinedText(cap, x + x_offset, y + y_offset, 40, "center")

    if self.leftHandUIFraction > 0 and self.leftHandUIFraction < 1 then
        if G_MouseHandler.hasLabel("MainGame") then
            G_MouseHandler.removeRegionSubLabelsUsingArray("MainGame", {"toggleUI"})
        end
    elseif G_MouseHandler.hasLabel("MainGame") then
        G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", "toggleUI", {x1 = x, y1 = y, x2 = x + G_OpenLeftHandPanelIconWidth, y2 = y + height})
    end
end

--------------------------------------------------------
function G_stateGame:drawMoons(x, y)
    local sun_moon_cycle = self:hasKilledGods()
    if sun_moon_cycle then
        calendar.hasSunMoonCycle = true -- The only way the calendar knows the player has re-started a day/night cycle
    end

    local moon_size = 12
    local half_moon_size = math.floor(moon_size / 2)
    local moon_scale = 2

    local hour_f = calendar.getTimeFraction()
    hour_f = calendar.convertFractionToDayNight(hour_f)

    local col1 = tools.cloneRGBA(G_SecondaryColour)
    local col2 = {1, 1, 1, 1}

    local t = calendar.getTimeFraction()
    local endgame_day_night_brightness = calendar.convertFractionToDayNight(t)
    endgame_day_night_brightness =  2 * (0.5 - math.abs(0.5 - endgame_day_night_brightness))
    if calendar.isNight() or calendar.isDay() then
        col1[4] = endgame_day_night_brightness
        col2[4] = endgame_day_night_brightness
    end

    if not calendar.isDay() then
        self.tileScreenManager:directDrawXYIndexWithColRGB("moon_back", x, y, col1, 0, moon_scale, moon_scale)
    end

    local m = calendar.getSunAndMoonPhaseImageName() -- e.g. moon_0 (no moon)
    self.speechArea:setProperty("moonImage", m)

    local ox, oy = self.tileScreenManager:getOriginXYFromIndex(m)

    self.tileScreenManager:directDrawXYIndexWithColRGB(m, x, y, col2, 0, moon_scale, moon_scale, ox - half_moon_size, oy - half_moon_size)

    col1[4] = 1
    col2[4] = 1

    -- Draw a clock
    local end_x = x + G_MoonDisplayWidth - 4 - moon_size * 2
    self.tileScreenManager:directDrawXYIndexWithColRGB("moon_back", end_x, y, col2, 0, moon_scale, moon_scale)
    love.graphics.setColor(0, 0, 0, 1)
    local clock = CVector(0, -((2 * half_moon_size) - 2))
    clock:rotate(calendar.getTimeFraction() * 360)
    local arm_x = end_x + half_moon_size * 2
    local arm_y = y + half_moon_size * 2
    love.graphics.line(arm_x, arm_y, arm_x + clock.x, arm_y + clock.y)

    love.graphics.setColor(1, 1, 1, 1)
    x = 4 + x + moon_size * 2
    love.graphics.printf(calendar.getMainDateAsText(), x, y, end_x - x, "center")
end

--------------------------------------------------------
function G_stateGame:drawMiniGods(x, y)
    local killed = self:hasKilledGods()

    local faction_width = 38
    local height = 40

    for i, god in ipairs(G_Globals.skillFactions) do
        local px = x + (i - 1) * (faction_width)
        local py = y

        love.graphics.setColor(colourList[BLACK])
        love.graphics.rectangle("fill", px, py, faction_width - 4, height-4)

        if not killed then
            local f = playerStats.currentSin[god] or 0 -- [factions[i]] -- Gives us a number from 1-10
            love.graphics.setColor(G_SecondaryColour)
            love.graphics.rectangle("fill", px, py + (height - 2) * (1 - f), faction_width - 4, (height-4) * f)
        end

        local faction = G_Globals.skillFactions[i]
        local data = G_Globals.godData[faction]
        local ox, oy = self.tileScreenManager:getOriginXYFromIndex(data.icon)
        local col = {1, 1, 1, 1}
        if playerStats.cursedByGods[god] or killed then
            col = colourList[BLACK]
        elseif playerStats.currentlyFollowingGods[god] ~= true then
            col = G_SecondaryColour
        end

        self.tileScreenManager:directDrawXYIndexWithColRGB(data.icon, -2 + px + faction_width / 2, 2 + py + height / 2, col, 0, 1, 1, ox, oy)

        love.graphics.setColor(G_SecondaryColour)

        if not killed then

            local number = self:getDevotion(god)
            local max = 8
            local count = math.min(max, number)
            local dot_y = py + 2 -- - (j * 4)

            for j = 1, count do
                if number < max then
                    local dot_x = 2 + px + (j-1) * 4
                    love.graphics.rectangle("fill", dot_x, dot_y, 2, 6)
                else
                    if j < max - 1 then
                        local dot_x = 2 + px + (j-1) * 4
                        love.graphics.rectangle("fill", dot_x, dot_y, 2, 6)
                    elseif j == max then
                        local dot_x = px + (max-1) * 4
                        love.graphics.rectangle("fill", dot_x, dot_y, 2, 6)
                        love.graphics.rectangle("fill", dot_x-2, dot_y + 2, 6, 2)
                    end
                end
            end
        end

        love.graphics.setColor(G_TertiaryColour)
        love.graphics.rectangle("line", px, py, faction_width - 4, height-2, 3, 3)

--        love.graphics.printf(self:getDevotion(god) .. "`", px + faction_width / 2, 2 + py + G_FactionIconHeight / 2, 50, "right")
    end
end
--------------------------------------------------------
function G_stateGame:drawMiniMoons(x, y)
    local gap = 29
    local sun_moon_cycle = self:hasKilledGods()
    if sun_moon_cycle then
        calendar.hasSunMoonCycle = true -- The only way the calendar knows the player has re-started a day/night cycle
    end

    local moon_size = 12
    local half_moon_size = math.floor(moon_size / 2)
    local moon_scale = 2

    local hour_f = calendar.getTimeFraction()
    hour_f = calendar.convertFractionToDayNight(hour_f)

    local col1 = tools.cloneRGBA(G_SecondaryColour)
    local col2 = {1, 1, 1, 1}

    local t = calendar.getTimeFraction()
    local endgame_day_night_brightness = calendar.convertFractionToDayNight(t)
    endgame_day_night_brightness =  2 * (0.5 - math.abs(0.5 - endgame_day_night_brightness))
    if calendar.isNight() or calendar.isDay() then
        col1[4] = endgame_day_night_brightness
        col2[4] = endgame_day_night_brightness
    end

    if not calendar.isDay() then
        self.tileScreenManager:directDrawXYIndexWithColRGB("moon_back", x + 2, y, col1, 0, moon_scale, moon_scale)
    end

    local m = calendar.getSunAndMoonPhaseImageName() -- e.g. moon_0 (no moon)
    self.speechArea:setProperty("moonImage", m)

    local ox, oy = self.tileScreenManager:getOriginXYFromIndex(m)

    self.tileScreenManager:directDrawXYIndexWithColRGB(m, x + 2, y, col2, 0, moon_scale, moon_scale, ox - half_moon_size, oy - half_moon_size)

    col1[4] = 1
    col2[4] = 1

    -- Draw a clock
    local end_x = x + gap
    self.tileScreenManager:directDrawXYIndexWithColRGB("moon_back", end_x, y, col2, 0, moon_scale, moon_scale)
    love.graphics.setColor(0, 0, 0, 1)
    local clock = CVector(0, -((2 * half_moon_size) - 2))
    clock:rotate(calendar.getTimeFraction() * 360)
    local arm_x = end_x + half_moon_size * 2
    local arm_y = y + half_moon_size * 2
    love.graphics.line(arm_x, arm_y, arm_x + clock.x, arm_y + clock.y)
    love.graphics.setColor(1, 1, 1, 1)
end
--------------------------------------------------------
function G_stateGame:drawStatusIcons(x, y)
    local NUMBER_OF_STATUS_ICONS_ACROSS = 6
    local count = 0
    local active_statuses = {}

    -- Go through all possible statuses and see which ones are valid
    for _, v in ipairs(G_Globals.statuses) do
        local t = self.actorManager.player[v]
        if t and t > 0 then
            count = count + 1
            local text = G_Globals.statusToLongStatusName[v]
            local active_status_name = G_Globals.statusNameToStatus[v]
            local status_active = self.actorManager.player[active_status_name]
            if status_active then
                text = G_Globals.statusToLongStatusName[active_status_name]
            end

            active_statuses[#active_statuses + 1] = { name = v, displayText = text, frac = t, isActive = status_active, tile = "status_" .. v }
        end
    end

    -- Add in all the possible POWERS and see if they are active
    for k, v in pairs(self.actorManager.player.powers) do
        if v > 0 then
            local tile = G_Globals.powerTiles[k]
            if tile then
                count = count + 1
                active_statuses[#active_statuses + 1] = {name = k, displayText = G_Globals.powerToPowerName[k], time = v, isActive = false, tile = tile }
            end
        end
    end

    local f = self:getBellFraction()
    if f > 0 then
        active_statuses[#active_statuses + 1] = { name = "bell", displayText = "Bell", frac = f, isActive = false, tile = "status_bell"}
        count = count + 1
    end

    if #active_statuses == 0 then
        love.graphics.setColor(G_PrimaryColour)
        love.graphics.printf("(No status changes)", x, y + G_StatusIconHeight / 4, G_CharacterDisplayWidth, "center")
        love.graphics.setColor(colourList[WHITE])
    end

    local w        = ((G_CharacterDisplayWidth - 6) / NUMBER_OF_STATUS_ICONS_ACROSS)
    local step     = math.min(w, (G_CharacterDisplayWidth - 6) / count)
    local old_font = love.graphics.getFont()
    love.graphics.setFont(G_Globals.mainFont)
    local half_height = math.floor(G_StatusIconHeight / 2)
    local half_width = math.floor(step / 2)
    local MIN_WIDTH = 75
    for j, status in ipairs(active_statuses) do
        local px = x + (j - 1) * step
        local py = y
        local f = status.frac or 1
        local is_power = false
        if status.time then is_power = true end -- Only POWERS use the TIME field rather than the FRAC field

        if f > 0 then
            local draw_w = step
            love.graphics.setColor(G_TertiaryColour)
            love.graphics.rectangle("fill", px, py, draw_w, G_StatusIconHeight - 2)

            love.graphics.setColor(G_SecondaryColour)

            if is_power then
                love.graphics.setColor(G_PrimaryColour)
            end

            love.graphics.rectangle("fill", px, py + (G_StatusIconHeight - 2) * (1 - f), draw_w, (G_StatusIconHeight - 2) * f)

            -- we don't have to 'set' the colour, because the draw routines take the colour as a parameter
            local col = { 1, 1, 1, 1 }
            if not is_power and not status.isActive then
                col = tools.cloneRGBA(G_PrimaryColour) --{ 1, 1, 1, 1 }
            end

            local ox, oy = self.tileScreenManager:getOriginXYFromIndex(status.tile)

            local offset_x = 0
            local offset_y = 10

            if is_power then
                offset_x = 2;
                offset_y = offset_y + 2;
            end

            -- Scale if there are too many
            local scale_x = 2
            if step < MIN_WIDTH then
                scale_x = scale_x * step / MIN_WIDTH
            end

            ------------------------
            local text = status.displayText
            if #text > 4 and step < MIN_WIDTH then
                text = string.sub(text, 1, 3) .. "..."
            end

            tools.drawFormattedOutlinedText(text, px + 1, py --[[ + gStatusIconHeight - 13]], step, "center", col)
            ------------------------
            -- Flash the colour for the sprite
            local divisor = 4
            if G_Globals.photosensitivity then divisor = 10 end
            if status.isActive and math.floor(gGameTurn / divisor) % math.floor(divisor/2) ~= 0 then
                col = G_TertiaryColour
            end
            self.tileScreenManager:directDrawXYIndexWithColRGB(status.tile, px + half_width + offset_x, py + half_height + offset_y, col, 0, scale_x, 2, ox, oy)

            if is_power then
                tools.drawFormattedOutlinedText(status.time, px, py + G_StatusIconHeight - 24, step - 3, "right")
            end

            -- Draw a black line down the right side of each icon
            if j ~= 1 then
                love.graphics.setColor(0, 0, 0, 1)
                love.graphics.rectangle("fill", px - 2, py, 2, (G_StatusIconHeight - 2))
            end
        end
    end

    love.graphics.setFont(old_font)
end

--------------------------------------------------------
function G_stateGame:drawPip(x, y, width, height, f, col1, col2)
    love.graphics.setColor(col2)
    love.graphics.rectangle("fill", x, y, width, height)

    love.graphics.setColor(col1[1], col1[2], col1[3], col1[4] * f)
    love.graphics.rectangle("fill", x, y + height * (1 - f), width, height * f)
end

--------------------------------------------------------
function G_stateGame:drawDevotionSprites(x, y)
    local offset = 4

    if self:hasKilledGods() then
        love.graphics.rectangle("line", x, y, G_CharacterDisplayWidth - 5, G_FactionIconHeight - 1)
        return
    end

    if not G_BigScreen then offset = -8 end

    local factions = G_Globals.skillFactions

    local faction_width = ((G_CharacterDisplayWidth - 4) / #factions)
    for i = 1, #factions do
        local god = factions[i]
        local px = x + (i - 1) * (faction_width)
        local py = y

        local f = playerStats.currentSin[god] or 0 -- [factions[i]] -- Gives us a number from 1-10
        love.graphics.setColor(G_TertiaryColour)
        love.graphics.rectangle("fill", px, py, faction_width - 2, G_FactionIconHeight)
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.rectangle("fill", px, py + G_FactionIconHeight * (1 - f), faction_width - 2, G_FactionIconHeight * f)

        local faction = G_Globals.skillFactions[i]
        local data = G_Globals.godData[faction]
        local ox, oy = self.tileScreenManager:getOriginXYFromIndex(data.icon)
        local col = { 1, 1, 1, 1 }

        if playerStats.cursedByGods[god] then
            col = colourList[BLACK]
        elseif not playerStats.currentlyFollowingGods[god] then
            col = G_SecondaryColour
        end
        self.tileScreenManager:directDrawXYIndexWithColRGB(data.icon, -2 + px + faction_width / 2, py + G_FactionIconHeight / 2, col, 0, 2, 2, ox, oy)

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(self:getDevotion(god) .. "`", offset + px + faction_width / 2, 2 + py + G_FactionIconHeight / 2, 50, "right")
    end
end

local gCategoryToGlyph = nil

----------------------------
function G_stateGame:drawUICategories()
    if gCategoryToGlyph == nil then
        gCategoryToGlyph = {}
        gCategoryToGlyph["C"] = G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]
        gCategoryToGlyph["I"] = G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
        gCategoryToGlyph["N"] = G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]
        gCategoryToGlyph["G"] = G_Globals.specialStringForDrawingJoystickInput["ButtonX"]
        gCategoryToGlyph["M"] = G_Globals.specialStringForDrawingJoystickInput["Stick2Down"]
        gCategoryToGlyph["O"] = G_Globals.specialStringForDrawingJoystickInput["Back"]
        gCategoryToGlyph["角"] = G_Globals.specialStringForDrawingJoystickInput["ButtonLB"]
        gCategoryToGlyph["背"] = G_Globals.specialStringForDrawingJoystickInput["ButtonB"]
        gCategoryToGlyph["筆"] = G_Globals.specialStringForDrawingJoystickInput["ButtonRB"]
        gCategoryToGlyph["神"] = G_Globals.specialStringForDrawingJoystickInput["ButtonX"]
        gCategoryToGlyph["地"] = G_Globals.specialStringForDrawingJoystickInput["Stick2Down"]
        gCategoryToGlyph["選"] = G_Globals.specialStringForDrawingJoystickInput["Back"]
    end

    local start_x = 0 -- G_CharacterDisplayWidth-- + (1 - self.leftHandUIFraction) * (G_Globals.screenWidth - G_CharacterDisplayWidth)
    local y = 0
    local y_off = 2

    local x  = start_x
    local wid = G_Globals.screenWidth - G_EdgeArcIconWidth -- - start_x

    local segment_wid = wid / #G_stateGame.UICategories

    love.graphics.setColor(0,0,0,1)
    love.graphics.rectangle("fill", x-2, y+2, wid + G_EdgeArcIconWidth, G_CategoryDisplayBarHeight)

    love.graphics.setColor(G_TertiaryColour)
    love.graphics.rectangle("fill", x, y, wid + G_EdgeArcIconWidth, G_CategoryDisplayBarHeight)
    love.graphics.setColor(1, 1, 1, 1)

    x = x - 2

    local hilighted_category_name = G_stateGame.UICategories[self.UICategoryIndex]
    local width_of_main_category = G_Globals.mainFont:getWidth(hilighted_category_name)

    if G_JoystickOn then
        local second_character_offset = utf8.offset(hilighted_category_name, 2)
        local first_character_end = second_character_offset and (second_character_offset - 1) or #hilighted_category_name
        local first_letter = string.sub(hilighted_category_name, 1, first_character_end)
        local glyph = gCategoryToGlyph[first_letter]
        if glyph then
            width_of_main_category = width_of_main_category +  G_Globals.mainFont:getWidth(glyph)
        end
    end

    local highlight_rectangle_x = math.floor(-10 + x + (self.UICategoryIndex - 1) * segment_wid + (segment_wid / 2) - (width_of_main_category / 2))
    local highlight_rectangle_w = width_of_main_category + 45

    love.graphics.setColor(0,0,0,1)
    love.graphics.rectangle("fill", highlight_rectangle_x - 4, y-2, highlight_rectangle_w + 7, G_CategoryDisplayBarHeight+4, 7, 7)
    love.graphics.setColor(G_PrimaryColour)
    love.graphics.rectangle("fill", highlight_rectangle_x - 2, y, highlight_rectangle_w + 3, G_CategoryDisplayBarHeight, 5, 5)
    love.graphics.setColor(colourList[WHITE])

    for i, v in ipairs(G_stateGame.UICategories) do
        local first_letter_colour = colourList[WHITE] -- G_TertiaryColour -- colourList[BLACK]
        local overall_text_colour = G_PrimaryColour

        local second_character_offset = utf8.offset(v, 2)
        local first_character_end = second_character_offset and (second_character_offset - 1) or #v
        local first_letter = string.sub(v, 1, first_character_end)
        local rest_of_text = string.sub(v, first_character_end + 1)

        if G_JoystickOn then
            local glyph = gCategoryToGlyph[first_letter]
            if glyph then
                first_letter = glyph .. " "  .. first_letter
            end
        end

        if i == self.UICategoryIndex then
            if self.UICategoryIndex == 1 and self.isAnimationBlocking then
                overall_text_colour = colourList[GREY]
                first_letter_colour = colourList[GREY]
            else
                overall_text_colour = G_SecondaryColour
                --first_letter_colour = G_SecondaryColour
            end
            width_of_main_category = G_Globals.mainFont:getWidth(first_letter .. rest_of_text)
        else
            if i == 1 and self.isAnimationBlocking then
                overall_text_colour = colourList[BLUE]
                first_letter_colour = colourList[BLUE]
            end
        end

        love.graphics.setColor(0,0,0,1)
        love.graphics.printf(first_letter .. rest_of_text, -2 + math.floor(12 + x + (i - 1) * segment_wid),      y + y_off, segment_wid, "center")
        love.graphics.printf(first_letter .. rest_of_text, 2 +  math.floor(12 + x + (i - 1) * segment_wid),      y + y_off, segment_wid, "center")
        love.graphics.printf(first_letter .. rest_of_text,      math.floor(12 + x + (i - 1) * segment_wid), -2 + y + y_off, segment_wid, "center")
        love.graphics.printf(first_letter .. rest_of_text,      math.floor(12 + x + (i - 1) * segment_wid),  2 + y + y_off, segment_wid, "center")
        love.graphics.setColor(1,1,1,1)
        love.graphics.printf({first_letter_colour, first_letter, overall_text_colour, rest_of_text}, math.floor(12 + x + (i - 1) * segment_wid), y + y_off, segment_wid, "center")

    end

    tools.drawFormattedOutlinedText("<", highlight_rectangle_x + 2, y + y_off, segment_wid, "left")--, G_PrimaryColour)
    tools.drawFormattedOutlinedText(">", highlight_rectangle_x + highlight_rectangle_w - 10, y + y_off, segment_wid, "left")--, G_PrimaryColour)

    if G_MouseHandler.hasLabel("UICategories") and (self.leftHandUIFraction == 0 or self.leftHandUIFraction == 1) then
        local bx = start_x
        local step = segment_wid
        for _, v in ipairs(G_stateGame.UICategories) do
            G_MouseHandler.addRegionWithLabelSubLabelAndRect("UICategories", v, {x1 = bx, y1 = y, x2 = bx + step-2, y2 = G_CategoryDisplayBarHeight})
            bx = bx + step
        end
    end

    ----------------------------------------------------------
    -- Draw the little exit button top right
    ----------------------------------------------------------
    x = G_Globals.screenWidth - G_EdgeArcIconWidth
    love.graphics.setColor(G_SecondaryColour)
    love.graphics.draw(G_EscapeBackgroundIconTopRight, x, y)

    local cap = "Esc"
    if G_JoystickOn then
        cap = G_JoystickToGlyph("Start")
    end

    if self.isTopMenuOpen then
        cap = cap .. " >"
    else
        cap = "< " .. cap
    end

--    tools.drawFormattedOutlinedText(cap .. " >", x, y+2, G_EdgeArcIconWidth, "center")
    tools.drawFormattedOutlinedText(cap, x, y+2, G_EdgeArcIconWidth, "center")

    if G_MouseHandler.hasLabel("UICategories") then
        G_MouseHandler.addRegionWithLabelSubLabelAndRect("UICategories", "exit", {x1 = x, y1 = y, x2 = G_Globals.screenWidth, y2 = G_CategoryDisplayBarHeight})
    end

    love.graphics.setColor(1, 1, 1, 1)
end

-------------------------------------------------------------------------------
function G_stateGame:getInteractionIconSpriteAndColourAndText()
    local player = self.actorManager.player
    local can_zoom_in = self:canZoomIn()

    local zoom_icon = "blank"
    local sprite_col = { 0, 0, 0, 0 }
    local small_text = "NA"
    if can_zoom_in then
        sprite_col = {1,1,1,1}
        zoom_icon = "skill_zoom_in";
        small_text = "Zoom in"
    end

    if self:canForceZoomOut() then
        sprite_col = {1,1,1,1}
        zoom_icon = "skill_zoom_out"
        small_text = "Zoom out"
    end

    local target = player.target
    if target and target.faction == "player" then
        sprite_col = {1,1,1,1}
        zoom_icon = "skill_talk";
        small_text = "Talk"
    end

    if self:isWorldOutside() and self.actorManager.player.isSailing then
        sprite_col = {1,1,1,1}
        zoom_icon = "skill_zoom_in";
        small_text = "Zoom in"
    end

    local root_under_player = self.map:getRootAtWorldXYZeroIndexed(player.position.x, player.position.y)

    local teleport          = self.actorManager.player:getCurrentTileRoot() == "teleport"
    local throne            = self.actorManager.player:getCurrentTileRoot() == "throne"

    local triggers          = self.triggerData:getAllTriggersOnLevelAtXYZeroIndexed(self.currentWorldName, player.position.x, player.position.y)

    local warp              = CTriggerData.getFirstTriggerFromListWithActionName(triggers, "warp") and (root_under_player == "warpOn" or root_under_player == "warpOff")
    local up                = CTriggerData.getFirstTriggerFromListWithActionName(triggers, "fnUp")     -- or (root_under_player == "stairsUp")
    local down              = CTriggerData.getFirstTriggerFromListWithActionName(triggers, "fnDown") or root_under_player == "floorDoor"  or root_under_player == "stairsDown"
    local read              = CTriggerData.getFirstTriggerFromListWithActionName(triggers, "read")
    local search            = CTriggerData.getFirstTriggerFromListWithActionName(triggers, "search")

    local sleep             = root_under_player == "bed" or root_under_player == "bedroll"

    if self.currentWorldData.isTower then
        local temp = up
        up = down
        down = temp
    end

    if throne then
        zoom_icon = "sit";
        sprite_col = {1,1,1,1}
        small_text = "Sit"
    elseif up then
        zoom_icon = "go_up_stairs";
        sprite_col = {1,1,1,1}
        small_text = "Up"
    elseif down then
        zoom_icon = "go_down_stairs";
        sprite_col = {1,1,1,1}
        small_text = "Down"
    elseif warp then
        zoom_icon = "go_outside";
        sprite_col = {1,1,1,1}
        small_text = "Travel"
    elseif teleport then
        zoom_icon = "go_randomly";
        sprite_col = {1,1,1,1}
        small_text = "Travel"
    elseif read then
        zoom_icon = "icon_read";
        sprite_col = {1,1,1,1}
        small_text = "Read"
    elseif search then
        zoom_icon = "icon_search";
        sprite_col = {1,1,1,1}
        small_text = "Search"
    elseif sleep then
        zoom_icon = "icon_sleep";
        sprite_col = {1,1,1,1}
        small_text = "Sleep"
    end

    if self:isTargeting() and self.isTargetingLocation then
        sprite_col = {1,1,1,1}
        zoom_icon = "tick"
        small_text = "Confirm"
    end
    return zoom_icon, sprite_col, small_text
end
-----------------------------------------------------------------
function G_stateGame:getSwapIconSpriteAndColourAndTextAndFraction()
    local col = {1,1,1,1}
    local icon = "switch"
    local small_text = "Swap"
    local fraction = 0

    if self:isWorldOutside() and self.actorManager.player.isSailing then
        fraction = self:getCooldownFractionForActorUsingSkill(self.actorManager.player, "telescope")

        if not self:isSkillUsableByPlayer("telescope") then
            col = tools.cloneRGBA(G_Globals.disabledColour)
        end
        icon = "telescope"
        small_text = "Scope"
    elseif not self:isSkillUsableByPlayer("switch") or self:isTargeting() then
        col = tools.cloneRGBA(G_Globals.disabledColour)
        col[4] = 1
        if self:isTargeting() or self:isWorldOutside() then col = tools.cloneRGBA(G_Globals.disabledColour) end
    end

    return icon, col, small_text, fraction
end
-----------------------------------------------------------------
function G_stateGame:getYellIconSpriteAndColourAndTextAndFraction()
    local col = {1,1,1,1}
    local icon  = "icon_yell"
    local small_text = "Yell"

    local nearby_jetty = self:getNearestJetty()

    if self.actorManager.player.isSailing or nearby_jetty == nil or self:isPlayerShipBeingBoarded() or not self:isWorldOutside() then
        -- Do nothing
    elseif nearby_jetty and not self.actorManager.player.isSailing and self:isWorldOutside() then
        small_text = "Call"
        icon = "icon_call_ship"

        if self:playerOwnsShip() then
            self:tutorial("calling_ship")
        else
            col = tools.cloneRGBA(G_Globals.disabledColour )
        end
    end

    if self:isTargeting() then
        col = tools.cloneRGBA(G_Globals.disabledColour)
        col[4] = 1
    end

    if self:isTargeting() then col = tools.cloneRGBA(G_Globals.disabledColour) end

    return icon, col, small_text, nil
end

-----------------------------------------------------------------
function G_stateGame:getSneakIconSpriteAndColourAndTextAndFraction()
    local col = {1,1,1,1}
    if self:isTargeting() or (self:isWorldOutside() and self.actorManager.player.isSailing) then col = tools.cloneRGBA(G_Globals.disabledColour) end
    local sprite = "icon_sneak_off"
    if playerStats.isSneaking then sprite = "icon_sneak_on" end
    return sprite, col, "Quiet", 1
end
-----------------------------------------------------------------
function G_stateGame:getSafetyIconSpriteAndColourAndTextAndFraction()
    local col = {1,1,1,1}
    local sprite = "skill_safety_mode_off"
    if self.safetyModeOn then sprite = "skill_safety_mode_on" end
    if self:isTargeting() then col = tools.cloneRGBA(G_Globals.disabledColour) end
    return sprite, col, "Safety", 1
end

-----------------------------------------------------------------
function G_stateGame:getWaitIconSpriteAndColourAndTextAndFraction()
    local col       = {1,1,1,1}
    if self:cannotWait() then col = tools.cloneRGBA(G_Globals.disabledColour) end
    return "wait", col, "Wait", 1
end
-----------------------------------------------------------------
function G_stateGame:getRangedIconSpriteAndColourAndTextAndFraction()
    local icon = "skill_ranged"
    local col       = {1,1,1,1}
    local small_text = "Ranged"
    local fraction = self:getCooldownFractionForActorUsingSkill(self.actorManager.player, "rangedWeapon")
--    if self:getFiringErrors() or self:isTargeting() then
--        col = tools.cloneRGBA(G_Globals.disabledColour)
--        col[4] = 1
 --   end

    if self.actorManager.player.isSailing and self:isWorldOutside() then
        fraction = self:getCooldownFractionForActorUsingSkill(self.actorManager.player, "playerCannon")
        if self.actorManager.player:findInventoryObjectWithName("cannon2") then
            icon =  "icon_cannon_upgrade"
        else
            icon = "skill_playerCannon"
        end
        small_text = "Cannon"
    end

    if fraction > 0 then
       col = tools.cloneRGBA(G_Globals.disabledColour)
    end

    if self:isWorldOutside() and not self.actorManager.player.isSailing then col = tools.cloneRGBA(G_Globals.disabledColour) end

    return icon, col, small_text, fraction
end

--------------------------------------------------------
function G_stateGame:getNextTargetSafetyIconSpriteAndColourAndTextAndFraction()
    local icon = "next_target"
    local col       = {1,1,1,1}
    local small_text = "Next"

    if self:isWorldOutside() then
        col = tools.cloneRGBA(G_Globals.disabledColour)
    end

    return icon, col, small_text, 1
end


--------------------------------------------------------
function G_stateGame:cannotWait()
    return not self:isSkillUsableByPlayer("wait") or self:isTargeting()
end
--------------------------------------------------------
function G_stateGame:drawSkillIcons()
    if G_EnableInstrumentation then
    self.drawSkillIcons = prof.instrumentFunc("stateGame.drawSkillIcons")
    end

    self.skillShortcutIconData = {}

    local dim_non_shift_alphas = not G_MouseHandler.mouseOn and (G_Input.isDown(IM_INPUT.view_shortcut) or G_Input.isDown(IM_INPUT.view_complex_inputs))

    love.graphics.setFont(G_Globals.mainFont)
    local player = self.actorManager.player
    local is_outside = self:isWorldOutside()
    local small_text = ""
    local icon = "blank"
    local fraction = 0
    local bg_col, col, text_col
    col                       = {1,1,1,1}
    text_col                  = {1,1,1,1}
    bg_col                    = tools.cloneRGBA(G_SecondaryColour)

    ----------------------------------------------------------------
    local top_row_skill_count = 8
    local icon_index = 0

    -- Enter/Interact
    do
        local zoom_icon, sprite_col, small_text = self:getInteractionIconSpriteAndColourAndText()
--        if dim_non_shift_alphas then sprite_col[4] = sprite_col[4] * 0.25; text_col[4] = text_col[4] * 0.25 end
        self:drawSkillIcon(icon_index, zoom_icon, text_col, sprite_col, bg_col, "Enter/E", 0, nil, top_row_skill_count, nil, nil, nil, small_text)
    end
    ----------------------------------------------------------------
    -- Waiting
    icon_index = icon_index + 1
    do
        local key = tools.firstToUpper(G_Globals.keyWait)
        if G_JoystickOn and G_Input.isDown("view_complex_inputs") then
            key = "SpaceAndTrigger"
        end

        icon, col, small_text, fraction = self:getWaitIconSpriteAndColourAndTextAndFraction()
        local key_col = {1,1,1,1}
        self:drawSkillIcon(icon_index, icon, col,      col, bg_col, key, 0,             nil,        top_row_skill_count,   nil,  nil,      nil,      small_text,  nil,        nil,        nil, key_col)
    end

    ----------------------------------------------------------------
    -- Ranged
    icon_index = icon_index + 1
    do
        icon, col, small_text, fraction = self:getRangedIconSpriteAndColourAndTextAndFraction()
        self:drawSkillIcon(icon_index, icon, col, col, bg_col, tools.firstToUpper(G_Globals.keyRanged), fraction, nil, top_row_skill_count, nil, nil, nil, small_text)
    end

    ----------------------------------------------------------------
    -- Quiet
    icon_index = icon_index + 1
    do
        icon, col, small_text, fraction = self:getSneakIconSpriteAndColourAndTextAndFraction()
        self:drawSkillIcon(icon_index, icon, col, col, bg_col, G_Globals.keyStealth:upper(), 0, nil, top_row_skill_count, nil, nil, nil, small_text) --
    end--------------------------------------------------------------
    ---------------------------------------------------------------
    -- Next target
    icon_index = icon_index + 1
    do
        icon, col, small_text, fraction = self:getNextTargetSafetyIconSpriteAndColourAndTextAndFraction()
        self:drawSkillIcon(icon_index, icon, col, col, bg_col, tools.firstToUpper(G_Globals.keyNextTarget), 0, nil, top_row_skill_count, nil, nil, nil, small_text)
    end
    ---------------------------------------------------------------
    -- Safety mode
    icon_index = icon_index + 1
    do
        icon, col, small_text, fraction = self:getSafetyIconSpriteAndColourAndTextAndFraction()
        self:drawSkillIcon(icon_index, icon, col, col, bg_col, G_Globals.keySafetyMode:upper(), 0, nil, top_row_skill_count, nil, nil, nil, "Safety")
    end
    ----------------------------------------------------------------
    -- Swap with person
    icon_index = icon_index + 1
    icon, col, small_text, fraction = self:getSwapIconSpriteAndColourAndTextAndFraction()
    self:drawSkillIcon(icon_index,icon, col, col, bg_col, G_Globals.keySwap:upper(), fraction, nil, top_row_skill_count, nil, nil, nil, small_text)

    ----------------------------------------------------------------
    -- Yell
    icon_index = icon_index + 1
    icon, col, small_text, _ = self:getYellIconSpriteAndColourAndTextAndFraction()
    self:drawSkillIcon(icon_index, icon, col, col, bg_col, G_Globals.keyYell:upper(), 0, nil, top_row_skill_count, nil, nil, nil, small_text)
    ----------------------------------------------------------------
    for i = 1, G_NumberOfSkillBindings do
        local skill_id   = self.skillTree.skillBindings[i]
        local item       = self.inventoryPanel.inventoryBindings[i]
        local item_count = nil

        col              = {1,1,1,1}
        bg_col           = tools.cloneRGBA(G_SecondaryColour)
        text_col         = {1,1,1,1}

        local skill      = self.actorManager:getActionWithName(skill_id)

        if skill ~= nil then
            local cooldown_frac = 0 --1 -- self:getCooldownFractionForActorUsingSkill(self.actorManager.player, skill_id)
            if player.isNegated or self:isSkillUsableByPlayer(skill_id) == false or self:isTargeting() then
                col = tools.cloneRGBA(G_Globals.disabledColour)
            end

            if self.tileScreenManager:getQuadFromIndex(skill_id) == nil then skill_id = "question_mark" end
            local cost = self.actorManager.actionClass:getPlayerEnergyCost(skill)

            self:drawSkillIcon(i + 4, skill_id, text_col, col, bg_col, G_ShortcutKeys[i], cooldown_frac, nil, 5, cost, nil, nil, skill.name, skill)
        else -- It's an item, not a skill
            local durability_frac = 1
            local uses = nil
            local max_uses = nil
            local short_text = nil
            if item == nil then
                col = tools.cloneRGBA(G_Globals.disabledColour)
                bg_col = tools.cloneRGBA(G_TertiaryColour) --  colourList[DARK_GREY]
                skill_id = "question_mark"
            else
                item_count   = self.inventoryPanel:getItemCountFromID(item.ID)
                local object = self.actorManager.player.inventory[item.ID]
                short_text   = self:getModifiedObjectShortName(object)

                if item_count <= 0 or self:isTargeting() then
                    col = tools.cloneRGBA(G_Globals.disabledColour)
                end

                if is_outside then
                    if not item.canUseInOverworld or (player.isSailing and not item.canUseAsShip) then
                        col = tools.cloneRGBA(G_Globals.disabledColour)
                    end
                else -- Not outside
                    if item.canOnlyUseInOverworld then
                        col = tools.cloneRGBA(G_Globals.disabledColour)
                    end
                end

                local rot = object.rotPerUse
                if self:isDedicatedToGod("lordsOfDust") then
                    rot = math.ceil(rot / 2)
                end

                if object.durability ~= object.maxDurability or object.rotStyle == "use" then
                    durability_frac = object.durability / object.maxDurability
                    uses            = math.ceil(object.durability / rot)
                    max_uses        = math.ceil(object.maxDurability / rot)
                end

                if uses == 0 and max_uses then
                    col = tools.cloneRGBA(G_Globals.disabledColour)
                end

                skill_id = item.uiSprite[1];
                if not self:isDedicatedToGod("lordsOfDust") and playerStats.discoveries[item.objectType] ~= 1 and item.reqID then skill_id = "icon_object_unknown" end
                if item_count < 2 then item_count = nil end

                if not self:isDedicatedToGod("lordsOfDust") and item.reqID and playerStats.discoveries[item.objectType] ~= 1 then
                    uses = nil
                    max_uses = nil
                end
            end

            if self.tileScreenManager:getQuadFromIndex(skill_id) == nil then skill_id = "question_mark" end
            self:drawSkillIcon(i + 4, skill_id, text_col, col, bg_col, G_ShortcutKeys[i], 1 - durability_frac, item_count, nil, nil, uses, max_uses, short_text)
        end
    end

    love.graphics.setFont(G_Globals.mainFont)
end

----------------------------
function G_stateGame:drawSkillIcon(index, name, text_col, col, bg_col, key, cooldown_frac, item_count, icons_per_row, energy, uses, max_uses, aux_text, action_data, x_override, y_override, key_override_col)
    local x_offset = -G_CharacterDisplayWidth * (1 - self.leftHandUIFraction)
    if self.speechArea.isOpen then
        col = tools.cloneRGBA(col)
        col[4] = 0.2
    end
    local joystick_input_string = nil

    if G_JoystickOn then
        joystick_input_string = G_Globals.specialStringForDrawingJoystickInput[key]
    end

    icons_per_row = icons_per_row or 5
    local ox, oy = self.tileScreenManager:getOriginXYFromIndex(name)

    local dx = ((G_CharacterDisplayWidth - 4) / icons_per_row) --  gGlobals.skillIconWidth
    local dy = G_Globals.skillIconHeight
    local x = 3 + G_CharacterDisplayX + (index % icons_per_row) * dx + x_offset
    local y = 4 + G_Globals.skillIconY + math.floor(index / icons_per_row) * (dy + 2)

    if x_override then
        x = x_override
        y = y_override
    end

    local right_pad = 0
    local hdx = math.floor(dx / 2)
    local hdy = math.floor(dy / 2)

    local moon_phase_compatible   = nil
    local god_compatibility       = nil
    local god_offended            = nil

    -- Alter the colour for the icon if it is YOUR god's
    if action_data then
        moon_phase_compatible   = self.actorManager.actionClass:getMoonPhaseCompatibility(action_data)
        god_compatibility       = self.actorManager.actionClass:getGodDevotionCompatibility(action_data)
        god_offended            = self.actorManager.actionClass:getGodOffenceCompatibility(action_data)
    end

    if  self.leftHandUIFraction == 1 and G_MouseHandler.hasLabel("MainGame") then
        local k = tools.splitString(key, "/") -- Some keys may have been set up with a PAIR of keys (e.g. "enter/e"), so we remove the latter keypress
        k = k[1] -- Get rid of all but the first keypress defined for this skill
        k = k:lower()
        local input_code = G_KeyToShortcutInputDictionary[k]
        if input_code then
            k = input_code
        end

        G_MouseHandler.addRegionWithLabelSubLabelAndRect("MainGame", k, {x1 = x, y1 = y, x2 = x + dx-2, y2 = y + dy - 2})
    end

    -- A kludge to shift the icons up for things in the bottom segment of the shortcuts area
    local icon_y_offset = 0 -- For the top sprites
    local icon_x_offset = 0 -- For items with x/y uses

    love.graphics.setFont(G_Globals.mainFont)

    -- Draw a big box for the background
    -- Set the colour indicating whether this is a valid thing or not
    love.graphics.setColor(bg_col)
    if god_offended then
--        local c = tools.lerpColour(bg_col, {0,0,0,1}, 0.35)
--        love.graphics.setColor(c)
    elseif god_compatibility then
        love.graphics.setColor(G_PrimaryColour)
    end

    local r,g,b = love.graphics.getColor()
    love.graphics.rectangle("fill", x, y, dx - 2, dy)
    local top_and_bottom_band_colour = {r * 0.7, g * 0.7, b * 0.7, 1}

    -- Black out a section of the bar if the item is on cooldown
    local bar_height = dy - 40
    love.graphics.setColor(0,0,0,1)
    love.graphics.rectangle("fill", x, y + 20, dx - 2, bar_height * cooldown_frac)

    -- Draw the top dark band and bottom band
    love.graphics.setColor(top_and_bottom_band_colour)
    love.graphics.rectangle("fill", x, y ,                                  dx-2, 21)
    love.graphics.rectangle("fill", x, y - 21 + G_Globals.skillIconHeight , dx-2, 21)

    ----------------------------------------------------------
    -- Draw the energy or uses
    local str = nil
    if item_count ~= nil then
        str = "x" .. item_count
    elseif energy and energy > 0 then
        str = energy
    elseif uses then
        str = uses .. "/" .. max_uses
        icon_x_offset = -16 -- move icons with this format of uses over to the left a bit
    end
    ----------------------------------------------------------
    -- Draw the key or joystick button

    if col[1] == 1 and col[2] == 1 and col[3] == 1 and col[4] == 1 then
        love.graphics.setColor(1,1,1,1)
    else
        love.graphics.setColor(col)
    end

    local input_y = 0
    local input_str = key
    if joystick_input_string then
        if not self.speechArea.isOpen and not self.textInputBox.isOpen  then
            -- Is this a player created shortcut?
            if icons_per_row == 5  then
                if G_Input.isDown(IM_INPUT.view_shortcut) then
                    if self.skillTree.isOpen or self.inventoryPanel.isOpen then
                        love.graphics.setColor({1,1,1,1})
                        local t = G_Input.getPressedTime(IM_INPUT.view_shortcut)
                        if (t  % 30) >= 15 then
                            love.graphics.setColor(G_SecondaryColour)
                        end
                    end
                else
                    love.graphics.setColor(G_SecondaryColour)
                end
            else
            -- This is one of the basic interactions
                if (index >= 1 and index <= 7) then
                    love.graphics.setColor(G_SecondaryColour)
                    if G_Input.isDown(IM_INPUT.view_shortcut) then
                        -- Do nothing
                    elseif key_override_col then
                        love.graphics.setColor(key_override_col)
                    elseif G_Input.isDown(IM_INPUT.view_complex_inputs) then
                        love.graphics.setColor({1,1,1,1})
                    end
                else
                    love.graphics.setColor({1,1,1,1})
                    if G_Input.isDown(IM_INPUT.view_complex_inputs) or G_Input.isDown(IM_INPUT.view_shortcut) then
                        love.graphics.setColor(G_SecondaryColour)
                    end
                end
            end
        end

        input_str = joystick_input_string
        input_y = 1
    end

    love.graphics.printf(input_str, x + 2, y-4 + input_y, dx - right_pad - 2, "left")
    local x_offset = 0

    love.graphics.setColor(text_col)

    if str then
        local y_offset = 45
        if not moon_phase_compatible then
            y_offset = 30
        end
        -- Draw shadow
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.printf(str, x + x_offset - 2, y + y_offset, dx - 5, "right")
        love.graphics.printf(str, x + x_offset, y + y_offset - 2, dx - 5, "right")
        love.graphics.printf(str, x + x_offset, y + y_offset + 2, dx - 5, "right")
        love.graphics.printf(str, x + x_offset + 2, y + y_offset, dx - 5, "right")

        -- Draw text
        local energy_text_col = tools.cloneRGBA(text_col)
        if moon_phase_compatible then
            energy_text_col = tools.cloneRGBA(G_PrimaryColour)
        end

        love.graphics.setColor(energy_text_col)
        love.graphics.printf(str, x + x_offset, y + y_offset, dx - 5, "right")

        if energy then
            local energy_symbol_x_offset = G_Globals.mainFont:getWidth(str)
            self.tileScreenManager:directDrawXYIndexWithColRGB("energy_outlined", x + dx - energy_symbol_x_offset - 22, y + y_offset + 3, {1,1,1,1}, 0, 2, 2)
        end
    end
    ---------------------------------------------------------
    -- Draw what the skill does
    x_offset = 0

    local text_height = 20
    if aux_text then
        local text_width = G_Globals.mainFont:getWidth(aux_text)
        if text_width > dx-4 then
            aux_text = aux_text:sub(1,10) .. "..."
        end

        -- Draw the text
        love.graphics.setColor(text_col)
        love.graphics.printf(aux_text, x + x_offset, -2 + y - text_height + G_Globals.skillIconHeight, dx-4, "right")
    end

    if icons_per_row < 7 and str then
        icon_x_offset = -18
    end

    -- Store these icons in an array for when they need to be used in a left-trigger menu
    if icons_per_row == 5 then
        self.skillShortcutIconData[#self.skillShortcutIconData+1] = {sprite = name, isNegated = false, col = col, energy = energy, ox = ox, oy = oy}
    end

    if god_offended then col = {0,0,0,1} end
    self.tileScreenManager:directDrawXYIndexWithColRGB(name, right_pad + x + hdx + icon_x_offset, y + icon_y_offset + hdy, col, 0, 2, 2, ox, oy)

    if energy and self.actorManager.player.isNegated then
        self.tileScreenManager:directDrawXYIndexWithColRGB("status_negation", right_pad + x + hdx + icon_x_offset, y + icon_y_offset + hdy, { 1, 1, 1, 1 }, 0, 2, 2, ox, oy)
    end

    -- Draw a small moon
    if moon_phase_compatible then
        self:drawRotatingMoon(x + dx - 28, y + 22, G_PrimaryColour, {0,0,0,1}, 2)
    end

    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.setFont(G_Globals.mainFont)
end

----------------------------
function G_stateGame:drawRotatingMoon(x, y, main_col, backing_col, scale)
    scale = scale or 1
    self.tileScreenManager:directDrawXYIndexWithColRGB("moon_back", x, y, backing_col, 0, scale, scale, 0, 0)

    local phase = math.floor((G_FixedFrame / 30) % 12)
    local n = "moon_" .. phase
    local ox2, oy2 = self.tileScreenManager:getOriginXYFromIndex(n)
    self.tileScreenManager:directDrawXYIndexWithColRGB(n, x + 6 * scale, y + 6 * scale, main_col, 0, scale, scale, ox2, oy2)
end

----------------------------
function G_stateGame:drawTinyRotatingMoon(x, y, main_col, backing_col, scale)
    scale = scale or 1
    self.tileScreenManager:directDrawXYIndexWithColRGB("moon_back", x, y, backing_col, 0, scale, scale, 0, 0)

    local phase = math.floor((G_FixedFrame / 30) % 11)
    local n = "moon_" .. phase
    local ox2, oy2 = self.tileScreenManager:getOriginXYFromIndex(n)
    self.tileScreenManager:directDrawXYIndexWithColRGB(n, x + 6, y + 6, main_col, 0, scale, scale, ox2, oy2)
end

----------------------------
function G_stateGame:convertDamageToString(d, v)

    if d == 0 then return "0" end
    local low = d - math.ceil(d * v) -- + (d-math.floor(d))
    local high = d

    return low .. "-" .. high
end

function G_stateGame:convertDamageAndVarianceToAverageDamage(d, v)

    if d == 0 then return 0 end
    local low = d - math.ceil(d * v) -- + (d-math.floor(d))
    local high = d

    return math.ceil((low + high) / 2)
end


----------------------------
function G_stateGame:createDungeonMapImage(output_image, scale)
    local world_data = self.currentWorldData
    local map = self.map
    local tsm = self.tileScreenManager
    local dx = world_data.maxX - world_data.minX
    local dy = world_data.maxY - world_data.minY

    output_image = love.graphics.newCanvas((dx + 1) * scale, (dy + 1) * scale)
    output_image:setFilter("nearest", "nearest")

    local tile_batch = self.dungeonMapSpriteBatch

    local old_canvas = love.graphics.getCanvas()
    local old_shader = love.graphics.getShader()
    love.graphics.setShader(G_ShaderRecolour)
    G_ShaderRecolour:send("darkCol", G_SecondaryColour)
    G_ShaderRecolour:send("lightCol", G_PrimaryColour)
    G_ShaderRecolour:send("darkestCol", G_TertiaryColour)
    love.graphics.setCanvas(output_image)

    for y = world_data.minY, world_data.maxY do
        for x = world_data.minX, world_data.maxX do
            local cell = map:getCellXYZeroIndexed(x, y)
            local cell_data = map:getCellDataAtMapXYZeroIndexed(x, y)
            local px = (x - world_data.minX) * scale
            local py = (y - world_data.minY) * scale
            local quad = nil
            if cell.isRemembered then
                if cell.isVoid then
                    quad = tsm.tileQuads["tiny_void"]
                elseif cell.isSea then
                    quad = tsm.tileQuads["tiny_sea"]
                elseif cell.isPuddle then
                    quad = tsm.tileQuads["tiny_puddle"]
                elseif cell.isLava then
                    quad = tsm.tileQuads["tiny_lava"]
                elseif CCellData.cellIsSecretDoor[cell_data.name] then
                    quad = tsm.tileQuads["tiny_wall"]
                elseif CCellData.cellIsTeleport[cell_data.name] then
                    quad = tsm.tileQuads["tiny_warp"]
                elseif cell_data.name == "longGrass" then
                    quad = tsm.tileQuads["tiny_grass"]
                elseif cell_data.name == "mushrooms" then
                    quad = tsm.tileQuads["tiny_mushrooms"]
                elseif CCellData.cellIsChest[cell_data.name] then
                    quad = tsm.tileQuads["tiny_cross"]
                elseif CCellData.cellIsDoor[cell_data.name] then
                    if cell_data.name == "doorOpen" or cell_data.name == "gateOpen" then
                        quad = tsm.tileQuads["tiny_floor"]
                    elseif cell_data.name == "doorLocked" or cell_data.name == "doorLocked2" or cell_data.name == "doorMetal" or cell_data.name == "gateLocked" then
                        local trigger = self.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.currentWorldName, x, y, "locked_door")
                        if trigger == nil then
                            tools.log("Minimap found a door but no trigger on it!")
                        elseif self.actorManager.player:findInventoryObjectWithName(trigger.data) then
                            quad = tsm.tileQuads["tiny_door"]
                        else
                            quad = tsm.tileQuads["tiny_door_locked"]
                        end
                    else
                        quad = tsm.tileQuads["tiny_door"]
                    end
                elseif cell_data.isWalkable then
                    if cell_data.name == "plateOff" then
                        quad = tsm.tileQuads["tiny_exclamation"]
                    elseif cell_data.name == "stairsUp" then
                        quad = tsm.tileQuads["tiny_up"]
                    elseif cell_data.name == "stairsDown" or cell_data.name == "floorDoor" then
                        quad = tsm.tileQuads["tiny_down"]
                    else
                        quad = tsm.tileQuads["tiny_floor"]
                    end
                elseif cell_data.isTransparent then
                    quad = tsm.tileQuads["tiny_obstacle"]
                else
                    if cell_data.name == "bell" or cell_data.name == "bellRinging" then
                        quad = tsm.tileQuads["tiny_exclamation"]
                    elseif cell_data.name == "bellBroken" then
                        quad = tsm.tileQuads["tiny_obstacle"]
                    else
                        quad = tsm.tileQuads["tiny_wall"]
                    end
                end

                if quad then
                    tile_batch:add(quad, px, py, 0, 1, 1)
                end
            end
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(tile_batch)

    tile_batch:clear()
    love.graphics.setCanvas(old_canvas)
    love.graphics.setShader(old_shader)
    love.graphics.setColor(1, 1, 1, 1)

    return output_image
end

----------------------------
-- A proper 'draw tiles of a segment of the map' routine

function G_stateGame:createMassiveOverworldMap()
  if G_EnableInstrumentation then
    G_stateGame.createMassiveOverworldMap = prof.instrumentFunc("stateGame.createMassiveOverworldMap")
  end

    local tile_size = 8
    local tsm = self.tileScreenManager

    local old_canvas = love.graphics.getCanvas()
    local old_shader = love.graphics.getShader()
    love.graphics.setShader(G_ShaderRecolour)
    G_ShaderRecolour:send("darkCol", G_SecondaryColour)
    G_ShaderRecolour:send("lightCol", G_PrimaryColour)
    G_ShaderRecolour:send("darkestCol", G_TertiaryColour)

    local texture_atlas = self.tileScreenManager:getTextureAtlas().texture

    local output_image = love.graphics.newCanvas(tile_size * 512, tile_size * 512)
    output_image:setFilter("nearest", "nearest")

    love.graphics.setCanvas(output_image)
    love.graphics.clear()

    assert(self.overworldMapImageData, "Map Data is blank!")
    local world_image = self.overworldMapImageData

    local mappings               = {}

    mappings["mountains"]        = { quad = tsm.tileQuads["tiny_mountain"],         microquad = tsm.tileQuads["micro_col_white"] }
    mappings["hills"]            = { quad = tsm.tileQuads["tiny_hills"],            microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["sea"]              = { quad = tsm.tileQuads["tiny_dark_sea"],         microquad = tsm.tileQuads["micro_col_sea"] }
    mappings["lava"]             = { quad = tsm.tileQuads["tiny_lava"],             microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["grass"]            = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["deadEmbers"]       = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["rockFloor"]        = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["swamp"]            = { quad = tsm.tileQuads["tiny_mushrooms"],        microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["trees"]            = { quad = tsm.tileQuads["tiny_trees"],            microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["jettyNorth"]       = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }
    mappings["jettyEast"]        = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }
    mappings["jettySouth"]       = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }
    mappings["jettyWest"]        = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }    mappings["bushes"]           = { quad = tsm.tileQuads["tiny_bush"],             microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["path"]             = { quad = tsm.tileQuads["tiny_path"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["bridge"]           = { quad = tsm.tileQuads["tiny_bridge"],           microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["treesDead"]        = { quad = tsm.tileQuads["tiny_trees"],            microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["bushesDead"]       = { quad = tsm.tileQuads["tiny_bush"],             microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["wildernessSign"]   = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["armourStandEmpty"] = { quad = tsm.tileQuads["tiny_crucifix"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker

    mappings["cave_entrance"] =    { quad = tsm.tileQuads["tiny_cave_entrance"],    microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["necropolis"] =       { quad = tsm.tileQuads["tiny_necropolis"],       microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["ferryBuilding"] =    { quad = tsm.tileQuads["tiny_building"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["singleHouse"] =      { quad = tsm.tileQuads["tiny_building"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["henge"] =            { quad = tsm.tileQuads["tiny_henge"],            microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["town"] =             { quad = tsm.tileQuads["tiny_town"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["village"] =          { quad = tsm.tileQuads["tiny_village"],          microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["ruin"] =             { quad = tsm.tileQuads["tiny_ruin"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["lesserRuin"] =       { quad = tsm.tileQuads["tiny_ruin"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["treeSingle"] =       { quad = tsm.tileQuads["tiny_tree_single"],      microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["deadTreeSingle"] =   { quad = tsm.tileQuads["tiny_dead_tree_single"], microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["altar"] =            { quad = tsm.tileQuads["tiny_altar"],            microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["staticFire"] =       { quad = tsm.tileQuads["tiny_fire"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["ward"] =             { quad = tsm.tileQuads["tiny_fire"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["monolith1"] =        { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["monolith2"] =        { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["monolith2Inert"] =   { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["monolithBroken1"] =  { quad = tsm.tileQuads["tiny_monolith_broken"],  microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["monolithBroken2"] =  { quad = tsm.tileQuads["tiny_monolith_broken"],  microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["temple"] =           { quad = tsm.tileQuads["tiny_temple"],           microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["tower"] =            { quad = tsm.tileQuads["tiny_tower"],            microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["grassTorch"] =       { quad = tsm.tileQuads["tiny_grass_torch"],      microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["witchHerbStone"] =   { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["hiddenCamp"] =       { quad = tsm.tileQuads["tiny_question_mark"],    microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["rocks"] =            { quad = tsm.tileQuads["tiny_rock"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["stairsDown"] =       { quad = tsm.tileQuads["tiny_stairs_down"],      microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["cliff"] =            { quad = tsm.tileQuads["tiny_cliff"],            microquad = tsm.tileQuads["micro_col_primary"] }

    local py                     = 0
    for y = 0, G_OverworldHeight-1 do
        local px = 0
        for x = 0, G_OverworldWidth-1 do
            local r, g, b, a = world_image:getPixel(x, y)
            local index      = tools.convertRGToTileIndex(r, g)
            local cell_data  = CCellData.getCellDataWithIndex(index)

            local quad       = nil

            local tile = mappings[cell_data.root]
            if tile then
                quad = tile.quad
                if quad then
                    love.graphics.draw(texture_atlas, quad, px, py)
                end
            end

            px = px + tile_size
        end
        py = py + tile_size
    end

    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.setCanvas(old_canvas)
    love.graphics.setShader(old_shader)
    love.graphics.setColor(1, 1, 1, 1)

    local image_data = output_image:newImageData()
    image_data:encode("png", "WholeMap.png")
end
--------------------------------------------------------------------------------------------
function G_stateGame:createZoomedOverworldMapImage(cx, cy, output_image, scale)
  if G_EnableInstrumentation then
    G_stateGame.createZoomedOverworldMapImage = prof.instrumentFunc("stateGame.createZoomedOverworldMapImage")
  end
    local radius_x = math.floor(G_Globals.screenWidth / scale / 2)
    local radius_y = math.floor(G_Globals.screenHeight / scale / 2)

    local tsm = self.tileScreenManager

    local tile_width = (radius_y * 2 + 1)

    if output_image == nil then
        output_image = love.graphics.newCanvas(G_Globals.screenWidth, G_Globals.screenHeight)
        output_image:setFilter("nearest", "nearest")
    end

    assert(self.overworldMapImageData, "Map Data is blank!")
    local world_image = self.overworldMapImageData

    local texture_atlas = self.tileScreenManager:getTextureAtlas()
    local tile_batch = love.graphics.newSpriteBatch(texture_atlas.texture, tile_width * tile_width)

    local old_canvas = love.graphics.getCanvas()
    local old_shader = love.graphics.getShader()
    love.graphics.setShader(G_ShaderRecolour)
    G_ShaderRecolour:send("darkCol", G_SecondaryColour)
    G_ShaderRecolour:send("lightCol", G_PrimaryColour)
    G_ShaderRecolour:send("darkestCol", G_TertiaryColour)

    love.graphics.setCanvas(output_image)
    love.graphics.clear()

    local min_x                  = cx - radius_x
    local min_y                  = cy - radius_y
    local max_x                  = cx + radius_x
    local max_y                  = cy + radius_y

    local mappings               = {}
    mappings["mountains"]        = { quad = tsm.tileQuads["tiny_mountain"],         microquad = tsm.tileQuads["micro_col_white"] }
    mappings["hills"]            = { quad = tsm.tileQuads["tiny_hills"],            microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["sea"]              = { quad = tsm.tileQuads["tiny_dark_sea"],         microquad = tsm.tileQuads["micro_col_sea"] }
    mappings["lava"]             = { quad = tsm.tileQuads["tiny_lava"],             microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["grass"]            = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["deadEmbers"]       = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["rockFloor"]        = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["swamp"]            = { quad = tsm.tileQuads["tiny_mushrooms"],        microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["trees"]            = { quad = tsm.tileQuads["tiny_trees"],            microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["bushes"]           = { quad = tsm.tileQuads["tiny_bush"],             microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["path"]             = { quad = tsm.tileQuads["tiny_path"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["bridge"]           = { quad = tsm.tileQuads["tiny_path"],             microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["treesDead"]        = { quad = tsm.tileQuads["tiny_trees"],            microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["bushesDead"]       = { quad = tsm.tileQuads["tiny_bush"],             microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["wildernessSign"]   = { quad = tsm.tileQuads["tiny_grass"],            microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["armourStandEmpty"] = { quad = tsm.tileQuads["tiny_crucifix"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["jettyNorth"]       = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }
    mappings["jettyEast"]        = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }
    mappings["jettySouth"]       = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }
    mappings["jettyWest"]        = { quad = tsm.tileQuads["tiny_jetty"],            microquad = tsm.tileQuads["micro_col_white"] }

    mappings["cave_entrance"] =    { quad = tsm.tileQuads["tiny_cave_entrance"],    microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["necropolis"] =       { quad = tsm.tileQuads["tiny_necropolis"],       microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["ferryBuilding"] =    { quad = tsm.tileQuads["tiny_building"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["singleHouse"] =      { quad = tsm.tileQuads["tiny_building"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["henge"] =            { quad = tsm.tileQuads["tiny_henge"],            microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["town"] =             { quad = tsm.tileQuads["tiny_town"],             microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["village"] =          { quad = tsm.tileQuads["tiny_village"],          microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["ruin"] =             { quad = tsm.tileQuads["tiny_ruin"],             microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["lesserRuin"] =       { quad = tsm.tileQuads["tiny_ruin"],             microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["treeSingle"] =       { quad = tsm.tileQuads["tiny_tree_single"],      microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["deadTreeSingle"] =   { quad = tsm.tileQuads["tiny_dead_tree_single"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["altar"] =            { quad = tsm.tileQuads["tiny_altar"],            microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["staticFire"] =       { quad = tsm.tileQuads["tiny_fire"],             microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolith1"] =        { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolith2"] =        { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolithBroken1"] =  { quad = tsm.tileQuads["tiny_monolith_broken"],  microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolithBroken2"] =  { quad = tsm.tileQuads["tiny_monolith_broken"],  microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["temple"] =           { quad = tsm.tileQuads["tiny_temple"],           microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["tower"] =            { quad = tsm.tileQuads["tiny_tower"],            microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["grassTorch"] =       { quad = tsm.tileQuads["tiny_grass_torch"],      microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["witchHerbStone"] =   { quad = tsm.tileQuads["tiny_monolith"],         microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["hiddenCamp"] =       { quad = tsm.tileQuads["tiny_question_mark"],    microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["rocks"] =            { quad = tsm.tileQuads["tiny_rock"],             microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["stairsDown"] =       { quad = tsm.tileQuads["tiny_stairs_down"],      microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["cliff"] =            { quad = tsm.tileQuads["tiny_cliff"],            microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker

    local sc                     = scale / 8
    local py                     = 0
    for y = min_y, max_y do
        if y > 0 and y < G_OverworldHeight - 1 then
            local px = -8 -- A KLUDGE to line up the tiles with the icons
            for x = min_x, max_x do
                if x > 0 and y > 0 and x < G_OverworldWidth - 1 and y < G_OverworldHeight - 1 then
                    local r, g, _, a = world_image:getPixel(x, y)
                    local index      = tools.convertRGToTileIndex(r, g)
                    local cell_data  = CCellData.getCellDataWithIndex(index)

                    local quad       = nil
                    local microquad  = nil

                    if a > 0 then
                        local tile = mappings[cell_data.root]
                        if tile then
                            quad      = tile.quad
                            microquad = tile.microquad
                        end
                    end

                    if quad then
                        if scale <= 4 then
                            if microquad then
                                tile_batch:add(microquad, px, py, 0, 1, 1)
                            end
                        else
                            tile_batch:add(quad, px, py, 0, sc, sc) -- KLUDGE!
                        end
                    end
                end

                px = px + scale
            end
        end
        py = py + scale
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(tile_batch)

    tile_batch:clear()

    love.graphics.setCanvas(old_canvas)
    love.graphics.setShader(old_shader)
    love.graphics.setColor(1, 1, 1, 1)
    return output_image
end

---------------------------------------------------------
-- A proper 'draw tiles of a segment of the map' routine
function G_stateGame:createEntireOverworldMapImage(cx, cy, output_image, scale)
    if G_EnableInstrumentation then
        G_stateGame.createEntireOverworldMapImage = prof.instrumentFunc("stateGame.createEntireOverworldMapImage")
    end

    local old_canvas = love.graphics.getCanvas()

    local tsm = self.tileScreenManager

    assert(self.overworldMapImageData, "Map Data is blank!")
    local world_image = self.overworldMapImageData

    local texture_atlas = self.tileScreenManager:getTextureAtlas()
    local tile_batch = love.graphics.newSpriteBatch(texture_atlas.texture)

    if self.massiveMapImage == nil then
        self.massiveMapImage = love.graphics.newCanvas(G_OverworldWidth * scale, G_OverworldHeight * scale) -- This will be 1024 by 1024
--        self.massiveMapImage = love.graphics.newCanvas(G_Globals.screenWidth, G_Globals.screenHeight) -- This will be 1024 by 1024
        self.massiveMapImage:setFilter("nearest", "nearest")
        love.graphics.setCanvas(self.massiveMapImage)
        love.graphics.clear()

        local mappings               = {}
        mappings["mountains"]        = { quad = tsm.tileQuads["tiny_mountain"],     microquad = tsm.tileQuads["micro_col_white"] }
        mappings["hills"]            = { quad = tsm.tileQuads["tiny_hills"],        microquad = tsm.tileQuads["micro_col_secondary"] }
        mappings["sea"]              = { quad = tsm.tileQuads["tiny_dark_sea"],     microquad = tsm.tileQuads["micro_col_sea"] }
        mappings["lava"]             = { quad = tsm.tileQuads["tiny_lava"],         microquad = tsm.tileQuads["micro_col_secondary"] }
        mappings["grass"]            = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
        mappings["deadEmbers"]       = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
        mappings["rockFloor"]        = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
        mappings["swamp"]            = { quad = tsm.tileQuads["tiny_mushrooms"],    microquad = tsm.tileQuads["micro_col_secondary"] }
        mappings["trees"]            = { quad = tsm.tileQuads["tiny_trees"],        microquad = tsm.tileQuads["micro_col_secondary"] }
        mappings["bushes"]           = { quad = tsm.tileQuads["tiny_bush"],         microquad = tsm.tileQuads["micro_col_tertiary"] }
        mappings["path"]             = { quad = tsm.tileQuads["tiny_path"],         microquad = tsm.tileQuads["micro_col_primary"] }
        mappings["bridge"]           = { quad = tsm.tileQuads["tiny_path"],         microquad = tsm.tileQuads["micro_col_primary"] }
        mappings["treesDead"]        = { quad = tsm.tileQuads["tiny_trees"],        microquad = tsm.tileQuads["micro_col_secondary"] }
        mappings["bushesDead"]       = { quad = tsm.tileQuads["tiny_bush"],         microquad = tsm.tileQuads["micro_col_tertiary"] }
        mappings["wildernessSign"]   = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
        mappings["armourStandEmpty"] = { quad = tsm.tileQuads["tiny_crucifix"],     microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker

        mappings["cave_entrance"] =    { quad = tsm.tileQuads["tiny_cave_entrance"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["necropolis"] =       { quad = tsm.tileQuads["tiny_necropolis"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["ferryBuilding"] =    { quad = tsm.tileQuads["tiny_building"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["singleHouse"] =      { quad = tsm.tileQuads["tiny_building"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["henge"] =            { quad = tsm.tileQuads["tiny_henge"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["town"] =             { quad = tsm.tileQuads["tiny_town"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["village"] =          { quad = tsm.tileQuads["tiny_village"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["ruin"] =             { quad = tsm.tileQuads["tiny_ruin"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["lesserRuin"] =       { quad = tsm.tileQuads["tiny_ruin"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["treeSingle"] =       { quad = tsm.tileQuads["tiny_tree_single"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["deadTreeSingle"] =   { quad = tsm.tileQuads["tiny_dead_tree_single"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["altar"] =            { quad = tsm.tileQuads["tiny_altar"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["staticFire"] =       { quad = tsm.tileQuads["tiny_fire"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["monolith1"] =        { quad = tsm.tileQuads["tiny_monolith"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["monolith2"] =        { quad = tsm.tileQuads["tiny_monolith"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["monolithBroken1"] =  { quad = tsm.tileQuads["tiny_monolith_broken"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["monolithBroken2"] =  { quad = tsm.tileQuads["tiny_monolith_broken"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["temple"] =           { quad = tsm.tileQuads["tiny_temple"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["tower"] =            { quad = tsm.tileQuads["tiny_tower"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["grassTorch"] =       { quad = tsm.tileQuads["tiny_grass_torch"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["witchHerbStone"] =   { quad = tsm.tileQuads["tiny_monolith"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["hiddenCamp"] =       { quad = tsm.tileQuads["tiny_question_mark"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["rocks"] =            { quad = tsm.tileQuads["tiny_rock"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["stairsDown"] =       { quad = tsm.tileQuads["tiny_stairs_down"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
        mappings["cliff"] =            { quad = tsm.tileQuads["tiny_cliff"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker


        local py = 0
        for y = 0, G_OverworldHeight - 1 do
            local px = 0
            for x = 0, G_OverworldWidth - 1 do
                local r, g, _, a = world_image:getPixel(x, y)
                local index      = tools.convertRGToTileIndex(r, g)
                local cell_data  = CCellData.getCellDataWithIndex(index)

                local microquad  = nil

                if a > 0 then
                    local tile = mappings[cell_data.root]
                    if tile then
                        microquad = tile.microquad
                    end
                end

                if microquad then
                    tile_batch:add(microquad, px, py, 0, 1, 1)
                end

                px = px + scale
            end
            py = py + scale
        end

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(tile_batch)
        tile_batch:clear()
    end

    if output_image == nil then
        output_image = love.graphics.newCanvas(G_Globals.screenWidth, G_Globals.screenHeight) -- This will be 1024 by 1024
        output_image:setFilter("nearest", "nearest")
    end

    local old_shader = love.graphics.getShader()
    love.graphics.setShader(G_ShaderRecolour)
    G_ShaderRecolour:send("darkCol", G_SecondaryColour)
    G_ShaderRecolour:send("lightCol", G_PrimaryColour)
    G_ShaderRecolour:send("darkestCol", G_TertiaryColour)

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setCanvas(output_image)
    love.graphics.clear()

    local x_offset = cx * scale
    local y_offset = cy * scale

    love.graphics.draw(self.massiveMapImage, G_Globals.halfScreenWidth - x_offset, G_Globals.halfScreenHeight - y_offset) -- And now draw a segment of the massive map

    love.graphics.setCanvas(old_canvas)
    love.graphics.setShader(old_shader)
    love.graphics.setColor(1, 1, 1, 1)
    return output_image
end
---------------------------------------------------------------------------
function G_stateGame:dumpMap()
    local scale = 16
    local old_canvas = love.graphics.getCanvas()
    local tsm = self.tileScreenManager

    local image_width = G_OverworldWidth * scale
    local image_height = G_OverworldHeight * scale

    local world_image   = self.overworldMapImageData
    local texture_atlas = self.tileScreenManager:getTextureAtlas()
    local tile_batch    = love.graphics.newSpriteBatch(texture_atlas.texture)
    local massive_image = love.graphics.newCanvas(image_width, image_height) -- This will be 1024 by 1024

    massive_image:setFilter("nearest", "nearest")
    love.graphics.setCanvas(massive_image)
    love.graphics.clear()

    local mappings               = {}
    mappings["mountains"]        = { quad = tsm.tileQuads["tiny_mountain"],     microquad = tsm.tileQuads["micro_col_white"] }
    mappings["hills"]            = { quad = tsm.tileQuads["tiny_hills"],        microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["sea"]              = { quad = tsm.tileQuads["tiny_dark_sea"],     microquad = tsm.tileQuads["micro_col_sea"] }
    mappings["lava"]             = { quad = tsm.tileQuads["tiny_lava"],         microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["grass"]            = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["deadEmbers"]       = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["rockFloor"]        = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["swamp"]            = { quad = tsm.tileQuads["tiny_mushrooms"],    microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["trees"]            = { quad = tsm.tileQuads["tiny_trees"],        microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["bushes"]           = { quad = tsm.tileQuads["tiny_bush"],         microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["path"]             = { quad = tsm.tileQuads["tiny_path"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["bridge"]           = { quad = tsm.tileQuads["tiny_path"],         microquad = tsm.tileQuads["micro_col_primary"] }
    mappings["treesDead"]        = { quad = tsm.tileQuads["tiny_trees"],        microquad = tsm.tileQuads["micro_col_secondary"] }
    mappings["bushesDead"]       = { quad = tsm.tileQuads["tiny_bush"],         microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["wildernessSign"]   = { quad = tsm.tileQuads["tiny_grass"],        microquad = tsm.tileQuads["micro_col_tertiary"] }
    mappings["armourStandEmpty"] = { quad = tsm.tileQuads["tiny_crucifix"],     microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker

    mappings["cave_entrance"] =    { quad = tsm.tileQuads["tiny_cave_entrance"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["necropolis"] =       { quad = tsm.tileQuads["tiny_necropolis"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["ferryBuilding"] =    { quad = tsm.tileQuads["tiny_building"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["singleHouse"] =      { quad = tsm.tileQuads["tiny_building"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["henge"] =            { quad = tsm.tileQuads["tiny_henge"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["town"] =             { quad = tsm.tileQuads["tiny_town"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["village"] =          { quad = tsm.tileQuads["tiny_village"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["ruin"] =             { quad = tsm.tileQuads["tiny_ruin"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["lesserRuin"] =       { quad = tsm.tileQuads["tiny_ruin"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["treeSingle"] =       { quad = tsm.tileQuads["tiny_tree_single"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["deadTreeSingle"] =   { quad = tsm.tileQuads["tiny_dead_tree_single"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["altar"] =            { quad = tsm.tileQuads["tiny_altar"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["staticFire"] =       { quad = tsm.tileQuads["tiny_fire"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolith1"] =        { quad = tsm.tileQuads["tiny_monolith"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolith2"] =        { quad = tsm.tileQuads["tiny_monolith"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolithBroken1"] =  { quad = tsm.tileQuads["tiny_monolith_broken"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["monolithBroken2"] =  { quad = tsm.tileQuads["tiny_monolith_broken"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["temple"] =           { quad = tsm.tileQuads["tiny_temple"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["tower"] =            { quad = tsm.tileQuads["tiny_tower"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["grassTorch"] =       { quad = tsm.tileQuads["tiny_grass_torch"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["witchHerbStone"] =   { quad = tsm.tileQuads["tiny_monolith"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["hiddenCamp"] =       { quad = tsm.tileQuads["tiny_question_mark"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["rocks"] =            { quad = tsm.tileQuads["tiny_rock"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["stairsDown"] =       { quad = tsm.tileQuads["tiny_stairs_down"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker
    mappings["cliff"] =            { quad = tsm.tileQuads["tiny_cliff"], microquad = tsm.tileQuads["micro_col_primary"] } -- Used as a giant crucifix marker

    local py = 0
    for y = 0, G_OverworldHeight - 1 do
        local px = 0
        for x = 0, G_OverworldWidth - 1 do
            local r, g, b, a = world_image:getPixel(x, y)
            local index      = tools.convertRGToTileIndex(r, g)
            local cell_data  = CCellData.getCellDataWithIndex(index)

            local tile = mappings[cell_data.root]
            if tile then
                tile_batch:add(tile.quad, px, py, 0, 2, 2)    -- For larger, legible, but dark tiles
            end

            px = px + scale
        end
        py = py + scale
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(tile_batch) -- Draw to the massive_image, with whatever colour scheme the art was drawn in
    tile_batch:clear()

    local output_canvas = love.graphics.newCanvas(image_width, image_height) -- This will be 1024 by 1024
    output_canvas:setFilter("nearest", "nearest")

    local old_shader = love.graphics.getShader()
    love.graphics.setShader(G_ShaderRecolour)
    G_ShaderRecolour:send("darkCol", G_SecondaryColour)
    G_ShaderRecolour:send("lightCol", G_PrimaryColour)
    G_ShaderRecolour:send("darkestCol", G_TertiaryColour)

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setCanvas(output_canvas)
    love.graphics.clear()

    love.graphics.draw(massive_image) -- And now draw the massive map wih the correct shader settings

    love.graphics.setCanvas(old_canvas)
    love.graphics.setShader(old_shader)
    love.graphics.setColor(1, 1, 1, 1)

    local image_data = output_canvas:newImageData()
    image_data:encode("png", "WholeMap.png")
end

----------------------------
function G_stateGame:drawMap()
    if playerStats.uniqueItemsCollected == nil then playerStats.uniqueItemsCollected = {} end
    local items_collected = {}
    for _, v in pairs(playerStats.uniqueItemsCollected) do
        items_collected[v.location] = v.ID
    end

    local frame = G_FixedFrame
    if G_Globals.photosensitivity then
        frame = math.floor(frame / 10)
    end
    local old_font = love.graphics.getFont()
--    love.graphics.setFont(G_Globals.beebTileFont)

    local x = 0
    local y = 0
    local x_slide_offset = G_Globals.screenWidth * (1 - self.mapFadeFraction)
    x = x + x_slide_offset

    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", x, y, G_Globals.screenWidth, G_Globals.screenHeight)
    love.graphics.setColor(1, 1, 1, 1)

    if not playerStats.newMapLocations then playerStats.newMapLocations = {} end
    --------- DRAW DUNGEON -----------
    if self.currentWorldData.dungeonType then
        self:drawDungeonMap(x, y)
    else
        --------- DRAW OVERWORLD MAP -----------
        local draw_map_icons = true
        local scale = G_Globals.zoomLevels[self.worldMapZoom]

        -- Where do we center this map?
        local player_x = playerStats.overworldPositionXY.x
        local player_y = playerStats.overworldPositionXY.y
        local center_x = player_x
        local center_y = player_y

        if self.mapCenterX == nil then self.mapCenterX = center_x end
        if self.mapCenterY == nil then self.mapCenterY = center_y end

        self.mapCenterX = math.lerp(center_x, self.mapCenterX, 0.75) -- Add a bit of smoothing
        self.mapCenterY = math.lerp(center_y, self.mapCenterY, 0.75) -- Add a bit of smoothing

        -- Get the midpoint of the map display's world position
        local mx = tools.toInteger(self.mapCenterX + self.mapCenterOffsetX)
        local my = tools.toInteger(self.mapCenterY + self.mapCenterOffsetY)

        ---------------------------------------
        -- Draw scale dots for reference
        local gap = 16
        local sc = scale

        local dot_steps = math.floor(G_Globals.screenWidth / (gap * sc))

        love.graphics.setColor(G_SecondaryColour)

        local scroll_x = (mx * sc) % (gap * sc)
        local scroll_y = (my * sc) % (gap * sc)
        local step = gap * sc

        for dot_y = 0, dot_steps do
            for dot_x = 0, dot_steps do
                love.graphics.rectangle("line", step + x - scroll_x + dot_x * step, step + y - scroll_y + dot_y * step, 1, 1)
            end
        end

        local locus_box_fragments_collected = {}
        local ruins = {"ruin1", "ruin2", "ruin4", "ruin5"}
        for _, v in ipairs(ruins) do
            local trig = self.triggerData:getFirstTriggerOnLevelWithActionNameAndData(v, "container", "locus_device_fragment")
            if trig == nil then
                locus_box_fragments_collected[v] = true
            end
        end
        ---------------------------------------
        love.graphics.setColor(1, 1, 1, 1)

        if G_DebugDrawWorldMap then
            if self.worldMapZoom == 1 then
                self.zoomedWorldMapImage = self:createEntireOverworldMapImage(mx, my, self.zoomedWorldMapImage, scale)
            else
                self.zoomedWorldMapImage = self:createZoomedOverworldMapImage(mx, my, self.zoomedWorldMapImage, scale)
            end

            local old_canvas = love.graphics.getCanvas()
            love.graphics.setCanvas(self.zoomedWorldMapImage)

            -- Draw directly onto this map onto this canvas
            -- Draw the player's position as a strobing square
            local col = G_Strobes[STROBE_RAINBOW_RAND]
            local strobe_frame = math.floor(frame / 8)
            local strobe = math.floor(strobe_frame) % #col

            local col2 = G_Strobes[STROBE_WHITE_BLUE_X]
            col2 = G_Strobes[STROBE_WHITE_BLUE_X][1 + math.floor(frame / 8) % #col2]

            love.graphics.setColor(colourList[strobe + 1])

            local pix_mid_x = G_Globals.halfScreenWidth - 1
            local pix_mid_y = G_Globals.halfScreenHeight - 1 -- - (scale / 2)

            -- Calculate player pixel x and y for the MAP
            local plx = pix_mid_x + (player_x - mx) * scale
            local ply = pix_mid_y + (player_y - my) * scale

            love.graphics.rectangle("fill", plx - 4, ply - 4, 8, 8)

            -- Draw strobing box
            do
                love.graphics.setColor(colourList[col[strobe + 1]])
                local sz = 20 - (frame % 20)
                local fx = plx - sz
                local fy = ply - sz
                love.graphics.rectangle("line", fx, fy, sz * 2, sz * 2)
            end

            -- Draw other icons
            if draw_map_icons then
                local henges_xy = {}

                for _, v in ipairs(self.triggerData.overworldEntryPoints) do
                    local world_data = nil
                    local name = v.data
                    if not name then name = v.action end

                    if playerStats.knownLocations[name] then
                        local icon = "micro_question_mark"
                        local is_henge = false

                        -- Update the icon for 'seen' locations
                        if name and playerStats.seenLocations[name] then
                            world_data = worldData.getWorldDataWithName(name)
                            if world_data then
                                icon = world_data.icon
                                is_henge = world_data.isHenge
                            end
                        end

                        local ic_x = pix_mid_x + (v.x - mx) * scale
                        local ic_y = pix_mid_y + (v.y - my) * scale

                        if scale == 16 then -- Kludge!
                            ic_y = ic_y + 2
                        end

                        if is_henge and world_data then
                            henges_xy[world_data.name] = { x = ic_x, y = ic_y }
                        end

                        if icon then
                            self.tileScreenManager:directDrawXYIndex(icon, ic_x - 3, ic_y - 3, WHITE, 0, 2, 2, 2, 2)
                        end

                        local do_draw = (self.worldMapZoom == #G_Globals.zoomLevels)
                        do_draw = do_draw or (world_data ~= nil and world_data.keyLocation ~= nil)

                        local w = 200
                        love.graphics.setColor(colourList[WHITE])
                        local fx = math.floor(ic_x - w / 2)
                        local fy = math.floor(ic_y + 9)
                        local align = "center"

                        if do_draw then
                            -- Draw the text next to the thing
                            local text = nil
                            if world_data and world_data.displayName and icon ~= "micro_question_mark" then
                                text = tools.splitString(world_data.displayName, ":")[1] or ""
                            end

                            if text then
                                tools.drawFormattedOutlinedText(text, fx, fy, w, align)
                                fy = fy + 12
                            end
                        end

                        -- Mark the new locations
                        love.graphics.setColor(colourList[col[strobe + 1]])
                        local index = self:getIndexCodeFromWorldXY(v.x, v.y)

                        local show_tick = false
                        if playerStats.newMapLocations[name] then
                            love.graphics.printf("NEW!", fx, fy+8, w, "center")
                        -- COLLECTED A DUNGEON'S MAIN TREASURE
                        elseif world_data and (world_data.dungeonType or world_data.leadsTo) then
                            local run_to_check = world_data.leadsTo or name

                            if run_to_check then
                                local root = G_getDungeonRootNameFromFilename(run_to_check)
                                if root and self:getSuccessfulRunCountForDungeonWithRootName(root) > 0 then
                                    show_tick = true
                                end
                            end
                        -- COLLECTED A CRITICAL ITEM (LIKE A LEGENDARY WEAPON)
                        elseif world_data and world_data.resetIfFlagNotSet and self.speechArea.properties[world_data.resetIfFlagNotSet] then
                            show_tick = true
                        -- COLLECTED A LOCUS BOX PART
                        elseif world_data and world_data.isLocusDeviceFragment and locus_box_fragments_collected[world_data.name] then
                            show_tick = true
                        -- COLLECTED A HERB
                        elseif world_data and world_data.isWitchesHerb and playerStats.witchesHerbPositionsCollected and playerStats.witchesHerbPositionsCollected[index] then
                            show_tick = true
                        -- COLLECTED A HEART
                        elseif world_data and world_data.isTemple and items_collected[world_data.name]  then
                            show_tick = true
                        -- COLLECTED A TEAR FROM A TEAR GUARDIAN
                        elseif world_data and world_data.isTear then
                            local index = self:getIndexCodeFromWorldXY(v.x, v.y)
                            if playerStats.tearGuardianPositionsDefeated[index] then
                                show_tick = true
                            end
                        elseif world_data and world_data.dummy then
                            if world_data.prizesFlaggingSuccessfulRun then
                                for _, prize in ipairs(world_data.prizesFlaggingSuccessfulRun) do
                                    if self.speechArea.properties[prize] then
                                        show_tick = true
                                        break
                                    end
                                end
                            end
                        end

                        if show_tick then
                            self.tileScreenManager:directDrawXYIndex("tiny_tick", ic_x + 10, ic_y - 9, col[strobe + 1], 0, 2, 2)
                        end
                    end
                end

                -- Go through all ruin types and add ticks for those, too.
                for k, _ in pairs(playerStats.artifactChestPositionsState) do
                    local xy = tools.splitString(k, ":")
                    local rx = tonumber(xy[1])
                    local ry = tonumber(xy[2])
                    local ic_x = pix_mid_x + (rx - mx) * scale
                    local ic_y = pix_mid_y + (ry - my) * scale
                    self.tileScreenManager:directDrawXYIndex("tiny_tick", ic_x + 10, ic_y - 9, col[strobe + 1], 0, 2, 2)
                end

                -- Draw henge links as dotted lines
                local r = 10
                love.graphics.setColor(G_PrimaryColour)
                local frac = (frame % 20) / 20
                for k, v in pairs(henges_xy) do
                    for dir = 1, 4 do
                        local next_henge = henges.getNextTeleportNameFromCurrentTeleportAndDirection(k, dir)
                        if next_henge then
                            local w = henges_xy[next_henge]
                            if w then
                                local steps = 10
                                local vec = CVector(w.x - v.x, w.y - v.y)
                                vec = vec:clamp(r)
                                local esx = v.x + vec.x
                                local esy = v.y + vec.y

                                local dx = w.x - esx
                                local dy = w.y - esy
                                local step_x = dx / steps
                                local step_y = dy / steps

                                for i = 1, steps do
                                    local end_x = v.x + step_x * (i - 1) + (frac * step_x)
                                    local end_y = v.y + step_y * (i - 1) + (frac * step_y)
                                    love.graphics.rectangle("fill", end_x - 1, end_y - 1, 3, 3)
                                end
                            end
                        end
                    end
                end

                -- Draw ship
                do
                    love.graphics.setColor(colourList[col[strobe + 1]])
                    if playerStats.lastShipPositions then
                        for _, v in ipairs(playerStats.lastShipPositions) do
                            if v.x and v.y then
                                -- Calculate player pixel x and y for the MAP
                                local nplx = pix_mid_x + (v.x - mx) * scale
                                local nply = pix_mid_y + (v.y - my) * scale
                                self.tileScreenManager:directDrawXYIndex("tiny_ship", nplx - 4, nply - 4, col2, 0, 2, 2, 2, 2)

                                if self.worldMapZoom == #G_Globals.zoomLevels then
                                    tools.drawFormattedOutlinedText("ship", nplx - 20, nply - 20, 40, "center")
                                end
                            end
                        end
                    end
                end

                if not (G_Keyboard.getKeyPressTime("space") > 0 or G_MouseHandler.getPress(1)) then
                    if playerStats.mapAnnotations then
                        for _, v in pairs(playerStats.mapAnnotations) do
                            local nplx = pix_mid_x + (v.x - mx) * scale
                            local nply = pix_mid_y + (v.y - my) * scale
                            if v.type == 1 then
                                self.tileScreenManager:directDrawXYIndex("tiny_cursor", nplx - 2, nply - 2, col2, 0, 2, 2, 3, 3)
                            else
                                self.tileScreenManager:directDrawXYIndex("tiny_cross", nplx - 2, nply - 2, col2, 0, 2, 2, 3, 3)
                            end
                        end
                    end
                end
            end

            -- Draw dotted line to center point
            local r = 10
            local sx = G_Globals.halfScreenWidth
            local sy = G_Globals.halfScreenHeight
            local ex = plx + 1 -- Offset so we get a perfectly straight line when in line with the cursor
            local ey = ply + 1

            local vec = CVector(ex - sx, ey - sy)
            vec = vec:clamp(r)
            local esx = sx + vec.x
            local esy = sy + vec.y

            local dx = ex - esx
            local dy = ey - esy
            local steps = 20
            local step_x = dx / steps
            local step_y = dy / steps
            love.graphics.setColor(colourList[col[strobe + 1]])

            local frac = (frame % 20) / 20

            if self.mapCenterOffsetX ~= 0 or self.mapCenterOffsetY ~= 0 then
                for i = 1, steps do
                    local end_x = esx + step_x * (i - 1) + (frac * step_x)
                    local end_y = esy + step_y * (i - 1) + (frac * step_y)
                    love.graphics.rectangle("fill", end_x - 1, end_y - 1, 3, 3)
                end
            end

            -- Draw the endpoint circle
            love.graphics.circle("line", sx, sy, r)

            --- Draw this canvas
            love.graphics.setCanvas(old_canvas)
            love.graphics.setColor(colourList[WHITE])
            love.graphics.draw(self.zoomedWorldMapImage, x_slide_offset + 0, 0)
        end
    end

    -- Draw frame and text
    love.graphics.setColor(G_TertiaryColour)
    love.graphics.rectangle("fill", x, y,                               G_Globals.screenWidth, G_CategoryDisplayBarHeight)
    love.graphics.rectangle("fill", x, y + G_WorldDisplayHeight - G_CategoryDisplayBarHeight,   G_Globals.screenWidth, G_CategoryDisplayBarHeight)

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(old_font)
    if self.currentWorldData.dungeonType then
        love.graphics.printf(self.currentWorldData.displayName, x, y + 2, G_Globals.screenWidth, "center")
    else
        love.graphics.printf("The Land of Caldera", x, y + 2, G_Globals.screenWidth, "center")
    end

    local zoom_button_width = 100
    local half_zoom_button_width = zoom_button_width / 2
    local zoom_button_height = 22

    local cursor = "Cursors/" ..  G_JoystickToGlyph("LMB") .. " Click/" ..  G_JoystickToGlyph("LMB") .. " Drag"
    local z = "Z/Mouse Wheel"
    local tab = "Tab"
    local escape = "Escape/" .. G_JoystickToGlyph("RMB")

    if G_JoystickOn then
        cursor = G_JoystickToGlyph("Stick")
        z = G_JoystickToGlyph("Zoom")
        tab = G_JoystickToGlyph("Tab")
        escape = G_JoystickToGlyph("Escape")
    end

    love.graphics.setColor(G_PrimaryColour)
    if not self.currentWorldData.dungeonType then
        if G_MouseHandler.hasLabel("Map") then
            G_MouseHandler.addRegionWithLabelSubLabelAndRect("Map", "zoom", {x1 = 0 + G_Globals.halfScreenWidth - half_zoom_button_width, y1 = y + 30,  x2 = 0 + G_Globals.halfScreenWidth + half_zoom_button_width, y2 = y + 30 + zoom_button_height})
        end

        love.graphics.setColor(0,0,0,0.5)
        love.graphics.rectangle("fill", x + G_Globals.halfScreenWidth - half_zoom_button_width, y + 30, zoom_button_width, zoom_button_height, 5, 5)
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.rectangle("line", x + G_Globals.halfScreenWidth - half_zoom_button_width, y + 30, zoom_button_width, zoom_button_height, 5, 5)
        love.graphics.setColor(1,1,1,1)
        love.graphics.printf("Zoom x" .. self.worldMapZoom, x, y + 28, G_Globals.screenWidth, "center")
        love.graphics.printf(cursor .. " = Move, " .. z .. " = Zoom, " .. tab .. " = Add/Remove Icon, " .. escape .. " = Close", x, y + G_WorldDisplayHeight - 26, G_Globals.screenWidth, "center")
    else
        if G_MouseHandler.hasLabel("Map") then
            G_MouseHandler.addRegionWithLabelSubLabelAndRect("Map", "zoom", {x1 = 0 + G_Globals.halfScreenWidth - half_zoom_button_width, y1 = y + 30,  x2 = 0 + G_Globals.halfScreenWidth + half_zoom_button_width, y2 = y + 30 + zoom_button_height})
        end

        love.graphics.setColor(0,0,0,0.5)
        love.graphics.rectangle("fill", x + G_Globals.halfScreenWidth - half_zoom_button_width, y + 30, zoom_button_width, zoom_button_height, 5, 5)
        love.graphics.setColor(G_SecondaryColour)
        love.graphics.rectangle("line", x + G_Globals.halfScreenWidth - half_zoom_button_width, y + 30, zoom_button_width, zoom_button_height, 5, 5)
        love.graphics.setColor(1,1,1,1)
        love.graphics.printf("Zoom x" .. self.worldMapZoom, x, y + 28, G_Globals.screenWidth, "center")

        if self.worldMapZoom == 2 then
            love.graphics.printf(cursor .. " = Move, " .. z .. " = Zoom, " .. escape .. " = Close", x, y + G_WorldDisplayHeight - 26, G_Globals.screenWidth, "center")
        else
            love.graphics.printf(z .. " = Zoom, " .. escape .. " = Close Map", x, y + G_WorldDisplayHeight - 26, G_Globals.screenWidth, "center")
        end
    end

    G_drawExitButtonOnPanel("Map")

    love.graphics.setColor(G_SecondaryColour)
    love.graphics.rectangle("line", x+1, y+1, G_Globals.screenWidth-2, G_Globals.screenHeight-2)


--    print("MAP CENTER X: " .. self.mapCenterX +  self.mapCenterOffsetX .. ", " .. self.mapCenterY + self.mapCenterOffsetY)
end

---------------------------------------
function G_stateGame:drawDungeonMap(x, y)
    local zoom = self.worldMapZoom
    local player = self.actorManager.player
    local px, py = self.map:convertWorldXYToMapXYZeroIndexed(player.position.x, player.position.y)
    local world_data = self.currentWorldData
    local scale = 8

    local cx = x + G_Globals.halfScreenWidth - ((scale / 2) * zoom)
    local cy = y + G_Globals.halfScreenHeight - ((scale / 2) * zoom)

    self.map:rememberLitVisibleCells(px, py)
    if self.dungeonMapImage == nil then
        self.dungeonMapImage = self:createDungeonMapImage(self.dungeonMapImage, scale)
    end

    self.idealMapCenterOffsetX = math.clamp(self.idealMapCenterOffsetX, -60 / zoom, 60 / zoom)
    self.idealMapCenterOffsetY = math.clamp(self.idealMapCenterOffsetY, -60 / zoom, 60 / zoom)

    local offset_x = self.idealMapCenterOffsetX
    local offset_y = self.idealMapCenterOffsetY

    local zoom_to_scale = {0, 1}

    offset_x = offset_x * zoom_to_scale[zoom]
    offset_y = offset_y * zoom_to_scale[zoom]

    local camera_x = (px - world_data.minX) + offset_x
    local camera_y = (py - world_data.minY) + offset_y

    if zoom == 1 then
        local dx, dy = self.dungeonMapImage:getDimensions()
        local ddx = (dx / 2)
        local ddy = (dy / 2)

        camera_x = ddx / scale
        camera_y = ddy / scale
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.dungeonMapImage, cx, cy, 0, zoom, zoom, camera_x * scale, camera_y * scale)

    local frame = G_FixedFrame
    if G_Globals.photosensitivity then
        frame = math.floor(frame / 10)
    end

    -- Draw the player's position as a strobing square
    local strobe = frame % #colourList
    love.graphics.setColor(colourList[strobe + 1])

    local cursor_x = (px - camera_x - self.currentWorldData.minX) * scale * zoom
    local cursor_y = (py - camera_y - self.currentWorldData.minY) * scale * zoom

    love.graphics.rectangle("fill", cx + cursor_x, cy + cursor_y, scale * zoom, scale * zoom)

--    love.graphics.rectangle("fill", px + cx - ddx, py + cy - ddy, scale * zoom, scale * zoom)

    local old_shader = love.graphics.getShader()

    love.graphics.setShader(G_ShaderRecolour)
    G_ShaderRecolour:send("darkCol", G_SecondaryColour)
    G_ShaderRecolour:send("lightCol", G_PrimaryColour)
    G_ShaderRecolour:send("darkestCol", G_TertiaryColour)

    -- Draw the key for the map
    local key_x = x + 8
    local key_y = G_WorldDisplayHeight - 220
    local text_x_offset = 16
    local text_y_offset = -8
    local step_y = 20

    self.tileScreenManager:directDrawXYIndex("tiny_wall", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("wall", key_x + text_x_offset, key_y + text_y_offset);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_floor", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("floor", key_x + text_x_offset, key_y + text_y_offset);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_up", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("stair up", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_down", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("stair down", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_door", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("door", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_door_locked", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("locked door", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_obstacle", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("obstacle", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_exclamation", key_x, key_y, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("point of interest", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_cross", key_x, key_y-1, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("chest", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y
    self.tileScreenManager:directDrawXYIndex("tiny_warp", key_x, key_y-1, WHITE, 0, 2, 2, 2, 2);
    tools.drawOutlinedText("warp", key_x + text_x_offset, key_y + text_y_offset-2);
    key_y = key_y + step_y

    love.graphics.setShader(old_shader)
end
------------------------------------------------------------
local gTimeOfTileNameShowing = 0
local gLastTileLocationShown = nil
function G_stateGame:drawTileNameUnderXY(sx, sy, x, y)
    local r,g,b,a = love.graphics.getColor()

    if self.map:getIsVisibleAndLitXYZeroIndexed(x, y) then
        if self:isWorldOutside() or not self:isXYInFleeZone(x, y) then
            local root = self.map:getRootAtMapXYZeroIndexed(x, y)

            local old_tile_xy = gLastTileLocationShown
            gLastTileLocationShown = x .. ":" .. y

            if gLastTileLocationShown ~= old_tile_xy then
                gTimeOfTileNameShowing = 1
            end

            local col = {1,1,1,1}
            if G_getPhotosensitivity() then
                col = G_PrimaryColour
            else
                if gTimeOfTileNameShowing < 0.5 then
                    col = G_TertiaryColour
                elseif gTimeOfTileNameShowing < 0.75 then
                    col = G_SecondaryColour
                end
            end

            local name = CCellData.rootToText[root]
            if name then
                local width = G_Globals.mainFont:getWidth(name)
                tools.drawOutlinedText(name, sx - width/2, sy + 24, col)
            end
            love.graphics.setColor(r,g,b,a)
        end
    end

    if gTimeOfTileNameShowing > 0 then
        gTimeOfTileNameShowing = gTimeOfTileNameShowing - 0.04
    end
end

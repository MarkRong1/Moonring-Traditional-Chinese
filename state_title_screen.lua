local colourList      = require "colour_list"
local GameState       = require "library.gamestate"
local worldData       = require "world_data"


local CConfirmBox     = require "confirm_box"
local CTextInputBox   = require "text_input_box"
local CMultiChoiceBox = require "multi_choice_box"
local CAlertBox       = require "alert_box"

local texturePacker   = require "texture_packer"
local colourConvert   = require "colour_convert"
local CFrontEndCloud  = require "front_end_cloud"

local serialize       = require "library.ser"

require "state_game"
require "library.vector"
local fs = require "fs"
local csv             = require "library.csv"

----------------------------
-- The core functions
----------------------------
G_stateTitleScreen = {}

-- Stops options from being written to disk when they change.
-- This is needed on Switch, as the initial setup of the menu causes ~10 consecutive disk writes.
-- So this is turned on around the option menu initialisation.
local preventOptionsSave = false

----------------------------
function G_stateTitleScreen:getName()
  return self.name
end
----------------------------
function G_stateTitleScreen:enter(from_state, kill_saves)
  -- Test the save directory setup
  local save_directory = love.filesystem.getSaveDirectory()
  LogInfo("Save directory: %s", save_directory)
  local success, message = love.filesystem.write("filetest.txt", "This is a file test")
  if not success then
    error("Oh dear. Moonring cannot write to the directory: " .. save_directory)
  end
  -----------------------------

  -- While setting up the options screen, don't let the initial value changes cause a disk write.
  preventOptionsSave = false

  -- Legacy fixup
  G_deleteDirectoryContents(OLD_WORKING_PATH)
  fs.remove(OLD_WORKING_PATH)

  G_MouseHandler.killAllRegions()
  self.name = "TitleScreen"
  self.lastBossLevelChosen = nil
  self.playKeyLog = false
  self.recordKeyLog = false
  self.time = 0

  local default_show_keyboard = false
  if G_PlatformType == PLATFORM_TYPE.steamdeck or G_PlatformType == PLATFORM_TYPE.switch then
    default_show_keyboard = true
  end

  local sg = nil
  local t, err = love.filesystem.load(G_OptionsFilename)
  if t == nil then
    sg = self:createOptions()
  else
    sg = t()

    if sg.fullscreen then  sg.isFullscreen = sg.fullscreen; sg.fullscreen = nil end -- Legacy fixup
    if sg.isFullscreen == nil then sg.isFullscreen = false end
    if sg.crtEmulation == nil then sg.crtEmulation = true end
    if sg.tutorialsOn == nil then sg.tutorialsOn = true end
    if sg.invertScroll == nil then sg.invertScroll = false end
    if sg.alwaysShowKeyboard == nil then sg.alwaysShowKeyboard = default_show_keyboard end
    if sg.photosensitivity == nil then sg.photosensitivity = false end
    if sg.doNotFadeShortcuts == nil then sg.doNotFadeShortcuts = false end
    if sg.isLeftHandUIOpen == nil then sg.isLeftHandUIOpen = false end
    if sg.noEdgeIcons == nil then sg.noEdgeIcons = false end
  end

  G_Options = sg -- Create a global for Options we'll use for the rest of the game

  if G_Options.dungeonGenerationCount == nil then G_Options.dungeonGenerationCount = {} end

  preventOptionsSave = true

  self:setMusicVolume(sg.musicVolume)
  self:setSoundVolume(sg.soundVolume)
  self:setInvertScroll(sg.invertScroll)
  self:setAlwaysShowKeyboard(sg.alwaysShowKeyboard)
  self:setPhotosensitivity(sg.photosensitivity)
  self:setDoNotFadeShortcuts(sg.doNotFadeShortcuts)
  self:setIsLeftHandUIOpen(sg.isLeftHandUIOpen)
  self:setNoEdgeIcons(sg.noEdgeIcons)

  preventOptionsSave = false

  G_setCRTEmulation(sg.crtEmulation)
  G_setFullscreen(sg.isFullscreen)
  G_Options.tutorialsOn = sg.tutorialsOn

  if G_ShaderRecolourTitleScreen == nil then
    G_ShaderRecolourTitleScreen = love.graphics.newShader("shaders/recolour_title_screen.fs")
  end

  -- Load globals from the CSV file
  local globals = csv.loadAndParse("data/Globals.csv") or {}
  for k, v in pairs(globals) do
    G_Globals[k] = v.Value
  end
  self.saveGameExists = false
  self.doStartGame      = false
  self.edit           = false
  self.showCredits    = false
  self.lastPlayerName = nil
  self.doDungeonTest = false
  self.doBossTest = false
  self.backgroundCloud = CFrontEndCloud(4, 927, 22, 120)
  self.miniCloud1 = CFrontEndCloud(2, 78, 10, 10, 0.5, true) -- true = taper the top a bit
  self.miniCloud2 = CFrontEndCloud(2, 78, 10, 10, 0.5, true)
  self.miniCloud3 = CFrontEndCloud(2, 78, 10, 10, 0.5, true)

  self.titleScreenImage = love.graphics.newImage("assets/title_screen.png")
  self.gameNameSprite = love.graphics.newImage("assets/moonring_title.png")
  self.castle = love.graphics.newImage("assets/title_screen_castle.png")

  self.confirmBox       = CConfirmBox()
  self.multiChoiceBox   = CMultiChoiceBox()
  self.textInputBox     = CTextInputBox()
  self:updateSaveExistsFlag()
  self.musicSource = nil
  self.blockTextInput = false

  self.bottomText = love.graphics.newText(G_Globals.mainFont)

  self:playMusicIfPossible()
  self.alertBox       = CAlertBox()

  local r, g = tools.convertTileIndexToRG(9)
  local index = tools.convertRGToTileIndex(r, g)

--  if love.filesystem.getInfo("tile_atlas.png" ) == nil or gGlobals.forceRemakeTextureAtlas then
--    texturePacker.run()
--    gGlobals.forceRemakeTextureAtlas = false
--  end

  if G_INCOMPATIBLE_SAVE then
    local dev_message = love.filesystem.read("build_number.txt")
    if dev_message then
      local dev_message_number = tools.splitString(dev_message, "\n")
      if #dev_message_number > 0 then
        local num1 =  tools.splitString(dev_message_number[1], ".")
        local num2 =  tools.splitString(BUILD, ".")

        if num1 and num2 and #num1 >= 3 and #num2 >= 3 and tonumber(num1[3]) == tonumber(num2[3]) then
          local str = ""
          for i = 2, #dev_message_number do
            str = str .. dev_message_number[i] .. "\n"
          end
          self:openAlertBox(str, nil, nil, 880, "left")
        end
      end
    end
  end

  G_Console.addCommand("record", G_stateTitleScreen, self, "Record inputs")
  G_Console.addCommand("stop", G_stateTitleScreen, self,   "Stop recording inputs")
  G_Console.addCommand("dev", G_stateTitleScreen, self, "Allow dev tools")
  G_Console.addCommand("wizardmode", G_stateTitleScreen, self, "Allow more dev tools")

--  gConsole.addCommand("play",   stateTitleScreen, self, "Play back inputs")

  if G_RecordKeyLog  then
    self:console_record()
  end
  G_Console.addAlias("wm", "wizardmode")

  -- Do this here, once, or else the initial draw frame of the clouds shows nothing
  self.backgroundCloud:update(FIXED_UPDATE_TIME)
  self.miniCloud1:update(FIXED_UPDATE_TIME)
  self.miniCloud2:update(FIXED_UPDATE_TIME)
  self.miniCloud3:update(FIXED_UPDATE_TIME)
end

--------------------------------------------------------
function G_stateTitleScreen:openAlertBox(text, close_function, close_object, width, alignment, font)
  self.alertBox:setActive(text, close_function, close_object, width, alignment, font)
end

--------------------------------------------------------
function G_stateTitleScreen:processKeyPresses()
  if G_Keyboard.isKeyPressed("f11") or ((G_Keyboard.isKeyPressed("return") or G_Keyboard.isKeyPressed("kpenter")) and (G_Keyboard.isKeyPressed(("lalt") or G_Keyboard.isKeyPressed("ralt")))) then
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

  if self.textInputBox.isOpen then self.textInputBox:processKeyPresses() return end
  if self.confirmBox.isOpen then self.confirmBox:processKeyPresses() return end
  if self.multiChoiceBox.isOpen then self.multiChoiceBox:processKeyPresses() return end

  if self.showCredits then
    if G_Input.isPressed(IM_INPUT.cancel) or G_MouseHandler.getClick(1) then self.showCredits = false end
    return
  end

  if self.alertBox.isOpen then  self.alertBox:processKeyPresses()       return end

--  if love.keyboard.isDown("lalt") or love.keyboard.isDown("ralt") or love.keyboard.isDown("lctrl") or love.keyboard.isDown("rctrl") then return end
--  if musicDownloader.getIsDownloading() then return end

  G_ShowTestDungeon = false -- Stop showing test dungeon

  if not G_DoNotAllowDevMode then
    if G_Keyboard.isKeyPressed("m") then
      G_DebugMouse = not G_DebugMouse
      return true
    end
  end

  if G_Keyboard.isKeyPressed("d") and not G_DoNotAllowDevMode then -- Don't show this to non-developers!
--    local list = {"Run 1000 Dungeons", "Editor", "Build Textures", "Recolour Art", "New Boss Test", "New Dungeon Test", "Play KeyLog"}
    local list = {"Editor", "Build Textures", "Recolour Art", "New Boss Test", "New Dungeon Test", "Play KeyLog"}
    self.multiChoiceBox:setActive(nil, "Developer Menu", list, self.developerMenuOptionChosen, self, true, "no_data")
    return
  end

  if self.multiChoiceBox:canBeOpened() then
    if G_MouseHandler.getClick(1) or G_Input.isPressed(IM_INPUT.confirm) or G_Input.isPressed(IM_INPUT.space) then
     self:openOptionsScreen()
     G_MouseHandler.eatClick(1)
    end
  end
end

----------------------------
local acc = 0
function G_stateTitleScreen:update(dt)
  acc = acc + dt
  if acc >= FIXED_UPDATE_TIME then
    acc = acc - FIXED_UPDATE_TIME

    self.backgroundCloud:update(FIXED_UPDATE_TIME)
    self.miniCloud1:update(FIXED_UPDATE_TIME)
    self.miniCloud2:update(FIXED_UPDATE_TIME)
    self.miniCloud3:update(FIXED_UPDATE_TIME)

    G_Keyboard.fixedUpdate()
    G_Input.fixedUpdate()
    G_VirtualKeyboard.fixedUpdate()

    if G_Keyboard.isKeyPressed(G_Globals.keyConsole1) or G_Keyboard.isKeyPressed(G_Globals.keyConsole2) or G_Keyboard.isKeyPressed(G_Globals.keyConsole3) then
      G_Console.turnOn()
    end

    local command = G_Console.fixedUpdate()
    if command ~= nil then
      return
    end

    if not G_Console.isOn then
      self:processKeyPresses()
    end
  end

  self.time = self.time + dt

  local gt = self.time / 60
  gt = gt + 0.8
  local r,g,b = 0, 0, 0
  gt = gt % 1

  r,g,b = tools.HSL(gt, 0.6, 0.5)
  G_PrimaryColour = {r,g,b, 1}

  gt = (gt + 0.3) % 1
  r,g,b = tools.HSL(gt, 0.5, 0.5)
  G_SecondaryColour = {r,g,b, 1}

  gt = (gt + 0.6) % 1
  r,g,b = tools.HSL(gt, 0.5, 0.4)
  G_TertiaryColour = {r, g, b, 1}

  local _ = love.graphics.getShader()
  love.graphics.setShader(G_ShaderRecolourTitleScreen)
  G_ShaderRecolourTitleScreen:send("lightCol",    G_PrimaryColour)
  G_ShaderRecolourTitleScreen:send("darkCol",     G_SecondaryColour)
  G_ShaderRecolourTitleScreen:send("darkestCol",  G_TertiaryColour)

  self.confirmBox:update(dt)
  self.multiChoiceBox:update(dt)
  self.textInputBox:update(dt)
  self.alertBox:update(dt)

  if self.doStartGame and G_getGlobalFadeType() == "from_black" and G_getGlobalFadeScreenName() == "TitleScreen" then
    self.doStartGame = false
    if self.musicSource ~= nil then self.musicSource:stop() end
    LogInfo("++++++++++++++ Starting new game ++++++++++++++++")

--    love.filesystem.write("game_started.sav", "")

    G_MusicHandler.stop() -- Probably a more elegant way to handle this...
    local test_type = nil
    if self.doDungeonTest then test_type = "dungeon" end
    if self.doBossTest    then test_type = self.lastBossLevelChosen end

    if self.playKeyLog then
      self.recordKeyLog = false
      self.playKeyLog = false
      G_Keyboard.prepareToPlay()
    end

    if self.recordKeyLog then
      G_Keyboard.record()
      self.recordKeyLog = false
      self.playKeyLog = false
    end
    VirtualKeyboard.close()
    GameState.switch(G_stateGame, self.lastPlayerName, test_type, self.permadeath)
  end

  if self.edit then
    self.edit = false
    if self.musicSource ~= nil then self.musicSource:stop() end
    GameState.switch(stateEditor)
  end

  --musicDownloader.update()
end
----------------------------
function G_stateTitleScreen:getAllBossLevelNames()
  local list = {}
  for _, v in ipairs(worldData.data) do
    if v.isTest then
      list[#list+1] = v.name
    end
  end
  return list
end

----------------------------
function G_stateTitleScreen:draw()
  local offset = 50
  local old_line_width = love.graphics.getLineWidth()

  love.graphics.clear(0,0,0, 1)
  local dx, dy = self.titleScreenImage:getDimensions()

  local x = G_Globals.pixelWidth / 2
  local y = G_Globals.pixelHeight / 2
  local k2 = 0
  if G_BigScreen then
    k2 = math.floor(G_ScreenWidthExpansionKludge / 2) -- Another kludge
  end

  local scale = 0.547 -- Keep a constant scale for the background image, otherwise we can't place it accurately

  -- The background cloud underneath the text
  love.graphics.setColor(G_TertiaryColour)
  self.backgroundCloud:draw(k2 + 521 + offset, 330, 3)

  -- Cover up some bits of the cloud where other bits of the background will overlap
  love.graphics.setColor(0,0,0,1)
  love.graphics.rectangle("fill", k2 + 604 + offset, 400, 91, 14) -- Gap under Moonring-R
  love.graphics.rectangle("fill", k2 + 530 + offset, 390, 24, 20) -- Gap under central pine
  love.graphics.rectangle("fill", k2 + 800 + offset, 390, 24, 20) -- Rightmost tree
  love.graphics.rectangle("fill", k2 + 610 + offset, 250, 24, 20) -- Top vertical lines
  love.graphics.rectangle("fill", k2 + 292 + offset, 390, 24, 20) -- Leftmost black line

  love.graphics.setColor(1,1,1,1)
  love.graphics.draw(self.titleScreenImage, k2, -32, 0, scale, scale)--dx/2, dy/2)

  love.graphics.setColor(1,1,1,1)
  love.graphics.draw(self.castle, k2 + 237, 395)

  love.graphics.setColor(G_PrimaryColour)
  self.miniCloud2:draw(k2 + 590 + offset, 220, 1, true) -- Right side

  love.graphics.setColor(G_TertiaryColour)
  self.miniCloud3:draw(k2 + 175 + offset, 470, 1, true) -- Castle

  love.graphics.setColor(1,1,1,1)

  love.graphics.draw(self.gameNameSprite, k2 + 316 + offset, 290)

  -- Draw the two moon circles
  love.graphics.setColor(G_SecondaryColour)
  love.graphics.setLineWidth(1.5)
  love.graphics.circle("line", k2 + 346 + offset/2, 155 + 10, 45)
  love.graphics.setLineWidth(2)
  love.graphics.setColor(G_PrimaryColour)
  love.graphics.circle("line", k2 + 336 + offset/2, 155, 45)
  love.graphics.setLineWidth(old_line_width)

  love.graphics.setColor(G_SecondaryColour)
  self.miniCloud1:draw(k2 + 268 + offset, 154, 1, true) -- Moon

  -- Print the Press Any Key text
  love.graphics.setColor(G_TertiaryColour)
  y = math.floor(G_Globals.pixelHeight * 7/8)

  local str = G_getEnterGlyphString()
  self.bottomText:set({str, G_PrimaryColour, " 開始"})

  local w = self.bottomText:getWidth()
  local ty = y + 14
  local pad = 400
  local gap = 5
  love.graphics.line(pad, ty, G_Globals.pixelWidth/2 - w/2 - (gap*2), ty)
  love.graphics.line(G_Globals.pixelWidth/2 + w/2 + gap + 2, ty, G_Globals.pixelWidth - pad, ty)
  love.graphics.setColor({1,1,1,1})
  love.graphics.draw(self.bottomText, x - w/2, y)

  if G_isDXVersion then
    love.graphics.draw(G_TitleScreenEgg, 936, 468)
    
    love.graphics.setColor({0,0,0,1})
    love.graphics.rectangle("fill", 816, 393, 30, 30)
    love.graphics.setColor({1,1,1,1})
    love.graphics.draw(G_TitleScreenEggText, 818, 393)
  end

  -- Note: VERSION is really 'BUILD' in the third digit
  local VERSION = "1.0.11"
  local build_number = 0
  local s = tools.splitString(BUILD, ".")
  if s and s[3] then build_number = s[3] end

  love.graphics.setColor(G_TertiaryColour)
  if G_isDXVersion then
    love.graphics.printf("DX V" .. VERSION .. " Build: " .. build_number, 0, 0, G_Globals.screenWidth, "center")
  else
    love.graphics.printf("V" .. VERSION .. " Build: " .. build_number, 0, 0, G_Globals.screenWidth, "center")
  end

  love.graphics.setColor(1,1,1,1)

  self.multiChoiceBox:draw()
  self.confirmBox:draw()
  self.textInputBox:draw()
  self.alertBox:draw()

  love.graphics.setColor(1,1,1,1)

  if self.showCredits then
    self:drawCredits()
  end

  -- if G_ShowTestDungeon and self.testDungeon then
--[[    love.graphics.setColor(0,0,0,1)
    love.graphics.rectangle("fill", 200, 0, 96*8, 96*8)
    love.graphics.setColor(1,1,1,1)
    local old_font = love.graphics.getFont()
    love.graphics.setFont(gGlobals.debugFont)
    love.graphics.print(self.testDungeon:getAsString(), 200, 0)
    love.graphics.setFont(old_font)]]
  -- end

  G_VirtualKeyboard.draw()

  love.graphics.setColor(1,1,1,1)
  if self.noiseImage then
    love.graphics.draw(self.noiseImage)
  end
end

----------------------------
function G_stateTitleScreen:keypressed(key, scancode, is_repeat)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function G_stateTitleScreen:openOptionsScreen()
  local music_vol           = {text = "音樂大小",               leftRightFunction = self.setMusicVolume, minValue = 0, maxValue = 1, step = 0.2}
  local sound_vol           = {text = "音效大小",               leftRightFunction = self.setSoundVolume, minValue = 0, maxValue = 1, step = 0.2}
  local scanlines           = {text = "CRT Effect",                 leftRightFunction = self.setScanlines}
  local scanlines_no_f6       = {text = "CRT Effect",                 leftRightFunction = self.setScanlines }

  local fullscreen          = {text = "全瑩幕",                 leftRightFunction = self.setFullscreen}
  local tuts                = {text = "教學",                  leftRightFunction = self.setTutorials}
  local invert_scroll       = {text = "反向捲動",              leftRightFunction = self.setInvertScroll}
  local show_keyboard       = {text = "永遠顯示鍵盤",       leftRightFunction = self.setAlwaysShowKeyboard}
  local no_strobe           = {text = "Photosensitivity Reduction", leftRightFunction = self.setPhotosensitivity}
  local no_fade_shortcuts   = {text = "Opaque Shortcut Icons",      leftRightFunction = self.setDoNotFadeShortcuts}
  local no_edge_icons       = {text = "沒有捷徑圖示",          leftRightFunction = self.setNoEdgeIcons}

  local list = nil

  if G_PlatformType == PLATFORM_TYPE.switch then
    if self.saveGameExists then
      list = {"繼續", "刪除進度", music_vol, sound_vol, scanlines_no_f6, no_fade_shortcuts, no_edge_icons, tuts, no_strobe, "Credits"}
    else
      list = {"新遊戲", "全新遊戲", music_vol, sound_vol, scanlines_no_f6, no_fade_shortcuts, no_edge_icons, tuts, no_strobe, "Credits"}
    end
  else
    if self.saveGameExists then
      list = {"繼續", "刪除進度", music_vol, sound_vol, scanlines, fullscreen, no_fade_shortcuts, no_edge_icons, tuts, invert_scroll, show_keyboard, no_strobe, "Credits", "離開遊戲"}
    else
      list = {"新遊戲", "全新遊戲", music_vol, sound_vol, scanlines, fullscreen, no_fade_shortcuts, no_edge_icons, tuts, invert_scroll, show_keyboard, no_strobe, "Credits", "離開遊戲"}
    end
  end

  self.multiChoiceBox:setActive(nil, "Options", list, self.changeOptions, self, true, "no_data", 16)
  self.multiChoiceBox:forceChoice(1)
  self.multiChoiceBox:addCloseCallback(self, G_stateTitleScreen.saveOptions)
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:saveOptions()
  local success = fs.write(G_OptionsFilename, serialize(G_Options)) -- puts the table as lua code table
end
------------------------------------------------------------------------------------
function G_stateTitleScreen:developerMenuOptionChosen(index, label, data)
  if label == "Editor" then
    G_playSound("page_open")
    self.edit = true
    return
  elseif label == "Build Textures" then
    G_playSFXRSound("pickup")
    texturePacker.run()

    local os_type = love.system.getOS( )
    if os_type == "OS X" then
      os.execute( 'cp -R '  .. G_Globals.macData         .. "/tile_atlas.png "       .. G_Globals.macLocal)  -- Copy the map files
      os.execute( 'cp -R '  .. G_Globals.macData         .. "/tile_atlas_data.txt "  .. G_Globals.macLocal)  -- Copy the map files
    end

    if os_type == "Windows" then
      os.execute('copy /Y '  .. G_Globals.windowsData         .. "\\tile_atlas.png "       .. G_Globals.windowsAssets)  -- Copy the atlas files
      os.execute('copy /Y '  .. G_Globals.windowsData         .. "\\tile_atlas_data.txt "  .. G_Globals.windowsAssets)  -- Copy the map files
    end

    G_playSFXRSound("last_rites")
  elseif label == "Recolour Art" then
    colourConvert.convertDirectory("RawArt", "ConvertedRawArt")
    G_playSFXRSound("pickup")
  elseif label == "New Boss Test" then
    self:openBossTestOptions()
    return
  elseif label == "New Dungeon Test" then
    self.doDungeonTest = true
    self:openStartOptions()
  elseif label == "Play KeyLog" then
    if not love.filesystem.getInfo("keylog") then
      self:openAlertBox("No keylog, so the log is not valid", nil, nil, 400, "center")
    else
      self.doStartGame = true
      self.playKeyLog = true
      G_startFade("TitleScreen")
    end
  end
end
------------------------------------------------------------------------------------
function G_stateTitleScreen:createOptions()
  local sg = G_initialiseOptions()
  local success = love.filesystem.write(G_OptionsFilename, serialize(sg)) -- puts the table as lua code table
  G_initialiseDungeonRunNumbers()
  return sg
end
------------------------------------------------------------------------------------
function G_stateTitleScreen:openStartOptions()
  if not self.saveGameExists then
    self.textInputBox:setActive("What would you like to call yourself?", self.startFreshGame, self, 19)

--    self.blockTextInput = true
  else
    self.doStartGame = true
    G_startFade("TitleScreen")
    G_Loading = true
  end
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:changeOptions(index, label, data)
  self.doDungeonTest = false
  self.doBossTest = false

  if label == "刪除進度" then
    self.confirmBox:setActive("刪除進度?", "Yes", "No", self.deleteSaveWithSound, self, nil)
  elseif label == "離開遊戲" then
    self.confirmBox:setActive("離開遊戲?", "Yes", "No", self.quitGame, self, nil)
  elseif label == "繼續" then
    self.permadeath = false
    self:openStartOptions()
  elseif label == "新遊戲" then
    self.permadeath = false
    self:openStartOptions()
  elseif label == "全新遊戲" then
    self.permadeath = true
    self:openStartOptions()
  elseif label == "Credits" then
    self.showCredits = true
    return
  end
end
------------------------------------------------------------------------------------
-- Functions used by Multi Choice Box
------------------------------------------------------------------------------------
function G_stateTitleScreen:openBossTestOptions()
  --    self.doBossTest = true
    local list = self:getAllBossLevelNames()
    assert(list and #list > 0, "No boss levels to test!")
    self.multiChoiceBox:setActive(nil, "Boss Levels", list, G_stateTitleScreen.chooseBossTestLevel, self, true, "no_data")
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:chooseBossTestLevel(number, choice)
  self.doBossTest = true
  self.lastBossLevelChosen = choice
  self:openStartOptions()
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:setMusicVolume(v)
  if v ~= nil then
    G_Options.musicVolume = v
    G_MusicHandler.setVolume(v)
  end
 
  return G_MusicHandler.baseVolume
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:setSoundVolume(v)
  if v ~= nil then
    G_Options.soundVolume = v
    G_SoundVolume = (v) 
  end

  return G_SoundVolume
end
------------------------------------------------------------------------------------
function G_stateTitleScreen:setScanlines(v)
  if v ~= nil then
    G_setCRTEmulation(v)
  end
  return G_getCRTEmulation()
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:setFullscreen(v)
  if v ~= nil then
    G_setFullscreen(v)
  end
  return G_getIsFullscreen()
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:setTutorials(b)
  if b ~= nil then
    G_setTutorials(b)
  end
  return G_Options.tutorialsOn
end

--------------------------------------------------------
function G_stateTitleScreen:setAlwaysShowKeyboard(b)
  if b ~= nil then
    G_setAlwaysShowKeyboard(b)
  end
  return G_Options.alwaysShowKeyboard
end

------------------------------------------------------------------------------------
function G_stateTitleScreen:setInvertScroll(b)
  if b ~= nil then
    G_setInvertScroll(b)
  end
  return G_Options.invertScroll
end

function G_stateTitleScreen:setPhotosensitivity(b)
  if b ~= nil then
    G_setPhotosensitivity(b)
  end
  return G_Options.photosensitivity
end

function G_stateTitleScreen:setDoNotFadeShortcuts(b)
  if b ~= nil then
    G_setDoNotFadeShortcuts(b)
  end
  return G_Options.doNotFadeShortcuts
end

function G_stateTitleScreen:setIsLeftHandUIOpen(b)
  if b ~= nil then
    G_setIsLeftHandUIOpen(b)
  end
  return G_Options.isLeftHandUIOpen
end

function G_stateTitleScreen:setNoEdgeIcons(b)
  if b ~= nil then
    G_setNoEdgeIcons(b)
  end
  return G_Options.noEdgeIcons
end


------------------------------------------------------------------------------------
-- End
------------------------------------------------------------------------------------
function G_stateTitleScreen:downloadMusic()
  G_playSFXRSound("pickup")
  G_MusicHandler.stop()
--  musicDownloader.start(G_Globals.musicFiles, G_Globals.musicFolder, G_stateTitleScreen.playMusicIfPossible, G_stateTitleScreen)
end
----------------------------
function G_stateTitleScreen:playMusicIfPossible()
  local filename = G_Globals.musicFolder .. G_Globals.musicFiles[1] -- pick file
  if love.filesystem.getInfo(filename) ~= nil then
    G_MusicHandler.play(filename, 0, true)
  end
end
----------------------------
function G_stateTitleScreen:startFreshGame(name)
  name = tools.stripString(name)
  if name == "" then
    self:openAlertBox("The name must contain a letter or number!", nil, nil, 400, "center")
    return
  end
  LogInfo("Starting fresh game")

  self:deleteAllSaveDirectories() -- Nuke them just to be sure
  self.doStartGame = true
  G_startFade("TitleScreen")
  G_Loading = true
  self.lastPlayerName = name
end

----------------------------
function G_stateTitleScreen:quitGame()
  love.event.quit()
end
----------------------------
function G_stateTitleScreen:deleteAllSaveDirectories()
  G_deleteDirectoryContents(SAVE_PATH)
  G_deleteDirectoryContents(BACKUP_SAVE_PATH)
  G_deleteDirectoryContents(FAILED_SAVE_PATH)
  G_deleteDirectoryContents(TEMP_PATH)

  G_initialiseDungeonRunNumbers()

  fs.clearSaveFs()
  self.saveGameExists = false
end
----------------------------
function G_stateTitleScreen:deleteSaveWithSound()
  self:deleteAllSaveDirectories()
  G_playSFXRSound("delete_save")
end
----------------------------
function G_stateTitleScreen:updateSaveExistsFlag()
  self.saveGameExists = (fs.exists(SAVE_PATH   .. "/" .. "game.sav"))
end
----------------------------
local _creditsTextBox = nil
function G_stateTitleScreen:drawCredits()
  local x_padding = 15
  local y_padding = 15

  local credits_width = 970
  local credits_height = 600
  
  if G_PlatformType == PLATFORM_TYPE.switch then
    credits_height = 660
  end
  
  local x = G_Globals.screenWidth / 2 - credits_width / 2
  local y = G_Globals.screenHeight / 2 - credits_height / 2

--  love.graphics.setColor(0,0,0,0.7)
  tools.drawEdgedBox(x, y, credits_width, credits_height, G_PrimaryColour, colourList[BLACK], true)
--  love.graphics.rectangle("fill", x, y, credits_width, credits_height)
  love.graphics.setColor(1,1,1,1)

  local str =  "{col1}                                       CREDITS\n"
  str = str .. "{col1}   --------------------------------------------------------------------------\n"
  str = str .. "{white}-= Dedicated to Ken 'Scan' Lilly (1986-2025), the best DM one could hope for. =-\n"
  str = str .. "{col1}   --------------------------------------------------------------------------\n"
  str = str .. "{col2}     Code, design and world: {white}Dene Carter (@Fluttermind)\n"
  str = str .. "\n"
  str = str .. "{col2}                Lead Artist:{white} Wayne Imlach (@Wimlach)\n"
  str = str .. "\n"
  str = str .. "{col2}            Additional Code:{white} Simon Carter (@bbbscarter)\n"
  str = str .. "\n"
  str = str .. "{col2}             Additional Art:{white} Dene Carter (@Fluttermind), H. McGill (@H.),\n"
  str = str .. "                             Omar Elrafie (@Luthor)\n"
  str = str .. "\n"
  str = str .. "{col2}           Title Screen Art:{white} Matt Mullin (@Cthulubelle)\n"
  str = str .. "\n"
  str = str .. "{col2}                      Music:{white} Dene Carter (@Fluttermind), Baddoar\n"
  str = str .. "                             Khand (@Khandambient)\n"
  str = str .. "\n"
  str = str .. "{col2}                         QA:{white} Funslinger, Wayne Imlach, H. McGill,\n"
  str = str .. "                             Frederik 'FuzzySocks' Siefert (super bug hunter)\n"
  str = str .. "                             The rest of the Moonring Discord Community\n"
  str = str .. "\n"
  str = str .. "{col2}Thanks to the following for support, additional ideas and art:\n{white}"
  str = str .. "Kara Carter, Funslinger, Wayne Imlach, Ian 'Knightmawk' Blake, Mike Wallace,\n"
  str = str .. "H. McGill, Blaza, Zelda Hadley\n"
  str = str .. "\n"
  
  if G_PlatformType == PLATFORM_TYPE.switch then
    str = str .. "{col2}Special thanks for the hard work of those who contributed to the Love2D console port,\nparticularly Iori Branford. We couldn't have done this without you!"
  end
  
  if not _creditsTextBox then
    _creditsTextBox = CPrettyText(str, credits_width, "left", G_Globals.mainMonospaceFont)
  end
  if _creditsTextBox then
    _creditsTextBox:draw(x + x_padding, y + y_padding)
  end
end

--------------------------------------------------------
function G_stateTitleScreen:console_record()
  self.recordKeyLog = true
  return "Game will record when you start the game."
end

--------------------------------------------------------
function G_stateTitleScreen:console_stop()
  self.recordKeyLog = false
  return "Game will NOT record when you start the game."
end

function G_stateTitleScreen:console_dev()
  if G_DoNotAllowDevMode == nil then G_DoNotAllowDevMode = false end
  G_DoNotAllowDevMode = not G_DoNotAllowDevMode
  return "Dev tools enabled: " .. tostring(not G_DoNotAllowDevMode)
end


----------------------------------
function G_stateTitleScreen:beep()
  LogInfo("Beep")
end

------------------------------------------------------------------------------------------------
-- Create a text TABLE of perlin noise
local wrappedPerlin = require "library.wrapped_perlin"
function G_stateTitleScreen:createNoiseField(name, size)
  size = size or 256
  local area = wrappedPerlin(size, 1/3, 6)
  assert(area, "Area is blank")
  area = tools.normalise2DArray(area, size, size)

  local image_data = love.image.newImageData(size, size)
  for y = 0, size-1 do
    for x = 0, size-1 do
      local rgb = area[y+1][x+1]
      image_data:setPixel(x, y, rgb, rgb, rgb, 1)
    end
  end

  image_data:encode("png", "testNoise128.png")
  self.noiseImage = love.graphics.newImage(image_data)
end
------------------------------------------------------------------------------------------------
function G_stateTitleScreen:console_wizardmode()
  G_WizardModeOn = not G_WizardModeOn
  return "WizardMode: " .. tostring(G_WizardModeOn)
end

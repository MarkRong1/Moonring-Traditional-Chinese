---@diagnostic disable: undefined-field
local csv   = require "library.csv"

local class       = require  "library.middleclass"
CTextBox          = require  "text_box"
local colourList  = require  "colour_list"
local worldData = require "world_data"
local utf8 = require("utf8")

CSpeechArea = class('CSpeechArea')
CSpeechArea.static.openTime = 0.2

------------------------------------------------------
-- All the triggers that create new properties
local triggers =
{
  -- Get the solvent from 4 Witches Herbs
  {removeCheckObjects = false,  rewardObject = nil,             rewardProperty = "gotSolventIngredients",  objects = {["witch_solvent_herb"] = 5},                                                           properties = {},      text = "你已經集齊了讓紅林女祭司製作{col1}女巫溶劑{white}所需的材料！"},
  -- Get Locus device from locus device fragments
  {removeCheckObjects = true,   rewardObject = "locus_device",  rewardProperty = "gotLocusDevice",         objects = {["locus_device_fragment"] = 5},                                                        properties = {},      text = "當你將軌跡盒碎片放入背包時，感受到一陣顫動。\n往背包裡一看，發現這五塊碎片已經融合成一個完整的軌跡盒！"},
  -- Trigger gotAllRelics from collecting all Relics
  {removeCheckObjects = false,  rewardObject = nil,             rewardProperty = "gotAllRelics",           objects = {["relic_1"] = 1, ["relic_2"] = 1, ["relic_3"] = 1, ["relic_4"] = 1, ["relic_5"] = 1},  properties = {},      text = "你收集了全部五件聖物！\n你已經獲得成為執政官的資格！\n準備好領取獎勵時，請返回{col1}索斯之月{white}尋找{col1}執政官{white}！"},
}

local FADE_Y_OFFSET = 100
local MAX_TIME_BETWEEN_FLOATING_TAGS = 55
-- if you've a bunch of text you're saying, continue saying that.
  ---- if you've come to the end of the lines you're saying
  -------- if the lines are NOT summary, then perform End functions.
  --------
-- If not,
  -- Speak to person for first time: say intro lines
  -- Speak to person for second time:
  ---- Check if there's a thing they should be saying and say that if necessary
  ---- If not, say the intro line again.

  -- Once lines have been chosen, check if these lines have been exhausted, and - if there's a Summary, use that instead.

local _keyboardIconX = nil
local _keyboardIconY = nil
local _keyboardIconWidth = 50
local _keyboardIconHeight = 30

function CSpeechArea:initialize(game, font, width, height)
  _keyboardIconX = G_Globals.screenWidth - _keyboardIconWidth
  _keyboardIconY = G_WorldDisplayY + G_WorldDisplayHeight - _keyboardIconHeight

  self.inputText = love.graphics.newText(font)
  self.closeAfterClick = false
  self.isWaitingForTextInput = false
  self.game = game
  self.x = 0
  self.y = 0
  self.choiceHeight = 30
  self.topicsDiscussedText = love.graphics.newText(G_Globals.mainFont)
  self.maxKeywordBoxes = 3 -- Boxes showing potential typed words
  -- Input text variables
  self.length = 23
  self.string = ""

  self.cloudStartY = -45
  self.cloudEndY = -40
  self.cloudWidth = 400
  self.maxCloudRadius = 30
  self.maxCloudLife = 3
  self.maxCloudCircles = 100
  self.cloudScale = 0
  self.cloudCenterY = 0

  self.currentDialogueDataLine         = nil
  self.speakerDialogueSets = {}
  self.speakerLastLineIDSeen = {}
  self.currentLineSet = {}
  self.addedPropertiesForData = {}
  self.summaryJustShown = false
  self.currentChoiceResponseChosen = "" -- Means we don't know what choice will be made yet. Eventually turns to "Yes" / "No"
  self.showResponseChoices = false
  self.showInputArea = false
  self.currentTypedTag            = ""
  self.currentTypedTagLowerCase   = ""
  self.currentTypedRawInput       = ""
  self.speakerKeywords = {}
  self.keywordScrollPosition = 1

  self.scrollableKeywordSet = {}

  -- Saved
  self.properties = {}
  self.hasSpokenToThisCharacter = {}
  self.speakerLineIDsSeen  = {}
  self.speakerKeywords = {}
  self.speechKeywords = {}
  self.summaryKeywords = {}
  self.speakerKeywordsSeenDictionary = {}
  self.speakerKeywordsUsedDictionary = {}
  self.speakerLineIDTotallyFinishedDictionary = {}
  self.speakerKeywordsInSpeechDictionary = {}

  self.allDialogue = csv.loadAndParse("data/DialogueData.csv")
  assert(self.allDialogue, "Dialogue has not loaded correctly")

  -- Create a new sub-section line for each location name: e.g. Moon-upon-Thoss
  for _, v in ipairs(worldData.data) do
    self.speakerDialogueSets[v.name]                          = {}
    self.speakerLineIDsSeen[v.name]                           = {}
    self.speakerLastLineIDSeen[v.name]                        = {}
    self.speakerLineIDTotallyFinishedDictionary[v.name]       = {}
    self.speakerKeywords[v.name]                              = {}
    self.speakerKeywordsSeenDictionary[v.name]                = {}
    self.speakerKeywordsUsedDictionary[v.name]                = {}
    self.speakerKeywordsInSpeechDictionary[v.name]            = {}
    self.hasSpokenToThisCharacter[v.name]                     = {}
  end

  -- For each line of speech, create a sub-group for each speaker
  for _, v in pairs(self.allDialogue) do
    self.speakerDialogueSets[v.location][v.speaker]                     = {}
    self.speakerLineIDsSeen[v.location][v.speaker]                      = {}
    self.speakerLastLineIDSeen[v.location][v.speaker]                   = nil
    self.speakerLineIDTotallyFinishedDictionary[v.location][v.speaker]  = {}
    self.speakerKeywords[v.location][v.speaker]                         = {} -- Ones in the spreadsheet
    self.speakerKeywordsSeenDictionary[v.location][v.speaker]           = {} -- Ones in the spreadsheet that the player's seen
    self.speakerKeywordsUsedDictionary[v.location][v.speaker]           = {} -- Ones in the spreadsheet that have been typed by the player
    self.speakerKeywordsInSpeechDictionary[v.location][v.speaker]       = {} -- Ones in the spreadsheet that the text uses (so all non-hidden ones)
  end

  local all_speakers_dict = {}
  local all_locations_dict = {}
  -- And now create arrays of lines for each speaker
  for k, v in pairs(self.allDialogue) do
    local ls = tools.splitString(v.dialogueSet, "||")
    v.dialogueSet = ls
    v.ID          = k -- record the line's ID 'Ned1' for example

    -- Insert the lines in order of ID
    all_speakers_dict[v.speaker] = true
    all_locations_dict[v.location] = true

    table.insert(self.speakerDialogueSets[v.location][v.speaker], v)
  end

  -- Now SORT each speaker's speech by ID so the flow is handled correctly
  for location, _ in pairs(all_locations_dict) do
    for speaker, _ in pairs(all_speakers_dict) do
      if self.speakerDialogueSets[location][speaker] ~= nil then
        table.sort(self.speakerDialogueSets[location][speaker], function(a, b) return tonumber(a.ID) < tonumber(b.ID) end)
      end
    end
  end

  -- Now go through each set of dialogue and flag tags that we should look for in the speech
  for _, location in ipairs(worldData.data) do
    for speaker, v in pairs(self.speakerDialogueSets[location.name]) do
      for _, data in ipairs(v) do -- Go through each data set of each piece of speech
        if data.keyword ~= nil then
          table.insert(self.speakerKeywords[location.name][speaker], data.keyword) -- Note that the length of self.speakerKeywords will be ONE LESS than expected 90% of the time due to one keyword being NA or NIL.
        end
      end
    end
  end

  for _, location in ipairs(worldData.data) do
    -- Now alter every reference to these words in the text to be hilighted
    for speaker, v in pairs(self.speakerDialogueSets[location.name]) do
      for i, data in ipairs(v) do -- Go through each data set of each piece of speech
        local words_found_in_main_speech = {}
        local words_found_in_summary = {}
        for _, rep in ipairs(self.speakerKeywords[location.name][speaker]) do
          local replacement = "{col1}" .. rep .. "{white}"
          -------------------------------------------
          -- Replace all keywords in every line of text
          for i3, line in ipairs(self.speakerDialogueSets[location.name][speaker][i].dialogueSet) do
            local l, p = tools.replaceString(line, rep, replacement, true) -- <-- 'true' = whole words only
            self.speakerDialogueSets[location.name][speaker][i].dialogueSet[i3] = l
            if p > 0 then
              table.insert(words_found_in_main_speech, rep)
            end
          end

          -- Replace all keywords in every summary
          local summ = self.speakerDialogueSets[location.name][speaker][i].summary
          if summ then
            local l, p = tools.replaceString(summ, rep, replacement)
            if p > 0 then
              self.speakerDialogueSets[location.name][speaker][i].summary = l
              table.insert(words_found_in_summary, rep)
            end
          end
          ---------------------------------------------
        end

        -- Now keep a list of all keywords for each speechData unit
        self.speechKeywords[data.ID] = tools.deepcopy(words_found_in_main_speech)
        table.sort(self.speechKeywords[data.ID], function(a, b) return a:upper() < b:upper() end) -- Sort into alphabetical order

        self.summaryKeywords[data.ID] = tools.deepcopy(words_found_in_summary)
        table.sort(self.summaryKeywords[data.ID], function(a, b) return a:upper() < b:upper() end) -- Sort into alphabetical order
        if #words_found_in_main_speech> 0 and self.speakerKeywordsInSpeechDictionary[location.name] and self.speakerKeywordsInSpeechDictionary[location.name][speaker] then
          for _, word in ipairs(words_found_in_main_speech) do
            self.speakerKeywordsInSpeechDictionary[location.name][speaker][word] = true
          end
        end
      end
    end
  end

  self.floatingTags = {}
  self.timeBetweenFloatingTags = MAX_TIME_BETWEEN_FLOATING_TAGS

  self.font = font
  self.width  = width
  self.height = height

  self.lastTextBoxFadeInTime = CTextBoxStack.textBoxFadeInTime
  self.waitForInput = false
  self.fraction = 0
  self.isOpen = false

  self.inputCharacters    = {"space", "[", "]", "'", ";", ".", "/","-","a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z","1","2","3","4","5","6","7","8","9","0"}

  -- Alter input characters if shift is pressed
  self.altInputCharacters = {["1"] = "!", ["2"] = "@", ["3"] = "#", ["4"] = "$", ["5"] = "%", ["6"] = "^", ["7"] = "&", ["8"] = "*", ["9"] = "(", ["0"] = ")",
                            [";"] = ":", [","] = "<", ["."] = ">", ["="] = "+", ["/"] = "?", ["-"] = "_", ["a"] = "A", ["b"] = "B", ["c"] = "C", ["d"] = "D", ["e"] = "E", ["f"] = "F", ["g"] = "G", ["h"] = "H", ["i"] = "I", ["j"] = "J", ["k"] = "K",
                            ["l"] = "L", ["m"] = "M", ["n"] = "N", ["o"] = "O", ["p"] = "P",["q"] = "Q",["r"] = "R",["s"] = "S",["t"] = "T",["u"] = "U",["v"] = "V",["w"] = "W",["x"] = "X",["y"] = "Y",["z"] = "Z"}

  self.repeatCharacters = tools.deepcopy(self.inputCharacters)
  table.insert(self.repeatCharacters, "backspace")
  table.insert(self.repeatCharacters, "delete")

  self.textBox = CTextBox:new(self.font, "", colourList[WHITE], {0,0,0,0}, self.width, self.height, false, "center")
end

------------------------------------------------------
-- Count ALL kewords, including similar terms, like "Serpent's Key" and "The Serpent's Key"
function CSpeechArea:getKeywordTotal(name)
  if not self.speakerKeywords[self.game.currentWorldName] then return 0 end
  local list = self.speakerKeywords[self.game.currentWorldName][name]
  if not list then return 0 end
  return tools.getLengthOfTable(list)
end

function CSpeechArea:getKeywordsInSpeechTotal(name)
  if not self.speakerKeywordsInSpeechDictionary[self.game.currentWorldName] then return 0 end
  local list = self.speakerKeywordsInSpeechDictionary[self.game.currentWorldName][name]
  if not list then return 0 end
  return tools.getLengthOfTable(list)
end

function CSpeechArea:getUsedKeywordCount(name)
  if not self.speakerKeywordsUsedDictionary[self.game.currentWorldName] then return 0 end
  local list = self.speakerKeywordsUsedDictionary[self.game.currentWorldName][name]
  if not list then return 0 end
  return tools.getLengthOfTable(list)
end

------------------------------------------------------
-- Since tables are dictionaries based around the villagers, adding new specific villager dialogue can break things
-- This goes through all the elements and fixes them up
function CSpeechArea:patchForNewDialogueAdditions()
  for _, v in ipairs(worldData.data) do
    if not self.speakerDialogueSets[v.name]                     then self.speakerDialogueSets[v.name] = {} end
    if not self.speakerLineIDsSeen[v.name]                      then self.speakerLineIDsSeen[v.name] = {} end
    if not self.speakerLastLineIDSeen[v.name]                   then self.speakerLastLineIDSeen[v.name] = {} end
    if not self.speakerLineIDTotallyFinishedDictionary[v.name]  then self.speakerLineIDTotallyFinishedDictionary[v.name] = {} end
    if not self.speakerKeywords[v.name]                         then self.speakerKeywords[v.name] = {} end
    if not self.speakerKeywordsSeenDictionary[v.name]           then self.speakerKeywordsSeenDictionary[v.name] = {} end
    if not self.speakerKeywordsUsedDictionary[v.name]           then self.speakerKeywordsUsedDictionary[v.name] = {} end
    if not self.speakerKeywordsInSpeechDictionary[v.name]       then self.speakerKeywordsInSpeechDictionary[v.name] = {} end
    if not self.hasSpokenToThisCharacter[v.name]                then self.hasSpokenToThisCharacter[v.name] = {} end
  end

  -- For each line of speech, create a sub-group for each speaker
  local speaker_tags_to_update_dictionary = {}

  for _, v in pairs(self.allDialogue) do
    if not self.speakerLineIDsSeen[v.location][v.speaker]                     then self.speakerLineIDsSeen[v.location][v.speaker]                      = {} end
    if not self.speakerLineIDTotallyFinishedDictionary[v.location][v.speaker] then self.speakerLineIDTotallyFinishedDictionary[v.location][v.speaker]  = {} end

    if not self.speakerKeywords[v.location][v.speaker]                        then
      self.speakerKeywords[v.location][v.speaker] = {}
      speaker_tags_to_update_dictionary[v.speaker] = true
    end

    if not self.speakerKeywordsSeenDictionary[v.location][v.speaker]          then self.speakerKeywordsSeenDictionary[v.location][v.speaker]         = {} end
    if not self.speakerKeywordsUsedDictionary[v.location][v.speaker]          then self.speakerKeywordsUsedDictionary[v.location][v.speaker]         = {} end
    if not self.speakerKeywordsInSpeechDictionary[v.location][v.speaker]      then self.speakerKeywordsInSpeechDictionary[v.location][v.speaker]         = {} end
  end

  -- And now insert the keywords for the NEW villagers again
  for _, location in ipairs(worldData.data) do
    for speaker, lines in pairs(self.speakerDialogueSets[location.name]) do
      for i, data in ipairs(lines) do -- Go through each data set of each piece of speech
        if speaker_tags_to_update_dictionary[speaker] and data.keyword ~= nil then
          table.insert(self.speakerKeywords[location.name][speaker], data.keyword)
        end
      end
    end
  end
end

------------------------------------------------------
function CSpeechArea:updateKeywordsWithVillagerNames(location)
  for speaker, speaker_keywords in pairs(self.speakerKeywords[location]) do
    for i, keyword in pairs(speaker_keywords) do
      local display_name = self.game.villageSim.currentAndPastResidents[location][keyword]
      if display_name ~= nil then
        self.speakerKeywords[location][speaker][i] = display_name
      end
    end
  end

  for id, data in pairs(self.allDialogue) do
    if data.location == location then
      for i, keyword in ipairs(self.speechKeywords[id]) do
        local display_name = self.game.villageSim.currentAndPastResidents[location][keyword]
        if display_name ~= nil then
          self.speechKeywords[id][i] = display_name
        end
      end
    end
  end
end
------------------------------------------------------
function CSpeechArea:isKeywordVillagerUniqueName(location, keyword)
  if self.speakerDialogueSets[location][keyword] == nil then return false end
  if #self.speakerDialogueSets[location][keyword] > 0 then return true end
  return false
end
------------------------------------------------------
function CSpeechArea:update(dt)
  if self.isOpen then
    self.fraction = self.fraction + dt / CSpeechArea.openTime
  else
    self.fraction = self.fraction - dt / CSpeechArea.openTime
  end
  self.fraction = math.clamp(self.fraction, 0, 1)

  self:updateClouds(dt)

  if self.isOpen and self.fraction > 0 then
    if not G_VirtualKeyboard.isOpen() then
      if G_Options.alwaysShowKeyboard or G_JoystickOn then
        self:openVirtualKeyboard()
      end
    else
      if not G_Options.alwaysShowKeyboard and not G_JoystickOn and not G_MouseHandler.mouseOn then
        G_VirtualKeyboard.close()
      end
    end
  end

  self:updateFloatingTags(dt)
end
----------------------------
function CSpeechArea:sayCurrentWord()
  G_MouseHandler.eatClick(1)
  if not self:isTypedStringAKnownKeyword() then -- without this check, pressing Return ALWAYS defaults to 'dreams' if you've fully typed the valid word 'dream'
    if self.currentTypedTag ~= "" then
      self.string = self.currentTypedTag:lower() -- This makes the typed string fill with the auto-completed version
    end
  end

  if G_VirtualKeyboard.isOpen() then
    G_VirtualKeyboard.forceSelectButtonWithLabel("RET")
  end

  G_playSound("button_click")
  self:talkTo()
end
----------------------------------
function CSpeechArea:killStrongestCloudWord()
  local tag = self:getStrongestTag()
  tag.life = 0.01

  self.timeBetweenFloatingTags = 0
end

----------------------------------
function CSpeechArea:getStrongestTag()
  local largest_life = 0
  local strongest = nil
  for _, v in ipairs(self.floatingTags) do
    if v.life > largest_life then
      largest_life = v.life
      strongest = v
    end
  end
  return strongest
end
----------------------------------
function CSpeechArea:addCloudWord()
  local tag = self:getStrongestTag()
  if tag then
    self.string = tag.text:sub(1, -2)
    self:updateCurrentTypedTag()
    G_VirtualKeyboard.forceSelectButtonWithLabel("RET")
    G_MouseHandler.eatClick(1)
    G_playSound("button_click_120_percent")
    self:killStrongestCloudWord()
    return true
  end
  return false
end
----------------------------------
function CSpeechArea:addCloudWordOrSpeak()
  if self.string == nil or #self.string == 0 then
    local tag = self:getStrongestTag()
    if tag then
      self.string = tag.text:sub(1, -2)
      self:updateCurrentTypedTag()
      G_VirtualKeyboard.forceSelectButtonWithLabel("RET")
      G_MouseHandler.eatClick(1)
      G_playSound("button_click_120_percent")
      return
    end
  end

  if (self.string and #self.string > 0) or not self.showInputArea then
    self:sayCurrentWord()
  end
end

function CSpeechArea:tabCompleteWord()
  local tag_dict = self.speakerKeywordsSeenDictionary[self.game.currentWorldName][self:getSpeakerNameOrGossip()]
  local tags = tools.getAllKeys(tag_dict)
  if #tags > 0 then
    self.string = self.currentTypedTag:lower()
    self:updateCurrentTypedTag()
    G_VirtualKeyboard.forceSelectButtonWithLabel("RET")
    G_playSound("keystroke", 1.5, G_Globals.keystrokeVolume)
  end
end

----------------------------------
function CSpeechArea:processKeyPresses()
  if self.game.tutorialBox.fraction > 0 then return end -- We do this otherwise clearing a tutorial will enter speech
  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CSpeechArea", "exit", 1) then
    G_MouseHandler.eatClick(1)
    self:close()
  end

  -- Deal with the keyboard toggle
  if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CSpeechArea", "keyboard_toggle", 1) then
    if not G_VirtualKeyboard.isOpen() then
      G_MouseHandler.eatClick(1)
      self:openVirtualKeyboard()
      return
    end
  end

  -- Deal with keyboard delete
  if not G_VirtualKeyboard.isOpen() then
    G_Keyboard.speedKeysInList(self.repeatCharacters, G_Globals.letterKeyRepeatDelayTime)
    G_Keyboard.speedKeysInList({"lshift", "rshift"}, 0)

    if G_Input.isPressedOrRepeating(IM_INPUT.delete) then --
      self:backspace()

      if G_Keyboard.isKeyPressed("backspace") or G_Keyboard.isKeyPressed("delete") then
        G_VirtualKeyboard.close()
      end

      return
    end
  end


  -- Important inputs and their meanings:

  -- NOTE: RMB, Escape and B are ALWAYS 'Exit':
  -- Exit CLEARS THE CURRENT STRING, if there is one, or CLOSES THE CONVERSATION if the string is empty

  -- 1) No input box: (e.g. a gossip)
  -- Enter = next line
  -- Click box = next line
  -- A = next line (only due to that working as Enter on the Virtual Keyboard)

  -- 2) Input box empty, and a cloud word is present
  -- Enter = nothing
  -- Click box = nothing
  -- A = nothing
  -- RB = Get cloud word
  -- Click cloud = Get cloud word

  -- Add a cloud word, or go to 'next'

  local no_tab_complete_available = (self.string and #self.string == 0) or (self.currentTypedTag and #self.string == #self.currentTypedTag)

  if self.showInputArea then
    if G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CSpeechArea", "cloud", 1) -- Clicked the cloud
    or (no_tab_complete_available and G_Input.isPressed(IM_INPUT.autocomplete)) then -- Pressed 'RB' on the stick, or Tab on the keyboard
      if self:addCloudWord() then
        G_MouseHandler.eatClick(1)
        return
      end
    end
  end

  local is_confirm_pressed = (G_MouseHandler.getClick(1) and not G_MouseHandler.isRegionWithLabelAndSubLabelClickedWithButton("CSpeechArea", "cloud", 1))
  or G_Input.isPressed(IM_INPUT.confirm_virtual_keyboard_input)
  or (G_Input.isPressed(IM_INPUT.confirmNoE) and not G_VirtualKeyboard.isOpen())

  local is_tab_complete_pressed = G_Input.isPressed(IM_INPUT.autocomplete)

  if self.showInputArea then
    if (self.string and #self.string > 0) then -- If there's a word to say
      if is_confirm_pressed then
        G_MouseHandler.eatClick(1)
        self:sayCurrentWord()
        return
      end

      if is_tab_complete_pressed then
        self:tabCompleteWord()
        return
      end
    end
  else
    if is_confirm_pressed then
      G_MouseHandler.eatClick(1)

      self:sayCurrentWord()
    end
  end

  -- Quitting
  if G_Input.isPressed(IM_INPUT.cancel)  or G_MouseHandler.getClick(2) then
    if self.string and #self.string > 0 then
      self.string = ""
      self:updateCurrentTypedTag()
    else
      self.currentDialogueDataLine  = nil
      self.currentLineSet = {}
      self:close()
    end

    G_MouseHandler.eatClick(2)
    G_playSound("button_click")
    return
  end

  -- Entering text
  if self.isWaitingForTextInput then
    -- If grabbing text from the actual keyboard
    if not G_VirtualKeyboard.isOpen() then
      local shift = G_Input.isPressed(IM_INPUT.lshift) -- Shift comes before the key for recording purposes
      local key = G_Keyboard.getFirstKeyPressedInArray(self.inputCharacters)

      if key then
        if shift then
          key = self.altInputCharacters[key] or key
        end

        self:addCharacter(key)
        G_VirtualKeyboard.close()
      end
    end
  end
end
----------------------------
function CSpeechArea:backspace()
  if not self.isWaitingForTextInput then return end

	local byteoffset = utf8.offset(self.string, -1) -- Find the end of the string
	if byteoffset then
	-- remove the last UTF-8 character.
	 -- string.sub operates on bytes rather than UTF-8 characters, so we couldn't do string.sub(text, 1, -2).
    self.string = string.sub(self.string, 1, byteoffset - 1)

    self:updateCurrentTypedTag()
    G_playSound("keystroke_150_percent", 1, G_Globals.keystrokeVolume)
	end
end
------------------------------------------------------
function CSpeechArea:addCharacter(key)
  if not self.isWaitingForTextInput then return end
  if key == "space" or key == " " then
    if #self.string == 0 then return end
    key = " "
  end

  if self.length == nil or self.length > #self.string then
    self.string = self.string .. key:lower()
    self:updateCurrentTypedTag()
    G_playSound("keystroke", 1, G_Globals.keystrokeVolume)
  end
end
------------------------------------------------------
function CSpeechArea:updateCurrentTypedTag()
  local location = self.game.currentWorldName
  self.currentTypedTag            = ""
  self.currentTypedTagLowerCase   = ""
  self.currentTypedRawInput       = self.string:lower()

  local a = string.lower(self.string)

  local speech = self.speakerKeywordsSeenDictionary[location][self:getSpeakerNameOrGossip()]
  if speech == nil then return end
  local options = {}
  for k, bool_val in pairs(speech) do
    if bool_val then
      local b = k:lower()

      if tools.isSubString(b, a) then
        options[#options + 1] = k
      end
    end
  end

  if #self.currentTypedRawInput == 0 then
    return
  end

  local s = tools.getShortestStringInArray(options, #self.currentTypedRawInput)

  if s then
    self.currentTypedTag            = s
    self.currentTypedTagLowerCase   = s:lower()
  end
end

------------------------------------------------------
function CSpeechArea:createFloatingTag(text, used)
  assert(text ~= nil, "Attempting to create a null tag")
  local tag = {}

  local h_wid = 20 + (G_Globals.mainFont:getWidth(text) / 2) -- Stops us drawing text off the edges of the cloud

  tag.x = love.math.random(-(G_WorldDisplayWidth / 6) + h_wid, (G_WorldDisplayWidth / 6) - h_wid)
  tag.y = -45 -- MAGIC NUMBER! WOOOO!
  tag.text = text .. "?"
  tag.used = used
  tag.life = 1
  self.floatingTags[#self.floatingTags + 1] = tag
end
------------------------------------------------------
local FLOATING_TAG_LIFE = 1
function CSpeechArea:updateFloatingTag(tag, dt)
  tag.life = tag.life - dt / FLOATING_TAG_LIFE
  tag.y = tag.y - dt * 25
end

------------------------------------------------------
function CSpeechArea:getUnusedKeys()
  local unused_keys = {}
  local name = self:getSpeakerNameOrGossip()
  if self.location and self.speakerKeywordsSeenDictionary[self.location] and self.speakerKeywordsSeenDictionary[self.location][name] then
    local seen  = self.speakerKeywordsSeenDictionary[self.location][name]
    local used = self.speakerKeywordsUsedDictionary[self.location][name]
    local used_keys   = tools.getAllKeys(used)

    for _, v in ipairs(used_keys) do
      v = v:lower()
    end

    for k, _ in pairs(seen) do
      local l = k:lower()
      if not used[l] then
        unused_keys[#unused_keys+1] = l
      end
    end
  end

  return unused_keys
end

------------------------------------------------------
function CSpeechArea:updateFloatingTags(dt)
  local name = self:getSpeakerNameOrGossip()

  if self.isWaitingForTextInput then
    self.timeBetweenFloatingTags = self.timeBetweenFloatingTags - 1
    if self.timeBetweenFloatingTags <= 0 then
      self.timeBetweenFloatingTags = MAX_TIME_BETWEEN_FLOATING_TAGS

      local unused_keys = self:getUnusedKeys()

      if #unused_keys > 0 then
        local used = self.speakerKeywordsUsedDictionary[self.location][name]

        self.floatingTagIndex = self.floatingTagIndex + 1
        local tag           = unused_keys[(self.floatingTagIndex % #unused_keys) + 1]
        local tag_used      = used[tag]
        self:createFloatingTag(tag, tag_used)
      end
    end
  end

  -- Update floating tags
  for _, t in ipairs(self.floatingTags) do
    self:updateFloatingTag(t, dt)
  end

  -- Kill dead floating tags
  for i = #self.floatingTags, 1, -1 do
    if self.floatingTags[i].life <= 0 then
      table.remove(self.floatingTags, i)
    end
  end
end
------------------------------------------------------
function CSpeechArea:updateClouds(dt)
  if self.floatingTags and #self.floatingTags > 0 then --and (self.string == nil or self.string == "") then
    self.cloudScale = self.cloudScale + dt * 10
  else
    self.cloudScale = self.cloudScale - dt * 10
  end

  if self.cloudScale <= 0 then self.floatingTags = {} end

  self.cloudScale = math.clamp(self.cloudScale, 0 ,1)

  if self.cloudCircles == nil or #self.cloudCircles == 0 then
    self.cloudCircles = {}
    for i = 1, self.maxCloudCircles do
      local v = {}
      v.life = love.math.random() * self.maxCloudLife
      v.x = love.math.random(-self.cloudWidth/2, self.cloudWidth/2)
      v.y = love.math.random(self.cloudStartY, self.cloudEndY)
      self.cloudCircles[i] = v
    end
  end

  for _, v in ipairs(self.cloudCircles) do
    v.life = v.life - dt

    if v.life <= 0 then
      v.life = self.maxCloudLife
      v.x = love.math.random(-self.cloudWidth/2, self.cloudWidth/2)
      v.y = love.math.random(self.cloudStartY, self.cloudEndY)
    end
  end
end
------------------------------------------------------
function CSpeechArea:drawClouds(x)
  local max_cloud_size = self.maxCloudRadius

  local scale = math.min(self.fraction, self.cloudScale)
  love.graphics.setColor(G_TertiaryColour)

  for _, v in ipairs(self.cloudCircles) do
    local radius = (2 + (math.sin(math.pi * v.life / self.maxCloudLife) * max_cloud_size)) * scale
    love.graphics.circle("fill", x + v.x * scale, self.cloudCenterY + v.y * scale, radius)
  end

  self:setColour(0,0,0,self.fraction)
  for _, v in ipairs(self.cloudCircles) do
    local radius = math.sin(math.pi * v.life / self.maxCloudLife) * max_cloud_size * scale
    love.graphics.circle("fill", x + v.x * scale, self.cloudCenterY + v.y * scale, radius)
  end

  local wid = 200
  local hwid = wid/2

  for _, v in ipairs(self.floatingTags) do
    local col = tools.cloneRGBA(G_PrimaryColour)
    if v.used then
      col = tools.cloneRGBA(G_SecondaryColour)
    end
    col[4] = math.clamp(v.life * 2) * scale
    love.graphics.setColor(col)
    love.graphics.printf(v.text, x + v.x - hwid, self.cloudCenterY + v.y, wid, "center")
  end

  if self.fraction == 1 then
    if G_MouseHandler.hasLabel("CSpeechArea") then
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CSpeechArea", "cloud", {x1 = x-self.width/2, y1 = 60, x2 = x+self.width/2, y2 = 130})
    end
  end

  love.graphics.setColor(1,1,1,1)
end

------------------------------------------------------
function CSpeechArea:draw()                              -- The XY is the base of the main world window,
  if self.fraction <= 0 then return end
  local x = math.floor(math.lerp(0, G_CharacterDisplayWidth, self.game.leftHandUIFraction))
  local y = 0
  local display_width = math.floor(math.lerp(G_Globals.screenWidth, G_Globals.screenWidth - G_CharacterDisplayWidth, self.game.leftHandUIFraction))
  local mid_x = math.floor(math.lerp(display_width/2, G_CharacterDisplayWidth + display_width/2, self.game.leftHandUIFraction))
  local hw = math.floor(self.width / 2)
  local kludge_x = 8
  local sx = mid_x - hw + kludge_x
  self:drawClouds(mid_x + kludge_x)

  -- print previous topics discussed
  local px = x
  if self.game.leftHandUIFraction == 0 then
    px = px + 85
  end

  self:drawPreviousTopicsDiscussed(px, y)
  y = y + 160 - (FADE_Y_OFFSET * (1 - self.fraction))
  y = math.floor(y)
  self:setColour(0,0,0,0.8)
  love.graphics.rectangle("fill", sx, y, self.width, self.height+1, 5, 5)
  love.graphics.setColor(G_SecondaryColour)
  love.graphics.rectangle("line", sx, y, self.width, self.height+1, 5, 5)

  self.cloudCenterY = y - self.maxCloudRadius + 14

  if self.fraction == 1 then
    if G_MouseHandler.hasLabel("CSpeechArea") then
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CSpeechArea", "box", {x1 = sx, y1 = y-G_Globals.panelTitleBoxDepth, x2 = sx + self.width, y2 = y + self.height + self.choiceHeight})
      G_MouseHandler.addRegionWithLabelSubLabelAndRect("CSpeechArea", "keyboard_toggle", {x1 = _keyboardIconX, y1 = _keyboardIconY, x2 = _keyboardIconX + _keyboardIconWidth*2, y2 = _keyboardIconY + _keyboardIconHeight*2})
    end
  end

  self.textBox:draw(sx + 2, y + 2, self.fraction)  -- Self.x and self.y are the offsets from this window

  self:setColour(0,0,0,0.8)
  love.graphics.rectangle("fill", sx, y + self.height+1, self.width, self.choiceHeight)
  love.graphics.setColor(G_SecondaryColour)
  love.graphics.rectangle("line", sx, y + self.height+1, self.width, self.choiceHeight, 5, 5)

  local x2 = sx + 4
  local y2 = y + self.height+6
  local wid = self.width
  local x3 = (sx + self.width/2) - wid/2
  local y3 = y2 + 29

  if self.showInputArea then
    -- Draw the backing text input suggesting what the word will be if you press return
    love.graphics.setColor(G_SecondaryColour)

    local unused_keys = self:getUnusedKeys()

    local s = self.currentTypedTagLowerCase
    local str = ""
    if self.string == "" then
      love.graphics.setColor(G_PrimaryColour)
      if G_JoystickOn then
        if unused_keys and #unused_keys > 0 then
          str = "輸入關鍵字，或按 " .. G_JoystickToGlyph("ButtonLB") .. " 選擇詞雲字詞"
        else
          str = "輸入關鍵字，或按 " .. G_JoystickToGlyph("Escape") .. " 結束對話"
        end
      elseif G_MouseHandler.mouseOn then
        if unused_keys and #unused_keys > 0 then
          str = "輸入關鍵字，或按 Tab / " .. G_JoystickToGlyph("LMB") .. " 點擊詞雲選擇字詞"
        else
          str = "輸入關鍵字，或按 " .. G_JoystickToGlyph("RMB") .. " 結束對話"
        end
      else
        if unused_keys and #unused_keys > 0 then
          str = "輸入關鍵字，或按 Tab 選擇詞雲字詞"
        else
          str = "輸入關鍵字，或按 Escape 結束對話"
        end
      end
    else
      local no_tab_complete_available = (self.string and #self.string == 0) or (self.currentTypedTag and #self.string == #self.currentTypedTag)

      if no_tab_complete_available then
        if G_MouseHandler.mouseOn then
          str = "Tab = 詞雲字詞，Enter/" .. G_JoystickToGlyph("LMB") .. " = 發言"
        elseif G_JoystickOn then
          str = G_JoystickToGlyph("CompleteWord") .. " = 詞雲字詞，" ..  G_JoystickToGlyph("CompleteSpeech") .. " = 發言"
        else
          str = "Tab = 詞雲字詞，Enter/E = 發言"
        end
      else
        if G_MouseHandler.mouseOn then
          str = "Tab = 自動補全，Enter/" .. G_JoystickToGlyph("LMB") .. " = 發言"
        elseif G_JoystickOn then
          str = G_JoystickToGlyph("CompleteWord") .. " = 自動補全，" ..  G_JoystickToGlyph("CompleteSpeech") .. " = 發言"
        else
          str = "Tab = 自動補全，Enter/E = 發言"
        end
      end
    end

    -- Draw a little strip of black under the hint text
    love.graphics.setColor(0,0,0,0.7)
    love.graphics.rectangle("fill", x3, y3-3, wid, 24)

    -- Draw the key hint text
    love.graphics.setColor(G_PrimaryColour)
    love.graphics.printf(str,  x3, y3-3, wid, "center")

    love.graphics.setColor(G_SecondaryColour)

    love.graphics.printf(s,  x2, y2, self.width, "left")

    love.graphics.setColor(G_PrimaryColour)
    if self:isTypedStringAKnownKeyword() then
      if G_Options.photosensitivity then
        love.graphics.setColor(1,1,1,1)
      else
        local col = G_getStrobeColour(STROBE_WHITE_BLUE_X, G_Frame / 20)
        if col then love.graphics.setColor(col) end
      end
    end

    local col = {1,1,1,1}
    if  math.ceil(G_Frame / 20) % 2 == 1 then -- Using G_Frame here because there is no G_FixedFrame until we get to G_stateGame-
      col = {1,1,1,0}
    end

    self.inputText:set({self.string, col, "_"})
    love.graphics.draw(self.inputText, x2, y2)
  else
    -- Draw a little rectangle and a hint of what keys to press
    love.graphics.setColor(0,0,0,0.7)
    love.graphics.rectangle("fill", x3, y3-3, wid, 28)

    love.graphics.setColor(G_PrimaryColour)

    local input = "Enter = "
    if G_JoystickOn then
      input = G_JoystickToGlyph("CompleteSpeech") .. " = "
    elseif G_MouseHandler.mouseOn then
      input = "Enter/" .. G_JoystickToGlyph("LMB") .. " = "
    end

    if self.closeAfterClick then
      love.graphics.printf(input .. "再見！", x3, y3, wid, "center")
    else
      love.graphics.printf(input .. "繼續", x3, y3, wid, "center")
    end
  end

  if self.speakerDisplayName then
    local name = "" .. self.speakerDisplayName
    if self.speakerDisplayName == "Nevin" and not self.properties["saidNevin"] then
      name = "貝殼"
    end

    if self.speakerDisplayName == "Roche" and not self.properties["admittedRoche"] then
      name = "隱士"
    end
    local speaker_title_box_height = 22
    self:setColour(0,0,0,0.8)
    love.graphics.rectangle("fill", sx, y-speaker_title_box_height, self.width, speaker_title_box_height)
    love.graphics.setColor(G_PrimaryColour)
    love.graphics.printf(name, sx+4, y-speaker_title_box_height-1, self.width/2, "left")
  end

  self:setColour(1,1,1,1)

  if not G_VirtualKeyboard.isOpen() and G_MouseHandler.mouseOn and not G_JoystickOn then
    love.graphics.draw(G_KeyboardIcon, _keyboardIconX, _keyboardIconY, 0, 2, 2)
  end

  G_drawExitButtonOnPanel("CSpeechArea")
  love.graphics.setColor(1, 1, 1, 1)
end

------------------------------------------------------
function CSpeechArea:isTypedStringAKnownKeyword()
--  self.string = self.string:gsub('%W','') -- Remove all non-alphanumerics'
  self.string = tools.sanitiseString(self.string, G_Globals.supportedCharacters)
  local a = string.lower(self.string)
  local speech = self.speakerKeywordsSeenDictionary[self.game.currentWorldName][self:getSpeakerNameOrGossip()]
  if speech == nil then return false end

  for k, bool_val in pairs(speech) do
    if bool_val then
      local b = k:lower()

      if a == b then
        return true
      end
    end
  end
  return false
end

------------------------------------------------------
function CSpeechArea:setColourIndex(index)
  self:setColour(unpack(colourList[index]))
end
------------------------------------------------------
function CSpeechArea:setColour(r,g,b,a)
  love.graphics.setColor(r,g,b,a * self.fraction)
end

------------------------------------------------------
function CSpeechArea:clearInputText()
  self.string = ""
  self.currentTypedTag          = ""
  self.currentTypedTagLowerCase = ""
  self.currentTypedRawInput     = ""
  self.currentChoiceResponseChosen = "" -- default all choices to 'No'
end

------------------------------------------------------
function CSpeechArea:setNoCommentResponse(location, is_livestock)
  self.speakerUniqueName = "Unknown"
  self.currentLineSet = {G_Globals.noCommentResponse}

  if is_livestock then
    local data = self.game.actorManager.actorData[self.speakerDisplayName]
    if data and data.ambientStrings then
      G_PreRandomFunctionName = "setNoCommentResponse"
      self.currentLineSet = {tools.getRandomArrayEntryUsingToolRandom(data.ambientStrings)}
    end
  end

  self.summaryJustShown = true
  self.closeAfterClick = true
  self.textBox:setText(self.currentLineSet[1])
  if not self.isLivestock then self.game:animalCrossingSpeech(self.currentLineSet[1], self.isMasc, self.speakerID) end

  self.showInputArea = false
end

------------------------------------------------------
function CSpeechArea:setEndgameResponse(location, is_livestock)
  self.speakerUniqueName = "Unknown"

local options = {
    "好亮！這難道是……『太陽』？",
    "天上這顆燃燒的球體是什麼？",
    "我好害怕！沒有神明我們該怎麼辦？",
    "世界末日了嗎？我搞不懂！",
    "好溫暖！怎麼會這樣？",
    "我的夢境消失了！我該怎麼知道要信仰誰？",
    "我的神明在哪裡？我聽不到祂的聲音了！",
    "我的天賦……我的天賦怎麼了？",
    "我現在覺得好孤單。還有誰會守護我們？",
    "琥珀……我聽說琥珀消失了！",
    "我……不明白發生了什麼事。",
    "這是怎麼回事？",
    }

  if self.game:getCalendar().isNight() then
    options = {
      "這不是原本的月亮！",
      "這是新月嗎？",
      "我不認識天上的這個東西！",
      "我的眼睛……好刺眼！這怎麼會是夜晚？",
      "我的夢！我的夢去哪裡了？",
      "神明拋棄我們了嗎？",
      "你……你知道我的夢去哪了嗎？",
      "我們到底怎麼了？",
      "世界要毀滅了嗎？",
      "等『太陽』升起時，會把我們全都燒光嗎？",
      "沒有琥珀了……這將會改變一切！"
    }
  end

  self.currentLineSet = {tools.getRandomMemberUsingNormalRandom(options)}

  if is_livestock then
    local data = self.game.actorManager.actorData[self.speakerDisplayName]
    if data and data.ambientStrings then
      G_PreRandomFunctionName = "setNoCommentResponse"
      self.currentLineSet = {tools.getRandomArrayEntryUsingToolRandom(data.ambientStrings)}
    end
  end

  self.summaryJustShown = true
  self.closeAfterClick = true
  self.textBox:setText(self.currentLineSet[1])
  if not self.isLivestock then self.game:animalCrossingSpeech(self.currentLineSet[1], self.isMasc, self.speakerID) end

  self.showInputArea = false
end

------------------------------------------------------
function CSpeechArea:showIgnoranceText()
 local dunnos =
  {
    "(Silence)",
    "(No response)",
    "(No reply)",
  }

  G_PreRandomFunctionName = "showIgnoranceText"
  local rand = tools.getRandomArrayEntryUsingToolRandom(dunnos)
  self.textBox:setText(rand) -- Show this right now
  if not self.isLivestock then self.game:animalCrossingSpeech(rand, self.isMasc, self.speakerID) end
  self:clearInputText()
  self.isWaitingForTextInput  = false
  self.showInputArea          = false -- Just close with 'bye'
  self.currentLineSet = {self.lastShownText}
end

------------------------------------------------------
function CSpeechArea:showCommonGossipText(str)
  if self.speakerDisplayName == "Nevin" or self.speakerDisplayName == "Elwed" or self.speakerDisplayName == "Roche" or self.speakerDisplayName == "hermit" then
    return false
  end

  local gossip = nil
  local rand = nil
  local a = self.game.actorManager:getActorWithUniqueName(self.speakerUniqueName)
  if a then
    if str == "name" then rand = "I am " .. self.speakerDisplayName .. "." goto exit end -- Show this right now

    if self.game.currentWorldData and self.game.currentWorldData.displayName then
      if str == "where am i"  then rand = "You're in " .. self.game.currentWorldData.displayName .. "." goto exit end
      if str == "where am i?" then rand = "You're in " .. self.game.currentWorldData.displayName .. "." goto exit end
      if str == "where"       then rand = "You're in " .. self.game.currentWorldData.displayName .. "." goto exit end
      if str == "where?"      then rand = "You're in " .. self.game.currentWorldData.displayName .. "." goto exit end
      if str == "location"    then rand = "You're in " .. self.game.currentWorldData.displayName .. "." goto exit end
      if str == "location?"   then rand = "You're in " .. self.game.currentWorldData.displayName .. "." goto exit end
    end

    if str == "job" then
      local role = a:getDisplayRoleName()
      if role then
        local job = string.sub(role, 3, -2)
        if job ~= "villager" then
          rand = "My primary job is '" .. job .. "'."
          goto exit-- Show this right now
        end
      end

      rand = tools.getRandomArrayEntryUsingToolRandom({"Not much.", "(shrugs)", "Villaging.", "This and that.", "Trying to look useful.", "Living.", "Not being eaten."})
      goto exit-- Show this right now
    end
  end

  gossip = G_Strings.commonGossip[str]
  if gossip == nil then return false end
  G_PreRandomFunctionName = "showCommonGossipText"
  if type(gossip) ~= "table" then gossip = {gossip} end
  rand = tools.getRandomArrayEntryUsingToolRandom(gossip)

  ::exit::
  self.textBox:setText(rand) -- Show this right now
  if not self.isLivestock then self.game:animalCrossingSpeech(rand, self.isMasc, self.speakerID) end
  self:clearInputText()
  self.currentLineSet = nil-- {self.lastShownText}
  self.isWaitingForTextInput = true
  return true
end
------------------------------------------------------
function CSpeechArea:doesSpeakerAtLocationHaveResponseToInput(speaker, location, input)
  assert(input, "This needs a string!")
  input = string.lower(input)
  local words = self.speakerKeywords[location][speaker]
  if words == nil then return false end
  for i, word in ipairs(words) do
    if word:lower() == input then
      return true
    end
  end
end


------------------------------------------------------
function CSpeechArea:vkConfirmFunction()
  if (self.string and #self.string > 0) or not self.showInputArea then
    self:sayCurrentWord()
  end
end

------------------------------------------------------
function CSpeechArea:talkTo(name, display_name, is_livestock)
  G_MouseHandler.eatClick(1)

  if not is_livestock then
    self.game:tutorial("speech")
  end

  if self.game.currentWorldName == "Moon-upon-Thoss" then
    if name == "priest6" and self.properties["black_eye_stone"] then
      self.game:tutorial("hidden_cues")
    elseif self.properties.priestOfBalanceMentionedRelics and (name == "priest1" or name == "priest2" or name == "priest3" or name == "priest4" or name == "priest5") then
      self.game:tutorial("say_relics")
    end
  end
  self.speakerUniqueName  = name or self.speakerUniqueName
  self.speakerDisplayName = display_name or self.speakerDisplayName

  self.isLivestock = is_livestock

  self.location = self.game.currentWorldName

  local a = self.game.actorManager:getActorWithUniqueName(self.speakerUniqueName)

  if a then
    self.speakerID = a.ID
    if a.gender then
      self.isMasc = false
      if a.gender == "male" then
        self.isMasc = true
      end
    end

    if a.villageName then
      self.location = a.villageName
    end
  end

  self.chosenTagIndex = 1
  self.floatingTagIndex = 1
--  love.keyboard.setKeyRepeat(false)

  self:updateKeywordsWithVillagerNames(self.location) -- Go through all the existing keywords and remove things like 'villager1'
--  self.x = x or self.x
--  self.y = y or self.y

  self.gossips = self.speakerDialogueSets[self.location][self.speakerUniqueName] == nil

  --------------------------------------------------------------------------------
  if self.closeAfterClick
  or (self.isWaitingForTextInput and self.currentTypedRawInput == "") then
    self.closeAfterClick = false

    self:clearInputText()

    self:setCurrentConversationAsSeenIfFlagSet(self.location, self.speakerUniqueName)

    self.currentDialogueDataLine  = nil
    self.currentLineSet = {}
    self:close()
    return
  end

  --------------------------------------------------------------------------------
  self:open()

  if self.speakerUniqueName == nil then
    self:setNoCommentResponse(self.location)
    return
  end

  if is_livestock then
    self:setNoCommentResponse(self.location, true)
    LogInfo("No comment line for livestock")
    self:performEndFunction()
    return
  end

  if self.game:hasKilledGods() and self.speakerUniqueName ~= "archon1" and not (self.location == "Roche" and self.speakerUniqueName == "villager1") then
    self:setEndgameResponse(self.location)
    self:performEndFunction()
    return
  end

  --------------------------------------------------------------------------------
  -- If you've entered this conversation and haven't got dialogue set up, do it here
  local has_no_lines = self.speakerDialogueSets[self.location][self.speakerUniqueName] == nil
  if has_no_lines and not self.gossips then
    self:setNoCommentResponse(self.location)
    self:performEndFunction()
    return
  end
  local use_gossip = has_no_lines and self.gossips

  --------------------------------------------------------------------------------
  -- if you've a bunch of text you're saying, continue saying that.
  if self.currentLineSet ~= nil and #self.currentLineSet > 0 then
    goto show_next_line
  end

  --------------------------------------------------------------------------------
  -- Check if it's time to input something
  if self.isWaitingForTextInput then
    -- Check if we have a response to this. If not
    if self.location and self.speakerUniqueName and self.currentTypedRawInput then
      local lower = self.currentTypedRawInput:lower()
      if self.currentTypedTag == "" then
        if not self:doesSpeakerAtLocationHaveResponseToInput(self.speakerUniqueName, self.location, lower) then
          if self.speakerUniqueName ~= "archon1" and self:showCommonGossipText(lower) then
            return
          end
        end
      end
    end

    if self:cleanupAndGoToLineBasedOnInputString(self.location) then
      if #self.currentLineSet ~= nil and #self.currentLineSet > 0 then
        self:clearInputText()
        self.isWaitingForTextInput = false
        goto show_next_line
      end
    else -- No idea whay you're talking about
      self:showIgnoranceText()
      return
    end
  end
  --------------------------------------------------------------------------------
  -- If you've no lines then find some!
  if self.currentDialogueDataLine == nil then
    if self:haveNotSpokenToThisCharacter(self.location, self.speakerUniqueName) then
      if use_gossip then
        self:setUnseenLineDataOfFirstConditionsMet(self.location, "gossip")
      else
        self:setUnseenLineDataOfFirstConditionsMet(self.location, self.speakerUniqueName)
      end

      if self.currentDialogueDataLine == nil then
        if self.speakerUniqueName then
          LogInfo("Talking to new character: " .. self.speakerUniqueName)
        end

        if use_gossip then
          self:setLinesBasedOnGossip(self.location, self.speakerUniqueName)
        else
          self:setFirstLinesBasedOnName(self.location, self.speakerUniqueName)
        end
      end

      if self.currentDialogueDataLine then
        self.hasSpokenToThisCharacter[self.location][self.speakerUniqueName] = true
      end
    else
      if use_gossip then
        self:setUnseenLineDataOfFirstConditionsMet(self.location, "gossip")
      else
        LogInfo("Talking to character again: " .. self.speakerUniqueName)
        self:setUnseenLineDataOfFirstConditionsMet(self.location, self.speakerUniqueName)
      end
    end
  end

  ----------------------------------------------------------------
  -- Still not found a line, so default to the base line for this character
  if self.currentDialogueDataLine == nil then
    if use_gossip then
      self:setLinesBasedOnGossip(self.location, self.speakerUniqueName)
    else
      self:setFirstLinesBasedOnName(self.location, self.speakerUniqueName)
    end
  end
  ----------------------------------------------------------------
  -- Still not found a line, so default to 'no comment'
  if self.currentDialogueDataLine == nil then
    self:setNoCommentResponse(self.location)
--    print("End function 5")
    self:performEndFunction()
    return
  end

  ----------------------------------------------------------------
  -- If we got a new, valid data set
  if self.currentDialogueDataLine ~= nil then -- Record this for later
    self.speakerLastLineIDSeen[self.location][self.speakerUniqueName] = self.currentDialogueDataLine.ID
    if self.speakerLineIDTotallyFinishedDictionary[self.location][self.speakerUniqueName] == nil then self.speakerLineIDTotallyFinishedDictionary[self.location][self.speakerUniqueName] = {} end
    if self.speakerLineIDTotallyFinishedDictionary[self.location][self.speakerUniqueName][self.currentDialogueDataLine.ID] then
      self:setSummaryLine(self.location, self.speakerUniqueName)
    end
  end

  ------------------------------------------------------
  ::show_next_line::
  if self.currentDialogueDataLine ~= nil and self.currentLineSet ~= nil and #self.currentLineSet > 0 then
    self.lastShownText    = "" .. self.currentLineSet[1]
    local text            = "" .. self.currentLineSet[1]

    table.remove(self.currentLineSet, 1) -- Remove the line you've just seen

    -- If this was the last line of the set, do the following...
    if #self.currentLineSet == 0 then
      if self.speakerLineIDTotallyFinishedDictionary[self.location][self.speakerUniqueName][self.currentDialogueDataLine.ID] ~= true then
        self.speakerLineIDTotallyFinishedDictionary[self.location][self.speakerUniqueName][self.currentDialogueDataLine.ID] = true
        self:addKeywordsSeenInTextWithID(self.location, self.currentDialogueDataLine.ID)

        if self.addedPropertiesForData[self.currentDialogueDataLine.ID] ~= true then -- Only alter for the body text, not the summary
          self.addedPropertiesForData[self.currentDialogueDataLine.ID] = true
          self:addPropertiesFromLine(self.currentDialogueDataLine)
        end

        -- Is this box the final box in the set?
        self:addNotesFromLine(self.currentDialogueDataLine)
--        print("End function 6")
        self:performEndFunction()
      end

      --  NEW: ensure the line is added to 'ones we no longer want to see'
      if self.currentDialogueDataLine.removeWhenSeen == "Y" then
        self.speakerLineIDsSeen[self.currentDialogueDataLine.location][self.currentDialogueDataLine.speaker][self.currentDialogueDataLine.ID] = true
      end
    end

    text = self:replaceVillagerTagsWithNames(self.location, text) -- relies on the "addKeywordsSeenInTextWithID" above
    self.textBox:setText(text)
    if not self.isLivestock then self.game:animalCrossingSpeech(text, self.isMasc, self.speakerID) end

    ------------------------------------------------------
    if use_gossip then self.showInputArea = false end
  else
    self:close()
    return
  end
  self.showInputArea = false
  if #self.currentLineSet == 0 then
    -- Set the box up for typing in responses
    self.showInputArea = true
    self.isWaitingForTextInput = true
  end
end

------------------------------------------------------
function CSpeechArea:replaceVillagerTagsWithNames(location, text)
  local col = "{white}"
  local keywords = self.speakerKeywordsSeenDictionary[location][self:getSpeakerNameOrGossip()]

  for id, display_name in pairs(self.game.villageSim.currentAndPastResidents[location]) do
    if keywords ~= nil and keywords[display_name:lower()] then
      col = "{col1}"
    end

    text = tools.replaceString(text, id, col .. display_name .. "{white}")
  end
  return text
end

------------------------------------------------------
function CSpeechArea:cleanupAndGoToLineBasedOnInputString(location)
  local ret = false

  local input = self.string -- self.currentTypedTag
  if input == nil or input == "" then input = self.currentTypedRawInput end

  local original_tag_response = nil
  local name = self.speakerUniqueName
  if self.gossips then name = "gossip" end
  local words = self.speakerKeywords[location][name]
  if words ~= nil then
    for _, word in ipairs(words) do
      if word:lower() == input then
        original_tag_response = word
        break
      end
    end
  end

  if original_tag_response then
    local lower = original_tag_response:lower()
    if self:setDataAndLinesFromTag(location, name, original_tag_response) then
--      self:performEndFunction()
      self.showResponseChoices = false

      if self.speakerKeywordsUsedDictionary[location] and self.speakerKeywordsUsedDictionary[location][name] then
        self.speakerKeywordsUsedDictionary[location][name][lower] = true -- Add to the list of tags the player has used
        self.speakerKeywordsSeenDictionary[location][name][lower] = true -- Add to the list of tags the player has seen
      end

      ret = true
    end
  end

  self:clearInputText()

  return ret
end
------------------------------------------------------
function CSpeechArea:performStartFunction()
  local data = self.currentDialogueDataLine.funcData
  if type(data) ~= "table" then data = {data} end
  CSpeechArea[self.currentDialogueDataLine.startFunc](self, data)
end

------------------------------------------------------
function CSpeechArea:performEndFunction()
  if self.currentDialogueDataLine and self.currentDialogueDataLine.endFunc ~= nil then
    local data = self.currentDialogueDataLine.funcData
    if type(data) ~= "table" then data = {data} end
    local fn = self.currentDialogueDataLine.endFunc
    assert(fn, "No function exists with name " .. self.currentDialogueDataLine.endFunc)
    CSpeechArea[fn](self, data)
  end
end

------------------------------------------------------
function CSpeechArea:setSummaryLine(location, name)
  local l = self.speakerLastLineIDSeen[location][name]
  if l ~= nil then
    if not tools.isStringBlank(self.allDialogue[l].summary) then
      self:addKeywordsSeenInSummaryTextWithID(location, self.allDialogue[l].ID)
      self.currentLineSet = {self.allDialogue[l].summary}
    else
      self.currentLineSet = tools.deepcopy(self.allDialogue[l].dialogueSet)
    end
  end

  if #self.currentLineSet == 0 then
    local d = nil
    for _, v in ipairs(self.allDialogue) do
      if v.location == location and v.speaker == name and v.keyword == nil then
        d = v
        break
      end
    end

    if d then
      if d.summary and not tools.isStringBlank(d.summary) then
        self.currentLineSet = {d.summary}
      elseif d.dialogueSet then
        self.currentLineSet = tools.deepcopy(d.dialogueSet)
      end
    end
  end

  if #self.currentLineSet > 0 then
    self.summaryJustShown = true
  end
end

------------------------------------------------------
function CSpeechArea:areAllConditionsMet(data)
  if data.conditions == nil then return true end
  local conds        = data.conditions
  if type(conds) ~= "table" then conds = {conds} end
  local successes = 0

  for _, v in ipairs(conds) do
    if self:compareConditionAndProperty(v) then
      successes = successes + 1
    end
  end
  return successes == #conds
end
------------------------------------------------------
--- Looks through the current speech set for words you've not seen
--- and moves the index of the next cloud word to the first one it finds
function CSpeechArea:updateFloatingTagToThisConversation(line_data)
  if line_data then
    local current_words = self.speechKeywords[line_data.ID]
    if current_words and current_words[1] then
      local unused_keys = self:getUnusedKeys()
      for i, v in ipairs(unused_keys) do
        if v == current_words[1]:lower() then
          self.floatingTagIndex = i -- Okay! This tag in this conversation hasn't been seen! Make it the priority!
          return
        end
      end
    end
  end
end

------------------------------------------------------
function CSpeechArea:setUnseenLineDataOfFirstConditionsMet(location, name)
  local speaker_data = self.speakerDialogueSets[location][name]
  if speaker_data == nil then
    return
  end

  local data_list = {}
  for _, data in ipairs(speaker_data) do
    if self.speakerLineIDsSeen[location][name][data.ID] ~= true then -- Only bother with lines I haven't already seen
      local successes = 0

      if name ~= "gossip" and data.keyword == nil and data.conditions == nil then -- First time speaking
        self.currentDialogueDataLine = data
        self.currentLineSet  = tools.deepcopy(self.currentDialogueDataLine.dialogueSet)

        self:updateFloatingTagToThisConversation(self.currentDialogueDataLine)
        return
      end

      if data.conditions ~= nil and data.keyword == nil then
        local conds        = data.conditions
        if type(conds) ~= "table" then conds = {conds} end

        for _, v in ipairs(conds) do
          if self:compareConditionAndProperty(v) then
            successes = successes + 1
          end
        end
        if successes == #conds then
          if data.keyword == nil then -- If this is a first line with a new stranger...
            self.currentDialogueDataLine = data
            self.currentLineSet  = tools.deepcopy(self.currentDialogueDataLine.dialogueSet)
            self:updateFloatingTagToThisConversation(self.currentDialogueDataLine)
            break
          end
          data_list[#data_list+1] = data
        end
      end
    end
  end

  if #data_list > 0 then
    local index = 1
    if name == "gossip" then
      if self.speakerDisplayName then
        local speaker = self.game.actorManager:getActorWithDisplayName(self.speakerDisplayName)
        assert(speaker, "No villager found with display name: " .. self.speakerDisplayName)
        index = 1 + (speaker.ID % #data_list)
        LogInfo("Gossip index: " .. index .. "/" .. #data_list)
      end
    end
    self.currentDialogueDataLine  = data_list[index]
    self.currentLineSet           = tools.deepcopy(self.currentDialogueDataLine.dialogueSet)
    self:updateFloatingTagToThisConversation(self.currentDialogueDataLine)
  end
end
------------------------------------------------------
function CSpeechArea:compareConditionAndProperty(v)
  local key = nil
  local comp_eq = nil
  local comp_gr = nil
  local comp_le = nil
  local comp_ne = nil

  local properties = tools.deepcopy(self.properties)

  -- Equal
  key, comp_eq = unpack(tools.splitString(v, "="))
  comp_eq = tools.stringToBool(comp_eq)
  if comp_eq ~= nil and properties[key] ~= nil then
    if properties[key] == comp_eq then
      return true
    else
      return false
    end
  end

  -- Greater than
  key, comp_gr = unpack(tools.splitString(v, ">"))
  comp_gr = tools.stringToBool(comp_gr)
  if comp_gr ~= nil and properties[key] ~= nil then
    if properties[key] > comp_gr then
      return true
    else
      return false
    end
  end

  -- Less than
  key, comp_le = unpack(tools.splitString(v, "<"))
  comp_le = tools.stringToBool(comp_le)
  if comp_le ~= nil and properties[key] ~= nil then
    if properties[key] < comp_le then
      return true
    else
      return false
    end
  end

  -- Not equal to
  key, comp_ne = unpack(tools.splitString(v, "!")) -- If valid, then
  comp_ne = tools.stringToBool(comp_ne)
  if comp_ne ~= nil then
    if properties[key] ~= nil then
      if properties[key] ~= comp_ne then
        return true
      end
    else
      return true -- This is a 'tacit' "Is not equal to this value" because it doesn't exist.
    end
    return false
  end

  -- A simple '!thing' statement
  if v:sub(1, 1) == "!" then
    key = v:sub(2) -- get everything after the '!'
    if key == nil or properties[key] == nil or properties[key] == 0 then
      return true
    end
  end

  -- Okay, this check is simply to see if the varible exists in any form that isn't null or zero!
  if properties[v] and properties[v] ~= 0 then
    return true
  end

  return false
end

------------------------------------------------------
-- property changes in the text are in lists separated by ";"
-- e.g. Nedtalked:1;NedSeenYou:false;NedLikesYou
-- the thing after the ":" can be a number, a string, a bool or nothing (meaning "true")
function CSpeechArea:addPropertiesFromLine(line)
  if line.propertiesToSetAfterAllDialogue ~= nil then
    local props = line.propertiesToSetAfterAllDialogue
    if type(props) ~= "table" then props = {props} end -- If you arranged the data in ";" separated sections, it will come out as a table. If not, we need to convert the value
    for _, prop in ipairs(props) do
      local done = false
      prop = tools.trimLeadingAndTrailingSpaces(prop)
      local s = tools.splitString(prop, "=")
      if #s == 2 then
        if tonumber(s[2]) ~= nil then
          self.properties[s[1]] = tonumber(s[2])
        else
          if s[2] == "true" then
            self.properties[s[1]] = true
          elseif s[2] == "false" then
            self.properties[s[1]] = false
          elseif type(s[2]) == "string" then
            self.properties[s[1]] = s[2]
          else
            self.properties[s[1]] = true
          end
        end
        done = true
      end

      s = tools.splitString(prop, "+")
      if #s == 2 then
        self.properties[s[1]] = (self.properties[s[1]] or 0) + tonumber(s[2])
        done = true
      end

      s = tools.splitString(prop, "-")
      if #s == 2 then
        self.properties[s[1]] = (self.properties[s[1]] or 0) - tonumber(s[2])
        self.properties[s[1]] = math.max(self.properties[s[1]], 0)
        done = true
      end

      if not done then
        self.properties[s[1]] = true
      end
    end
  end
end

------------------------------------------------------
function CSpeechArea:updateAllTownFactionPopularity(tag)
  local fs = self.game:getVillageSim().factionStanding
  for god, props in pairs(G_Globals.factionImprovingProperties) do
    if props then
      for _, v in ipairs(props) do
        if v == tag and self.game.speechArea.properties[v] then
          for _, world in ipairs(self.game:getWorldData()) do
            if world.god and world.god == god then
              local f = fs[world.name]
              f = math.min(1, f + G_Globals.factionStandingImprovementPerSpecificProperty)
              fs[world.name] = f
            end
          end
        end
      end
    end
  end
end
------------------------------------------------------
function CSpeechArea:setProperty(tag, value)
  local old_value = self.properties[tag]
  self.properties[tag] = value

  -- If there's a tutorial with the same name as this tag, show it
  local tuts = self.game:getTutorials()
  local tut = tuts.data[tag]
  if tut then
    self.game:tutorial(tag)
  end

  if tag == "hasKilledGods" and value ~= 0 and value ~= false then
    self.game.actorManager.player.powers = {}
  end

  -- Look out for tags that suddenly become 'positive'
  if old_value == 0 or old_value == nil and self.properties[tag] then
    self:updateAllTownFactionPopularity(tag)
  end
end

------------------------------------------------------
function CSpeechArea:clearProperty(tag)
  self.properties[tag] = nil
end

------------------------------------------------------
function CSpeechArea:addToProperty(tag, value)
  if self.properties[tag] == nil then self.properties[tag] = 0 end
  if tonumber(self.properties[tag]) then
    self.properties[tag] = math.max(0, self.properties[tag] + value)
  else
    error("Attempt to add to a non-numeric property")
  end
end

------------------------------------------------------
function CSpeechArea:isPropertyNonZero(tag)
  local v = self.properties[tag]
  if v == nil or v == 0 then return false end
  return true
end

------------------------------------------------------
function CSpeechArea:addNotesFromLine(line)
  local notes = line.noteForRecap
  if notes ~= nil then
    for id, display_name in pairs(self.game.villageSim.currentAndPastResidents[line.location]) do
      notes = tools.replaceString(notes, id, display_name)
    end

    local note = self.game:addNote(self.speakerDisplayName, line.location, notes, line.tagForNote, line.overwriteTag)

    if note then
 --     self.game:showDelayedAlertBox("New Note added with tag:\n- {col2}" .. note.tag .. "{white}.", nil, nil, 320)
      self.game:addText("New Note added with tag:\n- {col2}" .. note.tag .. "{white}.")
    end
  end
end
------------------------------------------------------
function CSpeechArea:highlightYes()
  self.currentChoiceResponseChosen = "Yes"
end

------------------------------------------------------
function CSpeechArea:highlightNo()
  self.currentChoiceResponseChosen = "No"
end

------------------------------------------------------
function CSpeechArea:setCurrentConversationAsSeenIfFlagSet(location, speaker)
  if self.currentDialogueDataLine and self.currentDialogueDataLine.removeWhenSeen == "Y" then
    self.speakerLineIDsSeen[location][speaker][self.currentDialogueDataLine.ID] = true
  end
end

------------------------------------------------------
function CSpeechArea:setDataAndLinesFromTag(location, speaker, keyword)
  if keyword == nil then
    self.currentDialogueDataLine = nil
    self.currentLineSet = {}
    return false
  end

  -- Swap tags based on actual names with tags used for indexing responses
  local original_keyword = "" .. keyword -- Record this in case a specifically named person turns up as a keyword! e.g. 'Shell'. We don't want that being swapped for 'villager3'

  for k, v in pairs(self.game.villageSim.currentAndPastResidents[location]) do
    if v == keyword then  -- Yep, this is referencing a villager by name. E.g. the player has asked about 'Mary', who could be a villagr with tag 'villager2'
      keyword = k         -- get the tag instead, because the dialogue spreadsheet only uses tags like 'villager2' etc, not uniqueNames.
    end
  end

  for _, v in pairs(self.allDialogue) do
    if v.location == location and v.speaker == speaker and (v.keyword == keyword or v.keyword == original_keyword) then
      if self:areAllConditionsMet(v) then
        self.currentDialogueDataLine = v
        self.currentLineSet = tools.deepcopy(self.currentDialogueDataLine.dialogueSet)

        if self.currentDialogueDataLine.startFunc ~= nil then self:performStartFunction() end

        return true
      end
    end
  end

  -- Not all conditions are met
  return false
end
------------------------------------------------------
function CSpeechArea:setFirstLinesBasedOnName(location, name)
  for _, v in pairs(self.allDialogue) do
    if v.location == location and v.speaker == name and v.keyword == nil and v.conditions == nil then
      self.currentDialogueDataLine          = v -- Get the 'primary' line (the one with the ID the same as the character name)
      self.currentLineSet                   = tools.deepcopy(self.currentDialogueDataLine.dialogueSet)
      break
    end
  end
end

------------------------------------------------------
-- Gossip lines are usually numerous, and do not require any conditions
-- This chooses from amongst lines spoken by 'gossip' without a keyword
-- With normal lines, these would be the introductory line
function CSpeechArea:setLinesBasedOnGossip(location, name)
  local lines = {}
  for _, v in pairs(self.allDialogue) do
    if v.location == location and v.speaker == "gossip" and v.keyword == nil then
      lines[#lines+1] = v
    end
  end

  if #lines > 0 then
    local index = 1
    if self.speakerUniqueName then
      local speaker = self.game.actorManager:getActorWithUniqueName(self.speakerUniqueName)
      assert(speaker, "No villager found with unique name: " .. self.speakerUniqueName)
      index = 1 + ((speaker.ID + tools.createNumericCodeFromString(location)) % #lines)
      LogInfo("Gossip index: " .. index .. "/" .. #lines)
    end

    self.currentDialogueDataLine          = lines[index] -- Get the 'primary' line (the one with the ID the same as the character name)
    self.currentLineSet                   = tools.deepcopy(self.currentDialogueDataLine.dialogueSet)
  end
end

------------------------------------------------------
function CSpeechArea:addKeywordsSeenInTextWithID(location, id)
  local name = self:getSpeakerNameOrGossip()
  local added = {}
  for _, v in ipairs(self.speechKeywords[id]) do
    local lower = v:lower()

    if self.speakerKeywordsSeenDictionary[location][name][lower] == nil or self.speakerKeywordsSeenDictionary[location][name][lower] ~= true then
      self.speakerKeywordsSeenDictionary[location][name][lower] = true
      table.insert(added, lower)
    end
  end
end

------------------------------------------------------
function CSpeechArea:addKeywordsSeenInSummaryTextWithID(location, id)
  local name = self:getSpeakerNameOrGossip()
  local added = {}
  for i, v in ipairs(self.summaryKeywords[id]) do
    local lower = v:lower()

    -- Occasionally, villagers' IDs would be stored as 'keywords seen', which is not useful
    -- This swaps those out for their names instead
    for other_id, display_name in pairs(self.game.villageSim.currentAndPastResidents[location]) do
      lower = tools.replaceString(lower, other_id, display_name)
    end

    if self.speakerKeywordsSeenDictionary[location][name][lower] == nil or self.speakerKeywordsSeenDictionary[location][name][lower] ~= true then
--      print("Tagging #1: " .. lower)
      self.speakerKeywordsSeenDictionary[location][name][lower] = true
      table.insert(added, lower)
    end
  end
end


------------------------------------------------------
function CSpeechArea:isTimeForChoiceBox()
  return #self.currentLineSet == 1 and self.currentDialogueDataLine ~= nil and self.currentDialogueDataLine.yesChoice ~= nil
end
------------------------------------------------------
function CSpeechArea:haveNotSpokenToThisCharacter(location, name)
  if self.hasSpokenToThisCharacter[location][name] == nil or self.hasSpokenToThisCharacter[location][name] ~= true then return true end
  return false
end

------------------------------------------------------
function CSpeechArea:hasReachedEndOfCurrentDialogue()
  return #self.currentLineSet == 0 or self.summaryJustShown
end

------------------------------------------------------
function CSpeechArea:openVirtualKeyboard()
  G_VirtualKeyboard.setKeyboardType(VK_KEYBOARD_TYPE.conversation)
  G_VirtualKeyboard.open(self, CSpeechArea.addCharacter, CSpeechArea.backspace, CSpeechArea.vkConfirmFunction)
  G_playSound("page_open")
end

------------------------------------------------------
function CSpeechArea:open()
  if self.isOpen == false then
    self.isOpen = true

    self:clearInputText()
    G_MouseHandler.addRegionLabel("CSpeechArea")
  end
end

------------------------------------------------------
function CSpeechArea:close()
  self.isOpen = false
  self.isWaitingForTextInput = false
  self.summaryJustShown = false
  self.closeAfterClick = false
  self.currentDialogueDataLine = nil
  self:clearInputText()
  G_MouseHandler.removeRegionWithLabel("CSpeechArea")
  G_MouseHandler.eatClick(1)
  G_VirtualKeyboard.close()
  self.cloudCircles = {}
  self.cloudScale = 0
end

------------------------------------------------------
function CSpeechArea:isBlockingKeypresses()
  return self.isOpen or self.fraction > 0
end

------------------------------------------------------
function CSpeechArea:isVisible()
  return self.isOpen or self.fraction > 0
end

------------------------------------------------------
function CSpeechArea:drawPreviousTopicsDiscussed(x, y)
  local f = self.fraction -- math.clamp(self.fraction * 2)
  local col = tools.cloneRGBA(G_PrimaryColour)
  col[4] = f

  local str = ""
  local used = self.speakerKeywordsUsedDictionary[self.location][self.speakerUniqueName]
  local count = tools.getLengthOfTable(used)
  if count and count > 0 then
    for k, _ in pairs(used) do
      count = count - 1
      str = str .. k
      if count > 0 then
        str = str .. ", "
      end
    end
  else
    str = str .. "None"
  end

  local wid = 700
  local hwid = wid / 2
  local yoff = 360
  local mid_x = x + math.floor((G_Globals.screenWidth-x) / 2) - 6

--  love.graphics.rectangle("line", mid_x - hwid, G_WorldDisplayMidY - yoff - 2, wid - G_EdgeArcIconWidth + 18, 200)

  self.topicsDiscussedText:setf({col, "Discussed: ", {1,1,1,f}, str}, wid - G_EdgeArcIconWidth + 18, "left")
  love.graphics.setColor(0,0,0,1)

  love.graphics.draw(self.topicsDiscussedText, mid_x - hwid + 2,  G_WorldDisplayMidY - yoff - 2)
  love.graphics.draw(self.topicsDiscussedText, mid_x - hwid - 2,  G_WorldDisplayMidY - yoff + 2)
  love.graphics.draw(self.topicsDiscussedText, mid_x - hwid,      G_WorldDisplayMidY - yoff - 2)
  love.graphics.draw(self.topicsDiscussedText, mid_x - hwid,      G_WorldDisplayMidY - yoff + 2)
  love.graphics.setColor(1,1,1,1)
  love.graphics.draw(self.topicsDiscussedText, mid_x - hwid,      G_WorldDisplayMidY - yoff)
end
------------------------------------------------------
function CSpeechArea:getSpeakerNameOrGossip()
  local name = self.speakerUniqueName
  if self.gossips then
    name = "gossip"
  end
  return name
end
------------------------------------------------------
-- Functions called from the speech interactions
------------------------------------------------------
function CSpeechArea:test(data)
  LogInfo("Bitching - we ran a function from a conversation: " .. data.x .. "," .. data.y)
end

------------------------------------------------------
function CSpeechArea:revealLocation(data, complain_if_seen)
  local world_data = self.game:getWorldDataWithName(data[1])
  LogInfo("Revealing: " .. data[1])
  assert(world_data, "No world data with name: data[1]")

  if not self.game:hasSeenLocation(data[1]) then
    G_playSFXRSound("got_key_item")
    local split = tools.splitString(world_data.displayName, ":")

    local location = split[1]
    if location == "???" then location = "一處秘密地點" end

    local str = G_getMapButtonGlyphString()

    self.game:openAlertBox("你現在知道了\n {col1}" .. location .. "{white} 的下落！\n準備好時，可使用 {col1}" .. str .. "{white} 查看地圖。", nil, nil, 450)
    self.game.alertBox:setNoBackground()
    self.game:seeLocation(data[1])
    local ps = self.game:getPlayerStats()
    if not ps.newMapLocations then ps.newMapLocations = {} end
    ps.newMapLocations[data[1]] = true
  elseif complain_if_seen then
    self.game:openAlertBox("你早就知道這個地方了。\n真令人失望。", nil, nil, 450)
  end
end

------------------------------------------------------
-- Make sure this action cannot be done repeatedly by setting a condition on the dialogue that triggers it!
function CSpeechArea:giveObject(data)
  data = data[1]
  self.game.actorManager.player:addObjectToInventory(data, 1)
  local object_data = self.game:getObjectDataWithObjectType(data)

  self.game:showMajorCollectionAlert(object_data.name, 0)
  self.game.alertBox:delay(1)
--  playDelayedSFXRSound("got_key_item", nil, nil, 1)
end

------------------------------------------------------
-- Make sure this action cannot be done repeatedly by setting a condition on the dialogue that triggers it!
-- Also moves the character down one space - ONLY USED FOR THE ARCHON
function CSpeechArea:getActorFromSpeechData(data)
  assert(data, "This function requires an input")
  assert(type(data) == "table", "This function expects a table of data")
  data = data[1]
  assert(data, "This function requires a table of data, of which the first element is a UniqueName")

  local a = self.game.actorManager:getActorWithUniqueName(data)
  assert(a, "No actor named:" .. data)
  return a
end
------------------------------------------------------
function CSpeechArea:killActorWithName(data)
  self:moveActorWithName(data)
  local a = self:getActorFromSpeechData(data)
  a:reduceHealthAndDieIfAppropriate(10000000, nil, true)
end

------------------------------------------------------
-- Make sure this action cannot be done repeatedly by setting a condition on the dialogue that triggers it!
-- Also moves the character down one space - ONLY USED FOR THE ARCHON
function CSpeechArea:moveActorWithName(data)
 local a = self:getActorFromSpeechData(data)

  for _, dirs in ipairs(tools.aroundSEWN) do
    local x = a.position.x + dirs[1]
    local y = a.position.y + dirs[2] -- The -ve allows us to start at the bottom
    if not self.game.actorManager:getCreatureAtWorldXY(x, y) then
      a:teleportTo(x, y, true)
      break
    end
  end
end

------------------------------------------------------
-- Make sure this action cannot be done repeatedly by setting a condition on the dialogue that triggers it!
function CSpeechArea:makeSolvent()
  local herbs = self.game.actorManager.player:getInventoryItemWithObjectType("witch_solvent_herb")
  self.game:getInventoryPanel():reduceInventoryItemWithID(herbs.ID, 5)
  self.game.speechArea:setProperty("gotSolventIngredients", 0)

  self.game.actorManager.player:addObjectToInventory("witch_solvent", 1)
  self.game.actorManager.game:openAlertBox("侍女製作了溶劑並交給了你。")
  self.game.actorManager.game:addText("你現在擁有了{col1}女巫溶劑{white}。")
  G_playSFXRSound("potion_success")

  self.game.alertBox:delay(1)
end

------------------------------------------------------
-- Make sure this action cannot be done repeatedly by setting a condition on the dialogue that triggers it!
function CSpeechArea:hintLocation(data)
  if not self.game:hasKnownLocation(data[1]) then
    G_playSFXRSound("got_key_item")
    self.game:knowLocation(data)
    self.game:openAlertBox("你的地圖已加上標記。\n按 {col1}M{white} 鍵即可查看。", nil, nil, 320)
  end
end

----------------------------------------------------
function CSpeechArea:triggerSubProperties()
  local game = self.game
  local invent = game.inventoryPanel

  if invent == nil then return end

  -- We separate checking for objects and properties for no other reason than we might want to *remove* the objects
  for _, set in ipairs(triggers) do
      if not self.properties[set.rewardProperty] then
      local do_it = true

      if set.objects and tools.getLengthOfTable(set.objects) > 0 then
        for k, v in pairs(set.objects) do
          local count = invent:getObjectCountFromObjectType(k)
          if k == nil or count < v then
            do_it = false
            break
          end
        end
      end

      if set.properties and tools.getLengthOfTable(set.properties) > 0 then
        for k, v in pairs(set.properties) do
          if self.properties[k] == nil or self.properties[k] < v then
            do_it = false
            break
          end
        end
      end

      if do_it then
        LogInfo("Reward for set = " .. set.rewardProperty)
        self:addToProperty(set.rewardProperty, 1)
        if set.text then
          game:openAlertBox(set.text, nil, nil, 500)
--          game.alertBox:setXYOffset(3 + G_CharacterDisplayWidth / 2, -100)
          game.alertBox:setNoBackground()

          G_playSFXRSound("got_key_item")
        end

        if set.removeCheckObjects then
          for k, v in pairs(set.objects) do
            game.inventoryPanel:reduceInventoryItemWithName(k, v)
          end
        end

        if set.rewardObject then
          game.actorManager.player:addObjectToInventory(set.rewardObject)
        end
      end
    end
  end
end

return CSpeechArea

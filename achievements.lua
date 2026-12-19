-- All the things the Gods want you to do for the,
local achievements = {}

-- Combat
achievements.data   = {}
achievements.data["greatForestWolf"] = {}
achievements.data["greatForestWolf"]["homeTown1"]                 = {order = 1,                             val = 1,   reward = 2, text = "造訪巨狼的故鄉城鎮"}                    -- DONE
achievements.data["greatForestWolf"]["findSwordAxeClub"]          = {order = 2,                             val = 1,   reward = 2, text = "找到一把傳奇劍、斧或棍棒"}              -- DONE - keep object file up to date
achievements.data["greatForestWolf"]["huntDeer"]                  = {order = 3, var = "kill_deer",          val = 5,   reward = 2, text = "成功獵殺 5 頭鹿"}                       -- DONE
--achievements.data["greatForestWolf"]["defeatEnemies1"]            = {order = 4, var = "kills",            val = 50,  reward = 2, text = "Defeat 50 enemies"}                       -- DONE
achievements.data["greatForestWolf"]["defeatEnemies2"]            = {order = 4, var = "kills",              val = 200, reward = 2, text = "擊敗 200 名敵人"}                       -- DONE
--achievements.data["greatForestWolf"]["killBoss"]                  = {order = 5, var = "kill_boss",        val = 1,   reward = 2, text = "Defeat a boss"}                            -- DONE
achievements.data["greatForestWolf"]["relicGuardian"]             = {order = 5,                             val = 1,   reward = 2, text = "擊敗一名聖物守護者", delay = 1.5}         -- DONE
achievements.data["greatForestWolf"]["relic1"]                    = {order = 6,                             val = 1,   reward = 2, text = "獲得「堅定之手」", delay = 1.5}           -- DONE

----------------------------------------------
-- Transgression
achievements.data["deathsHarlequin"] = {}
achievements.data["deathsHarlequin"]["homeTown2"]                 = {order = 1,                             val = 1,   reward = 2, text = "造訪丑角的故鄉城鎮"}                    -- DONE
achievements.data["deathsHarlequin"]["findRapierDagger"]          = {order = 2,                             val = 1,   reward = 2, text = "找到一把傳奇細劍或匕首"}                -- DONE, but can't find a legendary rapier in game!
achievements.data["deathsHarlequin"]["discoverAllStatusEffects"]  = {order = 3,var = "all_status_changes",  val = 13,   reward = 2, text = "承受 13 種狀態效果"}                   -- DONE
--achievements.data["deathsHarlequin"]["ninja1"]                    = {order = 4,                           val = 10,  reward = 2, text = "Defeat 10 enemies while they are unaware of you"}     -- TEST
--achievements.data["deathsHarlequin"]["ninja1"]                    = {order = 4,                           val = 50,  reward = 2, text = "Defeat 50 enemies while they are unaware of you"}     -- DONE
achievements.data["deathsHarlequin"]["manic"]                     = {order = 4,                             val = 50,  reward = 2, text = "在瘋狂狀態下擊敗 50 名敵人"}            -- DONE
achievements.data["deathsHarlequin"]["becomeCursedByAllGods"]     = {order = 5,var = "all_curses",                     reward = 2, text = "遭其餘所有神祇詛咒"}                    -- DONE
achievements.data["deathsHarlequin"]["relic2"]                    = {order = 6,                             val = 1,   reward = 2, text = "獲得「欺詐者面具」"}                    -- DONE

----------------------------------------------
-- Discovery
achievements.data["lordsOfDust"] = {}
achievements.data["lordsOfDust"]["homeTown3"]                     = {order = 1,                             val = 1,   reward = 2, text = "造訪塵埃領主的故鄉城鎮"}                -- DONE
achievements.data["lordsOfDust"]["repair"]                        = {order = 2,                             val = 1,   reward = 2, text = "修復一具構裝體"}                        -- DONE -- Does not appear in-gam
--achievements.data["lordsOfDust"]["reachedABoss"]                  = {order = 3,                           val = 1,   reward = 2, text = "Seek out a Relic Guardian"}                -- DONE
achievements.data["lordsOfDust"]["discoverAllWands"]              = {order = 3,var = "wands_found",         val = 12,  reward = 2, text = "發現 12 種魔杖與法球"}                  -- DONE
achievements.data["lordsOfDust"]["findRuins1"]                    = {order = 4,var = "ruins_found",         val = 12,  reward = 2, text = "在大地圖發現 12 座小型遺跡"}            -- DONE
achievements.data["lordsOfDust"]["explore2"]                      = {order = 5,var = "henges_visited",      val = 8,   reward = 2, text = "進入 8 處大地圖巨石陣"}                 -- DONE
achievements.data["lordsOfDust"]["relic3"]                        = {order = 6,                             val = 1,   reward = 2, text = "獲得「蒼白之心」"}                      -- DONE

----------------------------------------------
-- Witchcraft
achievements.data["ladyOfTheSanguineMoon"] = {}
achievements.data["ladyOfTheSanguineMoon"]["homeTown4"]           = {order = 1,                             val = 1,   reward = 2, text = "造訪聖母的故鄉城鎮"}                    -- DONE
achievements.data["ladyOfTheSanguineMoon"]["findBow"]             = {order = 2,                             val = 1,   reward = 2, text = "找到一把傳奇弓"}                        -- DONE -- Does not appear in-game
achievements.data["ladyOfTheSanguineMoon"]["ranged"]              = {order = 3,                             val = 50,  reward = 2, text = "僅使用遠程武器擊敗 50 名敵人"}          -- DONE
achievements.data["ladyOfTheSanguineMoon"]["discoverAllPotions"]  = {order = 4,var = "potions_found",       val = 15,  reward = 2, text = "發現 15 種藥水"}                        -- DONE
achievements.data["ladyOfTheSanguineMoon"]["findHerbs2"]          = {order = 5,var = "herbs_found",         val = 25,  reward = 2, text = "在野外採集 25 株草藥"}                  -- DONE
achievements.data["ladyOfTheSanguineMoon"]["relic4"]              = {order = 6,                             val = 1,   reward = 2, text = "獲得「深紅蠟燭」"}                      -- DONE

----------------------------------------------
-- Justice, heavy armour, hatred for the undead
achievements.data["blindAngels"] = {}
achievements.data["blindAngels"]["homeTown5"]                     = {order = 1,                             val = 1,   reward = 2, text = "造訪天使的故鄉城鎮"}                    -- DONE
achievements.data["blindAngels"]["findShield"]                    = {order = 2,                             val = 1,   reward = 2, text = "找到一面傳奇盾牌"}                      -- DONE -- Does not appear in-game
achievements.data["blindAngels"]["defeatWhileBlind"]              = {order = 3,                             val = 10,  reward = 2, text = "在目盲狀態下擊敗 10 名敵人"}            -- DONE
achievements.data["blindAngels"]["visitAllTowns"]                 = {order = 4, var = "towns_visited",      val = 5,   reward = 2, text = "造訪全部 5 個派系的城鎮"}               -- DONE
--achievements.data["blindAngels"]["donate"]                        = {order = 5,                           val = 5000, reward = 2, text = "Donate 5000 Guineas"}                    --
achievements.data["blindAngels"]["banishing"]                     = {order = 5,                             val = 100, reward = 2, text = "消滅 100 名不死生物"}                   --
achievements.data["blindAngels"]["relic5"]                        = {order = 6,                             val = 1,   reward = 2, text = "獲得「全視之眼」"}                      -- DONE

-- The KEY is actually the VAR-NAME we want to set if any of the conditions on the right are > 0
achievements.combinations = {}
achievements.combinations["allStatusChanges"]   = {checks = {},  variable = "all_status_changes"} -- Checks here are filled in upon initialisation
achievements.combinations["allCurses"]          = {checks = {},  variable = "all_curses"}         -- Checks here are filled in upon initialisation
achievements.combinations["townsCombo"]         = {checks = {"homeTown1", "homeTown2", "homeTown3", "homeTown4", "homeTown5"}, variable = "towns_visited"}
achievements.combinations["allWands"]           = {checks = {}, variable = "wands_found"}
achievements.combinations["allPotions"]         = {checks = {}, variable = "potions_found"}
achievements.combinations["allHenges"]          = {checks = {}, variable = "henges_visited"}

--[[ Henge locations:
1 = "241,238"
2 = "176,290"
3 = "166,213"
4 = "258,141"
5 = "333,254"
6 = "317,319"
7 = "174,145"
8 = "140,177"
9 = "404,371"
]]

----------------------------------------------
function achievements.initialise(game)
  achievements.game = game

  achievements.variables = {}
  achievements.done = {}

  LogInfo("INITIALISING ACHIEVEMENTS")
  for _, v in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for k, ach in pairs(achievements.data[v]) do
      achievements.done[k] = false
      if ach.var == nil then ach.var = k end
      achievements.variables[ach.var] = 0 -- Set variables to zero
    end
  end

  local cursables = {}
  for _, v in ipairs(G_Globals.skillFactions) do if v ~="deathsHarlequin" then cursables[#cursables + 1] = v end end -- remove Deaths Harlequin from the list

  achievements.data["deathsHarlequin"]["becomeCursedByAllGods"].val     = #cursables
  achievements.combinations["allCurses"].checks                         = cursables

--  achievements.data["deathsHarlequin"]["discoverAllStatusEffects"].val  = 13 -- #G_Globals.statuses
  achievements.combinations["allStatusChanges"].checks                  = tools.deepcopy(G_Globals.statuses)

  local all_wands = achievements.game:getAllObjectTypesWithStatAndValues("category", {"wand"})
--  achievements.data["lordsOfDust"]["discoverAllWands"].val              = #all_wands
  achievements.combinations["allWands"].checks                          = tools.deepcopy(all_wands)

  local all_potions = achievements.game:getAllObjectTypesWithStatAndValues("category", {"potion", "ointment"})
--  achievements.data["ladyOfTheSanguineMoon"]["discoverAllPotions"].val  = #all_potions
  achievements.combinations["allPotions"].checks                        = tools.deepcopy(all_potions)

  ----------------------------------------------------
  local henge_xys_as_strings = {}
  local beginning = "henge"
  for _, v in ipairs(game.triggerData.overworldEntryPoints) do
    local wd = game:getWorldDataWithName(v.data)
    if wd == nil then wd = game:getWorldDataWithName(v.action) end
    if v.data then
      tools.log(LOG_NAME, "WARNING: NO WORLD FOUND WITH NAME: " .. v.data)
    else
      tools.log(LOG_NAME, "WARNING: NO WORLD FOUND WITH NAME: " .. v.action)
    end
    if wd and wd.isHenge then
      local numeral = string.sub(wd.name, #beginning+1)
      local num = tonumber(numeral)
      if num then
        henge_xys_as_strings[num] = "" .. v.x .. "," .. v.y
      end
    end
  end

--  achievements.data["lordsOfDust"]["explore1"].val  = 2
  achievements.data["lordsOfDust"]["explore2"].val = 8 -- #henge_xys_as_strings -- Should be 8 as we ignore the final one
  achievements.combinations["allHenges"].checks = tools.deepcopy(henge_xys_as_strings)
end

----------------------------------------------
function achievements.addVariableAndReportDevotionIncreases(name, value)
  local devotion_increases = {}

  achievements.variables[name] = math.min((achievements.variables[name] or 0) + value, G_MaxAchievementValue)

  -- This checks combined achievements for things like 'visiting all major cities'
  for n, combo in pairs(achievements.combinations) do
    if combo.checks and #combo.checks > 0 then -- If there are checks to be made, continue
      local checklist  = combo.checks
      local var   = combo.variable -- Terminate checking this rule when this is full

      local count = #checklist
      if not achievements.done[n] then -- Don't bother with this step if the achievement is already done
        achievements.variables[var] = 0 -- We don't want this variable climbing each time you get the same thing over and over again
        for _, v in ipairs(checklist) do
          if achievements.variables[v] and achievements.variables[v] > 0 then
            local current_val = achievements.variables[var] or 0
            achievements.variables[var] = current_val + 1
            count = count - 1
          end
        end
      end

      -- Was every condition more than zero?
      if count == 0 then
        achievements.done[n] = true -- Stop us checking if this was fully filled in again
      end
    end
  end

  -- The check for combined achievements may have set off ANOTHER achievement, so go back to the start of this function
  for _, god in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for k, ach in pairs(achievements.data[god]) do
      if not achievements.done[k] and achievements.variables[ach.var] >= ach.val then
        achievements.done[k] = true
        devotion_increases[#devotion_increases + 1] = {name = k, god = god, text = ach.text, reward = ach.reward, delay = ach.delay}
      end
    end
  end

  return devotion_increases -- This will be an array of data in the form {name = achievement_name, god = god_name, text = "Found all cats", reward = "found_all_cats_variable"}
end

----------------------------------------------
function achievements.getAsText()
  local str = "Achievements so far:\n"
  for _, v in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for k, a in pairs(achievements.data[v]) do
      local done_str = "NOT DONE"
      if achievements.done[k] then done_str = "--------------------- DONE" end
      str = str .. k .. " > " .. a.var .. " = " .. achievements.variables[a.var] .. " " .. done_str .. "\n"
    end
  end
  return str
end

function achievements.getVarAndValRequirementsForAchievementWithName(name)
  for _, v in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for k, a in pairs(achievements.data[v]) do
      if k == name then
        return a.var, a.val
      end
    end
  end
end

----------------------------------------------
function achievements.getAllAchievementNames()
  local str = ""
  for _, v in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for k, a in pairs(achievements.data[v]) do
      str = str .. k .. ", "
    end
    str = str .. "\n"
  end
  return str
end

----------------------------------------------
function achievements.getAllAchievementNamesAndState()
  local str = ""
  for _, v in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for k, a in pairs(achievements.data[v]) do
      local variable = achievements.variables[a.var]
      if variable == nil then variable = "N.A." end

      str = str .. k .. "=" .. variable ..", "
    end
    str = str .. "\n"
  end
  return str
end

----------------------------------------------
function achievements.getTaskStringsForGod(god)
  local current_tasks = {}
  local all_tasks = tools.tableToArrayWithNameField(achievements.data[god])
  assert(all_tasks, "No tasks for god: " .. god)

  local vars_checked = {}
  local index = 1
  table.sort(all_tasks, function(a,b) return a.order < b.order end)
  for k, a in ipairs(all_tasks) do
    if vars_checked[a.var] == nil then -- Don't double-dip tasks looking at the same variable
      vars_checked[a.var] = true
      local num = index .. ")"
      local desc    =  string.format("%-3s  %s ", num, a.text)
      local amount  =  string.format(" = %d/%d", achievements.variables[a.var],  a.val)
      local reward  =  "Reward: " .. a.reward
      if achievements.done[a.name] then
        reward = "Complete" -- Report it's complete
        amount = string.format(" = %d/%d", a.val, a.val) -- Don't report the current value, just the total required
      end
      current_tasks[#current_tasks + 1] = {achievements.done[a.name], desc, amount, reward}
      index = index + 1
    end
  end

  return current_tasks
end
----------------------------------------------
function achievements.getAsData()
  local data      = {}
  data.done       = tools.deepcopy(achievements.done)
  data.variables  = tools.deepcopy(achievements.variables)
  return data
end

----------------------------------------------
function achievements.setFromData(data)
  achievements.done       = tools.deepcopy(data.done)
  achievements.variables  = tools.deepcopy(data.variables)

  for _, v in ipairs(G_Globals.skillFactions) do -- blindAngels etc.
    for _, ach in pairs(achievements.data[v]) do
      if achievements.variables[ach.var] == nil then
        achievements.variables[ach.var] = 0
        achievements.done[ach.var] = false
      end
    end
  end
end

----------------------------------------------
return achievements

local class           = require "library.middleclass"
local worldData       = require "world_data"
local CCellData       = require "cell_data"
local CActor          = require "actor"
local CActions        = require "actions"
local dollData        = require "doll_data"
local csv             = require "library.csv"
local colourList      = require "colour_list"
local prof            = require "prof"

--local overworldAreaData     = require "data.overworld_area_data"
local creatureGroupSetData  = require "data.creature_group_set_data"

local CActorManager   = class('CActorManager')

local AVERAGE_TICKS_BETWEEN_MONSTER_SPAWNS = 100 -- This is in the game's time units
local AVERAGE_TICKS_BETWEEN_AMBERITE_SPAWNS = 100 -- This is in the game's time units

local monsterGroups   = {}
local amberMonsterGroupNames = {}
local amberMonsters = {}

-- Time is at a fixed value, 0
-- When the player starts an action, he adds records how much time has elapsed, and keeps a total. After moving, it might be at 100
-- All other creatures now get to go, and add their time units to their own counters.
-- A big monster is slow, and takes 2 to move
-- A small monster is fast, and takes only 0.5 to move
-- We go through each monster until each one has exceeded the player's score by moving or performing another action
-- At this point we go through each creature and reduce its score by the player's score and allow the player to move again

function CActorManager:initialize(game, map, display, text_box_stack)
  self.game                      = game
  self.actorData                 = csv.loadAndParse("data/ActorData.csv")
  self.timePerFixedUpdate        = 0
  monsterGroups                  = csv.loadAndParse("data/MonsterGroups.csv") or {}
  self.creaturesAtXYDictionary   = {} -- A dictionary of creatures at specific positions in the form "x:y", and each sub-dictionary is keyed by creature ID
  self.creatureSubChunkArray     = {}
  self.overflowCreatures         = {}

  self:updateSubChunkArray()

  for _, v in ipairs(creatureGroupSetData) do
    for _, group_name in ipairs(v) do
      assert(monsterGroups[group_name], "data.creature_group_set_data contains an error. There is no monster group: " .. group_name)
    end
  end

  for k, v in pairs(monsterGroups) do
    -- Check for non-existent sprites
    for _, sp in ipairs(v.anims) do
      assert(self.game.tileScreenManager.tileQuads[sp], "Creature group: " .. k .. " contains non-existent sprite: " .. sp)
    end

    -- Just in case GuaranteedSpawns wasn't presented as a table
    local guaranteed = v.guaranteedSpawns
    if type(guaranteed) ~= "table" then
      guaranteed = {guaranteed}
    end

    -- Check the guaranteed spawns exist
    for _, mon in ipairs(guaranteed) do
      assert(self.actorData[mon], "Creature Group: " .. k .. " 'guaranteed' spawns contains non-existent creature: " .. mon)
    end

    -- Check the normal spawn dictionary exists
    local spawns = v.spawnDictionary
    if spawns then
      assert(type(spawns) == "table", "Creature Group: " .. k .. " spawnDictionary must be a table!")
      for mon, _ in pairs(spawns) do -- This is a dictionary of monsters and their probabilities
        assert(self.actorData[mon], "Creature Group: " .. k .. " spawnDictionary contains non-existent creature: " .. mon)
      end
    end

    -- Create a list of Amberites for later use
    if v.isAmberite then
      amberMonsterGroupNames[#amberMonsterGroupNames+1] = k
    end
  end

  -- Sanitise the ActorData so that things assumed to be tables become tables even if they aren't
  for k, v in pairs(self.actorData) do
    if v.meleeActions ~= nil            and type(v.meleeActions)   ~= "table"         then v.meleeActions           = {v.meleeActions} end
    if v.rangedActions ~= nil           and type(v.rangedActions) ~= "table"          then v.rangedActions          = {v.rangedActions} end
    if v.offensiveActions ~= nil        and type(v.offensiveActions) ~= "table"       then v.offensiveActions       = {v.offensiveActions} end
    if v.supportActions ~= nil          and type(v.supportActions) ~= "table"         then v.supportActions         = {v.supportActions} end
    if v.startActions ~= nil          and type(v.startActions) ~= "table"         then v.startActions         = {v.startActions} end
    if v.perMoveActions ~= nil          and type(v.perMoveActions) ~= "table"         then v.perMoveActions         = {v.perMoveActions} end
    if v.perTickActions ~= nil          and type(v.perTickActions) ~= "table"         then v.perTickActions         = {v.perTickActions} end


    if v.actionOnDeath ~= nil           and type(v.actionOnDeath) == "table"          then v.actionOnDeath          = v.actionOnDeath[1] end
    if v.actionOnTimedDeath ~= nil      and type(v.actionOnTimedDeath) == "table"     then v.actionOnTimedDeath     = v.actionOnTimedDeath[1] end

    if v.alertStrings ~= nil            and type(v.alertStrings)          ~= "table"            then v.alertStrings           = {v.alertStrings} end
    if v.ambientStrings ~= nil          and type(v.ambientStrings)        ~= "table"            then v.ambientStrings         = {v.ambientStrings} end
    if v.firstAttackedStrings ~= nil    and type(v.firstAttackedStrings)  ~= "table"            then v.firstAttackedStrings   = {v.firstAttackedStrings} end
    if v.fleeStrings ~= nil             and type(v.fleeStrings)           ~= "table"            then v.fleeStrings            = {v.fleeStrings} end
    if v.anims ~= nil                   and type(v.anims)                 ~= "table"            then v.anims                  = {v.anims} end

    if v.meleeActions     and #v.meleeActions > 0     then for _, v2 in ipairs(v.meleeActions) do     if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - no such melee action as: " .. v2) end end end
    if v.rangedActions    and #v.rangedActions > 0    then for _, v2 in ipairs(v.rangedActions) do    if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - no such ranged action as: " .. v2) end end end
    if v.offensiveActions and #v.offensiveActions > 0 then for _, v2 in ipairs(v.offensiveActions) do if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - no such offensive action as: " .. v2) end end end
    if v.supportActions   and #v.supportActions > 0   then for _, v2 in ipairs(v.supportActions) do   if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - no such support action as: " .. v2) end end end
    if v.perMoveActions   and #v.perMoveActions > 0   then for _, v2 in ipairs(v.perMoveActions) do   if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - no such per-move action as: " .. v2) end end end
    if v.perTickActions   and #v.perTickActions > 0   then for _, v2 in ipairs(v.perTickActions) do   if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - no such per-tick action as: " .. v2) end end end

   -- if v.actionOnDeath    and #v.actionOnDeath > 0    then for i, v2 in ipairs(v.actionOnDeath) do    if CActions.data[v2] == nil then error("Error in ActorData for:" .. k .. " - such action on death as: " .. v2) end end end

--   if v.isFlying and not v.isWalking then print(k .. ":Flying but not walking") end
--   if v.isFlying and v.isWalking then print(k .. ":Flying and walking") end
    if v.isAmberite then
      amberMonsters[#amberMonsters+1] = k
    end
  end

  --------------------------------------------------
  -- Sanity check the monster group definitions
  for k, group_data in pairs(monsterGroups) do
    if group_data.spawnDictionary then
      if type(group_data.anims) ~= "table" then group_data.anims = {group_data.anims} end
      for k2, _ in pairs(group_data.spawnDictionary) do
        if self.actorData[k2] == nil then error("Monster group spawnDictionary: " .. k .. " contains non-existant monster: " .. k2) end
      end
    end

    if group_data.guaranteedSpawns then
      for _, v in ipairs(group_data.guaranteedSpawns) do
        if self.actorData[v] == nil then error("Monster group guaranteedSpawns: " .. v .. " contains non-existant monster: " .. v) end
      end
    end

    if group_data.subGroup then
      if monsterGroups[group_data.subGroup] == nil then
        error("Monster group: " .. k .. " contains non-existant sub-group: " .. group_data.subGroup)
      end
    end
  end

  --------------------------------------------------
  for k, actor in pairs(self.actorData) do
    if actor.anims ~= nil then
      for _, j in ipairs(actor.anims) do
        if display.tileQuads[j] == nil then error("Monster animation: " .. k .. " contains non-existant frame: " .. j) end
      end
    end

    if actor.corpse then
      if display.tileQuads[actor.corpse] == nil then
         error("Monster corpse: " .. k .. " contains non-existant frame: " .. actor.corpse)
      end
    end
  end

  --------------------------------------------------
  self.textArea = text_box_stack
  self.display = display
  self.map = map
  self.actorArray = {}
  self.actorIDDictionary = {}
  self.numberOfMonsters = 0
  self.numberOfNonStaticMonsters = 0
  self.numberOfLivingMonsters = 0
  self.numberOfAmberites = 0
  self.numberOfActors = 0
  self.timeUntilNextMonster = 1
  self.timeUntilNextAmberite = 1
  self.player = nil
  self.secondaryCameraTargetRelativeOffset = {x = 0, y = 0}
  self.actionList = {}
  self.gameBlockingFrames = 0
  self.currentID = 0

  self.actionClass = CActions(self)

  -- Create a selection of random sprites to call on when showing Madness
  self.randomSprites = {}
  self.randomCorpseSprites = {}
  for k, v in pairs(self.actorData) do
    if k ~= "player_outside" and k ~= "overworld_enemy" and not (v.isShip and v.faction == "enemy") then
      if v.anims ~= nil then
        for _, v2 in ipairs(v.anims) do
          table.insert(self.randomSprites, v2)
        end
      end

      if v.corpse then
        self.randomCorpseSprites[#self.randomCorpseSprites + 1] = v.corpse
      end
    end
  end

  prof.timeSection("AM:Init")
end
------------------------------------------------------------------------------------

function CActorManager:choosePlayerTargetFromLine(_, _, x2, y2)
  local all_actors = {}
  local actors = self.player.subChunkNeighbours -- Choosing a target when the player is wiggling the Right Stick or mouse
  for _, v in ipairs(actors) do
    if not v.isPlayer then
      if not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0 then
        if self.player:isThingTargetableByPlayer(v) then
          table.insert(all_actors, v)
        end
      end
    end
  end

  -- Now go through all these and find out which one is nearest the line
  local best_dist = 9999999
  local nearest = nil
  for _, v in ipairs(all_actors) do
    local dist = v:getDistanceToXY(x2, y2)
    if dist and dist < best_dist then
      best_dist = dist
      nearest = v
    end
  end

  return nearest
end

------------------------------------------------------------------------------------
function CActorManager:addTileLights()
  local actors = self.player.subChunkNeighbours -- Adding Tile lights from creatures
  for _, v in ipairs(actors) do
    local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(v.position.x, v.position.y)
    if not v.isDead and not v.isCorpse and not v.isAway and not v.isPlayer then
      if v.lightRadius > 0 then
        self.map:lightAreaAtMapXYZeroIndexed(mx, my, v.lightRadius)
      end
    end
  end
end

------------------------------------------------------------------------------------
function CActorManager:getClosestVulnerableCreatureHitByEffectWhoIsValidTarget(pos, rad, actor)
  prof.instrumentSectionStart("getClosestVulnerableCreatureHitByEffectWhoIsValidTarget")
  local rad_squared = rad * rad
  local min_dist = 99999
  local nearest = nil

  local map_x, map_y = self.game.map:convertWorldXYToMapXYZeroIndexed(pos.x, pos.y) -- The Pos is assumed to be a World Position, this needs to change for the Sub Chunk data
  local array = self:getAllSubChunkCreaturesFromMapPositionXYInRadius(map_x, map_y, rad)

  for _, v in ipairs(array) do
    if v.ID ~= actor.ID and not v.isAway and not v.isDead and not v.isCorpse and v.fallingTime == 0 then
      local d = CVector.magnitudeSquaredDiff(pos, v.position)
      local thing_rad_squared = v.radius * v.radius
      if d < min_dist and d < rad_squared + thing_rad_squared and v:isCooldownFinished("invulnerable") then
        if actor:isEnemyOrNeutral(v) then
          nearest = v
          min_dist = d
        end
      end
    end
  end
  prof.instrumentSectionEnd("getClosestVulnerableCreatureHitByEffectWhoIsValidTarget")
  return nearest
end

------------------------------------------------------------------------------------
function CActorManager:getClosestVulnerableCreatureHitByEffect(pos, rad)
  local rad_squared = rad * rad
  local min_dist = 99999
  local nearest = nil

  local map_x, map_y = self.game.map:convertWorldXYToMapXYZeroIndexed(pos.x, pos.y) -- The Pos is assumed to be a World Position, this needs to change for the Sub Chunk data
  local array = self:getAllSubChunkCreaturesFromMapPositionXYInRadius(map_x, map_y, rad)

  for _, v in ipairs(array) do
    if not v.isDead and not v.isAway and not v.isCorpse and v.fallingTime == 0 and v:isCooldownFinished("invulnerable") then
        local thing_rad_squared = v.radius * v.radius
        local d = (pos - v.position):magnitudeSquared()
        if d < min_dist and d < rad_squared + thing_rad_squared then
          nearest = v
          min_dist = d
        end
      end
  end
  return nearest
end

------------------------------------------------------------------------------------
function CActorManager:findFirstActorWithFaction(f)
  for _, v in ipairs(self.actorArray) do -- Looks for the first actor with a specific faction, regardless of distance
    if not v.isInert and not v.isDead and not v.isCorpse and v.faction == f then return v end
  end
end
------------------------------------------------------------------------------------
function CActorManager:findFirstZoomedInTrader()
  for _, v in ipairs(self.actorArray) do -- Looks for a trader amongst ALL actors in the scene
    if v.zoomedOutParentUniqueName then return v end
  end
end
------------------------------------------------------------------------------------
function CActorManager:removeThreats(actor)
  for _, v in ipairs(self.actorArray) do -- Removes Threats from ALL actors
    v:clearThreat(actor)
  end
end

------------------------------------------------------------------------------------
function CActorManager:spawnOverworldEnemyBasedOnOverworldGeneratorNumber(data, x, y)
  -- A kludge to stop a bat landing on my face
  prof.timeSection("spawnOverworldEnemyBasedOnOverworldGeneratorNumber", 1)
  if tools.getDistance(x, y, self.player.position.x, self.player.position.y) < 2 then return nil end
  local group = self:getRandomMonsterFromList(creatureGroupSetData[data])

  local monster   = nil
  if group then
    monster = self:spawnSpecificOutsideEnemy(group, x, y)
  else
    LogError("No group for this cell!")
  end

  prof.timeSection("spawnOverworldEnemyBasedOnOverworldGeneratorNumber")
  return monster
end

------------------------------------------------------------------------------------
-- Usually called by villagers seeking nearby guards
function CActorManager:getNearestLivingActorOfType(actor, t, ignore_visibility)
  local min_dist = 99999
  local nearest = nil
  if actor.fallingTime > 0 or actor.isDead or actor.isCorpse then return end
  for _, v in ipairs(self.actorArray) do -- Seeking a guard who could be on the other side of the map
    if v.actorType == t and not v.isDead and not v.isCorpse and v.fallingTime == 0 and not v.isAway then
      local vec = actor.position - v.position
      local d   = vec:magnitude()

      if ignore_visibility then
        if d <= min_dist  then
          nearest = v
          min_dist = d
        end
      elseif not actor.isBlind or d <=1 then
        local vd              = v:getVisibilityModifier()
        local sight_distance  = actor.sightDistance

        local is_lit = v.isLit
        if not actor.actorData.hasInfravision and not is_lit then
          sight_distance = 1
        end -- Deal with characters in darkness

        if d <= min_dist and d <= math.max(1, sight_distance + vd) then
          local m_pos_x, m_pos_y = actor.position.x, actor.position.y
          local p_pos_x, p_pos_y = v.position.x, v.position.y

          if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
            nearest = v
            min_dist = d
          end
        end
      end
    end
  end
  return nearest, min_dist
end

------------------------------------------------------------------------------------
function CActorManager:getOverflowCreaturesAsString()
  local str = "None"

  if self.overflowCreatures and #self.overflowCreatures > 0 then
    str = "Overflow Creatures:"
    for _, v in ipairs(self.overflowCreatures) do
      str = str .. "\n " .. v.actorType .. " XY: " .. v.x .. "," .. v.y
    end
  end

  return str
end

------------------------------------------------------------------------------------
function CActorManager:getNearestVillagerObserverToActor(actor, is_violent)
  assert(actor, "Need an actor to blame for things!")
  local array = actor.subChunkNeighbours or {} -- Getting observers

  local observer = nil
  local best_dist = 9999
  for _, v in ipairs(array) do
    if v.ID ~= actor.ID and not v.isAway and v.isDead ~= true and v.isCorpse ~= true and v.fallingTime == 0 and v:isCooldownFinished("invulnerable") then
      if v.villageName and not v.isPrisoner and (is_violent or not v.isFollowingPlayer) then
        if v:canSeeActor(actor) then
          local d = v:getOrthogonalDistanceToActor(actor)
          if d < best_dist and d < v:getSightDistance() then
            self.game:addText("You were seen by: " .. v:getCapitalisedDisplayName() .. "!")
            observer = v
          end
        end
      end
    end
  end

  return observer
end


------------------------------------------------------------------------------------
function CActorManager:getAllHittableCreaturesWithinDistanceOfActor(actor, dist)
  local array = actor.subChunkNeighbours or {} -- Finding all hittable creatures
  local actors = {}
  for _, v in ipairs(array) do
    if v.ID ~= actor.ID and v.isAway ~= true and v.isDead ~= true and v.isCorpse ~= true and v.fallingTime == 0 and v:isCooldownFinished("invulnerable") then
      if v.moveFraction == 1 and actor:getDistanceToActor(v) <= dist then
        actors[#actors+1] = v
      end
    end
  end
  return actors
end
------------------------------------------------------------------------------------
function CActorManager:getNearestIrritant(actor)
  local array = actor.subChunkNeighbours or {} -- Finding nearest irritant

  local min_dist_sq = 9999999999
  local nearest = nil

  -- Found irritant
  for _, v in ipairs(array) do
    local vec = (actor.position - v.position)
    if v:isIrritateActive() then
      local d_sq = vec:magnitudeSquared()
      if d_sq < min_dist_sq then
        nearest = v
        min_dist_sq = d_sq
      end
    end
  end
  return nearest, min_dist_sq
end

------------------------------------------------------------------------------------
-- Used to find the player or similar targets
function CActorManager:getTargetAndSquareDistance(actor, do_not_auto_find_nesw_neighbours, force_to_player)
  local min_dist = 9999999999
  local nearest = nil
  local is_unaware = actor:isUnaware()

 local array = actor.subChunkNeighbours or {} -- Find a target

  for _, v in ipairs(array) do
    if actor:isKillableEnemy(v) then
      local vec = (actor.position - v.position)
      local dx = math.abs(vec.x)
      local dy = math.abs(vec.y)
      local d  = math.max(dx, dy)

      local is_orthogonal_neighbour = (dx + dy) == 1
      if actor.isBlind and not is_orthogonal_neighbour then goto skip end -- If blind and not a neighbour then skip

      local vd = v:getVisibilityModifier()
      local sight_distance = actor.sightDistance
      local is_lit = v.isLit

      if v.isPlayer then
        -- Override sight distance when looking for the player so it reflects the 'Aggro square', and makes for better stealth play
        if is_unaware then
          sight_distance = self.game.tileScreenManager:getAggroRange()
          vd = 0
        end

        if self.map:getIsLitWorldXY(v.position.x, v.position.y) == false then
          is_lit = false
        end
      end

      if not actor.actorData.hasInfravision and not is_lit then
        sight_distance = 1
      end -- Deal with characters in darkness

      local sd = math.max(0, (sight_distance + vd)) -- This allows players with high stealth to stand RIGHT BY ENEMIES
      if (not do_not_auto_find_nesw_neighbours and is_orthogonal_neighbour) or (d <= min_dist and d <= sd) then
        local m_pos_x, m_pos_y = actor.position.x, actor.position.y
        local p_pos_x, p_pos_y = v.position.x, v.position.y

        if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
          nearest = v
          min_dist = d
        end
      end

      if force_to_player and v.isPlayer then break end

      ::skip::
    end
  end
  return nearest, min_dist
end

------------------------------------------------------------------------------------
function CActorManager:getNearestKillableEnemyICanSeeAndDistance(actor)
 local array = actor.subChunkNeighbours or {} -- Find nearest killable creature

  local min_dist_sq = 9999999999
  local nearest = nil

  for _, v in ipairs(array) do
    if actor:isKillableEnemy(v) then
      local vec = (actor.position - v.position)
      local d_sq   = vec:magnitudeSquared()

      if not actor.isBlind or d_sq <=1 then
        local vd              = v:getVisibilityModifier()
        local sight_distance  = actor.sightDistance

        local is_lit = v.isLit
        if v.isPlayer and self.map:getIsLitWorldXY(v.position.x, v.position.y) == false then is_lit = false end

        if not actor.actorData.hasInfravision and not is_lit then
          sight_distance = 1
        end -- Deal with characters in darkness

        local sd_sq = (sight_distance + vd)
        sd_sq = sd_sq * sd_sq
        if d_sq <= min_dist_sq and d_sq <= math.max(1, sd_sq) then
          local m_pos_x, m_pos_y = actor.position.x, actor.position.y
          local p_pos_x, p_pos_y = v.position.x, v.position.y

          if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
            nearest = v
            min_dist_sq = d_sq
          end
        end
      end
    end
  end

  return nearest, math.sqrt(min_dist_sq)
end

------------------------------------------------------------------------------------
function CActorManager:getNearestPlayerShip()
  local best_dist = 9999
  local best_ship = nil
  for _, v in ipairs(self.actorArray) do -- Nearest player ship could be across the map
    if v.isShip and v.actorType == "ship_player" and not v.isUnclaimed then
      local d = self.player:getManhattanDistanceToActor(v)
      if d < best_dist then
        best_dist = d
        best_ship = v
      end
    end
  end
  return best_ship
end

------------------------------------------------------------------------------------
function CActorManager:getNearestKillableEnemyOrNeutralICanSeeAndDistance(actor)
 --local array = actor.subChunkNeighbours or {} -- Find nearest visible killable enemy
 local array = self.actorArray

  local min_dist = 99999
  local nearest = nil
  for _, v in ipairs(array) do
    if actor:isKillableEnemyOrNeutral(v) then
      local vec = (actor.position - v.position)
      local d   = vec:magnitude()

      if not actor.isBlind or d <=1 then
        local vd              = v:getVisibilityModifier()
        local sight_distance  = actor.sightDistance

        local is_lit = v.isLit
        if v.isPlayer and self.map:getIsLitWorldXY(v.position.x, v.position.y) == false then is_lit = false end

        if not actor.actorData.hasInfravision and not is_lit then
          sight_distance = 1
        end -- Deal with characters in darkness

        if d <= min_dist and d <= math.max(1, sight_distance + vd) then
          local m_pos_x, m_pos_y = actor.position.x, actor.position.y
          local p_pos_x, p_pos_y = v.position.x, v.position.y

          if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
            nearest = v
            min_dist = d
          end
        end
      end
    end
  end
  return nearest, min_dist
end

------------------------------------------------------------------------------------
function CActorManager:getNearestSmellableEnemy(actor)
  local array = actor.subChunkNeighbours or {} -- Checking for smellable enemies

  local min_dist = 99999
  local nearest = nil
  for _, v in ipairs(array) do
    if v.ID ~= actor.ID and actor:isEnemyOrNeutral(v) and v.isAway ~= true and v.isCorpse ~= true  and v.fallingTime == 0 then
      local d   = (actor.position - v.position):magnitude()
      if d < min_dist and d < math.max(1, actor.actorData.smellDistance) then
        nearest = v
        min_dist = d
      end
    end
  end
  return nearest
end

------------------------------------------------------------------------------------
function CActorManager:getNearestLocalEnemyAndDistance(actor)
  local min_dist = 99999
  local nearest = nil
  for _, v in ipairs(actor.subChunkNeighbours) do -- Only used by the telescope and for awakening bosses
    if v.ID ~= actor.ID and actor:isEnemyOrNeutral(v) and v.isAway ~= true and v.isCorpse ~= true  and v.fallingTime == 0 then
      local d   = (actor.position - v.position):magnitude()
      if d < min_dist then
        nearest = v
        min_dist = d
      end
    end
  end
  return nearest, min_dist
end


------------------------------------------------------------------------------------
function CActorManager:getNextStepTowardNearestReachableEnemy(actor)
  local step = nil

  for _, w in ipairs(self.actorArray) do
    actor:clearNavigationCostAtMapXY(w.positionInChunk.x, w.positionInChunk.y)
  end

  local distance_array = {}
  for _, v in ipairs(self.actorArray) do
    if v.ID ~= actor.ID and actor:isEnemyOrNeutral(v) and v.isAway ~= true and v.isCorpse ~= true  and v.fallingTime == 0 then
      local d = CVector.magnitudeSquaredDiff(actor.position, v.position)
      distance_array[#distance_array+1] = {actor = v, distance = d}
    end
  end

  table.sort(distance_array, function (a, b) return a.distance < b.distance end)

  for _, v in ipairs(distance_array) do
    local nav_steps = self.map:getNavStepsFromXYToXY(actor.navigator, actor.position.x, actor.position.y, v.actor.position.x, v.actor.position.y, actor)
    if nav_steps ~= nil and nav_steps[1] then
      step = nav_steps[1]
      break
    end
  end

  for _, w in ipairs(self.actorArray) do
    actor:blockNavigationAtMapXYIfNeeded(w.positionInChunk.x, w.positionInChunk.y)
  end

  return step
end

------------------------------------------------------------------------------------
function CActorManager:getActorHereWhoIsNotMe(actor)
  local x = actor.position.x
  local y = actor.position.y
  if self.game:isWorldOutside() then
    x, y = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
  end

--  local array = self:getAllSubChunkCreaturesFromMapPositionXY(x, y)
  local array = self.actorArray
  for _, v in ipairs(array) do
    if v.ID ~= actor.ID then
      if actor.position.x == v.position.x and actor.position.y == v.position.y then
        return v
      end
    end
  end
end

------------------------------------------------------------------------------------
function CActorManager:clear()
  LogInfo("CLEARING ALL ACTORS")
  self.currentID = 0
  self.DISTANCE_FOR_MONSTER_SPAWN = G_Globals.monsterSpawnRange
  self.actorArray = {}
  self.numberOfMonsters = 0
  self.numberOfNonStaticMonsters = 0
  self.numberOfAmberites = 0
  self.numberOfLivingMonsters = 0
  self.numberOfActors = 0
  self.timeUntilNextMonster = 1
  self.timeUntilNextAmberite = 1
  self.player = nil
  self.secondaryCameraTargetRelativeOffset = {x = 0, y = 0}
  self.actionList = {}
  self.gameBlockingFrames = 0
  self.currentID = 0
  self.creaturesAtXYDictionary   = {} -- A dictionary of creatures at specific positions in the form "x:y", and each sub-dictionary is keyed by creature ID
  self:createEmptySubChunkArray()
  self.overflowCreatures         = {}
end

----------------------------
function CActorManager:setWorld(name)
  self.worldData = worldData.getWorldDataWithName(name)
  self.worldWidth = self.worldData.width or G_MapSize
  self.worldHeight = self.worldData.height or G_MapSize
end

--------------------------------------------------------
function CActorManager:recreateActorIDDictionary()
  self.actorIDDictionary = {}

  for _, v in ipairs(self.actorArray) do -- Recreating ALL actor IDs
    self.actorIDDictionary[v.ID] = v
  end
end

----------------------------
function CActorManager:actorExistsWithType(t)
  for _, v in ipairs(self.actorArray) do -- Checking if ANY actor exists with this type
    if v.actorType == t then return true end
  end
end

----------------------------
function CActorManager:addActor(actor_type, x, y, unique_name, display_name)
  -- Does this actor already exist?
  local a = self:getActorWithUniqueName(unique_name)
  if a ~= nil then
    self.actorIDDictionary[a.ID] = a
    self:addCreatureToCreaturesAtXY(a, a.position.x, a.position.y)
    self:updateSubChunkForActor(a, true)
    return a
  end

  a = CActor(self, x, y, actor_type, unique_name, display_name)

  if actor_type == "player" then
    a.ID = 0
    table.insert(self.actorArray, 1, a)
  else
    if self.currentID == 0 then self.currentID = 1 end -- Only the PLAYER Should be ID 0
    a.ID = self.currentID
    table.insert(self.actorArray, a)
  end

  self.actorIDDictionary[a.ID] = a
  self:addCreatureToCreaturesAtXY(a, x, y)
  self:updateSubChunkForActor(a, true)

  self.numberOfActors = self.numberOfActors + 1
  self:updateNextFreeID()

  if a.isCreature and not a.isPlayer then
    self.numberOfMonsters       = self.numberOfMonsters + 1
    self.numberOfLivingMonsters = self.numberOfLivingMonsters + 1

    if a.actorData.brainFunction ~= "brainStatic" then
      self.numberOfNonStaticMonsters = self.numberOfNonStaticMonsters + 1
    end

    if a.isAmberite then
      self.numberOfAmberites = self.numberOfAmberites + 1
    end
  end

--  log(LOG_NAME, gFixedFrame .. " - Actor: " .. a.actorType .. " starting at XY: " .. a.position.x .. "," .. a.position.y .. " with ID: " .. a.ID)

  return a
end
----------------------------
function CActorManager:updateNextFreeID()
  local biggest = 0
  for _, v in ipairs(self.actorArray) do -- Updating free ID after an actor creation/deletion
    if v.ID >= biggest then
      biggest = v.ID + 1
    end
  end

  self.currentID = biggest
--  print("ActorManager.currentID:  " .. self.currentID)
end

----------------------------
function CActorManager:firstUpdate()
  for _, v in ipairs(self.actorArray) do -- Forcing a first update on ALL actors
    v:firstUpdate()
  end
end
----------------------------
function CActorManager:forceBoundsCheck()
  for _, v in ipairs(self.actorArray) do -- Force a bounds check on ALL actors
    v:updateInBounds()
  end

  self:cleanupOutOfBoundsActors()
end

----------------------------
function CActorManager:checkIDs()
  local check_IDs = {}
  for _, v in ipairs(self.actorArray) do -- Checking the IDs of ALL actors
    if check_IDs[v.ID] then error("Two actors have the same ID!") end
    if self.actorIDDictionary[v.ID] == nil then error("Actor: " .. v.ID .. " does not have actorIDDictionary entry") end
  end
end
----------------------------
function CActorManager:cleanAnimations()
  for _, v in ipairs(self.actorArray) do -- Forcing animation sets onto specific creatures (like Mimics)
    if v.actorType == "mimic" then
      for _, v2 in ipairs(v.animation) do
        if tonumber(v2) then
          v.animation = {v.animation[1]}
          break
        end
      end
    end
  end
end

----------------------------
function CActorManager:setAllEnemyAvailableTime(t)
  for _, v in ipairs(self.actorArray) do -- Setting ALL actor.availableTime
    if not self.isPlayer and not v.isDead and (v.fallingTime == nil or v.fallingTime <= 0) and (v.sleepTime == nil or v.sleepTime <= 0) and not v.isCorpse then
      v.availableTime = t
    end
  end
end

----------------------------
-- Go through the village sim and give homes to those flagged as needing them
function CActorManager:patchHomesForVillagers()
  if not self.game.currentWorldData.isTown then return end

  local world_name = self.game.currentWorldName
  local home_villagers = self.game.villageSim:getHomeOverrides(world_name)

  if home_villagers == nil then return end

  for _, v in ipairs(self.actorArray) do -- Setting homes for all villagers
    if home_villagers[v.uniqueName] then
      local x, y = self.game.triggerData:findTriggerXYOnLevelWithAction(world_name, v.uniqueName)
      if x and y then
        v:setHomeXY(x, y)
      end
    end
  end
end


----------------------------
function CActorManager:destroyAllEnemyShips()
  for _, v in ipairs(self.actorArray) do -- Destroying ALL enemy ships, regardless of location
    if v.actorType == "ship_enemy_1" then
      v:kill()
    end
  end
end
----------------------------------------------------------------------------------------------------------------
-- MOST IMPORTANT PIECE OF THE GAME
----------------------------------------------------------------------------------------------------------------
function CActorManager:fixedUpdate(tick)
  if G_EnableInstrumentation then
    self.fixedUpdate = prof.instrumentFunc("ActorManager.fixedUpdate")
  end
  prof.instrumentSectionSeriesStart("ActorM", 1)

  -- print("Fixed update")
  self:updateSubChunkArray() -- Change where creatures are in the sub-chunk array (used to speed up relative checks for actors)

  playerStats.maxPoise = G_MAX_POISE
  self.player.maxPoise = playerStats.maxPoise
  self.player.poise = math.min(self.player.maxPoise, self.player.poise)

  --  Calculate if creatures can be rained on
  local rain_frac = self.game.weather:getRainFraction()

  gNumberOfNavs = 0
  local start_time = love.timer.getTime()

  prof.instrumentSectionSeriesEnd("ActorM")
  if self.game.tileScreenManager.zoomFraction > 0 then return end
  prof.instrumentSectionSeriesStart("ActorM", 2)

  self.flameParticleXYDictionary = {}
  local flame_particles = self.game.particleManager:getAllFlameParticleEffects()
  for _, v in ipairs(flame_particles) do
     self.flameParticleXYDictionary [math.floor(v.position.x) .. ":" .. math.floor(v.position.y)] = true
  end

  local is_overworld = self.game:isWorldOutside()

  prof.instrumentSectionSeriesStart("ActorM", 3)
  -- Stop status change bleedoff occurring in the same turn as their application
  if not playerStats.recentStatusIncreases then
    playerStats.recentStatusIncreases = {}
  end

  for k, _ in pairs(playerStats.recentStatusIncreases) do
    playerStats.recentStatusIncreases[k] = playerStats.recentStatusIncreases[k] - 1
    if playerStats.recentStatusIncreases[k] == 0 then
      playerStats.recentStatusIncreases[k] = nil
    end
  end

  -- Burn bodies
  local burn_bodies_list = {}
  -- Drown bodies
  local drowned_bodies_list = {}
  prof.instrumentSectionSeriesEnd("ActorM")
  prof.instrumentSectionStart("ActorLoop")
  -- The main process loop for all actors
  for _, v in ipairs(self.actorArray) do -- We NEED to process all actors, here.
    prof.instrumentSectionSeriesStart("Actor", 1)
    v.tickCount   = v.tickCount + tick
    v.tileRoot    = v:getTileRootAtXY(v.position.x, v.position.y)
    v:fixedUpdateThreatCleanup()
    v:fixedUpdateTerrainStatusChanges()
    self:updateActorSubChunkNeighbourArray(v) -- Update which actors are in proximity to this actor

    if not self.game.isRunning and not v.isCorpse and v.fallingTime == 0 and not v.isAway then
      v:performPostponedAction()
    end

    if v.alertTimer and v.alertTimer > 0 then
      v.alertTimer = v.alertTimer - 1
    end

    prof.instrumentSectionSeriesEnd("Actor")
    if self.game.isRunning then
      prof.instrumentSectionSeriesStart("Actor", 2)
      v.hasBeenSwapped = math.max(v.hasBeenSwapped - 1, 0) -- Reduce the time since you were last swapped with another actor
      v:updateLastDetectedPositionAndClearIfNecessary()

      -- Deal with creatures auto-dying
      if v.health > 0 and v.actorData.healthLossPerTick > 0     then
        local old_health = v.health
        v:reduceHealthAndDieIfAppropriate(v.actorData.healthLossPerTick * tick)
        if v.health == 0 and old_health > 0 then
          if v.actorData.actionOnTimedDeath and not v.isNegated and (v.negateTime == nil or v.negateTime == 0) then
            if type(v.actorData.actionOnTimedDeath) == "table" then
              for _, action in ipairs(v.actorData.actionOnTimedDeath) do
                self:performActionWithActor(action, v)
              end
            else
              self:performActionWithActor(v.actorData.actionOnTimedDeath, v)
            end
          end
        end
      end

      if v.isAmberite                           then v:processAmberiteDecay(tick) end
      if v.fallingTime == 0 and not v.isAway    then v:updateStatusEffects(tick) end
      if is_overworld                           then v:updateOverworldAttack(tick) end
      -- Check if this is a body to be burned
      if not v.isPlayer and v.isCorpse and v.inBounds and not v.isShip then
        if v.animation and #v.animation > 0 then
          if v.tileRoot == "fire" or v.tileRoot == "lava" or v.tileRoot == "floorBrazierOn" or v.isAflame then
            burn_bodies_list[#burn_bodies_list+1] = v
          elseif v.tileRoot == "sea" then
            drowned_bodies_list[#drowned_bodies_list+1] = v
          end
        end
      end

      if v.isCorpse and v.actorData.corpse and v.inBounds and not self.game:isWorldOutside() then
        self.game:processCorpseOnBones(v, v.position.x, v.position.y)
      end
      prof.instrumentSectionSeriesEnd("Actor")

      if not v.isCorpse and v.inBounds then
        prof.instrumentSectionStart("ActorTT")
        if v.fallingTime == 0 then
          prof.instrumentSectionSeriesStart("Actor", 3)
          if v.timeSinceDamaged == nil then v.timeSinceDamaged = 9999 end
          v.timeSinceDamaged = v.timeSinceDamaged + 1
          v:updateCooldowns(tick)
          v:updateShoutTimer(tick)
          v:updateTerrainStatusChanges(tick)
          v:updateTerrainAffectedByActorFire(tick)
          v:updatePowers(tick)
          v:updateLinkEffects(tick)

          if self.game.currentWorldData.allowRain then -- Some places don't even allow the rain effect
            if not self.game.currentWorldData.isTown then -- Don't allow players to get wet in town, even if it looks like it's raining
              v:updateRainEffect(tick, rain_frac)
            end
          end

          -- Actions performed on each step
          if tick > 0 and not v.isAway and v.sleepTime == 0 and not v.isNegated and (v.negateTime == nil or v.negateTime == 0) then
            if v.actorData.perTickActions then
              v:performPerTickAction()
            end

            if v.readyToDoStepAction then
              v.readyToDoStepAction = false
            end
          end

          v:processRotation(tick) -- Creature rotation (usually for turrets)

          if not v.isAway and v.ticksSinceMoveSoundTextGenerated < G_Globals.ticksBetweenMoveSoundTextGeneration then
            v.ticksSinceMoveSoundTextGenerated = v.ticksSinceMoveSoundTextGenerated + tick
          end

          -- Sleeping
          if not v.isAway then
            if v.sleepTime > 0 then
              local wakes, disturbed = v:findAwakeningAndDisturbingSource()

              if not v.doNotAwaken then
                v.sleepTime = v.sleepTime - tick
              end

              if v.sleepTime <= 0 then
                wakes = true
              end

              if wakes then
                v.sleepTime = 0
                if v:getIsVisibleToPlayer() and v.health > 0 then
                  self.game:addText("{col1}" .. v:getCapitalisedDisplayName() .. "{white} wakes.")
                  v:showAlert()
                end
              elseif disturbed then
                if v:getIsVisibleToPlayer() then
                  self.game:addRisingTextToActorWithID(v.ID, "?", colourList[WHITE], nil, nil, nil, "?")
                end
              end
            end
          end
          -- End sleeping

          prof.instrumentSectionSeriesStart("Actor", 4)
          -- Puppet actions
          if not v.isAway then
            if v.puppetTime > 0 then
              v.puppetTime = v.puppetTime - tick
              if v.puppetTime <= 0 then
                v.puppetTime = 0
                v.charmedByID = nil
                if v:getIsVisibleToPlayer() then
                  self.game:addText("{col1}"..v:getCapitalisedDisplayName() .. "{white} is no longer {col1}Puppeted{white}!")
                end

                local volume = self:getVolumeOfSoundFromActor(v)
                G_playSFXRSound("buff_ends", volume)
              end
            end
          end

          -- Negate actions
          if not v.isAway then
            if v.negateTime > 0 then
              v.negateTime = v.negateTime - tick
              if v.negateTime <= 0 then
                v.negateTime = 0
                if v:getIsVisibleToPlayer() then
                  self.game:addText("{col1}"..v:getCapitalisedDisplayName() .. "{white} is no longer {col1}Negated{white}!")
                end

                local volume = self:getVolumeOfSoundFromActor(v)
                G_playSFXRSound("buff_ends", volume)

              end
            end
          end

          prof.instrumentSectionSeriesStart("Actor", 5)
          -- Sabotage actions
          if not v.isAway then
            if v.sabotageTime > 0 then
              v.sabotageTime = v.sabotageTime - tick
              if v.sabotageTime <= 0 then
                v.sabotageTime = 0
                v.charmedByID = nil

                if v:getIsVisibleToPlayer() then
                  self.game:addText("{col1}"..v:getCapitalisedDisplayName() .. "{white} is no longer {col1}Sabotaged{white}!")
                end

                local volume = self:getVolumeOfSoundFromActor(v)
                G_playSFXRSound("buff_ends", volume)
                v.faction = v.actorData.faction
              end
            end
          end

          -- Suicide functions (e.g. for things that blow up when you get near)
          if not v.isAway then
            if v.dieOnFunctionType and v:dieOnFunction(v.dieOnFunctionType) then
              if v.dieOnFunctionMessage then
                self.game:addText(v.dieOnFunctionMessage)
              end
              v:reduceHealthAndDieIfAppropriate(1000000)
            end
          end

          if not v.isAway then
            if v.shieldCooldownTime > 0 then v.shieldCooldownTime = v.shieldCooldownTime - tick end
            if v.shieldCooldownTime < 0 then v.shieldCooldownTime = 0 end
          end
          v:alterStatusEffectsNearStatusTurretCellsInEffectXYDictionary(self.map.statusTileXYEffectDictionary, tick)
          prof.instrumentSectionSeriesEnd("Actor")

        end
        prof.instrumentSectionEnd("ActorTT")
      else -- Is a corpse
        prof.instrumentSectionSeriesStart("Actor", 96)
        v:updateTerrainStatusChanges(tick)
        prof.instrumentSectionSeriesEnd("Actor")
      end
    end

    prof.instrumentSectionSeriesStart("Actor", 6)
    -- This happens regardless of whether there is available time for these actors
    if v.moveFraction ~= 1 then v.timeSinceForcedFacing = 0 else v.timeSinceForcedFacing = v.timeSinceForcedFacing + 1 end
    if v.timeSinceForcedFacing > 9999999 then v.timeSinceForcedFacing = 9999999 end

    v:updateIsShielding()
    v:updateMeleeVisualCooldownTime(tick)

    -- Update invulnerability and docking
    if self.game.currentWorldData.isOverworld then
      local old_vulnerable = v.isInvulnerable
      v.isInvulnerable = v.isSailing and v:isNextToTown()
      if v.isPlayer and v.isSailing and v.isInvulnerable ~= old_vulnerable then
        if v.isInvulnerable then v:sayWithoutQuotes("Docked")
        else
          --v:sayWithoutQuotes("Undocked")
        end
      end
    end

    prof.instrumentSectionSeriesStart("Actor", 7)
    if not v.isPlayer then
      v:tickDownFramesUntilNavigationAvailable()

      if v.isInactiveUntilSeen and v:checkIfActivatedByPlayer() then v.isInactiveUntilSeen = false end

      if v.isInactiveUntilSeen then
        if v.availableTime >= 0 then
          v:performActionWithNameAndTargets("wait")
        end
      elseif v.sleepTime > 0 then
        if v.availableTime >= 0 then
          v:performActionWithNameAndTargets("wait")
        end
      -- Process 'away' enemies
      elseif v.isAway then
        -- Don't need to limit these 'think' calls, as AWAY enemies are fairly rare on any level
        if self.game.isAnimationBlocking == false and not G_Debug_NoBrains then
          v:think()
        end
        v.availableTime = 0
      elseif v:isFreeToMove() and tick > 0 and self.game.isAnimationBlocking == false and v.blockTime == 0 then -- Normal movement
        if v.sleepTime == nil or v.sleepTime <= 0 then
          -- Don't 'think' unless you're close, OR super important (i.e. a boss or a boss summon, OR a 'trap' enemy)
          -- SUPER IMPORTANT FOR CREATURES YOU WANT TO ACT ALL THE TIME
          local off_screen = v.position:longestCardinalDistance(self.player.position) >= G_Globals.thinkDistance
          if (v.actorData.alwaysProcess or not off_screen) and not G_Debug_NoBrains then
            v:think()
          else
            v.availableTime = 0
          end
        end

        -- Force a Combat Zoom
        local has_action = false
        if v.faction == "enemy" and self.game:isWorldOutside() and v:hasMeleeAction("combatZoom") and not v.isShip and v.availableTime > 0 then
          if self.player.moveFraction == 1 and v.moveFraction == 1 and math.abs(self.player.position.x - v.position.x) + math.abs(self.player.position.y - v.position.y) <= 1 then
            self.blockTime = 1
            self:performActionWithActor("combatZoom", v, self.player)
            has_action = true
          end
        end

      -- Only process Melee if the target isn't doing anything.
        if has_action == false and v.target and not v.target.isCorpse and v.blockTime == 0 and v.fallingTime == 0 and v.target.moveFraction == 1 and v.availableTime > 0 and self.game.isAnimationBlocking == false then
          if self.game.discreteTurns == 0 then
            local action = v:getValidMeleeAction()
            if action then
              v.blockTime = 6 -- Slow things down a bit during combat
              self:performActionWithActor(action, v, v.target)
            end
          end
        end
      end
    end
    prof.instrumentSectionSeriesStart("Actor", 8)

    if v.blockTime > 0 then
      v:reduceBlockTime(tick)
    end

    if v.isInert and v.moveFraction == 1 then
      v:kill()
    end

    if not v.isCorpse and v.fallingTime == 0 and not v.isAway then
      v:updateMovement()                -- Move if necessary, and update all your other bits
      self:updateSubChunkForActor(v)
    end

    v:updateInBounds()
    v:updateIsVisibleAndLit()
    v:updateVisuals()
    prof.instrumentSectionSeriesStart("Actor", 9)

    -- Die from falling
    if v.fallingTime >= G_Globals.maxFallingTime and not v.isPlayer then
      v:alterHealthAndDieIfAppropriate(-1000000)
    end

    ------------------------
    -- MOOO
--    self:debugCheckActors()
    ------------------------

    prof.instrumentSectionSeriesEnd("Actor")
    if self.game.isReadyForZoomIn then
      -- Quit if something really catastrophic happened
      prof.instrumentSectionEnd("ActorLoop")
      return
    end
  end
  prof.instrumentSectionEnd("ActorLoop")
  prof.instrumentSectionSeriesStart("Actor", 10)
  -----------------------------------------------------
  -- Update 'engaged' -> When next to an enemy, you move slower
  if self.game:isWorldOutside() then
    self.player.isNextToEnemy = false
  elseif self.player:updateNextToEnemy() then
    if self.player.isNextToEnemy then
 --     self.game:addRisingTextToActorWithID(self.player.ID, "Engaged!", colourList[WHITE])
      self.game:tutorial("engaged")
    else
--      self.game:addRisingTextToActorWithID(self.player.ID, "Disengaged!", colourList[WHITE])
    end
  end

  -----------------------------------------------------
  -- Burn corpses
  local removed_actor = false
  for i = #burn_bodies_list, 1, -1 do
    local v = burn_bodies_list[i]
    self.game.particleManager:addParticleEffect("black_smoke",  CVector(v.position.x, v.position.y + 0.35), 0)
    if v:getIsVisibleToPlayer() then
      self.game:addText("The {col1}" .. v:getCapitalisedDisplayName() .. "{white} corpse burns away.")
    end

    local volume = self:getVolumeOfSoundFromActor(v)
    G_playSFXRSound("too_hot", volume)

    v:kill()

    removed_actor = true
  end

  prof.instrumentSectionSeriesStart("Actor", 11)
  for i = #drowned_bodies_list, 1, -1 do
    local v = drowned_bodies_list[i]
    self.game.particleManager:addParticleEffect("ripple",  CVector(v.position.x, v.position.y + 0.35), 0)
    self.game.particleManager:addParticleEffect("water",  CVector(v.position.x, v.position.y + 0.35), 0)

    local volume = self:getVolumeOfSoundFromActor(v)
    G_playSFXRSound("water_droplet", volume)

    if v:getIsVisibleToPlayer() then
      self.game:addText("The {col1}" .. v:getCapitalisedDisplayName() .. "{white} corpse sinks in the water.")
    end
    v:kill()

    removed_actor = true
  end
  prof.instrumentSectionSeriesStart("Actor", 12)

  if removed_actor then
    self.game:cleanupPlayerTargets()
  end

  -----------------------------------------------------
  -- Ensure nothing is targeting anything dead
  for _, v in ipairs(self.actorArray) do -- Remove dead targets from ALL actors
    v:cleanUpTargets() -- remove references to dead or missing targets
  end

  if not self.game:isWorldOutside() then
    for _, v in ipairs(self.actorArray) do -- Remove dead targets from ALL actors
      local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(v.position.x, v.position.y)
      if v.isTileBlocker and not v.isDead and not v.isCorpse and (v.blockPosition.x ~= v.position.x or v.blockPosition.y ~= v.position.y) then
        error("Creature block position not updated correctly")
      end

      if v.positionInChunk.x ~= map_x or v.positionInChunk.y ~= map_y then
        error("Creature chunk position not updated correctly")
      end
    end
  end
  prof.instrumentSectionSeriesStart("Actor", 13)

  -----------------------------------------------------
  self:cleanupOutOfBoundsActors()
  self:cleanupDeadActors()

  local end_time = love.timer.getTime()
  self.timePerFixedUpdate = ((math.floor(self.timePerFixedUpdate * 100000) / 100000) * 0.9) + ((math.floor((end_time - start_time) * 100000) / 100000 ) * 0.1)

  if G_DebugTestForCreatureOverlap then
    local overlap_test_dict = {}
    for _, v in ipairs(self.actorArray) do
      if v.isTileBlocker and not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0 then
        local code = v.position.x .. ":" .. v.position.y
        if overlap_test_dict[code] then
          error("Two Creatures Overlap: " .. v.ID .. " and " .. overlap_test_dict[code])
        else
          overlap_test_dict[code]  = v.ID
        end
      end
    end
  end
  prof.instrumentSectionSeriesEnd("Actor")
--  print("Frame: " .. gFrame .. " Navs: " .. gNumberOfNavs or 0)
end
------------------------------------------------------------------------------------
function CActorManager:updateActorEnergy(tick)
  for _, v in ipairs(self.actorArray) do -- Update ALL actor energy
    if not v.isPlayer then
      v:alterEnergy(v.maxEnergy * G_Globals.energyRegainPerTick * tick)
    end
  end
end
------------------------------------------------------------------------------------
function CActorManager:getActorsWithActorType(t)
  local actors = {}
  for _, v in ipairs(self.actorArray) do -- Only really called by the Summon Brambles code to ensure not too many are created
    if v:isConscious() and v.actorType == t then
      actors[#actors+1] = v
    end
  end
  return actors
end

------------------------------------------------------------------------------------
function CActorManager:raiseAllDeadWithinRadius(d)
  local ret = false
  local actors_in_range = self:getAllSubChunkCreaturesFromMapPositionXYInRadius(self.player.position.x, self.player.position.y, d)

  for _, v in ipairs(actors_in_range) do
    if v.isCorpse and not v.isBoss and not v.actorData.isBoss then
      if v:getOrthogonalDistanceToActor(self.player) <= d then
        v:resurrect()
        ret = true
      end
    end
  end
  return ret
end

------------------------------------------------------------------------------------
function CActorManager:getFirstActorWithActorType(t)
  for _, v in ipairs(self.actorArray) do -- Only called by the code which checks if an area is clear of all baddies
    if v:isConscious() and v.actorType == t then
      return v
    end
  end
  return nil
end

------------------------------------------------------------------------------------
function CActorManager:getActiveActorsWithActorType(t)
  local actors = {}
  for _, v in ipairs(self.actorArray) do -- Checks for active actors of a specific type
    if v.actorType == t and v:isActive() then
      actors[#actors+1] = v
    end
  end
  return actors
end

------------------------------------------------------------------------------------
function CActorManager:getLivingActorsWithActorType(t)
  local actors = {}
  for _, v in ipairs(self.actorArray) do -- Checks for living actors of a specific type
    if v.actorType == t and not v.isDead and not v.isCorpse then
      actors[#actors+1] = v
    end
  end
  return actors
end
------------------------------------------------------------------------------------

function CActorManager:getKillableEnemyCount()
  local count = 0
  for _, v in ipairs(self.actorArray) do -- Checks for living actors of a specific type
    if self.player:isKillableEnemy(v) then
      count = count + 1
    end
  end
  return count
end

------------------------------------------------------------------------------------
function CActorManager:getLivingArenaEnemyCount()
  local count = 0
  for _, v in ipairs(self.actorArray) do -- Checks for living actors of a specific type
    if self.player:isKillableEnemy(v)
    and v.actorType ~= "sack_goblin"
    and v.actorType ~= "bramble_sprout"
    and v.actorType ~= "bramble" then
      count = count + 1
    end
  end
  return count
end

------------------------------------------------------------------------------------
function CActorManager:printDebugMessage(v)
  LogInfo("Frame: " .. G_Frame .. " " .. v:getDisplayName() .. " is thinking because player time is: " .. self.player.timeSpent .. " and creature's is: " .. v.timeSpent)
end

------------------------------------------------------------------------------------
-- cx and cy are camera positions representing the center of the world display
function CActorManager:addLivingActorsToDrawList()
  local h_dx, h_dy = self.display:getHalfWidthAndHeight()
  h_dx = h_dx - 1
  h_dy = h_dy - 1

  local map = self.map

  colourList[REFLECTION] = tools.cloneRGBA(G_SecondaryColour)
  colourList[REFLECTION][4] = 0.5

  local life_sight = self.player:isLifeSightActive()

  local array = self.player.subChunkNeighbours or {} -- Adding to draw list

  for _, v in pairs(array) do
    local visible = v:getIsVisibleToPlayer()
    local override_additive = not visible and life_sight and not v.actorData.isMachine and not v.isAway
    if visible or override_additive then
      if not v.isCorpse then
        self:draw(v, h_dx, h_dy, map, override_additive)
      end
    end
  end
end

------------------------------------------------------------------------------------
-- cx and cy are camera positions representing the center of the world display
function CActorManager:addDeadActorsToDrawList()
  local h_dx, h_dy = self.display:getHalfWidthAndHeight()
  h_dx = h_dx - 1
  h_dy = h_dy - 1

  local map = self.map

  colourList[REFLECTION] = tools.cloneRGBA(G_SecondaryColour)
  colourList[REFLECTION][4] = 0.5

  local array = self.player.subChunkNeighbours or {} -- Adding to draw list

  for _, v in pairs(array) do
    if v:getIsVisibleToPlayer() then
      if v.isCorpse then
        self:draw(v, h_dx, h_dy, map)
      end
    end
  end
end
-------------------------------------------------------
function CActorManager:getNumberOfVisibleActors() -- Only really used to check if a Targeting tutoria is shown
  local count = 0
  for _, v in ipairs(self.player.subChunkNeighbours) do -- Counting visible actors
    if v:getIsVisibleToPlayer() then
      count = count + 1
    end
  end
  return count
end
-------------------------------------------------------
function CActorManager:draw(v, h_dx, h_dy, map, override_additive)
  local is_world_outside = self.game:isWorldOutside()
  local actor_data = v.actorData
  local player = self.player
  local vec = v.drawPosition:clone()
  local player_parked_ship_only = is_world_outside and not v.isPlayer and v.actorType == "ship_player" and not v.isUnclaimed
  local is_ship = is_world_outside and (v.isSailing or v.isShip)

  local dodge_size = 0.5
  if v.dodgeTime > 0 then
    if v.dodgeDir == 0 then
      vec.y = vec.y - dodge_size * (v.dodgeTime / v.maxDodgeTime)
    elseif v.dodgeDir == 1 then
      vec.x = vec.x + dodge_size * (v.dodgeTime / v.maxDodgeTime)
    else
      vec.x = vec.x - dodge_size * (v.dodgeTime / v.maxDodgeTime)
    end
  end

  local is_threatened = false
  if v.villageSim then
    is_threatened = v:isEnemy(player) -- If you're a villager, whether you are aware or not is irrelevant. We need the player to know he's an enemy
  else
    is_threatened = v:threatExistsInDictionary() -- For everyone else, rely on threat status
  end

  if player:isScaryActive() then
    is_threatened = true
  end

  local pay_fine = v.grievance > 0 or v.actorType == "guard" and v:getFine() > 0

  local posx, posy = map:convertWorldXYToCameraRelativeMapXY(vec.x  + v.drawOffset.x,  vec.y + v.drawOffset.y + v.heightOffset) -- For drawing the character

  if v.isMimicking then
    posx, posy = map:convertWorldXYToCameraRelativeMapXY(vec.x,  vec.y + 0.1) -- For drawing the character
  end

  local _, posy2  = map:convertWorldXYToCameraRelativeMapXY(v.position.x, v.position.y) -- For calculating the bucket
  local _, posy3  = map:convertWorldXYToCameraRelativeMapXY(vec.x  + v.drawOffset.x,  vec.y + v.drawOffset.y) -- For drawing the shadow

  local mx = (posx + h_dx)    * G_Globals.tileSize
  local my = (posy + h_dy)    * G_Globals.tileSize - G_Globals.overallActorYOffset

  local my2 = (posy2 + h_dy)  * G_Globals.tileSize -- used for bucket calc
  local my3 = (posy3 + h_dy)  * G_Globals.tileSize - G_Globals.overallActorYOffset -- used for shadow

  local flip_x = 1
  local flip_y = 1

  if v.flipHorizontalForMovement and v.facingLeft == false then
    flip_x = -1
  end

  local bucket = math.ceil(my2) + G_Globals.tileSize -- offset the bucket a bit as this is a character

  bucket = bucket + v.bucketOffset

  local f = 1 + v.animFrame % #v.animation
  local frame = v.animation[f]

  local is_mad = false -- self.player.isMad
  local is_blind = player.isBlind and not player:isLifeSightActive()

  if is_mad then
    local sprite_index = v.ID % #self.randomSprites
    local corpse_index = v.ID % #self.randomCorpseSprites

    if not v.isCorpse then
      frame = self.randomSprites[sprite_index+1]
    elseif actor_data.corpse then
      frame = self.randomCorpseSprites[corpse_index + 1]
    end
  end

  local weapon = v:getMeleeWeaponData()
  local helmet = v:getHelmetData()

  local scale = 1
  if v.fallingTime > 0 then
    scale = scale / v.fallingTime
  end

  if v.isCorpse ~= true and v.fallingTime == 0 then
    self.display:addToSpriteBatch("shadow", REFLECTION, mx, my3 + actor_data.shadowOffset, 0, 1, 1, 0, 0, bucket, G_Globals.DEFAULT_BATCH, scale)
  end

  if v.isAmberite and not self.player.isMad then return end

  if not is_blind then
    my = my + v.bobY
    my3 = my3 + v.bobY + actor_data.statusChangeIconYOffset
  end

  if v.isCorpse ~= true and v.magicShieldType then
    local col = G_getCurrentStrobe(STROBE_WHITE_RED_X)
    self.display:addToSpriteBatch(v.magicShieldType, col, mx, my + actor_data.targetCursorYOffset, G_FixedFrame, 1, 1, 0, 0, bucket, G_Globals.DEFAULT_BATCH, scale)
  end

  local batch_number = G_Globals.DEFAULT_BATCH
  if override_additive then
    batch_number = G_Globals.XRAY_BATCH
  end

  local is_sailing = v.isSailing and self.game:isWorldOutside()

  if frame ~= nil then
    if is_sailing and ((not is_mad and not is_blind) or v.isPlayer) then
      if v.facingUp then
        if v.faction == "enemy" then frame = "ship_pirate_up" else frame = "ship_up" end
      elseif v.facingDown then
        if v.faction == "enemy" then frame = "ship_pirate_down" else frame = "ship_down" end
      else
        if v.faction == "enemy" then frame = "ship_pirate_left" else frame = "ship_left" end
      end
      self.display:addToSpriteBatch(frame, v.col, mx, my, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)

      if v.isPlayer then
        if self.game:isWorldOutside() and not v:isSneaking() then
          local index = 1 + math.floor(G_FixedFrame / 10) % 19
          index = math.abs(10 - index) + 1
          local spr = "radiating_lines_" .. index
          self.display:addToSpriteBatch(spr, TRANSPARENT, mx, my, G_FixedFrame, flip_x, flip_y, 0, 0, bucket, G_Globals.ADDITIVE_BATCH, scale)
        end
      end
    elseif is_blind and not v.isPlayer then
      if not v.isCorpse then
        self.display:addToSpriteBatch("question_mark", v.col, mx + 6, my, 0, 1, 1, 0, 0, bucket, batch_number, scale)
      end
    elseif ((v.humanSprites == nil or is_mad) and (not v.isPlayer)) then -- Draw non-humans that face 4 directions
      if is_mad then
        v.angle = 0
        flip_x = -1
        flip_y = 1
        if v.facingLeft then flip_x = 1 end
      elseif v.directions == 4 then
        flip_x = 1
        flip_y = 1
        if v.isCorpse then
          v.angle = 0
        else
          if v.facingUp then v.angle = 0
          elseif v.facingDown then v.angle = 180
          elseif v.facingLeft then v.angle = 270
          else v.angle = 90
          end
        end
      end

      mx = mx - (actor_data.statusChangeIconXOffset * flip_x)

      self.display:addToSpriteBatch(frame, v.col, mx, my, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
    else
      -------------------------------------------------------------------
      -- Draw composite human characters
      -------------------------------------------------------------------
      local facing = "left"
      if v.facingUp or v.facingDown then
        facing = "front"
      elseif v.facingLeft then
        facing = "left"
      end

      if v.sleepTime == 0 then
        if v.timeSinceForcedFacing > 20 then
          local index = math.floor(v.ID + (G_FixedFrame / 100) )
          facing = dollData.facings[1 + math.floor(tools.getRandomFloatWithIndex(index) * 3)]
        end
      end

      if v.isShowingCorpse then
        self.display:addToSpriteBatch(frame, v.col, mx, my, 0, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
      else
        if v.isPlayer then
          bucket = bucket + 1
          local sneak_y_offset = 0

          if v.giraffeTime and v.giraffeTime > 0 then
--            self.display:addToSpriteBatch("giraffe_1", v.col, mx, my + sneak_y_offset,                      v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
          else
            if self.game:getPlayerStats().isSneaking then sneak_y_offset = 2 end -- Move the sprite down a bit if sneaking!
            local size = "medium"

            local hat_y_offset    = dollData.yOffsets["hat"][size]     * G_Globals.spriteScale - sneak_y_offset * 2
            local weapon_y_offset = dollData.yOffsets["weapon"][size]  * G_Globals.spriteScale - sneak_y_offset
            local shield_y_offset = dollData.yOffsets["shield"][size]  * G_Globals.spriteScale - sneak_y_offset

            self.display:addToSpriteBatch("body_male" .. "_" .. size, v.col, mx, my + sneak_y_offset,                      v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)

            -- Legs
            local legs = v:getLegData()
            if legs and legs.dollSprite then self.display:addToSpriteBatch(legs.dollSprite .. "_" .. size,  v.col, mx, my, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end

            -- Top
            local top = v:getTopData()
            if top and top.dollSprite then self.display:addToSpriteBatch(top.dollSprite .. "_" .. size,  v.col, mx, my + sneak_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end

            -- Cloak
            local cloak = v:getCloakData()
            if cloak and cloak.dollSprite then self.display:addToSpriteBatch(cloak.dollSprite .. "_" .. size,  v.col, mx, my + sneak_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end

            -- Draw the head if appropriate
            local is_to_draw_head = helmet == nil or not (helmet.dollSprite and dollData.hatsHidingHeads[helmet.dollSprite])
            if is_to_draw_head              then self.display:addToSpriteBatch("head_male_bald" .. "_" .. facing, v.col, mx, my - hat_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end
            if is_to_draw_head and v.beard  then self.display:addToSpriteBatch(v.beard .. "_" .. facing,          v.col, mx, my - hat_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end

            -- Draw the hat if appropriate
            if helmet and helmet.dollSprite then self.display:addToSpriteBatch(helmet.dollSprite .. "_" .. facing,  v.col, mx, my - hat_y_offset,       v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end

            if self.game:shouldHaveWeaponOut() then
              if v.meleeWeaponVisualCooldownTime == 0 and weapon ~= nil and not tools.isStringBlank(weapon.dollSprite) then
                self.display:addToSpriteBatch(weapon.dollSprite, v.col, mx, my - weapon_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
              end

              if not v.isShielding then
                weapon = v:getRangedWeaponData()
                if weapon and not tools.isStringBlank(weapon.dollSprite) then
                  self.display:addToSpriteBatch(weapon.dollSprite, v.col, mx-3 * flip_x, my - weapon_y_offset, v.angle, -flip_x, flip_y, 0, 0, bucket, batch_number, scale)
                end
              end

              local shield = v:getShieldData()
              if v.isShielding and not tools.isStringBlank(shield.dollSprite) then
                self.display:addToSpriteBatch(shield.dollSprite, v.col, mx, my - shield_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
              end
            end
          end

          if self.game:isAmberbaneInEffect() then
            local index = 1 + math.floor(G_FixedFrame / 10) % 19
            index = math.abs(10 - index) + 1
            local spr = "radiating_lines_" .. index
            self.display:addToSpriteBatch(spr, TRANSPARENT, mx, my, G_FixedFrame, flip_x, flip_y, 0, 0, bucket, G_Globals.ADDITIVE_BATCH, scale)
          end

--          if is_wading then
--            self.display:addToSpriteBatch("leg_ripple_" .. 1 + (math.floor(gFrame /5)% 3), v.col, mx, my + 20, 0, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
--          end
        else
        -- Draw humanoids
          local hat_y_offset    = v.humanSprites.hatYOffset     * G_Globals.spriteScale
          local weapon_y_offset = v.humanSprites.weaponYOffset  * G_Globals.spriteScale
          local shield_y_offset = v.humanSprites.shieldYOffset  * G_Globals.spriteScale

          self.display:addToSpriteBatch(v.humanSprites.body,                                                  v.col, mx, my,                      v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
          self.display:addToSpriteBatch(v.humanSprites.legs,                                                  v.col, mx, my,                      v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
          if v.humanSprites.top     then self.display:addToSpriteBatch(v.humanSprites.top,                    v.col, mx, my,                      v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end
          if v.humanSprites.cloak   then self.display:addToSpriteBatch(v.humanSprites.cloak,                  v.col, mx, my,                      v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end
          if v.humanSprites.head    then self.display:addToSpriteBatch(v.humanSprites.head .. "_" .. facing,  v.col, mx, my - hat_y_offset,       v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end
          if v.humanSprites.beard   then self.display:addToSpriteBatch(v.humanSprites.beard .. "_" .. facing, v.col, mx, my - hat_y_offset,       v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end
          if v.humanSprites.hat     then self.display:addToSpriteBatch(v.humanSprites.hat  .. "_" .. facing,  v.col, mx, my - hat_y_offset,       v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale) end
          if is_threatened or v.wasPrisoner then
            if weapon ~= nil and not tools.isStringBlank(weapon.dollSprite) then
              self.display:addToSpriteBatch(weapon.dollSprite, v.col, mx, my - weapon_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
            end

            if not v.isShielding then
              weapon = v:getRangedWeaponData()
              if v.meleeWeaponVisualCooldownTime == 0 and weapon and not tools.isStringBlank(weapon.dollSprite) then
                self.display:addToSpriteBatch(weapon.dollSprite, v.col, mx-3 * flip_x, my - weapon_y_offset, v.angle, -flip_x, flip_y, 0, 0, bucket, batch_number, scale)
              end
            end

            local shield = v:getShieldData()
            if v.isShielding and not tools.isStringBlank(shield.dollSprite) then
              self.display:addToSpriteBatch(shield.dollSprite, v.col, mx, my - shield_y_offset, v.angle, flip_x, flip_y, 0, 0, bucket, batch_number, scale)
            end
          end
        end
      end
    end
  end

  local icon_flash_period = 40
    -- Draw status icons

  if G_FixedFrame % icon_flash_period > 20 then
    local status_icons = {}
    local icon_count = 0
    if not v.isCorpse and v.fallingTime == 0 and not v.isMimicking then
      if (v.faction ~= actor_data.faction and v.faction == "player") or (v.charmedByID == self.player.ID) or v.isFollowingPlayer then table.insert(status_icons, "tiny_heart"); icon_count = icon_count + 1 end

      if v.alertTimer and v.alertTimer > 0 then
      elseif player_parked_ship_only then
        table.insert(status_icons, "tiny_shield"); icon_count = icon_count + 1
      elseif is_ship then
        -- Don't generally show ship icons
      else
        if v.isDeaf                         then  table.insert(status_icons, "tiny_deaf");        icon_count = icon_count + 1 end
        if v:isEnrageActive()               then  table.insert(status_icons, "tiny_enraged");     icon_count = icon_count + 1 end
        if v:isBombActive()                 then  table.insert(status_icons, "tiny_bomb");        icon_count = icon_count + 1 end
        if v.isRotting                      then  table.insert(status_icons, "rot");              icon_count = icon_count + 1 end
        if v.isMad                          then  table.insert(status_icons, "mad");              icon_count = icon_count + 1 end
        if v.isStunned                      then  table.insert(status_icons, "stun");             icon_count = icon_count + 1 end
        if v.isTorpid                       then  table.insert(status_icons, "torpor");           icon_count = icon_count + 1 end
        if v.isBlind                        then  table.insert(status_icons, "blind");            icon_count = icon_count + 1 end
        if v.isWet                          then  table.insert(status_icons, "wet");              icon_count = icon_count + 1 end
        if v.isOily                         then  table.insert(status_icons, "oily");             icon_count = icon_count + 1 end
        if v.negateTime > 0 or v.isNegated  then  table.insert(status_icons, "tiny_cross");       icon_count = icon_count + 1 end
        if v.sleepTime > 0                  then  table.insert(status_icons, "sleeping");         icon_count = icon_count + 1
        elseif v:isUnaware()                then  table.insert(status_icons, "unaware");          icon_count = icon_count + 1 end
        if v.isInvulnerable and (not v.isShip or not v.isUnclaimed) then  table.insert(status_icons, "tiny_shield");      icon_count = icon_count + 1 end
        if v.isVulnerable                   then  table.insert(status_icons, "vulnerable");       icon_count = icon_count + 1 end
        if v.puppetTime > 0                 then  table.insert(status_icons, "tiny_puppet");      icon_count = icon_count + 1 end
        if v:isLuckActive()                 then  table.insert(status_icons, "tiny_lucky");       icon_count = icon_count + 1 end
        if v:isRetributionActive()          then  table.insert(status_icons, "tiny_retribution"); icon_count = icon_count + 1 end
        if v:isFrenzyActive()               then
          table.insert(status_icons, "tiny_frenzy");      icon_count = icon_count + 1 end
      end
    end

    local tiny_index = (math.floor(G_FixedFrame / icon_flash_period) % icon_count) + 1
    if icon_count > 0 then
      self.display:addToSpriteBatch(status_icons[tiny_index], WHITE, mx + (actor_data.statusChangeIconXOffset * flip_x), my3 - 24 + (v.heightOffset * 50), 0, 1, 1, 0, 0, bucket+2, G_Globals.DEFAULT_BATCH, scale)
    end
  end

  if v.alertTimer and v.alertTimer > 0 then
    local size = 1 - (v.alertTimer / G_Globals.alertTimerSpriteTime) -- From 0-1
    size = (size * 8) % 1
    size = 0.5 + size * 2
    self.display:addToSpriteBatch("exclamation_mark", STROBE_RED_XY, mx, my3 - 46, 0, size, size, 0, 0, bucket + 30, G_Globals.DEFAULT_BATCH, scale)
  elseif G_FixedFrame % icon_flash_period > (icon_flash_period / 2) then
    if v.villageName and not v.isCorpse and v.fallingTime == 0 then
      if pay_fine then
        self.display:addToSpriteBatch("devotion", STROBE_RED_XY, mx, my3 - 46, 0, 1, 1, 0, 0, bucket + 30, G_Globals.DEFAULT_BATCH, scale)
      end
    end

    if not v.isCorpse then
      if v.groupAttackingMe or v.isBeingBoarded then
        self.display:addToSpriteBatch("overworld_battle_icon", STROBE_RED_XY, mx, my, 0, 1, 1, 0, 0, bucket + 31, G_Globals.DEFAULT_BATCH, scale)
      end

      -- Show villagers being threateneed
      if v.faction == "player" then
        if (not pay_fine and is_threatened and not v.isPlayer and not v.isSailing) then
          self.display:addToSpriteBatch("exclamation_mark", STROBE_RED_XY, mx, my3 - 46, 0, 1, 1, 0, 0, bucket + 30, G_Globals.DEFAULT_BATCH, scale)
        end
      elseif v.faction == "none" then
        if is_threatened then
          self.display:addToSpriteBatch("exclamation_mark", STROBE_RED_XY, mx, my3 - 46, 0, 1, 1, 0, 0, bucket + 30, G_Globals.DEFAULT_BATCH, scale)
        end
      end
    end
  end
end

----------------------------
function CActorManager:findRandomTeleportXYWithinArea(actor, x1, y1, x2, y2)
  for _ = 1, 1000 do
    G_PreRandomFunctionName = "findRandomTeleportXYWithinArea: x"
    local x = tools.random(x1, x2)
      G_PreRandomFunctionName = "findRandomTeleportXYWithinArea: y"
    local y = tools.random(y1, y2)
    if self:canActorSpawnAtWorldXY(actor, x, y) then
      return x, y
    end
  end
end

----------------------------
function CActorManager:teleportActorToEmptyPositionWithinArea(actor, x1, y1, x2, y2)
  local x, y = actor.position.x, actor.position.y
  G_PreRandomFunctionName = "teleportActorToEmptyPositionWithinArea: choose random diagonal to use as a multiplier for the spiral"
  local mult = tools.around4Diagonal[tools.random(4)]
  for i = 1, #G_SpiralTable do
    local nx = x + (G_SpiralTable[i][1] * mult[1])
    local ny = y + (G_SpiralTable[i][2] * mult[2])
    if nx >= x1 and ny >= y1 and nx <= x2 and ny <= y2
    and self:canActorSpawnAtWorldXY(actor, nx, ny) then
      actor:teleportTo(nx, ny)
      return
    end
  end

  LogInfo("Could not find a safe place for this actor to go inside this area. Killing it!")
  actor:reduceHealthAndDieIfAppropriate(99999)
end
----------------------------
function CActorManager:teleportActorToEmptyPositionOutsideArea(actor, x1, y1, x2, y2)
  local x, y = actor.position.x, actor.position.y
  G_PreRandomFunctionName = "teleportActorToEmptyPositionOutsideArea: choose random diagonal to use as a multiplier for the spiral"
  local mult = tools.around4Diagonal[tools.random(4)]
  for i = 1, #G_SpiralTable do
    local nx = x + (G_SpiralTable[i][1] * mult[1])
    local ny = y + (G_SpiralTable[i][2] * mult[2])
    if nx < x1 or ny < y1 or nx > x2 or ny > y2
    and self:canActorSpawnAtWorldXY(actor, nx, ny) then
      actor:teleportTo(nx, ny)
      return
    end
  end

  LogInfo("Could not find a safe place for this actor to go outside this area. Killing it!")
  actor:reduceHealthAndDieIfAppropriate(99999)
end

----------------------------
function CActorManager:isABossAlive()
  for _, v in ipairs(self.actorArray) do -- Checks ALL actors for a living boss
    if v.actorData.isBoss and not v.isCorpse and v.fallingTime == 0 then
      return true
    end
  end
  return false
end

----------------------------
function CActorManager:killAllSummonsBelongingTo(actor)
  for _, v in ipairs(self.actorArray) do -- Checks ALL creatures to check for summons by this actor
    if v.charmedByID == actor.ID and not v.isCorpse and v.fallingTime == 0 then
      v:reduceHealthAndDieIfAppropriate(99999)
    end
  end
end

----------------------------
function CActorManager:killAllEnemies()
  for _, v in ipairs(self.actorArray) do -- Kills ALL enemy creatures
    if v.faction == "enemy" and not v.isCorpse and v.fallingTime == 0 then
      v:reduceHealthAndDieIfAppropriate(99999)
    end
  end
end


----------------------------
function CActorManager:removeActorAtIndex(a)
  local actor = self.actorArray[a]

  actor:removeMagicShieldsIAmSolelyResponsibleFor()

  -- Break any 'CharmedBy' links with this dead actor
  for _, v in ipairs(self.actorArray) do -- Part of removing an actor from
    if v.charmedByID == actor.ID then
      v.charmedByID = nil
    end

    if v.target == actor then
      v:clearTarget() -- Kill any targets pointing to this creature
    end
  end

  -- Remove creatures from the XY record as well
  for _, array in pairs(self.creaturesAtXYDictionary) do
    for id, creature in pairs(array) do
      if creature.ID == actor.ID then
        array[id] = nil
      end
    end
  end

  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(actor.position.x, actor.position.y)
  actor:clearNavigationCostAtMapXY(map_x, map_y)
  self.actorIDDictionary[actor.ID] = nil
  table.remove(self.actorArray, a)
  self.numberOfActors = self.numberOfActors - 1

  if actor.isCreature then -- i.e. is this NOT a Bloodstone
    if actor.isAmberite then
      self.numberOfAmberites = self.numberOfAmberites - 1
    end

    self.numberOfMonsters = self.numberOfMonsters - 1
    if not actor.isCorpse -- Corpses have already accounted for removing a living monster
    and not actor.hasVanished then -- Similarly, so have 'vanished' monsters
      self.numberOfLivingMonsters = self.numberOfLivingMonsters - 1
    end

    if actor.actorData.brainFunction ~= "brainStatic" then
      self.numberOfNonStaticMonsters = self.numberOfNonStaticMonsters - 1
    end
  end
end


----------------------------
function CActorManager:debugCheckActors()
  -- Checks and balances
  local number_of_corpses = 0
  local number_of_monsters = 0
  local number_of_amberites = 0
  local number_of_static_monsters = 0
  for _, v in ipairs(self.actorArray) do -- Needs to check ALL actors for a specific ID
    if not v.isPlayer then
      if v.actorData.brainFunction == "brainStatic" then
        number_of_static_monsters = number_of_static_monsters + 1
      end

      if v.isCreature then
        number_of_monsters = number_of_monsters + 1
      end

      if v.isAmberite then
        number_of_amberites = number_of_amberites + 1
      end

      if v.isCorpse then
        number_of_corpses = number_of_corpses + 1
      else
        local z = 0
      end
    end
  end

  assert(number_of_monsters         == self.numberOfMonsters, "Monster count is incorrect")
  assert(number_of_corpses          == self.numberOfMonsters - self.numberOfLivingMonsters, "Corpse count and living monster count do not add up to total monster count")
  assert(number_of_amberites        == self.numberOfAmberites, "Amberite count is incorrect")
  assert(number_of_static_monsters  == self.numberOfMonsters - self.numberOfNonStaticMonsters, "Static monster count is incorrect")
end

----------------------------
function CActorManager:removeActorWithID(a)
  for i, v in ipairs(self.actorArray) do -- Needs to check ALL actors for a specific ID
    if v.ID == a then
      self:removeActorAtIndex(i)
      return
    end
  end
  error("Failed attempt to remove actor with ID: " .. a)
end

----------------------------
function CActorManager:removeActorWithUniqueName(a)
  for i, v in ipairs(self.actorArray) do -- Needs to check ALL actors for a specific name
    if v.uniqueName == a then
      self:removeActorAtIndex(i)
      return
    end
  end
  error("Failed attempt to remove actor with Unique Name: " .. a)
end


----------------------------
function CActorManager:cleanupOutOfBoundsActors()
  for i = #self.actorArray, 1, -1 do -- Needs to check ALL actor bounds
    local v = self.actorArray[i]
    if v.isPlayer ~= true and v.inBounds == false and (not v.isShip or v.faction ~= "player") then
      -- Do whatever weird stuff you need to do to any 'permanent' actors linked to this thing
      self:removeActorAtIndex(i)
      self.game:cleanupPlayerTargets()
      self.game:clearMercenaryNameWithUID(v.uniqueName)
--      print("Clearing MERC name")
--      printStack()
    end
  end
end
----------------------------
function CActorManager:cleanupDeadActors()
  local corpses = {}
  for i = #self.actorArray, 1, -1 do -- Needs to clean up ALL dead actors
    local v = self.actorArray[i]

    -- Ships usually don't drop a corpse, but since they cannot be resurrected, we HAVE to get rid of them
    if (v.actorType == "ship_player" or v.actorType == "ship_enemy" or v.actorType == "ship_trader") and v.isCorpse then
      v.isDead = true
    end

    if v.isCorpse and not v.isDead then
      if v.actorData.corpse then  -- has a corpse, so don't remove yet!
        v.distanceToPlayer = v:getDistanceToActor(self.player) -- update the distance for sorting purposes
        corpses[#corpses + 1] = v
      else
        v.isDead = true -- No corpse, so prepare for removal
      end
    end

    if v.isDead and not v.isPlayer then
      self:removeActorAtIndex(i)
    end
  end

  ------------------------------------------------
  -- Only allow a set number of corpses to exist
  -- MOOO to fix!
  local number_of_corpses_to_remove = math.max(0, #corpses - G_Globals.maxCorpses)
  -- Sort based on distance
  if number_of_corpses_to_remove > 0 then
    table.sort(corpses, function(a, b) return a.distanceToPlayer > b.distanceToPlayer end)
    for i = 1, number_of_corpses_to_remove do
      local corpse = self:getActorWithID(corpses[i].ID)
      if corpse and corpse.isCorpse and not corpse.isDead then
        self:removeActorWithID(corpses[i].ID) -- THIS SEEMS TO SOMETIMES ATTEMPT TO KILL THINGS THAT HAVE ALREADY BEEN KILLED
      end
    end
  end
  ------------------------------------------------
end

------------------------------------------------------------------------------------
-- This returns a REAL WORLD location, NOT a map location
function CActorManager:findRandomLocationWithinRangeForMonsterSpawn()
  local dist      = G_Globals.halfTileScreenWidth
  local half_dist = math.floor(dist / 2)

  G_PreRandomFunctionName = "actormanager: findRandomLocationWithinRangeForMonsterSpawn: dir"
  local dir = tools.random(4)
  local of_x = tools.aroundNESW[dir][1]
  local of_y = tools.aroundNESW[dir][2]
  local wibble_x = math.abs(of_y) -- Yes, we use the OPPOSITE axis
  local wibble_y = math.abs(of_x) -- because that gives us the tangent
  G_PreRandomFunctionName = "actormanager: findRandomLocationWithinRangeForMonsterSpawn: x range"
  wibble_x = wibble_x * tools.random(-half_dist, half_dist)
  G_PreRandomFunctionName = "actormanager: findRandomLocationWithinRangeForMonsterSpawn: y range"
  wibble_y = wibble_y * tools.random(-half_dist, half_dist)

  local x = math.floor(of_x * dist + G_Globals.cameraPosition.x + wibble_x)
  local y = math.floor(of_y * dist + G_Globals.cameraPosition.y + wibble_y)

  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(x,y)

  if self:getCreatureAtWorldXY(cx, cy) then return end

  local cell = self.map:getCellXYZeroIndexed(cx, cy)
  return x, y, CCellData.cellTypeArray[cell.typeIndex], cell
end

------------------------------------------------------------------------------------
-- This returns a REAL WORLD location, NOT a map location
function CActorManager:findRandomWalkableAmberLocationWithinRangeForMonsterSpawn()
  G_PreRandomFunctionName = "findRandomAmberLocationWithinRangeForMonsterSpawn"
  local dir = tools.random(8)
  local x = math.floor(tools.around8[dir][1] + self.player.position.x)
  local y = math.floor(tools.around8[dir][2] + self.player.position.y)

  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(x,y)

  local cell = self.map:getCellXYZeroIndexed(cx, cy)

  local cell_data = CCellData.cellTypeArray[cell.typeIndex]

  if cell.isAmber and cell_data.isWalkable then
    if self:getCreatureOrBlockPositionAtWorldXY(cx, cy) then return end

    return x, y, CCellData.cellTypeArray[cell.typeIndex], cell
  end
end

------------------------------------------------------------------------------------
-- This returns a WORLD location, NOT a map location
function CActorManager:findRandomDirectionalLocationWithinRangeForMonsterSpawn(dir, monster_name)
  local scatter = 3

  local offset = {0,0}
  if dir >=1 and dir <= 4 then
    offset    = tools.aroundNESW[dir]
  end
  local dist      = scatter * 0.6 -- The dist is only a BIAS toward the direction of combat

  local ofs_x = offset[1] * dist + tools.random(-scatter, scatter)
  local ofs_y = offset[2] * dist + tools.random(-scatter, scatter)

  local px, py = self.player.position.x, self.player.position.y
  local x = math.ceil(px + ofs_x)
  local y = math.ceil(py + ofs_y)

  return self:findNearbyWorldXYWithinMovementPossibilityForCreatureWithName(monster_name, px, py, x, y)
end

------------------------------------------------------------------------------------
function CActorManager:findNearbyWorldXYForActor(actor, x, y, exclude_center, ignore_creatures)
  if not exclude_center then
    if self:canActorSpawnAtWorldXY(actor, x, y) then return x, y end
  end

  local start = 1
  local mult = tools.around4Diagonal[tools.random(4)] -- around4Diagonal is the same as a set of multiplications starting at normal, x_flip, y_flip, both_flip

  for i = 1, 4 do
    local nx = x + (tools.aroundNESW[i][1] * mult[1])
    local ny = y + (tools.aroundNESW[i][2] * mult[2])
    if self:canActorSpawnAtWorldXY(actor, nx, ny, ignore_creatures) then return nx, ny end
  end

  if exclude_center then start = 2 end
  for i = start, 100 do
    local nx = x + (G_SpiralTable[i][1] * mult[1])
    local ny = y + (G_SpiralTable[i][2] * mult[2])
    if self:canActorSpawnAtWorldXY(actor, nx, ny, ignore_creatures) then return nx, ny end
  end

  return nil
end


------------------------------------------------------------------------------------
function CActorManager:findNearbyWorldXYWithinMovementPossibilityForCreatureWithName(monster_name, origin_x, origin_y, x, y)
  local mult = tools.around4Diagonal[tools.random(4)]

  for i = 1, 100 do
    local nx = x + G_SpiralTable[i][1] * mult[1]
    local ny = y + G_SpiralTable[i][2] * mult[2]
    if self:canCreatureWithNameSpawnAtWorldXY(monster_name, nx, ny) and self.map:basicLOMBetweenWorldXY(origin_x, origin_y, nx, ny) then return nx, ny end
  end

  return nil
end
------------------------------------------------------------------------------------
function CActorManager:findNearbyWorldXYForCreatureWithName(monster_name, x, y, exclude_center, ignore_creatures)
  local mult = tools.around4Diagonal[tools.random(4)] -- Swap around the x and y values so we're spiralling in different directions
  local start = 1
  if exclude_center then start = 2 end
  for i = start, 100 do
    local nx = x + G_SpiralTable[i][1] * mult[1]
    local ny = y + G_SpiralTable[i][2] * mult[2]
    if self:canCreatureWithNameSpawnAtWorldXY(monster_name, nx, ny, ignore_creatures) then return nx, ny end
  end

  return nil
end
-----------------------------------------------------------------------------------------
function CActorManager:findArrayOfNearbyWorldXYForCreatureWithName(monster_name, x, y, exclude_center, ignore_creatures)
  local list = {}
  local mult = tools.around4Diagonal[tools.random(4)] -- Swap around the x and y values so we're spiralling in different directions
  local start = 1
  if exclude_center then start = 2 end
  for i = start, 100 do
    local nx = x + G_SpiralTable[i][1] * mult[1]
    local ny = y + G_SpiralTable[i][2] * mult[2]
    if self:canCreatureWithNameSpawnAtWorldXY(monster_name, nx, ny, ignore_creatures) then list[#list + 1] = {nx, ny} end
  end

  return list
end

------------------------------
-- Used when we know we want to summon more than one creature in VERY close proximity
function CActorManager:getListOfSummonLocationsBasedOnAroundTable(creature_type, position, around, ignore_creatures)
  local list = {}

  for _, v in ipairs(around) do
    local x = position.x + v[1]
    local y = position.y + v[2]
    if self:canCreatureWithNameSpawnAtWorldXY(creature_type, x, y, ignore_creatures) then
      list[#list + 1] = {x , y}
    end
  end

  G_PreRandomFunctionName = "getListOfSummonLocationsBasedOnAroundTable: shuffling"
  return tools.getRandomisedArrayUsingToolRandom(list)
end
------------------------------------------------------------------------------------
function CActorManager:canCreatureWithNameSpawnAtWorldXY(name, x, y, ignore_creatures)
  if not ignore_creatures then
    local a = self:getCreatureAtWorldXY(x, y)
    if a and not a.isCorpse then return false end
  end

  local monster_data = self.actorData[name]
  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(x,y)

  if not self.map:isPositionInMapXYZeroIndexed(cx, cy) then return false end
  if self.game:isXYInFleeZone(cx, cy) then return end

  local cell      = self.map:getCellXYZeroIndexed(cx, cy)
  local cell_data = CCellData.cellTypeArray[cell.typeIndex]

  if CCellData.cellIsClosedDoor[cell_data.root] then return false end

  if (monster_data.isWalking   and cell_data.isWalkable)
  or (monster_data.isSwimming  and cell_data.isSwimmable)
  or (monster_data.isFlying    and cell_data.isFlyable)
  or (cell_data.isWalkable and not (monster_data.isWalking or monster_data.isSwimming or monster_data.isFlying)) then -- Allow things to spawn if they can't move, but there's a walkable floor
    return true
  end
  return false
end

------------------------------------------------------------------------------------
function CActorManager:alterStatusChangesInSquaresNearWorldXY(x, y, status, amount)
  for _, v in ipairs(tools.aroundNSEWCenter) do
    local nx = x + v[1]
    local ny = y + v[2]
    local c = self:getCreatureAtWorldXY(nx, ny)
    if c then
      c:alterStatusEffectFractionAndReturnIfAffected(status, amount)
    end
  end
end

------------------------------------------------------------------------------------
function CActorManager:canActorSpawnAtWorldXY(actor, x, y, ignoring_creatures)
  local world_data = self.game.currentWorldData
  -- Check if we're being generated outside the legal area
  local nx, ny = x, y
  if world_data.isOverworld then
    x = math.clamp(x, 8, world_data.width-9)
    y = math.clamp(y, 8, world_data.height-9)
  else
    x = math.clamp(x, world_data.minX, world_data.maxX)
    y = math.clamp(y, world_data.minY, world_data.maxY)
  end
  if nx ~= x or ny ~= y then return false end

  if not ignoring_creatures then
    local others = self:getAllCreaturesAtWorldXY(x, y)
    for _, other in ipairs(others) do
      if other and other.ID ~= actor.ID then
        return false
      end
    end
  end

  local monster_data = actor.actorData
  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(x,y)

  if not self.map:isPositionInMapXYZeroIndexed(cx, cy) then return false end
  if self.game:isXYInFleeZone(cx, cy) then return false end

  local cell      = self.map:getCellXYZeroIndexed(cx, cy)
  local cell_data = CCellData.cellTypeArray[cell.typeIndex]
  if not CCellData.cellIsClosedDoor[cell_data.name] then
    if (monster_data.isWalking   and cell_data.isWalkable)
    or (monster_data.isSwimming  and cell_data.isSwimmable)
    or (monster_data.isFlying    and cell_data.isFlyable)
    or (cell_data.isWalkable and not (monster_data.isWalking or monster_data.isSwimming or monster_data.isFlying)) then -- Allow things to spawn if they can't move, but there's a walkable floor
      return true
    end
  end
  return false
end

------------------------------------------------------------------------------------
function CActorManager:doesActorOfTypeExist(t)
  for _, v in ipairs(self.actorArray) do -- (Used to check for Yeleba) Needs to check ALL actors to see if one of this type exists
    if v.actorType == t then
      return true
    end
  end
  return false
end

------------------------------------------------------------------------------------
function CActorManager:getRelicBoss() -- Used to check for a boss when a Reset Stone is used
  for _, v in ipairs(self.actorArray) do -- Need to check ALL actors for a relic boss
    if v.actorData.isRelicBoss then
      if not v.isCorpse and not v.isDead then
        return v
      end
    end
  end
  return nil
end


------------------------------------------------------------------------------------
function CActorManager:spawnYeleba()
  local yeleba_range = 20
  if not self.game.speechArea:isPropertyNonZero("killed_yeleba") then
    local rx, ry = self.map:convertWorldXYToCameraRelativeMapXY(self.game.yelebaStartX, self.game.yelebaStartY)
    if math.max(math.abs(rx), math.abs(ry)) < G_Globals.monsterCullDistance then
      if not self:doesActorOfTypeExist("sea_monster") then
        local dx = math.abs(self.player.position.x - self.game.yelebaStartX)
        local dy = math.abs(self.player.position.y - self.game.yelebaStartY)
        if math.max(math.abs(dx), math.abs(dy)) < yeleba_range then
          LogInfo("Spawning Yeleba")
          local yeleba = self:addActor("sea_monster", self.game.yelebaStartX, self.game.yelebaStartY)
          return
        end
      end
    end
  end
end

------------------------------------------------------------------------------------
function CActorManager:getIdealMonsterLevel()
  local ideal_monster_level = 0
  local xp = self.game:getPlayerStats().totalExperience

  local base = G_Globals.XPBaseCost
  local mult = G_Globals.XPMultPerLevel

  for i = 1, 100 do
    if xp > base * i * mult then
      ideal_monster_level = i
    end
  end
  return math.floor(ideal_monster_level * G_Globals.levelToMonsterLevelConversion) + 1
end

------------------------------------------------------------------------------------
function CActorManager:spawnSpecificOutsideEnemy(enemy, x, y)
  prof.timeSection("spawnSpecificOutsideEnemy", 1)
  local group_data = self:getMonsterGroupWithName(enemy)
  local actor = nil
  if enemy == "ship_player" then
    actor = self:addActor("ship_player", x, y)
  elseif enemy == "ship_trader" then
    actor = self:addActor("ship_trader", x, y)
    actor:setMonsterGroupNameThisTurnsIntoOnContact("sailors")
  elseif group_data and group_data.isShip and group_data.faction == "enemy" then
    actor = self:addActor(enemy, x, y)
    actor:setMonsterGroupNameThisTurnsIntoOnContact(enemy)--group_data.subGroup)
  else
    actor = self:addActor("overworld_enemy", x, y)
    actor:setMonsterGroupNameThisTurnsIntoOnContact(enemy)
  end
  prof.timeSection("spawnSpecificOutsideEnemy")
  return actor
end
------------------------------------------------------------------------------------
function CActorManager:spawnSingleMonsterAtXYWithStatusEffects(monster_name, x, y, statuses, trader_id_override)
  local actor = nil
  if x ~= nil and y ~= nil then
    actor = self:addActor(monster_name, x, y)

    for _, v in ipairs(statuses) do
      local s = G_Globals.statusToStatusName[v]
      G_PreRandomFunctionName = "spawnGroupWithNameDirectionAndStatuses: alter status effects"
      actor:alterStatusEffectFractionAndReturnIfAffected(s, tools.random(), true)
    end

    if trader_id_override and actor.actorType == "trader" then
      actor:forceToTraderZoomedWithRandomiser(trader_id_override)
    end
  end
  return actor
end
------------------------------------------------------------------------------------
function CActorManager:getMonsterArrayFromGroupWithName(group_name)
  assert(group_name, "Group name cannot be nil!")

  local group_data = self:getMonsterGroupWithName(group_name)

  assert(group_data, "Group data for group with name: " .. group_name .. " does not exist.")
  local count = tools.random(group_data.minNumberToSpawn, group_data.maxNumberToSpawn)

  local list = {} -- Things to spawn

  -- Deal with guaranteed spawns first
  group_data.guaranteedSpawns = group_data.guaranteedSpawns or {}
  for _, v in ipairs(group_data.guaranteedSpawns) do
    table.insert(list, v)
    count = count - 1
  end

  -- Add all probabilistic enemies afterward
  if count > 0 then
    for _ = 1, count do
      G_PreRandomFunctionName = "getMonsterArrayFromGroupWithName: choose a group"
      table.insert(list, tools.weightedChoice(group_data.spawnDictionary))
    end
  end
  return list
end
------------------------------------------------------------------------------------
function CActorManager:spawnGroupWithNameDirectionAndStatuses(group_name, direction, statuses, trader_id_override, monster_health_fractions, extra_enemy_count)
  if G_EnableInstrumentation then
    self.spawnGroupWithNameDirectionAndStatuses= prof.instrumentFunc("spawnGroupWithNameDirectionAndStatuses(")
  end

  extra_enemy_count = extra_enemy_count or 0
  local actors = nil

  -- A horrible kludge
  if direction == nil then
    direction = tools.random(4)
  end

  assert(direction, "No direction given")
  statuses = statuses or {}
  local group_data = self:getMonsterGroupWithName(group_name)

  assert(group_data, "Group data for group with name: " .. group_name .. " does not exist.")
  local count = tools.random(group_data.minNumberToSpawn, group_data.maxNumberToSpawn) + extra_enemy_count

  local list = {} -- Things to spawn

  -- Deal with guaranteed spawns first
  group_data.guaranteedSpawns = group_data.guaranteedSpawns or {}
  for _, v in ipairs(group_data.guaranteedSpawns) do
    table.insert(list, v)
    count = count - 1
  end

  -- Add all probabilistic enemies afterward
  if count > 0 then
    for _ = 1, count do
      G_PreRandomFunctionName = "spawnGroupWithNameDirectionAndStatuses: choose a group"
      table.insert(list, tools.weightedChoice(group_data.spawnDictionary))
    end
  end

  local xys = {}
  local world = self.game.currentWorldName
  if world == "Zoom" then world = self.game:getPlayerStats().currentZoomRawWorldName or "Zoom" end
  local spawn_triggers  = self.game.triggerData:getAllTriggersOnLevelWithActionName(self.game:getPlayerStats().currentZoomRawWorldName, "monster") or {}
  local spawn_count     = #list

  -- Fill the XY index with triggers
  local monster_index = 1
  for i = 1, #spawn_triggers do
    if monster_index > #list then break end
    local trig = spawn_triggers[i]
    xys[#xys+1] = {x = trig.x, y = trig.y}

    local actor = self:spawnSingleMonsterAtXYWithStatusEffects(list[monster_index], trig.x, trig.y, statuses, trader_id_override)
    if actor then
      monster_index = monster_index + 1
      if actors == nil then actors = {actor} end
    end
  end

  local locations = self.map:getNonIllegalSpawnLocationsLinkedTo(self.player.position.x, self.player.position.y, 6)

  -- And the random positions
  for i = monster_index, spawn_count do
    local monster_name = list[i]
    local x, y = self:findRandomDirectionalLocationWithinRangeForMonsterSpawn(direction, monster_name)

    if locations[x .. ":" .. y] then
      xys[#xys+1] = {x = x, y = y}
      local actor = self:spawnSingleMonsterAtXYWithStatusEffects(list[monster_index], x, y, statuses, trader_id_override)
      if actor then
        actor:forceTarget(self.player)

        monster_index = monster_index + 1
        if actors == nil then actors = {actor} else actors[#actors+1] = actor end
      end
    end
  end

  -- Now give unique monsters any carried over healths
  if monster_health_fractions then
    for _, v in ipairs(self.actorArray) do -- Used to set health for ALL creatures in a newly generated group
      if monster_health_fractions[v.uniqueName] then
        v.health = v.health * monster_health_fractions[v.uniqueName]
      end
    end
  end

  return actors
end

------------------------------------------------------------------------------------
function CActorManager:getRandomMonsterFromList(monsters)
  if #monsters > 0 then
    G_PreRandomFunctionName = "getRandomMonsterFromListCompatibleWithCellData"
    return tools.getRandomArrayEntryUsingToolRandom(monsters)
  end
  return nil
end


------------------------------------------------------------------------------------
function CActorManager:getRandomMonsterFromListCompatibleWithCellData(monsters, cell_data)
  local list = {}

  if monsters then
    for _, v in ipairs(monsters) do
      local group = monsterGroups[v]
      if (group.isWalking and cell_data.isWalkable) or (group.isSwimming and cell_data.isSwimmable) or (group.isFlying and cell_data.isFlyable) then
        table.insert(list, v)
      end
    end
  end

  if #list > 0 then
    G_PreRandomFunctionName = "getRandomMonsterFromListCompatibleWithCellData"
    return tools.getRandomArrayEntryUsingToolRandom(list)
  end
  return nil
end

------------------------------------------------------------------------------------
function CActorManager:getMonsterGroupNameForLevelThatSpawnsOnCellData(group_names, level, cell_data)
  if cell_data.isWalkable == false and cell_data.isSwimmable == false then return end

  -- Find the max level of all participants
  local list = {}
  for _, name in ipairs(group_names) do
    local v = monsterGroups[name]
    if level >= v.minPlayerLevel and level <= v.maxPlayerLevel then
      if (v.isWalking   and cell_data.isWalkable)
      or (v.isSwimming  and cell_data.isSwimmable)
      or (v.isFlying    and cell_data.isFlyable) then
        table.insert(list, name)
      end
    end
  end

  -- If you STILL can't find a monster to put here, just get the highest monster group there is!
  -- (But only if it can spawn on the tile)
  if #list == 0 then
    local highest_level = 0
    local lowest_level = 99999
    for _, name in ipairs(group_names) do
      local v = monsterGroups[name]
      if v.minPlayerLevel < 999 then
        local l = (v.minPlayerLevel + v.maxPlayerLevel) * 0.5

        if (v.isWalking   and cell_data.isWalkable)
        or (v.isSwimming  and cell_data.isSwimmable)
        or (v.isFlying    and cell_data.isFlyable) then
          if l > highest_level then
            highest_level = l
          end

          if l < lowest_level then
            lowest_level = l
          end
        end
      end
    end

    -- If you are WAAAAAY overlevelled for all these, then create a list of the highest
    if highest_level and level > highest_level then
      for _, name in ipairs(group_names) do
        local v = monsterGroups[name]
        if v.maxPlayerLevel >= highest_level then
          table.insert(list, name)
        end
      end
    end

    -- If you are WAAAAY underlevelled for all these, create a list of the lowest
    if lowest_level and level < lowest_level then
      for _, name in ipairs(group_names) do
        local v = monsterGroups[name]
        if v.minPlayerLevel <= lowest_level then
          table.insert(list, name)
        end
      end
    end
  end

  if #list > 0 then
    G_PreRandomFunctionName = "getMonsterGroupNameForLevelThatSpawnsOnCellData"
    return tools.getRandomArrayEntryUsingToolRandom(list)
  end

  LogInfo("Can't find any monster groups that spawn on terrain type: " .. cell_data.name .. " (Probably because the cell's movement flags don't match those of any group)")
  return nil
end

------------------------------------------------------------------------------------
function CActorManager:getVectorToTarget(thing, target)
  local start_x, start_y  = thing.position.x, thing.position.y
  local end_x, end_y      = target.position.x, target.position.y

  return  CVector(end_x - start_x, end_y-start_y)
end

------------------------------------------------------------------------------------
-- Eack move the player makes adds time to his account.
-- ALL Monsters get to spend up to the same amount before the player can move again
function CActorManager:countdownToSpawningMonsters(t)
  if G_EnableInstrumentation then
    self.countdownToSpawningMonsters = prof.instrumentFunc("countdownToSpawningMonsters")
  end

  local summon = false
  self.timeUntilNextMonster = self.timeUntilNextMonster - t
  if self.timeUntilNextMonster <= 0 then
    self.timeUntilNextMonster = AVERAGE_TICKS_BETWEEN_MONSTER_SPAWNS
    summon = true
  end

  if not G_NoMonsterSpawns then
    if self.game:isWorldOutside() then
      self:spawnYeleba()

      -- Most monsters are not limited in their generation
      self.game:updateCurrentActiveMonsterGeneratorsAtRangeXY(G_Globals.cameraPosition.x, G_Globals.cameraPosition.y)
    elseif self.game:isWorldDungeon() then
      if summon then
        self:processSummoningOverflowCreatures()
      end
    end
  end

  -- Outside Amber monsters
  if self.game:isWorldOutside() then
    if self.player.isMad and self.numberOfAmberites < G_Globals.maxAmberites then
    self.timeUntilNextAmberite = self.timeUntilNextAmberite - t
      if self.timeUntilNextAmberite <= 0 then
        self.timeUntilNextAmberite = AVERAGE_TICKS_BETWEEN_AMBERITE_SPAWNS * 10
        local x, y, cell_data, _ = self:findRandomWalkableAmberLocationWithinRangeForMonsterSpawn()
        if cell_data then
          local level = self:getIdealMonsterLevel()
          local potential_monster_group_name = self:getMonsterGroupNameForLevelThatSpawnsOnCellData(amberMonsterGroupNames, level, cell_data)
          if potential_monster_group_name then
            self:spawnSpecificOutsideEnemy(potential_monster_group_name, x, y)
            return
          end
        end
      end
    end
  elseif self.game:isWorldDungeon() then --and self.player.isMad and self.numberOfAmberites < gGlobals.maxAmberites then
    self.timeUntilNextAmberite = self.timeUntilNextAmberite - t
    if self.timeUntilNextAmberite <= 0 then
      self.timeUntilNextAmberite = AVERAGE_TICKS_BETWEEN_AMBERITE_SPAWNS
      local x, y, cell_data, _ = self:findRandomWalkableAmberLocationWithinRangeForMonsterSpawn()
      if cell_data then
        local level = self:getIdealMonsterLevel()
        local potential_monster_group_name = self:getMonsterGroupNameForLevelThatSpawnsOnCellData(amberMonsterGroupNames, level, cell_data)
        if potential_monster_group_name then
          local group = monsterGroups[potential_monster_group_name]
          G_PreRandomFunctionName = "countdownToSpawningMonsters: choose a monster"
          local monster = tools.weightedChoice(group.spawnDictionary)
          if monster then
            self:addActor(monster, x, y)
          end
        end
      end
    end
  end
end

----------------------------
function CActorManager:getCreatureBlockingPosition(pos)
  local x = pos.x
  local y = pos.y
  if self.game:isWorldOutside() then x, y = self.game.map:convertWorldXYToMapXYZeroIndexed(x, y) end
  local array = self:getAllSubChunkCreaturesFromMapPositionXY(x, y)

  local debug_test_hit = nil
  if G_Debug_TryBothCollisionTypes then
    if not G_AutoPlay then print("G_Debug_TryBothCollisionTypes in getCreatureBlockingPosition") end
    for _, v in ipairs(self.actorArray) do
      local block = v.blockPosition
      if v.isAway ~= true and v.isCorpse ~= true and v.isDead ~= true and v.fallingTime == 0 and block ~= nil and pos.x == block.x and pos.y == block.y then
        debug_test_hit = v
        break
      end
    end
  end

  for _, v in ipairs(array) do
    local block = v.blockPosition
    if v.isAway ~= true and v.isCorpse ~= true and v.isDead ~= true and v.fallingTime == 0 and block ~= nil and pos.x == block.x and pos.y == block.y then

      if G_Debug_TryBothCollisionTypes and v ~= debug_test_hit then error("Collisions are different between FAST and SLOW actor location tests!") end

      return v
    end
  end

  if G_Debug_TryBothCollisionTypes and debug_test_hit then error("Collisions are different between FAST and SLOW actor location tests!") end

  return nil
end

----------------------------
function CActorManager:getCreatureAtMapXY(x, y)
  ----------------------------------------------
  local debug_test_hit = nil
  if G_Debug_TryBothCollisionTypes then
    local pos = CVector(x, y)
    if not G_AutoPlay then print("G_Debug_TryBothCollisionTypes in getCreatureAtMapXY") end
    for _, v in ipairs(self.actorArray) do
      local block = v.blockPosition
      if v.isAway ~= true and v.isCorpse ~= true and v.isDead ~= true and v.fallingTime == 0 and block ~= nil and pos.x == block.x and pos.y == block.y then
        debug_test_hit = v
        break
      end
    end
  end
  ---------------------------------------
  local array = self:getAllNeighbouringSubChunkCreaturesFromMapPositionXY(x, y)
  for _, v in ipairs(array) do
    if v.isAway ~= true and v.isCorpse ~= true and v.isDead ~= true and v.fallingTime == 0 and v.positionInChunk.x == x and v.positionInChunk.y == y then

      if G_Debug_TryBothCollisionTypes and v ~= debug_test_hit then error("Collisions are different between FAST and SLOW actor location tests!") end

      return v
    end
  end

  if G_Debug_TryBothCollisionTypes and debug_test_hit then error("Collisions are different between FAST and SLOW actor location tests!") end

  return nil
end
----------------------------
function CActorManager:getAllCreaturesAtWorldXY(x, y)
  local list = {}
  local dict = self.creaturesAtXYDictionary[x .. ":" .. y]
  if not dict then return {} end

  for _, v in pairs(dict) do
    if v.isCorpse ~= true and v.isDead ~= true and v.fallingTime == 0 and v.position.x == x and v.position.y == y then
      list[#list+1] = v
    end
  end

  return list
end
----------------------------
function CActorManager:getCreatureAtWorldXY(x, y)
  if x == nil or y == nil then
    return nil
  end
  local dict = self.creaturesAtXYDictionary[x .. ":" .. y]
  if not dict then return end

  for _, v in pairs(dict) do
    if not v.isCorpse and not v.isDead and v.fallingTime == 0 and v.position.x == x and v.position.y == y then
      return v
    end
  end
end
----------------------------
function CActorManager:getKillableActorAtWorldXY(x, y)
  local dict = self.creaturesAtXYDictionary[x .. ":" .. y]
  if not dict then return end

  for _, v in pairs(dict) do
    if v.isAway ~= true and v.isDead ~= true and v.isCorpse ~= true and v.fallingTime == 0 and v:isCooldownFinished("invulnerable") and v.position.x == x and v.position.y == y then
      return v
    end
  end
end

----------------------------
function CActorManager:getCreatureOrBlockPositionAtWorldXY(x, y)
  for _, v in ipairs(self.actorArray) do -- Since this checks for Block Positions as well as creatures, we check the entire ActorArray
    if v.isCorpse ~= true and v.fallingTime == 0 then
      if v.position.x == x and v.position.y == y then
        return v
      elseif v.blockPosition and v.blockPosition.x == x and v.blockPosition.y == y then
        return v
      end
    end
  end
  return nil
end

----------------------------
function CActorManager:getCorpseAtWorldXY(x, y)
  local dict = self.creaturesAtXYDictionary[x .. ":" .. y]
  if not dict then return end
  for _, v in pairs(dict) do
    if v.isCorpse and v.fallingTime == 0 and v.position.x == x and v.position.y == y then
      return v
    end
  end
  return nil
end

-------------------------------------------------------------------------------------------------------------
function CActorManager:setAllEnemyTargets() -- Only done on initialising a region
  local allies = {}
  local enemies = {}

  for _, v in ipairs(self.actorArray) do -- Initialise enemies and allies
    if not v.isDead and not v.isAway then
      if v.faction == "player" then
        allies[#allies + 1] = v
      elseif v.faction == "enemy" then
        enemies[#enemies + 1] = v
      end
    end
  end

  for _, v in ipairs(enemies) do
    v:setTarget(tools.getRandomArrayEntryUsingToolRandom(allies)) -- Set a random ally to pick on
  end
end

-------------------------------------------------------------------------------------------------------------
function CActorManager:addCameraSecondaryTarget(thing, bias_to_target)
  if thing == nil then return end
  self.secondaryCameraTargetRelativeOffset = {}
  self.secondaryCameraTargetRelativeOffset.x, self.secondaryCameraTargetRelativeOffset.y = self.map:convertWorldXYToCameraRelativeMapXY(thing.position.x, thing.position.y)
  self.secondaryCameraTargetRelativeOffset.x = self.secondaryCameraTargetRelativeOffset.x * bias_to_target
  self.secondaryCameraTargetRelativeOffset.y = self.secondaryCameraTargetRelativeOffset.y * bias_to_target
end


----------------------------------------------------------------------------------------------------------------
function CActorManager:killAllActorsOfType(t)
  for _, v in ipairs(self.actorArray) do -- Kill ALL actors of this type, regardless of distance
    if v.actorType == t and not v.isDead and not v.isAway and not v.isCorpse then
      self.game.particleManager:addParticleEffect("smoke", v.position:clone())
      v:kill()
    end
  end
end

function CActorManager:enrageAllEnemies()
  for _, actor in ipairs(self.actorArray) do
    if actor.faction == "enemy" then
      actor:startEnrage(G_Globals.bellEnrageTime)

      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Enraged!", colourList[RED])
      CActions.game.particleManager:addParticleEffect("enraged", actor.position, 0, actor)
    end
  end
end



----------------------------------------------------------------------------------------------------------------
local gActionNumber = 0
function CActorManager:performActionWithActor(action_name, actor, data, x_move, y_move, angle, weapon_data, position, do_not_regain_energy)
  if action_name == nil then return false end
  local game = self.game

--[[  if actor then
    log(LOG_NAME, gFixedFrame .. " - Action: " .. action_name .. " performed by " .. actor.actorType .. " ID: " .. actor.ID)
  else
    log(LOG_NAME, gFixedFrame .. " - Action: " .. action_name .. " performed by nobody")
  end
  ]]

--  if actor and not actor.isPlayer then
--    print("Action: " .. action_name)
--  end

  local act_data  = self.actionClass:getActionDataWithName(action_name)
  if act_data == nil then error("No action named: " .. action_name) end

  if actor then
    -- The time cost is important to check, otherwise things like 'my arrow hit an enemy' counts toward the total
    if action_name ~= "wait" and act_data.timeCost and act_data.timeCost > 0 then
      actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1
    end

    -- If a specific angle wasn't supplied, get the angle to the target
    if angle == nil and actor.target then
      angle = actor:getAngleToOther(actor.target)
    end
  end

  local action      = tools.deepcopy(act_data)

  if actor then
    action.actor              = actor
    actor.lastActionName      = actor.currentActionName
    actor.currentActionName   = action_name
    action.nextPosXY          = {x = actor.position.x, y = actor.position.y}
  end

  action.data               = data
  action.angle              = angle
  action.weaponData         = tools.deepcopy(weapon_data)
  action.doNotRegainEnergy  = do_not_regain_energy

  if position then
    action.position   = position:clone()
  end

  if x_move ~= nil and y_move ~= nil then
    action.nextPosXY.x = action.nextPosXY.x + x_move
    action.nextPosXY.y = action.nextPosXY.y + y_move
  end

  -- Now perform the action
  -- Get the raw values from the table
  local time_cost         = action.timeCost
  local block_time        = action.timeBlocked

--  if block_time > 0 then print("Time blocked by action: " .. action_name) end

  local pack_shuffle_time = 0

  local energy_cost     = 0
  if actor and actor.isPlayer then
    if G_GodMode then
      energy_cost = 0
    else
      energy_cost = self.actionClass:getPlayerEnergyCost(action)
    end
  else
    energy_cost = self.actionClass:getEnergyCost(action)
  end
  local cooldown        = action.cooldown
  local global_cooldown = action.globalCooldown

  -- Alter the perception of the village based on what you've done to them
  if actor and actor.isPlayer then
    if act_data.fine and act_data.fine > 0 and self.game.currentWorldData.isTown then
      local str = nil
      if action.name then str = "Performing the " .. action.name .. " action is a crime!" end
      self.actionClass.addComplexReactionsToAction(action.actor, action.actor.target, act_data.fine, act_data.isViolent, str)
    end

    if act_data.factionStandingAlteration and game.currentWorldData and game.currentWorldData.isTown then
      if action.actor then
        local target = action.actor.target
        if target and target.faction == "player" then
          local location = target.villageName
          if not location then
            location = game.currentWorldName
          end

          if location then
            local text = game.villageSim:alterFactionStanding(location, act_data.factionStandingAlteration)
            if text then
              self.game:openAlertBox(text, nil, nil, 500)
            end
          end
        end
      end
    end

    if game.addExtraTimeAfterClosingInventory then
      pack_shuffle_time = 24
      game:addText("You adjust your pack on your shoulders.")
      game.addExtraTimeAfterClosingInventory = false
    end
  end

  -- Get alternative values for time spent during this action from the main function
  -- The function may need to do things like look at equipment etc.
  local done = true
  if action.func ~= nil then
    local block_time_returned, time_cost_returned, cooldown_returned, cancel_move = action.func(action, action.actor, action.data, action.weaponData)

    -- The function above may have just caused us to leave a level, deleting the old player! Let's update the information we're using!
    if action.actor and action.actor.isPlayer and action.actor ~= self.player then
      action.actor = self.player
      actor.target = nil
    end

    if cancel_move then
      done = false
      if actor and actor.isPlayer then
        block_time = 10
      else
        block_time = 1;
      end
      time_cost = 0
    elseif actor and actor.isPlayer then
      if action.worldMoon then
        self.game:increasePlayerFunStat("giftsUsed", 1)
        if action.worldMoon == 0 then
          self.game:increasePlayerFunStat("wolfGiftsUsed", 1)
        elseif action.worldMoon == 1 then
          self.game:increasePlayerFunStat("harlequinGiftsUsed", 1)
        elseif action.worldMoon == 2 then
          self.game:increasePlayerFunStat("dustGiftsUsed", 1)
        elseif action.worldMoon == 3 then
          self.game:increasePlayerFunStat("witchGiftsUsed", 1)
        elseif action.worldMoon == 4 then
          self.game:increasePlayerFunStat("angelsGiftsUsed", 1)
        end
      end
    end

    -- Alter direction based on who interacted with you last
    if actor and not actor.isSailing and actor.actorData.directions ~= 1 and action.actor.target ~= nil and action.ID ~= "move" and action.ID ~= "wait" then
      local diff = action.actor.target.position - action.actor.position
      if diff.x < 0 then action.actor.facingLeft = true; action.actor.facingUp = false; action.actor.facingDown = false end
      if diff.x > 0 then action.actor.facingLeft = false; action.actor.facingUp = false; action.actor.facingDown = false end
      if diff.y < 0 then action.actor.facingUp    = true; action.actor.facingDown = false end
      if diff.y > 0 then action.actor.facingDown  = true; action.actor.facingUp   = false end
    end

    if block_time_returned ~= nil and block_time_returned > 0 then block_time = block_time_returned end
    if not cancel_move then
      if time_cost_returned ~= nil  and time_cost_returned > 0  then time_cost  = time_cost_returned end
    end
    if cooldown_returned ~= nil and cooldown_returned > 0   then cooldown = cooldown_returned end

     -- Don't charge for actions that didn't happen
    if time_cost == 0 then
      energy_cost = 0
      cooldown = 0
    end
  end

  if (time_cost > 0 or energy_cost > 0 or cooldown > 0) and actor and act_data and not actor.isPlayer and not actor:isStatic() and act_data.name and actor:getIsVisibleToPlayer() then
    local an = act_data.name
    if an then
      if an == "Hit" then
        goto skip
      end

      if actor.target == nil or action.targetingType == nil then
        game:addText("{col1}" .. actor:getCapitalisedDisplayName() .. "{white} uses {col2}" .. an .. "{white}.")
      elseif actor.target == self then
        game:addText("{col1}" .. actor:getCapitalisedDisplayName() .. "{white} uses {col2}" .. an .. "{white} on itself.")
      elseif not actor.target.isPlayer then
        game:addText("{col1}" .. actor:getCapitalisedDisplayName() .. "{white} uses {col2}" .. an .. "{white} on " .. "{col2}" .. actor.target:getCapitalisedDisplayName() .. "{white}.")
      else
        game:addText("{col1}" .. actor:getCapitalisedDisplayName() .. "{white} uses {col2}" .. an .. "{white} on " .. "{col2}" .. "you" .. "{white}.")
      end
    end
  end

  ::skip::

  -- A horrible kludge to overcome the fact that we need ships' non-movement actions to take ZERO turns in order to be able to move at the same time!
  if game:isWorldOutside() and (actor.isShip or actor.isSailing) and action_name ~= "playerCannon" and action_name ~= "move" and action_name ~= "noisy_bump" and actor:isSurroundedByTile("sea") then
    time_cost = 0
  end

  -- SUPER IMPORTANT! If this is not done, no running time is ever added to enemies
  if actor then
    if action.actor.isPlayer then
      game:clearNoTargetAllowed()
      game.timeSinceLastAction = 0
       -- STOP targeting friends as soon as you perform an action
      if actor.target and actor:isFriend(actor.target) and game.lockedTarget ~= actor.target then
        actor:clearTarget()
        game.lockedTarget = nil
      end

      if actor.isPlayer and type(data) == "table" and data.actorType ~= nil and actor:isKillableEnemy(data) then game.lockedTarget = data end

--      print("Time Cost:" .. time_cost)
      time_cost = time_cost + pack_shuffle_time
      time_cost = math.ceil(time_cost)

      game:addRunningTime(time_cost)
      self:addAvailableTimeToAllNonPlayerActors(time_cost)

      if not action.noTimeSpent then
        game:addDiscreteTurns(1)
        game:addPlayerTurns(1)
      end
      ------------------------------------
      local limit = action.actor.maxHealth * G_Globals.lowHealthAlarmFraction
      if action.actor.health < limit then
        game.timeUntilNextHealthLowMessage = self.game.timeUntilNextHealthLowMessage - 1
        if game.timeUntilNextHealthLowMessage <= 0 then
          game.timeUntilNextHealthLowMessage = G_Globals.timeBetweenHealthLowMessages
          game:addRisingTextToActorWithID(action.actor.ID, "生命值過低！", colourList[WHITE])--, 20)
          G_playSFXRSound("health_low")
        end
      end

      ------------------------------------
      -- Warn when hungry
      local player_stats = self.game:getPlayerStats()
      if not player_stats.currentlyFollowingGods["ladyOfTheSanguineMoon"] then
        if player_stats.food == 0 then
          self.game.timeUntilNextNoFoodMessage = self.game.timeUntilNextNoFoodMessage - 1
          if self.game.timeUntilNextNoFoodMessage <= 0 then
            self.game.timeUntilNextNoFoodMessage = G_Globals.timeBetweenNoFoodMessages
            local str = "Starving!"
            if G_StarvingAffectsMaxHealth and actor.health > actor.maxHealth * G_Globals.fractionOfMaxHealthRetainedWhenStarving then
              str = "飢餓：最大生命值減半 (50%)！"
            elseif G_StarvingAffectsPoise and actor.poise <= 0 then
              str = "飢餓：無法恢復韌性！"
            end
            self.game:addRisingTextToActorWithID(action.actor.ID, str, colourList[RED])--, 20)
            G_playSFXRSound("starving")
          end
        end
      end

      ------------------------------------
    else
      if action.actor:isEnrageActive() then
        time_cost = math.ceil(time_cost / G_Globals.enragedSpeedMultiplier)
      end

      if action.actor:isFast() then
        time_cost = math.ceil(time_cost * 0.5)
      end

      action.actor:reduceAvailableTime(time_cost)
    end
  end

  if block_time ~= nil and block_time > 0 then
    if actor.isPlayer then
      self.game:addGameBlockingFrames(block_time)
    end
  end

  if energy_cost ~= nil and action.actor then
    action.actor:reduceEnergy(energy_cost)
  end

  if actor then
    if not actor.isPlayer or energy_cost == 0 then
      if cooldown ~= nil and cooldown > 0 then
        action.actor:addCooldown(action.ID, cooldown)
      end
    end

    if global_cooldown ~= nil and global_cooldown > 0 then
      action.actor:addCooldown("global", global_cooldown)
    end

    -- remove actions linked to dead actors
    self:removeActionsLinkedToThisActorIfDead(action.actor)
  end

  if self:actionDataIsAnotherActor(action.data) then
    self:removeActionsLinkedToThisActorIfDead(action.data)
  end

  return done
end

----------------------------
function CActorManager:actionDataIsAnotherActor(data)
  if data ~= nil and type(data) == "table" and data.actorType ~= nil then -- If this is an Actor
    return true
  end
  return false
end
----------------------------
function CActorManager:removeActionsLinkedToThisActorIfDead(actor)
  if actor ~= nil and actor.isDead or actor.isCorpse or actor.fallingTime ~= 0 then
    for i = #self.actionList, 1, -1 do
      local v = self.actionList[i]
      if v.actor.ID == actor.ID then
        table.remove(self.actionList, i)
        LogInfo("Frame: " .. G_Frame .. " Removing an action linked to a dead actor: " .. actor.actorType)
      end
    end
  end
end

----------------------------
function CActorManager:addAvailableTimeToAllNonPlayerActors(t)
  for _, v in ipairs(self.actorArray) do -- Add time to ALL actors, regardless of distance
    if v.actorType ~= "ship_player" then
      if not v.isPlayer then
        if not v.isDead then
          if not v.isCorpse then
            if not v.isAway then
              if v.fallingTime == 0 then
                v:addAvailableTime(t)
--                print(v.actorType .. " AT: " .. v.availableTime .. " Last time add: " .. t .. " (from player).")
              end
            end
          end
        end
      end
    end
  end
end
----------------------------
function CActorManager:isAnyNonPlayerActorStillSpendingTime()
  for _, v in ipairs(self.actorArray) do -- Check for remaining time for ALL actors, regardless of distance
    if not self.isPlayer and not v.isDead and (v.fallingTime == nil or v.fallingTime <= 0) and (v.sleepTime == nil or v.sleepTime <= 0) and not v.isCorpse then
      if v.availableTime > 0 then
        if v.currentBrainFunction then
          return true
        end
      end

      -- Okay, because we can still move while other actors are doing their thing (don't ask me why)
      -- We add this so that recorded games will be in PERFECT synch
      if G_RecordKeyLog then
        if v.moveFraction ~= 1 then
          return true
        end
      end
    end
  end
  return false
end

----------------------------
function CActorManager:getActionWithName(action_name)
  if action_name == nil then return end
--  assert(action_name ~= nil, "Cannot find action with null name")
  local n = CActions.data[action_name]
  assert(n ~= nil, "Cannot find action with name:" .. action_name)
  return n
end

----------------------------
function CActorManager:getAnotherCreatureDrawPositionWithinManhattanDistance(actor, range)
local array = actor.subChunkNeighbours or {} -- Finding distance to a creature
for _, v in ipairs(array) do
    if v.isCreature and v ~= actor and not v.isDead and not v.isCorpse and v.fallingTime == 0 and not v.isAway then
      local dx = math.abs(v.drawPosition.x - actor.drawPosition.x)
      local dy = math.abs(v.drawPosition.y - actor.drawPosition.y)

      if dx + dy <= range then
        return v
      end
    end
  end
  return nil
end

----------------------------
-- NOTE: Do not attempt to save Vectors!
function CActorManager:getActorAsData(v)
  assert(not v.isPlayer, "Do not save the player Actor!")
  local a = {}
  a.initialPosition       = {v.initialPosition.x, v.initialPosition.y}
  a.roamRange             = v.roamRange
  a.actorType             = v.actorType or 0
  a.position              = v.position:clone()
  a.bobY                  = v.bobY or 0
  a.angle                 = v.angle
  a.tickCount             = v.tickCount or 0
  a.isMimicking           = v.isMimicking or false

  a.gender = v.gender

  a.target = {}
  if v.target then
    a.target = {v.target.position.x, v.target.position.y}
  end
  a.uniqueName              = v.uniqueName
  a.displayName             = v.displayName
--  a.capitalisedDisplayName  = v.capitalisedDisplayName
  a.health                = v.health
  a.energy                = v.energy
  a.ID                    = v.ID
  a.monsterGroupThisTurnsInto = v.monsterGroupThisTurnsInto
  a.currentNonMeleeActionDelay = v.currentNonMeleeActionDelay
  a.sightDistance         = v.sightDistance
--  a.hearingDistance       = v.hearingDistance
  a.smellDistance         = v.smellDistance
  a.powers                = tools.deepcopy(v.powers)
  a.magicShieldType       = v.magicShieldType

  a.doNotAwaken           = v.doNotAwaken
  if v.ammoStuckInCreature then
    a.ammoStuckInCreature   = tools.deepcopy(v.ammoStuckInCreature)
  else
    a.ammoStuckInCreature = {}
  end

  if v.previousTargetPosition then
    a.previousTargetPosition = {v.previousTargetPosition.x, v.previousTargetPosition.y}
  end
  a.grievance             = v.grievance
  a.isCorpse              = v.isCorpse
  a.faction               = v.faction
  a.isReadyToFlit         = v.isReadyToFlit
  a.threatDictionary      = tools.deepcopy(v.threatDictionary)
  a.hasBeenAttackedBy     = tools.deepcopy(v.hasBeenAttackedBy)
  a.humanSprites          = tools.deepcopy(v.humanSprites)
  a.villageName           = v.villageName
  a.fleeFraction          = v.fleeFraction
  a.charmedByID           = v.charmedByID
  a.puppetTime            = v.puppetTime or 0
  a.sabotageTime          = v.sabotageTime or 0
  a.role                  = v.role
  a.isBoss                = v.isBoss
  a.carryingObject        = v.carryingObject -- For things like keys etc, where we want them to drop an object when they die
  a.fallingTime           = v.fallingTime
  a.sleepTime             = v.sleepTime
  a.isInactiveUntilSeen   = v.isInactiveUntilSeen
  a.ticksBetweenMoveSoundTextGeneration = v.ticksBetweenMoveSoundTextGeneration
  a.negateTime            = v.negateTime
  a.lastActionName        = v.lastActionName or ""
  a.cannotBeWalkedOver    = v.cannotBeWalkedOver or false
  a.numberOfNonWaitActionsPerformed = v.numberOfNonWaitActionsPerformed
  a.cooldowns             = tools.deepcopy(v.cooldowns)
  a.isFollowingPlayer     = v.isFollowingPlayer
  a.dieOnFunctionType     = v.dieOnFunctionType
  a.dieOnFunctionMessage  = v.dieOnFunctionMessage
  a.timeSinceAttackedSomething = v.timeSinceAttackedSomething or 99999
  a.availableTime         = v.availableTime
  a.blockTime             = v.blockTime
  a.readyToDoStepAction   = v.readyToDoStepAction
  a.hasJustMoved          = v.hasJustMoved
  a.isOnVisibleTile       = v.isOnVisibleTile
  a.isLit                 = v.isLit
  a.direction             = v.direction
  a.groupAttackingMe      = v.groupAttackingMe
  a.groupAttackingMeStatusChanges = tools.deepcopy(v.groupAttackingMeStatusChanges)
  a.groupAttackingTime    = v.groupAttackingTime or 0
  a.isInert               = v.isInert or false
  a.zoomedOutParentUniqueName = v.zoomedOutParentUniqueName -- What is the name of the thing which created you on the zoomed in map?
  a.hasBeenSwapped        = v.hasBeenSwapped or 0
  a.cellIndexUnderfoot    = v.cellIndexUnderfoot
  a.isInvulnerable        = v.isInvulnerable
  a.isInvisible           = v.isInvisible
  a.corpseWillNotCreateRevenantOnBones = v.corpseWillNotCreateRevenantOnBones
  a.isPrisoner            = v.isPrisoner
  a.wasPrisoner           = v.wasPrisoner
  a.isBeingBoarded        = v.isBeingBoarded

  a.originalTileUnderfoot = v.originalTileUnderfoot
  a.generatorID           = v.generatorID -- Which overworld generator did I come from

  a.cellIsAmber           = v.cellIsAmber
  a.timeSinceDetectedTarget   = v.timeSinceDetectedTarget
  a.direction = v.direction
  a.inBounds = v.inBounds
  a.facingLeft = v.facingLeft
  a.facingDown = v.facingDown
  a.facingUp   = v.facingUp

  a.stayInPlace           = v.stayInPlace or false
  a.isAmberite            = v.isAmberite
  a.isAway                = v.isAway -- This means the creature is intangible, invisible and waiting for some command to reappear.
  a.hasVanished           = v.hasVanished
  a.magicShieldType       = v.magicShieldType
  a.timeSinceDamaged      = v.timeSinceDamaged or 99999

  if v.lastDetectedTargetPosition then
    a.lastDetectedTargetPosition = tools.deepcopy(v.lastDetectedTargetPosition)
  end

  a.tradeRouteID          = v.tradeRouteID
  a.tradeRouteStepIndex   = v.tradeRouteStepIndex
  a.tradeRouteDirection   = v.tradeRouteDirection

  a.bossFightData = tools.deepcopy(v.bossFightData)

  a.currentActionName     = v.currentActionName or ""
  if v.meleeInventoryID ~= 0 then a.meleeWeaponType   = v:getInventoryItemWithID(v.meleeInventoryID).objectType end
  if v.rangedInventoryID ~= 0 then a.rangedWeaponType = v:getInventoryItemWithID(v.rangedInventoryID).objectType end
  if v.shieldInventoryID ~= 0 then a.shieldType       = v:getInventoryItemWithID(v.shieldInventoryID).objectType end

  if v.homePosition then
    a.homePosition          = {v.homePosition.x, v.homePosition.y}
  end

  a.statusData            = {}
  for _, stat in ipairs(G_Globals.statuses) do
    a.statusData[stat]          = v[stat]                 -- "bleed" fraction etc
    local status_name           = G_Globals.statusNameToStatus[stat]  -- "isAflame" styleflags
    a.statusData[status_name]   = v[status_name]
  end

  a.canSeeTarget = v.canSeeTarget or false
  a.isUnclaimed = v.isUnclaimed

  a.animation                       = v.animation
  a.animFrame                       = v.animFrame
  a.isTemporary                     = v.isTemporary

  return a
end
----------------------------
function CActorManager:removeAllThreats()
  for _, v in ipairs(self.actorArray) do
    self:removeThreats(v)
  end
end
----------------------------
function CActorManager:removeAllTempNonFollowerCreatures()
  local actor_data = {}
  for _, v in ipairs(self.actorArray) do -- Getting ALL actors as data
    if not v.isPlayer and (not v.isFollowingPlayer or v.actorData.moveSpeed == 0) and v.isTemporary then
      v:kill()
    end
  end
  return actor_data
end

----------------------------
function CActorManager:getNonPlayerNonFollowerActorsAsData()
  local actor_data = {}
  for _, v in ipairs(self.actorArray) do -- Getting ALL actors as data
    if not v.isPlayer and (not v.isFollowingPlayer or v.actorData.moveSpeed == 0) then
      local a = CActorManager:getActorAsData(v)
      table.insert(actor_data, a)
    end
  end
  return actor_data
end

----------------------------
function CActorManager:getCreatureWithGeneratorID(id)
  for _, v in ipairs(self.actorArray) do -- Used to create creatures using generators in the overworld
    if v.generatorID and v.generatorID == id then return v end
  end

  return nil
end

----------------------------
function CActorManager:getNonPlayerFollowerActorsAsData()
  local actor_data = {}
  for _, v in ipairs(self.actorArray) do -- Getting ALL actors as data
    if not v.isPlayer and v.isFollowingPlayer and v.actorData.moveSpeed > 0 then
      local a = CActorManager:getActorAsData(v)
      table.insert(actor_data, a)
    end
  end
  return actor_data
end

----------------------------
function CActorManager:getNonPlayerActorsAsData()
  local actor_data = {}
  for _, v in ipairs(self.actorArray) do -- Getting ALL actors as data
    if not v.isPlayer then
      local a = CActorManager:getActorAsData(v)
      table.insert(actor_data, a)
    end
  end
  return actor_data
end

-------------------------------------------------
-- NOTE: Do not attempt to save Vectors!
function CActorManager:setActorFromData(a, v)
  a:setHealth(v.health)
  a.energy                = v.energy

  assert(a.ID, "Actor has no ID!")

  a.ID                          = v.ID
  a.roamRange                   = v.roamRange
  a.initialPosition             = CVector(v.initialPosition[1], v.initialPosition[2])
  a.angle                       = v.angle or 0
  a.tickCount                   = v.tickCount or 0
  a.gender = v.gender
  self:updateNextFreeID()
  a.isMimicking                 = v.isMimicking or false
  a.uniqueName                  = v.uniqueName
  a.monsterGroupThisTurnsInto   = v.monsterGroupThisTurnsInto
  a.currentNonMeleeActionDelay  = v.currentNonMeleeActionDelay
  a.isReadyToFlit               = v.isReadyToFlit
  a.displayName                 = v.displayName
  if a.displayName then
    a.capitalisedDisplayName   = tools.firstToUpper(a.displayName)
  end

  a.grievance                             = v.grievance or 0
  a.stayInPlace                           = v.stayInPlace or false

  a.sightDistance                         = v.sightDistance
--  a.hearingDistance                       = v.hearingDistance
  a.smellDistance                         = v.smellDistance
  a.powers                                = tools.deepcopy(v.powers)
  a.magicShieldType                       = v.magicShieldType
  a.threatDictionary                      = tools.deepcopy(v.threatDictionary)
  a.hasBeenAttackedBy                     = tools.deepcopy(v.hasBeenAttackedBy)
  a.humanSprites                          = tools.deepcopy(v.humanSprites)
  a.villageName                           = v.villageName
  a.fleeFraction                          = v.fleeFraction
  a.charmedByID                           = v.charmedByID
  a.puppetTime                            = v.puppetTime or 0
  a.sabotageTime                          = v.sabotageTime or 0

  if v.previousTargetPosition then
    a.previousTargetPosition = {x = v.previousTargetPosition, y = v.previousTargetPosition.y}
  end

  a.generatorID                           = v.generatorID
  a.role                                  = v.role
  a.isBoss                                = v.isBoss
  a.carryingObject                        = v.carryingObject
  a.fallingTime                           = v.fallingTime
  a.sleepTime                             = v.sleepTime
  a.isInactiveUntilSeen                   = v.isInactiveUntilSeen
  a.ticksBetweenMoveSoundTextGeneration   = v.ticksBetweenMoveSoundTextGeneration
  a.negateTime                            = v.negateTime
  a.lastActionName                        = v.lastActionName or ""
  a.currentActionName                     = v.currentActionName or ""
  a.cannotBeWalkedOver                    = v.cannotBeWalkedOver or false
  a.numberOfNonWaitActionsPerformed       = v.numberOfNonWaitActionsPerformed
  a.cooldowns                             = tools.deepcopy(v.cooldowns)
  a.isFollowingPlayer                     = v.isFollowingPlayer
  a.dieOnFunctionType                     = v.dieOnFunctionType
  a.dieOnFunctionMessage                  = v.dieOnFunctionMessage
  a.timeSinceAttackedSomething            = v.timeSinceAttackedSomething or 99999
  a.availableTime                         = v.availableTime
  a.blockTime                             = v.blockTime
  a.readyToDoStepAction                   = v.readyToDoStepAction
  a.hasJustMoved                          = v.hasJustMoved
  a.cellIndexUnderfoot                    = v.cellIndexUnderfoot
  a.originalTileUnderfoot                 = v.originalTileUnderfoot
  if v.lastDetectedTargetPosition then
    a.lastDetectedTargetPosition = tools.deepcopy(v.lastDetectedTargetPosition)
  end

  a.doNotAwaken                           = v.doNotAwaken
  if v.ammoStuckInCreature then
    a.ammoStuckInCreature   = tools.deepcopy(v.ammoStuckInCreature)
  else
    a.ammoStuckInCreature = {}
  end

  a.isInvulnerable                        = v.isInvulnerable
  a.isInvisible                           = v.isInvisible
  a.cellIsAmber                           = v.cellIsAmber
  a.isAmberite                            = v.isAmberite
  a.isPrisoner                            = v.isPrisoner
  a.wasPrisoner                           = v.wasPrisoner
  a.isBeingBoarded                        = v.isBeingBoarded

  a.tradeRouteID                          = v.tradeRouteID
  a.tradeRouteStepIndex                   = v.tradeRouteStepIndex
  a.tradeRouteDirection                   = v.tradeRouteDirection
  a.magicShieldType                       = v.magicShieldType
  a.timeSinceDamaged                      = v.timeSinceDamaged or 99999

  a.zoomedOutParentUniqueName             = v.zoomedOutParentUniqueName -- What is the name of the thing which created you on the zoomed in map?
  a.hasBeenSwapped                        = v.hasBeenSwapped or 0
  a.timeSinceDetectedTarget               = v.timeSinceDetectedTarget
  a.direction                             = v.direction
  a.inBounds                              = v.inBounds
  a.facingLeft                            = v.facingLeft
  a.facingDown                            = v.facingDown
  a.facingUp                              = v.facingUp
  a.isAway                                = v.isAway
  a.isTemporary                           = v.isTemporary
  a.hasVanished                           = v.hasVanished
  a.bossFightData                         = tools.deepcopy(v.bossFightData)
  a.corpseWillNotCreateRevenantOnBones    = v.corpseWillNotCreateRevenantOnBones

  if a.cooldowns == nil then a.cooldowns = {} end

  if v.meleeWeaponType ~= nil then local    id = a:addObjectToInventory(v.meleeWeaponType);   a:equip(id) end
  if v.rangedWeaponType ~= nil  then local  id = a:addObjectToInventory(v.rangedWeaponType);  a:equip(id) end
  if v.shieldType ~= nil        then local  id = a:addObjectToInventory(v.shieldType);        a:equip(id) end

  if v.homePosition then
    a.homePosition          =  CVector(v.homePosition[1], v.homePosition[2])
  end

  if a.villageName then
    a.villageSim = self.game.villageSim
  end

  if a.monsterGroupThisTurnsInto ~= nil then
    a:setMonsterGroupNameThisTurnsIntoOnContact(a.monsterGroupThisTurnsInto)
  end

  a.faction = v.faction

  for _, stat in ipairs(G_Globals.statuses) do
    a[stat]           = v.statusData[stat]                 -- "bleeding" fraction etc
    local status_name = G_Globals.statusNameToStatus[stat]  -- "isAflame" styleflags
    a[status_name]    = v.statusData[status_name]
  end

  if v.isCorpse then
    a:setToCorpse(true) -- true = ignore particle creation
    if a.actorData.blocksLOS then
      self.map:setCellOnlyByNameXYZeroIndexed(a.position.x, a.position.y, "grass")
    end
    a:setVisualsToCorpse() -- no  parameter = silently
  end

  a.bobY                            = v.bobY or 0
  a.isOnVisibleTile                 = v.isOnVisibleTile
  a.isLit                           = v.isLit
  a.direction                       = v.direction
  a.groupAttackingMe                = v.groupAttackingMe
  a.groupAttackingTime              = v.groupAttackingTime or 0
  a.groupAttackingMeStatusChanges   = tools.deepcopy(v.groupAttackingMeStatusChanges)
  a.isInert                         = v.isInert or false
  a.canSeeTarget                    = v.canSeeTarget or false
  a.isUnclaimed                     = v.isUnclaimed -- For ships
  a.animation                       = v.animation
  a.animFrame                       = v.animFrame
end
----------------------------
function CActorManager:checkCreatureIDs()
  local check = {}
  for _, v in ipairs(self.actorArray) do -- Cgecking ALL actor IDs
    if v.ID == nil then error("Creature has null ID") end
    if check[v.ID] then error("More than one creature exists with ID: " .. v.ID) end
    check[v.ID] = true
  end
end
----------------------------
function CActorManager:removeMercenariesNoLongerHired()
  for i = #self.actorArray, 1, -1 do -- Checking ALL actors for merc behaviour
    local v = self.actorArray[i]
    if v.uniqueName and v.actorType == "mercenary" and v.isFollowingPlayer and self.game:getMercenaryNameWithUID(v.uniqueName) == nil then
      self:removeActorAtIndex(i)
    end
  end

  self.game:cleanupPlayerTargets()
end

----------------------------
function CActorManager:healAllFollowersByFraction(frac)
  for _, v in ipairs(self.actorArray) do -- Heal all allies when sleeping in a bed
    if v.isFollowingPlayer then
      v:alterHealthAndDieIfAppropriate(math.floor(v.maxHealth * frac))
    end
  end
end

----------------------------
function CActorManager:cleanupShields()
  for _, v in ipairs(self.actorArray) do -- Check ALL actor for shields on startup
  if v.actorType ~= "tether" then
      if v.isBoss or v.actorData.isBoss then
        v:setLargeShieldIfLinkWithLabelExistsFromMe("bossShieldLabel")
      else
        v:setSmallShieldIfLinkWithLabelExistsToMe("shieldLabel") -- set or clear small shields depending on the presence of a link or not
      end
    end
  end
end
----------------------------
function CActorManager:overrideFleeFraction(a)
  a:overrideFleeFractionWhereNecessary()
end

----------------------------
function CActorManager:setActorsFromData(data, override_id)
  local target_pairs_to_create = {}
  for _, v in ipairs(data) do
    local a = self:getActorWithUniqueName(v.uniqueName)
    if a == nil then
      a = self:addActor(v.actorType, v.position.x, v.position.y, v.uniqueName)
    end

    assert(a ~= nil, "unable to set up actor from loaded data: ")

    local old_id = a.ID -- Already been given a nice new ID
    -- Overwrite the ID in the data that was saved with this actor

    self:setActorFromData(a, v)

    self:overrideFleeFraction(a)

    if override_id then
      a.ID = old_id
      self:updateNextFreeID() -- Make sure the currentID reflects the current monster IDs
    end

    -- We have recorded a target as an XY position, so store it for when all actors exist
    if #v.target > 0 then
      target_pairs_to_create[#target_pairs_to_create + 1] = {a, v.target}
    end

--    self:debugCheckActors()

  end

  if self.game:isWorldOutside() then
    self.game:updateHealthOfUniqueIDCreaturesAfterZoomOut()
    self.game:removeOverworldCreaturesThatWereRemovedDuringZoomIn()
  end

  self:stopCreaturesStandingOnPlayer()

  -- We have recorded a target as an XY position, so go through them all and allocate targets
  for _, v in ipairs(target_pairs_to_create) do
    local x = v[2][1]
    local y = v[2][2]
    v[1]:setTarget(self:getCreatureAtWorldXY(x, y))
    if v[1].target then
      v[1].targetDistance = v[1]:getDistanceToActor(v[1].target)
    end
  end
end

----------------------------
function CActorManager:stopCreaturesStandingOnPlayer()
  if self.player then
    local player_pos = self.player.position

    for _, v in ipairs(self.actorArray) do -- make sure nobody is standing on anyone else on startup!
      if not v.isCorpse and not v.isPlayer and v.position.x == player_pos.x and v.position.y == player_pos.y then
        v:moveToNearestLegalUnoccupiedSpace()
      end
    end
  end
end

----------------------------
-- Takes an X, Y and array of tuples {x, y} and returns the nearest unoccupied location
function CActorManager:getNearestUnoccupiedXYInArray(x, y, xy_array)
  local array = {}
  for _, v in ipairs(xy_array) do
    if self:getCreatureAtWorldXY(v[1], v[2]) == nil then
      array[#array + 1] = v
    end
  end

  return tools.getNearestXYInArray(x, y, array)
end

----------------------------
function CActorManager:areAllLocalMajorBossesDead()
  for _, actor in ipairs(self.actorArray) do -- Check ALL actors for being a 'boss'
    if actor.actorData.isBoss and not actor.isCorpse then return false end
  end

  return true
end

----------------------------
function CActorManager:getActorWithUniqueName(name)
  if name == nil then return nil end
  for _, v in ipairs(self.actorArray) do -- Check ALL actors for having this name
    if v.uniqueName == name then return v end
  end
end

----------------------------
function CActorManager:getActorWithDisplayName(name)
  if name == nil then return nil end
  for _, v in ipairs(self.actorArray) do -- Check ALL actors for this display name
    if v.displayName == name then return v end
  end
end

----------------------------
function CActorManager:getActorWithID(id)
  return self.actorIDDictionary[id]
end

----------------------------
function CActorManager:getActorWithRole(role)
  if role == nil then return nil end
  for _, v in ipairs(self.actorArray) do -- Check ALL actors for this role
    if v.role == role then return v end
  end
end
----------------------------
function CActorManager:removeAllCorpses()
  for _, v in ipairs(self.actorArray) do -- Check ALL actors for being a corpse
    if v.isCorpse or v.fallingTime ~= 0 then
      v:kill()
    end
  end
  self:cleanupDeadActors()
end

----------------------------
function CActorManager:getMonsterGroupWithName(n)
  return monsterGroups[n]
end

----------------------------
function CActorManager:getMonsterGroups()
  return monsterGroups
end
----------------------------
function CActorManager:postLoadSetup()
  for _, v in ipairs(self.actorArray) do -- Do post-load setup for ALL actors
    v:updateTerrainStatusChanges(0)
  end
end
----------------------------
function CActorManager:moveFollowersCloseToPlayer()
  local pos = self.player.position
  for _, v in ipairs(self.actorArray) do -- Move ALL followers close to the player, even when they are far away
    if not v.isDead and v.actorData.brainFunction and v.isFollowingPlayer and v.actorData.moveSpeed > 0 then
      v:teleportTo(pos.x , pos.y, true)
      v:moveToNearestLegalUnoccupiedSpace()
    end
  end
end
----------------------------
function CActorManager:moveOverlappingFollowers()
  local pos = self.player.position
  for _, v in ipairs(self.actorArray) do -- Do this for ALL actors, because the subChunks have probably not been created yet
    if not v.isDead and v.actorData.brainFunction and v.isFollowingPlayer and v.actorData.moveSpeed > 0 then
      if v.position.x == pos.x and v.position.y == pos.y then
        v:moveToNearestLegalUnoccupiedSpace()
      end
    end
  end
end

function CActorManager:moveOverlappingNonFollowers()
  if true then return end
  local pos = self.player.position
  for _, v in ipairs(self.actorArray) do -- Do this for ALL actors, because the subChunks have probably not been created yet
    if not v.isDead and v.actorData.brainFunction and not v.isFollowingPlayer and v.actorData.moveSpeed > 0 then
      if v.position.x == pos.x and v.position.y == pos.y then
        v:moveToNearestLegalUnoccupiedSpace()
      end
    end
  end
end

----------------------------
function CActorManager:clearFollowerThreats()
  for _, v in ipairs(self.actorArray) do -- Clear ALL threats for followers when entering a new area or starting up
    if not v.isDead and v.actorData.brainFunction and v.isFollowingPlayer and v.actorData.moveSpeed > 0 then
      v.threatDictionary = {}
    end
  end
end
----------------------------
function CActorManager:clearFollowerStatusChanges()
  for _, v in ipairs(self.actorArray) do -- Clear ALL threats for followers when entering a new area or starting up
    if not v.isDead and v.actorData.brainFunction and v.isFollowingPlayer and v.actorData.moveSpeed > 0 then
      for name, status in pairs(G_Globals.statusNameToStatus) do
        v[name] = 0
        v[status] = nil
      end
    end
  end
end

----------------------------
function CActorManager:isBossAlive()
  for _, v in ipairs(self.actorArray) do -- Check if a boss is alive
    if v.actorData.isBoss and not v.isDead then
      return true
    end
  end
  return false
end

----------------------------
function CActorManager:resurrectAllEnemies()
  for _, v in ipairs(self.actorArray) do -- Resurrect ALL enemies
    if v.isCorpse then
      v:resurrect()
    end
  end
end

----------------------------
function CActorManager:countActiveEnemies()
  local count = 0
  for _, v in ipairs(self.actorArray) do -- Count ALL active enemies
    if v.faction == "enemy" and not v.isDead and not v.isCorpse and not v.isAway then
      count = count + 1
    end
  end

  return count
end

----------------------------
function CActorManager:countActiveAllies()
  local count = 0
  for _, v in ipairs(self.actorArray) do -- Count ALL active allies
    if v.faction == "player" and not v.isDead and not v.isCorpse and not v.isAway then
      count = count + 1
    end
  end

  return count
end

--------------------------------------------------------
function CActorManager:bringBackAllAwayCreatures(distance) -- return a bool!
  distance = distance or 999
  local away = {}
  for _, v in ipairs(self.actorArray) do -- Bring back ALL 'Away' creatures
    if v.isAway and v:getOrthogonalDistanceToActor(self.player) < distance then
      away[#away + 1] = v
      self:performActionWithActor("comeBack", v)
    end
  end
  return away
end

--------------------------------------------------------
-- Spell functions MUST return a bool
----------------------------
function CActorManager:spellBringBackAllAwayCreatures(distance) -- return a bool!
  local list = self:bringBackAllAwayCreatures(distance)
  return list and #list > 0
end
----------------------------
function CActorManager:getVolumeOfSoundFromActor(actor)
  if actor == nil then return 0 end
  return self.game:getVolumeOfSoundFromVector(actor.position)
end

----------------------------
function CActorManager:findNearestCorpse(actor)
  local nearest = nil
  local dist = 99999

  local array = actor.subChunkNeighbours or {} -- Finding a nearby corpse

  for _, v in pairs(array) do
    if v ~= actor and v.isCorpse and #v.animation > 0 then
      local d = actor.position:manhattanDistance(v.position)
      if d < dist then dist = d; nearest = v end
    end
  end
  return nearest, dist
end

-------------------------------------------------------------------
function CActorManager:getAllCreaturesOfType(t)
  local creatures = {}
  for _, v in ipairs(self.actorArray) do -- Get ALL creatures of this specific type
    if not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0 and v.actorType == t then
      creatures[#creatures+1] = v
    end
  end
  return creatures
end

-------------------------------------------------------------------
function CActorManager:getAllCorpsesOfType(t)
  local creatures = {}
  for _, v in ipairs(self.actorArray) do -- Get all corpses of this specific type
    if v.isCorpse and not v.isAway and v.fallingTime == 0 and v.actorType == t then
      creatures[#creatures+1] = v
    end
  end
  return creatures
end

-------------------------------------------------------------------
function CActorManager:getAllCreaturesWithFaction(t)
  local creatures = {}
  for _, v in ipairs(self.actorArray) do -- Get ALL creaatures of this faction: used for bosses and Maidens
    if not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0 and v.faction == t then
      creatures[#creatures+1] = v
    end
  end
  return creatures
end


----------------------------
function CActorManager:getMonsterGroup(name)
  return monsterGroups[name]
end
----------------------------
function CActorManager:isEnemyShip(actor_type)
  local data = self.actorData[actor_type]
  return data and data.isShip and data.faction == "enemy"
end
----------------------------
function CActorManager:getActorDataForActorType(t)
  return self.actorData[t]
end
----------------------------
function CActorManager:resetAllNonPlayerHealth()
   for _, v in ipairs(self.actorArray) do -- reset ALL non-player health: used when re-entering villages
    if not v.isPlayer and not v.isDead and not v.isCorpse and not v.isAway and v.fallingTime == 0 then
      if v.health < v.maxHealth then
        v.health = v.maxHealth
      end
    end
  end
end

----------------------------
function CActorManager:getTotalGrievances()
  local total = 0
   for _, v in ipairs(self.actorArray) do -- Add up ALL grievances
    if not v.isPlayer and not v.isCorpse and v.faction == "player" then
      total = total + (v.grievance or 0)
    end
  end
  return total
end

----------------------------
function CActorManager:clearAllGrievances()
  for _, v in ipairs(self.actorArray) do -- Remove all grievances from villagers
    v:clearGrievanceAndRestoreHealth()
  end
end
----------------------------
function CActorManager:resetAllLastDetectedTargetPositions()
  for _, v in ipairs(self.actorArray) do -- Clear ALL actors' 'we detected you here last' positions
    v.lastDetectedTargetPosition = nil
  end
end

----------------------------
function CActorManager:removeCreatureFromCreaturesAtXY(c, x, y)
  local key = x .. ":" .. y
  local dict = self.creaturesAtXYDictionary[key]
  if dict then
    self.creaturesAtXYDictionary[key][c.ID] = nil
  end
end
----------------------------
function CActorManager:addCreatureToCreaturesAtXY(c, x, y)
  if c.ID == nil then error("Attempt to add an actor to the XY array before it has an ID") end
  local key = x .. ":" .. y
  local dict = self.creaturesAtXYDictionary[key]
  if dict == nil then self.creaturesAtXYDictionary[key] = {} end
  self.creaturesAtXYDictionary[key][c.ID] = c
end

----------------------------
function CActorManager:getActionClass()
  return self.actionClass
end
----------------------------
-- Clear the creatures we might expect latger on once we've begun clearing the level
function CActorManager:clearOverflowCreatures()
  self.overflowCreatures = {}
end
--------------------------------------------------------
function CActorManager:isMonsterCountMaxedOut()
  return self.numberOfLivingMonsters >= G_Globals.maxBasicDungeonCreatures
end
--------------------------------------------------------
function CActorManager:processSummoningOverflowCreatures()
  G_PreRandomFunctionName = "processSummoningOverflowCreatures: Getting an overflow creature"
  if tools.random() > G_Globals.chanceOfOverflowCreatureBeingSummoned then
    return
  end

  if self.overflowCreatures and #self.overflowCreatures > 0 then
    if not self:isMonsterCountMaxedOut() then
      LogInfo("<<< Attempting to summon overflow creature >>>")
      local result = self:summonOverflowCreature()
      if result then LogInfo("<<< Success! >>>") else LogError("<<< Failed >>>") end
    end
  end
end

--------------------------------------------------------
function CActorManager:summonOverflowCreature()
  G_PreRandomFunctionName = "summonOverflowCreature: Getting an overflow creature"
  local data, index = tools.getRandomArrayEntryUsingToolRandom(self.overflowCreatures)
  if data == nil then return false end
  if type(data) ~= "table" then data = {actorType = data} end -- Fix up the data to work with legacy versions

  local creature_type = data.actorType
  local x = data.x
  local y = data.y

  local map = self.map

  -- Get a random teleport location
  local teleports = {}

  local actor_data = self.actorData[creature_type]
  assert(actor_data, "Cannot find actor data for " .. creature_type)
  if actor_data.isWalking or actor_data.isFlying then
    teleports = self.game.triggerData:getAllTriggersOnLevelWithActionName(self.game.currentWorldName, "teleportPosition")
  else
    LogInfo("Attempting to summon a water monster")
    if x and y then
      teleports = {{x = x, y = y}}
    else
      teleports = map:findWaterPosArrayForLevel()
    end
  end

  teleports = tools.getRandomisedArrayUsingToolRandom(teleports)

  for _, v in ipairs(teleports) do
    local cell = map.cells[v.y+1][v.x+1]

    if not cell.isVisible and cell.isRemembered then
      local actor = self:addActor(creature_type, v.x, v.y)
      if not actor then return false end

      if (actor.actorType == "villager" or actor.actorType == "mercenary") and self.game.currentWorldData.dungeonType then
        actor:forceToVillager()
        actor.isPrisoner = true
      end

      if actor.actorType == "doppelganger" then
        actor:forceToVillager()
        actor.faction = "enemy"
        self.game:dressActorAsPlayer(actor)
      end

      table.remove(self.overflowCreatures, index)
      self.game:overflowMonsterSummoningFeedbackAtXY(v.x, v.y)
      return true
    end
  end

  return false
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:healNearbyAngelSummons(amount)
  local pos = self.player.position

  local angels = self:getActorsWithActorType("angel")
  for _, angel in ipairs(angels) do
    if angel:canSeeActor(self.player) then
      angel:alterHealthAndDieIfAppropriate(amount)
      self.game:addRisingTextToActorWithID(angel.ID, "Heal!", colourList[GREEN])
      self.game:addText("Your angel gains life!")
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:redressAllDoppelgangers()
  for _, actor in ipairs(self.actorArray) do
    if not actor.isCorpse and actor.actorType == "doppelganger" then
      self.game:dressActorAsPlayer(actor)
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:createEmptySubChunkArray()
  self.creatureSubChunkArray = {}
  for y = 1, G_Globals.creatureSubChunkMaxY do
    self.creatureSubChunkArray[y] = {}
    for x = 1, G_Globals.creatureSubChunkMaxX do
      self.creatureSubChunkArray[y][x] = {}
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:updateSubChunkArray()
  if G_DebugTurnOffActorSubChunkArraySpeedup then return end

  self:createEmptySubChunkArray()

  if not self.actorArray then return end

  for _, v in ipairs(self.actorArray) do -- Add all nearby actors to chunk array
    local x, y = v.position.x, v.position.y
    if self.game:isWorldOutside() then
      x, y = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
    end

    x = math.ceil(x / G_Globals.creatureSubChunkSize)
    y = math.ceil(y / G_Globals.creatureSubChunkSize)

    if x > 0 and x <= G_Globals.creatureSubChunkMaxX and y > 0 and y <= G_Globals.creatureSubChunkMaxY then
      local list = self.creatureSubChunkArray[y][x]
      list[#list + 1] = v
    end
  end
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:getAllNeighbouringSubChunkCreaturesFromMapPositionXY(mx, my)
  if G_DebugTurnOffActorSubChunkArraySpeedup then return self.actorArray end
  prof.instrumentSectionStart("CActorManager:getAllNeighbouringSubChunkCreaturesFromMapPositionXY")

  local x = math.ceil(mx / G_Globals.creatureSubChunkSize)
  local y = math.ceil(my / G_Globals.creatureSubChunkSize)

  local count = 1
  local chunk_array = self.creatureSubChunkArray
  local full_array = {}
  for _, dir_xy in ipairs(tools.around9) do
    local y2 = y + dir_xy[2]
    local row = chunk_array[y2]
    if row then
      local x2 = x + dir_xy[1]
      local sub_array = row[x2]
      if sub_array then -- This can be nil
        for _, v in ipairs(sub_array) do
          full_array[count] = v
          count = count + 1
        end
      end
    end
  end
  prof.instrumentSectionEnd("CActorManager:getAllNeighbouringSubChunkCreaturesFromMapPositionXY")

  return full_array
end
----------------------------------------------------------------------------------------------------------------
function CActorManager:getAllNeighbouringSubChunkCreaturesFromMapPositionXY_old(mx, my)
  if G_DebugTurnOffActorSubChunkArraySpeedup then return self.actorArray end
  prof.instrumentSectionStart("CActorManager:getAllNeighbouringSubChunkCreaturesFromMapPositionXY")

  local x = math.ceil(mx / G_Globals.creatureSubChunkSize)
  local y = math.ceil(my / G_Globals.creatureSubChunkSize)

  local full_array = {}
  for _, dir_xy in ipairs(tools.around9) do
    local x2 = x + dir_xy[1]
    local y2 = y + dir_xy[2]
    if x2 > 0 and x2 <= G_Globals.creatureSubChunkMaxX and y2 > 0 and y2 <= G_Globals.creatureSubChunkMaxY then
      local sub_array = self.creatureSubChunkArray[y2][x2]
      for _, v in ipairs(sub_array) do
        full_array[#full_array + 1] = v
      end
    end
  end
  prof.instrumentSectionEnd("CActorManager:getAllNeighbouringSubChunkCreaturesFromMapPositionXY")

  return full_array
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:getAllSubChunkCreaturesFromMapPositionXY(mx, my)
  if G_DebugTurnOffActorSubChunkArraySpeedup then return self.actorArray end
  local full_array = {}

  local x = math.ceil(mx / G_Globals.creatureSubChunkSize)
  local y = math.ceil(my / G_Globals.creatureSubChunkSize)
  if x > 0 and x <= G_Globals.creatureSubChunkMaxX and y > 0 and y <= G_Globals.creatureSubChunkMaxY then
    local sub_array = self.creatureSubChunkArray[y][x]
    for _, v in ipairs(sub_array) do
      full_array[#full_array + 1] = v
    end
  end

  return full_array
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:updateSubChunkForActor(actor, force)
  prof.instrumentSectionStart("updateSubChunkForActor")
  local old_x = math.ceil(actor.oldPosition.x / G_Globals.creatureSubChunkSize)
  local old_y = math.ceil(actor.oldPosition.y / G_Globals.creatureSubChunkSize)

  local new_x = math.ceil(actor.position.x / G_Globals.creatureSubChunkSize)
  local new_y = math.ceil(actor.position.y / G_Globals.creatureSubChunkSize)

  if force or (old_x ~= new_x or old_y ~= new_y) then
    if new_x > 0 and new_x <= G_Globals.creatureSubChunkMaxX and new_y > 0 and new_y <= G_Globals.creatureSubChunkMaxY then
      local sub_array = self.creatureSubChunkArray[old_y][old_x]
      for i, v in ipairs(sub_array) do
        if v.ID == actor.ID then
          table.remove(sub_array, i)
        end
      end

      local list = self.creatureSubChunkArray[new_y][new_x]
      list[#list + 1] = actor
    end
  end
  prof.instrumentSectionEnd("updateSubChunkForActor")
end

----------------------------------------------------------------------------------------------------------------
function CActorManager:getAllSubChunkCreaturesFromMapPositionXYInRadius(mx, my, radius)
  if G_DebugTurnOffActorSubChunkArraySpeedup then return self.actorArray end
  local full_array = {}

  local min_x = math.ceil((mx - radius)/G_Globals.creatureSubChunkSize)
  local min_y = math.ceil((my - radius)/G_Globals.creatureSubChunkSize)
  local max_x = math.ceil((mx + radius)/G_Globals.creatureSubChunkSize)
  local max_y = math.ceil((my + radius)/G_Globals.creatureSubChunkSize)

  for y= min_y, max_y do
    local sub_array_line = self.creatureSubChunkArray[y]
    if sub_array_line then
      for x = min_x, max_x do
        local sub_array = self.creatureSubChunkArray[y][x]
        if sub_array then
          for _, v in ipairs(sub_array) do
            full_array[#full_array + 1] = v
          end
        end
      end
    end
  end

  return full_array
end

----------------------------------------------------------------------------------------------------------------
-- World coordinates are divided into sub-chunks of G_Globals.creatureSubChunkSize (12x12)
-- These coordinates are used to create buckets of all actors in that area
-- Each actor updates their own set of neighbour buckets once per frame
function CActorManager:updateActorSubChunkNeighbourArray(actor)
  if G_DebugTurnOffActorSubChunkArraySpeedup then actor.subChunkNeighbours = self.actorArray or {}; return; end
  prof.instrumentSectionStart("CActorManager:updateActorSubChunkNeighbourArray")

  actor.subChunkNeighbours = {} -- Initialising
  local x = actor.position.x
  local y = actor.position.y
  if self.game:isWorldOutside() then
    x, y = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
  end
  actor.subChunkNeighbours = self:getAllNeighbouringSubChunkCreaturesFromMapPositionXY(x, y)

  prof.instrumentSectionEnd("CActorManager:updateActorSubChunkNeighbourArray")
end
----------------------------------------------------------------------------------------------------------------
function CActorManager:createCorpseOfTypeAtWorldXY(t, x, y)
  local actor = self:addActor(t, x, y)

  actor.animation = {actor.actorData.corpse}
  actor.isShowingCorpse = true
  actor.health = 0
  actor.isCorpse = true

  -- This is the same as setting the actor to a corpse, so we remove it from the list of living actors
  self.numberOfLivingMonsters = self.numberOfLivingMonsters - 1

  actor.animFrame = 1
  actor.bucketOffset = -40
  actor.corpseDelay = 0
  return actor
end
----------------------------------------------------------------------------------------------------------------
---@param t string
---@param x integer
---@param y integer
---@return table | nil
function CActorManager:createVillagerFromVillageAtWorldXY(t, x, y)
  t = t or "Moon-upon-Thoss"
  local actor = self:addActor("villager", x, y)
  actor:forceToVillager(t)

  local sim                 = self.game:getVillageSim()
  local equipment_overrides = sim:getTownEquipmentOverrides(t)

  if equipment_overrides then
    for _, eq in ipairs(equipment_overrides) do
      local inventory_id = actor:addObjectToInventory(eq)
      actor:equip(inventory_id)
    end
  end
  return actor
end

----------------------------
return CActorManager

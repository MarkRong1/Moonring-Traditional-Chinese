local class         = require "library.middleclass"
local CCellData     = require "cell_data"
--local colorList     = require "colour_list"
local CActions      = require "actions"
local dollData      = require "doll_data"
local treasureSets    = require "data.treasure_sets"
local colourList  = require "colour_list"
local prof = require "prof"

local markov        = require "markov_names"

require "library.vector"

CActor = class('CActor')

require "actor_brains"
require "actor_boss"

local gAllAttachedParticles = {"flame", "bleeding", "blood_rain", "blind_fury", "retribution"}
local gIsParticlePersistentTable = {flame = true, bleeding = false, blood_rain = false, blind_fury = false, retribution = false}
local getCellAtWorldPositionIfPossibleXYZeroIndexed
---------------------------------------------------------------------------------------------
function CActor:initialize(actor_manager, x, y, actor_type, unique_id, display_name)
  self.actorType          = actor_type
  self.actorData          = actor_manager.actorData[actor_type]
  if self.actorData == nil then error("No such actor as: " .. actor_type) end

  if actor_type == "player" or actor_type == "player_outside" then self.isPlayer = true else self.isPlayer = false end
  self.actorManager             = actor_manager
  self.game                     = actor_manager.game
  self.map                      = actor_manager.game.map

  getCellAtWorldPositionIfPossibleXYZeroIndexed = self.map.getCellAtWorldPositionIfPossibleXYZeroIndexed

  self.uniqueName               = unique_id -- A unique NPC name, like 'Guard1' or something
  self.displayName              = display_name or self.actorData.displayName
  if self.displayName then
    self.capitalisedDisplayName   = tools.firstToUpper(self.displayName)
  end
  self.isOverworldEnemy         = self.actorData.isOverworldEnemy or false
  self.isRecognised             = false
  self.isCorpse                 = false
  self.angle                    = self.actorData.baseAngle
  self.hasBeenSwapped           = 0
  self.corpseDelay              = 0
  self.fade                     = 0
  self.grievance                = 0
  self.tickCount                = 0
  self.tileRoot                 = nil
  self.isPrisoner               = false
  self.isBeingBoarded           = false
  self.isNextToEnemy            = false
  self.alertTimer               = 0
  self.timeSinceDamaged         = 99999
  G_PreRandomFunctionName = "initialize: ticksSinceMoveSoundGenerated"
  self.ticksSinceMoveSoundTextGenerated = tools.random(G_Globals.ticksBetweenMoveSoundTextGeneration)
  self.initialPosition  = CVector(x, y)
  self.oldPosition      = CVector(x, y)
  self.position         = CVector(x, y)
  self.drawPosition     = CVector(x, y)
  self.drawOffset       = CVector(0, 0)
  self.heightOffset     = 0
  self.bobY             = 0
  self.blockPosition    =  CVector(0, 0)
  self.positionInChunk  =  CVector(0, 0)
  self.velocity         =  CVector(0, 0)
  G_PreRandomFunctionName = "initialize: shoutTimer"
  self.shoutTimer       = tools.random(G_Globals.ticksBetweenShouts) + G_Globals.ticksBetweenShouts
  self.isBusy           = false
  self.threatDictionary = {}
  self.hasBeenAttackedBy = {}
  self.isReadyToFlit    = false
  self.fallingTime      = 0
  self.isShielding      = false
  self.shieldCooldownTime = 0
  self.meleeWeaponVisualCooldownTime = 0
  self.beenSwappedOnce = false
  self.numberOfNonWaitActionsPerformed = 0
  self.readyToDoStepAction = false
  self.hasJustMoved        = false
  self.recoilTime        = 0
  self.maxRecoilTime     = 0
  self.fleeFraction      = self.actorData.fleeFraction or 0
  self.sleepTime         = 0
  self.puppetTime        = 0
  self.negateTime        = 0
  self.sabotageTime      = 0
  self.timeSinceDetectedTarget = G_Globals.maxTimeSinceDetectedTarget
  self.isInactiveUntilSeen = false
  self.dodgeTime = 0
  self.maxDodgeTime = 0
  self.direction = 0
  self.isAmberite   = self.actorData.isAmberite
  self.isAway       = false
  self.isInvisible  = false

  if self.actorData.isShip then self.isShip = true; self.isSailing = true end
  self.isUnclaimed      = false
  self.meleeRange       = 1
  self.warp             = false

  self.facingLeft = true
  self.facingDown = false
  self.facingUp   = false

  self.bucketOffset       = self.actorData.bucketOffset or 0
  self.animation          = self.actorData.anims        or {}
  self:setAnimationSpeed(self.actorData.animDelay)
  self.col                = self.actorData.col          or WHITE

  self.maxHealth          = self.actorData.health
  self:setHealth(self.maxHealth)
  self.maxEnergy          = self.actorData.energy or 100
  self.energy             = self.maxEnergy
  self.cannotBeWalkedOver = self.actorData.moveSpeed == 0 or self.uniqueName == "archon1"

  self.cooldowns          = {}
  self.powers             = {}
  self.availableTime      = 0 -- How much time is available to spend
  self.blockTime          = 0 -- How much time before this creature can do something again (in case it, for example, wants to do multiple melee strikes)
  self.timeSinceAttackedSomething = 999999999

  self.minNonMeleeActionDelay = self.actorData.minNonMeleeActionDelay or 10
  self.maxNonMeleeActionDelay = self.actorData.maxNonMeleeActionDelay or 10

  if self.actorData.isMachine then
    self.currentNonMeleeActionDelay = self.maxNonMeleeActionDelay
  else
    if self.maxNonMeleeActionDelay == 0 then
      self.currentNonMeleeActionDelay = 0
    else
      G_PreRandomFunctionName = "initialize: nonMeleeActionDelay"
      self.currentNonMeleeActionDelay = tools.random(self.maxNonMeleeActionDelay) + #actor_manager.actorArray * 2
      self.currentNonMeleeActionDelay = 1 + self.currentNonMeleeActionDelay % self.maxNonMeleeActionDelay
    end
  end

  --and self:getNonMeleeActionCount() > 0 then error("Creature: " .. self.actorType .. " has non-melee actions, but no maxNonMeleeActionDelay in which to use them.") end

  self.directions = self.actorData.directions or 1
  self.flipHorizontalForMovement = true

  if self.isPlayer then self.flipHorizontalForMovement = true end

  self.monsterGroupThisTurnsInto = nil

  self.isTileBlocker      = true
  if self.isTileBlocker then self:setBlockWorldPosition(self.position) end

  self.framesUntilNavigationAvailable = 0
  self:resetFramesUntilNavigationAvailable()

  self.sightDistance        = self.actorData.sightDistance     or 0
--  self.hearingDistance      = self.actorData.hearingDistance   or 0
  self.smellDistance        = self.actorData.smellDistance     or 0

  self.isCreature           = self.actorData.isCreature        or false
  self.isWalking            = self.actorData.isWalking         or false
  self.isSwimming           = self.actorData.isSwimming        or false
  self.isFlying             = self.actorData.isFlying          or false

  self.radius               = self.actorData.radius or 0.5

  self.meleeInventoryID         = 0
  self.rangedInventoryID        = 0
  self.headInventoryID          = 0
  self.bodyInventoryID          = 0
  self.handsInventoryID         = 0
  self.feetInventoryID          = 0
  self.neckInventoryID          = 0
  self.cloakInventoryID         = 0
  self.shieldInventoryID        = 0
  self.lampInventoryID          = 0

  self.postponedAction          = nil
  self.postponedData            = nil

  self.inventory = {}

  self.skills = {}

  self.currentBrainFunction = CActor[self.actorData.brainFunction]
--  if self.isPlayer == false and self.currentBrainFunction == nil then
--    error("Brain not found: " .. self.actorData.brainFunction)
--  end

  -- Force creatures with set weapons to have these set weapons
  self:equipItems()

  self.might                = self.actorData.might or 0
  self.magic                = self.actorData.magic or 0

  for _, def in ipairs(G_Globals.defenceTypes) do
    self[def .. "Def"] = self.actorData[def .. "Def"] or 0
  end

  -- Create fields for status changes
  for _, v in ipairs(G_Globals.statuses) do
    local status_change_name = G_Globals.statusNameToStatus[v]
    self[status_change_name] = false
    self[v] = 0
  end

  self.oldIsFlying          = self.isFlying
  self.oldIsWalking         = self.isWalking
  self.oldIsSwimming        = self.isSwimming

  self.lightRadius           = self.actorData.lightRadius or 0

  self.navigator            = self:getNavigatorIfApplicable()

  self.faction              = self.actorData.faction           or "enemy"

  self.isMover = self.actorData.moveSpeed ~= nil and self.actorData.moveSpeed > 0

  self.animFrame          = love.math.random(1000)
  self.inBounds           = true
  self.isOnVisibleTile    = false
  self.isLit              = false

  self.isDead = false
  self:clearTarget()
  -- These two below are used for hand-targeted spells
  self.targetedOffset   =  CVector(0,0)        -- Targeted location
  self.targetDirection  =  CVector(0,0)        -- Targeted direction

  self.lastDetectedTargetPosition = nil

  self.attachedParticles = {}

  self.moveFraction = 1 -- Fully on the final square
  self.timeSinceForcedFacing = 0

  if self.isPlayer then
    self.actorManager.game:initCameraXY(self.position.x, self.position.y)
  end

  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  self.positionInChunk:set(map_x, map_y)

  if actor_type == "player" or actor_type == "player_outside" then
    self.actorManager.player = self
  elseif self.actorManager.player then
    self.distanceToPlayer = self:getDistanceToActor(self.actorManager.player)
  end

  if not G_NoPersistentActorParticles then
    if self.actorData.attachedParticle ~= nil then
      self:attachParticleWithNameAndAngle(self.actorData.attachedParticle, 0, true) -- Create an 'off' flame particle
    end
  end

  if self.actorData.isShip then self.isShip = true; self.isSailing = true end
  self.isUnclaimed = false

  self:updateCellIndexUnderfoot()
  if self.actorData.blocksLOS then
    self.originalTileUnderfoot = CCellData.cellTypeArray[self.cellIndexUnderfoot].name
    self.map:setCellOnlyByNameXYZeroIndexed(self.position.x, self.position.y, "grassBlockingSight")
    self.game.forceFOVRecalculation = true
  end

  self:updatePowers(0)

  self.humanSprites = nil

  G_PreRandomFunctionName = "actor initialize: set facing dir"
  self:setFacingFromDirection(tools.random(4))

  -- Initialise monster cooldowns so that not everything uses Powers immediately
  if self.faction ~= "player" then
    if self.actorData.offensiveActions then
      for _, v in ipairs(self.actorData.offensiveActions) do
        local data = self.actorManager.actionClass:getActionDataWithName(v)
        if data.cooldown then
          local cd = math.floor(data.cooldown / 2)
          G_PreRandomFunctionName = "actor initialize: addCooldown amount for offensive actions"
          self:addCooldown(v, tools.random(cd))
        end
      end
    end

    if self.actorData.supportActions then
      for _, v in ipairs(self.actorData.supportActions) do
        local data = self.actorManager.actionClass:getActionDataWithName(v)
        if data.cooldown then
          G_PreRandomFunctionName = "actor initialize: addCooldown amount for support actions"
          self:addCooldown(v, tools.random(data.cooldown))
        end
      end
    end
  end

  if self.isPlayer then
    self.poise    = self.game:getPlayerStats().poise
    self.maxPoise = self.game:getPlayerStats().maxPoise
  end

  self:setFollowPlayer(false)

  if self.actorData.startActions then
    for _, v in ipairs(self.actorData.startActions) do
      self.actorManager:performActionWithActor(v, self)
    end
  end

  G_PreRandomFunctionName = "CActor: choose a prize to carry"
  if self.actorData.prizeSet then
    local set = treasureSets[self.actorData.prizeSet]
    assert(set, "No such treasure set as: " .. self.actorData.prizeSet)
    local prize = tools.weightedChoice(set)
    if prize ~= "nothing" then self:setCarrying(prize) end
  end
end

---------------------------------------------------------------------------------------------
function CActor:copyFromActor(actor)
  self.actorType          = actor.actorType
  self.actorData          = self.actorManager.actorData[actor.actorType]

  self.displayName              = self.actorData.displayName
  if self.displayName then
    self.capitalisedDisplayName   = tools.firstToUpper(self.displayName)
  end
  self.isOverworldEnemy         = self.actorData.isOverworldEnemy or false
  self.isRecognised             = false
  self.velocity         =  CVector(0, 0)
  G_PreRandomFunctionName = "copyFromActor: ticks between shouts"
  self.shoutTimer       = tools.random(G_Globals.ticksBetweenShouts) + G_Globals.ticksBetweenShouts
  self.threatDictionary = {}
  self.hasBeenAttackedBy = {}
  self.isReadyToFlit    = false
  self.isShielding      = false
  self.shieldCooldownTime = 0
  self.meleeWeaponVisualCooldownTime = 0
  self.beenSwappedOnce = false
  self.numberOfNonWaitActionsPerformed = 0
  self.readyToDoStepAction = false
  self.hasJustMoved        = false
  self.fleeFraction      = self.actorData.fleeFraction or 0
  self.sleepTime         = 0
  self.puppetTime        = 0
  self.negateTime        = 0
  self.timeSinceDetectedTarget = G_Globals.maxTimeSinceDetectedTarget
  self.isInactiveUntilSeen = false
  self.dodgeTime = 0
  self.maxDodgeTime = 0
  self.direction = 0

  if self.actorData.isShip then self.isShip = true; self.isSailing = true end
  self.isUnclaimed = actor.isUnclaimed

  self.meleeRange       = 1
  self.warp             = false

  self.bucketOffset       = self.actorData.bucketOffset or 0
  self.animation          = self.actorData.anims        or {}
  self:setAnimationSpeed(self.actorData.animDelay)
  self.col                = self.actorData.col          or WHITE

  self.maxEnergy          = self.actorData.energy or 100
  self.energy             = self.maxEnergy
  self.cannotBeWalkedOver = self.actorData.moveSpeed == 0 or false

  self.cooldowns          = {}
  self.powers             = {}
  self.availableTime      = 0
  self.timeSinceAttackedSomething = 999999999

  self.minNonMeleeActionDelay = self.actorData.minNonMeleeActionDelay or 10
  self.maxNonMeleeActionDelay = self.actorData.maxNonMeleeActionDelay or 10

  if self.actorData.isMachine then
    self.currentNonMeleeActionDelay = self.maxNonMeleeActionDelay
  else
    if self.maxNonMeleeActionDelay == 0 then
      self.currentNonMeleeActionDelay = 0
    else
      G_PreRandomFunctionName = "copyFromActor: create NonMeleeActionDelay"
      self.currentNonMeleeActionDelay = tools.random(self.maxNonMeleeActionDelay) + #self.actorManager.actorArray * 2
      self.currentNonMeleeActionDelay = 1 + self.currentNonMeleeActionDelay % self.maxNonMeleeActionDelay
    end
  end

  self.directions                   = actor.directions or 1
  self.flipHorizontalForMovement    = actor.flipHorizontalForMovement

  self.monsterGroupThisTurnsInto    = actor.monsterGroupThisTurnsInto

  self.isTileBlocker                = actor.isTileBlocker
  if self.isTileBlocker then self:setBlockWorldPosition(self.position) end
  if self.actorData.blocksLOS then
    self.map:setCellOnlyByNameXYZeroIndexed(self.position.x, self.position.y, self.originalTileUnderfoot)
  end

  self.framesUntilNavigationAvailable = 0
  self:resetFramesUntilNavigationAvailable()

  self.sightDistance        = self.actorData.sightDistance     or 1
  self.hearingDistance      = self.actorData.hearingDistance   or 1
  self.smellDistance        = self.actorData.smellDistance     or 1

  self.isCreature           = self.actorData.isCreature        or false
  self.isWalking            = self.actorData.isWalking         or false
  self.isSwimming           = self.actorData.isSwimming        or false
  self.isFlying             = self.actorData.isFlying          or false

  self.radius               = self.actorData.radius or 0.5

  self.meleeInventoryID         = 0
  self.rangedInventoryID        = 0
  self.headInventoryID          = 0
  self.bodyInventoryID          = 0
  self.handsInventoryID         = 0
  self.feetInventoryID          = 0
  self.neckInventoryID          = 0
  self.cloakInventoryID         = 0
  self.shieldInventoryID        = 0
  self.lampInventoryID          = 0

  self.postponedAction          = nil
  self.postponedData            = nil

  self.inventory = {}

  self.skills = {}

  self.currentBrainFunction = CActor[self.actorData.brainFunction]
--  if self.isPlayer == false and self.currentBrainFunction == nil then
--    error("Brain not found: " .. self.actorData.brainFunction)
--  end

  -- Force creatures with set weapons to have these set weapons
  self:equipItems()

  self.might                = self.actorData.might or 0
  self.magic                = self.actorData.magic or 0

  self.physicalDef          = self.actorData.physicalDef or 0
  self.magicalDef           = self.actorData.magicalDef or 0
  self.rotDef               = self.actorData.rotDef or 0
  self.madDef               = self.actorData.madDef or 0
  self.torporDef            = self.actorData.torporDef or 0
  self.blindDef             = self.actorData.blindDef or 0
  self.bleedDef             = self.actorData.bleedDef or 0
  self.flameDef             = self.actorData.flameDef or 0

  self.oldIsFlying          = self.isFlying
  self.oldIsWalking         = self.isWalking
  self.oldIsSwimming        = self.isSwimming

  self.lightRadius           = self.actorData.lightRadius or 0

  self.navigator            = self:getNavigatorIfApplicable()

  self.faction              = actor.faction or "enemy"

  self.isMover = self.actorData.moveSpeed ~= nil and self.actorData.moveSpeed > 0

  G_PreRandomFunctionName = "copyFromActor: create Anim Frame value"
  self.animFrame          = tools.random(1000)

  self.isDead = false
  self:clearTarget()
  -- These two below are used for hand-targeted spells
  self.targetedOffset   =  CVector(0,0)        -- Targeted location
  self.targetDirection  =  CVector(0,0)        -- Targeted direction

  self.lastDetectedTargetPosition = nil

  self.moveFraction = 1 -- Fully on the final square
  self.timeSinceForcedFacing = 0

  self:updatePowers(0)

  self.humanSprites = nil

  -- Initialise monster cooldowns so that not everything uses skills immediately
  if not self.isPlayer then
    if self.actorData.offensiveActions then
      for _, v in ipairs(self.actorData.offensiveActions) do
        local data = self.actorManager.actionClass:getActionDataWithName(v)
        if data.cooldown then
          local cd = math.floor(data.cooldown / 2)
          G_PreRandomFunctionName = "copyFromActor: addCooldown amount for offensive actions"
          self:addCooldown(v, tools.random(cd))
        end
      end
    end

    if self.actorData.supportActions then
      for _, v in ipairs(self.actorData.supportActions) do
        local data = self.actorManager.actionClass:getActionDataWithName(v)
        if data.cooldown then
          G_PreRandomFunctionName = "copyFromActor: addCooldown amount for support actions"
          self:addCooldown(v, tools.random(data.cooldown))
        end
      end
    end
  end

  self:setFollowPlayer(false)
  self:setCarryingObject(actor.carryingObject)
end

----------------------------------------
function CActor:getNonMeleeActionCount()
  local count = 0
  if self.actorData.offensiveActions ~= nil then count = count + #self.actorData.offensiveActions end
  if self.actorData.supportActions ~= nil then count = count + #self.actorData.supportActions end
  return count
end

----------------------------------------
function CActor:setInactiveUntilSeen()
  self.isInactiveUntilSeen = true
end

----------------------------------------
function CActor:overrideFleeFractionWhereNecessary()
  if self.uniqueName  == "archon1"      then self.fleeFraction = 0 end
  if self.displayName == "Roche"        then self.fleeFraction = 0 end
  if self.villageName == "Wintersholl"  then self.fleeFraction = 0 end
  if self.villageName == "Harrowdus"    then self.fleeFraction = 0 end
end

----------------------------------------
function CActor:getDisplayNameFromUniqueName()
  local number = tonumber(tools.createNumericCodeFromString(self.uniqueName))

  if self.gender == "male" then
    return markov.masculineNames[(number % #markov.masculineNames) + 1]
  end

  return markov.feminineNames[(number % #markov.feminineNames) + 1]
end

----------------------------------------
function CActor:forceToVillager(village)
  self.faction = "player"
  self.capitalisedDisplayName = tools.firstToUpper(self.displayName)

  if not self.uniqueName then
    self.uniqueName = "villager".. self.ID .. "" .. self.position.x .. "" .. self.position.y * 512
  end

  if not self.villageName then
    self.villageName = village or gOverworldName
  end

  if self.villageName then
    self.villageSim = self.actorManager.game.villageSim
  end

  self:setupHumanSprites("villager", 0, true) -- Use the number of epitaphs as a randomiser. setupHumanSprites also sets up masculinity/femininity

  self:overrideFleeFractionWhereNecessary()

  self.displayName = self:getDisplayNameFromUniqueName()
  self.capitalisedDisplayName = tools.firstToUpper(self.displayName)

  self.cannotBeWalkedOver = self.actorData.moveSpeed == 0 or self.uniqueName == "archon1"
end

---------------------------------------------------------------------------------------------
function CActor:forceToTraderZoomedWithRandomiser(unique_name)
  local shop_frequency =
  {
    "weaponsmith", "weaponsmith",
    "armourer", "armourer", "armourer", "armourer", "armourer",
    "supplies", "supplies",
    "alchemist", "alchemist", "alchemist",
    "magic", "magic", "magic",
    "items", "items", "items",
  }

  self.uniqueName = unique_name
  LogInfo("ZoomInTraderID:" .. self.uniqueName)

  local r = tools.createNumericCodeFromString(unique_name)
  local number_of_shops = #shop_frequency
  r = r % number_of_shops + 1
  self.role = shop_frequency[r]
  self.zoomedOutParentUniqueName = unique_name

  self.displayName = self:getDisplayNameFromUniqueName()
  self.capitalisedDisplayName = tools.firstToUpper(self.displayName)

  local id = tools.createNumericCodeFromString(self.uniqueName)
  self.villageName = self.game:getRandomFactionTownNameFromID(id)
  self.villageSim = self.game.villageSim
  assert(self.villageName, "No village name set up!")
  LogInfo("Set up outdoor trader:" .. self.villageName)

  self:setupHumanSprites("villager", 0, true) -- Use the number of epitaphs as a randomiser. setupHumanSprites also sets up masculinity/femininity

  assert(self.villageName, "No village name set up!")

  -- Since this is a zoomed in villager, randomise the stock they hold
  self.actorManager.game.economy:initialiseStockForEconomy("Overworld") -- DO NOT RANDOMISE THE ECONOMY FOR THE TOWN THE ACTOR COMES FROM!
end

---------------------------------------------------------------------------------------------
function CActor:applyStatsFromActorType(actor_type, retain_old_health_fraction, retain_old_energy_fraction)
  self.actorType          = actor_type
  self.actorData          = self.actorManager.actorData[actor_type]
  if self.actorData == nil then error("No such actor as: " .. actor_type) end

  if actor_type == "player" or actor_type == "player_outside" then self.isPlayer = true else self.isPlayer = false end
  self.displayName =            self.actorData.displayName
  self.capitalisedDisplayName = tools.firstToUpper(self.displayName)
  self.angle                    = self.actorData.baseAngle
  self.corpseDelay              = 0

  self.fleeFraction      = self.actorData.fleeFraction or 0

  self.bucketOffset       = self.actorData.bucketOffset or 0
  self.animation          = self.actorData.anims        or {}
  self:setAnimationSpeed(self.actorData.animDelay)
  self.col                = self.actorData.col          or WHITE

  local h_f = self.health / self.maxHealth
  local h_e = self.energy / self.maxEnergy

  self.maxHealth          = self.actorData.health
  self.maxEnergy          = self.actorData.energy

  if retain_old_health_fraction then
    self:setHealth(math.ceil(self.maxHealth * h_f))
  else
    self:setHealth(self.maxHealth)
  end

  if retain_old_energy_fraction then
    self.energy             = math.ceil(self.maxEnergy * h_e)
  else
    self.energy             = self.maxEnergy
  end

  self.cannotBeWalkedOver = self.actorData.moveSpeed == 0 or self.uniqueName == "archon1"

  if self.actorData.minNonMeleeActionDelay == nil then
    self.minNonMeleeActionDelay = 10
  else
    self.minNonMeleeActionDelay = self.actorData.minNonMeleeActionDelay
  end

  if self.actorData.maxNonMeleeActionDelay == nil then
    self.maxNonMeleeActionDelay = 10
  else
    self.maxNonMeleeActionDelay = self.actorData.maxNonMeleeActionDelay
  end

  self.directions = self.actorData.directions or 1
  self.flipHorizontalForMovement = true

  if self.isPlayer then self.flipHorizontalForMovement = true end

  self.isTileBlocker      = true
  if self.isTileBlocker then self:setBlockWorldPosition(self.position) end
  if self.actorData.blocksLOS then
    self.map:setCellOnlyByNameXYZeroIndexed(self.position.x, self.position.y, "grassBlockingSight")
  end

  self.sightDistance        = self.actorData.sightDistance     or 1
  self.hearingDistance      = self.actorData.hearingDistance   or 1
  self.smellDistance        = self.actorData.smellDistance     or 1

  self.isCreature           = self.actorData.isCreature        or false
  self.isWalking            = self.actorData.isWalking         or false
  self.isSwimming           = self.actorData.isSwimming        or false
  self.isFlying             = self.actorData.isFlying          or false

  self.radius               = self.actorData.radius or 0.5

  self.meleeInventoryID         = 0
  self.rangedInventoryID        = 0
  self.headInventoryID          = 0
  self.bodyInventoryID          = 0
  self.handsInventoryID         = 0
  self.feetInventoryID          = 0
  self.neckInventoryID          = 0
  self.cloakInventoryID         = 0
  self.shieldInventoryID        = 0
  self.lampInventoryID          = 0

  self.postponedAction          = nil
  self.postponedData            = nil

  self.currentBrainFunction = CActor[self.actorData.brainFunction]
--  if self.isPlayer == false and self.currentBrainFunction == nil then
--    error("Brain not found: " .. self.actorData.brainFunction)
--  end

  -- Force creatures with set weapons to have these set weapons
  self:equipItems()

  self.might                = self.actorData.might or 0
  self.magic                = self.actorData.magic or 0

  self.physicalDef          = self.actorData.physicalDef or 0
  self.magicalDef           = self.actorData.magicalDef or 0
  self.rotDef               = self.actorData.rotDef or 0
  self.madDef               = self.actorData.madDef or 0
  self.torporDef            = self.actorData.torporDef or 0
  self.blindDef             = self.actorData.blindDef or 0
  self.bleedDef             = self.actorData.bleedDef or 0
  self.flameDef             = self.actorData.flameDef or 0

  self.lightRadius           = self.actorData.lightRadius or 0

  self.navigator            = self:getNavigatorIfApplicable()

  self.faction              = self.actorData.faction           or "enemy"

  self.isMover = self.actorData.moveSpeed ~= nil and self.actorData.moveSpeed > 0

  self.animFrame = 1

  -- Create fields for status changes
  for _, v in ipairs(G_Globals.statuses) do
    local status_change_name = G_Globals.statusNameToStatus[v]
    self[status_change_name] = false
    self[v] = 0
  end

  self.humanSprites = nil
  G_PreRandomFunctionName = "applyStatsFromActorType for ID: " .. self.ID
  self:setFacingFromDirection(tools.random(4))
end

---------------------------------------------------------------------------------------------
function CActor:setFollowPlayer(b)
  self.isFollowingPlayer = b
end

---------------------------------------------------------------------------------------------
function CActor:nonFollowerOptionsFunction(i, label)
  if i == 1 then
    if self.actorType == "mercenary" then
      self.actorManager.game:animalCrossingSpeech("Let's do this!", self.gender == "male", self.ID)
      self:say("Let's do this!")
    else
      self.actorManager.game:animalCrossingSpeech("Lead the way!", self.gender == "male", self.ID)
      self:say("Lead the way!")
    end
    self:follow() return
  end

  self:performActionBasedOnLabel(label)
end

---------------------------------------------------------------------------------------------
function CActor:followerOptionsFunction(i, label)
  if i == 1 then
    if self.actorType == "mercenary" then
      self.actorManager.game:animalCrossingSpeech("Good luck!", self.gender == "male", self.ID)
      self:say("Good luck.")
    else
      self.actorManager.game:animalCrossingSpeech("Oh. Okay. I'll stay here.", self.gender == "male", self.ID)
      self:say("Oh. Okay. I'll stay here.")
    end
    self:unFollow() return
  end

  self:performActionBasedOnLabel(label)
end


---------------------------------------------------------------------------------------------
function CActor:mercenaryOptionsFunction(i, label)
  if i == 1 then
    self:say("Goodbye, then.")
    self:unFollow() return
  end

  self:performActionBasedOnLabel(label)
end

---------------------------------------------------------------------------------------------
function CActor:constructOptionsFunction(i, label)
  self:performActionBasedOnLabel(label)
end

---------------------------------------------------------------------------------------------
function CActor:performActionBasedOnLabel(label)
  local inventory_panel = self.game.inventoryPanel

  if label == G_Globals.healWithMetalScrapsString then
    local scraps = inventory_panel:getObjectFromObjectType("ancient_scraps")
    local f = math.min(1, self.actorManager.game:getPlayerStats().currentAttributes.intellect / G_Globals.statSoftCap)
    local amount = math.ceil(math.lerp(G_Globals.scrapsNeededToRepairActiveConstruct, 1, f)) -- adjust amount needed by intellect

    inventory_panel:reduceInventoryItemWithID(scraps.ID, amount)
    self.actorManager:performActionWithActor("healSelf", self)
    self.game:openAlertBox("You now have {col1}" .. scraps.count .. "x ".. scraps.name .. "{white}", nil, nil, 500)
    return
  end

  if label == G_Globals.giveMajorHealPotionString then
    local potion_heal = inventory_panel:getObjectFromObjectType("potion_heal_major")
    inventory_panel:reduceInventoryItemWithID(potion_heal.ID)
    self.actorManager:performActionWithActor("majorHealSelf", self)
    self.game:openAlertBox("You now have {col1}" .. potion_heal.count .. "x ".. potion_heal.name .. "{white}", nil, nil, 500)
    return
  end

  if label == G_Globals.giveHealPotionString then
    local potion_heal = inventory_panel:getObjectFromObjectType("potion_heal")
    inventory_panel:reduceInventoryItemWithID(potion_heal.ID)
    self.actorManager:performActionWithActor("healSelf", self)
    self.game:openAlertBox("You now have {col1}" .. potion_heal.count .. "x ".. potion_heal.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.giveBandageString then
    local bandage = inventory_panel:getObjectFromObjectType("bandage")
    inventory_panel:reduceInventoryItemWithID(bandage.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isBleeding")
    self.game:openAlertBox("You now have {col1}" .. bandage.count .. "x ".. bandage.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.douseWithWaterString then
    local water = inventory_panel:getObjectFromObjectType("potion_water")
    inventory_panel:reduceInventoryItemWithID(water.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isAflame")
    self.game:openAlertBox("You now have {col1}" .. water.count .. "x ".. water.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.cureBlindnessWithPotionString then
    local potion = inventory_panel:getObjectFromObjectType("potion_cure_blindness")
    inventory_panel:reduceInventoryItemWithID(potion.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isBlind")
    self.game:openAlertBox("You now have {col1}" .. potion.count .. "x ".. potion.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.cureMadnessWithPotionString then
    local potion = inventory_panel:getObjectFromObjectType("potion_cure_madness")
    inventory_panel:reduceInventoryItemWithID(potion.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isMad")
    self.game:openAlertBox("You now have {col1}" .. potion.count .. "x ".. potion.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.cureStunWithPotionString then
    local potion = inventory_panel:getObjectFromObjectType("potion_cure_stun")
    inventory_panel:reduceInventoryItemWithID(potion.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isStunned")
    self.game:openAlertBox("You now have {col1}" .. potion.count .. "x ".. potion.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.cureTorporWithPotionString then
    local potion = inventory_panel:getObjectFromObjectType("potion_cure_torpor")
    inventory_panel:reduceInventoryItemWithID(potion.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isTorpid")
    self.game:openAlertBox("You now have {col1}" .. potion.count .. "x ".. potion.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.cureRotWithPotionString then
    local potion = inventory_panel:getObjectFromObjectType("potion_cure_rot")
    inventory_panel:reduceInventoryItemWithID(potion.ID)
    self.actorManager:performActionWithActor("cureAilment", self, "isRotting")
    self.game:openAlertBox("You now have {col1}" .. potion.count .. "x ".. potion.name .. "{white}", nil, nil, 500)
  end

  if label == G_Globals.cureAllWithPotionString then
    local potion = inventory_panel:getObjectFromObjectType("potion_cureall")
    inventory_panel:reduceInventoryItemWithID(potion.ID)
    self.actorManager:performActionWithActor("cureSelf", self)
    self.game:openAlertBox("You now have {col1}" .. potion.count .. "x ".. potion.name .. "{white}", nil, nil, 500)
  end
end
---------------------------------------------------------------------------------------------
function CActor:hireMercenary()
  local game          = self.game
--  local player_current_stats  = game:getPlayerStats()
  local old_val       = game:getMercenaryNameWithUID(self.uniqueName)

--  local price         = gGlobals.mercenaryCost--game.economy:getNonObjectActualPrice(gGlobals.mercenaryCost)

  if game:canAfford(1) then
    self.actorManager.game:tutorial("sellswords")
    self:setFollowPlayer(true)
    game:setMercenaryNameWithUID(self.uniqueName, self:getCapitalisedDisplayName())

    if old_val == nil then
      game:addText("You hire {col1}" .. self:getCapitalisedDisplayName() .. "{white} as a bodyguard.")
      self:say("Lead on!")
      G_playSFXRSound("buy_skill")
    else
      game:addText("You pay {col1}" .. self:getCapitalisedDisplayName() .. "{white} for more of their time.")
      self:say("Let us continue!")
      if not G_PlayerDeaf then
        G_playSound("coins", 1, 0.6)
      end
    end
  else
    game:openAlertBox("You do not have any Guineas with which to pay the mercenary.")
  end
end

---------------------------------------------------------------------------------------------
function CActor:unFollow()
  if self.isFollowingPlayer then
    if self.actorType == "mercenary" then
      self.game:addText(self:getCapitalisedDisplayName() .. " stops following you.")
      self.game:clearMercenaryNameWithUID(self.uniqueName)
    else
      self.game:addText(self:getCapitalisedDisplayName() .. " stops following you.")
    end
    G_playSFXRSound("spell_fails")
    self.faction = self.actorData.faction -- Revert to your base faction
    self:setFollowPlayer(false)
  end
end

---------------------------------------------------------------------------------------------
function CActor:follow()
  if not self.isFollowingPlayer then
    if self.actorType == "mercenary" then
      self.game:addText(self:getCapitalisedDisplayName() .. " follows you.")
      self.game:setMercenaryNameWithUID(self.uniqueName)
    else
      self.game:addText(self:getCapitalisedDisplayName() .. " follows you.")
    end

    self:setFollowPlayer(true)
  end
end
---------------------------------------------------------------------------------------------
function CActor:firstUpdate()
  self:updateIsVisibleAndLit()
  self:updateStatusEffects(0) -- Only draws effects on those who are visible and lit
--  if not self.isPlayer then
--    local _ = self:chooseEnemyTargetAndReturnIfVisible()
--  end
end


---------------------------------------------------------------------------------------------
function CActor:getDisplayName()
  local player = self.actorManager.player

  if player then
    if (player.isBlind or self.isInvisible) and not player:isLifeSightActive() then
      if self.actorType == "villager" then
        return "Someone"
      else
        return "Something"
      end
    end

    if player.isMad then
      return G_Globals.stupidCreatureNames[1 + (self.ID * 7) % #G_Globals.stupidCreatureNames]
    end
  end

  if self.displayName == "Roche" and not self.actorManager.game.speechArea.properties["saidRoche"] then
    return "hermit"
  end

  return self.displayName
end
---------------------------------------------------------------------------------------------

function CActor:getDisplayRoleName()
  if self.uniqueName == nil then return end
  local player = self.actorManager.player
  local game = self.game

  if player then
    if (player.isBlind or self.isInvisible) and not player:isLifeSightActive() then
      return nil
    end

    if player.isMad then
      return nil
    end
  end

  local role = string.match(self.uniqueName, "[^%d]+") -- strip the digits

  local name = self.uniqueName
  if name == "Nevin" then name = "Shell" end
  if name == "Roche" then name = "Hermit" end

  -- We've not spoken to this villager before
  if game.currentWorldData.isTown and self.game.speechArea:haveNotSpokenToThisCharacter(game.currentWorldName, name) and (role == "villager" or role == "priest") then
    return("\nNEW!")
  end

  if self.actorType == "villager" and #role > 0 then
    local str = CEconomy.static.shopToTitle[role]
    if str then return  "\n(" .. str:lower() .. ")" end
  end

  local str = G_Globals.actorTypeToRole[self.actorType]
  if str == nil or #str == 0 then return end

  if self.uniqueName == "archon1" then str = "archon" end
  return "\n(" .. str:lower() .. ")"
end


---------------------------------------------------------------------------------------------
function CActor:getCapitalisedDisplayName()
  local player = self.actorManager.player
  if player then
    if (player.isBlind or self.isInvisible) and player:getPowerTimeLeft("lifeSight") <= 0 then
      if self.actorType == "villager" then
        return "Someone"
      else
        return "Something"
      end    end

    if player.isMad then
      return tools.firstToUpper(G_Globals.stupidCreatureNames[1 + (self.ID * 7) % #G_Globals.stupidCreatureNames])
    end
  end

  if self.capitalisedDisplayName == "Roche" and not self.actorManager.game.speechArea.properties["saidRoche"] then
    return "Hermit"
  end

  return self.capitalisedDisplayName
end

---------------------------------------------------------------------------------------------
function CActor:equipItems()
  local weapon = self.actorData.meleeWeapon
--  if weapon == nil and arrayContains(self.actorData.meleeActions, "meleeWeapon") then
--    weapon = "fists"
--  end

  if weapon ~= nil then
    local id = self:addObjectToInventory(weapon)
    assert(id, "ID for weapon is nil: " .. weapon)
    self:equip(id)
  end

  if self.actorData.rangedWeapon ~= nil then
    local id = self:addObjectToInventory(self.actorData.rangedWeapon)
    self:equip(id)
  end

  if self.actorData.shield ~= nil then
    local id = self:addObjectToInventory(self.actorData.shield)
    self:equip(id)
  end
end

---------------------------------------------------------------------------------------------
function CActor:setAnimationSpeed(s)
  self.delayBetweenFrames = s or 10
  G_PreRandomFunctionName = "setAnimationSpeed"
  self.animDelay = tools.random(self.delayBetweenFrames)
end

---------------------------------------------------------------------------------------------
function CActor:getIsOnVisibleAndLitTile()
  return self.isOnVisibleTile and self.isLit
end

---------------------------------------------------------------------------------------------
function CActor:setTimeSinceDetectedTarget(t)
  self.timeSinceDetectedTarget = t
end

---------------------------------------------------------------------------------------------
function CActor:isNextToLight()
  local x, y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  if x and y then
    for _, dir_xy in ipairs(tools.aroundNESW) do
      local x2 = x + dir_xy[1]
      local y2 = y + dir_xy[2]
      if self.map:isPositionInMapXYZeroIndexed(x2, y2) then
        local c = self.map:getCellXYZeroIndexed(x2, y2)
        local cell_data = CCellData.cellTypeArray[c.typeIndex]
        local rad = cell_data.lightRadius
        if cell_data.root == "lava" then
          return true
        elseif rad > 0 then
          return true
        end
      end
    end
  end
  return false
end

---------------------------------------------------------------------------------------------
function CActor:setTarget(t)
  if t == nil then self:clearTarget(); return end
  self:setTimeSinceDetectedTarget(0)
  self.target = t
end
---------------------------------------------------------------------------------------------
function CActor:getIsVisibleToPlayer()
  if self.isInvisible then return false end
  if self.isAmberite and not self.actorManager.player.isMad then return false end

  local v = self.position - self.actorManager.player.position
  local d = v:magnitude()
  d = math.floor(d)
  local vis_mod = self:getVisibilityModifier()
  local vd = math.max(1, self.game:getPlayerViewDistance() + vis_mod)
  return self.fade > 0 and d <= vd -- self:getIsOnVisibleAndLitTile() and d <= vd
end
---------------------------------------------------------------------------------------------
function CActor:getIsOnScreen()
  local posx, posy = self.map:convertWorldXYToCameraRelativeMapXY(self.drawPosition.x  + self.drawOffset.x,  self.drawPosition.y + self.drawOffset.y) -- For drawing the character

  posx = math.abs(posx)
  posy = math.abs(posy)

  local w = G_Globals.halfTileScreenWidth

  local game = self.actorManager.game

  if not (game:isMainUIOpen()) then
    w = G_Globals.noUIHalfTileScreenWidth
  end

  local hx = w - 2 -- Reduce just a little to be fairer
  local hy = math.floor(G_Globals.tilesWide / 2) - 2

  return posx <= hx and posy <= hy
end

---------------------------------------------------------------------------------------------
function CActor:getPosition()
  return self.position
end

---------------------------------------------------------------------------------------------
function CActor:getDrawPosition()
  return self.drawPosition
end
---------------------------------------------------------------------------------------------
function CActor:cleanUpTargets()
  -- Update this critical variable
  if self.actorManager.player ~= nil then
    self.distanceToPlayer = self:getDistanceToActor(self.actorManager.player)
  end

  if self.target == nil then return end
  if self.isDead or self.isCorpse then self:clearTarget() return end

  local clear = false

  if self.target.isDead or self.target.isCorpse and self.target.isAway or self.target.inBounds == false then clear = true end

  -- Clear the Player targets if necessary
  if self.isPlayer then
    if not self:isThingTargetableByPlayer(self.target) then
      clear = true
    end

--    local pr = math.max(1, self:getFinalPlayerRange())
--    if self.targetDistance > pr then
--      clear = true
--    end
  else
    -- Clear the Non-Player targets if necessary
    local r = self:getDetectableRangeOfOther(self.target)
    if self.targetDistance > r then clear = true end
  end

  if clear then
    self:clearTarget()
    if self.isPlayer then self.game.lockedTarget = nil end
  end
end
---------------------------------------------------------------------------------------------
function CActor:getDetectableRangeOfOther(other)
  local vd  = other:getVisibilityModifier()
  return math.max(self:getSightDistance() + vd, self.smellDistance) -- This thing doesn't have a ranged weapon, so use sight instead
end

---------------------------------------------------------------------------------------------
function CActor:blockNavigationAtMapXYIfNeeded(x, y)
  if G_CreaturesBlockNav
  and self.isTileBlocker
  and (self:isNextToTarget() or self.isBusy or self.faction ~= "player")
  and (self.faction ~= "player") then
--    print("Blocking: " .. self .. " : " .. x .. ", " .. y)
    self.map:blockNavigationAtMapXYZeroIndexed(x, y)
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:clearNavigationCostAtMapXY(x, y)
--  print("Clearing: " .. self.ID .. " : " .. x .. ", " .. y)
  self.map:clearNavigationCostAtXYZeroIndexed(x, y)
end

---------------------------------------------------------------------------------------------
function CActor:updateMovement()
  if G_EnableInstrumentation then
    self.updateStatusEffects = prof.instrumentFunc("CActor.updateMovement")
  end

  -- local CVector = CVector
  -- local old_pos =  CVector(self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y))
  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  local old_x = map_x
  local old_y = map_y

  if not self.map:isPositionInMapXYZeroIndexed(map_x, map_y) then return end

  -- Change to a new navigation type if needed
  self:checkForMovementStyleChangeAndUpdateNavigatorIfNeeded()

  -- Check if in bounds according to the current camera position

  if self.velocity.x ~= 0 or self.velocity.y ~= 0 then
    self:moveWithVelocity() -- Also alters position in chunk
    map_x, map_y = self.positionInChunk.x, self.positionInChunk.y -- The new position

    if self.isTileBlocker then
      self:clearNavigationCostAtMapXY(old_x, old_y)
      self:blockNavigationAtMapXYIfNeeded(map_x, map_y)
      self:setBlockWorldPosition(self.position)
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:showLocationDamageEffects()
  local root = self.game.map:getRootAtWorldXYZeroIndexed(self.position.x, self.position.y)
  local status_change_data = CCellData.rootToStatusAlteration[root]

  if status_change_data then
    local text = status_change_data.changeText
    if text then
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, text, colourList[WHITE]) --, 20)
      G_playSFXRSound("rot")
      G_startScreenShakeTimeAndPower(0.5, 5)
    end
  end

  if self:getIsInAmber() then
    self.game:tutorial("amber")
    self.game:madnessEffect()
  end

  if not self.game:isWorldOutside() then
    if self:isLocationHot() or self:isLocationSuperHot()  then
      self.game:heatEffect()
    end
  end
end

---------------------------------------------------------------------------------------------
-- Something has forced you to become an ally to another character
function CActor:forceToAlly(actor)
  self.charmedByID  = actor.ID
  if self.faction ~= actor.faction then
    self.faction      = actor.faction

    self.game.tileScreenManager:killLinksWithActor(self) -- No links will be valid if the creature has changed faction!
    self.actorManager:removeThreats(self)
    self.magicShieldType = nil
  end
end

---------------------------------------------------------------------------------------------
function CActor:setHomeXY(x, y)
  self.homePosition = CVector(x, y) -- Clone creates a NEW vector, because .homePosition doesn't necessarily exist
end
---------------------------------------------------------------------------------------------
function CActor:teleportHome()
  self.actorManager:removeCreaturesFromCreaturesAtXY(self, self.position.x, self.position.y)
  self.position.x = self.homePosition.x
  self.position.y = self.homePosition.y
  self.actorManager:addCreatureToCreaturesAtXY(self, self.position.x, self.position.y)
end

---------------------------------------------------------------------------------------------
function CActor:isFriend(other)
  return not self:isEnemyOrNeutral(other)
end
---------------------------------------------------------------------------------------------
function CActor:isEnemy(other)
  if other.isInvulnerable then return false end
  if other.isBeingBoarded then return false end
  if self.ID == other.ID then return false end
  if self.puppetTime > 0 then return true end
  if other.faction == "all" then return true end
  if self.faction == "all" then return true end

  if not other:isKillable() then return false end
  if self.charmedByID ~= nil and other.ID == self.charmedByID then return false end

  if self.isPlayer and self.game.safetyModeOn == false then return true end

  --
  if self:isOtherActorAThreat(other) then return true end -- Is the other actor a threat?

  -- If the thing I'm looking at is threatened by me, return true!
  -- We add the faction check to ensure that a beetle looking at hedgehog does NOT regard it as a threat...
  -- ...but a villager being targeted by you will.
  if self.faction ~= "enemy" and other:isOtherActorAThreat(self) then  -- Does the other actor think YOU are a threat?
    return true
  end

  if self.faction == "none" or other.faction == "none" then return false end
  if other.charmedByID ~= nil then
    local other_charmer = self.actorManager:getActorWithID(other.charmedByID)
    if other_charmer and self:isOtherActorAThreat(other_charmer) then
      return true
    end
  end

  if self.charmedByID ~= nil then
    local my_charmer = self.actorManager:getActorWithID(self.charmedByID)
    if my_charmer and other:isOtherActorAThreat(my_charmer) then
      return true
    end
  end
  return false
end

---------------------------------------------------------------------------------------------
function CActor:isEnemyOrNeutral(other)
  if other.isInvulnerable then return false end
  if other.isBeingBoarded then return false end
  if self.ID == other.ID then return false end
  if self.puppetTime > 0 then return true end
  if not other:isKillable() then return false end
  if self.charmedByID ~= nil and other.ID == self.charmedByID then return false end
  if other.faction ~= self.faction then return true end
  if other.faction == "all" then return true end
  if self.faction == "all" then return true end

  if self.isPlayer and self.game.safetyModeOn == false then return true end

  if self:isOtherActorAThreat(other) then return true end
  if other:isOtherActorAThreat(self) then return true end
  if other.charmedByID ~= nil then
    local other_charmer = self.actorManager:getActorWithID(other.charmedByID)
    if other_charmer and self:isOtherActorAThreat(other_charmer) then return true end
  end

  if self.charmedByID ~= nil then
    local my_charmer = self.actorManager:getActorWithID(self.charmedByID)
    if my_charmer and other:isOtherActorAThreat(my_charmer) then return true end
  end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:isNeutral(other)
  if self.ID == other.ID then return false end
  if self.puppetTime > 0 then return true end
  if not other:isKillable() then return false end
  if self.charmedByID ~= nil and other.ID == self.charmedByID then return false end
  if other.faction == "none" then return true end
  if other.faction == "all" then return false end
  if self.isPlayer and self.game.safetyModeOn == false then return true end
  if self:isOtherActorAThreat(other) then return true end
  if other:isOtherActorAThreat(self) then return true end
  if other.charmedByID ~= nil then
    local other_charmer = self.actorManager:getActorWithID(other.charmedByID)
    if other_charmer and self:isOtherActorAThreat(other_charmer) then return true end
  end

  if self.charmedByID ~= nil then
    local my_charmer = self.actorManager:getActorWithID(self.charmedByID)
    if my_charmer and other:isOtherActorAThreat(my_charmer) then return true end
  end
  return false
end

---------------------------------------------------------------------------------------------
function CActor:isCharmedBy(other)
  return self.charmedByID ~= nil and self.charmedByID == other.ID --self.faction ~= self.actorData.faction and self.faction == other.faction
end
---------------------------------------------------------------------------------------------
function CActor:isOtherActorAThreat(other)
  -- Traders remember that they were hit by the player
  if self.uniqueName and other.isPlayer then
    if self.game.zoomOutUniqueNameHatesPlayerDictionary[self.uniqueName] then
      return true
    end
  end

  if other.isPlayer and self.grievance > G_Globals.fineConsideredCapitalCrime then
    return true
  end

  if other.isPlayer and self.actorType == "guard" and self:getFine() > 0 then
    return true
  end

  if other.isPrisoner then return false end

  if self:isCharmedBy(other) then return false end

  if self.isMad and not self.isPlayer then
    return true
  end

  if self.threatDictionary[other.ID] then
    return true
  end

  if self.faction == other.faction then -- Don't normally make monsters or player factions in-fight
    return false
  elseif self.faction == "none" then -- If you are wildlife...
    if other.faction == "enemy" then -- ...and if this is a monster, then it's a threat!
      return true
    elseif other.isPlayer then  -- ...and then ONLY if this is a player then it's a threat!
      return true
    end
  end

  if self.faction == "enemy" and other.faction == "none" then return false end

--  if self.faction == "none" then return false end -- This stops beetles attacking
  if other.faction == "none" then return false end

  if self.faction == "none" then return false end -- Just be peaceful unless something above caused you not to be!

  return true
end
---------------------------------------------------------------------------------------------
function CActor:didAvoidTrap()
  local finesse = self.actorData.dodge * G_Globals.statSoftCap

  if self.isPlayer then
    finesse = self.game:getPlayerCurrentAttributes().finesse
  end

  finesse = finesse / G_Globals.statSoftCap -- Get this as a value from 0->1
  finesse = finesse * G_Globals.maxTrapDodgeChanceFraction -- <- make this a maximum of 50 % dodge rate

  G_PreRandomFunctionName = "didAvoidTrap for ID: " .. self.ID
  local r = tools.random()
  return r <= finesse
end

---------------------------------------------------------------------------------------------
function CActor:isLivestock()
  return self.villageSim and self.villageSim:isLivestock(CActions.game.currentWorldName, self.uniqueName) 
end
---------------------------------------------------------------------------------------------
function CActor:giveLivestockFleeResponse()
  if self.actorData.fleeStrings and #self.actorData.fleeStrings > 0 then
    self:say(tools.getRandomMemberUsingNormalRandom(self.actorData.fleeStrings), nil, colourList[RED])
  else
    self.actorManager.game:addText("(No response)")
  end
end


---------------------------------------------------------------------------------------------
function CActor:addThreat(threat, is_violent)
  if not threat then return end
  if not is_violent and self.isFollowingPlayer then return end
  if not is_violent and self.villageSim and self.villageSim:isLivestock(CActions.game.currentWorldName, self.uniqueName) then return end -- Livestock does not care about non-violent crime

  if threat.health  >= G_Globals.maxKillableHealth then return end
  if self.health    >= G_Globals.maxKillableHealth then return end -- DO NOT ADD THREATS TO TURRETS! As we don't want things to attack them, they must not count as Enemies... which means for some things they count as friends.
  if threat         == nil                        then return end
  if self.ID        == threat.ID                  then return end
  if self.threatDictionary[threat.ID]             then return end -- Already a threat

--  print("Actor #" .. self.ID .. " (" .. self.actorType .. ") ".. debug.getinfo(1).name .. " called by " .. debug.getinfo(2).name)

--  if self.faction == threat.faction and not self.isMad and not threat.isMad then
--    print("Allied actor: " .. self.ID .. " (" .. self.actorType .. ") now hates " .. threat.ID .. " (" .. threat.actorType .. ") for some reason.")
--  end

--  if self.isPlayer then return end
  self.threatDictionary[threat.ID] = true

  if self.faction == "player" and threat.isPlayer then
    if is_violent then
      if self.isFollowingPlayer then
        self:unFollow()
        self.game:addRisingTextToActorWithID(self.ID, "[Angered!]", colourList[RED], 16, nil, nil, nil, nil)
      end

      if self:isCharmedBy(threat) then
        self.charmedByID = nil
      end
    end

    if self:getDisplayName() ~= self.uniqueName then
      self:addText("{col1}" .. self:getCapitalisedDisplayName() .. " now sees you as a threat.")
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:clearThreat(other)
  self.threatDictionary[other.ID] = nil
end

function CActor:clearAllThreats()
  self.threatDictionary = {}
end


---------------------------------------------------------------------------------------------
function CActor:clearVillagerThreats()
  for _, v in ipairs(self.actorManager.actorArray) do -- Clear ALL villager threats
    if v.villageName then
      self:clearThreat(v)
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:addThreatToAllAlliesInLineOfSight(other, is_violent)
  if other == nil then return end
--  print("Actor #" .. self.ID .. " (" .. self.actorType .. ") ".. debug.getinfo(1).name .. " called by " .. debug.getinfo(2).name)

  local all_new_threatened = {}
  local all_seeing = self:getAllAlliesInLOSOfOther(other)
  for _, v in ipairs(all_seeing) do

    -- If a guard literally sees you doing something threatening, instantly translate that into a Fine
    if v.actorType == "guard" and self.grievance > 0 then
      self:reportCrimeToGuardAndClearGrievance(v)
    end

    if not v.threatDictionary[other.ID] then
      v:addThreat(other, is_violent)
      all_new_threatened[#all_new_threatened+1] = v
    end
  end
  return all_new_threatened
end

------------------------------------------------------------------------------------
function CActor:shareThreatsWithAllFriendsInRange(r)
  -- Don't allow livestock to share threat info from screaming
  if not self.villageSim or self.villageSim:isLivestock(CActions.game.currentWorldName, self.uniqueName) then return end

  local actor_manager = self.actorManager
  local get_actor     = actor_manager.getActorWithID
  local list          = self:getAllAlliesInRange(r)

  for _, friend in ipairs(list) do
    if friend:getFine() > 0 then
      LogInfo("DEAL WITH THIS")
      LogInfo("ActorID " .. friend.ID .. " has fined ActorID " .. self.ID .. " but somehow is still a friend. This should never happen!")
    end

    if friend.actorType ~= "guard" or friend:getFine() >= G_Globals.fineConsideredCapitalCrime then
      for k, _ in pairs(self.threatDictionary) do
        if friend.sleepTime == 0 then
          friend:addThreat(get_actor(actor_manager, k))
--          friend.threatDictionary[k] = true
          if not friend.actorData.isBoss then
            friend:addAlertString()
          end
        end
      end
    end
  end
end
------------------------------------------------------------------------------------
---@param text string
---@param alternate_verb string | nil
---@param col table | nil
---@param offset integer | nil
function CActor:say(text, alternate_verb, col, offset)
  if col == nil then col = colourList[WHITE] end
  offset = offset or 20

  if not self.isPlayer and self.actorManager.player.isDeaf then
    text = "..."
  end

  local verb = alternate_verb or "says"
  local t = text
  if type(t) == "table" then
    G_PreRandomFunctionName = "say: choose thing to say for ID: " .. self.ID
    t = tools.getRandomArrayEntryUsingToolRandom(t)
  end

  t = '"' .. t .. '"'

  self.game:addRisingTextToActorWithID(self.ID, t, col, offset)
  if not self.isPlayer then
    self.game:addText('{col1}' .. self:getCapitalisedDisplayName() .. " {white}" .. verb .. ", {col2}" .. t)
  end
end

------------------------------------------------------------------------------------
---@param text string
function CActor:sayWithoutQuotes(text)
  if not self.isPlayer and self.actorManager.player.isDeaf then
    text = "..."
  end

--  local verb = alternate_verb or "says"
  local t = text
  if type(t) == "table" then
    G_PreRandomFunctionName = "say: choose thing to say for ID: " .. self.ID
    t = tools.getRandomArrayEntryUsingToolRandom(t)
  end

  self.game:addRisingTextToActorWithID(self.ID, t, {1,1,1,1}, 20)
end

------------------------------------------------------------------------------------
function CActor:addFleeString()
  if self.actorData.fleeStrings ~= nil and self.shoutTimer == 0 then
    G_PreRandomFunctionName = "addFleeString for ID: " .. self.ID
    self.shoutTimer = tools.random(G_Globals.ticksBetweenShouts) + G_Globals.ticksBetweenShouts
    G_PreRandomFunctionName = "addFleeString: getRandomMember for ID: " .. self.ID
    if G_PlayerDeaf then return end
    self:say(tools.getRandomArrayEntryUsingToolRandom(self.actorData.fleeStrings), nil, colourList[YELLOW])
  end
end

------------------------------------------------------------------------------------
function CActor:addFirstAttackedString()
  if self.actorData.firstAttackedStrings ~= nil --[[and self.shoutTimer == 0]] then -- Should be the first thing yelled!
    G_PreRandomFunctionName = "addFirstAttackedString"
    self.shoutTimer = tools.random(G_Globals.ticksBetweenShouts) + G_Globals.ticksBetweenShouts
    if G_PlayerDeaf then return end
    G_PreRandomFunctionName = "addFirstAttackedString: getRandomMember for ID: " .. self.ID
    self:say(tools.getRandomArrayEntryUsingToolRandom(self.actorData.firstAttackedStrings), nil, colourList[WHITE], 0)
  end
end

------------------------------------------------------------------------------------
function CActor:addAlertString()
  if self.actorData.alertStrings ~= nil and self.shoutTimer == 0 then
    G_PreRandomFunctionName = "addAlertString"
    self.shoutTimer = tools.random(G_Globals.ticksBetweenShouts) + G_Globals.ticksBetweenShouts
    G_PreRandomFunctionName = "addAlertString: getRandomMember for ID: " .. self.ID
    if G_PlayerDeaf then return end
    self:say(tools.getRandomArrayEntryUsingToolRandom(self.actorData.alertStrings), nil, {1,1,1,1})
  end
end

------------------------------------------------------------------------------------
function CActor:getAllAlliesInLOSOfOther(other, include_self) -- Check which actors ANOTHER actor can see
  if other == nil then other = self end
  local vis_mod = other:getVisibilityModifier()

  local list = {}

  local array = other.subChunkNeighbours or {} -- Find nearby allies

  for _, v in ipairs(array) do
    if v.health and v.health < G_Globals.maxKillableHealth then
        if v.isCreature and (v.ID ~= self.ID or include_self) and not v.isAway and not v.isDead and not v.isCorpse and self:isAlly(v) then -- Uses isAlly as 'not IsEnemy' fails for Turrets!
        local d = (other.position - v.position):magnitude()
        if d < v:getSightDistance() + vis_mod then
          local m_pos_x, m_pos_y = other.position.x, other.position.y
          local p_pos_x, p_pos_y = v.position.x, v.position.y

          if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
            table.insert(list, v)
          end
        end
      end
    end
  end
  return list
end

------------------------------------------------------------------------------------
function CActor:getAllNonEnemiesInLOSOfOther(other, include_self) -- Check which actors ANOTHER actor can see
  if other == nil then other = self end
  local vis_mod = other:getVisibilityModifier()

  local list = {}

  local array = other.subChunkNeighbours or {} -- Finding which creatures can see others

  for _, v in ipairs(array) do
    if v.isCreature and (v.ID ~= self.ID or include_self) and not v.isAway and not v.isDead and not v.isCorpse and not self:isEnemyOrNeutral(v) then
      local d = (other.position - v.position):magnitude()
      if d < v:getSightDistance() + vis_mod then
        local m_pos_x, m_pos_y = other.position.x, other.position.y
        local p_pos_x, p_pos_y = v.position.x, v.position.y

        if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
          table.insert(list, v)
        end
      end
    end
  end
  return list
end


------------------------------------------------------------------------------------
function CActor:getAllEnemiesInSpecifiedRange(range) -- Check which actors ANOTHER actor can see
  assert(range, "This function requires a range value")
  local list = {}

  local array = self.subChunkNeighbours or {} -- Mostly used for things adding tethers

  for _, v in ipairs(array) do
    if v.isCreature and v.ID ~= self.ID and not v.isAway and not v.isDead and not v.isCorpse and self:isEnemy(v) then
      local d = (self.position - v.position):magnitude()
      if d <= range then
        table.insert(list, v)
      end
    end
  end
  return list
end


------------------------------------------------------------------------------------
function CActor:getAllEnemies()
  local list = {}
  for _, v in ipairs(self.actorManager.actorArray) do -- Get ALL enemies, regardless of distance. Used when leaving a region to change resets of the level/ship etc.
    if v.isCreature and v.ID ~= self.ID and not v.isAway and not v.isDead and not v.isCorpse and self:isEnemy(v) then
      table.insert(list, v)
    end
  end
  return list
end

------------------------------------------------------------------------------------
-- Different from 'get all enemies' in that this is less dependent on who knows you're around
-- It basically makes sure the list consists of 'things that are alive and a potential threat'
function CActor:getAllAggressors()
  local list = {}
  for _, v in ipairs(self.actorManager.actorArray) do -- Check for ALL enemies (when camping, or having killed one so we can report Area Clear)
    if v.isCreature
    and v.inBounds
    and v.ID ~= self.ID
    and not v.isDead
    and not v.isCorpse
    and v.puppetTime == 0
    and v:isKillable()
    and v.faction ~= self.faction
    and (v.faction ~= "none" or v.actorData.meleeActions) then
      if (v.charmedByID == nil or self.ID ~= v.charmedByID) or (self.charmedByID == nil or self.ID ~= v.charmedByID) then
        table.insert(list, v)
      end
    end
  end
  return list
end

------------------------------------------------------------------------------------
function CActor:getAllEnemiesInLOSAndSpecifiedRange(range) -- Check which actors ANOTHER actor can see
  local list = {}

  local array = self.subChunkNeighbours or {} -- Used to stun and curse

  for _, v in ipairs(array) do
    if v.isCreature and v.ID ~= self.ID and not v.isAway and not v.isDead and not v.isCorpse and self:isEnemy(v) then
      local vis_mod = v:getVisibilityModifier()
      local d = (self.position - v.position):magnitude()
      if d <= range and d < self:getSightDistance() + vis_mod then
        local m_pos_x, m_pos_y = self.position.x, self.position.y
        local p_pos_x, p_pos_y = v.position.x, v.position.y

        if self.map:getLOSBetweenWorldXY(m_pos_x, m_pos_y, p_pos_x, p_pos_y)  then
          table.insert(list, v)
        end
      end
    end
  end
  return list
end

------------------------------------------------------------------------------------
function CActor:getAllHumanVillagersInLineOfSightOfOther(other)
  local friends = self:getAllAlliesInLOSOfOther(other) -- Who saw what you did?
  if not friends or #friends == 0 then return nil end

  -- remove all non-villagers and livestock as they cannot report
  return self:removeAllLivestockFromList(friends)
end
------------------------------------------------------------------------------------
function CActor:removeAllLivestockFromList(friends)
  for i = #friends, 1, -1 do
    local friend = friends[i]
    if not friend.villageSim or friend.villageSim:isLivestock(CActions.game.currentWorldName, friend.uniqueName) then
      table.remove(friends, i)
    end
  end
  return friends
end

------------------------------------------------------------------------------------
function CActor:getAllAlliesInRange(r)
  local list = {}

  local array = self.subChunkNeighbours or {} -- Used to share threats, and for Betrayal

  for _, v in ipairs(array) do
    if v.isCreature and v.ID ~= self.ID and not v.isAway and not v.isDead and not v.isCorpse and not self:isEnemy(v) then
      local d = (self.position - v.position):magnitude()
      if d <= r then
        table.insert(list, v)
      end
    end
  end
  return list
end

---------------------------------------------------------------------------------------------
function CActor:doesVillageHateYou()
  if self.villageSim ~= nil then
    if self.villageSim:getFactionStanding(self.villageName) <= 0 then
      return true
    end
  end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:fixedUpdateThreatCleanup()
  for id, _ in pairs(self.threatDictionary) do
    local threat = self.actorManager:getActorWithID(id)
    if not threat or not self:isKillableEnemy(threat) then
      self.threatDictionary[id] = nil
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:threatExistsInDictionary()
  local next = next -- Bind the function 'next' to a local variable for efficiency
  if next(self.threatDictionary) ~= nil then
    return true
  end

  return false
end
---------------------------------------------------------------------------------------------
function CActor:getRangedAngleVariance() -- What variation from the arc is expected
  if self.isPlayer then
    local player_current_stats = self.game:getPlayerCurrentAttributes()
    return self.actorData.rangedAngleVariance * (1 - math.clamp(player_current_stats.perception / G_Globals.statSoftCap, 0, 1))
  end

  return self.actorData.rangedAngleVariance
end

---------------------------------------------------------------------------------------------
local fades = {BLACK, DARK_GREY, GREY, LIGHT_GREY, WHITE}
function CActor:updateVisuals()
  if self.isPlayer and self.game:getPlayerStats().isSneaking then -- and self.map:getIsLitWorldXY(self.position.x, self.position.y) == false then
    self.col = GREY
  else
    local col = fades[1 + math.floor(self.fade * 4)]
    self.col = col --self.actorData.col or WHITE--col
  end

  if self.fallingTime > 0 then
    self.fallingTime = self.fallingTime + G_Globals.fallingSpeed
    if self.fallingTime >= G_Globals.maxFallingTime then
      self.fallingTime = G_Globals.maxFallingTime
      self.isDead = true
      self:killAllAttachedParticles() -- Remove flames etc. if the thing fell out of sight
      return
    end
  end

  self.drawOffset = self.drawOffset * 0.8
  if self.isCorpse ~= true or self.warp then
    self:updateRecoil()
    self:updateDodge()
    self:updateDrawPosition()
  end

  if self.corpseDelay > 0 and self.warp == false then
    self.corpseDelay = self.corpseDelay - 1
    if self.corpseDelay == 0 then
      self:setVisualsToCorpse(self.actorData.deathSound)
    end
  elseif self.isCorpse and not self.isShowingCorpse then
    self:setVisualsToCorpse(self.actorData.deathSound)
  end

  self:updateHeightOffset()
  self:updateAnimationFrame()
end
--------------------------------------------------------------------------------------------
function CActor:canBecomeRotling()
  return self.fallingTime == 0 and self.actorData.corpse
end
--------------------------------------------------------------------------------------------
function CActor:canBeMoved()
  return self.actorData.moveSpeed > 0
end
--------------------------------------------------------------------------------------------
function CActor:setRecoilTime(amount)
  self.recoilTime = amount
  self.maxRecoilTime = amount
end
--------------------------------------------------------------------------------------------
function CActor:updateRecoil()
  if self.recoilTime <= 0 then return end
  if self.fallingTime > 0 then self.recoilTime = 0 return end

  self.recoilTime = self.recoilTime - 1
  local size = G_Globals.meleeRecoilShudderSize
  local half = size / 2
  local frac = self.recoilTime /  self.maxRecoilTime

  if self.recoilTime > 0 then
    local x = (math.random() * size - half) * frac
    local y = (math.random() * size - half) * frac * 0.5 -- Vertical wiggle looks a bit rubbish
    self:setDrawOffsetXY(x, y)
  end
end

--------------------------------------------------------------------------------------------
function CActor:updateOverworldAttack(tick)
  if not self:isConscious() then return end
  if self.groupAttackingMe then
    local base = G_Globals.traderAttackedDeathPerTick * tick
    local half = base * 0.5
    local hit1 = half + tools.random() * G_Globals.traderAttackedDeathPerTick * tick
    local hit2 = half + tools.random() * G_Globals.traderAttackedDeathPerTick * tick
    local hit = (hit1 + hit2) / 2
    local percentage = hit / self.maxHealth
    self:reduceHealthAndDieIfAppropriate(hit)
    self.game:addRisingTextToActorWithID(self.ID, "Help!", colourList[RED], nil, nil, nil, "trader_attacked")

    self.groupAttackingTime = self.groupAttackingTime - tick
    if self.groupAttackingTime < 0 then
      self.groupAttackingTime = 0
      if self:getIsVisibleToPlayer() then
        self.game:addRisingTextToActorWithID(self.ID, "Defeated enemies!", colourList[WHITE])--, 20)
        self.game:addText("The " .. self:getDisplayName() .. " defeats the " .. self.actorManager:getMonsterGroupWithName(self.groupAttackingMe).name)
      end
      self.groupAttackingMe = nil
    end
  end
end
--------------------------------------------------------------------------------------------
function CActor:setDodgeTime(amount)
  self.dodgeTime = amount
  self.maxDodgeTime = amount
end
--------------------------------------------------------------------------------------------
function CActor:updateDodge()
  if self.dodgeTime <= 0 then return end
  self.dodgeTime = self.dodgeTime - 1
end

--------------------------------------------------------------------------------------------
function CActor:updateHeightOffset()
  if (self.moveFraction ~= 1 or not self.velocity:isZero()) and self.actorData.isFlying ~= true and self.actorData.bobs then -- Flying things do not bounce!

    local is_sailing = self.isSailing and self.game:isWorldOutside()

    if not is_sailing and self.isWalking and self.fallingTime == 0 then
      self.heightOffset = math.sin(math.rad(-180 * self.moveFraction)) * 0.2
      self.animFrame = 1 -- Reset to main frame when walking
    end
  end
end

--------------------------------------------------------------------------------------------
function CActor:getCameraFocusPosition()
  return self.oldPosition:lerp(self.position, self.moveFraction)
end

---------------------------------------------------------------------------------------------
function CActor:getNavigatorIfApplicable()
  if self.actorData.canPassThroughWalls then
    return self.map:createNavigator(self.map.navMapGhost)
  elseif self.isFlying then
    return self.map:createNavigator(self.map.navMapFly)
  elseif (self.isWalking and self.isSwimming) then
    return self.map:createNavigator(self.map.navMapWalkOrSwim)
  elseif self.isWalking then
    return self.map:createNavigator(self.map.navMapWalkOnly)
  elseif self.isSwimming then
    return self.map:createNavigator(self.map.navMapSwimOnly)
  end
  return nil
end

---------------------------------------------------------------------------------------------
function CActor:checkForMovementStyleChangeAndUpdateNavigatorIfNeeded()
  if (self.oldIsFlying ~= self.isFlying) or (self.oldIsWalking ~= self.isWalking) or (self.oldIsSwimming ~= self.isSwimming) then
    self.oldIsFlying          = self.isFlying
    self.oldIsWalking         = self.isWalking
    self.oldIsSwimming        = self.isSwimming
    self.navigator = self:getNavigatorIfApplicable()
  end
end

---------------------------------------------------------------------------------------------
function CActor:findAwakeningAndDisturbingSource()
  local wakes = false
  local moves = false

  -- NOTE: WALKING does not create a commotion
  local commotion = self:getNearestCommotionEventWithinHearing()
  if commotion then
    G_PreRandomFunctionName = "ActorManager:fixedUpdate chance of waking from commotion"

    if not self.doNotAwaken
    or (commotion.size > 1 and self.target and self.target.isPlayer) then -- Only awaken 'doNotAwaken' creatures with commotions of radius > 1 and a player target
      local r = tools.random()
      if self.doNotAwaken or r < G_Globals.chanceOfWakingFromCommotion then -- Make doNotAwaken creatures wake up VERY deterministically
        wakes = true
      else
        moves = true
      end
    end
  end

  return wakes, moves
end
---------------------------------------------------------------------------------------------
function CActor:reduceHealthAndDieIfAppropriate(r, causal_actor, ignore_poise, do_not_kill, no_energy_gain)
  local limit = self.maxHealth * G_Globals.lowHealthAlarmFraction
  if self.isPlayer and self.health >= limit and self.health - r < limit then
    self.game:addRisingTextToActorWithID(self.ID, "HEALTH LOW!", colourList[WHITE])--, 20)
    G_playSFXRSound("health_low")
  end

  return self:alterHealthAndDieIfAppropriate(-r, causal_actor, nil, ignore_poise, do_not_kill, no_energy_gain)
end
---------------------------------------------------------------------------------------------
function CActor:forceTarget(t)
  self.target = t
  self.timeSinceDetectedTarget = 0
end
---------------------------------------------------------------------------------------------
function CActor:isUnaware()
  if not self.actorData.brainFunction then return false end
  return not self.game:isWorldOutside()
  and self.isCreature
  and self:isKillable()
  and self.actorData.moveSpeed > 0
  and self.target == nil
  and self.sleepTime <= 0
  and self.faction ~= "player"
  and self.charmedByID ~= self.actorManager.player.ID
  and not self.isFollowingPlayer
  and self.timeSinceDetectedTarget >= G_Globals.maxTimeSinceDetectedTarget
end

---------------------------------------------------------------------------------------------
function CActor:updateLastDetectedPositionAndClearIfNecessary()
  if self.timeSinceDetectedTarget >= G_Globals.maxTimeSinceDetectedTarget then self.lastDetectedTargetPosition = nil end
end
-----------------------------------------------------------
function CActor:updateLinkEffects(t)
  -- Per tick effects of links
  local links = self:getLinksToMe()

  for _, l in ipairs(links) do
    if l.label == "drainGazeLink" then
      local health_reduction_per_tick = 1
      self:reduceHealthAndDieIfAppropriate(math.ceil(t * health_reduction_per_tick), nil, nil)
    else -- Drain Gaze does NOT alter a status change, but only changes health
      local l_data = G_Globals.LinkEffectData[l.label]
      if l_data and l_data.effect then
        self:alterStatusEffectFractionAndReturnIfAffected(l_data.effect, t * l_data.amount)
      end
    end
  end

  ------------------------------------------
  links = self:getLinksFromMe()
  -- Add the health gained by draining

  for _, l in ipairs(links) do
    if l.label == "drainGazeLink" then
      local health_increase_per_tick = math.floor(self.maxHealth / 1000) -- Silly to be hard-coded
      self:alterHealthAndDieIfAppropriate(math.ceil(t * health_increase_per_tick), nil, nil, true)
    end
  end

  ------------------------------------------
  -- Break links relying on LOS
  local from_me = self:getLinksFromMe()
  for i = #from_me, 1, -1 do
    local l = from_me[i]
    if l.label and G_Globals.LinkEffectData[l.label] then
      local target = self.actorManager:getActorWithID(l.ID2)
      if not target then
        self.game.tileScreenManager:killLink(l)
      elseif G_Globals.LinkEffectData[l.label].isLOS and not target:canSeeActor(self) then
        self.game.tileScreenManager:killLink(l)
      elseif target:isFriend(self) then
        self.game.tileScreenManager:killLink(l)
      end
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:killAllLinksToAndFromMe()
  local from_me = self:getLinksFromMe()
  for i = #from_me, 1, -1 do
    local l = from_me[i]
    self.game.tileScreenManager:killLink(l)
  end

  local to_me = self:getLinksToMe()
  for i = #to_me, 1, -1 do
    local l = to_me[i]
    self.game.tileScreenManager:killLink(l)
  end
end

---------------------------------------------------------------------------------------------
function CActor:alterPoise(r)
  if not self.poise then return end -- This thing has no poise!
  local old_poise = self.poise
  self.poise = math.clamp(self.poise + r, 0, self.maxPoise)

  if self.isPlayer then
    self.game:getPlayerCurrentAttributes().poise = self.poise
    self.game:tutorial("poise1")
  end

  if old_poise ~= 0 and self.poise == 0 then
    self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Poise broken!", colourList[WHITE])
    self.game:addText("{col1}Poise{white} broken. All damage now permanently reduces {col1}health{white}!")
    if self.isPlayer then
      G_playSFXRSound("poise_broken")
      self.game:startWhiteFlash()
      self.game:tutorial("poise2")

      if self.isPlayer and self.game:isDedicatedToGod("greatForestWolf") and r < 0 and not self.actorManager.game:hasKilledGods() then
        self:alterStatusEffectFractionAndReturnIfAffected("frenzy", 1)
      end
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:setCarrying(object)
  self.carryingObject = object
end
---------------------------------------------------------------------------------------------

function CActor:isStandingOnParticle(name)
  local dict = self.actorManager.game.particleManager:getParticleDictionaryAtPosition(self.position.x, self.position.y)
  return name and dict[name]
end

---------------------------------------------------------------------------------------------
function CActor:alterHealthAndDieIfAppropriate(r, causal_actor, cap, bypass_poise, no_death, no_energy_gain)
--  if causal_actor then
--    log(LOG_NAME, gFixedFrame .. " - " .. self.actorType .. " damaged by " .. causal_actor.actorType .. " for " .. r)
--  end
  if causal_actor and causal_actor.isPlayer then
    if causal_actor:isLuckActive() or causal_actor:isStandingOnParticle("consecrated") then
      no_energy_gain = true
    end

    if self.health == self.actorData.health and r < 0 and -r < self.health then
      self:addFirstAttackedString()
    end
  end

  if r == 0 then return end -- No change
  if r < 0 and self.health <= 0 then return end
  if r < 0 and self.isPlayer and G_GodMode then return end

  if r < 0 then
    r = -math.ceil(-r)
  else
    r = math.ceil(r)
  end

  -----------------------------
  if r < 0 then
    if causal_actor and causal_actor.isPlayer then
      CActions.game:increasePlayerFunStat("totalDamageInflicted", -r)
    end

    if self.isPlayer then
      CActions.game:increasePlayerFunStat("totalDamageTaken", -r)
    end
  end
  -----------------------------
  local game                  = self.game
  local player                = self.actorManager.player
  local player_stats          = game:getPlayerStats()
  local is_sailing            = self.isPlayer and self.isSailing and game:isWorldOutside()

  local current_enemies_to_player = self.actorManager.player:getAllAggressors()

  local health      = self.health
  local max_health  = self.maxHealth

  if cap == nil then cap = self.maxHealth end

  -- Pull different stats while sailing: those of the ship
  if is_sailing then
    bypass_poise = true
    local stats = self.game:getPlayerStats()
    assert(stats.shipHealth, "No shipHealth")
    assert(stats.shipMaxHealth, "No shipMaxHealth")
    health      = stats.shipHealth
    max_health  = stats.shipMaxHealth
    cap         = player_stats.shipMaxHealth
  end

  --------------------------------------------------------------------------------------
  -- If this is a health GAIN
  --------------------------------------------------------------------------------------
  if r > 0 then
    health = math.ceil(math.clamp(health + r, 0, math.min(cap, max_health)))
    if is_sailing then
      playerStats.shipHealth     = health
      playerStats.shipMaxHealth  = max_health
    else
      self:setHealth(health)
      self.maxHealth  = max_health
    end
    return false -- Nothing else to do to a health gain
  end

  --------------------------------------------------------------------------------------
  -- Okay, r <= 0, so this is a health LOSS
  --------------------------------------------------------------------------------------
  -- Magic shields
  if self.magicShieldType or self.uniqueName == "archon1" then
    self.game:addRisingTextToActorWithID(self.ID, "Invulnerable!", colourList[WHITE], nil, nil, nil, "magicShield")
    if causal_actor and causal_actor.isPlayer and self:getIsVisibleToPlayer() then
      self.game:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} is {col2}Invulnerable{white}!")
    end

    self:noteAggressor(causal_actor)
    return
  end

  -- Knock out invisibility
  if not (self.isBoss or self.actorData.isBoss) and self.isInvisible then
    self.isInvisible = false
  end

  ------------------------------------------------------------------------
  -- NON_SAILING SPECIFIC code: do not do this to a ship!
  ------------------------------------------------------------------------
  if not is_sailing then
    if self.isPlayer then game.getPlayerCurrentAttributes().timeSinceLastInjured = 0 end

    self:forceAwake()
    if causal_actor and causal_actor.isPlayer then
      if self.puppetTime > 0 then self.puppetTime = 1 end
    end

    -- Regain energy for hitting enemies
    if causal_actor and causal_actor.isPlayer and not no_energy_gain then
      if causal_actor:canRegainEnergy() then
        local energy_gain = math.ceil(-r * G_Globals.normalDamageToEnergyConversion)
        energy_gain = math.min(energy_gain, G_Globals.energyGainCap)
        causal_actor:alterEnergy(energy_gain)
      end
    end

    -- Make angels give back energy to their master
    if causal_actor and causal_actor.actorType == "angel" and player and not no_energy_gain then
      if player:canRegainEnergy() then
        local energy_gain = math.ceil(-r * G_Globals.angelDamageToEnergyConversion)
        local f = self.game:getPlayerStats().endurance / 5
        f = f * 0.2
        energy_gain = energy_gain + math.floor(energy_gain * f)-- math.min(energy_gain, G_Globals.energyGainCap)
        player:alterEnergy(energy_gain)
      end
    end

    if not bypass_poise and self.poise and self.poise > 0 then
      self:alterPoise(r)
      self:noteAggressor(causal_actor)
      return
    end
  end

  -----------------------------------------------------------------------------------
  -- End of NON-SAILING specific code: Everything from here can happen to a ship, too
  -----------------------------------------------------------------------------------
  if health ~= nil and health >= 0 then
    local old_health = health

    -- *****************************************
    -- ****************************************
    -- THE MOST IMPORTANT LINE IN THIS FUNCTION
    local new_health = math.ceil(math.clamp(health + r, 0, math.min(cap, max_health))) -- Actually reduce the health value
    -- *****************************************
    -- *****************************************
    -- Perform any 'crossing half-health' actions (e.g. slimes splitting into two)
    local half_max = math.ceil(max_health / 2)
    if new_health < half_max and old_health >= half_max then
      if self.actorData.actionOnHalfHealth and not self.isNegated and (self.negateTime == nil or self.negateTime == 0) then
        if type(self.actorData.actionOnHalfHealth) == "table" then
          for _, v in ipairs(self.actorData.actionOnHalfHealth) do
            self.actorManager:performActionWithActor(v, self)
          end
        else
          self.actorManager:performActionWithActor(self.actorData.actionOnHalfHealth, self)
        end
      end

      -- If you go below half health let the baddie say an ambient string
      if causal_actor then
        local tab = causal_actor.actorData.ambientStrings
        if tab then
          if type(tab) ~= "table" then tab = {tab} end
          local str = tools.getRandomArrayEntryUsingToolRandom(tab)
          causal_actor:say(str, nil, colourList[RED])
        end
      end
    end
    -- End of 'crossing half-health' actions
    -----------------------
    -- And now update the ACTUAL health
    if is_sailing then
      playerStats.shipHealth     = new_health
      playerStats.shipMaxHealth  = max_health
    else
      self:setHealth(new_health)
      self.maxHealth = max_health
      self.timeSinceDamaged = 0
    end

    -----------------------
    if ((G_DebugNoBossDeaths and (self.isBoss or self.actorData.isBoss)) or (self.isPlayer and (G_GodMode or self:isBerserkActive())) or no_death)
    and new_health <= 0 then
      self:setHealth(1)
      new_health = 1
    end

    -- Perform action on being damaged
    if not self.isPlayer and self.actorData.actionOnDamage then
      if self.actorData.actionOnDamage and not self.isNegated and (self.negateTime == nil or self.negateTime == 0) then
        if type(self.actorData.actionOnDamage) == "table" then
          for _, v in ipairs(self.actorData.actionOnDamage) do
            self.actorManager:performActionWithActor(v, self)
          end
        else
          self.actorManager:performActionWithActor(self.actorData.actionOnDamage, self)
        end
      end
    end

    if self.zoomedOutParentUniqueName then
      self.game:updateZoomOutUniqueNameHealthFractionDictionary(self)

      if causal_actor and causal_actor.isPlayer then
        self.game.zoomOutUniqueNameHatesPlayerDictionary[self.zoomedOutParentUniqueName] = true
      end
    end

    if self.isPlayer and new_health < 100 and self.poise <= 0 and self.game:getPlayerStats().food == 0 then
      self.game:tutorial("prayer")
    end

--    if self.isPlayer and self.game:isDedicatedToGod("greatForestWolf") and r < 0 and not self.actorManager.game:hasKilledGods() then
--      self:alterStatusEffectFractionAndReturnIfAffected("frenzy", G_Globals.frenzyPerHit)
--    end

    ------------------------- DEATH! -----------------------
    if new_health <= 0 then
      tools.log(LOG_NAME, G_FixedFrame .. " - " .. self.actorType .. " killed!")
      --------------------------------------------------------------------
      self.alertTimer = 0

      if self.faction == "enemy" then
        self.game:logEnemyKill(self.actorType)
      end

      -- Deal with player as causal actor of death
      if causal_actor and (causal_actor.isPlayer or causal_actor.isFollowingPlayer) then
        if self.faction == "enemy" then
          self.game:setPlayerHelpedInBattle(true)
        end

        if self.faction == "enemy" and causal_actor.isPlayer and causal_actor.isMad then
          self.game:processAchievement("manic", 1)
        end

        if (self.actorType == "buck" or self.actorType == "doe") then
          self.game:processAchievement("kill_deer", 1)
        end
      end

      if self.villageName and self.villageSim and not self.villageSim:isLivestock(self.villageName, self.uniqueName) and not self:getIsVisibleToPlayer() then
        self.game:addText("You hear a {col1}deathly scream{white}!")
      end

      if self.faction == "enemy" and self.actorData.isUndead then
        self.game:processAchievement("banishing", 1)
      end

      self.game:clearMercenaryNameWithUID(self.uniqueName) -- If this was a merc, don't bill the player regularly!

      if self.actorData.playerDeathPrize then
        local prize = self.actorData.playerDeathPrize

        if prize then
          if self.game:isWorldDungeon() then
            local successes = self.game:getSuccessfulRunCount() or 0
            if successes and successes >= 1 then
              prize = G_Globals.alternativeToRelicPrizeObject
            end
          end

          local data = self.game:getObjectDataWithObjectType(prize)
          if data then
            self.game:showMajorCollectionAlert(data.name)
            LogInfo("Added boss death prize gain")
          end

          self.actorManager.player:addObjectToInventory(prize)

          if not self.game:isWorldDungeon() and prize == "devotional_tear" then
            local index = self.game:getIndexCodeFromZoomPosition()
            self.game:getPlayerStats().tearGuardianPositionsDefeated[index] = true
            self.game.alertBox:delay(1) -- Delay the alert box a little
          end
        end
      end

      if self.actorData.propertyToSetOnDeath then
        self.game.speechArea:addToProperty(self.actorData.propertyToSetOnDeath, 1)
        LogInfo("Property incremented:" .. self.actorData.propertyToSetOnDeath)
      end

      if self.actorData.isUnique then
        self.game:recordUniqueEnemyKilled(self.actorType)
      end

      self.game.tileScreenManager:updateLinks(0)
      self:setToCorpse()

      -- The 'defeat enemies while blind' challenge
      if causal_actor and causal_actor.isPlayer then
        if causal_actor.isBlind and self.faction ~= "player" then
          self.game:processAchievement("defeatWhileBlind", 1)
        end
      end
      -------------------------------------------------------------------
      -- Kill magic shield if there are no shield links
      self:removeMagicShieldsIAmSolelyResponsibleFor()

      -- And now kill all the links
      self.game.tileScreenManager:killLinksWithActor(self)

      -------------------------------------------------------------------
      -- If the enemy blocks line of sight, clear it
      if self.actorData.blocksLOS then
        self.map:setCellOnlyByNameXYZeroIndexed(self.position.x, self.position.y, self.originalTileUnderfoot)
      end

      -------------------------------------------------------------------
      self.actorManager:removeThreats(self)

      if self:isBombActive() then
        self.actorManager:performActionWithActor("bombExplode", self)
      end

      if self.actorData.actionOnDeath and not self.isNegated and (self.negateTime == nil or self.negateTime == 0) then
        if type(self.actorData.actionOnDeath) == "table" then
          for _, v in ipairs(self.actorData.actionOnDeath) do
            self.actorManager:performActionWithActor(v, self)
          end
        else
          self.actorManager:performActionWithActor(self.actorData.actionOnDeath, self)
        end

        if self.actorData.deathSound then
          local volume = self.actorManager:getVolumeOfSoundFromActor(self)
          G_playSFXRSound(self.actorData.deathSound, volume)
        end
      elseif not self.actorData.corpse and self.actorData.deathSound then
        local volume = self.actorManager:getVolumeOfSoundFromActor(self)
        G_playSFXRSound(self.actorData.deathSound, volume)
      end

      game:processAreaTriggers() -- make this death alter a trigger?
      game:processMiscSwitches()
      game:processPropertySpells()

      -- Some things VANISH on death
      if self.hasVanished then return true end

      local place = self.villageName
      -- If I was spawned by an overworld creature and I died, then record my death for when we return to the Overworld
      if self.zoomedOutParentUniqueName then
        self.game:addToZoomOutUniqueNameKillList(self.zoomedOutParentUniqueName)
      end

      ------------------------------------------------------------------------------
      -- If you have a role and stock, drop some of it!
      if self.role then
        if not self.actorManager.game.currentWorldData.isTown then
          place = "Overworld"
        end

        local stock = tools.deepcopy(game.economy.shopStockLevels[place][self.role])

        ------------------
        -- Remove all zero-amount stock
        -- so traders don't drop what they don't own
        if stock and #stock > 0 then
          local new_stock = {}
          for _, v in ipairs(stock) do
            if v.amount > 0 then
              new_stock[#new_stock+1] = v
            end
          end
          stock = new_stock
        end
        -------------------
        if stock and #stock > 0 then
          stock = tools.getRandomisedArrayUsingToolRandom(stock)

          local end_of_critical_stock = 0
          stock, end_of_critical_stock = game:moveVitalStockItemsToTopOfListAndReturnLastCriticalStockIndex(stock)

          G_PreRandomFunctionName = "alterHealthAndDieIfAppropriate: fractionOfStockDroppedByDeadVendor for ID: " .. self.ID
          local low = math.ceil(#stock * G_Globals.minFractionOfStockDroppedByDeadVendor)
          local hi =  math.min(5, math.ceil(#stock * G_Globals.maxFractionOfStockDroppedByDeadVendor))
          local number_of_items_to_drop = tools.random(low, hi)
          number_of_items_to_drop = math.max(end_of_critical_stock, number_of_items_to_drop) -- Make sure we drop ALL the critical stock

          for i = 1, number_of_items_to_drop do
            local v = stock[i]
            local x, y = self:findUnoccupiedNearbySafeTileXY()
            local _ = self.game.triggerData:addToLevel(game.currentWorldName, x, y, 0, "object", v.ID)
          end
        end
      end

      ------------------------------------------------------------------------------
      if game.lockedTarget == self then
        game.lockedTarget = nil
        self.actorManager.player.target = nil
      end

      local make_big_fuss_of_boss_death = true

      if (self.actorType == "bloody_twin_one" or self.actorType == "bloody_twin_two") and not self.actorManager:areAllLocalMajorBossesDead() then
        make_big_fuss_of_boss_death = false
      end

      if game:checkForArenaEnd() then
        -- Do nothing
      elseif (self.isBoss or self.actorData.isBoss) and make_big_fuss_of_boss_death then
        game:unlockWithBoss()
        G_MusicHandler.interruptTrack("music/Victory.xm")
        local resume_music = game:getIdealMusicName() -- Quickly resume 'normal' music so that after the victory track has played, it will go back to that
        if resume_music then
          G_MusicHandler.setResumeTrack(resume_music, true)
        end

        if self.actorData.isBoss then -- If this is a SPECIAL boss, as defined in the settings, then do more
          self.game:startWhiteFlash()
          self.game:startVictory(self.actorType)
          G_startScreenShakeTimeAndPower(0.5, 20)
          G_playSound("BossDeath1")
          self.actorManager.player:cureAll() -- Do this or else we risk bleeding out after having beaten it!
        end

        if not self.actorManager:isABossAlive() then
          self.actorManager:killAllSummonsBelongingTo(self)
          game:turnOnWarpGates()
        end
      end

      local late_messages = {}
      -----------------------------------------------------
      -- DROP CARRIED OBJECTS
      -----------------------------------------------------
      -- Some villagers have items that can't be defined in the standard 'villager' carriedItems list
      if game.currentWorldName == "Roche" and self.uniqueName == "villager1" then
        self.carryingObject = {"god_finder"}
      end

      if self.carryingObject then
        local list = tools.deepcopy(self.carryingObject)
        if type(list) ~= "table" then -- Convert a single item into a 'list'
          list = {list}
        end

        for _, o in ipairs(list) do
          if o ~= "nothing" then
            local object_data = game:getObjectDataWithObjectType(o)
            assert(object_data, "Object: " .. o .. " does not exist and cannot be dropped.")
            -- Some objects are very special and MUST NOT end up somewhere the player cannot currently navigate to!
            if not object_data.isUnique or self.game.inventoryPanel:getObjectCountFromObjectType(object_data.objectType) == 0 then -- If the object is not unique OR the player hasn't got it, then drop it
              if object_data.category == "key" or object_data.objectType == "chest_key" or object_data.objectType == "god_finder" then
                self.actorManager.player:addObjectToInventory(o, 1, true)

                late_messages[#late_messages + 1] = "You found {col1}1x " .. self.actorManager.game:getModifiedObjectName(object_data) .. "{white}!"
                G_playSFXRSound("pickup")

                self.actorManager.game:openAlertBox(late_messages[#late_messages], nil, nil, 400)
                self.actorManager.game.alertBox:delay(1)
              else
                local x, y = self:findUnoccupiedNearbySafeTileXY()
                local _ = self.game.triggerData:addToLevel(self.game.currentWorldName, x, y, 0, "object", o)
              end
            end
          end
        end
        self.carryingObject = nil -- Stop this thing from resurrecting with a key item again!
      end
      ------------------------------------------------
      self:dropAmmoStuckInCreature()

      if self.actorData.meat then
        local x, y = self:findUnoccupiedNearbySafeTileXY()
        local _ = self.game.triggerData:addToLevel(self.game.currentWorldName, x, y, 0, "object", self.actorData.meat)
      end

      if self.isPlayer then -- If the player dies...
        if causal_actor then
          self.game:setDeathCauseString("被" .. causal_actor:getDisplayName() .. "殺死!")
        end
      else
        local tag = self.actorData.achievementTag
        if tag then
          game:processAchievement(tag, 1)                  -- These trigger new Gift points
          self.game.speechArea:addToProperty(tag, 1)       -- These trigger speech options
        end

        if self.faction ~= "player" and ((causal_actor and causal_actor.isPlayer) or (causal_actor and causal_actor.faction == "player" and causal_actor.actorData.faction ~= "player")
          or (self.puppetTime > 0)
          or self.fallingTime > 0) then
          if self:isThingTargetableByPlayer(self) then -- If you can target it, it is a valid XP cause
            local verb = " dies!"
            if self.isShip then
              verb = " sinks!"
            end

            self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white}" .. verb)
          end

          -- Process Achievements
          if causal_actor and causal_actor.isPlayer then
            local game = self.game
            game:processAchievement("kills", 1)
            game:increasePlayerFunStat("creaturesKilled", 1)
          end

          self:setFollowPlayer(false)
        else
          if self:getIsVisibleToPlayer() and self.inBounds then
            local death = "dies"
            if self.actorData.isUndead then
              death = "dissipates"
            end
            self:addText("{col1}" .. self:getCapitalisedDisplayName() .. " {white}" .. death .. "!")
          end
          self:setFollowPlayer(false)
        end

        if current_enemies_to_player and #current_enemies_to_player > 0 then
          if self.faction ~= "none" or self.actorData.meleeActions then
            self.actorManager.player:checkAndReportIfAreaClear() -- If all threats are gone, tell the player
          end
        end

        for _, v in ipairs(late_messages) do
          self.actorManager.game:addText(v)
        end

        return true
      end
    end
  end

  return false
end


---------------------------------------------------------------------------------------------
function CActor:removeMagicShieldsIAmSolelyResponsibleFor()
  local links = self:getLinksFromMeWithLabel("shieldLabel")
  for _, link in ipairs(links) do
    local other = self.actorManager:getActorWithID(link.ID2)
    -- Check if this link is the LAST link of this type on the creatures we were linked to
    if #other:getLinksToMeWithLabel("shieldLabel") == 1 and other.magicShieldType then
      other:setMagicShieldOff()
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:dropAmmoStuckInCreature()
  if not self.ammoStuckInCreature then self.ammoStuckInCreature = {} end
  local dict = tools.sortArrayIntoDictionaryOfCounts(self.ammoStuckInCreature) -- Get a dictionary in the form dict["arrow"] = 5

  local array = tools.sortDictionaryIntoOrderedKeyValueArrayPairs(dict) or {} -- And now get a SORTED array into [1] = {key = "arrow", value = 5}
  for _, v in ipairs(array) do
    -- V should be a table with key and value elements
    local x, y = self:findUnoccupiedNearbySafeTileXY()
    if x then
      local _ = self.game.triggerData:addToLevel(self.game.currentWorldName, x, y, 0, "object", v.key, v.value)
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:checkAndReportIfAreaClear()
  local game = self.game
  if not game:isWorldOutside() and game.currentWorldData.dungeonType == nil and not game.isTown then
    local enemies = self.actorManager.player:getAllAggressors()
    if enemies and #enemies == 0 then
      game:addRisingTextToActorWithID(self.actorManager.player.ID, "Area clear!", colourList[WHITE], 20)
      if game.currentWorldName == "Zoom" then
        game:showLeavePrompt()

        -- Note: does not work if the last enemy is sabotaged!
        local all_triggers = game.triggerData:getAllTriggersOnLevelWithActionName(game.currentWorldName, "fnUnlockWhenAllEnemiesDead")
        local done = false
        for _, v in ipairs(all_triggers) do
          if game:fnUnlockWhenAllEnemiesDead(v, self) then
            done = true
          end
        end

        if done and game:getPlayerStats().isOverworldLocationAGeneratedRuin then
          game:increasePlayerFunStat("ruinsPlundered", 1)
          game:addText("You hear a hiss as a magical barrier dissipates.")
        end

        local str = ""
        -- Clean up Trader event
        local trader = self.actorManager:getFirstActorWithActorType("trader")
        if trader then
          if self.actorManager.game:getPlayerHelpedInBattle() then
            trader.isMad = false
            trader.mad = 0
            trader:clearAllThreats() -- Force removal of threats
            trader:say("Thank you!")

            local  prize = "money_medium"
            local  f = tools.random()
            local lookup = G_Globals.moneyToMinMax[prize]
            local min, max = lookup[1], lookup[2]
            local amount = math.floor(f * (max-min) + min) --+ tools.random(100)
            game:addRisingTextToActorWithID(self.actorManager.player.ID, amount .. " Guineas", colourList[WHITE])
            game:alterMoney(amount)
            str = "With the battle over, the trader hands you \n{col1}" .. amount .. " {white}Guineas for your help. "
          else
            str = "With the battle over, the trader\nfinally notices your presence."
          end

          if str ~= "" then
            game:openAlertBox(str, nil, nil, 400)
          end
          --game.alertBox:setOverrideAlpha(1)  -- Make the background black during this screen
          -- Remove the Trader and guards once any issue has been resolved
--          trader.actorManager:performActionWithActor("goAway", trader, trader.target)
--          for _, v in ipairs(self.actorManager.actorArray) do
--            if v.actorType == "guard" then
--              trader.actorManager:performActionWithActor("goAway", v, v.target)
--            end
--          end

          -- Record that this trader left safely, so they are NOT resurrected in the Overworld
--          self.actorManager.game:addToZoomOutUniqueNameAwayList(trader.zoomedOutParentUniqueName)
        end
      else
        self.game:addText("All clear: no enemies remain.")
      end
      self.game:startWhiteFlash()
      G_playSFXRSound("enemies_dead")
    end
  end
end


---------------------------------------------------------------------------------------------
-- Do all the non-health related things linked to being hit
function CActor:noteAggressor(causal_actor)
  if causal_actor then
    local is_violent = true
    self:addThreat(causal_actor, is_violent)
    self:setTarget(causal_actor)

    if self:isUnaware() then
      self:showAlert()
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:isNearPath()
  local map = self.map
  local p = self.position
  for _, v in ipairs(tools.around8) do
    if map:getRootAtWorldXYZeroIndexed(p.x + v[1], p.y + v[2]) == "path" then return true end
  end
  return false
end

------------------------------------------------------
function CActor:findUnoccupiedNearbySafeTileXY()
  local game = self.game
  local world_data = self.actorManager.game.currentWorldData

  local valid = {}
  local used = {}
  local stack = {{x = self.position.x, y = self.position.y}}

  local dir = tools.random(4) - 1

  while #stack > 0 do
    local pos = stack[#stack]
    table.remove(stack, #stack)
    used[pos.x .. ":" .. pos.y] = true
    local d = math.abs(pos.x - self.position.x) + math.abs(pos.y - self.position.y)

    if d < 3 and self:isLocationWalkable(pos.x, pos.y) then -- Not on a location that is impossible to stand on
      valid[#valid + 1] = {x = pos.x, y = pos.y, distance = d}

      for i = 1, 4 do
        local dir_xy = tools.aroundNESWWithWrap[i+dir]
        local x = pos.x + dir_xy[1]
        local y = pos.y + dir_xy[2]
        -- Clip at the halfway point along the tile
        if x >= world_data.minX and x <= world_data.maxX and y >= world_data.minY and y <= world_data.maxY then
          if not used[x .. ":" .. y] then
            table.insert(stack, 1, {x = x, y = y})
          end
        end
      end
    end
  end

  if #valid > 0 then
    table.sort(valid, function(a,b) return a.distance < b.distance end)
  elseif self:isLocationWalkable(self.position.x, self.position.y) then
    -- Plonk it under the dead monster as an emergency
    valid[1] = {x = self.position.x, y = self.position.y} -- Plonk it under the monster as an emergency
  end

  for _, v in ipairs(valid) do
    if not self.actorManager:getCreatureAtWorldXY(v.x, v.y) -- Not on a monster
    and not game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, v.x, v.y, "object") -- Not on another object
    then
      return v.x, v.y
    end
  end

  self.actorManager.game:addText("Something rolls under your feet!")
  return self.actorManager.player.position.x, self.actorManager.player.position.y
end

---------------------------------------------------------------------------------------------
function CActor:findUnoccupiedNearbySafeTileXY_OLD()
  local game = self.game
  -- Check for walkable tiles empty of creatures
  G_PreRandomFunctionName = "findUnoccupiedNearbySafeTileXY for ID: " .. self.ID
  local mult_xy = tools.around4Diagonal[tools.random(4)]
  local world_data = self.actorManager.game.currentWorldData

  for i = 1, 100 do
    local nx = self.position.x + G_SpiralTable[i][1] * mult_xy[1]
    local ny = self.position.y + G_SpiralTable[i][2] * mult_xy[2]

    if world_data == nil
    or world_data.minX == nil
    or (nx >= world_data.minX-1 and nx <= world_data.maxX+1
        and ny >= world_data.minY-1 and ny <= world_data.maxY+1) then
      if not self.actorManager:getCreatureAtWorldXY(nx, ny) -- Not on a monster
      and not game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, nx, ny, "object") -- Not on another object
      and self:isLocationWalkable(nx, ny) then -- Not on a location that is impossible to stand on
        return self.map:convertMapXYToWorldXY(nx, ny)
      end
    end
  end

  -- Check for walkable tiles regardless of creatures
  for i = 1, 100 do
    local nx = self.position.x + G_SpiralTable[i][1] * mult_xy[1]
    local ny = self.position.y + G_SpiralTable[i][2] * mult_xy[2]

    if not game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, nx, ny, "object") -- Not on another object
    and self:isLocationWalkable(nx, ny) then -- Not on a location that is impossible to stand on
      return self.map:convertMapXYToWorldXY(nx, ny)
    end
  end

  -- Ugh. Can't find a safe square within 100 cycles
  -- Just choose the player's square
  return self.actorManager.player.position.x, self.actorManager.player.position.y
end

---------------------------------------
function CActor:postSummon()
  self.availableTime = G_Globals.summonLagTurns -- Stop summons from immediately acting
  self:chooseEnemyTargetAndReturnIfVisible()
  local volume = self.actorManager:getVolumeOfSoundFromActor(self)
  G_playSFXRSound("summon_angel", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  self.game.particleManager:addParticleEffect("bash_circle", self.position, 0, nil)
end
---------------------------------------
function CActor:getLOMToWorldXY(x2, y2, creatures_will_block_final_position, player_does_not_block)
  x2 = math.floor(x2)
  y2 = math.floor(y2)
  local map = self.map
  local x1 = self.position.x
  local y1 = self.position.y

  if creatures_will_block_final_position then
    local c = self.actorManager:getCreatureAtWorldXY(x2, y2)
    if c then
      if not player_does_not_block or c.isPlayer == false then
        return false
      end
    end
  end

--  local line = tools.getSupercoverLine(0, 0, x2-x1, y2-y1)
  local line = tools.getBresenhamLine(0, 0, x2-x1, y2-y1)

  local s_mx, s_my = map:convertWorldXYToMapXYZeroIndexed(x1, y1)

  for _, point in ipairs(line) do
    if not self:canJumpOverXY(s_mx + point[1], s_my + point[2]) then
      return false
    end
  end

  if not self:canJumpToXY(x2, y2) then return false end

  return true
end
---------------------------------------------------------------------------------------------
function CActor:updateCellIndexUnderfoot()
  local cell = self.map:getCellAtWorldXYZeroIndexed(self.position.x, self.position.y)
  if cell then
    self.cellIndexUnderfoot = cell.typeIndex
  end
end

---------------------------------------------------------------------------------------------
function CActor:updateIsInAmber()
  local cell = self.map:getCellAtWorldXYZeroIndexed(self.position.x, self.position.y)
  if cell then
    self.cellIsAmber        = cell.isAmber
  end
end

---------------------------------------------------------------------------------------------
function CActor:isLocationWalkable(x, y)
  local mx, my = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
  local w, _, _ = self.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(mx, my)
  return w
end

---------------------------------------------------------------------------------------------
function CActor:addAvailableTime(t)
  self.availableTime = self.availableTime + t
end

---------------------------------------------------------------------------------------------
function CActor:kill()
  self.isDead = true
  for _, v in pairs(self.attachedParticles) do
    v:kill()
  end

  self.game.tileScreenManager:killLinksWithActor(self)
end

------------------------------------------------------------------------------------
function CActor:isNextToTown()
  local game        = self.game
  local world_name  = game.currentWorldName
  for _, dir in ipairs(tools.aroundNESW) do
    local x = self.position.x + dir[1]
    local y = self.position.y + dir[2]
    local triggers = game.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(world_name, x, y)
    for _, v in pairs(triggers) do
      local data = game:getWorldDataWithName(v.action)
      if data and data.isTown then
        return true
      end
    end
  end
  return false
end

------------------------------------------------------------------------------------
function CActor:isKillable()
  if not self.health then return false end
  local r1 = not self.isInvulnerable and self.health < G_Globals.maxKillableHealth
  local r2 = self.actorManager.player.isSailing and self.game:isWorldOutside()
  return r1 or r2
end

------------------------------------------------------------------------------------
function CActor:isKillableEnemy(v)
  if self.isShip and not v.isSailing then return false end
  if not self.isShip and v.isShip and not v.isPlayer then return false end
  return not v.isCorpse and not v.isAway and v.ID ~= self.ID and self:isEnemy(v) and v.fallingTime == 0 and v:isKillable()
end

------------------------------------------------------------------------------------
function CActor:isKillableEnemyOrNeutral(v)
  if v.isPrisoner and not self.isPlayer and v.faction == "player" then return false end
  if self.isShip and not v.isSailing then return false end
  if not self.isShip and v.isShip and not v.isPlayer then return false end
  return not v.isCorpse and not v.isAway and v.ID ~= self.ID and self:isEnemyOrNeutral(v) and v.fallingTime == 0 and v:isKillable()
end

------------------------------------------------------------------------------------
-- Added because USUALLY if eitherthen party is on the other's Threat list, that means they are enemies
-- In this case, if the player attacks the creature, by the time we're reporting a sin,
-- the victim considers the player an enemy, making the player's attack justified!
function CActor:isSinToAttack(other)
  if other.isCorpse or other.isAway or other.ID == self.ID or other.fallingTime > 0 or not other:isKillable() then return false end
  if other.isBeingBoarded then return false end

  if self.charmedByID ~= nil and other.ID == self.charmedByID then return false end
  if other.faction == "enemy" then return false end

-- If the thing I'm looking at threatens me, return true
  if self:isOtherActorAThreat(other) then return false end

  if other.faction == "player" then return true end
  return false
end

------------------------------------------------------------------------------------
function CActor:isAllyOrNeutral(v)
  if self.isShip and not v.isSailing then return false end
  if not self.isShip and v.isShip and not v.isPlayer then return false end
  return not v.isCorpse and not v.isAway and v.ID ~= self.ID and not self:isEnemy(v) and v.fallingTime == 0
end
------------------------------------------------------------------------------------
function CActor:isAlly(v)
  return self:isAllyOrNeutral(v) and self.faction == v.faction
end

---------------------------------------------------------------------------------------------
function CActor:hasMeleeAction(action)
  if self.actorData.meleeActions == nil or self.actorData.meleeActions == 0 then return false end
  return tools.arrayContains(self.actorData.meleeActions, action)
end

---------------------------------------------------------------------------------------------
function CActor:updateDrawPosition()
 -- The floating bob, not the walking bob
  if self.isFlying and self.sleepTime == 0 and not self.isCorpse and self.actorData.bobs then
    self.bobY = - 5 * math.sin(math.rad((self.ID * 77 + G_FixedFrame * 6) % 360))
  end

  if self.fallingTime == 0 and self.isAway ~= true and self.isCorpse then
    self.drawPosition:setWithVector(self.position)
    self.moveFraction = 1
    return
  end

  self.hasJustMoved = false
  -- If the movement style has been overridden by a blast of some sort, move in a jump
  if self.warp then
    self.drawPosition.x = math.lerp(self.oldPosition.x, self.position.x, 0.5)
    self.drawPosition.y = math.lerp(self.oldPosition.y, self.position.y, 0.5)
    self.oldPosition:setWithVector(self.drawPosition)

    if math.abs (self.drawPosition.x - self.position.x) < 0.01 and math.abs (self.drawPosition.y - self.position.y) < 0.01 then
      self.warp = false
      self.moveFraction = 1
      self.hasJustMoved = true
      self.readyToDoStepAction = true
      self:removeShipWhenMovedOn()
    end
  end

  if self.moveFraction < 1 then
    local speed_as_fraction_of_tile_per_frame = self:getCurrentMoveSpeedAtPosition({x=self.position.x, y=self.position.y})

    -- If this is not done, then the movement and thinking go out of sync, and the player's movement ends up jerky
    if self:isFast() or self:isEnrageActive() then
      speed_as_fraction_of_tile_per_frame = speed_as_fraction_of_tile_per_frame * 2
    end

    -- DO NOT show slowed things as actually moving slowly, as it looks stupid
    if speed_as_fraction_of_tile_per_frame < 1 then speed_as_fraction_of_tile_per_frame = 1 end

    speed_as_fraction_of_tile_per_frame = speed_as_fraction_of_tile_per_frame / G_Globals.subTileMovementUnits

    self.moveFraction = math.clamp(self.moveFraction + speed_as_fraction_of_tile_per_frame, 0, 1)
    if self.moveFraction >= 1 then
      if not self.hasJustMoved then
        self.hasJustMoved = true

        self:addMovementFeedback()

        if self.isPlayer then
          self:removeShipWhenMovedOn()
          self.game:addHengeFeedback()
          self.game:checkForSecretDoorAndAddClue()
        end

        self.readyToDoStepAction = true
      end
    end

    self.drawPosition.x = math.lerp(self.oldPosition.x, self.position.x, self.moveFraction)
    self.drawPosition.y = math.lerp(self.oldPosition.y, self.position.y, self.moveFraction)

    if self.moveFraction >= 1 then
      self.drawPosition:setWithVector(self.position)
      self.oldPosition:setWithVector(self.position)
      self.moveFraction = 1
    end
  end

  if self.hasJustMoved then
    if not self.isNegated and (self.negateTime == nil or self.negateTime == 0) then
      if self.actorData.perMoveActions then self:performPerMoveAction() end
    end

    -- Check if non-ship enemy has moved NEXT to you, in which case start a zoomed battle!
    if self.faction == "enemy" and self.game:isWorldOutside() and self:hasMeleeAction("combatZoom") and not self.isShip and self.game.isAnimationBlocking == false and self.blockTime == 0 then
      if math.abs(self.actorManager.player.position.x - self.position.x) + math.abs(self.actorManager.player.position.y - self.position.y) <= 1 then
        self.blockTime = 1
        self.actorManager:performActionWithActor("combatZoom", self, self.actorManager.player)
      end
    end
  end
end
---------------------------------------------------------------------------------------------
function CActor:resurrect()
  self.isCorpse = false
  self.isDead = false
  self.isAway = false
  self.animation = self.actorData.anims or {}
  self:setAnimationSpeed(self.actorData.animDelay)

  self.animFrame = 1
  self.bucketOffset = self.actorData.bucketOffset
  self.corpseDelay = 0
  self:setHealth(self.maxHealth)
  self.energy = self.maxEnergy
  self.isShowingCorpse = false

  -- These were removed when the thing died
  if not G_NoPersistentActorParticles then
    if self.actorData.attachedParticle ~= nil then
      self:attachParticleWithNameAndAngle(self.actorData.attachedParticle, 0, true) -- Create an 'off' flame particle
    end
  end

  self:forceToXY(self.position.x, self.position.y) -- This is done to reset things like the blocking position

  if self.actorType == "trader" or self.actorType == "villager" or self.actorType == "guard" or self.actorType == "mercenary" then
    self:forceToVillager(self.villageName)
  end

  self.actorManager.numberOfLivingMonsters = self.actorManager.numberOfLivingMonsters + 1
end
---------------------------------------------------------------------------------------------
function CActor:resurrectAsEnemy()
  self:resurrect()

  self.faction = "enemy"
end

---------------------------------------------------------------------------------------------
function CActor:performPerMoveAction()
  G_PreRandomFunctionName = "performPerMoveAction: choose a perMoveAction for ID: " .. self.ID
  local action = self.actorData.perMoveActions
  if type(action) == "table" then
    action = tools.getRandomArrayEntryUsingToolRandom(self.actorData.perMoveActions)
  end
  self.actorManager:performActionWithActor(action, self)
end

---------------------------------------------------------------------------------------------
function CActor:performBeingHitAction()
  G_PreRandomFunctionName = "performPerHitAction: choose a perBeingHitAction for ID: " .. self.ID

  local action = self.actorData.perBeingHitActions
  if type(action) == "table" and action[1] ~= "string" then
    action = tools.getRandomArrayEntryUsingToolRandom(self.actorData.perBeingHitActions)
  end

  self.actorManager:performActionWithActor(action, self)
end

---------------------------------------------------------------------------------------------
function CActor:performPerTickAction()
  G_PreRandomFunctionName = "performPerTickAction: choose a perMoveAction for ID: " .. self.ID
  local action = self.actorData.perTickActions
  if type(self.actorData.perTickActions) == "table" and action[1] ~= "string" then
    local new_table = {}
    for _, v in ipairs(self.actorData.perTickActions) do
      if self:isCooldownFinished(v) then
        new_table[#new_table + 1] = v
      end
    end
    if #new_table == 0 then
      return
    end
    action = tools.getRandomArrayEntryUsingToolRandom(new_table)
  end
  self.actorManager:performActionWithActor(action, self)
end

---------------------------------------------------------------------------------------------
function CActor:isFreeToMove()
  if self.fallingTime ~= 0 then return false end
  if self.isCorpse then return false end
  if self:getIsCooldownFinished("global") then
    return self.moveFraction == 1
  end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:getIsCooldownFinished(action)
  local c = self.cooldowns[action]
  return c == nil or c == 0
end
---------------------------------------------------------------------------------------------
function CActor:alterTimeTaken(time)
  if self.isPlayer and self.isSailing and self.game:isWorldOutside() then
    if self.actorManager.player.isGrappled then
      time = time * G_Globals.grappledTimeMultiplier
    end
  elseif self.isTorpid then
    time = time * G_Globals.torporTimeMultiplier
  end

  if not self.isPlayer and self.actorData.moveSpeed > 0 then time = time / self.actorData.moveSpeed end
  return time
end
---------------------------------------------------------------------------------------------
function CActor:updateAnimationFrame()
  if self.sleepTime ~= 0 then self.animFrame = 1 return end -- Don't animate when asleep

  self.animDelay = self.animDelay + 1
  local max_wait = self.delayBetweenFrames
  if self.isTorpid then max_wait = max_wait * 2 end

  if self.animDelay > max_wait then
    self.animDelay = 1
    self.animFrame = self.animFrame + 1
    if self.animFrame > #self.animation then self.animFrame = 1 end
  end
end

---------------------------------------------------------------------------------------------
function CActor:updateInBounds()
  self.inBounds = true
  if self.hasVanished then
    self.inBounds = false
  end

  -- Special ship kludge
  if self.actorManager.player.isSailing and not self.game:isWorldOutside() then
    if self.faction == "enemy" and self:getDistanceToActor(self.actorManager.player) > 8 and not self:getIsVisibleToPlayer() and self.actorData.isFlying then
      G_playSFXRSound("flee");
      self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} flees.")
      self.inBounds = false
    end
  end

  local root = self:getCurrentTileRoot()
  local is_exit_point = (self.actorManager.game.currentWorldData.isTower and root == "stairsDown") or root == "stairsUp"

  if self.carryingObject == nil and self:isFleeing() and is_exit_point then
    if self:getIsVisibleToPlayer() then G_playSFXRSound("flee"); self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} flees.") end
    self.inBounds = false
  elseif self.isPlayer == false and self.actorType ~= "ship_player" and self:isXYInFleeZone(self.position.x, self.position.y) then
    if self:getIsVisibleToPlayer() then G_playSFXRSound("flee"); self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} flees.") end
    self.inBounds = false
  elseif self.map:isPositionInMapXYZeroIndexed(self.positionInChunk.x, self.positionInChunk.y) == false then
    self.inBounds = false
  elseif self.game:isWorldOutside() then
    local rx, ry = self.map:convertWorldXYToCameraRelativeMapXY(self.position.x, self.position.y)
    if math.max(math.abs(rx), math.abs(ry)) > G_Globals.monsterCullDistance then
      self.inBounds = false
    end
  end

  if self.inBounds == false then
    if self.faction ~= "none" or self.actorData.meleeActions then
      self.actorManager.player:checkAndReportIfAreaClear() -- If all threats are gone, tell the player
    end
  end
end
---------------------------------------------------------------------------------------------
function CActor:isXYInFleeZone(x, y)
  if self.moveFraction ~= 1 then return false end
  return self.game:isXYInFleeZone(x, y)
end

---------------------------------------------------------------------------------------------
function CActor:updateIsVisibleAndLit()
  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed (math.floor(self.position.x), math.floor(self.position.y))
  self.isOnVisibleTile  = self.map:getIsVisibleXYZeroIndexed(cx, cy)
  self.isLit            = self.map:getIsLitOrFeltXYZeroIndexed(cx, cy) or self.isAflame

  if self.isAway then
    self.isLit            = false
    self.isOnVisibleTile  = false
  end

  if self.isOnVisibleTile and self.isLit then
    self.fade = self.fade + 0.1
  else
    self.fade = self.fade - 0.1
  end
  self.fade = math.clamp(self.fade)
end

---------------------------------------------------------------------------------------------
function CActor:updateCooldowns(tick)
  if self:isEnrageActive() then tick = tick * 2 end -- Creatures who are enraged can re-cast more quickly

  for k, _ in pairs(self.cooldowns) do
    self.cooldowns[k] = self.cooldowns[k] - tick
    if self.cooldowns[k] <= 0 then
      if self.isPlayer and (k == "telescope" or (k == "playerCannon")) and self.isSailing then
        G_playSound("cooldown_over")

        if k == "telescope" then
          self.actorManager.game:addRisingTextToActorWithID(self.ID, "Scope available!", {0,1,0,1})
        elseif k == "playerCannon" then
          self.actorManager.game:addRisingTextToActorWithID(self.ID, "Cannon reloaded!", {0,1,0,1})
        end
      end
      self.cooldowns[k] = nil
    end
  end

  self.timeSinceAttackedSomething = math.min(self.timeSinceAttackedSomething + 1, 999999)
end

--------------------------------------------------------
function CActor:updatePowers(t)
  if self.isAway then return end

  for k, v in pairs(self.powers) do
    if v > 0 then
      self.powers[k] = self.powers[k] - t
      if self.powers[k] < 0 then self.powers[k] = 0 end
      if self.powers[k] == 0 then

        if k == "bomb" then
          local action_class = self.actorManager:getActionClass()
          local act = action_class:getActionDataWithName("bombExplode")
          action_class.bombExplode(act, self, nil, nil)
        elseif self.isPlayer then
          local t = G_Globals.powerWearingOffText[k]
          if t then
            self:addText(t)
          else
            LogInfo("COULD NOT FIND TEXT FOR POWER WEARING OFF: " .. k)
          end
          G_playSFXRSound("buff_ends")
        end
      end
    end
  end
end

---------------------------------------------------------------------------------------------
function CActor:clearPower(t)
  local old = self.powers[t] or 0
  if self.powers[t] and self.powers[t] > 0 then self.powers[t] = 0 end
  if old > 0 then
    self:addText(G_Globals.powerWearingOffText[t])
    G_playSFXRSound("buff_ends")
  end
end

---------------------------------------------------------------------------------------------
function CActor:getPowerTimeLeft(p)
  return self.powers[p] or 0
end

---------------------------------------------------------------------------------------------
function CActor:isPowerActive(p)
  return self:getPowerTimeLeft(p) > 0
end

----------------------------
function CActor:isConscious()
  return not self.isAway and not self.isDead and (self.fallingTime == nil or self.fallingTime <= 0) and (self.sleepTime == nil or self.sleepTime <= 0) and not self.isCorpse and --[[not self.charmedByID and]] (self.puppetTime == nil or self.puppetTime <= 0)
end

---------------------------------------------------------------------------------------------
-- Rot mad stun torpor blind bleed flame
function CActor:updateStatusEffects(tick)
  if G_EnableInstrumentation then
    self.updateStatusEffects = prof.instrumentFunc("CActor.updateStatusEffects")
  end
  if self.isAway or self.isCorpse then return end
  local is_visible = self.actorManager.player and self:getIsVisibleToPlayer()

  for _, v in ipairs(G_Globals.statuses) do
    if self.isPlayer then
      local stats = self.actorManager.game:getPlayerStats()
      if stats.recentStatusIncreases and stats.recentStatusIncreases[v] then
        goto skip
      end
    end

    local t = tick

    local status_change_name = G_Globals.statusNameToStatus[v]

    -- Deal with overworld fudges for some values, especially Amber
    if self.game.currentWorldName == gOverworldName then
      if v == "flame" then
        if self.isSailing then
          t = 1
        end
      elseif v == "mad" then
        if  self:getIsInAmber() then
          t = 0
        else
          t = 1
        end
      end
    else -- Not outside
      if v == "grappled" then
        goto skip
      end
    end

    -- Check on things like 'isAflame' not 'flame'
    if self[status_change_name] then
      local variable_name = status_change_name .. "ReductionPerTick" -- construct the variable name for this status change

      local mult = 1
      if status_change_name == "isStunned" and self.actorData.isMachine then
        mult = 0.05 -- How long do machines take to recover from an EMP? 0.05 is slow, 0.01 is really slow
      end

      -- Burn off oil quickly
      if self.isAflame then
        if status_change_name == "isOily" then
          mult = G_Globals.oilBurnoffMultiplier
        elseif status_change_name == "isWet" then
          mult = G_Globals.wetBurnoffMultiplier
        end
      end

      if status_change_name == "isRotting"  and self.isWet  then mult = 0 end -- Don't reduce rot while wet
      if status_change_name == "isAflame"   and (self.isOily or self.actorData.isHighlyFlammible) then mult = 0 end -- Don't reduce fire while you are oily

--      if self.isPlayer and self.game:isDedicatedToGod("lordsOfDust") and status_change_name == "isRotting" then mult = 4 end -- Reduce rotting by a factor of 4

      -- Increase the burnoff time of status effects on bosses
      local boss_bonus_mult = 1
      if self.isBoss or self.actorData.isBoss then
        boss_bonus_mult = G_Globals.bossStatusReductionMultiplier
      end

      -- Actually alter the value
      self[v] = math.max(self[v] - t * mult * boss_bonus_mult * G_Globals[variable_name], 0)

      if self[v] == 0 then
        self[status_change_name] = false
        if self.isPlayer then
          self:addText("You are no longer {col1}" .. G_Globals.statusNameToDescription[v].noun  .. "{white}.")
        else
          if status_change_name == "isMad" then
            if self.actorType == "mercenary" then
              self.actorManager:removeThreats(self.actorManager.player)
              self.actorManager:removeThreats(self)
            end
          end

          if is_visible and self.isAway ~= true and not self.isCorpse then
            self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} is no longer {col1}" .. G_Globals.statusNameToDescription[v].noun .. "{white}.")
          end
        end
      end
    else
      -- Reduce the minor status: "madness" rather than "isMad"
      local variable_name = v .. "ReductionPerTick"
      local mult = 1

      -- Alter how much we reduce "oily" by if we are alight
      if self.isAflame then
        if v == "oily" then
          mult = G_Globals.oilBurnoffMultiplier
          -- Alter how much we reduce "wet" by if we are alight
        elseif v == "wet" then
          mult = G_Globals.wetBurnoffMultiplier
        end
      end

      -- Alter how much we reduce "rot" by if we are wet (not at all, in fact!)
      if self.isWet then
        if v == "rot" then
          mult = 0
        end
      end

      -- And tick down all the minor status effects
      if self[v] == nil then self[v] = 0 end

      self[v] = math.max(self[v] - t * G_Globals[variable_name] * mult, 0)
    end

    ::skip::
  end

  --------------------------------------------------
  -- Turn off powers reliant on specific status changes
  if not self.isBlind and self:isPowerActive("blindFaith") then
    if self.isPlayer then
      self:addText("{col1}Blind Faith{white} is no longer in effect.")
    end
    self.powers["blindFaith"] = 0
    self:updatePowers(0)
  end

  ---------------------------------------------------
  -- Turn off particles if status changes have run out
  if G_NoPersistentActorParticles ~= true then
    local p_flame = self:getAttachedParticleWithName("flame")
    local p_bleeding = self:getAttachedParticleWithName("bleeding")
    local p_blood_rain = self:getAttachedParticleWithName("blood_rain")
    local p_blind_fury = self:getAttachedParticleWithName("blind_fury")

    if self.isAflame and is_visible then
      if not p_flame then self:attachParticleWithNameAndAngle("flame", 0, true) end
    else
      if p_flame then self:killAllAttachedParticleWithName("flame") end
    end

    if self.isBleeding and is_visible then
      if not p_bleeding then self:attachParticleWithNameAndAngle("bleeding", 0, true) end
    else
      if p_bleeding then self:killAllAttachedParticleWithName("bleeding") end
    end

    --------------------------------------
    if self:getPowerTimeLeft("bloodDrain") > 0 and is_visible then
      if not p_blood_rain then self:attachParticleWithNameAndAngle("blood_rain", 0, true) end
    else
      if p_blood_rain then self:killAllAttachedParticleWithName("blood_rain") end
    end
    --------------------------------------
    if self:getPowerTimeLeft("blindFury") > 0 and is_visible then
      if not p_blind_fury then self:attachParticleWithNameAndAngle("blind_fury", 0, true) end
    else
      if p_blind_fury then self:killAllAttachedParticleWithName("blind_fury") end
    end
  end

  --------------------------------------
  if self.isAflame then
    if self.sleepTime > 0 then
      self.sleepTime = 0
      if self:getIsVisibleToPlayer() and not self.isPlayer and not self.isCorpse and self.isAway ~= true then
        self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} is awoken by flames.")
      end
    end

    local BYPASS_POISE = true
    local reduction = self.maxHealth * G_Globals.statusAflameDamageHealthFraction * tick
    if self.game:isWorldOutside() and self.isSailing then
      reduction = reduction * 0.2
    end
    self:alterHealthAndDieIfAppropriate(-reduction, nil, nil, BYPASS_POISE)
    self:reportDeathIfNecessary("被火燒死了!")
  end

  if not self.isCorpse and self.isBleeding then
    local BYPASS_POISE = true
    local cause = nil

    -- Blame the player for bleeding, whether it's their fault or not!
    if self:isEnemyOrNeutral(self.actorManager.player) then
      cause = self.actorManager.player
    end

    self:alterHealthAndDieIfAppropriate(-self.maxHealth * G_Globals.statusBloodLossHealthFractionLost * tick, cause,        nil, BYPASS_POISE, false,    true) --  * blood_frac) <-- add this if you want it to become less over time
    if self.isPlayer and self.health <= 0 then self.game:setDeathCauseString("失血過多!") end
  end
end

---------------------------------------------------------------------------------------------
function CActor:canRegainEnergy()
  return not self:isBattlechargeActive() and not self:isBerserkActive()
end

---------------------------------------------------------------------------------------------
function CActor:isFast()
  if self.actorData.isFast then return self.actorData.isFast end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:isBloodDrainActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end

  if self.isSailing then return false end
  if self == nil then return false end
  if self.powers.bloodDrain ~= nil and self.powers.bloodDrain > 0 then return true end
  if self.isPlayer and self.game:getPlayerStats().currentlyFollowingGods["ladyOfTheSanguineMoon"] then return true end
  return false
end

---------------------------------------------------------------------------------------------
function CActor:isBlindFaithActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  if self.isBlind then
--    if self:getPowerTimeLeft("blindFury") > 0 then return true end
    if self.isPlayer and self.game:getPlayerStats().currentlyFollowingGods["blindAngels"] then return true end
  end

  return false
end

---------------------------------------------------------------------------------------------
function CActor:isBerserkActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self:getPowerTimeLeft("berserk") > 0
end
---------------------------------------------------------------------------------------------
function CActor:isBattlechargeActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self:getPowerTimeLeft("battlecharge") > 0
end
---------------------------------------------------------------------------------------------
function CActor:isEnrageActive()
  return self:getPowerTimeLeft("enrage") > 0
end

---------------------------------------------------------------------------------------------
function CActor:isBombActive()
  return self:getPowerTimeLeft("bomb") > 0
end

---------------------------------------------------------------------------------------------
function CActor:isLuckActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self:getPowerTimeLeft("luck") > 0
end

---------------------------------------------------------------------------------------------
function CActor:isIrritateActive()
  return self:getPowerTimeLeft("irritate") > 0
end
---------------------------------------------------------------------------------------------
function CActor:isRetributionActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self:getPowerTimeLeft("retribution") > 0
end

---------------------------------------------------------------------------------------------
function CActor:isFrenzyActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self.isFrenzied
end

---------------------------------------------------------------------------------------------
function CActor:isRevelationActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self:getPowerTimeLeft("revelation") > 0
end

---------------------------------------------------------------------------------------------
function CActor:clearRevelation()
  return self:clearPower("revelation")
end
---------------------------------------------------------------------------------------------

function CActor:isScaryActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  return self:getPowerTimeLeft("scary") > 0
end

---------------------------------------------------------------------------------------------
function CActor:isFrolicActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  if self.isMad and self.isPlayer and self.game:getPlayerStats().currentlyFollowingGods["deathsHarlequin"] then return true end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:isRageActive()
  if self.actorManager.game:hasKilledGods() then
    return false
  end
  if self.isPlayer and self.game:getPlayerStats().currentlyFollowingGods["greatForestWolf"] and self.lastActionName == "wait" then return true end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:cureAllEffects(amount)
  amount = amount or 1

  local is_afflicted = false
  for _, v in ipairs(G_Globals.statusNameToStatus) do
    if self[v] then is_afflicted = true break end
  end

  self.powers["enrage"] = 0 -- It might not make sense, but it's necessary! Without this, enraged status is a death-sentence!

  self.isBlind      = false;   self.blind   = math.max(self.blind   - amount, 0)
  self.isBleeding   = false;   self.bleed   = math.max(self.bleed   - amount, 0)
  self.isRotting    = false;   self.rot     = math.max(self.rot     - amount, 0)

  self.isMad        = false;   self.mad     = math.max(self.mad     - amount, 0)
  self.isStunned    = false;   self.stun    = math.max(self.stun    - amount, 0)
  self.isTorpid     = false;   self.torpor  = math.max(self.torpor  - amount, 0)
  self.isAflame     = false;   self.flame   = math.max(self.flame   - amount, 0)
  self.game.particleManager:addParticleEffect("curing", self.position, 0, self)
  return is_afflicted
end
-------------------------------------------------------------------------------------------
function CActor:cureEffect(effect, amount) -- The effect is usually "cure_rot" etc.
  amount = amount or 1

  local done = false
  if effect ~= nil then                           -- if there is an effect
    local string = G_Globals.cureText[effect]    -- check if it's one of the main curatives by seeing if there's a string for it
    local status_type
    local status_value
    if string ~= nil then
      -- if there is..
      local status = G_Globals.cureStates[effect]  -- get the tuple of status {"isMad", "madness"}
      status_type = status[1]               -- "isMad"
      status_value = status[2]              -- "madness"

      if self[status_type] or self[status_value] > 0
      or G_Globals.statusChangeNeverOccurs[effect] then -- E.g. poison does NOT cause isPoisoned, because it acts instantaneously!
        self[status_type] = false
        self[status_value] = math.max(self[status_value] - amount, 0)
        self:addText(string)
        done = true
      end

      -- Check if there's a secondary use for potions: mostly used to give potions 'Torpor' status.
      status_type = status[3]               -- "isMad"
      status_value = status[4]              -- "madness"
      if status_type and status_value then
        if self[status_type] or self[status_value] > 0
        or G_Globals.statusChangeNeverOccurs[effect] then -- E.g. poison does NOT cause isPoisoned, because it acts instantaneously!
          self[status_type] = false
          self[status_value] = math.max(self[status_value] - amount, 0)
          done = true
        end
      end
    end
  end

  if effect == "cure_flame" then
    self:alterStatusEffectFractionAndReturnIfAffected("wet", 2, true) -- Make the character wet, regardless of circumstances
    done = true
  end

  return done
end

---------------------------------------------------------------------------------------------
function CActor:hitWithSpecialAttackType(use_fx, amount, attacker_id, fine)
  local is_nasty = false
  if use_fx == "basic" then
    is_nasty = true
  elseif use_fx == "poison" then
    if self.actorData.poisonDef < 100 then
      self:poisonMe(self.health * G_Globals.thrownPoisonPotionHealthReductionFraction)
    else
      self.actorManager.game:addRisingTextToActorWithID(self.ID, "免疫！", colourList[WHITE], nil, nil, nil, "potionPoison")
      self.actorManager.game:addText(self:getCapitalisedDisplayName() .. "對{col1}中毒{white}{col1}免疫{white}！")
    end
    is_nasty = true
  elseif use_fx == "spikes" then
    self:hitBySpikes(attacker_id)
    is_nasty = true
  elseif use_fx == "oil" then
    self:alterStatusEffectFractionAndReturnIfAffected("oily", 1)
    is_nasty = true
  elseif G_Globals.statusNameToStatus[use_fx] then
    self:alterStatusEffectFractionAndReturnIfAffected(use_fx, 1)
    is_nasty = true
  elseif use_fx == "heal" then
    self:alterHealthAndDieIfAppropriate(amount); self.game.particleManager:addParticleEffect("healing", self.position, 0, self)
  elseif use_fx == "energy" then
    self:alterEnergy(amount); self.game.particleManager:addParticleEffect("energy", self.position, 0, self)
  else
    local s = tools.splitString(use_fx, "_") -- Splits an effect like "cure_rot" into
    local status = s[2]
    if use_fx == "cure_all" then
      self:cureAllEffects(amount)
    elseif G_Globals.statusNameToStatus[status] then
      self:cureEffect(use_fx, amount)
    end
  end

  -- If the potions have malicious effects, report the thrower!
  if is_nasty then
    local attacker = self.actorManager:getActorWithID(attacker_id)
    if attacker then
      local is_violent = true

      -- Stop puppeting if the floor under you explodes
      if attacker.isPlayer then
        if self.puppetTime > 0 then self.puppetTime = 1 end
      end

      if attacker.ID ~= self.ID then -- Stops things getting upset when you blow yourself up
        self.actorManager.actionClass.addComplexReactionsToAction(attacker, self, fine, is_violent, nil)
      end
    end
  end
end

---------------------------------------------------------------------------------------------
-- Take ONE kind of status effect damage and alter it
--- comment
--- @param effect string
--- @param fraction number
--- @param also_set_status boolean | nil
--- @param silent boolean | nil
--- @return boolean
function CActor:alterStatusEffectFractionAndReturnIfAffected(effect, fraction, also_set_status, silent, ignore_resistance)
  local old_is_blind = self.isBlind

  if not self.isCreature or self.isAway or self.isCorpse or self.isDead then return false end

  if effect == "wet" and self.actorData.isSwimming then return false end -- Swimming creatures do not get wet

--  if fraction == 0 then return false end
  local is_visible = self.actorManager.player and self:getIsVisibleToPlayer()

  if effect == "mad" and self.isAmberite then return false end

  -- Make swimming creatures immune to flame
  if not self.isShip and not self.isSailing then
    local data = CCellData.cellTypeArray[self.cellIndexUnderfoot]
    if data.root == "sea" and effect == "flame" then
      return false
    end
  end

  if not G_Globals.statusNameToStatus[effect] then
    return false
  end

  local rot_def, mad_def, stun_def, torpor_def, blind_def, bleed_def, flame_def, poison_def, wet_def = 0, 0, 0, 0, 0, 0, 0, 0, 0
  local thing_def = nil
  -- Deal with the player's armour AND the fact he might be a ship!
  if self.isPlayer then
    if not self.isShip then
      rot_def, mad_def, stun_def, torpor_def, blind_def, bleed_def, flame_def, poison_def, wet_def = CActions.actorManager.player:getAllStatusEffectDefStats()
    else
      thing_def = CActions.actorManager:getActorDataForActorType("ship_player")
    end
  else
    thing_def = self
  end

  -- If not a player, look at a thing's defs
  if thing_def then
    rot_def       = thing_def.rotDef or 0
    mad_def       = thing_def.madDef or 0
    stun_def      = thing_def.stunDef or 0
    torpor_def    = thing_def.torporDef or 0
    blind_def     = thing_def.blindDef or 0
    bleed_def     = thing_def.bleedDef or 0
    flame_def     = thing_def.flameDef or 0
    poison_def    = thing_def.poisonDef or 0
    wet_def       = thing_def.wetDef or 0
  end

  if ignore_resistance then
    rot_def       = 0
    mad_def       = 0
    stun_def      = 0
    torpor_def    = 0
    blind_def     = 0
    bleed_def     = 0
    flame_def     = 0
    poison_def    = 0
    wet_def       = 0
  end

  -- Check for immunity
  if fraction > 0 then
    local rising = nil

    if effect == "rot"      and rot_def     >= 100 then rising = "免疫腐敗！" end
    if effect == "mad"      and mad_def     >= 100 then rising = "免疫瘋狂！" end
    if effect == "stun"     and stun_def    >= 100 then rising = "免疫暈眩！" end
    if effect == "torpor"   and torpor_def  >= 100 then rising = "免疫遲緩！" end
    if effect == "blind"    and blind_def   >= 100 then rising = "免疫致盲！" end
    if effect == "bleed"    and bleed_def   >= 100 then rising = "免疫流血！" end
    if effect == "flame"    and flame_def   >= 100 then rising = "免疫火焰！" end
    if effect == "poison"   and poison_def  >= 100 then rising = "免疫中毒！" end
    if effect == "wet"      and wet_def     >= 100 then rising = "" end

    if rising and not silent then
      if rising ~= "" then
        if self.actorType ~= "ship_player" then
          self.game:addRisingTextToActorWithID(self.ID, rising, G_SecondaryColour, 0, nil, nil, effect)
        end
      end
      return true -- Exit, as you are immune!
    end

    -- Reduce by resistance level of creatures
    -- Scale the fraction by the reciprocal of the total defense against that stat
    -- This was originally at 15, but we are now treating it as a percentile (out of 100)
    if effect == "rot"      then fraction = math.lerp(fraction, 0, math.clamp(rot_def     / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "mad"      then fraction = math.lerp(fraction, 0, math.clamp(mad_def     / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "stun"     then fraction = math.lerp(fraction, 0, math.clamp(stun_def    / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "torpor"   then fraction = math.lerp(fraction, 0, math.clamp(torpor_def  / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "blind"    then fraction = math.lerp(fraction, 0, math.clamp(blind_def   / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "bleed"    then fraction = math.lerp(fraction, 0, math.clamp(bleed_def   / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "flame"    then fraction = math.lerp(fraction, 0, math.clamp(flame_def   / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "poison"   then fraction = math.lerp(fraction, 0, math.clamp(poison_def  / G_Globals.maxTotalArmourStatusChangeDefence)) end
    if effect == "wet"      then fraction = math.lerp(fraction, 0, math.clamp(wet_def     / G_Globals.maxTotalArmourStatusChangeDefence)) end

    -- You catch fire more easily if oily, and less easily when wet
    if effect == "flame" then
      if self["isOily"] or self.actorData.isHighlyFlammible then
        if not self["isAflame"] then
          fraction = 1

          if self.isPlayer then
            self.actorManager.game:addText("你身上的{col2}油脂{white}{col2}著火了{white}！")
          elseif self:getIsVisibleToPlayer() then
            self.actorManager.game:addText("覆蓋在" .. self:getCapitalisedDisplayName() .. "身上的{col1}油脂{white}{col1}著火了{white}！")
          end
        end
      elseif self["isWet"] and not self["isAflame"] then
        self["isWet"] = false -- Burn off the wetness status immediately
        fraction = 0

        local NO_SPAM = true
        if self.flame == 0 then
          if self.isPlayer then
            self.actorManager.game:addText("你處於{col1}潮濕{white}狀態，撲滅了{col1}火焰{white}！", NO_SPAM)
          elseif self:getIsVisibleToPlayer() then
            self.actorManager.game:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white}處於{col2}潮濕{white}狀態，撲滅了{col2}火焰{white}！", NO_SPAM)
          end
        end
      elseif self["wet"] and self["wet"] > 0 then -- If you're on fire, burn off that water quickly
        self:alterStatusEffectFractionAndReturnIfAffected("wet", -0.02)
        if self["wet"] > 0 and fraction > 0 then
          local NO_SPAM = true
          if self.isPlayer then
            self.actorManager.game:addText("你處於{col1}潮濕{white}狀態，減弱了{col1}火焰{white}！", NO_SPAM)
          elseif self:getIsVisibleToPlayer() then
            self.actorManager.game:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white}處於{col2}潮濕{white}狀態，減弱了{col2}火焰{white}！", NO_SPAM)
          end
        end
      end
    end

    -- You rot more easily when wet
    if effect == "rot" then
      if self["isWet"] then
        fraction = 1
      end
    end
  end

  self[effect] = math.clamp(self[effect] + fraction, 0, 1)

  -------------------------------------------------------
  -- Make mushrooms happen on rotted things
  if not self.actorManager.game:isWorldOutside() and is_visible and self["isRotting"] then
    if self.tickCount % G_Globals.ticksPerMushroomSporeOnRottingActors == 1 then
      local vector = CVector(0, -0.75)
      local ang = tools.random() * 360
      vector:rotate(ang)
      vector = vector + self.drawPosition
      self.actorManager.game:addRotSporeAtXYWithAngle(vector.x, vector.y, ang)
    end
  end
  -------------------------------------------------------
  -- Flag this so we don't reduce next time
  if self.isPlayer and fraction > 0 then
    self.actorManager.game:getPlayerStats().recentStatusIncreases[effect] = G_Globals.playerstatusEffectReductionDelay
  end

  -- If this is enough to infect you, then flag it
  local status_change_name = G_Globals.statusNameToStatus[effect]

  if fraction > 0 then
    if is_visible then
      local rising = nil
      if effect == "rot"      and rot_def > 0     then rising = "腐敗抗性！" end
      if effect == "mad"      and mad_def > 0     then rising = "瘋狂抗性！" end
      if effect == "stun"     and stun_def > 0    then rising = "暈眩抗性！" end
      if effect == "torpor"   and torpor_def > 0  then rising = "遲緩抗性！" end
      if effect == "blind"    and blind_def > 0   then rising = "致盲抗性！" end
      if effect == "bleed"    and bleed_def > 0   then rising = "流血抗性！" end
      if effect == "flame"    and flame_def > 0   then rising = "火焰抗性！" end
      if effect == "poison"   and poison_def > 0  then rising = "中毒抗性！" end
      if effect == "wet"      and wet_def > 0     then rising = "潮濕抗性！" end

      if rising and not silent then
        self.game:addRisingTextToActorWithID(self.ID, rising, G_SecondaryColour, 0, nil, nil, effect)
      end

      if rising and self.isPlayer then
        local str = G_Globals.statusToTrapName[effect]
        if str then
          if effect == "rot" and self.game:isWorldOutside() then
            str = "腐敗菇"
          end

          local old_str = self.game:getMostRecentText()
          str = "你抵抗了{col1}" .. str .. "{white}的效果！"
          if old_str ~= str then
            self.game:addText(str)
          end
        end
      end
    end
  end

  if self[effect] >= 1 then
    if not self[status_change_name] then
      self[status_change_name] = true

      if self.isPlayer then
        if status_change_name ~= "isPoisoned" and status_change_name ~= "isDeathly" then
          self.game:tutorial("status_effect")
        end

        if self[status_change_name] then
          self.game:tutorial(status_change_name)
        end
      end

      if status_change_name == "isBleeding" then
        self.game.particleManager:addParticleEffect("huge_blood", self.position, 0, self);
        G_playSFXRSound("bloodloss", self.actorManager:getVolumeOfSoundFromActor(self))
      end

      if status_change_name == "isPoisoned" then
        self.game.particleManager:addParticleEffect("poison", self.position, 0, self);
        G_playSFXRSound("bloodloss", self.actorManager:getVolumeOfSoundFromActor(self))
        local BYPASS_POISE = true
        local DO_NOT_DIE = true
        self:alterHealthAndDieIfAppropriate(-self.health * G_Globals.statusPoisonHealthFractionLost, nil, nil, BYPASS_POISE, DO_NOT_DIE) --  * blood_frac) <-- add this if you want it to become less over time
        self.isPoisoned = false
        self.poison = 0
        if self.isPlayer and self.health <= 0 then self.game:setDeathCauseString("中毒致死!") end
      end

      if status_change_name == "isDeathly" then
        self.game.particleManager:addParticleEffect("poison", self.position, 0, self);
        G_playSFXRSound("deathly", self.actorManager:getVolumeOfSoundFromActor(self))
        local BYPASS_POISE = true
        local DO_NOT_DIE = true

        -- You should never die of Deathly Sickness
        local f = math.floor(self.health * G_Globals.statusDeathlyHealthFractionLost)
        if f > 0 then
          self:alterHealthAndDieIfAppropriate(-f, nil, nil, BYPASS_POISE, DO_NOT_DIE)
        end
        self.isDeathly = false
        self.deathly = 0
      end

      if self.isPlayer then
        if not silent then
          self:addText("你陷入了{col1}" .. G_Globals.statusNameToDescription[effect].noun .. "{white}狀態。")
          self.game:addRisingTextToActorWithID(self.ID, "你陷入了" .. G_Globals.statusNameToDescription[effect].noun .. "狀態！", colourList[WHITE])
        end
        self.game:processAchievement(effect, 1)

        if effect == "blind" then
          self.game:updatePlayerViewDistance()
          self.game:updateLightDistance()
          self.game.forceFOVRecalculation = true
          self:removeAllGazeLinksOnMe()
        end
      else
        if is_visible then
          if not silent then
            local noun = G_Globals.statusNameToDescription[effect].noun
            if noun then
              self:addText("{col1}" .. self:getCapitalisedDisplayName()  .. "{white}陷入了{col1}" .. noun .. "{white}狀態。")
              self.game:addRisingTextToActorWithID(self.ID, tools.firstToUpper(G_Globals.statusNameToDescription[effect].noun) .. "！", colourList[WHITE])
            end
          end
        end
      end
    end
  else
    if self.isPlayer and fraction > 0 then
      self.game:tutorial("status_risk")
    end
  end

  self:updateStatusEffects(0)

  if also_set_status then
    self[status_change_name] = true
  end

  if old_is_blind ~= self.isBlind then
    self.game.forceFOVRecalculation = true

    if self.isPlayer and self.isBlind and self.actorManager.game:isDedicatedToGod("blindAngels") then
      self.actorManager.game:addText("{col1}天使{white}賜予了你{col1}生命視界{white}！")

      local time_cost_of_casting = CActions.data["life_sight"].timeCost -- Offset the cost of casting
      self:startLifeSight(G_Globals.baseLifeSightTime + time_cost_of_casting)
    end
  end

  return fraction > 0
end

---------------------------------------------------------------------------------------------
function CActor:getXY()
  return self.position.x, self.position.y
end

---------------------------------------------------------------------------------------------
-- The actor is attempting to move in this direction
-- If there's an action to be performed, perform it and return if you've already added to the action counter
function CActor:prepareToMoveByXYAndReturnActionTypeAndTarget(x,y)
  local action = nil

  local new_x, new_y = self.position.x + x, self.position.y + y
  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed (new_x, new_y)
  ------------------------------------------------------
  -- Now check what we've bumped into
  local actor_blocking_move = self.actorManager:getCreatureBlockingPosition({x = new_x, y = new_y})
  if actor_blocking_move then
    if self.isSailing and self.actorManager.game:isWorldOutside() then
      if actor_blocking_move.actorType == "trader_outside" then
        return "bump" -- Bumping a creature on the overworld in a ship
      end

      if not actor_blocking_move.isShip then
        goto skip
      end
    end

    -- Bump your puppet
    if actor_blocking_move.puppetTime > 0 and self.isPlayer then
      if actor_blocking_move:isEnemy(self) and self.actorManager.game.safetyModeOn == false then

      else
        tools.log(LOG_NAME, G_FixedFrame .. " - " .. self.actorType .. " bumping a puppet " .. actor_blocking_move.actorType .. " ID: " .. self.ID .. "->" .. actor_blocking_move.ID)
        return "bump" -- Bumping a puppet
      end
    end

    -- Villagers may flee past their attacker
    if self.grievance > 0 or self:isFleeing() then
      tools.log(LOG_NAME, G_FixedFrame .. " - " .. self.actorType .. " swapping with " .. actor_blocking_move.actorType .. " ID: " .. self.ID .. "->" .. actor_blocking_move.ID)
      self:swap(actor_blocking_move)
      return "swap"
    end

    action = self:bumpIntoCreatureAndReturnActionUsed(actor_blocking_move)
    if action then
      if action == "swap" then
        --       log(LOG_NAME, gFixedFrame .. " - " .. self.actorType .. " combat-swapping with " .. actor_blocking_move.actorType .. " ID: " .. self.ID .. "->" .. actor_blocking_move.ID)
        self:swap(actor_blocking_move)
        return "swap"
      end

      if action ~= "move"  then
        return action, actor_blocking_move
      end
    end
  end

  ::skip::
  ------------------------------------------------------
  local in_map = self.map:isPositionInMapXYZeroIndexed(cx, cy)
  if in_map then
    if actor_blocking_move == nil then
      action = self:interactWithMapCellAtMapPositionXYZeroIndexed(cx, cy)
      if action then
        return action
      end
    end

    if self:isCooldownFinished("move") then
      if self:canMoveByXY(x, y) then
        self.moveFraction = 0
        self.oldPosition:setWithVector(self.position)
        self.velocity:set(x, y)
        return "move"
      end

      -- Look for an interactible object
      if self.isPlayer then
        local list = self.game:getTriggerDictionaryOnLevelAtXYZeroIndexed(new_x, new_y)
        if list ~= nil then
          for _, trigger_data in pairs(list) do
            if trigger_data.action == "playerStart" and trigger_data.data == "dungeon7-01" then
--              local props = self.game.speechArea.properties

              if G_isDXVersion then
                self.game:addRisingTextToActorWithID(self.ID, "!", colourList[WHITE])
                self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(cx, cy, "bigEggOpen")
                self.game.particleManager:addParticleEffect("revealed", CVector(new_x, new_y))
                self.game:addText("你發現了一座地城：{col1}巨蛋{white}！")
                G_startScreenShakeTimeAndPower(5, 20)
                G_playSFXRSound("dust", 1)
              else
                G_startScreenShakeTimeAndPower(0.2, 20)
                self.game:addRisingTextToActorWithID(self.ID, "?", colourList[WHITE])
                self.game:addText("石頭微微動了一下便停住了。")
                self.game:addText("你聽見微風中飄來「{col1}迪艾爾希{white}」這幾個字。")
                G_playSFXRSound("error", 1)
              end
              return "bump" -- Bumping the secret dungeon
            end


            if trigger_data.action == "sign" then
              self:addPostponedAction("read",  tools.convertTableToString(trigger_data.data))
              return nil
            end

            if trigger_data.action == "book" then
              self:addPostponedAction("read",  tools.convertTableToString(trigger_data.data)) -- the data is the title of the book
              self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(cx, cy, "bookshelfSearched")
              self.actorManager.game:addToUniqueItemTriggerIDsCollected(trigger_data.ID)
              return "bump" -- Bumping a bookshelf
            end

            if self.map:getRootAtMapXYZeroIndexed(cx, cy) == "bookshelf" then
              if trigger_data.action == "container" then
                if trigger_data.data == "lore" then
                  local s = G_Strings.lore
                  local str = "你翻開一本書，卻只見文字閃爍了一下便隨即消失：\n\n{col2}" .. tools.decayString(tools.getRandomArrayEntryUsingToolRandom(s), 0.1)
                  self.game.alertBox:setActive(str, nil, nil, 400)
                elseif trigger_data.data == "spell" then
                  local s = G_Strings.spell
                  local key = tools.getRandomKeyAndEntryUsingToolRandom(s)
                  self:addPostponedAction("read",  key)
                else
                  if self:collectPickupTriggerAtWorldXY(cx, cy) then
                  else
                    self.game:addRisingTextToActorWithID(self.ID, "沒有什麼特別的東西", colourList[WHITE])
                  end
                end
              else
                self.game:addRisingTextToActorWithID(self.ID, "沒有什麼特別的東西", colourList[WHITE])
              end
              self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(cx, cy, "bookshelfSearched")
              return "bump" -- Bumping a bookshelf
            end
          end
        end
      end

      if self.isPlayer and self:closeDoorInDirectionXYIfPossible(x, y) then
        return "close"
      end

      if self:isCooldownFinished("bump") then
        return "noisy_bump" -- Note that this is what happens if two ships are facing each other and there is zero space between!
      end
    end
  end
  return "wait"
end



---------------------------------------------------------------------------------------------
function CActor:removeAllGazeLinksOnMe()
  local to_me = self:getLinksToMe()
  for i = #to_me, 1, -1 do
    local l = to_me[i]
    local link_data = G_Globals.LinkEffectData[l.linkType]
    if link_data.isLOS then
      self.game.tileScreenManager:killLink(l)
    end
  end

end
---------------------------------------------------------------------------------------------
function CActor:closeDoorsAroundXYIfPossible()
  local map   = self.map

  local closed = false

  for _, dir_xy in ipairs(tools.aroundNESW) do
    local x = dir_xy[1]
    local y = dir_xy[2]

    -- First check if we're trying to bump into a wall (which is how we close doors)
    local nx, ny    = map:convertWorldXYToMapXYZeroIndexed(self.position.x + x, self.position.y + y)
    local cell      = self.map:getCellXYZeroIndexed(nx, ny)
    local cell_data = CCellData.cellTypeArray[cell.typeIndex]

    local c = self.actorManager:getCreatureOrBlockPositionAtWorldXY(nx, ny)
    if not c then c = self.actorManager:getCorpseAtWorldXY(nx, ny) end
    if not c then c = self.actorManager.game:getObjectAtWorldXY(nx, ny) end
    if not c then
      local change = CCellData.doorClose[cell_data.name]
      if CCellData.cellIsDoor[cell_data.name] and change then
        closed = true
        map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(nx, ny, change)
        cell.doorAndGateOpenTime = -G_Globals.timeDoorCannotBeOpenedAfterBeingShut -- 0 means 'no open time' i.e. closed, -1 means 'do not allow this to be opened for a turn'
      end
    end
  end

  if closed then
    G_playSFXRSound("door", self.actorManager:getVolumeOfSoundFromActor(self))
  end
end

---------------------------------------------------------------------------------------------
function CActor:closeDoorInDirectionXYIfPossible(x, y)
  local map   = self.map
  local dir   = tools.getNESWDirFromXY(x, y)

  -- First check if we're trying to bump into a wall (which is how we close doors)
  do
    local nx, ny    = map:convertWorldXYToMapXYZeroIndexed(self.position.x + x, self.position.y + y)
    local cell      = self.map:getCellXYZeroIndexed(nx, ny)
    local cell_data = CCellData.cellTypeArray[cell.typeIndex]
    if not CCellData.isWall[cell_data.name] and not (cell_data.name == "treeSingle" or cell_data.name == "deadTreeSingle") then
      return false
    end
  end

  local dirs = {}
  dirs[1] = dir
  dirs[2] = dirs[1] + 1; if dirs[2] > 4 then dirs[2] = 1 end

  for _, dir_index in ipairs(dirs) do
    local dir_xy = tools.around4Diagonal[dir_index]
    local nx = self.position.x + dir_xy[1]
    local ny = self.position.y + dir_xy[2]

    local cx, cy = map:convertWorldXYToMapXYZeroIndexed(nx, ny)

    local c = self.actorManager:getCreatureOrBlockPositionAtWorldXY(nx, ny)
    if not c then c = self.actorManager:getCorpseAtWorldXY(nx, ny) end
    if not c then c = self.actorManager.game:getObjectAtWorldXY(nx, ny) end

    if c then
      goto skip
    end

    local cell    = self.map:getCellXYZeroIndexed(cx, cy)
    assert(cell, "No cell at: " .. cx .. ", " .. cy)

    local cell_data = CCellData.cellTypeArray[cell.typeIndex]
    local change = CCellData.doorClose[cell_data.name]
    if CCellData.cellIsDoor[cell_data.name] and change then
      map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(cx, cy, change)
      G_playSFXRSound("door", self.actorManager:getVolumeOfSoundFromActor(self))
      cell.doorAndGateOpenTime = -G_Globals.timeDoorCannotBeOpenedAfterBeingShut -- 0 means 'no open time' i.e. closed, -1 means 'do not allow this to be opened for a turn'
      return true
    end

    ::skip::
  end
  return false
end

---------------------------------------------------------------------------------------------
function CActor:addPostponedAction(action, data)
  self.postponedAction = action
  self.postponedData = data
end
---------------------------------------------------------------------------------------------
function CActor:canSwapWith(other)
  -- Check if the two creatures can literally swap based on navigation data underneath each one

  if other.cannotBeWalkedOver or self.cannotBeWalkedOver then return false end

  local closed_doors_block        = true
  local breakables_do_not_block   = false
  local no_travel_out_out_bounds  = true
  local ignore_creatures          = true

  if not other:canTraverseWorldXY(self.position.x, self.position.y, closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures) then
    return false
  end

  if not self:canTraverseWorldXY(other.position.x, other.position.y, closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures) then
    return false
  end

  return true
end
---------------------------------------------------------------------------------------------
function CActor:bumpIntoCreatureAndReturnActionUsed(creature)
  -- Move from land onto a ship, or from one friendly ship to another
  if self.isPlayer and creature.actorType == "ship_player" then
    -- If you don't have the deed to the ship, stop the player boarding
    if creature.isUnclaimed and (not self:findInventoryObjectWithName("ship_title") and not self:findInventoryObjectWithName("fake_ship_title")) then
      self.game:openAlertBox("你沒有這艘船的{col1}所有權狀{white}，被魁梧的守衛趕了回來。", nil, nil, 420)
      if not self.isSailing then
        return "bump"
      else
        return "wait"
      end
    end

    if self.isSailing and self.game:isWorldOutside() then
      self:exitPlayerShip()
    end

    if not self.isSailing and creature.isBeingBoarded then
      return "combatZoom"
    end

    -- Allow the player to move onto the ship and board it!
    return "move"
  end
  -- END of ship code

  -- Attack a creature from the ship
  if CActions.game:isWorldOutside() and self.isSailing and self.isPlayer then
    if not creature.isSailing then
      -- This allows a player leaving a boarded ship to run away and automatically move to shore, even if there's an enemy there
      if creature.actorData.noZoom then
        return "bump"
      end

      if creature:isLocationWalkable(creature.position.x, creature.position.y) then
        LogInfo("Player exiting ship and attacking monster")
        self:exitPlayerShip() -- Exit the ship and then attack as normal
      else
        LogInfo("Player staying on ship and attacking monster")
      end

      return "combatZoom"
    else -- Attack a ship from the ship
      LogInfo("Player ship attacking ship")
      return "combatZoom"
    end
  end
  -- End of attacking creatures from the ship

  -- Deal with bumping into things while sailing
  if self.isPlayer and self.isSailing and self.game:isWorldOutside() then
    return "wait"
  end

  if not self.isPlayer and creature.actorType == "ship_player" and not self.isFlying then
    return "wait"
  end

  if not self.isPlayer and creature.isPlayer == false and creature.actorType == "ship_player" then
    return "wait"
  end

  if self.game:isWorldOutside() then
    if not self.isSailing and creature.isShip and self.faction ~= creature.faction then
      self.game:addRisingTextToActorWithID(self.ID, "無法登上敵方船隻", colourList[WHITE], nil, nil, nil, "BOARD")

      return "wait"
    elseif self.actorType ~= "trader_outside" and (creature.faction ~= self.faction) then
      -- Deal with the case where you can't be attacked and can't move away from the tile, but something nearby wants to attack you
      if self.isPlayer and not self.isSailing and not creature.isShip and self:isCurrentTileIllegalToAttack() and self:canSwapWith(creature) then
        return "combatZoom"
      end

      return "move"
    else
      return "wait"
    end
  end

  -- Never attack something you have charmed
  if creature.charmedByID ~= nil and creature.charmedByID == self.ID then
    if self.isPlayer and not self.safetyModeOn then
      local action = self:getValidMeleeAction(creature)
      if action ~= "wait" then
        return action
      end
    end

    if self:canSwapWith(creature) then
      return "swap"
    else
      return "bump"
    end
  end

  -- If this is an enemy
  if creature.faction ~= self.faction or (self.isPlayer and self.game.safetyModeOn == false) or (self.puppetTime > 0) then
    local action = self:getValidMeleeAction(creature)
    if action then
      return action
    end

    if self.game:isWorldOutside() then
      return "combatZoom"
    end

    -- If this thing I am going to bump into is NOT the player
  elseif not creature.isPlayer and not creature.cannotBeWalkedOver then
    if creature:isFriend(self) then -- If an ally
      local can_swap = self.isPlayer or (self.hasBeenSwapped >= creature.hasBeenSwapped)

      if can_swap then -- A kludge to stop creatures constantly swapping positions with each other
        self.hasBeenSwapped     = 30
        creature.hasBeenSwapped = 20
        if self:canSwapWith(creature) then
          return "swap"
        end
      end
    else -- An enemy!
      if self.isPlayer and self.game.safetyModeOn then
        self:addText("{col2}按 {white}'" .. G_Globals.keySafetyMode:upper() .. "'{col2} 關閉{white}安全模式{col2}即可攻擊友方單位。")
        G_playSFXRSound("error")
      end

      return "bump"
    end
  end

  return "wait"
end

---------------------------------------------------------------------------------------------
function CActor:forceToXY(x, y)
  local world_data = self.game:getCurrentWorldData()
  if world_data.isOverworld then
    x = math.clamp(x, 8, world_data.width-9)
    y = math.clamp(y, 8, world_data.height-9)
  else
    x = math.clamp(x, world_data.minX, world_data.maxX)
    y = math.clamp(y, world_data.minY, world_data.maxY)
  end

  local old_map_x, old_map_y  = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  if self.isTileBlocker then
    self:clearNavigationCostAtMapXY(old_map_x, old_map_y)
  end

  self.actorManager:removeCreatureFromCreaturesAtXY(self, self.position.x, self.position.y)
  self.position:set(x,y)
  self.actorManager:addCreatureToCreaturesAtXY(self, self.position.x, self.position.y)

  self.moveFraction = 1
  self.oldPosition:setWithVector(self.position)
  self.drawPosition:setWithVector(self.position)

  if self.isPlayer then
    local old_camera_x = G_Globals.cameraPosition.x
    local old_camera_y = G_Globals.cameraPosition.y
    self.map:copyMapChunksToImage(self.game.mapDataImage, old_camera_x, old_camera_y)
    self.game:snapCameraToXY(self.position.x, self.position.y)
  end

  local map_x, map_y  = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  self.positionInChunk:set(map_x, map_y)

  if self.isPlayer then
    self.game:loadNearbyChunksAndDumpToMap()
  end

  if self.isTileBlocker then
    self:setBlockWorldPosition(self.position)
    self:blockNavigationAtMapXYIfNeeded(map_x, map_y)
  end
end

---------------------------------------------------------------------------------------------
function CActor:swap(target)
  local x, y = self.position.x, self.position.y
  local tx, ty = target.position.x, target.position.y

--  print("Swapping: " .. x .. "," .. y .. "=>" .. tx .. "," .. ty)

  self:moveTo(tx, ty)
  self:clearNavSteps()
  target:moveTo(x, y)
  target:clearNavSteps()
  if self.isPlayer and not self.isSailing then
    G_playSound("footstep", 1, G_Globals.footstepVolume)
    CActions.game:increasePlayerFunStat("stepsTaken", 1)
  end
end

---------------------------------------------------------------------------------------------
function CActor:walkOver(target)
  local tx, ty = target.position.x, target.position.y
  self:moveTo(tx, ty)
  self:clearNavSteps()
end



---------------------------------------------------------------------------------------------
function CActor:nudge(x, y)
  local tx, ty = self.position.x, self.position.y
--  print("Swapping: " .. x .. "," .. y .. "=>" .. tx .. "," .. ty)

  self:moveTo(tx + x, ty + y)
  self:clearNavSteps()
  if self.isPlayer and not self.isSailing then
    G_playSound("footstep", 1, G_Globals.footstepVolume)
  end
end

---------------------------------------------------------------------------------------------
function CActor:moveTo(x, y)
  local old_map_x, old_map_y  = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)

  self.actorManager:removeCreatureFromCreaturesAtXY(self, self.position.x, self.position.y)
  self.position:set(x,y)
  self.actorManager:addCreatureToCreaturesAtXY(self, self.position.x, self.position.y)
  self.moveFraction = 0

  local mx, my  = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  self.positionInChunk:set(mx, my)

  if self.isTileBlocker then
    self:clearNavigationCostAtMapXY(old_map_x, old_map_y)
    self:blockNavigationAtMapXYIfNeeded(mx, my)
    self:setBlockWorldPosition(self.position)
  end

  self:updateTerrainStatusChanges(0)
end
---------------------------------------------------------------------------------------------
-- Overrides the normal movement shown
function CActor:moveInJump()
  self.warp = true
end

---------------------------------------------------------------------------------------------
function CActor:teleportTo(x, y, snap)
  self:moveTo(x, y)

  if not snap then
    self.warp = true
  else
    self.drawPosition.x = self.position.x
    self.drawPosition.y = self.position.y
    self.moveFraction = 1
  end

  if self.isPlayer then
    self.game.forceFOVRecalculation = true
  end
  self:clearNavSteps()
end

------------------------------------------------------------------------------------
function CActor:getTeleportableNavigableCellsAtRange(actor, w)
  if actor == nil then actor = self.target end
  if actor == nil then actor = self.actorManager.player end
  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x,  self.position.y)
  if G_CreaturesBlockNav then
    self:clearNavigationCostAtMapXY(map_x, map_y)
  end

  local all_cells = {}
  local cells = tools.getEdgePositionsOfSquare(actor.position.x - w, actor.position.y - w, actor.position.x + w, actor.position.y + w)
  for _, v in ipairs(cells) do
    local dx = math.abs(self.position.x - v.x)
    local dy = math.abs(self.position.y - v.y)

    if dx >= 2 or dy >= 2 then
--        print("Considering: " .. v.x .. ", " .. v.y .. " Currently at: " .. self.position.x .. ", " .. self.position.y )
      local closed_doors_block      = true
      local breakables_do_not_block = false
      local no_travel_out_of_bounds = true
      local ignore_creatures = false
      if self:canSeeXY(v.x, v.y) and self:canTraverseWorldXY(v.x, v.y, closed_doors_block, breakables_do_not_block, no_travel_out_of_bounds, ignore_creatures) then
        if self:canNavigateToWorldXY(v.x, v.y) then
          all_cells[#all_cells + 1] = v
        end
      end
    end
  end

  self:blockNavigationAtMapXYIfNeeded(map_x, map_y)
  return all_cells
end
------------------------------------------------------------------------------------
function CActor:getNavigableCellsAtRange(actor, w)
  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x,  self.position.y)
  if G_CreaturesBlockNav then
    self:clearNavigationCostAtMapXY(map_x, map_y)
  end

  local all_cells = {}
--  for w = min, max do
  local cells = tools.getEdgePositionsOfSquare(actor.position.x - w, actor.position.y - w, actor.position.x + w, actor.position.y + w)
  for _, v in ipairs(cells) do
    local dx = math.abs(self.position.x - v.x)
    local dy = math.abs(self.position.y - v.y)

    if dx >= 2 or dy >= 2 then
--        print("Considering: " .. v.x .. ", " .. v.y .. " Currently at: " .. self.position.x .. ", " .. self.position.y )
      local closed_doors_block = true
      local breakables_do_not_block = false
      local no_travel_out_of_bounds = true
      if self:canSeeXY(v.x, v.y) and self:canTraverseWorldXY(v.x, v.y, closed_doors_block, breakables_do_not_block, no_travel_out_of_bounds) then
        if self:canNavigateToWorldXY(v.x, v.y) then
          all_cells[#all_cells + 1] = v
        end
      end
    end
--    end
  end

  self:blockNavigationAtMapXYIfNeeded(map_x, map_y)
  return all_cells
end

---------------------------------------------------------------------------------------------
function CActor:getNavigableCellsNESWAround(actor)
  local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x,  self.position.y)
  if G_CreaturesBlockNav then
    self:clearNavigationCostAtMapXY(map_x, map_y)
  end

  local all_cells = {}
  for i, dir_xy in ipairs(tools.aroundNESW) do
    local x = math.abs(actor.position.x + dir_xy[1])
    local y = math.abs(actor.position.y + dir_xy[2])

    local closed_doors_block = true
    local breakables_do_not_block = false
    local no_travel_out_of_bounds = true
    if self:canSeeXY(x, y) and self:canTraverseWorldXY(x, y, closed_doors_block, breakables_do_not_block, no_travel_out_of_bounds) then
      if self:canNavigateToWorldXY(x, y) then
        all_cells[#all_cells + 1] = {x = x, y = y}
      end
    end
  end

  self:blockNavigationAtMapXYIfNeeded(map_x, map_y)
  return all_cells
end


---------------------------------------------------------------------------------------------
function CActor:canNavigateToWorldXY(x, y)
  local mx1, my1 = self:getMapXYZeroIndexed()
  local mx2, my2 = self.map:convertWorldXYToMapXYZeroIndexed(x, y)

  return self.map:getNavPathFromXYToXY(self.navigator, mx1, my1, mx2, my2, self) ~= nil
end

---------------------------------------------------------------------------------------------
function CActor:getPathAndLengthToWorldXY(x, y)
  local mx1, my1 = self:getMapXYZeroIndexed()
  local mx2, my2 = self.map:convertWorldXYToMapXYZeroIndexed(x, y)
  local path, len = self.map:getNavPathFromXYToXY(self.navigator, mx1, my1, mx2, my2, self)
  return path, len
end

---------------------------------------------------------------------------------------------
-- This is data we use to set up the creature an Overworld creature marker turns into
function CActor:setMonsterGroupNameThisTurnsIntoOnContact(group_name)
  self.monsterGroupThisTurnsInto = group_name
  local group_data        = self.actorManager:getMonsterGroupWithName(group_name)

  self.isTileBlocker      = true
  if self.isTileBlocker then self:setBlockWorldPosition(self.position) end

  self.directions           = group_data.directions         or 2

  self.isShip = group_data.isShip

  if self.isShip then self.isSailing = true end

  if not self.isShip then
    self.sightDistance        = group_data.sight      or 1
    self.smellDistance        = group_data.smell      or 1

    self.isWalking            = group_data.isWalking          or false
    self.isSwimming           = group_data.isSwimming         or false
    self.isFlying             = group_data.isFlying           or false

    self.oldIsFlying          = self.isFlying
    self.oldIsWalking         = self.isWalking
    self.oldIsSwimming        = self.isSwimming
    self.faction              = group_data.faction           or "enemy"
    self.animation = tools.deepcopy(group_data.anims)
    self:setAnimationSpeed(group_data.animDelay)
    self.displayName          = group_data.name
    self.capitalisedDisplayName   = tools.firstToUpper(self.displayName)
    self.isMover = group_data.moveSpeed ~= nil and group_data.moveSpeed > 0
  end

  if group_data.isAmberite then
    self.smellDistance = 3
    self.isAmberite = true
  end

  self.navigator = self:getNavigatorIfApplicable()
--  self.isCreature           = true
end

---------------------------------------------------------------------------------------------
-- Key 'bump' into creature routine
---------------------------------------------------------------------------------------------
--[[function CActor:canPerformMelee()
  if self.actorData.meleeActions ~= nil and #self.actorData.meleeActions > 0 then
    for i, v in ipairs(self.actorData.meleeActions) do
      if self.game:isSkillUsableByActorAndCooledDown(v, self) then
        return true
      end
    end
  end
  return false
end]]

---------------------------------------------------------------------------------------------
function CActor:reduceEnergy(n)
  self:alterEnergy(-n)
end


---------------------------------------------------------------------------------------------
function CActor:alterEnergy(n)
  self.energy = self.energy + n
  self.energy = math.clamp(self.energy, 0, self.maxEnergy)

  if self.isPlayer then
    local player_stats = self.game:getPlayerStats()
    player_stats.currentAttributes.energy  = self.energy
    player_stats.energy                    = self.energy
  end
end

---------------------------------------------------------------------------------------------
function CActor:addCooldown(s, t)
  if not t or t < 0 then return end
--  if self.cooldowns[s] == nil then print(s ..  ": No cooldown to begin.") end
  self.cooldowns[s] = t
--  if self.cooldowns[s] == nil then print(s .. ": Cooldown after:" .. self.cooldowns[s]) end
end

---------------------------------------------------------------------------------------------
function CActor:getAngleToOther(other)
  return self.position:angleTo(other.position)
end
---------------------------------------------------------------------------------------------
function CActor:getAngleToPosition(position)
  return self.position:angleTo(position)
end

---------------------------------------------------------------------------------------------
function CActor:updateRainEffect(tick, rain)
  local also_set_status = false
  local silent = true
  if self.isSwimming and not self.isWalking and not self.isFlying then return end -- If this is a water creature, making it 'wet' seems a bit silly

  self:alterStatusEffectFractionAndReturnIfAffected("wet", G_Globals.generalRainWetnessPerTick * tick * rain, also_set_status, silent)
end

---------------------------------------------------------------------------------------------
function CActor:getPossibleActionsFromList(list)
  if list == nil then return nil end
  if type(list) ~= "table" then list = {list} end
  local l = tools.deepcopy(list)
  -- Remove all actions with cooldown
  for i = #l, 1, -1 do
    local n = l[i]
    local s = self.actorManager:getActionWithName(n)
    if s == nil then LogInfo("Cannot find action with name: " .. n) end

    local energy_cost = self.actorManager.actionClass:getEnergyCost(s)
    local remaining = self.cooldowns[n] or 0
    if remaining > 0 then
      table.remove(l, i)
-- Creature Energy does not go up fast enough to use Energy!
    elseif self.isPlayer and energy_cost ~= nil and energy_cost > self.energy then
      table.remove(l, i)
    end
  end

  return l
end

---------------------------------------------------------------------------------------------
function CActor:pickActionFromSetGivenCooldownAndEnergy(list)
  local l = self:getPossibleActionsFromList(list)
  if l == nil or #l == 0 then return nil end
  G_PreRandomFunctionName = "pickActionFromSetGivenCooldownAndEnergy for ID: " .. self.ID
  local r = tools.getRandomArrayEntryUsingToolRandom(l)
  return r
end

---------------------------------------------------------------------------------------------
-- Key 'bump' into tile routine
---------------------------------------------------------------------------------------------
function CActor:collectPickupTriggerAtWorldXY(wx, wy)
  local game = self.game
  local player = self.actorManager.player
  local player_pos = player.position

  -- Pick up other items from the container
  local trigger = game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, wx, wy, "container")
  if trigger then
    -- data = the contents
    -- data2 = denotes that this is a boss chest

    game:collectPickupAtXY(wx, wy, trigger.data, 1)
    game.triggerData:deleteTriggerOnLevelWithID(game.currentWorldName, trigger.ID)
    game:addToUniqueItemTriggerIDsCollected(trigger.ID)

    -- Summon a tear guardian if this chest held a tear
    if trigger.data == "devotional_tear" and game.currentWorldData and game.currentWorldData.dungeonType then
      local teleports = self.actorManager.game.triggerData:findTriggersXYOnLevelWithAction(game.currentWorldName, "teleportPosition")
      local dist = 9999
      local pos = nil
      for _, xy in ipairs(teleports) do
        local d = math.max(math.abs(player_pos.x - xy[1]), math.abs(player_pos.y - xy[2]))-- Don't plonk it on aother creature
        if d < dist and not self.actorManager:getCreatureAtWorldXY(xy[1], xy[2]) then
          dist = d
          pos = {x = xy[1], y = xy[2]}
        end
      end

      if pos then
        local actor = self.actorManager:addActor("dungeon_tear_guardian", pos.x, pos.y)
        if actor then
          actor.availableTime = -12
          actor:setTarget(player)
          game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)
          local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
          G_playSFXRSound("summon_angel", volume)
          G_startScreenShakeTimeAndPower(0.5, 20 * volume)
          self.actorManager:getActionClass().drawParticleTrail(actor.position + CVector(0, -10), actor.position, "line")
        end
      end
    end

    local made_big_deal_about_pickup = false
    local obj_def = game:getObjectDataWithObjectType(trigger.data)
    if obj_def and obj_def.pickupAlertBoxText then
      game:openAlertBox(obj_def.pickupAlertBoxText, nil, nil, 400, "center")
      game.alertBox:delay(0.35)
      made_big_deal_about_pickup = true
    end

    if trigger.data2 then -- data2 = is a boss chest
      game:turnOnWarpGates()
      G_playSFXRSound("got_key_item")
    end

    if game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, wx, wy, "exitKey") then
      if not made_big_deal_about_pickup and obj_def then
        game:openAlertBox("你拾取了：{col1}" .. self.actorManager.game:getModifiedObjectName(obj_def), nil, nil, 400, "center")
        game.alertBox:delay(0.35)
      end

      self:addObjectToInventory("key_master")
      game:openAlertBox("你拾取了這座地城的{col1}萬能鑰匙{white}。你現在可以從出口離開了！", nil, nil, 400, "center")
      game.alertBox:delay(0.45)
    end

    return true
  end
  return false
end
---------------------------------------------------------------------------------------------
function CActor:isSneaking()
  return self.isPlayer and self.game:getPlayerStats().isSneaking
end

---------------------------------------------------------------------------------------------
function CActor:interactWithMapCellAtMapPositionXYZeroIndexed(x, y)
  local is_zoomed_level = not self.game:isWorldOutside()
  local game    = self.game
  x = math.floor(x)
  y = math.floor(y)

  local cell    = self.map:getCellXYZeroIndexed(x, y)
  if not cell then return end

  local wx, wy    = self.map:convertMapXYToWorldXY(x, y)
  local cell_data = CCellData.cellTypeArray[cell.typeIndex]

  local sign_text = CCellData.signs[cell_data.root]

  if self.isPlayer and self.actorManager.game:getPlayerStats().isSneaking and cell_data.name == "web" then
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "webBroken")
    G_playSFXRSound("web", 0.2)
    return "bump"
  end

  if self.isPlayer and sign_text then
    game:addRisingTextToActorWithID(self.ID, sign_text, colourList[WHITE])
    return "bump"
  elseif self.isPlayer and cell_data.root == "donation" then
    ----------------
    game:tutorial("donation")

    local title = "{col1}" .. game.currentWorldData.displayName .. " 的捐獻箱！{white}\n"

    local str = title .. "\n你目前的{col1}聲望{white}為：" .. game.villageSim:getFactionStandingAsText(game.currentWorldName)

    local standing = game.villageSim:getFactionStanding(game.currentWorldName)
    if standing >= 1 then
      str = str .. "\n且已達到最高上限！"
      game:openAlertBox(str, nil, nil, 400)
      return "wait"
    end

    local amount_needed = game.villageSim:getGoldNeededToRaiseFactionStanding(game.currentWorldName)
    str = str .. "\n支付 {col2}" .. amount_needed .. "{white} 即可將{col1}聲望{white}提升至：{col1}" .. game.villageSim:getNextFactionStandingAsText(game.currentWorldName)
    str = str .. "\n\n（你目前持有 {col2}" .. game:getPlayerStats().money .. " {white}金幣）"--.\n\nHow much will you offer to the town?\n"

    game.confirmBox:setActive(str, "支付 " .. amount_needed .. "G", "關閉", self.game.donateMoney, self.game, amount_needed, 460)

    G_MouseHandler.eatClick(1)
    return "wait"
  elseif self.isPlayer and cell_data.root == "bookshelfSearched" then
    game:addRisingTextToActorWithID(self.ID, "這裡沒東西", colourList[WHITE])
    return "bump"
  elseif self.isPlayer and self.isSailing and self.game:isWorldOutside() and cell_data.isWalkable then
    local pwx, pwy    = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
    local current_cell = self.map:getCellXYZeroIndexed(pwx, pwy)
    local current_cell_data = CCellData.cellTypeArray[current_cell.typeIndex]
    if not CCellData.isJetty[current_cell_data.root] then
      game:addRisingTextToActorWithID(self.ID, "這裡不是合適的碼頭!", colourList[WHITE])
      return "bump"
    else
      self:exitPlayerShip()
      return nil
    end
    -- Fall into void
  elseif self.isPlayer and cell_data.root == "monolithShielded" then
    if game.speechArea.properties["monolith_cleanser"] then
      game:openAlertBox("這座巨石碑的屏障迸出火花，背包裡的貝爾之鑰隨之震動。你不禁好奇這兩樣裝置之間有何關聯。", nil, nil, 600)
    else
      game:openAlertBox("這座巨石碑似乎被一道閃爍的屏障包圍著。顯然需要某種額外的東西才能進入這片網域。", nil, nil, 600)
    end
    return nil
  elseif self.isPlayer and (cell_data.root == "monolith1" or cell_data.root == "monolith1Inert") then
    game:interactWithMonolith()
    return nil
  elseif (cell_data.root == "void" or cell_data.root == "trapdoorOpen") and not self.isFlying then
    if self.isPlayer then
      if self.isMad or self.isStunned or self.isBlind then --or (self.isPlayer and self.lampInventoryID == 0) then
        self:leapIntoVoid({x, y})
      else
        if self.isPlayer then
          if self.actorManager.game:hasLetGoOfMovementSinceMoving() then
            game.confirmBox:setActive("要躍入虛空嗎？", "是", "否", self.leapIntoVoid, self, {x,y})
          else
            game.timeSinceLastMove = 0
            return "void_bump"
          end
        end
      end
    elseif self.puppetTime > 0 or self.isMad or self.isStunned or self.isAflame then
      self:leapIntoVoid({x,y})
    end
    return "void_bump"
    -- Bump into water
  elseif is_zoomed_level and (cell_data.root == "sea" or cell_data.root == "fountain") and not self.isFlying and not self.isSwimming and not (self.isSailing and self.game:isWorldOutside()) then
    if self.isPlayer then
      if self.actorManager.game:hasLetGoOfMovementSinceMoving() then
        self.game:interactWithWater(x, y)
      else
        self.game.timeSinceLastMove = 0
        return
      end
    end

    -- Open containers
  elseif CCellData.cellIsContainer[cell_data.name] then
    if self.isPlayer then
      local theft_type = CCellData.theftType[cell_data.name]
      if not game:getPlayerStats().isStealing and game.currentWorldData.isTown and theft_type then
        game.confirmBox:setActive("你要偷竊嗎？", "是", "否", game.steal, G_stateGame, {x, y}, 400)
        return
      end

      self:stealWithTheftType(theft_type)
      self.game:recordUnlockedData({location = game.currentWorldName, x = x, y = y})

      if CCellData.isLocked[cell_data.name] then
        self:attemptToUnlockChestAtMapXY(x, y)
      elseif cell_data.name == "potClosed" then
        self.game:interactWithPot(x, y)
        -- Ask if the player wants to break the bottle or fill one
      else
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, CCellData.cellChange[cell_data.name])
        self:collectPickupTriggerAtWorldXY(wx, wy)

        -- If we're hiding something in this barrel/crate, destroy it!
        if game:getTriggerWithActionAtXYZeroIndexed(wx, wy, "hidden_creature") then
          game:breakCellAtWorldXY(wx, wy, self.ID)
        end

        G_playSFXRSound("door")

        if game.currentWorldName == "Zoom" and not game.worldEventManager.isWorldEventAtThisZoomPosition() then
          local index = self.game:getIndexCodeFromZoomPosition()

          if cell_data.name == "chestClosed" then
            game:getPlayerStats().artifactChestPositionsState[index] = "opened"
          elseif cell_data.name == "crateClosed" or cell_data.name == "barrelClosed" then
            if game:getPlayerStats().ruinContainerPositionsStates == nil then game:getPlayerStats().ruinContainerPositionsStates = {} end
            if game:getPlayerStats().ruinContainerPositionsStates[index] == nil then game:getPlayerStats().ruinContainerPositionsStates[index] = {} end
            game:getPlayerStats().ruinContainerPositionsStates[index][x .. ":" .. y] = "opened"
          end
        end

        return "bump"
      end
    end
    -- Break breakables
    -- If it's a web, break the damned thing, regardless of stealth
  elseif CCellData.cellBreakableData[cell_data.name] and (cell_data.name == "web" or  not (self:isSneaking() and CCellData.cellNotBreakableDuringStealthData[cell_data.name])) then
    if self.isPlayer then
      if not game:isWorldOutside() and self.game:breakCellAtWorldXY(wx, wy, self.ID) then
        -- If you've bumped a fire thing, spread it one tile
        if CCellData.cellChange[cell_data.name] == "fire" then
          local dx = wx - self.position.x
          local dy = wy - self.position.y

          local wx2, wy2   = self.map:convertMapXYToWorldXY(x + dx, y + dy)
          CActions.game:breakCellAtWorldXY(wx2, wy2, self.ID)
          self.game:explodeAreaInRadius(wx2, wy2, 0,  0, "flame", nil, self.ID, G_Globals.genericAttemptedMurderFine)
        end

        G_playSFXRSound("hit")
      end

      return "bump"
    end
    -- Reveal secret doors
  elseif CCellData.cellIsSecretDoor[cell_data.name] then
    self.actorManager.game:recordUnlockedData({location = self.actorManager.game.currentWorldName, x = x, y = y})
    self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, "doorOpen")
    G_playSFXRSound("spotted_hidden")
    return "bump"
    -- Deal with doors
  elseif CCellData.cellIsDoor[cell_data.name] and self.actorData.canOpenDoors then
    -- Unlock locked doors
    if CCellData.isLocked[cell_data.name] then
--      print(gFrame .. " ID unlocking: " .. self.ID)
      return self:attemptToUnlockDoorAtMapXY(wx, wy)
      -- Open unlocked doors
    elseif CCellData.cellChange[cell_data.name] then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, CCellData.cellChange[cell_data.name])
      G_playSFXRSound("door", self.actorManager:getVolumeOfSoundFromActor(self))
      cell.doorAndGateOpenTime = G_Globals.doorOrGateOpenTicks
--      print(gFrame .. " ID opening: " .. self.ID)
      return "open"
    end
  elseif cell_data.name == "staticFire" or cell_data.name == "ward" then
    self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "受結界阻擋！", colourList[WHITE])
    self.game:addText("受到魔法結界阻擋！")
    return "bump"
  end
end

---------------------------------------------------------------------------------------------
function CActor:canBeAffectedByWeaponWithObjectName(t)
  if self.actorData.onlyAffectedBySpecificWeapon == nil then return true end

  local list = tools.deepcopy(self.actorData.onlyAffectedBySpecificWeapon)
  if type(list) ~= "table" then
    list = {self.actorData.onlyAffectedBySpecificWeapon}
  end

  for _, v in ipairs(list) do
    if v == t then
      return true
    end
  end
  return false
end


function CActor:stealWithTheftType(theft_type) -- Theft type is a CellData thing under CCellData.static.theftType
  local game = self.game
  if game:getPlayerStats().isStealing then
    local ignore_LOS = false
    local target, dist = self.actorManager:getNearestLivingActorOfType(self, "villager", ignore_LOS)

    local object_name = nil
    local prizes = treasureSets[theft_type]
    local prize = tools.weightedChoice(prizes)
    if prize ~= "nothing" then
      local object_id = self:addObjectToInventory(prize)
      local data = self:getInventoryItemWithID(object_id)
      object_name = data.name
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, object_name, colourList[WHITE])
    else
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Nothing you want", colourList[WHITE])
    end

    if target and dist < 5 then
      local is_violent = false
      self.actorManager.actionClass.addComplexReactionsToAction(self.actorManager.player, target, G_Globals.stealingFine, is_violent, nil)
      if prize == "nothing" then
        self:addText("You are seen attempting to steal, but there's nothing worth taking!")
      else
        self:addText("You are seen stealing steal a " .. object_name .. "!")
      end
    else
      if prize == "nothing" then
        self:addText("You are disappointed to find nothing of value!")
      else
        self:addText("You steal a " .. object_name .. " without being noticed!")
      end
    end
  end

  game:getPlayerStats().isStealing = false
end

---------------------------------------------------------------------------------------------
function CActor:attemptToUnlockDoorAtMapXY(x, y)
  x = math.floor(x)
  y = math.floor(y)
  local wx, wy  = self.map:convertMapXYToWorldXY(x, y)
  local cell    = self.map:getCellXYZeroIndexed(x, y)
  if cell == nil then return "bump" end

  local cell_data = CCellData.cellTypeArray[cell.typeIndex]

  if self.isPlayer then
    local player = self.actorManager.player
    local player_has_key = false
    local skeleton_key = self:findInventoryObjectWithName("key_master")

    local game                = self.game
    local trigger             = game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, wx, wy, "locked_door")
    local emergency_unlock    = game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, player.position.x, player.position.y, "unlock")
    local key_name = ""

    if trigger then
      if trigger.data == 0 then -- This is a non-unlockable door
        if not emergency_unlock then
          if not skeleton_key then
            self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Locked!", colourList[WHITE])
            self:addText("The door seems magically sealed!")
            G_playSFXRSound("error")
            return "bump"
          end
        end
--          elseif trigger.data == 1 then
--            key_name = "key_boss"
--          elseif trigger.data > gGlobals.numberOfNonSkeletonKeys then
--            key_name = "key_master"
      end
      key_name = trigger.data
    end

    if emergency_unlock then
      self:addText("You unbolt the door from behind.")
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Unlocked!", colourList[WHITE])
      G_playSFXRSound("unlock")
    else
      if skeleton_key then
        self:addText("The {col1}Master Key{white} unlocks the door!")
        player_has_key = true
        self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Unlocked!", colourList[WHITE])
        if trigger then game.triggerData:deleteTriggerOnLevelWithID(game.currentWorldName, trigger.ID) end
        G_playSFXRSound("unlock")
      elseif key_name then
        local key = self:findInventoryObjectWithName(key_name)
        local data = self.game:getObjectDataWithObjectType(key_name)
        if key then
          player_has_key = true
          if data.destroyOnUse then
            self.game.inventoryPanel:removeInventoryItemWithID(key.ID)
            self:addText("You unlock the door and the {col1}" .. key.name .. "{white} crumbles to dust!")
          else
            self:addText("You unlock the door!")
          end
          self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Unlocked!", colourList[WHITE])
          if trigger then game.triggerData:deleteTriggerOnLevelWithID(game.currentWorldName, trigger.ID) end
          G_playSFXRSound("unlock")
        end
      end
    end

    if player_has_key or emergency_unlock then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, CCellData.cellChange[cell_data.name])
      cell.doorAndGateOpenTime = 0
      return "bump"
    else
      if tonumber(key_name) then
        self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Barred", colourList[WHITE])
        self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "(Find the correct pressure-plate)", colourList[WHITE])
      elseif key_name ~= "" then
        local name = game:getObjectDataWithObjectType(key_name).name
        self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Need " .. name, colourList[WHITE])
        self.game:addText("This lock needs the {col1}" .. name .. "{white}!")
      else
        self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Locked!", colourList[WHITE])
      end
      G_playSFXRSound("error")
      return "bump"
    end
  end
  return "bump"
end

---------------------------------------------------------------------------------------------
function CActor:isNextToTraversibleTile(ignore_creatures)
  local closed_doors_block = false
  local breakables_do_not_block = true
  for _, v in ipairs(tools.aroundNESW) do
    local nx, ny = self.position.x + v[1], self.position.y + v[2]
    if self:canTraverseWorldXY(nx, ny, closed_doors_block, breakables_do_not_block) then
      return ignore_creatures or not self.actorManager:getCreatureBlockingPosition({x = nx, y = ny})
    end
  end
end
---------------------------------------------------------------------------------------------
function CActor:attemptToUnlockChestAtMapXY(x, y)
  x = math.floor(x)
  y = math.floor(y)
  local wx, wy  = self.map:convertMapXYToWorldXY(x, y)
  local cell    = self.map:getCellXYZeroIndexed(x, y)
  if cell == nil then
    return "bump"
  end

  local cell_data = CCellData.cellTypeArray[cell.typeIndex]

  if self.isPlayer then
    local player_has_key = false
    local chest_key = self:findInventoryObjectWithName("chest_key")
    local skeleton_key = self:findInventoryObjectWithName("key_master")
    local game = self.game
    local trigger = game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, wx, wy, "locked_chest")
    local specific_key = nil
    if trigger and trigger.data then specific_key = self:findInventoryObjectWithName(trigger.data) end

    -- Okay, we're not opening a designed 'locked chest' but one which was locked during dungeon setup
    if trigger == nil then
      trigger = game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, wx, wy, "lock")
    end

    if trigger then
      if trigger.data == 0 then -- This is a non-unlockable chest
        if not skeleton_key then
          self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Warded!", colourList[WHITE])
          self:addText("The chest is {col1}magically locked{white}!")
          G_playSFXRSound("error")
          return "bump"
        end
      end
    -- Open a DUNGEON chest, specifically
    elseif self.game.currentWorldData.dungeonType and self.game.currentWorldData.dungeonType ~= "fixed" and skeleton_key then
      self:addText("The {col1}Master Key{white} unlocks the chest!")
      G_playSFXRSound("unlock")
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Unlocked!", colourList[WHITE])
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, CCellData.cellChange[cell_data.name])

      return "bump"
    elseif self.game.currentWorldData.dungeonType and self.game.currentWorldData.dungeonType ~= "fixed" and chest_key then
      self.game.inventoryPanel:reduceInventoryItemWithID(chest_key.ID, 1)
      self:addText("The {col1}Chest Key{white} unlocks the chest and crumbles to dust!")

      G_playSFXRSound("unlock")
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Unlocked!", colourList[WHITE])
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, CCellData.cellChange[cell_data.name])

      return "bump"
    else
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Locked! Needs chest key!", colourList[WHITE])
      self:addText("This chest requires a {col1}Chest Key{white}!")
      G_playSFXRSound("error")
      return "bump"
    end

    local key_name = trigger.data

    local unlocked = false
    if skeleton_key then
      self:addText("The {col1}Master Key{white} unlocks the chest!")
      unlocked = true
    else
      local key = self:findInventoryObjectWithName(key_name)
      if key then
        self.game.inventoryPanel:reduceInventoryItemWithID(key.ID, 1)
        self:addText("The key unlocks the chest and crumbles to dust!")
        unlocked = true
      end
    end

    if unlocked then
      player_has_key = true
      G_playSFXRSound("unlock")
      self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Unlocked!", colourList[WHITE])
      self.game.triggerData:deleteTriggerOnLevelWithID(self.game.currentWorldName, trigger.ID)
    end

    if player_has_key then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(x, y, CCellData.cellChange[cell_data.name])
      return "bump"
    else
      if key_name ~= "" then
        local object = game:getObjectDataWithObjectType(key_name)
        if object then
          local name = object.name
          self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Need " .. name, colourList[WHITE])
        else
          self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Locked!", colourList[WHITE])
        end
      else
        self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Locked!", colourList[WHITE])
      end
      G_playSFXRSound("error")
      return "bump"
    end
  end
  return "bump"
end

---------------------------------------------------------------------------------------------
function CActor:douseFlamesIfNecessary()
  if self.isAflame then
    self.isAflame = false
    self.flame = 0
    if self.isPlayer then self:addText("You douse the flames.") end
    return true
  elseif self.flame > 0 then
    self.flame = 0
    if self.isPlayer then self:addText("You cool yourself with the liquid.") end
    return true
  end
  return false

end

---------------------------------------------------------------------------------------------
function CActor:washOffOilIfNecessary()
  if self.isOily or self.oily > 0 then
    self.isOily = false
    self.oily = 0
    if self.isPlayer then self:addText("You wash the oil off yourself.") end
    return true
  end
  return false
end


---------------------------------------------------------------------------------------------
function CActor:removeAllInventoryObjectsWithCategory(cat)
  local items = self:findInventoryObjectsWithCategory(cat)
  local has_item = #items > 0
  for _, v in ipairs(items) do
    self.game.inventoryPanel:removeInventoryItemWithID(v.ID)
  end
  return has_item
end

---------------------------------------------------------------------------------------------
function CActor:findInventoryObjectsWithCategory(cat)
  local list = {}
  for _, v in pairs(self.inventory) do
    if v.category == cat then
      list[#list+1] = v
    end
  end
  return list
end

---------------------------------------------------------------------------------------------
function CActor:setBlockWorldPosition(pos)
--  print(gFrame .. ": " .. self.actorType .. " blocking: " .. self.position.x .. ", " .. self.position.y)
  self.blockPosition =  CVector(pos.x, pos.y)
end

---------------------------------------------------------------------------------------------
function CActor:moveWithVelocity()
  local x, y = self:getXY()
  local new_x, new_y = x + self.velocity.x, y + self.velocity.y

  if self.velocity.x ~= 0 or self.velocity.y ~= 0 then
    if self.isPlayer then
      self.actorManager.game.playerLastMove = self.velocity:clone()
    end
    new_x = math.clamp(new_x, 0, self.actorManager.worldWidth-1)
    new_y = math.clamp(new_y, 0, self.actorManager.worldHeight-1)

--    log(LOG_NAME, gFixedFrame .. " - Moved to: " .. new_x .. "," .. new_y .. " ID: " .. self.ID)
    self.actorManager:removeCreatureFromCreaturesAtXY(self, self.position.x, self.position.y)
    self.position:set(new_x, new_y)
    self.actorManager:addCreatureToCreaturesAtXY(self, self.position.x, self.position.y)

    local map_x, map_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
    self.positionInChunk:set(map_x, map_y)
    self:setFacingFromVector(self.velocity)

    self.velocity:set(0, 0)
  else
    if self.isPlayer then
      self.actorManager.game.playerLastMove:set(0,0)
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
-- Brains
----------------------------------------------------------------------------------------------------------------------------
function CActor:think()
  if self.currentBrainFunction then
    self.currentBrainFunction(self) -- may perform an action, or merely return if - for example - the player isn't in a whole square yet
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:rotateTowardTarget()
  if self.actorData.isMachine and self.isStunned then
    self.angle = self.angle + tools.random(-10, 10)
    return
  end

  if self.actorManager.player:isBattlechargeActive() then return end
  local pos = nil
  if self.target then
    pos = self.target.position
  elseif self.lastDetectedTargetPosition then
    pos = self.lastDetectedTargetPosition
  else
    return
  end

  local limit = self.actorData.trackTargetAngleSpeed
  local ang = self:getAngleToPosition(pos)
  local diff = tools.getSignedAngleDifference(self.angle, ang)
  self.angleDifferenceBetweenActorAndTarget = math.abs(diff)

  if diff < -limit then diff = -limit end
  if diff > limit then diff = limit end
  self.angle = self.angle + diff
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:shouldIAttackActor(thing)
  if self.faction ~= thing.faction then return true end
  return false
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:getCurrentTileRoot()
  return self.tileRoot
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getTileRootAtXY(x, y)
  return self.map:getRootAtWorldXYZeroIndexed(x, y)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getCellNameAtXY(x, y)
  return self.map:getCellNameAtWorldXYZeroIndexed(x, y)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:canBePushedByXY(x, y, ignore_creatures)
  local closed_doors_block = true
  local breakables_do_not_block = true
  local nx, ny = self.position.x + x, self.position.y + y
  if self:getTileRootAtXY(nx, ny) == "void" or self:canTraverseWorldXY(nx, ny, closed_doors_block, breakables_do_not_block) then
    return ignore_creatures or self.actorManager:getCreatureBlockingPosition({x = nx, y =ny}) == nil
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:moveToNearestLegalUnoccupiedSpace()
  if self.isSailing and self.game:isWorldOutside() then return end
  local x, y = self.actorManager:findNearbyWorldXYForActor(self, self.position.x, self.position.y)

  if x == nil or y == nil then
    self:kill()
    return
  end
--  log(LOG_NAME, gFixedFrame .. " - Actor: " .. self.actorType .. " moveToNearestLegalUnoccupiedSpace: " .. self.ID)
  self:forceToXY(x, y)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:canMoveByXY(x, y)
  local creature = self.actorManager:getCreatureBlockingPosition({x = self.position.x + x, y = self.position.y + y})
  if self.isPlayer and creature and (creature.isShip or creature.actorType == "trader_outside") then
    return true
  end

  if self:isCooldownFinished("move") and not creature then
    return self:canTraverseWorldXY(self.position.x + x, self.position.y + y)
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:canMoveToWorldXY(x, y)
  if not self.actorManager:getCreatureBlockingPosition({x = x, y = y}) then
    return self:canTraverseWorldXY(x, y)
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:clampOffsetToWorld()
  local world_data = self.game.currentWorldData
  local x = math.clamp(self.position.x + self.actorManager.player.targetedOffset.x, world_data.minX-1, world_data.maxX+1)
  local y = math.clamp(self.position.y + self.actorManager.player.targetedOffset.y, world_data.minY-1, world_data.maxY+1)

  self.actorManager.player.targetedOffset.x = x - self.position.x
  self.actorManager.player.targetedOffset.y = y - self.position.y
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:canTraverseWorldXY(x, y, closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures)
  local world_data = self.game.currentWorldData
  if no_travel_out_out_bounds and (x < world_data.minX-1 or x > world_data.maxX+1 or y < world_data.minY-1 or y > world_data.maxY+1) then return false end

  if self.actorData.canPassThroughWalls then return true end
  local new_x, new_y = x, y
  local cx, cy   = self.map:convertWorldXYToMapXYZeroIndexed (new_x, new_y)
  local w, s, f  = self.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(cx, cy)

  if not ignore_creatures then
    local actor = self.actorManager:getCreatureAtWorldXY(x, y)
    if actor and not actor:canBeMoved() then return false end
  end

  if (not self.actorData.canOpenDoors or closed_doors_block) then
    if self:isClosedDoorBlockingMeAtXYZeroIndexed(cx, cy) then
      return false
    end
  end

  if self.isFlying    and f then return true end
  if self.isWalking   and w then return true end
  if (self.isSwimming or (self.isSailing and world_data.isOverworld)) and s then return true end

  local cell = self.map:getCellXYZeroIndexed(cx, cy)
  local root = CCellData.cellTypeArray[cell.typeIndex].root
  if breakables_do_not_block and CCellData.cellBreakableData [root] then return true end
  return false
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:canTraverseMapXY(x, y, closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures)
  local world_data = self.game.currentWorldData
  if no_travel_out_out_bounds and (x < world_data.minX-1 or x > world_data.maxX+1 or y < world_data.minY-1 or y > world_data.maxY+1) then return false end

  if self.actorData.canPassThroughWalls then return true end
  local cx, cy   = x, y
  local w, s, f  = self.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(cx, cy)

  if not ignore_creatures then
    local actor = self.actorManager:getCreatureAtWorldXY(x, y)
    if actor and not actor:canBeMoved() then return false end
  end

  if (not self.actorData.canOpenDoors or closed_doors_block) then
    if self:isClosedDoorBlockingMeAtXYZeroIndexed(cx, cy) then
      return false
    end
  end

  if self.isFlying    and f then return true end
  if self.isWalking   and w then return true end
  if (self.isSwimming or (self.isSailing and world_data.isOverworld)) and s then return true end

  local cell = self.map:getCellXYZeroIndexed(cx, cy)
  local root = CCellData.cellTypeArray[cell.typeIndex].root
  if breakables_do_not_block and CCellData.cellBreakableData [root] then return true end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:canFirePastXY(x, y, closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures)
  local world_data = self.game.currentWorldData
  if no_travel_out_out_bounds and (x < world_data.minX-1 or x > world_data.maxX+1 or y < world_data.minY-1 or y > world_data.maxY+1) then return false end

  if self.actorData.canPassThroughWalls then return true end
  local new_x, new_y = x, y
  local cx, cy   = self.map:convertWorldXYToMapXYZeroIndexed (new_x, new_y)

  if not ignore_creatures then
    local actor = self.actorManager:getCreatureAtWorldXY(x, y)
    if actor and not actor:canBeMoved() then return false end
  end

  if (not self.actorData.canOpenDoors or closed_doors_block) then
    if self:isClosedDoorBlockingMeAtXYZeroIndexed(cx, cy) then
      return false
    end
  end

  local cell = self.map:getCellXYZeroIndexed(cx, cy)
  local cell_data = CCellData.cellTypeArray[cell.typeIndex]
  local root = cell_data.root
  if breakables_do_not_block and CCellData.cellBreakableData [root] then return true end
  if cell.isSea then return true end

  return not cell_data.blocksMissiles
end



----------------------------------------------------------------------------------------------------------------------------
function CActor:canJumpToXY(x, y)
  local cx, cy      = self.map:convertWorldXYToMapXYZeroIndexed (x, y)
  local w, s, f     = self.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(cx, cy)

  if not self.map:getIsVisibleAndLitOrFeltXYZeroIndexed(cx, cy) then return false end

  if self:isClosedDoorBlockingMeAtXYZeroIndexed(cx, cy) then
    return false
  end

  return (self.isWalking and w) or (self.isSwimming and s) or (self.isFlying and f)
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:canJumpOverXY(x, y)
  return self.map:canJumpOverMapXYZeroIndexed(x, y)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:canSeeXY(x, y)
  local new_x, new_y = x, y
  local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed (new_x, new_y)
  return self.map:getIsVisibleXYZeroIndexed(cx, cy)
end

------------------------------------------------------------------------------------
function CActor:getSightDistance()
  if self.isBlind and not self:isLifeSightActive() then return 1 end
  return self.sightDistance
end

------------------------------------------------------------------------------------
function CActor:canSeeActor(to)
  if self.uniqueName == "archon1" then return true end
  local map = self.map
  local f_pos_x, f_pos_y = map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  local p_pos_x, p_pos_y = map:convertWorldXYToMapXYZeroIndexed(to.position.x,   to.position.y)

  local dist  = self:getOrthogonalDistanceToActor(to)
  local vd    = to:getVisibilityModifier() -- Some creatures are inherently less visible, like ghosts
  local sight = self:getSightDistance() + vd

  if to.isPlayer then
    sight = self.game.tileScreenManager:getAggroRange()
  end

  if dist > math.max(1, sight) then return false end

  return self.map:getLOSBetweenWorldXY(f_pos_x, f_pos_y, p_pos_x, p_pos_y)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getDistanceToActor(other)
  local vec = self.actorManager:getVectorToTarget(self, other)
  if vec then return vec:magnitude() end
  return nil
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getOrthogonalDistanceToActor(other)
  return math.max(math.abs(self.position.x - other.position.x), math.abs(self.position.y - other.position.y))
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getManhattanDistanceToActor(other)
  local vec = self.actorManager:getVectorToTarget(self, other)
  if vec then return math.abs(vec.x) + math.abs(vec.y) end
  return nil
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getDistanceToPosition(pos)
  return (pos - self.position):magnitude()
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getDistanceToXY(x, y)
  local dx = math.abs(self.position.x - x)
  local dy = math.abs(self.position.y - y)

  return math.sqrt((dx * dx) + (dy * dy))
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:setDrawOffsetXY(x,y)
  self.drawOffset:set(x,y)
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:updateShoutTimer(t)
  self.shoutTimer = math.max(self.shoutTimer - t, 0)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isLocationHole()
  local root = self:getTileRootAtXY(self.position.x, self.position.y)
  return CCellData.isRootAHole(root)
end

--------------------------------------------------------
function CActor:processRotation(tick)
  if not self.isAway then
    if self.actorData.autoRotate ~= 0 then
      self.angle = self.angle + self.actorData.autoRotate * tick
      if self.angle >= 360 then self.angle = self.angle - 360 end
    elseif self.actorData.trackTargetAngleSpeed > 0 then
      if self.target or self.lastDetectedTargetPosition then
        self:rotateTowardTarget()
      end
    end
  end
end
--------------------------------------------------------
function CActor:processAmberiteDecay(tick)
  if self.health <= 0 then return end
  if not self.cellIsAmber then
    self:reduceHealthAndDieIfAppropriate(G_Globals.amberiteHealthLossOutsideAmber * tick )
  elseif self.monsterGroupThisTurnsInto then -- Kill OVERWORLD Amberites if they get too far away
    if self.distanceToPlayer >= 3 then
      self:reduceHealthAndDieIfAppropriate(9999 * tick )
    end
  end
end

--------------------------------------------------------
function CActor:getIsInAmber()
  if self.actorManager.game:hasKilledGods() then return false end
  local cell = getCellAtWorldPositionIfPossibleXYZeroIndexed(self.map, math.floor(self.position.x), math.floor(self.position.y))
  if cell == nil then return false end
  return cell.isAmber
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getMapXYZeroIndexed()
  return self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isFireproof()
  return self:getFlameDef() >= 50
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:getFlameDef()
  return self.actorData.flameDef
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:isXYHot(x, y)
  local root = self:getTileRootAtXY(x, y)
  return root == "lava" or root == "fire" or root == "staticFire" or root == "floorBrazierOn"
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:isXYActiveTrap(x, y)
  return self.actorManager.game.activeTrapXYDictionary[x .. ":" .. y]
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isLocationHot()
  local root = self:getCurrentTileRoot()
  return root == "lava" or root == "fire" or root == "staticFire" or root == "floorBrazierOn"
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isLocationStairsUp()
  local root = self:getCurrentTileRoot()
  return root == "stairsUp"
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:isLocationSuperHot()
  local root = self:getCurrentTileRoot()
  return root == "staticFire"
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isLocationSpikes()
  local root = self:getCurrentTileRoot()
  return CCellData.deadlySpikes[root]
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isLocationOily()
  local root = self:getCurrentTileRoot()
  return root == "puddle"
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:reportSlowCellsUnderfoot()
  if not self:getIsVisibleToPlayer() then return end
  local cell_underfoot = self:getCurrentTileRoot()
  local slow = CCellData.cellSlowdown[cell_underfoot]

  if cell_underfoot == "web" then
    if self.isFlying or self.actorData.isWebWalker then
      return
    end
  end

  if slow then
    local text = "Slow!"
    if cell_underfoot == "web" then
      text = "Very slow!"
      if self.isPlayer then
        G_playSFXRSound("web")
      end
    end
    self.game:addRisingTextToActorWithID(self.ID, text, colourList[WHITE], nil, nil, nil, "SlowCell")
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:reportSlowSailing()
  if not self.isSailing or not self.game:isWorldOutside() then return end

  local ang = self:findAngleIntoWind()
  if ang == 0 then
    self.game:addRisingTextToActorWithID(self.ID, "Sails slack", colourList[WHITE])
  elseif ang == 90 or ang == -90 then
    self.game:addRisingTextToActorWithID(self.ID, "Tacking!", colourList[WHITE])
  else
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:fnSetVulnerable()
  self:alterStatusEffectFractionAndReturnIfAffected("vulnerable", 1)
end

----------------------------------------------------------------------------------------------------------------------------
-- Deal with treading on cells that change
function CActor:alterCellsUnderfoot()
  if not self.inBounds then return end

  if self.actorData.canPassThroughWalls then return end

  local game = self.game

  local mx, my = self:getMapXYZeroIndexed()
  local cell_data = self.map:getCellDataAtMapXYZeroIndexed(mx, my)
  if cell_data == nil then
    return
  end

  if CCellData.cellAlterStepOn[cell_data.name] then
    -- Ignore webs if you are a spider or flying
    if cell_data.name == "web" then
      if self.isFlying or self.actorData.isWebWalker then
        return
      end
    end

    if self.isPlayer then
      if not (self:isSneaking() and CCellData.cellNotBreakableDuringStealthData[cell_data.name]) then
        if CCellData.cellAlterStepOn[cell_data.name].text then
          self.game:addText(CCellData.cellAlterStepOn[cell_data.name].text)
        end
      end
    end

    if not self.isDead and self.health > 0 and self.actorData.gainHealthFromWalkingOnTileType and self.actorData.gainHealthFromWalkingOnTileType == cell_data.name then
      local gain = math.ceil(0.3 * self.actorData.health)
      self:alterHealthAndDieIfAppropriate(gain)
      self.game.particleManager:addParticleEffect("healing", self.position, 0, self)
      self.game:addText(self:getCapitalisedDisplayName() .. " absorbs energy from the ground for " .. gain .. "!")
    end

    if self.isPlayer or not game:isWorldOutside() then
      self:reportSlowCellsUnderfoot()
    end

    local web_sneaking = cell_data.name == "web" and self:isSneaking() -- This is a horrible special case. We want the web to break when sneaking, but not inflict Vulnerability

    if web_sneaking or not (self:isSneaking() and CCellData.cellNotBreakableDuringStealthData[cell_data.name]) then
      self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, CCellData.cellChange[cell_data.name])

      local vec = self.position:clone()

      local size = CCellData.cellAlterStepOn[cell_data.name].commotionSize
      if size then
        local show_geometric = true
        self.game:addCommotionXYSize(mx, my, size, self.ID, nil, nil, nil, show_geometric)
      end

      -- This is the bit that makes you sticky or whatever
      if not web_sneaking and CCellData.cellAlterStepOn[cell_data.name].fn then
        self[CCellData.cellAlterStepOn[cell_data.name].fn](self)
      end

      local particles = CCellData.cellAlterStepOn[cell_data.name].particle
      if type(particles) ~= "table" then particles = {particles} end

      for _, v in ipairs(particles) do
        game.particleManager:addParticleEffect(v, vec, nil)
        G_playSFXRSound("melee", CActions.actorManager:getVolumeOfSoundFromActor(self))
      end

      local status_changes = CCellData.cellAlterStepOn[cell_data.name].statusChanges
      if status_changes and #status_changes > 0 then
        for _, s in ipairs(status_changes) do
          self.actorManager:alterStatusChangesInSquaresNearWorldXY(self.position.x, self.position.y, s.statusChange, s.amount)
        end
      end
    end
  end
end
----------------------------------------------------------------------------------------------------------------------------
-- This is updated EVERY FRAME, whether the actor has moved or not
function CActor:fixedUpdateTerrainStatusChanges()
  if not self.isCorpse and self.isAway ~= true then
    if not self.isFlying then
      local old_cell_index_underfoot = self.cellIndexUnderfoot
      self:updateCellIndexUnderfoot()

      local cell_changed = old_cell_index_underfoot ~= self.cellIndexUnderfoot

      if cell_changed then
        if self:isLocationSpikes() then
          if self:getIsCooldownFinished("hitByTrap") then
            self:hitBySpikes()
            self:addCooldown("hitByTrap", 10)
          end
        end
      end
    end
    self:updateIsInAmber()
  end
end
----------------------------------------------------------------------------------------------------------------------------
-- Board a ship
function CActor:removeShipWhenMovedOn()
  local other = nil
  if self.isPlayer then
    other = self.actorManager:getActorHereWhoIsNotMe(self)
  end

  if other and other.isShip and not other.isCorpse then
    if self.isPlayer and other.isUnclaimed then
      other.isUnclaimed = false
      self.game.speechArea:setProperty("ownsShip", 1)
      local item = self:getInventoryItemWithObjectType("fake_ship_title")
      if item == nil then
        item = self:getInventoryItemWithObjectType("ship_title")
      end
      assert("No ship deed to remove!")
      self.game:openAlertBox("You show the {col2}" .. item.name .. "{white} to the burly guards and board your new vessel.", nil, nil, 350)
      self.game:tutorial("ship_handling")
    end

    assert(other.health, "Cannot give a ship nil health")
    local attrs = self.game:getPlayerStats()
    attrs.shipHealth    = other.health
    attrs.shipMaxHealth = other.maxHealth
    self.isSailing = true

    if self.isPlayer then
      self.game:playMusicIfPossible() -- Will switch to sailing music
    end

    if self.isPlayer and self.game:isWorldOutside() then
      playerStats.preBoardingWorldX = self.oldPosition.x
      playerStats.preBoardingWorldY = self.oldPosition.y
    end

    if other.isBeingBoarded then
      self.actorManager:performActionWithActor("combatZoom", self, other, 0, 0, 0, nil, other.position)
    end
    self.game:removeShipPosition(other.position.x, other.position.y)
    other:kill()
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isStatic()
  return self.actorData.moveSpeed <= 0
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:hasStatusChange()
  for _, v in ipairs(G_Globals.statuses) do
    if self[G_Globals.statusNameToStatus[v]] then return true end
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isSafe()
  local game = self.game
  if self.isAflame or self.isBleeding or self.isDeathly or self.isGrappled then return false end
  if game.particleManager:particleEffectExistsInNameListName({"cannonball"}) then return false end
  if self.isSailing and (#self:getAllEnemiesInSpecifiedRange(6) > 0 or game:getPlayerStats().shipHealth < 100) then return false end
  if not self.isSailing and (#self:getAllEnemiesInSpecifiedRange(5) > 0 or self.health < 100) then return false end

  return true
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:isCurrentTileIllegalToAttack()
  local game = self.actorManager.game
  local map = game.map
  local x, y = map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  if map:isWalkableXYZeroIndexed(x, y) then
    local root = map:getRootAtMapXYZeroIndexed(x, y)
    if CCellData.isSafeFromAttack[root] then
      return true
    end
  end
  return false
end


----------------------------------------------------------------------------------------------------------------------------
-- Exit a ship
function CActor:exitPlayerShip(boarded)
  self.actorManager.game:tutorial("docking")

--  boarded = false
  if self.isPlayer then
    self.isSailing          = false

    local attrs = self.game:getPlayerStats()
    assert(attrs.shipHealth, "PlayerStats.currentAttributes.shipHealth should not be nil")
    local ship = nil
    if boarded then
      -- This variant means that fleeing a boarded and parked ship leaves the ship as being boarded
      ship = self.actorManager:addActor("ship_player", self.position.x, self.position.y, nil, nil)
      ship.isBeingBoarded = true

      -- With this variant, fleeing a boarded ship leaves the ship to the bandits which they run away with
      --self.actorManager:spawnSpecificOutsideEnemy("ship_enemy_1", self.position.x, self.position.y)
      return
    else
      ship = self.actorManager:addActor("ship_player", self.position.x, self.position.y, nil, nil)
    end

    if ship then
      ship:setHealth(attrs.shipHealth)
      ship.maxHealth = attrs.shipMaxHealth

      ship.isOnVisibleTile    = true
      ship.isLit              = true
      ship.fade               = 1
      ship:updateVisuals()
      self.game:setLastShipPosition(self.position.x, self.position.y)

      -- Maintain grapple status when the player moves off the ship
      local grapples = self:getLinksToMeWithLabel("grappleLink")
      for _, link in ipairs(grapples) do
        local max_length = 5
        local new_link = self.game.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength("grappleLink", "grappleLink", self.actorManager:getActorWithID(link.ID1), self.actorManager:getActorWithID(ship.ID), max_length)
        if new_link then new_link.fraction = 1 end
        self.game.tileScreenManager:killLink(link)
      end

      self.isGrappled = false
      self.grappled = 0
      --------------------------------------------------------------
    end
  end
  self.game:playMusicIfPossible()
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:processCellsActorJustSteppedOn()
  local game      = self.game
  local map       = self.map
  local get_root  = map.getRootAtWorldXYZeroIndexed

  if not self.hasJustMoved then return end
  if self.isFlying or self.actorData.canPassThroughWalls then return end

  ------------------------------------------
  -- Summon beetles in junk piles
  ------------------------------------------
  if self.faction == "player" and not game:getPlayerStats().isSneaking then
    local dirs = tools.deepcopy(tools.aroundNESW)
    G_PreRandomFunctionName = "processCellsActorJustSteppedOn: Getting a direction"
    dirs = tools.getRandomisedArrayUsingToolRandom(dirs)
    local a = nil -- the actor
    for _, dir_xy in ipairs(dirs) do
      if self.actorManager.numberOfLivingMonsters < G_Globals.maxBasicDungeonCreatures then
        local x2 = self.position.x + dir_xy[1]
        local y2 = self.position.y + dir_xy[2]
        local neighbour = get_root(map, x2, y2)
        if self.actorManager:getCreatureAtWorldXY(x2, y2) == nil then
          if neighbour == "junk2" then
            local r = tools.random(6) -- roll a D6
            local diff = self.game.currentWorldData.difficulty or 0
            if r == 1 and diff > 1 then -- On 1 summon an albino beetle
              a = self.actorManager:addActor("albino_beetle", x2, y2)
            elseif r == 2 or r == 3 then -- on 2 or 3 summon a beetle
              a = self.actorManager:addActor("beetle", x2, y2)
            end

            if a then
              a:chooseEnemyTargetAndReturnIfVisible()
              self.game:addText("A {col1}" .. a:getCapitalisedDisplayName() .. "{white} bursts from the floor nearby!")
              local volume = self.actorManager:getVolumeOfSoundFromActor(self)
              G_playSFXRSound("surprise", volume)
              self.game.particleManager:addParticleEffect("wood_chips", CVector(x2, y2))
              self.map:setCellRootAtMapPositionIfPossibleXYZeroIndexed(x2, y2, "junk")
            end
          end
        end
      end
    end
  end

  ------------------------------------------
  -- Deal with noisy tiles
  ------------------------------------------
  local noisy = {
    tileSqueak  = {sample = "floorboard_creak", text = "<squeak>", size = 10},
    chains      = {sample = "chains",           text = "<jangle>", size = 10},
  }

  local root = get_root(map, self.position.x, self.position.y)
  local data = noisy[root]
  if data then
    if not self.isPlayer or not self.game:getPlayerStats().isSneaking then
      local force_text = true
      local force_square = true
      local squeak_size = data.size
      game:addCommotionXYSize(self.position.x, self.position.y, squeak_size, self.ID, data.text, 24, force_text, force_square)

      local volume = self.actorManager:getVolumeOfSoundFromActor(self)
      if volume > 0 then
        G_playSound(data.sample, 0.9 + love.math.random() * 0.2, volume) -- ONLY PLAYS SAMPLES, ***NOT*** SFXR SOUNDS
      end
    end
  end
end

-----------------------------------------------------------------------
function CActor:addMovementFeedback()
  local text_life = 15
  local commotion_size = self.actorManager.actionClass:getActionDataWithName("move").commotionSize

  local puddle_variance = 0
  if self:getCurrentTileRoot() == "puddle" and not self.actorData.isFlying then
    CActions.game.particleManager:addParticleEffect("ripple", self.position, 0)
    puddle_variance = 1
  end

  if not self.isSailing then
    -- Make footstep sound
    if self.isPlayer then
      local variance = 0.2

      local s = commotion_size

      if s ~= nil then
        s = self.game:modifyRadiusByStealth(s)

        self.game:addCommotionXYSize(self.position.x, self.position.y, s, self.ID, self.actorData.moveSoundText, text_life)
        self.game.tileScreenManager.commotionRadius = s
        self.game.tileScreenManager.commotionFraction = 1

        local f = s / commotion_size
        local vol = 0.2 + math.clamp(0.8 * f, 0, 0.8)

--        G_playSound("footstep", 1 + puddle_variance - (variance / 2) + love.math.random() * variance, vol)
        local variants = {"", "_2", "_3", "_4"}
        G_playSound("footstep" .. tools.getRandomArrayEntry(variants) , 1, vol * G_Globals.footstepVolume)

        CActions.game:increasePlayerFunStat("stepsTaken", 1)
      end
    else
      self.game:addCommotionXYSize(self.position.x, self.position.y, commotion_size, self.ID, self.actorData.moveSoundText, text_life)
    end
  else
    CActions.game:increasePlayerFunStat("leaguesSailed", 1)
  end

  -- See if anyone reacts IMMEDIATELY to the player's movement
  local array = self.subChunkNeighbours or {} -- Checking to see if we should auto target an enemy
  if not self.isPlayer then
    if not self.isCorpse then
      for _, v in ipairs(array) do
        if not v.isPlayer then
          local do_not_auto_find_nesw_neighbours = true -- DO NOT automatically target the player if you move next to them!
          v:chooseEnemyTargetAndReturnIfVisible(do_not_auto_find_nesw_neighbours)
        end
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
-- These effects only apply once per MOVE
function CActor:updateTerrainStatusChanges(t)
  if self.isAway then return end
  if self.actorData.canPassThroughWalls then return end

  prof.instrumentSectionStart("updateTerrainStatusChanges")
  local game = self.game

  if t > 0 then
    self:alterCellsUnderfoot()
  end

  local root = self.map:getRootAtWorldXYZeroIndexed(self.position.x, self.position.y)

  if self.isPlayer then
    if game:isAmberbaneInEffect() or (self.isSailing and self.game:isWorldOutside() and not self:isSneaking()) then
      self.map:clearAmberAtWorldXYRange(self.position.x, self.position.y, 1)
    end
  end

  if self.isOily then
    self.map:clearAmberAtWorldXY(self.position.x, self.position.y)
  end

  ---------------------------------------------------------------------
  -- Alter status effects based on tiles underfoot
--  if not self.isFlying then
  if not self.isFlying and self.faction == "player" then
    local status_change_data = CCellData.rootToStatusAlteration[root]
    if status_change_data then
      self:alterStatusEffectFractionAndReturnIfAffected(status_change_data.status, status_change_data.amount * t)
    end
  end
  ---------------------------------------------------------------------
  if self:getIsInAmber() then
    local amber_increase = t
    if self.game.currentWorldName == gOverworldName then amber_increase = 1 end -- Force Amber increases to be the same outside as inside
    self:alterStatusEffectFractionAndReturnIfAffected("mad",   G_Globals.amberMadnessAmount * amber_increase)
  end

  if not self.game:isWorldOutside() then
    local flame_mult = 0
    if self:isLocationHot() then
      flame_mult = math.max(G_Globals.heatProximityFlameAmount, flame_mult)
    end

    if (self.isOily or self.actorData.isHighlyFlammible) and self:isFlameNearby() then
      flame_mult = math.max(30, flame_mult)
    end

    if self:isLocationSuperHot() then
      flame_mult = math.max(30, flame_mult)
    end

    if self:isLocationOily() then
      if self.isAflame then
        self.actorManager.game:explodeTile(self.position.x, self.position.y, "flame", nil, nil, nil)
      elseif not self.actorData.isFlying then
        self:alterStatusEffectFractionAndReturnIfAffected("oily", G_Globals.oilyTileChangeAmount * t)
      end
    end

    if flame_mult > 0 then
      self:alterStatusEffectFractionAndReturnIfAffected("flame",   flame_mult * t)
    end
  end

  if CCellData.isRootAHole(root) and (not self.isFlying or self.isShowingCorpse) and self.fallingTime == 0 then
    local ignore = false
    local trap = self.game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(self.game.currentWorldName, self.position.x, self.position.y, "fnTrap")
    if trap and trap.data == "trapdoor" and root ~= "trapdoorOpen" then
      if self:isSneaking() then
        ignore = true
      else
        self.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(self.position.x, self.position.y, "trapdoorOpen")
        G_playSFXRSound("door", 1)
      end
    end

    if not ignore then
      self.fallingTime = 1

      if not (self.isCorpse and self.actorData.corpse) then
        G_playSFXRSound("fall", self.actorManager:getVolumeOfSoundFromActor(self))
      end
    end
  end

  prof.instrumentSectionEnd("updateTerrainStatusChanges")
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:isFlameNearby()
  if self.actorManager.flameParticleXYDictionary == nil then return false end
  for _, v in ipairs(tools.aroundNSEWCenter) do
    local nx = self.position.x + v[1]
    local ny = self.position.y + v[2]
    if self.actorManager.flameParticleXYDictionary[nx .. ":" .. ny] then return true end
    if self:isXYHot(nx, ny)                                          then return true end
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:updateTerrainAffectedByActorFire(tick)
--  print("actor tick: " .. tick)
  if self.isAway then return end
  if not self.isAflame then return end
  if self.game.currentWorldName == gOverworldName then return end
--  local map = self.map
  local x, y = self:getMapXYZeroIndexed()
  for _, dir in ipairs(tools.aroundNSEWCenter) do
    local mx = x + dir[1]
    local my = y + dir[2]
    local cell = self.map:getCellXYZeroIndexed(mx, my)
    local dat = nil
    if cell then dat = CCellData.cellTypeArray[cell.typeIndex] end
    if dat and CCellData.isFlammable[dat.name] then
      G_PreRandomFunctionName = "updateTerrainAffectedByActorFire for ID: " .. self.ID
      if cell.isAmber or (tools.minRandomOverTime(tick) < G_Globals.fireSpreadFromActorToTileChance) then
        self.map:setFireAtMapXYZeroIndexed(mx, my)
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
-- Action functions
---------------------------------------------------------------------------------------------
function CActor:updateNextToEnemy()
  local old_is_next_to_enemy = self.isNextToEnemy
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local x, y = self.position.x + dir_xy[1], self.position.y + dir_xy[2]
    local creature = self.actorManager:getCreatureAtWorldXY(x, y)
    if creature and not creature.isAway and self:isEnemy(creature) and creature.sleepTime == 0 and not creature.isDead and not creature.isCorpse and creature.fallingTime == 0 then
      self.isNextToEnemy = true
      if old_is_next_to_enemy ~= self.isNextToEnemy then
        return true
      end
      return false
    end
  end
  self.isNextToEnemy = false
  if old_is_next_to_enemy then return true end
  return false
end

---------------------------------------------------------------------------------------------
function CActor:getCurrentMoveTimeCostAtPosition(xy)
  local speed = self:getCurrentMoveSpeedAtPosition(xy) -- Probably '1' which means 1 'pixel' per game update
  return G_Globals.subTileMovementUnits / speed
end

---------------------------------------------------------------------------------------------
function CActor:getCurrentMoveSpeedAtPosition(xy)
  local actor_manager = self.actorManager
  local game  = actor_manager.game
  local speed = self.actorData.moveSpeed -- In pixels per Tick
  local is_outside = game:isWorldOutside()
  if self.isFollowingPlayer or self.puppetTime > 0 then speed = 1 end

  local is_ship = self.isSailing and is_outside

  if self.isPlayer then
    if is_ship then
      speed = 1
    else
      speed = speed / game:getPlayerTickCostMultiplier()

      if game:getPlayerStats().isSneaking then
        speed = speed * G_Globals.sneakSpeedModifier
      end
    end
  end

  if self:isEnrageActive() then speed = speed * G_Globals.enragedSpeedMultiplier end

  if G_EngagementReducesSpeed and self.isNextToEnemy then
    speed = speed * G_Globals.engagementSpeedMultiplier
  end

  if not self.isFlying then
    local cell = self.map:getCellAtWorldPositionIfPossibleXYZeroIndexed(math.floor(xy.x), math.floor(xy.y))
    if cell == nil then
      LogError("Whoops!")
      return 0
    end
    local cell_data = CCellData.cellTypeArray[cell.typeIndex]

    local move_mult = cell_data.moveMultiplier

    if cell_data.name == "web" and self.actorData.isWebWalker then
      move_mult = 1
    end

    speed = speed * move_mult
  end

  if not is_ship and self.isTorpid then
    speed = speed * 0.5 -- If you're sailing this will be 0.5 of 0.5
  end

  if is_ship then
    if not self.isPlayer then
      speed = self.actorData.moveSpeed or 1 -- reset the speed to base ship level if it's an AI ship
    end

    if self.isGrappled then
      speed = speed * 0.5
    end

    local ang = self:findAngleIntoWind()
    -- Heading into the wind
    if ang == 0 then
      speed = speed * 0.5
    elseif ang == 90 or ang == -90 then -- Tacking
      speed = speed * 1.5
    end -- Or just normal

    return speed
  end

  if not is_ship and self:isFrolicActive() then
    speed = speed * G_Globals.frolicSpeedMultiplier
  end

  return speed
end
---------------------------------------------------------------------------------------------
function CActor:getDirFromFacing()
  local dir = nil
  if self.facingUp then dir = 1
  elseif self.facingDown then dir = 3
  elseif self.facingLeft then dir = 4
  else dir = 2 end
  return dir
end

---------------------------------------------------------------------------------------------
function CActor:findAngleIntoWind()
  local dir = self:getDirFromFacing() - 1 -- Move from 1-4 to 0-3

  local my_ang = dir * 90
  local wind_ang = (self.game.weather.windDirection-1) * 90
  local diff = tools.getSignedAngleDifference(my_ang, wind_ang)
  return diff
end
---------------------------------------------------------------------------------------------
function CActor:getCurrentMoveCooldownAtPosition(xy)
  local speed = self:getCurrentMoveSpeedAtPosition(xy)
  if speed >= 1 then
    return 0
  end
  return (1 - speed) -- Some value that goes to 'make up' the delay
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:addText(text)
  self.game:addText(text)
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:attachParticleWithNameAndAngle(name, angle, init_state)
  self.attachedParticles[name] = self.game.particleManager:addParticleEffect(name, self.drawPosition, angle, self, nil, init_state, false)
  return self.attachedParticles[name]
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:getAttachedParticleWithName(name)
  return self.attachedParticles[name]
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:getMeleeWeaponData()
  if self.meleeInventoryID == 0 then
    return self.game:getObjectDataWithObjectType("fists")
  end
  return self:getInventoryItemWithID(self.meleeInventoryID)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getLegData()
  return self:getInventoryItemWithID(self.feetInventoryID)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getTopData()
  return self:getInventoryItemWithID(self.bodyInventoryID)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getCloakData()
  return self:getInventoryItemWithID(self.cloakInventoryID)
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:updateMeleeVisualCooldownTime(tick)
  self.meleeWeaponVisualCooldownTime = math.max(self.meleeWeaponVisualCooldownTime - tick, 0)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:updateIsShielding()
  self.isShielding = self:hasShield() and self.shieldCooldownTime == 0
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:hasShield()
  return self.shieldInventoryID ~= 0
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:getShieldData()
  return self:getInventoryItemWithID(self.shieldInventoryID)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getHelmetData()
  return self:getInventoryItemWithID(self.headInventoryID)
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getArmourValuesOfObject(obj)
  local p, m = obj.physicalDef, obj.magicalDef
  local frac = 1--self.game:getMultiplierFromDurability(obj)
  -- Alter by durability
  p = p * frac
  m = m * frac
  return p, m
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getStatusEffectDefValuesOfObject(obj)
  local rot = obj.rotDef
  local mad = obj.madDef
  local stun = obj.stunDef
  local torpor = obj.torporDef
  local blind = obj.blindDef
  local bleed = obj.bleedDef
  local flame = obj.flameDef
  local poison = obj.poisonDef
  local wet = obj.wetDef or 0

  local frac = 1--self.game:getMultiplierFromDurability(obj)
  -- Alter by durability
  rot = rot * frac
  mad = mad * frac
  stun = stun * frac
  torpor = torpor * frac
  blind = blind * frac
  bleed = bleed * frac
  flame = flame * frac
  poison = poison * frac
  wet = wet * frac

  return rot, mad, stun, torpor, blind, bleed, flame, poison, wet
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getDeterioratedShieldValueOfObject(obj)
--  local s = obj.shieldBlockFraction
  --local frac = 1--self.game:getMultiplierFromDurability(obj)
  -- Alter by durability
  --s = s * frac

  return obj.shieldBlockFraction
end


----------------------------------------------------------------------------------------------------------------------------
function CActor:getRangedWeaponData()
  if self.rangedInventoryID == 0 then return nil end
  return self:getInventoryItemWithID(self.rangedInventoryID)
end

--------------------------------------------------------
function CActor:getFreeID()
  local id = 1

  for _, v in pairs(self.inventory) do
    if v.ID >= id then id = v.ID + 1 end
  end
  return id
end
--------------------------------------------------------
function CActor:getAmmoForCurrentRangedWeapon()
  local s = nil
  local ranged_data = self:getRangedWeaponData()
  if ranged_data ~= nil then
    local item = nil
    if ranged_data.sprite == "crossbow" then
      item = self:findInventoryObjectWithName("bolt")
    elseif ranged_data.sprite == "shortbow" then
      item = self:findInventoryObjectWithName("arrow")
    elseif ranged_data.sprite == "longbow" then
      item = self:findInventoryObjectWithName("arrow")
    else
      item = self:findInventoryObjectWithName(ranged_data.objectType)
    end
    if item then
      s = item.count
    end
  end
  return s
end

--------------------------------------------------------
function CActor:getAmmoObjectDataForCurrentRangedWeapon()
  local item = nil
  local ranged_data = self:getRangedWeaponData()
  if ranged_data ~= nil then
    if ranged_data.sprite == "crossbow" then
      item = self:findInventoryObjectWithName("bolt")
    elseif ranged_data.sprite == "shortbow" then
      item = self:findInventoryObjectWithName("arrow")
    elseif ranged_data.sprite == "longbow" then
      item = self:findInventoryObjectWithName("arrow")
    else
      item = self:findInventoryObjectWithName(ranged_data.objectType)
    end
  end
  return item
end

--------------------------------------------------------
function CActor:reduceAmmoForCurrentRangedWeapon(amount)
  amount = amount or 1
  local s = nil
  local ranged_data = self:getRangedWeaponData()
  if ranged_data ~= nil then
    local item = nil
    if ranged_data.sprite == "crossbow" then
      item = self:findInventoryObjectWithName("bolt")
    elseif ranged_data.sprite == "shortbow" then
      item = self:findInventoryObjectWithName("arrow")
    elseif ranged_data.sprite == "longbow" then
      item = self:findInventoryObjectWithName("arrow")
    else
      item = self:findInventoryObjectWithName(ranged_data.objectType)
    end
    if item then
      s = math.max(0, item.count - amount)
      self.inventory[item.ID].count = s
    end
  end

  return s
end

--------------------------------------------------------
function CActor:addObjectToInventory(name, count, fanfare)
  if fanfare == nil then fanfare = true end
  if type(name) == "table" then name = name[1] end -- Some things pass in a table of values and we don't want that
  assert(name, "This function requires a name")
  local game = self.game
  local id = 1 -- NEVER 0 as that represents a 'null' object
  count = count or 1

  if name == "ship_title" or name == "fake_ship_title" then
    self.actorManager.game:tutorial("ship_entry")
  end

  local original_data = self.game:getObjectDataWithObjectType(name)
  if original_data.reqID and not self.game:isDedicatedToGod("lordsOfDust") then
    self.game:tutorial("identification")
  end
  assert(original_data, "Cannot add object with name: " .. name .. " to inventory")

  -- Report if we've collected enough of something to repair/make something else
  local inventory_panel = self.game.inventoryPanel
  if inventory_panel then
    for _, v in pairs(self.game.objectData) do
      if v.use == "repair" or v.use == "complete" or v.use == "brew" then
        local amount_needed, _ = inventory_panel:getAmountOfItemNeededToRepairObjectData(v)

        if v.use == "complete" then
          amount_needed   = inventory_panel:getAmountOfItemNeededToCompleteObjectData(v)
        elseif v.use == "brew" then
          amount_needed   = inventory_panel:getAmountOfItemNeededToBrewObjectData(v)
        end

        local resource_data   = inventory_panel:getRepairMaterialData(v)

        if resource_data.objectType == name then
          if amount_needed and resource_data then
            local current_count = inventory_panel:getObjectCountFromObjectType(resource_data.objectType)
            if current_count < amount_needed and current_count + count >= amount_needed then
              self.game:addRisingTextToActorWithID(self.actorManager.player.ID, "Enough " .. resource_data.name .. " to " .. v.useVar3 .. "!", colourList[WHITE])
              self.game:addText("You have {col1}" .. resource_data.name .. "{white} x" .. current_count + count .. ", enough to {col1}" .. v.useVar3 .. "{white}!")
              break
            end
          end
        end
      end
    end
  end

  -- Record keys collected in each dungeon so we know which ones to destroy
  if self.isPlayer and original_data.category == "key" then
    self.game:recordDungeonKeysCollected(name)
  end

  if self.isPlayer and original_data.isUnique then
    LogInfo("Player found unique item!")
    self.game:recordUniqueObjectFound(name)
  end


  -- Tag the achievements system if necessary
  if self.isPlayer then
    local tag = original_data.achievementTag

    if tag then
      game:processAchievement(tag, 1)
    end

    if original_data.category == "wand" or original_data.category == "potion" or original_data.category == "ointment" then
      game:processAchievement(name, 1)
    end
  end
--  print("Adding " .. count .. " of " .. name)

  -- If a 'stock' object already exists for this item, just add to it
  if original_data.stacks then
    id = self:getFreeID()

    local object_in_inventory = self:findInventoryObjectWithName(name)
    if object_in_inventory ~= nil then -- Already got one of these
      object_in_inventory.count = object_in_inventory.count + count
--      print("Item: " .. name .. ":" .. object_in_inventory.count)
      if self.isPlayer then
        self:setInventoryObjectSpeechProperties(name, object_in_inventory.count)
        self:checkInventoryForSpecialSetsAndAddProperties()

        if name == "witch_solvent_herb" then
          self.game:summonOnTiles("ghost", "bones", 4)
        end
      end

      return object_in_inventory.ID
    else -- Add the first of its kind
      local obj_data = self:createInventoryDataWithNameAndID(name, id)

      self.inventory[id] = obj_data
      self.inventory[id].count = count

      if self.isPlayer then
        self:setInventoryObjectSpeechProperties(name, count)
        self:checkInventoryForSpecialSetsAndAddProperties()

        if name == "witch_solvent_herb" then
          self.game:summonOnTiles("ghost", "bones", 4)
        end
      end
      return id
    end
  end

  -- Okay, add one or more of these things as individual objects
  for _ = 1, count do
    id = self:getFreeID()
    local obj_data = self:createInventoryDataWithNameAndID(name, id)

    if name == "lore" then
      local all_keys = {}
      for k, _ in pairs(G_Strings.lore) do
        all_keys[#all_keys+1] = k
      end

      local index = ((id * 777) % #all_keys)
      assert(index > 0, "Index must be larger than zero")
      LogInfo("Index: " .. index)
      local str = G_Strings.lore[all_keys[index]]
      obj_data.description = tools.decayString(str)
    end

    self.inventory[id] = obj_data
  end

  if original_data.reqID and not self.game:isDedicatedToGod("lordsOfDust") then
    self.game:tutorial("identification")
  end

  if self.isPlayer then
    self:setInventoryObjectSpeechProperties(name, count)
    self:checkInventoryForSpecialSetsAndAddProperties()
  end

  return id
end
--------------------------------------------------------
function CActor:printPosition()
  LogInfo("Actor ID:" .. self.ID .. " at XY: " .. self.position.x .. ", " .. self.position.y )
end
--------------------------------------------------------
function CActor:setInventoryObjectSpeechProperties(object, count)
  assert(self.isPlayer, "Only players should be altering their Properties based on their inventory")
  self.game.speechArea:setProperty(object, count)
  local stats = self.game:getPlayerStats()

  if object == "witch_solvent_herb" then
    if stats.witchesHerbPositionsCollected == nil then
      stats.witchesHerbPositionsCollected = {}
    end

    if not self.actorManager.game:getCurrentWorldData().dungeonType then
      local index = self.game:getIndexCodeFromZoomPosition()
      stats.witchesHerbPositionsCollected[index] = true
    end
  end
end
---------------------------------------------------------
function CActor:checkInventoryForSpecialSetsAndAddProperties()
  self.game.speechArea:triggerSubProperties()
end
--------------------------------------------------------
function CActor:createInventoryDataWithNameAndID(name, id)
  local original_data = self.game:getObjectDataWithObjectType(name)
  local obj_data = tools.deepcopy(original_data)
  obj_data.count          = 1
  obj_data.objectType     = name
  obj_data.ID             = id
  obj_data.durability     = original_data.durability
  obj_data.maxDurability  = obj_data.durability
  return obj_data
end

--------------------------------------------------------
function CActor:findInventoryObjectWithCategory(cat)
  for _, v in pairs(self.inventory) do
    local original_data = self.game:getObjectDataWithObjectType(v.objectType)
    if original_data.category == cat then return v end
  end
  return nil
end
--------------------------------------------------------
function CActor:findInventoryObjectIDWithCategory(cat)
  for _, v in pairs(self.inventory) do
    local original_data = self.game:getObjectDataWithObjectType(v.objectType)
    if original_data.category == cat then return v.ID end
  end
  return nil
end

--------------------------------------------------------
function CActor:findInventoryObjectWithName(name)
  for _, v in pairs(self.inventory) do
    if v.objectType == name then
      return v
    end
  end
  return nil
end

--------------------------------------------------------
function CActor:findAllUnidentifiedObjectsExcludingThis(object)
  local list = {}
  for _, v in pairs(self.inventory) do
    if object == nil or object.objectType ~= v.objectType then
      if v.reqID and not self.game:isObjectIdentified(v.ID) then
        list[#list+1] = v
      end
    end
  end
  return list
end

--------------------------------------------------------
function CActor:findAllBrokenObjects()
  local list = {}
  for _, v in pairs(self.inventory) do
    if v.durability == 0 and v.maxDurability > 0 then
      list[#list+1] = v
    end
  end
  return list
end
--------------------------------------------------------
function CActor:findInventoryObjectWithUseFX(name)
  for _, v in pairs(self.inventory) do
    if v.useFX1 == name or v.useFX2 == name then
      return v
    end
  end
  return nil
end


--------------------------------------------------------
function CActor:equip(id)
  local thing = self.inventory[id]
  local original_data = self.game:getObjectDataWithObjectType(thing.objectType)
  local location_id = G_Globals.categoryToLocationIDs[original_data.category]
  if location_id then
    self:setMeleeInventoryID(location_id, id)
  end
end

--------------------------------------------------------
function CActor:setMeleeInventoryID(location_id, id)
  self[location_id] = id
end

--------------------------------------------------------
function CActor:toggleInventoryID(location_id, id)
  if self[location_id] == id then
    self[location_id] = 0
  else
    self[location_id] = id
  end
end

--------------------------------------------------------
function CActor:getRawMeleeStats()
  local data = self:getMeleeWeaponData()
  return data.physicalMeleeDam, data.magicalMeleeDam
end

--------------------------------------------------------
function CActor:getRawMeleeStatusEffectStats()
  local data = self:getMeleeWeaponData()
  return data.rotMelee, data.madMelee, data.torporMelee, data.blindMelee, data.bleedMelee,  data.flameMelee
end

--------------------------------------------------------
function CActor:getFinalMeleeStats(hilighted_item, is_leveling_up, get_as_DPS)
  if not self.isPlayer then return self:getRawMeleeStats() end

  local p, m, var = self.game:getTotalPlayerMeleeAttackStatsAfterEquipmentDegradation(hilighted_item, get_as_DPS)

  if is_leveling_up or hilighted_item ~= nil then
    p, m = self:getMeleeDamageModifiedByPlayerStats(p, m, self.game:getPotentialPlayerStats())
  elseif hilighted_item == nil then
    p, m = self:getMeleeDamageModifiedByPlayerStats(p, m, self.game:getPlayerCurrentAttributes())
  end

  return p, m, var
end

--------------------------------------------------------
-- Note, this item might NOT be a weapon!
-- It could be a luck-increasing item
function CActor:getFinalMeleeCrit(hilighted_item, is_leveling_up)
  if not self.isPlayer then return self.actorData.luck end

  local c = self.game:getMeleeCritChance(hilighted_item, is_leveling_up)

  if is_leveling_up or hilighted_item ~= nil then
    c = self:getCriticalChanceModifiedByPlayerStats(c, self.game:getPotentialPlayerStats())
  elseif hilighted_item == nil then
    c = self:getCriticalChanceModifiedByPlayerStats(c, self.game:getPlayerCurrentAttributes())
  end

  if self.isPlayer then
    local current_weapon = self:getInventoryItemWithID(self.meleeInventoryID)
    local bonus = 0
    if hilighted_item and (hilighted_item.category == "shield" or hilighted_item.category == "melee") then
      if  (hilighted_item.category ~= "shield" and not self:hasShield())
      and (hilighted_item.category == "melee" and hilighted_item.hands == 1) and hilighted_item.category ~= "shield" then
        bonus = G_Globals.oneHandedCritBonus
      end
    elseif current_weapon and not self:hasShield() and current_weapon.hands == 1 then
      bonus = G_Globals.oneHandedCritBonus
    end

    c = math.min(c + bonus, 1)
  end

  return c
end
--------------------------------------------------------
function CActor:getFinalRangedCrit(hilighted_item, is_leveling_up)
  if not self.isPlayer then return self.actorData.luck end

  local c = self.game:getRangedCritChance(hilighted_item, is_leveling_up)

  if is_leveling_up or hilighted_item ~= nil then
    c = self:getCriticalChanceModifiedByPlayerStats(c, self.game:getPotentialPlayerStats())
  elseif hilighted_item == nil then
    c = self:getCriticalChanceModifiedByPlayerStats(c, self.game:getPlayerCurrentAttributes())
  end

  return c
end

----------------------------------------------------------------
function CActor:getKillableEnemyAtWorldXY(x, y)
  local dict = self.actorManager.creaturesAtXYDictionary[x .. ":" .. y]
  if not dict then return end

  for _, v in pairs(dict) do
    if v.position.x == x and v.position.y == y and self:isKillableEnemy(v) then
      return v
    end
  end
end

--------------------------------------------------------
function CActor:getFinalRangedStats(hilighted_item, is_leveling_up, get_as_dps)
  if self.isPlayer == false then return self:getRawRangedStats() end

  local p, m, var = self.game:getTotalPlayerRangedAttackStatsAfterEquipmentDegradation (hilighted_item, get_as_dps)

  if is_leveling_up or hilighted_item ~= nil then
    p, m = self:getRangedDamageModifiedByPlayerStats(p, m, self.game:getPotentialPlayerStats())
  elseif hilighted_item == nil then
    p, m = self:getRangedDamageModifiedByPlayerStats(p, m, self.game:getPlayerCurrentAttributes())
  end

  return p, m, var
end

--------------------------------------------------------
function CActor:getFinalMeleeStatusEffectStats(hilighted_item, is_leveling_up)
  if self.isPlayer == false then return self:getRawMeleeStatusEffectStats() end

  return self.game:getTotalPlayerMeleeStatusEffectStatsAfterEquipmentDegradation(hilighted_item, is_leveling_up)
end

--------------------------------------------------------
function CActor:getFinalRangedStatusEffectStats(hilighted_item, is_leveling_up)
  if self.isPlayer == false then return self:getRawRangedStatusEffectStats() end

  return self.game:getTotalPlayerRangedStatusEffectStatsAfterEquipmentDegradation(hilighted_item, is_leveling_up)
end

--------------------------------------------------------
-- NOTE: Range is currently unaffected by player stats
function CActor:getFinalPlayerRange(hilighted_item, is_leveling_up)
  assert(self.isPlayer, "Cannot ask for Player's range of a non-player actor!")
  return self.game:getRangedDistanceAfterEquipmentAndStatusAlteration (hilighted_item, is_leveling_up)
end

--------------------------------------------------------
function CActor:getFinalPotentialRangedShotRange()
  -- Range is currently unaffected by player stats
  local r = nil

  if self.isPlayer then
    r = self:getFinalPlayerRange()
  else
    r = 0
    local data = self:getRangedWeaponData()
    if data ~= nil then
      r = data.range
    else
      r = math.max(self.sightDistance, self.smellDistance) -- This thing doesn't have a ranged weapon, so use sight instead
    end
  end
  return r or 0
end

--------------------------------------------------------
-- Not used by any other creatures
function CActor:isActorAgainstNonTransparentCell()
  local map = self.map
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local x = self.position.x + dir_xy[1]
    local y = self.position.y + dir_xy[2]
    if map:isPositionInMapXYZeroIndexed(x, y) and not map:isTransparentXYZeroIndexed(x, y) then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function CActor:isActorStandingInCover()
  local map = self.map
  local x = self.position.x
  local y = self.position.y
  if map:isPositionInMapXYZeroIndexed(x, y) and not map:isTransparentXYZeroIndexed(x, y) then
    return true
  end
  return false
end

--------------------------------------------------------
-- This value is added to the Sight range of anyone looking for this actor
function CActor:getVisibilityModifier()
  local game = self.game
  if game:isWorldOutside() then return 0 end -- The Overworld does not deal with stealth

  local vis = self.actorData.visibilityModifier -- This starts at -3 for the player because he is usually wielding a lantern
  if self.isPlayer then
    vis = vis - game:getStealthAfterEquipmentAndStatusAlteration ()
  end
  return vis
end

--------------------------------------------------------
function CActor:getRawRangedStats()
  local data = self:getRangedWeaponData()
  assert(data, "Cannot have a nil here")
  return data.physicalRangedDam, data.magicalRangedDam
end

--------------------------------------------------------
function CActor:getMeleeDamageModifiedByPlayerStats(p, m, player_data)
  -- Multiply the stats by whatever bonuses other items have conveyed
  p = p * player_data.physicalMeleeDamMult
  m = m * player_data.magicalMeleeDamMult

  -- Alter stats by player attributes
  if G_UseStatsToScaleDamage then
    p = self:applyCurveToDamage(p, player_data.strength)
    m = self:applyCurveToDamage(m, player_data.intellect)
  end

  p = math.ceil(p)
  m = math.ceil(m)

  return p, m
end

--------------------------------------------------------
function CActor:getRangedDamageModifiedByPlayerStats(p, m, player_data)
  -- Multiply the stats by whatever bonuses other items have conveyed
  p = p * player_data.physicalRangedDamMult
  m = m * player_data.magicalRangedDamMult

  -- Alter stats by player attributes
  if G_UseStatsToScaleDamage then
    p = self:applyCurveToDamage(p, player_data.finesse)
    m = self:applyCurveToDamage(m, player_data.intellect)
  end

  p = math.ceil(p)
  m = math.ceil(m)

  return p, m
end

--------------------------------------------------------
function CActor:isSurroundedByTile(tile)
  return self.map:isWorldXYSurroundedByTile(self.position.x, self.position.y, tile)
end

--------------------------------------------------------
function CActor:getCriticalChanceModifiedByPlayerStats(c, player_data)
  -- Multiply the stats by whatever bonuses other items have conveyed
  local luck = player_data.luck
  if self:isLuckActive() then
    luck = luck + G_Globals.luckPowerBonus
  end

  return math.min(1, c + luck * G_Globals.luckToCrit)
end

--------------------------------------------------------
function CActor:getRangedDistanceModifiedByPlayerStats(r, player_data)
  -- Multiply the stats by whatever bonuses other items have conveyed
  return r
end
--------------------------------------------------------
function CActor:setFacingFromAngle(angle)
  local direction = 1 + math.floor(angle / 90)
  self:setFacingFromDirection(direction)
end

--------------------------------------------------------
function CActor:getSailVectorBasedOnFacingAndWindDirection()
  local sailing_in_deep_sea = self.game:isWorldOutside() and self.isSailing and self:isSurroundedByTile("sea")
  if sailing_in_deep_sea then
  -- Fake a movement angle based on the player's current facing if being blown along
    local move_vec = {0,0}
    local facing_dir = self:getDirFromFacing()
    local ang = math.abs(self:findAngleIntoWind())
--    if ang ~= 0 then -- If heading into the wind, then stop
      move_vec[1] = tools.aroundNESW[facing_dir][1]
      move_vec[2] = tools.aroundNESW[facing_dir][2]
--    end
    return move_vec
  end
  return nil
end


--------------------------------------------------------
function CActor:setSailingFacingBasedOnInputDirection(dir)
  local facing_dir = self:getDirFromFacing()

  local diff = (dir-1) - (facing_dir-1)
  if diff == 3  then diff = -1 end -- Limit the turning speed
  if diff == -3 then diff = 1 end

  local flip = math.abs(diff) == 2 -- Check if we're flipping direction BEFORE we limit the directional change

  diff = math.clamp(diff, -1, 1)

  -- Always turn away from the wind when trying to turn 180 degrees
  facing_dir = facing_dir + diff
  if facing_dir < 1 then facing_dir = 4 elseif facing_dir > 4 then facing_dir = 1 end

  self.direction = facing_dir
  self:setFacingFromDirection(facing_dir)

  local ang = math.abs(self:findAngleIntoWind())

  if ang == 0 then
    -- Okay, we're flipping, so always flip AWAY from the wind
    if flip then
      facing_dir = facing_dir + 2; if facing_dir > 4 then facing_dir = facing_dir - 4 end
      self.direction = facing_dir
      self:setFacingFromDirection(facing_dir)
--      ang = math.abs(actor:findAngleIntoWind())
    end
  end
end

--------------------------------------------------------
function CActor:setFacingFromDirection(direction)
  if self.directions ~= 1 then
    if direction == 4 then self.facingLeft = true;   self.facingUp   = false; self.facingDown = false end
    if direction == 2 then self.facingLeft = false;  self.facingUp   = false; self.facingDown = false end
    if direction == 1 then self.facingUp   = true;   self.facingDown = false end
    if direction == 3 then self.facingDown = true;  self.facingUp   = false end
    self.direction = direction
    self.timeSinceForcedFacing = 0
  end
end

--------------------------------------------------------
function CActor:setFacingFromVector(v)
  if self.directions ~= 1 then
    if v.x < 0 then self.facingLeft = true;   self.facingUp   = false; self.facingDown = false end
    if v.x > 0 then self.facingLeft = false;  self.facingUp   = false; self.facingDown = false end
    if v.y < 0 then self.facingUp   = true;   self.facingDown = false end
    if v.y > 0 then self.facingUp   = false;   self.facingDown = true end
    self.direction = tools.getNESWDirFromXY(v.x, v.y)
    self.timeSinceForcedFacing = 0
  end
end

--------------------------------------------------------
function CActor:applyCurveToDamage(damage, stat)
--  local guaranteed_step = math.floor(stat / 5)
  local frac = stat    / G_Globals.statSoftCap
  --frac = quadEaseOut(frac)
  if damage > 0 then
    return math.lerp(damage, damage * G_Globals.maxAttributeDamageMultiplier, frac)--damage + guaranteed_step-- math.max(math.floor(stat / 5), lerp(damage, damage * gGlobals.maxAttributeDamageMultiplier, frac))
  end

  return 0
end

--------------------------------------------------------
function CActor:getAllDefStats(alt_item)
  local p, m = 0,0

  -- Set up a temp table of what's in each of the standard locations on the player's body
  local ids = {}
  for location, locationID in pairs(G_Globals.categoryToLocationIDs) do
    ids[location] = self:getInventoryItemWithID(self[locationID])
  end

  -- Override the one that the Alt item belongs to
  if alt_item ~= nil then
    ids[alt_item.category] = alt_item
  end

  for _, v in pairs(ids) do
    if v ~= nil then
      local p2, m2 = self:getArmourValuesOfObject(v)
      p = p + p2
      m = m + m2
    end
  end

  if alt_item == nil then
    p, m = self:getDefStatsModifiedByPlayerStats(p, m, self.game:getPlayerCurrentAttributes())
  else
    p, m = self:getDefStatsModifiedByPlayerStats(p, m, self.game:getPotentialPlayerStats())
  end

  return p, m
end

--------------------------------------------------------
function CActor:getAllStatusEffectDefStats(alt_item)
  local rot, mad, stun, torpor, blind, bleed, flame, poison, wet = 0,0,0,0,0,0,0,0,0

  -- Set up a temp table of what's in each of the standard locations on the player's body
  local ids = {}
  for location, locationID in pairs(G_Globals.categoryToLocationIDs) do
    ids[location] = self:getInventoryItemWithID(self[locationID])
  end

  -- Override the one that the Alt item belongs to
  if alt_item ~= nil then
    ids[alt_item.category] = alt_item
  end

  for _, v in pairs(ids) do
    if v ~= 0 then
      local rot2, mad2, stun2, torpor2, blind2, bleed2, flame2, poison2, wet2 = self:getStatusEffectDefValuesOfObject(v)
      rot     = rot + rot2
      mad     = mad + mad2
      stun    = stun + stun2
      torpor  = torpor + torpor2
      blind   = blind + blind2
      bleed   = bleed + bleed2
      flame   = flame + flame2
      poison  = poison + poison2
      wet     = wet + wet2
    end
  end


  return rot, mad, stun, torpor, blind, bleed, flame, poison, wet
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getDefStatsModifiedByPlayerStats(p, m, player_data)
  p = p * player_data.physicalDefMult
  m = m * player_data.magicalDefMult
  return p, m
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getInventoryItemWithID(id)
  return self.inventory[id]
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:getInventoryItemWithObjectType(name)
  for _, v in pairs(self.inventory) do
    if v.objectType == name then
      return v

    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:getObjectDataWithObjectType(name)
  local data = self.game:getObjectDataWithObjectType(name)
  assert(data, "No object with name: " .. name)
  return name
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:setStatsFromPlayerData(data)
  self:setHealth(data.currentAttributes.health)
  self.maxHealth = data.currentAttributes.maxHealth
  self.energy    = data.currentAttributes.energy
  self.maxEnergy = data.currentAttributes.maxEnergy
  self.isSailing = data.isSailing
end

----------------------------------------------------------------------------------------------------------------------------
-- Actually just adds an entry with that name, and a boolean to say 'I have this'
function CActor:addSkill(id)
  assert(self.actorManager.actionClass:getActionDataWithName(id) ~= nil, "Attempted to add a null Power name")
  self.skills[id] = true
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:deteriorateItem(data)
  if data == nil then return end

  local name = self.game:getModifiedObjectName(data)

  if data.rotStyle == "use" and data.rotPerUse and data.rotPerUse > 0 then
    local rot = data.rotPerUse
    if self.isPlayer and self.game:isDedicatedToGod("lordsOfDust") then
      rot = math.ceil(rot / 2)
--      if tools.random() < 0.5 then
--        self.game:addText("You operate the {col1}" .. data.category .. "{white}correctly! It does not deteriorate!")
--        self.game:addRisingTextToActorWithID(self.ID, "No deterioration!", colourList[WHITE])
--      return
--      end
    end

    data.durability = math.max(data.durability - rot, 0)
    if data.durability <= 0 then
      self.game:addText("The " .. name .. " breaks.")
      self.game:addRisingTextToActorWithID(self.ID, "Broken!", colourList[WHITE])
      G_playSFXRSound("item_break")
    else
      if rot ~= data.rotPerUse then
        self.game:addText("Your devotion means the " .. name .. " deteriorates less than usual.")
      else
        self.game:addText("The " .. name .. " deteriorates.")
      end
    end
  end
end
----------------------------------------------------------------------------------------------------------------------------
function CActor:reportTaboos(data)
  if data == nil then return end
  if data.objectType == "potion_water" then return end
  if self.isPlayer then
    if data.category == "potion" or data.category == "ointment" then self.game:reportUseOfMedicine() end
    if data.category == "food" then self.game:reportUseOfFood() end
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActor:performPendingActionAtTargetLocation(pending)
  local id      = pending.id
  local radius  = pending.radius
  local targets     = {}

  local pos = self.targetedOffset + self.position
  local err = false
  if pending.noPrediction then
    if not pending.playerDoesNotBlockTarget then
      local c = self.actorManager:getCreatureAtWorldXY(pos.x, pos.y)
      if c and c.isPlayer then
        err = true
      end
    end
  elseif self.isPlayer then
    if not self.game.cursorOverValidLocation then
      self.game:addRisingTextToActorWithID(self.ID, "Invalid target!", colourList[WHITE])
      G_playSFXRSound("error")
      self.cursorOverValidLocation = false
      return
    end

    self.cursorOverValidLocation = false
  else -- Only the player has 'legal target positions'
    if not self:getLOMToWorldXY(pos.x, pos.y, pending.creatureBlocksTarget, pending.playerDoesNotBlockTarget) then
      err = true
    end

    if not err and not self:canNavigateToWorldXY(pos.x, pos.y) then
      err = true
    end
  end

  if err then
    return
  end

  if pending.object then
    self:deteriorateItem(pending.object)
    self:reportTaboos(pending.object)
    self.game:increaseIdentification(pending.object)
  end

  local max = radius
  for y = -radius, radius do
    for x = -radius, radius do
      local d = math.max(math.abs(x) + math.abs(y))
      if d < max then
        local a = self.actorManager:getCreatureAtWorldXY(pos.x + x, pos.y + y) -- DO NOT PRE-CULL THIS LIST'S DEAD THINGS ETC
        if a ~= nil then
          table.insert(targets, a)
        end
      end
    end
  end

  self:performActionWithNameAndTargets(id, targets, pos, pending.object)
end

------------------------------------------------------------------------------------
function CActor:performPendingActionInTargetDirection(pending)
  local id        = pending.id
  local distance  = pending.distance
  local targets   = {}
  local pos       = self.position

  self:deteriorateItem(pending.object)
  self:reportTaboos(pending.object)

  local closed_doors_block = true

  local spaces_traversed = 0
  for _ = 1, distance do
    pos = pos + self.targetDirection

    local cx, cy = self.map:convertWorldXYToMapXYZeroIndexed(pos.x, pos.y)
    if pending.passThroughLockedDoors then
      local root = self.map:getRootAtMapXYZeroIndexed(cx, cy)
      if CCellData.isLocked[root] then
        goto skip -- Skip testing the traversability of the terrain. It's a locked door and we pass through those.
      end
    end

   --                         (x,     y,     closed_doors_block, breakables_do_not_block,                       no_travel_out_out_bounds, ignore_creatures)
    if pending.passThroughWater
    and self:canFirePastXY(    pos.x, pos.y, closed_doors_block, pending.passThroughBreakables or false,        true,                     pending.passThroughCreatures) then
      local a = self.actorManager:getCreatureAtWorldXY(pos.x, pos.y)
      if a ~= nil then
        table.insert(targets, a)
      end
    elseif  self:canTraverseWorldXY(pos.x, pos.y, closed_doors_block, pending.passThroughBreakables or false,        true,                     pending.passThroughCreatures) then
      local a = self.actorManager:getCreatureAtWorldXY(pos.x, pos.y)
      if a ~= nil then
        table.insert(targets, a)
      end
    else
      break
    end

    ::skip::
    spaces_traversed = spaces_traversed + 1
  end

  if id == "sabotage" then
    self:performActionWithNameAndTargets(id, targets, pos, pending.object)
    return
  end

  if spaces_traversed == 0 then -- Only got one space
    if self.isPlayer then
      CActions.game:addRisingTextToActorWithID(self.ID, "Blocked!", {1,1,1,1})
      G_playSFXRSound("error")
    end
    return nil
  end

  --                                   id, targets, pos, object)
  self:performActionWithNameAndTargets(id, targets, pos, pending.object)
end

------------------------------------------------------------------------------------
function CActor:checkIfActivatedByPlayer()
  if self:getIsOnScreen() and self:getIsVisibleToPlayer() then
    LogInfo("You saw boss")
    return true
  end

  local enemy, dist = self.actorManager:getNearestLocalEnemyAndDistance(self) -- In this case an 'enemy' is anything of the player faction
  if enemy and dist < G_Globals.minibossActivationDistance then
    LogInfo("Boss got close to: " .. enemy.actorType)
    return true
  end

  return false
end

------------------------------------------------------------------------------------
function CActor:forceAwake(mute)
--  self.isInactiveUntilSeen = false

  if self.sleepTime > 0 then
    if not mute and self:getIsVisibleToPlayer() and self.health > 0 then
      self:addText("{col1}" .. self:getCapitalisedDisplayName() .. "{white} wakes.")
      self:showAlert()
    end
    self.sleepTime = 0 -- Wake him up!
  end
end

------------------------------------------------------------------------------------
function CActor:showAlert()
  if self.actorData.isBoss then return end
  if self.actorType == "mimic" then return end
  if self.faction == "none" and (self.actorType ~= "doe" and self.actorType ~= "buck" and self.actorType ~= "silverwolf" and self.actorType ~= "boar") then return end

  if self:getIsVisibleToPlayer() then
    self.alertTimer = G_Globals.alertTimerSpriteTime
    if not G_SFXRSoundsPlaying["alert"] then
      G_playSFXRSound("alerted", 1, "alert")
    end
  end
end

------------------------------------------------------------------------------------
function CActor:performActionWithNameAndTargets(id, targets, pos, object)
  local action_data = self.actorManager.actionClass:getActionList()

  if action_data.name then LogInfo("Name: " .. action_data.name) end

  local data        = action_data[id]

  if self.isPlayer then
    if data.name then
      self:addText("You use: {col1}" .. data.name .. "{white}!")
    end
  end

  --                                       action_name,  actor,  data,    x_move, y_move, angle,  weapon_data, position
  self.actorManager:performActionWithActor(id,           self,  targets, nil,    nil,    nil,    object,      pos)
end
------------------------------------------------------------------------------------
function CActor:resetFramesUntilNavigationAvailable()
  G_PreRandomFunctionName = "resetFramesUntilNavigationAvailable"
  self.framesUntilNavigationAvailable = tools.random(5, 10)
end
------------------------------------------------------------------------------------
function CActor:reduceAvailableTime(t)
  self.availableTime = self.availableTime - t
end
------------------------------------------------------------------------------------
function CActor:reduceBlockTime(t)
  self.blockTime = self.blockTime - t
  if self.blockTime < 0 then self.blockTime = 0 end
end

------------------------------------------------------------------------------------
-- Add to the ammo pinned in an enemy that is released on death
function CActor:addAmmoStuckInCreature(t)
  if not self.ammoStuckInCreature then self.ammoStuckInCreature = {} end
  self.ammoStuckInCreature[#self.ammoStuckInCreature + 1] = t
end

------------------------------------------------------------------------------------
function CActor:alterMoveForSideStepRequirement(move_vec)
  if move_vec[1] == 0 and move_vec[2] == 0 then return move_vec end

  -- Check if we're trying to move directly into a solid object like a wall
  -- if so, side-step if possible
  local test_pos = self.position:clone()
  test_pos.x = test_pos.x + move_vec[1]
  test_pos.y = test_pos.y + move_vec[2]
  local nx, ny = self.map:convertWorldXYToMapXYZeroIndexed(test_pos.x, test_pos.y)
  local cell   = self.map:getCellXYZeroIndexed(nx, ny)
  local cell_data = CCellData.cellTypeArray[cell.typeIndex]
  if not cell_data.isWalkable then
    -- Okay! Walking into a wall!
    -- Check for a valid diagonal and side-step position, and alter the move_vec if both are clear
    local dir = tools.getNESWDirFromXY(move_vec[1], move_vec[2])

    local l_side_step = tools.aroundNESWLeft[dir]
    local r_side_step = tools.aroundNESWRight[dir]

    local l_side  = {self.position.x + l_side_step[1], self.position.y + l_side_step[2]}
    local r_side  = {self.position.x + r_side_step[1], self.position.y + r_side_step[2]}

    local l_diag  = {nx + l_side_step[1], ny + l_side_step[2]}
    local r_diag  = {nx + r_side_step[1], ny + r_side_step[2]}

    local closed_doors_block = false
    local breakables_do_not_block = false
    local no_travel_out_out_bounds = true
    local ignore_creatures = false

    -- Now choose a side to go down
    -- 1) Is left and left diag clear?

    if self:canTraverseMapXY(l_side[1], l_side[2], closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures)
    and self:canTraverseMapXY(l_diag[1], l_diag[2], closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures) then
      return l_side_step
    end

    -- 2) Is right and right diag clear?
    if self:canTraverseMapXY(r_side[1], r_side[2], closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures)
    and self:canTraverseMapXY(r_diag[1], r_diag[2], closed_doors_block, breakables_do_not_block, no_travel_out_out_bounds, ignore_creatures) then
      return r_side_step
    end
  end

  return move_vec
end

------------------------------------------------------------------------------------
function CActor:moveOrMelee(move_vec)
  if self:isFreeToMove() then
    if move_vec[1] ~= 0 or move_vec[2] ~= 0 then
      local action, target = self:prepareToMoveByXYAndReturnActionTypeAndTarget(move_vec[1], move_vec[2])
      if action ~= nil then
        if action == "wait" then
          self.availableTime = 0
          return true
        end

        self.lastMove = CVector(move_vec[1], move_vec[2])
        self.actorManager:performActionWithActor(action, self, target, move_vec[1], move_vec[2])
        return true
      end
    end
  end
  return false
end

------------------------------------------------------------------------------------
-- Allow AI to use Powers
function CActor:performNonMeleeSkill(debug_forced)
  local ability = debug_forced
  if ability == nil then ability = self:chooseSkillToUse() end
  if ability ~= nil then
    local data = self.actorManager.actionClass:getActionDataWithName(ability)
    -- Set up 'directional' abilities

    if data.targetingType == "direction" then
      local dx = self.target.position.x - self.position.x
      local dy = self.target.position.y - self.position.y
      if dx < -0.5 then dx = -1 elseif dx > 0.5 then dx = 1 else dx = 0 end
      if dy < -0.5 then dy = -1 elseif dy > 0.5 then dy = 1 else dy = 0 end

      self.targetDirection:set(dx, dy)

      self.pendingActionData = {id = ability, distance = data.distance or 1, radius = data.radius or 0, name = data.name, passThroughBreakables = data.passThroughBreakables, passThroughLockedDoors = data.passThroughLockedDoors, passThroughCreatures = data.passThroughCreatures, anyFloorTile = data.anyFloorTile, passThroughWater = data.passThroughWater}
      self:performPendingActionInTargetDirection(self.pendingActionData)
      return true
      -- Set up 'targeted location' abilities (using the target as a location, of course)
    elseif data.targetingType == "location" then
      local x = self.target.position.x
      local y = self.target.position.y
      if data.chooseNearbyUnoccupiedSpace then
        x, y = self.actorManager:findNearbyWorldXYForCreatureWithName(self.actorType, x, y, true)
      end

      if x then
        self.targetedOffset:set(x - self.position.x, y - self.position.y)
        self.pendingActionData =
        {
          id = ability,
          distance = data.distance or 1,
          radius = data.radius or 0,
          isBlockedByWalls = data.isBlockedByWalls,
          name = data.name,
          passThroughLockedDoors = data.passThroughLockedDoors,
          anyFloorTile = data.anyFloorTile,
          passThroughWater = data.passThroughWater,
--          cooldown = data.cooldown,
        }

        self:performPendingActionAtTargetLocation(self.pendingActionData)
        return true
      end
    else
      -- Perform 'other' abilities
      if self.actorManager:performActionWithActor(ability, self, self.target, 0, 0, 0, nil, self.target.position) then
        return true
      end
    end
  end
  return false
end

------------------------------------------------------------------------------------
function CActor:isAfflicted()
  for _, v in ipairs(G_Globals.statusNameToStatus) do
    if self[v] then
      LogInfo("actor is " .. v)
      return true
    end
  end
  return false
end


------------------------------------------------------------------------------------
function CActor:getFirstAfflictedActorInList(list)
  for _, v in ipairs(list) do
    if v:isAfflicted() then
      return v
    end
  end

  return
end
------------------------------------------------------------------------------------
function CActor:getActorWithLowestHealthInList(list, fraction_threshold)
  fraction_threshold = fraction_threshold or 1
  local lowest_health = 99999
  local actor = nil
  for _, v in ipairs(list) do
    if v.health < (v.maxHealth * fraction_threshold) and (v.health < lowest_health) then
      lowest_health = v.health
      actor = v
    end
  end

  return actor
end
------------------------------------------------------------------------------------
function CActor:chooseSkillToUse()
  local all_offensive = tools.deepcopy(self.actorData.offensiveActions)
  local all_support = tools.deepcopy(self.actorData.supportActions)

  -- Yes, it's kludgy, but we only want one breed of villager, so this overrides the actorData abilities
  if self.actorType == "villager" then
    if self.uniqueName == "archon1" then
      if all_offensive == nil then all_offensive = {} end
      all_offensive[#all_offensive + 1] = "deathGaze"
    end

    if self.displayName == "Roche" then
      if all_offensive == nil then all_offensive = {} end
      all_offensive[#all_offensive + 1] = "wandPush"
    end

    if self.actorManager.game.currentWorldName == "Barrow-Linn" then
      if all_offensive == nil then all_offensive = {} end
      all_offensive[#all_offensive + 1] = "moonBow"
    end

    if self.actorManager.game.currentWorldName == "Wintersholl" then
      if all_offensive == nil then all_offensive = {} end
      all_offensive[#all_offensive + 1] = "enrage"
    end
  elseif self.actorType == "guard" then
  end

  if all_support == nil and all_offensive == nil then
    return
  end

  local available = {}
  local potential = self:getPossibleActionsFromList(all_offensive) or {}-- Checks if any of the abilities are on cooldown
  local support   = self:getPossibleActionsFromList(all_support) or {}

  if support then
    for _, v in ipairs(support) do -- merge the two tables into one long string of things
      potential[#potential+1] = v
    end
  end

  local all_support_targets = {}

  local HEAL_FRACTION = 0.5

  local allies = self:getAllAlliesInLOSOfOther(self, true) -- true means 'include self'

  G_PreRandomFunctionName = "chooseSkillsToUse: choose random allies for ID: " .. self.ID
  allies = tools.getRandomisedArrayUsingToolRandom(allies)
  local lowest_hp_actor = self:getActorWithLowestHealthInList(allies, HEAL_FRACTION)
  local afflicted_actor = self:getFirstAfflictedActorInList(allies)
  local i_am_injured    = self.health < self.maxHealth * HEAL_FRACTION
  local i_am_afflicted  = self:getFirstAfflictedActorInList(self) ~= nil

  -- Preserve the old target
  local old_target = self.target -- preserve the old target

  for _, v in ipairs(potential) do
    -- At this point each potential ability could be a support or a non-melee attack
    local data = self.actorManager.actionClass:getActionDataWithName(v)
    -- Check if this is a support action, and switch the actor's target momentarily
    if data.isHeal then
      if data.targetingType == nil then
        if i_am_injured then
          all_support_targets[v]  = self
          self.target             = self
        else
          goto next -- No target for a Heal
        end
      elseif lowest_hp_actor then
        all_support_targets[v]  = lowest_hp_actor
        self.target             = lowest_hp_actor
      else
        goto next -- No target for a Heal
      end
    end

    if data.isCure then
      if data.targetingType == nil then
        if i_am_afflicted then
          all_support_targets[v]  = self
          self:setTarget(self) -- This targeting of the self doesn't usually happen. It's reserved for heals.
        else
          goto next -- No target for a Cure
        end
      elseif afflicted_actor then
        all_support_targets[v]  = afflicted_actor
        self:setTarget(afflicted_actor)
      else
        goto next -- No target for a Cure
      end
    end

    if data.isBuffSelf then
      if #allies > 0 and allies[1].ID == self.ID then
        all_support_targets[v] = allies[1]
        self:setTarget(allies[1]) -- Allies has already been sorted
      else
        goto next
      end
    end

    if data.isBuffOther then
      if #allies > 0 and allies[1].ID ~= self.ID then
        all_support_targets[v] = allies[1]
        self:setTarget(allies[1]) -- Allies has already been sorted
      else
        goto next
      end
    end

    -- These routines assume you have a target. We've hijacked these briefly to potentially point to injured allies
    if data.targetingType     == "direction"  then
      if  self:isTargetInCardinalDirectionRange(data.distance or 1) then
        available[#available+1] = v
      end
    elseif data.targetingType == "location"   then
      if self:isTargetInRange(data.distance or 1) then
        if data.minDistance == nil or not self:isTargetInRange(data.minDistance-1) then
          available[#available+1] = v
        end
      end
    elseif data.targetingType == "target" then
      if self.target and (data.distance == nil or self:isTargetInRange(data.distance)) then
        if data.minDistance == nil or not  self:isTargetInRange(data.minDistance-1) then
          available[#available+1] = v
        end
      end
    else
      if self.target and (data.minDistance == nil or not self:isTargetInRange(data.minDistance-1)) then
        -- Can drop through to here with heal potion and an actual target
        available[#available+1] = v
      end
    end
    ::next::
    self:setTarget(old_target) -- reset the target in case
  end

  G_PreRandomFunctionName = "chooseSkillToUse for ID: " .. self.ID
  local action = tools.getRandomMemberUsingNormalRandom(available)
  if all_support_targets[action] then
    self:setTarget(all_support_targets[action])
  end
  return action
end
------------------------------------------------------------------------------------
function CActor:cureAll()
  local had_effect = false
  for _, v in ipairs(G_Globals.statuses) do
    if self[v] and self[v] > 0 then
      self[v] = 0
      had_effect= true
    end
  end

  for _, v in pairs(G_Globals.statusNameToStatus) do
    if self[v] then
      self[v] = false
      had_effect = true
    end
  end
  return had_effect
end

------------------------------------------------------------------------------------
function CActor:isTargetInCardinalDirectionRange(r)
  if self.target == nil then return false end
  local dx = math.abs(self.target.position.x - self.position.x)
  local dy = math.abs(self.target.position.y - self.position.y)
  return (dx == 0 or dy == 0) and (dx <= r and dy <= r)
end
------------------------------------------------------------------------------------
function CActor:isTargetInRange(r)
  if self.target == nil then return false end
  return self:getDistanceToActor(self.target) <= r
end
------------------------------------------------------------------------------------
function CActor:setToCorpse(hide_particle)
  self.health = 0
  if self.isCorpse then return end

  self:killMainAttachedParticle() -- If the creature is made of particles, remove them

  if self.fallingTime == 0 and not hide_particle and self.actorData.deathParticle then
    self.game.particleManager:addParticleEffect(self.actorData.deathParticle, self.drawPosition, 0, nil)
  end

  self.isCorpse = true
  self.actorManager.numberOfLivingMonsters = self.actorManager.numberOfLivingMonsters - 1

  local start_x, start_y = self.map:convertWorldXYToMapXYZeroIndexed(self.position.x, self.position.y)
  if G_CreaturesBlockNav then
    self:clearNavigationCostAtMapXY(start_x,  start_y)
  end
  self.blockPosition = nil
  self.corpseDelay = 8

  if self.villageSim ~= nil then
    self.villageSim:registerDeathOfActor(self)
  end

  self.heightOffset = 0
  self.warp = false -- If we don't clear this then creatures don't look dead

  if self.fallingTime == 0 then
    self.drawPosition = self.position:clone()
    self.moveFraction = 1
  end
end
------------------------------------------------------------------------------------
function CActor:cleanupAttachedParticles()
  for k, v in pairs(self.attachedParticles) do
    if not gIsParticlePersistentTable[k] then
      v:kill()
    end
  end
end

------------------------------------------------------------------------------------
function CActor:setVisualsToCorpse(sound)
  self.animation = {self.actorData.corpse}

  if self.fallingTime > 0 then
    self.animation = {"null"}
  end

  local volume = self.actorManager:getVolumeOfSoundFromActor(self)

  self.animFrame = 1
  self.bucketOffset = -40
  self.corpseDelay = 0
  self.isShowingCorpse = true
  if sound ~= nil then
    G_playSFXRSound(sound, volume)
  end

  self:cleanupAttachedParticles()
end

--------------------------------------------------------
function CActor:killAllAttachedParticles()
  for _, v in pairs(self.attachedParticles) do
    v:kill()
  end

  if self.actorData.attachedParticle then
    local a = self:getAttachedParticleWithName(self.actorData.attachedParticle)
    if a then a:kill() end
  end
end
--------------------------------------------------------
function CActor:killAllAttachedParticleWithName(name)
  if self.attachedParticles[name] then
    self.attachedParticles[name]:kill()
    self.attachedParticles[name] = nil
  end
end

--------------------------------------------------------
function CActor:killMainAttachedParticle()
  if self.actorData.attachedParticle then
    local a = self:getAttachedParticleWithName(self.actorData.attachedParticle)
    if a then a:kill() end
  end
end
----------------------------\
-- For each effect type, we created an XY-keyed dictionary of cells that are affected
function CActor:alterStatusEffectsNearStatusTurretCellsInEffectXYDictionary(effect_xy_dictionary, t)
  local affected = false
  for effect, dict in pairs(effect_xy_dictionary) do
    local pos = self.position
    if dict[pos.x .. ":" .. pos.y] then
      self:alterStatusEffectFractionAndReturnIfAffected(effect, G_Globals.statusTurretEffectPerTick * t)
      if self.isPlayer then affected = true end
    end
  end

  if self.isPlayer then
    if affected then
      self.actorManager.game:addCorruptionEffect()
    end

    local dist = math.max(self:getClosestStatusTurretDistance()-1) -- This will be at least 1 because we can't stand on it!
    local max_dist = G_Globals.statusTurretEffectRadius -- Reduce by one because we'd like there to be a notional zero standing next to the tile
    local strength = math.clamp(1 - (dist / max_dist), 0, 1)
    G_Globals.statusTurretVolume = strength
  end

end

--------------------------------------------------------
function CActor:getClosestStatusTurretDistance()
  local min_dist = 99999
  for _, v in ipairs(self.map.allStatusTurretTileData) do
    local dx = math.abs((self.position.x+1) - v.cell.x)
    local dy = math.abs((self.position.y+1) - v.cell.y)
    local d = math.max(dx, dy)
    if d <= min_dist then
      min_dist = d
    end
  end
  return min_dist
end

--------------------------------------------------------
function CActor:hitBySpikes(attacker_id)
  local causal_actor = nil
  if attacker_id then causal_actor = self.actorManager:getActorWithID(attacker_id) end

  local loss = math.ceil(self.maxHealth * .25)
  self:reduceHealthAndDieIfAppropriate(loss)

  -- A horrible, separate area where I'm faking Retribution stats
  if causal_actor and self:isRetributionActive() then
    self.powers.retribution = 0
    if self.isPlayer then
--      self.game:addText("{col2}*************{white} Retribution! {col2}*************")
    end
    local mult = G_Globals.retributionFraction-- Send some of this back to the enemy
    local ang = 0
    local crit_chance = 0
    local do_not_regain_energy = true
    CActions.generalDamage(self, causal_actor, math.ceil(loss * mult), crit_chance, 0, 0, 0, 0, 0, 0, 0, 0, ang, "Spikes", do_not_regain_energy)
    CActions.game:startWhiteFlash()
    G_playSFXRSound("immune", CActions.actorManager:getVolumeOfSoundFromActor(self))
    CActions.game:addRisingTextToActorWithID(self.ID, "Retribution!", colourList[WHITE])
  end

  self.game:addRisingTextToActorWithID(self.ID, "-" .. loss, colourList[RED])

  if self.actorData.hitParticle ~= nil then
    local effect = self.game.particleManager:addParticleEffect(self.actorData.hitParticle, self.drawPosition, 0, nil)
    effect:setCausalActor(causal_actor)
  end

  self:reportDeathIfNecessary("被尖刺殺死!")

  local volume = self.actorManager:getVolumeOfSoundFromActor(self)
  G_playSFXRSound("hit", volume)
end
--------------------------------------------------------
function CActor:startBloodDrain(t)
  self.powers.bloodDrain = t
  self:updatePowers(0)
end

--------------------------------------------------------
function CActor:startBlindFury(t)
  assert(t, "BlindFury needs a time period")
  self.powers.blindFury = t
  self:updatePowers(0)
end

--------------------------------------------------------
function CActor:startBerserk(t)
  assert(t, "Berserk needs a time period")
  self.powers.berserk = t
  self:updatePowers(0)
  self:reduceHealthAndDieIfAppropriate(99999, nil, true) -- Should only take you down to 1
end

--------------------------------------------------------
function CActor:startBattlecharge(t)
  assert(t, "Battlecharge needs a time period")
  self.powers.battlecharge = t
  self:updatePowers(0)
end

--------------------------------------------------------
function CActor:startEnrage(t)
  assert(t, "Berserk needs a time period")
  self.powers.enrage = t
  self:updatePowers(0)
end

--------------------------------------------------------
function CActor:startBomb(t)
  assert(t, "Bomb needs a time period")
  self.powers.bomb = t
  self:updatePowers(0)
end


--------------------------------------------------------
function CActor:startLuck(t)
  assert(t, "Luck needs a time period")
  self.powers.luck = t
  self:updatePowers(0)
end

--------------------------------------------------------
function CActor:startLifeSight(t)
  assert(t, "Lifesight needs a time period")
  self.powers.lifeSight = t
  self:updatePowers(0)
end
--------------------------------------------------------
function CActor:isLifeSightActive()
  return self.powers.lifeSight and self.powers.lifeSight > 0
end
--------------------------------------------------------
function CActor:isThingTargetableByPlayer(v)
  if v.isMimicking then return false end
  if not v:isKillable() then return false end -- Is this thing indestructable
  local player = self.actorManager.player
  if player:getOrthogonalDistanceToActor(v) < G_Globals.maxTargetDistance then
    if v:getIsVisibleToPlayer() then
      return true
    elseif player:isLifeSightActive() then
      return true
    end
  end
  return false
end

--------------------------------------------------------
function CActor:isThingPlayerTargetableEnemy(v)
  local player = self.actorManager.player
  return player:isThingTargetableByPlayer(v) and player:isEnemy(v)
end

--------------------------------------------------------
function CActor:isThingPlayerTargetableFriend(v)
  local player = self.actorManager.player
  return player:isThingTargetableByPlayer(v) and player:isFriend(v)
end

--------------------------------------------------------
function CActor:isThingPlayerTargetableNeutral(v)
  local player = self.actorManager.player
  return player:isThingTargetableByPlayer(v) and player:isNeutral(v)
end

--------------------------------------------------------
function CActor:setupHumanSprites(archetype, additional_randomiser, ignore_name)
  additional_randomiser = additional_randomiser or 0
  if self.humanSprites ~= nil then return end

  self.flipHorizontalForMovement = true -- Allow all humanoids to flip direction

  assert(archetype ~= nil,          "No archetype was set when creating human sprites")
  assert(self.villageName,          "Villagers need to be attached to a village with a village-name")

  local faction   = self.game:getWorldDataWithName(self.villageName).god
  local name      = self:getDisplayName()
  if name == nil then name = self.uniqueName end
  if name == nil then name = self.actorType end

  if ignore_name then name = "Default" end

  assert(name ~= nil,               "No name for this human sprite")
  assert(faction ~= nil,            "No faction set when creating human sprites")
  assert(dollData[faction] ~= nil,  "No faction called: " .. faction)

  self.humanSprites = {}
  local unique_id = tools.createNumericCodeFromString(self.uniqueName .. name .. faction) + math.floor(tools.getRandomFloatWithIndex(99) * 99999999999) + additional_randomiser

--  unique_id = 1579732861--os.time()
--  print("UID = " .. unique_id)

--  if uid_override then unique_id = uid_override end
  love.math.setRandomSeed(unique_id)
  for _ = 1, 20 do love.math.random() end

  local gender = nil
  if self.villageSim then
    gender = self.villageSim:getVillagerGenderOverride(self.villageName, self.uniqueName)
  end

  if not gender then
    if love.math.random(10) < 5 then self.gender = "male" else self.gender = "female" end
  else
    self.gender = gender
  end

  local doll_faction_data = dollData[faction]
  if doll_faction_data == nil or doll_faction_data[archetype] == nil then
    doll_faction_data = dollData["balance"]
  end
  local doll = doll_faction_data[archetype]

  G_PreRandomFunctionName = "setupHumanSprites: decide size"
  self.humanSprites.size            = tools.getRandomMemberUsingNormalRandom(doll.sizes)
  self.humanSprites.weaponYOffset   = dollData.yOffsets.weapon[self.humanSprites.size]
  self.humanSprites.shieldYOffset   = dollData.yOffsets.shield[self.humanSprites.size]
  self.humanSprites.hatYOffset      = dollData.yOffsets.hat[self.humanSprites.size]

  local heads   = doll_faction_data.sharedHeads[self.gender]
  local bodies  = dollData.sharedBodies[self.gender]

  G_PreRandomFunctionName = "setupHumanSprites: decide head"
  self.humanSprites.head    = tools.getRandomMemberUsingNormalRandom(heads)
  G_PreRandomFunctionName = "setupHumanSprites: decide body"
  self.humanSprites.body    = tools.getRandomMemberUsingNormalRandom(bodies) .. "_" .. self.humanSprites.size

  if self.gender == "male" and doll.beards ~= nil and #doll.beards > 0 then
    G_PreRandomFunctionName = "setupHumanSprites: decide beard"
    self.humanSprites.beard = tools.getRandomMemberUsingNormalRandom(doll.beards)
    if self.humanSprites.beard == "" then
      self.humanSprites.beard = nil
    end
  end

  if doll.cloaks and #doll.cloaks > 0 then
    G_PreRandomFunctionName = "setupHumanSprites: decide cloak"
    self.humanSprites.cloak = tools.getRandomMemberUsingNormalRandom(doll.cloaks)
    if self.humanSprites.cloak == "" then self.humanSprites.cloak = nil end
    if self.humanSprites.cloak then
      self.humanSprites.cloak = self.humanSprites.cloak .. "_" .. self.humanSprites.size
    end
  end

  if doll.hats and doll.hats[self.gender] and #doll.hats[self.gender] > 0 then
    G_PreRandomFunctionName = "setupHumanSprites: decide hat"
    self.humanSprites.hat = tools.getRandomMemberUsingNormalRandom(doll.hats[self.gender])
    if self.humanSprites.hat == "" then self.humanSprites.hat = nil end
  end

  if doll.tops and doll.tops[self.gender] and #doll.tops[self.gender] > 0 then
    G_PreRandomFunctionName = "setupHumanSprites: decide top"
    self.humanSprites.top = tools.getRandomMemberUsingNormalRandom(doll.tops[self.gender])
    if self.humanSprites.top == "" then self.humanSprites.top = nil end
    if self.humanSprites.top then
      self.humanSprites.top = self.humanSprites.top .. "_" .. self.humanSprites.size
    end
  end

  if doll.legs and doll.legs[self.gender] and #doll.legs[self.gender]  > 0 then
    G_PreRandomFunctionName = "setupHumanSprites: decide legs"
    self.humanSprites.legs = tools.getRandomMemberUsingNormalRandom(doll.legs[self.gender])
    if self.humanSprites.legs == "" then self.humanSprites.legs = nil end
    if self.humanSprites.legs then
      self.humanSprites.legs = self.humanSprites.legs .. "_" .. self.humanSprites.size
    end
  end

  -- Allow overrides of body parts for named characters
  if doll_faction_data.overrides then
    local overrides = doll_faction_data.overrides[self.uniqueName]
    if overrides then
      for k, v in pairs(overrides) do
        self.humanSprites[k] = v or self.humanSprites[k]
      end

      if self.humanSprites.head  == "" then self.humanSprites.head = nil end
      if self.humanSprites.hat   == "" then self.humanSprites.hat = nil end
      if self.humanSprites.beard == "" then self.humanSprites.beard = nil end
      if self.humanSprites.cloak == "" then self.humanSprites.cloak = nil end
      if self.humanSprites.top   == "" then self.humanSprites.top = nil end
      if self.humanSprites.legs  == "" then self.humanSprites.legs = nil end

      if self.humanSprites.cloak  ~= nil then self.humanSprites.cloak  = self.humanSprites.cloak .. "_" .. self.humanSprites.size   end
      if self.humanSprites.top    ~= nil then self.humanSprites.top    = self.humanSprites.top   .. "_" .. self.humanSprites.size   end
      if self.humanSprites.legs   ~= nil then self.humanSprites.legs   = self.humanSprites.legs  .. "_" .. self.humanSprites.size   end
    end
  end

  if self.humanSprites.hat ~= nil and dollData.hatsHidingHeads[self.humanSprites.hat] then
    self.humanSprites.head = nil
    self.humanSprites.beard = nil
  end
end
--------------------------------------------------------
function CActor.leapIntoVoid(self, data)
  local mx, my = data[1], data[2]
  local x = mx - self.positionInChunk.x
  local y = my - self.positionInChunk.y

  self.moveFraction = 0
  self.oldPosition:setWithVector(self.position)
  self.velocity:set(x, y)
end

--------------------------------------------------------
function CActor:performPostponedAction()
  if self.postponedAction == nil then return end

  if self.postponedAction == "pray" then
    if self.game:isPlayerNearTileWithRootName("altar") then
      self.game:levelUpStart()
    else
      self.game.alertBox:setActive("The altar is dark, awaiting the offering of a Fetish.")
    end
  end

  if self.postponedAction == "read" then
    self.game:readItem(self.postponedData)
  end
  self.postponedAction = nil
  self.postponedData = nil
end

--------------------------------------------------------
function CActor:setHasBeenAttackedBy(other)
  self.hasBeenAttackedBy[other.ID] = true
end

--------------------------------------------------------
function CActor:clearTarget()
  self.target = nil
  self.targetDistance = 99999
end
--------------------------------------------------------
function CActor:dieOnFunction(t)
  if t == "didCharmerAttackSomething" then
    if self.charmedByID then
      local caster = self.actorManager:getActorWithID(self.charmedByID)
      if caster.timeSinceAttackedSomething < 4 then

        -- A hacky way of getting the angel to vanish using a line of particles
        if self.actorType == "angel" then
          self:drawLineEffectToXY(self.position.x, self.position.y - 20, 0, -1)
        end

        return true
      end
    end
  end
end

------------------------------------------------------------------------------------
function CActor:findCountOfLivingCreaturesOfTypeIHaveSummoned(creature)
  local count = 0
  for _, v  in ipairs(self.actorManager.actorArray) do -- Check for ALL summons, regardless of distance (used when summoning)
    if not v.isCorpse and v.actorType == creature and v.ID ~= self.ID then
      if self.isPlayer and v.actorData.faction == "player" then
        count = count + 1
      elseif v.charmedByID == self.ID then
        count = count + 1
      end
    end
  end
  return count
end
------------------------------------------------------------------------------------
function CActor:findAllLivingCreaturesOfTypeIHaveSummoned(creature)
  local list = {}
  for _, v  in ipairs(self.actorManager.actorArray) do  -- Check for ALL summons, regardless of distance (used when summoning)
    if not v.isCorpse and v.actorType == creature and v.ID ~= self.ID then
      if self.isPlayer and v.actorData.faction == "player" then
        list[#list + 1] = v
      elseif v.charmedByID == self.ID then
        list[#list + 1] = v
      end
    end
  end
  return list
end

------------------------------------------------------------------------------------
function CActor:poisonMe(amount)
  if amount == nil then amount = math.ceil(self.health * G_Globals.fullPoisonFraction) end
  local IGNORE_POISE = true
  local DO_NOT_KILL = true
  self:reduceHealthAndDieIfAppropriate(amount, nil, IGNORE_POISE, DO_NOT_KILL)
  self:reportDeathIfNecessary("中毒致死!")

  self.game.particleManager:addParticleEffect("poison", self.position, 0, nil)
  if self.isPlayer then
    self.game:addRisingTextToActorWithID(self.ID, "Poisoned!", colourList[RED])
    self:addText("You are {col1}poisoned{white}!")
    self.game:startWhiteFlash()
    G_startScreenShakeTimeAndPower(0.5, 5)
  end
  G_playSFXRSound("bloodloss", CActions.actorManager:getVolumeOfSoundFromActor(self))
end

------------------------------------------------------------------------------------
function CActor:isActive()
  return not self.isAway and not self.isDead and (self.fallingTime == nil or self.fallingTime <= 0) and not self.isCorpse and (self.puppetTime == nil or self.puppetTime <= 0)
end
------------------------------------------------------------------------------------
function CActor:setHealth(h)
  self.health = h

  if self.isPlayer then
    local player_stats = self.game:getPlayerStats()
    player_stats.currentAttributes.health  = h
    player_stats.health                    = h
  end
end
------------------------------------------------------------------------------------
function CActor:reportDeathIfNecessary(str)
  if not self.isPlayer then return end

  local game = self.actorManager.game
  local is_sailing  = self.isPlayer and self.isSailing and game:isWorldOutside()
  local health      = self.health

  -- Pull different stats while sailing: those of the ship
  if is_sailing then
    local stats = game:getPlayerStats()
    assert(stats.shipHealth, "No shipHealth")
    assert(stats.shipMaxHealth, "No shipMaxHealth")
    health      = stats.shipHealth
  end

  if health <= 0 then
    game:setDeathCauseString(str)
  end
end

------------------------------------------------------------------------------------
function CActor:reportCrimeToGuardAndClearGrievance(guard)
  if guard == nil then return end
  G_PreRandomFunctionName = "reportCrimeToGuard: adding to Shout Timer for ID: " .. self.ID
  self.shoutTimer = tools.random(G_Globals.ticksBetweenShouts) + G_Globals.ticksBetweenShouts

  self:say("Help!")
  G_playSFXRSound("help", self.actorManager:getVolumeOfSoundFromActor(self))

--  guard.actorManager.game:addRisingTextToActorWithID(self.ID, "Help me!", colourList[WHITE]) -- Pad out the timing so the guard comment is slightly after the report
  guard:say("Villain!")
  guard:addFine(self.grievance)

  self.grievance = 0
end

---------------------------------------------------------------------------------------------
function CActor:addGrievanceOrFine(fine)
  if self.actorType == "guard" and self.role ~= "mercenary" then
    self:addFine(fine)
  else
    self.grievance = self.grievance + fine
  end
end
---------------------------------------------------------------------------------------------
function CActor:addFine(fine)
  if self.villageSim ~= nil then
    self.villageSim:alterFine(self.villageName, fine)

    if self:getFine() >= G_Globals.fineConsideredCapitalCrime then
      local is_violent = true -- Assume it's now a violent issue
      self:addThreat(self.actorManager.player, is_violent)
    end
  end
end

------------------------------------------------------------------------------------
function CActor:getFine()
  if self.villageSim then
    return self.villageSim:getFine(self.game.currentWorldName)
  end
  return 0
end
------------------------------------------------------------------------------------
function CActor:clearFine()
  if self.villageSim then
    self.villageSim:setFine(self.game.currentWorldName, 0)
  end
end
------------------------------------------------------------------------------------
-- A fine is a village-wide bounty
function CActor:payFine()
  local fine = self:getFine()
  if fine > 0 then
    self.game:alterMoney(-fine)
    self:clearFine()
    self.actorManager.player:clearVillagerThreats() -- Remove ALL threats which are villagers from the player. This stops a looping "you're threatened by me, so I'm threatened by you" situation
    self.actorManager:removeAllThreats()
    self.actorManager:resetAllNonPlayerHealth()
    self.actorManager:resetAllLastDetectedTargetPositions()
    self.game:setSafetyMode(true)
    self:say("Don't do it again!")

    for _, v in ipairs(self.actorManager.actorArray) do -- Check for errors when paying a fine
      if v.threatDictionary[0] then
        error(v.ID .. " still hates you.")
      end
    end
  end
end

------------------------------------------------------------------------------------
function CActor:rescue()
  self.isPrisoner = false
  self.wasPrisoner = true
  self:say("Thank you!")
  self:setFollowPlayer(true)
  self.actorManager:performActionWithActor("wait", self)

  if self.actorType == "mercenary" then
    self.game:openAlertBox("The prisoner collects their weapons from a secret cache and begins to follow you.", nil, nil, 400)
  end
end

------------------------------------------------------------------------------------
function CActor:clearGrievanceAndRestoreHealth()
  self:clearGrievanceOnly()

  if self.isPlayer then return end -- Don't reset the player's health
  if self.isFollowingPlayer then return end -- Don't reset the health of the player's followers, either
  if self.charmedByID == self.actorManager.player.ID then return end -- or things the player has charmed

  self:setHealth(self.maxHealth)
end

------------------------------------------------------------------------------------
function CActor:clearGrievanceOnly()
  self.grievance = 0
  self:clearThreat(self.actorManager.player)
  self.actorManager.player:clearThreat(self) -- Make sure the player doesn't view this character as a threat or it'll start the cycle of threats again
  self.lastDetectedTargetPosition = nil
end

------------------------------------------------------------------------------------
-- A grievance is personal grudge
function CActor:payGrievance()
  if self.grievance > 0 then
    self.game:setSafetyMode(true)

    self.game:alterMoney(-self.grievance)
    self.game:addRisingTextToActorWithID(self.ID, -self.grievance .. "G", colourList[RED])--, 20)
    self.game:addText("You pay the aggrieved villager " .. self.grievance .. "G.")

    self:clearGrievanceAndRestoreHealth()
    self:say("Okay. Don't do it again.")

    -- If there are no more grievances then clear everyone's threat and grievance
    local total_grievances = self.actorManager:getTotalGrievances()
    if total_grievances == 0 then
      self.actorManager:clearAllGrievances()
      self.actorManager:removeAllThreats()
    end
  end
end
------------------------------------------------------------------------------------
function CActor:payMercenaryToCalmDown()
  local amount = self.game:calculateMercenaryGrievanceFee(self)

  self.game:setSafetyMode(true)
  self.game:alterMoney(-amount)
  self.game:addRisingTextToActorWithID(self.ID, -amount .. "G", colourList[RED])--, 20)
  self.game:addText("You pay the aggrieved mercenary " .. amount .. "G.")

  self:clearGrievanceOnly()
  self:say("I suppose that's fair")

  -- If there are no more grievances then clear everyone's threat and grievance
  local total_grievances = self.actorManager:getTotalGrievances()
  if total_grievances == 0 then
    self.actorManager:clearAllGrievances()
  end
end
------------------------------------------------------------------------------------
function CActor:payFollowerToCalmDown()
  local amount = self.game:calculateMercenaryGrievanceFee(self)

  self.game:setSafetyMode(true)
  self.game:alterMoney(-amount)
  self.game:addRisingTextToActorWithID(self.ID, -amount .. "G", colourList[RED])--, 20)
  self.game:addText("You pay the aggrieved villager " .. amount .. "G.")

  self:clearGrievanceOnly()
  self:say("I suppose that's fair")

  -- If there are no more grievances then clear everyone's threat and grievance
  local total_grievances = self.actorManager:getTotalGrievances()
  if total_grievances == 0 then
    self.actorManager:clearAllGrievances()
  end
end


------------------------------------------------------------------------------------
function CActor:throwPotionAtTarget(potion, target)
  assert(potion, "Attempt to throw a null potion")
  local object        = self.game:getObjectDataWithObjectType(potion)
  assert(object, "Attempt to throw unknown potion: " .. potion)
  local action_class  = self.actorManager.actionClass
--  local action_data   = action_class:getActionDataWithName("throw")
--    function CActions.performGenericRangedShot(act,   actor,  target,   ang_override,   ang_variation, weapon_data, damage_type,  particle, sound,  override_range, particle_death_action, particle_created_on_death)

  action_class.performGenericRangedShot(        nil,  self,   target,   nil,          nil,            object,     "none",       "hurl",   "fire",  nil,           "potionExplode",      "potion_explode")
end

------------------------------------------------------------------------------------
return CActor

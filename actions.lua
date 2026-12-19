----------------------------------------------------------------------------------------------------------------------------
-- This table placed at the bottom because otherwise the functions are all blank
----------------------------------------------------------------------------------------------------------------------------
local lume          = require "library.lume"
local class         = require "library.middleclass"
local CActions      = class('CActions')
local CCellData     = require "cell_data"
local treasureSets  = require "data.treasure_sets"
local colourList    = require "colour_list"


local MOVE_INTO_ATTACK_AMOUNT   = 0.4

----------------------------------------------------------------------------------------------------------------------------
-- Pause until player move is started
-------------
-- "globalCooldown" is a cooldown that blocks ALL actions
-- "invulnerable" is usually set after a character is hit, or a weapon attempts to hit but misses
function CActions.populate()
  CActions.static.data = {}
  CActions.static.data["dropJetsam"]                    = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,     func = CActions.dropJetsam,                commotionSize = 0}
  CActions.static.data["selfDestruct"]                  = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,     func = CActions.selfDestruct,              commotionSize = 0}
  CActions.static.data["forlornSpiritDeath"]            = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,     func = CActions.forlornSpiritDeath,        commotionSize = 0}
  CActions.static.data["tetherDeath"]                   = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,     func = CActions.tetherDeath,               commotionSize = 0}
  CActions.static.data["killAllMonsters"]               = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,     func = CActions.killAllMonsters,           commotionSize = 0}
  CActions.static.data["bloodyTwinsDeathCheck"]         = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,     func = CActions.bloodyTwinsDeathCheck,     commotionSize = 0}

  CActions.static.data["use"]                           = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 12,    func = CActions.use,                       commotionSize = 0}
  CActions.static.data["offer"]                         = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 12,    func = CActions.offer,                     commotionSize = 0, canUseInOverworld = true }
  CActions.static.data["shatter"]                       = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 12,    func = CActions.shatter,                   commotionSize = 0, canUseInOverworld = true }
  CActions.static.data["swapItem"]                      = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 12,    func = CActions.swapItem,                  commotionSize = 0}
  CActions.static.data["move"]                          = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = nil, timeBlocked = 0,     func = CActions.move,                      commotionSize = 5} -- Time cost is overridden in the function
  CActions.static.data["resetStone"]                    = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 12,    func = CActions.resetStone,          commotionSize = 0, canUseInOverworld = true }

  CActions.static.data["claw"]                          = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.claw,                     commotionSize = 0}
  CActions.static.data["meleeDamage"]                   = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 10,   func = CActions.meleeDamage,               commotionSize = 0}
  CActions.static.data["rangedDamage"]                  = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.rangedDamage,              commotionSize = 0, factionStandingAlteration = -0.05}
  CActions.static.data["explode"]                       = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 10,   func = CActions.explode,                   commotionSize = 0, name = "Explode",  showGeometric = true}
  CActions.static.data["bombExplode"]                   = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 10,   func = CActions.bombExplode,               commotionSize = 0, name = "Explode",  showGeometric = true}
  CActions.static.data["wait"]                          = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 0,     func = CActions.wait,                     commotionSize = 3, canUseInOverworld = true }
  CActions.static.data["swap"]                          = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 0,     func = CActions.swap,                     commotionSize = 0 }
  CActions.static.data["bump"]                          = {                     globalCooldown = 0,  energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,     func = CActions.bump,                     commotionSize = 0,  showGeometric = false}
  CActions.static.data["noisy_bump"]                    = {                     globalCooldown = 0,  energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,     func = CActions.noisyBump,                commotionSize = 2,  showGeometric = true}
  CActions.static.data["void_bump"]                     = {                     globalCooldown = 0,  energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,     func = CActions.voidBump,                 commotionSize = 2,  showGeometric = true}
  CActions.static.data["recoil"]                        = {noTimeSpent = true,  globalCooldown = 0,  energyCost = 0,  cooldown = 0,     timeCost = 0,   timeBlocked = 0,     func = CActions.recoil,                  commotionSize = 0 }
  CActions.static.data["dodge"]                         = {noTimeSpent = true,  globalCooldown = 0,  energyCost = 0, cooldown = 0,      timeCost = 0,  timeBlocked = 0,    func = CActions.dodge,                     commotionSize = 0 }
  CActions.static.data["open"]                          = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 0,     func = CActions.open,                     commotionSize = 3, sneakCommotionMultiplier = 0.5, showGeometric = true} -- Time cost is overridden in the function
  CActions.static.data["unlockLockedChests"]            = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 0,     func = CActions.unlockLockedChests,       commotionSize = 3, sneakCommotionMultiplier = 0.5,  showGeometric = true} -- Time cost is overridden in the function
  CActions.static.data["close"]                         = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 0,     func = CActions.close,                    commotionSize = 3, sneakCommotionMultiplier = 0.5,  showGeometric = true} -- Time cost is overridden in the function
  CActions.static.data["combatZoom"]                    = {                     globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 24,    func = CActions.combatZoom,               commotionSize = 0  }
  CActions.static.data["madness"]                       = {                     globalCooldown = 0,  energyCost = 0, cooldown = 40,    timeCost = 12,  timeBlocked = 0,     func = CActions.madness,                  commotionSize = 0     }
  CActions.static.data["sleathenSpine"]                 = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.sleathenSpine,            commotionSize = 0, name = "Piercing Spine"}
  CActions.static.data["breatheFire"]                 = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.breatheFire,            commotionSize = 0, name = "Flame Breath"}
  CActions.static.data["moonBow"]                       = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.moonBow,                  commotionSize = 0, name = "Moon Pulse"}
  CActions.static.data["rotBow"]                        = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.rotBow,                  commotionSize = 0, name = "Rotbolt"}
  CActions.static.data["mageBow"]                       = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.mageBow,                  commotionSize = 0, name = "Magebolt"}
  CActions.static.data["flameBow"]                      = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.flameBow,                  commotionSize = 0, name = "Flamebolt"}
  CActions.static.data["poisonBow"]                      = {fine = 20,isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.poisonBow,                  commotionSize = 0, name = "Poisonbolt"}
  CActions.static.data["madSting"]                      = {fine = 20, isViolent = true, globalCooldown = 0,  energyCost = 0, cooldown = 12,     timeCost = 12,  timeBlocked = 0,     func = CActions.madSting,                  commotionSize = 0, name = "Mad Sting"}
  CActions.static.data["fireShotCardinal"]              = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.fireShotCardinal,         commotionSize = 0, name = "Lava Shot"}
  CActions.static.data["fireShotDiagonal"]              = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.fireShotDiagonal,         commotionSize = 0, name = "Lava Shot"}
  CActions.static.data["fireShotAlternating"]          = {                     globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.fireShotAlternating,      commotionSize = 0, name = "Lava Shot"}
  CActions.static.data["rotShotCardinal"]                = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,    func = CActions.rotShotCardinal,          commotionSize = 0, name = "Rot Shot"}
  CActions.static.data["rotShotDiagonal"]               = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.rotShotDiagonal,          commotionSize = 0, name = "Rot Shot"}
  CActions.static.data["rotShotAlernating"]             = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.rotShotAlternating,       commotionSize = 0, name = "Rot Shot"}
  CActions.static.data["bleedShotCardinal"]             = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.bleedShotCardinal,        commotionSize = 0, name = "Bleed Shot"}
  CActions.static.data["bleedShotDiagonal"]             = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.bleedShotDiagonal,        commotionSize = 0, name = "Bleed Shot"}
  CActions.static.data["bleedShotAlternating"]          = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.bleedShotAlternating,     commotionSize = 0, name = "Bleed Shot"}
  CActions.static.data["poisonShotCardinal"]             = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.poisonShotCardinal,        commotionSize = 0, name = "Poison Shot"}
  CActions.static.data["poisonShotDiagonal"]             = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.poisonShotDiagonal,        commotionSize = 0, name = "Poison Shot"}
  CActions.static.data["poisonShotAlternating"]          = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.poisonShotAlternating,     commotionSize = 0, name = "Poison Shot"}
  CActions.static.data["turretPulse"]                   = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.turretPulse,              commotionSize = 0, name = "Pulse"}
  CActions.static.data["tankTurretPulse"]               = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.tankTurretPulse,              commotionSize = 0, name = "Pulse"}
  CActions.static.data["turretPulse4"]                  = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.turretPulse4,             commotionSize = 0, name = "Pulse"}
  CActions.static.data["turretPulse4Diagonal"]          = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.turretPulse4Diagonal,     commotionSize = 0, name = "Pulse"}
  CActions.static.data["turretPulse8"]                  = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.turretPulse8,             commotionSize = 0, name = "Pulse"}
  CActions.static.data["turretPulseAlternating"]        = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 24,  timeBlocked = 0,     func = CActions.turretPulseAlternating,   commotionSize = 0, name = "Pulse"}
  CActions.static.data["fastTurretPulseAlternating"]        = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 0,     func = CActions.turretPulseAlternating,   commotionSize = 0, name = "Pulse"}

  CActions.static.data["moonPulse8"]                    = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.moonPulse8,               commotionSize = 0, name = "Moon Pulse"}
  CActions.static.data["moonPulse16"]                   = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.moonPulse16,              commotionSize = 0, name = "Moon Pulse"}
  CActions.static.data["moonPulseAlternating"]          = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.moonPulseAlternating,     commotionSize = 0, name = "Moon Pulse"}
  CActions.static.data["flamePulse16"]                  = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.flamePulse16,             commotionSize = 0, name = "Flame Pulse"}

  CActions.static.data["sporePulse8"]                   = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.sporePulse8,              commotionSize = 0, name = "Spore"}
  CActions.static.data["thornPulse8"]                   = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.thornPulse8,              commotionSize = 0, name = "Thorn"}
  CActions.static.data["sporePulse8"]                   = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.sporePulse8,              commotionSize = 0, name = "Spore"}
  CActions.static.data["rotThornPulse8"]                = {                    globalCooldown = 0,   energyCost = 0, cooldown = 24,    timeCost = 24,  timeBlocked = 0,     func = CActions.rotThornPulse8,           commotionSize = 0, name = "Rotthorn"}
  CActions.static.data["bloodstoneExplode"]             = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.bloodstoneExplode,         commotionSize = 0}
  CActions.static.data["rotActorPosition"]              = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.rotLocation,               commotionSize = 0}
  CActions.static.data["amberActorPosition"]            = {                    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.amberLocation,             commotionSize = 0}
  CActions.static.data["selfDestructRot"]               = {                    globalCooldown = 0,    energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.selfDestructRot,           commotionSize = 0}
  CActions.static.data["selfDestructFire"]              = {                    globalCooldown = 0,    energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.selfDestructFire,          commotionSize = 0}
  CActions.static.data["selfDestructDamage"]            = {                    globalCooldown = 0,    energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.selfDestructDamage,        commotionSize = 0}
  CActions.static.data["dollSelfDestructDamage"]        = {                    globalCooldown = 0,    energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.dollSelfDestructDamage,        commotionSize = 0}
  CActions.static.data["selfDestructFlameCross"]        = {                    globalCooldown = 0,    energyCost = 0, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.selfDestructFlameCross,    commotionSize = 0}
  CActions.static.data["flameCross"]                    = {                    globalCooldown = 0,    energyCost = 90, cooldown = 300,    timeCost = 24,   timeBlocked = 0,    func = CActions.flameCross,                commotionSize = 0, name = "Flame Cross"}
  CActions.static.data["spikeCross"]                    = {                    globalCooldown = 0,    energyCost = 10, cooldown = 50,    timeCost = 24,   timeBlocked = 0,    func = CActions.spikeCross,                commotionSize = 0, name = "Spike Cross"}
  CActions.static.data["amberTarget"]                   = {                    globalCooldown = 0,    energyCost = 90, cooldown = 300,    timeCost = 24,   timeBlocked = 0,    func = CActions.amberTarget,                commotionSize = 0, name = "Create Amber"}

  CActions.static.data["createRotlingBomb"]             = {                    globalCooldown = 0,    energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 0,    func = CActions.createRotlingBomb,         commotionSize = 0}
  CActions.static.data["wormPodBurst"]                  = {                                           energyCost = 90, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.wormPodBurst,             commotionSize = 3}
  CActions.static.data["flyEggBurst"]                   = {                                           energyCost = 90, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.flyEggBurst,              commotionSize = 3}
  CActions.static.data["gooseEggBurst"]                   = {                                           energyCost = 90, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.gooseEggBurst,              commotionSize = 3}
  CActions.static.data["sporePodBurst"]                 = {                                           energyCost = 90, cooldown = 0,    timeCost = 0,   timeBlocked = 0,    func = CActions.sporePodBurst,            commotionSize = 3}
  CActions.static.data["resurrectDeadUnderfoot"]        = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.resurrectDeadUnderfoot,   commotionSize = 3}
  CActions.static.data["resurrectDeadUnderfootAndDie"]  = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.resurrectDeadUnderfootAndDie,   commotionSize = 3}
  CActions.static.data["resurrectDeadNearbyAndDie"]     = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.resurrectDeadNearbyAndDie,      commotionSize = 3}
  CActions.static.data["scream"]                        = {                                           energyCost = 0, cooldown = 0,     timeCost = 24,   timeBlocked = 0,    func = CActions.scream,                  commotionSize = 3, name = "Scream"}
  CActions.static.data["stunningRoar"]                  = {                                           energyCost = 0, cooldown = 150,   timeCost = 24,   timeBlocked = 0,    func = CActions.stunningRoar,            commotionSize = 8, name = "Roar"}
  CActions.static.data["invisibility"]                  = {                                           energyCost = 0, cooldown = 150,   timeCost = 24,   timeBlocked = 0,    func = CActions.invisibility,            commotionSize = 0, name = "Shadow Walk"}

  CActions.static.data["transformIntoChicken"]          = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.transformIntoChicken,    commotionSize = 3}
  CActions.static.data["stunAllInView"]                 = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.stunAllInView,            commotionSize = 3}
  CActions.static.data["consumeFliesAndCreateSpores"]   = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.consumeFliesAndCreateSpores, commotionSize = 3}
  CActions.static.data["rebelWithOtherConstructs"]      = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.rebelWithOtherConstructs,   commotionSize = 3}
  CActions.static.data["layFlyEggOnCorpseNearby"]       = {                                           energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.layFlyEggOnCorpseNearby,  commotionSize = 3}
  CActions.static.data["summon_minor_construct"]        = {fine = 50, isViolent = false,              energyCost = 90,cooldown = 12000, timeCost = 36,  timeBlocked = 24,    func = CActions.summonMinorConstruct,    commotionSize = 3, name = "Activate Minor Construct"}
  CActions.static.data["meleeWeapon"]                   = {fine = 20, isViolent = true,    globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.meleeWeapon,             commotionSize = 0, factionStandingAlteration = -0.05, name = "Hit"}
  CActions.static.data["rangedWeapon"]                  = {fine = 0, isViolent = false,   globalCooldown = 0,   energyCost = 0, cooldown = 0,    timeCost = 12,  timeBlocked = 0,     func = CActions.rangedWeapon,             commotionSize = 3, targetingType = "location",  noPrediction = true,   showArc = true, showLine = true,  distance = 4, radius = 1, isBlockedByWalls = true, chooseNearbyUnoccupiedSpace = true, canUseInOverworld = false, factionStandingAlteration = -0.05, focusCameraFraction = 0.5}
  CActions.static.data["throw"]                         = {fine = 0, isViolent = false,   globalCooldown = 0,   energyCost = 0, cooldown = 100,   timeCost = 12, timeBlocked = 12,     func = CActions.throw,                   commotionSize = 2, targetingType = "location",  noPrediction = true,   showArc = true, showLine = true,  distance = 3, radius = 2, isBlockedByWalls = true, playerDoesNotBlockTarget = true, canUseInOverworld = false, factionStandingAlteration = -0.05, focusCameraFraction = 0 }
  CActions.static.data["burnLocation"]                  = {anyFloorTile = true, fine = 20, isViolent = true,   globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.burnLocation,             commotionSize = 0, targetingType = "location",  noPrediction = false,  showArc = false, showLine = false, distance = 4,              isBlockedByWalls = true}
  CActions.static.data["burnArea"]                      = {anyFloorTile = true, fine = 20, isViolent = true,   globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.burnArea,                 commotionSize = 0, targetingType = "location",  noPrediction = false,  showArc = false, showLine = false, distance = 4,              isBlockedByWalls = true}
  CActions.static.data["burnTarget"]                    = {anyFloorTile = true, fine = 20, isViolent = true,   globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 0,   timeBlocked = 0,    func = CActions.burnTarget,               commotionSize = 0, targetingType = "location",  noPrediction = false,  showArc = false, showLine = false, distance = 4,              isBlockedByWalls = true}
  CActions.static.data["wandMissileEffect"]             = {anyFloorTile = true, fine = 20, isViolent = true,   globalCooldown = 0,   energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,     func = CActions.wandMissileEffect,       commotionSize = 0, targetingType = "location",  noPrediction = true,  showArc = true,   showLine = true,  distance = 4, radius = 1, isBlockedByWalls = true}
  CActions.static.data["wandDirectEffect"]              = {anyFloorTile = true, fine = 20, isViolent = true,   globalCooldown = 0,   energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,     func = CActions.wandDirectEffect,        commotionSize = 0, targetingType = "location",  noPrediction = false,                                       distance = 4,              isBlockedByWalls = true, radius = 1, playerDoesNotBlockTarget = true}
  CActions.static.data["localTeleport"]                 = {                    globalCooldown = 0,   energyCost = 0, cooldown = 48,     timeCost = 12,  timeBlocked = 0,    func = CActions.localTeleport,            commotionSize = 0,                                                                                         distance = 5,              isBlockedByWalls = true, name = "Teleport"}
  CActions.static.data["teleportToEnemy"]               = {                    globalCooldown = 0,   energyCost = 0, cooldown = 48,     timeCost = 24,  timeBlocked = 0,    func = CActions.teleportToEnemy,         commotionSize = 0,                                                                                         distance = 5,              isBlockedByWalls = true, name = "Closer"}
  CActions.static.data["slimeTeleport"]                 = {                    globalCooldown = 0,   energyCost = 0, cooldown = 100,     timeCost = 24,  timeBlocked = 0,    func = CActions.slimeTeleport,            commotionSize = 0,                                                                                         minDistance = 2, distance = 6,              isBlockedByWalls = false, name = "Ooze"}

  CActions.static.data["doorBash"]                      = {                     globalCooldown = 0,  energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,     func = CActions.doorBash,                 commotionSize = 10,  showGeometric = true}

  CActions.static.data["wandPush"]                      = { isViolent = true,   fine = 50,          globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandPush,                commotionSize = 1, targetingType = "direction",                                                            distance = 5,              isBlockedByWalls = true, name = "Force", passThroughWater = true}
  CActions.static.data["pushCardinals"]                 = { isViolent = true,   fine = 0,           globalCooldown = 0,   energyCost = 0, cooldown = 12,    timeCost = 12,  timeBlocked = 0,    func = CActions.pushCardinals,            commotionSize = 1,                                                            distance = 5,              isBlockedByWalls = true, name = "Force"}

  CActions.static.data["wandTeleport"]                  = {anyFloorTile = true, isViolent = false,  fine = 50,          globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandTeleport,            commotionSize = 1, targetingType = "location",                                                             distance = 5,              isBlockedByWalls = true, playerDoesNotBlockTarget = true, name = "Teleport"}
  CActions.static.data["wandSwap"]                      = {isViolent = false,  fine = 50,          globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandSwap,                commotionSize = 1, targetingType = "location",                                                             distance = 5,              isBlockedByWalls = true, name = "Swap"}
  CActions.static.data["wandPuppet"]                    = {anyFloorTile = true,  isViolent = false,  fine = 100,         globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandPuppet,              commotionSize = 1, targetingType = "location",                                                             distance = 5,              isBlockedByWalls = true, name = "Puppet"}
  CActions.static.data["wandNegate"]                    = {anyFloorTile = true,  isViolent = false,  fine = 100,         globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandNegate,              commotionSize = 1, targetingType = "location",                                                             distance = 5,              isBlockedByWalls = true,playerDoesNotBlockTarget = true, name = "Negate"}
  CActions.static.data["wandHeal"]                      = {anyFloorTile = true,  isViolent = false,  fine = 0,         globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandHeal,                 commotionSize = 1, targetingType = "location",                                                             distance = 5,              isBlockedByWalls = true,playerDoesNotBlockTarget = true, name = "Heal"}
  CActions.static.data["wandUnlock"]                    = { isViolent = false,  fine = 100,          globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandUnlock,              commotionSize = 1, targetingType = "location",  noPrediction = true,                                       distance = 5,              isBlockedByWalls = true, name = "Unlock"}
  CActions.static.data["wandCleanseMonolith"]           = {                                         globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandCleanseMonolith,     commotionSize = 1, targetingType = "location",  noPrediction = true,                                       distance = 5,              isBlockedByWalls = true, name = "Unlock Monolith"}
  CActions.static.data["wandUntrap"]                    = {anyFloorTile = true,                       globalCooldown = 0,  energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandUntrap,              commotionSize = 1, targetingType = "location",  noPrediction = false,                                       distance = 5,             isBlockedByWalls = true, name = "Untrap"}
  CActions.static.data["wandWeb"]                       = {anyFloorTile = true,  isViolent = false,  fine = 50,          globalCooldown = 0,   energyCost = 0, cooldown = 0,     timeCost = 12,  timeBlocked = 12,    func = CActions.wandWeb,                 commotionSize = 1, targetingType = "location",  noPrediction = false,                                       distance = 5,              isBlockedByWalls = true, name = "Web"}
  CActions.static.data["web"]                           = { isViolent = false,  fine = 50,          globalCooldown = 0,   energyCost = 25, cooldown = 100,  timeCost = 12,  timeBlocked = 12,    func = CActions.web,                     commotionSize = 1, targetingType = "target",    noPrediction = true,                                       distance = 5,              isBlockedByWalls = true, name = "Web"}
  CActions.static.data["playerCannon"]                  = {                     globalCooldown = 0,   energyCost = 0, cooldown = 1000,   timeCost = 1,  timeBlocked = 12,    func = CActions.playerCannon,            commotionSize = 4, targetingType = "direction", noPrediction = true,                                      distance = 4,               isBlockedByWalls = true, canUseInOverworld = true, name = "Cannon"}
  CActions.static.data["cannon"]                        = {                     globalCooldown = 0,   energyCost = 0, cooldown = 1000,   timeCost = 24,  timeBlocked = 0,    func = CActions.cannon,                  commotionSize = 4, targetingType = "direction",noPrediction = true,                                       distance = 4,               isBlockedByWalls = true, canUseInOverworld = true, name = "Cannon"}
  CActions.static.data["pickLock"]                      = { isViolent = false,  fine = 100,         globalCooldown = 0,   energyCost = 0, cooldown = 0,      timeCost = 12,  timeBlocked = 12,    func = CActions.pickLock,               commotionSize = 1, targetingType = "direction", noPrediction = true,                                      distance = 1,              isBlockedByWalls = true, passThroughLockedDoors = true, name = "Pick Lock"}
  CActions.static.data["catchFish"]                      = { isViolent = false,  fine = 0,         globalCooldown = 0,   energyCost = 0, cooldown = 0,      timeCost = 12,  timeBlocked = 12,    func = CActions.catchFish,               commotionSize = 1, targetingType = "direction", noPrediction = true, passThroughWater = true, passThroughCreatures = true,                                    distance = 1,              isBlockedByWalls = true, passThroughLockedDoors = false, name = "Catch Fish"}

  -- Some enemy support abilities
  CActions.static.data["negate"]                        = {isViolent = false,   fine = 50,                                 energyCost = 60,  cooldown = 100,  timeCost = 12, timeBlocked = 12,     func = CActions.negate,                 commotionSize = 0, targetingType = "target",                                                                                          isBlockedByWalls = true, canUseInOverworld = false, name = "Excommunicate"}
  CActions.static.data["healNeighbour"]                 = {isHeal   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.healTarget,             commotionSize = 0, targetingType = "direction",                                                           distance = 4, radius = 0, isBlockedByWalls = true, canUseInOverworld = false, name = "Vivication"}
  CActions.static.data["majorHealNeighbour"]            = {isHeal   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.majorHealTarget,        commotionSize = 0, targetingType = "direction",                                                           distance = 4, radius = 0, isBlockedByWalls = true, canUseInOverworld = false,  name = "Great Vivification"}
  CActions.static.data["cureNeighbour"]                 = {isCure   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.cureTarget,             commotionSize = 0, targetingType = "direction",                                                           distance = 4, radius = 0, isBlockedByWalls = true, canUseInOverworld = false, name = "Purification"}
  CActions.static.data["healArea"]                      = {anyFloorTile = true, isHeal   = true,      energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.healLocation,           commotionSize = 0, targetingType = "location",                                                            distance = 7, radius = 1, isBlockedByWalls = true, canUseInOverworld = false,  name = "Vivify Area"}
  CActions.static.data["enrageAlly"]                    = {                                           energyCost = 100, cooldown = 1000,  timeCost = 24, timeBlocked = 24,     func = CActions.enrageAlly,         commotionSize = 4,     canUseInOverworld = false,  name = "Enrage Ally"}
  CActions.static.data["healNearbyMachines"]            = {isHeal   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.healNearbyMachines,     commotionSize = 0, targetingType = "location",                                                            distance = 7, radius = 3, isBlockedByWalls = true, canUseInOverworld = false,  name = "Repair"}
  CActions.static.data["sackGoblinHealAllAround"]       = {isHeal   = true,                           energyCost = 0, cooldown = 0,   timeCost = 0, timeBlocked = 12,     func = CActions.sackGoblinHealAllAround,          commotionSize = 6, targetingType = "location",                                                            distance = 4, radius = 0, isBlockedByWalls = true, canUseInOverworld = false,  name = "Great Vivification"}

  CActions.static.data["cureArea"]                      = {anyFloorTile = true, isCure   = true,      energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.cureLocation,           commotionSize = 0, targetingType = "location",                                                            distance = 7, radius = 1, isBlockedByWalls = true, canUseInOverworld = false,  name = "Purify Area"}
  -- One for Spores who heal from mushroom contact
  CActions.static.data["rotArea"]                       = {anyFloorTile = true, isHeal   = true,      energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.rotArea,                 commotionSize = 0, targetingType = "location",                                                            distance = 7, radius = 1, isBlockedByWalls = true, canUseInOverworld = false,  name = "Rot Area"}
  CActions.static.data["boneArea"]                      = {anyFloorTile = true, isHeal   = false,     energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.boneArea ,               commotionSize = 0,                                                                  distance = 7, radius = 1, isBlockedByWalls = true, canUseInOverworld = false,  name = "Create Bones"}

  CActions.static.data["poisonArea"]                    = {anyFloorTile = true,                       energyCost = 5, cooldown = 48,   timeCost = 24, timeBlocked = 12,     func = CActions.poisonArea ,               commotionSize = 0, targetingType = "location",                                                            distance = 1, radius = 1, isBlockedByWalls = true, canUseInOverworld = false,  name = "Poison Area"}
  CActions.static.data["enemyThrowPotion"]              = {                                           energyCost = 5, cooldown = 100,   timeCost = 24, timeBlocked = 12,      func = CActions.enemyThrowPotion,        commotionSize = 2, targetingType = "target",  minDistance = 2, distance = 6, radius = 2, isBlockedByWalls = true, playerDoesNotBlockTarget = true, canUseInOverworld = false, name = "Throw"  }
  CActions.static.data["dropSpike"]                     = {anyFloorTile = true,                       energyCost = 5, cooldown = 200,   timeCost = 24, timeBlocked = 12,     func = CActions.dropSpike ,               commotionSize = 0,                                                            distance = 1, radius = 1, isBlockedByWalls = true, canUseInOverworld = false,  name = "Spike"}

  CActions.static.data["healSelf"]                      = {isHeal   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.healSelf,               commotionSize = 0,                                                                                                                     isBlockedByWalls = true, canUseInOverworld = false, name = "Vivify"}
  CActions.static.data["majorHealSelf"]                 = {isHeal   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.majorHealSelf,          commotionSize = 0,                                                                                                                     isBlockedByWalls = true, canUseInOverworld = false, name = "Great Vivification"}
  CActions.static.data["cureSelf"]                      = {isCure   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.cureSelf,               commotionSize = 0,                                                                                                                     isBlockedByWalls = true, canUseInOverworld = false, name = "Purification"}
  CActions.static.data["cureAilment"]                   = {isCure   = true,                           energyCost = 5, cooldown = 1000,   timeCost = 24, timeBlocked = 12,     func = CActions.cureAilment,            commotionSize = 0,                                                                                                                     isBlockedByWalls = true, canUseInOverworld = false, name = ""}
  CActions.static.data["addShieldLink"]                 = {isBuffOther = true,                        energyCost = 5, cooldown = 24,   timeCost = 24, timeBlocked = 12,     func = CActions.addShieldLink,            commotionSize = 0,  targetingType = "target",                                                               distance = 4, radius = 0, isBlockedByWalls = true, canUseInOverworld = false, name = "Protection"}
  CActions.static.data["addMachineShieldLink"]          = {isBuffOther = true,                        energyCost = 5, cooldown = 24,   timeCost = 24, timeBlocked = 12,     func = CActions.addMachineShieldLink,     commotionSize = 0,  targetingType = "target",                                                               distance = 4, radius = 0, isBlockedByWalls = true, canUseInOverworld = false, name = "Barrier"}

  CActions.static.data["irritate"]                      = {                                           energyCost = 0, cooldown = 96,   timeCost = 24, timeBlocked = 12,     func = CActions.irritate,                commotionSize = 5,                                                                                                                                                                            name = "Irritate",  showGeometric = true}

  CActions.static.data["summonBlades"]                  = {isViolent = false,                         energyCost = 100, cooldown = 200,  timeCost = 12, timeBlocked = 24,     func = CActions.summonBlades,          commotionSize = 4, name    = "Summon Blades"}
  CActions.static.data["summonBlindwolves"]             = {isViolent = false,                         energyCost = 100, cooldown = 200,  timeCost = 12, timeBlocked = 24,     func = CActions.summonBlindwolves,     commotionSize = 4, name    = "Summon Blindwolves"}
  CActions.static.data["summonSkull"]                   = {isViolent = false,                         energyCost = 100, cooldown = 200,  timeCost = 12, timeBlocked = 24,     func = CActions.summonSkull,           commotionSize = 4, name    = "Summon Skull"}
  CActions.static.data["summonBeetles"]                 = {isViolent = false,                         energyCost = 100, cooldown = 200,  timeCost = 12, timeBlocked = 24,     func = CActions.summonBeetles,          commotionSize = 4, name  = "Summon Beetles"}
  CActions.static.data["summonHornets"]                 = {isViolent = false,                         energyCost = 100, cooldown = 200,  timeCost = 12, timeBlocked = 24,     func = CActions.summonHornets,          commotionSize = 4, name  = "Summon Hornets"}
  CActions.static.data["summonConstructs"]              = {isViolent = false,                         energyCost = 100, cooldown = 200,  timeCost = 12, timeBlocked = 24,     func = CActions.summonConstructs,          commotionSize = 4, name = "Construct"}
  CActions.static.data["summonCorpselight"]             = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.summonCorpselight,      commotionSize = 4, name = "Summon Corpselight"}
  CActions.static.data["summonBrambles"]                = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.summonBrambles,         commotionSize = 4, name = "Overgrowth"}
  CActions.static.data["summonBrambles2"]               = {                                           energyCost = 100, cooldown = 200, timeCost = 24, timeBlocked = 24,     func = CActions.summonBrambles2,         commotionSize = 4, name = "Great Overgrowth"}
  CActions.static.data["summonPirates"]                = {                                            energyCost = 100, cooldown = 300, timeCost = 24, timeBlocked = 24,     func = CActions.summonPirates,           commotionSize = 4, name = "Call for Cronies"}
  CActions.static.data["anvilBomb"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.anvilBomb,               commotionSize = 4}
  CActions.static.data["attachBomb"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.attachBomb,             commotionSize = 4}

  CActions.static.data["fireBomb"]                      = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.fireBomb,               commotionSize = 4, name = "Firebomb"}
  CActions.static.data["rotBomb"]                       = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.rotBomb,                commotionSize = 4, name = "Rotbomb"}
  CActions.static.data["blindBomb"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.blindBomb,              commotionSize = 4, name = "Blindbomb"}
  CActions.static.data["fireCross"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.fireCross,               commotionSize = 4, name = "Firecross"}
  CActions.static.data["rotCross"]                      = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.rotCross,                commotionSize = 4, name = "Rotcross"}
  CActions.static.data["blindCross"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.blindCross,              commotionSize = 4, name = "Blindcross"}

  CActions.static.data["flameGaze"]                      = {                                          energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.flameGaze,                 commotionSize = 4, name = "Firegaze"}
  CActions.static.data["rotGaze"]                       = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.rotGaze,                  commotionSize = 4, name = "Rotgaze"}
  CActions.static.data["blindGaze"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.blindGaze,                commotionSize = 4, name = "Blindgaze"}
  CActions.static.data["madGaze"]                       = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.madGaze,                  commotionSize = 4, name = "Ambergaze"}
  CActions.static.data["torporGaze"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.torporGaze,               commotionSize = 4, name = "Torporgaze"}
  CActions.static.data["grappleLink"]                   = {                                           energyCost = 100, cooldown = 1000, timeCost = 12, timeBlocked = 0,     func = CActions.grappleLink,               commotionSize = 4, name = "Grapple"}
  CActions.static.data["bleedGaze"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.bleedGaze,                commotionSize = 4, name = "Bleedgaze"}
  CActions.static.data["stunGaze"]                      = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.stunGaze,                 commotionSize = 4, name = "Stungaze"}
  CActions.static.data["poisonGaze"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.poisonGaze,               commotionSize = 4, name = "Poisongaze"}
  CActions.static.data["deathGaze"]                     = {                                           energyCost = 100, cooldown = 500, timeCost = 12, timeBlocked = 24,     func = CActions.deathGaze,                commotionSize = 4, name = "Deathgaze"}
  CActions.static.data["drainGaze"]                     = {                                           energyCost = 5, cooldown = 24,   timeCost = 24, timeBlocked = 12,      func = CActions.drainGaze,                commotionSize = 0, name = "Draingaze"}
  CActions.static.data["negateGaze"]                    = {                                           energyCost = 5, cooldown = 24,   timeCost = 24, timeBlocked = 12,      func = CActions.negateGaze,               commotionSize = 0, name = "Negategaze"}
  CActions.static.data["unblockedFlameGaze"]            = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedFlameGaze,                commotionSize = 4, name = "Firelink"}
  CActions.static.data["unblockedRotGaze"]              = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedRotGaze,                  commotionSize = 4, name = "Rotlink"}
  CActions.static.data["unblockedBlindGaze"]            = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedBlindGaze,                commotionSize = 4, name = "Blindlink"}
  CActions.static.data["unblockedMadGaze"]              = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedMadGaze,                  commotionSize = 4, name = "Amberlink"}
  CActions.static.data["unblockedTorporGaze"]           = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedTorporGaze,               commotionSize = 4, name = "Torporlink"}
  CActions.static.data["unblockedBleedGaze"]            = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedBleedGaze,                commotionSize = 4, name = "Bleedlink"}
  CActions.static.data["unblockedStunGaze"]             = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedStunGaze,                 commotionSize = 4, name = "Stunlink"}
  CActions.static.data["unblockedPoisonGaze"]           = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedPoisonGaze,               commotionSize = 4, name = "Poisonlink"}
  CActions.static.data["unblockedDeathGaze"]            = {                                           energyCost = 100, cooldown = 500, timeCost = 12, timeBlocked = 24,     func = CActions.unblockedDeathGaze,                commotionSize = 4, name = "Deathlink"}
  CActions.static.data["unblockedDrainGaze"]            = {                                           energyCost = 5, cooldown = 24,   timeCost = 24, timeBlocked = 12,     func = CActions.unblockedDrainGaze,                 commotionSize = 0, name = "Drainlink"}
  CActions.static.data["unblockedNegateGaze"]           = {                                           energyCost = 5, cooldown = 24,   timeCost = 24, timeBlocked = 12,     func = CActions.unblockedNegateGaze,                commotionSize = 0, name = "Negatelink"}

  CActions.static.data["flameSong"]                      = {                                          energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,    func = CActions.flameSong,                 commotionSize = 4, name = "Firesong"}
  CActions.static.data["rotSong"]                       = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.rotSong,                  commotionSize = 4, name = "Rotsong"}
  CActions.static.data["blindSong"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.blindSong,                commotionSize = 4, name = "Blindsong"}
  CActions.static.data["madSong"]                       = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.madSong,                  commotionSize = 4, name = "Ambersong"}
  CActions.static.data["torporSong"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.torporSong,               commotionSize = 4, name = "Torporsong"}
  CActions.static.data["bleedSong"]                     = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.bleedSong,                commotionSize = 4, name = "Bleedsong"}
  CActions.static.data["stunSong"]                      = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.stunSong,                 commotionSize = 4, name = "Stunsong"}
  CActions.static.data["poisonSong"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.poisonSong,               commotionSize = 4, name = "Poisonsong"}
  CActions.static.data["deathSong"]                     = {                                           energyCost = 100, cooldown = 500, timeCost = 12, timeBlocked = 24,     func = CActions.deathSong,               commotionSize = 4, name = "Deathsong"}
  CActions.static.data["negateSong"]                    = {                                           energyCost = 100, cooldown = 500, timeCost = 12, timeBlocked = 24,     func = CActions.negateSong,               commotionSize = 4, name = "Negatesong"}

  CActions.static.data["snuffLights"]                    = {                                          energyCost = 100, cooldown = 500, timeCost = 12, timeBlocked = 24,     func = CActions.snuffLights,               commotionSize = 4, name = "Douse", radius = 4}

  CActions.static.data["goAway"]                        = {                                           energyCost = 0,   cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.goAway,                 commotionSize = 0}
  CActions.static.data["comeBack"]                      = {                                           energyCost = 0,   cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.comeBack,               commotionSize = 0}
  CActions.static.data["vanish"]                      = {                                             energyCost = 0,   cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.vanish,               commotionSize = 0}

  CActions.static.data["breed"]                         = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.breed,                  commotionSize = 5,    name        = "Breed",}
  CActions.static.data["nearbyDollToDandy"]             = {                                           energyCost = 100, cooldown = 24, timeCost = 12, timeBlocked = 24,     func = CActions.nearbyDollToDandy,       commotionSize = 5,    name        = "Transform",}
  CActions.static.data["summonDoll"]                    = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.summonDoll,             commotionSize = 5,    name        = "Dollmaker",}
  CActions.static.data["diceHit"]                       = {                                           energyCost = 100, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.diceHit,               commotionSize = 5,    name        = "Dollmaker",}
  CActions.static.data["changeDieFace"]                 = {                                           energyCost = 0, cooldown = 0, timeCost = 0, timeBlocked = 0,     func = CActions.changeDieFace,          commotionSize = 0}
  CActions.static.data["mimic"]                         = {                                           energyCost = 0, cooldown = 0, timeCost = 0, timeBlocked = 0,     func = CActions.mimic,          commotionSize = 0}
  CActions.static.data["revealMimic"]                   = {                                           energyCost = 0, cooldown = 0, timeCost = 0, timeBlocked = 0,     func = CActions.revealMimic,          commotionSize = 0}
  CActions.static.data["considerBetraying"]             = {                                           energyCost = 0, cooldown = 0, timeCost = 0, timeBlocked = 0,     func = CActions.considerBetraying,          commotionSize = 0}

  -----------
  -- Skills
  -----------
  -- Targeting types are
  --    "direction" + distance,
  --    "location" + radius
  --    "target"
  CActions.static.data["telescope"] =
  {
    worldMoon = nil,
    energyCost = 0, cooldown = 2000, timeCost = 24, timeBlocked = 24,     func = CActions.telescope,           targetingType = nil, distance = 1, radius = 30, focusCameraFraction = 0.5, canUseInOverworld = true,
    name        = "Scope",
  }

  CActions.static.data["switch"] =
  {
    worldMoon = nil, -- Hunting
    energyCost = 0, cooldown = 40, timeCost = 24, timeBlocked = 24,     func = CActions.switch,           targetingType = "direction", distance = 1, radius = 0, focusCameraFraction = 0.5, canUseInOverworld = false,
    name        = "Exchange",
    description = "基礎戰鬥能力，讓你閃身掠過敵人，與對方交換位置。"
  }

--------------------------------------------------------------------------------------------------------------
  -- Automatic on all attacks
  CActions.static.data["blood_drain"] =
  {
    worldMoon = 3, --  Sanguine
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.bloodDrain,
    name        = "Bloodrain",
    description = "聖母的緋紅祝福降臨於你。你的所有攻擊都會汲取凡俗敵人的鮮血，如同食物般滋養並維持你的生機。"
  }

  CActions.static.data["gash"] =
  {
    worldMoon = 3, -- Sanguine
    isViolent = true,  fine = 200,
    energyCost = 50, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.gash,          nextAction = nil,  targetingType = "direction",  distance = 1, radius = 1, focusCameraFraction = 0.5, canUseInOverworld = false,
    name        = "Gash",
    description = "以特製的隱藏匕首劃傷敵人，立即造成失血狀態。眼力敏銳者偶爾能發現未受污染的鮮血，並將其收集進小瓶中。"
  }

  CActions.static.data["blood_feast"] =
  {
    worldMoon = 3, --  Sanguine
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.bloodFeast,  targetingType = "direction",  distance = 1, radius = 3, canUseInOverworld = false,
    name        = "Feast",
    description = "深咬附近敵人的血肉，大口吞飲鮮血以直接治癒你的傷勢。"
  }

  CActions.static.data["tunneling_shot"] =
  {
    worldMoon = 3, --  Sanguine
    isViolent = true,  fine = 200,
    energyCost = 40, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.tunnelingShot, targetingType = "location", distance = 4, noPrediction = true, showLine = true, radius = 1, isBlockedByWalls = false, focusCameraFraction = 0.5, canUseInOverworld = false,
    name        = "Drill Shot",
    description = "透過界域之間的裂隙發射遠程武器。無論血肉或岩石都無法阻擋以此方式射出的投射物，且其依然相當致命。"
  }

  CActions.static.data["star_shot"] =
  {
    worldMoon = 3, --  Sanguine
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.starShot,
    name        = "Star Shot",
    description = "朝周圍環形齊射你的遠程武器。注意，每發投射物的威力都是普通射擊的 2 倍！"
  }

  CActions.static.data["curse"] =
  {
    worldMoon = 3, --  Sanguine
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.curse,
    name        = "Curse",
    description = "縮短所有狀態變化的持續時間，並將其擴散至範圍內的所有生物。"
  }

  CActions.static.data["sacrifice"] =
  {
    worldMoon = 3, --  Sanguine
    energyCost = 0, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.sacrifice,
    name        = "Sacrifice",
    description = "將你一半的生命獻祭給聖母，藉此換取神賜精力。"
  }

  CActions.static.data["moonlight"] =
  {
    worldMoon = 3, --  Sanguine
    isViolent = true,  fine = 200,
    energyCost = 120, cooldown = 12000, timeCost = 12, timeBlocked = 24, func = CActions.moonlight,
    name        = "Moonlight",
    description = "喚來一塊猩紅之月的碎片作為你的盟友。碎片會向敵人發射純粹月光箭，最終使其陷入目盲。"
  }
  --------------------------------------------------------------------------------------------------------------
  CActions.static.data["slam"] =
  {
    worldMoon = 0, -- Hunting
    isViolent = true,  fine = 200,
    energyCost = 40, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.slam,          nextAction = nil,  targetingType = "direction",  distance = 1, radius = 3, focusCameraFraction = 0.5, canUseInOverworld = false, commotionSize = 3,
    name        = "Slam",
    description = "將敵人向後撞飛。若使其撞上堅硬物體，將根據你與目標的力量差距造成傷害。你比敵人越強壯，就能將其擊退得越遠。"
  }

  CActions.static.data["battlecharge"] =
  {
    worldMoon = 0, -- Hunting
    isViolent = true,  fine = 200,
    energyCost = 100, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.battlecharge, canUseInOverworld = false, commotionSize = 8,
    name        = "Charge",
    description = "發出怒吼並將身體逼至極限，藉此獲得一次額外的移動或攻擊機會。"
 }

  CActions.static.data["hurl"] =
  {
    worldMoon = 0, -- Hunting
    isViolent = true,  fine = 200,
    energyCost = 50, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.hurl, targetingType = "location",  noPrediction = true, showArc = true, showLine = true,  distance = 5, radius = 1, isBlockedByWalls = true, chooseNearbyUnoccupiedSpace = true, canUseInOverworld = false, focusCameraFraction = 0.5, commotionSize = 2,
    name        = "Hurl",
    description = "朝指定目標擲出你的主武器。手腕輕巧一抖便能確保武器在完成飛行後回到你手中。"
  }

  CActions.static.data["shockwave"] =
  {
    worldMoon = 0, -- Hunting
    isViolent = true,  fine = 0,
    energyCost = 60, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.shockwave,  targetingType = "location", distance = 4, radius = 3, creatureBlocksTarget = true, playerDoesNotBlockTarget = true, isBlockedByWalls = true, chooseNearbyUnoccupiedSpace = true, focusCameraFraction = 0.5, canUseInOverworld = false, commotionSize = 3,
    name        = "Shockwave",
    description = "躍向一處空位並在落地時猛擊地面，對緊鄰周圍的敵我雙方造成傷害。"
  }

  CActions.static.data["hallowed_ground"] =
  {
    worldMoon = 0, -- Hunting
    energyCost = 40, cooldown = 4000, timeCost = 12, timeBlocked = 24,     func = CActions.hallowedGround, targetingType = "location", distance = 4, radius = 3, isBlockedByWalls = true,
    name        = "Hallow",
    description = "選定區域內的屍體將被烈焰吞噬，留下聖化之地。站在聖化之地上能確保攻擊永不落空，並賦予所有傷害加成。"
  }

  CActions.static.data["berserk"] =
  {
    worldMoon = 0, -- Hunting
    energyCost = 80, cooldown = 4000, timeCost = 12, timeBlocked = 24,     func = CActions.berserk,
    name        = "Berserk",
    description = "使自身生命降至瀕死邊緣，但在此期間獲得無敵狀態。此外，若你已獻身於巨林之狼，還會獲得狂熱增益，使近戰傷害乘以 150%。"
  }

  CActions.static.data["howl"] =
  {
    worldMoon = 0, -- Hunting
    isViolent = false,  fine = 0,
    energyCost = 120, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.howl, commotionSize = 5,
    name        = "Howl",
    description = "仰天長嗥，召喚一頭巨狼的幽靈同族與你並肩作戰。"
  }

  CActions.static.data["enrage"] =
  {
    energyCost = 60, cooldown = 4000, timeCost = 12, timeBlocked = 24,     func = CActions.enrage,
  }

  --------------------------------------------------------------------------------------------------------------
  CActions.static.data["pierce"] =
  {
    worldMoon = 1, -- Death
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.pierce, targetingType = "direction", passThroughBreakables = true, distance = 4, radius = 0, focusCameraFraction = 0.5, canUseInOverworld = false, commotionSize = 2,
    name        = "Pierce",
    description = "一記突刺，將一排敵人朝你拉近一格，隨後貫穿每一名敵人。傷害取決於你當前的武器。"
  }

  CActions.static.data["luck"] =
  {
    worldMoon = 1, -- Death
    energyCost = 80, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.luck,
    name        = "Luck",
    description = "丑角扭曲了現實，在一段時間內提高你造成暴擊傷害與閃避近戰攻擊的機率。你擁有的任何其他幸運來源都會降低發生意外狀況的機率。"
  }

  CActions.static.data["betrayal"] =
  {
    worldMoon = 1, -- Death
    isViolent = true,  fine = 200,
    energyCost = 50, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.betrayal, targetingType = "target", isBlockedByWalls = true, focusCameraFraction = 0.5, canUseInOverworld = false,
    name        = "Compound",
    description = "殘酷地折磨受苦者，在治癒目標所有狀態效果的同時，將每一種狀態轉化為累積傷害。"
  }

  CActions.static.data["doll"] =
  {
    worldMoon = 1, -- Death
    isViolent = true,  fine = 200,
    energyCost = 90, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.doll,
    name        = "Doll",
    description = "在地上放置一個惹人厭的小玩偶，片刻後便會引爆。"
  }

  CActions.static.data["puppet"] =
  {
    worldMoon = 1, -- Death
    isViolent = true,  fine = 200,
    energyCost = 50, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.puppet,           targetingType = "target", isBlockedByWalls = true, focusCameraFraction = 0.5, canUseInOverworld = false,
    name        = "Puppet",
    description = "你當前的目標會生硬地模仿你的動作，甚至在同伴擋路時攻擊自己的盟友。\n你的靈巧會延長此效果的持續時間。"
  }

  CActions.static.data["gamble"] =
  {
    worldMoon = 1, -- Death
    energyCost = 80, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.gamble, targetingType = "target", isBlockedByWalls = true, focusCameraFraction = 0.5, canUseInOverworld = false,
    name        = "Gamble",
    description = "以多種奇特且相當隨機的方式之一影響你當前的目標。除非你已受幸運眷顧或穿戴幸運物品，否則這招娛樂性大於實用性。"
  }

  CActions.static.data["reaper"] =
  {
    worldMoon = 1, -- Death
    isViolent = true,  fine = 0,
    energyCost = 120, cooldown = 200, timeCost = 12, timeBlocked = 24,     func = CActions.reaper, commotionSize = 5,
    name        = "Reaper",
    description = "召喚一個強大的超自然實體，它會不斷索求祭品。你可以同時召喚多個，但若無法滿足它們的嗜血慾望，或迫使它們攻擊其他死神，它們就會反過來攻擊你！"
  }

  --------------------------------------------------------------------------------------------------------------
  CActions.static.data["trap"] =
  {
    worldMoon = 2, -- Dust
    isViolent = true,  fine = 200,
    energyCost = 30, cooldown = 100, timeCost = 12, timeBlocked = 12,     func = CActions.trap, targetingType = "direction", passThroughBreakables = false, isBlockedByWalls = true, distance = 1, radius = 0, focusCameraFraction = 0.5, canUseInOverworld = false, commotionSize = 2,
    name        = "Trap",
    description = "為毫無防備的敵人設下強力的麻痺陷阱。"
  }

  CActions.static.data["revelation"] =
  {
    worldMoon = 2, -- Dust
    energyCost = 30, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.revelation,   canUseInOverworld = false,
    name        = "Revelation",
    description = "無視牆壁看清周遭的一切，包括所有陷阱與隱藏門。"
  }

  CActions.static.data["lensing"] =
  {
    worldMoon = 2, -- Dust
    isViolent = true,  fine = 200,
    energyCost = 40, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.lensing,   targetingType = "direction", passThroughBreakables = false, isBlockedByWalls = true, passThroughWater = true, distance = 5, radius = 0, canUseInOverworld = false, commotionSize = 2,
    name        = "Lensing",
    description = "調整護符的焦距，以琥珀災油灼燒敵人。"
  }

  CActions.static.data["bloodstone"] =
  {
    worldMoon = 2, -- Dust
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 4000, timeCost = 12, timeBlocked = 24,     func = CActions.bloodstone, anyFloorTile = true, creatureBlocksTarget = true, targetingType = "location", isBlockedByWalls = true, canUseInOverworld = false, distance = 5, radius = 1,
    name        = "Bloodstone",
    description = "釋放血石。這些紅寶石般的晶體一接觸任何生物或武器便會引爆，飛濺的碎片會使所有被擊中者（包括施法者）陷入流血。"
  }

  CActions.static.data["conversion"] =
  {
    worldMoon = 2, -- Dust
    fine = 0, canUseInOverworld = true,
    energyCost = 60, cooldown = 4000, timeCost = 12, timeBlocked = 24, func = CActions.conversion,
    name        = "Conversion",
    description = "將所有狀態效果的一部分轉化為生命。"
  }

  CActions.static.data["escape"] =
  {
    worldMoon = 2, -- Dust
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.escape,   canUseInOverworld = false,
    name        = "Escape",
    description = "傳送回此區域的主入口；若身處荒野，則返回大地圖。"
  }

  CActions.static.data["sabotage"] =
  {
    worldMoon = 2, -- Death
    energyCost = 100, cooldown = 100, timeCost = 12, timeBlocked = 12, func = CActions.sabotage, targetingType = "direction", isBlockedByWalls = true, passThroughWater = true, passThroughBreakables = false, distance = 1, focusCameraFraction = 0.5, canUseInOverworld = false, passThroughCreatures = true,
    name        = "Sabotage",
    description = "改變任何機械敵人的陣營，或摧毀陷阱並將其零件收集為古代廢料。"
  }
  --------------------------------------------------------------------------------------------------------------
--    CActions.static.data["blind_fury"] =
--  {
--    worldMoon = 4, -- Blind angels
--    energyCost = 80, cooldown = 12000, timeCost = 12, timeBlocked = 24,     func = CActions.blindFury,
--    name        = "Blind Faith",
--    description = "Give up your sight for a period, relying instead on your other senses. This sensory deprivation allows you to both sense the invisible, as well as the vital organs of foes, doubling any damage your weapons inflict."
--  }

  CActions.static.data["retribution"] =
  {
    worldMoon = 4, -- Blind angels
    energyCost = 80, cooldown = 8000, timeCost = 12, timeBlocked = 24, func = CActions.retribution, nextAction = nil, focusCameraFraction = 0.5, canUseInOverworld = false, commotionSize = 1,
    name        = "Retribution",
    description = "格擋所有受到的傷害，並將一定比例的原本傷害反射回攻擊者身上。反射比例隨耐力提升。"
  }

  CActions.static.data["leap_of_faith"] =
  {
    worldMoon = 4, -- Blind angels
    energyCost = 40, cooldown = 8000, timeCost = 12, timeBlocked = 24,     func = CActions.leapOfFaith, nextAction = nil,  targetingType = "location",  creatureBlocksTarget = true, distance = 7, radius = 1, focusCameraFraction = 0.5, canUseInOverworld = false, commotionSize = 1,
    name        = "Blind Leap",
    description = "瞬間移動至你看得見的無人空位，但抵達時會陷入目盲。\n注意：你無法躍向目前無法步行抵達的位置。"
  }

    CActions.static.data["life_sight"] =
  {
    worldMoon = 4, -- Blind angels
    energyCost = 30, cooldown = 2000, timeCost = 12, timeBlocked = 24,     func = CActions.lifeSight, canUseInOverworld = true,
    name        = "Lifesight",
    description = "感應視野範圍內所有活物的存在，無視通常會阻擋視線的障礙物。"
  }

  CActions.static.data["consecrate"] =
  {
    worldMoon = 4, -- Hunting
    energyCost = 60, cooldown = 4000, timeCost = 12, timeBlocked = 24,     func = CActions.consecrate,
    name        = "Consecrate",
    description = "祝聖你周圍的區域，使所有攻擊都無法對你造成傷害，只會移除你所在位置的祝聖狀態。"
  }

    CActions.static.data["expel"] =
  {
    worldMoon = 4, -- Dust
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 100, timeCost = 12, timeBlocked = 24,     func = CActions.expel,
    name        = "Expel",
    description = "縮短纏身於你的所有狀態效果時間，並將苦痛程度轉化為暗影傷害，擊中視野內的每一名敵人。"
  }

  CActions.static.data["purging_cross"] =
  {
    worldMoon = 4, -- Dust
    isViolent = true,  fine = 200,
    energyCost = 60, cooldown = 4000, timeCost = 12, timeBlocked = 24, func = CActions.purgingCross,
    name        = "Cruciform",
    description = "以你所在位置為中心，對大型十字區域發動強力魔法攻擊，威力隨耐力提升。"
  }

  CActions.static.data["enemy_purging_cross"] =
  {
    energyCost = 60, cooldown = 4000, timeCost = 12, timeBlocked = 24, func = CActions.enemyPurgingCross,
    name        = "Cruciform",
  }


  CActions.static.data["summon_angel"] =
  {
    worldMoon = 4, -- Blind angels
    isViolent = true,  fine = 0,
    energyCost = 120, cooldown = 12000, timeCost = 12, timeBlocked = 24,     func = CActions.summonAngel, commotionSize = 5,
    name        = "Paragon",
    description = "召喚一名天使的僕從。典範使者在戰鬥時會將精力傳送給召喚者，並在目睹召喚者受擊時獲得治療。精力回復量隨耐力提升。若施法者做出暴力行為，典範使者便會消失。"
  }

  for k, v in pairs(CActions.data) do
    v.ID = k
    if v.func == nil then
      error("CActions.data member: " .. k .. " has no valid function")
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:initialize(manager)
  CActions.static.actorManager = manager
  CActions.static.game = manager.game

  CActions.static.powerMaxTime = {}
  CActions.static.powerMaxTime["bloodDrain"]      = G_Globals.baseBloodDrainTime
--  CActions.static.powerMaxTime["blindFury"]       = G_Globals.baseBlindFuryTime
  CActions.static.powerMaxTime["lifeSight"]       = G_Globals.baseLifeSightTime
  CActions.static.powerMaxTime["berserk"]         = G_Globals.baseBerserkTime
  CActions.static.powerMaxTime["revelation"]      = G_Globals.baseRevelationTime
  CActions.static.powerMaxTime["irritate"]        = G_Globals.baseIrritatingTime
  CActions.static.powerMaxTime["retribution"]     = G_Globals.baseRetributionTime
  CActions.static.powerMaxTime["luck"]            = G_Globals.baseLuckTime
  CActions.static.powerMaxTime["bomb"]            = G_Globals.baseBombTime
  CActions.static.powerMaxTime["battlecharge"]    = G_Globals.baseBattlechargeTime

  for k, v in pairs(CActions.data) do
    if v.worldMoon then
      v.god = CActions.static.game:getCalendar().getGodTagFromMoon(v.worldMoon)
    end
  end
end
----------------------------------------------------------------------------------------------------------------------------
function CActions:getActionDataWithName(name)
  return CActions.data[name]
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getActionList()
  return CActions.data
end
----------------------------------------------------------------------------------------------------------------------------
function CActions:doesActorHaveEnoughEnergyForActionWithName(actor, id)
  assert(actor.isPlayer == false, "Trying to find out if the Player has enough energy without considering the gods.")
  local act = CActions.data[id]
  return CActions:getEnergyCost(act) <= actor.energy
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:doesPlayerHaveEnoughEnergyForActionWithName(actor, id)
  local act = CActions.data[id]
  return CActions:getPlayerEnergyCost(act) <= actor.energy
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getMoonPhaseCompatibility(action)
  if action.worldMoon then
    return CActions.static.game:getCalendar().worldMoon == action.worldMoon
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getGodDevotionCompatibility(action)
--  print("God:" .. action.god)
  if action.god then
    return CActions.game:isDedicatedToGod(action.god)
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getGodOffenceCompatibility(action)
  if action.god then
    return CActions.game:getPlayerStats().cursedByGods[action.god]
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getPlayerEnergyCost(act)
  local reduction = 0
  local mult = 1
  if act.god ~= nil then
    if CActions.game:getPlayerStats().cursedByGods[act.god] then
      mult = G_Globals.cursedByGodEnergyMultiplier
    elseif CActions.game:getPlayerStats().currentlyFollowingGods[act.god] and CActions.game:getPlayerStats().currentSin[act.god] < 1 then
      mult = G_Globals.devotionToGodEnergyDiscount
    end

    if act.worldMoon == CActions.game:getCalendar().worldMoon then
      reduction = 10
    end
  end

  return math.ceil(math.max((act.energyCost * mult) - reduction, 0))
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getEnergyCost(act)
  if act.worldMoon == CActions.game:getCalendar().worldMoon then return (act.energyCost / 2) end
  return act.energyCost
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getSingleTargetFromPotentialTargetOrList(target)
  if target == nil then return end
  if target[1] then target = target[1] end
  if target.actorType == nil then return end
  return target
end

----------------------------------------------------------------------------------------------------------------------------
function CActions:getRawEnergyCost(act)
  return act.energyCost
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getStrengths(actor, target)
  local str1 = actor.might
  local str2 = target.might
  if actor.isPlayer  then str1  = actor.actorManager.game:getPlayerCurrentAttributes().strength end
  if target.isPlayer then str2  = target.actorManager.game:getPlayerCurrentAttributes().strength end

  return str1, str2
end

----------------------------------------------------------------------------------------------------------------------------
-- Get two values which represent the difference between the creature's level and the attacker's finesse
function CActions.getFinesses(actor, target)
  local str1 = actor.might
  local str2 = target.might
  if actor.isPlayer then str1 = actor.actorManager.game:getPlayerCurrentAttributes().finesse end
  if target.isPlayer then str2 = target.actorManager.game:getPlayerCurrentAttributes().finesse end

  return str1, str2
end

----------------------------------------------------------------------------------------------------------------------------
-- NOTE: All functions below must be of the form CActor.function. They also have no notion of 'self'
-- All functions return a BLOCK ANIMATION time and a HOW LONG DOES THIS ACTION TAKE COMPARED TO OTHERS time
----------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------
-- Main MELEE action for PLAYER and other humanoids wielding weapons
----------------------------------------------------------------------------------------------------------------------------
local gWideSwingExtraOffsets = {}
gWideSwingExtraOffsets[1] = {{-1,  0}, {-1, -1}, { 1, -1}, { 1,  0}} -- North
gWideSwingExtraOffsets[2] = {{ 0, -1}, { 1, -1}, { 1,  1}, { 0,  1}} -- East
gWideSwingExtraOffsets[3] = {{ 1,  0}, { 1,  1}, {-1,  1}, {-1,  0}} -- South
gWideSwingExtraOffsets[4] = {{ 0,  1}, {-1,  1}, {-1, -1}, { 0, -1}} -- West

function CActions.meleeWeapon(act, actor, targets, override_weapon, always_hit)
  if targets == nil then return end
  if targets[1] == nil then targets = {targets} end -- Convert an actor into an array of actors

  local weapon_data = tools.deepcopy(actor:getMeleeWeaponData())

  if weapon_data ~= nil then actor.meleeWeaponVisualCooldownTime = G_Globals.timeToHideMeleeWeaponsAfterUse end

  if override_weapon then weapon_data = CActions.game:getObjectDataWithObjectType(override_weapon) end -- Override the weapon if you want to have something else act like it's a weapon

  if #targets == 1 and weapon_data and weapon_data.isWideSwing then
    local dir_xy = targets[1].position - actor.position
    local dir = tools.getNESWDirFromXY(dir_xy.x, dir_xy.y) -- Get direction of attack
    if dir then
      local x, y = 0, 0
      for _, offset in ipairs(gWideSwingExtraOffsets[dir]) do
        x = actor.position.x + offset[1]
        y = actor.position.y + offset[2]
        local wide_target = actor:getKillableEnemyAtWorldXY(x, y)
        if wide_target then targets[#targets + 1] = wide_target end -- Add wide-swing targets at indices AFTER 1
      end
    end
  end

  local max_time = 0
  for i, target in ipairs(targets) do
    local ang = actor.position:angleTo(target.position)
    local rad = math.rad(ang-90)
    local vx, vy = lume.vector(rad, MOVE_INTO_ATTACK_AMOUNT) -- returns a pair of values for x and y

    -- If this is single-target attack, lean into the attack
    if #targets == 1 then
      actor:setDrawOffsetXY(vx, vy)
      actor:setFacingFromAngle(ang)
    end

    -- Pick a random animation from the set associated with this weapn to illustrate the melee attack
    local p1 = nil
    assert(weapon_data, "Need weapon data")

    --  Convert swing type to the correct weapon animation
    if i == 1 then -- BUT ONLY ONE ANIMATION, REGARDLESS OF TARGETS
      if CActions.game.particleManager:particleEffectDataExists(weapon_data.objectType) then -- If there's a particle named after the weapon used, e.g. 'Claw'
        p1 = CActions.game.particleManager:addParticleEffect(weapon_data.objectType, actor.drawPosition, ang, actor)
      else
        local particle_name = CActions.convertWeaponSwingToParticleName(weapon_data.swings)
        if not tools.isStringBlank(weapon_data.sprite) then
          p1 = CActions.game.particleManager:addParticleEffect(particle_name, actor.drawPosition, ang, actor, weapon_data.sprite)
          if p1 then
            p1.weaponData = weapon_data
            p1.target = target
          end
        end
      end
    end

    -- Check for dodges
    local dodged = false
    if not always_hit then
      dodged = CActions.isDodged(actor, target)

      if CActions.game.particleManager:getParticleOfTypeNearXYWithRange("hallowed", actor.position.x, actor.position.y, 0.5) then
        dodged = false
      end

      if target.isVulnerable then
        dodged = false
      end
    end

    -- Deal with dodging
    if dodged then
      if target:getIsVisibleToPlayer() then
        if target.isPlayer then
          actor:addText("{col1}" .. actor:getCapitalisedDisplayName()  .. "{white}'s attack {col2}misses{white}.")
        elseif actor.isPlayer then
          actor:addText("Your attack {col2}misses{white}.")
        else
          actor:addText("{col1}" .. target:getCapitalisedDisplayName() .. " {col2}misses{col1} " .. actor:getDisplayName() .. "!")
        end
        actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Dodged!", G_Globals.missColour)
      else -- Can't see it
        if actor:getManhattanDistanceToActor(target) == 1 then
          if target.isPlayer then
            actor:addText("You {col2}dodge{white} a nearby attack!")
          elseif actor.isPlayer then
            actor:addText("Your attack {col2}misses{white}.")
          end
          actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Dodged!", G_Globals.missColour)
        end
      end

      target.actorManager:performActionWithActor("dodge", target, actor)
      G_playSFXRSound("miss", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    else
      local frac = 1
      if i > 1 then frac = frac / (2 + (#targets - 1)) end -- Only do partial damage for targets in the non-primary direction

      if actor:isFrenzyActive() then
        frac = frac * G_Globals.frenzyBuffMultiplier
        actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Frenzy! " ..  G_Globals.frenzyBuffMultiplier .. "x Damage", {1, 0, 1, 1}, 20)
      end

      CActions.meleeDamage(act, actor, target, nil, frac)
    end

    assert(weapon_data, "Need weapon data")

    if i == 1 then -- Only calculate the time for one swing
      local time = weapon_data.weaponTimeCost
      max_time = math.max(max_time, time)
      if actor then actor:alterTimeTaken(time) end
    end

    -- This is mostly for the Brittle Dagger
    if actor.isPlayer then
      local old_text = CActions.game:getDurabilityDisplayText(weapon_data)
      old_text = tools.removeSubstring(old_text, "!")
      weapon_data.durability = math.max(0, weapon_data.durability - weapon_data.rotPerUse) -- Diminish the weapon quality

      if weapon_data.rotInto and weapon_data.durability <= 0 then
        local id = actor:addObjectToInventory(weapon_data.rotInto)
        local new_data = actor:getInventoryItemWithID(id)
        CActions.game:openAlertBox("Your {col2}" .. weapon_data.name ..  "{white} deteriorates, becoming {col2}" .. new_data.name .. "{white}!")
        CActions.actorManager.player:equip(id) -- Arm the new item
        G_playSound("pot_smash", 1, 0.5)
        CActions.game.inventoryPanel:removeInventoryItemWithID(weapon_data.ID)
      end
    end

    -- Push back
    local can_be_moved = actor:canBeMoved() and target:canBeMoved()

    if not actor.isPlayer then -- Don't let the player push back enemies during attacks
      if can_be_moved and --[[not target.isShielding and]] not target.isCorpse and not target.isDead and not target.isAway then
        local str1, str2 = CActions.getStrengths(actor, target)

        local str_diff_frac = (math.clamp(str1 - str2, 0, G_Globals.maxPushbackStrengthDifference) / G_Globals.maxPushbackStrengthDifference)
        local target_val = G_Globals.maxCombatPushBackFraction * str_diff_frac
--        print(target_val)
        G_PreRandomFunctionName = "meleeWeapon: Check for pushback"
        if G_AlwaysPushOnAttack or tools.random() < target_val then
          if ang >= 360 then ang = ang - 360 end
          if ang < 0 then ang = ang + 360 end
          local direction_xy = tools.aroundNESW[1 + math.floor(ang / 90)]
          if not dodged and direction_xy then
              -- Break the cells along this line to ensure a clear path
            local px = target.position.x + direction_xy[1]
            local py = target.position.y + direction_xy[2]
            CActions.game:breakCellAtWorldXY(px, py, target.ID)
            local ignore_creature_collisions = true -- Ignore these for the pusher because pushing invariably means moving INTO the creature!
            if target:canBePushedByXY(direction_xy[1], direction_xy[2]) and actor:canBePushedByXY(direction_xy[1], direction_xy[2], ignore_creature_collisions) then
              target:moveTo(target.position.x + direction_xy[1], target.position.y + direction_xy[2])
              actor:reduceAvailableTime(G_Globals.pushedInCombatDelayTime)
              target:clearNavSteps()

  --            actor:moveTo(actor.position.x + direction_xy[1], actor.position.y + direction_xy[2])
            end
          end
        end
      end
    end
  end

  local block = act.timeBlocked
  if not actor.isPlayer then block = 0 end

  return block, max_time, act.cooldown
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.endAction(act, actor)
  local time = act.timeCost -- Alter this by the stats of the attacker

  if actor then
    time = actor:alterTimeTaken(time)

    local s = act.commotionSize

    if s ~= nil then
      if actor.isPlayer and CActions.game.getPlayerStats().isSneaking and act.sneakCommotionMultiplier then
        s = math.floor(s * act.sneakCommotionMultiplier)
      end

      actor.actorManager.game:addCommotionXYSize(actor.position.x, actor.position.y, s, actor.ID, nil, nil, nil,  act.showGeometric)
    end
  else
    if actor and actor.isPlayer then
      CActions.game.tileScreenManager:setCommotionRadius(0)
    end
  end

  local cooldown = act.cooldown or 0 -- Cooldown is normally ZERO for non-player characters

  return act.timeBlocked, time, cooldown
end

----------------------------------------------------------------------------------------------------------------------------
-- Main RANGED action for PLAYER and other humanoids wielding weapons
----------------------------------------------------------------------------------------------------------------------------
function CActions.performGenericRangedShot(act, actor, target, ang_override, ang_variation, weapon_data, damage_type, particle, sound, override_range, particle_death_action, particle_created_on_death)
  local vec = nil
  local target_position = nil

  local thrown_straight_up = false
  if actor.isPlayer then
    vec = actor.targetedOffset:clone()
    if vec:isZero() then
      if ang_override == nil then
        if not act.playerDoesNotBlockTarget then -- If the firer is a player and the act is blocked by the player, don't allow it
          return nil
        end
        thrown_straight_up = true
      else
        vec = CVector(0, -override_range or actor:getFinalPotentialRangedShotRange())
        vec:rotate(ang_override)
      end
    end
    target_position = actor.position + vec
  elseif target then
    target_position = target.position:clone()
    vec             = CActions.actorManager:getVectorToTarget(actor, target)
  elseif target == nil then
    vec = actor.targetedOffset:clone()
    if vec:isZero() then
      if ang_override == nil then
        return nil
      else
        vec = CVector(0, -override_range or actor:getFinalPotentialRangedShotRange())
        vec:rotate(ang_override)
      end
    end
    target_position = actor.position + vec
  end

  weapon_data = weapon_data or {}

  local speed             = weapon_data.missileSpeed or 0 -- math.max(0.5, weapon_data.missileSpeed or 0)
  if speed == 0 then speed = 0.5 end

  local steps             = tools.calculateNumberOfStepsWhenMovingDistanceWithSpeed(override_range or actor:getFinalPotentialRangedShotRange(), speed)-- How many steps to move this distance with this speed
  steps = steps + 1       -- Slight kludge because I noticed that shots sometimes didn't reach the target

  if thrown_straight_up then
    steps = 1
    speed = 0
  end

  local sprite_override   = weapon_data.sprite
  local ang               = actor.position:angleTo(target_position)
  local max_ang_variation = ang_variation or 0
  G_PreRandomFunctionName = "performGenericRangedShot: base alteration of shot vector"
  local alteration        = tools.random() * max_ang_variation

  ang = ang + alteration - (max_ang_variation / 2)

  local p1 = CActions.game.particleManager:addParticleEffect(particle, actor.drawPosition, ang, actor, sprite_override)
  p1:overrideAllLife(steps)
  p1.damageAction = damage_type
  p1:overrideAllParticleDeathAction(particle_death_action)
  p1:overrideAllParticlesToCreateOnDeath(particle_created_on_death)
  p1.weaponData = tools.deepcopy(weapon_data)
  p1:overrideAllSpeed(speed)
  if act and not act.isBlockedByWalls then
    p1.isTunneling = not act.isBlockedByWalls
  end

  G_playSFXRSound(sound, CActions.actorManager:getVolumeOfSoundFromActor(actor))

  local time = weapon_data.weaponTimeCost
  if time and actor then time = actor:alterTimeTaken(time) end
  local cooldown = weapon_data.cooldown or 0

  if actor.isPlayer then cooldown = 0 end

  return time, cooldown
end

----------------------------------------------
-- Actually fire the weapon
function CActions.rangedWeapon(act, actor, target)
  if actor == nil then return end

  local weapon_data = tools.deepcopy(actor:getRangedWeaponData())
  if weapon_data == nil then return end

  local time, cooldown = CActions.performGenericRangedShot(act, actor, target, nil, actor:getRangedAngleVariance(), weapon_data, "rangedDamage", "ranged", "fire")
  if time == nil and actor.isPlayer then CActions.game:addRisingTextToActorWithID(actor.ID, "Illegal target position!", colourList[WHITE]); G_playSFXRSound("error"); return nil end

  if actor.isPlayer then
    actor:reduceAmmoForCurrentRangedWeapon()
  end

  if actor:getShieldData() ~= nil then actor.shieldCooldownTime = G_Globals.timeToHideShieldAfterBowFiring end

  if actor.isPlayer then
    weapon_data.durability = math.max(0, weapon_data.durability - weapon_data.rotPerUse) -- Diminish the weapon quality
  end

  if actor and actor.isPlayer then
    CActions.game.tileScreenManager:setCommotionRadius(0)
  end

  return 0, time, cooldown
end

----------------------------------------------------------------------------------------------------------------------------
-- This allows us to use a particle generator with created weapon-hit date with every particle
function CActions.useParticleAsRangedWeapon(act, actor, target_array, particle, weapon_data, angle_override, action)
  action = action or "rangedDamage"
  local ang = 0
  local target = nil
  if target_array then
    target = target_array[1]
    ang = actor.position:angleTo(target.position)
  end

  if weapon_data == nil then
    return nil
  end

  local sprite  = weapon_data.sprite
  local max_ang_variation = actor:getRangedAngleVariance()
  G_PreRandomFunctionName = "useParticleAsRangedWeapon: base alteration of shot vector"
  local alteration = tools.random()
  alteration = alteration * max_ang_variation - (max_ang_variation / 2)

  ang = ang + alteration

  if angle_override then ang = angle_override end -- Override all angle info

  local p1 = CActions.game.particleManager:addParticleEffect(particle, actor.drawPosition, ang, actor, sprite)
  p1.damageAction = action
  p1.weaponData   = tools.deepcopy(weapon_data)
  return p1
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.dropJetsam(act, actor, target)
  if tools.random() >= G_Globals.chanceOfShipDroppingJetsam then
    return 0,0,0,1 -- Do nothing
  end

  -- Drop some stuff from
  local treasure = tools.weightedChoice(treasureSets["treasure_jetsam"])
  if treasure ~= "nothing" then
    local data = CActions.game:getObjectDataWithObjectType(treasure)
    if data == nil then
    return "No such object as " .. treasure
  end

  local x = actor.position.x
  local y = actor.position.y
  CActions.game.triggerData:addToLevel(CActions.game.currentWorldName, x, y, 0, "object", treasure, 1)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.selfDestruct(act, actor, target)
  actor:reduceHealthAndDieIfAppropriate(99999)
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.forlornSpiritDeath(act, actor, target)
  local game = CActions.game
  game:readItem(actor.actorType, 1)
  local world_name = game.currentWorldName
  game.triggerData:deleteAllTriggersOnLevelWithAction(world_name, actor.actorType)
  return CActions.endAction(act, actor)
end

--------------------------------------------------------------------
-- Special code for death of Tether!
--------------------------------------------------------------------
function CActions.tetherDeath(act, actor, target)
  if actor.actorType == "tether" then
    actor.actorManager.player.powers = {}
    actor.actorManager.game:resetAfterTetherDeath()
  end
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.killAllMonsters(act, actor, target)
  for _, v in ipairs(CActions.game.actorManager.actorArray) do -- Kill ALL monsters in the actorArray
    if v.faction == "enemy" then
      v:kill()
      CActions.game.particleManager:addParticleEffect("mechanical_parts", v.position)
      CActions.game.particleManager:addParticleEffect("smoke", v.position)
    end
  end

  return CActions.endAction(act, actor)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.bloodyTwinsDeathCheck(act, actor, target)
  local twin_alive = false
  for _, v in ipairs(CActions.game.actorManager.actorArray) do -- Check ALL the monsters for a twin
    if v.actorType == "bloody_twin_one" or v.actorType == "bloody_twin_two" then
      if not v.isCorpse then
        twin_alive = true
        break
      end
    end
  end

  if not twin_alive then
    -- Drop the same key bosses usually drop
    local late_messages = {}
    local o = "key_master"
    local object_data = CActions.game:getObjectDataWithObjectType(o)
    CActions.actorManager.player:addObjectToInventory(o, 1, true)
    late_messages[#late_messages + 1] = "You found {col1}1x " .. CActions.game:getModifiedObjectName(object_data) .. "{white}!"
    G_playSFXRSound("pickup")
    CActions.game:openAlertBox(late_messages[#late_messages], nil, nil, 400)
    CActions.game.alertBox:delay(1)

    -- Create the same particle bosses usually drop
    CActions.game.particleManager:addParticleEffect("boss_death_1", actor.position)

    -- And GIVE the player the relic from their collective death

    local root_name = CActions.game:getDungeonRootNameFromFilename(CActions.game.currentWorldName)
    local successful_runs = CActions.game:getSuccessfulRunCountForDungeonWithRootName(root_name) or 0
    local prize = "relic_4"

    if successful_runs >= 1 then
      prize = G_Globals.alternativeToRelicPrizeObject
    end

    local data = CActions.game:getObjectDataWithObjectType(prize)
    assert(data, "No object with type: " .. prize)

    CActions.game:showMajorCollectionAlert(data.name)
    CActions.actorManager.player:addObjectToInventory(prize)
    CActions.game.speechArea:setProperty("killed_bloody_twins", 1)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.healSelf(act, actor, target)
  actor:setHealth(math.min(actor.health + math.ceil(actor.maxHealth * G_Globals.minorHealFraction)), actor.maxHealth)
  actor.actorManager.game.particleManager:addParticleEffect("healing", actor.position, 0, actor)
  G_playSFXRSound("healing")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.majorHealSelf(act, actor, target)
  actor:setHealth(math.min(actor.health + math.ceil(actor.maxHealth * G_Globals.majorHealFraction)), actor.maxHealth)
  actor.actorManager.game.particleManager:addParticleEffect("healing", actor.position, 0, actor)
  G_playSFXRSound("healing")
  return CActions.endAction(act, actor)
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.cureSelf(act, actor, target)
  for i, v in ipairs(G_Globals.statuses) do
    if actor[v] and actor[v] > 0 then actor[v] = 0 end
  end

  actor:updateStatusEffects(0)
  actor.actorManager.game.particleManager:addParticleEffect("curing", actor.position, 0, actor)
  G_playSFXRSound("curing")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.cureAilment(act, actor, ailment)
  if actor[ailment] then
    actor:alterStatusEffectFractionAndReturnIfAffected(G_Globals.statusToStatusName[ailment], -99999, false)
  end

  if actor:getIsVisibleToPlayer() then
    local name = G_Globals.statusToStatusName[ailment]
    CActions.game:addText("The " .. actor:getDisplayName() .. " is no longer " .. G_Globals.statusNameToDescription[name].noun .. ".")
  end

  actor.actorManager.game.particleManager:addParticleEffect("curing", actor.position, 0, actor)
  G_playSFXRSound("curing")
  return CActions.endAction(act, actor)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.addShieldLink(act, actor, target)
  -- Figure out some way to get some targets in here
  assert(target, "addShieldLink requires a target")

  -- Find all links coming FROM me, to see if I'm already shielded
  local links = actor:getLinksFromMeWithLabel("shieldLabel")
  for _, link in ipairs(links) do
    if link.ID2 == target.ID then
      return 0,0,0
    end
  end

  -- Find all links coming TO me, to ensure I can't shield someone who is shielding me!
  local links = actor:getLinksToMeWithLabel("shieldLabel")
  for _, link in ipairs(links) do
    if link.ID1 == target.ID then
      return 0,0,0
    end
  end

  CActions.game.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength("shieldLabel", "shieldLink", actor, target, act.range)
  target:setSmallShieldIfLinkWithLabelExistsToMe("shieldLabel")

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.addMachineShieldLink(act, actor, target)
  -- Figure out some way to get some targets in here
  assert(target, "addMachineShieldLink requires a target")

  if not target.actorData.isMachine then return 0,0,0,true end

  -- Find all links coming FROM me, to see if I'm already shielded
  local links = actor:getLinksFromMeWithLabel("shieldLabel")
  for _, link in ipairs(links) do
    if link.ID2 == target.ID then
      return 0,0,0
    end
  end

  -- Find all links coming TO me, to ensure I can't shield someone who is shielding me!
  local links = actor:getLinksToMeWithLabel("shieldLabel")
  for _, link in ipairs(links) do
    if link.ID1 == target.ID then
      return 0,0,0
    end
  end


  CActions.game.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength("shieldLabel", "shieldLink", actor, target, act.range)
  target:setSmallShieldIfLinkWithLabelExistsToMe("shieldLabel")

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.healTarget(act, actor, target)
  if target == nil then
    if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE]) end
    return 0, 0, 0, 1
  end
  target:setHealth(math.min(target.health + math.ceil(target.maxHealth * G_Globals.minorHealFraction), target.maxHealth))
  actor.actorManager.game.particleManager:addParticleEffect("healing", target.position, 0, target)
  G_playSFXRSound("healing")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.majorHealTarget(act, actor, target)
  if target == nil then
    if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE]) end
    return 0, 0, 0, 1
  end
  target:setHealth(math.min(target.health + math.ceil(target.maxHealth * G_Globals.majorHealFraction), target.maxHealth))
  actor.actorManager.game.particleManager:addParticleEffect("healing", target.position, 0, target)
  G_playSFXRSound("healing")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.cureTarget(act, actor, target)
  if target == nil then
    if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE]) end
    return 0, 0, 0, 1
  end
  for _, v in ipairs(G_Globals.statuses) do
    if target[v] and target[v] > 0 then target[v] = 0 end
    local status = G_Globals.statusNameToStatus[v]
    if target[status] then target[status]  = 0 end
  end
  actor.actorManager.game.particleManager:addParticleEffect("curing", target.position, 0, target)
  G_playSFXRSound("curing")

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.healLocation(act, actor, target_array)
  if target_array == nil then return end
  for _, target in ipairs(target_array) do
    target:setHealth(math.min(target.health + math.ceil(target.maxHealth * G_Globals.minorHealFraction), target.maxHealth))
    actor.actorManager.game.particleManager:addParticleEffect("healing", target.position, 0, target)
  end
  G_playSFXRSound("healing")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.sackGoblinHealAllAround(act, actor)
  local walkable = 0

  local r = tools.random()

  if r < G_Globals.chanceOfSackGoblinDroppingHealPotion then
    local item = "potion_heal"
    if r < G_Globals.chanceOfSackGoblinDroppingLargeHealPotion then
      item = "potion_heal_major"
    end
    local x, y = actor:findUnoccupiedNearbySafeTileXY()
    local _ = CActions.game.triggerData:addToLevel(CActions.game.currentWorldName, x, y, 0, "object", item)
    CActions.drawParticleTrail(actor.position, CVector(x, y), "line")
    CActions.game:addText("The imp drops a potion. It does not break!")
    actor:say("Oops! Dropped one!")
  else
    for _, d_xy in ipairs(tools.aroundNESW) do
      local x = actor.position.x + d_xy[1]
      local y = actor.position.y + d_xy[2]
      local w, s, f = CActions.game.map:getWalkableSwimmableFlyableFlagsWorldXY(x, y)
      if w or s or f then
        local c = CActions.actorManager:getCreatureAtWorldXY(x, y)
        if not c or c.faction ~= "player" then
          walkable = walkable + 1
        end
      end
    end

    -- Flee if blocked
    if walkable == 0 then -- or tools.random() < G_Globals.sackGoblinFleeWhenHitProbability then
      CActions.game:addText("The imp becomes annoyed and vanishes!")
      return CActions.vanish(act, actor)
    end

    -- Otherwise, smash a potion and heal
    if actor.health > 5 and tools.random() < G_Globals.sackGoblinHealProbability then
      for _, d_xy in ipairs(tools.around8) do
        local x = actor.position.x + d_xy[1]
        local y = actor.position.y + d_xy[2]
        local t = CActions.actorManager:getKillableActorAtWorldXY(x, y)
        if t then
          t:setHealth(math.min(t.health + math.ceil(t.maxHealth * 0.4), t.maxHealth))
        end
        CActions.game.particleManager:addParticleEffect("healing", CVector(x, y), 0, nil)
        CActions.game.particleManager:addParticleEffect("potion_explode", CVector(x, y), 0, nil)
      end
      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_playSFXRSound("healing", volume)
      G_playSound("glass_break", 1, volume)
      if actor:getIsVisibleToPlayer() then
        CActions.game:addText("A potion breaks in the creature's pack!")
      end
    end
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.vanish(act, actor)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)

  G_playSFXRSound("flee", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  CActions.drawParticleTrail(actor.position, actor.position + CVector(0, -60), "line")
  actor.hasVanished = true
  actor:killAllAttachedParticles()

  CActions.game:checkForArenaEnd()

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.healNearbyMachines(act, actor, target_array)
  if target_array == nil then return end
  local healed = false
  for _, target in ipairs(target_array) do
    if target.actorData.isMachine then
      target:setHealth(math.min(actor.health + math.ceil(target.maxHealth * 0.4)))
      actor.actorManager.game.particleManager:addParticleEffect("healing", target.position, 0, target)
      healed = true
    end
  end

  if not healed then return 0,0,0,true end -- Did nothing!

  G_playSFXRSound("healing")
  return CActions.endAction(act, actor)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.cureLocation(act, actor, target_array)
  if target_array == nil then return end
  for _, target in ipairs(target_array) do
    for i, v in ipairs(G_Globals.statuses) do
      if target[v] and target[v] > 0 then target[v] = 0 end
      local status = G_Globals.statusNameToStatus[v]
      if target[status] then target[status]  = 0 end
    end
    actor.actorManager.game.particleManager:addParticleEffect("curing", target.position, 0, actor)
  end
  G_playSFXRSound("curing")
  return CActions.endAction(act, actor)
end


----------------------------------------------------------------------------------------------------------------------------
-- Other NON humanoid attacks
----------------------------------------------------------------------------------------------------------------------------
function CActions.claw(act, actor, target)
  if target == nil then return end
  local ang = actor.position:angleTo(target.position)

  local rad = math.rad(ang-90)
  local vx, vy = lume.vector(rad, MOVE_INTO_ATTACK_AMOUNT) -- returns a pair of values for x and y
  actor:setDrawOffsetXY(vx, vy)

  -- Pick a random animation illustrating the melee attack
  local p1 = nil
  local weapon_data = CActions.getWeaponData("claw")
  assert(weapon_data, "Need weapon data")
  local sprite = weapon_data.sprite

  --  Convert swing type to the correct weapon animation
  local particle_name = CActions.convertWeaponSwingToParticleName(weapon_data.swings)
  p1 = CActions.game.particleManager:addParticleEffect(particle_name, actor.drawPosition, ang, actor, sprite)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.meleeDamage(act, actor, target, melee_data, damage_fraction) -- Melee data is passed down by the Perform Action call, but never used
  -- Alter this by the stats of the attacker
  G_playSFXRSound("melee", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  local melee_data = tools.deepcopy(actor:getMeleeWeaponData())

  if damage_fraction then
    melee_data.physicalMeleeDam = math.ceil(melee_data.physicalMeleeDam * damage_fraction)
    melee_data.magicalMeleeDam  = math.ceil(melee_data.magicalMeleeDam * damage_fraction)
  end
  -- If you want to make weapons do 'sweep' damage, here is where you'd do it

  return CActions.weaponDamage(act, actor, target, melee_data, actor:getAngleToOther(target))
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.explode(act, actor, target, data)

  CActions.game:explodeAreaAroundXY(target.position.x, target.position.y, 1, data.useFX1)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.bombExplode(act, actor, _, _)
  local game = CActions.game
  G_playSFXRSound("long_explosion", 1)
  G_startScreenShakeTimeAndPower(2, 20)

  for _, dir_xy in ipairs(tools.around9) do
    local wx =actor.position.x + dir_xy[1]
    local wy =actor.position.y + dir_xy[2]
    game.particleManager:addParticleEffect("smoke", CVector(wx, wy))
    local target = game.actorManager:getKillableActorAtWorldXY(wx, wy)
    local wd = game:getObjectDataWithObjectType("large_explosion")
    game.actorManager.actionClass.weaponDamage(nil, nil, target, wd, 0)
  end
  CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.rangedDamage(act, actor, target, weapon_data)
  if weapon_data == nil then
    weapon_data = tools.deepcopy(actor:getRangedWeaponData())
  end
  local time_blocked, time = CActions.weaponDamage(act, actor, target, weapon_data, act.angle)
  if actor and actor.isPlayer and target and target.health <= 0 and weapon_data and weapon_data.category == "ranged" then
    CActions.game:processAchievement("ranged", 1)
  end
  return time_blocked, time, 0
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.move(act, actor, target)
  local move_cost = math.ceil(actor:getCurrentMoveTimeCostAtPosition(act.nextPosXY))

  if actor.isPlayer then
    CActions.game.timeSinceLastMove = 0
--    if CActions.game.currentWorldName == gOverworldName then
      local dx = act.nextPosXY.x - actor.position.x
      local dy = act.nextPosXY.y - actor.position.y
      local dir = tools.getNESWDirFromXY(dx, dy)
      if dir and dir > 0 and dir < 5 then
        CActions.game:getPlayerStats().lastMoveDirection = dir
        CActions.game:logTileRootsTroddenOn(CActions.game.map:getRootAtWorldXYZeroIndexed(act.nextPosXY.x, act.nextPosXY.y))
        CActions.game:logDirectionsMoved(dir)
      end
--    end
    return 0, move_cost, 0
  end

  local cool_cost = 0
  if actor.actorManager.game:isWorldOutside() then
    cool_cost = cool_cost * G_Globals.overworldTickMultiplier -- Because 'cooldowns' cool down several times faster when outside, we have to multiply the overworld tick count for this case
  end

  -- If creatures get to have more moves than the player the game slows down!
--  print("ID: " .. actor.ID .. " move cost = " .. move_cost)
  return act.timeBlocked, move_cost, cool_cost
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.open(act, actor, target)
  -- Note that a door may appear to open INSTANTLY it is unlocked if the creature beyond it opens it immediately after you unlock it
  CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.close(act, actor, target)
  -- Note that a door may appear to open INSTANTLY it is unlocked if the creature beyond it opens it immediately after you unlock it
  CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wait(act, actor, target)
  local wait_time = 8

  -- ALWAYS Add commotions on wait, otherwise we just see the last action's radius which never shrinks!
  if actor and actor.isPlayer then
    CActions.game.tileScreenManager:setCommotionRadius(0)
--    CActions.game:addCommotionXYSize(actor.position.x, actor.position.y, 0, actor.ID, actor.actorData.moveSoundText, 12)
  end

  if not actor.isPlayer and CActions.game:isWorldOutside() and actor.isSailing and actor:isSurroundedByTile("sea") then
    actor:moveOrMelee(actor:getSailVectorBasedOnFacingAndWindDirection())
    CActions.endAction(act, actor)
  end

  return 0, wait_time, 0
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.swap(act, actor, target)
  return 0, actor:getCurrentMoveTimeCostAtPosition(act.nextPosXY), 0
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.bump(act, actor, target)
  -- CAUSES THE NEXT DRAW OFFSET TO BREAK
  if actor.isPlayer and not actor.isSailing then
    CActions.game.timeSinceLastMove = 0
    G_playSound("footstep", 1, G_Globals.footstepVolume)
  end

--  if not CActions.game:isWorldOutside() then
    local move_cost = actor:getCurrentMoveTimeCostAtPosition(act.nextPosXY)
    local x = (act.nextPosXY.x - actor.position.x) * 0.2
    local y = (act.nextPosXY.y - actor.position.y) * 0.2
    actor:setDrawOffsetXY(x,y)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.noisyBump(act, actor, target)
  -- CAUSES THE NEXT DRAW OFFSET TO BREAK
  if actor.isPlayer and not actor.isSailing then
    G_playSound("footstep", 1, G_Globals.footstepVolume)
  end

  local x = (act.nextPosXY.x - actor.position.x) * 0.2
  local y = (act.nextPosXY.y - actor.position.y) * 0.2
  actor:setDrawOffsetXY(x,y)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.voidBump(act, actor, target)
  -- CAUSES THE NEXT DRAW OFFSET TO BREAK
  if actor.isPlayer and not actor.isSailing then
    G_playSound("footstep", 1, G_Globals.footstepVolume)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.doorBash(act, actor, target)
  local cell = CActions.game.map:getCellXYZeroIndexed(act.nextPosXY.x, act.nextPosXY.y)
  if cell.doorAndGateOpenTime == 0 then

    local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)

    if tools.random(G_Globals.maxMight) < actor.actorData.might then
      actor:sayWithoutQuotes("SMASH!")

      local replacement = "doorBroken"
      local root = CCellData.cellTypeArray[cell.typeIndex].root

      if root == "gateLocked" or root == "gateClosed" then
        replacement = "gateBroken"
      end

      CActions.game.particleManager:addParticleEffect("wood_chips", CVector(act.nextPosXY.x, act.nextPosXY.y))
      CActions.game.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(act.nextPosXY.x, act.nextPosXY.y, replacement)
      cell.doorAndGateOpenTime = G_Globals.doorOrGateOpenTicks
      actor.actorManager.game:addCommotionXYSize(actor.position.x, actor.position.y, 12, actor.ID)
      G_playSFXRSound("door_smash", volume)
      return CActions.endAction(act, actor)
    end

    actor.actorManager.game:addCommotionXYSize(actor.position.x, actor.position.y, 6, actor.ID)
    actor:sayWithoutQuotes("BASH!")
    G_playSFXRSound("door_bash", volume)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
-- Helper function for moving stuff by pushing
function CActions.pushActorIntoBlankSpaceAndReturnIfBlocked(target, direction, distance, stop_at_edge)
  local world_data = CActions.game.currentWorldData
  local hit_something = false
 -- local traps_triggered = {}
  for _ = 1, distance do
    local direction_xy = tools.aroundNESW[direction]
    local x2 = target.position.x + direction_xy[1]
    local y2 = target.position.y + direction_xy[2]
    CActions.game:breakCellAtWorldXY(x2, y2)

    if stop_at_edge then
      if (x2 < world_data.minX-1 or x2 > world_data.maxX+1 or y2 < world_data.minY-1 or y2 > world_data.maxY+1) then
        break
      end
    end

    if target:canBePushedByXY(direction_xy[1], direction_xy[2]) then
      target:teleportTo(x2, y2, true)
    else
      local cell_data = CActions.game.map:getCellDataAtWorldXYZeroIndexed(x2, y2)
      if not cell_data.isFlyable then
        hit_something = true
      end
      break
    end

    local trap = CActions.game.activeTrapXYDictionary[target.position.x .. ":" .. target.position.y]
    if trap then
      local cannot_avoid = true
      CActions.game:fnTrap(trap.data, target, trap, cannot_avoid)
    end

    if CActions.game.map:getRootAtWorldXYZeroIndexed(x2, y2) == "void" then
      break
    end
  end

  target:moveInJump()

  return hit_something
end

------------------------------------------------------------
-- Fire a missile with a specific effect
function CActions.wandMissileEffect(act, actor, extra_data, weapon) -- <- the 'weapon' here is the wand being used, not the bolt being fired
  local ang = actor.targetedOffset:angle()

  local _ = CActions.useParticleAsRangedWeapon(act, actor, nil, weapon.useVar1, weapon, ang, weapon.useFX2)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("wand_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
-- Apply the wand's effect directly to a character at this position
function CActions.wandDirectEffect(act, actor, extra_data, weapon) -- <- the 'weapon' here is the wand being used, not the bolt being fired
  local pos_x = actor.position.x + actor.targetedOffset.x
  local pos_y = actor.position.y + actor.targetedOffset.y
  local target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
  local ang = actor.targetedOffset:angle()

  CActions.rangedDamage(act, actor, target, weapon) -- <-- THIS PRETENDS YOU ARE USING YOUR RANGED WEAPON!
  if weapon.useVar1 then
    CActions.game.particleManager:addParticleEffect(weapon.useVar1, CVector(pos_x, pos_y), 0, nil)
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("wand_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandPush(act, actor, target)
  if target == nil or (type(target) == "table" and #target == 0) then
    CActions.drawParticleTrail(actor.position + actor.targetDirection * 0.5, actor.position + actor.targetDirection * 2, "line")
    return CActions.endAction(act, actor)
  end
  if target[1] then target = target[1] end
  if target.actorType == nil then return CActions.endAction(act, actor) end

  if actor and target.actorType == "sleathen" then
    if actor.isPlayer then
      actor.actorManager.game:addText("Enemy too large!")
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
      G_playSFXRSound("error")
    end

    return 0,0,0,1
  end

  local ang, direction = CActions.getAngleAndDirectionBetweenActorAndTarget(actor, target)

  local distance = 4
  local str_diff = 20
  local slam_damage_per_strength_diff = G_Globals.slamDamagePerStrengthDifference

  -- Nudge the attacker forward so he looks like he's making contact
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(target)
  local stop_at_edge = true
  if CActions.pushActorIntoBlankSpaceAndReturnIfBlocked(target, direction, distance, stop_at_edge) then
    local damage = 0
    G_PreRandomFunctionName = "wandPush: damage alteration1"
    damage = damage + (tools.random(str_diff * slam_damage_per_strength_diff)-1)
    G_PreRandomFunctionName = "wandPush: damage alteration2"
    damage = damage + (tools.random(str_diff * slam_damage_per_strength_diff)-1)
    damage = math.ceil(damage / 2)
    damage = math.ceil(damage / 2) / distance
    damage = damage / 4

--    if actor.isRotting or (actor.actorData.isMachine and actor.isWet) then
--      damage = damage * G_Globals.statusRotAttackFraction
--    end

    damage = math.ceil(damage)

    target:setHasBeenAttackedBy(actor)
    local do_not_regain_energy = true

    CActions.generalDamage(actor, target, damage,  0, 0, 0, 0, 0, 0, 0, 0, 0, ang, "Force", do_not_regain_energy)
    G_playSFXRSound("slam", volume)
    G_playSFXRSound("barge", volume)
  else
    G_playSFXRSound("barge", volume)
  end

  CActions.drawParticleTrail(actor.position + actor.targetDirection * 0.5, target.position - actor.targetDirection * 0.5, "line")

  target:setRecoilTime(12)
  target:reduceAvailableTime(G_Globals.pushedInCombatDelayTime)

  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end
-----------------------------------------
-- Performed EVERY TICK
function CActions.pushCardinals(act, actor, target)
  local found_creature = false
  local is_sabotaged = actor and (actor.sabotageTime ~= nil and actor.sabotageTime > 0)

  if is_sabotaged then
    return 0,0,0,1
  end

  for _, dir_xy in ipairs(tools.aroundNESW) do
    local x2 = dir_xy[1] + actor.position.x
    local y2 = dir_xy[2] + actor.position.y
    local creature = CActions.game.actorManager:getKillableActorAtWorldXY(x2, y2)

    local target_direction = CVector(dir_xy[1], dir_xy[2])
    if creature and creature.moveFraction > 0.8 and actor.moveFraction > 0.8 and (is_sabotaged or creature.faction ~= actor.faction) then
      target = creature
      found_creature = true
      local ang, direction = CActions.getAngleAndDirectionBetweenActorAndTarget(actor, target)

      local distance = 1

      -- Nudge the attacker forward so he looks like he's making contact
      local volume = CActions.actorManager:getVolumeOfSoundFromActor(target)
      local damage = 50

--      if actor.isRotting or (actor.actorData.isMachine and actor.isWet) then
--        damage = damage * G_Globals.statusRotAttackFraction
--      end

      damage = math.ceil(damage)

      target:setHasBeenAttackedBy(actor)

      local stop_at_edge = true
      if CActions.pushActorIntoBlankSpaceAndReturnIfBlocked(target, direction, distance, stop_at_edge) then
        CActions.drawParticleTrail(actor.position + target_direction * 0.5, actor.position - target_direction * 0.5, "line")
      end

      local do_not_regain_energy = true
      CActions.generalDamage(actor, target, damage,  0, 0, 0, 0, 0, 0, 0, 0, 0, ang, "Force", do_not_regain_energy)
      G_playSFXRSound("slam", volume)
      G_playSFXRSound("barge", volume)

      target:setRecoilTime(12)
      target:reduceAvailableTime(G_Globals.pushedInCombatDelayTime)
      G_startScreenShakeTimeAndPower(0.5, 20 * volume)
    end
  end

  if found_creature then
    return act.timeBlocked, act.timeCost, act.cooldown
  else
    return 0,0,0,1
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.slimeTeleport(act, actor, target)
  local cells = nil

  if tools.random() > 0.6 then
    cells = actor:getTeleportableNavigableCellsAtRange(target, 1)
  end

  local min_teleport_distance = 2
  local did_teleport = false
  if cells and #cells > 0 then
    local cell = tools.getRandomArrayEntryUsingToolRandom(cells)
    if cell then
      if math.abs(cell.x - actor.position.x) + math.abs(cell.y - actor.position.y) >= min_teleport_distance then
        CActions.drawParticleTrail(actor.position, CVector(cell.x, cell.y), "line")
        actor:teleportTo(cell.x, cell.y)
        did_teleport = true
      end
    end
  end

  if not did_teleport then
    return 0,0,0,1
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(target)
  G_playSFXRSound("teleport", volume)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.teleportToEnemy(act, actor, target)
--  print("Teleporting")
  if actor.target == nil then return 0,0,0,1 end
  if actor.targetDistance <= 2 then return 0,0,0,1 end

  local cells = actor:getNavigableCellsNESWAround(target, 1)

  if cells and #cells > 0 then
    local cell = tools.getRandomArrayEntryUsingToolRandom(cells)
    if cell then
      if cell.x == actor.position.x and cell.y == actor.position.y then -- Don't jump to where I already am
        return 0,0,0,1
      end

      if CActions.actorManager:getCreatureOrBlockPositionAtWorldXY(cell.x, cell.y) then -- Don't jump to where I am blocked by something else
        return 0,0,0,1
      end

      CActions.drawParticleTrail(actor.position, CVector(cell.x, cell.y), "line")
      actor:teleportTo(cell.x, cell.y)
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(target)
  G_playSFXRSound("teleport", volume)
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.localTeleport(act, actor, target)
  local cells = nil

  local range = 1
  G_PreRandomFunctionName = "localTeleport: choose am escape distance"
  if tools.random() > 0.6 then range = 4 end
  cells = actor:getTeleportableNavigableCellsAtRange(target, range)

  if cells and #cells > 0 then
    G_PreRandomFunctionName = "localTeleport: get a random cell"
    local cell = tools.getRandomArrayEntryUsingToolRandom(cells)
    if cell then
--      print("Teleporting to: " .. cell.x .. ", " .. cell.y)
      CActions.drawParticleTrail(actor.position, CVector(cell.x, cell.y), "line")
      actor:teleportTo(cell.x, cell.y)
    end
  end
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("teleport", volume)
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandTeleport(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  target = CActions.getSingleTargetFromPotentialTargetOrList(target)

  if target and ((target.bossFightData and target.isBoss) or target.actorData.isBoss) then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("teleport_fail") end
    return 0,0,0,1
  end

  if not CActions.game.currentWorldData.dungeonType then
    CActions.addComplexReactionsToAction(actor, target, G_Globals.teleportFine, act.isViolent, "Teleporting villagers is a crime!")
  end

  -- Nudge the attacker forward so he looks like he's making contact
  assert(target, "Need target")
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(target)

  local teleports = CActions.game.triggerData:getAllTriggersOnLevelWithActionName(CActions.game.currentWorldName, "teleportPosition")
  G_PreRandomFunctionName = "wandTeleport: Choose teleport"
  local t = tools.getRandomArrayEntryUsingToolRandom(teleports)

  if t == nil then
    local IS_CIRCULAR_AREA = true
    local DIST = 8
    local list = CActions.game:getValidListOfSpawnLocationsForWalkingCreaturesNearXYWithinRange(actor.position.x, actor.position.y, DIST, IS_CIRCULAR_AREA)
    if list and #list > 0 then
      table.sort(list, function(a, b) return math.abs(a.x - actor.position.x) + math.abs(a.y - actor.position.y) > math.abs(b.x - actor.position.x) + math.abs(b.y - actor.position.y) end)

      -- Get one of the top couple of results for a bit of randomness later on
      local list2 = {}
      local LIST_DIVISOR = 12 -- Get 1/12 of the list
      for i = 1, math.ceil(#list / LIST_DIVISOR) do
        list2[#list2 + 1] = list[i]
      end

      -- Get one of those furthest results
      local space = tools.getRandomArrayEntryUsingToolRandom(list2)
      t = {x = space.x, y = space.y}
    else
      CActions.game:addRisingTextToActorWithID(target.ID, "Nowhere to go!", colourList[WHITE])
      if actor and actor.isPlayer then G_playSFXRSound("teleport_fail") end
      return 0,0,0,1
    end
  end

  if t and t.x and t.y then
    local x, y = CActions.game.actorManager:findNearbyWorldXYForCreatureWithName(actor.actorType, t.x, t.y)
    if x ~= nil then
      G_playSFXRSound("teleport", volume)
      CActions.drawParticleTrail(CActions.game.actorManager.player.position, CVector(x, y), "line")
      target:teleportTo(x,y)
      target:forceAwake()
    end
  end

  target:setHasBeenAttackedBy(actor)
  target:reduceAvailableTime(G_Globals.pushedInCombatDelayTime)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.wandPuppet(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  if target == nil then return end
  if target[1] then target = target[1] end
  if target.actorType == nil then return end

  if target and target.bossFightData then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return
  end

  target.charmedByID = actor.ID

  local fin1, fin2 = CActions.getFinesses(actor, target)
  local fin_diff_frac = math.clamp(fin1 - fin2, 0, G_Globals.maxPuppetFinesseDifference) / G_Globals.maxPuppetFinesseDifference

  target.puppetTime = 100 + math.floor(fin_diff_frac + 100)
  target:forceAwake()

  CActions.game.particleManager:addParticleEffect("puppet", target.position, 0, target)

  G_playSFXRSound("puppet", CActions.actorManager:getVolumeOfSoundFromActor(actor))

  CActions.addComplexReactionsToAction(actor, target, G_Globals.puppetFine, act.isViolent, "Using villagers as puppets is a crime!")
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.wandNegate(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  target = CActions.getSingleTargetFromPotentialTargetOrList(target)

  if target and target.bossFightData and target.bossFightData then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return
  end

  target.energy = 0
  target.negateTime = G_Globals.maxNegateTime

  assert(target, "Need target")
  target:forceAwake()
  CActions.game.tileScreenManager:killLinksWithActor(actor)

  CActions.game.particleManager:addParticleEffect("puppet", target.position, 0, target)
  G_playSFXRSound("puppet", CActions.actorManager:getVolumeOfSoundFromActor(actor))

  CActions.addComplexReactionsToAction(actor, target, G_Globals.negateFine, act.isViolent, "Negating villagers is a crime!")
  return CActions.endAction(act, actor)
end
----------------------------------------------------------------------------------------
function CActions.wandHeal(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  target = CActions.getSingleTargetFromPotentialTargetOrList(target)
  assert(target, "Need target")

  target:alterHealthAndDieIfAppropriate(math.floor(target.maxHealth * 0.75))

  target:forceAwake()

  actor.actorManager.game.particleManager:addParticleEffect("healing", target.position, 0, target)
  G_playSFXRSound("healing", CActions.actorManager:getVolumeOfSoundFromActor(actor))

  return CActions.endAction(act, actor)
end


------------------------------
function CActions.deafen(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  target = CActions.getSingleTargetFromPotentialTargetOrList(target)

  if target and target.bossFightData and target.bossFightData then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return
  end

  assert(target, "Need target")
  target.energy = 0
  target:alterStatusEffectFractionAndReturnIfAffected("deaf", 1)

  target:forceAwake()

  CActions.game.particleManager:addParticleEffect("puppet", target.position, 0, target)
  G_playSFXRSound("puppet", CActions.actorManager:getVolumeOfSoundFromActor(actor))

  CActions.addComplexReactionsToAction(actor, target, G_Globals.negateFine, act.isViolent, "Deafening villagers is a crime!")
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.negate(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  target = CActions.getSingleTargetFromPotentialTargetOrList(target)

  if target and target.bossFightData and target.bossFightData then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return
  end

  assert(target, "Need target")
  target.energy = 0
  target:alterStatusEffectFractionAndReturnIfAffected("negation", 1)

  target:forceAwake()
  CActions.game.tileScreenManager:killLinksWithActor(actor)

  CActions.game.particleManager:addParticleEffect("puppet", target.position, 0, target)
  G_playSFXRSound("puppet", CActions.actorManager:getVolumeOfSoundFromActor(actor))

  CActions.addComplexReactionsToAction(actor, target, G_Globals.negateFine, act.isViolent, "Negating villagers is a crime!")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandSwap(act, actor, target)
  if target == nil or not target.actorType then
    target = CActions.game.actorManager:getKillableActorAtWorldXY(act.position.x, act.position.y)
    if not target then
      G_playSFXRSound("error")
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nothing there!!", colourList[WHITE])
      CActions.game.particleManager:addParticleEffect("smoke", act.position, 0, nil)
      return
    end
  end

  target = CActions.getSingleTargetFromPotentialTargetOrList(target)

  if target and (target.magicShieldType or target.cannotBeWalkedOver) then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return
  end

  local ang, direction = CActions.getAngleAndDirectionBetweenActorAndTarget(actor, target)

  local distance = 2
  local str_diff = 20
  local slam_damage_per_strength_diff = G_Globals.slamDamagePerStrengthDifference

  -- Nudge the attacker forward so he looks like he's making contact
  local rad = math.rad(ang-90)

  assert(target, "Need target")
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(target)

  actor:swap(target)
  CActions.drawParticleTrail(actor.position, target.position, "line")
  CActions.drawParticleTrail(target.position, actor.position, "line")
  target:forceAwake()

  G_playSFXRSound("teleport", volume)

  target:setRecoilTime(12)
  target:reduceAvailableTime(G_Globals.pushedInCombatDelayTime)

  if not CActions.game.currentWorldData.dungeonType then
    CActions.addComplexReactionsToAction(actor, target, G_Globals.swapFine, act.isViolent, "Swapping villagers is a crime!")
  end
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandUnlock(act, actor, _, weapon_data)
  local volume = CActions.game:getVolumeOfSoundFromVector(act.position)

  local x = act.position.x
  local y = act.position.y

  local r, str1, str2 = CActions.game:pickLockAtWorldXY(actor, x, y, weapon_data)

  if r == nil then
    actor:addText("Illegal target for this Orb!")
    CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, "No lock", colourList[WHITE])
    G_playSFXRSound("error", volume)
    return 0,0,0,1
  end

  actor:addText(str1)
  CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, str2, colourList[WHITE])

  if not r then
    G_playSFXRSound("error", volume)

    return 0,0,0,1
  else
    G_playSFXRSound("unlock")
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandCleanseMonolith(act, actor, target)
  local volume = CActions.game:getVolumeOfSoundFromVector(act.position)

  local x = act.position.x
  local y = act.position.y
  local map = CActions.game.map
  local dmx, dmy =  map:convertWorldXYToMapXYZeroIndexed(x, y)
  if map:getRootAtMapXYZeroIndexed(dmx, dmy) == "monolithShielded" then
    map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, "monolith1") -- Unlock the door
    CActions.game:seeLocation("henge9")
    G_playSFXRSound("door_smash", volume)
  else
    G_playSFXRSound("teleport_fail", volume)
  end

  CActions.game.particleManager:addParticleEffect("sigil_smoke", CVector(x, y), 0, nil)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandWeb(act, actor, extra_data, weapon)
  local distance = (act.position - actor.position):magnitude()
  local ang_var = 0--actor.targetedOffset:angle()
 -- local ang_var = actor:getRangedAngleVariance()

--                                                          act, actor, target,          ang_override, ang_var,   weapon_data,          damageType, particle,         sound,  distance_thrown, actionOnDeath, particleOnDeath)
  local time, cooldown = CActions.performGenericRangedShot(act, actor, extra_data[1],   nil,         ang_var, nil,                "none",     "wand_web",     "fire", distance,       "crossEffect")
  return 0, time
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.web(act, actor, target, weapon)
  local distance = (target.position - actor.position):magnitude()
  local ang_var = actor:getRangedAngleVariance()
--                                  act, actor, target,       ang_override, ang_var,   weapon_data,         damageType, particle,       sound,  distance_thrown, actionOnDeath, particleOnDeath)
  CActions.performGenericRangedShot(act, actor, target,      nil,          ang_var,   nil,                "none",     "wand_web",     "fire", distance,       "crossEffect")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.playerCannon(act, actor, extra_data, weapon)
  local distance = act.distance
  local ang_var = 0 --  actor:getRangedAngleVariance()
  local wd = CActions.game:getObjectDataWithObjectType("cannonball")
  local particle_name = "cannonball"
  -- Upgrade the cannon if we have an appropriate item
  if actor:findInventoryObjectWithName("cannon2") then
    wd = CActions.game:getObjectDataWithObjectType("cannon2")
    particle_name = "cannonball2"
  end

  -- If sailing in the deep sea, force a movement
  if CActions.game:isWorldOutside() and actor.isSailing and actor:isSurroundedByTile("sea") then
    actor:moveOrMelee(actor:getSailVectorBasedOnFacingAndWindDirection())
  else
    CActions.actorManager:performActionWithActor("wait", actor, nil, 0,0) -- Waste some time if you're not being blown by the wind out at sea
  end

  local ang = tools.getAngleFromXY(actor.targetDirection.x, actor.targetDirection.y)
  --                                act, actor, target,       ang_override, ang_var,   weapon_data,         damageType,         particle,       sound,  distance_thrown, actionOnDeath, particleOnDeath)
  CActions.performGenericRangedShot(act, actor, nil,      ang,              ang_var,   wd,                  "rangedDamage",     particle_name,  "fire", distance,        nil)
  return 0,0,0
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.cannon(act, actor, target, weapon)
  if not CActions.game:isWorldOutside() then return 0,0,0,1 end
  if actor.targetDistance < 3 then return 0,0,0,1 end

  local distance = act.distance
  local ang_var = 0 -- actor:getRangedAngleVariance()
  local wd = CActions.game:getObjectDataWithObjectType("cannonball")

  local ang = tools.getAngleFromXY(actor.targetDirection.x, actor.targetDirection.y)

  if not actor.isPlayer and actor.isSailing and actor:isSurroundedByTile("sea") then
    actor:moveOrMelee(actor:getSailVectorBasedOnFacingAndWindDirection())
  end
  --                                act, actor, target,   ang_override,     ang_var,   weapon_data,        damageType,          particle,         sound,  distance_thrown, actionOnDeath, particleOnDeath)
  CActions.performGenericRangedShot(act, actor, nil,      ang,              ang_var,   wd,                "rangedDamage",     "cannonball",     "fire", distance,      nil)
  return 0,0,0
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.pickLock(act, actor, _, weapon_data)
  local volume = CActions.game:getVolumeOfSoundFromVector(act.position)

  local x = actor.position.x + actor.targetDirection.x
  local y = actor.position.y + actor.targetDirection.y

  -- Always use one up

  local r, str1, str2 = CActions.game:pickLockAtWorldXY(actor, x, y, weapon_data)

  if r == nil then
    actor:addText("Illegal location for lockpicking")
    CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, "No lock", colourList[WHITE])
    G_playSFXRSound("error", volume)
    return 0,0,0,1
  else
    local item = actor:findInventoryObjectWithName(weapon_data.objectType)
    CActions.game:getInventoryPanel():reduceInventoryItemWithID(item.ID)
  end

  actor:addText(str1)
  CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, str2, colourList[WHITE])

  if not r then
    G_playSFXRSound("error", volume)

    return 0,0,0,1
  else
    G_playSFXRSound("unlock")
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
local weightedFishingRewards = {
  nothing = 600,
  fish = 200,
  hat_cap = 100,
  lockpick = 50,
  thrash_eel = 10,
  black_slime = 10,
  worm_pod = 10,
  eibon = 1,
}

local isMonster = {
  black_slime = true,
  worm_pod = true,
  thrash_eel = true,
  eibon = true,
}

function CActions.catchFish(act, actor, _, weapon_data)
  local player_stats = CActions.game:getPlayerStats()
  local caught = false

  local x = actor.position.x + actor.targetDirection.x
  local y = actor.position.y + actor.targetDirection.y

  if CActions.actorManager:getCreatureAtMapXY(x, y) then
    CActions.game:addText("Fish is underneath a creature!")
    G_playSFXRSound("error", 1)
    return CActions.endAction(act, actor)
  end

  if player_stats.isFishPresent and player_stats.fishPositionX == x and player_stats.fishPositionY == y then
    local object = tools.weightedChoice(weightedFishingRewards)
    if object == "nothing" then
      CActions.game:addText(tools.getRandomArrayEntry(
      {"{col1}魚兒溜走了！",
      "{col1}到嘴的魚就這麼跑了！",
      "{col1}那條滑溜溜的魚逃走了！",
      "{col1}你的釣線斷了，魚兒游走了！",
      "{col1}你等得不耐煩，魚兒趁機逃走了。",
      "{col1}你睡著了，結果魚跑了。",
      "{col1}魚兒探出頭來，翻了個白眼便游走了。",
      "{col1}想得美。今天沒魚給你釣啦。",
      "{col1}喔……原來只是水草啊。"
      }))
      CActions.game:clearFish()
      G_playSFXRSound("potion_failure", 1)
      return CActions.endAction(act, actor)
    end

    if isMonster[object] then
      local data = CActions.actorManager.actorData[object]
      assert(data, "No such creature type as: " .. object)
      CActions.actorManager:addActor(object, x, y)
      CActions.game:addText("You dragged a {col1}" .. data.displayName .. "{white} from the depths!")
      G_playSFXRSound("surprise")
    else
      actor:addObjectToInventory(object)
      local name = CActions.game:getModifiedObjectNameFromObjectType(object)
      CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, "You caught a " .. name .. "!" , colourList[WHITE])
      CActions.game:addText("You caught a {col1}" .. name .. "!")
      G_playSFXRSound("potion_success")
      CActions.game:recordFishFound()
    end
    caught = true
    CActions.game:clearFish()
  end

  if not caught then
    CActions.game:addText("You don't catch anything")
    G_playSFXRSound("error", 1)
  end
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.wandUntrap(act, actor, target)
  local volume = CActions.game:getVolumeOfSoundFromVector(act.position)

  local x             = act.position.x
  local y             = act.position.y
  local map           = CActions.game.map
  local trigger_data  = CActions.game.triggerData
  local dmx, dmy      =  map:convertWorldXYToMapXYZeroIndexed(x, y)
  local trap          = trigger_data:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(CActions.game.currentWorldName, x, y, "fnTrap")

  if trap then
    map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, "deadEmbers")
    trigger_data:deleteTriggerOnLevelWithID(CActions.game.currentWorldName, trap.ID)
    CActions.game.activeTrapXYDictionary[dmx .. ":" .. dmy] = nil
    CActions.game.particleManager:addParticleEffect("puppet", act.position, 0, nil)
    G_playSFXRSound("door", volume)
  elseif map:isWorldPositionXYSpikes(dmx, dmy) then
    CActions.game.particleManager:addParticleEffect("puppet", act.position, 0, nil)
    map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(dmx, dmy, "deadEmbers")
    map:checkAndRemoveInvalidatedSpikes()
    G_playSFXRSound("door", volume)
  else
    actor:addText("Illegal target for this Orb!")
    CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, "No trap", colourList[WHITE])
    G_playSFXRSound("error", volume)
    return 0,0,0,1
  end
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getAngleAndDirectionBetweenActorAndTarget(actor, target)
  local ang = actor.position:angleTo(target.position)
  local direction = 1 + math.floor(ang / 90)
  return ang, direction
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.findNumberOfAdjacentMovableActorsInArray(array)
  local dist = 0

  if array[1].cannotBeWalkedOver then return 0 end

  for i, v in ipairs(array) do
    if i > 1 then
      local pos = array[i-1].position
      if v.cannotBeWalkedOver or math.abs(pos.x - v.position.x) > 1 or math.abs(pos.y - v.position.y) > 1 then
        return i-1
      end
    end
  end
  return #array
end

----------------------------------------------------------------------------------------------------------------------------
-- Main skills
----------------------------------------------------------------------------------------------------------------------------
function CActions.telescope(act, actor)
  -- If you're mad and try using the telescope, do something else instead
  if actor.isMad then
    local mad_telescope_strings = {
      "I'm not looking into that!",
      "I can see my eyes!",
      "It doesn't honk when I blow!",
      "Everything looks tiny!",
      "Ow. I hurt myself!",
      "A skellytope!",
      "It's such a funny shape!",
      "The metal tastes bad!",
      "I can see my house from here!",
      "Noooope!",
      "There are spiders in that thing!",
      "Honk honk!",
    }

    CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, tools.getRandomArrayEntry(mad_telescope_strings), colourList[WHITE])
    G_playSFXRSound("error")
    return CActions.endAction(act, actor)
  end

  -----
  G_playSound("sonar")
  CActions.game:revealTallThingsOnMap(actor.position, act.radius)

  local enemy, dist = CActions.actorManager:getNearestLocalEnemyAndDistance(actor)
  if enemy and dist <= act.radius then
    if enemy:getIsVisibleToPlayer() then
      CActions.game:addText("There are enemies within sight!")
    else
      local ang = actor:getAngleToOther(enemy)
      if ang < 0 then ang = ang + 360 end
      ang = ang + ((360 / 8) / 2)
      if ang >= 360 then ang = ang - 360 end
      local direction_str = tools.angText8[math.floor(ang/45) + 1]
      local modifier = ""

      if dist > 8 then
        modifier = "far "
      end

      if enemy.isShip then
        CActions.game:addText("You see sails to the {col1}" .. modifier.. direction_str.. "{white}.")
      else
        CActions.game:addText("You see movement to the {col1}" .. modifier .. direction_str.. "{white}.")
      end
    end
  else
    CActions.game:addText("The seas are clear.")
  end


  return CActions.endAction(act, actor)
end
----------------------------------------------------------------------------------------------------------------------------

function CActions.switch(act, actor, target_array)
  local closed_doors_block = true
  if not actor:canTraverseWorldXY(actor.position.x + actor.targetDirection.x, actor.position.y + actor.targetDirection.y, closed_doors_block) then
    if actor.isPlayer and not actor.isSailing then
      G_playSound("footstep", 1, G_Globals.footstepVolume)
      CActions.game:increasePlayerFunStat("stepsTaken", 1)
    end

    actor:setDrawOffsetXY(actor.targetDirection.x * 0.2,actor.targetDirection.y * 0.2)

    return CActions.endAction(act, actor)
  end

  if target_array == nil or #target_array == 0 or target_array[1] == actor then
    if actor.isPlayer then
      if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target to swap with!", colourList[WHITE]) end
      G_playSFXRSound("error")
    end
    return act.timeBlocked, 0, 0, true -- Ignore the move
  end

  -- Get the first target, and use it calculate the direction
  local target = target_array[1]
  if target.cannotBeWalkedOver then
    actor:setDrawOffsetXY(actor.targetDirection.x * 0.2,actor.targetDirection.y * 0.2)
    if actor.isPlayer then CActions.game:addText("Cannot swap position with this."); G_playSFXRSound("error") end
    return CActions.endAction(act, actor)
  end

  local ang = actor.position:angleTo(target.position)

  local rad = math.rad(ang-90)
  local vx, vy = lume.vector(rad, MOVE_INTO_ATTACK_AMOUNT) -- returns a pair of values for x and y
  actor:setDrawOffsetXY(vx, vy)
  actor:swap(target)
  G_playSFXRSound("switch")

  actor:setFacingFromAngle(ang)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.shotCardinalOrDiagonal(act, actor, target_array, shot_type, dir_type)
  dir_type = dir_type or "cardinal"

  local ang = 0
  if dir_type == "alternating" and ((actor.numberOfNonWaitActionsPerformed % 2) ~= 0) then
    ang = 45
  elseif dir_type == "cardinal" then
    ang = 45
  end

  if dir_type == "alternating" and actor.actorData.directions == 1 then
    actor.angle = ang
  end

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_4", CActions.game:getObjectDataWithObjectType(shot_type), 45-ang)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.fireShotCardinal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "fire_shot", "cardinal")
end

------------------------------
function CActions.fireShotDiagonal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "fire_shot", "diagonal")
end

------------------------------
function CActions.fireShotAlternating(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "fire_shot", "alternating")
end

------------------------------
function CActions.rotShotCardinal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "rot_shot", "cardinal")
end

------------------------------
function CActions.rotShotDiagonal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "rot_shot", "diagonal")
end

------------------------------
function CActions.rotShotAlternating(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "rot_shot", "alternating")
end

------------------------------
function CActions.bleedShotCardinal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "bleed_shot", "cardinal")
end
------------------------------
function CActions.bleedShotDiagonal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "bleed_shot", "diagonal")
end
------------------------------
function CActions.bleedShotAlternating(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "bleed_shot", "alternating")
end

------------------------------
function CActions.poisonShotCardinal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "poison_shot", "cardinal")
end
------------------------------
function CActions.poisonShotDiagonal(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "poison_shot", "diagonal")
end
------------------------------
function CActions.poisonShotAlternating(act, actor, target_array)
  return CActions.shotCardinalOrDiagonal(act, actor, target_array, "poison_shot", "alternating")
end


------------------------------
function CActions.turretPulse(act, actor)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "weapon_pulse", CActions.game:getObjectDataWithObjectType("turret_pulse"), actor.angle)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game:addAccumulatedSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end
-------------------------------
function CActions.tankTurretPulse(act, actor)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "weapon_pulse", CActions.game:getObjectDataWithObjectType("turret_pulse"), actor.angle)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game:addAccumulatedSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.turretPulse4(act, actor)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "weapon_pulse_4", CActions.game:getObjectDataWithObjectType("turret_pulse"), actor.angle)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game:addAccumulatedSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.turretPulse4Diagonal(act, actor)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "weapon_pulse_4", CActions.game:getObjectDataWithObjectType("turret_pulse"), actor.angle)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game:addAccumulatedSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.turretPulse8(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "weapon_pulse_8", CActions.game:getObjectDataWithObjectType("turret_pulse"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game:addAccumulatedSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.turretPulseAlternating(act, actor)
  local ang = 0
  if actor.numberOfNonWaitActionsPerformed % 2 ~= 0 then
    ang = 45
  else
    ang = 0
  end

  if actor.actorData.directions == 1 then
    actor.angle = ang
  end

  CActions.useParticleAsRangedWeapon(act, actor, nil, "weapon_pulse_4", CActions.game:getObjectDataWithObjectType("turret_pulse"), 45-ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game:addAccumulatedSound("turret_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.moonPulse8(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_8", CActions.game:getObjectDataWithObjectType("moonlight_pulse"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.moonPulse16(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_16", CActions.game:getObjectDataWithObjectType("moonlight_pulse"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.flamePulse16(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "flame_pulse_16", CActions.game:getObjectDataWithObjectType("flame_pulse"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end


------------------------------
function CActions.thornPulse8(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_8", CActions.game:getObjectDataWithObjectType("thorn_shot"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.sporePulse8(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_8", CActions.game:getObjectDataWithObjectType("spore_shot"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.rotThornPulse8(act, actor)
  actor.numberOfNonWaitActionsPerformed = actor.numberOfNonWaitActionsPerformed + 1

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_8", CActions.game:getObjectDataWithObjectType("thorn_shot_rot"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.moonPulseAlternating(act, actor)
  local ang = 0
  if actor.numberOfNonWaitActionsPerformed % 2 ~= 0 then
    ang = 45
  end

  if actor.actorData.directions == 1 then
    actor.angle = ang
  end

  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse_4", CActions.game:getObjectDataWithObjectType("moonlight_pulse"), 45-ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.moonBow(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse", CActions.game:getObjectDataWithObjectType("moonlight_pulse"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.sleathenSpine(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "sleathen_spine", CActions.game:getObjectDataWithObjectType("sleathen_spine"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.breatheFire(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "fire_breath", CActions.game:getObjectDataWithObjectType("fire_breath"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.rotBow(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse", CActions.game:getObjectDataWithObjectType("spore_shot"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.mageBow(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse", CActions.game:getObjectDataWithObjectType("magic_shot"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.flameBow(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse", CActions.game:getObjectDataWithObjectType("fire_shot"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.poisonBow(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse", CActions.game:getObjectDataWithObjectType("poison_shot"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end


------------------------------
function CActions.madSting(act, actor)
  local ang = actor:getAngleToOther(actor.target)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "moon_pulse", CActions.game:getObjectDataWithObjectType("sting_shot_mad"), ang)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moon_pulse", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.bloodstoneExplode(act, actor)
  CActions.useParticleAsRangedWeapon(act, actor, nil, "bloodstone_explode", CActions.game:getObjectDataWithObjectType("bloodstone_shard"))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodstone_explode", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.createRotlingBomb(act, actor)
  actor:applyStatsFromActorType("rotling_bomb")
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.resurrectDeadUnderfootAndDie(act, actor, target)
  actor.nearestCorpse, actor.corpseDist = CActions.actorManager:findNearestCorpse(actor)
  target = target or actor.nearestCorpse

  if target and actor.position.x == target.position.x and actor.position.y == target.position.y then
    target:resurrectAsEnemy()
    CActions.game.particleManager:addParticleEffect("burn_up", target.position, 0, nil)

    G_playSFXRSound("last_rites", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
    G_startScreenShakeTimeAndPower(0.5, 20 * volume)
    actor.nearestCorpse = nil
    actor.corpseDist = 9999
    actor:reduceHealthAndDieIfAppropriate(9999)
    return CActions.endAction(act, actor)
  end
  return 0, 0, 0, 1
end

------------------------------
function CActions.resurrectDeadUnderfoot(act, actor, target)
  target = target or actor.nearestCorpse
  if target then
    local dx = math.abs(actor.position.x - target.position.x)
    local dy = math.abs(actor.position.y - target.position.y)

    if dx + dy > 0 then return 0,0,0 end

    target:resurrectAsEnemy()
    target:moveToNearestLegalUnoccupiedSpace()

    CActions.game.particleManager:addParticleEffect("burn_up", target.position, 0, nil)

    G_playSFXRSound("last_rites", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
    G_startScreenShakeTimeAndPower(0.5, 20 * volume)

    actor.nearestCorpse = nil
    actor.corpseDist = 9999
    return CActions.endAction(act, actor)
  end
  return 0, 0, 0
end

------------------------------
function CActions.scream(act, actor, target)
  if target then
    actor.actorManager.game.tileScreenManager:addGeometricEffect("scream", actor.position.x, actor.position.y)

    if actor:getDistanceToActor(target) < 3 then

      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_playSFXRSound("scream", volume)

      if not CActions.actorManager.player.isDeaf then
        G_startScreenShakeTimeAndPower(3, 50 * volume)
      end

      if not target.isDeaf then
        target:alterStatusEffectFractionAndReturnIfAffected("deafness", 0.40)
        target:alterStatusEffectFractionAndReturnIfAffected("stun", 0.35)
        target:alterPoise(-100)
      end
    end

    return CActions.endAction(act, actor)
  end
  return 0, 0, 0, 1
end

------------------------------
function CActions.stunningRoar(act, actor, target)
  if target then
    actor.actorManager.game.tileScreenManager:addGeometricEffect("roar", actor.position.x, actor.position.y)

    if actor:getDistanceToActor(target) < 5 then

      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_playSFXRSound("roar", volume)

      if not CActions.actorManager.player.isDeaf then
        G_startScreenShakeTimeAndPower(3, 20)
      end

      target:alterStatusEffectFractionAndReturnIfAffected("stun", 0.7)
      target:alterStatusEffectFractionAndReturnIfAffected("deafness", 0.4)
    end

    return CActions.endAction(act, actor)
  end
  return 0, 0, 0
end



------------------------------
function CActions.invisibility(act, actor)
  actor.isInvisible = true
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("stealth_on", volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.layFlyEggOnCorpseNearby(act, actor)
  actor.nearestCorpse, actor.corpseDist = CActions.actorManager:findNearestCorpse(actor)
  if actor.nearestCorpse and actor.corpseDist == 1 then
    local c = CActions.actorManager:getCreatureAtWorldXY(actor.nearestCorpse.position.x, actor.nearestCorpse.position.y)
    if not c or c.isDead then
      CActions.game.particleManager:addParticleEffect("general_goop", actor.nearestCorpse.position, 0, nil)

      G_playSFXRSound("last_rites", CActions.actorManager:getVolumeOfSoundFromActor(actor))
      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_startScreenShakeTimeAndPower(0.5, 20 * volume)

      local s = CActions.createCreatureXY(actor, "fly_egg", actor.nearestCorpse.position.x, actor.nearestCorpse.position.y, false)
      actor.nearestCorpse:kill()
      actor.nearestCorpse = nil
      actor.corpseDist = 9999

      if actor:getIsVisibleToPlayer() then
        G_playSFXRSound("barge", 1 )
        CActions.game:addText("The {col1}" .. actor:getCapitalisedDisplayName() .. " {white}lays eggs in the corpse.")
      end

      return CActions.endAction(act, actor)
    end
  end
  return 0, 0, 0
end

------------------------------
function CActions.consumeFliesAndCreateSpores(act, actor)
  if actor.moveFraction ~= 1 then return end
  local do_create = false
  for _, dirxy in ipairs(tools.aroundNESW) do
    local nx, ny = actor.position.x + dirxy[1], actor.position.y + dirxy[2]
    local c = CActions.game.actorManager:getKillableActorAtWorldXY(nx, ny)
    if c and c.moveFraction == 1 and c.ID ~= actor.ID and not c.isPlayer and not c.isDead and not c.isCorpse then
      if c.actorData.isFoodFor then
        if c.actorData.isFoodFor[actor.actorType] then
          CActions.game.particleManager:addParticleEffect("bite", c.position, 0, nil)
          if actor:getIsVisibleToPlayer() and c:getIsVisibleToPlayer() then
            CActions.game:addText("The {col1}" .. actor:getCapitalisedDisplayName() .. " {white}gobbles up a {col1}" .. c:getCapitalisedDisplayName() .. "{white} and transforms!")
          else
            CActions.game:addText("You hear something crunching somewhere!")
          end

  --        c:reduceHealthAndDieIfAppropriate(9999)
          c:kill()
          do_create = true
  --      local s = CActions.createCreatureXY(actor, "spore", c.position.x, c.position.y, false)
        end
      end
    end
  end

  if do_create then
    actor:applyStatsFromActorType("fed_flycatcher")
    CActions.game.particleManager:addParticleEffect("polymorph", actor.position, 0, actor)
--    actor.actorManager:performActionWithActor("sporePulse8", actor)
  end

  return 0, 0, 0
end

------------------------------
function CActions.rebelWithOtherConstructs(act, actor)
  if actor.moveFraction ~= 1 then return end
  local surround_count = 0
  for _, dirxy in ipairs(tools.aroundNESW) do
    local nx, ny = actor.position.x + dirxy[1], actor.position.y + dirxy[2]
    local c = CActions.game.actorManager:getKillableActorAtWorldXY(nx, ny)
    if c and c.moveFraction == 1 and c.ID ~= actor.ID and not c.isPlayer and not c.isDead and not c.isCorpse then
      if c.actorType == "minor_construct" or c.actorType == "minor_construct_ally" then
        surround_count = surround_count + 1
      end
    end
  end

  if surround_count >= 2 and tools.random() < G_Globals.chanceOfConstructAllyRebelling then
    actor:applyStatsFromActorType("minor_construct")
    actor.faction = "enemy"
    actor.charmedByID = nil
    actor:setFollowPlayer(false)
    actor.target = CActions.actorManager.player

    CActions.game.particleManager:addParticleEffect("polymorph", actor.position, 0, actor)
    G_playSound("short_circuit")

    CActions.game:addRisingTextToActorWithID(actor.ID, "Short Circuit!", colourList[RED])
    CActions.game:addText("The Minor Construct realises its directives are corrupted and turns on you.")
    return CActions.endAction(act, actor)
  elseif surround_count > 1 then
    CActions.game:addRisingTextToActorWithID(actor.ID, "?", colourList[RED])
  end

  return 0, 0, 0
end

------------------------------
function CActions.resurrectDeadNearbyAndDie(act, actor)
  if actor.nearestCorpse and actor.corpseDist == 1 then
    if not CActions.game.actorManager:getCreatureAtWorldXY(actor.nearestCorpse.position.x, actor.nearestCorpse.position.y) then
      actor.nearestCorpse:resurrectAsEnemy()
      CActions.game.particleManager:addParticleEffect("burn_up", actor.nearestCorpse.position, 0, nil)

      G_playSFXRSound("last_rites", CActions.actorManager:getVolumeOfSoundFromActor(actor))
      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_startScreenShakeTimeAndPower(0.5, 20 * volume)
      actor.nearestCorpse = nil
      actor.corpseDist = 9999
      actor:reduceHealthAndDieIfAppropriate(9999)
      return CActions.endAction(act, actor)
    end
  end
  return 0, 0, 0
end
------------------------------
function CActions.wormPodBurst(act, actor)
  CActions.subdivideToCreatureType(act, actor, "toothworm")
  CActions.game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.flyEggBurst(act, actor)
  CActions.subdivideToCreatureType(act, actor, "toothworm", 2)
  CActions.game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.gooseEggBurst(act, actor)
  CActions.subdivideToCreatureType(act, actor, "summoned_goose", 1)
  CActions.game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.sporePodBurst(act, actor)
  CActions.subdivideToCreatureType(act, actor, "spore_child", 4)
  CActions.game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.subdivideToCreatureType(act, actor, creature, spawn_number)
  local max_spawn = spawn_number or 4
  local list = CActions.game.actorManager:getListOfSummonLocationsBasedOnAroundTable(creature, actor.position, tools.aroundNSEWCenter)
  for i, v in ipairs(list) do
    local s = CActions.createCreatureXY(actor, creature, v[1], v[2], false)
    s.availableTime = -24 -- Stop summons from immediately acting

    if i >= max_spawn then break end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.createCreatureXY(actor, creature_name, x, y, become_charmed)
  become_charmed = become_charmed or true
  local creature = CActions.game.actorManager:addActor(creature_name, x, y)

  if creature then
    if actor then
      if actor:isFriend(CActions.game.actorManager.player) then
        creature.faction = "player"
      else
        creature.faction = "enemy"
      end

      if become_charmed then
        creature.charmedByID = actor.ID
      end
    end
    creature.availableTime = G_Globals.summonLagTurns -- Stop summons from immediately acting
    if actor and actor.isPlayer then creature:setFollowPlayer(true) end
    local _ = creature:chooseEnemyTargetAndReturnIfVisible()
  end

  return creature
end

------------------------------
function CActions.rotLocation(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  local wd = CActions.game:getObjectDataWithObjectType("small_explosion")
  local pos = actor.position:clone()
  CActions.game:rotXYIfAppropriate(pos.x, pos.y, actor)
  CActions.game.particleManager:addParticleEffect("mushroom_splash", pos, 0, nil)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodstone_explode", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.burnLocation(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  local cx, cy = CActions.game.map:convertWorldXYToMapXYZeroIndexed(x, y)

  if CActions.game.map:isRootIndestructibleXYZeroIndexed(cx, cy) then return end

  CActions.game:breakCellAtWorldXY(x, y, actor.ID)
  CActions.game.map:setFireAtMapXYZeroIndexed(cx, cy)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  volume = volume * volume * volume -- Make the volume die out a little quicker
  if volume > 0.05 then
    G_playSFXRSound("firebomb", volume)
  end

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.burnArea(act, actor)
  for _, dir_xy in ipairs(tools.around9) do
    local x = actor.position.x + dir_xy[1]
    local y = actor.position.y + dir_xy[2]

    local cx, cy = CActions.game.map:convertWorldXYToMapXYZeroIndexed(x, y)

    if CActions.game.map:isRootIndestructibleXYZeroIndexed(cx, cy) then return end

    CActions.game:breakCellAtWorldXY(x, y, actor.ID)
    CActions.game.map:setFireAtMapXYZeroIndexed(cx, cy)
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  volume = volume * volume * volume -- Make the volume die out a little quicker
  if volume > 0.05 then
    G_playSFXRSound("firebomb", volume)
  end

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.amberLocation(act, actor)
  local x = actor.position.x
  local y = actor.position.y
  CActions.game.map:fill3x3WithAmberWorldXY(x, y)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.dropSpike(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  -- Ensure the landscape is walkable and has no other triggers on it
  local cell_data = CActions.game.map:getCellDataAtWorldXYZeroIndexed(x, y)
  if not cell_data.isWalkable then return 0,0,0,true end

  local triggers = CActions.game.triggerData:getTriggerDictionaryOnLevelAtXYZeroIndexed(CActions.game.currentWorldName, x, y)
  if tools.getLengthOfTable(triggers) > 0 then return 0,0,0,true end

  -- Okay, drop away
  CActions.game.map:setCellRootAndNeighboursAtWorldPositionIfPossibleXYZeroIndexed(x, y, "trapSpikesOff")
  CActions.game.triggerData:addToLevel(CActions.game.currentWorldName, actor.position.x, actor.position.y, 1, "fnTrap", "spikes")

  G_playSFXRSound("spikes")

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.rotArea(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  local wd = CActions.game:getObjectDataWithObjectType("large_explosion")
  for i, v in ipairs(tools.around9) do
    local pos = CVector(x + v[1], y + v[2])
    CActions.game:rotXYIfAppropriate(pos.x, pos.y, actor)
    CActions.game.particleManager:addParticleEffect("mushroom_splash", pos, 0, nil)
    local t = CActions.game.actorManager:getKillableActorAtWorldXY(pos.x, pos.y)
    if t and t ~= actor then
      CActions.weaponDamage(act, actor, t, wd)
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodstone_explode", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

------------------------------
function CActions.boneArea(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  -- Pick just one piece of landscape to bone
  local around = tools.deepcopy(tools.around9)
  local i = tools.random(#around)
  local pos = CVector(0,0)
  local bone_chance = 0.5

  for _ = 1, #around do
    local v = around[i]
    pos:set(x + v[1], y + v[2])
    if tools.random() < bone_chance and CActions.game:boneXYIfAppropriate(pos.x, pos.y, actor) then
      LogInfo("Boning: " .. pos.x .. ", " .. pos.y)
      CActions.game.particleManager:addParticleEffect("bones", pos, 0, nil)
    end
    i = i + 1
    if i > #around then i = 1 end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  if volume > 0.5 then
    G_playSFXRSound("bloodstone_explode", volume)
    G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  end
end

------------------------------
function CActions.poisonArea(act, actor)
  local game = CActions.game
  local positions = tools.around8
  local target_array = {}
  for _, v in ipairs(positions) do
    local wx, wy = actor.position.x + v[1], actor.position.y + v[2]

    local w, s, f = game.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(wx, wy)
    if w or s or f then
      target_array[#target_array+1] = actor.actorManager:getKillableActorAtWorldXY(wx, wy)
      game.particleManager:addParticleEffect("poison", CVector(wx, wy), 0, nil)
    end
  end

  local wd = game:getObjectDataWithObjectType("poison_element")
  if target_array ~= nil and #target_array ~= 0 then
    for i, target in ipairs(target_array) do
      game.actorManager.actionClass.weaponDamage(nil, nil, target, wd, 0)
    end
  end

  local volume = actor.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("dust", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

------------------------------
function CActions.flameCross(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  --            explodeCrossWithArmLength(wx, wy, outer_length, inner_length, use_fx,  use_amount, attacker_id, fine)
  CActions.game:explodeCrossWithArmLength( x,  y, 2,            0,            "flame", nil,        actor.ID,    nil)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodstone_explode", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

------------------------------
function CActions.spikeCross(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  --            explodeCrossWithArmLength(wx, wy, outer_length, inner_length, use_fx,   use_amount,  attacker_id, fine)
  CActions.game:explodeCrossWithArmLength(x,  y,  7,            1,            "spikes", nil,         actor.ID,    nil)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("spikes", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

------------------------------
function CActions.amberTarget(act, actor)
  if actor.target == nil then
    return
  end

  local target = actor.target
  local x = target.position.x
  local y = target.position.y

  CActions.game.map:fill3x3WithAmberWorldXY(x, y)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodstone_explode", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
end

------------------------------
function CActions.burnTarget(act, actor)
  if act.position == nil then
    return
  end

  local x = act.position.x
  local y = act.position.y

  CActions.game:breakCellAtWorldXY(x, y, actor.ID)
  CActions.game:flameLocation(x, y)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  volume = volume * volume * volume -- Make the volume die out a little quicker
  if volume > 0.05 then
    G_playSFXRSound("firebomb", volume)
  end

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.selfDestructRot(act, actor)
  CActions.rotArea(act, actor)
  actor:kill()

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.selfDestructFlameCross(act, actor)
  CActions.flameCross(act, actor)
  actor:kill()

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.dollSelfDestructDamage(act, actor)
  actor:say("That's all, folks!", nil, colourList[YELLOW])
  CActions.game:addCommotionXYSize(actor.position.x, actor.position.y, 6, actor.ID)
  CActions.game:explodeTile(actor.position.x, actor.position.y, "flame", 1, actor.charmedByID or 0, 0)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("dust", volume);

  actor:kill()


  return CActions.endAction(act, actor)
end

------------------------------
function CActions.selfDestructDamage(act, actor)
  local x = actor.position.x
  local y = actor.position.y

  local wd = CActions.game:getObjectDataWithObjectType("medium_explosion")
  for i, v in ipairs(tools.around9) do
    local pos = CVector(x + v[1], y + v[2])
    CActions.game.particleManager:addParticleEffect("smoke", pos, 0, nil)
    local t = CActions.game.actorManager:getKillableActorAtWorldXY(pos.x, pos.y)
    if t and t ~= actor then
      CActions.weaponDamage(act, actor, t, wd)
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodstone_explode", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  actor:kill()

  return CActions.endAction(act, actor)
end


------------------------------
function CActions.selfDestructFire(act, actor)
  local ox = actor.position.x
  local oy = actor.position.y
  local map = CActions.game.map
  local game = CActions.game

  local wd = game:getObjectDataWithObjectType("medium_explosion")
  for i, v in ipairs(tools.around9) do
    local x, y = ox + v[1], oy + v[2]
    local cx, cy = map:convertWorldXYToMapXYZeroIndexed(x, y)
    game:explodeTile(x, y, "flame", nil, nil, nil, nil)
  end

  CActions.game.particleManager:addParticleEffect("lava_splash", actor.position:clone(), 0, nil)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("dust", volume);

  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  actor:kill()

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.drawParticleTrail(from, to, particle)
  local p = from:clone()
  local vec = to - from
  local ang = vec:angle()
  local count = math.ceil(vec:magnitude())
  local step = vec:clone()
  step = step:normalize()
  for i = 1, count do
    local particle = CActions.game.particleManager:addParticleEffect(particle, p, ang, nil)
    p = p + step
    particle.delay = (i-1) * 0.7
  end
end

----------------------------------------------------------------------------------------------------------------------------
-- Throw an ITEM (e.g. a potion)
function CActions.throw(act, actor, target, weapon_data)
  if actor == nil then return end

  if not actor.isPlayer and target == nil then
    return
  end

  if weapon_data == nil then
    return 0,0,0,1
  end

  local distance = math.min(act.distance, (act.position - actor.position):magnitude())

--                                                          act, actor, target,   ang_override, ang_var,                        weapon_data,  damageType, particle, sound, distance_thrown, actionOnDeath,   particleOnDeath)
  local time, cooldown = CActions.performGenericRangedShot(act, actor, target, nil,           actor:getRangedAngleVariance(), weapon_data, "none",    "hurl",   "fire", distance,       "potionExplode", "potion_explode")

  if time == nil and actor.isPlayer then CActions.game:addRisingTextToActorWithID(actor.ID, "Illegal target position!", colourList[WHITE]); G_playSFXRSound("error"); return nil end

  local inv = actor.inventory
  local item = actor:findInventoryObjectWithName(weapon_data.objectType)
  if item and item.count > 0 then
    CActions.game.inventoryPanel:reduceInventoryItemWithID(item.ID, 1)
  end

  if actor.isPlayer and item.count == 0 then
    CActions.game:clearBindingsForObjectWithID(item.ID)
  end

  if actor and actor.isPlayer then
    CActions.game.tileScreenManager:setCommotionRadius(0)
  end

  return 0, time
end

----------------------------------------------------------------------------------------------------------------------------
-- Throw an ITEM (e.g. a potion)
function CActions.enemyThrowPotion(act, actor, target)
  if actor == nil then return end
  if target == nil then
    LogInfo("No target")
    return 0,0,0,1
 end

--  local target = actor.target
  local potions = {"potion_flame", "potion_oil", "potion_poison", "potion_madness", "potion_rot", "potion_blindness"}
  local potion = tools.getRandomArrayEntryUsingToolRandom(potions)
  local weapon_data = CActions.static.actorManager.game:getObjectDataWithObjectType(potion)

  if weapon_data == nil then
    error("Cannot find potion object: " .. potion)
    return 0,0,0,1
  end

  local distance = (act.position - actor.position):magnitude()

--  if distance <= 2 then print("Too close to throw a potion!"); return 0,0,0,1 end

  local time, cooldown = CActions.performGenericRangedShot(act, actor, target, nil, actor:getRangedAngleVariance(), weapon_data, "none",    "hurl",   "fire", distance,       "potionExplode", "potion_explode")

  if actor and actor.isPlayer then
    CActions.game.tileScreenManager:setCommotionRadius(0)
  end

  return 0, time
end

----------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------
function CActions.slam(act, actor, target_array)
  local slam_damage_per_strength_diff = G_Globals.slamDamagePerStrengthDifference
  local distance_per_strength_difference_point = 1

  if target_array == nil or (type(target_array) == "table" and #target_array == 0) then
    local ang = tools.getAngleFromXY(actor.targetDirection.x, actor.targetDirection.y)
    CActions.game.particleManager:addParticleEffect("slam", actor.position, ang, actor)
    G_playSFXRSound("slam", 1)
    return CActions.endAction(act, actor)
  end

  local target = target_array[1]

  if actor and target.actorType == "sleathen" then
    if actor.isPlayer then
      actor.actorManager.game:addText("Enemy too large!")
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
      G_playSFXRSound("error")
    end

    return 0,0,0,1
  end

  local ang, direction = CActions.getAngleAndDirectionBetweenActorAndTarget(actor, target)

  -- Do a basic attack to begin with
--  CActions.meleeWeapon(act, actor, target_array)

  local str1, str2 = CActions.getStrengths(actor, target)
  str1 = math.ceil(str1 / 5) -- Because strengths are actually in increments of 5
  str2 = math.ceil(str2 / 5)
  local str_diff = math.max(0, str1 - str2)
  local distance = 1 + math.floor(str_diff / distance_per_strength_difference_point)

  -- Nudge the attacker forward so he looks like he's making contact
  local rad = math.rad(ang-90)
  local vx, vy = lume.vector(rad, MOVE_INTO_ATTACK_AMOUNT) -- returns a pair of values for x and y
  actor:setDrawOffsetXY(vx, vy)

  local old_pos = target.position:clone()
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  CActions.game.particleManager:addParticleEffect("slam", actor.position, ang, actor)
  local stop_at_edge = true
  if CActions.pushActorIntoBlankSpaceAndReturnIfBlocked(target, direction, distance, stop_at_edge) then
    local dist_travelled = math.abs(target.position.x - old_pos.x) + math.abs(target.position.y - old_pos.y)
    str_diff = 1 + math.max(0, str_diff - dist_travelled) -- reduce the strength distance by how far back the thing has been pushed (so you don't get both benefits)
    local damage = 0
    G_PreRandomFunctionName = "slam: damage alteration1"
    damage = damage + (tools.random(str_diff * slam_damage_per_strength_diff)-1)

    G_PreRandomFunctionName = "slam: damage alteration2"
    damage = damage + (tools.random(str_diff * slam_damage_per_strength_diff)-1)
    damage = math.ceil(damage / 2)

    if actor.isRotting or (actor.actorData.isMachine and actor.isWet) then
      damage = damage * G_Globals.statusRotAttackFraction
    end

    damage = math.ceil(damage)

    target:setHasBeenAttackedBy(actor)

    local do_not_regain_energy = true
    CActions.generalDamage(actor, target, damage,  0, 0, 0, 0, 0, 0, 0, 0, 0, ang, "Slam", do_not_regain_energy)
    G_playSFXRSound("slam", volume)
    G_playSFXRSound("barge", volume)
  else
    local nx, ny = target.position.x + tools.aroundNESW[direction][1], target.position.y + tools.aroundNESW[direction][2]
    if actor.actorManager.game.map:getIsLavaAtWorldXY(nx, ny) then
      target:alterStatusEffectFractionAndReturnIfAffected("flame", 1, true)
      target:setHasBeenAttackedBy(actor)
      target:setDrawOffsetXY(vx, vy)
    end

    G_playSFXRSound("barge", volume)
  end
  target:reduceAvailableTime(G_Globals.pushedInCombatDelayTime) -- Stop it from immediately returning from the 'bash'
  actor:setFacingFromDirection(direction)

  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.battlecharge(act, actor, target_array)
  local time_cost_of_casting = CActions.data["battlecharge"].timeCost -- Offset the cost of casting
  actor:startBattlecharge(G_Globals.baseBattlechargeTime + time_cost_of_casting)

  actor:say("CHAAAAAAARGEGGEE!", nil, colourList[RED])
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  actor.actorManager:addAvailableTimeToAllNonPlayerActors(-64)
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
-- Hurl current melee weapon somewhere
function CActions.hurl(act, actor, target)
  if actor == nil then return end

  if not actor.isPlayer and target == nil then
    return
  end

  local weapon_data = tools.deepcopy(actor:getMeleeWeaponData())
  if weapon_data == nil then
    return nil
  end

  if weapon_data.name == "Fist" then
    if actor.isPlayer then
      actor.actorManager.game:addText("Need a melee weapon to throw!")
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No melee weapon!", colourList[WHITE])
      G_playSFXRSound("error")
    end
    return 0,0,0,1
  end

  local hurl_distance = act.distance + 0.5 -- Just for fairness

   -- Parameters                                           (act, actor, target, ang_override, ang_variation, weapon_data, damage_type,   particle, sound, override_range, particle_death_action, particle_created_on_death)
  local time, cooldown = CActions.performGenericRangedShot(act, actor, target, nil,         0,             weapon_data, "meleeDamage", "hurl",  "fire", hurl_distance)
  if time == nil and actor.isPlayer then CActions.game:addRisingTextToActorWithID(actor.ID, "Illegal target position!", colourList[WHITE]); G_playSFXRSound("error"); return nil end

  if actor.isPlayer then
    weapon_data.durability = math.max(0, weapon_data.durability - weapon_data.rotPerUse) -- Diminish the weapon quality
    if weapon_data.name ~= "Fist" then
      CActions.game:addText("You hurl your " .. weapon_data.name .. " and watch the weapon curve back to you.")
    end
  end

  return 0, time
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.shockwave(act, actor, target_array)
  local wd    = tools.deepcopy(actor:getMeleeWeaponData())
  local pos_x = actor.position.x + actor.targetedOffset.x
  local pos_y = actor.position.y + actor.targetedOffset.y

  if not actor.isPlayer then
    if not actor:canSeeXY(pos_x, pos_y) or not actor:canJumpToXY(pos_x, pos_y) or actor.actorManager:getCreatureAtWorldXY(pos_x, pos_y) then
      return
    end
  end

  CActions.drawParticleTrail(actor.position, CVector(pos_x, pos_y), "line")

  actor:teleportTo(pos_x, pos_y)

  if target_array ~= nil and #target_array ~= 0 then
    for i, target in ipairs(target_array) do
      if target ~= actor and not target.isAway and not target.isDead and not target.isCorpse then
        local ang = actor.position:angleTo(target.position)
        act.doNotRegainEnergy = true

        local frac = 1
        if actor:isFrenzyActive() then
          frac = frac * G_Globals.frenzyBuffMultiplier
          actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Frenzy! " ..  G_Globals.frenzyBuffMultiplier .. "x Damage", {1, 0, 1, 1}, 20)
        end

        CActions.meleeDamage(act, actor, target, wd, frac)
--        CActions.weaponDamage(act, actor, target, wd, ang)
      end
    end
  end

  local offsets = CActions.game:getOffsetPositionsWithinRadius(act.radius)
  for i, v in ipairs(offsets) do
    CActions.game:breakCellAtWorldXY(pos_x + v[1], pos_y + v[2], actor.ID)
  end

  CActions.game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)

  G_playSFXRSound("slam", volume)

  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.hallowedGround(act, actor, target_array)
  target_array = {} -- We're making our own
  local target_dict = {} -- A dictionary based on position. This is so that each position only gets one 'Last rites' particle effect
  local bones = {}
  local pos = act.position

  local max = act.radius
  local radius = act.radius
  for y = -radius, radius do
    for x = -radius, radius do
      local d = math.max(math.abs(x) + math.abs(y))
      if d < max then
        local px = pos.x + x
        local py = pos.y + y
        local a = actor.actorManager:getCorpseAtWorldXY(px, py)
        if a ~= nil then
          target_dict[px .. ":" .. py] = a -- Only one corpse per position
        end

        if CActions.game.map:getCellNameAtWorldXYZeroIndexed(px, py) == "bones" then
          bones[#bones+1] = {px, py}
        end
      end
    end
  end

  if tools.getLengthOfTable(target_dict) == 0 and #bones == 0 then
    if actor.isPlayer then
      actor:addText("No corpses in the area. " .. act.name .. " fails.");
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No corpses to burn!", colourList[WHITE])
      G_playSFXRSound("spell_fails")
    end
    return 0,0,0,1
  end

  for k, v in pairs(target_dict) do
    CActions.game.particleManager:addParticleEffect("burn_up", v.position, 0, nil)
    CActions.game.particleManager:addParticleEffect("hallowed", v.position, 0, nil)

    local kill_corpses = true
    while kill_corpses do
      kill_corpses = false
      local corpse = CActions.actorManager:getCorpseAtWorldXY(v.position.x, v.position.y)
      if corpse then
        CActions.actorManager:removeActorWithID(corpse.ID)
        kill_corpses = true
      end
    end
  end

  for i, v in ipairs(bones) do
    local pos = CVector(v[1], v[2])
    CActions.game.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(v[1], v[2], "deadEmbers")
    CActions.game.particleManager:addParticleEffect("burn_up",  pos, 0, nil)
    CActions.game.particleManager:addParticleEffect("hallowed", pos, 0, nil)
  end

  G_playSFXRSound("last_rites", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.berserk(act, actor, target_array)
  local time_cost_of_casting = CActions.data["berserk"].timeCost -- Offset the cost of casting
  actor:startBerserk(G_Globals.baseBerserkTime + time_cost_of_casting)

  actor:say("AAAAARRRRGHHHH!", nil, colourList[RED])

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  if actor.isPlayer and CActions.game:isDedicatedToGod("greatForestWolf") then
    actor:alterStatusEffectFractionAndReturnIfAffected("frenzy", 1)
  end

  if actor.isPlayer then CActions.game:addText("While berserk, you cannot be killed!") end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.breed(act, actor, target_array)
  if actor == nil then return end

  local creature_name = actor.actorType
  local actor_manager = actor.actorManager

  if actor.isPlayer == false then
    if actor:findCountOfLivingCreaturesOfTypeIHaveSummoned(actor.actorType) > 0 then
      return 0,0,0,1
    end
  end

  local do_breed = false
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local x = actor.position.x + dir_xy[1]
    local y = actor.position.y + dir_xy[2]
    local c = actor_manager:getCreatureAtWorldXY(x, y)
    if c and c.actorType == actor.actorType then
      do_breed = true
      break
    end
  end

  if not do_breed then return 0,0,0,1 end

  local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
  if x == nil or y == nil then
    if actor and actor.isPlayer then
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No room to summon!", colourList[WHITE])
      G_playSFXRSound("error")
      return 0,0,0,1
    end
  end

  local child = CActions.createCreatureXY(actor, creature_name, x, y)
  if not child then error("Could not summon: " .. creature_name) end

  CActions.game.particleManager:addParticleEffect("bash_circle", child.position, 0, nil)

  local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("howl", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.summonDoll(act, actor, target_array)
  local MAX_SUMMONED = 4
  if actor == nil then return end

  local creature_name = "doll_daggerboy"

  if not actor.isPlayer then
    if actor:findCountOfLivingCreaturesOfTypeIHaveSummoned(actor.actorType) > MAX_SUMMONED then
      return 0,0,0,1
    end
  end

  local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
  if x == nil or y == nil then
    if actor and actor.isPlayer then
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No room to summon!", colourList[WHITE])
      G_playSFXRSound("error")
      return 0,0,0,1
    end
  end

  local child = CActions.createCreatureXY(actor, creature_name, x, y)
  if not child then error("Could not summon: " .. creature_name) end

  CActions.game.particleManager:addParticleEffect("bash_circle", child.position, 0, nil)

  local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moonlight", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------------------
function CActions.mimic(act, actor)
  local choices = {"barrel_closed", "crate_closed", "chest_closed", "sarcophagus_closed"}
  local r = tools.getRandomArrayEntryUsingToolRandom(choices)
  actor.animation = {r}
  actor.animFrame = 1
  actor.isMimicking = true
end

------------------------------------------
function CActions.revealMimic(act, actor)
  if not actor.isMimicking then return end
  CActions.game:startWhiteFlash()
  actor.animation = tools.deepcopy(actor.actorData.anims)
  actor.animFrame = 1
  actor.isMimicking = false

  local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("moonlight", volume)

  CActions.game.particleManager:addParticleEffect("bash_circle", actor.position, 0, nil)
end
------------------------------------------

function CActions.considerBetraying(act, actor)
  if actor.target == nil and actor.isFollowingPlayer and actor.faction == "player" then
    if actor.health < actor.maxHealth * 0.5 then
      CActions.game:startWhiteFlash()
      actor:setFollowPlayer(false)
      actor.charmedByID = nil
      actor.faction = "enemy"
      local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)

      if not CActions.actorManager.player.isDeaf then
        CActions.game:addRisingTextToActorWithID(actor.ID, '"ENOUGH!"', colourList[WHITE], 0, nil, nil, "Irritate")
      end
      G_playSFXRSound("moonlight", volume)
    end
  end
  return CActions.endAction(act, actor)
end




------------------------------------------
function CActions.changeDieFace(act, actor, target_array)
  if actor == nil then return end

  local result = tools.random(6)

  actor.animation = {"dice_" .. result}
  actor.animFrame = 1

  return 0,0,0,1
end

------------------------------------------
function CActions.diceHit(act, actor, target_array)
  if actor == nil then return 0,0,0,1 end

  local roll = actor.animation[1]
  local char = string.sub(roll, 6)
  if tools.charToNum[char] then roll = tools.charToNum[char] end

  local target = actor.target or CActions.actorManager.player

  if not actor:canSeeActor(target) then return 0,0,0,1 end

  if roll == 1 then
    local cells = actor:getTeleportableNavigableCellsAtRange(target, 4)
    if cells and #cells > 0 then
      local cell = tools.getRandomArrayEntryUsingToolRandom(cells)
      if cell then
        CActions.drawParticleTrail(actor.position, CVector(cell.x, cell.y), "line")
        actor:teleportTo(cell.x, cell.y)
      end
    end
  elseif roll == 2 then
    CActions.spikeCross(nil, actor)
  elseif roll == 3 then
    local x = actor.position.x
    local y = actor.position.y
    CActions.game.map:fill3x3WithAmberWorldXY(x, y)
  elseif roll == 4 then
    actor.actorManager:performActionWithActor("anvilBomb", actor, target)
  elseif roll == 5 then
      -- Do something major to the target
    for _, dir_xy in ipairs(tools.around8) do
      local wx = actor.position.x + dir_xy[1]
      local wy = actor.position.y + dir_xy[2]
      CActions.game.particleManager:addParticleEffect("smoke", CVector(wx, wy))
      local t = CActions.actorManager:getKillableActorAtWorldXY(wx, wy)
      local wd = CActions.game:getObjectDataWithObjectType("large_explosion")
      CActions.actorManager.actionClass.weaponDamage(nil, nil, t, wd, 0)
    end
  elseif roll == 6 then
    CActions.game.particleManager:addParticleEffect("firebomb", target.position, 0, nil)--self.actorManager.player)
  end
  local result = tools.random(6)
  actor.animation = {"dice_" .. result}
  actor.animFrame = 1

  return 0,0,0,1
end


------------------------------
function CActions.nearbyDollToDandy(act, actor)
  local do_transform = false
  local target = nil
  for _, dir_xy in ipairs(tools.aroundNESW) do
    local x = actor.position.x + dir_xy[1]
    local y = actor.position.y + dir_xy[2]
    local c = CActions.actorManager:getCreatureAtWorldXY(x, y)
    if c and c.actorType == "doll_daggerboy" then
      target = c
      do_transform = true
      break
    end
  end

  if not do_transform then return 0,0,0,1 end

  if target == nil then return 0,0,0,1 end

  local faction = target.faction
  local charmer = target.charmedByID
  local following = target.isFollowingPlayer

  target:applyStatsFromActorType("doll_dandy")
  target.faction = faction
  target.charmedByID = charmer
  target:setFollowPlayer(following)

  CActions.game.particleManager:addParticleEffect("polymorph", target.position, 0, target)
  G_playSFXRSound("howl")
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.howl(act, actor, target_array)
  if actor == nil then return end

  local creature_name = "spectral_wolf_summon"

  -- Only allow other creatures to summon a single wolf
  local list = actor:findAllLivingCreaturesOfTypeIHaveSummoned(creature_name)
  local count = #list
  if count > 0 then
    if not actor.isPlayer then
      return
    end
  end

  -- Find a location for a summon
  local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
  if x == nil or y == nil then
    if actor and actor.isPlayer then
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No room to summon!", colourList[WHITE])
      G_playSFXRSound("error")
    end
    return 0,0,0,1
  end

  local wolf = nil
  local wolves = list
  if #wolves > 0 then
    for _, v in ipairs(wolves) do
      v:kill()
    end
  end

  if wolf == nil then
    wolf = CActions.createCreatureXY(actor, creature_name, x, y)
  end

  if not wolf then error("Could not summon: " .. creature_name) end

  wolf.isTemporary = true -- Does not become a permanent fixture

  CActions.game.particleManager:addParticleEffect("bash_circle", wolf.position, 0, nil)

  local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("howl", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------
function CActions.pierce(act, actor, target_array)
  local being_used_by_boss = false
  if actor.targetDirection:isZero() then
    local target = actor.target
    if not target then target = target_array end
    if not target then return end

    being_used_by_boss = true

    local dx = target.position.x - actor.position.x
    local dy = target.position.y - actor.position.y
    if dx < -0.5 then dx = -1 elseif dx > 0.5 then dx = 1 else dx = 0 end
    if dy < -0.5 then dy = -1 elseif dy > 0.5 then dy = 1 else dy = 0 end
    actor.targetDirection:set(dx, dy)
  end

  local ang       = tools.getAngleFromXY(actor.targetDirection.x, actor.targetDirection.y)

  if ang == nil then print("Attempt to pierce a nil direction.") return CActions.endAction(act, actor) end -- Horrible kludge

  local direction = 1 + math.floor(ang / 90)

  local rad = math.rad(ang-90)
  local vx, vy = lume.vector(rad, MOVE_INTO_ATTACK_AMOUNT) -- returns a pair of values for x and y
  actor:setDrawOffsetXY(vx, vy)

  -- Calculate the distance which the Piercing character can travel
  local end_pos = actor.position:clone()
  local dist = act.distance
  local closed_doors_block      = true
  local pass_through_breakables = true
  local no_travel_out_of_bounds = true
  for _ = 1, dist do
    end_pos = end_pos + actor.targetDirection
    if not actor:canTraverseWorldXY(end_pos.x, end_pos.y, closed_doors_block, pass_through_breakables, no_travel_out_of_bounds) then
      end_pos = end_pos - actor.targetDirection
      dist = (end_pos - actor.position):magnitude()
      break
    end
  end

  CActions.drawParticleTrail(actor.position, end_pos, "line")

  -- Break the cells along this line to ensure a clear path
  local px = actor.position.x
  local py = actor.position.y
  local v = tools.aroundNESW[direction]
  for _ = 1, dist+1 do
    CActions.game:breakCellAtWorldXY(px, py, actor.ID)
    px = px + v[1]
    py = py + v[2]
  end

  CActions.game.forceFOVRecalculation = true

  local wd = tools.deepcopy(actor:getMeleeWeaponData())
  assert(wd, "Pierce requires weapon information")
  local flip_direction = tools.flipDirection[direction]

  wd.physicalMeleeDam   = math.ceil(wd.physicalMeleeDam   * G_Globals.pierceDamageMultiplier)
  wd.physicalRangedDam  = math.ceil(wd.physicalRangedDam  * G_Globals.pierceDamageMultiplier)
  wd.magicalMeleeDam    = math.ceil(wd.magicalMeleeDam    * G_Globals.pierceDamageMultiplier)
  wd.magicalRangedDam   = math.ceil(wd.magicalRangedDam   * G_Globals.pierceDamageMultiplier)

  local pos = actor.position:clone()
  for _ = 1, dist do
    pos = pos + actor.targetDirection
    local target = CActions.game.actorManager:getKillableActorAtWorldXY(pos.x, pos.y)
    if target then
      target:teleportTo(pos.x + tools.aroundNESW[flip_direction][1], pos.y + tools.aroundNESW[flip_direction][2], true)
      act.doNotRegainEnergy = true
      CActions.weaponDamage(act, actor, target, wd, ang)
    end
  end

  actor:teleportTo(end_pos.x, end_pos.y) -- Teleport AFTER the

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("pierce", volume)

  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  -- Turn to face BACK where you came from
  actor:setFacingFromDirection(tools.flipDirection[direction])

  if being_used_by_boss then
    actor.targetDirection = CVector(0,0)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.luck(act, actor, target_array)
  local new_max = G_Globals.baseLuckTime-- + math.ceil(G_Globals.baseLuckTime * actor.mad)
  local time_cost_of_casting = CActions.data["luck"].timeCost -- Offset the cost of casting
  actor:startLuck(new_max + time_cost_of_casting)

  actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Lucky!", colourList[RED])

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

    -- MAX LUCK is currently only 10 as there are only two luck items!
  local f = CActions.game:getPlayerCurrentAttributes().luck / G_Globals.luckSoftCap --   G_Globals.statSoftCap
  local luck_bonus = math.lerp(0, 0.4, f) -- Gives us a 0-0.3 fraction

  local r = tools.random()
  r = r + luck_bonus -- This gives us 0-1 or 0.4 - 1.4 depending on how high your Luck is
  if r <= G_Globals.likelihoodOfBadLuck then
    local statuses = {"rot", "mad", "stun", "torpor", "blind", "bleed", "flame", "wet", "oily", "negation", "deafness", "vulnerable", "poison", "frenzy"}

    local s = tools.getRandomArrayEntryUsingToolRandom(statuses)
    if actor then actor:alterStatusEffectFractionAndReturnIfAffected(s, 1) end
  else
    CActions.game:addText("The {col2}harlequin{white} smiles. You suffer no ill effects from {col1}Luck{white}!")
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.betrayal(act, actor, target_array)
  -- Look for neighbouring allies and force me to strike them with my melee weapon
  local target = CActions.getSingleTargetFromPotentialTargetOrList(target_array)
  if target == nil then
    G_playSFXRSound("error")
    actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE])
    return 0,0,0,1
  end

  if target.actorData.onlyAffectedBySpecificWeapon then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune to " .. act.name .. "!", colourList[WHITE])
    return CActions.endAction(act, actor)
  end

  local effects = {}
  for k, v in pairs(G_Globals.statusNameToStatus) do
    if target[v] then
      effects[#effects+1] = k
    end
  end

  if #effects == 0 then
    G_playSFXRSound("spell_fails", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    actor.actorManager.game:addRisingTextToActorWithID(target.ID, "No status effects!", colourList[WHITE])
  else

    local health = target.health
    for _ = 1, #effects do
      health = health * G_Globals.betrayalHealthMultiplier
    end

    local ang, direction = CActions.getAngleAndDirectionBetweenActorAndTarget(actor, target)
    local damage = math.ceil(target.health - health)
    local do_not_regain_energy = true

    if CActions.generalDamage(actor, target, damage,  0, 0, 0, 0, 0, 0, 0, 0, 0, ang, "Force", do_not_regain_energy) then
      G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
      target:cureAllEffects()
    else
      G_playSFXRSound("spell_fails", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    end
  end

  return CActions.endAction(act, actor)
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.doll(act, actor, target_array)
  return CActions.summonCreature(act, actor, "doll", 1, 1)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.irritate(act, actor, target_array)
  local taunt_strings =
  {
    "Wahaaaa!",
    "Woohoo!",
    "Come get me!",
    "Stinky!",
    "Woo woo woo!",
    "Nyuk!",
    "Quaaaack!",
    "Yoohoo!",
    "Come get it!",
    "I love you!",
    "Mommy!",
    "I like cheese!",
    "Yuk yuk yuk",
    "Tadaaaaa!",
  }
  actor.powers.irritate = G_Globals.baseIrritatingTime
  if not CActions.actorManager.player.isDeaf then
    CActions.game:addRisingTextToActorWithID(actor.ID, tools.getRandomArrayEntryUsingToolRandom(taunt_strings), colourList[WHITE], 0, nil, nil, "Irritate")
  end
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.puppet(act, actor, target)
  if target == nil then
    actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return 0,0,0,1
  end

  if target and (target.bossFightData or target.actorData.isBoss) then
    CActions.game:addRisingTextToActorWithID(target.ID, "Immune!", colourList[WHITE])
    if actor and actor.isPlayer then G_playSFXRSound("error") end
    return 0, 0, 0, 1
  end

  target.charmedByID = actor.ID

  local fin1, fin2 = CActions.getFinesses(actor, target)
  local fin_diff_frac = math.clamp(fin1 - fin2, 0, G_Globals.maxPuppetFinesseDifference) / G_Globals.maxPuppetFinesseDifference

  target.puppetTime = 100 + math.floor(fin_diff_frac + 100)
  if target.sleepTime > 0 then
    target:addText(target:getCapitalisedDisplayName() .. " is jerked awake.")
    target.sleepTime = 0 -- Wake him up!
  end
  CActions.game.particleManager:addParticleEffect("puppet", target.position, 0, target)
  G_playSFXRSound("puppet", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  return CActions.endAction(act, actor)
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.gamble(act, actor, target_array)
  local target = nil
  local roll = tools.random(6)

  if target_array == nil then
    target = actor
  else
    target = target_array[1] or target_array
  end

  CActions.game:startWhiteFlash()

  local f = CActions.game:getPlayerCurrentAttributes().luck / G_Globals.luckSoftCap --   G_Globals.statSoftCap

  if f > 0.5 then -- If Luck is 10+
    roll = math.min(roll + (tools.random(3)-1), 6)
  elseif f > 0 then -- If Luck is 5+
    roll = math.min(roll + (tools.random(2)-1), 6)
  end

  -- Make the roll with advantage if the Luck ability is active!
  if actor:isLuckActive() then
    roll = math.max(tools.random(6), roll)
  end

  if roll == 1 then
    if actor.isPlayer and target.isPlayer then -- Don't allow players to enrage themselves
      CActions.game:addText("You roll a {col1} 1{white}. Interesting.")
      local loss = -math.floor(CActions.game:getPlayerStats().money * 0.1)
      CActions.game:alterMoney(loss)
      G_playSound("coins_80_percent")
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Gambled and lost!", colourList[RED])
    else
      CActions.game:addText("You roll a {col1} 1{white}. Oh dear. Someone is angry.")
      actor.actorManager:performActionWithActor("enrage", target)
    end
  elseif roll == 2 then
    CActions.game:addText("You roll a {col1} 2{white}. Interesting.")
    local summon_list = CActions.summonCreaturesAndReturnActorArray(act, actor, "hedgehog", 1, 1, "none", false, false)
    if summon_list and #summon_list > 0 then
      for _, summon in ipairs(summon_list) do
        summon:setFollowPlayer(false)
        summon.charmedByID = nil
      end
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Critter!", colourList[RED])
    end
  elseif roll == 3 then
    CActions.game:addText("You roll a {col1} 3{white}.")
    actor.actorManager:performActionWithActor("attachBomb", target)
  elseif roll == 4 then
    CActions.game:addText("You roll a {col1} 4{white}. Nice.")
    actor.actorManager:performActionWithActor("stunAllInView", actor)
    actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Stun!", colourList[RED])
  elseif roll == 5 then
    CActions.game:addText("You roll a {col1} 5{white}. Great!")
    actor.actorManager:performActionWithActor("anvilBomb", actor, target)
    actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Anvil!", colourList[RED])
  else -- A 6!
    if (actor.isPlayer and target.isPlayer) then -- Don't allow players to chicken themselves, bosses or archons
      local winnings = math.floor(CActions.game:getPlayerStats().money * 0.2)
      CActions.game:alterMoney(winnings)
      CActions.game:addText("Your coin-purse grows heavier! You won: {col2}" .. winnings .. "{white}G!")
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "+" .. winnings .. " Guineas!", colourList[YELLOW])
      G_playSound("coins")
    elseif target.isBoss or target.uniqueName == "archon1" or target.actorData.isBoss then
      CActions.game:addText("The {col1}Gamble{white} roll has no effect!")
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "No effect!", colourList[YELLOW])
      G_playSFXRSound("spell_fails")
    else
      CActions.game:addText("You roll a {col1} 6{white}. Outstanding!")
      actor.actorManager:performActionWithActor("transformIntoChicken", actor, target)
      actor.actorManager.game:addRisingTextToActorWithID(target.ID, "Chicken!", colourList[RED])
    end
  end

  return CActions.endAction(act, actor)
end

------------------------------
-- Sub abilities of Gamble
------------------------------
function CActions.enrage(act, actor, target_array)
  actor:startEnrage(G_Globals.baseEnrageTime)

  actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Enraged!", colourList[RED])
  CActions.game.particleManager:addParticleEffect("enraged", actor.position, 0, actor)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.enrageAlly(act, actor, _)
  local target_array = actor:getAllAlliesInLOSOfOther(actor)

  local valid_targets = {}
  for _, v in ipairs(target_array) do
    if v ~= actor and not v:isEnrageActive() and v.actorData.moveSpeed > 0 and v.actorData.moveSpeed <= 1.5 then
      valid_targets[#valid_targets + 1] = v
    end
  end

  if #valid_targets == 0 then
    return 0,0,0,1
  end

  -- Randomise the list
  local t = tools.getRandomArrayEntryUsingToolRandom(valid_targets)
  assert(t, "Enrage list contains a nil") -- This should never happen unless the list actually contains a nil!

  t:startEnrage(G_Globals.baseEnrageTime)
  CActions.game:addRisingTextToActorWithID(t.ID, "Enraged!", colourList[RED])
  CActions.game.particleManager:addParticleEffect("enraged", t.position, 0, t)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------

function CActions.attachBomb(act, actor, target_array)
  actor:startBomb(G_Globals.baseBombTime)

  actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Bomb!", colourList[RED])

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

-----------------------------
function CActions.transformIntoChicken(act, actor, target)
  if target == nil then return 0,0,0,1 end
  local faction = target.faction
  local charmer = target.charmedByID
  local following = target.isFollowingPlayer
  target:applyStatsFromActorType("chicken")
  target.faction = faction
  target.charmedByID = charmer
  target:setFollowPlayer(following)

  CActions.game.particleManager:addParticleEffect("polymorph", target.position, 0, target)
  G_playSound("chicken")
  return CActions.endAction(act, actor)
end

-----------------------------
function CActions.stunAllInView(act, actor)
  local enemies = actor:getAllEnemiesInLOSAndSpecifiedRange(5)
  if not enemies or #enemies == 0 then return nil end

  for _, enemy in ipairs(enemies) do
    enemy:alterStatusEffectFractionAndReturnIfAffected("stun", 3)
    CActions.game.particleManager:addParticleEffect("polymorph", enemy.position, 0, enemy)
  end

  G_playSFXRSound("cursed")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.reaper(act, actor, target_array)
  return CActions.summonCreature(act, actor, "reaper", 1, 1)
end

----------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------
function CActions.trap(act, actor, target_array)
  local game = CActions.game
  local ang = tools.getAngleFromXY(actor.targetDirection.x, actor.targetDirection.y)
  game.particleManager:addParticleEffect("slam", actor.position, ang, actor)
  local x = actor.position.x + actor.targetDirection.x
  local y = actor.position.y + actor.targetDirection.y
  local wx, wy = game.map:convertWorldXYToMapXYZeroIndexed(x, y)

  local w, s, f = game.map:getWalkableSwimmableFlyableFlagsXYZeroIndexed(wx, wy)
  if not w then
    if actor.isPlayer then
      CActions.game:addRisingTextToActorWithID(actor.ID, "No room!", colourList[WHITE], 0)
      G_playSFXRSound("error")
      return 0, 0, 0, 1
    end
  end

  local root = CActions.game.map:getRootAtWorldXYZeroIndexed(wx, wy)
  if CCellData.isRootIndestructible[root] then
    if actor.isPlayer then
      CActions.game:addRisingTextToActorWithID(actor.ID, "This tile cannot be trapped!", colourList[WHITE], 0)
      G_playSFXRSound("error")
      return 0, 0, 0, 1
    end
  end

  CActions.game.particleManager:addParticleEffect("bash_circle", CVector(x, y), 0, nil)

  -- Remove the old trigger
  local existing = game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(game.currentWorldName, x , y, 0, "fnTrap")
  if existing then
    game.triggerData:deleteTriggerOnLevelWithID(game.currentWorldName, existing.ID)
  end

  -- Add a new one
  game.triggerData:addToLevel(game.currentWorldName, x , y, 0, "fnTrap", "player_torpor", "player")
  G_playSFXRSound("unlock", 1)
  game.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(wx, wy, "playerTrapOff")
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.revelation(act, actor, target_array)
  if actor.isPlayer then
    local time_cost_of_casting = CActions.data["revelation"].timeCost -- Offset the cost of casting
    actor.powers.revelation = G_Globals.baseRevelationTime + time_cost_of_casting
    actor.actorManager.game.tileScreenManager:addGeometricEffect("revelation", actor.position.x, actor.position.y)
    CActions.game.forceFOVRecalculation = true
    CActions.game:updatePlayerViewDistance()
    CActions.game:performPerceptionCheck(true, true)

    local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
    G_playSFXRSound("revelation", volume)
    G_startScreenShakeTimeAndPower(0.5 * volume, 10)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.lensing(act, actor, _)
  local fuel = 100
  local max_fuel = 100
  if actor.isPlayer then
    fuel = CActions.game:getCurrentAmberbane()
    max_fuel = CActions.game:getMaxAmberbane ()

    if fuel == 0 then
      actor:addText("Ward is empty. Cannot use " .. act.name .. "!");
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No oil for " .. act.name .. "!", colourList[WHITE])
      G_playSFXRSound("spell_fails")
      return 0,0,0,1
    end
  end

  CActions.game:alterAmberbane(-max_fuel)

  -- You have fuel, so let's do something with it
  local range = math.floor(G_Globals.maxLensingRange * fuel / max_fuel) + 1
  range = math.clamp(range, 1, 5)
  local wd = CActions.game:getObjectDataWithObjectType("lensing_shot_" .. range)

  local x = actor.position.x
  local y = actor.position.y
  for _ = 1, range do
    x = x + actor.targetDirection.x
    y = y + actor.targetDirection.y
    local t = CActions.actorManager:getKillableActorAtWorldXY(x, y)
    if t then
      act.doNotRegainEnergy = true
      CActions.weaponDamage(act, actor, t, wd, act.angle)
    end
  end

  CActions.drawParticleTrail(actor.position, CVector(x, y), "beam")

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("blood_drain", volume)
  G_startScreenShakeTimeAndPower(0.5 * volume, 10)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.bloodstone(act, actor, target_array)
  G_playSFXRSound("bloodstone", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  local creature_name = "bloodstone"

  local x             = act.position.x
  local y             = act.position.y

  local bloodstone_creature = actor.actorManager:addActor(creature_name, x, y)
  if bloodstone_creature then
    CActions.game.particleManager:addParticleEffect("bash_circle", bloodstone_creature.position, 0, nil)

    local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)

    G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.expel(act, actor, target_array)
  local expel_reduction = 0.5
  local effects = {}
  local effectsLevelDict = {}
  for k, v in pairs(G_Globals.statusNameToStatus) do
    if actor[v] then
      effects[#effects+1] = k
      effectsLevelDict[v] = {name = k, value =  actor[k]}
      actor:alterStatusEffectFractionAndReturnIfAffected(k, -0.5)
    end
  end

  if #effects == 0 then
    if actor.isPlayer then
      actor:addText("No status changes to power " .. act.name);
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No status changes!", colourList[WHITE])
      G_playSFXRSound("spell_fails")
    end
    return 0,0,0,1
  end

  local BASE_EXPEL_DAMAGE = 75
  local damage = 0
  for status, data in pairs(effectsLevelDict) do
    damage = damage + data.value
    actor:alterStatusEffectFractionAndReturnIfAffected(data.name, -expel_reduction)
  end

  damage = math.min(200, damage * BASE_EXPEL_DAMAGE)
  damage = math.ceil(damage)
  local enemies = actor:getAllEnemiesInLOSAndSpecifiedRange(5)
  local do_not_regain_energy = true

  for _, v in ipairs(enemies) do
    CActions.generalDamage(actor, v, damage,  0, 0, 0, 0, 0, 0, 0, 0, 0, 0, "Expel", do_not_regain_energy)
  end

  CActions.game.particleManager:addParticleEffect("curing", actor.position, 0, actor)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  G_playSFXRSound("fire", volume)
  G_playSFXRSound("cursed", volume)
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.escape(act, actor, target_array)
  local pos_x, pos_y = nil, nil
  local game = CActions.game
  local wd = game:getCurrentWorldData()
  if wd.dungeonType then
    pos_x, pos_y = game.triggerData:findTriggerXYOnLevelWithAction(game.currentWorldName, "fnUp")
    if pos_x == nil then
      pos_x, pos_y = game.triggerData:findTriggerXYOnLevelWithAction(game.currentWorldName, "Moon-upon-Thoss")
    end
  elseif wd.isTown then
    pos_x, pos_y = game.triggerData:findTriggerXYOnLevelWithActionAndData(game.currentWorldName, "playerStart", gOverworldName)
  elseif wd.isZoom then
    if actor.isSailing then
      G_playSFXRSound("error", 1)
      CActions.game:addRisingTextToActorWithID(actor.ID, "Nowhere to flee!", colourList[WHITE], 0)
      CActions.game:addText("Escape is not valid at sea!")
      return 0,0,0,1
    end

    if actor.isPlayer then
      game:zoomOut()
      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_playSFXRSound("leap_of_faith", volume)
    else
      -- Do thing with monster
    end
  end

  local have_key = actor:findInventoryObjectWithName("key_master") ~= nil
  if pos_x and pos_y then
    -- Move whatever is blocking the stairs
    local blocker = actor.actorManager:getCreatureAtWorldXY(pos_x, pos_y)
    if blocker then
      local mx, my = CActions.actorManager:findNearbyWorldXYForCreatureWithName(blocker.actorType, pos_x, pos_y, true)
      blocker:teleportTo(mx, my)
    end

    if have_key or actor:canNavigateToWorldXY(pos_x, pos_y) then
      local exclude_center = false
      pos_x, pos_y = CActions.actorManager:findNearbyWorldXYForCreatureWithName(actor.actorType, pos_x, pos_y, exclude_center)
      actor:teleportTo(pos_x, pos_y)
      CActions.drawParticleTrail(actor.position, CVector(pos_x, pos_y), "line")

      local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_playSFXRSound("leap_of_faith", volume)
      G_startScreenShakeTimeAndPower(0.5, 20 * volume)
    else
      G_playSFXRSound("error", 1)
      CActions.game:addRisingTextToActorWithID(actor.ID, "No path to exit!", colourList[WHITE], 0)
      CActions.game:addText("No path to the exit!")
    end
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.doSabotage(actor, target)
  target:clearAllThreats()
  target:addText(target:getCapitalisedDisplayName() .. " sabotaged!");
  target.actorManager.game:addRisingTextToActorWithID(target.ID, "Sabotaged!", colourList[WHITE])
  CActions.game.particleManager:addParticleEffect("puppet", target.position, 0, target)
  G_playSFXRSound("puppet", CActions.actorManager:getVolumeOfSoundFromActor(target))
  target.sabotageTime = G_Globals.baseSabotageTime
  target:forceToAlly(actor)

  -- Note: does not work if the last enemy is sabotaged!
  local aggressors = actor:getAllAggressors()
  if aggressors and #aggressors == 0 then
    local all_triggers = CActions.game.triggerData:getAllTriggersOnLevelWithActionName(CActions.game.currentWorldName, "fnUnlockWhenAllEnemiesDead")
    local done = false
    for _, v in ipairs(all_triggers) do
      if CActions.game:fnUnlockWhenAllEnemiesDead(v, CActions.actorManager.player) then
        done = true
      end
    end

    if done then
      CActions.game:addRisingTextToActorWithID(CActions.actorManager.player.ID, "Area clear!", colourList[WHITE], 20)

      if CActions.game:getPlayerStats().isOverworldLocationAGeneratedRuin then
        CActions.game:increasePlayerFunStat("ruinsPlundered", 1)
        CActions.game:addText("You hear a hiss as a magical barrier dissipates.")
      end

      if CActions.game.currentWorldName == "Zoom" then
        CActions.game:showLeavePrompt()
      end

--      if unlock_data.text then self:addText(unlock_data.text) end
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.sabotage(act, actor, target_array)
  local target = CActions.getSingleTargetFromPotentialTargetOrList(target_array)

  if target and not target.isAway and not target:isFriend(CActions.actorManager.player) then
    if target.actorData.isMachine then
      CActions.doSabotage(actor, target)
    else
      CActions.game:addRisingTextToActorWithID(actor.ID, "Not a machine!", colourList[WHITE], 0)
      G_playSFXRSound("error")
      return 0,0,0,1
    end
  else
    local x = actor.position.x + actor.targetDirection.x
    local y = actor.position.y + actor.targetDirection.y
    local trap    = CActions.game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(CActions.game.currentWorldName, x, y, "fnTrap")
    local statue  = CActions.game.triggerData:getFirstTriggerOnLevelWithActionNameAtXYZeroIndexed(CActions.game.currentWorldName, x, y, "statue")

    local object_data = CActions.game:getObjectDataWithObjectType("ancient_scraps")

    if trap then
      local amount_of_scraps = tools.random(1, G_Globals.maxScrapsPerTrap)

      if trap.data2 == "player" then
        amount_of_scraps = 0
        CActions.game:addText("Your own trap yields no {col1}" .. object_data.name .. "{white}!");
      end

      if amount_of_scraps > 0 then
        assert(object_data, "No object with name 'ancient_scraps'")
        actor:addObjectToInventory("ancient_scraps", amount_of_scraps)
        CActions.game:addText("Trap removed. Gained {col1}" .. amount_of_scraps .. "x " .. object_data.name .. "{white}!");
      end

      CActions.game.triggerData:deleteTriggerOnLevelWithID(CActions.game.currentWorldName, trap.ID)
      CActions.game.activeTrapXYDictionary[x .. ":" .. y] = nil

      local mx, my = CActions.game.map:convertWorldXYToMapXYZeroIndexed(x, y)
      CActions.game.map:setCellAndNavigationAtMapPositionXYZeroIndexedIfPossible(mx, my, "deadEmbers")

      G_playSFXRSound("unlock", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    elseif statue then
      local statue_target = CActions.actorManager:getCreatureAtWorldXY(statue.x, statue.y) -- there should only be one
      if statue_target == nil then
        CActions.game:addRisingTextToActorWithID(actor.ID, "Something goes wrong!", colourList[WHITE], 0)
        G_playSFXRSound("error")
        return 0,0,0,1
      end

      CActions.game:addText("The statue comes to life!")
      CActions.game.map:setCellAndNavigationAtWorldPositionXYIfPossible(statue.x, statue.y, "deadEmbers")
      CActions.game.map:setVisibilityAtWorldXYZeroIndexed(statue.x, statue.y, true)
      statue_target.isAway = false
      statue_target:setRecoilTime(12) -- Make it judder a bit
      statue_target.isVisible = true
      statue_target.fade = 100
      CActions.game.particleManager:addParticleEffect("big_smoke", CVector(statue.x, statue.y), nil)
      local trigger = CActions.game:getTriggerWithActionAtXYZeroIndexed(statue.x, statue.y, "statue")
      if trigger then
        trigger.data = G_Globals.ticksUntilStatueAwakens
      end -- Make sure the Noman statue never 'wakes up' again

      G_playSFXRSound("machine_activates")
      CActions.doSabotage(actor, statue_target)
    else
      CActions.game:addRisingTextToActorWithID(actor.ID, "No enemy machines to sabotage!", colourList[WHITE], 0)
      CActions.game:addText("No enemy machines or untriggered traps to Sabotage!")
      G_playSFXRSound("error")
      return 0,0,0,1
    end
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------
-- Witch Passive ability
function CActions.bloodDrain(act, actor, target_array)
  G_playSFXRSound("blood_drain", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  if actor.isPlayer then CActions.game:addText("All your attacks will now drain enemy blood and increase your health.") end
  actor:startBloodDrain(G_Globals.baseBloodDrainTime)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.gash(act, actor, target_array)
  if target_array == nil or #target_array == 0 then
    if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE]) end
    G_playSFXRSound("error")
    return 0,0,0,1
  end

  local wd = nil
  if actor.isPlayer then
    wd = CActions.game:getObjectDataWithObjectType("player_gash_dagger")
    assert(wd ~= nil, "'player_gash_dagger' needs to be defined in the object set")
  else
    wd = CActions.game:getObjectDataWithObjectType("gash_dagger")
    assert(wd ~= nil, "'gash_dagger' needs to be defined in the object set")
  end

  local pos_x = actor.position.x + actor.actorManager.player.targetedOffset.x
  local pos_y = actor.position.y + actor.actorManager.player.targetedOffset.y

  for i, target in ipairs(target_array) do
    if target ~= actor then
      -- Do damage as if it were any other dagger
      local ang = actor.position:angleTo(target.position)
      act.doNotRegainEnergy = true
      CActions.weaponDamage(act, actor, target, wd, ang)
      local dist = CActions.actorManager:getVolumeOfSoundFromActor(actor)
      G_playSFXRSound("hit", dist)
      CActions.game.particleManager:addParticleEffect("stab", actor.drawPosition, ang, nil, wd.sprite)

      if target.actorData.bleedDef >= 100 then
        if actor.isPlayer then
          actor:addText("This foe does not bleed.")
          CActions.game:addRisingTextToActorWithID(target.ID, "No blood!", colourList[WHITE])
        end
      else
        G_playSFXRSound("bloodloss", dist)
        CActions.game.particleManager:addParticleEffect("gash_blood", target.position, 0, nil);

        if actor.isPlayer then
          G_PreRandomFunctionName = "gash: perception check for creating blood phial"
          local r = tools.random()
          local stats = CActions.game:getPlayerStats().currentAttributes
          local f = stats.perception / G_Globals.statSoftCap * 2
          if r < f then
            actor:addObjectToInventory("blood_phial", 1)
            actor:addText("You collect a {col1}Phial of Blood{white}.")
            CActions.game:addRisingTextToActorWithID(target.ID, "Blood collected!", colourList[WHITE])
          else
            actor:addText("You fail to spot suitable blood for collection.")
            CActions.game:addRisingTextToActorWithID(target.ID, "Blood tainted", colourList[WHITE])
          end
        end
      end
      break
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.bloodFeast(act, actor, target_array)
  if target_array == nil or #target_array == 0 then
    if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No target!", colourList[WHITE]) end
    G_playSFXRSound("error")
    return 0,0,0,1
  end

  local wd = CActions.game:getObjectDataWithObjectType("blood_feast_bite")

  for i, target in ipairs(target_array) do
    if target ~= actor then
      local rot_def, mad_def, stun_def, torpor_def, blind_def, bleed_def, flame_def, poison_def
      if target.isPlayer then
        rot_def, mad_def, stun_def, torpor_def, blind_def, bleed_def, flame_def, poison_def = CActions.actorManager.player:getAllStatusEffectDefStats()
      else
        bleed_def = target.bleedDef
      end

      local ang = actor.position:angleTo(target.position)
--        target:alterStatusEffectFractionAndReturnIfAffected("blind",   1000)
      G_playSFXRSound("hit", CActions.actorManager:getVolumeOfSoundFromActor(actor))
      local old_health = target.health
      if wd == nil then
 --       CActions.weaponDamage(act, actor, target, wd, ang) -- MOO find a solution
      else
        CActions.game.particleManager:addParticleEffect("non_slash_weapon", actor.drawPosition, ang, --[[actor]]nil, wd.sprite)
        act.doNotRegainEnergy = true
        CActions.weaponDamage(act, actor, target, wd, ang)

        if actor.isPlayer then
          local amount = math.ceil(old_health - target.health) * G_Globals.damageToBloodFeastMultiplier
          amount = math.lerp(amount, 0, math.min(bleed_def / 100, 1))
          amount = math.ceil(amount * G_Globals.bloodyFeastMultiplier)

          if amount == 0 then
            CActions.game:addRisingTextToActorWithID(actor.ID, "No blood!", colourList[WHITE])
          else
            if G_BloodFeastIsFood then
              CActions.game:alterFood(amount)
              actor:addText("You gain {col2}" .. amount .. "%{white} food.")
            elseif G_BloodFeastIsHealth then
              actor:alterHealthAndDieIfAppropriate(amount, nil, nil, true, false, true)
              actor:addText("You gain {col2}" .. amount .. "{white} health from the blood.")
            end
          end
        end
      end
      break
    end
  end

  G_startScreenShakeTimeAndPower(0.5, 20)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.tunnelingShot(act, actor, target)
  if actor == nil then return end
  if actor.isPlayer == false and target == nil then return end

  local weapon_data = tools.deepcopy(actor:getRangedWeaponData())
  if weapon_data == nil then
    if actor.isPlayer then
      actor.actorManager.game:addText("You need a ranged weapon!")
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No ranged weapon!", colourList[WHITE])
      G_playSFXRSound("error")
      return 0,0,0,1
    end
    return
  end

  if actor.isPlayer then
    local ammo = actor:getAmmoForCurrentRangedWeapon()
    if ammo == nil or ammo <= 0 then
      actor.actorManager.game:addText("You need ammunition for your ranged weapon!")
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No ammunition!", colourList[WHITE])
      G_playSFXRSound("error")
      return
    else
      actor:reduceAmmoForCurrentRangedWeapon()
    end
  end

  if actor:getShieldData() ~= nil then actor.shieldCooldownTime = G_Globals.timeToHideShieldAfterBowFiring end
  local time, cooldown = CActions.performGenericRangedShot(act, actor, target, nil, 0, weapon_data, "rangedDamage", "tunneling_shot", "fire")
  if time == nil and actor.isPlayer then CActions.game:addRisingTextToActorWithID(actor.ID, "Illegal target position!", colourList[WHITE]); G_playSFXRSound("error"); return nil end

--  if actor.isPlayer then
--    weapon_data.durability = math.max(0, weapon_data.durability - weapon_data.rotPerUse) -- Diminish the weapon quality
--  end

  if actor and actor.isPlayer then
    CActions.game.tileScreenManager:setCommotionRadius(0)
  end

  return 0, time, cooldown
end
------------------------------
function CActions.starShot(act, actor, target_array)
  local wd = tools.deepcopy(actor:getRangedWeaponData())
  if wd == nil then
    if actor.isPlayer then
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No ranged weapon!", colourList[WHITE])
    end
    G_playSFXRSound("error")
    return 0,0,0,1
  end

  if actor.isPlayer and actor:getAmmoForCurrentRangedWeapon() < 8 then
    CActions.game:addText("You need more ammo for this!")
    actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "Need 8 ammo!", colourList[WHITE])
    G_playSFXRSound("error")
    return 0,0,0,1
  end

  wd.physicalMeleeDam   = math.ceil(wd.physicalMeleeDam   * G_Globals.starShotMissileMult)
  wd.physicalRangedDam  = math.ceil(wd.physicalRangedDam  * G_Globals.starShotMissileMult)
  wd.magicalMeleeDam    = math.ceil(wd.magicalMeleeDam    * G_Globals.starShotMissileMult)
  wd.magicalRangedDam   = math.ceil(wd.magicalRangedDam   * G_Globals.starShotMissileMult)

  CActions.useParticleAsRangedWeapon(act, actor, nil, "star_shot", wd)
  if actor then actor:reduceAmmoForCurrentRangedWeapon(8) end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("fire", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.curse(act, actor, target_array)
  local effects = {}
  for k, v in pairs(G_Globals.statusNameToStatus) do
    if actor[v] then
      effects[#effects+1] = k
    end
  end

  if #effects == 0 then
    if actor.isPlayer then
      actor:addText("No status changes to power " .. act.name);
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No status changes!", colourList[WHITE])
      G_playSFXRSound("spell_fails")
    end
    return 0,0,0,1
  end

  local enemies = actor:getAllEnemiesInLOSAndSpecifiedRange(5)

  if not enemies or #enemies == 0 then
    if actor.isPlayer then
      actor:addText("No target to " .. act.name);
      G_playSFXRSound("spell_fails")
    end
    return 0,0,0,1
  end

  for _, v in ipairs(effects) do
    -- Cure the caster
--    actor:cureEffect("cure_" .. v)
      actor:alterStatusEffectFractionAndReturnIfAffected(v, -0.25)

    -- And inflict the enemies
    for _, enemy in ipairs(enemies) do
      enemy:alterStatusEffectFractionAndReturnIfAffected(v, 3)
      CActions.game.particleManager:addParticleEffect("polymorph", enemy.position, 0, enemy)
    end
  end

  G_playSFXRSound("cursed")
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.sacrifice(act, actor, target_array)
  local health = actor.health
  health = math.floor(health / 3)
  actor:reduceHealthAndDieIfAppropriate(health, nil, true) -- the TRUE means 'reduce health directly'
  actor:reportDeathIfNecessary("你死於自我犧牲!")

  if actor.isPlayer then
    if health == 0 then
      actor:addText("Your sacrifice is insufficient for the Lady to notice.")
    else
      CActions.game:addText("Your offering of blood is accepted.")
    end
  end

  actor:alterEnergy(health)

  if health > 0 then
    CActions.game.particleManager:addParticleEffect("blood_rise", actor.position, 0, actor)
    CActions.game.particleManager:addParticleEffect("energy",  actor.position, 0, actor)
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("bloodloss", volume)
  G_playSFXRSound("energy_up", volume)

  G_startScreenShakeTimeAndPower(0.5 * volume, 10)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.moonlight(act, actor, target_array)
  G_playSFXRSound("moonlight", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  local creature_name = "moonglow"
  local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
  local moonglow = actor.actorManager:addActor(creature_name, x, y)
  if not moonglow then return 0,0,0,1 end

  moonglow.isTemporary = true -- Does not become a permanent fixture
  moonglow.faction = actor.faction
  moonglow.charmedByID = actor.ID
  if actor.isPlayer then moonglow:setFollowPlayer(true) end
  CActions.game.particleManager:addParticleEffect("bash_circle", moonglow.position, 0, nil)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.retribution(act, actor, target_array)
  if actor.isPlayer then
    actor.powers.retribution = G_Globals.baseRetributionTime
    local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
    G_playSFXRSound("revelation", volume)
  end

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.leapOfFaith(act, actor, target_array)
  local pos_x = actor.position.x + actor.actorManager.player.targetedOffset.x
  local pos_y = actor.position.y + actor.actorManager.player.targetedOffset.y

  if actor.isPlayer == false then
    if actor:canSeeXY(pos_x, pos_y) == false or actor:canJumpToXY(pos_x, pos_y) == false or actor.actorManager:getCreatureAtWorldXY(pos_x, pos_y) then
      return
    end
  end

  CActions.drawParticleTrail(actor.position, CVector(pos_x, pos_y), "line")

  actor:alterStatusEffectFractionAndReturnIfAffected("blind", 1)

  actor:teleportTo(pos_x, pos_y)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("leap_of_faith", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.lifeSight(act, actor, target_array)
  local time_cost_of_casting = CActions.data["life_sight"].timeCost -- Offset the cost of casting
  actor:startLifeSight(G_Globals.baseLifeSightTime + time_cost_of_casting)

  if actor.isPlayer then
    G_playSFXRSound("life_sight", CActions.actorManager:getVolumeOfSoundFromActor(actor))
    actor.actorManager.game.tileScreenManager:addGeometricEffect("lifeSight", actor.position.x, actor.position.y)
    G_startScreenShakeTimeAndPower(0.5, 20)
  end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.consecrate(act, actor, target_array)
  local list = CActions.game.particleManager:getAllParticlesWithName("consecrated")
  for _, v in ipairs(list) do
    CActions.game.particleManager:addParticleEffect("consecrated_end", v.position, 0, nil)
  end

  CActions.game.particleManager:killAllParticlesWithName("consecrated")

  for _, xy in ipairs(tools.around9) do
    local pos = CVector(actor.position.x + xy[1], actor.position.y + xy[2])
    CActions.game.particleManager:addParticleEffect("consecrated", pos, 0, nil)
  end

  G_playSFXRSound("last_rites", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  G_playSFXRSound("last_rites_2", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.conversion(act, actor, target_array)
  local effects = {}
  for k, v in pairs(G_Globals.statusNameToStatus) do
    if actor[v] then
      effects[#effects+1] = k
    end
  end

  if #effects == 0 then
    if actor.isPlayer then
      actor:addText("No status changes to power " .. act.name);
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No status changes!", colourList[WHITE])
      G_playSFXRSound("spell_fails")
    end
    return 0,0,0,1
  end

  for _, v in ipairs(effects) do
    -- Cure the caster
    actor:alterStatusEffectFractionAndReturnIfAffected(v, -0.25)
--    actor:cureEffect("cure_" .. v)
  end

  local power         = #effects
  power               = math.min(power, 8)
  local heal_value    = math.floor(power * (actor.maxHealth / 8))
  local ignore_poise  = true
  local no_death      = false
  local no_energy     = true

  actor:alterHealthAndDieIfAppropriate(heal_value, actor, nil, ignore_poise, no_death, no_energy)

  actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "+" .. heal_value .. " health!", {0,1,0,1})

  if actor.isPlayer then
    CActions.game:addText("Your afflictions heal you for {col1}" .. heal_value .. "{white}!")
  else
    CActions.game:addText(actor:getCapitalisedDisplayName() .. "'s afflictions heal it for  {col1}" .. power .. " {white}!")
  end
  actor.actorManager.game.particleManager:addParticleEffect("healing", actor.position, 0, actor)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  G_playSFXRSound("healing", volume)
  G_playSFXRSound("cursed", volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.purgingCross(act, actor, target_array)
  local closed_doors_block = true
  local breakables_do_not_block = true
  local inner_length = 0
  local outer_length = 5
  local wx = actor.position.x
  local wy = actor.position.y
  local will_be_blocked = not actor.actorManager.player:canFirePastXY(wx, wy, closed_doors_block, breakables_do_not_block)

  if actor and not actor.isPlayer then outer_length = 10 end

  if will_be_blocked then return end

  if inner_length == 0 then inner_length = 1 end -- We don't ever want to do all four directions at distance 0, so we skip the '0' step because it's been done above

  local wd = tools.deepcopy(CActions.game:getObjectDataWithObjectType("purging"))
  for _, dir in ipairs(tools.aroundNESW) do
    for i = inner_length, outer_length do
      local x = wx + dir[1] * i
      local y = wy + dir[2] * i
      will_be_blocked = false
      local affect = false
      if not actor.actorManager.player:canFirePastXY(x, y, closed_doors_block, breakables_do_not_block) and not CActions.game.map:isWalkableSwimmableOrFlyable(x, y) then
        will_be_blocked = true
      end

      affect = not will_be_blocked

      if affect then
        CActions.game:breakCellAtMapXY(x, y, nil)
        CActions.game:emptyContainerAtXY(x, y)
        local target = actor:getKillableEnemyAtWorldXY(x, y)
        if target then
          act.doNotRegainEnergy = true
          if actor.isPlayer then
            local scale = 0.1
            local endurance = math.floor(CActions.game:getPlayerStats().endurance / 5)
            wd.magicalRangedDam = wd.magicalRangedDam + (wd.magicalRangedDam * scale * endurance)
          end
          CActions.weaponDamage(act, actor, target, wd , act.angle)
        end
        CActions.game.particleManager:addParticleEffect("purging",  CVector(x, y), 0, nil)
      end

      if will_be_blocked then
        break
      end
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("slam", volume)
  G_playSFXRSound("barge", volume)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.enemyPurgingCross(act, actor, target_array)
  local closed_doors_block = true
  local breakables_do_not_block = true
  local inner_length = 0
  local outer_length = 5
  local wx = actor.position.x
  local wy = actor.position.y
  local will_be_blocked = not actor:canFirePastXY(wx, wy, closed_doors_block, breakables_do_not_block)

  if actor and not actor.isPlayer then outer_length = 20 end

  if will_be_blocked then return end

  if inner_length == 0 then inner_length = 1 end -- We don't ever want to do all four directions at distance 0, so we skip the '0' step because it's been done above

  local wd = CActions.game:getObjectDataWithObjectType("enemy_purging")
  for _, dir in ipairs(tools.aroundNESW) do
    for i = inner_length, outer_length do
      local x = wx + dir[1] * i
      local y = wy + dir[2] * i
      will_be_blocked  = false
      local affect        = false
      if not actor.actorManager.player:canFirePastXY(x, y, closed_doors_block, breakables_do_not_block) and not CActions.game.map:isWalkableSwimmableOrFlyable(x, y) then
        will_be_blocked = true
      end

      affect = not will_be_blocked

      if affect then
        CActions.game:breakCellAtMapXY(x, y, nil)
        CActions.game:emptyContainerAtXY(x, y)

        local target = actor:getKillableEnemyAtWorldXY(x, y)
        if target then
          act.doNotRegainEnergy = true
          CActions.weaponDamage(act, actor, target, wd , act.angle)
        end
        CActions.game.particleManager:addParticleEffect("purging",  CVector(x, y), 0, nil)
      end

      if will_be_blocked then
        break
      end
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("slam", volume)
  G_playSFXRSound("barge", volume)

  return CActions.endAction(act, actor)
end


------------------------------
function CActions.summonAngel(act, actor, target_array)
  local creature_name = "angel"
  local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
  if x == nil or y == nil then
    if actor and actor.isPlayer then
      actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No room to summon!", colourList[WHITE])
      G_playSFXRSound("error")
      return 0,0,0,1
    end
  end

  local angel = nil
  local angels = CActions.actorManager:getActiveActorsWithActorType(creature_name)
  if #angels > 0 then
    for _, v in ipairs(angels) do
      if v.charmedByID == actor.ID then
        angel = v
        angel:teleportTo(x, y, true)
        angel:setHealth(v.maxHealth)
        angel.energy = v.maxEnergy
        angel:chooseEnemyTargetAndReturnIfVisible()
        break
      end
    end
  else
    angel = actor.actorManager:addActor(creature_name, x, y)
    if angel then
      angel.faction = actor.faction -- Stops the player hitting the wolf
      angel.charmedByID = actor.ID
      angel.availableTime = G_Globals.summonLagTurns -- Stop summons from immediately acting
      angel:chooseEnemyTargetAndReturnIfVisible()

      if actor.isPlayer then angel:setFollowPlayer(true) end
      angel.dieOnFunctionType     = "didCharmerAttackSomething"
      angel.dieOnFunctionMessage  = "The {col1}Angel{white} does not appreciate your violence."
      angel.isTemporary = true -- Does not become a permanent fixture
    end
  end

  if not angel then return 0,0,0,1 end
  CActions.game.particleManager:addParticleEffect("bash_circle", angel.position, 0, nil)

  local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("summon_angel", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Other actions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- THIS IS NOT A STANDARD ACTION. IT DOES NOT RETURN THE TIME TAKEN etc.
-- IT IS A SUPPORT FUNCTION ONLY
function CActions.summonCreaturesAndReturnActorArray(act, actor, creature_name, min, max, force_faction, charm, is_following_player)
  local summons = {}
  if charm ~= false then charm = true end
  if is_following_player ~= false then is_following_player = true end
  if actor == nil then return end
  local count = max
  if not actor.isPlayer then
    local c = actor:findCountOfLivingCreaturesOfTypeIHaveSummoned(creature_name)
    count = count - c
    if count == 0 then -- Already summoned max amount
      return nil
    end
  end

  count = math.min(min, count)

  for _ = 1, count do
    local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
    if x == nil or y == nil then break end

    local new_creature= CActions.createCreatureXY(actor, creature_name, x, y)
    summons[#summons + 1] = new_creature
    if not new_creature then error("Could not summon new_creature") end
    if force_faction then new_creature.faction = force_faction end
    if actor.isPlayer and not is_following_player then new_creature:setFollowPlayer(false) end
    if not charm then new_creature.charmedByID = nil end
    CActions.game.particleManager:addParticleEffect("bash_circle", new_creature.position, 0, nil)
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("summon_angel", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return summons
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.summonCreature(act, actor, creature_name, min, max, force_faction, charm, is_following_player)
  local summons = CActions.summonCreaturesAndReturnActorArray(act, actor, creature_name, min, max, force_faction, charm, is_following_player)

  if summons then
    for _, v in ipairs(summons) do
      CActions.actorManager:updateActorSubChunkNeighbourArray(v)
      v:chooseEnemyTargetAndReturnIfVisible()
    end
  end
  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.summonBeetles(act, actor, target_array)
  local creatures = {"beetle", "beetle", "beetle", "beetle", "beetle", "large_beetle", "large_beetle", "albino_beetle"}
  local creature = tools.getRandomArrayEntryUsingToolRandom(creatures)

  if CActions.game.currentWorldName == "firstDungeon-01" and creature == "albino_beetle" then
    creature = "large_beetle"
  end

  local min = 2
  local max = 4
  if creature == "albino_beetle" then min = 1; max = 1 end

  return CActions.summonCreature(act, actor, creature, min, max)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.summonHornets(act, actor, target_array)
  if CActions.actorManager:isMonsterCountMaxedOut() then return end
  local creatures = {"hornets", "hornets", "hornets", "hornets", "hornets", "queen_hornet"}
  local creature = tools.getRandomArrayEntryUsingToolRandom(creatures)

  local min = 2
  local max = 4
  if creature == "queen_hornet" then min = 1; max = 1 end

  return CActions.summonCreature(act, actor, creature, min, max)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.summonConstructs(act, actor, target_array)
  local creatures = {"minor_construct", "minor_construct", "minor_construct", "minor_construct", "flying_construct"}
  local creature = tools.getRandomArrayEntryUsingToolRandom(creatures)

  local min = 2
  local max = 4

  return CActions.summonCreature(act, actor, creature, min, max)
end


------------------------------
function CActions.summonBlades(act, actor, target_array)
  return CActions.summonCreature(act, actor, "spectral_blade", 2, 4)
end

------------------------------
function CActions.summonBlindwolves(act, actor, target_array)
  return CActions.summonCreature(act, actor, "blindwolf", 1, 3)
end

------------------------------
function CActions.summonSkull(act, actor, target_array)
  return CActions.summonCreature(act, actor, "flaming_skull", 1, 1)
end

------------------------------
function CActions.summonCorpselight(act, actor, target_array)
  return CActions.summonCreature(act, actor, "corpselight", 1, 1)
end
------------------------------
local BRAMBLE_SPAWN_PROXIMITY = 1
function CActions.summonBrambles(act, actor, target)
  local creature = "bramble"
  local list = CActions.actorManager:getActorsWithActorType(creature)

  if list and #list > 10 then
    return 0,0,0,1
  end

  local sprouts = actor:summonCreaturesAheadOfActor({creature}, target, BRAMBLE_SPAWN_PROXIMITY, {"mushrooms", "long_grass", "grass", "bushes", "path", "swamp", "floor", "tileDiamond", "tileSquare", "tileSqueak", "woodFloor", "rottenFloor", "rockFloor", "junk", "bones", "bridge", "doorOpen", "gateOpen", "doorBroken", "gateBroken", "chains"})
--  actor:drawLineEffectToActorsInList(sprouts)
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.summonBrambles2(act, actor, target)
  local creature = "bramble"
  local list = CActions.actorManager:getActorsWithActorType(creature)

  if list and #list > 10 then
    return 0,0,0,1
  end

  local sprouts = actor:summonCreaturesNearActor({"bramble", "bramble", "bramble", "bramble", "bramble"}, target, 3, {"mushrooms", "long_grass", "grass", "bushes", "path", "swamp", "floor", "tileDiamond", "tileSquare", "tileSqueak", "woodFloor", "rottenFloor", "rockFloor", "junk", "bones", "bridge", "doorOpen", "gateOpen", "doorBroken", "gateBroken", "chains", "deadEmbers"})
  --actor:drawLineEffectToActorsInList(sprouts)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.summonPirates(act, actor, target)
  local creature_list = {"bandit_mage", "bandit_assassin", "bandit_sniper"}
  local summon_list = {}

  local list = CActions.actorManager.player:getAllEnemies()

  for i = 1, 2-#list+1 do -- Keep the number of summons up
    summon_list[i] = tools.getRandomArrayEntryUsingToolRandom(creature_list)
  end

  actor:summonCreaturesNearActor(summon_list, actor, 1, nil)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.fireBomb(act, actor, target)
  if target == nil then
    return 0,0,0
  end

  CActions.game.particleManager:addParticleEffect("firebomb", target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.rotBomb(act, actor, target)
  if target == nil then
    return 0,0,0
  end

  CActions.game.particleManager:addParticleEffect("rotbomb", target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.blindBomb(act, actor, target)
  if target == nil then
    return 0,0,0
  end

  CActions.game.particleManager:addParticleEffect("blindbomb", target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.anvilBomb(act, actor, target)
  if target == nil then
    return 0,0,0
  end
  G_playSFXRSound("anvil_fall")
  CActions.game.particleManager:addParticleEffect("anvilbomb", target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.fireCross(act, actor, target)
  if target == nil then
    return 0,0,0
  end

  CActions.game.particleManager:addParticleEffect("firecross",  target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.rotCross(act, actor, target)
  if target == nil then
    return 0,0,0
  end

  CActions.game.particleManager:addParticleEffect("rotcross", target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.blindCross(act, actor, target)
  if target == nil then
    return 0,0,0
  end

  CActions.game.particleManager:addParticleEffect("blindcross",  target.position, 0, nil)--self.actorManager.player)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.gaze(actor, label, look, length)
  local target = actor.target
  if target == nil or not actor.canSeeTarget then return false end

  if not CActions.game:isWorldOutside() then
    if target.isPlayer then CActions.game:addText("The " .. actor:getCapitalisedDisplayName() .. " {col1}stares {white}at you!")
    else CActions.game:addText("The " .. actor:getCapitalisedDisplayName() .. " {col1}stares {white}at " .. target:getCapitalisedDisplayName() .. "!") end
  end

  local max_length = length or 5
  CActions.game.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength(label, look, actor, target, max_length)
  return true
end

------------------------------
function CActions.grappleLink(act, actor, target)
  -- Move as well as do this
  if not actor.isPlayer and CActions.game:isWorldOutside() and actor.isSailing and actor:isSurroundedByTile("sea") then
    actor:moveOrMelee(actor:getSailVectorBasedOnFacingAndWindDirection())
  end

  if not target.isPlayer or CActions.gaze(actor, "grappleLink", "grappleLink", 4) == false then return 0,0,0,1 end

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.flameGaze(act, actor, target)
  if CActions.gaze(actor, "flameGazeLink", "flameGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.rotGaze(act, actor, target)
  if CActions.gaze(actor, "rotGazeLink", "rotGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.blindGaze(act, actor, target)
   if CActions.gaze(actor, "blindGazeLink", "blindGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.madGaze(act, actor, target)
  if CActions.gaze(actor, "madGazeLink", "madGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.torporGaze(act, actor, target)
  if CActions.gaze(actor, "torporGazeLink", "torporGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.bleedGaze(act, actor, target)
  if CActions.gaze(actor, "bleedGazeLink", "bleedGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.stunGaze(act, actor, target)
  if CActions.gaze(actor, "stunGazeLink", "stunGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.poisonGaze(act, actor, target)
  if CActions.gaze(actor, "poisonGazeLink", "poisonGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.deathGaze(act, actor, target)
  if CActions.gaze(actor, "deathGazeLink", "deathGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.negateGaze(act, actor, target)
  if CActions.gaze(actor, "negateGazeLink", "negateGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.drainGaze(act, actor, list)
  local max_length = 5
  local added = false

  if list and #list > 0 then
    for _, target in ipairs(list) do
      if target then
        CActions.game.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength("drainGazeLink", "drainGazeLink", actor, target, max_length)
        added = true
      end
    end
  end

  if added then
    return CActions.endAction(act, actor)
  end

  return 0,0,0,1
end

------------------------------
------------------------------
function CActions.unblockedFlameGaze(act, actor, target)
  if CActions.unblockedGaze(actor, "unblockedFlameGazeLink", "unblockedFlameGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedRotGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedRotGazeLink", "unblockedRotGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedBlindGaze(act, actor, target)
   if CActions.gaze(actor, "unblockedBlindGazeLink", "unblockedBlindGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedMadGaze(act, actor, target)
  if CActions.gaze(actor, "madGazeLink", "madGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedTorporGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedTorporGazeLink", "unblockedTorporGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedBleedGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedBleedGazeLink", "unblockedBleedGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedStunGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedStunGazeLink", "unblockedStunGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end
------------------------------
function CActions.unblockedPoisonGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedPoisonGazeLink", "unblockedPoisonGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedDeathGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedDeathGazeLink", "unblockedDeathGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.unblockedNegateGaze(act, actor, target)
  if CActions.gaze(actor, "unblockedNegateGazeLink", "unblockedNegateGazeLink") == false then return 0,0,0,1 end
  return CActions.endAction(act, actor)
end



----------------------------------------------------------------------------------------------------------------------------
function CActions.unblockedDrainGaze(act, actor, list)
  local max_length = 5
  local added = false

  if list and #list > 0 then
    for _, target in ipairs(list) do
      if target then
        CActions.game.tileScreenManager:addLinkWithLabelTypeStartActorEndActorAndLength("unblockedDrainGazeLink", "unblockedDrainGazeLink", actor, target, max_length)
        added = true
      end
    end
  end

  if added then
    return CActions.endAction(act, actor)
  end

  return 0,0,0,1
end

------------------------------------------------------------------------------------------------------------------------
function CActions.singSong(actor, effect)
  local fade_dist = 16
  local allies = CActions.actorManager:getAllCreaturesWithFaction("player")
  local value = G_Globals.songStatusEffectStrength[effect]
  assert(value, 'SingSong action needs an entry for songStatusEffectStrength["' .. effect .. '"]in the globals.lua file.')

  local affected_player = false
  for _, v in ipairs(allies) do
    if not v.isDeaf and v:getDistanceToActor(actor) < fade_dist then
      if v.isPlayer then
        affected_player = true
      end
      v:alterStatusEffectFractionAndReturnIfAffected(effect, value)
    end
  end

  local dist = CActions.actorManager.player:getDistanceToActor(actor)
  local cause = G_Globals.songs[effect] or "sixpence"
  local p = love.math.random(5)

  local text = ""
  if not G_PlayerDeaf then
    if actor:getIsVisibleToPlayer()then
      text = "The maiden sings " .. cause .. "!"
      G_playSound("song_" .. p, 1, 0.4)
    elseif dist < 16 then
      G_playSound("song_" .. p, 1, 0.2)
      text = "You hear " .. cause .. "!"
    else
      G_playSound("song_" .. p, 1, 0.1)
      text = "You hear echoes of " .. cause .. "!"
    end

    if affected_player then
      CActions.game:addCorruptionEffect()
    end

    if CActions.game:getMostRecentText() ~= text then
     CActions.game:addText(text)
    end

    local notes = {"la", "va", "de", "sa", "fi", "ka", "te", "pa", "na", "bi", "ru"}
    local note = tools.getRandomArrayEntryUsingToolRandom(notes)
    CActions.game:addRisingTextToActorWithID(actor.ID, "-" .. note .. "-", colourList[WHITE])
  end
end

------------------------------------------------------------------------------------------------------------------------
function CActions.flameSong(act, actor, target)
  CActions.singSong(actor, "flame")
  return CActions.endAction(act, actor)
end
------------------------------------------------------------------------------------------------------------------------
function CActions.rotSong(act, actor, target)
  CActions.singSong(actor, "rot")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.blindSong(act, actor, target)
  CActions.singSong(actor, "blind")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.madSong(act, actor, target)
  CActions.singSong(actor, "mad")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.torporSong(act, actor, target)
  CActions.singSong(actor, "torpor")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.bleedSong(act, actor, target)
  CActions.singSong(actor, "bleed")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.stunSong(act, actor, target)
  CActions.singSong(actor, "stun")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.poisonSong(act, actor, target)
  CActions.singSong(actor, "poison")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.deathSong(act, actor, target)
  CActions.singSong(actor, "deathly")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.negateSong(act, actor, target)
  CActions.singSong(actor, "negation")
  return CActions.endAction(act, actor)
end

------------------------------------------------------------------------------------------------------------------------
function CActions.snuffLights(act, actor, target)
  local r = act.radius

  local map =  CActions.game.map
  for y = actor.position.y - r, actor.position.y + r do
    for x = actor.position.x - r, actor.position.x + r do
      if map:isPositionInMapXYZeroIndexed(x, y) then
        local cell_data = map:getCellDataAtMapXYZeroIndexed(x, y)
        if CCellData.isLightSource[cell_data.root] then
          local doused = CCellData.cellChange[cell_data.root]
          if doused and actor:canSeeXY(x, y) then
            map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, doused)
            CActions.game.particleManager:addParticleEffect("smoke", CVector(x, y))
          end
        end
      end
    end
  end

  actor.actorManager.game.tileScreenManager:addGeometricEffect("snuff", actor.position.x, actor.position.y, r)

  return CActions.endAction(act, actor)
end

------------------------------
function CActions.summonMinorConstruct(act, actor, target_array)
  local creature_name = "minor_construct_ally"
  local x, y = actor.actorManager:findNearbyWorldXYForCreatureWithName(creature_name, actor.position.x, actor.position.y)
  if x == nil or y == nil then
    if actor then actor.actorManager.game:addRisingTextToActorWithID(actor.ID, "No room!", colourList[WHITE]) end
    G_playSFXRSound("error")
  end

  local construct = CActions.createCreatureXY(actor, creature_name, x, y)
  CActions.game.particleManager:addParticleEffect("bash_circle", construct.position, 0, nil)
  local volume =  CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("summon_angel", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end

------------------------------
function CActions.dust(act, actor, target_array)
  local pos_x = actor.position.x + actor.actorManager.player.targetedOffset.x
  local pos_y = actor.position.y + actor.actorManager.player.targetedOffset.y

  local closed_doors_block = true
  if actor:canSeeXY(pos_x, pos_y) == false or actor:canTraverseWorldXY(pos_x, pos_y, closed_doors_block) == false then
     CActions.game:addText("No room at target position!"); G_playSFXRSound("error");
    return
  end

  actor.actorManager.game.forceFOVRecalculation = true

  local positions = CActions.game:getOffsetPositionsWithinRadius(act.radius)
  for _, v in ipairs(positions) do
    CActions.game.particleManager:addParticleEffect("dust", CVector(pos_x + v[1], pos_y + v[2]), 0, nil)
  end

  local wd = CActions.game:getObjectDataWithObjectType("torpor_element")
  if target_array ~= nil and #target_array ~= 0 then
    for i, target in ipairs(target_array) do
      if target ~= actor then
        act.doNotRegainEnergy = true
        CActions.weaponDamage(act, actor, target, wd, 0)
      end
    end
  end

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("dust", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  return CActions.endAction(act, actor)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.goAway(act, actor, target_array)
  actor.isAway = true

  -- Stops things that leave continuing to bleed etc.
  actor:cureAll()
  CActions.game.tileScreenManager:killLinksWithActor(actor)
  actor:updateStatusEffects(0)

  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("summon_angel", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)

  CActions.drawParticleTrail(actor.position, actor.position + CVector(0, -10), "line")

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.comeBack(act, actor, target_array)
  local x, y = CActions.actorManager:findNearbyWorldXYForActor(actor, actor.position.x, actor.position.y)

  if x == nil or y == nil then
    actor:kill()
    LogInfo("Actor could not find a position to Come Back to")
    return
  end

  CActions.actorManager:killAllActorsOfType("bloodstone")
  CActions.actorManager:killAllActorsOfType("moonglow")

  CActions.game.tileScreenManager:addGeometricEffect("clear", actor.position.x, actor.position.y)

  actor.isAway = false
  actor:forceToXY(x, y)
  local volume = CActions.actorManager:getVolumeOfSoundFromActor(actor)
  G_playSFXRSound("summon_angel", volume)
  G_startScreenShakeTimeAndPower(0.5, 20 * volume)
  CActions.drawParticleTrail(actor.position + CVector(0, -10), actor.position, "line")

  if actor.faction == "enemy" then
    actor:forceTarget(CActions.actorManager.player)
  end

  actor.availableTime = 24 -- Force into action!

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
-- Actions used by other actions
----------------------------------------------------------------------------------------------------------------------------
function CActions.recoil(act, actor)
  actor:setRecoilTime(12)
  G_playSFXRSound("hit", CActions.actorManager:getVolumeOfSoundFromActor(actor))

--[[ If the actor hit a player, delay so the enemy can recoil and reposte
  if actor.isPlayer then
    actor.actorManager.game:addRunningTime(4)--act.timeCost)
  end]]

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.dodge(act, actor, attacker)
  actor:setDodgeTime(10) --act.timeCost) -- The visuals of the dodge

  if actor.position.y == attacker.position.y then
    actor.dodgeDir = 0 -- Always do a vertical jump if side by side
  else
    actor.dodgeDir = love.math.random(2) -- otherwise pick a sideways dodge
  end

  return CActions.endAction(act, actor)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.swapItem(act, actor, id, other_item)
  local data          = actor.inventory[id]
  if actor and actor.isPlayer then
    CActions.game:getInventoryPanel():reduceInventoryItemWithID(id)
    -- NOTE:Identifaction sometimes does not happen until after the object's 'pendingAction' has been done
    CActions.game:increaseIdentification(data)
    local new_id = actor:addObjectToInventory(other_item)
    local new_item = actor:getInventoryItemWithID(new_id)
    local new_name = CActions.game:getModifiedObjectName(new_item)
    local indefinite_article = "a"
    if tools.isFirstLetterVowel(new_name) then indefinite_article = "an" end
    CActions.game:openAlertBox("The " .. CActions.game:getModifiedObjectName(data) .. " becomes " ..  indefinite_article.. " " .. new_name .. ".")
  end

  actor.actorManager.game.forceFOVRecalculation = true

  return 0, act.timeCost
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.use(act, actor, id)
  local data = actor.inventory[id]
  local action_performed = false

  if data.reqID and not CActions.game:isObjectDataIdentified(data) then
    CActions.game:openAlertBox("You need to use a {col1}Rosetta{white} to divine this item's use!", nil, nil, 300)
    G_playSFXRSound("error")
    return
  end

  if data.durability <= 0 then
    CActions.game:addRisingTextToActorWithID(actor.ID, "Item is broken!", colourList[WHITE])
    G_playSFXRSound("error")
    return
  end

  if data.destroyOnUse then
    G_playSFXRSound("use", CActions.actorManager:getVolumeOfSoundFromActor(actor))
  end

  --------------
  -- Reset the commotion, because this action is almost certainly silent
  if actor and actor.isPlayer then
    CActions.game.tileScreenManager:setCommotionRadius(0)
  end
  ---------------
  if data.use == "base" then
    actor:addText("You drink the {col2}" .. CActions.game:getInventoryObjectName(data.ID) .. "{white}.")
  elseif data.use == "dry" then
    actor:addText("You wipe yourself off.")
  elseif data.use then
    local link = " the "
    if not data.isDefiniteArticle then
      link = " "
    end
    actor:addText("You " .. data.use .. link .. "{col2}" .. CActions.game:getInventoryObjectName(data.ID) .. "{white}.")
  end
  --Deal with identification
  local process_identification = true
  local skill = data.useFX1
  local d     = CActions.actorManager.actionClass:getActionDataWithName(skill)

  local is_outside = CActions.game:isWorldOutside()

  if actor and actor.isPlayer and d and d.targetingType then
    if (d.canUseInOverworld or not is_outside) or (is_outside and d.canUseAsShip and actor.isSailing) then
      process_identification = false -- delay identification until the object has successfully been used
      CActions.game:playerInitiatingAction(skill, nil, data)
      action_performed = true
    end
  end

  if data.use == "complete" then
    if CActions.game.map:createCamp(actor.position.x, actor.position.y) then
      local inv_panel       = CActions.game:getInventoryPanel()
      local resource        = inv_panel:getObjectFromObjectType(data.useFX2)
      assert(resource,      "Completion requires a resource to be defined in the object data's useFX2 field. This has none.")
      local amount_needed   = inv_panel:getAmountOfItemNeededToCompleteObjectData(data)
      inv_panel:reduceInventoryItemWithID(resource.ID, amount_needed)
    end
  end

  if data.use == "repair" then
    actor:addObjectToInventory(data.useFX1)
    local inv_panel       = CActions.game:getInventoryPanel()
    local resource        = inv_panel:getObjectFromObjectType(data.useFX2)
    assert(resource,      "Repairs require a resource to be defined in the object data's useFX2 field. This has none.")
    local amount_needed, raw_amount = inv_panel:getAmountOfItemNeededToRepairObjectData(data)

    inv_panel:reduceInventoryItemWithID(resource.ID, amount_needed)
    CActions.game:processAchievement("repair", 1)
  end

  if data.use == "brew" then
    local inv_panel       = CActions.game:getInventoryPanel()
    local resource        = inv_panel:getObjectFromObjectType(data.useFX2)
    assert(resource,      "Brewing require a resource to be defined in the object data's useFX2 field. This has none.")
    local amount_needed, raw   = inv_panel:getAmountOfItemNeededToBrewObjectData(data)
    inv_panel:reduceInventoryItemWithID(resource.ID, amount_needed)
  end

  if data.useFX1 == "repair_ship" then actor:alterHealthAndDieIfAppropriate(data.useVar1); CActions.game.particleManager:addParticleEffect("healing", actor.position, 0, actor) end
  if data.useFX1 == "reveal_henge" then CActions.game:revealHenge() end
  if data.useFX1 == "reveal_ruin" then CActions.game:revealRuin(data.useVar1) end
  if data.useFX1 == "reveal_herb" then CActions.game:revealHerb(data.useVar1) end

  if data.useFX1 == "find_nearest_god_name"        then
    CActions.game:ringGodfinderBell()
  end

  if data.useFX1 == "heal" then actor:alterHealthAndDieIfAppropriate(data.useVar1); CActions.game.particleManager:addParticleEffect("healing", actor.position, 0, actor) end
  if data.useFX2 == "heal" then actor:alterHealthAndDieIfAppropriate(data.useVar2); CActions.game.particleManager:addParticleEffect("healing", actor.position, 0, actor)  end
  if data.useFX1 == "poise" then actor:alterPoise(data.useVar1); CActions.game.particleManager:addParticleEffect("healing", actor.position, 0, actor) end
  if data.useFX2 == "poise" then actor:alterPoise(data.useVar2); CActions.game.particleManager:addParticleEffect("healing", actor.position, 0, actor)  end
  if data.useFX1 == "energy" then actor:alterEnergy(data.useVar1); CActions.game.particleManager:addParticleEffect("energy", actor.position, 0, actor) end
  if data.useFX2 == "energy" then actor:alterEnergy(data.useVar2); CActions.game.particleManager:addParticleEffect("energy", actor.position, 0, actor) end

  if data.useFX1 == "feed" then CActions.game:alterFood(data.useVar1); CActions.game:increasePlayerFunStat("foodEaten", 1) end
  if data.useFX2 == "feed" then CActions.game:alterFood(data.useVar2); CActions.game:increasePlayerFunStat("foodEaten", 1) end

  if data.useFX1 == "oil" then CActions.game:alterAmberbane(data.useVar1) end
  if data.useFX2 == "oil" then CActions.game:alterAmberbane(data.useVar2) end

  G_PreRandomFunctionName = "use: rot amount in food"
  if data.useFX1 == "feed" and data.useFX2 == "rot" then actor:alterStatusEffectFractionAndReturnIfAffected("rot", data.useVar2 + tools.random() * (data.useVar3 - data.useVar2)) end

  if data.useFX1 == "rise"      or data.useFX2 == "rise"        then CActions.game:fnRise() end

--[[  if data.category == "scroll" then
-   if data.useFX1 == "bounty"        or data.useFX2 == "bounty"          then CActions.game:fnBounty() end
    if data.useFX1 == "gifting"       or data.useFX2 == "gifting"         then CActions.game:fnGifting() end
    if data.useFX1 == "torpor"        or data.useFX2 == "torpor"          then CActions.game:fnTorpor() end
    if data.useFX1 == "blinding"      or data.useFX2 == "blinding"        then CActions.game:fnBlinding() end
    if data.useFX1 == "negation"      or data.useFX2 == "negation"        then CActions.game:fnNegation() end
    if data.useFX1 == "chaos"         or data.useFX2 == "chaos"           then CActions.game:fnChaos() end
    if data.useFX1 == "quake"         or data.useFX2 == "quake"           then CActions.game:fnQuake() end
    if data.useFX1 == "chickens"      or data.useFX2 == "chickens"        then CActions.game:fnChickens() end
    if data.useFX1 == "rise"          or data.useFX2 == "rise"            then CActions.game:fnRise() end
    if data.useFX1 == "fall"          or data.useFX2 == "fall"            then CActions.game:fnDescend() end
    if data.useFX1 == "amber"         or data.useFX2 == "amber"           then CActions.game:fnAmberActor(actor) end
    if data.useFX1 == "flame"         or data.useFX2 == "flame"           then CActions.game:fnFlameActor(actor) end
    if data.useFX1 == "teleport"      or data.useFX2 == "teleport"        then CActions.game:fnTeleport() end
  end]]

  if data.useFX1 == "map"       or data.useFX2 == "map"         then if actor.isPlayer then CActions.game:fnMap()                       end end
  if data.useFX1 == "emp"       or data.useFX2 == "emp"         then if actor.isPlayer then CActions.game:fnEMP() end end

  if data.useFX1 == "healing_stone" or data.useFX2 == "healing_stone"   then if actor.isPlayer then CActions.game:fnHealingStone()                       end end

  if data.useFX1 == "warp"      or data.useFX2 == "warp"        then if actor.isPlayer then CActions.game:warpToMainCity()                 end end
  if data.useFX1 == "backtrack" or data.useFX2 == "backtrack"   then if actor.isPlayer then CActions.game:teleportToBacktrackPosition() end end
  if data.useFX1 == "poison"  then actor:poisonMe() elseif data.useFX1 == "feed" and data.useFX2 == "poison" then
    if CActions.game:isDedicatedToGod("ladyOfTheSanguineMoon") then
      actor:say("Yummy!")
      CActions.game:addText("It tastes great!")
    else
      actor:say("Bleargh!")
      CActions.game:addText("It's disgusting!")
      actor:poisonMe()
    end
  end

  if data.useFX1 == "identify"  or data.useFX2 == "identify"  then
    if actor.isPlayer then
      CActions.game:beginIdentificationWithObject(data)
    end
  end

  if data.useFX1 ~= "feed" then -- Food is not a 'curative'
    -- Deal with cure_all
    if data.useFX1 == "cure_all" then
      if actor:cureAll() then
        actor:addText("You are cured of all afflictions!")
      else
        actor:addText("The " .. data.category .. " has no effect.")
        process_identification = false
      end
    end

  -- Deal with all curative items
    if G_Globals.cureText[data.useFX1] then
      if actor:cureEffect(data.useFX1) == false then
        actor:addText("The " .. data.category .. " has no effect.")
        process_identification = false
      end
    elseif data.use == "drink" or data.use == "apply" then
      if G_Globals.statusNameToDescription[data.useFX1] then
        actor:alterStatusEffectFractionAndReturnIfAffected(data.useFX1, 1)
      end
    end
  end

  -- Make potions increase torpor when consumed
  if data.use == "drink" or data.use == "take" then
    if data.objectType == "potion_cure_torpor" then
      actor:alterStatusEffectFractionAndReturnIfAffected("poison", G_Globals.torporCurePotionPoisonFraction)
    else
      actor:alterStatusEffectFractionAndReturnIfAffected("torpor", G_Globals.potionTorporFraction)
    end
  end

  if data.use == "drink" and data.name ~= "potion_water" then
    CActions.game:increasePlayerFunStat("potionsDrunk", 1)
  end

  if data.use == "offer" then
    CActions.game:increasePlayerFunStat("iconsBurned", 1)
  end

  -- End: Deal with all curative items

  local tool_use_succeeded = nil
  if not action_performed and (data.category == "tool" or data.category == "oil") then
    if actor and actor.isPlayer then
      local d = CActions.actorManager.actionClass:getActionDataWithName(data.useFX1)
      if d then
        if not d.canUseInOverworld and CActions.game:isWorldOutside() then
          CActions.game.alertBox:setActive("You cannot use this in the Overworld Map!", nil, nil, 380)
          return
        end

        if d.func then
          local ret = d.func(d, actor, data)
          if ret == false then
            tool_use_succeeded = false
          end
        end
      end
    end
  end

  if actor.isPlayer then
    if data.destroyOnUse and tool_use_succeeded ~= false then
      CActions.game:getInventoryPanel():reduceInventoryItemWithID(id)
    end

    -- NOTE:Identifaction sometimes does not happen until after the object's 'pendingAction' has been done
    if process_identification then
      CActions.game:increaseIdentification(data)
      actor:reportTaboos(data)
      if data.durability > 0 then
        actor:deteriorateItem(data)
      end
    end
  end

  actor.actorManager.game.forceFOVRecalculation = true

  return 0, act.timeCost
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.unlockLockedChests()
  local map = CActions.game.map

  for y = 0, map.height do
    for x = 0, map.width do
      local root = map:getRootAtMapXYZeroIndexed(x, y)
      if root == "chestLocked" then
        map:setCellRootAndNeighboursAtMapXYZeroIndexed(x, y, "chestClosed")
        G_playSFXRSound("unlock")
        CActions.game:addText("You hear a chest unlock nearby!")
      end
    end
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.combatZoom(act, actor, target)
  CActions.game:getPlayerStats().playerInitiatedBattle = actor.isPlayer

  local diff = actor.position - target.position
  local dir = tools.getNESWDirFromXY(diff.x, diff.y)

  -- Record these so we can show ships sinking when scuppered
  CActions.game:getPlayerStats().lastEnemyCombatZoomX   = target.position.x + diff.x
  CActions.game:getPlayerStats().lastEnemyCombatZoomY   = target.position.y + diff.y

  if actor.isPlayer then
    CActions.game:getPlayerStats().lastEnemyCombatZoomX = actor.position.x - diff.x
    CActions.game:getPlayerStats().lastEnemyCombatZoomY = actor.position.y - diff.y
  end

  CActions.game:getPlayerStats().lastEnemyCombatActorType = target.actorType
  if target.isPlayer then CActions.game:getPlayerStats().lastEnemyCombatActorType = actor.actorType end

  -- Deal with creatures attacking allies in the overworld
  if not actor.isPlayer and not target.isPlayer then
    if actor.actorType == "trader_outside" then -- Do nothing
      return 0, 24, 0 -- Just wait it out
    end

    if actor.actorType == "ship_trader" then
      return 0, 24, 0
    end

    ---------------------------------------------
    -- Pirates board the player-owned ship!
    if actor.isShip then
      if target then
        if target.actorType == "ship_player"  then
          if target.isBeingBoarded ~= true then
            actor:addText("Pirates board your unoccupied ship!")
            target.isBeingBoarded = true
            actor.fleeFraction = 1
          end
          -- Flag the player ship as 'boarded but docked'.
          -- The next time they move into it, they will zoom and be given random combat with pirates
--[[          print("SHIP STOLEN!")
          actor:addText("Pirates commandeer your abandoned ship!")
          target:copyFromActor(actor) -- Copy the actor's details from another actor
          return 0, 24, 0
        elseif target.actorType == "ship_trader" then
          if target.health < target.maxHealth * gGlobals.boardingHealthFraction then
            target:copyFromActor(actor) -- Copy the actor's details from another actor
          end
        end]]
        end
      end
      return 0, 24, 0
    end
   -- End Pirates Boarding -------------------------------------------

    -- Don't attack a trader going into or out of a safe place
    if actor.actorManager.map:isCellSafeFromAttackWorldXYZeroIndexed(target.position.x, target.position.y) then
      return 0, 12, 0
    end

    return 0, 24, 0
  end

  if CActions.game:isWorldOutside() and actor.isShip and target then
    if not target.isSailing then -- Is this creature a ship trying to attack a land-creature?
      return 0, 24, 0
    end

    if target.isShip and not actor.isGrappled and target.isGrappled then -- Only allow ship-boarding with grappled crews
      return 0, 24, 0
    end
  end

  ----------- Normal combat zoom
  local dead_thing = actor -- <--- Thing we intend to remove when leaving the level
  local x = target.position.x
  local y = target.position.y

  if actor.isPlayer then
    -- Don't start a battle on an illegal location
    local closed_doors_block = true

    if (not target.isShip and not actor:canTraverseWorldXY(x, y, closed_doors_block)) then
      return 0, 24, 0 -- Just wait it out
    end

    dead_thing = target
    dir = tools.getNESWDirFromXY(-diff.x, -diff.y)
  end

  if not target.isBeingBoarded and target.isSailing and not actor.isSailing and not actor.isFlying and not actor.isSwimming then
    return 0, 24, 0 -- Just wait it out
  end

  -- Don't allow battles on places like henges
  if target and target.isPlayer and actor.actorManager.map:isCellSafeFromAttackWorldXYZeroIndexed(target.position.x, target.position.y) then
    return 0, 24, 0 -- Just wait it out
  end

  -- DO NOT MOVE INTO THE ENEMY IF YOU ARE A SHIP ATTACKING A CREATURE
  if (actor.isSailing and not target.isSailing) or actor.actorManager.map:isCellSafeFromAttackWorldXYZeroIndexed(target.position.x, target.position.y) then
    x, y = actor.position.x, actor.position.y -- move to the creature's tile instead

    local cx, cy = CActions.game.map:convertWorldXYToMapXYZeroIndexed(x, y)
    if (not CActions.game.map:isPositionInMapXYZeroIndexed(cx, cy) and CActions.game.map:isWalkableXYZeroIndexed(cx, cy)) then
      return 0, 24, 0 -- Just wait it out
    end
  end
  local afflicted = actor
  if afflicted.isPlayer then afflicted = target end

  local status_changes = {}

  for _, v in ipairs(G_Globals.statuses) do
    local status = G_Globals.statusNameToStatus[v]
    if afflicted[status] then
      status_changes[#status_changes+1] = status
    end
  end

  local monster_health_fractions = {}
  if dead_thing.uniqueName then
    monster_health_fractions = {}
    monster_health_fractions[dead_thing.uniqueName] = dead_thing.health / dead_thing.maxHealth
  end

  -- Create correct circumstances for boarding
  if dead_thing.isBeingBoarded then
    if actor.isPlayer and not actor.isSailing then
      actor:walkOver(target) -- You'll now see a pair of things over each other
      return
    end
--    dead_thing.groupAttackingMe = "bandits_3"
    dead_thing.monsterGroupThisTurnsInto = "bandits_3"
    dir = actor.direction
  end

  CActions.game:setReadyForZoomInXYWithMonsterGroupSpawnTypeAndDirectionOfAttackAndStatuses(x, y, dead_thing, dir, status_changes, dead_thing.groupAttackingMe, dead_thing.groupAttackingMeStatusChanges, dead_thing.uniqueName, monster_health_fractions)

  if dead_thing.isShip then
    dead_thing:kill()                                       -- Kill the actor...
    CActions.actorManager:removeActorWithID(dead_thing.ID)  -- Then remove it...
    CActions.game:cleanupPlayerTargets()                    -- And ensure nothing is targeting it

--    dead_thing.groupAttackingMe = nil
--    dead_thing.groupAttackingMeStatusChanges = {}
  elseif dead_thing.faction ~= "player" then
    dead_thing:kill()                                       -- Kill the actor...
    CActions.actorManager:removeActorWithID(dead_thing.ID)  -- Then remove it...
    CActions.game:cleanupPlayerTargets()                    -- And ensure nothing is targeting it
  else
    dead_thing.groupAttackingMe = nil
    dead_thing.groupAttackingTime = 0
    dead_thing.groupAttackingMeStatusChanges = {}
  end
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.madness(act, actor, target)
--  actor:addText("You rant and rave!")
  G_PreRandomFunctionName = "madness: which message"
  if actor.isPlayer and CActions.game:getPlayerStats().isSneaking then
    CActions.game:toggleSneak()
  end
  CActions.game:addRisingTextToActorWithID(actor.ID, tools.getRandomArrayEntryUsingToolRandom(G_Globals.madnessStrings), {1,1,1,1})
  actor.actorManager.game:addCommotionXYSize(actor.position.x, actor.position.y, G_Globals.madnessCommotionRadius, actor.ID)
  return act.timeBlocked, 0
end

----------------------------------------------------------------------------------------------------------------------------
-- FUNCTIONS USED BY THE ACTIONS ABOVE
----------------------------------------------------------------------------------------------------------------------------
function CActions.generalDamage(actor, target, damage, crit_chance, rot, madness, stun, torpor, blindness, bleeding, flame, poison, ang, name, do_not_regain_energy, rot_has_no_effect, message)
  if target == nil then return false end

  message = message or ""

  if target.isPlayer then
    CActions.actorManager:healNearbyAngelSummons(50)
  end

  local is_visible_to_player = target:getIsVisibleToPlayer()

  if target.magicShieldType then
    CActions.game:addRisingTextToActorWithID(target.ID, "Invulnerable!", colourList[WHITE], nil, nil, nil, "magicShield")

    if actor and actor.isPlayer and target:getIsVisibleToPlayer() then
      CActions.game:addText("{col1}" .. target:getCapitalisedDisplayName() .. "{white} is {col2}Invulnerable{white}!")
    end

    return false
  end

  local target_consecrated_particle = nil

  local attacker_is_rotting = false

  if actor then
    CActions.game.particleManager:getParticleOfTypeNearXYWithRange("consecrated", actor.position.x, actor.position.y, 0.5)
    attacker_is_rotting = actor.isRotting and not rot_has_no_effect
  end

  if target then
    target_consecrated_particle = CActions.game.particleManager:getParticleOfTypeNearXYWithRange("consecrated", target.position.x, target.position.y, 0.5)
  end

  if target_consecrated_particle and target.isPlayer then
    CActions.game:addRisingTextToActorWithID(target.ID, "Invulnerable!", colourList[WHITE], nil, nil, nil, "consecrate")

    if target and target.isPlayer then
      CActions.game:addText("No damage! {col1}You{white} are on {col2}Consecrated{white} ground!")
    elseif actor and actor.isPlayer and target:getIsVisibleToPlayer() then
      CActions.game:addText("No damage! {col1}" .. target:getCapitalisedDisplayName() .. "{white} is on {col2}Consecrated{white} ground!")
    end

    -- If we want consecration to disappear after violence has been done
    target_consecrated_particle:kill()
    CActions.game.particleManager:addParticleEffect("consecrated_end", target.position)
    return false
  end

  -- If we want consecration to disappear after violence has been done
--  if actor_consecrated_particle then
--    actor_consecrated_particle:kill()
--  end

  local actor_is_player = actor and actor.isPlayer

  local original_damage = damage
  local retribution_damage = damage

  if target and target:isRetributionActive() then
    damage = 0
  end

  if actor then
    actor.timeSinceAttackedSomething = 0 -- Actor attacked a thing!

    local show_geometric = true
    actor.actorManager.game:addCommotionXYSize(actor.position.x, actor.position.y, G_Globals.meleeCommotionRadius, actor.ID, nil, nil, nil, show_geometric)

    -- Deal with injustice increase
    if target and (damage > 0 or rot > 0 or madness > 0 or stun > 0 or torpor > 0 or blindness > 0 or bleeding > 0 or flame > 0 or poison > 0) then
--      if actor.isPlayer and actor.hasBeenAttackedBy[target.ID] == nil then
      if actor.isPlayer and not target.isPlayer and (target:isUnaware() or actor:isSinToAttack(target) or target.sleepTime > 0) then
        if not target.isInvisible and not target.isMimicking then
          CActions.game:reportInjustice()
        end
      end

      if actor.isPlayer and (target:isUnaware() or target.sleepTime > 0) then
        CActions.game:processAchievement("ninja", 1)
      end
    end
  end

  if damage > 0 or rot > 0 or madness > 0 or stun > 0 or torpor > 0 or blindness > 0 or bleeding > 0 or flame > 0 or poison > 0 then
    target.actorManager:performActionWithActor("recoil", target, nil)
  end

  local actor_name = ""
  local actor_name_capital = ""

  if actor_is_player then
    actor_name          = "{col1}yourself" .. "{white}"
    actor_name_capital  = "{col2}You" .. "{white}"

    if actor ~= target then
      actor_name          = "{col1}" .. target:getDisplayName() .. "{white}"
      actor_name_capital  = "{col2}" .. target:getCapitalisedDisplayName() .. "{white}"
    end

    if target:getDisplayName() ~= nil then
      actor_name = target:getDisplayName()
      actor_name_capital = actor_name
    end

    if damage > 0 then
      ---------------------------
      -- Do crit calculation
      G_PreRandomFunctionName = "generalDamage: luck roll"
      local result = tools.random()
      local is_lucky = actor:isLuckActive()

      if result < crit_chance then -- Luck is folded into the crit chance
        if is_lucky then
          CActions.game:addRisingTextToActorWithID(target.ID, "幸運暴擊！", G_Globals.hitDamageColour)
          CActions.game:addText("因幸運暴擊造成 {col2}" .. G_Globals.critDamageMultiplier .. "x{white} 傷害！")
        else
          CActions.game:addRisingTextToActorWithID(target.ID, "暴擊！", G_Globals.hitDamageColour)
          CActions.game:addText("因暴擊造成 {col2}" .. G_Globals.critDamageMultiplier .. "x{white} 傷害！")
        end
        damage = damage * G_Globals.critDamageMultiplier
        retribution_damage = retribution_damage * G_Globals.critDamageMultiplier
      end
      -- End crit calculation
      ---------------------------
      actor:addText("你使用{col2}" .. name .. "{white}擊中了{col2}" .. actor_name .. "{white}，造成 {col2}" .. damage .. "{white} 點傷害！")
      if attacker_is_rotting then
        actor:addText("{col1}腐敗{white}降低了你造成的傷害。")
      end

      if target.sleepTime > 0 then
        CActions.game:addRisingTextToActorWithID(target.ID, "沉睡目標 " .. G_Globals.sleepDamageMultiplier .. "x！", G_Globals.hitDamageColour)
        CActions.game:addText("對沉睡目標造成 {col2}" .. G_Globals.sleepDamageMultiplier .. "x{white} 傷害！")
      elseif target:isUnaware() then
        CActions.game:addRisingTextToActorWithID(target.ID, "偷襲目標 " .. G_Globals.unawareDamageMultiplier .. "x！", G_Globals.hitDamageColour)
        CActions.game:addText("對{col1}未察覺的目標{white}造成 {col2}" .. G_Globals.unawareDamageMultiplier .. "x{white} 傷害！")
      end
    end
  -----------------------------------------------------------------------
  elseif target.isPlayer then
    if actor then
      actor_name = "{col1}" .. actor:getDisplayName() .. "{white}"
      actor_name_capital = "{col1}" .. actor:getCapitalisedDisplayName() .. "{white}"
    end
    G_startScreenShakeTimeAndPower(0.5, 20)
    G_startChromaticAberrationTimeAndPower(0.5, 30)

    -- Degrade this armour
--    local armour_hit = nil
    G_PreRandomFunctionName = "generalDamage: choose hit location"

    local inv_id = tools.weightedChoice(G_Globals.hitLocations)
    if not target.isSailing and inv_id ~= nil then
      local inventory_location_id = target[inv_id]
      if inventory_location_id ~= 0 then
        local armour_data = target:getInventoryItemWithID(inventory_location_id)
        armour_data.durability = math.max(0, armour_data.durability - armour_data.rotPerUse) -- Diminish the armour quality
--        armour_hit = armour_data.name
      end
    end

    if damage > 0 then
      G_PreRandomFunctionName = "generalDamage: crit chance"
      local result = tools.random()
      if result < crit_chance then
        CActions.game:addRisingTextToActorWithID(target.ID, "CRITICAL HIT!", G_Globals.hitDamageColour)
        damage = damage * G_Globals.critDamageMultiplier
        retribution_damage = retribution_damage * G_Globals.critDamageMultiplier
      end

      if target.isSailing and CActions.game:isWorldOutside() then
        if actor then actor:addText(actor_name_capital .. "{white} hits {col2}your vessel{white} with {col1}" .. name .. "{white} for {col1}" .. damage .. "{white} damage!")
        else target:addText("{col2}Your vessel{white} is hit by {col1}" .. name .. "{white} for {col1}" .. damage .. "{white} damage!") end
      else
        if actor then actor:addText(actor_name_capital .. "{white} hits {col2}you{white} with {col1}" .. name .. "{white} for {col1}" .. damage .. "{white} damage!")
        else target:addText("You are hit by {col1}" .. name .. "{white} for {col1}" .. damage .. "{white} damage!") end
      end

      if CActions.game:getPlayerStats().isSneaking then
        CActions.game:toggleSneak()
      end
    end

    if actor and attacker_is_rotting then
      actor:addText(actor_name_capital .. "'s {col1}rot{white} weakens its attack.")
    end

    if actor and actor.actorData.isMachine and actor.isWet then
      actor:addText("{col1}Water damage{white} weakens the " .. actor_name_capital .. "'s attack.")
    end
  -----------------------------------------------------------------------
  else -- The player is not involved in this fight
    if actor then
      if damage > 0 then
        local result = tools.random()
        if result < crit_chance then
          CActions.game:addRisingTextToActorWithID(target.ID, "CRITICAL HIT!", G_Globals.hitDamageColour)
          damage = damage * G_Globals.critDamageMultiplier
          retribution_damage = retribution_damage * G_Globals.critDamageMultiplier
        end
      end

      if is_visible_to_player then
        if target.villageName then
          target:addText("{col1}" .. target:getCapitalisedDisplayName() .. " {white}is struck with{col1} " .. name .. " {white}for{white} " .. damage .. " {white}damage!")
        elseif actor.villageName then
          actor:addText("{col1}" .. actor:getCapitalisedDisplayName() .. " {white}hit {col2}" .. target:getDisplayName() .. "{white} with{col1} " .. name .. " {white}for{white} " .. damage .. " {white}damage!")
        else
          if actor and target and actor == target then
            if damage > 0 then
              target:addText(message .. "The{col1} " .. target:getDisplayName() .. " {white}strikes itself with{col1} " .. name .. " {white}for " .. damage .. " {white}damage!")
            end
          else
            actor:addText("The{col1} " .. actor:getDisplayName() .. " {white}hit {col2}" .. target:getDisplayName() .. "{white} with{col1} " .. name .. " {white}for{white} " .. damage .. " {white}damage!")
          end
        end

        if actor.isRotting then
          actor:addText("{col1}Rot{white} makes the attack weaker.")
        end

        if actor.actorData.isMachine and actor.isWet then
          actor:addText("{col1}Water damage{white} makes the attack weaker.")
        end
      end
    else
      if is_visible_to_player then
        if damage > 0 then
          target:addText("The{col1} " .. target:getDisplayName() .. " {white}is struck with{col1} " .. name .. " {white}for " .. damage .. " {white}damage!")
        end
      end
    end
  end

  -----------------------------------------------------------------------
  -- Fix up any missing angles
  if ang == nil and actor and actor.target then
    ang = actor:getAngleToOther(actor.target)
  end

  ang = ang or (tools.random(360)-1) -- Let's not have a null angle, eh?

  if is_visible_to_player then
    if original_damage > 0 then
      CActions.game:addRisingTextToActorWithID(target.ID, damage, G_Globals.hitDamageColour)
    end

    if damage > 0 and target.actorData.hitParticle ~= nil then
      if target.isSailing and CActions.game:isWorldOutside() then -- You're a ship!
        CActions.game.particleManager:addParticleEffect("wood_chips", target.drawPosition, ang, target)
      else
        CActions.game.particleManager:addParticleEffect(target.actorData.hitParticle, target.drawPosition, ang, target)
      end
    end
  end
  ------------------------------------------------------------
  -- Actually apply the damage
  local hallowed = actor and CActions.game.particleManager:getParticleOfTypeNearXYWithRange("hallowed", actor.position.x, actor.position.y, 0.5)
  if hallowed then
    if actor_is_player then
      actor:addText("Bonus {col2}" .. (math.ceil(G_Globals.hallowedBonus * 100) - 100) .. "%{white} damage for standing on hallowed ground.")
    end
    damage = damage * G_Globals.hallowedBonus
    retribution_damage = retribution_damage * G_Globals.hallowedBonus
  end

  local ignore_poise = false
  local do_not_kill = false
  local no_energy_gain = do_not_regain_energy
   -- reduceHealthAndDieIfAppropriate(r, causal_actor, ignore_poise, do_not_kill, no_energy_gain)

  local pre_damage = target.health
  if target.isPlayer then pre_damage = target.health + target.poise end

  target:reduceHealthAndDieIfAppropriate(damage, actor, ignore_poise, do_not_kill, no_energy_gain)

  if actor and target:isRetributionActive() then
    target.powers.retribution = 0
    local mult = G_Globals.retributionFraction -- Send some of this back to the enemy

    if target.isPlayer then
      local f = math.floor(CActions.game:getPlayerStats().endurance / G_Globals.statSoftCap)
      mult = math.lerp(G_Globals.playerLowRetributionFraction, G_Globals.playerHighRetributionFraction, f)
    end

    if actor.actorData.onlyAffectedBySpecificWeapon or not actor:isKillable() then -- Do not allow retribution on Sleathen or Yeleba
      mult = 0
    end

    if target.isPlayer then
      if mult == 0 then
        CActions.game:addText("{col2}***********{white} Retribution {col1}fails{white}! {col2}***********")
      else
--        CActions.game:addText("{col2}*************{white} Retribution! {col2}*************")
      end
    end

    CActions.generalDamage(actor, actor, math.ceil(retribution_damage * mult), crit_chance, rot * mult, madness * mult, stun * mult, torpor * mult, blindness * mult, bleeding * mult, flame * mult, poison * mult, ang + 180, name, do_not_regain_energy, false, "{col2}Retribution!{white} ")
    CActions.game:startWhiteFlash()
    G_playSFXRSound("immune", CActions.actorManager:getVolumeOfSoundFromActor(target))

    if mult == 0 then
      CActions.game:addRisingTextToActorWithID(target.ID, "Retribution fails!", colourList[RED])
    else
      CActions.game:addRisingTextToActorWithID(target.ID, "Retribution!", colourList[WHITE])
    end
  end
  ------------------------------------------------------------
  -- Madness also leads to being stunned if you are hit
  if damage > 0 and target.isMad then
    target:alterStatusEffectFractionAndReturnIfAffected("stun", G_Globals.madnessStunOnBeingHitFraction)
  end

  ------------------------------------------------------------
  -- Add fines for damages
  local fine = damage
  fine = fine + rot       * G_Globals.rotFine
  fine = fine + madness   * G_Globals.madnessFine
  fine = fine + stun      * G_Globals.stunFine
  fine = fine + torpor    * G_Globals.torporFine
  fine = fine + blindness * G_Globals.blindnessFine
  fine = fine + bleeding  * G_Globals.bleedingFine
  fine = fine + flame     * G_Globals.flameFine
  fine = fine + poison    * G_Globals.poisonFine

  if actor and (not target.isPlayer or actor.faction == "enemy") then
    if target.health <= 0 then
      fine = fine + G_Globals.murderFine
      CActions.addComplexReactionsToAction(actor, target, fine, true, "Murder is a crime!")
    else
      CActions.addComplexReactionsToAction(actor, target, fine, true, "Hurting villagers is a crime!")
    end
  end

  local old_stat = target.rot + target.mad + target.stun + target.torpor + target.blind + target.bleed + target.flame + target.poison
  local old_stats = {}
  old_stats["rot"] = target.rot
  old_stats["mad"] = target.mad
  old_stats["stun"] = target.stun
  old_stats["torpor"] = target.torpor
  old_stats["blind"] = target.blind
  old_stats["bleed"] = target.bleed
  old_stats["flame"] = target.flame
  old_stats["poison"] = target.poison

  local immunity = nil
  -- Now display any status change damage caused
  if rot > 0       and target:alterStatusEffectFractionAndReturnIfAffected("rot",    rot)       and is_visible_to_player then immunity = "rotting" end
  if madness > 0   and target:alterStatusEffectFractionAndReturnIfAffected("mad",    madness)   and is_visible_to_player then immunity = "madness" end
  if stun > 0      and target:alterStatusEffectFractionAndReturnIfAffected("stun",   stun)      and is_visible_to_player then immunity = "stun" end
  if torpor > 0    and target:alterStatusEffectFractionAndReturnIfAffected("torpor", torpor)    and is_visible_to_player then immunity = "torpor" end
  if blindness > 0 and target:alterStatusEffectFractionAndReturnIfAffected("blind",  blindness) and is_visible_to_player then immunity = "blindness" end
  if bleeding > 0  and target:alterStatusEffectFractionAndReturnIfAffected("bleed",  bleeding)  and is_visible_to_player then immunity = "bleeding" end
  if flame > 0     and target:alterStatusEffectFractionAndReturnIfAffected("flame",  flame)     and is_visible_to_player then immunity = "flame" end
  if poison > 0    and target:alterStatusEffectFractionAndReturnIfAffected("poison", poison)    and is_visible_to_player then immunity = "poison" end

  local new_stat = target.rot + target.mad + target.stun + target.torpor + target.blind + target.bleed + target.flame + target.poison

  local actual_damage = pre_damage - target.health -- This is done so we don't report that someone is immune to poison just because their poison level has been reset

  if target.isPlayer then actual_damage = pre_damage - (target.health + target.poise) end

  local stat_changed = false
  for k, _ in pairs(old_stats) do
    if target[k] > old_stats[k] then
      stat_changed = true
      break
    end
  end

  if target ~= nil then
    if actual_damage == 0 and old_stat == new_stat and immunity then
      CActions.game:addRisingTextToActorWithID(target.ID, "Unharmed!\n", {1,1,1,1})
      if target.isPlayer then CActions.game:addText("You are unharmed by " .. immunity) else CActions.game:addText(target:getCapitalisedDisplayName() .. " is unharmed by " .. immunity .. "!") end
    elseif original_damage ~= 0 and actual_damage == 0 then
      CActions.game:addRisingTextToActorWithID(target.ID, "Unharmed!\n", {1,1,1,1})
      if target.isPlayer then CActions.game:addText("You are unharmed!") else CActions.game:addText(target:getCapitalisedDisplayName() .. " deflects the blow!") end
    elseif not (poison and actual_damage > 0) and immunity and stat_changed then

    end
  end

  if actor and damage > 0 and target then
    if target.health > 0 and not target.isNegated and (target.negateTime == nil or target.negateTime == 0) then
      target:performBeingHitAction()
    end
  end

  return true
end
----------------------------------------------------------
function CActions.processShield(actor, target, weapon_data, damage)
  if target.isShip then return damage, false end

  if weapon_data.isUnblockableByShield then return damage, false end

  local shielded = false
  local shield_data = target:getShieldData()
  if not target:isRetributionActive() then
    if target.isShielding and shield_data then
      if target.isPlayer then -- and CActions.game:shouldHaveWeaponOut() then
        G_PreRandomFunctionName = "weaponDamage: shielding"
        if tools.random() < target:getDeterioratedShieldValueOfObject(shield_data) then
          if target.isPlayer then
            if actor then
              CActions.game:addText("{col1}" .. actor:getCapitalisedDisplayName() .. "{white}'s attack is deflected by your shield.")
            else
              CActions.game:addText("The{col1} " .. weapon_data.name .. " {white}is deflected by your shield.")
            end
          end
          G_playSFXRSound("shield_deflect", CActions.actorManager:getVolumeOfSoundFromActor(target))
          damage = 0 -- This was blocked, so no damage
          shielded = true

          CActions.game:increasePlayerFunStat("timesBlocked", 1)

          -- Did this attack reduce our ability to shield in the future?
          if target.energy == 0 and target.isShielding then
            target.isShielding = false
            target.shieldCooldownTime = G_Globals.timeToHideShieldAfterBeingStruckAway
            if target.isPlayer then
              CActions.game:addText("{col1}Your shield is knocked away!")
            end
            G_playSFXRSound("shield_down", CActions.actorManager:getVolumeOfSoundFromActor(target))
          end
        end
      end
    end
  end
  return damage, shielded
end

---------------------------------------------------------------------------------
function CActions.processBlindFaithParry(actor, target, weapon_data, damage)
  if target.isShip then return damage, false end

  if weapon_data.isUnblockableByShield then return damage, false end

  local parried = false
  if not target:isRetributionActive() then
    if target.isPlayer and target:isBlindFaithActive() then -- and CActions.game:shouldHaveWeaponOut() then
      local player_weapon = target:getMeleeWeaponData()
      G_PreRandomFunctionName = "weaponDamage: shielding"
      local parry_percentage = G_Globals.blindFaithParryFraction
      if tools.random() < parry_percentage then
        if actor then
          if player_weapon.name == "Fists" then
            CActions.game:addText("Blind Faith! {col1}" .. actor:getCapitalisedDisplayName() .. "{white}'s attack is parried by your empty hands.")
          else
            CActions.game:addText("Blind Faith! {col1}" .. actor:getCapitalisedDisplayName() .. "{white}'s attack is parried by your weapon.")
          end
        else
          if player_weapon.name == "Fist" then
            CActions.game:addText("Blind Faith! The{col1} " .. weapon_data.name .. " {white}is parried by your empty hands.")
          else
            CActions.game:addText("Blind Faith! The{col1} " .. weapon_data.name .. " {white}is parried by your weapon.")
          end
        end
        G_playSFXRSound("shield_deflect", CActions.actorManager:getVolumeOfSoundFromActor(target))
        damage = 0 -- This was blocked, so no damage
        parried = true
      end
    end
  end

  return damage, parried
end

---------------------------------------------------------------------------------

function CActions.processAttackWhileRottingOrWetMachine(actor, damage)
  if actor and (actor.isRotting or (actor.actorData.isMachine and actor.isWet)) then
    damage = damage * G_Globals.statusRotAttackFraction
  end
  return damage
end

---------------------------------------------------------------------------------
function CActions.processSurprise(target, damage)
  -- NOTE: We do not allow sleep/unaware to stack
  -- Attack bonus against sleeping enemies
  if target.sleepTime > 0 then
    damage = damage * G_Globals.sleepDamageMultiplier
  -- Attack bonus against unaware enemies
  elseif target:isUnaware() then
    damage = damage * G_Globals.unawareDamageMultiplier
  end

  return damage
end

---------------------------------------------------------------------------------
-- Do the damage based on this weapon
-- Does NOT do 'misses' or animation
function CActions.weaponDamage(act, actor, target, weapon_data, ang)
  if target == nil then return end
  assert(weapon_data ~= nil, "Attempting to do damage with a null weapon")
  if actor and actor.isPlayer and weapon_data ~= nil then
    local sprite      = weapon_data.sprite
    local category    = weapon_data.category
    local doll_sprite = weapon_data.dollSprite
    if weapon_data.objectType ~= "tooth_of_sleathen" and category == "melee" and doll_sprite and sprite ~= "rapier" and sprite ~= "dagger" then
      CActions.game:reportUseOfHeavyWeapon()
    end
  end

  if actor and target and actor.ID ~= target.ID then
    target:setHasBeenAttackedBy(actor)
  end

  local damage, attempted_damage  = CActions.getFinalDamageBetweenAttackerWithWeaponAndTarget(actor, weapon_data, target)

  local crit_chance               = CActions.getFinalCriticalChanceWithAttackerAndWeapon(actor, weapon_data) or 0

  if actor and actor.isPlayer then -- The following function modifies the crit chance by Luck
    crit_chance = actor:getCriticalChanceModifiedByPlayerStats(crit_chance, CActions.game:getPlayerCurrentAttributes())
  end

  damage            = damage or 0
  attempted_damage  = attempted_damage or 0

  -- Alter the attempted damage at this point so we get a fair idea of what damage was attempted, rather than reduced.
  if actor then
    damage            = CActions.processAttackWhileRottingOrWetMachine(actor, damage)
    attempted_damage  = CActions.processAttackWhileRottingOrWetMachine(actor, attempted_damage)
  end

  -- Deal with immunity to strikes
  if damage == 0 then
    local no_phy_dam = false
    local no_mag_dam = false

    if (weapon_data.physicalMeleeDam > 0   and target.actorData.physicalDef >= 100)  then no_phy_dam = true end
    if (weapon_data.physicalRangedDam > 0  and target.actorData.physicalDef >= 100)  then no_phy_dam = true end
    if (weapon_data.magicalMeleeDam > 0    and target.actorData.magicalDef  >= 100)  then no_mag_dam = true end
    if (weapon_data.magicalRangedDam > 0   and target.actorData.magicalDef  >= 100)  then no_mag_dam = true end

    if no_phy_dam and no_mag_dam then
      CActions.game:addRisingTextToActorWithID(target.ID, "Totally Invulnerable!", colourList[RED])
      G_playSFXRSound("shield_deflect", CActions.actorManager:getVolumeOfSoundFromActor(target))
    elseif no_phy_dam then
      CActions.game:addRisingTextToActorWithID(target.ID, "Immune to Physical damage!", colourList[RED])
      G_playSFXRSound("shield_deflect", CActions.actorManager:getVolumeOfSoundFromActor(target))
      CActions.game:tutorial("physical_immunity")
    elseif no_mag_dam then
      CActions.game:addRisingTextToActorWithID(target.ID, "Immune to Magical damage!", colourList[RED])
      G_playSFXRSound("shield_deflect", CActions.actorManager:getVolumeOfSoundFromActor(target))
      CActions.game:tutorial("magical_immunity")
    end
  elseif target.actorType ~= "mercenary" then -- Don't allow mercs to show their stat resistances
    local tiny_phy_dam = false
    local tiny_mag_dam = false

    if (weapon_data.physicalMeleeDam > 0  and target.actorData.physicalDef >= 50) then tiny_phy_dam = true end
    if (weapon_data.physicalRangedDam > 0 and target.actorData.physicalDef >= 50) then tiny_phy_dam = true end
    if (weapon_data.magicalMeleeDam > 0   and target.actorData.magicalDef >= 50)  then tiny_mag_dam = true end
    if (weapon_data.magicalRangedDam > 0  and target.actorData.magicalDef >= 50)  then tiny_mag_dam = true end

    if tiny_phy_dam and tiny_mag_dam then
      CActions.game:addRisingTextToActorWithID(target.ID, "Resists All Weapons!", colourList[RED])
    elseif tiny_phy_dam then
      CActions.game:addRisingTextToActorWithID(target.ID, "Resists Physical Weapons!", colourList[RED])
    elseif tiny_mag_dam then
      CActions.game:addRisingTextToActorWithID(target.ID, "Resists Magical Weapons!", colourList[RED])
    end
  end

  local rot, madness, stun, torpor, blindness, bleeding, flame, poison = CActions.getFinalStatusEffectAlterationBetweenAttackerWithWeaponAndPlayer(actor, weapon_data)   -- CEIL to round UP

  --------------------------------------------
  local shield_blocked = false
  local parried = false

  local is_sailing = false
  if actor then
    is_sailing = actor.isSailing and CActions.game:isWorldOutside()
  end

  if not is_sailing then -- Don't allow shield to work while you are being bombarded by cannonfire
    damage, parried = CActions.processBlindFaithParry(actor, target, weapon_data, damage)
    if parried then
      rot, madness, stun, torpor, blindness, bleeding, flame, poison = 0,0,0,0,0,0,0,0
    end

    if not parried then
      damage, shield_blocked = CActions.processShield(actor, target, weapon_data, damage)

      if shield_blocked then
        rot, madness, stun, torpor, blindness, bleeding, flame, poison = 0,0,0,0,0,0,0,0
      end
    end
  end

  -- These alterations change the final damage value, after things like 'rot weakness' have been processed
  damage = CActions.processSurprise(target, damage)
--  damage = CActions.processBlindFuryDamage(actor, damage)

  -- Stop certain enemies being harmed by anything except specific weapons
  if not target:canBeAffectedByWeaponWithObjectName(weapon_data.objectType) then
    damage = 0
    rot = 0; madness = 0; stun = 0; torpor = 0; blindness = 0; bleeding = 0; flame = 0; poison = 0
    CActions.game:addRisingTextToActorWithID(target.ID, "Invulnerable!", colourList[RED])
  end

  damage = math.ceil(damage)

  local do_not_regain_energy = act and act.doNotRegainEnergy
  local rot_has_no_effect = weapon_data and weapon_data.rotHasNoEffect
  CActions.generalDamage(actor, target, damage, crit_chance, rot, madness, stun, torpor, blindness, bleeding, flame, poison, ang, weapon_data.name, do_not_regain_energy, rot_has_no_effect)

  if target.isPlayer and attempted_damage > 0 and not shield_blocked and not parried and not (target.isSailing and CActions.game:isWorldOutside()) then
    local armour_protection = attempted_damage - damage
    if armour_protection > 0 then
      CActions.game:addText("{col2}({col1}Armour blocked: {white}" .. armour_protection .. "{col2})")
    end
  end

  -- Perform special effects, like 'life drain on strike' etc.
  if weapon_data.strikeFX and CActions[weapon_data.strikeFX] then
    do_not_regain_energy = true
    CActions[weapon_data.strikeFX](actor, target, damage, crit_chance, rot, madness, stun, torpor, blindness, bleeding, flame, poison, ang, weapon_data.name, do_not_regain_energy)
  end

  if act then return act.timeBlocked, 0 end
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getStatWithVariance(dam, var)
  local low   = math.ceil(dam - (dam*var))
  local high  = dam
  G_PreRandomFunctionName = "getStatWithVariance: roll 1"
  local r1 = tools.random(low, high)
  G_PreRandomFunctionName = "getStatWithVariance: roll 2"
  local r2 = tools.random(low, high)
  return math.ceil((r1 + r2) * 0.5) -- * 0.5 because we're creating a bell curve by adding randoms, like 2d6
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getMeleeRollDamage(melee_data)
  G_PreRandomFunctionName = "getMeleeRollDamage: amounts 1"
  local p = CActions.getStatWithVariance(melee_data.physicalMeleeDam, melee_data.meleeVariance)
  G_PreRandomFunctionName = "getMeleeRollDamage: amounts 2"
  local r = CActions.getStatWithVariance(melee_data.magicalMeleeDam, melee_data.meleeVariance)
  return p, r
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.getRangedRollDamage(ranged_data)
  G_PreRandomFunctionName = "getRangedRollDamage: amounts 1"
  local p = CActions.getStatWithVariance(ranged_data.physicalRangedDam, ranged_data.rangedVariance)
  G_PreRandomFunctionName = "getRangedRollDamage: amounts 2"
  local r = CActions.getStatWithVariance(ranged_data.magicalRangedDam, ranged_data.rangedVariance)

  return p, r
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.getMeleeCriticalChance(melee_data)
  return melee_data.meleeCritChance
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getRangedCriticalChance(melee_data)
  return melee_data.rangedCritChance
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.getMeleeAverageDamage(melee_data)
  -- Based on the idea that the rolls are usually 0.5 + rand(0.5) times the damage
  local p = math.ceil(melee_data.physicalMeleeDam  * 0.75)
  local m = math.ceil(melee_data.magicalMeleeDam  * 0.75)
  return p, m
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.getRangedAverageDamage(ranged_data)
    -- Based on the idea that the rolls are usually 0.5 + rand(0.5) times the damage
  local p = math.ceil(ranged_data.physicalRangedDam * 0.75)
  local m = math.ceil(ranged_data.magicalRangedDam * 0.75)
  return p, m
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getDamageTypesBetweenAttackerWithWeaponAndUnarmouredTarget(attacker, weapon_data, target)
 if weapon_data == nil then return end

  local physical_dam, magical_dam = 0,0

  if weapon_data.category == "melee" then
    physical_dam, magical_dam = CActions.getMeleeRollDamage(weapon_data)
  else
    physical_dam, magical_dam = CActions.getRangedRollDamage(weapon_data)
  end

  physical_dam = math.max(0, physical_dam)
  magical_dam  = math.max(0, magical_dam)

  if attacker ~= nil then
    if attacker.isPlayer then
      local p, m = 0,0
      if weapon_data.category == "melee" then
        p, m = attacker.actorManager.player:getMeleeDamageModifiedByPlayerStats(physical_dam, magical_dam, CActions.game:getPlayerCurrentAttributes())
      else
        p, m = attacker.actorManager.player:getRangedDamageModifiedByPlayerStats(physical_dam, magical_dam, CActions.game:getPlayerCurrentAttributes())
      end
      physical_dam = p
      magical_dam = m
    else -- Scale the attack by the attacker's stats: creatures only have might and magic, allowing for frail but magical, or brutish but non-magical creatures
      physical_dam = attacker:applyCurveToDamage(physical_dam, attacker.might)
      magical_dam  = attacker:applyCurveToDamage(magical_dam, attacker.magic)

      physical_dam = math.ceil(physical_dam)
      magical_dam = math.ceil(magical_dam)
    end
  end

  return physical_dam, magical_dam
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getCritChanceWithWeapon(attacker, melee_data)
 if melee_data == nil then return end

  local critical_chance = 0

  if melee_data.category == "melee" then
    critical_chance = CActions.getMeleeCriticalChance(melee_data)
  else
    critical_chance = CActions.getRangedCriticalChance(melee_data)
  end

  critical_chance = math.max(0, critical_chance)

  if attacker ~= nil then
    if attacker.isPlayer then
    else -- Scale the attack by the attacker's stats: creatures only have might, magic and luck, allowing for frail but magical, or brutish but non-magical creatures
      critical_chance = attacker:applyCurveToDamage(critical_chance, attacker.luck or 0)
    end
  end

  return critical_chance
end

----------------------------------------------------------------------------------------------------------------------------
-- What does our armour multiply damage by to get its result?
function CActions.getDefenceValueAsFractionOfDamage(def)
  local mult = 1 - G_Globals.maxArmourDamageReductionMult -- This gives us about 0.4 in total as a lowest fraction of total damage
  return math.lerp(1, mult, math.clamp(def / G_Globals.maxTotalArmourDamageDefence))
end
----------------------------------------------------------------------------------------------------------------------------
-- What fraction of damage does our armour protect us from?
function CActions.getDefenceValueAsInverseFraction(def)
  return 1 - CActions.getDefenceValueAsFractionOfDamage(def)
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getFinalDamageBetweenAttackerWithWeaponAndTarget(attacker, weapon_data, target)
  if weapon_data == nil then return end
  local physical_dam, magical_dam = CActions.getDamageTypesBetweenAttackerWithWeaponAndUnarmouredTarget(attacker, weapon_data, target)

  physical_dam = math.max(0, physical_dam)
  magical_dam  = math.max(0, magical_dam)

  local without_armour = math.ceil(physical_dam + magical_dam)

  local physical_def, magical_def = 0,0
  -- Deal with the player's armour
  if target.isPlayer then
    if target.isSailing and CActions.game:isWorldOutside() then
      local def = CActions.actorManager:getActorDataForActorType("ship_player")
      physical_def  = def.physicalDef
      magical_def   = def.magicalDef
    else
      physical_def, magical_def = CActions.actorManager.player:getAllDefStats()
    end
  else
    physical_def    = target.physicalDef
    magical_def     = target.magicalDef
  end

  -- 100 means 'let nothing through'
  if physical_def  == 100 then physical_dam = 0 end
  if magical_def   == 100 then magical_dam  = 0 end

  -- Reduce by armour level of creatures. Because the player's armour is location-based, we handle that elsewhere
  physical_dam  = physical_dam * CActions.getDefenceValueAsFractionOfDamage(physical_def) --  math.lerp(physical_dam, physical_dam  * mult, math.clamp(physical_def / G_Globals.maxTotalArmourDamageDefence))
  magical_dam   = magical_dam  * CActions.getDefenceValueAsFractionOfDamage(magical_def)  --  math.lerp(magical_dam,  magical_dam   * mult, math.clamp(magical_def  / G_Globals.maxTotalArmourDamageDefence))

  -- Scale wand damage with INT
  if attacker and attacker.isPlayer and weapon_data and weapon_data.category == "wand" then
    local f = math.min(1, CActions.game:getPlayerStats().currentAttributes.intellect / G_Globals.statSoftCap)
    f = math.lerp(1, G_Globals.maxIntellectWandBuff, f)
    physical_dam  = physical_dam * f
    magical_dam   = magical_dam * f
  end

  return math.ceil(physical_dam + magical_dam), without_armour
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getFinalCriticalChanceWithAttackerAndWeapon(attacker, melee_data)
  if melee_data == nil then return end
  local crit_chance = CActions.getCritChanceWithWeapon(attacker, melee_data)
  return crit_chance
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getFinalStatusEffectAlterationBetweenAttackerWithWeaponAndPlayer(attacker, weapon_data)
  if weapon_data == nil then return end

  local rot, madness, stun, torpor, blind, bleed, flame, poison = 0, 0, 0, 0, 0, 0, 0, 0

  if attacker == nil then
    if weapon_data.category == "melee" then
      rot       = weapon_data.rotMelee
      madness   = weapon_data.madMelee
      stun      = weapon_data.stunMelee
      torpor    = weapon_data.torporMelee
      blind     = weapon_data.blindMelee
      bleed     = weapon_data.bleedMelee
      flame     = weapon_data.flameMelee
      poison     = weapon_data.poisonMelee
    else
      rot       = weapon_data.rotRanged
      madness   = weapon_data.madRanged
      stun      = weapon_data.stunRanged
      torpor    = weapon_data.torporRanged
      blind     = weapon_data.blindRanged
      bleed     = weapon_data.bleedRanged
      flame     = weapon_data.flameRanged
      poison    = weapon_data.poisonRanged
    end
  else
    if weapon_data.category == "melee" then
      rot, madness, stun, torpor, blind, bleed, flame, poison  = attacker.actorManager.game:getTotalPlayerMeleeStatusEffectStatsAfterEquipmentDegradation(weapon_data)
    elseif weapon_data.category == "ranged" then
      rot, madness, stun, torpor, blind, bleed, flame, poison  = attacker.actorManager.game:getTotalPlayerRangedStatusEffectStatsAfterEquipmentDegradation(weapon_data)
    else
      rot, madness, stun, torpor, blind, bleed, flame, poison  = attacker.actorManager.game:getTotalPlayerRangedStatusEffectStatsAfterEquipmentDegradation(weapon_data)
    end
  end

  return rot, madness, stun, torpor, blind, bleed, flame, poison
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getAverageDamageBetweenAttackWithWeaponAndTarget(attacker, weapon_data, target)
  if weapon_data == nil then return end

  local physical_dam, magical_dam = 0,0
  if weapon_data.category == "melee" then
    physical_dam, magical_dam = CActions.getMeleeAverageDamage(weapon_data)
  else
    physical_dam, magical_dam = CActions.getRangedAverageDamage(weapon_data)
  end

  if attacker.isPlayer then
    local p, m = 0,0
    if weapon_data.category == "melee" then
      p, m = attacker.actorManager.player:getMeleeDamageModifiedByPlayerStats(physical_dam, magical_dam, CActions.game:getPlayerCurrentAttributes())
    else
      p, m = attacker.actorManager.player:getRangedDamageModifiedByPlayerStats(physical_dam, magical_dam, CActions.game:getPlayerCurrentAttributes())
    end
    physical_dam = p
    magical_dam = m
  end

  return math.ceil(physical_dam + magical_dam)
end


----------------------------------------------------------------------------------------------------------------------------
function CActions.getWeaponData(weapon)
  local weapon_data = nil
  if weapon == nil then
    weapon_data = CActions.static.actorManager.game:getObjectDataWithObjectType("fists")
  else
    weapon_data = CActions.static.actorManager.game:getObjectDataWithObjectType(weapon)
  end
  if weapon_data == nil then print("No object named: " .. weapon) return end
  return weapon_data
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.getWeaponName(weapon)
  if weapon == nil then LogInfo("No melee weapon found") return end
  local weapon_data = CActions.static.actorManager.game:getObjectDataWithObjectType(weapon)
  if weapon_data == nil then LogInfo("No object named: " .. weapon) return end
  return weapon_data.name
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.isDodged(attacker, target)
  local is_outside = CActions.game:isWorldOutside()
  local dodge = 0
  if attacker == nil or target == nil then return false end

  if target:isRetributionActive() then -- Dodging when you're expecting to reflect 'being hit' within a time limit is annoying
    return false
  end

  local player_stats  = target.actorManager.game:getPlayerCurrentAttributes()
  local player_fin    = math.min(1, player_stats.finesse / G_Globals.statSoftCap)

  if target.isPlayer then
    dodge = CActions.game:getPlayerDodge()
    if target:isLuckActive() then dodge = 1 end
  else
    dodge = target.actorData.dodge

    if target.sleepTime > 0 or target:isUnaware() then
      dodge = 0
    end
--    print(target.actorType .. " BASE dodge is: " .. dodge)

    if target.isSailing and is_outside then
      if target.isGrappled then
        dodge = dodge * G_Globals.grappledMissMultiplier -- Reduce dodge chance if the target is torpid
      end
    elseif target.isTorpid then
      dodge = dodge * G_Globals.torporMissMultiplier -- Reduce dodge chance if the target is torpid
    end

    if attacker.isPlayer then -- Reduce the monster's dodge by an amount based on the player's max Finesse
      dodge = math.lerp(dodge, dodge * (1 - G_Globals.monsterDodgeReductionFromPlayerFinesseFraction), player_fin)
    end

--    print(target.actorType .. " ALTERED dodge is: " .. dodge)
  end

  if not attacker:isLifeSightActive() and (attacker.isBlind or target.isInvisible) then
    dodge = dodge * G_Globals.blindnessMissMultiplier -- increase the chance of dodging if the attacker cannot see the enemy
  end

  if not (target.isSailing and is_outside) and attacker.isTorpid then
    dodge = dodge * (1 / G_Globals.torporMissMultiplier)
  end

  dodge = math.clamp(dodge, 0, 1)

  G_PreRandomFunctionName = "isDodged"

  local rand = tools.random()

  if rand < dodge then
    return true
  end
  return false
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.convertWeaponSwingToParticleName(w)
  assert(w ~= nil, "Cannot convert a 'nil' weapon swing")
  if w == "n" then
    return "non_slash_weapon"
  end

  if w== "l" then
    return "slash"
  elseif w == "s" then
   return "stab"
  elseif w == "r" then
    return "anti_slash"
  elseif w == "lr" then
    G_PreRandomFunctionName = "convertWeaponSwingToParticleName: choose a slash"
    return tools.getRandomArrayEntryUsingToolRandom({"slash", "anti_slash"})
  elseif w == "sr" then
    G_PreRandomFunctionName = "convertWeaponSwingToParticleName: choose a stab or anti-slash"
    return tools.getRandomArrayEntryUsingToolRandom({"stab", "anti_slash"})
  elseif w == "sl" then
    G_PreRandomFunctionName = "convertWeaponSwingToParticleName: choose a stab or slash"
    return tools.getRandomArrayEntryUsingToolRandom({"stab", "slash"})
  else
    G_PreRandomFunctionName = "convertWeaponSwingToParticleName: choose a stab slash or anti-slash"
   return tools.getRandomArrayEntryUsingToolRandom({"stab", "slash", "anti_slash"})
  end
end

----------------------------------------------------------------------------------------------------------------------------
-- This spreads news of illegal actions to actors with the same alignment
function CActions.addComplexReactionsToAction(actor, target, fine, is_violent, str)
  if CActions.game.forgivenessPeriod == nil or CActions.game.forgivenessPeriod > 0 then
    return
  end

  if not actor then return end
  if target and target.faction ~= "player" then return end -- 'Evil' monsters don't do 'complex reactions'
  if not is_violent then
    if target and target.isFollowingPlayer then target = nil end -- Mercenaries don't care about non-violent crime! Find someone else!
    if target and target.villageSim and target.villageSim:isLivestock(CActions.game.currentWorldName, target.uniqueName) then target = nil end
  end

  if target == nil then
    target = CActions.actorManager:getNearestVillagerObserverToActor(actor, is_violent)
  end

  if target == nil then
    return -- Nobody saw this or cared about it
  end

  local target_is_villager_in_village = target.villageName == CActions.game.currentWorldName
  ----------------------------------------------
  -- Attacks on non-villager creatures
  -- This includes villagers OUTSIDE of villages
  if not target_is_villager_in_village then
    if actor.isPlayer then

    else
      target:addThreat(actor, is_violent)
    end

    if target.isPlayer then -------------------------------------------------- Was the player attacked?
      if actor:getFine() >= G_Globals.fineConsideredCapitalCrime then --------- Is the player a felon?
        actor:addThreatToAllAlliesInLineOfSight(target) ---------------------- Tell the rest of your allies the player is a felon
        return
      elseif actor.grievance > G_Globals.fineConsideredCapitalCrime then ------ Did the player pick on you?
        actor:addThreatToAllAlliesInLineOfSight(target) ---------------------- Tell the rest of your allies the player is a bully
        return
      end
    end

    -- Will happen if the target is the player or not
    target:addThreatToAllAlliesInLineOfSight(actor, is_violent)
    target:addThreat(actor, is_violent)
    return
  end

  ----------------------------------------------
  -- Attacks on livestock do not generate a 'threat' as it is merelty considered 'cruelty' (which is kind of messed up, isn't it?)
  if target.villageSim and target.villageSim:isLivestock(CActions.game.currentWorldName, target.uniqueName) then
    target:addThreat(actor, is_violent)

    -- Did a villager see what you did?
    local friends = target:getAllHumanVillagersInLineOfSightOfOther(actor) -- Who saw what you did?

    if friends and #friends > 0 then
      G_PreRandomFunctionName = "addComplexReactionsToAction: choose a friend of the victim animal"
      local friend = tools.getRandomArrayEntryUsingToolRandom(friends)

      -- Is the witness charmed to like the abuser?
      assert(friend, "Need friend")

      if friend:isCharmedBy(actor) then return end
      if friend.actorType == "mercenary" then return end

      -- Does a friend of this livestock see this act?
      if not friend:isOtherActorAThreat(actor) and target:getFine() == 0 then
        friend:say("Stop that!", nil, G_Globals.missColour)
      end

      if actor.isPlayer then
        friend:addGrievanceOrFine(fine)
      end

      -- While guards will not attack you until you've done a lot of damage, villagers will consider you a threat if you hurt livestock
      if friend.actorType ~= "guard" and friend.actorType ~= "mercenary" then
        friend:addThreat(actor, is_violent)
      end
    end
    return
  end

  ----------------------------------------------
  -- Attacks on villagers have to result in a grievance or fine over a certain amount before it generates a threat
  local player_or_summon_at_fault = (actor.isPlayer or actor.charmedByID == actor.actorManager.player.ID)
  local player_visible = actor.isPlayer and target:canSeeActor(actor) -- If this was the player's fault...

  if target.actorType == "guard" then
    if player_or_summon_at_fault then
      if player_visible then
        target:addGrievanceOrFine(fine) -- G_Globals.fineConsideredCapitalCrime)
        if actor.isPlayer and str then
          CActions.game:addText(str .. " You are fined " .. fine .. " Guineas!")
        end
      else
        target:addAlertString()
      end
    end

    if target:getFine() >= G_Globals.fineConsideredCapitalCrime then
      target:addThreat(actor, is_violent)
    end
  else -- Just an average villager being hit
    if player_or_summon_at_fault then
      if player_visible then
        target:addGrievanceOrFine(fine)
        if actor.isPlayer and str then
          CActions.game:addText("{col1}" .. str .. "{white}\nIt will cost {col2}" .. fine .. " {white}Guineas to make amends.")
        end
      else
        target:addAlertString()
      end
    end
    target:addThreat(actor, is_violent)
  end

  -- If a player did this somehow, check if grievance or a fine is > a max value, make all onlookers threatened
  if player_or_summon_at_fault then
    if player_visible then
      if target.grievance >= G_Globals.fineConsideredCapitalCrime or target:getFine() >=  G_Globals.fineConsideredCapitalCrime then
        target:addThreatToAllAlliesInLineOfSight(actor, is_violent)
      else
        target:addAlertString()
      end
    end
  else -- Other attackers don't get the same benefit of the doubt!
    target:addThreatToAllAlliesInLineOfSight(actor, is_violent)
  end
end

----------------------------------------------------------------------------------------------------------------------------
function CActions.offer(act, target, item)
  if CActions.game.speechArea.properties["killed_tether"] then
    G_playSFXRSound("error")
    CActions.game:addText("No effect.")
    return false
  end

  local calendar = CActions.game:getCalendar()
  local faction = G_Globals.skillFactions[item.useVar1]

  CActions.game:setIsInventoryPanelOpen(false)
  CActions.game:startWhiteFlash()
  G_startScreenShakeTimeAndPower(2, 20)

  calendar.forceMoonFromFaction(faction)
  G_playSFXRSound("firework")
  CActions.game:addText("The moon resets to the " .. calendar.getMoonAsText().. " phase.")

  return CActions.game:removeCurse(faction)
end

----------------------------------------------------------------------------------------------------------------------------
-- used for shattering a devotional tear
function CActions.shatter(act, target, object)
  return true
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.resetStone()
  if CActions.game.currentWorldData.dungeonType ~= "fixed" or CActions.actorManager:getRelicBoss() == nil then
    CActions.game:openAlertBox("The {col2}strange stone{white} remains cold and inert in your hand. This is obviously not the time or place to use it.", nil, nil, 500)
    G_playSFXRSound("error")
    return false
  end

  CActions.game:reloadCurrentBossLevel()
  return false -- We return 'don't remove this item' here, because reset stones mess with time, and their removal is dealt with inside the reloadCurrentBossLevel code
end

----------------------------------------------------------------------------------------------------------------------------
-- Special effects
function CActions.lifedrain(actor, target, damage, crit, rot, madness, stun, torpor, blindness, bleeding, flame, poison, ang, name)
  if target.actorData.isMachine or target.actorData.isUndead or target.actorData.onlyAffectedBySpecificWeapon then
    CActions.game:addRisingTextToActorWithID(target.ID, "Can't drain!", colourList[RED])
    return
  end

  CActions.game:addRisingTextToActorWithID(target.ID, "drained!", colourList[RED])

  -- alterHealthAndDieIfAppropriate(r, causal_actor, cap, bypass_poise, no_death, no_energy_gain)
  actor:addText("You drain {col2}" .. damage .. "{white} health.")
  actor:alterHealthAndDieIfAppropriate(damage, nil, nil, true, false, true)
end
----------------------------------------------------------------------------------------------------------------------------
function CActions.reaperdrain(actor, target, damage, crit, rot, madness, stun, torpor, blindness, bleeding, flame, poison, ang, name)
  if target.actorData.isMachine or target.actorData.onlyAffectedBySpecificWeapon then
    return
  end

  if actor.actorType ~= "reaper" then return end
  CActions.game:addRisingTextToActorWithID(target.ID, "drained!", colourList[RED])
  actor:alterHealthAndDieIfAppropriate(damage, nil, nil, true, false, true)
end


----------------------------------------------------------------------------------------------------------------------------
CActions.static.populate()
----------------------------------------------------------------------------------------------------------------------------
return CActions

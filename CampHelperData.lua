--[[
  CampHelperData — Forever camping objects.

  Item IDs and benefits from the live Forever camping tables (Wowhead
  Forever camping overview). World objects are matched by name; a few
  placements use a shorter tooltip name than the bag item.
]]

local _, ns = ...

ns.CAMP_BENEFITS = 1229741

-- Campfires are the site, not a feature slot.
ns.FIRES = {
  { name = "Basic Campfire",      slots = 3 },
  { name = "Journeyman Campfire", slots = 5 },
  { name = "Expert Campfire",     slots = 10 },
}

-- family is the slot key: a T2/T3 of the same family replaces T1, one slot.
-- slot = false means it does not occupy a camp-feature slot (the fire).
ns.ITEMS = {
  -- Alchemy
  [279956] = { name = "Mana Well", profession = "Alchemy", family = "alchemy", tier = 1,
    buff = "Mana regeneration", exclusiveWith = "Blessing of Wisdom",
    buffValues = { { level = 1, value = 10 }, { level = 24, value = 15 }, { level = 38, value = 20 }, { level = 54, value = 24 } } },
  [279970] = { name = "Fermenter", profession = "Alchemy", family = "alchemy", tier = 2,
    buff = "Mana regeneration", utility = "Create certain reagents", exclusiveWith = "Blessing of Wisdom" },
  [279990] = { name = "Alchemy Laboratory", profession = "Alchemy", family = "alchemy", tier = 3,
    buff = "Mana regeneration", utility = "Alchemy Lab recipes", exclusiveWith = "Blessing of Wisdom" },

  -- Blacksmithing
  [279944] = { name = "Sharpening Wheel", profession = "Blacksmithing", family = "blacksmithing", tier = 1,
    buff = "Increased Strength", exclusiveWith = "Strength of Earth Totem",
    buffValues = { { level = 1, value = 6 }, { level = 24, value = 11 }, { level = 38, value = 20 }, { level = 54, value = 34 } } },
  [279988] = { name = "Anvil", profession = "Blacksmithing", family = "blacksmithing", tier = 2,
    buff = "Increased Strength", utility = "Usable anvil", exclusiveWith = "Strength of Earth Totem",
    ambiguous = true },
  [279955] = { name = "Master Forge", profession = "Blacksmithing", family = "blacksmithing", tier = 3,
    buff = "Increased Strength", utility = "Forge recipes", exclusiveWith = "Strength of Earth Totem" },

  -- Enchanting
  [279976] = { name = "Enchanted Lute", profession = "Enchanting", family = "enchanting", tier = 1,
    buff = "Armor, stats, and resistances", exclusiveWith = "Mark of the Wild",
    buffValues = { { level = 1, value = 28 }, { level = 10, value = 71 }, { level = 20, value = 114 }, { level = 30, value = 163 }, { level = 40, value = 211 }, { level = 50, value = 260 }, { level = 60, value = 308 } },
    buffValueLabel = "Armor" },
  [279985] = { name = "Arcane Salvager", profession = "Enchanting", family = "enchanting", tier = 2,
    buff = "Armor, stats, and resistances", utility = "More efficient disenchanting", exclusiveWith = "Mark of the Wild" },
  [279987] = { name = "Arcane Forge", profession = "Enchanting", family = "enchanting", tier = 3,
    buff = "Armor, stats, and resistances", utility = "Arcane Forge recipes", exclusiveWith = "Mark of the Wild" },

  -- Engineering (utility; still occupies a feature slot)
  [279950] = { name = "Reagent Bot", profession = "Engineering", family = "engineering", tier = 1,
    utility = "Reagent vendor" },
  [279949] = { name = "Repair Bot", profession = "Engineering", family = "engineering", tier = 2,
    utility = "Reagent vendor and repairs" },
  [279989] = { name = "Anarchist's Workbench", profession = "Engineering", family = "engineering", tier = 3,
    utility = "Anarchist's Workbench recipes" },

  -- Herbalism
  [279962] = { name = "Incense Candle", profession = "Herbalism", family = "herbalism", tier = 1,
    buff = "Increased Intellect", exclusiveWith = "Arcane Intellect",
    buffValues = { { level = 1, value = 2 }, { level = 14, value = 6 }, { level = 28, value = 12 }, { level = 42, value = 18 }, { level = 56, value = 25 } } },
  [279964] = { name = "Greenhouse", profession = "Herbalism", family = "herbalism", tier = 2,
    buff = "Increased Intellect", utility = "Grow herbs from seeds", exclusiveWith = "Arcane Intellect" },
  [279947] = { name = "Seed Hybridizer", profession = "Herbalism", family = "herbalism", tier = 3,
    buff = "Increased Intellect", utility = "Multiply or combine seeds", exclusiveWith = "Arcane Intellect" },

  -- Leatherworking
  [279978] = { name = "Camp Tent", profession = "Leatherworking", family = "leatherworking", tier = 1,
    buff = "Rested XP up to 5% of a level" },
  [279941] = { name = "Tanning Rack", profession = "Leatherworking", family = "leatherworking", tier = 2,
    buff = "Camp Tent rested XP", utility = "Create certain reagents" },
  [279945] = { name = "Sewing Machine", profession = "Leatherworking", family = "leatherworking", tier = 3,
    buff = "Camp Tent rested XP", utility = "Sewing Machine recipes" },

  -- Mining
  [279960] = { name = "Lodestone", profession = "Mining", family = "mining", tier = 1,
    buff = "Increased melee Attack Power", exclusiveWith = "Blessing of Might",
    buffValues = { { level = 1, value = 12 }, { level = 12, value = 20 }, { level = 24, value = 32 }, { level = 36, value = 49 }, { level = 48, value = 67 }, { level = 60, value = 90 } } },
  [279948] = { name = "Rock Garden", profession = "Mining", family = "mining", tier = 2,
    buff = "Increased melee Attack Power", utility = "Spawns a common mining node", exclusiveWith = "Blessing of Might" },
  [279952] = { name = "Molten Foundry", profession = "Mining", family = "mining", tier = 3,
    buff = "Increased melee Attack Power", utility = "Foundry recipes", exclusiveWith = "Blessing of Might" },

  -- Skinning
  [279979] = { name = "Camp Chair", profession = "Skinning", family = "skinning", tier = 1,
    buff = "+2% Critical Strike", exclusiveWith = "Moonkin Aura / Leader of the Pack",
    aliases = { "Chair" }, ambiguous = true },
  [279969] = { name = "Field Guide", profession = "Skinning", family = "skinning", tier = 2,
    buff = "+2% Critical Strike", utility = "Track Beasts", exclusiveWith = "Moonkin Aura / Leader of the Pack" },
  [279938] = { name = "Trapper's Workbench", profession = "Skinning", family = "skinning", tier = 3,
    buff = "+2% Critical Strike", utility = "Contains 1 trap", exclusiveWith = "Moonkin Aura / Leader of the Pack" },

  -- Tailoring (Horde 279972 / Alliance 279973)
  [279972] = { name = "Faction Banner", profession = "Tailoring", family = "tailoring", tier = 1,
    buff = "Increased Spirit", exclusiveWith = "Divine Spirit",
    buffValues = { { level = 1, value = 14 }, { level = 30, value = 19 }, { level = 50, value = 27 }, { level = 60, value = 32 } } },
  [279973] = { name = "Faction Banner", profession = "Tailoring", family = "tailoring", tier = 1,
    buff = "Increased Spirit", exclusiveWith = "Divine Spirit",
    buffValues = { { level = 1, value = 14 }, { level = 30, value = 19 }, { level = 50, value = 27 }, { level = 60, value = 32 } } },
  [279943] = { name = "Spinning Wheel", profession = "Tailoring", family = "tailoring", tier = 2,
    buff = "Increased Spirit", utility = "Create certain reagents", exclusiveWith = "Divine Spirit" },
  [279959] = { name = "Loom", profession = "Tailoring", family = "tailoring", tier = 3,
    buff = "Increased Spirit", utility = "Loom recipes", exclusiveWith = "Divine Spirit" },

  -- Cooking extras (the fire itself is in ns.FIRES)
  [279957] = { name = "Cookie's Feast", profession = "Cooking", family = "cooking-feast", tier = 2,
    utility = "Stamina-boosting food" },
  [279982] = { name = "Iron Oven", profession = "Cooking", family = "cooking-oven", tier = 4,
    utility = "Advanced cooking recipes" },

  -- First Aid
  [279968] = { name = "First Aid Kit", profession = "First Aid", family = "firstaid", tier = 1,
    buff = "Increased Stamina", exclusiveWith = "Power Word: Fortitude",
    buffValues = { { level = 1, value = 3 }, { level = 12, value = 8 }, { level = 24, value = 21 }, { level = 36, value = 34 }, { level = 48, value = 45 }, { level = 60, value = 56 } } },
  [279940] = { name = "Toxin Study", profession = "First Aid", family = "firstaid", tier = 2,
    buff = "Increased Stamina", utility = "Healing potions and antivenom", exclusiveWith = "Power Word: Fortitude" },
  [279951] = { name = "Plague Doctor's Laboratory", profession = "First Aid", family = "firstaid", tier = 3,
    buff = "Increased Stamina", utility = "Healing potions and poultices", exclusiveWith = "Power Word: Fortitude" },

  -- Fishing
  [279967] = { name = "Fish Bowl", profession = "Fishing", family = "fishing", tier = 1,
    buff = "+8% all stats", exclusiveWith = "Blessing of Kings" },
  [279965] = { name = "Fishing Rack", profession = "Fishing", family = "fishing", tier = 2,
    buff = "+8% all stats", utility = "Uncommon fish for 1 hour; fishing lures", exclusiveWith = "Blessing of Kings" },
  [279966] = { name = "Fishing Hut", profession = "Fishing", family = "fishing", tier = 3,
    buff = "+8% all stats", utility = "Rare fish for 1 hour; fishing lures", exclusiveWith = "Blessing of Kings" },

  -- Cosmetic
  [278030] = { name = "Scarlet Banner", profession = "Cosmetic", family = "scarlet", tier = 1,
    utility = "Cosmetic banner" },
}

-- Kits in bags (not placed world objects). Used for "you can place".
ns.KITS = {
  [279981] = { name = "Basic Campfire Kit", slots = 3 },
  [279961] = { name = "Journeyman Campfire Kit", slots = 5 },
  [279974] = { name = "Expert Campfire Kit", slots = 10 },
}

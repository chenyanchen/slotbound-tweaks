-- The tweaks' own UI text, English. Other languages (lang/<code>.lua, named
-- after the game's language codes) may leave keys out: missing keys fall
-- back to this file. Keep the %s / %d placeholders in the same order.
-- Words the game already translates (Items, Cores, Units, Shop)
-- come from the game; see GAME_WORDS in i18n.lua.
return {
  -- panel
  ["panel.hint"] = "Tab switch   F8/Esc close",
  ["panel.tainted"] = "Modified: leaderboard submissions off until the game restarts.",
  ["panel.clean"] = "Unmodified: leaderboard submissions on.",

  -- shared
  ["items"] = "Items",
  ["cores"] = "Cores",
  ["units"] = "Units",
  ["shop"] = "Shop",
  ["on"] = "ON",
  ["off"] = "OFF",
  ["level"] = "Lv %d/%d",
  ["lock.battle"] = "Can't be changed during a battle.",
  ["lock.spinning"] = "Wait for the slot machine to stop.",

  -- bar editor (Symbol Weights, Unit Grades)
  ["weights.loading"] = "Waiting for the game to load...",
  ["weights.help"] = "O only   0 zero   R reset   E on/off   White tick: game default",

  -- slots + catalog (Items, Cores, Imprints)
  ["picker.no_run"] = "Start or continue a run to edit.",
  ["picker.empty"] = "(empty)",
  ["picker.none"] = "(none)",
  ["picker.all"] = "All",
  ["picker.hint"] = "Gold corner: owned   Green dot: offered",
  ["rarity.C"] = "Common",
  ["rarity.U"] = "Uncommon",
  ["rarity.R"] = "Rare",
  ["rarity.L"] = "Legendary",
  ["icon.gold"] = "Gold",
  ["icon.essence"] = "Essence",
  ["icon.joker"] = "Joker",

  -- Symbol Weights
  ["tab.symbol_weights"] = "Symbol Weights",

  -- Unit Grades
  ["tab.unit_grades"] = "Unit Grades",
  ["unit_grades.note"] = "Pity is off while these differ from the game's odds.",

  -- Items
  ["items.help"] = "Click a slot, then an item   Del delete",
  ["items.slots"] = "Item slots  %d/%d",
  ["items.in_slot"] = "%s is already in slot %d.",
  ["items.full"] = "All item slots are full.",
  ["items.stage"] = "stage %d item",
  ["items.sold"] = "sold",

  -- Cores
  ["cores.help"] = "Click a slot, then a core   Del remove",
  ["cores.selection"] = "Core selection",
  ["cores.manual"] = "manual use",
  ["cores.consumable"] = "consumable",
  ["cores.active_slot"] = "%s is already active (slot %d).",
  ["cores.active"] = "%s is already active.",
  ["cores.offered"] = "%s is already offered.",
  ["cores.full"] = "All core slots are full.",
  ["cores.add_failed"] = "Could not add %s.",
  ["cores.remove_failed"] = "Could not remove %s.",

  -- Imprints
  ["imprints.title"] = "Imprints",
  ["imprints.modal"] = "Finish the game's imprint choice first.",
  ["imprints.list"] = "Imprints of unit %d  %d/%d",
  ["imprints.locked"] = "(locked)",
  ["imprints.has"] = "This unit already has %s (slot %d).",
  ["imprints.full"] = "All imprint slots of this unit are full.",
  ["imprints.none"] = "No imprints.",
  ["imprints.passes"] = "Passes on when absorbed: %s",

  -- Units (the tab: level and stars here, imprints above)
  ["units.help"] = "Click a unit, a slot, then an imprint   -/+ level   Del remove",
  ["units.meta"] = "%s  stars %d/%d  Lv %d  imprints %d/%d",
  ["units.lv"] = "Lv %d",
  ["units.next"] = "Lv %d: %d stars (the game opens its class promotion)",
  ["units.max_stars"] = "All stars reached.",
  ["units.promotion"] = "Finish the game's class promotion first.",
  ["units.level_failed"] = "Couldn't change the level.",

  -- Auto Battle
  ["tab.auto_battle"] = "Auto Battle",
  ["auto_battle.intro"] = "Automatically start the next battle when the battlefield is ready.",
  ["auto_battle.status_label"] = "Status",
  ["auto_battle.run_info"] = "Wave %d   Auto-started: %d",
  ["auto_battle.session_info"] = "Auto-started this session: %d",
  ["auto_battle.help"] = "E / Space on/off",
  ["auto_battle.note"] = "Automatically pauses for modals, shop, fate stones, absorb mode, and while this panel is open.",
  ["auto_battle.status.off"] = "Off.",
  ["auto_battle.status.unavailable"] = "Game battle-start hook unavailable.",
  ["auto_battle.status.no_run"] = "Waiting for a run to start.",
  ["auto_battle.status.ended"] = "Run ended.",
  ["auto_battle.status.battle"] = "In battle (Wave %d).",
  ["auto_battle.status.starting"] = "Starting Wave %d...",
  ["auto_battle.status.panel_open"] = "Ready — will start Wave %d when the panel closes.",
  ["auto_battle.status.tutorial"] = "Paused during tutorial.",
  ["auto_battle.status.paused"] = "Paused (menu or overlay open).",
  ["auto_battle.status.shop"] = "Waiting: item shop is open.",
  ["auto_battle.status.stone"] = "Waiting: fate stones screen is open.",
  ["auto_battle.status.absorb"] = "Waiting: absorb mode is active.",
  ["auto_battle.status.core"] = "Waiting: core selection pending.",
  ["auto_battle.status.promotion"] = "Waiting: class promotion pending.",
  ["auto_battle.status.imprint"] = "Waiting: imprint choice pending.",
  ["auto_battle.status.awakening"] = "Waiting: awakening choice pending.",
  ["auto_battle.status.doors"] = "Waiting: abyss door choice pending.",
  ["auto_battle.status.targeting"] = "Waiting: manual core targeting active.",
  ["auto_battle.status.spinning"] = "Waiting: slot machine is spinning.",
  ["auto_battle.status.busy"] = "Waiting for animations to finish...",
}

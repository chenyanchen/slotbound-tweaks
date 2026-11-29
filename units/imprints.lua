-- Units tab, imprint part: add, swap, level or remove the imprints of the
-- units on the board. Loaded by features/units.lua as
-- T.loadLua("units/imprints.lua")(T, view).
--
-- How the game keeps imprints (v1.0.3):
--   constants.imprint.definitions   id -> { id, name, icon, tag, condition, shortDesc,
--                                   levels = { { desc, shortDesc, stats }, ... } }
--   constants.imprint.slots         grade -> imprint slots of a unit of that grade
--   battlefield.rosterUnits[i]      the board's units (a sparse list); each has
--     .imprints = { inst, ... }     inst = copy of the def without `levels`, plus
--                                   level, maxLevel, rarity, and desc/shortDesc/stats
--                                   of its level
--     .maxImprintSlots
--   src.game.battlefield.signatureImprint(unit) -> the imprint a unit passes on
--     when it is absorbed, by symbol and grade; that grade is the imprint's rarity.
--   The absorb code refreshes an inst's level with a local helper
--   (inst, level) found among battlefield.dropRoster's upvalues.
-- The run save deep-copies rosterUnits, imprints included.
--
-- Leaderboard guard: every imprint this creates or changes carries MARK, which
-- the run save keeps; while any unit on the board has one, the session is
-- tainted, so continuing a modified run after a restart taints too.
--
-- view = { flash(fmt, ...), selectImprint(i) } from the tab.

return function(T, view)
  local MARK = "__slotboundTweaks"
  local picker = T.picker
  local units = T.units
  local M = {}
  local F = {}

  --------------------------------------------------------------------------
  -- game access
  --------------------------------------------------------------------------
  local function imprintData()
    local C = package.loaded["src.data.constants"]
    local im = type(C) == "table" and C.imprint
    if type(im) == "table" and type(im.definitions) == "table" then return im end
    return nil
  end

  function M.available() return imprintData() ~= nil end

  local function definition(id)
    local im = imprintData()
    local d = im and im.definitions[id]
    return type(d) == "table" and type(d.levels) == "table" and d or nil
  end

  -- imprint id -> the grade of the units that pass it on (its rarity)
  local function rarities()
    if F.rarities then return F.rarities end
    local BF = package.loaded["src.game.battlefield"]
    local sig = type(BF) == "table" and BF.signatureImprint
    local out, found = {}, false
    if type(sig) == "function" then
      for _, sym in ipairs(T.gameSymbols()) do
        for _, g in ipairs(units.gradeOrder()) do
          local ok, r = pcall(sig, { sym = sym, grade = g })
          local id = ok and (type(r) == "table" and r.id or r)
          if type(id) == "string" and out[id] == nil then out[id] = g; found = true end
        end
      end
    end
    if found then F.rarities = out end
    return out
  end

  -- The game's helper that sets an inst's level, desc, shortDesc and stats:
  -- a 2-parameter upvalue of battlefield.dropRoster that reads
  -- definitions/levels and leaves the imprint list alone. Verified on a
  -- scratch copy before use; nil if not found.
  local function findLevelHelper()
    if F.levelHelper ~= nil then return F.levelHelper or nil end
    local bf = rawget(_G, "battlefield")
    local drop = type(bf) == "table" and rawget(bf, "dropRoster")
    local im = imprintData()
    if type(drop) ~= "function" or not im then return nil end
    local probeId = next(im.definitions)
    local def = definition(probeId)
    if not def or #def.levels < 2 then return nil end
    local helper = false
    for i = 1, 80 do
      local n, f = debug.getupvalue(drop, i)
      if n == nil then break end
      if type(f) == "function" and debug.getinfo(f, "u").nparams == 2 then
        local okD, bc = pcall(string.dump, f)
        if okD and bc:find("levels", 1, true) and bc:find("definitions", 1, true)
            and bc:find("stats", 1, true) and not bc:find("imprints", 1, true) then
          local scratch = { id = probeId, level = 1 }
          local ok = pcall(f, scratch, 2)
          if ok and scratch.level == 2 and scratch.desc == def.levels[2].desc and type(scratch.stats) == "table" then
            helper = f
            break
          end
        end
      end
    end
    F.levelHelper = helper
    T.log("units: imprint level helper %s", helper and "found" or "not found (using a built-in copy)")
    return helper or nil
  end

  local function copyTable(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copyTable(v) end
    return out
  end

  local function setInstLevel(inst, level)
    local def = definition(inst.id)
    if not def then return false end
    level = math.max(1, math.min(#def.levels, level))
    local helper = findLevelHelper()
    if helper and pcall(helper, inst, level) and inst.level == level then return true end
    local L = def.levels[level]
    inst.level = level
    inst.desc = L.desc
    inst.shortDesc = L.shortDesc or def.shortDesc
    inst.stats = copyTable(L.stats or {})
    return true
  end

  local function newInst(def, level)
    local inst = {}
    for k, v in pairs(def) do if k ~= "levels" then inst[k] = v end end
    inst.maxLevel = #def.levels
    inst.rarity = rarities()[def.id] or "normal"
    setInstLevel(inst, level or 1)
    inst[MARK] = true
    return inst
  end

  local function imprintsOf(u)
    if type(u.imprints) ~= "table" then u.imprints = {} end
    return u.imprints
  end

  function M.count(u) return #imprintsOf(u) end

  function M.slots(u)
    local n = tonumber(u.maxImprintSlots)
    if not n then
      local im = imprintData()
      n = im and type(im.slots) == "table" and tonumber(im.slots[u.grade]) or 1
    end
    return math.max(n, #imprintsOf(u))
  end

  -- The most imprint slots any unit can have (5 in 1.0.3: Prism). The
  -- imprint section always shows this many rows so its size doesn't change
  -- with the selected unit's grade.
  local function slotRows(ctx)
    local n = 1
    local im = imprintData()
    for _, v in pairs(im and type(im.slots) == "table" and im.slots or {}) do n = math.max(n, tonumber(v) or 0) end
    for _, e in ipairs(ctx.units) do n = math.max(n, M.slots(e.unit)) end
    return n
  end

  -- the game's imprint choice is open
  function M.lockReason()
    for _, t in ipairs({ rawget(_G, "ui"), rawget(_G, "battlefield") }) do
      local m = type(t) == "table" and rawget(t, "imprintModal")
      if type(m) == "table" and m.active then return T.tr("imprints.modal") end
    end
    return nil
  end

  function M.catalog()
    if F.catalog then return F.catalog end
    local im = imprintData()
    if not im then return {} end
    local rar = rarities()
    local list = {}
    for id, d in pairs(im.definitions) do
      if type(d) == "table" and type(d.levels) == "table" and #d.levels > 0 then
        list[#list + 1] = { id = id, def = d, rarity = rar[id] or "special", maxLevel = #d.levels }
      end
    end
    table.sort(list, function(a, b)
      local ra, rb = units.gradeRank(a.rarity), units.gradeRank(b.rarity)
      if ra ~= rb then return ra < rb end
      return a.id < b.id
    end)
    F.catalog = list
    return list
  end

  -- built on every draw: the labels follow the game's language
  function M.filters()
    return picker.filtersFrom(M.catalog(), function(d) return d.rarity end, units.gradeLabel, units.gradeRank)
  end

  function M.filterOf(d) return d.rarity end

  local icons = {}
  function M.icon(d)
    local id = d.id
    if icons[id] == nil then
      local def = definition(id)
      local ok, img = false, nil
      if def and type(def.icon) == "string" then ok, img = pcall(love.graphics.newImage, def.icon) end
      icons[id] = ok and img or false
    end
    return icons[id] or nil
  end

  function M.color(d) return units.gradeColor(d.rarity) end

  --------------------------------------------------------------------------
  -- localized text
  --------------------------------------------------------------------------
  function M.name(d)
    local id = d.id
    local L = package.loaded["src.data.language"]
    local def = definition(id)
    return T.gameText("imprint.name." .. id)
      or (type(L) == "table" and type(L.imprintNameMap) == "table" and L.imprintNameMap[id])
      or (def and def.name) or tostring(id)
  end

  function M.effect(d, level)
    local def = definition(d.id)
    local L = def and def.levels[math.max(1, math.min(#def.levels, level or 1))]
    return picker.plainText(T.gameText("imprint.desc." .. d.id .. "_" .. (level or 1)) or (L and L.desc) or "")
  end

  local function levelOf(e) return tonumber(e and e.level) or 1 end
  local function maxLevelOf(e)
    local def = e and definition(e.id)
    return def and #def.levels or math.max(1, tonumber(e and e.maxLevel) or 1)
  end

  function M.meta(d, level)
    local m = string.format("%s  %s", units.gradeLabel(d.rarity), T.tr("level", level, maxLevelOf(d)))
    local short = T.gameText("imprint.short." .. d.id)
    if short then m = m .. "   " .. picker.plainText(short) end
    return m
  end

  local function signatureOf(u)
    local BF = package.loaded["src.game.battlefield"]
    if type(BF) ~= "table" or type(BF.signatureImprint) ~= "function" then return nil end
    local ok, r = pcall(BF.signatureImprint, u)
    local id = ok and (type(r) == "table" and r.id or r)
    return type(id) == "string" and id or nil
  end

  -- lines for the unit's detail box: its imprints, then what it passes on
  function M.lines(u)
    local parts = {}
    for _, inst in ipairs(imprintsOf(u)) do
      parts[#parts + 1] = string.format("%s %s", M.name(inst), T.tr("level", levelOf(inst), maxLevelOf(inst)))
    end
    local lines = { #parts > 0 and table.concat(parts, ", ") or T.tr("imprints.none") }
    local sig = signatureOf(u)
    if sig then lines[#lines + 1] = T.tr("imprints.passes", M.name({ id = sig })) end
    return lines
  end

  --------------------------------------------------------------------------
  -- editing
  --------------------------------------------------------------------------
  local function indexOf(u, id)
    for i, inst in ipairs(imprintsOf(u)) do if inst.id == id then return i end end
    return nil
  end

  local function changed(u, what, ...)
    T.taint("imprint editor")
    local qm = package.loaded["src.game.quest"]
    if type(qm) == "table" and type(qm.onMaxImprintsChange) == "function" then pcall(qm.onMaxImprintsChange, u) end
    T.log("units: %s (%s): " .. what, units.name(u), tostring(u.grade), ...)
  end

  -- put catalog entry `c` into imprint row i of unit u (i = #imprints + 1 adds)
  function M.put(u, i, c)
    local list = imprintsOf(u)
    local old = list[i]
    if old and old.id == c.id then return end
    local j = indexOf(u, c.id)
    if j then
      view.flash("%s", T.tr("imprints.has", M.name(c), j))
      view.selectImprint(j)
      return
    end
    if not old then
      if #list >= M.slots(u) then view.flash("%s", T.tr("imprints.full")); return end
      i = #list + 1
    end
    list[i] = newInst(c.def, old and math.min(levelOf(old), #c.def.levels) or 1)
    changed(u, "slot %d %s -> %s", i, old and tostring(old.id) or "empty", c.id)
    view.selectImprint(i)
  end

  function M.add(u, c) M.put(u, #imprintsOf(u) + 1, c) end

  local function setLevel(ctx, i, level)
    local inst = imprintsOf(ctx.unit)[i]
    if not inst or levelOf(inst) == level then return end
    if setInstLevel(inst, level) then
      inst[MARK] = true
      changed(ctx.unit, "%s Lv %d", tostring(inst.id), level)
    end
  end

  local function removeImprint(ctx, i)
    local list = imprintsOf(ctx.unit)
    local inst = list[i]
    if not inst then return end
    table.remove(list, i)
    changed(ctx.unit, "removed %s", tostring(inst.id))
  end

  function M.guard()
    for _, e in ipairs(units.board()) do
      for _, inst in ipairs(type(e.unit.imprints) == "table" and e.unit.imprints or {}) do
        if type(inst) == "table" and inst[MARK] then T.taint("imprint editor"); return end
      end
    end
  end

  -- the selected unit's imprint slots (ctx.unit, its position ctx.n)
  M.section = {
    title = function(ctx)
      if not ctx.unit then return T.tr("imprints.title") end
      return T.tr("imprints.list", ctx.n, #imprintsOf(ctx.unit), M.slots(ctx.unit))
    end,
    slots = function(ctx) return ctx.unit and slotRows(ctx) or 0 end,
    selectable = function(ctx)
      return ctx.unit and math.min(#imprintsOf(ctx.unit) + 1, M.slots(ctx.unit)) or 0
    end,
    get = function(ctx, i) return ctx.unit and imprintsOf(ctx.unit)[i] or nil end,
    put = function(ctx, i, c) if ctx.unit then M.put(ctx.unit, i, c) end end,
    mark = "owned",
    right = function(_, _, e) return T.tr("level", levelOf(e), maxLevelOf(e)) end,
    emptyText = function(ctx, i)
      if i > M.slots(ctx.unit) then return T.tr("imprints.locked") end
      return nil -- (empty)
    end,
    level = levelOf, maxLevel = maxLevelOf, setLevel = setLevel,
    remove = removeImprint,
  }

  return M
end

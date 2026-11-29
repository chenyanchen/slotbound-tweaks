-- Units tab, level part: a unit's level (Lv) and stars. Loaded by
-- features/units.lua as T.loadLua("units/level.lua")(T, view).
--
-- How the game keeps unit levels (v1.0.4):
--   battlefield.rosterUnits[i]   the board's units; each has
--     .absorbLV                  the level shown as "LV." (raised by absorbing)
--     .rank                      stars (1..maxRankByGrade[grade])
--     .stats                     atk / hp / aspd / distance, with the level's
--                                multipliers applied (_absorbLvApplied)
--   constants.evolution.rankThresholds[grade][rank]   level that earns a star
--   constants.evolution.maxRankByGrade[grade]   caps stars only: levels have no
--     cap (absorbGrowthEfficiency's last tier runs to math.huge)
--   _G.__slotSetAwakeningLevel(unit, lv)   the game's setter: sets absorbLV and
--     re-applies the level multipliers to stats (reversible). Fallback: the
--     1-parameter applier among battlefield.new's upvalues.
--   The promotion check (unit) is another upvalue of battlefield.new (and of
--   _G.__slotStoneRaiseRank): when absorbLV reaches the next star's threshold
--   it sets needsClassSelect / pendingRank and the game opens its own class
--   promotion choice (ui._promotionSelect); after each choice the game checks
--   the next star by itself.
--
-- Leaderboard guard: every unit this changes carries MARK, which the run save
-- keeps (it deep-copies rosterUnits); while any unit on the board has it, the
-- session is tainted, so continuing a modified run taints too.
--
-- view = { flash(fmt, ...) } from the tab.

return function(T, view)
  local MARK = "__slotboundTweaks"
  local units = T.units
  local M = {}
  local F = {}

  --------------------------------------------------------------------------
  -- game access
  --------------------------------------------------------------------------
  local function evolution()
    local C = package.loaded["src.data.constants"]
    local ev = type(C) == "table" and C.evolution
    if type(ev) == "table" and type(ev.rankThresholds) == "table" then return ev end
    return nil
  end

  function M.available() return evolution() ~= nil end

  function M.level(u) return tonumber(u and u.absorbLV) or 1 end
  function M.stars(u) return tonumber(u and u.rank) or 1 end

  function M.maxStars(u)
    local ev = evolution()
    local m = ev and type(ev.maxRankByGrade) == "table" and tonumber(ev.maxRankByGrade[u.grade])
    return m or M.stars(u)
  end

  -- the level that earns `rank` stars (1 for the first star)
  local function threshold(u, rank)
    if rank <= 1 then return 1 end
    local ev = evolution()
    local t = ev and ev.rankThresholds[u.grade]
    return type(t) == "table" and tonumber(t[rank]) or nil
  end

  -- lowest level that still matches the unit's stars (stars are never taken away)
  function M.minLevel(u) return threshold(u, M.stars(u)) or 1 end
  function M.maxLevel() return math.huge end -- the game has no level cap

  local function copyDeep(t, seen)
    if type(t) ~= "table" then return t end
    seen = seen or {}
    if seen[t] then return seen[t] end
    local out = {}
    seen[t] = out
    for k, v in pairs(t) do out[k] = copyDeep(v, seen) end
    return out
  end

  local function hasConsts(f, want, avoid)
    local ok, bc = pcall(string.dump, f)
    if not ok then return false end
    for _, w in ipairs(want) do if not bc:find(w, 1, true) then return false end end
    for _, w in ipairs(avoid or {}) do if bc:find(w, 1, true) then return false end end
    return true
  end

  -- 1-parameter functions among the upvalues of the given functions
  local function candidates(fns)
    local list, seen = {}, {}
    for _, fn in ipairs(fns) do
      for i = 1, 255 do
        if type(fn) ~= "function" then break end
        local n, f = debug.getupvalue(fn, i)
        if n == nil then break end
        if type(f) == "function" and not seen[f] and debug.getinfo(f, "u").nparams == 1 then
          seen[f] = true
          list[#list + 1] = f
        end
      end
    end
    return list
  end

  local function bfNew()
    local BF = package.loaded["src.game.battlefield"]
    return type(BF) == "table" and BF.new or nil
  end

  -- does setter(copy, lv) set the level and change the stats?
  local function setterWorks(set, u)
    local probe = copyDeep(u)
    local lv = M.level(u) + 1
    local before = type(probe.stats) == "table" and probe.stats.atk
    local ok = pcall(set, probe, lv)
    return ok and probe.absorbLV == lv and type(probe.stats) == "table" and probe.stats.atk ~= before
  end

  -- The level setter, verified on a scratch copy of `u`; nil if none works.
  local function findSetter(u)
    if F.setter ~= nil then return F.setter or nil end
    local set = false
    local g = rawget(_G, "__slotSetAwakeningLevel")
    if type(g) == "function" and setterWorks(g, u) then
      set = g
      T.log("units: level setter is the game's __slotSetAwakeningLevel")
    else
      for _, f in ipairs(candidates({ g, bfNew() })) do
        if hasConsts(f, { "absorbLV", "_absorbLvApplied", "getAbsorbLvMultipliers", "stats" }, { "rankThresholds" }) then
          local s = function(unit, lv) unit.absorbLV = lv; f(unit) end
          if setterWorks(s, u) then set = s; break end
        end
      end
      T.log("units: level setter %s", set and "found (battlefield applier)" or "not found")
    end
    F.setter = set
    return set or nil
  end

  -- The promotion check, verified on a scratch copy of `u` (which must have
  -- reached its next star's level): it must ask for a class or add a star.
  local function findPromoter(u)
    if F.promoter ~= nil then return F.promoter or nil end
    local found = false
    for _, f in ipairs(candidates({ rawget(_G, "__slotStoneRaiseRank"), bfNew() })) do
      if hasConsts(f, { "rankThresholds", "needsClassSelect", "pendingRank", "absorbLV" }) then
        local probe = copyDeep(u)
        local ok = pcall(f, probe)
        if ok and (probe.needsClassSelect or M.stars(probe) > M.stars(u)) then found = f; break end
      end
    end
    T.log("units: promotion check %s", found and "found" or "not found")
    F.promoter = found
    return found or nil
  end

  -- a class promotion is open or about to open
  function M.lockReason()
    local ui = rawget(_G, "ui")
    local p = type(ui) == "table" and rawget(ui, "_promotionSelect")
    local open = type(p) == "table" and p.active
    if not open then
      for _, e in ipairs(units.board()) do
        if e.unit.needsClassSelect then open = true; break end
      end
    end
    return open and T.tr("units.promotion") or nil
  end

  --------------------------------------------------------------------------
  -- editing
  --------------------------------------------------------------------------
  -- When the level reaches the next star, let the game promote the unit:
  -- it opens its class choice and checks the following star after it.
  local function promote(u)
    local r = M.stars(u)
    local need = r < M.maxStars(u) and threshold(u, r + 1)
    if not need or M.level(u) < need then return end
    local f = findPromoter(u)
    if not f then return end
    local ok, err = pcall(f, u)
    if not ok then T.log("units: promotion failed: %s", tostring(err)) end
  end

  function M.setLevel(u, level)
    if M.level(u) == level then return end
    local set = findSetter(u)
    if not set then view.flash("%s", T.tr("units.level_failed")); return end
    local old = M.level(u)
    local ok, err = pcall(set, u, level)
    if not ok or M.level(u) ~= level then
      T.log("units: setting Lv %d failed: %s", level, tostring(err))
      view.flash("%s", T.tr("units.level_failed"))
      return
    end
    u[MARK] = true
    T.taint("unit level editor")
    T.log("units: %s (%s) Lv %d -> %d", units.name(u), tostring(u.grade), old, level)
    promote(u)
  end

  function M.guard()
    for _, e in ipairs(units.board()) do
      if e.unit[MARK] then T.taint("unit level editor"); return end
    end
  end

  --------------------------------------------------------------------------
  -- detail text
  --------------------------------------------------------------------------
  local function round(v) return math.floor((tonumber(v) or 0) + 0.5) end

  -- lines for the unit's detail box: stats, then the next star
  function M.lines(u)
    local st = type(u.stats) == "table" and u.stats or {}
    local parts = {}
    for _, k in ipairs({ "atk", "hp", "distance" }) do
      local key = k == "distance" and "dist" or k
      if st[k] then parts[#parts + 1] = (T.gameText("stat_tooltip_" .. key) or key:upper()) .. " " .. round(st[k]) end
    end
    local r = M.stars(u)
    local nxt = r < M.maxStars(u) and threshold(u, r + 1)
    return {
      table.concat(parts, "   "),
      nxt and T.tr("units.next", nxt, r + 1) or T.tr("units.max_stars"),
    }
  end

  return M
end

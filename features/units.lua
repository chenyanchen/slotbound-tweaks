-- Units: one F8 panel tab for everything about the units on the board, built
-- on picker.lua. Each kind of unit property is a module under units/:
--
--   units/level.lua      level (Lv) and stars: -/+ on each unit row
--   units/imprints.lua   imprints: the selected unit's imprint slots and the
--                        imprint catalog
--
-- A module is loaded with T.loadLua("units/<name>.lua")(T, view) and gives
-- the tab its lockReason(), guard() (leaderboard), lines(u) (the unit's
-- detail box) and its own controls. The tab owns the unit list (it scrolls
-- when the board has more units than fit), the selection and the locks
-- shared by all of them (menu, battle, spinning).

return function(T)
  local units = T.units
  local F = { checkTimer = 0 }
  local tab

  local IMPRINT_SECTION = 2
  local view = {
    flash = function(...) tab.flash(...) end,
    selectImprint = function(i) tab.select(IMPRINT_SECTION, i) end,
  }
  local level = T.loadLua("units/level.lua")(T, view)
  local imprints = T.loadLua("units/imprints.lua")(T, view)
  local modules = { level, imprints }

  -- the panel remembers the last tab: the tabs this one replaced
  if T.panel.cfg and (T.panel.cfg.tab == "imprints" or T.panel.cfg.tab == "unit_levels") then
    T.panel.cfg.tab = "units"
  end

  -- ctx = { units, unit, n } while a run is going, plus a reason string when
  -- the units can be viewed but not edited. ctx.unit is the unit whose
  -- imprints the second section shows (the last one selected in the list).
  local function runCtx()
    local phase = rawget(_G, "phase")
    if not level.available() or not imprints.available() or phase == nil or phase == "menu" then return nil end
    local ctx = { units = units.board() }
    local sel = tab and tab._state.sel
    if sel and sel[1] == 1 and ctx.units[sel[2]] then F.unit = ctx.units[sel[2]].unit end
    for i, e in ipairs(ctx.units) do
      if e.unit == F.unit then ctx.unit, ctx.n = e.unit, i end
    end
    if not ctx.unit and ctx.units[1] then ctx.unit, ctx.n = ctx.units[1].unit, 1; F.unit = ctx.unit end
    if phase == "battle" then return ctx, T.tr("lock.battle") end
    if rawget(_G, "uiLocked") then return ctx, T.tr("lock.spinning") end
    for _, m in ipairs(modules) do
      local reason = m.lockReason()
      if reason then return ctx, reason end
    end
    return ctx
  end

  --------------------------------------------------------------------------
  -- detail box: unit rows are wrapped as { unit = u } (no `id`, so the
  -- catalog ignores them); anything else is an imprint
  --------------------------------------------------------------------------
  local function name(d)
    if d.unit then return units.name(d.unit) end
    return imprints.name(d)
  end

  local function meta(d, lv)
    if not d.unit then return imprints.meta(d, lv) end
    local u = d.unit
    return T.tr("units.meta", units.gradeLabel(u.grade), level.stars(u), level.maxStars(u),
      level.level(u), imprints.count(u), imprints.slots(u))
  end

  local function effect(d, lv)
    if not d.unit then return imprints.effect(d, lv) end
    local lines = {}
    for _, m in ipairs(modules) do
      for _, line in ipairs(m.lines(d.unit)) do lines[#lines + 1] = line end
    end
    return table.concat(lines, "\n")
  end

  tab = T.picker.tab({
    id = "units", title = function() return T.tr("units") end,
    context = runCtx,
    catalog = imprints.catalog,
    filters = imprints.filters,
    filterOf = imprints.filterOf,
    name = name, effect = effect, meta = meta,
    icon = function(d) return d.unit and units.icon(d.unit) or imprints.icon(d) end,
    color = function(d) return d.unit and units.gradeColor(d.unit.grade) or imprints.color(d) end,
    help = function() return T.tr("units.help") end,
    sections = {
      {
        title = function(ctx) return string.format("%s  %d", T.tr("units"), #ctx.units) end,
        slots = function(ctx) return #ctx.units end,
        scroll = true,
        get = function(ctx, i) return ctx.units[i] and { unit = ctx.units[i].unit } or nil end,
        -- a catalog imprint clicked while a unit is selected goes into its next slot
        put = function(ctx, i, c)
          local e = ctx.units[i]
          if e then F.unit = e.unit; imprints.add(e.unit, c) end
        end,
        right = function(_, _, e) return T.tr("units.lv", level.level(e.unit)) end,
        level = function(e) return level.level(e.unit) end,
        minLevel = function(e) return level.minLevel(e.unit) end,
        maxLevel = function(e) return level.maxLevel(e.unit) end,
        setLevel = function(ctx, i, lv)
          local e = ctx.units[i]
          if e then level.setLevel(e.unit, lv) end
        end,
      },
      imprints.section,
    },
  })

  local feature = { _state = F, tab = tab, level = level, imprints = imprints }

  function feature.update(dt)
    F.checkTimer = F.checkTimer - dt
    if F.checkTimer > 0 then return end
    F.checkTimer = 0.5
    for _, m in ipairs(modules) do m.guard() end
  end

  return feature
end

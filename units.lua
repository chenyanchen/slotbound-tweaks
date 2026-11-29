-- Units: shared access to the units on the board, used by the Units tab
-- (features/units.lua and its modules under units/).
--
--   T.units.board()          -> { { pos = i, unit = u }, ... } in roster order
--                               (battlefield.rosterUnits is a sparse list)
--   T.units.name(u)          -> the unit's name in the game's language
--   T.units.icon(u)          -> the game's icon of the unit's symbol, or nil
--   T.units.gradeOrder()     -> constants.unitGrades.order
--   T.units.gradeRank(g)     -> position of g in the order (99 if unknown)
--   T.units.gradeLabel(g)    -> the game's label of grade g
--   T.units.gradeColor(g)    -> {r, g, b}, the game's grade color

return function(T)
  local U = {}

  function U.gradeOrder()
    local C = package.loaded["src.data.constants"]
    local ug = type(C) == "table" and C.unitGrades
    return type(ug) == "table" and type(ug.order) == "table" and ug.order or {}
  end

  function U.gradeRank(g)
    for i, v in ipairs(U.gradeOrder()) do if v == g then return i end end
    return 99
  end

  function U.gradeLabel(g)
    return T.gameText("grade.label." .. tostring(g)) or tostring(g or "?")
  end

  function U.gradeColor(g)
    local C = package.loaded["src.data.constants"]
    local colors = type(C) == "table" and type(C.unitGrades) == "table" and C.unitGrades.colors
    local c = type(colors) == "table" and colors[g]
    if type(c) == "table" and tonumber(c[1]) then return c end
    return { 0.85, 0.85, 0.88 }
  end

  function U.board()
    local bf = rawget(_G, "battlefield")
    local roster = type(bf) == "table" and rawget(bf, "rosterUnits")
    local list = {}
    if type(roster) ~= "table" then return list end
    for pos, u in pairs(roster) do
      if type(pos) == "number" and type(u) == "table" and u.grade then list[#list + 1] = { pos = pos, unit = u } end
    end
    table.sort(list, function(a, b) return a.pos < b.pos end)
    return list
  end

  -- A promoted unit's class name via the game's translateUnitName(key, lang)
  -- (it normalizes keys such as "엘프병사" through unit.display.* first;
  -- unknown keys come back as "unit.name.<key>" or "Unknown"). A unit
  -- without a class (normal grade) is named after its symbol, as the game
  -- does: merc_contract_unit_<sym>.
  function U.name(u)
    local L = package.loaded["src.data.language"]
    local key = u.subclassKey or u.subclassName or u.subclass
    if key and type(L) == "table" and type(L.translateUnitName) == "function" then
      local ok, n = pcall(L.translateUnitName, key, T.lang())
      if ok and type(n) == "string" and n ~= "" and n ~= "Unknown" and not n:find("^unit%.name%.") then
        return n
      end
    end
    return (u.sym and T.gameText("merc_contract_unit_" .. tostring(u.sym)))
      or (key and tostring(key)) or tostring(u.sym or "?")
  end

  function U.icon(u)
    local A = package.loaded["src.data.assets"]
    local img = type(A) == "table" and type(A.icons) == "table" and A.icons[u.sym]
    return type(img) == "userdata" and img or nil
  end

  T.units = U
  return U
end

-- Auto Battle: automatically trigger Start Battle when prep phase is ready
-- (F8 panel tab).
--
-- How the game starts a battle (v1.0.4):
--   __slotCanStartBattleNow() checks CoreSelectFlow.hasPending and
--   __slotCanPrepareBattlefieldNow() (phase is "spin"/"prep", BattleStartGuard
--   canPrepare, no active slot spin/winSeq/nudge/drag, no shop/stone/pause/
--   settings/coreSelect/awakeningModal/countdownModalPending/coinPopups).
--   BattleStartGuard.canStart(battlefield) additionally checks
--   BattleStartGuard.awakeningWaits(battlefield).
--   __slotRunShortcutAction("battle") (the Return key shortcut) and
--   __slotRequestManualBattleStart() initiate the battle start by setting
--   waveTimer.state = "fading" and waveTimer.manualStart = true (fadeDur 0.6s),
--   after which love.update runs BattleStartGuard.claim and begins the battle.
--   While waveTimer is fading, __slotCanStartBattleNow() still returns true,
--   so we also guard against re-triggering while waveTimer is fading or
--   pendingBattle is active.
--
-- Leaderboard guard: once Auto Battle triggers a battle, T.taint("auto battle")
-- blocks leaderboard submissions for the rest of the session.

return function(T)
  local inside = T.panel.inside
  local SETTLE_FRAMES = 2 -- let love.update open any wave-end modal first
  local RETRY_COOLDOWN = 0.8

  local F = {
    cfg = T.config.load("auto_battle", { enabled = false }),
    hit = {},
    readyFrames = 0,
    cooldown = 0,
    startedCount = 0,
    status = { code = "off" },
  }

  F.cfg.enabled = F.cfg.enabled == true

  local function save()
    T.config.save("auto_battle", { enabled = F.cfg.enabled })
  end

  local function toggleEnabled()
    F.cfg.enabled = not F.cfg.enabled
    F.readyFrames = 0
    save()
  end

  --------------------------------------------------------------------------
  -- game state inspection (all pcall-guarded, failing soft)
  --------------------------------------------------------------------------
  local function safeCall(fn, ...)
    if type(fn) ~= "function" then return false, nil end
    return pcall(fn, ...)
  end

  -- Upcoming wave in prep ("spin"/"prep"), or active wave during battle.
  -- Before wave 1 starts battlefield.wave.id is 0; after wave N ends it is N.
  local function currentWave(bf)
    local w = type(bf) == "table" and type(bf.wave) == "table" and bf.wave
    if not w then return 1 end
    local id = tonumber(w.id) or 0
    if w.active or bf.mode == "battle" then return math.max(1, id) end
    return id + 1
  end

  local function hasPendingPromotion(bf, ui)
    if type(bf.classSelect) == "table" and bf.classSelect.active then return true end
    if type(ui._promotionSelect) == "table" and ui._promotionSelect.active then return true end
    local roster = rawget(bf, "rosterUnits")
    if type(roster) == "table" then
      for _, u in pairs(roster) do
        if type(u) == "table" and u.needsClassSelect then return true end
      end
    end
    return false
  end

  local function hasPendingCore(ui)
    if type(ui._coreSelect) == "table" and ui._coreSelect.active then return true end
    local csf = rawget(_G, "CoreSelectFlow")
    if type(csf) == "table" then
      local ok, pending = safeCall(csf.hasPending, ui)
      if ok and pending then return true end
    end
    local sia = rawget(_G, "scrollIntroAnim")
    if type(sia) == "table" and sia.countdownModalPending then return true end
    local ok, ready = safeCall(rawget(_G, "isCoreSelectionCountdownReady"))
    if ok and ready then return true end
    return false
  end

  local function hasPendingAwakeningOrDoors(bf)
    local am = bf.awakeningModal
    if type(am) == "table" and (am.active or am.doors) then
      return am.doors and "doors" or "awakening"
    end
    local endless = package.loaded["src.game.endless"]
    if type(endless) == "table" then
      local ok, offer = safeCall(endless.doorOffer)
      if ok and offer ~= nil then return "doors" end
    end
    local bsg = rawget(_G, "BattleStartGuard")
    if type(bsg) == "table" then
      local ok, waits = safeCall(bsg.awakeningWaits, bf)
      if ok and waits then return "awakening" end
    end
    return nil
  end

  local function isTargeting(ui)
    if ui._echoShellChoosing then return true end
    if ui._manualCoreTargetingKey ~= nil then return true end
    local sl = rawget(_G, "slot")
    if type(sl) == "table" and type(sl._hammerFate) == "table" and sl._hammerFate.active then return true end
    local ok2, r2 = safeCall(rawget(_G, "hasPendingCrookedFangChoice"))
    if ok2 and r2 then return true end
    local flow = package.loaded["src.ui.flow"]
    if type(flow) == "table" and type(flow.blast_assist) == "table" then
      local ok3, r3 = safeCall(flow.blast_assist.isAiming, ui)
      if ok3 and r3 then return true end
    end
    return false
  end

  local function isStartingNow(ui)
    local wt = rawget(_G, "waveTimer")
    if type(wt) == "table" and (wt.state == "fading" or wt.manualStart) then return true end
    local pb = rawget(_G, "pendingBattle")
    if type(pb) == "table" and (pb.active or pb.deferStart) then return true end
    local cd = tonumber(ui._readyClickCooldown)
    if cd and cd > 0 then return true end
    return false
  end

  local function hasStartFunctions()
    return type(rawget(_G, "__slotCanStartBattleNow")) == "function"
      and (type(rawget(_G, "__slotRunShortcutAction")) == "function"
        or type(rawget(_G, "__slotRequestManualBattleStart")) == "function")
  end

  -- Inspect the game and return a status table:
  --   { code, wave, inRun, arg }
  -- `code == "ready"` means all game conditions pass and the panel is closed.
  local function evaluate()
    local phase = rawget(_G, "phase")
    local bf = rawget(_G, "battlefield")
    local ui = rawget(_G, "ui")

    if not hasStartFunctions() then
      return { code = "unavailable", inRun = false }
    end

    local inRun = type(bf) == "table" and type(ui) == "table" and phase ~= nil and phase ~= "menu"
    local wave = inRun and currentWave(bf) or nil
    local function st(code, arg)
      return { code = code, arg = arg, wave = wave, inRun = inRun }
    end

    if not F.cfg.enabled then return st("off") end
    if not inRun then return st("no_run") end

    if bf.gameOver or bf.gameClear or (type(bf.victoryPending) == "table" and bf.victoryPending.active) then
      return st("ended")
    end
    if phase == "battle" or bf.mode == "battle" or (type(bf.wave) == "table" and bf.wave.active) then
      return st("battle", wave)
    end
    if isStartingNow(ui) then return st("starting", wave) end

    local tut = rawget(_G, "Tutorial")
    if type(tut) == "table" then
      local ok, underway = safeCall(tut.isUnderway)
      if ok and underway then return st("tutorial") end
    end

    if rawget(_G, "SlotSteamOverlayOpen") then return st("paused") end
    local okMenu, menuBlocked = safeCall(rawget(_G, "isMenuSettingsOverlayBlocking"))
    if okMenu and menuBlocked then return st("paused") end
    local ps = ui.pauseOverlayState
    if type(ps) == "table" and (ps.active or ps.settingsMode or ps.codexOpen) then return st("paused") end
    if type(ui._restartConfirm) == "table" and ui._restartConfirm.active then return st("paused") end

    if ui._shopMode then return st("shop") end
    if ui._stoneMode or ui._stoneActivated then return st("stone") end
    if bf.absorbMode then return st("absorb") end

    if hasPendingCore(ui) then return st("core") end
    if hasPendingPromotion(bf, ui) then return st("promotion") end
    if (type(bf.imprintModal) == "table" and bf.imprintModal.active) or bf._imprintModalResolve then
      return st("imprint")
    end
    local aw = hasPendingAwakeningOrDoors(bf)
    if aw then return st(aw) end
    if isTargeting(ui) then return st("targeting") end

    local sib = rawget(_G, "stageIntroBanner")
    if type(sib) == "table" and sib.active then return st("busy") end
    local mpt = rawget(_G, "menuPlayTransition")
    if type(mpt) == "table" and mpt.active then return st("busy") end

    if rawget(_G, "uiLocked") then return st("spinning") end

    -- Game's own canonical readiness guards
    local okStart, canStart = safeCall(rawget(_G, "__slotCanStartBattleNow"))
    if not okStart or not canStart then return st("busy") end
    local bsg = rawget(_G, "BattleStartGuard")
    if type(bsg) == "table" then
      local okGuard, guardReady = safeCall(bsg.canStart, bf)
      if okGuard and not guardReady then return st("busy") end
    end

    if T.panel and T.panel.open then return st("panel_open", wave) end
    return st("ready", wave)
  end

  local function triggerStart(wave)
    local ui = rawget(_G, "ui")
    local runShortcut = rawget(_G, "__slotRunShortcutAction")
    local reqStart = rawget(_G, "__slotRequestManualBattleStart")

    local triggered = false
    if type(runShortcut) == "function" then
      local ok, res = pcall(runShortcut, "battle")
      if ok and (res or (type(ui) == "table" and isStartingNow(ui)) or rawget(_G, "phase") == "battle") then
        triggered = true
      end
    end
    if not triggered and type(reqStart) == "function" then
      local ok = pcall(reqStart)
      if ok and ((type(ui) == "table" and isStartingNow(ui)) or rawget(_G, "phase") == "battle") then
        triggered = true
      end
    end
    if triggered then
      T.taint("auto battle")
      F.startedCount = F.startedCount + 1
      F.cooldown = RETRY_COOLDOWN
      F.readyFrames = 0
      T.log("auto_battle: started wave %d", wave or 0)
      return true
    end
    return false
  end

  --------------------------------------------------------------------------
  -- panel tab
  --------------------------------------------------------------------------
  local function statusText(st)
    local c = st.code
    if c == "off" then return T.tr("auto_battle.status.off"), T.panel.colors.dim end
    if c == "unavailable" then return T.tr("auto_battle.status.unavailable"), T.panel.colors.warn end
    if c == "no_run" then return T.tr("auto_battle.status.no_run"), T.panel.colors.dim end
    if c == "ended" then return T.tr("auto_battle.status.ended"), T.panel.colors.dim end
    if c == "battle" then return T.tr("auto_battle.status.battle", st.arg or 1), T.panel.colors.ok end
    if c == "starting" or c == "ready" then
      return T.tr("auto_battle.status.starting", st.arg or 1), T.panel.colors.gold
    end
    if c == "panel_open" then return T.tr("auto_battle.status.panel_open", st.arg or 1), T.panel.colors.gold end
    return T.tr("auto_battle.status." .. c), T.panel.colors.text
  end

  local tab = {
    id = "auto_battle",
    title = function() return T.tr("tab.auto_battle") end,
  }

  function tab.draw(x, y, w, h, s)
    local g = love.graphics
    local C = T.panel.colors
    local on = F.cfg.enabled
    F.hit = {}

    -- header: intro + ON/OFF toggle
    local btn = { x + w - 150 * s, y, 150 * s, 34 * s }
    F.hit.toggle = T.panel.button(btn, on and T.tr("on") or T.tr("off"), T.font(18 * s), on)
    g.setFont(T.font(17 * s)); g.setColor(0.8, 0.8, 0.85, 1)
    g.printf(T.tr("auto_battle.intro"), x, y + 8 * s, w - 168 * s, "left")

    -- live status box
    local boxY = y + 58 * s
    local boxH = math.floor(110 * s)
    g.setColor(1, 1, 1, 0.06)
    g.rectangle("fill", x, boxY, w, boxH, 8 * s)
    local st = F.status or evaluate()
    local stLine, stColor = statusText(st)
    g.setFont(T.font(15 * s)); g.setColor(C.dim)
    g.print(T.tr("auto_battle.status_label"), x + 16 * s, boxY + 12 * s)
    g.setFont(T.font(20 * s)); g.setColor(stColor)
    g.printf(stLine, x + 16 * s, boxY + 36 * s, w - 32 * s, "left")
    g.setFont(T.font(15 * s)); g.setColor(0.75, 0.75, 0.82, 1)
    if st.inRun then
      g.print(T.tr("auto_battle.run_info", st.wave or 1, F.startedCount), x + 16 * s, boxY + 76 * s)
    else
      g.print(T.tr("auto_battle.session_info", F.startedCount), x + 16 * s, boxY + 76 * s)
    end

    -- footer help & safety note
    local fy = boxY + boxH + 20 * s
    g.setFont(T.font(15 * s)); g.setColor(0.8, 0.8, 0.85, 1)
    g.print(T.tr("auto_battle.help"), x, fy)
    g.setColor(0.7, 0.7, 0.78, 1)
    g.printf(T.tr("auto_battle.note"), x, fy + 26 * s, w)
  end

  function tab.keypressed(key)
    if key == "e" or key == "space" or key == "return" then
      toggleEnabled()
    end
  end

  function tab.mousepressed(x, y, button)
    if button == 1 and inside(F.hit.toggle, x, y) then toggleEnabled() end
  end

  T.panel.addTab(tab)

  --------------------------------------------------------------------------
  -- per-frame update
  --------------------------------------------------------------------------
  function F.update(dt)
    if F.cooldown > 0 then F.cooldown = math.max(0, F.cooldown - dt) end
    local st = evaluate()
    F.status = st
    if st.code ~= "ready" or F.cooldown > 0 then
      F.readyFrames = 0
      return
    end
    F.readyFrames = F.readyFrames + 1
    if F.readyFrames >= SETTLE_FRAMES then
      triggerStart(st.wave)
    end
  end

  F.tab = tab
  F.evaluate = evaluate
  F.triggerStart = triggerStart
  return F
end

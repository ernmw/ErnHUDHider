--[[
ErnHUDHider for OpenMW.
Copyright (C) 2026 Erin Pentecost

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU Affero General Public License as
published by the Free Software Foundation, either version 3 of the
License, or (at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU Affero General Public License for more details.

You should have received a copy of the GNU Affero General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.
]]
local core              = require("openmw.core")
local pself             = require("openmw.self")
local uiInterface       = require("openmw.interfaces").UI
local types             = require('openmw.types')

local OFF_DELAY_SECONDS = 3

local currentlyVisible  = true
local offTimer          = OFF_DELAY_SECONDS
local combatTracker     = {}

local healthStat        = pself.type.stats.dynamic.health(pself)
local lastHealth        = healthStat.current
local magickaStat       = pself.type.stats.dynamic.magicka(pself)
local lastMagicka       = magickaStat.current
local fatigueStat       = pself.type.stats.dynamic.fatigue(pself)
local lastFatigue       = fatigueStat.current

local function desiredVisibility()
    if next(combatTracker) ~= nil then
        return true
    end
    if types.Actor.getStance(pself) ~= types.Actor.STANCE.Nothing then
        return true
    end
    if ((2 * healthStat.current) < healthStat.base) or (healthStat.current ~= lastHealth) then
        lastHealth = healthStat.current
        return true
    end
    if magickaStat.current ~= lastMagicka then
        lastMagicka = magickaStat.current
        return true
    end
    if ((2 * fatigueStat.current) < fatigueStat.base) and (fatigueStat.current ~= lastFatigue) then
        lastFatigue = fatigueStat.current
        return true
    end
end

local function show()
    if not currentlyVisible then
        uiInterface.setHudVisibility(true)
    end
    currentlyVisible = true
end
local function hide()
    if currentlyVisible then
        uiInterface.setHudVisibility(false)
    end
    currentlyVisible = false
end

local function onUpdate(dt)
    if core.isWorldPaused() then
        return
    end
    local desiredVisible = desiredVisibility()
    if currentlyVisible and desiredVisible then
        offTimer = OFF_DELAY_SECONDS
        show()
    elseif (not currentlyVisible) and (not desiredVisible) then
        hide()
    elseif currentlyVisible and (not desiredVisible) then
        offTimer = offTimer - dt
        if offTimer < 0 then
            pself:sendEvent("hideHUD", { progress = 1 })
            hide()
        else
            pself:sendEvent("hideHUD", { progress = (OFF_DELAY_SECONDS - offTimer) / OFF_DELAY_SECONDS })
            show()
        end
    elseif (not currentlyVisible) and desiredVisible then
        pself:sendEvent("showHUD", { progress = 1 })
        show()
    end
end

return {
    eventHandlers = {
        OMWMusicCombatTargetsChanged = function(incomingTargetData)
            if next(incomingTargetData.targets) == nil then
                combatTracker[incomingTargetData.actor.id] = nil
            else
                combatTracker[incomingTargetData.actor.id] = true
            end
        end,
    },
    engineHandlers = {
        onUpdate = onUpdate
    }
}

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
local core                    = require("openmw.core")
local pself                   = require("openmw.self")
local util                    = require("openmw.util")
local async                   = require("openmw.async")
local uiInterface             = require("openmw.interfaces").UI
local interfaces              = require("openmw.interfaces")
local types                   = require('openmw.types')
local storage                 = require('openmw.storage')

local MOD_NAME                = "ErnHUDHider"
local OFF_DELAY_SECONDS       = 4
local TRANSPARENCY_EVENT_NAME = "HUDTransparencyChange"

--- settings

local minFatigue              = { "0%", "25%", "50%", "75%" }
local settingsSection         = storage.playerSection('Settings' .. MOD_NAME)

local settingTemplate         = {
    key = 'Settings' .. MOD_NAME,
    page = MOD_NAME,
    l10n = MOD_NAME,
    name = MOD_NAME,
    permanentStorage = true,
    settings = {
        {
            key = "minimumFatigueToShow",
            name = "minimumFatigueToShow_name",
            description = "minimumFatigueToShow_description",
            argument = { items = minFatigue, l10n = MOD_NAME },
            default = minFatigue[1],
            renderer = "select",
        }
    }
}

interfaces.Settings.registerPage {
    key  = MOD_NAME,
    name = MOD_NAME,
    l10n = MOD_NAME,
}

interfaces.Settings.registerGroup(settingTemplate)

local fatigueThreshold

local function updateFatigueThreshold()
    fatigueThreshold = tonumber(settingsSection:get("minimumFatigueToShow"):sub(1, -2))
end

settingsSection:subscribe(async:callback(function(_, key)
    updateFatigueThreshold()
end))
updateFatigueThreshold()

--- actual mod

local offTimer      = uiInterface.isHudVisible() and OFF_DELAY_SECONDS or 0
local combatTracker = {}

local healthStat    = pself.type.stats.dynamic.health(pself)
local lastHealth    = healthStat.current
local magickaStat   = pself.type.stats.dynamic.magicka(pself)
local lastMagicka   = magickaStat.current
local fatigueStat   = pself.type.stats.dynamic.fatigue(pself)
local lastFatigue   = fatigueStat.current

local function easeInQuart(x)
    return x * x * x * x
end

local function desiredAlpha()
    return 1 - easeInQuart(1 - util.clamp(offTimer / OFF_DELAY_SECONDS, 0, 1))
end

local function dprint(msg)
    --print(msg)
end

local function desiredVisibility()
    if next(combatTracker) ~= nil then
        dprint("in combat")
        return true
    end
    if types.Actor.getStance(pself) ~= types.Actor.STANCE.Nothing then
        dprint("hands up")
        return true
    end
    if ((2 * healthStat.current) < healthStat.base) or (healthStat.current ~= lastHealth) then
        lastHealth = healthStat.current
        dprint("health change or low")
        return true
    end
    if magickaStat.current ~= lastMagicka then
        lastMagicka = magickaStat.current
        dprint("magicka change")
        return true
    end

    if (fatigueStat.current ~= lastFatigue) then
        local currentFatiguePct = math.ceil(100 * fatigueStat.current / fatigueStat.base)
        if (currentFatiguePct < fatigueThreshold) then
            lastFatigue = fatigueStat.current
            dprint("fatigue change and low")
            return true
        end
    end
    --[[if (uiInterface.getMode() == uiInterface.MODE.Interface) then
        dprint("ui up")
        return true
    end]]
    dprint("should hide")
    return false
end

local function show()
    if not uiInterface.isHudVisible() then
        dprint("showing")
        uiInterface.setHudVisibility(true)
    end
end
local function hide()
    if uiInterface.isHudVisible() then
        dprint("hiding")
        uiInterface.setHudVisibility(false)
    end
end

local function onUpdate(dt)
    local desiredVisible = desiredVisibility()
    local currentlyVisible = uiInterface.isHudVisible()
    if currentlyVisible and desiredVisible then
        offTimer = OFF_DELAY_SECONDS
        show()
    elseif (not currentlyVisible) and (not desiredVisible) then
        offTimer = 0
        hide()
    elseif currentlyVisible and (not desiredVisible) then
        offTimer = offTimer - dt
        if offTimer < 0 then
            hide()
            pself:sendEvent(TRANSPARENCY_EVENT_NAME, { alpha = 0 })
        else
            pself:sendEvent(TRANSPARENCY_EVENT_NAME, { alpha = desiredAlpha() })
            show()
        end
    elseif (not currentlyVisible) and desiredVisible then
        offTimer = OFF_DELAY_SECONDS
        pself:sendEvent(TRANSPARENCY_EVENT_NAME, { alpha = 1 })
        show()
    end
end

--- override the UI interface so I can intercept show/hide commands.
--- this way other mods can call setHudVisibility() on every frame and work normally
local uiOverride = {}
for k, v in pairs(uiInterface) do
    uiOverride[k] = v
end
uiOverride.setHudVisibility = function(showHud)
    if showHud then
        offTimer = OFF_DELAY_SECONDS
        show()
        pself:sendEvent(TRANSPARENCY_EVENT_NAME, { alpha = 1 })
    end
    -- ignore requests to turn off the HUD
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
    },
    interfaceName = "UI",
    interface = uiOverride,
}

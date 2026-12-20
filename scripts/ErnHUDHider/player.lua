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
local types                   = require("openmw.types")
local ui = require("openmw.ui")
local storage     = require("openmw.storage")
local camera     = require("openmw.camera")

local MOD_NAME                = "ErnHUDHider"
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
            default = minFatigue[3],
            renderer = "select",
        }, {
        key = "offDelay",
        name = "offDelay_name",
        description = "offDelay_description",
        default = 4.0,
        renderer = "number",
        argument = {
            integer = false,
            min = 0,
        }
    }, {
        key = "ignoreDialogueWindow",
        name = "ignoreDialogueWindow_name",
        description = "ignoreDialogueWindow_description",
        default = true,
        renderer = "checkbox",
    }, {
        key = "showTooltips",
        name = "showTooltips_name",
        description = "showTooltips_description",
        default = true,
        renderer = "checkbox",
    }, {
        key = "showSneak",
        name = "showSneak_name",
        description = "showSneak_description",
        default = false,
        renderer = "checkbox",
    }, {
        key = "ignoreVanillaHUD",
        name = "ignoreVanillaHUD_name",
        description = "ignoreVanillaHUD_description",
        default = false,
        renderer = "checkbox",
    }, {
        key = "showCrosshair",
        name = "showCrosshair_name",
        description = "showCrosshair_description",
        default = true,
        renderer = "checkbox",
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
local offDelay
local showSneak
local ignoreVanillaHUD
local showCrosshair
local ignoreDialogueWindow
local showTooltips

local function updateSettingsCache()
    fatigueThreshold = tonumber(settingsSection:get("minimumFatigueToShow"):sub(1, -2))
    offDelay = settingsSection:get("offDelay")
    showSneak = settingsSection:get("showSneak")
    ignoreVanillaHUD = settingsSection:get("ignoreVanillaHUD")
    showCrosshair = settingsSection:get("showCrosshair")
    ignoreDialogueWindow = settingsSection:get("ignoreDialogueWindow")
    showTooltips = settingsSection:get("showTooltips")
end

settingsSection:subscribe(async:callback(function(_, key)
    updateSettingsCache()
end))
updateSettingsCache()

--- actual mod

---@type boolean
local showing       = uiInterface.isHudVisible()

local offTimer      = uiInterface.isHudVisible() and offDelay or 0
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
    return 1 - easeInQuart(1 - util.clamp(offTimer / offDelay, 0, 1))
end

local function dprint(msg)
    --print(msg)
end

local function desiredVisibility()
    local uiMode = interfaces.UI.getMode()
    if ignoreDialogueWindow and uiMode == "Dialogue" then
        -- no-op
    elseif uiMode ~= nil then
        return true
    end
    if showSneak and pself.controls.sneak then
        return true
    end
    if next(combatTracker) ~= nil then
        dprint("in combat")
        return true
    end
    if types.Actor.getStance(pself) ~= types.Actor.STANCE.Nothing then
        dprint("hands up")
        return true
    end
    if ((2 * healthStat.current) < healthStat.base) or (math.floor(healthStat.current) ~= lastHealth) then
        lastHealth = math.floor(healthStat.current)
        dprint("health change or low")
        return true
    end
    if math.floor(magickaStat.current) ~= lastMagicka then
        lastMagicka = math.floor(magickaStat.current)
        dprint("magicka change")
        return true
    end

    if (math.floor(fatigueStat.current) ~= lastFatigue) then
        local currentFatiguePct = math.ceil(100 * fatigueStat.current / fatigueStat.base)
        if (currentFatiguePct < fatigueThreshold) then
            lastFatigue = math.floor(fatigueStat.current)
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
    interfaces.ErnHUDHiderOwnership.clearCache()
    showing = true
end
local function hide()
    if uiInterface.isHudVisible() then
        dprint("hiding")
        if not ignoreVanillaHUD then
            uiInterface.setHudVisibility(false)
        end
    end
    showing = false
end


local white = util.color.rgb(1, 1, 1)
local red = util.color.rgb(1, 0, 0)
local crosshair = ui.create {
    layer = 'HUD',
    type = ui.TYPE.Image,
    props = {
        resource = ui.texture { path = "textures/target.dds" },
        relativePosition = util.vector2(0.5, 0.5),
        anchor = util.vector2(0.5, 0.5),
        size = util.vector2(26, 26),
        color = white,
        visible = false,
    },
}

local function updateCrosshair(object)
    if (not showCrosshair) or (object == nil) or (object.type == types.Static) then
        object = nil
    end
    crosshair.layout.props.visible = showTooltips and (object ~= nil)
    if interfaces.ErnHUDHiderOwnership.isOwned(object) then
        crosshair.layout.props.color = red
    else
        crosshair.layout.props.color = white
    end
    crosshair:update()
end

local lastLookedAt = nil
local function updateTooltip(dt)
    if not interfaces.UTKTooltips then
        return
    end
    if not showTooltips then
        return
    end
    local showTT = true
    if ignoreVanillaHUD then
        showTT = false
    end
    if interfaces.UI.getMode() ~= nil then
        showTT = false
    end
    if showing then
        showTT = false
    end
    local target = nil
    if showTT then
        target = camera.getFocusRay().hitObject
    end

    if target == lastLookedAt then
        -- do nothing
    elseif target then
        interfaces.UTKTooltips.setTooltip {
            object = target,
            observer = pself,
        }
        updateCrosshair(target)
    else
        interfaces.UTKTooltips.setTooltip(nil)
        updateCrosshair(target)
    end
    lastLookedAt = target
end

local function onUpdate(dt)
    local desiredVisible = desiredVisibility()
    local currentlyVisible = showing
    if currentlyVisible and desiredVisible then
        offTimer = offDelay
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
        offTimer = offDelay
        pself:sendEvent(TRANSPARENCY_EVENT_NAME, { alpha = 1 })
        show()
    end

    updateTooltip()
end

--- override the UI interface so I can intercept show/hide commands.
--- this way other mods can call setHudVisibility() on every frame and work normally
local uiOverride = {}
for k, v in pairs(uiInterface) do
    uiOverride[k] = v
end
uiOverride.setHudVisibility = function(showHud)
    if showHud then
        offTimer = offDelay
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

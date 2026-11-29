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
local core = require("openmw.core")
local ui = require("openmw.ui")
local util = require("openmw.util")
local interfaces = require("openmw.interfaces")

local remaining = 0

local popupText = ui.create {
    template = interfaces.MWUI.templates.textParagraph,
    props = {
        textAlignV = ui.ALIGNMENT.Center,
        textAlignH = ui.ALIGNMENT.Center,
        --relativePosition = util.vector2(0.5, 0.5),
        text = "placeholder",
        size = util.vector2(400, 0),
    },
}

local notification = ui.create {
    layer = "Notification",
    template = interfaces.MWUI.templates.boxTransparent,
    props = {
        visible = false,
        relativePosition = util.vector2(0.5, 1),
        anchor = util.vector2(0.5, 1),
        position = util.vector2(0, -48),
    },
    content = ui.content {
        {
            type = ui.TYPE.Flex,
            props = { horizontal = false, autoSize = true },
            content = ui.content {
                { props = { size = util.vector2(10, 10) } },
                popupText,
                { props = { size = util.vector2(10, 10) } },
            },
        },
    },
}

local function setPopupText(message)
    popupText.layout.props.text = message
    popupText:update()
end

local function setVisible(visible)
    if notification.layout.props.visible == visible then
        return
    end
    notification.layout.props.visible = visible
    notification:update()
end

local function showNotification(message)
    if interfaces.UI.isHudVisible() then
        return
    end

    local timePerChar = core.getGMST('fMessageTimePerChar') or 0.1
    remaining = math.max(1, #message * timePerChar)

    setPopupText(message)
    setVisible(true)
end

local function journalText(questId, stage)
    local journalRecord = core.dialogue.journal.records[questId]
    for _, rec in pairs(journalRecord.infos) do
        if rec.questStage == stage then
            return rec.text
        end
    end
    return ""
end

return {
    eventHandlers = {
        ShowMessage = function(data)
            if data and data.message then
                showNotification(data.message)
            end
        end
    },
    engineHandlers = {
        onQuestUpdate = function(questId, stage)
            local text = journalText(questId, stage)
            if #text > 0 then
                local message = core.getGMST('sJournalEntry') or 'Journal Updated'
                showNotification(message)
            end
        end,

        onFrame = function(dt)
            if remaining <= 0 then
                return
            end

            remaining = remaining - dt
            if remaining <= 0 or interfaces.UI.isHudVisible() then
                remaining = 0
                setVisible(false)
            end
        end,
    },
}

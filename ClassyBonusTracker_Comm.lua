-- ClassyBonusTracker_Comm.lua
-- Handles communication and sharing for ClassyBonusTracker

local addonName, addon = ...
local AceGUI = LibStub("AceGUI-3.0")
local AceSerializer = LibStub("AceSerializer-3.0")

-- Communication constants
local COMM_PREFIX_SHARE = "CBT_SHARE"
local COMM_PREFIX_SYNC = "CBT_SYNC"

-- Show share window
function addon.core:ShowShareWindow()
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to share! Create or select a dataset first.")
        return
    end
    
    -- Check if there's data to share
    local hasData = false
    if activeDataset.isLegacy then
        hasData = activeDataset.data and #activeDataset.data > 0
    else
        -- Check if any class has players
        for className, classData in pairs(activeDataset.classes or {}) do
            if classData.players and next(classData.players) then
                hasData = true
                break
            end
        end
    end
    
    if not hasData then
        print("|cFFFF0000Error:|r No data to share! Add some players first or import CSV data.")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Share Data - " .. activeDatasetName)
    frame:SetWidth(400)
    frame:SetHeight(300)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    local datasetType = activeDataset.isLegacy and "(Legacy)" or "(Class-Based)"
    instructionLabel:SetText("Choose sharing method for dataset: " .. activeDatasetName .. " " .. datasetType)
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    -- Share to party button
    local partyButton = AceGUI:Create("Button")
    partyButton:SetText("Share to Party")
    partyButton:SetFullWidth(true)
    partyButton:SetCallback("OnClick", function()
        self:ShareDataToParty()
        frame:Release()
    end)
    frame:AddChild(partyButton)

    -- Share to raid button
    local raidButton = AceGUI:Create("Button")
    raidButton:SetText("Share to Raid")
    raidButton:SetFullWidth(true)
    raidButton:SetCallback("OnClick", function()
        self:ShareDataToRaid()
        frame:Release()
    end)
    frame:AddChild(raidButton)

    -- Share to guild button
    local guildButton = AceGUI:Create("Button")
    guildButton:SetText("Share to Guild")
    guildButton:SetFullWidth(true)
    guildButton:SetCallback("OnClick", function()
        self:ShareDataToGuild()
        frame:Release()
    end)
    frame:AddChild(guildButton)

    -- Share to specific player
    local playerEditBox = AceGUI:Create("EditBox")
    playerEditBox:SetLabel("Player name:")
    playerEditBox:SetFullWidth(true)
    frame:AddChild(playerEditBox)

    local whisperButton = AceGUI:Create("Button")
    whisperButton:SetText("Share to Player")
    whisperButton:SetFullWidth(true)
    whisperButton:SetCallback("OnClick", function()
        local playerName = playerEditBox:GetText()
        if playerName and playerName:trim() ~= "" then
            self:ShareDataToPlayer(playerName)
            frame:Release()
        else
            print("|cFFFF0000Error:|r Please enter a player name!")
        end
    end)
    frame:AddChild(whisperButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(cancelButton)
end

-- Share data to party
function addon.core:ShareDataToParty()
    local numParty = GetNumSubgroupMembers and GetNumSubgroupMembers() or GetNumPartyMembers()
    if numParty == 0 then
        print("|cFFFF0000Error:|r You are not in a party!")
        return
    end
    
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to share!")
        return
    end
    
    self:SendData("PARTY")
    print("|cFF00FF00Success:|r Dataset '" .. activeDatasetName .. "' shared to party!")
end

-- Share data to raid
function addon.core:ShareDataToRaid()
    local numRaid = GetNumGroupMembers and GetNumGroupMembers() or GetNumRaidMembers()
    local isInRaid = IsInRaid and IsInRaid() or (numRaid > 0)
    
    if not isInRaid then
        print("|cFFFF0000Error:|r You are not in a raid!")
        return
    end
    
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to share!")
        return
    end
    
    self:SendData("RAID")
    print("|cFF00FF00Success:|r Dataset '" .. activeDatasetName .. "' shared to raid!")
end

-- Share data to guild
function addon.core:ShareDataToGuild()
    if not IsInGuild() then
        print("|cFFFF0000Error:|r You are not in a guild!")
        return
    end
    
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to share!")
        return
    end
    
    self:SendData("GUILD")
    print("|cFF00FF00Success:|r Dataset '" .. activeDatasetName .. "' shared to guild!")
end

-- Share data to specific player
function addon.core:ShareDataToPlayer(playerName)
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to share!")
        return
    end
    
    self:SendData("WHISPER", playerName)
    print("|cFF00FF00Success:|r Dataset '" .. activeDatasetName .. "' shared to " .. playerName .. "!")
end

-- Send data via addon communication
function addon.core:SendData(channel, target)
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to send!")
        return
    end
    
    local data = {
        type = "SHARE",
        sender = UnitName("player"),
        timestamp = time(),
        datasetName = activeDatasetName,
        isLegacy = activeDataset.isLegacy or false
    }
    
    if activeDataset.isLegacy then
        data.data = activeDataset.data
        data.headers = activeDataset.headers
    else
        data.classes = activeDataset.classes
    end
    
    local serialized = AceSerializer:Serialize(data)
    self:SendCommMessage(COMM_PREFIX_SHARE, serialized, channel, target)
end

-- Handle received communication
function addon.core:OnCommReceived(prefix, message, distribution, sender)
    if prefix == COMM_PREFIX_SHARE then
        self:HandleSharedData(message, sender)
    end
end

-- Handle received sync communication
function addon.core:OnSyncReceived(prefix, message, distribution, sender)
    if prefix == COMM_PREFIX_SYNC then
        self:HandleSyncData(message, sender)
    end
end

-- Handle incoming shared data
function addon.core:HandleSharedData(message, sender)
    local success, data = AceSerializer:Deserialize(message)
    if not success then
        print("|cFFFF0000Error:|r Failed to deserialize shared data from " .. sender)
        return
    end
    
    if self.db.profile.autoAcceptShares then
        self:AcceptSharedData(data, sender)
    else
        self:ShowDataAcceptDialog(data, sender)
    end
end

-- Show dialog to accept or reject shared data
function addon.core:ShowDataAcceptDialog(data, sender)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Incoming Shared Data")
    frame:SetWidth(400)
    frame:SetHeight(200)
    frame:SetLayout("Flow")

    local messageLabel = AceGUI:Create("Label")
    local datasetName = data.datasetName or "Unknown Dataset"
    messageLabel:SetText(sender .. " wants to share dataset '" .. datasetName .. "' with you.\nRows: " .. (data.data and #data.data or 0))
    messageLabel:SetFullWidth(true)
    frame:AddChild(messageLabel)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetLayout("Flow")
    buttonGroup:SetFullWidth(true)

    local acceptButton = AceGUI:Create("Button")
    acceptButton:SetText("Accept")
    acceptButton:SetWidth(100)
    acceptButton:SetCallback("OnClick", function()
        self:AcceptSharedData(data, sender)
        frame:Release()
    end)
    buttonGroup:AddChild(acceptButton)

    local rejectButton = AceGUI:Create("Button")
    rejectButton:SetText("Reject")
    rejectButton:SetWidth(100)
    rejectButton:SetCallback("OnClick", function()
        print("|cFFFFFF00Info:|r Rejected shared data from " .. sender)
        frame:Release()
    end)
    buttonGroup:AddChild(rejectButton)

    frame:AddChild(buttonGroup)
end

-- Accept shared data
function addon.core:AcceptSharedData(data, sender)
    if data.data or data.classes then
        -- Create a new dataset from the shared data
        local datasetName = (data.datasetName or "Shared Data") .. " (from " .. sender .. ")"
        
        -- Make sure the name is unique
        local counter = 1
        local originalName = datasetName
        while self.db.profile.datasets[datasetName] do
            datasetName = originalName .. " " .. counter
            counter = counter + 1
        end
        
        local success, message
        if data.isLegacy then
            success, message = addon.core:CreateDataset(datasetName, data.data, data.headers, true)
        else
            success, message = addon.core:CreateDataset(datasetName, nil, nil, false)
            if success then
                -- Copy class data
                local dataset = self.db.profile.datasets[datasetName]
                dataset.classes = data.classes
                dataset.modified = time()
            end
        end
        
        if success then
            print("|cFF00FF00Success:|r " .. message .. " from " .. sender)
            
            -- Store in shared data section for history
            if not self.db.profile.sharedData then
                self.db.profile.sharedData = {}
            end
            
            local rowCount = 0
            if data.isLegacy then
                rowCount = data.data and #data.data or 0
            elseif data.classes then
                for _, classData in pairs(data.classes) do
                    if classData.players then
                        for _ in pairs(classData.players) do
                            rowCount = rowCount + 1
                        end
                    end
                end
            end
            table.insert(self.db.profile.sharedData, {
                sender = sender,
                timestamp = data.timestamp,
                datasetName = datasetName,
                originalDatasetName = data.datasetName,
                rows = rowCount
            })
            
            -- Refresh main window if open
            if self.mainWindow and self.mainWindow:IsShown() then
                self:RefreshMainWindow()
            end
        else
            print("|cFFFF0000Error:|r Failed to accept shared data: " .. message)
        end
    end
end

-- Start sync process
function addon.core:StartSync()
    if not self.db.profile.syncEnabled then
        print("|cFFFF0000Error:|r Sync is disabled in settings!")
        return
    end
    
    print("|cFFFFFF00Info:|r Starting sync...")
    
    -- Send sync request
    local syncData = {
        type = "SYNC_REQUEST",
        sender = UnitName("player"),
        timestamp = time(),
        version = self.db.global.version
    }
    
    local serialized = AceSerializer:Serialize(syncData)
    
    -- Try different channels - use compatibility functions
    local numRaid = GetNumGroupMembers and GetNumGroupMembers() or GetNumRaidMembers()
    local numParty = GetNumSubgroupMembers and GetNumSubgroupMembers() or GetNumPartyMembers()
    local isInRaid = IsInRaid and IsInRaid() or (numRaid > 0)
    
    if isInRaid then
        self:SendCommMessage(COMM_PREFIX_SYNC, serialized, "RAID")
    elseif numParty > 0 then
        self:SendCommMessage(COMM_PREFIX_SYNC, serialized, "PARTY")
    elseif IsInGuild() then
        self:SendCommMessage(COMM_PREFIX_SYNC, serialized, "GUILD")
    else
        print("|cFFFF0000Error:|r No group to sync with!")
        return
    end
    
    print("|cFF00FF00Success:|r Sync request sent!")
end

-- Handle sync data
function addon.core:HandleSyncData(message, sender)
    local success, data = AceSerializer:Deserialize(message)
    if not success then
        return
    end
    
    if data.type == "SYNC_REQUEST" then
        -- Respond to sync request
        self:RespondToSyncRequest(sender)
    elseif data.type == "SYNC_RESPONSE" then
        -- Handle sync response
        self:HandleSyncResponse(data, sender)
    end
end

-- Respond to sync request
function addon.core:RespondToSyncRequest(sender)
    if not self.db.profile.syncEnabled then
        return
    end
    
    local responseData = {
        type = "SYNC_RESPONSE",
        sender = UnitName("player"),
        timestamp = time(),
        data = self.db.profile.importedData,
        headers = self.db.profile.headers
    }
    
    local serialized = AceSerializer:Serialize(responseData)
    self:SendCommMessage(COMM_PREFIX_SYNC, serialized, "WHISPER", sender)
end

-- Handle sync response
function addon.core:HandleSyncResponse(data, sender)
    print("|cFFFFFF00Info:|r Received sync data from " .. sender)
    -- TODO: Implement sync merge logic
end

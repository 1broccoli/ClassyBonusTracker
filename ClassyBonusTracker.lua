-- ClassyBonusTracker.lua
-- Main addon file

local addonName, addon = ...

-- Libraries
local AceAddon = LibStub("AceAddon-3.0")
local AceEvent = LibStub("AceEvent-3.0")
local AceDB = LibStub("AceDB-3.0")
local AceConsole = LibStub("AceConsole-3.0")
local AceGUI = LibStub("AceGUI-3.0")
local AceComm = LibStub("AceComm-3.0")
local AceSerializer = LibStub("AceSerializer-3.0")

-- Create the addon
local ClassyBonusTracker = AceAddon:NewAddon("ClassyBonusTracker", "AceEvent-3.0", "AceConsole-3.0", "AceComm-3.0")
addon.core = ClassyBonusTracker

-- Default database structure
local defaults = {
    profile = {
        minimap = {
            hide = false,
            minimapPos = 220,
        },
        datasets = {}, -- Changed from importedData to datasets for multiple data support
        activeDataset = nil, -- Track which dataset is currently active
        sharedData = {},
        autoAcceptShares = false,
        syncEnabled = true,
    },
    global = {
        version = "2.1.0",
    },
}

-- Minimap button data
local minimapButton = {
    type = "data source",
    text = "Classy Bonus Tracker",
    icon = "Interface\\Icons\\INV_Misc_Note_01",
    OnClick = function(self, button)
        if button == "LeftButton" then
            ClassyBonusTracker:ToggleMainWindow()
        elseif button == "RightButton" then
            ClassyBonusTracker:ShowOptions()
        end
    end,
    OnTooltipShow = function(tooltip)
        tooltip:AddLine("Classy Bonus Tracker")
        tooltip:AddLine("|cFFFFFFFFLeft-click:|r Open main window", 0.2, 1, 0.2)
        tooltip:AddLine("|cFFFFFFFFRight-click:|r Open options", 0.2, 1, 0.2)
    end,
}

function ClassyBonusTracker:OnInitialize()
    -- Initialize database
    self.db = AceDB:New("ClassyBonusTrackerDB", defaults, true)
    
    -- Class order for consistent display
    self.classOrder = {"Druid", "Hunter", "Mage", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
    
    -- Migrate old data format if needed
    self:MigrateOldData()
    
    -- Register slash commands
    self:RegisterChatCommand("cbt", "SlashCommand")
    self:RegisterChatCommand("classybonus", "SlashCommand")
    
    -- Register communication
    self:RegisterComm("CBT_SHARE", "OnCommReceived")
    self:RegisterComm("CBT_SYNC", "OnSyncReceived")
    
    print("|cFF00FF00Classy Bonus Tracker|r loaded! Use /cbt to open.")
end

function ClassyBonusTracker:OnEnable()
    -- Create minimap button
    self:CreateMinimapButton()
    
    -- Register events
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
end

function ClassyBonusTracker:PLAYER_ENTERING_WORLD()
    -- Initialize UI components after entering world
    if addon.core and not addon.core.mainWindow then
        addon.core:CreateMainWindow()
        self.mainWindow = addon.core.mainWindow
    end
end

function ClassyBonusTracker:SlashCommand(input)
    local args = {strsplit(" ", input)}
    local command = args[1] and string.lower(args[1]) or ""
    
    if command == "import" then
        if addon.core then addon.core:ShowCSVImportWindow() end
    elseif command == "export" then
        if addon.core then addon.core:ShowExportWindow() end
    elseif command == "share" then
        if addon.core then addon.core:ShowShareWindow() end
    elseif command == "sync" then
        if addon.core then addon.core:StartSync() end
    elseif command == "options" then
        self:ShowOptions()
    else
        self:ToggleMainWindow()
    end
end

function ClassyBonusTracker:CreateMinimapButton()
    local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
    local LDBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)
    
    if LDB and LDBIcon then
        local dataObj = LDB:NewDataObject("ClassyBonusTracker", minimapButton)
        LDBIcon:Register("ClassyBonusTracker", dataObj, self.db.profile.minimap)
    else
        -- Fallback: create simple minimap button
        self:CreateSimpleMinimapButton()
    end
end

function ClassyBonusTracker:CreateSimpleMinimapButton()
    local button = CreateFrame("Button", "ClassyBonusTrackerMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetMovable(true)
    button:EnableMouse(true)
    button:RegisterForDrag("LeftButton")
    
    local texture = button:CreateTexture(nil, "BACKGROUND")
    texture:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    texture:SetAllPoints()
    
    button:SetScript("OnClick", function(self, button)
        if button == "LeftButton" then
            ClassyBonusTracker:ToggleMainWindow()
        elseif button == "RightButton" then
            ClassyBonusTracker:ShowOptions()
        end
    end)
    
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Classy Bonus Tracker")
        GameTooltip:AddLine("Left-click: Open main window", 0.2, 1, 0.2)
        GameTooltip:AddLine("Right-click: Open options", 0.2, 1, 0.2)
        GameTooltip:Show()
    end)
    
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    
    -- Position the button
    local angle = math.rad(self.db.profile.minimap.minimapPos or 220)
    local x = math.cos(angle) * 80
    local y = math.sin(angle) * 80
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
    
    self.minimapButton = button
end

function ClassyBonusTracker:ToggleMainWindow()
    if self.mainWindow and self.mainWindow:IsShown() then
        self.mainWindow:Hide()
    else
        if not self.mainWindow then
            if addon.core and addon.core.CreateMainWindow then
                addon.core:CreateMainWindow()
                self.mainWindow = addon.core.mainWindow
            elseif addon.core and addon.core.ShowMainWindow then
                addon.core:ShowMainWindow()
                self.mainWindow = addon.core.mainWindow
            else
                print("|cFFFF0000Error:|r UI module not properly loaded!")
                return
            end
        end
        if self.mainWindow then
            self.mainWindow:Show()
        end
    end
end

function ClassyBonusTracker:ShowOptions()
    -- Simple options for now
    print("Options window - TODO: Implement full options panel")
end

function ClassyBonusTracker:CreateMainWindow()
    -- Delegate to the UI module
    if addon.core and addon.core.CreateMainWindow and not addon.core.mainWindow then
        addon.core:CreateMainWindow()
        self.mainWindow = addon.core.mainWindow
    elseif addon.core and addon.core.mainWindow then
        -- Window already exists, just store reference
        self.mainWindow = addon.core.mainWindow
    else
        print("|cFFFF0000Error:|r UI module not properly loaded!")
    end
end

-- Migration function to handle old data format
function ClassyBonusTracker:MigrateOldData()
    -- Check if there's old importedData to migrate
    if self.db.profile.importedData and #self.db.profile.importedData > 0 then
        print("|cFFFFFF00Classy Bonus Tracker:|r Migrating old data format...")
        
        local migrationName = "Migrated Data " .. date("%m/%d/%Y")
        local headers = self.db.profile.headers
        
        local success, message = self:CreateDataset(migrationName, self.db.profile.importedData, headers, true)
        if success then
            print("|cFF00FF00Success:|r " .. message)
            
            -- Clear old data
            self.db.profile.importedData = nil
            self.db.profile.headers = nil
            
            print("|cFFFFFF00Info:|r Old data has been migrated to dataset '" .. migrationName .. "'")
        else
            print("|cFFFF0000Error:|r Failed to migrate old data: " .. message)
        end
    end
    
    -- Fix any corrupted datasets that might not have proper structure
    self:ValidateDatasetStructures()
end

function ClassyBonusTracker:ValidateDatasetStructures()
    for name, dataset in pairs(self.db.profile.datasets) do
        if not dataset.isLegacy and not dataset.classes then
            print("|cFFFFFF00Warning:|r Fixing corrupted dataset: " .. name)
            -- Initialize the class structure for corrupted non-legacy datasets
            dataset.classes = {
                Druid = { players = {} },
                Hunter = { players = {} },
                Mage = { players = {} },
                Priest = { players = {} },
                Rogue = { players = {} },
                Shaman = { players = {} },
                Warlock = { players = {} },
                Warrior = { players = {} }
            }
            dataset.modified = time()
        elseif dataset.isLegacy and not dataset.data then
            print("|cFFFFFF00Warning:|r Fixing corrupted legacy dataset: " .. name)
            -- Initialize empty data for corrupted legacy datasets
            dataset.data = {}
            dataset.headers = {}
            dataset.modified = time()
        end
    end
end

-- Dataset Management Functions
function ClassyBonusTracker:CreateDataset(name, data, headers, isLegacy)
    if not name or name:trim() == "" then
        return false, "Dataset name cannot be empty"
    end
    
    -- Check if dataset already exists
    if self.db.profile.datasets[name] then
        return false, "Dataset '" .. name .. "' already exists"
    end
    
    local datasetData
    if isLegacy or (data and #data > 0) then
        -- Legacy import or data provided - use old format
        datasetData = {
            data = data or {},
            headers = headers,
            created = time(),
            modified = time(),
            isLegacy = true
        }
    else
        -- New structured format with 8 classes
        datasetData = {
            classes = {
                Druid = { players = {} },
                Hunter = { players = {} },
                Mage = { players = {} },
                Priest = { players = {} },
                Rogue = { players = {} },
                Shaman = { players = {} },
                Warlock = { players = {} },
                Warrior = { players = {} }
            },
            created = time(),
            modified = time(),
            isLegacy = false
        }
    end
    
    self.db.profile.datasets[name] = datasetData
    
    -- Set as active if it's the first dataset
    if not self.db.profile.activeDataset then
        self.db.profile.activeDataset = name
    end
    
    return true, "Dataset '" .. name .. "' created successfully"
end

function ClassyBonusTracker:DeleteDataset(name)
    if not self.db.profile.datasets[name] then
        return false, "Dataset '" .. name .. "' does not exist"
    end
    
    self.db.profile.datasets[name] = nil
    
    -- If this was the active dataset, switch to another one or set to nil
    if self.db.profile.activeDataset == name then
        local nextDataset = next(self.db.profile.datasets)
        self.db.profile.activeDataset = nextDataset
    end
    
    return true, "Dataset '" .. name .. "' deleted successfully"
end

function ClassyBonusTracker:RenameDataset(oldName, newName)
    if not self.db.profile.datasets[oldName] then
        return false, "Dataset '" .. oldName .. "' does not exist"
    end
    
    if self.db.profile.datasets[newName] then
        return false, "Dataset '" .. newName .. "' already exists"
    end
    
    if not newName or newName:trim() == "" then
        return false, "New dataset name cannot be empty"
    end
    
    -- Copy the dataset to the new name
    self.db.profile.datasets[newName] = self.db.profile.datasets[oldName]
    self.db.profile.datasets[newName].modified = time()
    
    -- Remove the old dataset
    self.db.profile.datasets[oldName] = nil
    
    -- Update active dataset if this was the active one
    if self.db.profile.activeDataset == oldName then
        self.db.profile.activeDataset = newName
    end
    
    return true, "Dataset renamed from '" .. oldName .. "' to '" .. newName .. "'"
end

function ClassyBonusTracker:GetActiveDataset()
    local activeName = self.db.profile.activeDataset
    if activeName and self.db.profile.datasets[activeName] then
        return self.db.profile.datasets[activeName], activeName
    end
    return nil, nil
end

function ClassyBonusTracker:SetActiveDataset(name)
    if not self.db.profile.datasets[name] then
        return false, "Dataset '" .. name .. "' does not exist"
    end
    
    self.db.profile.activeDataset = name
    return true, "Switched to dataset '" .. name .. "'"
end

function ClassyBonusTracker:GetDatasetList()
    local list = {}
    for name, dataset in pairs(self.db.profile.datasets) do
        local rowCount = 0
        if dataset.isLegacy then
            rowCount = dataset.data and #dataset.data or 0
        else
            -- Count players across all classes
            for className, classData in pairs(dataset.classes or {}) do
                if classData.players then
                    for playerName, playerData in pairs(classData.players) do
                        rowCount = rowCount + 1
                    end
                end
            end
        end
        
        table.insert(list, {
            name = name,
            rowCount = rowCount,
            created = dataset.created,
            modified = dataset.modified,
            isLegacy = dataset.isLegacy
        })
    end
    
    -- Sort by creation time
    table.sort(list, function(a, b) return a.created < b.created end)
    return list
end

-- Class-based dataset management functions
function ClassyBonusTracker:AddPlayerToClass(datasetName, className, playerName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or dataset.isLegacy then
        return false, "Invalid dataset or legacy format"
    end
    
    if not dataset.classes[className] then
        return false, "Invalid class name"
    end
    
    if dataset.classes[className].players[playerName] then
        return false, "Player already exists in this class"
    end
    
    dataset.classes[className].players[playerName] = {
        items = {
            { name = "", bonus = 0 },
            { name = "", bonus = 0 },
            { name = "", bonus = 0 }
        }
    }
    
    dataset.modified = time()
    return true, "Player added successfully"
end

function ClassyBonusTracker:RemovePlayerFromClass(datasetName, className, playerName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or dataset.isLegacy then
        return false, "Invalid dataset or legacy format"
    end
    
    if not dataset.classes[className] or not dataset.classes[className].players[playerName] then
        return false, "Player not found"
    end
    
    dataset.classes[className].players[playerName] = nil
    dataset.modified = time()
    return true, "Player removed successfully"
end

function ClassyBonusTracker:UpdatePlayerItem(datasetName, className, playerName, itemSlot, itemName, itemBonus)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or dataset.isLegacy then
        return false, "Invalid dataset or legacy format"
    end
    
    local player = dataset.classes[className] and dataset.classes[className].players[playerName]
    if not player then
        return false, "Player not found"
    end
    
    if itemSlot < 1 or itemSlot > 3 then
        return false, "Item slot must be 1, 2, or 3"
    end
    
    player.items[itemSlot] = {
        name = itemName or "",
        bonus = tonumber(itemBonus) or 0
    }
    
    dataset.modified = time()
    return true, "Item updated successfully"
end

function ClassyBonusTracker:GetClassData(datasetName, className)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or dataset.isLegacy then
        return nil
    end
    
    return dataset.classes[className]
end

function ClassyBonusTracker:AnnounceClassData(channel, announcementType, className, specificDatasetName)
    local activeDataset, activeDatasetName
    
    if specificDatasetName then
        activeDataset = self.db.profile.datasets[specificDatasetName]
        activeDatasetName = specificDatasetName
        if not activeDataset then
            self:Print("Dataset '" .. specificDatasetName .. "' not found!")
            return
        end
    else
        activeDataset = self.db.profile.datasets[self.db.profile.activeDataset]
        activeDatasetName = self.db.profile.activeDataset
        if not activeDataset then
            self:Print("No active dataset to announce.")
            return
        end
    end

    -- Check if it's a class-based dataset
    if not activeDataset.classes then
        self:Print("Selected dataset is not class-based.")
        return
    end
    
    if announcementType == "ALL" then
        -- Announce all classes that have players - collect ALL messages first
        local classOrder = self.classOrder or {"Druid", "Hunter", "Mage", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
        local totalAnnounced = 0
        local allMessages = {}
        
        -- First pass: collect all messages
        for _, className in ipairs(classOrder) do
            local classData = activeDataset.classes[className]
            if classData and classData.players and next(classData.players) then
                -- Collect all players for this class first
                local playersWithItems = {}
                for playerName, playerData in pairs(classData.players) do
                    local playerLine = playerName
                    local hasItems = false
                    for slot = 1, 3 do
                        local item = playerData.items and playerData.items[slot]
                        if item and item.name and item.name ~= "" and item.name ~= "0" then
                            playerLine = playerLine .. " -> " .. item.name
                            if item.bonus and item.bonus ~= "" and item.bonus ~= "0" then
                                playerLine = playerLine .. " (" .. item.bonus .. ")"
                            end
                            hasItems = true
                        end
                    end
                    if hasItems then
                        table.insert(playersWithItems, playerLine)
                    end
                end
                
                -- Add class header and players to message queue
                if #playersWithItems > 0 then
                    table.insert(allMessages, className .. ":")
                    for _, playerLine in ipairs(playersWithItems) do
                        table.insert(allMessages, playerLine)
                    end
                    totalAnnounced = totalAnnounced + 1
                end
            end
        end
        
        -- Second pass: send all messages in correct order with slight delay
        local messageIndex = 0
        for _, message in ipairs(allMessages) do
            messageIndex = messageIndex + 1
            -- Use a timer to ensure messages are sent in order
            C_Timer.After(messageIndex * 0.1, function()
                SendChatMessage(message, channel)
            end)
        end
        
        if totalAnnounced > 0 then
            self:Print("Announced " .. totalAnnounced .. " classes from dataset '" .. activeDatasetName .. "' to " .. channel)
        else
            self:Print("No data to announce.")
        end
    else
        -- Announce specific class
        local classData = activeDataset.classes[className]
        if classData and classData.players and next(classData.players) then
            -- Send class header
            SendChatMessage(className .. ":", channel)
            
            -- Collect all players for this class first
            local playersWithItems = {}
            for playerName, playerData in pairs(classData.players) do
                local playerLine = playerName
                local hasItems = false
                for slot = 1, 3 do
                    local item = playerData.items and playerData.items[slot]
                    if item and item.name and item.name ~= "" and item.name ~= "0" then
                        playerLine = playerLine .. " -> " .. item.name
                        if item.bonus and item.bonus ~= "" and item.bonus ~= "0" then
                            playerLine = playerLine .. " (" .. item.bonus .. ")"
                        end
                        hasItems = true
                    end
                end
                if hasItems then
                    table.insert(playersWithItems, playerLine)
                end
            end
            
            -- Send all players for this class
            for _, playerLine in ipairs(playersWithItems) do
                SendChatMessage(playerLine, channel)
            end
            
            if #playersWithItems > 0 then
                self:Print("Announced " .. className .. " (" .. #playersWithItems .. " players) from dataset '" .. activeDatasetName .. "' to " .. channel)
            else
                self:Print("No items found for " .. className)
            end
        else
            self:Print("No data found for class: " .. className)
            return
        end
    end
end

-- Export to global namespace for other files
_G[addonName] = addon

-- ClassyBonusTracker_UI.lua
-- Main UI for ClassyBonusTracker

local addonName, addon = ...
local AceGUI = LibStub("AceGUI-3.0")

-- Create main window
function addon.core:CreateMainWindow()
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Classy Bonus Tracker")
    -- More responsive sizing based on screen resolution
    local screenWidth = GetScreenWidth() or 1024
    local screenHeight = GetScreenHeight() or 768
    local width = math.min(1200, screenWidth * 0.85)
    local height = math.min(800, screenHeight * 0.85)
    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetLayout("Fill")
    frame:SetCallback("OnClose", function(widget)
        widget:Hide()
    end)
    
    self.mainWindow = frame
    frame:Hide() -- Hide initially
    
    self:BuildMainWindowContent()
end

function addon.core:BuildMainWindowContent()
    if not self.mainWindow then return end
    
    -- Clear existing content
    self.mainWindow:ReleaseChildren()
    
    -- Create tab group
    local tabGroup = AceGUI:Create("TabGroup")
    tabGroup:SetLayout("Fill")
    
    -- Build dynamic tabs based on available datasets
    local tabs = {}
    local datasetList = addon.core:GetDatasetList()
    
    -- Add dataset tabs
    for _, dataset in ipairs(datasetList) do
        table.insert(tabs, {
            text = dataset.name,
            value = "dataset_" .. dataset.name
        })
    end
    
    -- Add management tabs
    table.insert(tabs, {text = "Manage Datasets", value = "manage"})
    table.insert(tabs, {text = "Settings", value = "settings"})
    
    tabGroup:SetTabs(tabs)
    
    tabGroup:SetCallback("OnGroupSelected", function(container, event, group)
        self:SelectTab(container, group)
    end)
    
    -- Store reference to tab group for easy access
    self.tabGroup = tabGroup
    
    self.mainWindow:AddChild(tabGroup)
    
    -- Select default tab
    if #datasetList > 0 then
        local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
        if activeDatasetName then
            tabGroup:SelectTab("dataset_" .. activeDatasetName)
        else
            tabGroup:SelectTab("dataset_" .. datasetList[1].name)
        end
    else
        tabGroup:SelectTab("manage")
    end
end

function addon.core:RefreshMainWindow()
    self:BuildMainWindowContent()
end

function addon.core:RefreshCurrentTab()
    if self.tabGroup then
        local selectedTab = self.tabGroup.selected
        if selectedTab then
            self:SelectTab(self.tabGroup, selectedTab)
        end
    end
end

function addon.core:SelectTab(container, group)
    container:ReleaseChildren()
    
    if group:match("^dataset_") then
        local datasetName = group:sub(9) -- Remove "dataset_" prefix
        self:BuildDatasetTab(container, datasetName)
    elseif group == "manage" then
        self:BuildManageTab(container)
    elseif group == "settings" then
        self:BuildSettingsTab(container)
    end
end

function addon.core:BuildDatasetTab(container, datasetName)
    local scrollFrame = AceGUI:Create("ScrollFrame")
    scrollFrame:SetLayout("Fill")
    scrollFrame:SetFullWidth(true)
    scrollFrame:SetFullHeight(true)
    container:AddChild(scrollFrame)
    
    -- Get the specific dataset
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset then
        local label = AceGUI:Create("Label")
        label:SetText("Dataset '" .. datasetName .. "' does not exist.")
        label:SetFullWidth(true)
        scrollFrame:AddChild(label)
        return
    end
    
    if dataset.isLegacy then
        self:BuildLegacyDatasetView(scrollFrame, dataset, datasetName)
    else
        self:BuildClassBasedDatasetView(scrollFrame, dataset, datasetName)
    end
end

function addon.core:BuildLegacyDatasetView(scrollFrame, dataset, datasetName)
    if not dataset.data or #dataset.data == 0 then
        local label = AceGUI:Create("Label")
        label:SetText("Dataset '" .. datasetName .. "' is empty.")
        label:SetFullWidth(true)
        scrollFrame:AddChild(label)
        return
    end
    
    local data = dataset.data
    local headers = dataset.headers
    
    -- Limit rows to prevent UI lag (max 50 rows at a time)
    local MAX_ROWS = 50
    local totalRows = #data
    
    -- Create a main container for all content
    local mainGroup = AceGUI:Create("SimpleGroup")
    mainGroup:SetLayout("List")
    mainGroup:SetFullWidth(true)
    scrollFrame:AddChild(mainGroup)
    
    -- Add data info and controls
    local infoGroup = AceGUI:Create("SimpleGroup")
    infoGroup:SetLayout("Flow")
    infoGroup:SetFullWidth(true)
    
    local infoLabel = AceGUI:Create("Label")
    local displayText = "|cFFFFD700Dataset:|r " .. datasetName .. " (Legacy) | |cFFFFD700Rows:|r " .. totalRows .. " | |cFFFFD700Columns:|r " .. (#data > 0 and #data[1] or 0)
    if totalRows > MAX_ROWS then
        displayText = displayText .. " | |cFFFFAA00Showing first " .. MAX_ROWS .. " rows|r"
    end
    infoLabel:SetText(displayText)
    infoLabel:SetWidth(500)
    infoGroup:AddChild(infoLabel)
    
    local refreshButton = AceGUI:Create("Button")
    refreshButton:SetText("Refresh")
    refreshButton:SetWidth(90)
    refreshButton:SetCallback("OnClick", function()
        self:RefreshCurrentTab()
    end)
    infoGroup:AddChild(refreshButton)
    
    local setActiveButton = AceGUI:Create("Button")
    setActiveButton:SetText("Set Active")
    setActiveButton:SetWidth(100)
    setActiveButton:SetCallback("OnClick", function()
        addon.core:SetActiveDataset(datasetName)
        print("|cFF00FF00Success:|r Set '" .. datasetName .. "' as active dataset")
    end)
    infoGroup:AddChild(setActiveButton)
    
    local announceButton = AceGUI:Create("Button")
    announceButton:SetText("Announce")
    announceButton:SetWidth(100)
    announceButton:SetCallback("OnClick", function()
        addon.core:ShowAnnounceOptions(datasetName)
    end)
    infoGroup:AddChild(announceButton)

    mainGroup:AddChild(infoGroup)
    
    -- Display data in a proper table format (limited rows)
    local numColumns = headers and #headers or (#data > 0 and #data[1] or 0)
    local columnWidth = math.floor(900 / math.max(numColumns, 1))
    
    -- Headers
    if headers then
        local headerGroup = AceGUI:Create("SimpleGroup")
        headerGroup:SetLayout("Flow")
        headerGroup:SetFullWidth(true)
        
        local rowNumLabel = AceGUI:Create("Label")
        rowNumLabel:SetText("|cFFFF6347#|r")
        rowNumLabel:SetWidth(30)
        headerGroup:AddChild(rowNumLabel)
        
        for i, header in ipairs(headers) do
            local headerLabel = AceGUI:Create("Label")
            headerLabel:SetText("|cFFFFD700" .. tostring(header) .. "|r")
            headerLabel:SetWidth(columnWidth)
            headerGroup:AddChild(headerLabel)
        end
        
        mainGroup:AddChild(headerGroup)
    end
    
    -- Data rows (skip first row if it's headers, limit to MAX_ROWS)
    local startRow = headers and 2 or 1
    local endRow = math.min(startRow + MAX_ROWS - 1, #data)
    
    for i = startRow, endRow do
        local row = data[i]
        local rowGroup = AceGUI:Create("SimpleGroup")
        rowGroup:SetLayout("Flow")
        rowGroup:SetFullWidth(true)
        
        -- Row number
        local rowNumLabel = AceGUI:Create("Label")
        rowNumLabel:SetText("|cFFADD8E6" .. i .. "|r")
        rowNumLabel:SetWidth(30)
        rowGroup:AddChild(rowNumLabel)
        
        for j, field in ipairs(row) do
            local fieldLabel = AceGUI:Create("Label")
            local fieldText = tostring(field)
            -- Truncate long text to fit in column
            if #fieldText > 15 then
                fieldText = fieldText:sub(1, 12) .. "..."
            end
            fieldLabel:SetText(fieldText)
            fieldLabel:SetWidth(columnWidth)
            rowGroup:AddChild(fieldLabel)
        end
        
        mainGroup:AddChild(rowGroup)
    end
    
    -- Add summary at bottom
    local rowsDisplayed = endRow - startRow + 1
    local totalDataRows = totalRows - (headers and 1 or 0)
    local summaryText = "\n|cFFADD8E6Rows displayed: " .. rowsDisplayed .. " of " .. totalDataRows .. " total"
    if totalRows > MAX_ROWS then
        summaryText = summaryText .. " (Limited to " .. MAX_ROWS .. " for performance)"
    end
    summaryText = summaryText .. "|r"
    
    local summaryLabel = AceGUI:Create("Label")
    summaryLabel:SetText(summaryText)
    summaryLabel:SetFullWidth(true)
    mainGroup:AddChild(summaryLabel)
end

function addon.core:BuildClassBasedDatasetView(scrollFrame, dataset, datasetName)
    -- Ensure dataset has the class structure
    if not dataset.classes then
        local label = AceGUI:Create("Label")
        label:SetText("Dataset '" .. datasetName .. "' has corrupted class data. Please recreate the dataset.")
        label:SetFullWidth(true)
        scrollFrame:AddChild(label)
        return
    end
    
    -- Create a main container for all content
    local mainGroup = AceGUI:Create("SimpleGroup")
    mainGroup:SetLayout("List")
    mainGroup:SetFullWidth(true)
    scrollFrame:AddChild(mainGroup)
    
    -- Add dataset info and controls
    local infoGroup = AceGUI:Create("SimpleGroup")
    infoGroup:SetLayout("Flow")
    infoGroup:SetFullWidth(true)
    
    -- Count total players
    local totalPlayers = 0
    for className, classData in pairs(dataset.classes or {}) do
        if classData and classData.players then
            for playerName, playerData in pairs(classData.players) do
                totalPlayers = totalPlayers + 1
            end
        end
    end
    
    local infoLabel = AceGUI:Create("Label")
    local displayText = "|cFFFFD700Dataset:|r " .. datasetName .. " (Class-Based) | |cFFFFD700Total Players:|r " .. totalPlayers
    infoLabel:SetText(displayText)
    infoLabel:SetWidth(400)
    infoGroup:AddChild(infoLabel)
    
    local refreshButton = AceGUI:Create("Button")
    refreshButton:SetText("Refresh")
    refreshButton:SetWidth(90)
    refreshButton:SetCallback("OnClick", function()
        self:RefreshCurrentTab()
    end)
    infoGroup:AddChild(refreshButton)
    
    local setActiveButton = AceGUI:Create("Button")
    setActiveButton:SetText("Set Active")
    setActiveButton:SetWidth(100)
    setActiveButton:SetCallback("OnClick", function()
        addon.core:SetActiveDataset(datasetName)
        print("|cFF00FF00Success:|r Set '" .. datasetName .. "' as active dataset")
    end)
    infoGroup:AddChild(setActiveButton)
    
    local addPlayerButton = AceGUI:Create("Button")
    addPlayerButton:SetText("Add Player")
    addPlayerButton:SetWidth(110)
    addPlayerButton:SetCallback("OnClick", function()
        addon.core:ShowAddPlayerDialog(datasetName)
    end)
    infoGroup:AddChild(addPlayerButton)
    
    local announceButton = AceGUI:Create("Button")
    announceButton:SetText("Announce")
    announceButton:SetWidth(100)
    announceButton:SetCallback("OnClick", function()
        addon.core:ShowAnnounceOptions(datasetName)
    end)
    infoGroup:AddChild(announceButton)

    mainGroup:AddChild(infoGroup)
    
    -- Class tabs or sections
    local classOrder = {"Druid", "Hunter", "Mage", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
    
    for _, className in ipairs(classOrder) do
        local classData = dataset.classes and dataset.classes[className]
        if classData and classData.players then
            local classGroup = AceGUI:Create("SimpleGroup")
            classGroup:SetLayout("List")
            classGroup:SetFullWidth(true)
            
            -- Class header (simplified - no individual add buttons)
            local classHeaderGroup = AceGUI:Create("SimpleGroup")
            classHeaderGroup:SetLayout("Flow")
            classHeaderGroup:SetFullWidth(true)
            
            -- Get class color
            local classColors = {
                Druid = "|cFFFF7D0A",
                Hunter = "|cFFABD473",
                Mage = "|cFF69CCF0",
                Priest = "|cFFFFFFFF",
                Rogue = "|cFFFFF569",
                Shaman = "|cFF0070DE",
                Warlock = "|cFF9482C9",
                Warrior = "|cFFC79C6E"
            }
            
            local classLabel = AceGUI:Create("Label")
            local playerCount = 0
            for _ in pairs(classData.players) do playerCount = playerCount + 1 end
            classLabel:SetText((classColors[className] or "|cFFFFFFFF") .. className .. "|r (" .. playerCount .. " players)")
            classLabel:SetWidth(300)
            classHeaderGroup:AddChild(classLabel)
            
            classGroup:AddChild(classHeaderGroup)
            
            -- Players in this class
            for playerName, playerData in pairs(classData.players) do
                local playerGroup = AceGUI:Create("SimpleGroup")
                playerGroup:SetLayout("Flow")
                playerGroup:SetFullWidth(true)
                
                -- Player name
                local playerLabel = AceGUI:Create("Label")
                playerLabel:SetText("  " .. playerName)
                playerLabel:SetWidth(150)
                playerGroup:AddChild(playerLabel)
                
                -- Items (3 slots)
                for i = 1, 3 do
                    local item = playerData.items[i]
                    local itemText = ""
                    if item and item.name and item.name ~= "" then
                        itemText = item.name .. " (+" .. (item.bonus or 0) .. ")"
                    else
                        itemText = "Empty"
                    end
                    
                    local itemLabel = AceGUI:Create("Label")
                    if #itemText > 20 then
                        itemText = itemText:sub(1, 17) .. "..."
                    end
                    itemLabel:SetText(itemText)
                    itemLabel:SetWidth(150)
                    playerGroup:AddChild(itemLabel)
                end
                
                -- Edit and Delete buttons
                local editButton = AceGUI:Create("Button")
                editButton:SetText("Edit")
                editButton:SetWidth(60)
                editButton:SetCallback("OnClick", function()
                    self:ShowEditPlayerDialog(datasetName, className, playerName)
                end)
                playerGroup:AddChild(editButton)
                
                local deleteButton = AceGUI:Create("Button")
                deleteButton:SetText("Delete")
                deleteButton:SetWidth(80)
                deleteButton:SetCallback("OnClick", function()
                    self:ShowDeletePlayerDialog(datasetName, className, playerName)
                end)
                playerGroup:AddChild(deleteButton)
                
                classGroup:AddChild(playerGroup)
            end
            
            mainGroup:AddChild(classGroup)
            
            -- Add spacing between classes
            local spacer = AceGUI:Create("Label")
            spacer:SetText("")
            spacer:SetFullWidth(true)
            mainGroup:AddChild(spacer)
        end
    end
end

function addon.core:BuildManageTab(container)
    local scrollFrame = AceGUI:Create("ScrollFrame")
    scrollFrame:SetLayout("Fill")
    scrollFrame:SetFullWidth(true)
    scrollFrame:SetFullHeight(true)
    container:AddChild(scrollFrame)
    
    local mainGroup = AceGUI:Create("SimpleGroup")
    mainGroup:SetLayout("List")
    mainGroup:SetFullWidth(true)
    scrollFrame:AddChild(mainGroup)
    
    -- Title
    local titleLabel = AceGUI:Create("Heading")
    titleLabel:SetText("Dataset Management")
    titleLabel:SetFullWidth(true)
    mainGroup:AddChild(titleLabel)
    
    -- Dataset creation section
    local createSection = AceGUI:Create("InlineGroup")
    createSection:SetTitle("Create New Dataset")
    createSection:SetFullWidth(true)
    createSection:SetLayout("Flow")
    
    local importButton = AceGUI:Create("Button")
    importButton:SetText("Import CSV Dataset")
    importButton:SetWidth(150)
    importButton:SetCallback("OnClick", function()
        self:ShowCSVImportWindow()
    end)
    createSection:AddChild(importButton)
    
    local createEmptyButton = AceGUI:Create("Button")
    createEmptyButton:SetText("Create Empty Dataset")
    createEmptyButton:SetWidth(180)
    createEmptyButton:SetCallback("OnClick", function()
        self:ShowCreateEmptyDatasetWindow()
    end)
    createSection:AddChild(createEmptyButton)
    
    mainGroup:AddChild(createSection)
    
    -- Existing datasets section
    local datasetsSection = AceGUI:Create("InlineGroup")
    datasetsSection:SetTitle("Existing Datasets")
    datasetsSection:SetFullWidth(true)
    datasetsSection:SetLayout("List")
    
    local datasetList = addon.core:GetDatasetList()
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    
    if #datasetList == 0 then
        local noDataLabel = AceGUI:Create("Label")
        noDataLabel:SetText("No datasets found. Create one using the buttons above.")
        noDataLabel:SetFullWidth(true)
        datasetsSection:AddChild(noDataLabel)
    else
        for _, dataset in ipairs(datasetList) do
            local datasetGroup = AceGUI:Create("SimpleGroup")
            datasetGroup:SetLayout("Flow")
            datasetGroup:SetFullWidth(true)
            
            local isActive = (dataset.name == activeDatasetName)
            local statusColor = isActive and "|cFF00FF00" or "|cFFADD8E6"
            local statusText = isActive and " (ACTIVE)" or ""
            
            local datasetLabel = AceGUI:Create("Label")
            datasetLabel:SetText(statusColor .. dataset.name .. statusText .. "|r - Rows: " .. dataset.rowCount .. " - Created: " .. date("%m/%d %H:%M", dataset.created))
            datasetLabel:SetWidth(350)
            datasetGroup:AddChild(datasetLabel)
            
            -- Edit toggle button
            local editButton = AceGUI:Create("Button")
            editButton:SetText("Edit")
            editButton:SetWidth(60)
            editButton:SetCallback("OnClick", function()
                self:ShowEditDatasetWindow(dataset.name)
            end)
            datasetGroup:AddChild(editButton)
            
            if not isActive then
                local activateButton = AceGUI:Create("Button")
                activateButton:SetText("Set Active")
                activateButton:SetWidth(90)
                activateButton:SetCallback("OnClick", function()
                    addon.core:SetActiveDataset(dataset.name)
                    self:RefreshMainWindow()
                end)
                datasetGroup:AddChild(activateButton)
            end
            
            local deleteButton = AceGUI:Create("Button")
            deleteButton:SetText("Delete")
            deleteButton:SetWidth(90)
            deleteButton:SetCallback("OnClick", function()
                self:ShowDeleteDatasetConfirmation(dataset.name)
            end)
            datasetGroup:AddChild(deleteButton)
            
            local exportButton = AceGUI:Create("Button")
            exportButton:SetText("Export")
            exportButton:SetWidth(70)
            exportButton:SetCallback("OnClick", function()
                self:ExportSpecificDataset(dataset.name)
            end)
            datasetGroup:AddChild(exportButton)
            
            datasetsSection:AddChild(datasetGroup)
        end
    end
    
    mainGroup:AddChild(datasetsSection)
end

function addon.core:BuildEditTab(container)
    local scrollFrame = AceGUI:Create("ScrollFrame")
    scrollFrame:SetLayout("Fill")
    scrollFrame:SetFullWidth(true)
    scrollFrame:SetFullHeight(true)
    container:AddChild(scrollFrame)
    
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset or not activeDataset.data or #activeDataset.data == 0 then
        local label = AceGUI:Create("Label")
        label:SetText("No active dataset to edit. Use the Manage Datasets tab to create or select a dataset first.")
        label:SetFullWidth(true)
        scrollFrame:AddChild(label)
        return
    end
    
    -- Create a main container for all content
    local mainGroup = AceGUI:Create("SimpleGroup")
    mainGroup:SetLayout("List")
    mainGroup:SetFullWidth(true)
    scrollFrame:AddChild(mainGroup)
    
    -- Add dataset info
    local infoLabel = AceGUI:Create("Label")
    infoLabel:SetText("|cFFFFD700Editing Dataset:|r " .. activeDatasetName)
    infoLabel:SetFullWidth(true)
    mainGroup:AddChild(infoLabel)
    
    -- Add controls for editing
    local controlGroup = AceGUI:Create("SimpleGroup")
    controlGroup:SetLayout("Flow")
    controlGroup:SetFullWidth(true)
    
    local addRowButton = AceGUI:Create("Button")
    addRowButton:SetText("Add Row")
    addRowButton:SetWidth(100)
    addRowButton:SetCallback("OnClick", function()
        self:AddNewRow()
    end)
    controlGroup:AddChild(addRowButton)
    
    local addColumnButton = AceGUI:Create("Button")
    addColumnButton:SetText("Add Column")
    addColumnButton:SetWidth(100)
    addColumnButton:SetCallback("OnClick", function()
        self:AddNewColumn()
    end)
    controlGroup:AddChild(addColumnButton)
    
    local saveButton = AceGUI:Create("Button")
    saveButton:SetText("Save Changes")
    saveButton:SetWidth(120)
    saveButton:SetCallback("OnClick", function()
        self:SaveEditChanges()
    end)
    controlGroup:AddChild(saveButton)
    
    mainGroup:AddChild(controlGroup)
    
    -- Display editable data
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    local data = activeDataset.data
    local headers = activeDataset.headers or data[1]
    local numColumns = headers and #headers or 0
    local columnWidth = math.floor(800 / math.max(numColumns, 1)) -- Increased available width for edit fields
    
    -- Store edit widgets for saving later
    if not self.editWidgets then
        self.editWidgets = {}
    end
    self.editWidgets = {} -- Clear previous widgets
    
    -- Headers (editable)
    if headers then
        local headerGroup = AceGUI:Create("SimpleGroup")
        headerGroup:SetLayout("Flow")
        headerGroup:SetFullWidth(true)
        
        local headerLabel = AceGUI:Create("Label")
        headerLabel:SetText("|cFFFFD700Headers:|r")
        headerLabel:SetWidth(80)
        headerGroup:AddChild(headerLabel)
        
        for i, header in ipairs(headers) do
            local headerEdit = AceGUI:Create("EditBox")
            headerEdit:SetText(tostring(header))
            headerEdit:SetWidth(columnWidth)
            headerGroup:AddChild(headerEdit)
            
            -- Store reference for saving
            if not self.editWidgets[1] then
                self.editWidgets[1] = {}
            end
            self.editWidgets[1][i] = headerEdit
        end
        
        mainGroup:AddChild(headerGroup)
    end
    
    -- Data rows (editable, skip first row if it's headers)
    local startRow = headers and 2 or 1
    for i = startRow, #data do
        local row = data[i]
        local rowGroup = AceGUI:Create("SimpleGroup")
        rowGroup:SetLayout("Flow")
        rowGroup:SetFullWidth(true)
        
        local rowLabel = AceGUI:Create("Label")
        rowLabel:SetText("|cFFADD8E6Row " .. i .. ":|r")
        rowLabel:SetWidth(80)
        rowGroup:AddChild(rowLabel)
        
        -- Ensure we have edit fields for ALL columns, not just existing data
        local maxCols = math.max(#row, numColumns)
        for j = 1, maxCols do
            local fieldValue = row[j] or "" -- Use empty string if field doesn't exist
            local fieldEdit = AceGUI:Create("EditBox")
            fieldEdit:SetText(tostring(fieldValue))
            fieldEdit:SetWidth(columnWidth)
            rowGroup:AddChild(fieldEdit)
            
            -- Store reference for saving
            if not self.editWidgets[i] then
                self.editWidgets[i] = {}
            end
            self.editWidgets[i][j] = fieldEdit
        end
        
        -- Delete row button
        local deleteButton = AceGUI:Create("Button")
        deleteButton:SetText("Delete")
        deleteButton:SetWidth(80)
        deleteButton:SetCallback("OnClick", function()
            self:DeleteRow(i)
        end)
        rowGroup:AddChild(deleteButton)
        
        mainGroup:AddChild(rowGroup)
    end
end

function addon.core:BuildSettingsTab(container)
    local scrollFrame = AceGUI:Create("ScrollFrame")
    scrollFrame:SetLayout("Fill")
    scrollFrame:SetFullWidth(true)
    scrollFrame:SetFullHeight(true)
    container:AddChild(scrollFrame)
    
    local mainGroup = AceGUI:Create("SimpleGroup")
    mainGroup:SetLayout("List")
    mainGroup:SetFullWidth(true)
    scrollFrame:AddChild(mainGroup)
    
    -- Data Management Section
    local dataSection = AceGUI:Create("InlineGroup")
    dataSection:SetTitle("Data Management")
    dataSection:SetFullWidth(true)
    dataSection:SetLayout("Flow")
    
    local importButton = AceGUI:Create("Button")
    importButton:SetText("Import CSV")
    importButton:SetWidth(130)
    importButton:SetCallback("OnClick", function()
        self:ShowCSVImportWindow()
    end)
    dataSection:AddChild(importButton)
    
    local exportButton = AceGUI:Create("Button")
    exportButton:SetText("Export CSV")
    exportButton:SetWidth(130)
    exportButton:SetCallback("OnClick", function()
        self:ShowExportWindow()
    end)
    dataSection:AddChild(exportButton)
    
    local clearButton = AceGUI:Create("Button")
    clearButton:SetText("Clear All Data")
    clearButton:SetWidth(140)
    clearButton:SetCallback("OnClick", function()
        self:ShowClearDataConfirmation()
    end)
    dataSection:AddChild(clearButton)
    
    local dataInfoLabel = AceGUI:Create("Label")
    dataInfoLabel:SetText("Import: Paste CSV data from external sources\nExport: Copy your data as CSV text\nClear: Remove all imported data (with confirmation)")
    dataInfoLabel:SetFullWidth(true)
    dataSection:AddChild(dataInfoLabel)
    
    mainGroup:AddChild(dataSection)
    
    -- Sharing & Communication Section
    local shareSection = AceGUI:Create("InlineGroup")
    shareSection:SetTitle("Sharing & Communication")
    shareSection:SetFullWidth(true)
    shareSection:SetLayout("Flow")
    
    local sharePartyButton = AceGUI:Create("Button")
    sharePartyButton:SetText("Share to Party")
    sharePartyButton:SetWidth(130)
    sharePartyButton:SetCallback("OnClick", function()
        self:ShareDataToParty()
    end)
    shareSection:AddChild(sharePartyButton)
    
    local shareRaidButton = AceGUI:Create("Button")
    shareRaidButton:SetText("Share to Raid")
    shareRaidButton:SetWidth(130)
    shareRaidButton:SetCallback("OnClick", function()
        self:ShareDataToRaid()
    end)
    shareSection:AddChild(shareRaidButton)
    
    local shareGuildButton = AceGUI:Create("Button")
    shareGuildButton:SetText("Share to Guild")
    shareGuildButton:SetWidth(130)
    shareGuildButton:SetCallback("OnClick", function()
        self:ShareDataToGuild()
    end)
    shareSection:AddChild(shareGuildButton)
    
    local syncButton = AceGUI:Create("Button")
    syncButton:SetText("Sync Data")
    syncButton:SetWidth(130)
    syncButton:SetCallback("OnClick", function()
        self:StartSync()
    end)
    shareSection:AddChild(syncButton)
    
    -- Player sharing
    local playerLabel = AceGUI:Create("Label")
    playerLabel:SetText("Share to specific player:")
    playerLabel:SetWidth(150)
    shareSection:AddChild(playerLabel)
    
    local playerEditBox = AceGUI:Create("EditBox")
    playerEditBox:SetLabel("Player name:")
    playerEditBox:SetWidth(150)
    shareSection:AddChild(playerEditBox)
    
    local sharePlayerButton = AceGUI:Create("Button")
    sharePlayerButton:SetText("Share")
    sharePlayerButton:SetWidth(90)
    sharePlayerButton:SetCallback("OnClick", function()
        local playerName = playerEditBox:GetText()
        if playerName and playerName:trim() ~= "" then
            self:ShareDataToPlayer(playerName)
            playerEditBox:SetText("") -- Clear after sharing
        else
            print("|cFFFF0000Error:|r Please enter a player name!")
        end
    end)
    shareSection:AddChild(sharePlayerButton)
    
    local shareInfoLabel = AceGUI:Create("Label")
    shareInfoLabel:SetText("Share your data with party, raid, guild members, or specific players\nSync: Synchronize data with other addon users\nNote: Announce buttons are now located on each dataset tab")
    shareInfoLabel:SetFullWidth(true)
    shareSection:AddChild(shareInfoLabel)
    
    mainGroup:AddChild(shareSection)
    
    -- Preferences Section
    local prefSection = AceGUI:Create("InlineGroup")
    prefSection:SetTitle("Preferences")
    prefSection:SetFullWidth(true)
    prefSection:SetLayout("Flow")
    
    local autoAcceptCheckbox = AceGUI:Create("CheckBox")
    autoAcceptCheckbox:SetLabel("Auto-accept shared data")
    autoAcceptCheckbox:SetValue(self.db.profile.autoAcceptShares)
    autoAcceptCheckbox:SetCallback("OnValueChanged", function(widget, event, value)
        self.db.profile.autoAcceptShares = value
        if value then
            print("|cFF00FF00Info:|r Auto-accept enabled - incoming data will be accepted automatically")
        else
            print("|cFF00FF00Info:|r Auto-accept disabled - you'll be prompted to accept/reject shared data")
        end
    end)
    prefSection:AddChild(autoAcceptCheckbox)
    
    local syncEnabledCheckbox = AceGUI:Create("CheckBox")
    syncEnabledCheckbox:SetLabel("Enable sync")
    syncEnabledCheckbox:SetValue(self.db.profile.syncEnabled)
    syncEnabledCheckbox:SetCallback("OnValueChanged", function(widget, event, value)
        self.db.profile.syncEnabled = value
        if value then
            print("|cFF00FF00Info:|r Sync enabled - you can participate in data synchronization")
        else
            print("|cFFFFFF00Info:|r Sync disabled - you won't respond to sync requests")
        end
    end)
    prefSection:AddChild(syncEnabledCheckbox)
    
    local prefInfoLabel = AceGUI:Create("Label")
    prefInfoLabel:SetText("Auto-accept: Automatically accept data shared by other players\nSync: Allow synchronization of data with other addon users")
    prefInfoLabel:SetFullWidth(true)
    prefSection:AddChild(prefInfoLabel)
    
    mainGroup:AddChild(prefSection)
end

function addon.core:ShowMainWindow()
    if not self.mainWindow then
        self:CreateMainWindow()
    end
    self.mainWindow:Show()
end

function addon.core:RefreshMainWindow()
    if self.mainWindow and self.mainWindow:IsShown() then
        self:BuildMainWindowContent()
    end
end

-- Add new row to data
function addon.core:AddNewRow()
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to add row to!")
        return
    end
    
    local data = activeDataset.data
    local headers = activeDataset.headers or (data[1] and data[1] or {})
    local numColumns = #headers
    
    -- Create new empty row with same number of columns as headers
    local newRow = {}
    for i = 1, numColumns do
        table.insert(newRow, "")
    end
    
    table.insert(data, newRow)
    
    -- Update modified timestamp
    activeDataset.modified = time()
    
    -- Immediately refresh the edit tab to show the new row
    if self.tabGroup then
        self:SelectTab(self.tabGroup, "edit")
    end
    
    print("|cFF00FF00Success:|r New row added!")
end

-- Add new column to data
function addon.core:AddNewColumn()
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to add column to!")
        return
    end
    
    local data = activeDataset.data
    local headers = activeDataset.headers or (data[1] and data[1] or {})
    
    -- Add new header
    table.insert(headers, "New Column")
    activeDataset.headers = headers
    
    -- Add empty field to all existing data rows
    for i = 1, #data do
        table.insert(data[i], "")
    end
    
    -- Update modified timestamp
    activeDataset.modified = time()
    
    -- Immediately refresh the edit tab to show the new column
    if self.tabGroup then
        self:SelectTab(self.tabGroup, "edit")
    end
    
    print("|cFF00FF00Success:|r New column added!")
end

-- Delete a row from data
function addon.core:DeleteRow(rowIndex)
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset or not activeDataset.data or rowIndex <= 0 or rowIndex > #activeDataset.data then
        print("|cFFFF0000Error:|r Invalid row to delete!")
        return
    end
    
    -- Don't allow deleting the header row
    if rowIndex == 1 and activeDataset.headers then
        print("|cFFFF0000Error:|r Cannot delete header row!")
        return
    end
    
    table.remove(activeDataset.data, rowIndex)
    
    -- Update modified timestamp
    activeDataset.modified = time()
    
    -- Immediately refresh the edit tab to show the changes
    if self.tabGroup then
        self:SelectTab(self.tabGroup, "edit")
    end
    
    print("|cFF00FF00Success:|r Row deleted!")
end

-- Save changes from edit widgets back to data
function addon.core:SaveEditChanges()
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not self.editWidgets or not activeDataset then
        print("|cFFFF0000Error:|r No edit data to save!")
        return
    end
    
    local data = activeDataset.data
    local changesMade = false
    
    -- Save changes from edit widgets back to data
    for rowIndex, rowWidgets in pairs(self.editWidgets) do
        -- Ensure the data row exists
        if not data[rowIndex] then
            data[rowIndex] = {}
        end
        
        for colIndex, widget in pairs(rowWidgets) do
            if widget and widget.GetText then
                local newValue = widget:GetText()
                
                -- Ensure the data row has enough columns
                while #data[rowIndex] < colIndex do
                    table.insert(data[rowIndex], "")
                end
                
                if data[rowIndex][colIndex] ~= newValue then
                    data[rowIndex][colIndex] = newValue
                    changesMade = true
                    
                    -- Update headers if this is row 1
                    if rowIndex == 1 and activeDataset.headers then
                        -- Ensure headers array is long enough
                        while #activeDataset.headers < colIndex do
                            table.insert(activeDataset.headers, "")
                        end
                        activeDataset.headers[colIndex] = newValue
                    end
                end
            end
        end
    end
    
    if changesMade then
        -- Update modified timestamp
        activeDataset.modified = time()
        print("|cFF00FF00Success:|r Changes saved to dataset '" .. activeDatasetName .. "'!")
    else
        print("|cFFFFFF00Info:|r No changes to save.")
    end
    
    -- Refresh data view if user switches tabs
    self:RefreshDataView()
end

-- Refresh the current tab
function addon.core:RefreshCurrentTab()
    if not self.tabGroup then return end
    
    -- Get current selected tab and refresh it
    local currentTab = self.tabGroup.status and self.tabGroup.status.selected
    if currentTab then
        self:SelectTab(self.tabGroup, currentTab)
    end
end

-- Refresh data view (called from edit tab when data changes)
function addon.core:RefreshDataView()
    -- This will be called when switching to data view tab to show updated data
    -- The actual refresh happens in BuildDataViewTab when the tab is selected
end

-- Show confirmation dialog for clearing all data
function addon.core:ShowClearDataConfirmation()
    local datasetList = addon.core:GetDatasetList()
    if #datasetList == 0 then
        print("|cFFFFFF00Info:|r No datasets to clear!")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Confirm Clear All Datasets")
    frame:SetWidth(400)
    frame:SetHeight(200)
    frame:SetLayout("Flow")

    local totalRows = 0
    for _, dataset in ipairs(datasetList) do
        totalRows = totalRows + dataset.rowCount
    end

    local warningLabel = AceGUI:Create("Label")
    warningLabel:SetText("|cFFFF0000WARNING:|r This will permanently delete ALL datasets and their data!\n\nDatasets: " .. #datasetList .. " | Total rows: " .. totalRows)
    warningLabel:SetFullWidth(true)
    frame:AddChild(warningLabel)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetLayout("Flow")
    buttonGroup:SetFullWidth(true)

    local confirmButton = AceGUI:Create("Button")
    confirmButton:SetText("Yes, Clear All")
    confirmButton:SetWidth(120)
    confirmButton:SetCallback("OnClick", function()
        self:ClearAllData()
        frame:Release()
    end)
    buttonGroup:AddChild(confirmButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)

    frame:AddChild(buttonGroup)
end

-- Clear all imported data
function addon.core:ClearAllData()
    self.db.profile.datasets = {}
    self.db.profile.activeDataset = nil
    self.db.profile.sharedData = {}
    
    print("|cFF00FF00Success:|r All datasets cleared!")
    
    -- Refresh the main window to rebuild tabs
    self:RefreshMainWindow()
end

-- Show announce options dialog
function addon.core:ShowAnnounceOptions(specificDatasetName)
    local activeDataset, activeDatasetName
    
    if specificDatasetName then
        activeDataset = self.db.profile.datasets[specificDatasetName]
        activeDatasetName = specificDatasetName
        if not activeDataset then
            print("|cFFFF0000Error:|r Dataset '" .. specificDatasetName .. "' not found!")
            return
        end
    else
        activeDataset, activeDatasetName = addon.core:GetActiveDataset()
        if not activeDataset then
            print("|cFFFF0000Error:|r No active dataset to announce! Create or select a dataset first.")
            return
        end
    end
    
    -- Check if there's data to announce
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
        print("|cFFFF0000Error:|r No data to announce! Add some players first or import CSV data.")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Announce Data")
    -- Dynamic sizing based on dataset type
    local width = activeDataset.isLegacy and 400 or 450
    local height = activeDataset.isLegacy and 280 or 350
    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetLayout("List")

    local instructionLabel = AceGUI:Create("Label")
    local datasetType = activeDataset.isLegacy and "(Legacy)" or "(Class-Based)"
    instructionLabel:SetText("Choose how to announce your data " .. datasetType .. ":")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)
    
    if activeDataset.isLegacy then
        -- Legacy announcement options (original format)
        local raidChatButton = AceGUI:Create("Button")
        raidChatButton:SetText("Raid Chat (Legacy Format)")
        raidChatButton:SetFullWidth(true)
        raidChatButton:SetCallback("OnClick", function()
            self:AnnounceDataToRaid("RAID")
            frame:Release()
        end)
        frame:AddChild(raidChatButton)

        local partyChatButton = AceGUI:Create("Button")
        partyChatButton:SetText("Party Chat (Legacy Format)")
        partyChatButton:SetFullWidth(true)
        partyChatButton:SetCallback("OnClick", function()
            self:AnnounceDataToRaid("PARTY")
            frame:Release()
        end)
        frame:AddChild(partyChatButton)

        local guildChatButton = AceGUI:Create("Button")
        guildChatButton:SetText("Guild Chat (Legacy Format)")
        guildChatButton:SetFullWidth(true)
        guildChatButton:SetCallback("OnClick", function()
            self:AnnounceDataToRaid("GUILD")
            frame:Release()
        end)
        frame:AddChild(guildChatButton)
        
    else
        -- Class-based announcement options
        local allClassesButton = AceGUI:Create("Button")
        allClassesButton:SetText("Announce All Classes")
        allClassesButton:SetFullWidth(true)
        allClassesButton:SetCallback("OnClick", function()
            self:ShowChannelSelectionDialog("ALL", nil, activeDatasetName)
            frame:Release()
        end)
        frame:AddChild(allClassesButton)
        
        local specificClassButton = AceGUI:Create("Button")
        specificClassButton:SetText("Announce Specific Class")
        specificClassButton:SetFullWidth(true)
        specificClassButton:SetCallback("OnClick", function()
            self:ShowClassSelectionDialog(activeDatasetName)
            frame:Release()
        end)
        frame:AddChild(specificClassButton)
    end

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(cancelButton)
end

-- Show channel selection dialog for class-based announcements
function addon.core:ShowChannelSelectionDialog(announcementType, selectedClass, datasetName)
    local frame = AceGUI:Create("Frame")
    local title = selectedClass and ("Announce " .. selectedClass .. " Class") or "Announce All Classes"
    frame:SetTitle(title)
    -- More compact sizing
    frame:SetWidth(350)
    frame:SetHeight(280)
    frame:SetLayout("List")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("Choose chat channel:")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local raidButton = AceGUI:Create("Button")
    raidButton:SetText("Raid Chat")
    raidButton:SetFullWidth(true)
    raidButton:SetCallback("OnClick", function()
        self:AnnounceClassData("RAID", announcementType, selectedClass, datasetName)
        frame:Release()
    end)
    frame:AddChild(raidButton)

    local raidWarningButton = AceGUI:Create("Button")
    raidWarningButton:SetText("Raid Warning")
    raidWarningButton:SetFullWidth(true)
    raidWarningButton:SetCallback("OnClick", function()
        self:AnnounceClassData("RAID_WARNING", announcementType, selectedClass, datasetName)
        frame:Release()
    end)
    frame:AddChild(raidWarningButton)

    local partyButton = AceGUI:Create("Button")
    partyButton:SetText("Party Chat")
    partyButton:SetFullWidth(true)
    partyButton:SetCallback("OnClick", function()
        self:AnnounceClassData("PARTY", announcementType, selectedClass, datasetName)
        frame:Release()
    end)
    frame:AddChild(partyButton)

    local guildButton = AceGUI:Create("Button")
    guildButton:SetText("Guild Chat")
    guildButton:SetFullWidth(true)
    guildButton:SetCallback("OnClick", function()
        self:AnnounceClassData("GUILD", announcementType, selectedClass, datasetName)
        frame:Release()
    end)
    frame:AddChild(guildButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(cancelButton)
end

-- Show class selection dialog
function addon.core:ShowClassSelectionDialog(datasetName)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Select Class to Announce")
    
    local dataset = addon.core.db.profile.datasets[datasetName]
    
    -- Check if dataset exists and is class-based
    if not dataset then
        frame:SetWidth(300)
        frame:SetHeight(150)
        frame:SetLayout("List")
        
        local errorLabel = AceGUI:Create("Label")
        errorLabel:SetText("|cFFFF0000Error:|r Dataset '" .. (datasetName or "unknown") .. "' not found!")
        errorLabel:SetFullWidth(true)
        frame:AddChild(errorLabel)
        
        local closeButton = AceGUI:Create("Button")
        closeButton:SetText("Close")
        closeButton:SetWidth(100)
        closeButton:SetCallback("OnClick", function() frame:Release() end)
        frame:AddChild(closeButton)
        return
    end
    
    if dataset.isLegacy then
        frame:SetWidth(300)
        frame:SetHeight(150)
        frame:SetLayout("List")
        
        local errorLabel = AceGUI:Create("Label")
        errorLabel:SetText("|cFFFF0000Error:|r Cannot announce classes from legacy dataset!")
        errorLabel:SetFullWidth(true)
        frame:AddChild(errorLabel)
        
        local closeButton = AceGUI:Create("Button")
        closeButton:SetText("Close")
        closeButton:SetWidth(100)
        closeButton:SetCallback("OnClick", function() frame:Release() end)
        frame:AddChild(closeButton)
        return
    end
    
    local classOrder = {"Druid", "Hunter", "Mage", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
    
    -- Count classes with data for dynamic sizing
    local classesWithData = 0
    if dataset and dataset.classes then
        for _, className in ipairs(classOrder) do
            local classData = dataset.classes[className]
            if classData and classData.players and next(classData.players) then
                classesWithData = classesWithData + 1
            end
        end
    end
    
    -- Dynamic sizing based on content
    local height = math.min(500, 200 + (classesWithData * 35))
    frame:SetWidth(350)
    frame:SetHeight(height)
    frame:SetLayout("List")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("Choose which class to announce:")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)
    
    local classColors = {
        Druid = "|cFFFF7D0A",
        Hunter = "|cFFABD473",
        Mage = "|cFF69CCF0",
        Priest = "|cFFFFFFFF",
        Rogue = "|cFFFFF569",
        Shaman = "|cFF0070DE",
        Warlock = "|cFF9482C9",
        Warrior = "|cFFC79C6E"
    }

    for _, className in ipairs(classOrder) do
        local classData = dataset.classes[className]
        if classData and classData.players and next(classData.players) then
            local playerCount = 0
            for _ in pairs(classData.players) do playerCount = playerCount + 1 end
            
            local classButton = AceGUI:Create("Button")
            classButton:SetText((classColors[className] or "|cFFFFFFFF") .. className .. "|r (" .. playerCount .. " players)")
            classButton:SetFullWidth(true)
            classButton:SetCallback("OnClick", function()
                self:ShowChannelSelectionDialog("SPECIFIC", className, datasetName)
                frame:Release()
            end)
            frame:AddChild(classButton)
        end
    end

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(cancelButton)
end

-- Helper function to sanitize text for chat messages
function addon.core:SanitizeForChat(text)
    if not text then return "" end
    
    -- Convert to string if not already
    text = tostring(text)
    
    -- If text is empty or just whitespace, skip it instead of showing "(empty)"
    text = text:match("^%s*(.-)%s*$") or ""
    if text == "" then
        return nil -- Return nil for empty fields so they're skipped
    end
    
    -- Explicitly remove problematic characters first
    text = text:gsub("|", "")      -- Remove pipe characters completely
    text = text:gsub("%%", "")     -- Remove percent characters completely  
    text = text:gsub("\\", "")     -- Remove backslashes completely
    text = text:gsub("\n", " ")    -- Replace newlines with spaces
    text = text:gsub("\r", " ")    -- Replace carriage returns with spaces
    text = text:gsub("\t", " ")    -- Replace tabs with spaces
    
    -- Keep only safe characters: letters, numbers, spaces, and basic punctuation
    text = text:gsub("[^%w%s%.%,%-%+%=%*%/%:%;%<%>%?%!%@%#%$%^%&%(%)]", "")
    
    -- Replace multiple spaces with single space
    text = text:gsub("%s+", " ")
    
    -- Trim again after processing
    text = text:match("^%s*(.-)%s*$") or ""
    
    -- If still empty after sanitization, return nil
    if text == "" then
        return nil
    end
    
    return text
end

-- Announce data to raid/party/guild chat
function addon.core:AnnounceDataToRaid(channel)
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to announce!")
        return
    end
    
    -- Check if there's data to announce
    local hasData = false
    local announceData = {}
    
    if activeDataset.isLegacy then
        if activeDataset.data and #activeDataset.data > 0 then
            hasData = true
            announceData = activeDataset.data
        end
    else
        -- Convert class-based data to announcement format
        local classOrder = {"Druid", "Hunter", "Mage", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
        table.insert(announceData, {"Class", "Player", "Item 1", "Bonus 1", "Item 2", "Bonus 2", "Item 3", "Bonus 3"})
        
        for _, className in ipairs(classOrder) do
            local classData = activeDataset.classes[className]
            if classData and classData.players then
                for playerName, playerData in pairs(classData.players) do
                    local row = {className, playerName}
                    for i = 1, 3 do
                        local item = playerData.items[i]
                        table.insert(row, item.name or "")
                        table.insert(row, tostring(item.bonus or 0))
                    end
                    table.insert(announceData, row)
                    hasData = true
                end
            end
        end
    end
    
    if not hasData then
        print("|cFFFF0000Error:|r No data to announce! Add some players first or import CSV data.")
        return
    end
    
    local data = announceData
    local headers = data[1]
    
    -- Check if we can send to the requested channel
    local numRaid = GetNumGroupMembers and GetNumGroupMembers() or (GetNumRaidMembers and GetNumRaidMembers() or 0)
    local numParty = GetNumSubgroupMembers and GetNumSubgroupMembers() or (GetNumPartyMembers and GetNumPartyMembers() or 0)
    local isInRaid = IsInRaid and IsInRaid() or (numRaid > 0)
    
    if channel == "RAID" or channel == "RAID_WARNING" then
        if not isInRaid then
            print("|cFFFF0000Error:|r You are not in a raid!")
            return
        end
        if channel == "RAID_WARNING" and not IsRaidLeader() and not IsRaidOfficer() then
            print("|cFFFF0000Error:|r You need to be raid leader or officer to use raid warning!")
            return
        end
    elseif channel == "PARTY" then
        if numParty == 0 then
            print("|cFFFF0000Error:|r You are not in a party!")
            return
        end
    elseif channel == "GUILD" then
        if not IsInGuild() then
            print("|cFFFF0000Error:|r You are not in a guild!")
            return
        end
    end
    
    -- Send header first if available
    if headers then
        local sanitizedHeaders = {}
        for i, header in ipairs(headers) do
            local cleanHeader = self:SanitizeForChat(header)
            if cleanHeader then -- Only add non-empty headers
                table.insert(sanitizedHeaders, cleanHeader)
            end
        end
        if #sanitizedHeaders > 0 then
            local headerText = "Data: " .. table.concat(sanitizedHeaders, " - ")
            
            -- Protected call to send header
            local success, error = pcall(SendChatMessage, headerText, channel)
            if not success then
                print("|cFFFF0000Error:|r Failed to send header: " .. tostring(error))
                print("|cFFFFFF00Debug:|r Header text was: " .. headerText)
                return
            end
        end
    end
    
    -- Send each data row (skip first row if it's headers)
    local startRow = headers and 2 or 1
    local rowCount = 0
    
    for i = startRow, #data do
        local row = data[i]
        local sanitizedRow = {}
        for j, field in ipairs(row) do
            local cleanField = self:SanitizeForChat(field)
            if cleanField then -- Only add non-empty fields
                table.insert(sanitizedRow, cleanField)
            end
        end
        
        if #sanitizedRow > 0 then -- Only send if row has data
            local rowText = "Row " .. (i - (headers and 1 or 0)) .. ": " .. table.concat(sanitizedRow, " - ")
            
            -- Truncate if too long for chat
            if #rowText > 255 then
                rowText = rowText:sub(1, 252) .. "..."
            end
            
            -- Protected call to send row
            local success, error = pcall(SendChatMessage, rowText, channel)
            if not success then
                print("|cFFFF0000Error:|r Failed to send row " .. i .. ": " .. tostring(error))
                print("|cFFFFFF00Debug:|r Row text was: " .. rowText)
                break -- Stop sending if we hit an error
            end
            
            rowCount = rowCount + 1
        end
        
        -- Add small delay to prevent spam
        if rowCount % 3 == 0 then
            -- Every 3 messages, add a tiny delay
            if C_Timer and C_Timer.After then
                C_Timer.After(0.5, function() end)
            end
        end
    end
    
    local channelName = channel == "RAID_WARNING" and "raid warning" or channel:lower() .. " chat"
    print("|cFF00FF00Success:|r Announced " .. rowCount .. " rows from dataset '" .. activeDatasetName .. "' to " .. channelName .. "!")
end

-- Helper function to edit/rename dataset
function addon.core:ShowEditDatasetWindow(datasetName)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Edit Dataset: " .. datasetName)
    frame:SetWidth(400)
    frame:SetHeight(200)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("Rename your dataset:")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local nameBox = AceGUI:Create("EditBox")
    nameBox:SetLabel("New Dataset Name:")
    nameBox:SetText(datasetName)
    nameBox:SetFullWidth(true)
    frame:AddChild(nameBox)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetFullWidth(true)
    buttonGroup:SetLayout("Flow")
    
    local saveButton = AceGUI:Create("Button")
    saveButton:SetText("Save")
    saveButton:SetWidth(100)
    saveButton:SetCallback("OnClick", function()
        local newName = nameBox:GetText()
        if newName and newName:trim() ~= "" and newName:trim() ~= datasetName then
            local success, message = addon.core:RenameDataset(datasetName, newName:trim())
            if success then
                print("|cFF00FF00Success:|r " .. message)
                self:RefreshMainWindow()
                frame:Release()
            else
                print("|cFFFF0000Error:|r " .. message)
            end
        elseif newName:trim() == datasetName then
            frame:Release() -- No change, just close
        else
            print("|cFFFF0000Error:|r Dataset name cannot be empty!")
        end
    end)
    buttonGroup:AddChild(saveButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

-- Helper function to create empty dataset
function addon.core:ShowCreateEmptyDatasetWindow()
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Create Empty Dataset")
    frame:SetWidth(400)
    frame:SetHeight(250)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("Create a new class-based dataset with all 8 WoW classes.\nYou can then add players and items manually.")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local nameBox = AceGUI:Create("EditBox")
    nameBox:SetLabel("Dataset Name:")
    nameBox:SetText("Empty Dataset " .. date("%m/%d %H:%M"))
    nameBox:SetFullWidth(true)
    frame:AddChild(nameBox)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetFullWidth(true)
    buttonGroup:SetLayout("Flow")
    
    local createButton = AceGUI:Create("Button")
    createButton:SetText("Create")
    createButton:SetWidth(100)
    createButton:SetCallback("OnClick", function()
        local datasetName = nameBox:GetText()
        if datasetName and datasetName:trim() ~= "" then
            local success, message = addon.core:CreateDataset(datasetName:trim(), nil, nil, false)
            if success then
                print("|cFF00FF00Success:|r " .. message)
                -- Set the new dataset as active
                addon.core:SetActiveDataset(datasetName:trim())
                -- Refresh the main window to show the new dataset with class categories
                self:RefreshMainWindow()
                frame:Release()
            else
                print("|cFFFF0000Error:|r " .. message)
            end
        else
            print("|cFFFF0000Error:|r Dataset name is required!")
        end
    end)
    buttonGroup:AddChild(createButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

-- Helper function to delete dataset with confirmation
function addon.core:ShowDeleteDatasetConfirmation(datasetName)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Delete Dataset")
    frame:SetWidth(400)
    frame:SetHeight(200)
    frame:SetLayout("Flow")

    local confirmLabel = AceGUI:Create("Label")
    confirmLabel:SetText("Are you sure you want to delete the dataset '" .. datasetName .. "'?\n\nThis action cannot be undone!")
    confirmLabel:SetFullWidth(true)
    frame:AddChild(confirmLabel)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetFullWidth(true)
    buttonGroup:SetLayout("Flow")
    
    local deleteButton = AceGUI:Create("Button")
    deleteButton:SetText("Delete")
    deleteButton:SetWidth(100)
    deleteButton:SetCallback("OnClick", function()
        local success, message = addon.core:DeleteDataset(datasetName)
        if success then
            print("|cFF00FF00Success:|r " .. message)
            self:RefreshMainWindow()
        else
            print("|cFFFF0000Error:|r " .. message)
        end
        frame:Release()
    end)
    buttonGroup:AddChild(deleteButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

-- Helper function to export specific dataset
function addon.core:ExportSpecificDataset(datasetName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset then
        print("|cFFFF0000Error:|r Dataset '" .. datasetName .. "' does not exist.")
        return
    end
    
    -- Check if there's data to export
    local hasData = false
    if dataset.isLegacy then
        hasData = dataset.data and #dataset.data > 0
    else
        -- Check if any class has players
        for className, classData in pairs(dataset.classes or {}) do
            if classData.players and next(classData.players) then
                hasData = true
                break
            end
        end
    end
    
    if not hasData then
        print("|cFFFF0000Error:|r Dataset '" .. datasetName .. "' is empty.")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Export Dataset - " .. datasetName)
    frame:SetWidth(600)
    frame:SetHeight(500)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    local datasetType = dataset.isLegacy and "(Legacy)" or "(Class-Based)"
    instructionLabel:SetText("Copy the CSV data below " .. datasetType .. ":")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local csvData
    if dataset.isLegacy then
        csvData = self:TableToCSV(dataset.data)
    else
        -- Use the ClassDataToCSV function from CSV module
        csvData = self:ClassDataToCSV(dataset)
    end
    
    local editBox = AceGUI:Create("MultiLineEditBox")
    editBox:SetLabel("CSV Data:")
    editBox:SetText(csvData)
    editBox:SetNumLines(20)
    editBox:SetFullWidth(true)
    frame:AddChild(editBox)

    local closeButton = AceGUI:Create("Button")
    closeButton:SetText("Close")
    closeButton:SetWidth(100)
    closeButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(closeButton)
end

-- Helper function to convert table to CSV (moved from CSV module for UI access)
function addon.core:TableToCSV(data)
    local result = {}
    for _, row in ipairs(data) do
        local csvRow = {}
        for _, field in ipairs(row) do
            local fieldStr = tostring(field)
            -- Escape quotes and wrap in quotes if contains comma or quote
            if fieldStr:find('[",\n\r]') then
                fieldStr = '"' .. fieldStr:gsub('"', '""') .. '"'
            end
            table.insert(csvRow, fieldStr)
        end
        table.insert(result, table.concat(csvRow, ","))
    end
    return table.concat(result, "\n")
end

-- Helper function to convert class-based dataset to CSV
function addon.core:ClassDataToCSV(dataset)
    local result = {}
    
    -- Header row
    table.insert(result, {"Class", "Player", "Item 1", "Bonus 1", "Item 2", "Bonus 2", "Item 3", "Bonus 3"})
    
    -- Data rows
    local classOrder = {"Druid", "Hunter", "Mage", "Priest", "Rogue", "Shaman", "Warlock", "Warrior"}
    for _, className in ipairs(classOrder) do
        local classData = dataset.classes[className]
        if classData and classData.players then
            for playerName, playerData in pairs(classData.players) do
                local row = {className, playerName}
                for i = 1, 3 do
                    local item = playerData.items[i]
                    table.insert(row, item.name or "")
                    table.insert(row, tostring(item.bonus or 0))
                end
                table.insert(result, row)
            end
        end
    end
    
    return self:TableToCSV(result)
end

-- Helper function to show delete confirmation for a specific dataset
function addon.core:ShowDeleteDatasetConfirmation(datasetName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset then
        print("|cFFFF0000Error:|r Dataset '" .. datasetName .. "' not found!")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Delete Dataset")
    frame:SetWidth(400)
    frame:SetHeight(200)
    frame:SetLayout("Flow")

    local warningLabel = AceGUI:Create("Label")
    local dataInfo = ""
    if dataset.isLegacy then
        dataInfo = "Rows: " .. (dataset.data and #dataset.data or 0)
    else
        -- Count players in class-based dataset
        local totalPlayers = 0
        if dataset.classes then
            for className, classData in pairs(dataset.classes) do
                if classData and classData.players then
                    for playerName, playerData in pairs(classData.players) do
                        totalPlayers = totalPlayers + 1
                    end
                end
            end
        end
        dataInfo = "Players: " .. totalPlayers
    end
    warningLabel:SetText("|cFFFF0000WARNING:|r This will permanently delete the dataset:\n\n'" .. datasetName .. "'\n\n" .. dataInfo)
    warningLabel:SetFullWidth(true)
    frame:AddChild(warningLabel)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetLayout("Flow")
    buttonGroup:SetFullWidth(true)

    local confirmButton = AceGUI:Create("Button")
    confirmButton:SetText("Yes, Delete")
    confirmButton:SetWidth(120)
    confirmButton:SetCallback("OnClick", function()
        local success, message = addon.core:DeleteDataset(datasetName)
        if success then
            print("|cFF00FF00Success:|r " .. message)
            self:RefreshMainWindow()
        else
            print("|cFFFF0000Error:|r " .. message)
        end
        frame:Release()
    end)
    buttonGroup:AddChild(confirmButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)

    frame:AddChild(buttonGroup)
end

-- Helper function to export a specific dataset (LEGACY - kept for compatibility)
function addon.core:ExportSpecificDatasetLegacy(datasetName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or not dataset.data or #dataset.data == 0 then
        print("|cFFFF0000Error:|r Dataset '" .. datasetName .. "' is empty or does not exist!")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Export Dataset - " .. datasetName)
    frame:SetWidth(600)
    frame:SetHeight(500)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("Copy the CSV data below (Dataset: " .. datasetName .. "):")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local csvData = self:TableToCSV(dataset.data)
    
    local editBox = AceGUI:Create("MultiLineEditBox")
    editBox:SetLabel("CSV Data:")
    editBox:SetText(csvData)
    editBox:SetNumLines(20)
    editBox:SetFullWidth(true)
    frame:AddChild(editBox)

    local closeButton = AceGUI:Create("Button")
    closeButton:SetText("Close")
    closeButton:SetWidth(100)
    closeButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(closeButton)
end

-- Player Management Dialog Functions
function addon.core:ShowAddPlayerDialog(datasetName)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Add New Player")
    frame:SetStatusText("Enter player name and select their class")
    frame:SetCallback("OnClose", function(widget) widget:Release() end)
    frame:SetLayout("List")
    frame:SetWidth(450)
    frame:SetHeight(300)
    
    -- Player Name Section
    local nameGroup = AceGUI:Create("SimpleGroup")
    nameGroup:SetLayout("Flow")
    nameGroup:SetFullWidth(true)
    
    local nameLabel = AceGUI:Create("Label")
    nameLabel:SetText("Player Name:")
    nameLabel:SetWidth(100)
    nameGroup:AddChild(nameLabel)
    
    local nameBox = AceGUI:Create("EditBox")
    nameBox:SetWidth(300)
    nameBox:SetLabel("")
    nameGroup:AddChild(nameBox)
    
    frame:AddChild(nameGroup)
    
    -- Class Selection Section
    local classGroup = AceGUI:Create("SimpleGroup")
    classGroup:SetLayout("Flow")
    classGroup:SetFullWidth(true)
    
    local classLabel = AceGUI:Create("Label")
    classLabel:SetText("Class:")
    classLabel:SetWidth(100)
    classGroup:AddChild(classLabel)
    
    local classDropdown = AceGUI:Create("Dropdown")
    classDropdown:SetLabel("")
    classDropdown:SetWidth(200)
    classDropdown:SetList({
        Druid = "|cFFFF7D0ADruid|r",
        Hunter = "|cFFABD473Hunter|r", 
        Mage = "|cFF69CCF0Mage|r",
        Priest = "|cFFFFFFFFPriest|r",
        Rogue = "|cFFFFF569Rogue|r",
        Shaman = "|cFF0070DEShaman|r",
        Warlock = "|cFF9482C9Warlock|r",
        Warrior = "|cFFC79C6EWarrior|r"
    })
    classDropdown:SetValue("Warrior") -- Default selection
    classGroup:AddChild(classDropdown)
    
    frame:AddChild(classGroup)
    
    -- Button Section
    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetLayout("Flow")
    buttonGroup:SetFullWidth(true)
    
    local addButton = AceGUI:Create("Button")
    addButton:SetText("Add Player")
    addButton:SetWidth(120)
    addButton:SetCallback("OnClick", function()
        local playerName = nameBox:GetText()
        local selectedClass = classDropdown:GetValue()
        
        if playerName and playerName:trim() ~= "" then
            if selectedClass then
                local success, message = addon.core:AddPlayerToClass(datasetName, selectedClass, playerName:trim())
                if success then
                    print("|cFF00FF00Success:|r " .. message)
                    self:RefreshMainWindow()
                    frame:Release()
                else
                    print("|cFFFF0000Error:|r " .. message)
                end
            else
                print("|cFFFF0000Error:|r Please select a class")
            end
        else
            print("|cFFFF0000Error:|r Player name cannot be empty")
        end
    end)
    buttonGroup:AddChild(addButton)
    
    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

function addon.core:ShowEditPlayerDialog(datasetName, className, playerName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or dataset.isLegacy then
        print("|cFFFF0000Error:|r Cannot edit player in legacy dataset")
        return
    end
    
    local playerData = dataset.classes[className].players[playerName]
    if not playerData then
        print("|cFFFF0000Error:|r Player not found")
        return
    end
    
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Edit Player: " .. playerName)
    frame:SetStatusText("Edit items and bonuses for " .. playerName)
    frame:SetCallback("OnClose", function(widget) widget:Release() end)
    frame:SetLayout("List")
    frame:SetWidth(500)
    frame:SetHeight(400)
    
    local itemBoxes = {}
    local bonusBoxes = {}
    
    -- Player name editing
    local nameGroup = AceGUI:Create("SimpleGroup")
    nameGroup:SetLayout("Flow")
    nameGroup:SetFullWidth(true)
    
    local nameLabel = AceGUI:Create("Label")
    nameLabel:SetText("Player Name:")
    nameLabel:SetWidth(100)
    nameGroup:AddChild(nameLabel)
    
    local nameBox = AceGUI:Create("EditBox")
    nameBox:SetWidth(200)
    nameBox:SetText(playerName)
    nameGroup:AddChild(nameBox)
    
    frame:AddChild(nameGroup)
    
    -- Create edit fields for 3 items
    for i = 1, 3 do
        local itemGroup = AceGUI:Create("SimpleGroup")
        itemGroup:SetLayout("Flow")
        itemGroup:SetFullWidth(true)
        
        local itemLabel = AceGUI:Create("Label")
        itemLabel:SetText("Item " .. i .. ":")
        itemLabel:SetWidth(80)
        itemGroup:AddChild(itemLabel)
        
        local itemBox = AceGUI:Create("EditBox")
        itemBox:SetWidth(200)
        itemBox:SetText((playerData.items and playerData.items[i] and playerData.items[i].name) or "")
        itemGroup:AddChild(itemBox)
        itemBoxes[i] = itemBox
        
        local bonusLabel = AceGUI:Create("Label")
        bonusLabel:SetText("Bonus:")
        bonusLabel:SetWidth(60)
        itemGroup:AddChild(bonusLabel)
        
        local bonusBox = AceGUI:Create("EditBox")
        bonusBox:SetWidth(80)
        bonusBox:SetText(tostring((playerData.items and playerData.items[i] and playerData.items[i].bonus) or 0))
        itemGroup:AddChild(bonusBox)
        bonusBoxes[i] = bonusBox
        
        frame:AddChild(itemGroup)
    end
    
    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetLayout("Flow")
    buttonGroup:SetFullWidth(true)
    
    local saveButton = AceGUI:Create("Button")
    saveButton:SetText("Save Changes")
    saveButton:SetWidth(120)
    saveButton:SetCallback("OnClick", function()
        local newPlayerName = nameBox:GetText() or ""
        if newPlayerName == "" then
            print("|cFFFF0000Error:|r Player name cannot be empty")
            return
        end
        
        -- If player name changed, handle the rename
        if newPlayerName ~= playerName then
            -- Check if new name already exists
            if dataset.classes[className].players[newPlayerName] then
                print("|cFFFF0000Error:|r Player '" .. newPlayerName .. "' already exists in " .. className)
                return
            end
            
            -- Copy data to new name and remove old entry
            dataset.classes[className].players[newPlayerName] = dataset.classes[className].players[playerName]
            dataset.classes[className].players[playerName] = nil
            playerName = newPlayerName  -- Update for item updates below
        end
        
        -- Update items
        for i = 1, 3 do
            local itemName = itemBoxes[i]:GetText() or ""
            local itemBonus = tonumber(bonusBoxes[i]:GetText()) or 0
            addon.core:UpdatePlayerItem(datasetName, className, playerName, i, itemName, itemBonus)
        end
        print("|cFF00FF00Success:|r Updated " .. playerName)
        self:RefreshMainWindow()
        frame:Release()
    end)
    buttonGroup:AddChild(saveButton)
    
    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

function addon.core:ShowDeletePlayerDialog(datasetName, className, playerName)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Delete Player")
    frame:SetStatusText("Are you sure you want to delete this player?")
    frame:SetCallback("OnClose", function(widget) widget:Release() end)
    frame:SetLayout("List")
    frame:SetWidth(400)
    frame:SetHeight(200)
    
    local warningLabel = AceGUI:Create("Label")
    warningLabel:SetText("|cFFFF0000Warning:|r This will permanently delete player '" .. playerName .. "' from " .. className .. " class.\n\nThis action cannot be undone!")
    warningLabel:SetFullWidth(true)
    frame:AddChild(warningLabel)
    
    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetLayout("Flow")
    buttonGroup:SetFullWidth(true)
    
    local deleteButton = AceGUI:Create("Button")
    deleteButton:SetText("Delete Player")
    deleteButton:SetWidth(120)
    deleteButton:SetCallback("OnClick", function()
        local success, message = addon.core:RemovePlayerFromClass(datasetName, className, playerName)
        if success then
            print("|cFF00FF00Success:|r " .. message)
            self:RefreshMainWindow()
        else
            print("|cFFFF0000Error:|r " .. message)
        end
        frame:Release()
    end)
    buttonGroup:AddChild(deleteButton)
    
    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

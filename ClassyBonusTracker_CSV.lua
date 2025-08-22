-- ClassyBonusTracker_CSV.lua
-- Handles CSV import and export for ClassyBonusTracker

local addonName, addon = ...
local AceGUI = LibStub("AceGUI-3.0")

-- String trim function
if not string.trim then
    function string.trim(s)
        return s:match("^%s*(.-)%s*$")
    end
end

-- Simple CSV parser: returns a table of rows, each row is a table of columns
local function ParseCSV(input)
    local result = {}
    for line in input:gmatch("[^\n\r]+") do
        local row = {}
        local inQuotes = false
        local current = ""
        
        for i = 1, #line do
            local char = line:sub(i, i)
            if char == '"' then
                inQuotes = not inQuotes
            elseif char == ',' and not inQuotes then
                table.insert(row, current:trim())
                current = ""
            else
                current = current .. char
            end
        end
        
        -- Add the last field
        table.insert(row, current:trim())
        table.insert(result, row)
    end
    return result
end

-- Convert table data to CSV string
local function TableToCSV(data)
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

-- Convert class-based dataset to CSV format
local function ClassDataToCSV(dataset)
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
    
    return TableToCSV(result)
end

-- Show import window
function addon.core:ShowCSVImportWindow()
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Import CSV Data")
    -- Dynamic sizing for import window
    local screenWidth = GetScreenWidth() or 1024
    local screenHeight = GetScreenHeight() or 768
    local width = math.min(650, screenWidth * 0.6)
    local height = math.min(600, screenHeight * 0.7)
    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("Paste your CSV data below. First row will be treated as headers.\nProvide a name for this dataset (e.g., 'MC Raid 1', 'BWL March 2025').")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local nameBox = AceGUI:Create("EditBox")
    nameBox:SetLabel("Dataset Name:")
    nameBox:SetText("New Dataset " .. date("%m/%d %H:%M"))
    nameBox:SetFullWidth(true)
    frame:AddChild(nameBox)

    local editBox = AceGUI:Create("MultiLineEditBox")
    editBox:SetLabel("CSV Data:")
    editBox:SetNumLines(18)
    editBox:SetFullWidth(true)
    frame:AddChild(editBox)

    local buttonGroup = AceGUI:Create("SimpleGroup")
    buttonGroup:SetFullWidth(true)
    buttonGroup:SetLayout("Flow")
    
    local importButton = AceGUI:Create("Button")
    importButton:SetText("Import")
    importButton:SetWidth(100)
    importButton:SetCallback("OnClick", function()
        local csvText = editBox:GetText()
        local datasetName = nameBox:GetText()
        if csvText and csvText:trim() ~= "" and datasetName and datasetName:trim() ~= "" then
            local data = ParseCSV(csvText)
            self:OnCSVImported(data, datasetName:trim())
            frame:Release()
        else
            print("|cFFFF0000Error:|r Both dataset name and CSV data are required!")
        end
    end)
    buttonGroup:AddChild(importButton)

    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    buttonGroup:AddChild(cancelButton)
    
    frame:AddChild(buttonGroup)
end

-- Show export window
function addon.core:ShowExportWindow()
    local activeDataset, activeDatasetName = addon.core:GetActiveDataset()
    if not activeDataset then
        print("|cFFFF0000Error:|r No active dataset to export!")
        return
    end
    
    -- Check if there's data to export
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
        print("|cFFFF0000Error:|r No data to export! Add some players first or import CSV data.")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Export CSV Data - " .. (activeDatasetName or "Unknown"))
    -- Dynamic sizing for export window
    local screenWidth = GetScreenWidth() or 1024
    local screenHeight = GetScreenHeight() or 768
    local width = math.min(650, screenWidth * 0.6)
    local height = math.min(550, screenHeight * 0.65)
    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetLayout("Flow")

    local instructionLabel = AceGUI:Create("Label")
    local datasetType = activeDataset.isLegacy and "(Legacy)" or "(Class-Based)"
    instructionLabel:SetText("Copy the CSV data below (Dataset: " .. (activeDatasetName or "Unknown") .. " " .. datasetType .. "):")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)

    local csvData
    if activeDataset.isLegacy then
        csvData = TableToCSV(activeDataset.data)
    else
        csvData = ClassDataToCSV(activeDataset)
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

-- Called after CSV is imported and parsed
function addon.core:OnCSVImported(data, datasetName)
    if not data or #data == 0 then
        print("|cFFFF0000Error:|r No valid CSV data found!")
        return
    end
    
    if not datasetName or datasetName:trim() == "" then
        print("|cFFFF0000Error:|r Dataset name is required!")
        return
    end
    
    -- Check if this looks like class-based CSV data
    local isClassBasedCSV = false
    if #data > 0 and #data[1] >= 8 then
        local header = data[1]
        if header[1] and header[1]:lower():find("class") and 
           header[2] and header[2]:lower():find("player") then
            isClassBasedCSV = true
        end
    end
    
    if isClassBasedCSV then
        self:ShowImportTypeDialog(data, datasetName)
    else
        -- Import as legacy dataset
        self:ImportAsLegacyDataset(data, datasetName)
    end
end

-- Show dialog to choose import type
function addon.core:ShowImportTypeDialog(data, datasetName)
    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Choose Import Type")
    frame:SetWidth(500)
    frame:SetHeight(300)
    frame:SetLayout("List")

    local instructionLabel = AceGUI:Create("Label")
    instructionLabel:SetText("This CSV appears to contain class-based data. How would you like to import it?")
    instructionLabel:SetFullWidth(true)
    frame:AddChild(instructionLabel)
    
    local classBasedButton = AceGUI:Create("Button")
    classBasedButton:SetText("Import as Class-Based Dataset")
    classBasedButton:SetFullWidth(true)
    classBasedButton:SetCallback("OnClick", function()
        self:ImportAsClassBasedDataset(data, datasetName)
        frame:Release()
    end)
    frame:AddChild(classBasedButton)
    
    local legacyButton = AceGUI:Create("Button")
    legacyButton:SetText("Import as Legacy Dataset")
    legacyButton:SetFullWidth(true)
    legacyButton:SetCallback("OnClick", function()
        self:ImportAsLegacyDataset(data, datasetName)
        frame:Release()
    end)
    frame:AddChild(legacyButton)
    
    local cancelButton = AceGUI:Create("Button")
    cancelButton:SetText("Cancel")
    cancelButton:SetWidth(100)
    cancelButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    frame:AddChild(cancelButton)
end

-- Import CSV as class-based dataset
function addon.core:ImportAsClassBasedDataset(data, datasetName)
    -- Create new class-based dataset
    local success, message = self:CreateDataset(datasetName, nil, nil, false)
    if not success then
        print("|cFFFF0000Error:|r " .. message)
        return
    end
    
    local dataset = self.db.profile.datasets[datasetName]
    local importedCount = 0
    
    -- Skip header row, process data
    for i = 2, #data do
        local row = data[i]
        if #row >= 8 then
            local className = row[1]
            local playerName = row[2]
            
            -- Validate class name
            if dataset.classes[className] and playerName and playerName:trim() ~= "" then
                local addSuccess = self:AddPlayerToClass(datasetName, className, playerName:trim())
                if addSuccess then
                    -- Add items
                    for itemSlot = 1, 3 do
                        local itemIndex = 2 + (itemSlot * 2) - 1  -- 3, 5, 7 for items
                        local bonusIndex = itemIndex + 1          -- 4, 6, 8 for bonuses
                        
                        local itemName = row[itemIndex] or ""
                        local itemBonus = tonumber(row[bonusIndex]) or 0
                        
                        if itemName:trim() ~= "" then
                            self:UpdatePlayerItem(datasetName, className, playerName:trim(), itemSlot, itemName:trim(), itemBonus)
                        end
                    end
                    importedCount = importedCount + 1
                end
            end
        end
    end
    
    print("|cFF00FF00Success:|r Imported " .. importedCount .. " players into class-based dataset '" .. datasetName .. "'")
    
    -- Refresh main window if it's open
    if self.mainWindow and self.mainWindow:IsShown() then
        self:RefreshMainWindow()
    end
end

-- Import CSV as legacy dataset
function addon.core:ImportAsLegacyDataset(data, datasetName)
    -- Extract headers if available
    local headers = nil
    if #data > 0 then
        headers = data[1]
    end
    
    -- Create the new dataset (legacy format for CSV imports)
    local success, message = addon.core:CreateDataset(datasetName, data, headers, true)
    
    if success then
        print("|cFF00FF00Success:|r " .. message .. " Rows: " .. #data)
        
        -- Refresh main window if it's open
        if self.mainWindow and self.mainWindow:IsShown() then
            self:RefreshMainWindow()
        end
    else
        print("|cFFFF0000Error:|r " .. message)
    end
end

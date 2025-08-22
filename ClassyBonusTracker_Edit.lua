-- ClassyBonusTracker_Edit.lua
-- Dataset editing functions for ClassyBonusTracker

local addonName, addon = ...
local AceGUI = LibStub("AceGUI-3.0")

-- Helper function to edit dataset properties and data
function addon.core:ShowEditDatasetWindow(datasetName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset then
        print("|cFFFF0000Error:|r Dataset '" .. datasetName .. "' not found!")
        return
    end

    local frame = AceGUI:Create("Frame")
    frame:SetTitle("Edit Dataset - " .. datasetName)
    frame:SetWidth(800)
    frame:SetHeight(600)
    frame:SetLayout("Fill")

    local scrollFrame = AceGUI:Create("ScrollFrame")
    scrollFrame:SetLayout("Fill")
    scrollFrame:SetFullWidth(true)
    scrollFrame:SetFullHeight(true)
    frame:AddChild(scrollFrame)

    local mainGroup = AceGUI:Create("SimpleGroup")
    mainGroup:SetLayout("List")
    mainGroup:SetFullWidth(true)
    scrollFrame:AddChild(mainGroup)

    -- Dataset Info Section
    local infoSection = AceGUI:Create("InlineGroup")
    infoSection:SetTitle("Dataset Information")
    infoSection:SetFullWidth(true)
    infoSection:SetLayout("Flow")

    local nameBox = AceGUI:Create("EditBox")
    nameBox:SetLabel("Dataset Name:")
    nameBox:SetText(datasetName)
    nameBox:SetWidth(300)
    infoSection:AddChild(nameBox)

    local infoLabel = AceGUI:Create("Label")
    local rowCount = 0
    if dataset.isLegacy then
        rowCount = dataset.data and #dataset.data or 0
    else
        -- Count players across all classes for class-based datasets
        for className, classData in pairs(dataset.classes or {}) do
            if classData.players then
                for playerName, playerData in pairs(classData.players) do
                    rowCount = rowCount + 1
                end
            end
        end
    end
    infoLabel:SetText("Rows: " .. rowCount .. " | Created: " .. date("%m/%d/%Y %H:%M", dataset.created) .. " | Modified: " .. date("%m/%d/%Y %H:%M", dataset.modified))
    infoLabel:SetWidth(400)
    infoSection:AddChild(infoLabel)

    mainGroup:AddChild(infoSection)

    -- Data Edit Section
    local editSection = AceGUI:Create("InlineGroup")
    editSection:SetTitle("Edit Data")
    editSection:SetFullWidth(true)
    editSection:SetLayout("List")

    -- Controls
    local controlGroup = AceGUI:Create("SimpleGroup")
    controlGroup:SetLayout("Flow")
    controlGroup:SetFullWidth(true)
    
    local addRowButton = AceGUI:Create("Button")
    addRowButton:SetText("Add Row")
    addRowButton:SetWidth(100)
    addRowButton:SetCallback("OnClick", function()
        self:AddRowToDataset(datasetName)
        frame:Release()
        self:ShowEditDatasetWindow(datasetName)
    end)
    controlGroup:AddChild(addRowButton)

    local addColumnButton = AceGUI:Create("Button")
    addColumnButton:SetText("Add Column")
    addColumnButton:SetWidth(100)
    addColumnButton:SetCallback("OnClick", function()
        self:AddColumnToDataset(datasetName)
        frame:Release()
        self:ShowEditDatasetWindow(datasetName)
    end)
    controlGroup:AddChild(addColumnButton)

    local saveButton = AceGUI:Create("Button")
    saveButton:SetText("Save Changes")
    saveButton:SetWidth(120)
    saveButton:SetCallback("OnClick", function()
        self:SaveDatasetChanges(datasetName, nameBox:GetText())
        frame:Release()
        self:RefreshMainWindow()
    end)
    controlGroup:AddChild(saveButton)

    editSection:AddChild(controlGroup)

    -- Data display (only for legacy datasets)
    if dataset.isLegacy then
        self:BuildDatasetEditView(editSection, dataset, datasetName)
    else
        local infoLabel = AceGUI:Create("Label")
        infoLabel:SetText("Class-based datasets cannot be edited in this view.\nUse the main window to manage players and items.")
        infoLabel:SetFullWidth(true)
        editSection:AddChild(infoLabel)
    end

    mainGroup:AddChild(editSection)

    -- Close button
    local closeButton = AceGUI:Create("Button")
    closeButton:SetText("Close")
    closeButton:SetWidth(100)
    closeButton:SetCallback("OnClick", function()
        frame:Release()
    end)
    mainGroup:AddChild(closeButton)
    
    -- Store frame reference for refresh
    self.editDatasetFrame = frame
end

-- Helper function to build the editable data view
function addon.core:BuildDatasetEditView(container, dataset, datasetName)
    -- Only works with legacy datasets
    if not dataset.isLegacy or not dataset.data then
        local errorLabel = AceGUI:Create("Label")
        errorLabel:SetText("Error: This function only works with legacy datasets")
        errorLabel:SetFullWidth(true)
        container:AddChild(errorLabel)
        return
    end
    
    local data = dataset.data
    local headers = dataset.headers or (data[1] and data[1] or {})
    local numColumns = #headers
    local columnWidth = math.floor(650 / math.max(numColumns, 1))

    -- Limit rows for editing to prevent UI lag (max 25 rows for editing)
    local MAX_EDIT_ROWS = 25
    local totalRows = #data
    
    -- Add warning if dataset is large
    if totalRows > MAX_EDIT_ROWS then
        local warningLabel = AceGUI:Create("Label")
        warningLabel:SetText("|cFFFFAA00WARNING:|r Large dataset detected (" .. totalRows .. " rows). Only showing first " .. MAX_EDIT_ROWS .. " rows for editing performance. Use CSV export/import for bulk editing.")
        warningLabel:SetFullWidth(true)
        container:AddChild(warningLabel)
    end

    -- Store edit widgets for saving later
    if not self.datasetEditWidgets then
        self.datasetEditWidgets = {}
    end
    self.datasetEditWidgets = {} -- Clear previous widgets

    -- Headers (editable)
    if headers then
        local headerGroup = AceGUI:Create("SimpleGroup")
        headerGroup:SetLayout("Flow")
        headerGroup:SetFullWidth(true)
        
        local rowNumLabel = AceGUI:Create("Label")
        rowNumLabel:SetText("|cFFFF6347Headers|r")
        rowNumLabel:SetWidth(70)
        headerGroup:AddChild(rowNumLabel)
        
        for i, header in ipairs(headers) do
            local headerEdit = AceGUI:Create("EditBox")
            headerEdit:SetText(tostring(header))
            headerEdit:SetWidth(columnWidth - 10)
            headerGroup:AddChild(headerEdit)
            
            -- Store widget reference
            if not self.datasetEditWidgets[0] then
                self.datasetEditWidgets[0] = {}
            end
            self.datasetEditWidgets[0][i] = headerEdit
        end
        
        container:AddChild(headerGroup)
    end

    -- Data rows (limited for performance)
    local maxRows = math.min(#data, MAX_EDIT_ROWS)
    for i = 1, maxRows do
        local row = data[i]
        local rowGroup = AceGUI:Create("SimpleGroup")
        rowGroup:SetLayout("Flow")
        rowGroup:SetFullWidth(true)
        
        -- Row number with delete button
        local rowControls = AceGUI:Create("SimpleGroup")
        rowControls:SetLayout("Flow")
        rowControls:SetWidth(70)
        
        local rowNumLabel = AceGUI:Create("Label")
        rowNumLabel:SetText("|cFFADD8E6" .. i .. "|r")
        rowNumLabel:SetWidth(25)
        rowControls:AddChild(rowNumLabel)
        
        local deleteRowButton = AceGUI:Create("Button")
        deleteRowButton:SetText("X")
        deleteRowButton:SetWidth(20)
        deleteRowButton:SetCallback("OnClick", function()
            self:DeleteRowFromDataset(datasetName, i)
            if self.editDatasetFrame then
                self.editDatasetFrame:Release()
            end
            self:ShowEditDatasetWindow(datasetName)
        end)
        rowControls:AddChild(deleteRowButton)
        
        rowGroup:AddChild(rowControls)
        
        -- Editable fields
        for j = 1, numColumns do
            local field = row[j] or ""
            local fieldEdit = AceGUI:Create("EditBox")
            fieldEdit:SetText(tostring(field))
            fieldEdit:SetWidth(columnWidth - 10)
            rowGroup:AddChild(fieldEdit)
            
            -- Store widget reference
            if not self.datasetEditWidgets[i] then
                self.datasetEditWidgets[i] = {}
            end
            self.datasetEditWidgets[i][j] = fieldEdit
        end
        
        container:AddChild(rowGroup)
    end
end

-- Helper functions for dataset editing
function addon.core:AddRowToDataset(datasetName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or not dataset.isLegacy then return end
    
    local headers = dataset.headers or (dataset.data[1] and dataset.data[1] or {})
    local numColumns = #headers
    
    local newRow = {}
    for i = 1, numColumns do
        table.insert(newRow, "")
    end
    
    table.insert(dataset.data, newRow)
    dataset.modified = time()
end

function addon.core:AddColumnToDataset(datasetName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or not dataset.isLegacy then return end
    
    -- Add new header
    if not dataset.headers then
        dataset.headers = {}
    end
    table.insert(dataset.headers, "New Column")
    
    -- Add empty field to all existing data rows
    for i = 1, #dataset.data do
        table.insert(dataset.data[i], "")
    end
    
    dataset.modified = time()
end

function addon.core:DeleteRowFromDataset(datasetName, rowIndex)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or not dataset.isLegacy or rowIndex <= 0 or rowIndex > #dataset.data then return end
    
    table.remove(dataset.data, rowIndex)
    dataset.modified = time()
end

function addon.core:SaveDatasetChanges(datasetName, newName)
    local dataset = self.db.profile.datasets[datasetName]
    if not dataset or not self.datasetEditWidgets then return end
    
    -- Only legacy datasets can be edited this way
    if not dataset.isLegacy then 
        print("|cFFFF0000Error:|r Cannot save changes to class-based dataset!")
        return 
    end
    
    -- Save name change if different
    if newName and newName:trim() ~= "" and newName:trim() ~= datasetName then
        -- Check if new name already exists
        if self.db.profile.datasets[newName:trim()] then
            print("|cFFFF0000Error:|r Dataset name '" .. newName:trim() .. "' already exists!")
            return
        end
        
        -- Move dataset to new name
        self.db.profile.datasets[newName:trim()] = dataset
        self.db.profile.datasets[datasetName] = nil
        
        -- Update active dataset if this was the active one
        if self.db.profile.activeDataset == datasetName then
            self.db.profile.activeDataset = newName:trim()
        end
        
        datasetName = newName:trim()
    end
    
    -- Save header changes
    if self.datasetEditWidgets[0] then
        for i, widget in pairs(self.datasetEditWidgets[0]) do
            if widget and widget.GetText then
                local newValue = widget:GetText()
                if dataset.headers and dataset.headers[i] then
                    dataset.headers[i] = newValue
                end
            end
        end
    end
    
    -- Save data changes
    for rowIndex, rowWidgets in pairs(self.datasetEditWidgets) do
        if rowIndex > 0 then -- Skip header row (0)
            for colIndex, widget in pairs(rowWidgets) do
                if widget and widget.GetText then
                    local newValue = widget:GetText()
                    if dataset.data[rowIndex] and dataset.data[rowIndex][colIndex] then
                        dataset.data[rowIndex][colIndex] = newValue
                    end
                end
            end
        end
    end
    
    dataset.modified = time()
    print("|cFF00FF00Success:|r Dataset '" .. datasetName .. "' changes saved!")
end

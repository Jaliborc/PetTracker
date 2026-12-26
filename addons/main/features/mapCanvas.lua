--[[
	Copyright 2012-2026 João Cardoso
	All Rights Reserved
--]]

local ADDON, Addon = ...
local MapCanvas = Addon:NewModule('MapCanvas', 'MutexDelay-1.0')
local hovered = {}


--[[ Startup ]]--

function MapCanvas:OnLoad()
	self.Tip, self.Pins, self.Hovered = Addon.MultiTip(UIParent), {}, {}
	self.Tip:SetScript('OnUpdate', nil)
	self:RegisterEvent('TOOLTIP_DATA_UPDATE', 'OnTooltipData')
	self:RegisterSignal('COLLECTION_CHANGED', 'UpdateAll')
	self:RegisterSignal('OPTIONS_CHANGED', 'UpdateAll')
	self:RegisterEvent('CVAR_UPDATE', 'OnCVar')

	hooksecurefunc(MapCanvasMixin, 'OnMapChanged', function(frame)
		self:Init(frame)
		self:Redraw(frame)
	end)
end

function MapCanvas:OnCVar(var)
	if var == 'showTamers' then
		self:UpdateAll()
	end
end

function MapCanvas:OnTooltipData()
	for frame in pairs(self.Pins) do
		if frame:IsVisible() then
			return self:Delay(0, 'UpdateAll')
		end
	end
end


--[[ Global API ]]--

function MapCanvas:UpdateAll()
	for frame in pairs(self.Pins) do
		if frame:IsVisible() then
			self:Redraw(frame)
		end
	end
end


function MapCanvas:AnchorTip()
	local now = GetTime()
	if self.lastTipTime == now then
		return
	end
	self.lastTipTime = now

	if GameTooltip:IsVisible() then
		if self.Tip:IsShown() then
			self.Tip:Hide()
			wipe(self.Hovered)
		end
		return
	end

	local count = 0
	for frame, pins in pairs(self.Pins) do
		if #pins > 0 and frame:IsVisible() and frame:IsMouseOver(20, -20, -20, 20) then
			for _, pin in ipairs(pins) do
				if pin:IsMouseOver() then
					count = count + 1
					hovered[count] = pin
				end
			end
		end
	end

	if count == 0 then
		if self.Tip:IsShown() then
			self.Tip:Hide()
			wipe(self.Hovered)
		end
		return
	end

	local changed = count ~= #self.Hovered
	if not changed then
		for i = 1, count do
			if hovered[i] ~= self.Hovered[i] then
				changed = true
				break
			end
		end
	end

	if changed or not self.Tip:IsShown() then
		wipe(self.Hovered)
		self.Tip:SetOwner(UIParent, 'ANCHOR_CURSOR')

		for i = 1, count do
			local pin = hovered[i]
			self.Hovered[i] = pin
			pin:OnTooltip(self.Tip)
		end

		self.Tip:Show()
	end

	wipe(hovered)
end


--[[ Frames API ]]--

function MapCanvas:Init(frame)
	if self.Pins[frame] then
		return
	end

	hooksecurefunc(frame, 'OnCanvasScaleChanged', function(f) self:Scale(f) end)
	frame:HookScript('OnShow', function(f) self:Draw(f) end)
	frame:HookScript('OnUpdate', function(f) self:AnchorTip(f) end)
	frame:HookScript('OnHide', function(f) self:Clear(f) end)
	self.Pins[frame] = {}
end

function MapCanvas:Redraw(frame)
	self:Clear(frame)
	self:Draw(frame)
	self:Scale(frame)
end

function MapCanvas:Clear(frame)
	for _, pin in ipairs(self.Pins[frame]) do
		pin:Release()
	end
	wipe(self.Pins[frame])

	if #self.Hovered > 0 then
		wipe(self.Hovered)
		self.Tip:Hide()
		self.lastTipTime = nil
	end
end

function MapCanvas:Draw(frame)
	if Addon.sets and self:Validate(frame) then
		local mapID = frame:GetMapID()
		local index = 1

		if Addon.sets.showSpecies then
			local species = Addon.Maps:GetSpeciesIn(mapID)
			for specie, spots in pairs(species) do
				local specie = Addon.Specie(specie)

				if Addon:Search(specie, Addon.sets.mapSearch) then
					for x, y in gmatch(spots, '(%w%w)(%w%w)') do
						tinsert(self.Pins[frame], Addon.SpeciePin(frame, index, x,y, specie))
						index = index + 1
					end
				end
			end
		end

		if Addon.sets.showStables then
			local stables = Addon.Maps:GetStablesIn(mapID)
			for x, y in gmatch(stables, '(%w%w)(%w%w)') do
				tinsert(self.Pins[frame], Addon.StablePin(frame, index, x,y))
			end
		end

		if Addon.sets.rivalPortraits and GetCVarBool('showTamers') then
			local rivals = Addon.Maps:GetRivalsIn(mapID)
			for rival, spot in pairs(rivals) do
				local rival = Addon.Rival(rival)
				local x, y = spot:match('(%w%w)(%w%w)')

				tinsert(self.Pins[frame], Addon.RivalPin(frame, index, x,y, rival))
				index = index + 1
			end
		end
	end
end

function MapCanvas:Scale(frame)
	local scale = frame:GetGlobalPinScale() / frame:GetCanvasScale()
	for _, pin in ipairs(self.Pins[frame]) do
		pin:SetCanvasScale(scale)
	end
end

function MapCanvas:Validate(frame)
	if frame == WorldMapFrame or (LE_EXPANSION_LEVEL_CURRENT >= LE_EXPANSION_DRAGONFLIGHT and frame == BattlefieldMapFrame) then
		return true
	end

	for provider in pairs(frame.dataProviders) do
		if provider.RefreshAllData == PetTamerDataProviderMixin.RefreshAllData then
			return true
		end
	end
end
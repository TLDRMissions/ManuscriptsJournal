--[[
Copyright 2013-2026 João Cardoso
SecureTabs is distributed under the terms of the GNU General Public License (or the Lesser GPL).
This file is part of SecureTabs.

SecureTabs is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

SecureTabs is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with SecureTabs. If not, see <http://www.gnu.org/licenses/>.
--]]

local Lib, old = LibStub:NewLibrary('SecureTabs-2.0', 20)
if not Lib then
	return
elseif not old then
	hooksecurefunc('PanelTemplates_SetTab', function(panel, id)
		Lib:Update(panel)
	end)
end

Lib.tabs = Lib.tabs or {}
Lib.covers = Lib.covers or {}
Lib.template = (WOW_PROJECT_ID == WOW_PROJECT_MAINLINE or WOW_PROJECT_ID == 18) and 'PanelTabButtonTemplate' or 'CharacterFrameTabButtonTemplate'


--[[ Main API ]]--

function Lib:Add(panel, frame, label)
	local container = self:GetContainer(panel)
	local secureTabs = self.tabs[container] or {}
	local id = #secureTabs

	local tab = CreateFrame('Button', '$parentSecureTab' .. id, panel, self.template)
	tab.Select = function(tab) self:Select(tab) end
	tab:SetScript('OnClick', tab.Select)
	tab:SetText(label)
	tab.frame = frame

	tinsert(secureTabs, tab)
	PanelTemplates_DeselectTab(tab)

	if WOW_PROJECT_ID ~= 18 then
		tab:SetFrameLevel(panel:GetFrameLevel() + 610)
	end

	local cover = self.covers[container] or CreateFrame('Button', '$parentCoverTab', panel, self.template)
	cover:SetScript('OnShow', function() self:Reposition(container) end)
	cover:SetScript('OnClick', function() self:Update(panel) end)
	PanelTemplates_DeselectTab(cover)

	self.tabs[container] = secureTabs
	self.covers[container] = cover
	self:Reposition(container)
	return tab
end

function Lib:Select(tab)
	self:Update(tab:GetParent(), tab)
end


--[[ Advanced Methods ]]--

function Lib:Update(panel, selection)
	local container = self:GetContainer(panel)
	local secureTabs = self.tabs[container]
	if not secureTabs then
		return
	end

	for i, tab in ipairs(secureTabs) do
		local selected = tab == selection
		if selected then
			if tab:IsEnabled() and tab.OnSelect then
				xpcall(tab.OnSelect, CallErrorHandler, tab)
			end
		else
			if not tab:IsEnabled() and tab.OnDeselect then
				xpcall(tab.OnDeselect, CallErrorHandler, tab)
			end
		end

		local frame = tab.frame
		if frame then
			frame:SetShown(selected)

			if selected then
				frame:SetParent(panel)
				frame:EnableMouse(true)
				frame:SetAllPoints(true)
				frame:SetFrameLevel(frame:GetFrameLevel() + 610)
				frame:Raise()

				if frame.CloseButton and panel.CloseButton then
					tab.closeLevel = tab.closeLevel or frame.CloseButton:GetFrameLevel()
					panel.CloseButton:SetFrameLevel(tab.closeLevel + 10)
				end
			elseif tab.closeLevel then
				if panel.CloseButton then
					panel.CloseButton:SetFrameLevel(tab.closeLevel)
				end
				
				tab.closeLevel = nil
			end
		end

		(tab == selection and PanelTemplates_SelectTab or PanelTemplates_DeselectTab)(tab)
	end

	if container.selectedTab then
		local cover = self.covers[container]
		local tab = self:GetTab(container, container.selectedTab)
		if tab then
			local name = tab:GetName()
			local left = tab.LeftActive or _G[name..'LeftDisabled']
			local middle = tab.MiddleActive or _G[name..'MiddleDisabled']
			local right = tab.RightActive or _G[name..'RightDisabled']

			cover:SetShown(selection)
			if left then left:SetShown(not selection) end
			if middle then middle:SetShown(not selection) end
			if right then right:SetShown(not selection) end

			if selection then
				cover:SetParent(tab)
				cover:SetAllPoints(tab)
				cover:SetText(tab:GetText())
				PanelTemplates_TabResize(cover, 0, nil, 36, container.maxTabWidth or 88)
			end
		end
	end

	PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
end

function Lib:Reposition(container)
	local native
	for i = container.numTabs, 1, -1 do
		local tab = self:GetTab(container, i)
		if tab:IsShown() then
			native = tab
			break
		end
	end

	local secureTabs = self.tabs[container]
	for id, tab in ipairs(secureTabs) do
		tab:SetPoint('LEFT', id > 0 and secureTabs[id-1] or native, 'RIGHT', Lib.template == 'PanelTabButtonTemplate' and 3 or -16, 0)
	end
end

function Lib:GetContainer(panel)
	if panel.TabContainer and panel.TabContainer.numTabs and panel.TabContainer.Tabs then
		return panel.TabContainer
	end
	return panel
end

function Lib:GetTab(container, id)
	return container.Tabs and container.Tabs[id] or _G[container:GetName() .. 'Tab' .. id]
end

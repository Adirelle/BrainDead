--[[
BrainDead - when you don't want to think anymore (automated tasks).
Copyright 2010-2026 Adirelle (adirelle@gmail.com)

All rights reserved.
]]

local _, addon = ...
local mod      = addon.WheelCast

------------------------------------------------------------------------------------------------------------------------

do
	local tooltipName = mod.name .. "Tooltip"
	local tooltip = CreateFrame("GameTooltip", tooltipName, UIParent, "SharedTooltipTemplate")
	_G[tooltipName .. "TextLeft1"]:SetFontObject(GameTooltipText)
	_G[tooltipName .. "TextRight1"]:SetFontObject(GameTooltipText)
	tooltip:Hide()

	function tooltip:Reanchor()
		self:SetOwner(UIParent, "ANCHOR_NONE")
		self:ClearAllPoints()
		local db = mod.db.profile.anchor
		self:SetPoint(db.point, UIParent, db.x, db.y)
	end

	tooltip:SetMovable(true)

	local function getAnchorHalf(inf, infVal, sup, supVal, total)
		if infVal < total / 3 then
			return inf, infVal
		elseif supVal > total * 2 / 3 then
			return sup, supVal - total
		else
			return "", (infVal + supVal / 2) - total / 2
		end
	end

	local function getAnchor(self)
		local left, bottom, w, h  = self:GetRect()
		local right, top          = left + w, bottom + h
		local _, _, width, height = UIParent:GetRect()


		local hhalf, x = getAnchorHalf("LEFT", left, "RIGHT", right, width)
		local vhalf, y = getAnchorHalf("BOTTOM", bottom, "TOP", top, height)

		if hhalf == "" and vhalf == "" then
			vhalf = "CENTER"
		end
		mod:Debug("getAnchor", left, right, width, '|', bottom, top, height, "=>", vhalf .. hhalf, x, y)
		return vhalf .. hhalf, x, y
	end

	function tooltip:StopMoving()
		self:StopMovingOrSizing()
		local db = mod.db.profile.anchor
		db.point, db.x, db.y = getAnchor(self)
	end

	tooltip:SetScript("OnHide", function(self)
		if self:IsDragging() then
			self:StopMoving(self)
		end
	end)

	mod.tooltip = tooltip
end

------------------------------------------------------------------------------------------------------------------------

do
	local buttonName = mod.name .. "Button"
	local button = CreateFrame("Button", buttonName, mod.tooltip, "SecureActionButtonTemplate")
	button:RegisterForClicks("AnyDown", "AnyUp")
	button:SetAllPoints(mod.tooltip)

	button:SetScript("PreClick", function(self)
		if InCombatLockdown() then return end
		mod:SetupAction(self)
	end)

	button:SetScript("PostClick", function(self)
		if InCombatLockdown() then return end
		self:Clear()
	end)

	function button:SetManyAttributes(...)
		if InCombatLockdown() or UnitCastingInfo("player") or UnitChannelInfo("player") then
			return false
		end
		for i = 1, select("#", ...), 2 do
			local att, val = select(i, ...)
			self:SetAttribute(att, val)
		end
		return true
	end

	function button:SetSpell(spellID, unitID)
		if not mod:CheckSpell(spellID, unitID) then
			return false
		end
		local spellCooldownInfo = C_Spell.GetSpellCooldown(spellID)
		if not spellCooldownInfo or spellCooldownInfo.isActive or spellCooldownInfo.isOnGCD then
			return false
		end
		return self:SetManyAttributes("type", "spell", "spell", spellID, "unit", unitID or nil)
	end

	function button:SetMacroText(macrotext)
		return self:SetManyAttributes("type", "macro", "macrotext", macrotext)
	end

	function button:Clear()
		self:SetManyAttributes("type", nil, "unit", nil, "bag", nil, "slot", nil, "item", nil, "spell", nil, "macrotext",
			nil)
	end

	button:SetScript("OnShow", function(self)
		if InCombatLockdown() then return end
		SetOverrideBindingClick(self, true, 'MOUSEWHEELUP', buttonName)
		SetOverrideBindingClick(self, true, 'MOUSEWHEELDOWN', buttonName)
	end)

	button:SetScript("OnHide", function(self)
		if InCombatLockdown() then return end
		ClearOverrideBindings(self)
	end)

	button:SetScript("OnDragStart", function()
		mod.tooltip:StartMoving()
	end)

	button:SetScript("OnDragStop", function()
		mod.tooltip:StopMoving()
	end)

	mod.button = button
end

------------------------------------------------------------------------------------------------------------------------

do
	local anchorMod = mod:NewModule("Anchor")
	anchorMod.priority = 510
	anchorMod.uiName = "Move tooltip"
	anchorMod.mounted = true
	anchorMod.stealthed = true

	function anchorMod:OnEnable()
		mod.button:RegisterForDrag("LeftButton")
	end

	function anchorMod:OnDisable()
		mod.button:RegisterForDrag()
	end

	function anchorMod:Update()
		mod:Update(self.moduleName)
	end

	function anchorMod:SetupTooltip(tooltip)
		tooltip:AddLine("Drag to move")
	end

	function anchorMod:SetupAction(_button)
		return true
	end
end

--[[
BrainDead - when you don't want to think anymore (automated tasks).
Copyright 2010-2026 Adirelle (adirelle@gmail.com)

All rights reserved.
]]

local _, addon  = ...

local WheelCast = addon.WheelCast

if WheelCast.playerClass ~= "DRUID" then
	return
end

------------------------------------------------------------------------------------------------------------------------

do
	local findThorns  = WheelCast.NewRankScanner(467, 782, 1075, 8914, 9756, 9910)

	local mod         = WheelCast:NewModule("Thorns", "AceBucket-3.0")
	mod.priority      = 50
	mod.units         = {}
	mod.expectedAuras = {}

	function mod:OnEnable()
		self:RegisterEvent('SPELLS_CHANGED', "Update")
		self:RegisterMessage("WheelCast_Unit_Changed", "ScanUnit")
		self:RegisterBucketEvent({ "UNIT_AURA" }, 0.1, "ScanUnits")

		self:Debug("Enabled")
	end

	function mod:Update(event)
		wipe(self.expectedAuras)
		local thorns = findThorns(self.expectedAuras)
		if not WheelCast.IsSameSpell(thorns, self.thorns) then
			self.findBuff = WheelCast.NewAuraFinder("HELPFUL", self.expectedAuras, 60)
			self.thorns = thorns
			self:Debug("thorns", self.thorns and self.thorns:GetSpellID(), '--', unpack(self.expectedAuras))
		end

		for _, unit in WheelCast:IterateUnits() do
			self:ScanUnit(event, unit)
		end
	end

	local key = mod.name

	function mod:ScanUnits(unitIDs)
		if InCombatLockdown() then return end
		for unitID in pairs(unitIDs) do
			local unit = WheelCast.units[unitID]
			if unit then
				self:ScanUnit(_, unit)
			end
		end
	end

	function mod:RequiresBuff(unit)
		return unit.active and (unit.role == "NONE" or unit.role == "TANK")
	end

	function mod:ScanUnit(_, unit, ...)
		local missing = false
		if self:RequiresBuff(unit) and WheelCast:CheckSpell(self.thorns:GetSpellID(), unit.id) then
			local name, _, _, _, _, expTime = self.findBuff(unit.id)
			if not name then
				missing = true
			elseif expTime and expTime > 0 then
				self:ScheduleUpdate(expTime - 60 - GetTime())
			end
		end
		if missing ~= unit[key] then
			unit[key] = missing
			WheelCast:Update(self.moduleName)
		end
	end

	function mod:SetupTooltip(tooltip)
		for _, unit in WheelCast:IterateUnits() do
			if unit[key] then
				tooltip:AddLine(WheelCast.IconLine(self.thorns:GetSpellTexture(), unit.name))
			end
		end
	end

	function mod:SetupAction(button)
		self:Debug("SetupAction")
		for _, unit in WheelCast:IterateUnits() do
			if unit.active and unit[key] and button:SetSpell(self.thorns:GetSpellID(), unit.id) then
				return
			end
		end
	end
end

------------------------------------------------------------------------------------------------------------------------

do
	local findMark    = WheelCast.NewRankScanner(1126, 5232, 6756, 5234, 8907, 9884, 9885)
	local findGift    = WheelCast.NewRankScanner(21849, 21850)

	local mod         = WheelCast:NewModule("MarkOfTheWild", "AceBucket-3.0")
	mod.priority      = 50
	mod.units         = {}
	mod.expectedAuras = {}

	function mod:OnEnable()
		self:RegisterEvent('SPELLS_CHANGED', "Update")
		self:RegisterMessage("WheelCast_Unit_Changed", "ScanUnit")
		self:RegisterBucketEvent({ "UNIT_AURA" }, 0.1, "ScanUnits")

		self:Debug("Enabled")
	end

	function mod:Update(event)
		wipe(self.expectedAuras)
		local mark = findMark(self.expectedAuras)
		local gift = mark and findGift(self.expectedAuras)
		if not WheelCast.IsSameSpell(mark, self.mark) or not WheelCast.IsSameSpell(gift, self.gift) then
			self.findBuff = WheelCast.NewAuraFinder("HELPFUL", self.expectedAuras, 60)
			self.mark, self.gift = mark, gift
			self:Debug("motw", self.mark and self.mark:GetSpellID(), self.gift and self.gift:GetSpellID(), '--',
				unpack(self.expectedAuras))
		end

		for _, unit in WheelCast:IterateUnits() do
			self:ScanUnit(event, unit)
		end
	end

	local key = mod.name

	function mod:ScanUnits(unitIDs)
		if InCombatLockdown() then return end
		for unitID in pairs(unitIDs) do
			local unit = WheelCast.units[unitID]
			if unit then
				self:ScanUnit(_, unit)
			end
		end
	end

	function mod:TestUnit(unit)
		if not unit.active or not self.mark or not WheelCast:IsSpellInRange(self.mark:GetSpellID(), unit.id) then
			return false
		end
		local name, _, _, _, _, expTime = self.findBuff(unit.id)
		if expTime and expTime > 0 then
			self:ScheduleUpdate(expTime - 60 - GetTime())
		end
		return not name
	end

	function mod:ScanUnit(_, unit)
		local missing = self:TestUnit(unit)
		if missing ~= unit[key] then
			unit[key] = missing
			WheelCast:Update(self.moduleName)
		end
	end

	function mod:SetupTooltip(tooltip)
		for _, unit in WheelCast:IterateUnits() do
			if unit[key] then
				tooltip:AddLine(WheelCast.IconLine(self.mark:GetSpellTexture(), unit.name))
			end
		end
	end

	function mod:SetupAction(button)
		self:Debug("SetupAction")
		local count, last = 0, nil
		for _, unit in WheelCast:IterateUnits() do
			if unit.active and unit[key] and button:SetSpell(self.mark:GetSpellID(), unit.id) then
				last, count = unit, count + 1
			end
		end
		if count > 3 and self.gift then
			button:SetSpell(self.gift:GetSpellID(), last.id)
		end
		return count > 0
	end
end

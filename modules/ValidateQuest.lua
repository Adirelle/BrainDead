--[[
BrainDead - when you don't want to think anymore (automated tasks).
Copyright 2010-2026 Adirelle (adirelle@gmail.com)

All rights reserved.
]]

local _, addon = ...

local mod = addon:NewModule('ValidateQuest')
mod.uiName = "Turn in repeatable quests"

function mod:OnInitialize()
	self.db = self:RegisterDatabase({
		profile = {
			quests = {
				['*'] = false,
				[7342] = true,
			}
		}
	})

	self:Debug('Initialized')
end

function mod:OnEnable()
	self:RegisterEvent('GOSSIP_SHOW')
	self:RegisterEvent('QUEST_PROGRESS')
	self:RegisterEvent('QUEST_COMPLETE')
	self:RegisterEvent('QUEST_TURNED_IN', 'Debug')
	self:Debug('Enabled')
end

function mod:AutoTurnIn(questID)
	return questID and self.db.profile.quests[questID] or false
end

function mod:AddQuest(questID)
	if self.db.profile.quests[questID] then
		return
	end
	self:Feedback("Adding quest", C_QuestLog.GetTitleForQuestID(questID))
	self.db.profile.quests[questID] = true
end

function mod:GOSSIP_SHOW()
	for _, quest in ipairs(C_GossipInfo.GetActiveQuests()) do
		if quest.isComplete and self:AutoTurnIn(quest.questID) then
			C_GossipInfo.SelectActiveQuest(quest.questID)
			return
		end
	end
end

function mod:QUEST_PROGRESS()
	local questID = GetQuestID()
	self:Debug('QUEST_PROGRESS', questID, "completable:", IsQuestCompletable(), "auto:", self:AutoTurnIn(questID))
	if IsQuestCompletable() and self:AutoTurnIn(questID) then
		CompleteQuest()
	elseif IsShiftKeyDown() then
		self:AddQuest(questID)
	end
end

function mod:QUEST_COMPLETE()
	local questID = GetQuestID()
	self:Debug('QUEST_COMPLETE', questID, "auto:", self:AutoTurnIn(questID), "numRewards:", GetNumQuestChoices())
	if self:AutoTurnIn(questID) and GetNumQuestChoices() <= 1 then
		GetQuestReward(1)
	elseif IsShiftKeyDown() then
		self:AddQuest(questID)
	end
end

function mod:GetOptions()
	local entries = {}
	return {
		name = 'Quests to turn in automatically',
		type = 'multiselect',
		get = function(_, questID) return self.db.profile.quests[questID] end,
		set = function(_, questID, enabled) self.db.profile.quests[questID] = enabled end,
		values = function()
			wipe(entries)
			for questID in pairs(self.db.profile.quests) do
				entries[questID] = C_QuestLog.GetTitleForQuestID(questID)
			end
			return entries
		end,
		width = "double",
		order = 10,
	}
end

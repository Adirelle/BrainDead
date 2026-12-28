--[[
BrainDead - when you don't want to think anymore (automated tasks).
Copyright 2010-2026 Adirelle (adirelle@gmail.com)

All rights reserved.
]]

local _, addon = ...

local mod = addon:NewModule('ValidateQuest')
mod.uiName = "Turn in repeatable quests"

function mod:OnEnable()
	self:RegisterEvent('GOSSIP_SHOW')
	self:RegisterEvent('QUEST_PROGRESS')
	self:RegisterEvent('QUEST_COMPLETE')
	self:RegisterEvent('QUEST_TURNED_IN', 'Debug')
	self:Debug('Enabled')
end

local isRepeatableQuest
do
	local repeatableQuests = {
		[7342] = true,
	}
	local IsRepeatableQuest = C_QuestLog.IsRepeatableQuest
	function isRepeatableQuest(questID)
		return questID and (repeatableQuests[questID] or IsRepeatableQuest(questID))
	end
end

function mod:GOSSIP_SHOW()
	local avail = C_GossipInfo.GetAvailableQuests()
	self:Debug('available quests', #avail, '--', avail[1] and avail[1].title, avail[1] and avail[1].repeatable)

	local active = C_GossipInfo.GetActiveQuests()
	local option = #active == 1 and active[1]
	self:Debug('active quest', #active, active, '#', option and option.title, option and option.repeatable,
		option and option.isComplete)
	if not option or not option.repeatable then -- or not option.isComplete then
		return
	end
	C_GossipInfo.SelectActiveQuest(option.questID)
end

-- function mod:QUEST_GREETING()
-- 	self:Debug('QUEST_GREETING', IsQuestCompletable())
-- end

function mod:QUEST_PROGRESS()
	local questID = GetQuestID()
	self:Debug('QUEST_PROGRESS', questID, IsQuestCompletable(), isRepeatableQuest(questID))
	if IsQuestCompletable() and isRepeatableQuest(questID) then
		CompleteQuest()
	end
end

function mod:QUEST_COMPLETE()
	local questID = GetQuestID()
	self:Debug('QUEST_COMPLETE', questID,
		isRepeatableQuest(questID), GetNumQuestChoices())
	if isRepeatableQuest(questID) and GetNumQuestChoices() <= 1 then
		GetQuestReward(1)
	end
end

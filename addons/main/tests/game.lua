local ADDON, Addon = ...
local Tests = WoWUnit and WoWUnit(ADDON .. '.Game')
if not Tests then return end

local C = LibStub('C_Everywhere')

function Tests:C_Miscellaneous()
	C.Timer.After(0, nop)
	C.Map.GetMapInfo(0)
	C.QuestLog.IsQuestFlaggedCompleted(0)
	C.DateAndTime.GetCurrentCalendarTime()

	C.CurrencyInfo.GetCurrencyInfo(0)
	if C.CurrencyInfo.GetCurrencyLink then
		C.CurrencyInfo.GetCurrencyLink(0, 0)
	end
end

function Tests:C_PetJournal()
	C.PetJournal.GetNumPetSources()
	C.PetJournal.GetPetLoadOutInfo(1)
	C.PetJournal.GetPetInfoByPetID('BattlePet-0-000000000000')
end

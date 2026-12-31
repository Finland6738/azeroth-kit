-- The domains of the mock client: what a test takes only when it needs it, with Mock.Use("guild"). Each domain is one file of
-- domains/; here is only what it adds: the names, as full paths, and the events. It says who to take when one of them is read without it.
--
-- Only what two addons or more use is here (docs/mock-on-accord.md has what only one uses). Tests/test_mock_take.lua fails
-- when a file adds a name that is not listed, or does not add one that is.
return {
	units = {
		names = [[UnitGUID UnitExists UnitIsUnit UnitLevel UnitClass UnitRace UnitFactionGroup UnitHealth UnitHealthMax
			UnitGetTotalAbsorbs UnitIsBossMob UnitHealthMissing UnitHealthPercent UnitInRange UnitDistanceSquared UnitIsVisible
			UnitGetIncomingHeals UnitIsConnected UnitCanAssist UnitPlayerOrPetInParty UnitPlayerOrPetInRaid
			C_CurveUtil.CreateColorCurve
			C_StringUtil.TruncateWhenZero C_StringUtil.WrapString
			UnitAffectingCombat UnitCanAttack UnitClassification UnitCreatureType UnitIsDead UnitIsDeadOrGhost UnitIsGhost
			UnitIsTapDenied UnitIsAFK UnitOnTaxi UnitPlayerControlled UnitPosition UnitReaction UnitThreatSituation
			UnitQuestTrivialLevelRange RAID_CLASS_COLORS C_ClassColor.GetClassColor C_Secrets.ShouldUnitIdentityBeSecret]],
		events = [[UNIT_HEALTH UNIT_LEVEL UNIT_NAME_UPDATE UNIT_COMBAT UNIT_DIED PARTY_KILL UPDATE_MOUSEOVER_UNIT
			NAME_PLATE_UNIT_ADDED NAME_PLATE_UNIT_REMOVED PLAYER_ALIVE PLAYER_DEAD PLAYER_UNGHOST PLAYER_FLAGS_CHANGED
			PLAYER_UPDATE_RESTING PLAYER_ENTER_COMBAT UNIT_ABSORB_AMOUNT_CHANGED UNIT_IN_RANGE_UPDATE UNIT_DISTANCE_CHECK_UPDATE
			UNIT_HEAL_PREDICTION UNIT_CONNECTION UNIT_FLAGS UNIT_PHASE UNIT_MAXHEALTH UNIT_MAXPOWER UNIT_POWER_UPDATE
			UNIT_DISPLAYPOWER UNIT_FACTION UNIT_CLASSIFICATION_CHANGED]],
	},
	group = {
		names = [[IsInGroup IsInRaid GetNumGroupMembers GetNumSubgroupMembers GetRaidRosterInfo UnitGroupRolesAssigned UnitInRaid
			UnitIsGroupAssistant UnitIsGroupLeader IsInInstance GetInstanceInfo]],
		events = [[BOSS_KILL INSTANCE_ENCOUNTER_ENGAGE_UNIT READY_CHECK]],
	},
	chat = {
		names = [[C_ChatInfo.RegisterAddonMessagePrefix C_ChatInfo.SendAddonMessage C_ChatInfo.InChatMessagingLockdown
			C_ChatInfo.AreOutgoingAddonChatMessagesRestricted C_ChatInfo.SendChatMessage SendChatMessage SlashCmdList
			DEFAULT_CHAT_FRAME ChatFrame1 ChatEdit_InsertLink Enum.SendAddonMessageResult Enum.RegisterAddonMessagePrefixResult]],
		events = [[CHAT_MSG_LOOT CHAT_MSG_COMBAT_FACTION_CHANGE CHAT_MSG_WHISPER_INFORM]],
	},
	guild = {
		names = [[IsInGuild GetGuildInfo GetGuildRosterInfo GetNumGuildMembers IsGuildLeader GuildControlGetNumRanks
			GuildControlGetRankName C_GuildInfo.CanEditOfficerNote C_GuildInfo.GuildControlGetRankFlags C_GuildInfo.GuildRoster
			C_GuildInfo.IsGuildOfficer C_Club.GetClubInfo C_Club.GetGuildClubId UnitIsInMyGuild]],
	},
	items = {
		names = [[C_Item.GetItemInfo C_Item.GetItemInfoInstant C_Item.GetItemQualityByID C_Item.IsItemDataCachedByID
			C_Item.RequestLoadItemDataByID GetInventoryItemLink GetLootSlotLink GetNumLootItems GetLootSourceInfo
			GetTradePlayerItemLink GetTradeTargetItemLink BuyMerchantItem RepairAllItems C_Container.UseContainerItem
			LOOT_ITEM_SELF LOOT_ITEM_SELF_MULTIPLE LOOT_ITEM_PUSHED_SELF LOOT_ITEM_PUSHED_SELF_MULTIPLE]],
		events = [[MERCHANT_SHOW MERCHANT_CLOSED TRADE_SHOW TRADE_CLOSED TRADE_ACCEPT_UPDATE BANKFRAME_OPENED BANKFRAME_CLOSED]],
	},
	spells = {
		names = [[C_Spell.GetSpellName C_Spell.GetSpellInfo C_Spell.GetSpellTexture C_Secrets.ShouldAurasBeSecret
			C_UnitAuras.GetAuraDataByIndex UnitCastingInfo UnitChannelInfo UnitCastingDuration UnitChannelDuration
			C_DurationUtil.CreateDuration C_DurationUtil.CreateDurationTextBinding C_StringUtil.CreateNumericRuleFormatter
			Enum.StatusBarTimerDirection Enum.CustomAuraButtonDispelTypeTextureStyle AnchorUtil]],
		events = [[UNIT_SPELLCAST_SENT UNIT_SPELLCAST_START UNIT_SPELLCAST_SUCCEEDED UNIT_SPELLCAST_STOP UNIT_SPELLCAST_FAILED
			UNIT_SPELLCAST_INTERRUPTED UNIT_SPELLCAST_DELAYED UNIT_SPELLCAST_CHANNEL_START UNIT_SPELLCAST_CHANNEL_UPDATE
			UNIT_SPELLCAST_CHANNEL_STOP UNIT_SPELLCAST_INTERRUPTIBLE UNIT_SPELLCAST_NOT_INTERRUPTIBLE PLAYER_FOCUS_CHANGED
			SPELL_UPDATE_COOLDOWN UNIT_AURA ADDON_RESTRICTION_STATE_CHANGED]],
	},
	secure = {
		names = [[RegisterUnitWatch UnregisterUnitWatch]],
		events = [[EDIT_MODE_LAYOUTS_UPDATED]],
	},
	encoding = {
		names = [[C_EncodingUtil.SerializeCBOR C_EncodingUtil.DeserializeCBOR C_EncodingUtil.CompressString
			C_EncodingUtil.DecompressString C_EncodingUtil.EncodeBase64 C_EncodingUtil.DecodeBase64
			Enum.CompressionMethod Enum.CompressionLevel]],
	},
}

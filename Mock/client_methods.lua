-- Part 7: the names of the methods the client has, for each type of its widgets. Data only, no behaviour.
--
-- Source: the documentation in Blizzard's interface code, 1.60.1 build 71619 (docs/client-facts.md), folder
-- Blizzard_APIDocumentationGenerated, files Simple*API and FrameAPI*; SimpleHTML from SimpleHTMLAPI; ScrollingMessageFrame from
-- the functions of its mixin; the tooltip adds the C methods the documentation does not list.
--
-- objects.lua uses it to tell three cases apart when a method is asked: the mock client has it; the client has it and the mock
-- client does not (an error); the client does not have it on this type (nil, as in the game).
local Mock, G, H = ...
local lua = H.lua

local names = {
	Object = [[ClearParentKey GetDebugName GetParent GetParentKey SetParentKey
		AddAccessRestrictions AddForbiddenAspects AddSecretAspect CanBeAccessedInContext GetAccessRestrictions GetForbiddenAspects
		GetInheritableForbiddenAspects GetName GetObjectTable GetObjectType HasAccessConstraints HasAnyAccessRestrictions
		HasAnyForbiddenAspects HasAnySecretAspect HasSecretAspect HasSecretValues IsForbidden IsObjectType
		IsPreventingSecretValues SetForbidden SetToDefaults]],
	ScriptRegion = [[CanChangeProtectedState CanPropagateMouseClicks CanPropagateMouseMotion ClearScripts CollapsesLayout
		EnableMouse EnableMouseMotion EnableMouseWheel FocusEnter FocusExit GetBottom GetCenter GetHeight GetLeft GetRect GetRight
		GetRoundLayoutToNearestPixel GetScaledRect GetScript GetSize GetSourceLocation GetTop GetWidth HasScript Hide HookScript
		Intersects IsAnchoringRestricted IsAnchoringSecret IsCollapsed IsDragging IsMouseClickEnabled IsMouseEnabled
		IsMouseMotionEnabled IsMouseMotionFocus IsMouseOver IsMouseWheelEnabled IsProtected IsRectValid IsShown IsVisible
		MouseDown MouseUp SetCollapsesLayout SetMouseClickEnabled SetMouseMotionEnabled SetParent SetPassThroughButtons
		SetPropagateMouseClicks SetPropagateMouseMotion SetRoundLayoutToNearestPixel SetScript SetShown ShouldButtonPassThrough Show
		AdjustPointsOffset ClearAllPoints ClearPoint ClearPointsOffset GetNumPoints GetPoint GetPointByName SetAllPoints SetHeight
		SetPoint SetPointsOffset SetSize SetWidth]],
	Region = [[GetAlpha GetDrawLayer GetEffectiveScale GetScale GetVertexColor IsIgnoringParentAlpha IsIgnoringParentScale
		IsObjectLoaded SetAlpha SetAlphaFromBoolean SetDrawLayer SetIgnoreParentAlpha SetIgnoreParentScale SetScale SetVertexColor
		SetVertexColorFromBoolean]],
	Animatable = [[CreateAnimationGroup GetAnimationGroups StopAnimating]],
	Frame = [[AbortDrag AddRoleset CanChangeAttribute ClearAlphaGradient ClearAttribute ClearAttributes CreateFontString CreateLine
		CreateMaskTexture CreateTexture CreateVectorGraphics DesaturateHierarchy DisableDrawLayer DoesClipChildren
		DoesHyperlinkPropagateToParent EnableDrawLayer EnableGamePadButton EnableGamePadStick EnableKeyboard ExecuteAttribute
		GetAlpha GetAttribute GetBoundsRect GetChildren GetClampRectInsets GetDontSavePosition GetEffectiveAlpha GetEffectiveScale
		GetEffectivelyFlattensRenderLayers GetFlattensRenderLayers GetFrameLevel GetFrameStrata GetHighestFrameLevel
		GetHitRectInsets GetHyperlinksEnabled GetID GetNumChildren GetNumRegions GetOnUpdateMode GetPropagateKeyboardInput
		GetRaisedFrameLevel GetRegions GetResizeBounds GetRolesetNames GetScale GetWindow HasAlphaGradient HasFixedFrameLevel
		HasFixedFrameStrata InterceptStartDrag IsClampedToScreen IsDrawLayerEnabled IsEventRegistered IsFrameBuffer
		IsGamePadButtonEnabled IsGamePadStickEnabled IsHighlightLocked IsIgnoringChildrenForBounds IsKeyboardEnabled IsMovable
		IsResizable IsRolesetFiltered IsToplevel IsUserPlaced IsUsingParentLevel LockHighlight Lower Raise RegisterAllEvents
		RegisterEvent RegisterEventCallback RegisterForDrag RegisterUnitEvent RegisterUnitEventCallback RemoveRoleset
		ResizeToBoundsRect RotateTextures SetAlphaGradient SetAttribute SetAttributeNoHandler SetClampRectInsets SetClampedToScreen
		SetClipsChildren SetDontSavePosition SetDrawLayerEnabled SetFixedFrameLevel SetFixedFrameStrata SetFlattensRenderLayers
		SetFrameLevel SetFrameStrata SetHighlightLocked SetHitRectInsets SetHyperlinkPropagateToParent SetHyperlinksEnabled SetID
		SetIgnoringChildrenForBounds SetIsFrameBuffer SetMovable SetOnUpdateMode SetPropagateKeyboardInput SetResizable
		SetResizeBounds SetRolesets SetToplevel SetUserPlaced SetUsingParentLevel SetWindow StartMoving StartSizing
		StopMovingOrSizing UnlockHighlight UnregisterAllEvents UnregisterEvent]],
	TextureBase = [[ClearRadialProgressBar ClearSVG ClearTextureSlice ClearVertexOffsets GetAtlas GetBlendMode GetDesaturation
		GetHorizTile GetRadialProgressBarEndOffset GetRadialProgressBarFeather GetRadialProgressBarPercent
		GetRadialProgressBarReverse GetRadialProgressBarStartOffset GetRotation GetTexCoord GetTexelSnappingBias GetTexture
		GetTextureFileID GetTextureFilePath GetTextureSliceMargins GetTextureSliceMode GetVertTile GetVertexOffset
		IsBlockingLoadRequested IsDesaturated IsSnappingToPixelGrid ResetTexCoord SetAtlas SetBlendMode SetBlockingLoadsRequested
		SetColorTexture SetDesaturated SetDesaturation SetGradient SetHorizTile SetMask SetRadialProgressBarEndOffset
		SetRadialProgressBarFeather SetRadialProgressBarPercent SetRadialProgressBarReverse SetRadialProgressBarStartOffset
		SetRotation SetSVG SetSnapToPixelGrid SetSpriteSheetCell SetTexCoord SetTexelSnappingBias SetTexture SetTextureSliceMargins
		SetTextureSliceMode SetVertTile SetVertexOffset AddMaskTexture GetMaskTexture GetNumMaskTextures RemoveMaskTexture]],
	Line = [[GetEndPoint GetHitRectThickness GetStartPoint GetThickness SetEndPoint SetHitRectThickness SetStartPoint SetThickness]],
	FontString = [[CalculateScreenAreaFromCharacterSpan CanNonSpaceWrap CanWordWrap ClearAlphaGradient ClearText
		FindCharacterIndexAtCoordinate GetAlphaGradient GetFieldSize GetFont GetFontHeight GetFontObject GetIndentedWordWrap
		GetJustifyH GetJustifyV GetLineHeight GetMaxLines GetNumLines GetRotation GetScaleAnimationMode GetShadowColor
		GetShadowOffset GetSmoothScaling GetSpacing GetStringHeight GetStringWidth GetText GetTextColor GetTextScale
		GetUnboundedStringWidth GetUnboundedStringWidthForText GetWrappedWidth IsTruncated OnColorsUpdated SetAlphaGradient
		SetDesaturateEmbeddedTextures SetFixedColor SetFont SetFontHeight SetFontObject SetFormattedText SetIndentedWordWrap
		SetJustifyH SetJustifyV SetMaxLines SetNonSpaceWrap SetRotation SetScaleAnimationMode SetShadowColor SetShadowOffset
		SetSmoothScaling SetSpacing SetText SetTextColor SetTextHeight SetTextScale SetTextToFit SetWordWrap]],
	Font = [[CopyFontObject GetAlpha GetFont GetFontHeight GetFontObject GetFontObjectForAlphabet GetIndentedWordWrap GetJustifyH
		GetJustifyV GetName GetObjectType GetShadowColor GetShadowOffset GetSpacing GetTextColor IsForbidden IsObjectType SetAlpha
		SetFont SetFontHeight SetFontObject SetIndentedWordWrap SetJustifyH SetJustifyV SetShadowColor SetShadowOffset SetSpacing
		SetTextColor]],
	Button = [[ClearDisabledTexture ClearHighlightTexture ClearNormalTexture ClearPushedTexture Click Disable Enable GetButtonState
		GetDisabledFontObject GetDisabledTexture GetFontString GetHighlightFontObject GetHighlightTexture
		GetMotionScriptsWhileDisabled GetNormalFontObject GetNormalTexture GetPushedTextOffset GetPushedTexture GetText
		GetTextHeight GetTextWidth IsEnabled RegisterForClicks RegisterForMouse SetButtonState SetDisabledAtlas
		SetDisabledFontObject SetDisabledTexture SetEnabled SetFontString SetFormattedText SetHighlightAtlas SetHighlightFontObject
		SetHighlightTexture SetMotionScriptsWhileDisabled SetNormalAtlas SetNormalFontObject SetNormalTexture SetPushedAtlas
		SetPushedTextOffset SetPushedTexture SetText]],
	CheckButton = [[GetChecked GetCheckedTexture GetDisabledCheckedTexture SetChecked SetCheckedTexture SetDisabledCheckedTexture]],
	EditBox = [[AddHistoryLine ClearFocus ClearHighlightText ClearHistory Disable Enable GetAltArrowKeyMode GetBlinkSpeed
		GetCursorPosition GetDisplayText GetFont GetFontObject GetHighlightColor GetHistoryLines GetIndentedWordWrap
		GetInputLanguage GetJustifyH GetJustifyV GetMaxBytes GetMaxLetters GetNumLetters GetNumLines GetNumber GetShadowColor
		GetShadowOffset GetSpacing GetText GetTextColor GetTextInsets GetUTF8CursorPosition GetVisibleTextByteLimit HasFocus
		HasText HighlightText Insert IsAlphabeticOnly IsAutoFocus IsCountInvisibleLetters IsEnabled IsInIMECompositionMode
		IsMultiLine IsNumeric IsNumericFullRange IsPassword IsSecureText ResetInputMode SetAlphabeticOnly SetAltArrowKeyMode
		SetAutoFocus SetBlinkSpeed SetCountInvisibleLetters SetCursorPosition SetEnabled SetFocus SetFont SetFontObject
		SetHighlightColor SetHistoryLines SetIndentedWordWrap SetJustifyH SetJustifyV SetMaxBytes SetMaxLetters SetMultiLine
		SetNumber SetNumeric SetNumericFullRange SetPassword SetSecureText SetSecurityDisablePaste SetSecurityDisableSetText
		SetShadowColor SetShadowOffset SetSpacing SetText SetTextColor SetTextInsets SetVisibleTextByteLimit ToggleInputLanguage]],
	Slider = [[Disable Enable GetMinMaxValues GetObeyStepOnDrag GetOrientation GetStepsPerPage GetThumbTexture GetValue GetValueStep
		IsDraggingThumb IsEnabled SetEnabled SetMinMaxValues SetObeyStepOnDrag SetOrientation SetStepsPerPage SetThumbTexture
		SetValue SetValueStep]],
	StatusBar = [[GetFillStyle GetInterpolatedValue GetMinMaxValues GetOrientation GetRenderMode GetReverseFill GetRotatesTexture
		GetStatusBarColor GetStatusBarDesaturation GetStatusBarTexture GetTimerDuration GetValue IsInterpolating
		IsStatusBarDesaturated SetColorFill SetFillStyle SetMinMaxValues SetOrientation SetRenderMode SetReverseFill
		SetRotatesTexture SetStatusBarColor SetStatusBarDesaturated SetStatusBarDesaturation SetStatusBarTexture SetTimerDuration
		SetToTargetValue SetValue]],
	ScrollFrame = [[GetHorizontalScroll GetHorizontalScrollRange GetScrollChild GetVerticalScroll GetVerticalScrollRange
		SetHorizontalScroll SetScrollChild SetVerticalScroll UpdateScrollChildRect]],
	SimpleHTML = [[GetContentHeight GetFont GetFontObject GetHyperlinkFormat GetIndentedWordWrap GetJustifyH GetJustifyV
		GetShadowColor GetShadowOffset GetSpacing GetTextColor GetTextData SetFont SetFontObject SetHyperlinkFormat
		SetIndentedWordWrap SetJustifyH SetJustifyV SetShadowColor SetShadowOffset SetSpacing SetText SetTextColor]],
	ScrollingMessageFrame = [[AddMessage BackFillMessage GetNumMessages GetMessageInfo ForEachMessage RemoveMessagesByPredicate
		AdjustMessageColors TransformMessages SetScrollAllowed IsScrollAllowed ScrollByAmount ScrollUp ScrollDown PageUp PageDown
		ScrollToTop ScrollToBottom SetScrollOffset GetScrollOffset GetMaxScrollRange GetNumVisibleLines AtTop AtBottom SetMaxLines
		GetMaxLines SetFading GetFading SetTimeVisible GetTimeVisible SetFadeDuration GetFadeDuration Clear SetInsertMode
		GetInsertMode SetTextCopyable IsTextCopyable SetFont SetFontObject GetFontObject SetJustifyH SetJustifyV SetTextColor
		SetShadowColor SetShadowOffset SetSpacing]],
	Cooldown = [[Clear GetCooldownDisplayDuration GetCooldownDuration GetCooldownTimes GetCountdownFontString GetDrawBling
		GetDrawEdge GetDrawSwipe GetReverse GetRotation IsPaused Pause Resume SetBlingTexture SetCooldown SetCooldownDuration
		SetCooldownFromDurationObject SetCooldownFromExpirationTime SetCooldownUNIX SetCountdownFont SetDrawBling SetDrawEdge
		SetDrawSwipe SetEdgeColor SetEdgeScale SetEdgeTexture SetHideCountdownNumbers SetPaused SetReverse SetRotation SetSwipeColor
		SetSwipeTexture SetTexCoordRange SetUseCircularEdge]],
	-- those of the mixins of the two, Blizzard_CustomAuraContainer.lua and Blizzard_CustomAuraButton.lua, that the mock client has or the kit may want
	AuraContainer = [[SetEnabled IsEnabled SetUnit GetUnit UpdateAllAuras AddAuraGroup HasAuraGroup GetAuraGroupFrame GetAuraGroupFrameCount
		SetAuraGroupEnabled SetAuraGroupFilterString SetAuraGroupMaxFrameCount SetAuraGroupCandidateFilters SetAuraGroupSortMethod
		SetAuraGroupLayout SetFlowLayoutAnchorPoint SetFlowLayoutGrowthDirection SetFlowLayoutPadding SetFlowLayoutMaximumLineSize]],
	AuraButton = [[SetIcon AddDispelTypeTexture ClearDispelTypeTextures SetDurationCooldown SetApplicationCount]],
	GameTooltip = [[AddFontStrings ClearPadding GetLeftLine GetMinimumWidth GetPadding GetRightLine SetMinimumWidth SetPadding
		SetText AddDoubleLine AddLine AddTexture ClearLines FadeOut GetItem GetOwner GetSpell GetUnit IsOwned NumLines
		SetAnchorType SetHyperlink SetItemByID SetOwner SetSpellByID SetUnit]],
	AnimationGroup = [[CreateAnimation Finish GetAnimationSpeedMultiplier GetAnimations GetDuration GetElapsed GetLoopState
		GetLooping GetProgress GetScript HasScript HookScript IsDone IsPaused IsPendingFinish IsPlaying IsReverse
		IsSetToFinalAlpha Pause Play RemoveAnimations Restart SetAnimationSpeedMultiplier SetLooping SetPlaying SetScript
		SetToFinalAlpha Stop]],
	Animation = [[GetDuration GetElapsed GetEndDelay GetOrder GetProgress GetRegionParent GetScript GetSmoothProgress GetSmoothing
		GetStartDelay GetTarget HasScript HookScript IsDelaying IsDone IsPaused IsPlaying IsStopped Pause Play Restart SetChildKey
		SetDuration SetEndDelay SetOrder SetParent SetPlaying SetScript SetSmoothProgress SetSmoothing SetStartDelay SetTarget
		SetTargetKey SetTargetName SetTargetParent Stop]],
	Alpha = [[GetFromAlpha GetToAlpha SetFromAlpha SetToAlpha]],
	Translation = [[GetOffset SetOffset]],
	Rotation = [[GetDegrees GetOrigin GetRadians SetDegrees SetOrigin SetRadians]],
	Scale = [[GetOrigin GetScale GetScaleFrom GetScaleTo SetOrigin SetScale SetScaleFrom SetScaleTo]],
}

local out = {}
for kind, text in lua.pairs(names) do
	local list = {}
	for name in lua.string.gmatch(text, "%S+") do list[name] = true end
	out[kind] = list
end
Mock.clientMethods = out

-- client: both
-- (3.0.9.20, the owner: "probably can make the same options change for the other stuff too ... any other on screen
-- thing that can show an options") Settings Button (Always / On Mouseover / Never) on every on-screen frame with
-- one: Totem Range, Raid Cooldowns, Raid Coverage (WoW: Forever), each pop-out (Totem Coverage: its own test).
-- Never set: each frame's old rule. Raid Coverage's button and right-click opened nothing before: a panel now.
local SP = ShamanPower
local o = SP.opt
if not SP.ApplySettingsButton then skip("no Settings Button here") end

checkEq("unset, old rule hover", SP:SettingsButtonMode(nil, "hover"), "hover")
checkEq("unset, old rule never", SP:SettingsButtonMode(nil, "never"), "never")
checkEq("a pick wins over the old rule", SP:SettingsButtonMode("always", "never"), "always")
checkEq("junk: the old rule", SP:SettingsButtonMode("bogus", "hover"), "hover")

local function settingsOpen()
	local p = _G.ShamanPowerFrameSettings
	return p ~= nil and p:IsShown()
end
local function closeSettings() local p = _G.ShamanPowerFrameSettings; if p then p:Hide() end end

-- Totem Range
if SP.CreateSPRangeFrame and SP.SPRangeSettingsButton then
	o.rangeTracker = o.rangeTracker or {}
	local rt = o.rangeTracker
	local keepB, keepS = rt.hideBorder, rt.settingsBtn
	local f = SP.spRangeFrame or SP:CreateSPRangeFrame()
	if f then
		f:Show()
		rt.hideBorder, rt.settingsBtn = nil, nil
		SP:UpdateSPRangeBorder()
		checkEq("Totem Range: unset with the border: Always", SP:SPRangeSettingsButton(), "always")
		check("Totem Range: on screen", f.settingsBtn:IsShown())
		rt.hideBorder = true
		checkEq("Totem Range: unset, no border: On Mouseover, as before", SP:SPRangeSettingsButton(), "hover")
		rt.hideBorder = nil
		rt.settingsBtn = "never"
		SP:UpdateSPRangeBorder()
		check("Totem Range: Never hides it", not f.settingsBtn:IsShown())
		closeSettings()
		f:GetScript("OnMouseUp")(f, "RightButton")
		check("Totem Range: Never, right-click opens its settings", settingsOpen())
		closeSettings()
		rt.settingsBtn = "always"
		SP:UpdateSPRangeBorder()
		check("Totem Range: Always shows it", f.settingsBtn:IsShown())
		rt.hideBorder, rt.settingsBtn = keepB, keepS
		SP:UpdateSPRangeBorder()
		f:Hide()
	end
end

-- Raid Cooldowns
if SP.CreateCallerButtonFrame and SP.RaidCDSettingsButton then
	local keepH, keepS = o.raidCDButtonHideFrame, o.raidCDSettingsBtn
	local f = SP:CreateCallerButtonFrame()
	f:Show()
	o.raidCDButtonHideFrame, o.raidCDSettingsBtn = false, nil
	SP:UpdateCallerButtonFrameStyle()
	checkEq("Raid Cooldowns: unset with the panel: Always", SP:RaidCDSettingsButton(), "always")
	check("Raid Cooldowns: on screen", f.cogBtn:IsShown())
	o.raidCDButtonHideFrame = true
	checkEq("Raid Cooldowns: unset, icons only: On Mouseover, as before", SP:RaidCDSettingsButton(), "hover")
	o.raidCDButtonHideFrame = false
	o.raidCDSettingsBtn = "never"
	SP:UpdateCallerButtonFrameStyle()
	check("Raid Cooldowns: Never hides it", not f.cogBtn:IsShown())
	closeSettings()
	f:GetScript("OnMouseUp")(f, "RightButton")
	check("Raid Cooldowns: Never, right-click opens its settings", settingsOpen())
	closeSettings()
	-- the settings preview hid the button and never gave it back: now back as set
	o.raidCDSettingsBtn = "always"
	SP:UpdateCallerButtonFrameStyle()
	if SP.RaidCDDemo then
		SP:RaidCDDemo(true); SP:RaidCDDemo(false)
		check("Raid Cooldowns: Always, back after the settings preview", f.cogBtn:IsShown())
	end
	o.raidCDButtonHideFrame, o.raidCDSettingsBtn = keepH, keepS
	SP:UpdateCallerButtonFrameStyle()
end

-- Raid Coverage (WoW: Forever)
if SP.CreateRaidCoverageFrame and SP.RaidCoverageSettingsButton then
	local ro = SP:RaidCoverageOpts()
	local keepB, keepS = ro.hideBorder, ro.settingsBtn
	local f = SP:CreateRaidCoverageFrame()
	ro.hideBorder, ro.settingsBtn = nil, nil
	checkEq("Raid Coverage: unset with the background: Always", SP:RaidCoverageSettingsButton(), "always")
	ro.hideBorder = true
	checkEq("Raid Coverage: unset, no background: Never, as before", SP:RaidCoverageSettingsButton(), "never")
	ro.hideBorder = nil
	closeSettings()
	SP:OpenFrameSettings("raidcoverage", f)
	check("Raid Coverage: its settings button opens a panel now", settingsOpen())
	closeSettings()
	ro.settingsBtn = "never"
	SP:RaidCoverageDemo(true); SP:RaidCoverageDemo(false)
	check("Raid Coverage: Never, hidden after the settings preview", not f.settingsBtn:IsShown())
	f:GetScript("OnMouseUp")(f, "RightButton")
	check("Raid Coverage: Never, right-click opens its settings", settingsOpen())
	closeSettings()
	ro.hideBorder, ro.settingsBtn = keepB, keepS
end

-- a pop-out (its own setting, as its Hide Background and Border is)
if SP.PopOutSettingsButton then
	o.poppedOutSettings = o.poppedOutSettings or {}
	local key = "ci_settings_button"
	o.poppedOutSettings[key] = { hideFrame = true }
	checkEq("pop-out: unset, no frame: On Mouseover, as before", SP:PopOutSettingsButton(key), "hover")
	o.poppedOutSettings[key] = {}
	checkEq("pop-out: unset with the frame: Always", SP:PopOutSettingsButton(key), "always")
	-- a stand-in frame with a corner button, as the pop-outs make
	local f = CreateFrame("Frame", nil, UIParent)
	f.key = key
	f.cogBtn = CreateFrame("Button", nil, f)
	f:Show(); f.cogBtn:Show()
	SP.poppedOutFrames = SP.poppedOutFrames or {}
	SP.poppedOutFrames[key] = f
	SP:SetPopOutSettingsButton(key, "never")
	check("pop-out: Never hides it", not f.cogBtn:IsShown())
	SP:SetPopOutSettingsButton(key, "always")
	check("pop-out: Always shows it", f.cogBtn:IsShown())
	SP.poppedOutFrames[key] = nil
	o.poppedOutSettings[key] = nil
	f:Hide()
end
finish()

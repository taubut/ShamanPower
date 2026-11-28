-- client: both
-- (3.0.9.20, the owner: "make it so i can hide the totem coverage tracker menu icon" / "i dont want the settings
-- button on screen most of the time") Totem Coverage's Settings Button: Always, On Mouseover, Never. Never set:
-- as it always was (on screen with the background, on mouseover without it). Right-click opens the settings
-- whenever the button isn't always there.
local SP = ShamanPower
local o = SP.opt
if not (SP.CreateCoverageFrame and SP.CoverageSettingsButton) then skip("no Totem Coverage here") end

local keep = o.coverage
o.coverage = { enabled = true, hideWhenCovered = false }
local frame = SP:CreateCoverageFrame()
frame:Show()
SP:UpdateCoverageBorder()
local btn = frame.settingsBtn
check("the panel and its button", frame ~= nil and btn ~= nil)
if not btn then o.coverage = keep finish() return end

local opened
local realOpen = SP.OpenFrameSettings
SP.OpenFrameSettings = function(_, key) opened = key end
local function rightClick() opened = nil; frame:GetScript("OnMouseUp")(frame, "RightButton"); return opened end

-- as before: on screen with the background; right-click does nothing (the button is right there)
checkEq("not set, with the background: Always", SP:CoverageSettingsButton(), "always")
check("on screen", btn:IsShown())
check("right-click: nothing, as before", rightClick() == nil)
o.coverage.hideBorder = true
SP:UpdateCoverageBorder()
checkEq("not set, no background: On Mouseover, as before", SP:CoverageSettingsButton(), "hover")
check("no background: right-click opens the settings, as before", rightClick() == "coverage")
o.coverage.hideBorder = nil

-- Never
o.coverage.settingsBtn = "never"
SP:UpdateCoverageBorder()
check("Never: hidden", not btn:IsShown())
frame:GetScript("OnEnter")(frame)
check("Never: hidden on mouseover too", not btn:IsShown())
if frame:GetScript("OnLeave") then frame:GetScript("OnLeave")(frame) end
checkEq("Never, with the background: right-click opens the settings", rightClick(), "coverage")
-- the settings preview (the demo) hides the button, then gives it back as set
SP:CoverageDemo(true); SP:CoverageDemo(false)
check("Never: still hidden after the settings preview", not btn:IsShown())

-- On Mouseover, with the background
o.coverage.settingsBtn = "hover"
SP:UpdateCoverageBorder()
checkEq("On Mouseover with the background: right-click opens the settings", rightClick(), "coverage")

-- Always, with no background: on screen
o.coverage.settingsBtn = "always"
o.coverage.hideBorder = true
SP:UpdateCoverageBorder()
check("Always with no background: on screen", btn:IsShown())
check("no background: right-click still opens the settings", rightClick() == "coverage")

-- put back
SP.OpenFrameSettings = realOpen
o.coverage = keep
SP:UpdateCoverageBorder()
frame:Hide()
finish()

# ShamanPower Changelog

## v3.0.9.26 (2027-01-01)

### After updating
- After updating, fully close and restart the game once: 3.0.9.26 adds new key bindings, and a /reload alone does not load them.

### New
- **Keys for Reactive Totems' alerts:** three new keys in the game's Key Bindings > ShamanPower Reactive Totems turn the Fear (Tremor Totem), Poison and Disease alerts off or on, in fights too. For a boss whose poison or disease must not be cured, one press stops its alert from flashing all fight, and another press brings it back. A chat line says which way it went. It's the same switch as clicking the alert on the Reactive Totems page.
- **Reactive Totems Bar:** a small bar with a button for each Reactive Totems alert whose totem you know. Click a button to turn its alert off or on, in fights too; an alert that's off is gray. Or set What a Click Does to Cast the Totem: a left-click drops the totem, a right-click turns its alert off or on, and the button lights up while someone needs the totem. How each button lights up is in its alert's right-click menu on the Reactive Totems page (Reactive Totems Bar): Color (green to start), Pulse, Glow, Border and Debuff Icon. Move it in Unlock UI, give its buttons keys in Keybind Mode, and the keys show on them like the other bars. Under the ShamanPower Minimal theme its buttons are flat boxes, like the alerts' icons (an alert that's off gets the dark box). Off until you turn it on in Alerts & Reminders > Reactive Totems.

- **Windfury Totem Sound** (Windfury Proc > Sound, WoW: Forever): a second sound for Windfury Totem procs, right under Alert Sound. It starts as Alert Sound's sound, so nothing changes until you pick another.
- **Icon** (Windfury Proc > Appearance, WoW: Forever): the proc can show its own icon (as before), any WoW icon, or a picture of your own. Put a .tga or .blp file in the ShamanPower_MyPictures folder and add it by its file name, the way Custom Sounds works.
- **Reincarnation in Cooldown Announce** (Group Tools > Cooldown Announce, under Mana Tide, off to start): when you die, a line in group chat says whether Reincarnation is ready, or how long until it is ("Reincarnation ready in 42 min."), with your own wording for each.
- **Out Of The Way: three more times it brings your displays back** (Appearance > Visibility, under Where, each off to start): Show When I Target Anyone (a friend or yourself too), Show When I Mouse Over Them (with Hide or Fade set to Fade) and Show While One of My Totems Is Down.
- **Pick a Call's totems from Drop All's Call flyout** (Totem Bar > Bar > Call Flyout on Drop All, WoW: Forever): right-click a Call in the flyout and its totems open beside it, a row for each element with the Call's totem lit. Click one to make it that Call's totem, in fights too. A left-click still switches Drop All to that Call. Under the ShamanPower Minimal theme they're flat boxes, like your flyouts.
- **Scale in the Totem Assignments window** (its Tools menu): size the window right where you're looking at it.
- **Icon Border Sides** (Appearance > Colors & Borders, and Appearance > Themes): turn off any side (Top, Bottom, Left, Right) of the edge around your icons (the colored border, the Dark Icons edge or the icon's own dark frame) on the totem bar, the Cooldown Bar and their flyouts, so two buttons side by side show one line between them.
- **Dropped Totem Indicator Distance** (Appearance > Totem Bar, under Dropped Totem Indicator Position): moves the dropped-totem indicator further out from its button, past a duration bar, its time or a pulse bar. It starts at 0, where it sits today.
- **Only Warn About People Near Me and Only Warn About Me** (Reactive Totems > Behavior, each off to start): near means within reach of your totems, in fights too. The Reactive Totems Bar follows them.
- **Text Position** (each Reactive Totems alert's right-click menu > Appearance, under Totem Name): Below the Icon (as before), Inside the Icon or Above the Icon. Copy Appearance To All Alerts copies it.
- **Only Show While a Fire Totem Is Down** (Fire Nova's Ready Reminder, right-click > When Ready, WoW: Forever, off to start): Fire Nova's reminder only shows while one of your fire totems is down.
- **Show the Global Cooldown** (Ready Reminders, off to start): the totem bar's short sweep on your ready icons while the global cooldown runs, in fights too.
- **Totems in Ready Reminders** (Ready Reminders, off to start): every totem you know can be a reminder now, with the seconds it has left on its icon. Put one on a row like a spell (click it on the new Totems line, or drag it); it works in Rows, Free and Grid placement. Right-click it for Show: While It's Down, While It's Down, Then Its Cooldown (to start, on the totems that have a cooldown, like Mana Tide and Grounding: it stays dimmed and counts its cooldown down) or Always (Dim When It's Not Down). Time Left sets where the number sits (in the middle to start, at the top or bottom, or below or above the icon), its size and color, red for its last seconds, and tenths of a second at the very end. When It Runs Out plays your sound and a short glow the moment the totem is gone, never for a Totemic Recall or a totem you drop over it. On the page, the reminders that aren't on your screen sit on two lines now, Spells and Totems. Mana Tide, Grounding, Earthbind and Stoneclaw are on both: under Spells, the reminder that shows when the totem is ready, as before; under Totems, the new one that shows while it's down.
- **+ Add a Wheel** (Totem Wheel page, under your wheels): as many wheels as you want, each with its own name, switches and key (set it under Keys). An added wheel's menu has Delete This Wheel.
- **Your Spells and Your Items on wheels** (Totem Wheel page, under All Your Totems): drag a spell or an item (a potion, a trinket, your hearthstone) onto a wheel the same way as a totem. Letting go over it casts the spell or uses the item, in fights too.
- **Two ranks of one totem on the totem bar** (a totem's right-click menu on Totem Bar > Bar > Rank > Also Show): each rank you pick puts one more of that totem in its flyout, always cast at that rank and marked R1, R2 and so on. Rank 1 Searing Totem can sit beside the top rank, and you can pick either one as your main totem, in a fight too.
- **Rank on the Totem Wheel** (a totem's right-click menu on a wheel): each spot casts its own rank, and the same totem can go on a wheel twice at two ranks, marked R1.
- **Show Tooltips and Show Totem Names** (Totem Wheel > Look, each off to start): the game's tooltip beside the totem you point at, and every totem's name under its icon.
- **Totem Wheels in Keybind Mode:** a TOTEM WHEELS row under Keybind Mode's bar, a tile for each of your wheels with its key on it. Point at a wheel and press a key to give it that key, or Esc to clear it, like any other button.
- **Your own items and spells on the Cooldown Bar** (the + at the end of the Cooldown Bar's Items row): put any item or spell on the bar by its name or ID and click it to use it, in fights too. Right-click it to move, hide or remove it.
- **Cooldown Bar clicks like the totem bar's** (Cooldown Bar > Clicks, each off to start): Right-Click Removes Your Shield, Right-Click Removes Your Weapon Imbue (TBC Anniversary) and Flyouts Click Like the Totem Flyouts. When a flyout already takes the right-click, Shift+Right-Click removes.
- **Count Oils and Stones as Your Imbue** (Weapon Imbue's right-click menu on the Cooldown Bar page, under Show, off to start): a weapon oil or stone lights the button as your imbue, with its time.
- **Stay Until Your Shield Is Back and Repeat the Sound Until It's Back** (each shield alert's right-click menu in Expiring Alerts, each off to start): the FADED! line stays on screen, or its sound plays again every 3 seconds, until your shield is back (in fights too on WoW: Forever, with Set Up The Cooldown Manager on).
- **Show a Second Copy** (each shield's right-click menu on Shield Charges, off to start): the same charges a second time, with its own spot, its own Second Copy Scale and its own box in Unlock UI.
- **Orb Curve** (each shield's right-click menu on Shield Charges, and Appearance > Themes): bends the orbs into an arc, from today's straight row at 0% to a half circle at 100%, each orb turning with the curve.
- **Drop All one per click for Call of the Ancestors and Call of the Spirits** (WoW: Forever, with Drop All Casts Call of the Elements off): every Drop All drops its Call's totems one per click, the way it drops Call of the Elements' totems. Switch your bar to a Call with Call Flyout on Drop All, which now works with one per click too and shows all three Calls. Or use Show Extra Totem Bars, where each bar's Drop All drops its own four totems. The Call of the Ancestors and Call of the Spirits keys and the SP_Ancestors and SP_Spirits macros drop one per press too. With Drop All Casts Call of the Elements on, everything casts the Calls as before.
- **Show Call Icon In Corner** (Drop All's right-click menu on Totem Bar > Bar, WoW: Forever, off to start): the Call a Drop All drops, small in the bottom-right corner of its icon, while Drop All drops one per click. For your bar's Drop All and each extra bar's.
- **Highlight My Call** (Drop All's right-click menu on Totem Bar > Bar, WoW: Forever, off to start): a blue edge on the Call your bar is on in the Call flyout, while Drop All drops one per click.
- **Open Call Flyout** (Drop All's right-click menu on Totem Bar > Bar, WoW: Forever): pick how the Call flyout on Drop All opens. Hover, Right-Click or Shift+Click. It opens the way your totem flyouts do until you pick one.
- **Each Call's own drop order** (Totem Bar > Bar, WoW: Forever): Call of the Ancestors and Call of the Spirits can drop their totems in their own order, one per click, and leave out their own. Put your bar on the Call and right-click Drop All > Drop Order, or right-click the Call's icon > Drop Order. They follow Call of the Elements' order until you change theirs, and Same As Call of the Elements puts one back.

### Fixes
- **Volume sliders with WoW's Dialog sound off:** every ShamanPower volume slider did nothing while WoW's Dialog sound was off, so alerts played at full volume. The sliders work now whether Dialog sound is on or off, and your own volume settings are always put back.
- **Sound list speakers:** the speaker in Expiring Alerts' and Reactive Totems' sound lists played at full volume. It plays at the alert's volume now.
- **Importing a profile:** pasting a code into Profiles > Import as New Profile could do nothing, because a click in the code box didn't always put the cursor in it. A click anywhere in the box does now, and a code with line breaks in it imports too.
- **Tremor Reminder (TBC Anniversary):** Stratholme's Rockwing Screecher, the gargoyle that fears, wasn't on the built-in list. It is now.
- **WoW's Maelstrom Weapon icon (WoW: Forever):** Set Up The Cooldown Manager hid it even while Ready Reminders' Maelstrom Weapon reminder was off, so nothing showed your stacks. It's only hidden while that reminder is on now.
- **WoW's Cooldown Manager (WoW: Forever):** it stayed on ShamanPower's layout. Turning Set Up The Cooldown Manager off now puts your own layout back, with the Cooldown Manager and the Tracked Buffs bar as they were.
- **Cooldown Bar weapon imbue flyout:** a left-click only put the imbue on the button, about a second late, and never cast it. Left-click casts on your main hand and right-click on your off hand again, as its tooltip says, and the button changes at once.
- **Cooldown Bar tooltips:** the shield and weapon imbue buttons show the same tooltip as the totem bar's buttons now: the spell's description and what each click does.
- **Ready Reminders' When Out of Mana:** it didn't show on the ShamanPower Minimal theme's boxes. It does now, in fights too.
- **Totem bar's global cooldown sweep:** it went missing for 15 seconds after you dropped Earthbind Totem. It shows after every cast now.
- **Grid style:** Button Spacing did nothing. It now sets the space between two choices, from -6 to 20 like the other styles, and the room for the duration bar and its time stays between the rows. Playing solo, Button Spacing now moves the bar right away on every style.
- **Cooldown Bar shield flyout:** clicking a shield in the flyout (Water Shield, for example) did nothing out of a fight; the flyout only closed. A click casts it and puts it on the button again, and the button's icon changes right away.
- **Extra totem bars (WoW: Forever):** Dark Icons, Full Opacity When Totem Placed and Fade Elements With No Totem Down only reached the totem bar, not the Call of the Ancestors and Call of the Spirits bars. Those bars follow them now.
- **Tremor Reminder:** targeting a dead fear-caster (to loot it) brought up the reminder and its sound, and a fear-caster dying while targeted left it up. A dead target never warns now.
- **Blizzard's Cooldown Manager (WoW: Forever):** after a Cooldown Manager change that kept the same number of icons, such as a layout switch, an icon that took the shield's place could stay hidden. It shows now.

### Thanks
- Thanks to Didonko, Xuei, gegelaspi12, Hot Dork, soul, Raylan, KoDu, sayanel, fogell, Joonetic, Paton, Diex1000, Vaxum, goatgoat944, Pui, corrado, killerstroke, SALA and isak for the ideas, and to Hot Dork, Draqone, Crewser004, ghetto, ballaler, Joonetic, Remthugga, sayanel, sandoichi, sAks, isak, Maxter_, Lapa and ResidentRedhead for the reports.

## v3.0.9.25 (2026-12-26)

### Fixes
- **Blizzard's action bars (WoW: Forever):** Action Bar 2 (and sometimes the main bar and Action Bar 3) could vanish in the middle of a fight, with an error saying ShamanPower tried to call a protected function, and only a reload brought it back. It came from the way ShamanPower hid Blizzard's totem bar and gave it back (Hide Blizzard's Totem Bar, the Blizzard's Totem Bar style, Enable ShamanPower). ShamanPower hides Blizzard's totem bar a new way now that leaves Blizzard's other bars alone, and the hidden bar can't be clicked or moused over.

### Thanks
- Thanks to S3xoFoN and Elflamingo for the reports.

## v3.0.9.24 (2026-12-17)

### After updating
- After updating, fully close and restart the game once: 3.0.9.24 adds a new module (Totem Wheel) and new key bindings, and a /reload alone does not load them.

### New
- **Totem Wheel** (Bars > Totem Wheel, a new module): hold a key and a ring of your totems opens at your cursor. Move toward one and let go to drop it; let go in the middle and nothing happens. It works in fights. You have four wheels, called Wheel 1 to Wheel 4 until you rename them, each with its own key (Keys on the same page, or General > Keybinds). Drag a totem from All Your Totems up onto a wheel: the same totem can go on as many wheels as you like. Click a wheel's name to rename it, turn it on or off, and pick what letting go does (Cast On Release, Set As Main Totem). Pick the look by picture: Background (Solid, See-Through, None), Pointing At A Totem (Blue Edge, Gray Out The Others), The Middle's Circle (Circle, No Circle, Nothing) and In The Middle (Logo + Name, Logo Only, Name Only), plus Background Opacity and Icon Size. Show Totem Cooldown Timers (off to start) shows each totem's cooldown on the wheel as a Clock Sweep, Vertical - Grays Out, Vertical - Fills Back In or the time only, with Sweep Direction, Clock Sweep Edge and Show Cooldown Time. The page has a live preview.
- **Show Keybind on Ready Reminders** (right-click an icon > Appearance): the key it has on your action bars, in the icon's top-right corner. It's on every reminder you press something for: spells, Combined Shocks (the key of the shock it shows), Shield, Weapon Imbue and a Custom Reminder's item. Keybind Size and Keybind Color are right under it, and Copy Show Keybind To All Icons copies all three. Off to start.
- **Custom Reminders** (Ready Reminders > Icons > Add Custom Reminder): a reminder of your own for a spell's cooldown, a buff on you or an item's cooldown. Type its name or ID.
- **Nameplate Buffs** (Party Buff Tracker > Nameplate Buffs): out in the world, friendly players show the buffs your totems give them on their nameplate, with Position and Icon Size and a live preview. It needs WoW's friendly nameplates on, and it shows nothing in dungeons. Off to start.
- **Time Left Sweep** (Totem Bar > Duration Bars): a clock sweep on each totem for the time it has left. Darkens As It Runs Out or Clears As It Runs Out.
- **Number Keys In Open Flyouts** (General > Keybinds): while a totem flyout is open, its totems show 1, 2, 3 and so on, and those keys drop them, in fights too. Closing the flyout gives the keys back to your action bars.
- **Totemic Call on the totem bar (WoW: Forever)** (Cooldown Bar: right-click Totemic Call > Bar > Totem Bar): it sits at the end of your totem bar after Totemic Recall, with its cooldown and key, and its icon and settings move to Totem Bar > Bar. Not with the Compact or Dropped Totems styles.
- **Drag Drop All, Totemic Recall and Totemic Call** (Totem Bar > Bar): each one can go at the start or the end of the totem bar.
- **Suggest Totemic Call or Totemic Recall (WoW: Forever):** marks whichever costs less mana: Totemic Call to move your totems, or Totemic Recall (after its 25% refund) and dropping them again. On the Cooldown Bar (right-click Totemic Call or Totemic Recall: Mana Recommendation, Recommendation Text and Recommendation Border) and on the Totemic Call and Totemic Recall Ready Reminders.
- **Mana Bar: Next Cast Mark Color and Show Time Left** (Bars > Mana Bar): pick the Next Cast Mark's color and opacity so it's easier to see, and show the seconds left on the Mana Tide and mana potion icons while they cool down.
- **Tint Red When Your Target Is Out of Range** (Appearance > Colors & Borders > Out of Range Tint): the totem bar and Drop All turn red while your enemy target is past Lightning Bolt's range (30 yards), so you know your totems won't reach the melee around it. Off to start.
- **Red Out of Range** (a totem's right-click menu on Totem Bar > Bar): the Out of Range look can be Red or Red + Glow, not only gray.
- **Totem Range Tracker: When Missing** (right-click a totem): Look Red, and an Effect (Glow, Pulse or both) with its own Glow Color. Icon Size goes up to 120, and bigger icons get bigger MISSING text.
- **Totem Range Tracker: Exclude My Own Totem** (right-click a totem): it hides while you have that totem down yourself.
- **Grounding Totem on the Cooldown Bar** (Cooldown Bar > Items, off to start), with its own key in Key Bindings and Keybind Mode.
- **Weapon Imbue: Only When Missing** (Cooldown Bar: right-click Weapon Imbue > Show): hidden while the imbue is on your weapon, back in full color when it's gone.
- **Purge sound** (Target Tracker: right-click Purge > When You Can Purge > Play Sound, off to start), with its own Sound and Volume. A friendly target's buffs stay quiet.
- **Elemental Devastation (WoW: Forever)** (Ready Reminders, off to start): shows while its buff is on you, like Clearcasting.
- **Lightning Mastery's buff (WoW: Forever)** (Ready Reminders: right-click Lightning Mastery > its Buff > Buff Display): its 15 seconds show on the icon, and Wings is a choice, as on Stormstrike. Off to start.
- **Glow For (Seconds)** (Ready Reminders: right-click an icon > When Ready): the ready glow stops after that long and plays again the next time it's ready. 0 keeps it as before.
- **Fire Nova: Dim While No Fire Totem Is Down** (Ready Reminders: right-click Fire Nova > When Ready, off to start).
- **Rebind Middle-Click Pop-Out** (General > Keybinds): set a key and middle-click stops popping out; the key pops out what's under the mouse.
- **SP_DropAll Macro: Hold Shift to Recall Totems** (Totem Bar > Macros, off to start): hold Shift when you press your SP_DropAll macro to cast Totemic Recall instead of the next totem.
- **SP_Ancestors and SP_Spirits (WoW: Forever)** (Totem Bar > Macros): with an extra totem bar on, Create Macros makes Drop All macros for Call of the Ancestors and Call of the Spirits.
- **Spacing below 0** (Totem Bar): Spacing goes down to -6, so the icons sit closer and their borders meet instead of doubling. On the extra bars too.

### Changes
- **Ready Reminders:** new players start with their reminders in Rows, and a reminder you turn on goes on the end of the last row. If you already use Ready Reminders, your layout stays as it is.
- **Duration Bar Position: None:** the time now shows right under each icon (Above Bar: right above it), on Dropped Totems and the extra bars too.
- **Shield Charges (WoW: Forever):** picking something that needs the Cooldown Manager (a While Shield Is Missing Effect, Show Only When Missing, or Shield Sound Volume under 100) turns on Set Up The Cooldown Manager, or opens its setup window once.
- **Maelstrom Weapon's Sound (WoW: Forever):** on your own Cooldown Manager layout, turning it on adds Maelstrom Weapon to Tracked Buffs in the layout you use (after a reload), so the sound plays. Nothing else in your layout moves.
- **Call Flyout on Drop All (WoW: Forever)** grays out while the extra totem bars show, and its tooltip says why.
- **Reincarnation with Reagent Economy (WoW: Forever):** with the Legacy Perk Reagent Economy, Reincarnation needs no Ankh, so the Cooldown Bar no longer grays it out or shows an Ankh count.

### Fixes
- **Expiring Alerts (WoW: Forever):** a totem could be called Destroyed, with an alert and a chat line, while it was still down: right after you dropped it, or after dropping one totem over another (Poison Cleansing over Mana Spring, Grounding over Grounding, Call of the Elements over four totems). It's only called Destroyed when it's really gone now, and totems that are down no longer get a stuck crack.
- **Dropped Totems:** your Drop All key works again with this style.
- **Keybind Mode (WoW: Forever):** the extra totem bars' Drop All, totems and flyout totems take keys now, and their keys show on the buttons.
- **Macros (WoW: Forever):** ShamanPower thought your character macros were full at 18, so new macros like SP_Ancestors and SP_Spirits could go into General. It uses the game's real limits now (30 per character), and it still never overwrites your own macros.
- **Shield Charges:** with a While Shield Is Missing Effect picked, While Shield Is Active hid the display while your shield was missing, so the Effect never played. It plays now.
- **Shield Charges:** the shield drop sound follows Expiring Alerts' Alert Volume on both games.
- **Totem bar (TBC Anniversary):** with Totemic Recall on the bar, the last button sat outside the bar's frame (its Unlock UI box was too short).

### Thanks
- Thanks to Miska for Suggest Totemic Call or Totemic Recall.
- Thanks to Diex1000, Darpriper, MozartXD, Doubt, isak, Dumb, Lambert, Turtle, Trevan, Joonetic, Roblock, denko, Raylan, splash, Sunnier, Soggy, Darth Whispers, Jodahllia2, Mravci, Kohi, corrado, Klown, sAks and 하랑 for the ideas and reports.

## v3.0.9.23 (2026-12-07)

### Fixes
- **Ready Reminders (WoW: Forever):** with Lightning Bolt's Only At 5 Maelstrom Stacks or Only Show At 5 Maelstrom Stacks on, an error could show over and over while questing ("calling 'SetAlpha' on bad self (Attempt to access forbidden object from code tainted by an AddOn)"). It's gone, and Lightning Bolt still shows at 5 stacks.

### Thanks
- Thanks to Moarbread for the report.

## v3.0.9.22 (2026-12-06)

### After updating
- After updating, fully close and restart the game once: 3.0.9.22 adds new files, and a /reload alone does not load them.

### New
- **Show Extra Totem Bars (WoW: Forever)** (Totem Bar > Style): Show Call of Elements Bar, Show Call of Ancestors Bar and Show Call of Spirits Bar. Each Call you've learned gets its own totem bar with its four totems (the ones you set on Totem Bar > Bar for that Call) and its own Drop All, so all your Calls can be on screen at once. Each bar moves on its own in Unlock UI; until you move it, it sits next to the totem bar. The bars copy the totem bar's layout, spacing, icon shape, borders and flyouts, and each one shows the time only for its own totems. For the Normal and TotemTimers styles. Call of the Elements starts on, the other two off.
- **Mana Bar: Custom Text** (Bars > Mana Bar, under each text's Shows): write your own text and {mana}, {max}, {percent}, {missing} and {mp5} fill in, written the same way as the Shows choices. With {missing}, the text fades out at full mana, as Mana Missing does. Empty the box and Shows is back.
- **Mana Bar: Shape** (Bars > Mana Bar > Look): Square, as always, or Rounded, with rounded corners on the whole bar. Thin Black and Dark follow the corners; a border texture draws its own corners around the rounded bar.
- **Announce Grounding in /say** (Expiring Alerts: right-click Air Totems > When a Totem Is Destroyed): when your Grounding Totem goes before its time, it says "Grounding Totem used!" in /say inside dungeons and raids. Outside them the game doesn't let addons use /say, so it goes to party or raid chat instead (nothing while you're on your own). On WoW: Forever the game doesn't show addons which spell it took, so it says used, not which spell. Off to start.
- **Switch to Call of the Elements, the Ancestors and the Spirits (WoW: Forever)** (Bars > Controller): set a button on any of the three lines, hold LB with it and the totem bar switches to that Call (Drop All casts it and the four totem buttons take its totems), in fights too. No button to start. Needs Call Flyout on Drop All (Totem Bar > Clicks).
- **Lightning Bolt: Only Show At 5 Maelstrom Stacks (WoW: Forever)** (Ready Reminders: right-click Lightning Bolt > When Ready): the icon shows only while Maelstrom Weapon is at 5 stacks, in fights too. Off to start.
- **Clearcasting: Progress Bar (WoW: Forever)** (Ready Reminders > Ready Flash: right-click Clearcasting): the time it has left as a bar draining below or above the icon.
- **Improved Stormstrike as Wings (WoW: Forever)** (Ready Reminders: right-click Stormstrike > its buff): the buff can show as Maelstrom Weapon's Wings, with its time in the middle.
- **Highlight On Mouseover** (Cooldown Bar > Clicks): an icon lights up under the mouse, as on the totem bar and in the flyouts.
- **Hide Minion Nameplates (WoW: Forever)** (Totem Plates): turns WoW's own pet and guardian nameplates off and keeps the totems'.
- **Count Other Shamans' Totems (WoW: Forever)** (a totem's right-click menu on Totem Bar > Bar): in a fight its button stays in color while you have that totem's buff from another shaman's totem too, not only from yours.

### Changes
- **Target Tracker:** Flame Shock, Frost Shock and Stormstrike each have their own Position in their right-click menu (Anywhere on Screen, Your Target's Nameplate or Under The Target Frame), and each one moves on its own in Unlock UI. This replaces the page's Where Your Debuffs Show.
- **The Empty choice (WoW: Forever):** while Show Empty Choice in Flyouts is on, it sits on each element's Totems in the Flyouts line (Totem Bar > Bar). Drag it to move it in that flyout, or right-click it to hide it from that flyout.
- **Mana Bar:** Icons Side can put the Mana Tide and potion icons above or below the bar (left, center or right), not only beside it.
- **Out Of The Way:** the Mana Bar has its own line under Displays to Hide or Fade.

### Fixes
- **Totem Plates (WoW: Forever, with WoW's own nameplates):** after a while WoW's nameplates could start erroring (a flight was enough) and block targeting. ShamanPower no longer hides or shows WoW's nameplate frames; it only changes their opacity.
- **Out Of The Way on Hide:** the totem bar and the Cooldown Bar could still show in a city, faded, when Hide Out of Combat was on too. Out Of The Way's own Hide or Fade wins now.
- **Cooldown Bar:** Show Flyout set to Off on the weapon imbue still showed every imbue with a Grid totem bar and Same As The Totem Bar.
- **Ready Reminders:** a weightstone or an oil left on your weapon kept the weapon imbue reminder away after your imbue faded.
- **Keybind Mode:** the Cmd key on a Mac (Super on Linux) couldn't be used as a modifier. It works now and shows as SUPER, like S-SUPER-1.

### Thanks
- Thanks to Turtle, Didonko, coredump, Angus, Bobjee, uran0, Lixins, Dumb, splash, denko, gabagool, Vetax, bronka, Suzy and JloJlbKa_guMoHa for the ideas and reports.

## v3.0.9.21 (2026-11-29)

### New
- **Enable a Second Totem Bar** (Totem Bar > Style and General > Main, with Dropped Totems picked): another totem bar shows beside Dropped Totems, the Normal bar above your action bars for example. Pick its style in Second Bar Style (any style but Dropped Totems); it works as that style does on its own, with its clicks, flyouts, Drop All and keys. The dropped totems sit just above the bar until you move them: Unlock UI gives them a box of their own. Show Alerts On picks where the Effects tab's looks play: on the dropped totems, on the second bar or on both. Sounds still play once. Show Duration Bars On, Show Timer Text On and Show Pulse On pick the same way for the duration bars, the time left and the pulse (its bar, time and flash), so one bar can be the plain one. With Compact (lines), Grid (every totem) or Blizzard's Totem Bar as the second bar, these picks step aside: the alerts stay on the dropped totems, and both bars show the rest. Turn it off, or pick another style, and Dropped Totems is back as it was.
- **Riptide on the Cooldown Bar (WoW: Forever):** Riptide's cooldown can sit on the Cooldown Bar now, like Lightning Mastery and Rage of the Farseer: click it on the bar to cast it, give it a key (Key Bindings > ShamanPower > Riptide, or Keybind Mode), and set it up in its right-click menu like the other cooldowns. It's off until you turn it on: click Riptide in Bars > Cooldown Bar > Items.
- **Remove ShamanPower Macros** (Totem Bar > Macros): deletes ShamanPower's macros on this character (SP_Earth, SP_Fire, SP_Water, SP_Air, SP_DropAll, SP_Recall and AC EarthShield), and ShamanPower stops making them there. Create or Update Macros brings them back.

### Fixes
- **Macros:** ShamanPower could make or update its macros while WoW's Macros window was open, and the macro you were editing could be saved onto another one or lost. It never touches your macros while that window is open now; it waits until you close it.

### Thanks
- Thanks to Vaelosh for the second totem bar idea and bronka for the report.

## v3.0.9.20 (2026-11-28)

### After updating
- After updating, fully close and restart the game once: 3.0.9.20 adds new files, and a /reload alone does not load them.

### New
- **Mana Bar:** your mana as a bar, placed anywhere on your screen (Move the Mana Bar, or Unlock UI). Pick when it shows (Always, In Combat, Below Full Mana, or In Combat or Below Full Mana), its width and height, its texture (every bar texture ShamanPower can use), its color (WoW's Mana Blue, Water or your own), its background and its border, and up to two texts, each with its own spot, size, color and outline: Mana / Max, Mana, Max Mana, Percent, Mana and Percent, Mana Missing or Regen per 5 Seconds (on WoW: Forever the game hides your regen in a fight, so that one is blank there). Shaman Extras: Low Mana Color (on, under 25%); Next Cast Mark, which darkens the mana your cast will spend at the end of the bar, as WoW's own player frame does; Five-Second Rule, a gold line that runs out along the bottom of the bar for 5 seconds after you spend mana; and Mana Tide Totem Ready and Mana Potion Ready, icons beside the bar that light up when they're ready and your mana is under Light Up Under (50% to start). The best mana potion in your bags is the one it shows. Its look follows your theme. Off until you turn it on in Bars > Mana Bar.
- **Windfury Log (WoW: Forever):** when a fight ends, Windfury Proc can keep how much damage your Windfury Weapon and Windfury Totem procs did, how many procs you got and their share of your damage, and rank your fights in the Windfury Log window (Top 10 and Recent). NEW BEST FIGHT! shows for a moment when a fight beats your best (Show New Best Fight), and Print Each Fight In Chat adds one line to your chat after each fight. Open it with Open Windfury Log, or give it a key in the game's Key Bindings > ShamanPower > Open Windfury Log. One log for each character; Reset Windfury Log clears it. Off until you turn on Keep A Fight Log in Alerts & Reminders > Windfury Proc.
- **Square totem bar:** a new totem bar Layout, Square (2 x 2): your four totems two by two in your Totem Order (first top left, second top right, third bottom left, fourth bottom right), with Drop All and Totemic Call in a column beside them. The top row's flyouts open up and the bottom row's open down, a hidden totem closes the square up, and the rows sit far enough apart for your duration bars. It's for the icon styles: with Compact (lines), Grid (every totem), Dropped Totems or Blizzard's Totem Bar the bar stays a row, and the Cooldown Bar keeps its own layout. In Totem Bar > Style > Layout.
- **Custom Sounds:** use your own sound files anywhere ShamanPower lets you pick a sound, as many as you like, each under the name you give it. Make a folder called ShamanPower_MySounds in your AddOns folder, next to the ShamanPower folder, and put your .ogg or .mp3 files in it (ShamanPower's updates never touch that folder). Then add each one on General > Custom Sounds by its file name and the name you want in the sound lists. WoW only sees new files when the game starts.
- **Settings Button:** pick Always, On Mouseover or Never for the small settings button in the corner of Totem Coverage, Raid Coverage, the Totem Range Tracker, Raid Cooldowns and each popped-out tracker. When the button isn't there, right-click the frame for its settings. Each frame keeps its old behavior until you pick.
- **Show Early (Ready Reminders):** for a reminder set to Only When Ready, Show Early brings its icon up 1 to 5 or 10 seconds before the spell is ready, with its countdown and its While On Cooldown look, then lights it up the moment it's ready. In the reminder's right-click menu, right under Show.
- **Clearcasting (WoW: Forever):** on the Ready Reminders' Ready Flash tab, click Clearcasting to flash it the moment it procs. Time Left in its right-click menu shows how long the proc has left on its icon.
- **Lightning Bolt: Only At 5 Maelstrom Stacks (WoW: Forever):** Lightning Bolt's glow or pulse can wait for 5 Maelstrom Weapon stacks instead of playing whenever it's ready. In its right-click menu, under When Ready.
- **Totem Range Tracker:** Only In Combat brings the overlay up when a fight starts and takes it away when the fight ends (Show Tracker When still decides where it may come up). Out of a fight it keeps watching your totems, so each fight starts with what it saw before the pull. Each tracked totem's Show also has a new choice, Only While I'm Out of Range: its icon shows only while the totem is down and you don't have its buff.
- **Compact (lines):** Drop All and Totemic Call now sit in one slim strip after your lines, at the size of the lines' icons, so they match the style (a column beside vertical lines). On WoW: Forever, Call of the Ancestors and Call of the Spirits get their own squares in it once you've learned them: click one to drop that Call, or right-click it for Totem Bar > Bar.
- **Drop Moused-Over Totem:** a new key: hover a totem in a flyout and press it to drop that totem, in fights too. Set it on General > Keybinds: click its key box, then press your key (for a mouse side button, click it on the box); a right-click on the box clears it. It's also in the game's Key Bindings under ShamanPower, as Drop the Flyout Totem Under the Mouse.
- **Ready Reminders row Anchor:** in a row's right-click menu, Anchor picks the side a row stays put on as icons come and go: Left, Center (it grows both ways) or Right, or Top, Center or Bottom for a column.
- **Dark Edge (Ready Reminders):** in each icon's right-click menu. Off: the picture fills the whole icon, so icons side by side at Spacing 0 touch.
- **Charge Count Spot (Cooldown Bar):** pick where the shield's charge count sits on its icon: Bottom Right (as before), Bottom, Bottom Left, Top Right, Top, Top Left or Center. In the shield's right-click menu on the Cooldown Bar page, under Color by Charges Left.
- **Mirror the Orbs (Shield Charges):** on a vertical orb bar, the orbs can curve the other way, to hug a round portrait for example. In the shield's right-click menu, right under Direction, with an orb look on a vertical bar.
- **Show Flyout (Cooldown Bar):** turn off one item's flyout, your weapon imbue's for example, and that button only casts it. In the item's right-click menu on the Cooldown Bar page (not with the Grid button style).

### Changes
- **Totemic Call (WoW: Forever):** it sits on the totem bar by default now. If you never moved it, it moves from the Cooldown Bar to your totem bar. To put it back, right-click it on Totem Bar > Bar and pick Bar: Cooldown Bar.
- **Reactive Totems:** the Poison and Disease alerts show Cure Poison or Cure Disease, with its key, until you learn Poison Cleansing Totem or Disease Cleansing Totem. Before, they named a totem you didn't have yet.
- **Keybind Mode:** your mouse's side buttons (Button 4 and up) can be bound now, with Shift, Ctrl or Alt too. Left, right and middle click never bind.
- **Tremor Reminder (WoW: Forever):** three more boss fights where Tremor Totem helps: Min'loth the Serpent in the Drowned City, and Nar'gurk and War Handler Ashka in Krol'dok Stronghold. Add target inside a dungeon now tells you why it can't add the mob: WoW: Forever hides enemy names in dungeons and raids. The boss fights on the list still work there, and typed names work in the open world.
- **Cooldown Announce:** when a Mana Tide Totem announcement can't go out (chat is locked in that fight, or the game refuses the message), a line in your own chat says so, instead of nothing. The Support Code also keeps the last few announcements.
- **Totem Bar Layout:** the totem bar's Layout (Horizontal, Vertical, Vertical Left and the new Square (2 x 2)) moved from Appearance > Totem Bar to Totem Bar > Style, right under Totem Bar Style.
- **Supporters:** Sophos joins the list.

### Fixes
- **Shield Charges (WoW: Forever):** putting your shield back on in a fight could leave Only When Missing's gray icon up until the fight ended (and Ready Reminders' Shield and Expiring Alerts kept thinking it was gone). It goes away at once now.
- **Shield Charges (WoW: Forever):** "Water Shield FADED!" could show in a fight while your shield was still on, the moment other buffs (a trinket's, for example) ran out. It only shows when your shield is really gone now.
- **Totem Bar:** with Click Through set to Always, the bar and its duration lines still caught your clicks. They go through now.
- **Expiring Alerts:** a shield icon you'd grayed out still played Sound When Shield Ends. A grayed-out shield is silent now, as grayed-out totems and weapons already were.
- **Frame Buff Indicators (WoW: Forever):** in groups, errors could show ("Container frame already has an OnAttributeChanged script", and "ShamanPower_HealingTracker tried to call the protected function GetAllPrivateAuras()"). They're gone, and the indicators still show on your party and raid frames.
- **Totem Range Tracker and Totem Plates:** they showed tooltips with General > Show Tooltips off. They follow it now.
- **Ready Reminders Grid:** with every spell hidden, showing one again left it under Not Shown until you switched tabs. It moves up at once now.
- **Drop All:** popped out with a middle-click, it showed as an empty dark box. It shows the button now.
- **Raid Coverage:** its settings button and its right-click opened nothing. They open its settings now.
- **Raid Cooldowns:** its settings button stayed hidden after the settings preview. It comes back now.
- **Cooldown Bar:** the flyout Opacity slider in a weapon imbue's or shield's right-click menu did nothing. It works now.

### Thanks
- Thanks to isak, Vetax, eisn, Magic, Kai, Rakii, Miklo, Abaddon, pafcio, Falcon, Daimosok, LuVaN, Dibul, Professional kitten herder, Zegma, Drupyz, Imba, Marquardt, miska, denko, dotbig, Tripts and cake for the ideas and reports on Discord, to a player on GitHub for the report, and to my Patreon supporters Afren, Bobjee, Sophos and Zegma.

## v3.0.9.19 (2026-11-19)

### Fixes
- **Frame Buff Indicators (WoW: Forever):** it now only watches your party and raid frames and never looks at nameplates, so the error in dungeons ("Attempt to access forbidden object") can't come back. That error showed up even with Frame Buff Indicators off.

### Thanks
- Thanks to denko for the report.

## v3.0.9.18 (2026-11-19)

### Fixes
- **Frame Buff Indicators (WoW: Forever):** in dungeons an error could show over and over ("calling '?' on bad self (Attempt to access forbidden object from code tainted by an AddOn)"), even with Frame Buff Indicators off. It's gone, and the indicators still show on your party and raid frames.

### Thanks
- Thanks to denko for the report.

## v3.0.9.17 (2026-11-19)

### After updating
- After updating, fully close and restart the game once: 3.0.9.17 adds new files, and a /reload alone does not load them.

### New
- **Totem Rank:** pick the rank a totem drops at. Right-click a totem on Totem Bar > Bar and pick its Rank, for example Rank 1 of Searing Totem or Windfury Totem to save mana. Every way ShamanPower drops that totem uses it: the bar, its flyout, Drop All, Quick Totems, Totem Sets and the SP_ macros. Highest (the default) always drops your highest rank, and a rank you haven't learned yet drops the closest one below it that you have. Call of the Elements still drops your highest ranks. Each profile keeps its own.
- **Windfury Proc (WoW: Forever):** a new module that shows when Windfury Weapon or Windfury Totem procs: that proc's icon for a moment, with its own glow and sound. Show Internal Cooldown (on by default) shows Windfury Weapon's 1.5-second internal cooldown on its icon, with a sweep, a bar and a countdown you can set up. Pick its font on Appearance > Fonts & Textures and move it in Unlock UI. Off until you turn it on in Alerts & Reminders > Windfury Proc.
- **Frame Buff Indicators (WoW: Forever):** your Riptide and Ancestral Healing on WoW's own party and raid frames: the buff's icon, a sweep counting down and the time left. Each buff has its own size, spot and look in its icon's right-click menu, and Party Frames and Raid Frames each have a switch. Off until you turn it on in Group Tools > Frame Buff Indicators.
- **Shield reminder:** a Shield reminder on the Ready Reminders Spells row. It shows while neither Lightning Shield nor Water Shield is on you, the way Weapon Imbue shows while an imbue is missing, so it can sit with your cooldowns as part of your rotation. Set its Show to Always to keep it on screen while a shield is on, with the shield's charges on it (Show Charge Count, Count Position and Show Charge Bar). Off until you click it.

### Changes
- **Shield Charges:** two new Show choices for Lightning Shield and Water Shield: Only When Missing, and In Combat, Only When Missing. The shield shows grayed out while it's gone and doesn't show at all while it's on you.

### Fixes
- **Ready Reminders:** a profile still didn't keep its own Ready Reminders layout. After a switch (or Profile by Spec switching for you), rows stayed where the last profile had them and kept its order, and logging in could bring back a layout another character saved. Each profile now keeps its whole layout: which reminders show, where each one sits, their sizes, the rows and the order.
- **Call of the Elements (WoW: Forever):** it could drop Searing Totem and Windfury Totem at rank 1 when you'd set them up before learning a higher rank. It always drops your highest rank now, on all three Calls.
- **Ready Reminders (WoW: Forever):** Maelstrom Weapon's sound at 5 stacks stopped after Shield Charges' setup reloaded your game (for example after you learned Water Shield), because the setup took Maelstrom Weapon out of ShamanPower's Cooldown Manager layout. It stays in now.
- **Totem Bar:** a flyout could stay out after your mouse left the bar across your Quick Totems. It closes now.
- **Totem Range Tracker:** Unlock UI and the settings preview showed the tracker in the middle of your screen instead of where you put it, until it had shown once that session. It shows on its own spot now.
- **Ready Reminders and Reactive Totems:** right-clicking a reminder or an alert out of a fight opened its settings. A right-click only does that while you're placing them now (Move the Icons, Show All (Position) or Unlock UI).
- **Frame Edges (WoW: Forever):** switching to a profile without Frame Edges could show an error ("attempt to perform boolean test on a secret boolean value"). It's gone.

### Thanks
- Thanks to Skadoosh, denko and a player on CurseForge for the ideas, and to Wootang, Rakii, riseandshine and Moolnir for the reports.

## v3.0.9.16 (2026-11-16)

### Changes
- **Profiles:** switching profiles now switches everything: your Ready Reminders and where they sit, Reactive Totems, Tremor Reminder, Expiring Alerts, every other module's settings, your themes and your Call picks. Before, a profile you switched to (or imported from a code) kept parts of the one you left. Key bindings stay as they are. Anything a profile brings that would sit mostly off your screen (it was set up on another screen size) is moved fully onto it.

### Fixes
- **Ready Reminders (WoW: Forever):** Maelstrom Weapon's sound at 5 stacks didn't play in fights. It plays now. When the sound is on, ShamanPower asks you once to add Maelstrom Weapon to its Cooldown Manager layout and reloads (as Shield Charges' setup does for your shields). WoW's own Maelstrom Weapon icon stays hidden.
- **Battlegrounds (WoW: Forever):** the "calling 'GetTexCoord' on bad self" error could still repeat over and over in battlegrounds such as Alterac Valley. It's gone now.
- **Ready Reminders (WoW: Forever):** Clearcasting with its Glow Shape on Proc Glow showed a square glow. It shows the Proc Glow now, at its Glow Thickness.
- **Quick Totems:** at a Size over 50% the two Quick Totems under a totem overlapped each other. They now sit side by side in the middle and reach a little past the totem into your Button Spacing, never into the next totem's.
- **Cooldown Bar:** with one weapon imbued and its progress bar under or over the icon, the bar only ever filled halfway. It fills all the way now.

### Thanks
- Thanks to Mononders, Rakii, Dumb and a player on CurseForge for the reports.

## v3.0.9.15 (2026-11-16)

### Fixes
- **Trainer reminder (WoW:** Forever): at level 60 it asked you to train Flame Shock (Rank 6), Grace of Air Totem (Rank 3), Healing Wave (Rank 10) and Strength of Earth Totem (Rank 5), which WoW: Forever's trainers don't teach yet. It only reminds you of those once a trainer offers them.
- **Ready Reminders (WoW:** Forever): Maelstrom Weapon with its At 5 Stacks Glow set to Proc Glow showed an error over and over ("Reparenting disallowed") and the glow didn't show. It's fixed, and the glow shows.

### Thanks
- Thanks to Rakii and BITCORNelius for the reports.

## v3.0.9.14 (2026-11-16)

### After updating
- After updating, fully close and restart the game once: 3.0.9.14 adds new files, and a /reload alone does not load them.

### New
- **Quick Totems:** up to two small buttons at each element's corners on your totem bar, each dropping a totem of that element in one click, while your main totem stays as it is. Pick them on Totem Bar > Bar: right-click a totem there and choose Quick Totem 1 or 2. Turn them on with Show Quick Totems in the Quick Totems band on the same page, where you also pick Where (Auto puts them on the side away from your flyouts), their Size and Show Their Keys. While one of them is down it lights up in its element's color with its time left. Your duration bars, pulse timers and time text move out past them. Works with the Normal, TotemTimers, Single Totem and Dynamic (PvP) styles. Off until you turn it on.
- **Profile by Spec:** on the Profiles page, pick a profile for Elemental, Enhancement and Restoration. When you change spec, ShamanPower switches to that spec's profile and says so in chat (in a fight, right after it). A profile you pick yourself stays until your spec changes again. Don't Switch leaves your profile alone. Saved for each character.
- **Ready Reminders by spec:** Show For in each reminder's right-click menu: tick Elemental, Enhancement or Restoration. In your other specs the reminder hides by itself, and it comes back when you switch to a spec you ticked. Nothing ticked: every spec, as before. On WoW: Forever your spec comes from your talents: Rage of the Farseer is Enhancement, Lightning Mastery Elemental, Riptide Restoration.
- **Clearcasting reminder (WoW: Forever):** Clearcasting, from the Elemental talent Elemental Focus, on the Ready Reminders Spells row. It shows while the buff is on you and hides when it's gone, in fights too, with its own Glow or Pulse and a Sound when it procs. Off until you click it.
- **Maelstrom Weapon, Number Only (WoW: Forever):** a new Look for the Maelstrom Weapon reminder: just the stack count, with no icon, background or bar. At 5 stacks it turns Color At 5 Stacks and plays its Glow or Pulse. Time Left can add a smaller number under it.
- **Drop All on either side:** on Totem Bar > Bar, drag Drop All to the start of your bar in the Buttons row. Totemic Call stays where it was.

### Changes
- **Totem Bar:** Duration Bar Opacity and Pulse Bar Opacity go all the way down to 0%: the bar disappears and its timer stays.

### Fixes
- **Ready Reminders (WoW: Forever):** Maelstrom Weapon's reminder could show an error ("blocked by secret aspects") when it was set up. It's fixed, and its sound at 5 stacks still plays in fights.
- **Ready Reminders:** with Click Through on, the spot under a row's (or the grid's) first icon still caught the mouse, so the camera wouldn't turn there. The mouse goes through now.
- **Battlegrounds (WoW: Forever):** an error could repeat over and over ("calling 'GetTexCoord' on bad self") when a bar was rebuilt. It's gone.
- **Support Code (WoW: Forever):** it reported the spec you picked in the setup tour instead of the one you play. It reads your talents now.

### Thanks
- Thanks to Dibul, nano, 하랑, Snugs and aVikingTrex for the ideas on Discord, to noxiism, Mononders and a player on CurseForge for the reports, and to my Patreon supporters Afren, Bobjee and Zegma.

## v3.0.9.13 (2026-11-13)

### New
- **Dark Icons:** every icon gets a black edge and a slight dark vignette, its picture as it is. One switch each for the totem bar (with its flyouts, pop-outs, Drop All, Totemic Call and the Earth Shield button), the cooldown bar (with its shield and imbue flyouts) and Ready Reminders (their border turns black too). Works with every Icon Shape: Square, Flat, Rounded and Circle. Under Icon Shape on Appearance > Totem Bar, Appearance > Cooldown Bar, the Cooldown Bar page and the Ready Reminders page, and on Appearance > Themes. Off until you turn it on.
- **Dark theme:** a fourth card on Appearance > Themes, next to Standard, ShamanPower and ShamanPower Minimal: Standard with Dark Icons on the totem bar, the cooldown bar and Ready Reminders. Save it, share it or make it your own like the others.

### Changes
- **Support Code:** it carries much more of your setup (your spells, talents, buffs, weapons, buttons and sounds, and what ShamanPower's own checks say), so I can answer a report without asking you to try things. The names of the people in your party or raid are never in it.

### Fixes
- **Cooldown Bar (WoW: Forever):** when a cooldown started in a fight, an error could show ("FontString:SetPoint(): Usage") and the cooldown's countdown number went missing. Both are fixed.
- **Ready Reminders (WoW: Forever):** Maelstrom Weapon with Only In Combat on never showed in a fight, in Grid or Rows. It shows now.
- **Reactive Totems (WoW: Forever):** with Hide When Totem Active on, an alert's sound still played while the alert itself was hidden. It stays quiet now.

### Thanks
- Thanks to interslice for the report.

## v3.0.9.12 (2026-11-12)

### New
- **All three Calls on the Totem Bar page (WoW: Forever):** Totem Bar > Bar shows Call of the Elements, Call of the Ancestors and Call of the Spirits, a line each with its four totems. Click a totem, or roll the mouse wheel over it, to change it for that Call. Click a Call to put your bar on it (Call Flyout on Drop All, right under the Calls, turns that on): your four totems switch to that Call's, and Drop All and Totemic Recall move to its line.
- **Mouse wheel over a totem:** on Totem Bar > Bar, rest the pointer on a totem and roll the mouse wheel: down for the next one, up for the one before. Only totems you've learned. With Show Empty Choice in Flyouts on (WoW: Forever), Empty is in there too.

### Changes
- **Totem Bar (WoW: Forever):** Call Flyout on Drop All moved from the Clicks tab to the Bar tab, right under the Calls.
- **Totem Bar (WoW: Forever):** Call Flyout on Drop All starts on for a new install. If you already use ShamanPower, yours stays as it is.

### Fixes
- **Cooldown Bar (WoW: Forever):** with an oil or a sharpening stone on the same weapon as your imbue, the imbue button showed the oil's time. It shows your imbue's now.
- **Totem Bar (WoW: Forever):** the global cooldown swipe on your totem buttons ran 1.5 seconds in fights. Totems there have a 1 second global cooldown, and the swipe matches it now.
- **Totem Range Tracker:** turned on by hand, it was off again after every logout or /reload. It stays on now.

### Thanks
- Thanks to Rakii and Endorian for the reports, and to a player on CurseForge for the Totem Range Tracker one.

## v3.0.9.11 (2026-11-11)

### Changes
- **Reactive Totems (WoW: Forever):** the page now explains that WoW: Forever hides what kind of crowd control is on you, so the Fear alert shows whenever you lose control of your character, for stuns, sheep and other crowd control too. On TBC Anniversary it still shows for fear, charm and sleep only.

### Fixes
- **Totem Bar (WoW: Forever):** in Compact style, your totem lines showed the totem's picture stretched across them in fights. They keep their normal look now.
- **Loadouts:** the Loadout button moved off its spot after a /reload or login when Loadout Bar Scale wasn't 100%. It stays where you put it now.

### Thanks
- Thanks to Endorian for the report.

## v3.0.9.10 (2026-11-09)

### Changes
- **Shield Charges:** Reset This Shield Display also puts the shield back on its starting spot, so a shield that ended up off your screen comes back.
- **Supporters:** Bobjee joins the list.

### Fixes
- **Shield Charges:** a shield you dragged by hand on your screen (with Prevent Dragging and Let Clicks Through off) could jump somewhere else after a /reload, even off the edge of the screen. It stays where you drop it now.

### Thanks
- Thanks to LateNate for the report and the support code that showed it.

## v3.0.9.9 (2026-11-09)

### New
- **Pick a Call from Drop All (WoW: Forever):** turn on Totem Bar > Clicks > Call Flyout on Drop All, then hover Drop All (or right-click it, with Flyout Requires Right-Click on) to put Call of the Ancestors or Call of the Spirits on it. Your four totems switch to that Call's, and a totem you pick on the bar goes into it. Pick Call of the Elements to come back. It works in fights too.
- **Racials in Ready Reminders:** your own race's racials (Blood Fury, Berserking, War Stomp, Stoneform and more) on the Spells row and in Ready Flash. They're off until you click them.
- **Minimap Totems page (WoW: Forever):** your totem markers on the minimap have their own page under Other, with their switch in the sidebar. New there: Marker Opacity, Ring Opacity, and a range ring on or off for each element.
- **Click Through for Ready Reminders and Totem Coverage:** Off, In Combat or Always, like the Totem Bar's.
- **Shield Sound Volume:** Shield Charges > Sound sets how loud your Lightning Shield and Water Shield sound plays, in fights too.
- **Loadouts keep their Drop Order:** Loadouts Remember the Totem Bar Order is now Loadouts Remember the Totem Bar and Drop Order. Each loadout keeps its own Drop Order too, and changing either order while a loadout is in use saves it into that loadout.

### Changes
- **Ready Flash:** Minimum Cooldown is gone. Every spell you turn on flashes when it's ready, shocks too.
- **Ready Reminders:** Sound When Ready, turned on for the whole page, no longer skips spells with a cooldown under 20 seconds.
- **Maelstrom Weapon (WoW: Forever):** the sound at 5 stacks plays like every Ready Reminder sound now, at its icon's Volume.
- **Loadouts:** Call of the Elements Follows My Assignments is on the Loadouts page too (WoW: Forever).
- **Loadouts:** Show Loadout Changes in My Chat covers the loadouts you switch to yourself too.
- **Totem Range Tracker:** the minimap marker settings moved to Other > Minimap Totems.
- **Supporters:** Zegma joins the list.

### Fixes
- **Low-Mana Tint:** the totem rows (TotemTimers Style with Keep Flyouts on Main Totem Bar) weren't tinted.
- **Cooldown Bar:** with Click Through on, a Cooldown Bar placed on its own still held on to your cursor.
- **Maelstrom Weapon (WoW: Forever):** the sound at 5 stacks never played.
- **Loadouts:** changing the totem bar order while a loadout was in use didn't save it into the loadout.

### Thanks
- Thanks to Tugror, Bambi, interslice, Sento, Aleks, Frisk, Kasai, jeremy and Aldarax for the ideas and reports on Discord, and to my Patreon supporters Afren and Zegma.

## v3.0.9.8 (2026-11-07)

### Fixes
- **Ready Reminders:** an icon with Glow Shape set to Proc Glow and Ready Effect set to Glow + Pulse could fill your whole screen with its glow color in the first fight after a /reload, when Glow Only In Combat was on. It glows and pulses the right size every time now.

### Thanks
- Thanks to Chaos Cheese for the report and the settings that showed it.

## v3.0.9.7 (2026-11-07)

### After updating
- After updating, fully close and restart the game once: 3.0.9.7 adds new key bindings, and a /reload alone does not load them.

### Fixes
- **Reactive Totems (WoW: Forever):** your Tremor alert showed every time you were rooted. The game no longer says what kind of loss of control you're under, so a root looked the same as a fear. The alert now shows only when you lose full control, like fear, charm or sleep, and not for roots. A sheep or a stun still shows it, because the game gives nothing that tells those apart from fear.
- **Cooldown Bar keys:** Totemic Call (WoW: Forever), Shamanistic Rage, Elemental Mastery (Lightning Mastery on WoW: Forever) and Rage of the Farseer (WoW: Forever) couldn't be given a key, so Keybind Mode skipped them. Each has its own key now: set it in Keybind Mode, or in the game's Key Bindings under ShamanPower Cooldown Bar. The key stays on its spell when you reorder the bar.
- **Shield tracking in fights (WoW: Forever):** with WoW's Tracked Buffs bar set to Hidden in Edit Mode, the "Track Lightning Shield and Water Shield in Fights" popup came back after every reload, even though Set It Up and Reload had worked. Set It Up and Reload now also puts that bar back on Always. Nothing new shows on screen, because ShamanPower already hides WoW's shield icon. The popup also only asks now when the setup is really missing.
- **Totem Coverage (WoW: Forever):** with Hide a Totem Once Everyone Is in Range on, a totem stayed on screen in a dungeon or raid fight even while its border was green. It hides now while everyone in your party has its buff, and comes back with its red border and names as soon as someone is out of range.
- **Srumar's Layout:** it hid Searing Totem and Flametongue Totem from your fire flyout (and Windwall and Sentry from your air flyout). A new shaman who used it at first login had no fire totem to pick, so the fire button said "No totem assigned" and Call of the Elements had no fire totem to drop. Using Srumar's Layout now hides no totem. If you used it before, open Totem Bar > Bar > Totems in the Flyouts and click a grayed-out totem you've learned to show it again.

### Thanks
- Thanks to Angus, Baloozi and LupoxKugelblitz for the fire totem reports.

## v3.0.9.6 (2026-11-06)

### Changes
- **Totem Coverage (WoW: Forever):** in a dungeon or raid fight, a totem's border went gray, because the game hides everyone's buffs there. Now it turns green when everyone in your party has the totem's buff, and red when someone doesn't, like outside a fight. If your party changes during the fight, the border stays gray until the fight ends.

### Fixes
- **Expiring Alerts:** turned off, it still played the sound when your Lightning Shield or Water Shield dropped. With Expiring Alerts off, none of its sounds play now. Your sound settings are kept for when you turn it back on.
- **Totem bar (WoW: Forever):** in a dungeon or raid fight, if you were out of a totem's range when the fight started, its icon could stay gray for the whole fight, even after you dropped the totem again right next to you. It now changes as soon as the totem's buff reaches you. The Totem Range Tracker's icons had the same problem and are fixed too.
- **Profiles (WoW: Forever):** characters with the same first name on one server (different last names) shared one profile choice, so switching profiles on one switched the others too, and their character settings were mixed together. Each character keeps its own choice now. After updating, they all start on the profile they were sharing. Your profiles, their names and their settings don't change.

## v3.0.9.5 (2026-11-03)

### After updating
- After updating, fully close and restart the game once: 3.0.9.5 adds new files (the Loadout List and the zone names for Auto Loadout Groups), and a /reload alone does not load them.

### New
- **Auto Loadout Groups** (Settings > Bars > Loadouts > Loadouts): put your loadouts in groups for the places you use them. Make an Auto Loadout Group for a zone (The Molten Core, Ragefire Chasm, any zone), or for any raid, any dungeon, any battleground or arena, or outside. Drag loadouts onto the group's row: they show in your loadout flyout only there, and when you enter you're switched to the group's first loadout (On Entry under it; never in a fight, it waits until the fight ends). Raid names are in red. A group can also keep your other loadouts in the flyout there, or show only its own. On WoW: Forever a raid group can ask the raid's shamans for Fire, Frost or Nature Resistance when you enter. Edit under a group's name changes or deletes it; drag its name to move the whole group.
- **Zone names fill in as you type** in the group window: every dungeon, raid and battleground in the game, every zone on its map and every place you've been, with Did you mean for a typo. Capital letters, extra spaces and a leading The don't matter, so Molten Core is The Molten Core.
- **Loadout List** (Loadouts > Loadout List): the loadouts that show where you are, each with its four totems; click one to switch to it. Scale, Background Opacity and Visible Rows; move it in Unlock UI.
- **Hide a loadout** from your flyout without deleting it: click it on the Loadouts page (gray: hidden). **Search Loadouts** finds one by name.
- **Call of the Ancestors and Call of the Spirits loadouts** (WoW: Forever): Add Call of the Ancestors Loadout and Add Call of the Spirits Loadout make a loadout tied to that Blizzard totem set, with the totems the set holds. Picking a set in a loadout's right-click menu makes it for you if you never did.
- **As many loadouts as you like** (was 8): the flyout grows with them.
- **Loadouts switch** in the settings sidebar: off, there's no loadout bar and nothing switches.
- **Clock Sweep for the pulse** (Settings > Bars > Totem Bar > Duration Bars): Pulse Bar Position has a new choice, On Icon (Clock Sweep). A pulsing totem's icon fills up like a clock until its next pulse, instead of a bar sliding down it. It takes the pulse bar's color (Pulse Bar Color, or your theme's). The On Icon you had is called On Icon (Sliding Bar) now. The setup tour has it too.
- **Time left at the top or bottom of the icon** (Duration Bars): Time Left Position has On Icon (Top), On Icon (Center) and On Icon (Bottom). On Icon (Center) is the On Icon you had.
- **Inside Bar (Center)** for Time Left Position and Pulse Time Position (Duration Bars).

### Changes
- **Auto-Switch is gone:** Auto Loadout Groups take its place. Its old settings and rules (target and boss rules too) don't carry over: make a group for each place.
- A group's switch says so in your chat; Show Loadout Changes in My Chat (Loadouts) turns that off.
- **Auto-Assign** (Totem Assignments, WoW: Forever): the raid-wide totems go round the raid first. One shaman drops Windfury (an Enhancement shaman first), the next Grace of Air, one Strength of Earth, and nobody Flametongue while Windfury is down. So the raid has all of them before anyone doubles up. A raid-wide totem someone you can't change already drops isn't doubled. The other totems still follow each party's makeup.
- **Auto-Assign:** a shaman with Guardian Totems gets Stoneskin Totem (the talent makes it stronger). The other shamans' talents and spec reach you from their ShamanPower 3.0.9.5 on WoW: Forever.
- Cooldown Bar: Sweep Style's Radial Swipe is called Clock Sweep now, like on the Totem Bar.
- ShamanPower's libraries are on their newest versions (AceDB-3.0, and LibSharedMedia-3.0 on WoW: Forever).
- **Loadout Bar:** it starts left of the middle of the screen instead of low down over your action bars (if you never moved it). Reset in Unlock UI puts it there too.
- **WoW: Forever's November 2 shaman changes:**
  - Lava Burst is out of the game, so it's gone from Ready Reminders, the trainer reminder and the setup tour. Call of Thunder, the talent in its place, counts as Elemental for the spec under your name in Totem Assignments.
  - Totemic Projection is now Totemic Call. Your totems come to you, so after it the totem range is measured from where you stand, and the minimap totem markers stay up.
  - Elemental Mastery is now Lightning Mastery on the Cooldown Bar, in Ready Reminders and in the setup tour.
  - These names are the game's own, so they change when the game does. The Cooldown Bar's Totemic Recall is called Totemic Recall on WoW: Forever, so it isn't mixed up with the new Totemic Call.

### Fixes
- **Cooldown Bar keys:** after a change that rebuilt the cooldown bar (a setting, a profile, a talent), the shield key kept casting the shield the button had when you logged in, and the weapon imbue key the old imbue, while clicking the button cast the right one. The keys follow the button again.
- **Reactive Totems:** no alert for a debuff you have nothing learned to answer. Fear needs Tremor Totem; poison needs Poison Cleansing Totem or Cure Poison; disease needs Disease Cleansing Totem or Cure Disease.
- **Supporters** (Settings > General > Supporters): a long name wraps onto more lines instead of being cut off.
- **Setup tour, Duration Bars:** the preview's times were drawn under the pulse sweep and the cooldown sweep. They're on top now, as on your bar.
- **Party dots** (WoW: Forever, in a fight): the red dots for party members out of range were drawn under the totem's picture, on the icon above a button that shows the totem you dropped (and on the button itself), so only their edges showed. They're drawn on top now.

### Thanks
- Thanks to Miska for the Clock Sweep, the new time spots and the Reactive Totems fix.

## v3.0.9.4 (2026-10-21)

### After updating
- After updating, fully close and restart the game once: 3.0.9.4 adds a new file (the Supporters page), and a /reload alone does not load it.

### New
- **Out of range in fights, dungeons and raids too** (WoW: Forever; Totem Bar and Totem Range Tracker): in a fight a totem's button now grays out when you leave its range and comes back in color when you return, in dungeons and raids as well, for every totem whose buff lands on you (Strength of Earth, Stoneskin, Flametongue, Frost Resistance, Fire Resistance, Mana Spring, Healing Stream, Mana Tide, Windfury, Grace of Air, Grounding, Nature Resistance, Windwall). Before, it kept what it showed when the fight started. The Totem Range Tracker's icons do the same.
- **Grounding Totem** is tracked like the other buff totems (WoW: Forever): its Out of Range look on the Totem Bar, the Totem Range Tracker, party dots and counters, Party Coverage, the Party Strip and its minimap ring.
- **Supporters** (Settings > General > Supporters): the people who support ShamanPower on Patreon. Earthen Ring supporters come first, their names in gold, then every supporter. The page's Support on Patreon button copies the link.
- **Patreon button** at the bottom of the settings window, beside Discord, CurseForge and GitHub: it copies the link to ShamanPower's Patreon.

### Changes
- ShamanPower's libraries are on their newest versions (Ace3, LibDBIcon-1.0, LibUIDropDownMenu, and LibSharedMedia-3.0 on WoW: Forever). A new profile's name can be up to 50 letters. Each character keeps the profile it uses.
- Every Discord link in ShamanPower uses the server's own address now, discord.gg/shamanpower: the Discord buttons, General > Main, What's New, /sp share and /sp support.

### Fixes
- **Profiles** (Settings > General > Profiles): with some other addons installed (ones carrying a newer Ace3), the page lost Export This Profile, Import as New Profile, Built-in Layouts and its plain wording. They stay now.

## v3.0.9.3 (2026-10-20)

### New
- **Number Sizes** (Settings > Appearance > Fonts & Textures): one place to size every cooldown number and time left, each with its own slider. **Totem Bar Cooldown Numbers** is new: the number on a totem's button while its cooldown runs, on the bar, its flyouts and Totem Rows, had no size setting before (Auto keeps its usual size). **Totem Bar Time Left**, **Totem Bar Pulse Time** and **Cooldown Bar Time Text** are the same settings as on their own pages, here too (grayed while that text is turned off there). **Ready Reminders Countdown** and **Ready Reminders Time Left** size every icon at once (Auto keeps each look's own size); a size picked in an icon's own right-click menu still wins. **Reset Number Sizes** puts them all back.

## v3.0.9.2 (2026-10-20)

### After updating
- After updating, fully close and restart the game once: 3.0.9.2 adds a new file (the Maelstrom Weapon reminder), and a /reload alone does not load it.

### New
- **Maelstrom Weapon Ready Reminder** (WoW: Forever; Settings > Alerts & Reminders > Ready Reminders): Maelstrom Weapon is in the Spells row (off until you click it). It shows your stacks of the buff instead of a cooldown, in the Look you pick from its right-click menu (seven of them): **Icon + Stack Number** (the count over the icon, gold at 5), **Charge Bar** (the icon with a 5-part bar under it, as Shield Charges draws it), **Charge Bar Only** (the five parts alone, no icon, with gaps between them: Size sets its width, Stacks > Bar Height its height), **Wings** (Blizzard's own Maelstrom picture, a piece more per stack, the whole emblem at 5), **Fill** (that emblem lighting up from the bottom a fifth per stack), **Fill The Icon** (the same on the spell's icon) or **Storm Glow** (the icon's glow brighter with every stack). Show: While You Have Stacks, Only At 5 Stacks, or Always (0 too, dimmed). The Stacks group adds the count to any look, Time Left (the buff's time as a number, or Drain: the look going gray from the top as it runs out), Stack Color and Color At 5 Stacks (both carried by your themes). At 5 Stacks plays its Effect (Glow, Pulse or both; on Wings and Fill the emblem itself glows or pulses) and can play a sound. Everything works in a fight. Wings and Fill are three icons wide, so in Grid and Rows placement they keep a spot of their own (Move the Icons boxes it). Not on TBC Anniversary, which has no Maelstrom Weapon.
- **Ready Reminders: Stoneclaw Totem and Reincarnation** (Settings > Alerts & Reminders > Ready Reminders): both are in the Spells row, off until you click them (a reviewer's ask).
- **Ready Reminders: When Out of Mana** (each icon's right-click menu, under Effects & Sound): while you don't have the mana for the spell, the icon can take a color (Tint The Icon: ShamanPower's out-of-mana blue to start, any color you pick) and play an effect of its own: a glow in its own Glow Shape and Glow Color (Proc Glow too), a pulse, or both. It works in a fight too. While your target is out of range, the Out of Range look shows instead of the tint. Both colors are carried by your themes, and Copy Out of Mana Effects To All Icons puts one icon's setup on the rest. Off to start.
- **Maelstrom Weapon: Test Icon** (WoW: Forever; its right-click menu, at the bottom): plays the look you picked on the icon, the stacks counting up from 1 to 5, so you can see it before your first stack.
- **Totem Range Tracker: each totem its own look** (Settings > Group Tools > Totem Range Tracker): right-click a totem under Totems to Track for its menu, laid out like a Ready Reminder's: Show (Always, While Totem Is Down, Only While I'm in Range), Appearance (Icon Size, Opacity, Show Name, the OUT OF RANGE and MISSING text, Glow Shape with Proc Glow), When In Range (a glow, a pulse or both), When Out of Range (Red as always, Gray, Dim or Full Color, plus a glow, a pulse or both) and When Missing (Gray, Dim or Full Color). Each group copies to all icons or one you pick; Copy Settings To... and Reset This Totem are at the bottom. The page's Look band is now Overlay (Layout, Overlay Opacity, Hide Border and Title): Icon Size, Hide Names and Show Totem Icons moved into the menus, and what you had there is every totem's start, so nothing changes until you set a totem's own. The glow colors are carried by your themes (a reviewer's ask).
- **Totem Bar: each totem its own effects** (Settings > Bars > Totem Bar > Bar, right-click a totem in the Totems row): under Effects & Sound, Effects Look (Standard, Elemental or Signal, with Signature Moves), When Destroyed (its effect, style and the Red X Until Recast, with Keep the Red X), When It Expires, Expiring Soon (its style and seconds), Out of Range (Gray as always, a Glow in its own Glow Shape and color, Gray + Glow, or Nothing) and, on a totem that counts as temporary, Put Your Usual Totem Back (Remind Me, its style, BACK on the button, the text alert, and its test). Each group has Apply to All Totems and Apply to All <Element> Totems, Copy / Paste / Copy Settings To... carry them too, and Test This Totem's Effects at the bottom plays them. The Effects tab is gone: everything on it is in these menus, and what you had there is every totem's start, so nothing changes until you set a totem's own. Proc Glow is a new style for Totem Destroyed, Totem Expired and Totem Expiring Soon, and the Out of Range glow color is carried by your themes (a reviewer's ask).

### Changes
- **Minimap menu:** the eight Totem Bar Style rows are gone, so the menu is short again: Open Settings, your loadouts, Totem Assignments, Unlock UI, Keybind Mode and What's New. Pick your style in Settings > Bars > Totem Bar > Style.
- **Totemic Recall (Settings > Bars):** its icon and all of its settings are on the page of the bar it sits on: Totem Bar > Bar (after Drop All) when its Bar setting is Totem Bar, the Cooldown Bar page when it's Cooldown Bar. Switching its Bar takes you to the other page with its settings still open. The settings search follows it too.
- **Shield tracking in fights (WoW: Forever):** the shield popup, its chat line and the Shield Charges page say what the setting does in plainer words, naming Lightning Shield and Water Shield.
- **Space Between Icons** (Totem Bar > Bar and the Cooldown Bar page, under Move): the space between the bar's buttons, so glows have room, beside Bar Size. The same setting as Button Spacing on Appearance: change it in either place.
- **Unlock UI: Snap to Boxes and Snap to Grid** (the Unlock UI bar; a reviewer's ask): turning Snapping off still lined dropped boxes up with the grid while it showed. Snapping is now Snap to Boxes (other boxes and the screen center), and the grid has its own switch, Snap to Grid, beside Show Grid and shown while the grid is. They're one or the other: turning either on turns the other off, and with both off a box stays exactly where you drop it. Snap to Boxes is on to start, as Snapping was.
- **Ready Reminders > Appearance:** beside Copy Appearance To All Icons, Copy Appearance To... puts this icon's appearance on one icon you pick, and with Rows placement Copy Appearance To This Row puts it on the rest of its row.
- **Ready Reminders: Time Left Size** (an icon's buff, under its Buff group > Time Left): the buff's time left can be bigger or smaller per icon, next to the Countdown Text Size each icon already has under While On Cooldown (a reviewer's ask). Auto to start.

### Fixes
- **Profiles (Settings > Profiles):** Copy Settings to This Profile and Delete Selected Profile showed a Lua error and did nothing. Both work again.
- **Duration Bars (Settings > Bars > Totem Bar > Duration Bars):** with the pulse bar on the icon, it was drawn over the pulse time and the totem's time left. Both times now show on top of it, on the Normal bar, the Pop-Out Trackers and Dropped Totems.
- **Cooldown numbers on icons:** the cooldown's sweep (Radial, Grays Out, Fills Back In), the progress bar and the pulse bar on the icon were drawn over the cooldown number and the time texts on the Totem Bar, its flyouts, Totem Rows, the Cooldown Bar and the Ready Reminders. The numbers, times and keybinds now always show on top. The pulse bar on the icon now sits under the cooldown's sweep, like the icon itself.
- **Totem Bar: the out-of-range gray** (Totem Bar > Bar): with party dots, range counters and Raid Coverage all off, a totem's button never grayed out when you walked out of its range: it only caught up when something else redrew the bar. It updates on its own now, twice a second while a totem is down.
- **TotemTimers Style, Single Totem and Dynamic (PvP)** (Settings > Bars > Totem Bar > Style): when the totem you dropped took over its button (Earthbind cast from the flyout with Stoneskin assigned), the button showed the assigned totem's cooldown, so Earthbind's never showed there. The button now shows the cooldown of the totem on it (a reviewer's report).
- **Set Up The Cooldown Manager** (WoW: Forever; Settings > Alerts & Reminders > Shield Charges, and the shield popup): it could leave the game's other icons showing. With your shield already tracked the switch only hid the shield icon, a ShamanPower layout made before kept whatever was in it, and a spell learned after the setup showed up in the game's bars. The setup now always leaves ShamanPower's layout tracking only Lightning Shield and Water Shield, with everything else out of sight (spells you learn later too), and turning the switch on sets it up again whenever that layout isn't whole (a reviewer's report).
- **Dropped Totems (each totem's menu on Settings > Bars > Totem Bar > Bar):** Totem Destroyed, Totem Expired and the Red X never showed with the Dropped Totems style, because the totem's picture left the bar with the totem. The picture now stays up for its effect. With Keep the Red X Until Recast on, the X and its picture stay until the fight ends, then a few seconds more, or until you drop that element again; out of a fight the X fades after 5 seconds as usual.
- **Totem cooldowns (WoW: Forever):** in a fight, a totem you cast that wasn't the one on your bar showed no cooldown on its flyout or on Totem Rows; only the totem on the bar did. Every totem shows its cooldown now, wherever you cast it from.

### Thanks
- Thanks to Miska for three fixes in this release, and to interslice for the totem cooldown report and the Totemic Recall question.

## v3.0.9.1 (2026-10-17)

### After updating
- After updating, fully close and restart the game once: 3.0.9.1 adds new files (Click Through, the cooldown bar's Hide Out of Combat, the Appearance page, the page layouts), and a /reload alone does not load them.

### New
- **Totems In The Flyouts: your own order** (Settings > Bars > Totem Bar > Bar > Totems In The Flyouts): Drag a totem earlier or later within its element on the Totem Bar page, or right-click it: Earlier In The Flyout, Later In The Flyout, Put Back The Usual Order. The flyout follows your order, and a totem you learn later goes to the end of its element. Nothing dragged: the game's order, as before.
- **Party Strip: Only While The Totem Is Down** (Settings > Group Tools > Party Buff Tracker > Party Strip > Totems): A new switch on the Party Strip's Totems card: a totem's line shows only while that totem is down. Off, the strip is as it was.
- **Expiring Alerts: Grow Upward and Line Spacing** (Settings > Alerts & Reminders > Expiring Alerts): Grow Upward stacks the second and third alerts above the first instead of below it. Line Spacing sets the space between them (40, as it has always been).
- **Shield Charges: When It's Gone on the charge bar** (Settings > Alerts & Reminders > Shield Charges): With the icon off and the charge bar on, the bar plays When It's Gone instead of sitting there as an empty box: Glow lights the bar's edges, Pulse lights its track. With both the icon and the bar on, the icon alone plays it, as before.
- **Dropped Totems** (Settings > Bars > Totem Bar > Style > Totem Bar Style): A totem bar style that is only the totems you have down, nothing else: a totem appears the moment it lands and goes the moment it ends, in a fight too. Whatever is down sits centered as a group, in element order, and the others slide over as one lands or ends. Each totem shows its icon, its duration bar and time, its pulse bar and the Effects you already have, by the settings you already have. No flyouts, no clicks, no Drop All; your keybinds still cast.
- **Click Through The Totem Bar and The Cooldown Bar** (Settings > Bars > Totem Bar > Clicks): Off, In Combat or Always: the bar ignores the mouse. No tooltip when you mouse over it mid-fight, no click, no flyout from hovering, and a click lands on whatever is behind the bar. Your keybinds still cast and still open the flyouts. In Combat turns it on the moment a fight starts, shuts any flyout you had open, and turns it off again when the fight ends. The cooldown bar has the same choice on its page.
- **Loadouts Remember the Totem Bar Order** (Settings > Bars > Loadouts): A switch, off until you turn it on. On, a loadout you save or update also keeps the order of the four element buttons on the totem bar, and switching to it puts that order on the bar. A loadout saved before you turned it on carries no order until you update it. Thanks to xxqueuexx for the ask.
- **Raid Coverage** (WoW: Forever; Settings > Group Tools > Party Buff Tracker > Raid Coverage): its own tab, its own panel and its own settings, apart from Party Coverage (the Coverage tab, now named Party Coverage, unchanged). Turn it on, then click a raid-wide totem's icon to turn its cell on: in a raid, each one you have down (Strength of Earth, Grace of Air, Windfury, Flametongue, Fire / Frost / Nature Resistance) gets a cell in the Raid Coverage panel: the icon, who it watches and how many of them have the buff (Melee 7/9), then the names of the ones who do not. Right-click a totem's icon for who it watches: Melee, Ranged, Tanks, Healers, Everyone, or Custom (classes, the specs that matter, people by name), with Copy Who It Watches To and Reset. Only Show Who Is Missing, Show How Many Have It, Don't Show Names (the icon and its line only), the panel's size, opacity, text size and color, layout and background, Place Each Totem Freely (each cell on its own, ALT+drag or Unlock UI, one box per cell) and a Move button are on the tab; Unlock UI has a Raid Coverage box. Party Coverage and Raid Coverage run side by side: both on, one on or none. In a fight inside an instance the game draws the names itself.
- **Cooldown Bar: Hide Out of Combat** (Settings > Appearance > Visibility > Cooldown Bar Auto-Hide, beside the totem bar's): The cooldown bar can hide when you are not in combat, as the totem bar can, with its own rows beside the totem bar's: the game brings it back the moment a fight starts. Fade Instead of Hide and Faded Opacity keep it dim but there instead, Smooth Fade glides between the two, and Show When I Have a Target brings it back while you target something you can attack.

### Changes
- Totem Rows: a row's clicks follow the bar you see. With the main totem bar showing, the rows are flyouts: left-click casts, right-click sets your assigned totem, whatever Right-Click Pulls That Totem Back says. With Show Main Totem Bar off, the rows stand in for the bar: right-click is Totemic Call, or pulls that totem back by your Clicks settings, and Shift+right-click sets your assigned totem (your keybinds drop it).
- Show Items Only When Running Out: an item out of sight no longer leaves a gap. The cooldown bar lays itself out again the moment an item hides or shows, centered on what you see. In a fight the game locks positions, so an item coming into sight then appears at the bar's end and takes its place when the fight ends.
- Ready Reminders, Rows placement: drag a spell from Not On A Row up onto a row, or from a row down to Not On A Row to take it off your screen (On Row in its right-click menu still does both). On Row now sits at the bottom of that menu, next to Hide This Icon, where it is easier to find.
- Ready Reminders, Rows placement: Copy Settings To This Row, its own line under Copy Settings To... in a spell's right-click menu: one click puts that icon's settings on every other icon on its row, so each row can have a look of its own.
- Ready Reminders: Icon Shape is each icon's own now (right-click > Look > Icon Shape): a circle Earth Shock beside a square Stormstrike. Use Shared Shape, the first choice, keeps an icon on the shape every icon shares (General > Themes), which is where every icon starts, so nothing changes until you pick one.
- Unlock UI: what you drag moves with its box now, the icons inside the gold box, holding still (its glows and pulses pause while you hold it), and a faint box with its name and "was here" marks the old spot until you let go. Every box, the bars included.
- Every right-click menu is laid out the same way now (from G's review of all of them): the icon itself first (Hide / Show This Icon), then when it shows, then Appearance, then what it does at its moments (When Ready, When It's Gone, Out of Range, Sound...), then where it sits, then Copy / Paste / Reset, then its tests and keys. Nothing was removed. Renamed so the same thing has the same name everywhere: Look is Appearance, Icon Size is Size, Icon Edge is Border, Show Spell Name is Show Name, Proc Glow Thickness is Glow Thickness, Keybind is Keys with Open Keybind Mode..., Hide This Spell / Item / Button / Shield are Hide This Icon (Reset the same), Return It to the Bar is Return to Bar, every menu's show rule is Show, the glow's shape, color and thickness sit under Appearance, a color row opens its picker straight away, a setting shared beyond one icon says how far it reaches (Every Bar, Shared), and a row that does nothing right now is grayed with the reason.
- Plainer words all through the settings and the right-click menus (from G's rewording pass, with my own words kept where they are the names everyone uses): every menu's show rule is "Show" now, with choices that say when ("Always (Dim on Cooldown)", "When Almost Ready, Keep Until Used", "While Shield Is Active"); seconds say so ("Running Out (Seconds Left)"); effect names describe the picture ("Shrinking Border", "Corner Mark", "Blinking Border and Corner Mark"); actions start with a verb ("Move Earlier in Flyout", "Open Keybind Mode...", "Copy Totems to Set"); the reset buttons say what they reset; long tooltips are one plain sentence; the Profiles page speaks English instead of database. Nothing moved, nothing removed, no saved setting changed.
- Appearance holds every look now: Themes and Fonts & Textures moved in as its first two tabs (they were General's second and third tabs, where players asking how to customize never found them), the two window sliders from General's Interface tab ride on Fonts & Textures as a Windows band, and Textures & Colors is Colors & Borders, which is what it holds. General keeps Main, Keybinds and Reset. Nothing on those tabs changed; every link and note in the addon points at the new places.
- The settings window can be dragged past the edge of the screen now, as far as you like, as long as a strip of it stays on screen to drag it back by: slide it aside to watch what a setting changes behind it.
- Appearance, laid out again (from G's review of the page): it sits under GENERAL now, beside General, since it is how the bars look, not a totem bar page. A Cooldown Bar tab beside Totem Bar with the same rows in the same order (Layout, Scale, Button Spacing, Icon Shape, Opacity, Hide Background and Border, the panel's background and border colors); the totem bar's panel textures and status colors on its Totem Bar tab; Element Colors first on Textures & Colors, then Low-Mana Tint and the shared border rows in their own bands (Panel Edge Style, Keep Icon Borders Square, the element-colored icon borders with their thickness, the border gradient); the shield's and the weapon imbue's flyout rows beside the totem flyouts' on Flyouts, with the flyout borders; Out Of The Way's shared faded opacity and the keybind text rows on Visibility; a line under each band saying what it is for, and plainer labels. Every row is still where it was too: nothing left a right-click menu or another page.
- Right-click menus, grouped under headings (from G's pass over every menu): each menu's rows sit under small headings now, Show, Appearance, Effects & Sound, Position & Keys, Copy & Reset, then its tests, in that order on every menu, with the page's element dot beside each heading. A group of one row gets no heading, nothing nests any deeper than it did, and every row is still there. A menu may stand 500 px tall before it scrolls (420 before), so the fullest menus show whole.
- The Profiles page shows only ShamanPower's own rows. The Ace3 library behind every addon's Profiles page hands all of them one shared list of rows, so another addon's buttons showed on mine (RXPGuides' Reload guides and UI and Reset Guide Progress, which act on RXPGuides), and my Share, Built-in Layouts and Recovery rows showed on theirs. ShamanPower keeps its own list now, both ways.
- My nine Blizzard alert sounds (Raid Warning and the rest) no longer replace another addon's sound of the same name in the shared sound lists; ShamanPower still plays its own.
- Settings: a grayed-out button, switch, dropdown or color shows its tooltip anywhere over it, not only at its very edge.
- Keybinds Still Work Even If Icon Is Turned Off (Settings > General > Keybinds): a key you bound keeps casting after you turn its icon off. Turn it on and pick the places: Totem Bar (its four buttons, Drop All, Earth Shield), Totem Flyouts (a totem you took out of its flyout) and Cooldown Bar (its items, and the shields and imbues in their flyouts). Turn the shield off on the Cooldown Bar and its key still casts your shield. With a place off, its keys do nothing while their icon is off. Before, a Totem Bar button or flyout totem turned off kept its key and a Cooldown Bar item lost it: if you had any totem icon turned off, I turned the switch on for you with Totem Bar and Totem Flyouts, so no key you use stops working.
- Every page with a row of pictures shows the pictures first: Totem Bar > Bar, Cooldown Bar, Loadouts, Controller, Totem Range Tracker, Raid Cooldowns, Party Coverage, Raid Coverage, Shield Charges, Target Tracker and Ready Reminders start with their icons; the words, Enable switch and other switches sit under them. A warning that the page cannot work (a module missing) still comes first.
- Changing the Countdown Colors preset or a Buff Timers color during a fight on WoW: Forever no longer errors on the Ready Reminders (the game's own number took its place from a reading that is a secret in a fight; it takes the addon's remembered place now).
- A tab that is one switch grays out like a module that is off (Party Coverage, Raid Coverage and Party Strip under Party Buff Tracker, Loadout Bar and Auto-Switch under Loadouts, Twisting under Totem Bar): with its Enable switch off, the whole tab goes gray and the line at the top says it is off, the switch itself still there to flip. Pages already did this through their own switch; tabs with one Enable row of their own now do the same.
- The minimap menu starts with Open Settings now; it was the last row, under everything else.
- Three more rows named like every other page's: Enable Party Strip (was Show Party Strip), Enable Auto-Switch (was Switch Loadouts Automatically) and Check Trainer Spells Now (was Check Now). Same settings, new names.
- One plain line at the top of four pages (from G's settings review): Macros says to open Esc > Macros and drag the new macros to your action bar, Twisting says what twisting is, Tremor Reminder says how it differs from Reactive Totems (a heads-up before a fear, not a reaction after one), and Raid Cooldowns names its two jobs (the caller asks, the assigned player casts). Nothing renamed, no settings changed.
- Nine labels said what they do in the wrong words (from G's settings review): Combined Shocks' icon choices are Switch Between Shocks, All Three in One Icon and One Shock (were Cycle, Split, One Shock); Expiring Alerts' Grow Upward is New Alerts Above Older Alerts; Target Tracker's nameplate sliders are Up / Down and Left / Right (Move is a button everywhere else); the Blizzard bar's Restore Blizzard Bar Scale is Reset Blizzard Bar Size, like the rows above it; Raid Resistance's Auto-Accept Resistance Requests is Accept Requests Without Asking; Pop-Out Trackers' Hide All Backgrounds is Hide Backgrounds on Current Trackers (trackers you add later keep theirs) and a tracker's Reset This Tracker is Reset Tracker Appearance (its spot stays); the Themes tooltip that still said Use General Theme says Use Selected Theme, the choice the dropdown offers; and the theme card's Next Shock Look When It's Time to Cast is Next Shock Recast Warning Style, the name the Themes tab already uses. Same settings, nothing moved.
- Ready Reminders: Lightning Bolt joined the list, off until you turn it on. It has no cooldown, so its icon is there for the Out of Range tint, like the shocks, until you have Chain Lightning (a reviewer's ask). Water Shield left the list: Shield Charges is the place for shields.
- Totem Plates (Settings > Totem Plates): a Totems row: click a totem to show or hide its plate, right-click it to mark it Important so its plate glows (Glow Style: your Glow Shape, Square, Round or Proc Glow; its own Glow Color), give it its own Size, Copy Important To the other totems, Reset. A Look band: Icon Position (above the totem, or left or right of it), Border Size, Horizontal and Vertical Offset. A Where band: Only in Arenas and Battlegrounds (off), Hide in Raids (on for a fresh setup; if you already had Totem Plates on, it stays off so nothing changes for you). The pulse timers and everything else stay as they were.
- Cooldown Numbers and Buff Timers (Settings > Appearance > Colors & Borders; a reviewer's ask): two bands of the same shape, each with a preset, three colors and a switch per bar, all off until you turn one on. Cooldown Numbers: the number a cooldown counts down with changes color as it runs, one color while more than half is left, another from the half mark down, a third under a quarter, so a 6-second shock and a 3-minute cooldown each go through all three, on the Totem Bar, the Cooldown Bar and the Ready Reminders (Combined Shocks too), in a fight as well. Buff Timers: the same rule for a time left, a totem's on its button, the shield's and the imbue's on the cooldown bar, a buff's on its reminder. Colors: ShamanPower (red, yellow, green), White / Yellow / Red, One Color the Whole Time (the first color start to end; for Cooldown Numbers that is the Totem Bar's Cooldown Text Color), or Custom. Each page carries its own switches too: Color the Cooldown Numbers and Color the Time Left on Totem Bar > Duration Bars, Color the Cooldown Numbers and Color the Shield and Imbue Timers on the Cooldown Bar page, Color the Cooldown Numbers and Color the Buff Timers on Ready Reminders.
- Weapon imbue flyout on TBC Anniversary: it offers every imbue you know again. Since 3.0.6 it left out what the button showed, and with a different imbue on each hand that hid both, so the off hand's imbue could not be put on the main hand (and with flyouts opening on click, the button's imbue could not reach the off hand). Thanks Dexter.
- Totem Assignments on WoW: Forever, now that four totems reach the whole raid: a Raid Buffs strip at the top (only while you are in a raid) shows who provides Strength of Earth, Grace of Air, Windfury and Flametongue, says "no one yet" when nobody does, and grays Flametongue while Windfury is the raid's pick (they still do not stack). Click a chip to pick the shaman who provides it. Each shaman's row shows their spec and raid group under the name, a totem that reaches the raid wears a small RAID tag and CLASH when Windfury and Flametongue are both assigned. The other shamans learn your spec from a new, optional message older versions ignore. Anniversary's window is unchanged.
- Totem Bar: Fade Elements With No Totem Down, a new switch under Behavior on the Bar tab (a reviewer's ask): the buttons whose totem is not down fade to the opacity you pick, the ones you have down stay as they are. One switch for the bar, nothing per totem, and gray still means out of range.
- Cooldown Bar: Show Progress Bars, at the top of Progress Bars and Time, now turns the bars off for every item at once (a reviewer's ask). It was on the page before but did nothing; each item's own Progress Bar setting stays saved underneath it.
- The red X that marks a destroyed totem, a dropped imbue or a gone shield can stay until you recast instead of fading after 5 seconds (a reviewer's ask): Keep the Red X Until Recast on Totem Bar > Effects, and Keep the Red X Until You Recast in the shield's and the imbue's right-click menu under Effects. Off by default: the X fades as before.
- Drop All's right-click menu: Start Over After, a slider from Never to 60 seconds, default 15 (a Discord ask). It is how long the button and the SP_DropAll macro wait after a press before the sequence starts over at the first totem; Never means it only moves on when you cast. A fight ending still starts it over.
- The Totem Assignments window lost its "Works in a raid" line under the resistance totems: it was noise.
- Move is a button everywhere now (from G's pass over every setting): Move the Totem Bar, Move the Cooldown Bar, Move the Reactive Totems, Move the Ready Reminders, Move the Ready Check List and so on, first in each page's Position band. It puts a box around only that one thing, you drag it, you press Done. Move the Totem Bar was a switch that stayed on until you turned it off, and some pages had no Move at all; Unlock UI is still the way to move everything at once. The switches that only stop dragging are Prevent Dragging / Prevent Alt-Drag, so they never read as Move; every Reset button says what it resets (Reset Reactive Totem Positions, Reset Ready Check List Position); every Test button sits in a Test band and says what it tests (Test Reactive Totems, Test Usual Totem Reminder, Test Messages (Only You See Them), Check My Character Now); and Enable is the first row of every module page.
- Same job, same widget: the Layout switches are a Layout dropdown (Horizontal / Vertical) and the hide-or-fade switches a Hide or Fade dropdown (Hide / Fade), in place of switches that read one way on one page and the other way on the next. No saved setting changed.
- Profiles: a dropdown picks and a button acts. Copy Settings From picks a profile and Copy Settings to This Profile does it; Profile to Delete picks and Delete Selected Profile does it (picking alone used to copy or delete on the spot). Reset Current Profile says what it resets, and Import a Code is Import as New Profile.
- Four pages laid out again: General > Main puts the everyday switches first (ShamanPower, When the Totem Bar Shows, Quick Actions, The Settings Window, Help, Codes for the Developer, the two codes named Support Code and Feature Use Code with a line each saying what they are for); Totem Bar > Bar keeps its icon rows exactly where they were and ends in a Position & Size band, Move the Totem Bar with a Bar Size slider under it (the same setting as Scale on Appearance > Totem Bar, which stays); Totem Bar > Duration Bars is three bands, Totem Duration, Cooldown and Pulse Timer, each with a line saying what it holds; General > Reset is Find My Bars (the three checks, Center Both Bars, Unlock UI), then Reset (Reset to Defaults with a line saying what it resets, Restore My Previous Setup when there is one), then Setup. The Cooldown Bar page starts with its Show switch, with Position before Effects and its test in a Test band.
- Reset This Page is Reset Page Settings, and it leaves positions and the drag locks alone (they have their own Reset buttons). Unlock UI (move everything) is Unlock UI, in the minimap menu and the settings.
- The Support Code (General > Main > Codes for the Developer > Support Code, or /sp support) knows 3.0.9.1: the setup code inside it lists the 17 features added since 3.0.8 (Raid Coverage, Cooldown Numbers and Buff Timers, Keybinds Still Work, Click Through, the flyout order and the rest), and it says which keys Keybinds Still Work took over and how the game counts down the cooldown numbers it colors, so I can answer a "my key does nothing" or "the colors never change" question from the code alone.

### Fixes
- Hide When No Totems in a fight: the bar comes back mid-fight in three more cases. With Totem Rows on, the rows come back too (the 3.0.8 note said they could not). With Dropped Totems, only the pictures come back, not the Normal bar's buttons under them. And when another addon hides the player frame (unit-frame addons do), the game's own totem frame that ShamanPower listens to could never show, so the bar stayed hidden until the fight ended; it listens from under the screen's root frame then. Thanks to sopaaaaaa for the report.
- Red X When It's Gone is its own switch now (a shield's or the imbue's right-click menu > Effects, the Totem Bar's Red X Until Recast, the Cooldown Bar Effects page): it shows on its own, with the Gone animation off as well, and an imbue or shield back clears its X whatever the switches say. Switching it off clears an X on a button at once, and Keep the Red X Until You Recast switched off lets a held X fade. Before this the X rows hid under the animation's switch, an X could stay on the imbue button after the imbue was back, and only a /reload took it off. On the Totem Bar, Red X Until Recast reads as on only where Totem Destroyed was on, once, so nothing changes for anyone.
- A setup code carries Your Themes now (Profiles > Export This Profile): the saved themes from General > Themes come along to another account or game, and the profile keeps pointing at its own theme after the import. A theme with the same name as one already there is replaced; the rest stay. Codes made before this are still fine, they just bring no themes.
- Importing a setup code (Profiles > Import a Code) and Restore My Previous Setup now end with the reload prompt. The import put every setting in place but could only re-apply part of it live: the bars' size and look, the cooldown bar's items, the shields, the alerts and the themes came up fully only on the next reload, so an import looked half-applied until then.
- The Drop All button (and Totemic Call on the totem bar) now takes the Totem Bar Icon Shape: Flat, Rounded and Circle used to leave it square.
- The setup tour's last page: the What's New button said "3.0" no matter which version you had. It now names the version you installed.
- Elemental Mastery is back on WoW: Forever (the 10-15 patch made it Elemental's 31-point talent again), and ShamanPower had it marked as a spell nothing can learn there. Fixed: its Cooldown Bar item shows once you have the talent, its Ready Reminder is back (15 seconds of faster Lightning Bolt and Lava Burst with no Chain Lightning cooldown), the setup tour offers it to Elemental, and the tour's old "off" for the Cooldown Bar item is cleared once on Forever, since nobody could have chosen it.
- WoW: Forever's 10-15 patch moved spell ranks and ShamanPower's lists followed: Lava Burst has a rank 4 at 60 (ranks 2 and 3 now at 40 and 50) and Mana Tide Totem a new rank at 38 with rank 4 at 58. The rank lists, Trainer Reminder, Raid Cooldowns' call alerts, the party and range trackers' aura lists and Totem Plates all know the new ranks.
- Tranquil Air Totem is gone from WoW: Forever, so it left ShamanPower's Forever build: no longer in the Air flyout, the assignment cycle or the Totem Range Tracker's list. Anniversary keeps it. A saved assignment that pointed at it stays saved.
- Raid Resistance on WoW: Forever: when it picks the shaman who gives up the least, Windfury, Flametongue and Grace of Air now count as the raid's loss, not one party's, since the 10-15 patch made them raid wide. A shaman whose totem another shaman also provides costs almost nothing to switch.
- Next Shock on WoW: Forever: until it has seen your Flame Shock's real length, it assumed 12 seconds. With the 10-15 patch Call of Flame adds 3, 6 or 9 seconds, so the guess now follows your talent rank, and a talent change makes it learn the length again.
- The Totem Range Tracker jumped back to the middle of the screen after a move in Unlock UI (a reviewer's bug). It saved where the mover left it as an offset from the center, when the mover anchors to a corner. It keeps the whole anchor now.

### Thanks
- Thanks to Saws for the Click Through idea.
- Thanks to xxqueuexx for the loadout order ask and to sopaaaaaa for the Hide When No Totems report.

## v3.0.8 (2026-10-10)

### After updating
- After updating, fully close and restart the game once: 3.0.8 adds new files (the settings pages, the Old Settings Look, Put Your Usual Totem Back, the controller bar), and a /reload alone does not load them.

### New
- **Proc Glow** (Settings > General > Themes > Glow Shape, also on Ready Reminders): a third Glow Shape, the game's own proc art, a ring just outside the icon. The ready glow, the alert glows and the pulse flash all follow it, with a Proc Glow Thickness slider next to it. On Ready Reminders every icon has its own Glow Shape and thickness (and Copy When Ready To All Icons carries them). Square stays the default.
- **Out Of The Way** (Settings > Appearance > Visibility > Out Of The Way): one switch that gets ShamanPower's displays out of the way, and brings them back the moment they could matter: out of a fight, not inside an instance, and with no enemy targeted (red or yellow), they hide or fade to your Faded Opacity; Where picks a city or inn only, or anywhere outside a fight. Any one of those ending brings everything back at once. Under the switch, one line per module (Ready Reminders, Shield Charges, Cooldown Bar, Totem Bar, Loadout Bar, Controller Bar, Expiring Alerts, Earth Shield Tracker, Party Buff Tracker). Off to start.
- **Ready Reminders: Ready Flash has its own tab** (Settings > Alerts & Reminders > Ready Reminders > Ready Flash): the page is two tabs now, Icons (as it was) and Ready Flash. Click a spell on the Ready Flash tab to flash it when it is ready (an icon is not needed any more, so Show's Never (Ready Flash Only) is gone), one look every flash shares with a Test button, when it plays (Only For Cooldowns Over, Flash Early, a new Only In Combat), and its spot; a spell's menu there keeps only on or off, Flash Early and a spot of its own with its own size. Settings carried over; nothing stopped flashing.
- **Ready Reminders: Weapon Set** (Settings > Ready Reminders > Spells): a new entry, always on screen, showing what you hold with the item's own icon and a word under it: your shield (a one-hander and shield), your two-hander, your off-hand weapon (two weapons) or your weapon alone, changing the moment you swap, in a fight too. Glow While Holding picks the set that makes it glow; Sound On A Swap and Ready Flash On A Swap say so the moment you change. Off to start, on both games.
- **Ready Reminders: Stormstrike's cooldown reset** (WoW: Forever; right-click Stormstrike > When The Cooldown Resets): a tank's dodge or parry resets Stormstrike's cooldown, and the reminder used to just turn ready, the same as a cooldown that ran out. Now the icon can play a gold burst (the Proc Glow ring, in your color), the word RESET, your Ready Flash saying Stormstrike reset!, and a sound of its own, each its own switch; the reset's sound plays in place of the Ready sound. Everything off to start.
- **Ready Reminders: a buff can replace the icon** (an icon's buff group > Show The Buff): Replaces The Icon. While the buff (Improved Stormstrike and the others) is on you, its own picture takes the spell icon's place, with its time in the corner; when it ends, the spell icon is back.
- **Expiring Alerts: shield gone, in a fight on WoW: Forever**: the Lightning / Water Shield gone alert now fires in a fight on Forever too, the moment the last orb goes (the game's Cooldown Manager tells ShamanPower: your shield in its Tracked Buffs; ShamanPower sets that up for you with one reload, and hides that icon; the Set Up The Cooldown Manager switch on the Shield Charges page turns that off). Before, a shield that fell off in a fight was reported only when the fight ended.
- **Shield Charges: When It's Gone** (each shield's menu): at 0 charges, or with no shield up, the icon plays a glow (in your Glow Shape and color, Proc Glow too), a pulse, or both, until a shield is up again. Each shield has its own. In a fight on WoW: Forever the game's Cooldown Manager tells ShamanPower the moment your shield goes: it needs your shield in the Cooldown Manager's Tracked Buffs (ShamanPower sets that up for you with one reload, and hides that icon; the Set Up The Cooldown Manager switch on the Shield Charges page turns that off). Also fixed: in a fight on Forever the charge bar sat over the icon instead of beside it.
- **Ready Reminders: Weapon Imbue** (Settings > Ready Reminders > Spells): a new entry that shows while an imbue is missing (the main hand; with two weapons, either hand), with the icon of the imbue you last had on, and lights up like any ready spell: glow, sound, flash. While your imbues are on it counts the shorter one down, or hides, as the icon's Show setting says. Off until you turn it on.
- **Ready Reminders: Glow Only In Combat** (each icon's When Ready menu): out of a fight the icon shows with no glow, and the glow comes when a fight starts. Off by default; Copy When Ready To All Icons carries it.
- **Time Only While Running Out** (Settings > Cooldown Bar > Effects, and the shield item's menu): the shield's time stays out of sight while there is plenty left, and shows the moment the shield is running out (Running Out At). In a fight on WoW: Forever the game draws that time itself, exact to the second. Off to start.
- **Glow While Missing** (Settings > Cooldown Bar > Effects, and each shield / imbue item's menu): next to Turns Red While Missing: while your shield or a weapon imbue is gone, the button's edges glow red until you cast it again, and Proc Glow plays round it when that is your Glow Shape. In a fight on WoW: Forever the shield's glow sits under the game's shield icon, so it shows the moment the icon goes.
- **Ready Reminders: Rows** (Settings > Alerts & Reminders > Ready Reminders): Placement has a third choice, Rows. Build each row yourself, as many as you want, drag spells onto them and move each row on its own, with its own spacing (0 puts icons side by side, touching) and direction. In Grid the Spells row draws your grid as it fills; in Rows it draws your rows. Drag a spell in the Spells row to change the order in every placement. Spacing left Free, where it meant nothing.
- **Settings pages drawn with icons (Settings > Bars > Cooldown Bar):** The Cooldown Bar, Totem Bar, Shield Charges, Expiring Alerts, Reactive Totems, Loadouts, Coverage, Totem Range Tracker, Pop-Out Trackers and (TBC Anniversary) Raid Cooldowns pages show what they are about as a row of icons: click one to turn it on or off, right-click it for everything about it, drag it to change its place. A blue corner marks an icon with settings of its own. Search all settings still finds every setting that moved into a menu, and lands you on its row. Every page keeps Preview and Reset This Page.
- **Totem Bar page: one Bar tab (Settings > Bars > Totem Bar):** The Bar tab opens first: the four elements in the bar's order, Drop All and (TBC Anniversary) Earth Shield, with a Totems line per element (click: in or out of its flyout). Each totem's Pulse Bar, Pulse Flash, Counts As Temporary and key live in its menu. The Items, Order, Drop All and Flyouts tabs are gone: their settings moved into the menus.
- **Cooldown Bar page: each item on its own (Settings > Bars > Cooldown Bar):** Every item (shields, imbues, Signature Moves) has its own settings in its menu, with Copy, Paste and Copy To. Move the Cooldown Bar is a button at the top and unlocks only the cooldown bar.
- **Shield Charges page: each shield on its own (Settings > Alerts & Reminders > Shield Charges):** Lightning Shield, Water Shield and Earth Shield each have their own settings now (spot, look, sound), and What You See shows each shield's real display in a box of its own: click it to see the charges used up and fill again.
- **Expiring Alerts and Reactive Totems pages (Settings > Alerts & Reminders > Expiring Alerts):** A click turns one alert on or off (the old Enable Shield, Totem and Imbue Alerts switches are gone). Expiring Alerts: each totem element has its own When One Is Destroyed, When One Expires and sound, and Main Hand and Off Hand their own sound. Reactive Totems: each alert has its own look and sound.
- **Loadouts page: one tile per loadout (Settings > Bars > Loadouts):** Click a tile to switch to that loadout, right-click it to edit it, drag it to change its place, and + saves the totems on your bar as a new loadout.
- **Use the Old Settings Look (Settings > General > Main):** Every settings page as plain rows, as before 3.0.8, instead of a row of icons. Both looks change the same settings, so switch back any time. The first login after updating asks once whether you want it.
- **Unlock UI: Reset asks first (Settings > General > Main > Unlock UI):** Reset asks before it moves anything, and one box's Reset resets only that box (Ready Reminders, Ready Flash spots, Reactive Totems, Shield Charges, Coverage cells).
- **Totem Rows (Settings > Bars > Totem Bar > Style):** Every totem of every element laid out in rows, for every style but Grid. With Show Main Totem Bar off, the rows carry the duration bar, time left, pulse, party dots and effects. Keep Flyouts on Main Totem Bar keeps the flyouts too. The rows follow your Totem Bar > Clicks settings and take your theme's looks.
- **Put Your Usual Totem Back (Settings > Bars > Totem Bar > Effects):** When a temporary totem you dropped (Tremor, Grounding, Earthbind and the like) ends, that element's button glows with BACK until your usual totem is down again. It only reminds you: it never casts anything.
- **Faded Opacity goes down to 0% (Settings > Appearance > Visibility):** In 1% steps. With Fade Instead of Hide on, a bar faded to 0% is invisible, its flyouts fade with it, and bar and flyouts come back in a fight the moment a totem drops.
- **Hide When No Totems comes back mid-fight (Settings > Appearance > Visibility):** A fight that started with no totems used to keep the bar hidden until the fight ended (the game forbids an addon to show cast buttons in a fight). Now the bar comes back the moment a totem is down, in a fight too, and hides again when the last totem is gone. Hide Out of Combat and Show When I Have a Target still apply. Not for Grid style or Totem Rows, and not with Fade Instead of Hide (a faded bar already comes back).
- **Right-click clears one assignment (Settings > Bars > Totem Bar > Clicks):** With Right-Click an Assignment set to Clear Assignment, a right-click in the assignment window clears that one totem.
- **Compact style: a key for Your Shield Line (Keybind Mode (/sp bind)):** In Keybind Mode, Your Shield Line takes a key and shows it like the totem lines. So does the Earth Shield line.
- **Controller mode (Settings > Bars > Controller) (WoW: Forever):** When the game is in its gamepad look, a controller totem bar: the four elements on a d-pad cross with Drop All in the middle (or rows, or a square), with rings, pulse, countdown and the game's own button glyphs. Hold LB and the d-pad drops a totem; LB + A, B, X or Y is Drop All, Recall, your shield or your imbue; LB + RB opens a totem picker (the d-pad picks, A takes it, B closes). Your cooldowns can sit on the controller bar too, or in a box of their own (Show My Cooldowns). The keyboard totem bar and cooldown bar hide while the controller look shows (both can be turned off). Rumble is optional. Automatic to start: it shows only in the gamepad look.
- **Running out (Settings > Bars > Cooldown Bar):** Show your shield and imbues only when they are running out. Turn them red, pulse, glow, drain the frame or a bar under them, and turn the time red. A gold look when a cooldown is almost ready. A red X until you put your imbue or shield back (5 seconds at most), and red while one is missing. The totem bar's Expiring Style gains Turns red.
- **Right-Click Casts Your Other Shield (Settings > Bars > Cooldown Bar > the shield item > Clicks):** Optional: a right-click on the cooldown bar's shield button casts your other shield (Lightning or Water). Off to start.
- **Next Shock (Settings > Alerts & Reminders > Target Tracker):** In Flame Shock's right-click menu on the Target Tracker: while your Flame Shock is on your target, its icon shows Earth Shock or Frost Shock instead, and Flame Shock again in its last seconds, on your target and on every nameplate.
- **Ready Reminders: Fade Instead of Hide (Settings > Alerts & Reminders > Ready Reminders):** In each icon's right-click menu, under Only In Combat: out of a fight the icon stays on screen, faded, so you can still see what's ready.
- **Your buff on its Ready Reminder (Settings > Alerts & Reminders > Ready Reminders):** Right-click a Stormstrike, Shamanistic Rage, Elemental Mastery or Nature's Swiftness icon: show the buff it gives you in the icon's corner, as its own icon, or as an edge. On WoW: Forever this is Improved Stormstrike; on TBC Anniversary it is Stormpower and friends. In a grid the buff goes In Its Own Spot.
- **Your key on Reactive Totems alerts (Settings > Alerts & Reminders > Reactive Totems):** Show Spell Keybind: the alert shows the key you bound to that totem, and a line when no key is bound.
- **Check After Resurrection (Settings > Group Tools > Ready Check):** Once you're alive again, the Ready Check list shows what to put back.
- **Party Strip (Settings > Group Tools > Party Buff Tracker > Party Strip):** A small strip you can move, one marker per party member, for the totems you pick in its Totems row. One line per totem, or Break Up Totem List for a strip per totem. It grows and shrinks with your party and works even with no totem down.
- **Minimap ring colors (Settings > Totem Range Tracker > Minimap Markers):** Use My Own Ring Colors gives each element's range ring on the minimap a color you pick; off, the rings keep their element colors (or a theme's palette). Your colors travel with saved themes.
- **Show a Tracked Totem's Icon (Settings > Totem Range Tracker > Look):** Always (as before), Not While It's Missing, or Only While I'm in Range. The overlay shrinks to the icons it shows.

### Changes
- Every icon page's CLICK / RIGHT-CLICK line is bigger and brighter, so you see it first.
- The cooldown bar's shield flyout: the shield you pick now works in fights too.
- Compact style with Show Keybinds on Buttons on: Your Shield Line shows your shield's key.
- **WoW: Forever:** Ready Check: anything the game hides from addons right now shows under a gray COULD NOT CHECK instead of being left out. An open list checks again when the game stops hiding it.
- **WoW: Forever:** A shield you cast before your last death no longer counts while buffs are hidden.
- Tooltips show the highest rank you know instead of rank 1.
- Settings menus refuse changes in a fight and say so, instead of failing quietly.

### Fixes
- **WoW: Forever:** Flametongue Totem no longer sits gray (out of range) on the totem bar however close you stand: there it is a buff on everyone in range, not a weapon enchant, and the bar read it the enchant way. After Totemic Projection the range look follows the spot the totems moved to.
- **WoW: Forever:** Ready Check: with the sweep switched off, the any-time totem item warnings stay quiet too. Before, Warn When a Totem Item Is Missing kept warning with the module off.
- The switch beside Party Buff Tracker in the sidebar now turns the whole module off: the dots, the counters, Coverage and the Party Strip. Before, the Party Strip and Coverage stayed on screen.
- Totem Plates: the pulse timer on your own totem's plate ran from the moment the plate appeared, so it drifted from the bar's. It now runs from the totem's real drop time.
- Drop All's icon moves on only when that step's own totem is cast (any rank), never for another totem.
- Flyout clicks follow Swap Left and Right Click across profile switches, and hover flyouts keep their assign macro when swapped.
- The TotemTimers style's flyout hid the wrong totem.
- The main totem button's tooltip shows the spell again.
- Settings window: dragging the scroll bar no longer lags on long pages, a slider value past the ends stops at the track's end instead of running over the number box, and a dragged icon row shows its new order right away.
- Expiring Alerts show the totem's real icon.
- Drop All shows the totem it really drops next.
- **TBC Anniversary:** Right-click cycling backward reaches the last totem.
- Macros: the full message when a macro is made or updated.
- ES Tracker settings carry over from older versions.
- Totem Plates: a note on what WoW needs to show totem plates, with a button that turns Friendly Players and Friendly Minions on.
- Raid Cooldowns: the caller button's sweep clears properly.
- Coverage: the right icon in each cell.
- **TBC Anniversary:** Target Tracker: an error on the Themes page.
- Themes: a theme saved before an update puts the update's new settings back to their defaults, My Ring Colors survive a saved theme and a theme code, and Reactive Totems' glow is an effect, so themes leave it alone.
- Reset This Page on the Totem Bar page clears the Drop All icon too, and the icon picker's Okay waits for a fight to end.
- **WoW: Forever:** Wording that promised too much is now honest.
- Reactive Totems: the old Click to Cast Totem switch that did nothing is hidden.

Thanks to sopaaaaaa, Somatics, Alabamec, Rakii, z0mb and p0nts for the reports and ideas in this release.

## v3.0.6.3 (2026-10-07)

### New
- **Drop All Icon (Totem Bar > right-click the Drop All button > Icon):** pick any icon for the Drop All button instead of the icon of the totem it drops next. It stays put, with Call of the Elements too. Next Totem puts the usual icon back.

### Fixes
- **Drop All button (the one-totem-per-click version):** a fast double-click, or a click that cast nothing, moved the button's icon on anyway, so from then on it showed one totem and dropped the next. The icon now asks the game where the button's sequence stands, so it moves only when a totem cast goes through, and forgets its place exactly when the button does: 15 seconds after the last press, at the end of a fight, or on death.
- **Support Code with Deadly Boss Mods installed (WoW: Forever):** pressing Support Code failed with "Division by zero" when DBM was loaded. DBM brings a newer copy of a shared library (LibSerialize) that WoW: Forever can't run, and the game uses whichever copy is newest. ShamanPower now ships the library's latest version, which has the fix, so the code builds with DBM on.
- **My Assignments Follow Blizzard's Totem Bar (WoW: Forever):** it did nothing unless Call of the Elements Follows My Assignments was on too (both are on the Buttons > Mini Totem Bar page). Each now works on its own: with only the first on, a totem you pick on Blizzard's bar still becomes your assignment, and when you log in your assignments take what is on the bar; with only the second on, Blizzard's bar still follows your assignments.

## v3.0.6.2 (2026-10-07)

### Fixes
- **WoW: Forever:** your Fire totem (or Water or Air) could turn to Empty on its own after a /reload or a loading screen, and the totem you put back on Blizzard's totem bar was wiped again the next time ShamanPower loaded. ShamanPower read Blizzard's totem bar before the game had finished loading it, took the empty slots for your choice, and then wrote that Empty back over the bar. Now only a totem you change on Blizzard's bar yourself counts, a totem on Blizzard's bar fills an Empty element instead of being wiped when ShamanPower loads, and a totem you pick on Blizzard's bar during a fight is kept when the fight ends.
- **Support Code:** on WoW: Forever, pressing Support Code could fail with "could not build the support code" when your settings held something the code can't carry. The code now always builds: anything it can't carry is left out, and the code says what was left out, so I can still see your setup.

## v3.0.6.1 (2026-10-06)

### Fixes
- **The totem bar came back after you turned it off:** with Enable Totem Bar off, or Use in Party / Use when Solo off, the totem buttons showed up again after a fight, or when you picked a totem on Blizzard's own totem bar. They now stay hidden. Turning Use in Party or Use when Solo on or off also takes effect right away.
- **Dynamic Mode with Hide Out of Combat:** no more loose totem buttons left on screen after every fight.
- **WoW: Forever, Compact style:** Your Shield Line and the Earth Shield line keep showing your charges in fights, instead of going dark and saying "Not active". With Hide Out of Combat, your shield line now comes and goes with the bar.
- **Hide Out of Combat:** a bar hidden since you logged in could show up in your first fight as plain icons instead of your style. It now shows the way you set it up.
- **WoW: Forever, cooldown bar:** the Grays Out and Fills Back In sweeps on the cooldown bar and the shield button no longer show a stretched copy of the icon with hard edges in fights.
- **Party Buff Tracker:** a party member far away (in another zone, or out of sight) no longer lights your party dots or the Coverage list. On WoW: Forever the dots also only light for an element you have a totem down for: another shaman's own totems lit them.
- **Keybind Mode** shows Compact's shield line with the rest of the bar.

## v3.0.6 (2026-10-04)

### New
- **Target Tracker** (Settings > Alerts & Reminders > Target Tracker): your Flame Shock, Frost Shock and Stormstrike on your target, where you want them: a spot you place, your target's nameplate, or under the target frame. **Warn When It's Missing** grays a shock out when it isn't on your target, **Show On Every Enemy's Nameplate** puts your shocks on every mob, and the **Purge** reminder lights up when your target has a Magic buff you can remove. **Rules** switch any part on or off in a place or against a boss. It starts off: turn it on with the switch beside it.
- **Every game language:** shields, totems, imbues, alerts and reminders now work in German, French, Spanish, Russian, Portuguese, Italian, Chinese and Korean. ShamanPower finds your spells by their ID, never their English name.
- **Ready Reminders, made simple:** every setting is in each icon's right-click menu, with sliders right in the menu and **Copy To All Icons**. New: **Out of Range** (red tint, gray or dim), **Ready Flash** (a big flash when a spell is ready, which you can move), and a sound per icon.
- **The cooldown bar follows your totem bar style:** the shield and imbue buttons work the way your totems do in your style (Normal, TotemTimers, Single, Dynamic or Grid). For a different one: Cooldown Bar > Display > **Do Not Mirror Totem Bar Style**.
- **A new look for the settings:** pages lit by each group's element, the logo and new fonts; **Preview** and **Reset This Page** on every page; a module's page grays out with a **Turn On** button while the module is off; menus and tooltips got the same look. **UI Animations** (at the top of the settings sidebar) lets the settings window drop in and fly away and Unlock UI's boxes rise into place. It's off to start.
- **Tremor Reminder at boss pulls:** in dungeons and raids it comes up the moment a fight with a fearing boss starts, even without targeting the boss.
- **Sound When Your Shield Drops:** now in fights too.

### Changes
- Flyouts and the totem bar only show totems you've learned.
- Party dots and Totem Coverage count only your own totems.
- Every vertical sweep has a **Sweep Direction**.
- Cooldown bar flyouts never repeat what's on the button, and a right-click assign stays put.
- With two weapons, a right-click imbue pick is your off hand's, and the button's right-click applies it again.
- WoW: Forever: Raid Cooldowns' sound plays at its own volume, not your Dialog volume.
- WoW: Forever: Trainer Reminder matches your trainer exactly.
- WoW: Forever: keybinds for Call of the Elements, Ancestors and Spirits.
- Expiring Alerts stay quiet after logging in and after loading screens.
- Tooltips in ShamanPower's windows show at the mouse.
- The setup tour (`/spsetup`) has a Target Tracker step, right after Ready Reminders.

### Fixes
- Shields, totems and alerts didn't work in German and other non-English clients.
- In Spanish, and for a few totems in Portuguese, French, Russian and Chinese, the bar couldn't tell which totem was down: no timer, duration bar, pulse, range or party dot for it.
- TBC Anniversary: the Earth Shield macro showed a question mark on non-English clients.
- Tauren saw Nature Resistance Totem from level 1, and Flametongue and Windfury Totem showed as soon as the weapon imbue was learned.
- WoW: Forever: the shield-gone sound didn't play in fights.
- WoW: Forever: the totem bar's vertical cooldown sweeps drew a squashed second icon, hard edges and all, over the real one.
- The What's New card could run off the bottom of the screen.
- The imbue flyout showed the imbue already on the button.

## v3.0.5.1 (2026-10-02)

### Fixes
- **WoW: Forever, after the October 1 patch:** ShamanPower thought it was running on TBC Anniversary. Forever's own options (Right-Click to Destroy Totems, Raid Resistance and more) went missing, Totem Twisting options showed up, and settings could look reset. Everything is back, and a future change to how the game names itself won't do this again.
- **WoW: Forever:** no more Lua errors in combat from the shield check and the Earth Shield Tracker ("attempt to perform boolean test on field 'isFullUpdate'").
- **WoW: Forever, Reactive Totems:** the Tremor Totem alert shows only while you're feared, charmed or asleep. Roots, Frost Nova, stuns and other debuffs no longer set it off. It's for you only now: the game doesn't tell addons what kind of crowd control is on someone else, so a party member's root would have looked like a fear.

### Changes
- **Get Help: Copy Support Code** also says whether ShamanPower and each of its modules loaded (and why not), when your settings were last saved, BugSack's ShamanPower errors and anything the game blocked, so #help can answer without asking you to type commands.

## v3.0.5 (2026-09-30)

### New
- **Your Themes** (Settings > General > Themes): save your look under a name, pick it on any character, and share it with a code (**Share** / **Import Theme**).
- **Get Help: Copy Support Code** (the Discord section of General > Main, ShamanPower's page in Esc > Options, or `/sp support`): paste it in #help on the ShamanPower Discord and I can see what's going on without asking you to run commands. Nothing personal goes in it.
- **Unlock UI, upgraded:** boxes snap to each other and to the screen center as you drag them, with gold lines showing what they lined up with. Click a box and nudge it with the arrow keys (Shift for 10 px). The mouse wheel changes its size and Ctrl + wheel its opacity, and right-click opens its settings page. **Snapping**, **Show Grid** and **Grid Size** are on the bar.
- **Ready Reminders:** **Show: Only while on cooldown** (the icon counts down while the spell recharges and goes away when it's ready), and **Placement: Grid** (one block you move as a whole, filled in the order the icons appear, with no gaps: Icons Per Row, New Rows Go, Align Rows).
- **Keybinds tab** (General > Keybinds): Keybind Mode, Show Keybinds on Buttons, and the new **Keybind Shown**: your action bar key first (as before), ShamanPower's own key first, or ShamanPower's key only. Keys you set in Keybind Mode now show on the buttons.

### Changes
- **Themes:** Standard, ShamanPower and ShamanPower Minimal are now fixed presets that always give exactly that look. Anything you change becomes your **Custom** look, which waits until you save it or discard it. Your look from 3.0.4 is kept as a theme called **My Look**.
- **Performance:** about half the CPU out of combat, and less in fights. On TBC Anniversary, buff changes that can't affect your shield or Earth Shield no longer make ShamanPower read your buffs again, which matters most in raids.
- Cooldown Bar > Display: **Duration Text Location** and **Duration Text Size** moved up next to **Show Cooldown Text**.
- WoW: Forever: Ready Reminders' **Gray Out The Icon** now also grays the icon under a sweep.
- The settings' live preview pauses while Unlock UI is on.

### Fixes
- **WoW: Forever with Questie:** the cooldown bar's shield never lit up, and other buff checks could be wrong, because Questie brings its own version of a game function ShamanPower used. ShamanPower now uses its own.
- Unlock UI's grid centers boxes properly.
- The cooldown bar's **Radial** sweep no longer shows the game's own countdown ("10m") when Show Cooldown Text is off.
- WoW: Forever: the cooldown bar's shield shows right after a reload in combat, and Mana Tide's level 48 and 58 ranks end the cooldown bar alert.
- **Reset All Colors** keeps every color it clears on the Custom card.
- Party dots no longer leave a gap outside a group with Dot Position Below, Above, Left or Right.
- TBC Anniversary: Flametongue Totem is no longer tracked (its dots were always red).
- Ready Reminders' **Reset Position** resets only the placement you're using.
- Unlock UI: Shield Charges gets one box per real frame, with the right names.
- Raid Cooldowns: the Mana Tide call buttons no longer pile up in memory every time the group syncs.

Thanks to Miska for the new Ready Reminders modes, and to ShamanForever's author for the ideas behind Unlock UI's snapping and nudging.

## v3.0.4.1 (2026-09-29)

### Fixes
- **No more Lua error** in TotemBarGeometry when ShamanPower put the totem bar or the cooldown bar on its default spot, if the totem bar's button size was missing from your settings.
- **Importing a setup** (a shared code, a backup or Srumar's Layout) fills in any setting the code leaves out straight away, instead of only after the next reload.

## v3.0.4 (2026-09-29)

### New
- **Shapes & Textures** (Settings > General > Themes, and each bar's own page; everything stays at today's look until you pick something):
  - **Icon Shape** for the totem bar, the cooldown bar and Ready Reminders: Square (today's), Flat, Rounded or Circle. Borders follow the shape as a ring, including the dropped-totem and Earth Shield overlays; **Keep Borders Square** keeps them square.
  - **Bar Gradient** and **Outline Gradient**: Flat, Shade, Glass, Two-Tone or Fade Out, with a direction for each kind of bar (duration, pulse, cooldown bar, Ready Reminders).
  - **Glow Shape** (Square or Round), **Dot Shape** (Round, Diamond, Square, Soft Orb or Ring) and **Frame Edge** (Plain, Bevel, Drop Shadow or Thick).
- **Class Colors** for the party dots and Totem Coverage's dots: WoW's, Subtle, Stronger, Vibrant or Muted, as cards on the Themes tab and a choice per part. The ShamanPower themes use Subtle; Standard always shows WoW's. **Gem Dot Finish** gives every dot a darker rim and a soft highlight.
- **Shield Charges: orbs.** Show each shield's charges as orbs instead of the bar: Glowing, Flat, the shield's icon, Storm, and Water and Earth Shield looks of their own (Tide, Bubble, Foam, Stone Ring, Leaf Wreath, Spiked Stone). Each shield has its own look, Charge Color, Charge Bar Gradient and texture, an optional animation, and the orbs can stand up beside you (Charge Bar Direction Right or Left).
- **Combined Shocks** (Ready Reminders, off by default): one reminder for Earth, Flame and Frost Shock. **Shock Icon** cycles through the three or shows them split in thirds. Turning it on offers to hide the three single shock reminders.
- **Flyout Requires Right-Click** and **Shift+Right-Click Pulls That Totem Back** (Totem Bar > Clicks): open a totem's flyout with a right-click, and pull just that totem back with Shift+Right-Click. Swap Left and Right Click turns it around.
- **Patch Notes** (Settings > Patch Notes): every version's notes since 2.0.0, newest first. Open or close each version, show only what applies to one game, search, and click a setting's path to go straight to it.
- **What's New** now shows only what is new since the version you last saw, with a See All Patch Notes button.
- **ShamanPower's page in WoW's Options window** (Esc > Options > AddOns > ShamanPower): open the settings, the setup tour, What's New or the Discord link from there.
- **Windfury on WoW: Forever:** Windfury Totem is a party buff there now, so the party dots, Totem Coverage and the Totem Range Tracker follow it like Strength of Earth.

### Changes
- **Reset Everything** (top of the Themes tab) puts every setting on the tab back to default. **Reset All Colors and Theme** and **Reset Colors for Current Theme** sit next to it. Both reset buttons keep everything they clear on the Custom card, which now holds your whole look: colors, shapes, gradients, borders and class colors.
- The colors from the other settings pages (pulse bar and flash, Compact outline, background colors, Mana Tint, Ready Reminders) also sit in their section on the Themes tab, and the Themes tab is in the settings search.
- **Border Size** for the Element-Colored Borders, and borders on the cooldown bar's shield and imbue flyouts.
- **Duration Bar Background** (Totem Bar > Duration Bars): turn off the dark track behind the duration bars.
- Shield Charges have their own bar texture, gradient and colors: Bar Texture and Bar Gradient never change them.
- Ready Reminders: Icon Shape and Hide Border.
- **Only Show Pulse Flash for Specific Totems:** the pulse flash gets its own totem list.
- WoW: Forever: the Windfury-only mode is gone, since Windfury Totem is a party buff there.
- The Element Colors cards no longer show hex codes, and the section titles in the settings are easier to spot.

### Fixes
- **Anniversary: Totem of Wrath** is a Fire totem again: its timer, duration bar and cooldown show, and dropping it no longer counts as an Earth totem.
- WoW: Forever: a cooldown shortened or reset mid-fight counts down its real time on the bars.
- Totem Range Tracker: Show Overlay switches off even while the settings preview is open.
- Hovering any part of a settings button shows its tooltip, not only its border.
- Volume sliders move in 1% steps.
- The Duration Bars preview follows Only Show Pulse Bars for Specific Totems.

## v3.0.3 (2026-09-28)

### New
- **Themes** (Settings > General > Themes). Pick a look for all of ShamanPower at once: **Standard** (the look you have today), **ShamanPower** (the logo's element colors, white cooldown text, navy frames, and WoW's own green / yellow / red for counts) or **ShamanPower Minimal** (the ShamanPower colors with flat element-colored boxes and letters in place of the totem icons). A theme sets your existing options, and you can still change any of them on their own page; picking Standard puts your own settings back. Every module has its own section on the Themes tab with a Theme dropdown for each part, so you can mix looks, down to a single dot color. Change anything and your setup is saved as a **Custom** card you can switch back to at any time. Also on the tab: **Element-Colored Borders** for the totem bar, its flyouts and the cooldown bar. Closing settings after a theme change offers a reload. Nothing changes until you pick a theme.
- **ShamanPower's own color picker** for every color option: a color square, hex box, the ShamanPower / Blizzard / Classic palettes and WoW's own colors, with Cancel putting the old color back.
- **Reset All Colors** (Settings > General > Themes): the emergency button. It puts every color in ShamanPower back to how it came, the Standard theme and every color option on every page, then reloads. A Custom look is kept on the Custom card first.
- **Single Totem** (a new Totem Bar Style, both clients). The button shows the totem that is down, like Dynamic, but your assignments never change: a click always drops your assigned totem, and the button goes back to it the moment the dropped totem is gone. Drop a Tremor or Grounding in PvP without losing your set.
- **Hide Blizzard's Totem Timers** (Settings > General > Main): hides the small totem icons and timers WoW shows under your player frame. They come back when you turn it off, or when ShamanPower is switched off.
- **More control over the duration and pulse bars** (Totem Bar > Duration Bars, all at today's look until you change them): Duration Bar Opacity, Pulse Bar Opacity, Pulse Flash Opacity (0% turns the flash off), Pulse Bar Color and Pulse Flash Color, and **Only Show Pulse Bars for Specific Totems** to pick which pulsing totems get a pulse bar. The rows are now called Duration Bar Position, Size and Opacity, and the preview follows them. Pulse Bar Color works with the themes like Cooldown Text Color: a theme sets it, you can still change it, and Standard puts yours back.
- **What's New and the setup tour:** the What's New card shows your bar next to the ShamanPower look (Try it opens the Themes tab, Keep my look changes nothing), and brand-new installs get a "Pick your look" step in the setup tour.
- **Shield Charges: new looks** (all off by default, the plain number stays as it is). Show the shield's icon with the count on it, in the center or small in the bottom-right corner, and/or a charge bar with one segment per charge. **Charge Bar Direction** puts the bar below or above the display, or stands it up on the right or left; with the icon and number off, a vertical bar is a slim bar you can place next to your character. With no shield up the icon is grayed out with a red 0, in combat too; on WoW: Forever the red 0 is left out in combat below 100% opacity, so it never shows through the live count. The setup tour's Shield Charges step has the new options.
- **Cooldown bar: Show Shield Charge Bar** (off by default). The same charge bar along the bottom of the shield button, in and out of combat. **Show Shield Charge Count** (on by default) turns the corner number off, to show just the bar. Both are on the Display tab and in the setup tour's Cooldown Bar step.
- **Effects** (the Effects tab on Totem Bar and on Cooldown Bar, and a new step in the setup tour; all off until you turn them on). A short animation on a button when something happens to it, so you notice it mid-fight: on the totem bar a totem destroyed (with an optional red X until you drop it again), a totem that ran out, and a pulse or glow over a totem's last seconds; on the cooldown bar a cooldown ready again, a weapon imbue gone, and your shield gone. Pick shake, pop, flash or glow for each, or one of 12 more styles (Crumble, Frame blink, Ring draws in, Underline runs out, Frame drains, Bar under it, Shine, Dot, Element flare, Corner flag, Shield burst, Frame blink + flag). Each bar also has an **Effects Look** (Standard, Elemental or Signal) with **Signature Moves** that switch every effect to that look's own styles, and your own picks come back when you turn it off. The preview plays the ones you turn on, and Test buttons play them on your bars. Themes never change your effects. They work in combat; on WoW: Forever, where the game hides the moment a shield goes, the shield button pulses red while no shield is up instead (at 100% cooldown bar opacity).
- **Ready Reminders: Chain Lightning** is in the spell list (off until you switch it on), and **Only In Combat** sits at the top next to Show, to hide the reminders out of combat.
- **Party dots: Only Show Who's Missing** (Party Buff Tracker > Dots & Counters): a class-colored dot only for party members without the totem's buff, so no dots means everyone is covered.
- **Totem Coverage** (WoW: Forever): **Show Dots Instead of Names** (with Dot Position, Size and Outline), **Only Show Who's Missing**, **Show Totem Time Left** in place of the "1 OUT" count, and **Plain Totem Icon** (no dimming or colored outline).
- **Stoneclaw Totem** gets the pulse bar and glow, timed to its taunt every 2 seconds.
- **A little polish on the settings, the setup tour and ShamanPower's pop-up windows:** buttons have depth now (a lit top edge, a shadow, and they sink when you click them), the main button on each page stands out in a stronger blue, and the close X is a clean drawn X that turns into a red square when you point at it.

### Changes
- **Lighter in combat.** Shield Charges now reads your shield only when it actually changed, Reactive Totems only checks your party when a harmful effect could matter, and the combat code makes far fewer temporary tables. In a party in combat, ShamanPower's update loops took about 0.1% of the frame time.
- **License:** ShamanPower is now All Rights Reserved. Please ask me before modifying the code for your own use.
- **Totem Range Tracker: Show the Overlay.** Pick where the overlay may be up: in a group with a shaman (the default), in any group, or always, solo too. It holds for an overlay you opened yourself as well: it steps aside when you leave the group and comes back when you join one, so it no longer sits on screen while you play solo.

### Fixes
- **Totem "Expired" alerts now show in combat on WoW: Forever.** A totem that simply ran out mid-fight never announced itself, because ShamanPower dropped it a moment before the game reported it gone. Destroyed alerts were not affected.
- **Expiring Alerts in raids:** far less work on every buff change. It used to read all of your buffs (and your Earth Shield target's) on each aura event; now it only reads when the change could involve a shield.
- **Earth Shield fade alerts** no longer go missing when the raid moves your Earth Shield target to another slot, or after switching ShamanPower off and back on.
- **No false "Lightning Shield FADED!" at the start of a fight** on Forever.
- **A totem picked from a flyout mid-fight** now shows everywhere on the bar right away (icon, tooltip, cooldown, Compact and Grid marks, keybind text, mana tint), stops flickering back to the old one, and is saved even if something goes wrong as the fight ends.
- **Anniversary:** a totem picked mid-fight for an element with nothing assigned now casts from its button.
- **TotemTimers Style with Empty assigned:** a running totem shows as the big icon instead of being covered by the empty-slot art.
- **Bar frames** grow to wrap the flyout arrows in combat, so nothing sticks out past the frame.
- **Totem flyouts after switching loadouts** are sorted around the new totems straight away; the first hover used to show the old layout, with gaps.
- **Tremor Totem's pulse timer on WoW: Forever** follows its real 4-second pulse (it was timed at 3, as on Anniversary).
- **Ready Check** (WoW: Forever): casting Fire Nova with no Fire totem down no longer warns that your Fire Totem is missing from your bags.
- **No more BugSack errors** from hovering the bars and party frames in combat on WoW: Forever.
- **Dragging a slider in the settings no longer slows the whole game.** Every step of a drag used to redraw the entire settings page and its preview; now the setting follows the drag smoothly and the page catches up when you let go. Percentage sliders also move in 1% steps instead of 5%.
- **Settings > Totem Bar > Style:** the old on/off switches for each style (Compact Style, Dynamic Mode, Grid Style, Use Blizzard's Totem Bar, TotemTimers Style Display) are gone; the Totem Bar Style dropdown does it. Blizzard's Totem Bar keeps TotemTimers Style Display, where it is still its own option.
- **TotemTimers Style flyouts** no longer show a gap or a button sitting under another after you drop a totem with the flyout still open; they redraw straight away.
- **Cooldown bar flyouts** offer a weapon imbue or shield as soon as you learn it at the trainer, instead of after a /reload (the bar rebuilds itself, after the fight if you are in one).

## v3.0.2 (2026-09-26)

### Fixes
- **Cooldown bar shield key** (WoW: Forever): I'm working on reports that your action-bar key for Lightning or Water Shield stops casting. With Blizzard-Style Flyout Arrows and Swap Left and Right Click both on, ShamanPower routed that key to the wrong click of its shield flyout, so it cast nothing; it now presses the right one, and weapon imbue keys go to the main hand again. If your shield key still misbehaves, please tell me on the Discord.

## v3.0.1 (2026-09-26)

### New
- **Hover flyouts on WoW: Forever.** The totem, cooldown bar and loadout flyouts open when you hover the button, in combat too, exactly like Anniversary. No arrows to click.
- **Blizzard-Style Flyout Arrows** (Forever, off by default). Prefer the click-to-open arrows of Blizzard's totem bar? Turn this on under Settings > Bars > Appearance > Flyouts > Shared Look, then reload.
- **Empty Totem in Flyouts** (Forever) works with the hover flyouts and now sits on Totem Bar > Style. Pick Empty, in or out of combat, to leave an element with no totem so Call of the Elements skips it; turn the toggle off to keep it out of your flyouts.
- **Setup tour and settings preview** (Forever): the Blizzard's Totem Bar style shows Blizzard's flyout arrows, and the tour's pretend cursor plays how Blizzard's flyout opens (arrow, pick, close) next to ShamanPower's hover.

### Fixes
- **Assigning a totem from a flyout in combat now really assigns it** (both clients). The right-click changed the button's icon, but the button kept casting the old totem until the fight ended. It now casts the new one straight away, and on Forever Blizzard's totem bar follows too, so Call of the Elements drops it.
- No more gap between the loadout flyout's buttons.
- Importing a setup code only ever writes ShamanPower's own settings.
- Players updating straight from 2.x now see the 3.0 What's New card; anyone who saw it at 3.0.0 is not shown it again.

## v3.0.0 (2026-09-25)

### New
- **WoW: Forever support.** ShamanPower runs on the Forever beta from the same download as Anniversary. Where the game hides combat data from addons, the game itself draws the totem timers and countdown numbers, the party buff dots, the reactive and expiring alerts and the cooldown sweeps, so they keep working in combat. Spells that do not exist on Forever (Earth Shield, Bloodlust / Heroism, Drums of Battle, Totem of Wrath, Wrath of Air, the Elementals, Fire Nova Totem) are hidden everywhere: pages, previews, dropdowns, assignments, Auto-Assign. Forever characters start with the setup tour, which has a WoW: Forever step and a Totem Sets step.
- **Blizzard's totem bar as a style** (Forever). Settings > General > Main > Totem Bar Style, or Totem Bar > Style: keep the game's own bar and get ShamanPower's timers, duration bars, text, pulse bars, party dots and counters on its slots, with an optional scale override. Picking a totem on Blizzard's bar sets your assignment, and the other way round.
- **Totem sets** (Forever). Call of the Elements always holds your assignments. Ancestors and Spirits can each take a saved loadout (Loadouts > Loadouts > Set Page); that loadout's bar button then casts the set in one press. Drop All can cast the set.
- **Grid style** (both clients). Every totem of every element visible in rows: click to drop, the assigned one highlighted, the timer on the dropped one. "Split by Element" makes each row its own movable frame with its own direction.
- **Totem Bar Style in one place.** Settings > General > Main has a dropdown with every style (Normal, TotemTimers, Dynamic, Compact, Grid, and Blizzard's bar on Forever). Hovering a style there, or on Totem Bar > Style, shows it in the live preview without changing anything. The setup tour shows the styles as cards with a picture each; hovering a card plays it in the preview.
- **Totem Coverage** (Party Buff Tracker, Forever). The reverse of Totem Range: under each of your totems, the names of party members who do NOT have its buff, red or class color. Per-totem placement and sizes; choose which totems to watch; hides itself once everyone is covered, in combat too.
- **Minimap totem markers** (Forever, open world). A pin where each totem was dropped with a ring for its reach, turning with the minimap. Totem Range Tracker page. Off inside instances.
- **Auto-Assign picks by who is in the group.** Stoneskin for caster-only groups, Strength of Earth with melee; Mana Spring with mana users, else Healing Stream; the Air totem by who benefits. This changes what Anniversary players get from Auto-Assign too.
- **Live preview pane** in the settings window (arrow tab on the right): every module page shows its frames with your current settings, updating as you change them. The Loadouts page previews the bar and, on Forever, the three set pages.
- **Every window from its page.** Totem Range picker, Totem Coverage, Raid Cooldowns assignments, the fear-caster mob list, Totem Assignments: one button on the module's page, and every option those windows hold is on the page too. Test buttons hide the settings window while they run and bring it back after.
- **Ready Reminders** (new module). Placeable icons that light up when a spell comes off cooldown: shocks, Stormstrike, Lava Burst, Riptide, Rage of the Farseer, Nature's Swiftness, Mana Tide, Grounding, Earthbind and more. Show only when ready, always, or always dimmed with a countdown. On by default on Forever; **off by default on Anniversary** (Alerts & Reminders > Ready Reminders, or the setup tour, turns it on). On Forever each character keeps its own list, and the setup tour's spec pick fills it from Forever's talent tree.
- **Fonts** (both clients). Settings > General > Fonts & Textures: pick the font and outline for every number and label ShamanPower draws on screen, or give timers, shield charges, alerts and names their own. Uses WoW's fonts plus every font other addons share through LibSharedMedia (ElvUI, SharedMedia and the like). Hover a font in the list to preview it on your frames. Default keeps the designed look.
- **Bundled fonts and sounds.** Ten fonts (Barlow Condensed, Bebas Neue, Black Ops One, Chakra Petch, Fira Sans, Oxanium, Rajdhani, Russo One, Saira Semi Condensed, Teko; SIL Open Font License) and seven ShamanPower alert sounds (Totem Chime, Shield Pop, Ready Ping, War Horn, Water Drop, Earth Thud, Thunder) in every font and sound list, also for other addons that use LibSharedMedia.
- **Bar textures** (both clients). Settings > General > Fonts & Textures: pick the texture of every bar ShamanPower draws (totem duration bars, cooldown bar, pulse sweeps), or give each its own, from WoW's bar, ShamanPower's four and every texture other addons share. Hover to preview on your bars. **Apply This Look Everywhere** puts your chosen font, outline and texture on everything at once, Compact's lines included; **Reset Look** goes back to the designed look.
- **Mana tint** (option, Appearance > Textures & Colors): totem, flyout and cooldown buttons turn blue while you cannot afford them, like Blizzard's action bars. Color of your choice.
- **Minimap quick menu:** right-click the minimap icon to switch totem bar style, apply a loadout, open assignments, Unlock UI, Keybind Mode, What's New or settings. Shift-right-click opens settings straight away.
- **Raid resistance requests** (Forever). On Forever, Fire, Frost and Nature Resistance totems reach the whole raid. Tick Need Fire / Frost / Nature Resistance in the assignments window (any shaman, or the raid leader or an assistant) and ShamanPower asks the one shaman whose group loses least; they Accept or Pass, or it applies at once with Free Assign or auto-accept. Nobody can change another shaman's totems without that. Unticking gives their old totem back. Loadout Auto-Switch zone and boss rules can request one. `/sp resisttest` practises the whole flow alone.
- **Call of the Elements / Ancestors / Spirits in combat** (Forever): every totem a set places now shows its icon, timer and pulse mid-fight.
- **Ready Reminders follow the real cooldown in combat** (Forever): the icon brightens or appears exactly when the spell is ready, even when the addon's estimate lags.
- **Loadout Auto-Switch** (Loadouts > Auto-Switch, off by default). Pick a loadout for raids, dungeons, battlegrounds and the open world (or go back to the one you had when you leave an instance), and add rules like an equipment manager: loadout + zone + the mob you target (Blackwing Lair + Firemaw -> Fire Resist) or a boss encounter. Never switches in combat; a switch that comes up in a fight happens as soon as it ends. On Forever, target rules only work in the open world (the game hides mob names in instances).
- **Cooldown Announce** (Group Tools > Cooldown Announce, all off by default): announce Mana Tide (and Bloodlust / Heroism where they exist) when used and a set time before it is back, even in combat on Forever; answer "tide" and your own trigger words in group chat with ready / seconds left (throttled); optionally show the Mana Tide call on your own screen when a group member asks. Chat is never read or sent while the game has chat locked down.
- **Ready Check sweep** (both clients). On a ready check (optionally on entering a dungeon or raid, or with /sp check) ShamanPower lists what you are missing: shield, weapon imbue, totem items in your bags (Forever), assigned totems not down, low mana. Pick what it checks and how it shows it: an on-screen list with icons, a line in your chat window, a sound. On Forever it also warns when one of your totem items leaves your bags.
- **Keybind mode.** /sp bind, or Settings > General > Keybind Mode: every ShamanPower button that can take a key lights up with its current key. Hover one and press a key (Shift, Ctrl and Alt work) to bind it; Escape over a button clears its key. Done saves, Cancel puts every key back. Out of combat only.
- **Trainer Reminder** (Forever, Alerts & Reminders > Trainer Reminder). When you level up, ShamanPower lists the shaman spells and ranks now waiting at your trainer (and anything you skipped earlier), with one summary line at login. Only you see it; a big on-screen note is optional.
- **Fade rules** for the totem bar (Appearance > Visibility, off by default). With Hide Out of Combat or Hide When No Totems on, the bar can fade to an opacity you choose instead of disappearing, and can come back while you target something attackable. Fading is only a change of opacity, so it also works in combat.
- **Share My Setup** (General, /sp share, or the end of the setup tour): a short code listing which ShamanPower features you use - nothing personal - to paste in #setup-stats on the ShamanPower Discord, so the developer can see what people actually use. ShamanPower now also remembers how your setup ended (tour, quick setup, skipped).
- **Unlock UI (move everything).** One button (General > Main, or `/sp unlock`) shows a labelled box on every frame ShamanPower draws; drag them, put each back with its own Reset (all but the Party Range counters, the Totem Range overlay, the Raid Cooldown callers and the Earth Shield tracker), and snap to an optional alignment grid.
- **ShamanPower Discord** on General: help, bug reports, feature voting and early builds. Copy Link button.
- **Loadouts:** the bar has a Move button (Loadouts > Loadout Bar) and a box in Unlock All; a loadout's chosen icon shows on its button; the icon picker is rebuilt on the settings look with a search box.
- **Loadout bar:** hover the button for a flyout of your other loadouts (one column, names beside each), or turn on Click the Button to Cycle Loadouts (Loadouts > Loadout Bar) to step through them by clicking (right-click: previous), with the flyout optionally off. Each loadout keeps its own Drop All exclusions (Exclude Earth / Fire / Water / Air on its Loadouts entry): switching swaps them in, and Call of the Elements follows on Forever.
- **Raid call practice:** `/sp calltest` makes a shaman take Mana Tide calls (from a caller button or someone typing "tide") as if it knew Mana Tide, so the whole flow can be tried at any level.
- **Settings, reorganized.** The sidebar reads General, Bars, Group Tools, Alerts & Reminders and Other. Totem Bar holds Style, Clicks, Bar, Items, Order, Drop All, Duration Bars, Flyouts and Macros (and Twisting on Anniversary); Loadouts is its own page (Loadouts, Loadout Bar, Auto-Switch); Party Buff Tracker splits into Dots & Counters and Coverage; every module page reads in one order (on/off, what it shows, look, behavior, sound, position, test and reset). Search still finds every setting, and every "open settings" link lands on its new page.
- **Enable ShamanPower turns the whole addon off** (General > Main): no bars, alerts, sounds, chat, addon messages or key bindings, and Blizzard's own totem bar comes back, while every setting stays open to change. The minimap icon stays; any click on it offers Turn ShamanPower Back On. A switch made in combat lands when the fight ends.
- **Srumar's Layout for WoW: Forever.** The one-click layout has its own Forever capture with Forever's options; Anniversary keeps its own. After it reloads, ShamanPower offers once to move everything into place.
- **Enable Raid Cooldowns** (Group Tools > Raid Cooldowns), and on/off squares in the sidebar for Raid Cooldowns and Raid Resistance.

### Changes
- Compact style has a new look and defaults; a Compact profile already in use keeps its old look.
- Element color palettes, flyout sizes separate from the bar, and a reset for each settings section.
- Settings window: sizes and opacity show as percentages, long labels wrap instead of being cut off, inputs fit their values, and search highlights the right tab.
- **First login is a small choice, not the whole tour:** take the setup tour, or use Srumar's setup in one click (your spec is read from your talents, or asked when you have none yet). Other classes get the quick tour or Windfury-only mode. "Not now" asks again next login; the tour is always at /sp setup.
- The setup tour has spec cards listing what each pick sets up, a Ready Reminders step and a Position step that moves every frame. Picking a spec only sets starting defaults on a brand-new install.
- Non-shamans get a short tour and a settings list with only what runs for them (Totem Range, Raid Cooldowns, Totem Plates, the Earth Shield tracker, and the Windfury Companion on Anniversary). Tremor Reminder, Shield Charges, Ready Reminders, Expiring Alerts and Reactive Totems no longer load on other classes.
- **Windfury-only mode** for non-shamans: one button on their setup screen (or General > Windfury-Only Mode) turns off every window, bar, icon and nameplate, and keeps only the report that tells the group's shamans whether their weapon has Windfury. That report now runs whenever a shaman is in your party, even with the Totem Range overlay closed, and goes only to your own party (your subgroup in a raid), when it changes plus every 6 s, instead of to the whole raid every 2 s.
- What's New opens by itself once per release on a shaman; any character can open it from the settings header.
- The /spthanks auto-whisper is gone (it was off by default; automated whispers read as spam).
- Reactive Totems: the old configuration window is gone; everything is on its settings page. Optional debuff icon (Forever).
- A new setup starts with the totem bar low in the middle of the screen and the cooldown bar straight under it; the totem bar's Reset in Unlock UI puts both back there.
- A saved sound that no longer exists plays Raid Warning instead of nothing.
- The flyout keybindings are for Forever's click-to-open flyouts; on Anniversary they are labelled as such and do nothing.
- Totem cooldown numbers use the game's own countdown on Forever; ShamanPower turns the game option on for you.
- "Totemic Call" reads "Totemic Recall" where the game names it so.
- The Earth Shield column, tracker and options do not appear on a client without Earth Shield.
- Settings text says "ShamanPower's bar" and "Blizzard's bar" throughout.
- Raid Resistance has its own entry in the settings sidebar (it was the tenth Totem Bar tab); tab rows wrap instead of running off the window; the What's New button sits on General > Main only.
- Loadout totem pickers mark totems your character has not learned yet; the Set Page picker appears once Call of the Ancestors or Call of the Spirits is known; the Blizzard sets preview lists totems in Blizzard's order (Earth, Fire, Water, Air) and shows ones left out of Drop All dimmed.
- Every chat line ShamanPower prints starts with the same blue ShamanPower.
- Ready Check: the weapon imbue line shows the Windfury Weapon icon; the sound has a Test Sound button.
- Every totem bar style keeps its own spot, as Compact did: move Grid into a corner and Normal, TotemTimers and Dynamic stay where you put them. A style you have never moved starts where the Normal bar is.
- Windfury-only mode keeps the minimap icon; its right-click menu then has one entry, Turn On Other Features.
- New installs start with both bars running across (Horizontal) and no frame or border behind the totem bar, cooldown bar, caller buttons, Earth Shield tracker or range tracker, whether you take the setup tour or skip it. Profiles you already have keep the look they had.
- Totem twisting is not offered on WoW: Forever: its Windfury Totem is an aura there and no longer stacks with Grace of Air or Tranquil Air. Anniversary keeps twisting.
- In a fight, pulse bars, duration bars and their numbers, party dots, the dropped-totem icon and the cooldown bar's shield and imbue bars move out past the flyout arrows instead of hiding behind them, and back when it ends.
- Setup tour: gold step headings and style names; Layout, Size and the frame come first on the totem bar and cooldown bar steps; the Ready Reminders preview is a life-size grid.
- Minimap menu: Open Settings (and Turn ShamanPower Back On) are gold.

### Fixes
- Party buff dots drawn by the game were never built on Forever; they are now.
- The loadout bar could not be moved from the settings, and the game's layout cache kept putting it back where an old drag left it.
- Idle CPU and garbage: loops now sleep until a totem, cooldown or aura actually changes, and party and shield buff checks are cached until the buffs change (both clients). On Forever the weapon-imbue and spell lookups, which build a new table per call there, are cached too.
- **Built for 40-player raids:** ShamanPower's core now only listens to the units it uses (your casts; your and your party's buffs; your Earth Shield target) instead of every raid member and nameplate; the Earth Shield tracker re-reads only the player whose buffs changed; Raid Cooldowns watches the shamans' casts instead of the whole combat log; received messages no longer redraw the totem bar unless they change it; a shaman leaving the raid no longer sets off a flood of replies (which could hold up raid calls for half a minute); raid calls go out on their own channel at high priority; other addons' messages cost a single comparison.
- **Smoother and cheaper animations:** totem pulse bars, the raid-call alert, the cooldown bar alert and the new fades run as game-engine animations instead of Lua every frame; Totem Plates' pulse timers and the Anniversary imbue check stop running every frame.
- **/spperf stress** pretends to be a 40-player raid (buffs, casts, addon messages, roster changes) so the cost can be measured solo.
- Newly trained totems appear in the flyouts without a reload; the cooldown bar keeps a custom order when a spell is unavailable.
- Expiring Alerts: "Totem Destroyed" now works in combat on Forever (from ShamanPower's own record of your totems, which the game cannot hide), and can also add a line to your own chat window (on by default on Forever, only you see it), show big text on your screen, or tell your group in chat.
- Tremor Reminder "Hide When Tremor Active" never hid in combat on Forever.
- Expiring Alerts: totems that died in combat were announced minutes later with stale timing on Forever.
- Wrath of Air, Totem of Wrath and Fire Nova Totem could be assigned, tracked or listed on a client that lacks them.
- Flametongue Totem's party buff did not match on Forever (spell 8215 is "Rapid Cast" there).
- **Names:** on Forever players are matched by name alone (the realm part the game reports can differ between players), and two-part names ("First Last") stay whole in assignments, twisting, Earth Shield assignments, leader checks and Windfury reports. On Anniversary, Windfury reports and a shaman's own assignments from another realm (battlegrounds) now arrive. `/spdiag names` shows what the game reports and the names ShamanPower uses.
- The cooldown bar's raid-call alert (glow and icon pulse on a Mana Tide or Bloodlust call) never showed; it does now, and a repeat call keeps it going.
- Pulse bars stayed invisible after Pulse Bar Position had been set to None and back, until a /reload.
- Assignments, twisting and Earth Shield targets set while the game blocks addon messages (Forever instance fights) are sent to that group once it lifts, instead of never; leaving the group first drops them.
- **Forever surnames:** the game gives a character's first name and surname separately; ShamanPower now joins them as the game's own interface does, so you no longer appear twice in the assignments window ("Srumar" and "Srumar Bagels") and raid calls addressed to you are recognised.
- **"Unknown" on a cold login** (Forever): when the game had not given the character's name yet as addons loaded, ShamanPower and its settings filed that session under a character called "Unknown" (assignments, learned totem lengths, per-character profile). It now waits for the real name and moves anything written meanwhile.
- "Totem Destroyed" in combat knows every totem's length from its first drop (a table read from Forever's spell data) instead of learning it out of combat first.
- The loadout bar's flyout never opened on Forever.
- Grid: turning Split by Element off stacked the rows on each other until the next click.
- A totem assigned with right-click during a fight counts at once: the dropped-totem icon showed the same totem twice, or none, until the fight ended.
- Applying Srumar's Layout replaced your saved loadouts with the author's; a shared layout never touches your loadouts now.
- Changing the totem bar style could raise a Lua error from the Compact option.

### Known
- Windfury Totem and Flametongue Totem party detection on Forever is unverified above the beta level cap.
- If the game blocks addon messages in an instance fight, Raid Cooldown callers are told so instead of shown "sent".
- Minimap totem markers are Forever only: the Anniversary minimap has no view-radius API, so the option is hidden there.

## v2.1.1 (2026-09-16)

### Fixes
- **Reactive Totems: "Hide when totem active" never worked for Tremor Totem.** The Tremor entry read the wrong totem slot, so the fear alert stayed up even with a Tremor Totem down. Poison and Disease Cleansing were unaffected

## v2.1.0 (2026-09-16)

### New
- **Compact totem bar style** (Settings > Mode & Twisting > Compact Style, and the setup tour's Totem Bar step). A fourth look for the totem bar: no icons, each element is a colored line that drains as the totem runs down and refills with every pulse. Stacked or side by side, any length and thickness, outline or fill for the duration, optional icon squares, pulse countdown text. Your Lightning / Water Shield can be a 3-segment charge line at the start of the bar and Earth Shield a charge line at the end, each with its own toggle. Clicks, flyouts, party dots, the range counter and keybinds work as before. Off until you turn it on
- **Only Show Learned Elements** (Settings > Totem Bar > Items, on by default). A new shaman's bar grows with them: nothing before the Earth quest, then Fire, Water and Air appear as each totem is learned, and the bar stays centered while it grows. Characters with all four totems see no change
- The what's-new card has a **Preview the Compact style** button: a live preview drawn with your own bar settings, with "Turn it on" to switch. /spwhatsnew preview opens it directly

### Fixes
- **Expiring Alerts: Earth and Fire totem alerts were swapped.** A lost Fire totem showed Earth's color and obeyed the Earth toggle, and vice versa; Water and Air were fine. If you had turned off Earth or Fire totem alerts to work around this, re-check those toggles
- **ShamanPower is back under Options > AddOns.** The entry had been silently missing since the 2.5.6 client removed the old registration call

## v2.0.7 (2026-09-16)

### Fixes
- **Earth Shield tracking survives a /reload and untargeted casts.** The Earth Shield button, the Shield Charges number and the ES Tracker only learned who carries your shield from a cast on your current target; a self-cast or a cast on an untargeted party member left them blank, and a /reload lost the tracking until the next cast. The cast target is now resolved through yourself, party and raid, and an Earth Shield already out is picked up at login

## v2.0.6 (2026-09-16)

### New
- **Lock All Pop-Out Trackers** (Settings > Pop-Out Trackers): while on, no pop-out can be dragged, including ALT-drag on the icon. Turn it off to rearrange them

### Fixes
- **Pop-out trackers no longer move on /reload.** Moving a pop-out with ALT-drag on its icon saved its position in a way that depended on the frame's width, and on reload it was restored before the frame had shrunk to icon size, so it landed a bit to the side every time. Scaled pop-outs had a second, smaller version of the same problem. Existing positions convert automatically

## v2.0.5 (2026-09-16)

### Fixes
- **Earth Shield fade alert** (Expiring Alerts) now fires. The Earth Shield check was never started at login and skipped the case where the shield is on yourself, so it could never trigger. It now follows the player your shield is actually on (or your assigned target), including yourself, in party and raid
- **Dropped Totem Indicator Position** moved from Mode & Twisting to Appearance > Layout, next to Totem Flyout Direction
- Settings window: option labels are no longer cut short with "..." when the line has room; a row that needs the space now takes the whole line

## v2.0.4 (2026-09-01)

### New
- **Earth Shield Flyout Filter** - show only the players you would actually shield: pick group roles (Tanks / Healers / Damage - raid Main Tanks count as Tanks), classes, or both. Picks combine, nothing picked shows everyone, and your assigned target always shows. Settings > Totem Bar > Flyouts
- **Screen-aware flyout direction** - with the flyout direction on Auto, the totem bar and Earth Shield flyouts open away from the screen edge (downward when the bar sits near the top, upward near the bottom). Above / Below still force a direction
- **Dropped Totem Indicator Position** - choose where the indicator for a dropped, non-assigned totem (and the Earth Shield one) pops out: Auto, Above, Below, Left or Right
- **Talent totems appear without a reload** - Totem of Wrath and Mana Tide now show up in (and disappear from) the flyouts when you respec, no /reload needed
- **What's-new popup** - a small once-per-update card highlighting big changes; re-open it any time with /spwhatsnew

### Fixes
- Earth Shield flyout no longer sticks open: it closes on mouse-leave again and also closes after clicking a member, like the totem flyouts
- Earth Shield flyout opened on the wrong side on vertical layouts, and did not re-check its direction when the bar moved
- The Earth Shield button no longer flickers between grey and colored while your shield is on someone who is not the assigned target
- Respeccing out of Restoration now resets a Mana Tide assignment the same way Totem of Wrath's is reset
- Totems disabled in the flyout settings could sneak back into the flyout after a right-click assignment; they stay hidden now

## v2.0.3 (2026-08-28)

### Fixes
- **Stutter when an alert sound played at reduced volume.** Any alert with its volume set below 100 (Expiring Alerts, Tremor Reminder, Reactive Totems, twisting, raid cooldown calls) briefly enabled the Dialog sound channel if you had it turned off, which restarts the game's sound engine and caused a visible hitch, twice per alert. If Dialog is disabled the sound now plays on the Master channel instead. Volume 100 was never affected.
- Overlapping alerts could leave your Dialog volume changed after the addon restored it. The original value is now captured once and restored once.

## v2.0.2 (2026-08-28)

### Fixes
- **Totem Assignments**: left-clicking past the last totem now wraps back to "none", the same way right-clicking already wrapped in the other direction. Previously that click did nothing.

### Housekeeping
- Removed dead legacy code: an unused duplicate of the Totemic Call button, an old settings migration that could never run, and a few unused helpers. No behavior change.
- The code base now passes a static check (Lua language server with WoW API annotations, plus luacheck) with no real findings. Nothing user-visible.

## v2.0.1 (2026-08-28)

### Your existing setup is safe
- **Re-running the setup never changes your settings.** The per-spec starting defaults (twisting, Earth Shield tracker and charges, spec cooldown-bar spells, frames off) now apply only on a genuinely fresh install. Existing setups keep every value; the welcome screen says so
- **Automatic backup before anything replaces your setup.** Picking a spec on an existing setup, or applying a built-in layout, first snapshots your whole configuration - profile, every module's settings and all positions - and tells you in a dialog what was saved and where to get it back. The last three backups are kept
- **Restore My Previous Setup** on Settings > Profiles > Built-in Layouts brings a backup back as a new profile (named "<profile> (restored <date>)"), so nothing gets overwritten during the restore either
- Applying a layout with reload now shows the backup notice first and reloads when you press OK

### Also
- Profiles page: **Preview Srumar's Layout** - the same preview-then-apply dialog the setup uses, so the tour is not the only way to get the built-in layout

## v2.0.0 (2026-08-28)

A ground-up rework of how you configure ShamanPower. The addon's features are the same ones you know; the way you find, set up and understand them is new. Requires the TBC Anniversary client (2.5.x).

### Highlights
- **New settings window (`/sp` or `/spui`)**: Replaces the old options dialog entirely. Sidebar navigation grouped into General, Bars and Modules with module power dots, tabbed pages, global and per-page search, scrollbars everywhere, combat lock only on pages that need it, and a background-opacity setting. Everything opens here now: `/sp`, the minimap icon, Interface > AddOns, and right-clicking module frames
- **First-run setup (`/spsetup`)**: A guided walkthrough that opens on first login. Pick your spec, then every feature is explained on the left and shown working live on the right - your real frames fed with sample data, or faithful animated mocks for the secure bars - with the real options next to them. Steps are gated by spec (Earth Shield for Resto, twisting defaults for Enhancement, and so on). Existing users get a small "there's a lot new, take the tour?" card instead of the full screen
- **Non-shaman setup**: Other classes get a short tailored run - Totem Range, Raid Cooldowns, the Windfury Companion (worded for the melee installing it), Totem Plates and Position - and shaman-only settings pages are greyed out for them
- **Built-in layout + sharing**: "Srumar's Layout" is a complete ready-made setup you can preview (live mocks and a what-it-sets summary) before applying, from the setup's Quick Setup or Profiles > Built-in Layouts. Profiles can also be exported as a copyable `SP1:` string and imported live - no reload
- **Windfury Companion**: A small WeakAura for your melee (warriors, rogues, paladins). With it, your Air slot counts who has Windfury and shows whether each is in range. Available from the setup and Settings > Windfury Companion, with the string and the wago.io link

### Setup wizard details
- Totem Bar step: the three display styles (Normal / TotemTimers / Dynamic) animated, an animated flyout demo (hover, left-click drops, right-click assigns), layout, size, opacity, frame
- Assignments step: the real assignments window with a sample three-shaman roster, plus Free Assign and window size
- Duration Bars, Cooldown Bar, Earth Shield Tracker, Shield Charges, Totem Twisting, Raid Cooldowns (click a caller to see the alert the target sees), Reactive Totems, Tremor Reminder, Expiring Alerts, Party Buff Tracker (who is in range of which totem), Totem Range, Totem Plates (real 3D totem models under the plates, faction-correct) - each with its full option set
- Position step steps the wizard aside so you can drag your bars; Finish reloads and can open the full settings window
- Steps tell you when a module is disabled or does not run on your class; preview errors print to chat

### New options
- **Totem Bar**: Enable Mini Totem Bar now truly removes the bar (for shamans who keybind totems and only want the cooldown bar); an attached cooldown bar detaches automatically
- **Duration Bars**: Cooldown Style for totem cooldowns (radial swipe, vertical greys-out, vertical fills-back-in) and Show Cooldown Time
- **Cooldown Bar**: Sweep Style (vertical greys-out / fills-back-in / radial) for cooldowns and shields
- **Party Buff Tracker**: Dot Position (corners, row above/below, column left/right - duration and pulse bars pad away from the dots automatically), Dot Outline (dark ring so dots read on bright icons, on by default) and Dot Size
- **Raid Cooldowns**: Drums of Battle callers - a caller and one drummer per raid group; pressing it shows every assigned drummer a "USE DRUMS NOW" alert. Also Show Caller Button Frame
- **Unlock Bar (move)** toggles on the Totem Bar and Cooldown Bar pages: a grab-anywhere overlay for repositioning, no Alt key, no drag handles
- Test Sound buttons next to every sound picker

### Changes
- Frame positions are stored resolution-independently (relative to the nearest screen anchor), so they survive resolution and UI-scale changes and can be shared; existing positions migrate once
- Scaling a frame keeps it in place instead of sliding it across the screen; saved scales apply before saved positions
- Pop-out trackers, the Raid Cooldowns window, the Totem Range overlay and its click-to-track window, the fear-caster mob list and the totem assignment window were all rebuilt in the new style; frame settings buttons stay reachable in icon-only mode
- Reactive Totems and Tremor Reminder: Icon Size and Scale merged into one Icon Size option (existing scale folded in, nothing moves)
- Text inputs commit when they lose focus, so typing a loadout name and clicking Create keeps the name
- Options whose visibility depends on another option now appear immediately
- The cooldown bar always floats free of the totem bar (the attach option is gone; existing profiles are detached once)
- Totem Plates: pulse timer, countdown text and pulse bar are on by default, matching what the options page showed
- Unused locale strings pruned; dead legacy code and options with no working feature behind them removed (including the Hide Bench raid option and the old Main Tank / Main Assist role options)

### Bug Fixes
- Nature's Swiftness, Shamanistic Rage and Bloodlust buttons never showed their active state on 2.5.x (`AuraUtil.FindAuraByName` errors); replaced with a direct aura scan
- Repeated raid cooldown calls were silently dropped after the first press for non-shaman callers
- Flyout, frame-settings and dropdown popups layering fixes throughout the new UI

### Removed
- Vanilla and Wrath support: only the TBC Anniversary client is supported
- The old AceGUI options dialog and the XML assignment window

## v1.6.2 (2026-07-18)

### Bug Fixes
- **Fixed all flyouts closing instantly on mouse-leave (patch 2.5.6)**: The 2.5.6 client's retail-ported restricted environment broke the recursive `IsUnderMouse(true)` check used by every flyout `_onleave` secure handler (the engine now stops after inspecting only the first child frame, so "is the cursor over me or my children?" almost always answered no). All 10 handlers across the totem bar, cooldown-bar shield, weapon imbue, Earth Shield, and totem loadout bar flyouts now walk their child buttons explicitly using the still-working non-recursive `IsUnderMouse()`. Flyouts open, traverse, and close correctly again, in and out of combat. Fix contributed by 0xdcb (#17); fixes #18 and #15

### Misc
- Bumped Interface to 20506 for the 2.5.6 anniversary client (removes the "out of date" flag in the AddOns list)

## v1.6.1 (2026-02-18)

### New Features
- **Sound Picker Dropdowns**: Added LibSharedMedia sound picker dropdowns to Reactive Totems, Tremor Reminder, and Expiring Alerts (shields, totems, weapon imbues) so users can choose which alert sound plays from a curated list of WoW built-in sounds (plus any sounds added by the SharedMedia addon if installed)
- **Twist Beep Sound**: Play a configurable sound when the totem twist timer reaches a threshold (default 3 seconds remaining). Includes sound picker, volume slider, and threshold slider — all under Settings when Totem Twisting is enabled
- **Reactive Totems: Only Alert in Instances**: New toggle to suppress reactive totem alerts in the open world and only show them inside dungeons, raids, and battlegrounds (off by default)
- **Reactive Totems: Hide When Totem Active**: New toggle (on by default) that hides the reactive alert when the matching cleansing totem is already placed (e.g. Tremor Totem down → fear alert hidden)

### Bug Fixes
- **PallyPower compatibility**: Moved `SetNormalBlessings`, `GetNormalBlessings`, `SyncList`, `AllShamans`, and `AC_DebugEnabled` out of the global namespace and onto the `ShamanPower` table, resolving conflicts where ShamanPower would overwrite PallyPower's identically-named globals (broke PallyPower's per-player blessing mousewheel assignment)
- **Show Tooltips now respected globally**: The "Show Tooltips" setting now gates all tooltips across every ShamanPower element — totem flyouts, cooldown bar items, shield/imbue flyouts, Earth Shield flyout, pop-out frames, loadout bar, and the Tremor Reminder icon. Previously only the main totem bar buttons checked this setting
- **Reactive Totems "Click to cast" tooltip removed**: Removed the misleading "Click to cast" line from Reactive Totems tooltips and updated the options description since click-to-cast was non-functional
- **Shield Charges rendering above UI panels**: Lowered Shield Charges frame strata so the charge numbers no longer display on top of the talent window and other standard UI panels
- **TotemPlates NPC ID fixes**: Fixed several incorrect totem NPC IDs that prevented TotemPlates from recognizing certain totem ranks on nameplates
  - Windfury Totem Ranks 4 and 5 now correctly identified (were using wrong NPC IDs)
  - Frost Resistance Totem Ranks 2 and 3 no longer conflict with Fire Resistance Totem entries
  - Removed non-TBC era NPC IDs from Searing Totem, Tremor Totem, and Grounding Totem

## v1.6.0 (2026-02-05)

### New Features
- **Totem Loadout System**: Save and switch between up to 8 totem loadout presets
  - Full creation form in Buttons > Totem Loadouts: name your loadout, pick a custom icon, choose 4 totems from dropdowns, and click "Create Loadout"
  - On-screen loadout bar with hover flyout for quick switching between loadouts
  - Loadout names displayed next to buttons (toggleable via Look & Feel > Loadout Bar > Hide Loadout Names)
  - "Show Totem Icons on Active Loadout" option to display the 4 assigned totem icons on the active button
  - Loadout bar customization: Scale, Opacity, Lock Position (Look & Feel > Loadout Bar)
  - Per-loadout editing: rename, change icon, swap individual totems, delete
  - Icon picker panel with scrollable icon grid
  - Newly created loadouts auto-activate immediately
  - `/spl save <name>` and `/spl <name>` slash commands for quick save/switch
- **Windfury Tracker WeakAura support**: Non-shaman party members can now broadcast their Windfury weapon enchant status without installing ShamanPower, enabling class-colored Windfury range dots for all party members. Install the [ShamanPower Windfury Tracker Companion](https://wago.io/otSzIN5ai) WeakAura on non-shaman characters. ShamanPower also listens for the popular WFTracker WeakAura addon prefix for broader compatibility

### Bug Fixes
- **Cooldown bar combat lockdown protection**: Fixed taint errors where `Show()`/`Hide()` on the cooldown bar could be blocked during combat if another addon (e.g. Atlas) spread taint through the options panel; visibility updates are now deferred until combat ends
- **Party Buff Tracker and Totem Range Tracker buff detection**: Fixed totem buff detection for Party Range dots and SPRange by using buff spell IDs resolved via `GetSpellInfo()` instead of hardcoded name strings; fixes Wrath of Air Totem and other totems whose buff names don't match the partial totem name
- **Shaman sync fix**: Fixed `SendMessage` dedup suppressing whisper responses to REQ — other shamans' SELF replies were silently dropped if their `lastMsg` already matched, preventing them from appearing in `/sp totems`

## v1.5.9 (2026-02-05)

### New Features
- **Weapon Imbue Left/Right-Click**: Left-click applies imbue to main hand, right-click applies to off hand (both on parent button and flyout)
  - Uses the `/cast [@none]` + `/use slot` macro pattern for reliable weapon targeting
  - Auto-confirms the replacement dialog via `/click StaticPopup1Button1`
  - Tooltips now show click hints (off hand hint only visible if dual wielding)
- **Sound Volume Sliders**: Added volume sliders next to each "Play Sound" toggle across Raid Cooldowns, Reactive Totems, Expiring Alerts, and Tremor Reminder
  - Control alert volume from 0% to 100% per module
  - Routes through the Dialog sound channel — requires Dialog volume set to 100% in WoW audio settings
- **Cooldown Text Color Picker**: Added a color picker for totem cooldown text (under the "Show Totem Cooldowns" toggle)
  - Defaults to white; disabled when cooldowns are toggled off
- **Elemental Mastery on Cooldown Bar**: Added Elemental Mastery as a trackable cooldown bar item (Elemental talent)
- **Split Imbue Icon**: Weapon imbue icon vertically splits to show both imbue icons when main hand and off hand have different imbues
- **Imbue Sweep Overlay**: Weapon imbue icon now shows a color-to-grey vertical sweep as the imbue expires, matching the other cooldown bar icons
- **Duration Text Size Slider**: Added an independent font size slider (6-20) for cooldown bar duration text, separate from progress bar size

### Improvements
- **Totemic Call icon desaturated when no totems active**: The Totemic Call icon on the cooldown bar is now greyed out when no totems are placed, and colorizes when any totem is active
- **Weapon imbue bars unified and dual-tracking**: Weapon imbues now use the same progress-bar system as other cooldowns and show separate bars for main-hand and off-hand when both are active; single imbues expand to full-width.
- **Flyout Requires Right-Click applies to Cooldown Bar**: The "Flyout Requires Right-Click" option now also applies to shield and weapon imbue flyouts on the cooldown bar
- **Spell-colored progress bars preserve urgency colors**: Spell-colored bars now only replace the green (healthy) color; yellow and red time-based colors still show when time is running low

### Changes
- **Play Sound defaults to OFF**: The "Play Sound" toggle for Reactive Totems, Expiring Alerts (shields, totems, weapon imbues), and Tremor Reminder now defaults to off for new users
- **Totem/Cooldown Bar opacity minimum lowered to 0%**: Both bars can now be fully transparent

### Bug Fixes
- **Cooldown text visibility**: Fixed cooldown text rendering behind the cooldown swipe overlay, making it hard to read
- **Cooldown bar progress bar position**: Fixed "Bottom (Horizontal)" progress bars appearing at the top of the frame instead of the bottom
- **Cooldown bar dynamic frame sizing**: The cooldown bar frame now only expands to make room for progress bars when a cooldown is actually active, instead of always reserving the space
- **Missing pulse bars**: Added pulse tracking for Magma Totem (Fire) and Mana Spring Totem (Water) which were missing from the pulse overlay system
- **"On Icon" progress bar position**: Fixed "On Icon (Left & Right)" progress bars adding extra padding/spacing instead of rendering on the icon itself
- **Rockbiter imbue icon**: Fixed Rockbiter weapon imbue showing as Windfury icon due to missing enchant ID fallback

## [v1.5.7](https://github.com/taubut/ShamanPower/releases/tag/v1.5.7) (2026-02-02)

### New Features
- **Right-Click Drops Corner Totem**: New option in Settings > Totem Bar Mode (appears when TotemTimers Style Display is enabled)
  - When enabled, right-clicking a totem button drops the assigned totem (shown in the corner indicator) instead of casting Totemic Call
  - Useful for quickly switching between your active and assigned totems

### Bug Fixes
- **TotemTimers range display fix**: Fixed totem icons flickering between grey and normal when moving in/out of range while using TotemTimers Style Display
  - The range check (greying out icons when out of totem range) now works correctly with TotemTimers mode

## [v1.5.6](https://github.com/taubut/ShamanPower/releases/tag/v1.5.6) (2026-02-02)

### New Features
- **Totem Twisting option in Settings**: Added "Enable Totem Twisting" toggle to Settings > Totem Bar Mode (same as the checkbox in /sp totems, now also accessible in the options panel)
- **Twist Timer: Hide Decimals**: New sub-option (shown when twisting is enabled) to show whole seconds only on the twist countdown (e.g., "8" instead of "8.3")
- **Totem Cooldown Display**: Show cooldown swipe and remaining time on totems that have cooldowns
  - Displays on both the main totem button and in the flyout menu
  - Affects totems with cooldowns: Grounding Totem, Mana Tide Totem, Stoneclaw Totem, Fire Nova Totem, Earth Elemental, Fire Elemental
  - Shows cooldown swipe animation plus countdown text (minutes or seconds)
  - Enabled by default - can be toggled in Look & Feel > Totem Bar > "Show Totem Cooldowns"
- **Totem Flyout Customization**: New "Totem Flyouts" section in Look & Feel
  - Enable/disable individual totems from appearing in flyout menus
  - Organized by element (Earth, Fire, Water, Air) with colored headers
  - Hide totems you never use to keep your flyouts cleaner
  - All totems enabled by default

### Improvements
- **Improved macro reset timers**: Drop All and Twist macros now use `reset=combat/15` instead of just combat reset
  - Macros will reset 15 seconds after last use OR when leaving combat, whichever comes first
  - Prevents macros from getting stuck mid-sequence if combat ends unexpectedly
  - One-time automatic migration for existing users updating from v1.5.5 or earlier

### Bug Fixes
- **TotemTimers style + Twisting fix**: Fixed Air totem icon rapidly flickering when both "TotemTimers Style Display" and "Twist" options are enabled
  - Now correctly shows the currently active totem icon (Windfury or Grace of Air) instead of always showing the assigned totem
- **TotemTimers style flyout fix**: Fixed flyout menu showing wrong totem when using "TotemTimers Style Display"
  - Previously, the flyout would hide the assigned totem while the main button icon showed the active totem (causing visual confusion like Mana Tide appearing on both the main button and in the flyout)
  - Now correctly hides the active totem from the flyout, so the totem shown on the main button icon doesn't also appear in the flyout

## [v1.5.5](https://github.com/taubut/ShamanPower/releases/tag/v1.5.5) (2026-02-02)

### New Features
- **Reincarnation Ankh tracking**: The Reincarnation icon on the cooldown bar now shows reagent status
  - Icon greys out when you have no Ankhs in your inventory
  - Optional Ankh count display in bottom right corner (enable in Look & Feel > Cooldown Display)
  - Count is color coded: Red (0), Yellow (1-3), White (4+)

### Improvements
- **Macro icons now use dynamic spell icons**: All ShamanPower-created macros now use the `?` icon, allowing `#showtooltip` to dynamically display the correct spell icon
  - Affects totem macros (SP_Earth, SP_Fire, SP_Water, SP_Air), Drop All (SP_DropAll), Totemic Call (SP_Recall), and Earth Shield macro
  - One-time automatic migration for existing users updating from v1.5.4 or earlier

## [v1.5.4](https://github.com/taubut/ShamanPower/releases/tag/v1.5.4) (2026-02-01)

### New Features
- **ShamanPower [Reactive Totems] Module**: Shows large totem icons when party members have cleansable debuffs
  - Displays Tremor Totem icon when party members are feared, charmed, or horrified
  - Displays Poison Cleansing Totem icon when party members are poisoned
  - Displays Disease Cleansing Totem icon when party members are diseased
  - Click-to-cast: left-click the icon to instantly drop the totem
  - Each totem type has its own independently movable frame
  - Event-driven with throttling - only scans when party auras change, no polling
  - Party-only scanning (totems are party-wide, not raid-wide)
  - Full customization in Look & Feel: icon size, scale, opacity, glow effects, sounds, hide text options
  - Slash commands: `/spreactive show` (position frames), `/spreactive hide`, `/spreactive test`, `/spreactive reset`

- **ShamanPower [Expiring Alerts] Module**: Scrolling combat text style alerts when buffs expire
  - **Shield Alerts**: Lightning Shield, Water Shield, and Earth Shield (on your assigned target)
  - **Totem Alerts**: Detects when totems are destroyed by enemies vs expired naturally
    - Per-element toggles (Earth, Fire, Water, Air)
    - Rank stripped from totem names for cleaner display
  - **Weapon Imbue Alerts**: Main hand and off hand tracked separately
  - **Display Modes**: Text only, Icon only, or Icon + Text
  - **Animation Styles**: Scroll Up, Scroll Down, Static Fade, Bounce
  - **Customization**: Text size, icon size, duration, opacity (50-100%), font outline
  - **Sound Options**: Per-alert-type sound toggles
  - Center-aligned alerts with draggable positioning frame
  - Slash commands: `/spalerts show` (position), `/spalerts hide`, `/spalerts test`, `/spalerts reset`, `/spalerts toggle`

- **ShamanPower [Tremor Reminder] Module**: Proactive Tremor Totem reminder when targeting fear-casting mobs
  - Shows a Tremor Totem icon when you target known fear-casters (before anyone gets feared)
  - Built-in database of 50+ TBC dungeon and raid fear-casting mobs
  - Click-to-cast: left-click the icon to instantly drop Tremor Totem
  - Hides automatically when Tremor Totem is already active
  - Customization: icon size, scale, opacity, glow effects, glow color, sound
  - Manage custom mob list via slash commands
  - Slash commands: `/sptremor show`, `/sptremor test`, `/sptremor reset`, `/sptremor add <mob>`, `/sptremor remove <mob>`, `/sptremor list`
  - Based on Sweb's Tremor Totem Reminder WeakAura

### Bug Fixes
- **Weapon enchant totem self-range tracking**: Fixed Windfury and Flametongue Totems not greying out when the shaman walks out of range of their own totem
  - Now detects range via weapon enchant (same method as SPRange module)
  - Affects both Windfury Totem (Air) and Flametongue Totem (Fire)
  - Works correctly when "Party Buff Tracker" is disabled - shaman can still see their own totem range
- **TOC Interface version**: Updated all module TOC files to correct Interface version (20505) so they no longer show as "Out of date" in the addon list
- **ES Tracker caster name**: Fixed Earth Shield Tracker showing "Unknown" for caster name due to broken API return value handling in Classic TBC

## [v1.5.3](https://github.com/taubut/ShamanPower/releases/tag/v1.5.3) (2026-01-30)

### New Features
- **Action Bar Addon Keybind Detection**: "Show Keybinds on Buttons" now detects keybinds from action bar addons
  - Supports Bartender4, Dominos, and ElvUI action bars
  - Scans action bars for spells and displays their keybinds on ShamanPower buttons
  - Works for totem buttons, cooldown bar buttons, and weapon imbue button
  - Falls back to ShamanPower-specific bindings if no action bar keybind found
  - Automatically rescans when action bar addons load or when entering world

*Thanks to SexualRhinoceros from the Shaman Discord for contributing this feature!*

## [v1.5.2](https://github.com/taubut/ShamanPower/releases/tag/v1.5.2) (2026-01-30)

### New Features
- **Flyouts Require Right-Click**: Totem Flyouts now have the option to require Right-Click to show
- **TotemTimers Style Display**: New Totem Bar Mode to change the way Active and Non-Active Totems look
- **Totemic Call On Totem Bar**: New option in Cooldown Bar Items to move the Totemic Call icon to the Totem Bar

### Bug Fixes
- Fixed the Totem Bar from showing range of totems when party range indicators were completely turned off

## [v1.5.1](https://github.com/taubut/ShamanPower/releases/tag/v1.5.1) (2026-01-25)

### Memory Optimizations
- **Cooldown bar shield detection**: Switched from polling to event-driven approach using UNIT_AURA
  - Reduced memory allocation from ~12 KB/call to near 0
  - Shield state now cached and only rescanned when auras change
- **Player totem range checking**: Optimized to scan player buffs once per update tick
  - Checks all 4 totem elements in a single buff scan instead of 4 separate scans
  - Reduced memory allocation from ~6 KB/call to near 0
- **Party range UnitHasBuff**: Simplified to match TotemTimers' approach (direct scan, direct comparison)
- **Removed tracking overhead**: Cleaned up all memory profiling code that was adding overhead

### UI Improvements
- **Earth Shield full opacity when active**: ES button now respects the "Full Opacity When Totem Placed" setting
- **Section descriptions**: Added helpful descriptions to all Look & Feel option sections explaining what each section controls

## [v1.5.0](https://github.com/taubut/ShamanPower/releases/tag/v1.5.0) (2026-01-24)

### Major Performance Improvements
- **Massive memory optimization**: Memory usage in 40-man raids reduced from 60MB+ spikes to stable 2-9MB
- **Event-based Earth Shield tracking**: Replaced full raid scanning with event-driven tracking (inspired by TotemTimers)
  - Now tracks who has your ES when you cast it, instead of scanning all 40 players every update
  - Reduced `FindEarthShieldTarget` memory allocation from ~507KB/call to near 0
- **Earth Shield flyout optimization**: Reuses frames instead of creating new ones when group size changes
  - Pre-computed unit strings eliminate string concatenation garbage
  - Checks if disabled BEFORE doing any work
- **Earth Shield flyout disabled by default** for performance (can enable in Settings)

### Modularization
Split optional features into standalone addon modules:
- **ShamanPower_ESTracker**: Raid ES Tracker - tracks Earth Shields cast by OTHER shamans
- **ShamanPower_PartyRange**: Party Totem Range - shows party members in/out of totem range
- **ShamanPower_SPRange**: Totem Range (for non-shamans) - shows when you're in range of totem buffs
- **ShamanPower_RaidCooldowns**: Raid Cooldown Management - BL/Heroism and Mana Tide calling
- **ShamanPower_ShieldCharges**: Shield Charge Display - large on-screen shield charge numbers

All modules are optional and can be enabled/disabled independently via the WoW addon list.

### Party Buff Tracker Fixes
- Fix numbers not updating when display mode set to "Numbers Only" (was only updating when dots enabled)
- Default frame position now centers on screen instead of above totem bar
- Reset Frame Positions button now centers all frames on screen
- Hide numbers for totems without trackable buffs (Tremor, Searing, Disease Cleansing, Earthbind, etc.) instead of showing 0

## [v1.3.9](https://github.com/taubut/ShamanPower/releases/tag/v1.3.9) (2026-01-23)

### New Features
- **Party Buff Tracker**: Shows number of players in range per totem element as numbers
  - Display on icon or as separate movable frames
  - Element colors (Earth=green, Fire=red, Water=blue, Air=white)
  - Scale, opacity, lock, font size options
- **Full Opacity When Active**: Option for totem bar and cooldown bar to show at full opacity when totems are placed or cooldowns are active

### Duration Bar Enhancements
- Add "None" position option to disable duration bar completely
- Add duration text size option (6-20)
- Increase max bar size to 26 (full icon width)
- Fix bottom vertical direction to shrink toward icon (was shrinking away)

### Pulse Bar Enhancements
- Add "None" position option to disable pulse bar
- Add pulse bar size option (was hardcoded to 4)
- Add pulse text size option (6-20)
- Increase max bar size to 26 (full icon width)
- Fix vertical positions (above_vert, below_vert) to respect size setting

### Cooldown Bar Fixes
- Reduce cooldown text size (was too big for icon)
- Flyout menus now go opposite direction when bar is locked to totem bar

### Range Tracker Fixes
- Fix Windfury range tracking to check active totem, not assigned totem
- Windfury dots now only show for players with ShamanPower installed
- Hide dots for totems without trackable buffs (Tremor, Searing, Earthbind, etc.)

### Performance
- Throttle pulse tracking OnUpdate to 20fps (reduces CPU usage)
- Throttle twist timer tracking OnUpdate to 20fps

### Bug Fixes
- Fix "Allow custom scripts?" warning when right-clicking totems (now uses Totemic Call)

## [v1.3.8](https://github.com/taubut/ShamanPower/releases/tag/v1.3.8) (2026-01-22)

### New Features
- **Shield Charge Display**: Large on-screen charge numbers for Lightning Shield, Water Shield, and Earth Shield
  - Separate toggles for player shield and Earth Shield on target
  - Options for scale, opacity, lock position, hide out of combat, hide when no shields
  - When "Hide When No Shields" is unchecked, shows 0 instead of hiding
- **PVP/Dynamic Mode**: Totem bar shows whatever totem is currently placed (no pre-assignment needed)
  - Enable in Settings tab under "Dynamic Totem Mode"
- **Totem Bar Visibility Options**: Hide out of combat, hide when no totems placed
- **Pop-Out Control**: Option to disable middle-click pop-out feature (Settings > Pop-Out Trackers)
- **Earth Shield Tracker Button**: Added button in Settings to open `/spestrack` configuration

### UI Improvements
- **Reorganized Look & Feel Tab**: Now uses sidebar navigation for cleaner organization
- **Reorganized Buttons Tab**: Now uses sidebar navigation matching Look & Feel
- All options use full-width elements for better readability
- Renamed "Totem Range (SPRange)" to "Totem Range Tracker"
- Moved Shield Charge Display options to Look & Feel tab
- Fixed cramped layouts throughout (Totem Bar Items, Totem Bar Order, Earth Shield Tracker, Cooldown Bar Order)
- Dropdown menus now use full names instead of abbreviations

### Tooltip Improvements
- Added "Middle-click to pop out" hint to button tooltips

### Bug Fixes
- Fix totem twisting timer restarting on second totem
- Fix Drop All Totems cast sequence not resetting after combat ends
- Fix Shield Charge Display "Hide When No Shields" option (now properly shows 0 when unchecked)
- Fix "Allow custom scripts?" warning when right-clicking totems (now uses Totemic Call instead of DestroyTotem)

## [v1.3.7](https://github.com/taubut/ShamanPower/releases/tag/v1.3.7) (2026-01-22)

### Pop-Out Individual Trackers
- Middle-click any button to pop it out as a standalone, movable tracker
- Supports: Individual totems (from flyout), entire element with flyout, cooldown bar items, Earth Shield, Drop All
- SHIFT+Middle-click on popped-out frame to open settings (scale, opacity, hide frame)
- ALT+drag to move popped-out frames
- Popped-out elements with flyouts can have custom flyout direction (Top/Bottom/Left/Right)
- Pop-out state and positions save per-profile and persist across /reload
- Main bar reflows when items are popped out

### Duration Bar Improvements
- Add duration bar position options: Left, Right, Top (Horizontal), Top (Vertical), Bottom (Horizontal), Bottom (Vertical)
- Add duration bar size slider for both totem bar and cooldown bar
- Add duration text position options: Inside Bar (Top), Inside Bar (Bottom), Above Bar, Below Bar, On Icon

### Pulse Bar Improvements (for pulsing totems like Tremor, Healing Stream)
- Add pulse bar position options: On Icon, Above (Horizontal/Vertical), Below (Horizontal/Vertical), Left, Right
- Add pulse time display options: Inside Bar (Top/Bottom), Above Bar, Below Bar, On Icon
- Pulse bar now respects position setting on active totem overlays

### Flyout Improvements
- Add flyout direction option for totem bar when in horizontal mode (Auto, Above, Below)
- Add flyout direction option for cooldown bar when in horizontal mode (Auto, Above, Below)
- Move flyout direction options to Look & Feel tab under Layout section

### Bug Fixes
- Fix cooldown bar hidden items still working with keybinds (buttons created but hidden)
- Fix Earth Shield tracker crash when leaving group (nil table error)
- Fix various option label abbreviations (Horiz/Vert changed to Horizontal/Vertical)
- Fix Windfury Totem range indicator on mini totem bar (now uses same broadcast system as SPRange)

## [v1.3.6](https://github.com/taubut/ShamanPower/releases/tag/v1.3.6) (2026-01-21)
- Fix profile system: Totem bar and cooldown bar positions now properly save and restore per-profile
- Fix all nested settings (display, colors, minimap, autobuff) to properly persist to profiles
- Add shield charge color coding: Green (full), Yellow (half), Red (low) based on remaining charges
- Add "Reset Frames to Center" button in Settings (same as `/spcenter`)
- Rename "Reset Frames" to "Reset to Defaults" for clarity
- Fix `/spcenter` to properly center cooldown bar when unlocked from totem bar

## [v1.3.5](https://github.com/taubut/ShamanPower/releases/tag/v1.3.5) (2026-01-21)
- Raid Cooldowns: Anyone can now set Heroism/Mana Tide assignments (not just raid leader/assist)
- Raid Cooldowns: Fix Mana Tide shaman list not showing for non-leaders
- Raid Cooldowns: Fix assignments not syncing when set to "None"
- Raid Cooldowns: Add Look & Feel options (button opacity, scale, warning icon/text/sound/animation toggles)
- SPRange: `/sprange` now opens the Totem Range config menu directly (`/sprange toggle` for overlay)
- SPRange: Move appearance settings (opacity, icon size, vertical, hide names, hide border) to Look & Feel
- Totem Flyouts: Add "Swap Flyout Click Buttons" option in Look & Feel to swap left/right click behavior

## [v1.3.4](https://github.com/taubut/ShamanPower/releases/tag/v1.3.4) (2026-01-20)
- Earth Shield tracking now works on any target (not just assigned target)
- Shows who currently has your Earth Shield with color-coded names (green=assigned, yellow=other, red=inactive)
- Smart re-apply: button casts on last ES target if assigned target is dead or unassigned
- Earth Shield assignments auto-clear when leaving group/raid/BG

## [v1.3.3](https://github.com/taubut/ShamanPower/releases/tag/v1.3.3) (2026-01-20)
- Add "Look & Feel" tab for UI customization (dedicated to FluffyKable)
- Add Button Padding sliders for Totem Bar and Cooldown Bar spacing
- Move Layout dropdown and Totem Assignments Scale to Look & Feel
- Reorganize options: move UI settings from Settings/Buttons tabs to Look & Feel

## [v1.3.2](https://github.com/taubut/ShamanPower/releases/tag/v1.3.2) (2026-01-20)
- Add "Unlock Cooldown Bar" option to move CD bar independently from totem bar
- Add separate scale sliders for Totem Bar and Cooldown Bar
- CD bar drag handle (green=movable, red=locked) when unlocked
- Position saves correctly across /reload
- ALT+drag support for moving CD bar when drag handle is disabled
- Add keybind options for all cooldown bar buttons (Shield, Recall, Ankh, NS, Mana Tide, BL, Imbue)
- Add option to show keybind text on buttons (top-right corner)
- Auto-update cooldown bar when changing talents/specs
- Add "Exclude from Drop All" toggles to skip specific totem types (Earth, Fire, Water, Air)

## [v1.3.1](https://github.com/taubut/ShamanPower/releases/tag/v1.3.1) (2026-01-19)
- Add cooldown bar order customization (drag to reorder Shield, Recall, Ankh, NS, MTT, BL, Imbue)
- Add totem bar order customization (drag to reorder Earth, Fire, Water, Air buttons)
- Fix locale initialization for non-English clients

## v1.3.0 (2026-01-18)
- Add cooldown bar with visual timers for Shield, Recall, Ankh, Nature's Swiftness, Mana Tide, Bloodlust/Heroism
- Add weapon imbue button with flyout menu
- Add shield button with Lightning/Water Shield toggle
- Cooldown bar shows below totem bar (horizontal) or beside it (vertical layouts)

## v1.2.0 (2026-01-17)
- Add SPRange: Totem Range Tracker overlay for all classes
- Add Raid Cooldown Coordination System for tracking raid-wide shaman cooldowns
- Add active totem overlay feature
- Add vertical layout options (Vertical Right, Vertical Left)
- Merge flyout fixes from Chairface30 fork

## v1.1.0 (2026-01-16)
- Add totem flyout menus (TotemTimers-style quick totem selection)
- Add ALT+drag to move the totem bar
- Add totem duration progress bars
- Add party range indicator dots on mini totem bar
- Add totem twisting support for Air totems
- Add GCD swipe animation on totem buttons
- Grey out totem icons when out of range

## v1.0.8 (2026-01-15)
- Fix macro system interfering with WoW macro UI
- Various bug fixes and stability improvements

## v1.0.2 (2026-01-14)
- Initial public release
- Fork of PallyPower adapted for Shaman totem management
- Mini totem bar with Earth, Fire, Water, Air buttons
- Drop All Totems button
- Totem assignment coordination for raids
- Earth Shield tracking and assignment

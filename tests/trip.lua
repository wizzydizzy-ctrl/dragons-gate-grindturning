-- Exercise two released packages in the same temporary Mudlet profile.
local entry,command,line,view,expect,inventory,start,handlers,sent,notices,step = ...
local function room(id)
    gmcp.Room.Info.num=id
    for _,h in ipairs(handlers) do if h and h[1]=="gmcp.Room.Info" then h[2](h[1]) end end
end
local function quiet(n)
    local before=#sent
    step(n)
    assert(#sent==before, "Unexpected "..tostring(sent[#sent]).." after "..tostring(sent[before]))
end
local function report(vigor,heal)
    line("You have the following elemental runes available to you...")
    line("  heal        -  "..heal.." weaves remain   holy        - 100 weaves remain")
    line("  translocation - 100 weaves remain   vigor       -   "..vigor.." weaves remain")
    line("  restore     - 100 weaves remain")
    line("You may use the following modifier runes upon them...")
end
-- Movement and destination IDs checked against the player log and map.
local shop = [[bar:1773 north:1772 door:1771 west:1769 gate:1281 west:1280 west:1279 west:1278
    northwest:1282 northwest:1283 north:1284 north:1285 northeast:1286 north:1287 north:1288
    gate:1474 north:1473 north:1472 north:1471 north:1443 north:1436 west:1437 southwest:1445
    southwest:1470 southwest:1469 southwest:1468 southwest:1467 gate:1301 south:1295 south:9800
    south:9801 south:9802 door:1637]]
local post = [[door:9802 north:9801 north:9800 north:1295 north:1301 north:1419 north:1418 north:1417
    north:1416 north:1475 west:1386 west:1388 north:1389 north:1390 north:1391 north:1392 north:1393 west:1394 door:1415]]
local bank = [[door:1394 east:1393 south:1392 south:1391 south:1390 south:1389 south:1388 west:1387 west:1385 north:1422 door:1453]]
local home = [[door:1422 south:1385 east:1387 east:1388 east:1386 east:1475 gate:1476 east:1477 east:1478
    east:1479 east:1441 east:1438 southeast:1436 south:1443 south:1471 south:1472 south:1473 south:1474
    gate:1288 south:1287 south:1286 southwest:1285 south:1284 south:1283 southeast:1282 southeast:1278
    east:1279 east:1280 east:1281 gate:1769 east:1771 door:1772 south:1773 bar:1776]]
local function walk(path)
    for name,dest in path:gmatch("(%a+):(%d+)") do
        local cmd = name
        if cmd=="door" or cmd=="gate" or cmd=="bar" then cmd="go "..cmd end
        expect(cmd)
        room(tonumber(dest))
    end
end
local function replaySales()
    local function carry(done)
        line("Items equipped:")
        line("  A light leather buckler [2.2 lbs] (shield arm)")
        line("  A slick hardened snakeskin helm [0.5 lbs] (on head)")
        line("  A closed ribbon tied satin clerical bag [0.1 lbs] (on belt)")
        line("Items carried:")
        line("  An open large leather backpack [23.5 lbs]")
        line("  A closed raccoonskin pack [2.5 lbs]")
        if not done then
            line("  A stone tribal pendant [0.5 lbs]")
            line("  A leather whip [0.2 lbs]")
        end
        line("  A closed ribbon tied satin clerical bag [0.1 lbs]")
        line("Your inventory totals 38.2 lbs.")
    end
    carry(false)
    expect("shop haggle sell tribal confirm")
    line("After an unsuccessful bargaining session, the merchant hands you 22sp for the stone tribal pendant.")
    line("[8 sec. delay]")
    quiet(32)
    expect("shop haggle sell whip confirm")
    line("After a successful bargaining session, the merchant hands you 24sp for the leather whip.")
    line("[8 sec. delay]")
    quiet(32)
    expect("inventory")
    carry(true)
end
local function setup(n)
    room(1776)
    local hud=DGHUD.controller.last_state
    hud.runes_read_at=getEpoch()
    hud.runes={items={{name="vigor", remaining=n},{name="heal",remaining=67}}}
    start("35","A stone room.")
end
setup(0)
expect("turn skeleton") -- off by default
command("stop")
command("ren on")
setup(1)
expect("turn skeleton")
command("stop")
setup(0)
expect("info magick")
report(2,67) -- stale HUD zero should not move the player
expect("turn skeleton")
command("stop")
command("restock off")
command("renew")
setup(0)
expect("info magick")
report(0,67)
assert(entry.updateBlocked())
command("status")
assert(table.concat(notices):find("Ragarn",1,true))
expect("go bar")
quiet(6)
line("The skeleton blocks you from leaving!")
walk(shop)
expect("info magick")
report(0,67)
expect("shop renew vigor")
line("You cannot do that while in combat!")
quiet(7)
expect("shop renew vigor")
line("The vigor rune has been renewed as requested.")
report(100,67)
expect("shop renew heal")
line("The heal rune has been renewed as requested.")
expect("info magick")
report(100,100)
walk(post)
expect("inventory")
assert(entry.isSelling() and DGItemTools.activeMode()=="sellhunt")
replaySales()
walk(bank)
expect("bank deposit all")
quiet(4)
line('The teller says, "Your new account balance is 300 silver."')
quiet(4)
line("You approach a teller, place your coins on the counter, and quietly request to make a deposit...")
line('The teller says, "Your new account balance is 300 silver."')
walk(home)
assert(entry.updateBlocked())
expect("look")
assert(not entry.updateBlocked())
view("A stone room.")
expect("turn skeleton")
command("stop")
print("PASS: Wet Bar to Ragarn, Rurik, Spur Bank and back, combat retry and fresh room scan")
local function leave()
    setup(0)
    expect("info magick")
    report(0,99)
end
leave()
expect("go bar")
room(8888)
assert(not entry.isRunning())
quiet(50)
leave()
command("renew off")
assert(not entry.isRunning())
quiet(50)
command("renew on")
leave()
walk(shop)
expect("info magick")
report(100,100)
walk(post)
expect("inventory")
DGItemTools.command("sellhunt","stop")
quiet(60)
assert(not entry.isRunning() and not DGItemTools.isRunning())
leave()
walk(shop)
expect("info magick")
report(100,100)
walk(post)
expect("inventory")
inventory(2)
walk(bank)
expect("bank deposit all")
quiet(80)
assert(not entry.isRunning())
print("PASS: unexpected room, cancel, manual sale stop and missing deposit confirmation stop safely")
-- Real Vigor Touch, its last weave and a stale HUD value.
local hud=DGHUD.controller.last_state
gmcp.Char.Status.race,gmcp.Char.Status.subclass="Leuian","Heart"
hud.skills={items={{name="Spellcasting",level=8}}}
hud.spells={known=true,items={{number=2,name="Vigor touch"}}}
gmcp.Char.Vitals.fatigue=9
command("renew on")
setup(1)
expect("invoke 2 at Tester")
line("Weaving those runes cost you 3 FPs.")
line("You feel invigorated!")
gmcp.Char.Vitals.fatigue=26
line("[3 sec. delay]")
quiet(12)
expect("info magick")
report(0,100)
expect("go bar")
command("stop")
quiet(12)
print("PASS: confirmed last Vigor Touch, delayed trip, no travel after stop")

gmcp.Char.Vitals.fatigue=60
leave()
walk(shop)
expect("info magick")
report(0,99)
expect("shop renew vigor")
line("The vigor rune has been renewed as requested.")
report(0,99)
expect("info magick")
report(0,99)
quiet(27)
expect("info magick")
quiet(36)
assert(not entry.isRunning())
leave()
walk(shop)
expect("info magick")
report(0,99)
expect("shop renew vigor")
line("You cannot afford that.")
quiet(4)
assert(not entry.isRunning())
leave()
walk(shop)
expect("info magick")
report(100,99)
expect("shop renew heal")
line("The heal rune has been renewed as requested.")
report(100,100)
walk(post)
expect("inventory")
command("stop")
assert(not DGItemTools.isRunning())
quiet(60)
print("PASS: no repeat charge on stale renewal, insufficient money and cancellation during selling")

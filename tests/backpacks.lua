-- All five physical bags have the same description. Reorder two before sale.
local entry,command,line,view,expect,inventory,start,handlers,sent,notices,step = ...
local api = assert(DGCore.modules.huntPacks)
if not api.storesStartingInventory then
    command("bac on")
    start("35","A bar is here.")
    expect("turn skeleton")
    assert(not entry.isSelling())
    print("PASS: older package compatibility")
    return
end
if not DGItemTools.verifiesTurningLoot then return end
local bag, prize = "large leather backpack","glossy finished copper close-faced helm"
local function book() return assert(api.load("Tester")) end
local function carry(extra,closed,pad)
    line("Items equipped:")
    line("  A light leather buckler [2.2 lbs] (shield arm)")
    line("Items carried:")
    for i=1,5 do
        local label = closed==i and "A closed " or "An open "
        line(label..bag..(i==1 and " [23.5 lbs]" or " [5.5 lbs]"))
    end
    line("  A wooden club [1.0 lb]")
    line("  An open personal cloth bag [1.0 lb]")
    for i=1,pad or 0 do line("  Some worn leather city guardsman armor [7.0 lbs] (on body)") end
    if extra then line("  A "..extra.." [1.0 lb]") end
    line("Your inventory totals 60.0 lbs.")
    line(">")
end
local function selector(i) return i==1 and "backpack" or i.." backpack" end
local function inspect(where,duplicate)
    for i=1,5 do
        expect("look in "..selector(i))
        local val = (where==i or duplicate==i) and "a "..prize or nil
        if i==1 then val=(val and val..", " or "").."a short iron rapier, a lantern, a small canteen, a wooden club, and an open personal cloth bag" end
        if i==3 then val=(val and val..", " or "").."a small canteen and a wooden torch" end
        line(val and "Inside the open "..bag.." you see "..val.."." or "There is nothing inside that.")
    end
end
local function nextSale()
    local n=#sent
    DGItemTools.command("sellhunt","start")
    if #sent==n then expect("inventory") else assert(sent[#sent]=="inventory") end
    carry()
end
local function noSale()
    local n=#sent
    step(12)
    assert(#sent==n and not DGItemTools.isRunning(),table.concat(sent,", "))
end
command("backpack status")
assert(not entry.isRunning() and #sent==0)
command("bac on")
start("35","A "..prize.." is here.")
expect("inventory")
carry()
inspect()
expect("get close-faced")
local data = book().data[bag]
assert(data.copies==5 and data.base["small canteen"]==2 and data.base["wooden torch"]==1)
assert(book():personal()["wooden club"] and book():personal()["personal cloth bag"])
assert(book():fromTurning())
line("You pick up a "..prize..".")
for i=5,1,-1 do
    expect("put close-faced in "..selector(i))
    assert(not book():pending())
    if i>1 then line("Sorry, but that cannot hold anything else.") end
end
-- A read-only HUD check may arrive before the game confirms the put.
send("look in backpack")
line("Inside the open "..bag.." you see a small canteen.")
assert(not book():pending())
line("You place the "..prize.." within your open "..bag..".")
expect("turn skeleton")
assert(book().data[bag].loot[prize]==1 and not api.load("Other"):pending())
command("status")
assert(table.concat(notices," "):find("5/5 checked",1,true))
command("stop")
step(40)
start("35","A bar is here.")
expect("inventory")
carry()
inspect(1)
expect("turn skeleton")
assert(book().data[bag].loot[prize]==1)
command("stop")
gmcp.Room.Info.num=1415
DGItemTools.command("sellhunt","haggle on")
nextSale()
inspect(5,2)
noSale()
assert(book():pending())
nextSale()
inspect(2)
expect("get close-faced from 2 backpack")
line("You remove the "..prize.." from your open "..bag..".")
expect("inventory")
carry(prize)
expect("shop haggle sell close-faced confirm")
line("After a successful bargaining session, the merchant hands you 90sp for the "..prize..".")
line("[1 sec. delay]")
assert(not book():pending())
print("PASS: five identical backpacks, overflow, confirmed deposit, restart, duplicate, reorder and personal gear at sale")
DGItemTools.command("sellhunt","stop")
gmcp.Room.Info.num=1776
step(50)
command("backpack")
start("35","A bar is here.")
command("backpack")
expect("look")
view("A "..prize.." is here.")
expect("inventory")
carry(nil,nil,16)
inspect()
expect("turn skeleton")
command("stop")
-- One free slot left after the saddle. No bag has space. The club was
-- cheaper but was present before the run and cannot fund an upgrade.
step(40)
start("35","An old leather saddle is here.")
expect("inventory")
carry(nil,nil,15)
inspect()
expect("get saddle")
line("You pick up an old leather saddle.")
for i=5,1,-1 do
    expect("put saddle in "..selector(i))
    line("Sorry, but that cannot hold anything else.")
end
view("A "..prize.." is here.")
expect("drop saddle")
line("You drop an old leather saddle.")
expect("get close-faced")
line("You pick up a "..prize..".")
expect("turn skeleton")
assert(not book():pending())
command("stop")
print("PASS: five full packs, replace confirmed saddle instead of cheaper personal club")
-- An interrupted scan authorizes neither a drop nor a loose sale.
step(40)
start("35","A "..prize.." is here.")
expect("inventory")
carry(nil,nil,16)
expect("look in backpack")
step(31)
expect("turn skeleton")
assert(book():checking())
command("stop")
gmcp.Room.Info.num=1415
DGItemTools.command("sellhunt","start")
noSale()
assert(table.concat(notices," "):find("Backpack check incomplete",1,true))
print("PASS: mid-run toggle, protected cheapest gear, missing backpack reply and refused sale")
gmcp.Room.Info.num=1776
step(50)
start("35","A "..prize.." is here.")
expect("inventory")
carry(nil,4)
expect("turn skeleton")
assert(book():checking() and book():personal()["wooden club"])
command("stop")
gmcp.Char.Status.name="Other"
DGHUD.controller.last_state.character.name="Other"
step(50)
start("35","A bar is here.")
expect("turn skeleton")
assert(not api.load("Other"):checking())
command("stop")
print("PASS: closed fourth copy blocks the set and another character stays off")

-- Toggle while a strip reply is due. The strip's priority coin path
-- must wait for the scan just like a regular ground pickup.
gmcp.Char.Status.name="Tester"
DGHUD.controller.last_state.character.name="Tester"
step(40)
command("backpack off")
command("strip on")
command("start")
expect("look")
line("[Haunted House, Wet Bar]")
line("A bar is here.")
line("You see the 1st skeleton corpse and the 2nd skeleton.")
line("Obvious exits: None.")
line(">")
expect("strip skeleton")
command("backpack on")
line("You strip the skeleton's body.")
line("You find its silver coins.")
line("The skeleton turns to dust.")
expect("look")
view("A bar and some silver coins are here.")
expect("inventory")
carry()
inspect()
expect("get coin")
line("You pick up 3 silver coins.")
command("stop")
print("PASS: stripped coins also wait for all five backpack checks")

if api.keyword then
    gmcp.Char.Status.name="Mixed"
    DGHUD.controller.last_state.character.name="Mixed"
    step(40)
    command("backpack on")
    start("35","A "..prize.." is here.")
    expect("inventory")
    line("Items equipped:")
    line("A light leather buckler [2.2 lbs] (shield arm)")
    line("A slick hardened snakeskin helm [0.5 lbs] (on head)")
    line("Items carried:")
    line("An open small woven wicker backpack [1.1 lb]")
    line("An open large leather backpack [5.5 lbs]")
    line("An open large leather knapsack [5.5 lbs]")
    line("A wooden club [1.0 lb]")
    line("A wooden club [1.0 lb]")
    line("A crude hand-carved ebony snake figurine [0.1 lbs]")
    line("Your inventory totals 14.3 lbs.")
    for _,dest in ipairs({"wicker","2 backpack","knapsack"}) do
        expect("look in "..dest)
        line("There is nothing inside that.")
    end
    for _=1,2 do
        expect("put club in knapsack")
        line("You place the wooden club within your open large leather knapsack.")
    end
    assert(api.load("Mixed").data["large leather knapsack"].loot["wooden club"]==2)
    expect("put snake in knapsack")
    line("You place the crude hand-carved ebony snake figurine within your open large leather knapsack.")
    assert(api.load("Mixed").data["large leather knapsack"].loot["crude hand-carved ebony snake figurine"]==1)
    expect("get close-faced")
    line("You pick up a "..prize..".")
    expect("put close-faced in knapsack")
    line("Sorry, but that cannot hold anything else.")
    expect("put close-faced in 2 backpack")
    line("Sorry, but that cannot hold anything else.")
    expect("put close-faced in wicker")
    line("You place the "..prize.." within your open small woven wicker backpack.")
    expect("turn skeleton")
    assert(api.load("Mixed").data["small woven wicker backpack"].loot[prize]==1)
    line("The skeleton clatters into a pile of lifeless bones.")
    line("It's called TURN UNDEAD not TURN DEAD.")
    expect("look")
    view("A "..prize.." is here.")
    expect("get close-faced")
    line("You pick up a "..prize..".")
    expect("put close-faced in wicker")
    line("You place the "..prize.." within your open small woven wicker backpack.")
    assert(api.load("Mixed").data["small woven wicker backpack"].loot[prize]==2)
    command("stop")
    print("PASS: mixed backpack, knapsack and wicker destinations in reverse inventory order")
end

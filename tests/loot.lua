local now, sent, notices, timers, handlers, triggers = 100, {}, {}, {}, {}, {}
function getEpoch() return now end
function getMudletHomeDir() return arg[2] end
function echo(message) notices[#notices+1]=message end
function send(command)
    sent[#sent+1]=command
    for _, entry in pairs(handlers) do
        if entry and entry[1]=="sysDataSendRequest" then entry[2](entry[1], command) end
    end
end
function isActive() return 0 end
function exists() return 0 end
function tempTimer(_, handler) timers[#timers+1]=handler; return #timers end
function killTimer(id) timers[id]=false end
function tempRegexTrigger(pattern, fn)
    triggers[#triggers+1] = pattern=="^(.+)$" and fn or false
    return #triggers
end
function killTrigger(id) triggers[id]=false end
function tempAlias() return 65 end
function killAlias() end
function registerAnonymousEventHandler(name,fn) handlers[#handlers+1]={name,fn}; return #handlers end
function killAnonymousEventHandler(id) handlers[id]=false end
function getMudletVersion() return "5.1.2" end
lfs = {mkdir=function() return true end, attributes=function() return "directory" end}
-- Save settings in memory for the duration of this simulated profile.
local saved = {}
yajl = {to_value=function(key) return saved[key] or {} end, to_string=function(t)
    local key = tostring(t)
    saved[key] = t
    return key
end}
gmcp = {
    Char={Status={name="Tester",class="Cleric",race="Hithual",subclass="Hand"},
        Vitals={hp=150,hp_max=150,fatigue=60,fatigue_max=60,roundtime=0,position=0,
            weapon_readied=false,shield_readied=false}},
    Room={Info={name="Haunted House, Wet Bar",num=1776}},
}
DGHUD={controller={last_state={character={name="Tester"},combat={stance="Defensive"}}}}
standing, sitting = true, false
assert(loadfile(arg[1]))()
local entry = DGCombatPackages.entries.GrindTurning
local function command(action) entry.run(action,"grindturning") end
local function line(value)
    matches={value,value}
    for i=1,#triggers do if triggers[i] then triggers[i]() end end
end
local function view(text)
    line("["..gmcp.Room.Info.name.."]")
    line(text)
    line("This room is illuminated.")
    line("You see the 1st skeleton.")
    line("Obvious exits: None.")
    line(">")
end
local function step(n)
    for _=1,n do
        now=now+0.25
        for i=1,#timers do if timers[i] then timers[i]() end end
    end
end
local function expect(text)
    local before = #sent
    for i=1,20 do
        step(1)
        if #sent > before then break end
    end
    assert(#sent==before+1 and sent[#sent]==text,
        "Expected "..text..", got "..table.concat(sent,", ").."\n"..table.concat(notices,"\n"))
end
local function inventory(count,cheapest,shield,second)
    line("Items equipped:")
    line("  A "..(shield or "light leather buckler").." [2.2 lbs] (shield arm)")
    line("Items carried:")
    line("  An open large leather backpack [9.0 lbs]")
    if count>=4 then
        line("  A "..(cheapest or "wooden club").." [1.0 lb]")
        line("  "..(second or "An old leather saddle").." [2.0 lbs]")
        for _=5,count do line("  Some worn leather city guardsman armor [7.0 lbs]") end
    end
    line("Your inventory totals 60.0 lbs.")
    line(">")
end
local function start(minimum,description)
    command("mincost "..minimum)
    command("items on")
    command("coins on")
    command("attack off")
    command("brawling off")
    command("start")
    assert(entry.isRunning(),table.concat(notices,"\n"))
    expect("look")
    view(description)
end
if arg[3] then
    assert(loadfile(arg[3]))()
    return assert(loadfile(arg[4]))(entry,command,line,view,expect,inventory,start,handlers,sent,notices,step)
end
-- Wet Bar. The copper shield costs 58. The owl costs 60 and the parrying shield costs 62.
local function mixedShields(equipped, other)
    line("Items equipped:")
    line("  A "..equipped.." [2.2 lbs] (shield arm)")
    line("Items carried:")
    line("  An open large leather backpack [9.0 lbs]")
    line("  An emerald owl figurine [0.1 lb]")
    line("  A "..other.." [5.0 lbs]")
    line("  A large hammered copper shield [5.0 lbs]")
    for _=6,24 do line("  Some worn leather city guardsman armor [7.0 lbs]") end
    line("Your inventory totals 72.0 lbs.")
    line(">")
end
local copper="large hammered copper shield"
local parrying="light battle scarred ebony parrying shield"
local prize="A glossy finished copper close-faced helm is here."
start("40",prize)
expect("inventory")
mixedShields("light leather buckler",parrying)
expect("drop shield")
line("You drop a large hammered copper shield.")
expect("get close-faced")
line("You pick up a glossy finished copper close-faced helm.")
expect("turn skeleton")
command("stop")
for _,case in ipairs({
    {"bone shield",parrying},
    {parrying,"bronze studded buckskin armor"},
    {"light leather buckler","gold trimmed bronze shield"},
    {copper,"bronze studded buckskin armor"},
}) do
    start("40",prize)
    expect("inventory")
    mixedShields(case[1],case[2])
    expect("drop owl")
    command("stop")
end
DGSharedLootWords.pickup[parrying]="shield"
start("40",prize)
expect("inventory")
mixedShields("light leather buckler",parrying)
expect("drop owl")
command("stop")
DGSharedLootWords.pickup[parrying]="parrying"
start("40",prize)
expect("inventory")
inventory(24,"ebony handled silver war hammer",nil,"Some worn leather city guardsman armor")
expect("drop war")
command("stop")
start("40","An ebony handled silver war hammer, a brass hilted silver khopesh, and a two-handed banded bronze cudgel are here.")
expect("inventory")
inventory(2)
expect("get cudgel")
line("You pick up a two-handed banded bronze cudgel.")
expect("get khopesh")
line("You pick up a brass hilted silver khopesh.")
expect("get war")
line("You pick up an ebony handled silver war hammer.")
expect("turn skeleton")
command("stop")
-- No new look while the first skeleton is still valid. Never mask a death.
start("40","A bar is here.")
line("A skeleton just wandered in behind you at 2 UDs!")
line("2 skeletons just wandered in in front of you at 3 UDs!")
expect("turn skeleton")
line("The skeleton clatters into a pile of lifeless bones.")
line("It's called TURN UNDEAD not TURN DEAD.")
expect("look")
local function corpse()
    line("[Haunted House, Wet Bar]")
    line("A bar is here.")
    line("You see the 1st skeleton corpse and the 2nd skeleton.")
    line("Obvious exits: None.")
end
corpse()
line("Another strips the skeleton's body.")
line("The skeleton turns to dust.")
expect("look")
view("A bar and some silver coins are here.")
expect("get coin")
line("You pick up 2 silver coins.")
expect("turn skeleton")
command("stop")
start("40","A bar is here.")
line("The skeleton falls apart.")
expect("look")
corpse()
expect("strip skeleton")
line("Another strips the skeleton's body.")
line("The skeleton turns to dust.")
line("I don't think the skeleton appreciates that!")
line("[5 sec. delay]")
step(21)
assert(sent[#sent]=="look")
corpse()
expect("strip skeleton")
line("You strip the skeleton's body.")
line("You find its silver coins.")
line("The skeleton turns to dust.")
expect("get coin")
command("stop")
print("PASS: Wet Bar shields, protected collisions, value order, arrivals, contested corpses")
-- The best hood is second, behind one we just dropped for a better item.
start("40","A swirling multicolored globe is here.")
expect("inventory")
inventory(24,"sturdy reinforced leather hood",nil,"A tiny black waitress dress")
expect("drop hood")
line("You drop a sturdy reinforced leather hood.")
expect("get globe")
line("You pick up a swirling multicolored globe.")
view("A polished bone, a sturdy reinforced leather hood, and a bone studded bearskin hood are here.")
expect("drop waitress")
line("You drop a tiny black waitress dress.")
expect("get 2 hood")
line("You pick up a bone studded bearskin hood.")
expect("turn skeleton")
command("stop")
local hoods = "A sturdy reinforced leather hood and a bone studded bearskin hood are here."
start("50",hoods)
expect("inventory")
inventory(2)
expect("get 2 hood")
line('I see no "hood" in the room!')
expect("look")
view("A bone studded bearskin hood is here.")
expect("get hood")
line("You pick up a bone studded bearskin hood.")
expect("turn skeleton")
command("stop")
start("50",hoods)
expect("inventory")
inventory(2)
for i=1,2 do
    expect("get 2 hood")
    line('I see no "2 hood" in the room!')
    if i==1 then expect("look"); view(hoods) end
end
expect("turn skeleton")
command("stop")
start("50","A bone studded bearskin hood is here.")
expect("inventory")
inventory(2)
expect("get hood")
line("Another just picked up a bone studded bearskin hood.")
line('I see no "hood" in the room!')
expect("look")
view("A polished bone is here.")
expect("turn skeleton")
assert(not DGSharedLootWords.rejected("pickup","bone studded bearskin hood","hood"))
command("stop")
start("40","A short rusting bronze gutting knife and a short mahogany-handled platinum knife are here.")
expect("inventory")
inventory(2)
expect("get knife")
line("You pick up a short mahogany-handled platinum knife.")
expect("turn skeleton")
command("stop")
DGSharedLootWords.pickup["gauze bandages"]="gauze"
DGSharedLootWords.pickup["canvas sack"]="canvas"
for _, pair in ipairs({
    {"some gauze bandages","bandages"}, {"a crumpled paper AGC flier","agc"},
    {"a closed canvas sack","sack"}, {"a dirty oak-handled spade","spade"},
}) do
    start("off",pair[1].." is here.")
    expect("inventory")
    inventory(2)
    expect("get "..pair[2])
    line("You pick up "..pair[1]..".")
    expect("turn skeleton")
    command("stop")
end
print("PASS: shared ground words, dropped hood, floor, stale numbers, bounded retry and mixed knives")
local common = "A cold cherry tart, a fresh baked apple pie, a large red pewter tankard of Hithual ale, and a wooden torch are here."
start("off",common)
expect("turn skeleton")
command("stop")
start("35","A cold cherry tart, a wooden torch, a round applewood buckler, a slick hardened snakeskin helm, and some silver coins are here.")
expect("get coin")
line("You pick up 5 silver coins.")
expect("inventory")
inventory(2)
expect("get helm")
line("You pick up a slick hardened snakeskin helm.")
expect("get buckler")
line("You pick up a round applewood buckler.")
expect("turn skeleton")
command("stop")
start("60","A wooden club, an unpriced goodie, a broken dark oiled leather breastplate, and a round applewood buckler are here.")
expect("turn skeleton")
command("stop")
start("60","A gold trimmed bronze shield is here.")
expect("inventory")
inventory(2)
expect("get shield")
command("stop")
start("off","A wooden torch and a smooth handled wooden torch are here.")
expect("inventory")
inventory(2)
expect("get smooth")
line("You pick up a smooth handled wooden torch.")
expect("turn skeleton")
command("stop")
start("60","Some worn leather city guardsman armor is here.")
expect("inventory")
inventory(24)
expect("drop club")
line("You drop a wooden club.")
expect("get city")
command("stop")
start("60","Some worn leather city guardsman armor is here.")
expect("inventory")
inventory(25)
expect("drop club")
line("You drop a wooden club.")
expect("drop saddle")
line("You drop an old leather saddle.")
expect("get city")
command("stop")
start("35","An old leather saddle is here.")
expect("inventory")
inventory(24,"thin lacquered cherry bo staff")
expect("drop bo")
line("You drop a thin lacquered cherry bo staff.")
expect("get saddle")
command("stop")
start("35","An old leather saddle is here.")
expect("inventory")
inventory(24,"thin lacquered cherry bo staff","bone shield")
if DGCore and DGCore.modules.lootCatalog then
 -- Both alternative words are confirmed misses. "bo" could also select the shield.
 expect("turn skeleton")
else
 expect("drop lacquered")
 line('You have no "lacquered" in your inventory!')
 expect("drop cherry")
end
command("stop")
start("35","A round applewood buckler is here.")
expect("inventory")
inventory(24,"round applewood buckler")
expect("turn skeleton")
command("stop")
start("60","A wooden club is here.")
command("mincost off")
expect("look")
view("A wooden club is here.")
expect("inventory")
inventory(2)
expect("get club")
command("stop")
command("min 35")
command("mincost -1")
command("mincost")
assert(notices[#notices]:find("35 silver",1,true))
gmcp.Char.Status.race="Leuian"
command("mincost 75")
gmcp.Char.Status.race="Hithual"
command("mincost")
assert(notices[#notices]:find("35 silver",1,true))
command("status")
assert(table.concat(notices):find("Skeleton minimum",1,true))
start("60","Some bronze studded buckskin armor is here.")
expect("inventory")
inventory(24)
expect("drop club")
line("You drop a wooden club.")
expect("get armor")
line("You pick up some bronze studded buckskin armor.")
local resume = entry.pauseForUpdate()
assert(not entry.isRunning())
entry.resumeAfterUpdate(resume)
assert(entry.isRunning())
command("mincost")
assert(notices[#notices]:find("60 silver",1,true))
command("stop")
print("PASS: refusals, value ordering, cost floor, reserved slot, protected items, settings, resume")

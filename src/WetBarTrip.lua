-- Wet Bar circuit. Each step is authorized by the previous room's GMCP
-- number, not by an echoed movement command or a repeated street name.
local home, shop, post, bank = 1776, 1637, 1415, 1453
local legs = {
    {name="Ragarn's Runes", from=home, to=shop, steps={
        {"go bar",1773}, {"north",1772}, {"go door",1771}, {"west",1769}, {"go gate",1281},
        {"west",1280}, {"west",1279}, {"west",1278}, {"northwest",1282}, {"northwest",1283},
        {"north",1284}, {"north",1285}, {"northeast",1286}, {"north",1287}, {"north",1288},
        {"go gate",1474}, {"north",1473}, {"north",1472}, {"north",1471}, {"north",1443},
        {"north",1436}, {"west",1437}, {"southwest",1445}, {"southwest",1470},
        {"southwest",1469}, {"southwest",1468}, {"southwest",1467}, {"go gate",1301},
        {"south",1295}, {"south",9800}, {"south",9801}, {"south",9802}, {"go door",shop},
    }},
    {name="Rurik's Trading Post", from=shop, to=post, steps={
        {"go door",9802}, {"north",9801}, {"north",9800}, {"north",1295}, {"north",1301},
        {"north",1419}, {"north",1418}, {"north",1417}, {"north",1416}, {"north",1475},
        {"west",1386}, {"west",1388}, {"north",1389}, {"north",1390}, {"north",1391},
        {"north",1392}, {"north",1393}, {"west",1394}, {"go door",post},
    }},
    {name="Spur Bank", from=post, to=bank, steps={
        {"go door",1394}, {"east",1393}, {"south",1392}, {"south",1391}, {"south",1390},
        {"south",1389}, {"south",1388}, {"west",1387}, {"west",1385}, {"north",1422}, {"go door",bank},
    }},
    {name="Wet Bar", from=bank, to=home, steps={
        {"go door",1422}, {"south",1385}, {"east",1387}, {"east",1388}, {"east",1386},
        {"east",1475}, {"go gate",1476}, {"east",1477}, {"east",1478}, {"east",1479},
        {"east",1441}, {"east",1438}, {"southeast",1436}, {"south",1443}, {"south",1471},
        {"south",1472}, {"south",1473}, {"south",1474}, {"go gate",1288}, {"south",1287},
        {"south",1286}, {"southwest",1285}, {"south",1284}, {"south",1283}, {"southeast",1282},
        {"southeast",1278}, {"east",1279}, {"east",1280}, {"east",1281}, {"go gate",1769},
        {"east",1771}, {"go door",1772}, {"south",1773}, {"go bar",home},
    }},
}

local function hudRunes(hud, now)
    local refresh = hud and hud.quiet_refresh
    local data = hud and hud.collector and hud.collector.snapshot
    local report = data and data.runes
    local stamp = refresh and refresh.updated and refresh.updated["info magick"]
    local state = hud and hud.last_state
    if type(stamp)~="number" or (state and type(state.runes_read_at)=="number" and state.runes_read_at>stamp) then
        report,stamp = state and state.runes,state and state.runes_read_at
    end
    if not report or type(report.items) ~= "table" or type(stamp) ~= "number"
        or stamp > now or now-stamp > 60 then return end
    local counts = {}
    for _,row in ipairs(report.items) do
        if type(row.name)=="string" then counts[row.name:lower():gsub("%-", " ")] = tonumber(row.remaining) end
    end
    if counts.vigor then return counts, stamp, report end
end

local function choice(counts, renewed)
    if counts.vigor < 100 and not renewed.vigor then return "vigor" end
    local selected
    for key,n in pairs(counts) do
        if n < 100 and not renewed[key] and (not selected or key < selected) then selected = key end
    end
    return selected
end

return function(api)
    local trip, run = {}, nil
    local function abort(reason)
        api.stop("Wet Bar trip stopped. " .. reason)
    end
    function trip.active() return run ~= nil end
    function trip.selling() return run and run.phase=="sale" or false end
    function trip.status()
        if not run then return end
        if run.phase=="walk" then
            local leg = legs[run.leg]
            return ("%s (%d/%d)"):format(leg.name,run.index-1,#leg.steps)
        end
        return run.label
    end
    function trip.cancel()
        local r = run
        run = nil
        if r and r.ticket and r.ticket.finished==nil and DGItemTools==r.tools
            and r.tools.activeMode()=="sellhunt" then r.tools.command("sellhunt","stop") end
    end
    local function stage(phase,label,delay)
        run.phase,run.label,run.untilAt = phase,label,nil
        run.ready = getEpoch()+(delay or 0.25)
    end
    local function request(command, label, timeout)
        run.untilAt,run.label = getEpoch()+(timeout or 10),label
        run.sending = true
        send(command)
        if run then run.sending = false end
    end
    local function walk(index)
        if run.room~=legs[index].from then return abort("Unexpected departure room.") end
        if index==1 then api.depart() end
        run.leg,run.index,run.blocks = index,1,0
        stage("walk")
        api.say("Walking to "..legs[index].name..".")
    end
    local function readRunes(hud, delay)
        stage("read","Checking rune counts",delay)
        run.requested,run.readAt = 0,getEpoch()
        local _,_,report = hudRunes(hud,run.readAt)
        run.oldReport = report
    end
    function trip.begin(hud)
        if run or api.room()~=home then return end
        if not DGItemTools or not DGItemTools.startTurningSale or DGItemTools.isRunning() then
            return api.stop("Wet Bar trip needs idle Item Tools 1.1.43 or newer. Run dgcore update.")
        end
        run = {room=home, renewed={}, tools=DGItemTools}
        readRunes(hud,0)
    end
    function trip.report(counts)
        local r = run
        if not r or r.phase~="read" or not counts.vigor or api.room()~=r.room then return end
        if r.room==home then
            api.refresh(counts)
            if counts.vigor~=0 then
                run = nil
                return api.say("Vigor is available. Continuing here.")
            end
            r.counts = counts
            return walk(1)
        end
        if r.room~=shop then return abort("Unexpected rune report location.") end
        -- Do not treat an incomplete refresh as evidence that another rune is full.
        for key in pairs(r.counts) do if counts[key]==nil then return end end
        if r.check then
            local n = counts[r.check]
            if not n or n<=r.before then return end
            r.renewed[r.check],r.check = true,nil
        end
        api.refresh(counts)
        r.counts = counts
        local name = choice(counts,r.renewed)
        if not name then
            if counts.vigor<=0 then return abort("Vigor still empty after renewal.") end
            return walk(2)
        end
        if not name:match("^[a-z]+[ a-z]*$") then return abort("Unrecognized rune name.") end
        r.rune,r.before,r.attempts = name,counts[name],0
        stage("renew","Renewing "..name,0.5)
    end
    function trip.observe(text,hud)
        local r = run
        if not r or not r.untilAt or r.phase=="sale" or r.room~=api.room() then return end
        local line = text:lower()
        if r.phase=="walk" and r.expected and (line:find("blocks you from leaving",1,true)
            or line=="you cannot move in that direction.") then
            if r.blocks>=5 then return abort("Exit still blocked in room "..r.room..".") end
            r.blocks,r.expected = r.blocks+1,nil
            stage("walk",nil,1)
        elseif r.phase=="renew" then
            local rune = line:match("^the ([%a%- ]+) rune has been renewed as requested%.$")
            if rune then
                if rune:gsub("%-"," ")~=r.rune then return abort("Unexpected renewal receipt.") end
                r.check = r.rune
                readRunes(hud,2)
            elseif line=="you cannot do that while in combat!" then
                if r.attempts>=31 then return abort("Still in combat at Ragarn's.") end
                stage("renew","Waiting for combat to end",2)
            elseif line:match("^you cannot afford") or line:match("^you don't have enough") or line:find("not enough",1,true)
                or line:match("^the shop is closed") or line:match("^there is no shop here") then
                return abort(text)
            end
        elseif r.phase=="deposit" then
            if line:match("^you approach a teller, .-request to make a deposit%.%.%.$") then r.teller = true end
            if r.teller and line:match('^the teller says, "your new account balance is [%d,]+ silver%."$') then
                walk(4)
            end
        end
    end
    function trip.manual(command)
        if not run or run.sending or run.phase=="sale" then return end
        local verb = command:match("^(%a+)")
        local _, confirmedOnly = api.pickups()
        local travel = " n e s w ne nw se sw north south east west northeast northwest southeast southwest go up down bank shop quit exit logout "
        local inventory = " get take drop put give throw wear ready remove unready open close break "
        if verb and (travel:find(" "..verb.." ",1,true) or (confirmedOnly and inventory:find(" "..verb.." ",1,true))) then
            abort("Manual command detected.")
        end
    end
    function trip.roomChanged()
        local r = run
        local here = api.room()
        if not r or r.phase=="sale" or here==r.room then return end
        if r.phase~="walk" or not here or here~=r.expected then return abort("Unexpected room change.") end
        r.room,r.expected,r.index,r.blocks = here,nil,r.index+1,0
        stage("walk")
    end
    function trip.tick(now,data,hud)
        trip.roomChanged()
        local r = run
        if not r then return end
        if not api.canTurn() then return abort("Cleric status changed.") end
        if r.tools~=DGItemTools then return abort("Item Tools changed during the trip.") end
        if r.phase=="sale" then
            if r.ticket.finished==false then return abort("SellHunt stopped before finishing. Check inventory.") end
            if r.tools.isRunning() then
                if r.tools.activeMode()~="sellhunt" then return abort("Another item routine started.") end
                if now>=r.untilAt then return abort("SellHunt timed out.") end
                return
            end
            if not r.ticket.finished or api.room()~=post then return abort("Sale completion at Rurik's was not confirmed.") end
            return walk(3)
        end
        if r.tools.isRunning() then return abort("Another item routine started.") end
        if r.phase=="read" then
            local counts,stamp,report = hudRunes(hud,now)
            if counts and report~=r.oldReport and stamp>=math.floor(r.readAt) then
                trip.report(counts)
                if not run or r.phase~="read" then return end
            end
        end
        if r.untilAt then
            if now<r.untilAt then return end
            if r.phase=="read" and r.requested<2 then
                r.untilAt=nil
            else
                return abort("No confirmation for "..r.label..". Check room "..r.room.." before continuing.")
            end
        end
        if now<r.ready or not api.ready(now) then return end
        if r.phase=="read" then
            local active = hud and hud.quiet_refresh and hud.quiet_refresh.active
            local capture = hud and hud.collector and hud.collector.active
            if now-r.readAt<6 and ((active and active.wanted and active.wanted["info magick"])
                or (capture and capture.command=="info magick")) then return end
            r.requested=r.requested+1
            return request("info magick","rune report",7)
        elseif r.phase=="renew" then
            r.attempts=r.attempts+1
            return request("shop renew "..r.rune:gsub(" ","-"),"renewing "..r.rune,15)
        elseif r.phase=="deposit" then
            return request("bank deposit all","bank deposit",15)
        end
        local leg = legs[r.leg]
        local step = leg.steps[r.index]
        if step then
            if tonumber(data.position)~=0 then
                if r.standDeadline then
                    if now>=r.standDeadline then return abort("Standing was not confirmed.") end
                    return
                end
                r.standDeadline = now+6
                return send("stand")
            end
            r.standDeadline = nil
            r.expected = step[2]
            return request(step[1],"movement to "..step[2])
        end
        if r.room~=leg.to then return abort("Wrong destination.") end
        if r.room==shop then return readRunes(hud) end
        if r.room==post then
            stage("sale","SellHunt at Rurik's")
            r.untilAt = now+1800
            local pickups, confirmedOnly = api.pickups()
            r.ticket = r.tools.startTurningSale(api.owner, pickups, confirmedOnly)
            if not r.ticket then return abort("SellHunt could not start.") end
        elseif r.room==bank then
            stage("deposit","Depositing all coins")
        elseif r.room==home then
            run = nil
            api.resume()
        end
    end
    return trip
end

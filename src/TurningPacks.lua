-- GrindTurning owns the action queue. DGCore owns the character's persistent
-- record, including deposits made earlier by TheHunt and read by SellHunt.
return function(hunt, send, say, release, inventory, selector)
    local packs, session, reason = {}, nil, nil

    local function core()
        return DGCore and DGCore.modules and DGCore.modules.huntPacks
    end

    local function pause(text)
        session, reason = nil, text
        say(text .. " Training continues. Item pickup and shop trips are paused.")
    end

    function packs.suspend()
        session, reason = nil, nil
    end

    function packs.reset()
        session, reason = nil, nil
        if not (hunt.running and hunt.grindTurning and hunt.backpackEnabled)
            or (hunt.trip and hunt.trip.active()) then return end
        local api = core()
        hunt.tripPickups = {}
        local book = api and api.load(hunt.character)
        if not book or not api.storesStartingInventory or not book:beginCheck() then
            return pause("Cannot save backpack history. Check DGCore and run dgcore update.")
        end
        session = {api=api, phase="start", picked={}, tried={}, misses={}, bags={}, checked=0, total=0}
    end

    function packs.status()
        if not hunt.backpackEnabled then return "Backpack storage off." end
        if not core() then return "Backpack storage needs DGCore. Run dgcore update." end
        if reason then return "Backpack storage paused. " .. reason end
        if not hunt.running then return "Backpack storage on. Checks all bags at start." end
        if not hunt.grindItemsEnabled then return "Backpack storage on. Item pickup off." end
        return "Backpack storage on. Use open carried backpacks."
    end

    function packs.detail()
        if not hunt.backpackEnabled then return end
        if not core() then return "Run dgcore update" end
        if reason then return reason end
        if not session then return end
        if session.phase == "put" then return "Storing " .. session.job.item end
        if session.total>0 then return session.checked.."/"..session.total.." checked" end
        return "Checking starting inventory"
    end

    local function request(s, command, phase, job)
        s.phase, s.job, s.deadline = phase, job, getEpoch()+8
        hunt.sendingGrindLoot = true
        send(command, 0.25, "backpack")
        hunt.sendingGrindLoot = nil
        return true
    end

    local function hudBusy()
        local refresh = DGHUD and DGHUD.controller and DGHUD.controller.quiet_refresh
        return type(refresh)=="table" and (refresh.active or (refresh.pack and refresh.pack.request))
    end

    function packs.wait(now, urgent)
        local s = session
        if not s or not s.deadline then return false end
        if now < s.deadline then return not urgent end
        if s.phase == "put" then hunt.grindInventory = nil end
        pause("Backpack reply timed out.")
        return false
    end

    function packs.prepare(now)
        local s = session
        if not s or s.phase == "ready" then return false end
        if s.deadline then return true end
        if hudBusy() then
            s.waitSince = s.waitSince or now
            if now-s.waitSince >= 8 then return pause("Backpack check delayed by HUD.") end
            return true
        end
        s.waitSince = nil
        if hunt.grindLootBlocked then return pause("Inventory check incomplete.") end
        if not hunt.grindInventory then return inventory(now) end
        if s.phase == "start" then
            local rows = hunt.grindInventory.items
            s.todo, s.phase = s.api.list(rows), "next"
            s.total = #s.todo
        end
        local job = table.remove(s.todo,1)
        if job then return request(s, "look in "..job.selector, "inspect", job) end
        local book = s.api.load(hunt.character)
        if not book or not book:beginRun(hunt.grindInventory.items,s.bags,"grindturning",true) then
            return pause("Check all backpacks are open and carried, then restart.")
        end
        s.book, s.phase = book, "ready"
        s.personal = book:personal()
        s.starting = {}
        for _,row in ipairs(hunt.grindInventory.items) do
            local name = s.api.clean(row.name)
            if not row.equipped and not s.personal[name] and s.api.allowed(name) then
                s.starting[name] = (s.starting[name] or 0) + (row.quantity or 1)
            end
        end
        s.packingStarting = next(s.starting) ~= nil
        say("Saved "..s.checked.." starting backpacks and inventory for "..hunt.character..".")
        return false
    end

    function packs.verified()
        return not hunt.backpackEnabled or (session and session.book ~= nil)
    end

    function packs.canCollect()
        return packs.verified() and not (session and session.packingStarting)
    end

    function packs.canStartTrip()
        if not hunt.backpackEnabled or not hunt.grindRenewEnabled then return true end
        if not packs.verified() then return false end
        if DGItemTools and DGItemTools.verifiesTurningLoot then return true end
        if not session.warned then
            session.warned = true
            say("Backpack sales require updated Item Tools. Run dgcore update before the Wet Bar trip.")
        end
        return false
    end

    function packs.pickup(label, word)
        local s = session
        if not hunt.backpackEnabled then return true end
        if not s or s.phase ~= "ready" then return false end
        local name = s.api.clean(label)
        if not s.personal[name] and s.api.allowed(name) and not hunt.grindExcludedLoot(name)
            and not name:match("%f[%a]runes?%f[%A]") and not name:match("%f[%a]quivers?%f[%A]") then
            s.picked[name] = word
            return true
        end
        return false
    end

    function packs.mayDrop(name, report)
        if not hunt.backpackEnabled then return true end
        local s = session
        if not s or s.phase ~= "ready" then return false end
        name = s.api.clean(name)
        if s.personal[name] or not s.picked[name] or hudBusy() then return false end
        local count = 0
        for _,row in ipairs(report.items) do
            if s.api.clean(row.name)==name then count = count+(row.quantity or 1) end
        end
        return count==1
    end

    function packs.store(now)
        local s = session
        if not s or s.phase ~= "ready" or hudBusy() then return false end
        if not s.packingStarting and not next(s.picked) then return false end
        local report = hunt.grindInventory
        if not report then return inventory(now) end
        local counts = {}
        for _,row in ipairs(report.items) do
            local key = s.api.clean(row.name)
            counts[key] = (counts[key] or 0) + (row.quantity or 1)
        end
        local destinations = s.api.list(report.items)
        for index,row in ipairs(report.items) do
            local name = s.api.clean(row.name)
            local starting = s.packingStarting and s.starting[name] and counts[name] == s.starting[name]
            local picked = s.picked[name] and counts[name]==1 and hunt.tripPickups[row.name]
            if (starting or picked) and not row.equipped and not row.broken
                and not s.personal[name] then
                local word = selector(row, report, s.misses[name] or {})
                if word then
                    for position = #destinations, 1, -1 do
                        local job = destinations[position]
                        local key = job.selector.."/"..name.."/"..word
                        local bag = s.bags[job.selector]
                        if not s.tried[key] and bag and not bag.full and bag.name==job.name and bag.copies==job.copies
                            and s.book:canStore(job.name,name,true) then
                            s.tried[key], job.item, job.index, job.row = true, name, index, row
                            job.key, job.word, job.repeated = key, word, true
                            job.starting = starting
                            return request(s,"put "..word.." in "..job.selector,"put",job)
                        end
                    end
                end
            end
        end
        return false
    end

    function packs.packStarting(now)
        local s = session
        if not s or not s.packingStarting then return false end
        if hudBusy() then return true end
        if packs.store(now) then return true end
        s.packingStarting = false
        if next(s.starting) then
            say("Some loose items could not be packed. Continuing with eligible room loot.")
        end
        return false
    end

    function packs.retry()
        if hunt.running and hunt.grindTurning and hunt.backpackEnabled and reason then
            hunt.grindInventory, hunt.grindLootBlocked = nil, nil
            packs.reset()
        end
    end

    -- Return true only for our confirmed put. Other inventory changes still
    -- invalidate the normal GrindTurning inventory and floor selectors.
    function packs.observe(line, player)
        local lower = line:lower()
        local s = session
        local removed, outer = lower:match("^you remove (.-) from your (.+)%.$")
        local api = removed and core()
        if api and (api.keyword and api.keyword(outer) or outer:match("backpack$"))
            and not (DGItemTools and DGItemTools.activeMode and DGItemTools.activeMode()=="sellhunt") then
            local book = api.load(player)
            if book then book:manualRemoval(line) end
            if s and player == hunt.character then
                local name = s.api.clean(removed)
                if s.personal then s.personal[name] = true end
                s.picked[name] = nil
                if s.book then s.book = book or s.book end
            end
        end
        if not s or player ~= hunt.character then return end
        if s.deadline then
            local delay = tonumber(lower:match("^%[([%d.]+) sec%. delay%]$"))
            if delay then s.deadline = math.max(s.deadline,getEpoch()+delay+8); return end
            if lower == "** command queue cleared." or lower:match("^%* type%-ahead queue full") then
                return pause("Backpack action interrupted.")
            end
        end
        if s.phase == "inspect" then
            local contents = s.api.contents(s.job,line)
            if contents == false then return pause("Could not verify backpack contents.") end
            if contents then
                s.job.items = contents
                s.bags[s.job.selector] = s.job
                s.checked = s.checked+1
                s.phase, s.job, s.deadline = "next", nil, nil
                release()
            end
        elseif s.phase == "put" then
            local job = s.job
            if lower:match("^you place ") then
                local report = hunt.grindInventory
                if not report or report.items[job.index] ~= job.row or not s.book:transfer(job,line,false) then
                    return pause("Could not verify or save the backpack deposit.")
                end
                local contents = s.bags[job.selector].items
                contents[job.item] = (contents[job.item] or 0) + 1
                if job.starting then
                    local remaining = s.starting[job.item] - 1
                    s.starting[job.item] = remaining > 0 and remaining or nil
                end
                s.tried[job.key] = nil
                s.picked[job.item], hunt.tripPickups[job.row.name] = nil, nil
                if (job.row.quantity or 1) > 1 then
                    job.row.quantity = job.row.quantity - 1
                else
                    table.remove(report.items, job.index)
                end
                report.count = report.count - 1
                hunt.gearInventoryFull, hunt.skippedGear = false, {}
                s.phase, s.job, s.deadline = "ready", nil, nil
                release()
                return true
            elseif lower:match("^sorry, but ") or lower:match("^it's too small")
                or lower:match("^that's too large") or lower:match("^that won't fit")
                or lower:match("^there is not enough room") then
                if lower=="sorry, but that cannot hold anything else." then
                    s.bags[job.selector].full = true
                end
                s.phase, s.job, s.deadline = "ready", nil, nil
                release()
            elseif lower:match("^you have no ") or lower:match("^i don't see ") or lower:match("^i see no ") then
                local missing = lower:match('"([^"]+)"')
                if missing==job.word then
                    local misses = s.misses[job.item] or {}
                    misses[job.word] = true
                    s.misses[job.item] = misses
                end
                s.phase, s.job, s.deadline = "ready", nil, nil
                release()
            elseif lower:match("^you can't ") or lower:match("^you cannot ") then
                s.phase, s.job, s.deadline = "ready", nil, nil
                release()
            elseif lower:match("^it's closed") then
                hunt.grindInventory = nil
                pause("Backpack or item changed.")
            end
        elseif s.phase == "ready" then
            local gone = lower:match("^you place (.-) within ") or lower:match("^you drop (.+)%.$")
                or lower:match("^you ready (.+)%.$") or lower:match("^you give (.-) to ")
            if gone then s.picked[s.api.clean(gone)] = nil end
        end
    end

    function packs.interrupt(readOnly)
        local s = session
        if not s then return end
        -- A HUD or manual inspection can follow a queued put. Its contents
        -- report cannot satisfy the pending deposit, so keep waiting for the receipt.
        if readOnly and s.phase == "put" then return end
        if s.phase ~= "ready" then
            pause("Another inventory action interrupted the backpack check.")
        elseif not readOnly then
            s.picked, hunt.tripPickups = {}, {}
            s.starting, s.packingStarting = {}, false
            for _,bag in pairs(s.bags) do bag.full = nil end
        end
    end
    return packs
end

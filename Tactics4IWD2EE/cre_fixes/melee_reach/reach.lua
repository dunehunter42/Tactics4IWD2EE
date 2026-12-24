-- Terrain reachability trial. No native hooks, actions or actor writes.
-- BCS: See(...,0) followed by I2T_CanReachMeleeTarget().
-- Unknown is deliberately allowed; false means terrain search proved no route.
I2T_MeleeReachDebug = true
local cache = {}
local directions={{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}

-- Pure search, also exercised outside the game. nil = budget exhausted.
function I2T_MeleeReachSearch(w,h,sx,sy,passable,goal,estimate,budget,seeds)
    local heap,seen,closed={}, {}, {}
    local function push(n)
        local i=#heap+1
        while i>1 do
            local p=math.floor(i/2)
            if heap[p].f<=n.f then break end
            heap[i]=heap[p];i=p
        end
        heap[i]=n
    end
    local function pop()
        local n,last=heap[1],table.remove(heap)
        if #heap>0 then
            local i=1
            while i*2<=#heap do
                local c=i*2
                if c<#heap and heap[c+1].f<heap[c].f then c=c+1 end
                if last.f<=heap[c].f then break end
                heap[i]=heap[c];i=c
            end
            heap[i]=last
        end
        return n
    end
    local function key(x,y)return y*w+x end
    if sx<0 or sy<0 or sx>=w or sy>=h then return nil,0,'invalid-start' end
    -- A ghost/flying attacker is allowed to start on its own valid terrain.
    if not passable(sx,sy) then return nil,0,'blocked-start' end
    for _,s in ipairs(seeds or {{sx,sy}}) do
        if not seen[key(s[1],s[2])] then
            seen[key(s[1],s[2])]=0
            push({x=s[1],y=s[2],g=0,f=estimate(s[1],s[2])})
        end
    end
    local count=0
    while #heap>0 do
        local n=pop();local k=key(n.x,n.y)
        if not closed[k] then
            if goal(n.x,n.y) then return true,count,'route' end
            if count>=budget then return nil,count,'budget' end
            closed[k]=true;count=count+1
            for _,d in ipairs(directions) do
                local x,y=n.x+d[1],n.y+d[2]
                if x>=0 and y>=0 and x<w and y<h and not closed[key(x,y)]
                    and passable(x,y)
                    and (d[1]==0 or d[2]==0 or
                        (passable(n.x+d[1],n.y) and passable(n.x,n.y+d[2]))) then
                    local g=n.g+((d[1]~=0 and d[2]~=0) and 1.41421356237 or 1)
                    local nk=key(x,y)
                    if not seen[nk] or g<seen[nk] then
                        seen[nk]=g;push({x=x,y=y,g=g,f=g+estimate(x,y)})
                    end
                end
            end
        end
    end
    return false,count,'no-terrain-route'
end

local function weaponReach(actor)
    local res=IEex_GetEquippedWeaponRES(actor)
    if not res or res=='' then return nil end
    local wrapper=IEex_DemandRes(res,'ITM')
    if not wrapper:isValid() then wrapper:free();return nil end
    local ok,result=pcall(function()
        local item=wrapper:getData()
        local header=IEex_GetEquippedWeaponHeader(actor)
        if header>=IEex_ReadWord(item+0x68,0) then return nil end
        local ability=item+IEex_ReadDword(item+0x64)+header*0x38
        if IEex_ReadByte(ability,0)~=1 then return nil end
        -- Same reach conversion used by installed IEex melee/AoO code.
        return IEex_ReadWord(ability+0xE,0)*20+40
    end)
    wrapper:free()
    if ok then return result end
end

local function evaluate(actor,target,p,q)
    local area=IEex_ReadDword(p+0x12)
    if area<=0 or IEex_ReadDword(q+0x12)~=area then return false,0,'different-area' end
    local reach=weaponReach(actor)
    if not reach then return nil,0,'not-melee-or-unknown-weapon' end
    local sx,sy=IEex_GetActorLocation(actor)
    local tx,ty=IEex_GetActorLocation(target)
    -- Preserve native attack handling when already close enough.
    if (sx-tx)^2+(sy-ty)^2<=reach^2 then return true,0,'in-reach' end
    local wrapper=IEex_DemandRes(IEex_ReadLString(area,8)..'SR','BMP')
    if not wrapper:isValid() then wrapper:free();return nil,0,'missing-searchmap' end
    local ok,result,count,reason=pcall(function()
        local data=wrapper:getData()
        local w,h=IEex_ReadDword(data+0x12),IEex_ReadDword(data+0x16)
        local cw,ch=IEex_ReadByte(0x84D6A0,0),IEex_ReadByte(0x84D6A1,0)
        if w<1 or h<1 or w>4096 or h>4096 or cw<1 or ch<1 then
            return nil,0,'invalid-searchmap'
        end
        local cells={}
        local function passable(x,y)
            local k=y*w+x
            if cells[k]~=nil then return cells[k] end
            local t=IEex_GetBitmapPixelIndex(data,x,y)
            if t<0 or t>15 then error('unsupported terrain index') end
            local valid=IEex_ReadByte(p+0x50BB+t,0)~=255
            cells[k]=valid;return valid
        end
        local function distance(x,y)
            -- Nearest point in a cell, allowing edge approach without requiring
            -- the attacker to stand on the target's (possibly solid) cell.
            local dx=math.max(x*cw-tx,0,tx-((x+1)*cw-1))
            local dy=math.max(y*ch-ty,0,ty-((y+1)*ch-1))
            return math.sqrt(dx*dx+dy*dy)
        end
        local ax,ay=math.floor(sx/cw),math.floor(sy/ch)
        local seeds={}
        for y=math.max(0,math.floor((ty-reach)/ch)-1),math.min(h-1,math.floor((ty+reach)/ch)+1) do
            for x=math.max(0,math.floor((tx-reach)/cw)-1),math.min(w-1,math.floor((tx+reach)/cw)+1) do
                if distance(x,y)<=reach and passable(x,y) then seeds[#seeds+1]={x,y} end
            end
        end
        -- Search backwards from ALL possible attack cells. An isolated ledge
        -- can be rejected without flooding the attacker's entire large room.
        if #seeds==0 then return false,0,'no-approach-cell' end
        return I2T_MeleeReachSearch(w,h,ax,ay,passable,
            function(x,y)return x==ax and y==ay end,
            function(x,y)return math.max(math.abs(x-ax),math.abs(y-ay)) end,4096,seeds)
    end)
    wrapper:free()
    if not ok then return nil,0,'error:'..tostring(result) end
    return result,count,reason
end

function I2T_CanReachMeleeTarget()
    local actor=IEex_Lua_ActorID
    if not actor or not IEex_IsSprite(actor,false) then return true end
    local target=IEex_GetBCSObjectID(actor,LastMarkedObject)
    if not target or not IEex_IsSprite(target,false) then return false end
    local p,q=IEex_GetActorShare(actor),IEex_GetActorShare(target)
    local now=IEex_GetGameTick()
    local sx,sy=IEex_GetActorLocation(actor)
    local tx,ty=IEex_GetActorLocation(target)
    local terrain={}
    for i=0,15 do terrain[#terrain+1]=IEex_ReadByte(p+0x50BB+i,0) end
    local key=table.concat({target,IEex_ReadDword(p+0x12),IEex_ReadDword(q+0x12),
        sx,sy,tx,ty,IEex_GetEquippedWeaponRES(actor),IEex_GetEquippedWeaponHeader(actor),
        table.concat(terrain,',')},':')
    local old=cache[actor]
    if old and old.key==key and now>=old.tick and now-old.tick<15 then return old.allowed end
    local ok,result,count,reason=pcall(evaluate,actor,target,p,q)
    if not ok then result,count,reason=nil,0,'error:'..tostring(result) end
    local allowed=result~=false
    cache[actor]={key=key,tick=now,allowed=allowed,reason=reason,logtick=old and old.logtick or now}
    if I2T_MeleeReachDebug and (not old or old.reason~=reason or now<old.logtick or now-old.logtick>=30) then
        cache[actor].logtick=now
        local line=string.format('[MeleeReach] %s -> %s: %s (%s; nodes=%d)',
            IEex_ReadLString(p+0x554,32),IEex_ReadLString(q+0x554,32),
            result==nil and 'UNKNOWN/ALLOW' or (allowed and 'REACHABLE' or 'UNREACHABLE'),
            reason or '',count or 0)
        local f=io.open('I2T_MeleeReach.log','a')
        if f then f:write(line,'\n');f:close() end
    end
    return allowed
end

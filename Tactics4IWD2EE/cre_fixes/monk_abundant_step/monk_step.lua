-- Tactics #2 trial: Step when a force wall/cage intersects the actor-target line.
-- Called only by BCS after See() and the ability cooldown check; no tick callback.
local areas={}
local blockers={USWOFORC=true,USCOFORC=true}
local function between(sx,sy,tx,ty,bx,by)
 local dx,dy=tx-sx,(ty-sy)*4/3
 local length=dx*dx+dy*dy
 if length==0 then return false end
 local t=((bx-sx)*dx+(by-sy)*4/3*dy)/length
 if t<=0 or t>=1 then return false end
 local x,y=bx-(sx+t*dx),(by-(sy+t*(ty-sy)))*4/3
 -- Native collision creatures are spaced ~30px apart along the force barrier.
 return x*x+y*y<=28*28
end
local function barrierIDs(area,now)
 local c=areas[area]
 if c and now>=c.tick and now-c.tick<15 then return c.ids end
 c={tick=now,ids={}};areas[area]=c
 IEex_IterateIDs(area,0x31,function(id)
  if IEex_IsSprite(id,false) then
   local p=IEex_GetActorShare(id)
   if blockers[IEex_ReadLString(p+0x554,32):upper()] then c.ids[#c.ids+1]=id end
  end
 end)
 return c.ids
end
function I2T_MonkNeedsAbundantStep()
 local actor=IEex_Lua_ActorID
 if not actor or not IEex_IsSprite(actor,false) then return false end
 local target=IEex_GetBCSObjectID(actor,LastMarkedObject)
 if not target or target==actor or not IEex_IsSprite(target,false) then return false end
 local self,other=IEex_GetActorShare(actor),IEex_GetActorShare(target)
 local area=IEex_ReadDword(self+0x12)
 if area<=0 or IEex_ReadDword(other+0x12)~=area then return false end
 local sx,sy=IEex_GetActorLocation(actor)
 local tx,ty=IEex_GetActorLocation(target)
 for _,id in ipairs(barrierIDs(area,IEex_GetGameTick())) do
  if IEex_IsSprite(id,false) then
   local p=IEex_GetActorShare(id)
   if IEex_ReadDword(p+0x12)==area
    and blockers[IEex_ReadLString(p+0x554,32):upper()]
    and bit.band(bit.bor(IEex_ReadDword(p+0x5BC),IEex_ReadDword(p+0x920)),0xFC0)==0 then
    local bx,by=IEex_GetActorLocation(id)
    if between(sx,sy,tx,ty,bx,by) then return true end
   end
  end
 end
 return false
end

assert(state=="intro")
keys={}
pd.gameWillPause()
for i=1,20 do advance() end
keys={a=true}
advance()
assert(state=="title" and last==24)
keys={u=true}
advance()
assert(state=="intro" and intro.age==0)
keys={}
for i=1,80 do advance() end
keys={b=true}
advance()
assert(state=="title")
pd.gameWillPause()
keys={r=true}
advance()
assert(selection==1)
keys={a=true}
advance()
keys={}
for i=0,359 do crank=i advance() end
assert(p.hp==100)
pd.gameWillPause()
-- Put a target in the cone, then switch while the pellets are in flight.
crank=90
swap()
swap()
enemies[1].x=p.x+52
keys={a=true}
advance()
swap()
keys={}
for i=1,5 do advance() end
assert(#enemies==10 and p.cool==13 and weapon==1)
reset()
crank=nil
keys.r=true
for i=1,106 do advance() end
keys.r=false
for i=1,3600 do advance() if state=="SIGNAL LOST" then break end end
assert(state=='SIGNAL LOST')
keys.b=true
advance()
assert(p.hp==100 and state=='play')
keys={r=true,a=true}
for i=1,340 do
 -- The original sensor opens the ambush behind us. Turn and clear it.
 if i==107 then
  swap()
  keys={l=true}
  advance()
  keys={}
  for j=1,17 do advance() end
  keys={a=true}
  advance()
  keys={}
  for j=1,15 do advance() end
  assert(#enemies==7)
  keys={r=true}
  advance()
  keys={r=true,a=true}
 end
 if i==240 then swap() swap() end
 -- Hold position before the first jump so the next guard enters range.
 if i==135 then
  keys.r=false
  for j=1,24 do advance() end
  keys.r=true
 end
 keys.b=p.ground and p.x>704 and p.x<750
 advance()
end
assert(p.x<gate and p.x>shaft and solid(gate,160))
keys={l=true}
for i=1,20 do if p.x<=shaft then break end advance() end
keys={d=true}
advance()
keys={}
for i=1,40 do advance() end
assert(p.y==lower and not station.dest)
swap() -- Use RAIL until the first ammo pickup.
keys={r=true,a=true}
for i=1,160 do advance() end
swap() swap()
assert(math.abs(p.x-switch)<23 and not station.collected[1] and not station.collected[2])
keys={d=true}
advance()
assert(station.enabled)
damage()
damage()
assert(p.hp==85)
keys={l=true}
-- The lower sensor should drop all four packs into walking reach.
for i=1,160 do advance() end
assert(station.released and station.ammo==80)
assert(station.collected[1] and not station.collected[2] and p.hp==100 and station.door==105 and not solid(gate,160))
keys={u=true}
advance()
keys={}
for i=1,40 do advance() end
assert(p.y==upper and not station.dest)
-- Face the exit and fire from the lift before approaching the last jump.
keys={r=true,a=true}
advance()
keys={a=true}
for i=1,42 do advance() end
keys={r=true,a=true}
for i=1,200 do
 -- Aim back at ants that dive past the player on the exit ledge.
 if p.x>=exitX-6 and #enemies>0 and enemies[1].x<p.x then
  local target=enemies[1]
  crank=90+math.deg(math.atan(target.y-12-(p.y-19),target.x-p.x))
  keys.l=false
  keys.r=false
 else keys={r=true,a=true} end
 keys.b=p.ground and p.x>1574 and p.x<1620
 advance()
 if state=='SECTOR CLEAR' then break end
end
print(state,p.x,p.y,#enemies,p.hp)
assert(state=='SECTOR CLEAR')
crank=nil
local carryAuto=station.ammo
keys={b=true}
advance()
assert(sector==2 and weapon==1 and p.ammo==carryAuto and #enemies==14)
pd.gameWillPause()
keys={r=true}
for i=1,40 do advance() end
keys={}
for i=1,3600 do advance() if state=="SIGNAL LOST" then break end end
assert(state=="SIGNAL LOST")
keys={b=true}
advance()
assert(sector==2 and p.hp==100 and #enemies==14 and p.ammo==carryAuto)
swap()
crank=90
keys={u=true}
advance()
assert(weapon==3)
keys={}
for i=0,345,15 do crank=i advance() end
crank=90
keys={a=true}
advance()
assert(#shots==5 and shots[1].dy>0 and shots[5].dy<0 and p.cool==18)
for i=1,10 do advance() end
assert(#shots==0 and #enemies==14)
keys={u=true}
advance()
assert(weapon==1)
keys={}
advance()
keys={u=true}
advance()
assert(weapon==2)
keys={}
for i=0,345,15 do crank=i advance() end
crank=nil
keys={r=true,a=true}
for i=1,1800 do
 local nearest,dist=nil,195
 for _,a in ipairs(enemies) do
  local range=math.abs(a.x-p.x)
  if range<dist then nearest,dist=a,range end
 end
 keys.r=true
 crank=90
 if nearest then
  crank=90+math.deg(math.atan(nearest.y-12-(p.y-19),nearest.x-p.x))
  keys.r=dist>115 or i%100>65
 end
 keys.b=p.ground and ((p.x>434 and p.x<480) or (p.x>974 and p.x<1020) or (p.x>1484 and p.x<1530))
 -- Evade incoming rockets without giving up the deck jumps.
 for _,shot in ipairs(hostileShots) do
  if shot.rocket and p.ground and math.abs(shot.x-p.x)<78 and shot.dx*(p.x-shot.x)>0 then keys.b=true end
 end
 advance()
 if weapon~=2 then
  for j=1,#weapons do swap() if weapon==2 then break end end
  assert(weapon==2)
 end
 if state~='play' then break end
end
print(state,p.x,p.y,#enemies,p.hp)
for _,a in ipairs(enemies) do print(a.x,a.y,a.flying) end
assert(p.grenades==10 and p.missiles==2 and p.firebombs==1)
assert(state=='SECTOR CLEAR')
keys={b=true}
crank=nil
advance()
assert(p.grenades==10 and p.missiles==2 and p.firebombs==1)
assert(sector==3 and #nodes==3 and #enemies==6)
pd.gameWillPause()
-- Fire from spawn using absolute crank aim, then retry the checkpoint.
crank=90-math.deg(math.atan(53,219-p.x))
keys={a=true}
for i=1,6 do advance() end
assert(#nodes==2)
crank=nil
keys={}
for i=1,3600 do advance() if state=="SIGNAL LOST" then break end end
assert(state=="SIGNAL LOST")
keys={b=true}
advance()
assert(sector==3 and #nodes==3 and #enemies==6 and p.hp==100)
keys={r=true,a=true}
for i=1,45 do advance() end
assert(p.x<235 and #nodes==3 and solid(235,120))
keys={}
for i=1,80 do advance() end
assert(#nodes==3 and #enemies==5 and p.hp==100)
for _,nx in ipairs({235,485,735}) do
 for i=1,100 do
  if p.x>=nx-72 and p.x<=nx-66 then break end
  keys={l=p.x>nx-66,r=p.x<nx-72,a=true}
  advance()
 end
 keys={r=true}
 advance()
 keys={u=true,a=true}
 for i=1,25 do
  advance()
  if not solid(nx,120) then break end
 end
 assert(not solid(nx,120))
 keys={a=true}
 for i=1,32 do advance() end
end
keys={r=true,a=true}
for i=1,80 do advance() end
print(state,p.x,p.y,#enemies,p.hp)
assert(state=="SECTOR CLEAR" and #nodes==0)
keys={b=true}
advance()
for n=4,last-1 do
 pd.gameWillPause()
 assert(sector==n and room and loadProgress()>=n)
 for frame=1,600 do
  keys={a=true,r=true}
  local tx,ty=p.x+50,p.y-19
  local dist=230
  for _,e in ipairs(enemies) do
   local d=math.abs(e.x-p.x)
   if not e.sleeping and d<dist and (not nodes or not nodes[1] or e.x<nodes[1]) then
    tx,ty,dist=e.x,e.y-13,d
   end
  end
  if dist<100 then keys.r=false end
  if nodes and nodes[1] and nodes[1]-p.x<145 and dist==230 then
   tx,ty=nodes[1]-16,108
   keys.r=false
  end
  for _,x in ipairs(room.strips) do
   if p.ground and x-p.x<=36 and x>p.x then keys.b=true end
  end
  if not p.ground then keys.r=true end
  crank=90+math.deg(math.atan(ty-(p.y-19),tx-p.x))
  advance()
  if state~="play" then break end
 end
 print(state,n,room.name,p.hp,p.x,#enemies)
 assert(state=="SECTOR CLEAR" and loadProgress()>=n+1)
 keys={b=true}
 crank=nil
 advance()
end
assert(sector==last and boss.hp==60 and weapon==2)
pd.gameWillPause()
keys={a=true}
for i=1,30 do advance() end
assert(boss.hp==60)
keys={}
for i=1,1800 do advance() if state=="SIGNAL LOST" then break end end
assert(state=='SIGNAL LOST')
keys={b=true}
advance()
assert(sector==last and p.hp==100 and boss.hp==60)
keys={a=true}
for i=1,1200 do
 local bolt=boss.bolts[1]
 keys.b=bolt and bolt.y==154 and bolt.x-p.x<52 and bolt.x>p.x and p.ground
 advance()
 if state~='play' then break end
end
print(state,boss.hp,p.hp,tick)
assert(state=='MISSION CLEAR' and p.hp==100)
keys={}
for i=1,32 do advance() end
keys={b=true}
advance()
assert(state=="title" and selection==24 and loadProgress()==24)
keys={r=true}
advance()
keys={a=true}
advance()
assert(sector==1 and weapon==1 and #enemies==11 and not next(station.collected) and not station.enabled)
assert(loadProgress()==24)
print("24 SECTOR TEST PASSED")

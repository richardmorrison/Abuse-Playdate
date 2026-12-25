from lupa import LuaRuntime
from pathlib import Path
from PIL import Image
source=Path(__file__).resolve().parents[1]/'source'
lua=LuaRuntime()
with Image.open(source/'story.png') as story:
    lua.globals().storyHeight=story.height
    assert story.width==368 and story.mode=='RGBA'

lua.execute("""
local noop=function() end
audioLog={}
local function synth()
    local voice={setVolume=noop,stop=noop,setAttack=noop,setRelease=noop}
    function voice:playNote(hz) assert(hz>0) audioLog[hz]=self end
    return voice
end
local function loadSample(path)
    if not path:match("^weapons/") and (not audioAssets or not audioAssets[path..".pda"]) then return nil,"missing" end
    return {setVolume=noop,play=function(self,n) audioLog[path]=n end,
        stop=function() audioLog[path]=nil end}
end
fades={}
local image={draw=noop,drawFaded=function(self,x,y,alpha,pattern)
 assert(x==40 and y==79 and alpha>0 and alpha<1 and pattern==8)
 table.insert(fades,alpha)
end,getSize=function() return 368,storyHeight end,getImage=function(self,id) assert(id>=1 and id<=46) return self end}
seen={}
local sizes={switches=4,trapdoors=14,smoke=5,guns=96,missiles=32,actors=87,debris=12,flies=31,green=27,rockets=32,grenades=8,warden=5,effects=23,lights=4}
local function atlas(name)
 seen[name]={}
 return {getImage=function(self,id)
  assert(id>=1 and id<=sizes[name])
  seen[name][id]=true
  return image
 end}
end
local g={pushContext=noop,popContext=noop,clear=noop,image={kDitherTypeBayer8x8=8,new=function() return image end},imagetable={new=atlas},
 drawLine=function(x,y,x2,y2) assert(x and y and x2 and y2) end,drawRect=noop,fillRect=noop,setColor=noop,drawText=noop,setImageDrawMode=noop,setDrawOffset=noop}
local function fileplayer(path)
 return {setVolume=noop,play=function(self,n) audioLog[path]=n return true end,
    stop=function() audioLog[path]=nil end}
end
playdate={file={exists=function(path) return audioAssets and audioAssets[path] end},setMenuImage=function(im) assert(im) end,datastore={read=function(key)
 if key=="controls" then return controls end
 return saved
end,write=function(data,key)
 if key=="controls" then controls=data else saved=data end
 return true
end},getReduceFlashing=function() return quietMode or false end,graphics=g,display={setRefreshRate=noop},sound={fileplayer={new=fileplayer},synth={new=synth},sampleplayer={new=loadSample}},
 getSystemMenu=function() return {addMenuItem=noop} end,
 kButtonRight='r',kButtonLeft='l',kButtonA='a',kButtonB='b',kButtonUp='u',kButtonDown='d',
 buttonIsPressed=function(k) return keys[k] end,buttonJustPressed=function(k) return keys[k] end,
 isCrankDocked=function() return crank==nil end,getCrankPosition=function() return crank or 0 end}
""")
lua.execute((source/'score.lua').read_text())
lua.execute((source/'map.lua').read_text())
lua.execute((source/'melee.lua').read_text())
lua.execute((source/'traps.lua').read_text())
lua.execute('''
local doors=Traps.new(doorCircuit)
local function step(x,y,held)
    Traps.step(doors,x,y,held,doorCircuit)
end
step(85,-909,true)
assert(not doors[8].active)
for i=1,12 do step(105,-909,true) end
assert(doors[10].frame==20 and not Traps.blocks(doors[10],150,-900))
step(105,-909,false)
for i=1,12 do step(195,-909,true) end
assert(doors[10].frame==15 and Traps.blocks(doors[10],150,-900))
step(195,-909,false)
step(195,-909,true)
assert(doors[9].phase==4 and not doors[261].active)
step(195,-909,false)
assert(doors[261].active)
doors=Traps.new(doorCircuit)
step(1155,-713,false)
assert(not doors[91].active)
for t=1,190 do
    step(1205,-713,false)
    assert(doors[92].active==(t%3~=0))
    for i=0,3 do
        local first=32+31*i
        local door=doors[11+i]
        if t==first then assert(door.phase==1) end
        if t==first+3 then assert(not Traps.blocks(door,door.node.x,-710)) end
        if t<first then assert(door.phase==0) end
    end
end
step(205,-713,false)
assert(doors[91].active)
step(204,-713,false)
assert(not doors[91].active)
print("Five switch doors, held action, XOR, sensor edges and phased opening passed")
local c=Traps.new()
Traps.step(c,1505,-570,true)
Traps.step(c,1485,-540,true)
Traps.step(c,1485,-570,false)
assert(not c[6].active and c[161].remaining==0)
for t=1,72 do
    Traps.step(c,t==1 and 1504 or 0,t==1 and -541 or 0,t==1)
    assert(c[6].active and c[161].active==(t>=21) and c[154].active==(t>=62))
    for _,id in ipairs({158,159,160}) do
        local door=c[id]
        assert(door.frame==door.node.first+math.min(t-1,6))
        assert(Traps.blocks(door,door.node.x+12,door.node.y-5)==(t<=4))
    end
    assert(c[49].frame==1+math.max(0,math.min(t-63,6)))
    assert(Traps.blocks(c[49],1275,185)==(t<67))
end
assert(c[49].phase==2)
for i=1,10 do Traps.animate(c[49],false) end
assert(c[49].phase==0 and c[49].frame==1)
c=Traps.new()
assert(not c[6].active and c[154].remaining==0 and Traps.blocks(c[49],1275,185))
print("One-use switch, four trapdoors, ordered delays, frame collision and reset passed")
''')
lua.execute((source/'effects.lua').read_text())
lua.execute((source/'main.lua').read_text().replace('import "map"','').replace('import "melee"','').replace('import "traps"','').replace('import "effects"','').replace('import "score"','')+"""
assert(loadProgress()==1)
saved={version=1,unlocked=25}
assert(loadProgress()==1)
saved={version=1,unlocked=1.5}
assert(loadProgress()==1)
saved={version=2,unlocked=4}
assert(loadProgress()==1)
saved=nil
local advance=playdate.update
"""+(source.parent/"tests/route.lua").read_text())

lua.execute("""
for i=1,4 do assert(seen.switches[i]) end
for i=1,7 do assert(seen.trapdoors[i]) end
for i=47,55 do assert(seen.actors[i],"missing player pose "..i) end
for i=1,48 do assert(seen.guns[i]) end
for i=1,23 do assert(seen.effects[i], "missing effect "..i) end
for i=1,4 do assert(seen.lights[i]) end
quietMode=true
Effects.reset()
seen.effects,seen.lights={},{}
Effects.muzzle(100,100)
Effects.vault()
Effects.light({x=100,y=100},{{x=125,y=100,rail=true}})
Effects.draw()
assert(seen.lights[3] and not seen.lights[2] and not seen.lights[4])
assert(seen.effects[14] and not seen.effects[10])
for i=1,30 do Effects.step() end
seen.effects={}
Effects.draw()
assert(next(seen.effects)==nil)
print("Effects and reduced flashing passed")
""")

lua.globals().quietMode=False
# Relaunch with the previous run's persisted data.
lua.execute((source/'main.lua').read_text().replace('import "map"','').replace('import "melee"','').replace('import "traps"','').replace('import "effects"','').replace('import "score"','')+"""
;(function()
assert(state=="intro" and selection==24 and intro.age==-60)
keys={}
fades={}
for i=1,60 do playdate.update() end
assert(intro.age==0 and #fades==47 and fades[1]<fades[24] and fades[25]>fades[47])
quietMode=true
showIntro(true)
fades={}
for i=1,60 do playdate.update() end
assert(#fades==0 and intro.age==0)
quietMode=false
showIntro()
assert(intro.age==0)
print("Studio logo timing, fades and reduced flashing passed")
for i=1,240+storyHeight do playdate.update() end
assert(state=="intro")
playdate.update()
assert(state=="title" and selection==24 and intro==nil)
for i=1,5 do assert(seen.smoke[i]) end
quietMode=true
keys={l=true}
playdate.update()
keys={u=true}
playdate.update()
assert(state=="intro")
keys={}
for i=1,30 do playdate.update() end
assert(seen.smoke[1] and not seen.smoke[2])
keys={b=true}
playdate.update()
assert(state=="title" and selection==23 and not frontRight)
quietMode=false
keys={r=true}
playdate.update()
print("Opening scroll, replay, skip, smoke and reduced flashing passed")
keys={a=true}
playdate.update()
assert(boss.hp==60 and sector==24)
assert(p.grenades==10 and p.missiles==2 and p.firebombs==1 and weapon==2)
print("Resume after relaunch passed")
for _,sound in ipairs({"auto","scatter","rail","hostile","swap"}) do
    assert(audioLog["weapons/"..sound]==1,"missing audio "..sound)
end
assert(audioLog[52] and audioLog[65] and audioLog[740])
assert(audioLog[52]~=audioLog[65] and audioLog[52]~=audioLog[740])
print("Independent weapon, player, enemy and world cues passed")
showTitle()
assert(not frontRight)
for i=0,359 do assert(crankAngle(i)==(90-i)%360) end
keys={b=true}
pd.update()
assert(frontRight and loadControls().frontRight and not settingsSaveFailed and loadProgress()==24)
for i=0,359 do assert(crankAngle(i)==crankAngle(i+360) and crankAngle(i)==(90+i)%360) end
sector=1
reset()
keys={}
for _,pair in ipairs({{270,13},{0,19},{90,25},{180,31},{315,16},{225,34}}) do
    crank=pair[1]
    update()
    assert(p.frame==pair[2])
end
crank=nil
keys={u=true}
update()
assert(p.frame==16)
showTitle()
keys={b=true}
pd.update()
assert(not frontRight and not loadControls().frontRight and loadProgress()==24)
print("Both crank orientations, docked aim and separate grip saves passed")

sector=1
reset()
keys={}
enemies={{x=370,y=180,face=-1,hp=3}}
for i=1,9 do update() assert(antFrame(enemies[1])==37) end
keys={r=true}
update()
assert(bodyFrame()==1)
update()
assert(antFrame(enemies[1])==37)
update()
assert(bodyFrame()==2)
update()
assert(antFrame(enemies[1])==38)
keys={}
p.x=98
update()
assert(bodyFrame()==11 and antFrame(enemies[1])==37)
p.frame=13
local x,y=muzzlePosition(weapons[1])
assert(x==p.x+17 and y==p.y-20)
x,y=muzzlePosition(weapons[2])
assert(x==p.x+18 and y==p.y-25)
p.face,p.frame=-1,25
x,y=muzzlePosition(weapons[3])
assert(x==p.x-15 and y==p.y-20)
for frame=13,36 do
    p.frame=frame
    for _,gun in ipairs(weapons) do
        x,y=muzzlePosition(gun)
        assert(math.abs(x-p.x)<32 and y<p.y and y>=p.y-46)
    end
end
print("Stride transitions and 144 muzzle positions passed")

weapon=1
reset()
enemies={}
crank=90
keys={a=true}
station.ammo=20
local start=p.x+17
for i,distance in ipairs({9,18,28.5,39,51.5,64,79,94,112,130,151.5,173}) do
    update()
    assert(#shots==math.ceil(i/6))
    assert(shots[1].x==start+distance and shots[1].age==i)
end
keys={}
update()
assert(#shots==1 and shots[1].age==7)
reset()
keys={a=true}
enemies={{x=p.x+4,y=p.y,hp=1,face=-1}}
update()
assert(#enemies==0 and #shots==0)
reset()
p.x=gate-12
enemies={{x=gate+15,y=p.y,hp=3,face=-1}}
update()
assert(#shots==0 and enemies[1].hp==3)
print("AUTO cadence, acceleration, expiry, close hit and closed gate passed")

-- Real steps in Service Lift and both ends of Relay Hall's first deck.
keys={}
crank=nil
for _,case in ipairs({{1,716,765,165},{2,450,550,150},{2,690,600,150}}) do
    sector=case[1]
    reset()
    p.x,p.y=case[3],case[4]
    p.immune=60 -- Keep the target still for the ledge traversal measurement.
    local a={x=case[2],y=180,face=1,hp=3}
    enemies={a}
    local leapt=false
    for i=1,52 do
        update()
        assert(not blocked(a.x,a.y))
        if a.jumping then
            assert(antFrame(a)==56)
            leapt=true
        end
    end
    assert(leapt and a.ground and a.y==p.y and math.abs(a.x-p.x)<=12,"stuck at "..case[2])
end
sector=1
reset()
p.x=gate-50
enemies={{x=gate+30,y=180,hp=3,face=-1}}
for i=1,60 do
    update()
    assert(not enemies[1].jumping and not enemies[1].crouch and not enemies[1].pouncing)
    assert(enemies[1].x>gate and enemies[1].y==180 and p.hp==100)
end
-- Finish the jump even when the player moves outside the wake-up range.
sector=2
reset()
p.x,p.y=550,150
local jumper={x=470,y=180,hp=3,face=1}
enemies={jumper}
for i=1,5 do update() end
assert(jumper.jumping)
p.x=930
for i=1,30 do update() end
assert(jumper.ground and jumper.y==150 and not jumper.jumping)
print("Ant ledge pursuit, landing and gate blocking passed")

sector=1
reset()
keys={}
p.x=515
pd.update()
local waiting={}
for _,a in ipairs(enemies) do
    if a.trigger then
        waiting[#waiting+1]=a
        assert((a.x==405 or a.x==435) and (a.y==66 or a.y==96))
        assert(a.trigger.sx==565 and a.trigger.sy==147 and a.trigger.rx==50 and a.trigger.ry==50)
        assert(antFrame(a)==65)
    end
end
assert(#waiting==4 and #enemies==11)
p.x=516
pd.update()
for _,a in ipairs(waiting) do assert(not a.trigger and antFrame(a)==66) end
p.x=110
for i=1,30 do pd.update() end
for _,a in ipairs(waiting) do assert(a.ground and a.y==180 and not a.release and not a.landedAt) end
for id=65,71 do assert(seen.actors[id],"missing ceiling pose "..id) end
reset()
assert(enemies[6].trigger and enemies[6].y==66 and not enemies[6].release)
print("Original Service Lift sensor, four drops, landing and restart passed")

for _,dir in ipairs({-1,1}) do
    for _,dodge in ipairs({false,true}) do
        sector=2
        reset()
        p.x=250
        local ant={x=p.x-90*dir,y=180,hp=3,face=dir}
        enemies={ant}
        keys={}
        for i=1,12 do
            pd.update()
            if ant.crouch then break end
        end
        assert(ant.crouch and antFrame(ant)==57 and seen.actors[57])
        local x=ant.x
        for i=1,9 do pd.update() assert(ant.x==x and p.hp==100) end
        if dodge then keys={b=true} end
        pd.update()
        assert(ant.pouncing and antFrame(ant)==56 and seen.actors[56])
        keys={}
        for i=1,9 do pd.update() end
        assert(ant.x==x+100*dir and ant.ground and not ant.pouncing)
        assert(p.hp==(dodge and 100 or 97))
    end
end
print("Pounce wind-up, direction lock, contact and jump evasion passed")

local function firingLane()
    sector=2
    reset()
    keys={}
    crank=nil
    p.x=140
    local a={x=300,y=180,hp=3,face=-1}
    enemies={a}
    for i=1,16 do
        pd.update()
        if a.aim then break end
    end
    assert(a.aim and #hostileShots==0)
    return a
end
for _,evade in ipairs({false,true}) do
    local a=firingLane()
    for i=1,13 do pd.update() assert(#hostileShots==0) end
    for i=58,64 do assert(seen.actors[i]) end
    pd.update()
    assert(#hostileShots==1 and hostileShots[1].dx==-1 and hostileShots[1].dy==0)
    enemies={}
    for i=1,32 do
        keys.b=evade and i==13
        pd.update()
    end
    assert(p.hp==(evade and 100 or 97))
    reset()
    assert(#hostileShots==0)
end
local a=firingLane()
shots={{x=a.x+5,y=165,dx=-4,dy=0}}
pd.update()
assert(a.dodging and a.hp==2 and not a.aim)
for i=1,18 do pd.update() end
assert(a.ground and not a.dodging and #hostileShots==0)
sector=1
reset()
p.x=gate-70
local guard={x=gate+70,y=180,hp=3,face=-1}
enemies={guard}
for i=1,36 do pd.update() assert(not guard.aim and #hostileShots==0) end
assert(p.hp==100)
sector=3
reset()
p.x=170
local guard2={x=320,y=180,hp=3,face=-1}
enemies={guard2}
for i=1,24 do pd.update() assert(not guard2.aim and #hostileShots==0) end
hostileShots={{x=244,y=165,dx=-1,dy=0,age=0}}
for i=1,4 do pd.update() end
assert(#hostileShots==0 and #nodes==3 and p.hp==100)
print("Ranged warning, hits, jump evasion, dodge, gate and node collision passed")
sector=10
reset()
assert(room.art=="room08" and not roofAt(200))
sector=11
reset()
assert(room.art=="room09" and roofAt(240) and not roofAt(330))
local crawler={x=240,y=180,hp=3,face=-1,ground=true}
enemies={crawler}
keys={}
crank=nil
shots={{x=235,y=165,dx=4,dy=0}}
pd.update()
assert(crawler.rising and crawler.hp==2)
for i=1,8 do pd.update() end
assert(crawler.roof and crawler.y==121)
for i=1,44 do pd.update() end
assert(#hostileShots==1 and hostileShots[1].dy>0 and crawler.x<240)
for id=72,85 do assert(seen.actors[id],"missing roof pose "..id) end
p.x=crawler.x
pd.update()
assert(crawler.release and not crawler.roof)
for i=1,25 do pd.update() end
assert(crawler.ground and crawler.y==180)
sector=12
reset()
p.x=300
local edge={x=391,y=121,hp=2,face=-1,roof=0,ready=60}
enemies={edge}
assert(roofAt(391) and not roofAt(388))
pd.update()
assert(edge.release and not edge.roof)
print("Original ceiling tiles, pursuit, firing, drop and landing passed")
sector=1
assert(#serviceHearts==6)
for i,h in ipairs(serviceHearts) do
    reset()
    p.x,p.y=h.x,h.y>300 and lower or upper
    stationUpdate()
    assert(p.hp==100 and not station.collected[i])
    p.hp=70
    stationUpdate()
    assert(p.hp==85 and station.collected[i])
    stationUpdate()
    assert(p.hp==85)
    reset()
    assert(not station.collected[i])
end
p.x,p.y=serviceHearts[1].x,serviceHearts[1].y
p.hp=98
collectHeart(station)
assert(p.hp==100 and station.message=="Health +2" and station.collected[1])
reset()
print("Six hearts, capped healing, full health, single collection and restart passed")
assert(#serviceAmmo==4)
weapon=1
reset()
enemies={}
keys={}
p.x,p.y=ammoTrigger.sx,upper
stationUpdate()
assert(not station.released)
p.x,p.y=ammoTrigger.sx-ammoTrigger.rx,lower
stationUpdate()
assert(not station.released)
p.x=p.x+1
stationUpdate()
assert(station.released and station.packY[1]==serviceAmmo[1].y+5)
p.x=shaft+40
for frame=1,20 do stationUpdate() end
for i,pack in ipairs(serviceAmmo) do
    assert(station.packY[i]==lower-1 and not station.packs[i])
    p.x=pack.x
    stationUpdate()
    stationUpdate()
    assert(station.packs[i] and station.ammo==i*20)
end
station.ammo=1
keys={a=true}
update()
assert(p.cool==6 and station.ammo==0)
for i=1,6 do update() end
assert(p.cool==10 and station.ammo==0)
weapon=2
station.ammo=20
p.cool=0
update()
assert(station.ammo==20 and p.cool==15)
reset()
assert(station.ammo==0 and not next(station.packs))
print("Linked sensor, four ammo drops, AUTO cadence, RAIL and reset passed")
local expected={room06=2,room10=6,room13=2}
local total=0
for index,r in ipairs(rooms) do
    sector=index+3
    reset()
    assert(#r.hearts==(expected[r.art] or 0))
    for i,h in ipairs(r.hearts) do
        reset()
        total=total+1
        p.x=h.x
        assert(not blocked(p.x,180))
        keys={}
        collectHeart(health)
        assert(not next(health.collected))
        p.hp=1
        for frame=1,23 do
            if frame==4 then p.vy=-10 end
            vertical(p)
            assert(not blocked(p.x,p.y))
            collectHeart(health)
        end
        assert(health.collected[i] and p.hp<=100)
        pd.gameWillPause()
        reset()
        assert(not next(health.collected))
    end
end
assert(total==10)
print("Ten corridor hearts, jump reachability, pause maps and reset passed")
sector=3
reset()
for _,x in ipairs(nodes) do
    p.x=x-7
    assert(not contactHit({x=x+13,y=p.y,pouncing=true,face=-1}))
    p.x=x+13
    assert(not contactHit({x=x-7,y=p.y,pouncing=true,face=1}))
end
-- A rail shot overlaps the far hitbox before its centre touches the node.
for _,direction in ipairs({1,-1}) do
    for _,open in ipairs({false,true}) do
        reset()
        local x=nodes[2]+3
        if open then table.remove(nodes,2) end
        p.x=x-direction*40
        enemies={{x=x+direction*10,y=180,hp=3,face=-direction}}
        shots={{x=x-direction*9,y=161,dx=direction*4,dy=0,rail=true}}
        keys={}
        update()
        assert(open and #enemies==0 or not open and #enemies==1 and enemies[1].hp==3)
    end
end
sector=1
reset()
p.x=gate-4
local other={x=gate+16,y=p.y,pouncing=true,face=-1}
assert(not contactHit(other))
station.door=105
assert(contactHit(other))
other.face=1
assert(not contactHit(other))
other.face=-1
other.pouncing=nil
assert(not contactHit(other))
other.flying=true
assert(not contactHit(other))
sector=3
reset()
p.x=110
enemies={{x=122,y=180,face=-1,hp=4,ground=true}}
keys={}
for i=1,20 do update() end
assert(p.hp==97 and p.x==110 and p.push==0)
print("Ant dive facing, harmless walking and flyer contact, close wall pounce passed")
reset()
enemies={}
keys={}
quietMode=true
damage()
assert(p.hp==85 and p.quiet)
for frame=1,7 do
    seen.actors[86]=nil
    pd.update()
    assert(seen.actors[86])
    damage()
    assert(p.hp==85)
end
seen.actors[86]=nil
pd.update()
assert(not seen.actors[86])
for frame=9,32 do
    seen.actors={}
    pd.update()
    assert(seen.actors[bodyFrame()])
end
quietMode=false
damage()
keys={a=true,r=true}
local before=p.x
pd.update()
assert(p.hp==70 and seen.actors[87] and not p.quiet and p.x>before and #shots>0)
reset()
assert(not p.hitTick and not p.reaction)
print("Both hit reactions, immunity, reduced flashing, controls and contact barriers passed")

-- Directional push decays and each pixel is tested against the closed gate.
sector=1
reset()
keys={}
enemies={}
local startX=p.x
damage(1)
damage(-1)
for frame=1,4 do update() end
assert(p.x==startX+10 and p.hp==85 and p.push==0)
reset()
enemies={}
p.x=gate-8
damage(1)
for frame=1,4 do update() end
assert(p.x==gate-7 and not blocked(p.x,p.y))
p.immune,p.hp=0,1
damage(-1)
assert(state=="SIGNAL LOST" and #p.parts==5)
for frame=1,45 do pd.update() end
for _,part in ipairs(p.parts) do assert(part.rest and not solid(part.x,part.y)) end
for i=1,12 do assert(seen.debris[i]) end
keys={b=true}
pd.update()
assert(state=="play" and not p.parts and not p.push and p.hp==100)
print("Knockback, collision, death frames, landing and retry passed")

-- Fire RAIL and SCATTER from both sides of a gate and across open floor.
sector=2
for _,gun in ipairs({2,3}) do
    for _,face in ipairs({-1,1}) do
        reset()
        enemies={}
        weapon=gun
        p.x,p.face=240,face
        crank=nil
        keys={a=true}
        update()
        local mx,my=muzzlePosition(weapons[gun])
        local centre=shots[gun==2 and 1 or 3]
        assert(centre.x==mx+face*(gun==2 and 32 or 16) and math.abs(centre.y-my)<0.01)
        reset()
        weapon=gun
        p.x,p.face=240,face
        enemies={{x=p.x+face*48,y=180,face=-face,hp=1}}
        for frame=1,4 do update() end
        assert(#enemies==0)
    end
end
sector=3
for gun=1,3 do
    reset()
    weapon=gun
    p.x=nodes[1]-8
    enemies={{x=nodes[1]+13,y=180,hp=3,face=-1}}
    keys={a=true}
    update()
    assert(#shots==0 and enemies[1].hp==3 and #nodes==3)
end
print("RAIL and SCATTER muzzle alignment, standing hits and three weapon barriers passed")
sector=2
reset()
local target=enemies[1]
assert(target.hp==4)
target.x,target.y=190,180
enemies={target}
keys={}
for hit=1,4 do
    shots={{x=target.x-5,y=target.y-12,dx=4,dy=0,age=1}}
    update()
    assert(target.hp==4-hit)
    assert(#enemies==(hit==4 and 0 or 1))
end
print("Original ground ant to AUTO damage ratio passed")

sector=2
reset()
keys={}
p.x=110
local jumper={x=310,y=180,hp=3,face=-1,ground=true}
enemies={jumper,{x=325,y=180,face=-1,hp=3}}
assert(not approachLeap(jumper,-200))
enemies={jumper}
update()
assert(jumper.leaping and jumper.y<180 and not jumper.dodged)
p.x=620
for frame=1,18 do update() end
assert(jumper.ground and not jumper.leaping and jumper.x<310)
sector=3
reset()
local sentry={x=nodes[1]+25,y=180,face=-1,hp=3,ground=true}
enemies={sentry}
assert(not approachLeap(sentry,-192))
print("Ant approach direction, congestion, landing and gate checks passed")

sector=1
reset()
enemies={}
p.x,p.y,p.ground=switch,lower,false
keys={d=true}
stationUpdate()
assert(not station.enabled)
p.ground=true
stationUpdate()
assert(station.enabled and station.door==0)
keys={}
for frame=1,21 do stationUpdate() end
assert(station.door==105 and not gateBlocks(160))
sector=4
reset()
enemies={}
p.x=room.strips[1]-5
keys={b=true}
update()
assert(p.hp==100)
keys={}
for frame=1,24 do update() end
assert(p.hp==85 and p.x<room.strips[1]-5)
reset()
enemies={}
p.x,p.hp=room.strips[1],1
keys={a=true}
pd.update()
assert(state=="SIGNAL LOST" and #shots==0 and p.parts)
print("Grounded power switch, opening gate, spike jump, recoil and fatal hit passed")
sector=1
keys={}
for _,quiet in ipairs({false,true}) do
    quietMode=quiet
    reset()
    enemies={}
    local c=station.circuit
    assert(#serviceCircuit==6 and station.quiet==quiet)
    p.x=297
    fieldStep(station)
    assert(not c[177].active)
    p.x=298
    for i=1,15 do
        fieldStep(station)
        assert(c[177].active and c[176].active==(i>=2))
        assert(c[173].active==(i>=9) and c[172].active==(i>=15))
    end
    assert(c[172].bottom==179)
    pd.gameWillPause()
    keys={l=true}
    for i=1,14 do pd.update() end
    assert(p.x==290 and p.hp==100)
    -- A field repels players but does not intercept bullets.
    shots={{x=272,y=165,dx=-4,dy=0,rail=true}}
    keys={}
    for i=1,3 do update() end
    assert(#shots==1 and shots[1].x==176)
    keys={}
    p.x,p.y=269,150
    pushFields(station)
    assert(p.x==269)
    p.x,p.y=1347,180
    fieldStep(station)
    assert(c[177].active)
    p.x=1348
    for i=1,15 do fieldStep(station) end
    assert(not c[176].active and not c[173].active and not c[172].active)
    reset()
    assert(not station.circuit[177].active and station.circuit[175].remaining==0)
end
quietMode=false
print("Level 01 field chain timing, pushback, release, pause map and reset passed")
sector=2
reset()
keys={}
p.x=120
local fly={x=245,y=120,face=-1,hp=4,flying=true,flash=0}
enemies={fly}
flyerFire(fly,0)
assert(#hostileShots==1 and hostileShots[1].dx<0 and hostileShots[1].dy>0)
for i=1,3 do flyerFire(fly,0) end
assert(#hostileShots==1)
flyerFire(fly,0)
assert(#hostileShots==2)
for i=1,20 do flyerFire(fly,0) end
assert(#hostileShots==2)
flyerFire(fly,0)
assert(#hostileShots==3)
local rocket=hostileShots[1]
local x,y=rocket.x,rocket.y
stepHostileShots()
assert(math.abs((rocket.x-x)^2+(rocket.y-y)^2-7.5^2)<0.001)
for i=1,20 do stepHostileShots() end
assert(p.hp==94 and #hostileShots==0)
sector=3
reset()
p.x=185
fly.x=275
fly.wait=0
flyerFire(fly,0)
assert(#hostileShots==0)
hostileShots={{x=245,y=160,dx=-1,dy=0,age=0,rocket=17}}
stepHostileShots()
assert(#hostileShots==0 and p.hp==100)
for i=1,40 do
    tick=i*2
    updateFlyer(fly,p.x-fly.x,0)
    assert(not blocked(fly.x,fly.y) and fly.x>=247 and #hostileShots==0)
end
print("Flyer burst delays, rocket speed, direct hit, gate cover and bounce passed")

sector=2
reset()
seen.flies={}
fly={x=240,y=120,face=-1,hp=4,flying=true,flash=0,wait=100}
enemies={fly}
p.x=115
for i=1,24 do pd.update() end
for i=1,12 do assert(seen.flies[i]) end
p.x=240
for i=1,14 do pd.update() end
for i=13,18 do assert(seen.flies[i]) end
shots={{x=fly.x-4,y=fly.y-8,dx=4,dy=0,age=1}}
pd.update()
assert(fly.hp==3 and seen.flies[24])
for i=1,18 do pd.update() end
for i=19,23 do assert(seen.flies[i]) end
assert(not blocked(fly.x,fly.y))
shots={{x=fly.x-4,y=fly.y-8,dx=4,dy=0,rail=true}}
pd.update()
assert(#enemies==0)
reset()
assert(#hostileShots==0)
print("All flyer flight, turn, flinch and smoke frames, defeat and reset passed")

sector=18
reset()
keys={}
seen.flies={}
assert(room.art=="room16" and #enemies==4)
p.x=79 -- exactly at the sensor boundary
local first=enemies[1]
assert(first.profile.sx==-21 and first.profile.delay==60 and first.profile.total==0)
shots={{x=first.x-4,y=99,dx=4,dy=0,rail=true}}
pd.update()
assert(first.sleeping and not first.wake and first.hp==4)
p.x=78
pd.update()
p.x=100
for i=1,13 do pd.update() end
for i=25,31 do assert(seen.flies[i]) end
for _,a in ipairs(enemies) do assert(a.sleeping and a.hp==4) end
pd.update()
for _,a in ipairs(enemies) do
    assert(not a.sleeping and not blocked(a.x,a.y) and a.y==118)
end
local shooter=enemies[4]
assert(shooter.x==180)
flyerFire(shooter,0)
assert(#hostileShots==1)
for i=1,60 do flyerFire(shooter,0) end
assert(#hostileShots==1)
flyerFire(shooter,0)
assert(#hostileShots==2)
reset()
assert(enemies[4].sleeping and not enemies[4].wake and #hostileShots==0)
print("Bulkhead sensor boundary, seven wake frames, immunity, single shots and reset passed")

sector=20
reset()
assert(room.art=="room18" and #enemies==14 and green and ambushX==855)
local pods={}
for _,a in ipairs(enemies) do
    if a.green then
        assert(a.profile.total==2 and a.profile.delay==20 and a.profile.gap==3)
        pods[#pods+1]=a
    end
end
assert(#pods==5)
enemies=pods
p.x=805
local oldOffset=g.setDrawOffset
local worldX
g.setDrawOffset=function(x,y) if x<0 then worldX=-x end end
shots={{x=500,y=150,dx=4,dy=0,rail=true}}
for i=1,4 do pd.update() end
for _,a in ipairs(pods) do assert(not a.wake and a.hp==4) end
p.x=806
seen.green={}
for i=1,24 do
    pd.update()
    for _,a in ipairs(pods) do
        assert(a.x>=worldX and a.x<worldX+400)
        assert(a.sleeping and flyerFrame(a)==math.ceil(i/2))
    end
end
g.setDrawOffset=oldOffset
assert(#hostileShots==0)
pd.update()
for _,a in ipairs(pods) do assert(not a.sleeping and not blocked(a.x,a.y)) end
local scout=pods[3]
enemies={scout}
local oldX=scout.x
for i=1,30 do pd.update() end
assert(scout.x>oldX and scout.face==1)
for i=1,26 do assert(seen.green[i],"missing green flyer frame "..i) end
shots={{x=scout.x-4,y=scout.y-8,dx=4,dy=0,age=1}}
pd.update()
assert(scout.hp==3 and seen.green[27])
reset()
assert(#enemies==14 and enemies[1].sleeping and not enemies[1].wake)
sector=18
reset()
assert(not green and not ambushX and #enemies==4)
print("Five linked green flyers, camera, all 27 poses, hit and retry passed")

sector=3
reset()
p.x=247
local ant={x=229,y=180,hp=4,face=-1}
local far={x=204,y=180,hp=4,face=1}
local ally={x=230,y=180,hp=4,flying=true,face=-1}
enemies={ant,far,ally}
assert(blastAmount(ant,229,180)==15 and blastAmount(ant,229,152)==15)
assert(blastAmount(ant,204,180)==0 and blastAmount(ant,219,180)==9)
hostileShots={{x=221,y=160,dx=1,dy=0,age=0,rocket=1}}
stepHostileShots()
assert(#hostileShots==0 and ant.hp<4 and far.hp<4 and ally.hp==4 and p.hp==100)
table.remove(nodes,1)
rocketImpact({x=229,y=160})
assert(p.hp==97 and #enemies==2 and ally.hp==4)
reset()
p.x=247
enemies={}
hostileShots={{x=234,y=160,dx=1,dy=0,age=0,rocket=1}}
stepHostileShots()
assert(p.hp==100 and #hostileShots==0)
print("Rocket blast falloff, ant interception, flyer immunity and cover passed")
end)()
;(function()
    sector,weapon=2,3
    reset()
    enemies={}
    keys={}
    crank=nil
    swap()
    assert(weapon==1)
    pd.gameWillPause()
    p.x=supplyX
    pd.update()
    pd.update()
    assert(p.taken[4] and p.grenades==10 and weapon==4)
    pd.gameWillPause()
    assert(weapon==4)
    p.x=170
    keys={a=true,r=true}
    pd.update()
    assert(#p.rounds==1 and p.grenades==9 and p.cool==12)
    local first=p.rounds[1]
    assert(first.dx==14 and first.dy==0)
    swap()
    assert(weapon==1 and p.cool==12)
    keys={}
    for i=1,4 do pd.update() end
    assert(first.age==5 and first.dy>0)
    for i=1,50 do pd.update() end
    assert(#p.rounds==0 and p.hp==100)
    weapon=4
    keys={a=true,u=true}
    pd.update()
    assert(p.rounds[1].dy<0 and p.rounds[1].y<p.y-19)
    for i=1,12 do pd.update() end
    assert(p.grenades==7 and p.cool==12)
    keys={}
    for i=1,40 do pd.update() end
    for i=1,8 do assert(seen.grenades[i],"grenade frame "..i) end
    p.grenades=1
    keys={a=true}
    pd.update()
    assert(weapon==1 and p.grenades==0 and #p.rounds==1)
    swap() swap() swap()
    assert(weapon==1)
    reset()
    assert(not p.taken[4] and #p.rounds==0)
    print("Grenade pack, spin frames, momentum, cooldown, swapping and empty fallback passed")

    enemies={{x=145,y=180,hp=4,face=-1},{x=165,y=180,hp=4,face=-1},
        {x=205,y=180,hp=4,face=-1}}
    weapon,p.grenades=4,2
    keys={a=true}
    update()
    assert(#p.rounds==1)
    keys={}
    update()
    assert(#p.rounds==0 and #enemies==2 and enemies[1].hp<4 and enemies[2].hp==4 and p.hp==100)
    sector=3
    reset()
    weapon,p.grenades=4,1
    p.x=nodes[1]-9
    enemies={{x=nodes[1]+14,y=180,hp=4,face=-1}}
    keys={a=true}
    update()
    assert(#p.rounds==0 and enemies[1].hp==4 and p.hp==100 and #nodes==3)
    sector=2
    reset()
    weapon,p.grenades=4,1
    enemies={{x=p.x+5,y=p.y,hp=4,face=-1}}
    update()
    assert(#enemies==0 and #p.rounds==0 and p.hp==100)
    print("Grenade direct hit, blast falloff, shooter exclusion and gate cover passed")
end)()
;(function()
    sector,weapon=2,3
    reset()
    enemies={}
    keys={}
    crank=nil
    p.x=730
    pd.update()
    pd.update()
    assert(p.missiles==2 and p.grenades==0 and weapon==5)
    p.x=1270
    pd.update()
    pd.update()
    assert(p.firebombs==1 and weapon==6)
    pd.gameWillPause()
    for id=5,6 do
        weapon=id
        for angle=0,345,15 do crank=angle pd.update() end
    end
    for i=49,96 do assert(seen.guns[i],"missing launcher pose "..i) end
    crank=nil
    reset()
    assert(weapon==2 and p.firebombs==0 and p.missiles==0)
    print("Relay Hall supply limits, skipped slots, both launcher tables and retry passed")

    local target={x=230,y=150,hp=4,face=-1,flying=true}
    enemies={target,{x=150,y=180,hp=4,sleeping=true}}
    assert(missileTarget(130,160)==target)
    target.x=p.x+160
    assert(not missileTarget(130,160))
    target.x=230
    local round={x=130,y=160,angle=270,speed=5,target=target}
    steerMissile(round)
    assert(round.angle==293 and round.speed==7)
    target.hp=0
    for i=1,6 do steerMissile(round) end
    assert(not round.target and round.angle==293 and round.speed==15)
    enemies={}
    for i=0,31 do
        local m={kind="missiles",angle=i*360/32,x=170,y=145,age=0,speed=5}
        p.rounds={m}
        pd.update()
        assert(m.frame==i+1 and seen.missiles[i+1])
    end
    reset()
    target={x=205,y=135,hp=4,face=-1,flying=true,wait=100}
    enemies={target}
    weapon,p.missiles=5,2
    keys={a=true}
    pd.update()
    assert(p.missiles==1 and p.cool==12 and p.rounds[1].target==target and p.rounds[1].dy<0)
    keys={}
    for i=1,30 do pd.update() end
    assert(#p.rounds==0 and #enemies==0 and p.hp==100)
    print("Missile acquisition, turn limit, target loss, speed, 32 frames and impact passed")
    for _,rocket in ipairs({false,true}) do
        reset()
        enemies={}
        p.missiles=1
        p.ax,p.ay=1,0
        launchRound(weapons[5],127,160,0,0)
        local m=p.rounds[1]
        assert(m.hp==4)
        m.speed=15
        stepRounds()
        assert(m.lastX==127 and m.x==134.5)
        enemies={{x=146,y=180,hp=4,face=-1}}
        hostileShots={{x=137,y=160,dx=-1,dy=0,age=0,rocket=rocket}}
        stepHostileShots()
        assert(#hostileShots==0 and #p.rounds==0 and m.hp<=0 and #enemies==0 and p.hp==100 and p.immune==(rocket and 32 or 0))
    end
    reset()
    enemies={}
    p.ax,p.ay=1,0
    p.missiles=1
    launchRound(weapons[5],127,160,0,0)
    local m=p.rounds[1]
    hostileShots={{x=130,y=167,dx=-1,dy=0,age=0}}
    stepHostileShots()
    assert(#hostileShots==1 and m.hp==4)
    rocketImpact({x=147,y=140})
    assert(#p.rounds==1 and m.hp==1)
    rocketImpact({x=147,y=140})
    assert(#p.rounds==0)
    sector=3
    reset()
    enemies={}
    p.x=210
    p.ax,p.ay=1,0
    p.missiles=1
    launchRound(weapons[5],232,160,0,0)
    rocketImpact({x=242,y=140})
    assert(#p.rounds==1 and p.rounds[1].hp==4)
    sector=2
    print("Missile interception, blast, near miss, partial damage and gate cover passed")

    reset()
    enemies={}
    weapon,p.firebombs=6,1
    keys={a=true}
    pd.update()
    assert(p.firebombs==0 and weapon==1 and #p.rounds==1)
    keys={}
    for i=1,38 do pd.update() end
    assert(#p.rounds==0) -- grounded trail loses speed and stops
    reset()
    enemies={}
    weapon,p.firebombs=6,1
    p.x,p.y=140,120
    p.ax,p.ay=1,0
    launchRound(weapons[6],158,100,0,0)
    local fire=p.rounds[1]
    for i=1,5 do stepRounds() end
    assert(fire.dy>0 and fire.y>100 and fire.dx==10)
    for i=1,34 do
        if fire.grounded then break end
        stepRounds()
    end
    assert(fire.grounded and fire.y>=179 and fire.y<180)
    local landed=fire.x
    for i=1,14 do stepRounds() end
    assert(#p.rounds==0 and fire.x>landed and fire.x<480 and fire.dx==0)
    -- Check the hard lifetime separately from drag and lateral impacts.
    local late={kind="firebombs",age=38,gravity=0,x=180,y=120,dx=-10,dy=0}
    p.rounds={late}
    stepRounds()
    assert(#p.rounds==1 and late.x==170)
    stepRounds()
    assert(#p.rounds==0 and late.x==160)
    local vertical={kind="firebombs",age=0,gravity=0,x=180,y=120,dx=0,dy=-10}
    p.rounds={vertical}
    for i=1,6 do stepRounds() end
    assert(#p.rounds==1)
    stepRounds()
    assert(#p.rounds==0)
    print("Firebomb gravity, landing, slowdown, vertical cutoff and lifetime passed")
    reset()
    enemies={{x=150,y=180,hp=4,face=-1},{x=230,y=180,hp=4,face=-1},{x=340,y=180,hp=4,face=-1}}
    p.ax,p.ay=1,0
    weapon,p.firebombs=6,1
    launchRound(weapons[6],127,160,0,0)
    for i=1,13 do stepRounds() end
    assert(#enemies==1 and enemies[1].x==340 and p.hp==100)
    for id=5,6 do
        sector=3
        reset()
        p.x=nodes[1]-25
        enemies={{x=nodes[1]+14,y=180,hp=4,face=-1}}
        assert(not missileTarget(p.x+17,160))
        weapon=id
        p[weapons[id].ammo]=1
        keys={a=true}
        pd.update()
        keys={}
        for i=1,5 do pd.update() end
        assert(weapon==1 and #p.rounds==0 and #nodes==3 and enemies[1].hp==4 and p.hp==100)
    end
    print("Firebomb duration, multi-target trail, owner protection and both barrier checks passed")
end)()
;(function()
    sector=2
    startSector()
    enemies={}
    p.x=1270
    keys={a=true}
    for i=1,15 do pd.update() end
    assert(weapon==6 and p.firebombs==1 and #p.rounds==0)
    keys={}
    pd.update()
    keys={a=true}
    pd.update()
    assert(weapon==1 and p.firebombs==0)
    giveAmmo(6,1)
    assert(weapon==1)
    giveAmmo(4,1)
    giveAmmo(5,1)
    assert(weapon==5)
    launchRound(weapons[5],127,160,0,0)
    assert(weapon==4)
    launchRound(weapons[4],127,160,0,0)
    assert(weapon==1 and p.firebombs==1)
    giveAmmo(4,1000)
    assert(weapon==1 and p.grenades==999)
    weapon=6
    unlock(3,inventory())
    assert(not saveFailed and unlocked==24)
    sector=3
    startSector()
    p.firebombs=0
    startSector()
    assert(weapon==6 and p.firebombs==1 and p.owned.missiles and #p.rounds==0)
    local old=saved
    saved={version=1,unlocked=24,loadouts={s3=inventory(),s4=inventory()}}
    saved.loadouts.s3.firebombs=0
    local n,entries=loadProgress()
    assert(n==24 and not entries.s3 and entries.s4.weapon==6)
    saved={version=1,unlocked=24}
    n,entries=loadProgress()
    assert(n==24 and not next(entries))
    saved=old
    print("Held fire, refills, inventory checkpoints, malformed and legacy saves passed")
    sector=24
    startSector()
    local blast={x=260,y=150}
    boss.open=false
    explosiveDamage(blast,60,40)
    assert(boss.hp==60)
    boss.open=true
    for i=1,3 do explosiveDamage(blast,60,40) end
    assert(boss.hp==52)
    boss.hp=10
    explosiveDamage({x=263,y=150},40,50)
    assert(state=="MISSION CLEAR" and boss.hp==0)
    print("Warden shield, single firebomb hit and explosive finish passed")
    sector=2
    reset()
    enemies={}
    p.x=170
    rocketImpact({x=175,y=165})
    assert(p.hp==93 and p.push==-4 and p.vy==-4 and not p.ground)
    rocketImpact({x=155,y=145})
    assert(p.push==-4 and p.vy==-4)
    recoil()
    vertical(p)
    assert(p.x==166 and p.y==177)
    p.immune=0
    rocketImpact({x=151,y=147})
    assert(p.push==2 and p.vy==0)
    reset()
    enemies={}
    rocketImpact({x=p.x-24,y=p.y-20})
    assert(p.hp==100 and p.push==nil)
    sector=1
    reset()
    station.dest=375
    rocketImpact({x=p.x+5,y=p.y-15})
    assert(p.hp==93 and p.vy==0 and not p.push)
    reset()
    enemies={}
    p.x=gate-8
    rocketImpact({x=gate+4,y=p.y-15})
    assert(p.hp==100 and p.vy==0 and not p.push)
    rocketImpact({x=p.x-1,y=p.y-15})
    for i=1,5 do recoil() vertical(p) end
    assert(p.hp==92 and p.x==gate-7 and not blocked(p.x,p.y))
    print("Rocket impulse, recovery, edge falloff, gate collision and lift stability passed")
    sector=2
    reset()
    enemies={}
    hostileShots={{x=p.x-3,y=p.y-16,dx=0.6,dy=0.8,age=0}}
    stepHostileShots()
    assert(p.hp==97 and p.push==3 and p.vy==-4)
    reset()
    enemies={}
    rocketImpact({x=p.x,y=p.y-20})
    assert(p.hp==89)
    p.hp,p.immune=2,0
    damage(1,nil,nil,5)
    assert(p.hp==0 and state=="SIGNAL LOST")
    print("Medium damage, angled shot impulse, central blast and lethal clamp passed")
end)()
""")

# At the farthest camera position each layer must still fill the viewport.
layers = list(lua.globals().layers.items())
assert len(layers) == 9
for key, rate in layers:
    with Image.open(source / (key + '.png')) as front, Image.open(source / ('back-' + key + '.png')) as back:
        assert front.getchannel('A').getextrema() == (0, 255)
        for size, extent, viewport, axis in zip(front.size, back.size, (400, 240), 'xy'):
            mul, div, phase = (rate[axis + suffix] for suffix in 'mdp')
            assert 0 <= phase < div
            assert extent == min(size, viewport) + (max(0, size-viewport)*mul + phase)//div
print('Nine background layers cover the camera range')

# Replay the entire route with the same aiming targets and a mirrored grip.
lua.execute("""
saved=nil
controls={frontRight=true}
quietMode=false
keys={}
crank=nil
playdate.getCrankPosition=function() return (-(crank or 0))%360 end
""")
lua.execute((source/'main.lua').read_text().replace('import "map"','').replace('import "melee"','').replace('import "traps"','').replace('import "effects"','').replace('import "score"','')+"""
assert(frontRight and unlocked==1)
local advance=playdate.update
"""+(source.parent/"tests/route.lua").read_text())

# Check the source assets consumed directly by the Playdate launcher.
launcher = source / 'launcher'
assert 'imagePath=launcher' in (source / 'pdxinfo').read_text().splitlines()

def launcher_frame(name, size):
    with Image.open(launcher / (name + '.png')) as frame:
        assert frame.size == size and frame.mode == '1', name
        assert 'transparency' not in frame.info and frame.getextrema() == (0, 255), name
        return frame.tobytes()

for item, dimensions in [('card', (350, 155)), ('icon', (32, 32))]:
    normal = launcher_frame(item, dimensions)
    assert normal != launcher_frame(item+'-pressed', dimensions)
    folder = item+'-highlighted'
    frames = [launcher_frame(f'{folder}/{i}', dimensions) for i in range(1, 11)]
    assert frames[0] == normal and len(set(frames)) == 10
    sequence = (launcher / folder / 'animation.txt').read_text().split('=')[1]
    assert [int(token.split('x')[0]) for token in sequence.split(',')] == list(range(1, 11))

for item in ('launchImage', 'launchImage-list', 'wrapping-pattern'):
    launcher_frame(item, (400, 240))
assert len({launcher_frame(f'launchImages/{i}', (400, 240)) for i in range(1, 10)}) == 9
print("Launcher artwork, animation sequences and wrapping paper passed")

with Image.open(source/'studio.png') as logo, Image.open(launcher/'launchImage.png') as launch:
    assert logo.size == (320, 82)
    assert launch.crop((40,79,360,161)).getbbox()
    assert launch.tobytes() == launcher_frame('launchImage-list', (400, 240))
with Image.open(source/'title.png') as title:
    assert title.size == (400, 200)
with Image.open(source/'smoke-table-24-126.png') as smoke:
    assert smoke.size == (120, 126)
    assert len({smoke.crop((x, 0, x+24, 126)).tobytes() for x in range(0,120,24)}) == 5

# Only simulated files are used here. Real WAVs remain optional and untracked.
lua.execute("""
audioAssets={["music/intro.pda"]=true,["music/abuse01.pda"]=true,
    ["music/abuse04.pda"]=true,["music/victory.pda"]=true,["sfx/ambcave1.pda"]=true,["sfx/logo09.pda"]=true,["sfx/zap2.pda"]=true,["sfx/pldeth02.pda"]=true,["sfx/ammo01.pda"]=true}
audioLog={}
keys={}
""")
lua.execute((source/'main.lua').read_text().replace('import "map"','').replace('import "melee"','').replace('import "traps"','').replace('import "effects"','').replace('import "score"','')+"""
pd.update()
assert(audioLog["sfx/logo09"]==1)
for i=1,60 do pd.update() end
assert(not audioLog["sfx/logo09"] and audioLog["sfx/ambcave1"]==0)
keys={b=true}
pd.update()
assert(not audioLog["sfx/ambcave1"])
sector=1
reset()
keys={a=true}
update()
assert(not audioLog["sfx/zap2"] and audioLog["weapons/auto"]==1)
keys={d=true} titleFrame()
assert(soundOptions)
keys={r=true} titleFrame()
assert(loadControls().originalShots and loadControls().frontRight==frontRight)
keys={a=true} titleFrame()
assert(audioLog["sfx/zap2"]==1)
audioLog["sfx/zap2"]=nil
fireSound("hostile")
assert(audioLog["sfx/zap2"]==1)
keys={b=true} titleFrame()
assert(not soundOptions)
toggleGrip()
assert(loadControls().originalShots)
samples.zap2=false
audioLog["sfx/zap2"]=nil
fireSound("hostile")
assert(audioLog["weapons/hostile"])
print("Weapon defaults, original preview, grip persistence and fallback passed")
damage()
assert(audioLog[52]==playerVoice)
p.x,p.y=ammoTrigger.sx,lower
for i=1,18 do stationUpdate() end
assert(audioLog["sfx/ammo01"]==1)
p.hp,p.immune=1,0
damage(-1)
assert(audioLog["sfx/pldeth02"]==1)
print("Optional sample playback, intro stop and missing-file fallback passed")
assert(currentTrack=="abuse01" and audioLog["music/abuse01"]==0 and not audioLog["music/intro"])
sector=2 reset()
assert(not currentTrack and not audioLog["music/abuse01"])
sector=3 reset()
assert(currentTrack=="abuse04")
sector=4 reset()
assert(not currentTrack) -- level00 has no earlier track
sector=5 reset()
assert(room.art=="room02" and currentTrack=="abuse01")
sector=23 reset()
assert(currentTrack=="abuse04")
sector=24 reset()
assert(not currentTrack)
playMusic("victory",true)
assert(audioLog["music/victory"]==1)
showTitle()
assert(audioLog["music/intro"]==0 and not audioLog["music/victory"])
print("Music map lookup, fallback, custom rooms and title transitions passed")
""")


lua.execute("""
for _,key in ipairs({"intro",1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,"victory"}) do
    Score.select(nil)
    Score.select(key)
    audioLog={}
    for frame=1,1600 do Score.update() end
    assert(next(audioLog))
    if key=="victory" then
        audioLog={}
        for frame=1,300 do Score.update() end
        assert(not next(audioLog))
    else
        audioLog={}
        for frame=1,300 do Score.update() end
        assert(next(audioLog))
    end
end
print("All synth cues, loops and victory ending passed")
""")


# Each one-shot ends before its next allowed trigger at 30 fps.
import wave
import struct
for name, limit in [('auto',6),('rail',15),('scatter',18),('hostile',60),('swap',6)]:
    with wave.open(str(source/'weapons'/(name+'.wav'))) as wav:
        assert (wav.getframerate(),wav.getnchannels(),wav.getsampwidth())==(22050,1,2)
        n=wav.getnframes()
        assert 0<n<=limit*735
        values=struct.unpack(f'<{n}h',wav.readframes(n))
        assert values[0]==values[-1]==0 and 8000<max(map(abs,values))<30000
print("Weapon sample format, timing and peak levels passed")

# Compare the generated circuit with the source links and typed Lisp values.
import sys
sys.path.insert(0, str(source.parent/'tools'))
from campaign import service_crop, spe
from contact import contact_data
assert (source/'map.lua').read_text().endswith(contact_data())
print("Attack frame and player boundaries match original figures")
from level_objects import field_circuit, local_values, trap_circuit

entries = {name:data for name,_,data in spe('levels/level01')}
left,top,width,height = service_crop
circuit = field_circuit(entries, left*30, top*15, width*30, height*15)
doors = trap_circuit(entries,left*30,top*15,True)
assert len(doors)==len(lua.globals().doorCircuit)==14
for i,(index,values) in enumerate(doors,1):
    assert dict(lua.globals().doorCircuit[i].items())==dict(id=index,**values)
traps = trap_circuit(entries,left*30,top*15)
assert len(traps)==len(lua.globals().trapCircuit)==7
for i,(index,values) in enumerate(traps,1):
    assert dict(lua.globals().trapCircuit[i].items())==dict(id=index,**values)
generated = lua.globals().serviceCircuit
assert len(circuit) == len(generated)
for i,(index,values) in enumerate(circuit,1):
    assert dict(generated[i].items()) == dict(id=index, **values)
for invalid in (b'', bytes([1,0,2]), bytes([1,0,1,0,0,0,0]), bytes([0,0,1])):
    try:
        local_values(invalid, 1)
    except ValueError:
        continue
    raise AssertionError("Accepted a malformed local variable record")
print("Original force field links, delay data and malformed records passed")

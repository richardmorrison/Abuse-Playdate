"""Run the lab logic and render calls with actual Level 01 data and SDK stubs."""
from pathlib import Path
from tempfile import TemporaryDirectory
import json
import sys
from lupa import LuaRuntime
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from level01 import build

lua=LuaRuntime()
with TemporaryDirectory() as folder:
    path=Path(folder)
    build(path)
    info=(path/'pdxinfo').read_text().splitlines()
    assert {'name=Abuse','bundleID=local.abuse.sector01','imagePath=launcher'} <= set(info)
    for name in ('card.png','icon.png','wrapping-pattern.png','launchImage.png',
                 'card-highlighted/animation.txt','icon-highlighted/animation.txt','launchImages/1.png'):
        assert (path/'launcher'/name).is_file(),name
    with Image.open(path/'backdrop.png') as back:
        assert back.size==(725,435) and back.getbbox()
    with Image.open(path/'overview.png') as overview:
        assert overview.size==(180,120)
    assert any(Image.open(tile).getchannel('A').getextrema()==(0,255)
               for tile in path.glob('room*.png'))
    assert len(list(path.glob('room*.png')))==20
    for sheet in path.glob('*-table-*.png'):
        w,h=map(int,sheet.stem.split('-')[-2:])
        with Image.open(sheet) as im:
            assert im.width%w==0 and im.height%h==0
    modules=[]
    for module in ('level','melee','traps','hazards'):
        modules.append((path/(module+'.lua')).read_text())
        lua.execute(modules[-1])
    preview=(path/'preview.lua').read_text()
    packaged_score=(path/'score.lua').read_text()
    app=(path/'main.lua').read_text()
    assert 'import "score"' in app

lua.execute("""
assert(#actors==21 and #inputs==8 and #terrain==120 and #terrain[1]==100)
assert(#restarts==3 and restarts[1].x==81 and restarts[2].x==841 and restarts[3].x==1413)
assert(START.x==167 and START.y==43 and NEXT_LEVEL.x==2715 and NEXT_LEVEL.y==306)
local s=Hazards.new()
local function advance(x,y,b) Hazards.step(s,x,y,b) end
advance(1365,888,false)
assert(not s.controls[115].active)
for i=1,8 do advance(1465,888,false) end
assert(#s.shots==0 and s.objects[107].frame==14)
advance(1465,888,false)
assert(s.objects[107].phase==4 and s.objects[107].angle==150)
assert(#s.shots>0 and s.shots[1].speed==7 and s.shots[1].life==39)
for i=1,6 do advance(1465,888,false) end
assert(s.objects[107].angle==160)
for i=1,5 do advance(1465,888,false) end
assert(s.objects[107].angle==170 and s.objects[107].phase==0)
for id=107,116 do
    if id~=115 then assert(s.objects[id].hp==(id<110 and 10 or 20)) end
end
s=Hazards.new()
for i=1,6 do advance(1025,1100,false) end
assert(s.objects[178].phase==4 and s.objects[179].phase==4)
assert(#s.shots==2 and s.shots[1].speed==18 and s.shots[1].life==5)
for i=1,12 do advance(736,1094,true) end
for _,id in ipairs({181,182,183,184,186}) do assert(s.objects[id].frame>=4) end
advance(736,1094,false)
advance(736,1094,true)
advance(736,1094,false)
for i=1,30 do advance(736,1094,false) end
assert(s.objects[181].frame==1)
print("All 16 spray guns, both bullet profiles, sweep and toggle passed")
for _,n in ipairs(actors) do
    if n.vx then
        s=Hazards.new()
        local a=s.objects[n.id]
        advance(a.x,234,false)
        assert(a.y==209 and a.vx==0 and not s.controls[n.source].active)
        advance(a.x,284,false)
        assert(a.y==210 and a.vy==1)
        local bounced=false
        for i=1,40 do
            advance(a.x,284,false)
            assert(not Hazards.solid(a.x,a.y) and a.x==n.x)
            if a.vy<0 then bounced=true end
        end
        assert(bounced)
    end
end
print("Five boulder sensors, saved velocities and terrain bounces passed")
""")
runtime_source="""
local function noop() end
keys={}
local sizes={ant=5,grenades=8,platform=2,misc=5,guns=96,missiles=32,actors=87,sect=24,door=5,teleport=21,effects=23,bold=5,gun2=27,switches=4,doors=6,trapdoors=14}
local fades=0
local img={getSize=function() return 400,240 end,draw=noop,drawFaded=function(self,x,y,alpha) assert(alpha>0 and alpha<1) fades=fades+1 end}
local function atlas(name)
 name=name:gsub("^preview/","")
 return {getImage=function(self,id) assert(id>=1 and id<=(sizes[name] or 100)) return img end}
end
local actions={}
local function register(self,label,values,default,fn)
    actions[label]=fn or values
    return {setValue=noop}
end
local crank,controls,menuImage,campaignControls
playdate={setMenuImage=function(image) menuImage=image end,
 sound={synth={new=function() return {setVolume=noop,setAttack=noop,setRelease=noop,stop=noop,playNote=noop} end},sampleplayer={new=function() return {play=noop,setVolume=noop} end}},
 datastore={write=function(data,key) if key=="labControls" then controls=data else saved=data end end,
 read=function(key) if key=="labControls" then return controls elseif key=="controls" then return campaignControls end return saved end},
 getCrankPosition=function() return crank end,isCrankDocked=function() return crank==nil end,getReduceFlashing=function() return false end,display={setRefreshRate=noop},file={exists=function() return false end},getSystemMenu=function() return {removeAllMenuItems=noop,addMenuItem=register,addOptionsMenuItem=register} end,
 kButtonA='a',kButtonB='b',kButtonUp='u',kButtonDown='d',kButtonLeft='l',kButtonRight='r',
 buttonIsPressed=function(k) return keys[k] end,buttonJustPressed=function(k) return keys[k] end,
 graphics=setmetatable({image={new=function(name) assert((type(name)=="string" and name:match("^preview/")) or name==400 or name=="overview" or name=="backdrop" or name=="rocket-pack" or name=="firebomb-pack" or name=="grenade-pack" or name=="ammo" or name=="heart" or name:match("^room[0-4]_[0-3]$")) return img end},
 imagetable={new=atlas}},{__index=function() return noop end})}
"""+preview+packaged_score+"""
local selectedMusic
local selectCue=Score.select
Score.select=function(key) selectedMusic=key selectCue(key) end
"""+(Path(__file__).parent/"encounters.lua").read_text()+(Path(__file__).parent/"runner.lua").read_text()+'\n'.join(line for line in app.splitlines() if not line.startswith('import '))

checkpoints={}
lua.globals().record_checkpoint=lambda data: checkpoints.update({data.id:json.dumps(dict(data.items()))})
lua.execute(runtime_source+"""
local function test_demo()
assert(atTitle and selectedMusic=="intro")
keys={b=true} pd.update() keys={}
local titleUpdate=pd.update
local previousSave=saved
keys={r=true} pd.update()
assert(pd.update~=titleUpdate and selectedMusic==2)
keys={} pd.update()
local previewLabels={}
g.drawText=function(text) previewLabels[text]=true end
pd.gameWillPause()
assert(previewLabels["Lockdown"] and previewLabels["Gates left  1"])
actions["Level 01 checkpoint"]()
assert(pd.update==titleUpdate and saved==previousSave)
showStart()
g.drawText=nil
keys={d=true} pd.update()
assert(pd.update~=titleUpdate)
local function bayFrames(n,k)
    keys=k
    for i=1,n do pd.update() end
end
local function upvalue(fn,key)
    for i=1,250 do
        local name,value=debug.getupvalue(fn,i)
        if not name then break end
        if name==key then return value end
    end
    error(key)
end
local runner=upvalue(pd.update,"p")
local bayLabels={}
g.drawText=function(text) bayLabels[text]=true end
pd.gameWillPause()
assert(bayLabels["Movement test"] and bayLabels["^ Spring    > Belt"] and bayLabels["Stripes   Damage"])
g.drawText=nil
bayFrames(7,{r=true})
bayFrames(23,{u=true})
assert(runner.ladder and runner.y==134)
bayFrames(5,{r=true})
assert(not runner.ladder and runner.y==134 and runner.ground)
local bounced,pushed=false,false
for i=1,150 do
    local x=runner.x
    bayFrames(1,{r=true})
    bounced=bounced or runner.vy==-12
    pushed=pushed or runner.x-x==6
    if runner.x>=465 then break end
end
assert(bounced and pushed and runner.hp==91 and runner.x>=465)
local firstDeck,secondDeck=false,false
for i=1,160 do
    local jump=runner.ground and runner.y==148 and runner.x>=578 and runner.x<610
    bayFrames(1,{r=true,b=jump})
    if runner.ground and runner.y==148 then
        if runner.x<610 then firstDeck=true else secondDeck=true end
    end
    if runner.x>=711 then break end
end
assert(firstDeck and secondDeck and runner.y==148)
bayFrames(1,{d=true})
assert(runner.ladder and runner.x==718 and runner.y==150)
bayFrames(4,{})
assert(runner.ladder and runner.y==150)
bayFrames(15,{d=true})
assert(not runner.ladder and runner.ground and runner.y==180)
bayFrames(14,{r=true})
assert(runner.x>=765)
bayFrames(62,{})
assert(pd.update==titleUpdate and atTitle and selectedMusic=="intro")
-- Repeat via the lower passage. Walk off the first deck, release Right
-- over the gap, then walk under the second deck to the shared exit.
bayFrames(1,{d=true})
runner=upvalue(pd.update,"p")
-- Linger on the actual striped floor, retry, then clear it with one jump.
for frame=1,160 do
    bayFrames(1,{r=true})
    if runner.x>=372 then break end
end
assert(runner.hp==91)
bayFrames(380,{})
assert(runner.hp==0 and upvalue(pd.update,"state")=="SIGNAL LOST")
bayFrames(1,{b=true})
runner=upvalue(pd.update,"p")
assert(runner.hp==100 and runner.x==36 and selectedMusic==2)
local reachedDeck,jumped=false,false
for frame=1,220 do
    local jump=not jumped and runner.ground and runner.x>=338
    jumped=jumped or jump
    bayFrames(1,{r=true,b=jump})
    if runner.x>=534 and runner.ground and runner.y==148 then reachedDeck=true end
    if runner.x>=616 then break end
end
assert(jumped and runner.hp==100 and reachedDeck and runner.x<627)
print("Striped floor defeat, B retry and damage-free jump passed")
bayFrames(18,{})
assert(runner.ground and runner.y==180)
local underDeck=false
for frame=1,60 do
    bayFrames(1,{r=true})
    if runner.x>=650 and runner.x<=690 and runner.y==180 then underDeck=true end
    if runner.x>=765 then break end
end
assert(underDeck and runner.x>=765)
bayFrames(62,{})
assert(pd.update==titleUpdate and atTitle)
print("Missed walkway jump, lower passage and shared exit passed")
print("Shipped test bay: title entry, ladder landing, spring, pusher, hazard and exit passed")
keys={a=true} pd.update() keys={}
assert(player.x==167 and player.y==43 and selectedMusic==1)
for _,dir in ipairs({-1,1}) do
    for _,height in ipairs({15,30,45}) do
        local a={x=0,y=100,vy=0,ground=true,wait=200,face=dir,hp=15}
        local target={x=60*dir,y=100-height,tick=1,ants={a},immune=32}
        for frame=1,38 do
            Encounter.step(target,function(_,xx,yy)
                return yy>=100 or xx*dir>=20 and yy>=100-height
            end)
        end
        if height<=30 then assert(a.y==100-height and a.x*dir>=40)
        else assert(a.y==100 and a.x*dir<20) end
    end
end
print("Lab ant pursuit over 15 and 30 pixel ledges and tall wall protection passed")
-- Both motions can display frame 56. Only a dive may deal melee damage.
local intersects=Melee.intersects
Melee.intersects=function() return true end
for _,dive in ipairs({false,true}) do
    local a={x=0,y=90,vy=0,ground=false,wait=200,face=1,hp=15,climbing=not dive,dive=dive and 1 or nil}
    local target={x=18,y=91,tick=1,ants={a},immune=0,hp=100}
    Encounter.step(target,function() return false end)
    assert(a.frame==56 and (target.hp<100)==dive)
end
Melee.intersects=intersects
local isBlocked=blocked
blocked=function(_,x) return x>=13 end
local target={x=10,y=100,hp=100,immune=0}
Runner.damage(target,20,5)
assert(target.x==12 and target.hp==85)
Runner.damage(target,20,20)
assert(target.x==12 and target.hp==85)
target.immune=0
Runner.damage(target,20,20)
assert(target.x==6)
blocked=isBlocked
print("Climb and dive contact, knockback direction, cover and immunity passed")
-- Use the live collision query with an actual lift between the rock and player.
local lift=player.lifts[1]
local startX,startY=lift.x,lift.y
local openY
for y=40,1760 do
    local clear=true
    for row=y-28,y+1 do
        if solid(player,player.x,row) then clear=false break end
    end
    if clear then openY=y break end
end
assert(openY)
lift.x,lift.y=player.x-10,openY
local rock={x=lift.x+10,y=lift.y+1}
local target={x=rock.x,y=lift.y-14}
assert(radialDamage(player,rock,target,19,30)==0)
lift.y=lift.y+60
assert(radialDamage(player,rock,target,19,30)>0)
lift.x,lift.y=startX,startY
print("Raised platform shields against boulder damage until it moves away")
local function frames(n,k)
    keys=k
    for i=1,n do pd.update() end
end
for _,id in ipairs({104,105}) do
    local n=portals[id]
    local dest=portals[n.dest]
    player.x,player.y=n.x,n.y-16
    fades=0
    frames(30,{d=true})
    assert(player.travel==n and player.time==1 and fades==56)
    frames(1,{})
    assert(not player.travel and player.x==dest.x and player.y==dest.y-16)
end
print("Both pad directions, repeated presses and fifteen animation frames passed")
play(false)
local rock=player.state.objects[295]
rock.y,rock.vy,rock.spin=218,4,8
local snapshot={}
machinery(player,snapshot,false)
play(false)
machinery(player,snapshot,true)
rock=player.state.objects[295]
assert(rock.y==218 and rock.vy==4 and rock.spin==8 and rock.frame==3)
print("Moving boulder height, speed and rotation restored")
play(false)
player.x,player.y=159,84
local testRock={hp=40,x=167,y=40}
damageActor(player,{},testRock,40)
damageActor(player,{},testRock,40)
assert(#player.fragments==5 and player.fragments[2].vy==-9)
for i=1,40 do stepFragments(player) end
assert(#player.fragments==0 and #player.bursts==6 and player.hp<100)
print("Boulder breakup, fragment landings and splash damage passed")
play(false)
frames(12,{})
assert(x==167 and y==79 and player.ground)
frames(1,{b=true})
assert(y<79)
frames(25,{})
frames(130,{a=true})
frames(32,{})
for _,w in ipairs(panelsData) do if w.y<100 then assert(player.life[w.id]==0) end end
frames(118,{r=true})
frames(10,{})
assert(player.grenades==20 and #player.ants==2 and player.equipped)
frames(1,{a=true})
assert(player.grenades==19 and #player.rounds==1)
frames(32,{})
assert(#player.rounds==0)
frames(1,{u=true})
assert(not player.equipped)
frames(139,{l=true})
frames(10,{})
assert(player.near==1 and player.grenades==19)
print("Spawn slope, jump, opening chain reaction, grenade cache and ant ambush passed")
assert(#encounters==42 and #panelsData>90 and #supplies==52)
for _,kind in ipairs({"missiles","firebombs"}) do
    play(false)
    local n
    for _,slot in ipairs(supplies) do if slot[kind] then n=slot break end end
    player.x,player.y=n.x,n.y
    frames(1,{a=true})
    assert(player.equipped==kind and player[kind]>0 and #player.rounds==0)
    frames(1,{})
    local before=player[kind]
    frames(1,{a=true})
    assert(player[kind]==before-1)
    frames(125,{})
    assert(#player.rounds==0)
end
print("Rocket and firebomb pickups, held trigger and expiration passed")
for _,reload in ipairs({false,true}) do
play(false)
frames(12,{})
frames(22,{l=true})
frames(10,{})
assert(player.near==1 and x==79 and y==122)
local drop
for _,n in ipairs(supplies) do if n.linked then drop=n break end end
assert(drop)
local item=player.items[drop.id]
item.active,item.y=true,drop.y+3
frames(1,{d=true})
assert(saved.id==1 and player.notice=="Station 1 secured")
frames(7,{})
assert(saved.id==1 and player.notice=="Station 1 secured")
record_checkpoint(saved)
if reload then
    play(true)
    assert(player.items[drop.id].active and player.items[drop.id].y==saved["dropY"..drop.id])
end
assert(x==79 and y==122 and player.ground)
frames(10,{l=true})
frames(50,{})
assert(x==39 and y==377)
frames(118,{r=true})
assert(x==511 and y==377 and doorState[10].phase==0)
frames(1,{d=true})
frames(16,{})
assert(doorState[10].frame==20)
frames(122,{r=true})
frames(15,{})
assert(x==999 and y==428)
frames(164,{l=true})
frames(20,{})
assert(x==343 and y==661)
frames(1,{d=true})
frames(50,{})
assert(x==343 and y==841)
frames(124,{r=true})
frames(10,{})
assert(player.near==2 and x==839 and y==842)
frames(1,{d=true})
frames(7,{})
assert(saved.id==2 and saved.ammo==player.ammo)
record_checkpoint(saved)
local write=pd.datastore.write
pd.datastore.write=function() return false end
frames(1,{d=true})
frames(7,{})
assert(player.notice=="Save failed")
pd.datastore.write=function() end
player.ammo=player.ammo+1
frames(1,{d=true})
frames(7,{})
assert(player.notice=="Save failed")
player.ammo=player.ammo-1
-- A stale optional inventory field can survive a failed replacement even
-- when every field present in the new save matches the old one.
saved.equipped="missiles"
assert(player.equipped==nil)
frames(1,{d=true})
frames(7,{})
assert(player.notice=="Save failed")
pd.datastore.write=write
frames(1,{d=true})
assert(saved.equipped==nil and player.notice=="Station 2 secured")
frames(7,{})
if reload then play(true) end
assert(x==839 and y==842 and doorState[8].active)
local function go(n,k)
    frames(n,k)
    frames(12,{})
    assert(player.hp>0)
end
go(82,{r=true})
go(50,{})
assert(player.life[38]==0 and y>900)
go(167,{l=true})
go(60,{})
go(420,{r=true})
go(35,{})
go(1,{d=true})
go(42,{})
assert(y==721)
go(66,{l=true})
go(1,{d=true})
go(147,{})
assert(hatchState[49].phase==2 and y==1457)
go(52,{l=true})
go(32,{})
go(161,{r=true})
go(1,{d=true})
assert(x==1410 and y==917)
go(15,{r=true})
go(1,{d=true})
go(25,{})
go(23,{r=true})
assert(player.near==3)
go(1,{d=true})
assert(saved.id==3 and saved.hatch6 and saved.hatch49phase==2 and saved.lift37==2)
record_checkpoint(saved)
local ammo,grenades=player.ammo,player.grenades
if reload then play(true) end
assert(player.ammo==ammo and player.grenades==grenades and grenades>0)
assert(hatchState[49].phase==2 and player.lifts[1].at==2)
go(53,{r=true})
go(45,{})
go(360,{r=true})
go(6,{l=true})
go(1,{d=true})
assert(x==1710 and y==167)
go(250,{r=true})
go(1,{d=true})
assert(player.done and player.exit and NEXT_LEVEL.destination==2 and selectedMusic=="victory")
local messages={}
g.drawText=function(text) messages[text]=true end
local exitHP=player.hp
local originalUpdate=pd.update
while clock-player.finishedAt<29 do frames(1,{}) end
assert(messages["Level 01 complete"] and messages["Level 02 preview: Lockdown"])
assert(pd.update==originalUpdate)
frames(1,{})
assert(pd.update~=originalUpdate and selectedMusic==2)
local labels={grenades="GREN",missiles="RKT",firebombs="FIRE"}
local function displayedWeapon()
    messages={}
    frames(1,{})
    for text in pairs(messages) do
        if text:match("^02  /  ") then return text end
    end
end
local carried=player.equipped
local entryLabel="02  /  "..(carried and labels[carried] or "AUTO").." "..(carried and player[carried] or player.ammo)
assert(displayedWeapon()==entryLabel)
local weaponCount=1
for key in pairs(labels) do if player[key]>0 then weaponCount=weaponCount+1 end end
local visited={}
for i=1,weaponCount do
    frames(1,{u=true})
    local label=assert(displayedWeapon())
    assert(not visited[label] and not label:match("RAIL") and not label:match("SCATTER"))
    visited[label]=true
end
assert(displayedWeapon()==entryLabel)
frames(1,{a=true})
actions["Restart sector"]()
assert(displayedWeapon()==entryLabel)
local locatorStrokes=0
g.setLineWidth=function(width) if width==5 then locatorStrokes=locatorStrokes+1 end end
pd.gameWillPause()
g.setLineWidth=nil
assert(locatorStrokes==2 and messages["LEVEL 02 PREVIEW"] and messages["Gates left  1"])
assert(actions["Level 01 checkpoint"])
if reload then
    -- Inspect the preview for aiming decisions. Movement, firing and exit
    -- activation all use the packaged update loop and ordinary inputs.
    local function captured(fn,key)
        for i=1,250 do
            local name,value=debug.getupvalue(fn,i)
            if not name then break end
            if name==key then return value end
        end
        error("Missing preview state "..key)
    end
    local function actor() return captured(pd.update,"p") end
    -- A synthetic ladder in the running preview exercises the input path.
    local testRoom=captured(pd.update,"room")
    local feet=actor().y
    local before=displayedWeapon()
    testRoom.ladders={{x=actor().x,radius=5,top=feet-12,bottom=feet}}
    frames(2,{u=true})
    assert(actor().ladder and actor().y==feet-4 and displayedWeapon()==before)
    frames(6,{u=true})
    assert(actor().y==feet-12)
    frames(2,{d=true})
    assert(actor().y==feet-8)
    frames(1,{b=true})
    assert(not actor().ladder and actor().vy<0)
    testRoom.ladders=nil
    actions["Restart sector"]()
    local jumper=actor()
    testRoom.springs={{left=jumper.x-8,right=jumper.x+8,y=jumper.y,speed=12}}
    local floorY=jumper.y
    frames(1,{})
    assert(jumper.y==floorY and jumper.vy==-12 and not jumper.ground)
    frames(1,{})
    assert(jumper.y==floorY-11 and jumper.vy==-11)
    local bounced=false
    for i=1,50 do
        frames(1,{})
        assert(jumper.y>=118 and jumper.y<=floorY)
        if jumper.y==floorY and jumper.vy==-12 then bounced=true break end
    end
    assert(bounced)
    frames(12,{r=true})
    frames(40,{})
    assert(jumper.ground and jumper.y==floorY and jumper.x>testRoom.springs[1].right)
    testRoom.springs=nil
    actions["Restart sector"]()
    local rider=actor()
    local startX=rider.x
    local zone={left=startX,right=startX+4,top=rider.y-2,bottom=rider.y,speed=3}
    testRoom.pushers={zone}
    frames(3,{})
    assert(rider.x==startX+6)
    zone.left,zone.right,zone.speed=startX-10,startX+10,-3
    frames(1,{})
    assert(rider.x==startX+3)
    local gate=captured(pd.update,"nodes")[1]
    rider.x=gate-10
    zone.left,zone.right,zone.speed=gate-20,gate+20,12
    frames(2,{})
    assert(rider.x==gate-7)
    testRoom.pushers=nil
    actions["Restart sector"]()
    local walker=actor()
    local left=walker.x+10
    testRoom.hazards={{left=left,right=left+12,top=walker.y-4,bottom=walker.y,damage=8}}
    frames(1,{})
    assert(walker.hp==100)
    frames(1,{r=true})
    assert(walker.hp==94)
    frames(31,{})
    assert(walker.hp==94)
    frames(1,{})
    assert(walker.hp==88)
    frames(8,{r=true})
    frames(40,{})
    assert(walker.hp==88 and walker.x-6>left+12)
    testRoom.hazards=nil
    actions["Restart sector"]()
    print("Hazard entry, immunity interval, repeat damage and escape passed")
    print("Horizontal pushers stop at the closed gate and release outside the zone")
    print("Spring launch, ceiling clearance, repeated landing and ordinary floor passed")
    print("Ladder grab, hold, top rung, descent and jump passed")
    for i=1,weaponCount do
        if displayedWeapon():find("AUTO") then break end
        actions["Swap weapon"]()
    end
    assert(displayedWeapon():find("AUTO"))
    for tick=1,900 do
        local p=actor()
        local tx,ty,dist=p.x+50,p.y-19,230
        local nodes=captured(pd.update,"nodes")
        local barrier=nodes and nodes[1]
        for _,e in ipairs(captured(pd.update,"enemies")) do
            local d=math.abs(e.x-p.x)
            if not e.sleeping and d<dist and (not barrier or e.x<barrier) then tx,ty,dist=e.x,e.y-13,d end
        end
        local move=dist>=100
        if nodes and nodes[1] and nodes[1]-p.x<145 and dist==230 then
            tx,ty,move=nodes[1]-16,108,false
        end
        crank=90+math.deg(math.atan(ty-(p.y-19),tx-p.x))
        frames(1,{a=true,r=move or not p.ground})
        if captured(pd.update,"room").name=="Pump Gallery" or captured(pd.update,"state")~="play" then break end
    end
    for _,name in ipairs({"Pump Gallery","Transfer Hall"}) do
        assert(captured(pd.update,"room").name==name and selectedMusic==2)
        local hp=actor().hp
        actions["Restart sector"]()
        assert(captured(pd.update,"room").name==name and actor().hp==hp)
        local pump=name=="Pump Gallery"
        local deckY=pump and 142 or 146
        local gapStart=pump and 225 or 296
        local gapEnd=pump and 255 or 330
        if pump then
            frames(12,{r=true})
            frames(20,{u=true})
            assert(actor().ladder and actor().y==deckY)
        end
        local firstDeck,secondDeck=false,false
        for frame=1,250 do
            local p=actor()
            if p.ground and p.y==deckY then
                if p.x<=gapStart then firstDeck=true end
                if p.x>=gapEnd then secondDeck=true end
            end
            local jump=p.ground and p.y==deckY and p.x>=gapStart-8 and p.x<=gapStart
            frames(1,{r=true,b=jump})
            assert(actor().hp==hp,name.." upper route lost health")
            if captured(pd.update,"state")~="play" or captured(pd.update,"room").name~=name then break end
        end
        assert(firstDeck and secondDeck,name.." missed upper landing")
    end
    assert(captured(pd.update,"room").name=="Return Belt" and selectedMusic==2)
    local entryHP=actor().hp
    local resisted,launched=false,false
    for frame=1,250 do
        local old=actor().x
        frames(1,{r=true})
        if captured(pd.update,"room").name~="Return Belt" then break end
        resisted=resisted or (actor().x-old==2)
        launched=launched or actor().vy==-12
    end
    assert(resisted and launched and actor().hp==entryHP)
    assert(captured(pd.update,"room").name=="Signal Loft" and selectedMusic==2)
    for frame=1,200 do
        local p=actor()
        frames(1,{r=true,b=p.ground and p.x>=86 and p.x<96})
        if actor().x>=512 then break end
    end
    assert(actor().hp==entryHP and captured(pd.update,"state")=="play")
    for frame=1,50 do
        if actor().x<=405 then break end
        frames(1,{l=true})
    end
    frames(20,{u=true})
    assert(actor().ladder and actor().y==145)
    frames(40,{r=true})
    assert(captured(pd.update,"room").name=="Breaker Room" and selectedMusic==2)
    actions["Restart sector"]()
    local hp=actor().hp
    local gate=captured(pd.update,"nodes")
    assert(#gate==1)
    crank=nil
    frames(15,{r=true})
    frames(28,{u=true})
    assert(actor().ladder and actor().y==127)
    frames(20,{r=true})
    assert(actor().ground and actor().y==127)
    frames(90,{a=true})
    assert(#gate==0 and actor().hp==hp)
    frames(90,{r=true})
    assert(captured(pd.update,"room").name=="Overhead Conveyor" and selectedMusic==2)
    actions["Restart sector"]()
    frames(16,{r=true})
    frames(22,{u=true})
    assert(actor().ladder and actor().y==140)
    local beltSlowed=false
    for frame=1,150 do
        local p=actor()
        local old=p.x
        frames(1,{r=true})
        beltSlowed=beltSlowed or (old>=145 and old<200 and p.x-old==2 and p.y==140)
        if p.x>=306 then break end
    end
    assert(beltSlowed and actor().ground and actor().y==180)
    frames(23,{u=true})
    assert(actor().ladder and actor().y==140)
    frames(40,{r=true})
    assert(actor().hp==hp)
    print("Breaker Room gate and Overhead Conveyor upper exit passed")
    assert(captured(pd.update,"state")=="SECTOR CLEAR" and selectedMusic=="victory")
    assert(messages["Demo complete"] and messages["Returning to start screen"])
    crank=nil
    frames(61,{})
    assert(atTitle and selectedMusic=="intro" and pd.update==originalUpdate)
    frames(1,{a=true})
    print("Demo clear, automatic title return and checkpoint resume passed")
else
    actions["Level 01 checkpoint"]()
end
g.drawText=nil
frames(1,{})
assert(pd.update==originalUpdate and not player.done and player.near==3 and selectedMusic==1)
frames(8,{l=true})
assert(player.x<saved.x)
play(true)
assert(player.x==saved.x and player.y==saved.y)
print("Level 01 spawn to exit passed",reload and "with three reloads" or "uninterrupted",exitHP)
end
play(true)
Runner.damage(player,1)
assert(player.hp==100 and player.immune==0)
assert(Runner.incoming(player,x,y-12) and player.hp==97)
Runner.damage(player,1000)
assert(player.hp==97)
frames(32,{})
Runner.damage(player,1000)
assert(player.hp==0)
frames(1,{b=true})
assert(player.hp==100 and x==saved.x and y==saved.y)

saved.x=-20
play(true)
assert(x==START.x and y==START.y)
print("Damage, immunity, checkpoint retry and malformed save passed")
pd.gameWillPause()
assert(menuImage and not frontRight)
campaignControls={frontRight=true,originalShots=true}
assert(grip()==true)
controls={frontRight=false}
assert(grip()==false)
controls=nil
assert(campaignControls.originalShots)
campaignControls=nil
local prior=saved
actions["Aim right"]("Toward")
crank=270
frames(1,{})
assert(player.angle==0 and grip() and saved==prior)
actions["Aim right"]("Away")
crank=90
frames(1,{})
assert(player.angle==0 and not grip() and saved==prior)
crank=nil
actions.Mode("Inspect")
assert(not player)
actions.Mode("Start")
assert(player.x==START.x and saved==prior)
actions.Mode("Inspect")
print("Pause map, both persisted crank grips, mode changes and save isolation passed")
for i=1,10 do
    assert(index==i)
    keys={b=true}
    for frame=1,160 do pd.update() end
    keys={a=true}
    pd.update()
end
for j=0,3 do
    for i=0,4 do
        x,y=600*i+590,450*j+440
        keys={}
        pd.update()
        pd.gameWillPause()
        local count=0
        for _ in pairs(chunks) do count=count+1 end
        assert(count<=4)
    end
end
print("Ten inspection stops, all map chunks and camera limits passed")
end
test_demo()
""")

assert set(checkpoints)=={1,2,3}
for station,encoded in sorted(checkpoints.items()):
    fresh=LuaRuntime()
    for module_source in modules:
        fresh.execute(module_source)
    fresh.globals().saved=fresh.table_from(json.loads(encoded))
    fresh.execute(runtime_source+"""
assert(atTitle)
keys={b=true} pd.update() keys={}
keys={a=true} pd.update() keys={}
assert(player.notice=="Station "..saved.id.." restored")
assert(player.x==saved.x and player.y==saved.y and player.ammo==saved.ammo)
pd.update()
assert(player.near==saved.id and player.hp==100)
""")
    print(f"Fresh Lua startup from Station {station} passed")

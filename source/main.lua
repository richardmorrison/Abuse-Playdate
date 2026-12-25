import "map"
import "melee"
import "traps"
import "effects"
import "score"
local pd,g=playdate,playdate.graphics
pd.display.setRefreshRate(30)
local scenes={assert(g.image.new("sector")),assert(g.image.new("relay")),assert(g.image.new("grid")),assert(g.image.new("vault"))}
local switches=assert(g.imagetable.new("switches"))
local trapArt=assert(g.imagetable.new("trapdoors"))
local rockets=assert(g.imagetable.new("rockets"))
local green,ambushX
local flies=assert(g.imagetable.new("flies"))
local warden=assert(g.imagetable.new("warden"))
local boss,station,nodes,health
local maps={walls,relay,grid}
local exits={1770,1770,810}
local names={"Service Lift","Relay Hall","Security Grid"}
for _,r in ipairs(rooms) do names[#names+1]=r.name end
names[#names+1]="Vault"
local last=#names
local title=assert(g.image.new("title"))
local room,foreground,backdrop,layer,exitX
-- -1 distinguishes an unowned weapon from an empty one.
local limited={"grenades","missiles","firebombs"}
local function validGear(g)
    if type(g)~="table" then return false end
    for _,key in ipairs({"weapon","ammo","grenades","missiles","firebombs"}) do
        local v=g[key]
        if type(v)~="number" or v%1~=0 or v< -1 or v>999 then return false end
    end
    return g.weapon>=1 and g.weapon<=6 and (g.weapon<=3 or g[limited[g.weapon-3]]>0)
end
local function loadProgress()
    local ok,data=pcall(pd.datastore.read,"campaign")
    if ok and type(data)=="table" and data.version==1 then
        local n=data.unlocked
        if type(n)=="number" and n>=1 and n<=last and n%1==0 then
            local entries={}
            if type(data.loadouts)=="table" then
                for i=2,n do
                    local key="s"..i
                    local gear=data.loadouts[key]
                    if validGear(gear) then entries[key]=gear end
                end
            end
            return n,entries
        end
    end
    return 1,{}
end
-- Keep grip preferences independent of campaign unlocks.
local function loadControls()
    local ok,data=pcall(pd.datastore.read,"controls")
    return ok and type(data)=="table" and data or {}
end
local settings=loadControls()
local frontRight=settings.frontRight==true
if levelPreview then frontRight=levelPreview.frontRight end
local originalShots=settings.originalShots==true
local soundOptions=false
local settingsSaveFailed=false
local function saveControls()
    local ok,written=pcall(pd.datastore.write,{frontRight=frontRight,originalShots=originalShots},"controls")
    local saved=loadControls()
    settingsSaveFailed=not ok or written==false or saved.frontRight~=frontRight or saved.originalShots~=originalShots
end
local function toggleGrip()
    frontRight=not frontRight
    saveControls()
end
local function crankAngle(position)
    -- Reflect horizontally around the vertical axis. Up and down stay fixed.
    return (90+(frontRight and position or -position))%360
end
local unlocked,loadouts=loadProgress()
local selection=unlocked
local saveFailed=false
local function unlock(n,gear)
    local key="s"..n
    loadouts[key]=gear
    unlocked=math.max(n,unlocked)
    local ok=pcall(pd.datastore.write,{version=1,unlocked=unlocked,loadouts=loadouts},"campaign")
    local highest,entries=loadProgress()
    saveFailed=not ok or highest~=unlocked or not entries[key]
    if not saveFailed then
        for k,v in pairs(gear) do
            if entries[key][k]~=v then saveFailed=true end
        end
    end
end
local shaft,upper,lower=1275,180,375
local gate,switch=1320,1910
local ammoIcon=assert(g.image.new("ammo"))
local heart=assert(g.image.new("heart"))
local guns=assert(g.imagetable.new("guns"))
local grenadeFrames=assert(g.imagetable.new("grenades"))
local missiles=assert(g.imagetable.new("missiles"))
-- Temporary supplies in the custom Relay Hall until the full level is loaded.
local supplyX,supplyY=380,179
local weapons={
    {name="AUTO",automatic=true,cooldown=6,sound="auto",angles={0}},
    {name="RAIL",cooldown=15,sound="rail",angles={0},pierces=true,pose=0,large=true},
    {name="SCATTER",cooldown=18,sound="scatter",angles={-16,-8,0,8,16},pose=24,range=160},
    {name="GREN",cooldown=12,pose=24,ammo="grenades",sample="throw01",fallback="swap"},
    {name="RKT",cooldown=12,pose=48,large=true,ammo="missiles",sample="rocket02",fallback="rail"},
    {name="FIRE",cooldown=12,pose=72,ammo="firebombs",sample="firebmb1",fallback="scatter"},
}
local supplies={
    {id=4,x=supplyX,y=supplyY,count=10,art=assert(g.image.new("grenade-pack")),w=24,h=15},
    {id=5,x=730,y=179,count=2,art=assert(g.image.new("rocket-pack")),w=7,h=22},
    {id=6,x=1270,y=179,count=1,art=assert(g.image.new("firebomb-pack")),w=15,h=17},
}
local sector,weapon=1,1
local debris=assert(g.imagetable.new("debris"))
local frames=assert(g.imagetable.new("actors"))
-- Keep simultaneous actions independent. The original sample names come
-- from lisp/sfx.lsp. No add-on audio is used as a substitute.
local function voice()
    local synth=pd.sound.synth.new(pd.sound.kWaveSquare)
    synth:setVolume(0.09)
    return synth
end
local playerVoice,enemyVoice,worldVoice=voice(),voice(),voice()
local samples={}
local function sample(name)
    if samples[name]==nil then
        local path="sfx/"..name
        local player=pd.file.exists(path..".pda") and pd.sound.sampleplayer.new(path)
        if player then player:setVolume(0.35) end
        samples[name]=player or false
    end
    return samples[name]
end
-- Preload the short one-shots. Each has its own player so mechanical
-- tails and enemy fire can overlap without interrupting the synth score.
local weaponSounds={}
for name,volume in pairs({auto=0.24,rail=0.25,scatter=0.21,hostile=0.17,swap=0.17}) do
    local player=assert(pd.sound.sampleplayer.new("weapons/"..name))
    player:setVolume(volume)
    weaponSounds[name]=player
end
local function fireSound(name)
    local override=originalShots and (name=="auto" or name=="hostile") and sample("zap2")
    local player=override or weaponSounds[name]
    player:play(1)
end
local function cue(synth,hz,name)
    local player=name and sample(name)
    if player then
        player:play(1)
    else
        synth:playNote(hz,0.5,0.065)
    end
end
local function stopOpeningAudio()
    for _,name in ipairs({"logo09","ambcave1"}) do
        if samples[name] then samples[name]:stop() end
    end
end
-- Stream one local music track at a time. level.cpp searches downwards
-- from the numbered source map. Missing streams use the new synth score.
local music,currentTrack
local function playMusic(name,once,fallback)
    if name and name==currentTrack and not once then return end
    if music then music:stop() end
    music,currentTrack=nil,nil
    if not name or not pd.file.exists("music/"..name..".pda") then
        Score.select(fallback or name)
        return
    end
    local player=pd.sound.fileplayer.new("music/"..name)
    if player then
        player:setVolume(0.22)
        if player:play(once and 1 or 0) then
            Score.select(nil)
            music,currentTrack=player,name
            return
        end
    end
    Score.select(fallback or name)
end
local levelTracks={}
local previous
for number=0,21 do
    local name=string.format("abuse%02d",number)
    if pd.file.exists("music/"..name..".pda") then previous=name end
    levelTracks[number]=previous
end
local p,enemies,shots,tick,state,hostileShots
-- ANT_ROOF and FLYER both start at 20 HP. cop.cpp deals 5 per AUTO hit.
local enemyHealth=20//5
local function inventory()
    local gear={weapon=weapon,ammo=(station or p).ammo or -1}
    for _,key in ipairs(limited) do gear[key]=p.owned[key] and p[key] or -1 end
    return gear
end
local function reset(gear)
    Effects.reset()
    if weapons[weapon].ammo then weapon=2 end
    p={x=110,y=180,vy=0,grenades=0,missiles=0,firebombs=0,owned={},taken={},rounds={},hp=100,face=1,immune=0,cool=0,ground=true}
    if gear then
        weapon=gear.weapon
        if gear.ammo>=0 then p.ammo=gear.ammo end
        for _,key in ipairs(limited) do
            if gear[key]>=0 then p.owned[key],p[key]=true,gear[key] end
        end
    end
    enemies={}
    hostileShots={}
    shots,tick,state={},0,"play"
    boss,nodes=nil,nil
    station=sector==1 and {door=0,collected={},packs={},packY={},ammo=0,notice=0} or nil
    if station then
        station.circuit={}
        station.hatch=Traps.new()[49]
        station.quiet=pd.getReduceFlashing()
        for _,node in ipairs(serviceCircuit) do
            station.circuit[node.id]={active=false,remaining=0}
        end
    end
    green,ambushX=nil,nil
    room=rooms[sector-3]
    health=station or (room and #room.hearts>0 and {collected={},notice=0} or nil)
    if health then health.items=station and serviceHearts or room.hearts end
    local level=room and tonumber(room.art:match("^room(%d+)$")) or
        (sector==1 and 1 or sector==3 and 4 or nil)
    playMusic(levelTracks[level],false,levelPreview and 2 or sector)
    local key=room and room.art or sector==1 and "sector" or sector==3 and "grid"
    layer=layers[key]
    backdrop=layer and assert(g.image.new("back-"..key)) or nil
    foreground=room and assert(g.image.new(room.art)) or scenes[sector==last and 4 or sector]
    exitX=room and room.width-35 or exits[sector]
    if room then
        p.x=40
        if #room.gates>0 then
            nodes={}
            for i,x in ipairs(room.gates) do nodes[i]=x end
        end
        local linked=linkedFlyers[room.art]
        if linked then
            for _,spawn in ipairs(linked) do
                if spawn.green and not green then
                    green=assert(g.imagetable.new("green"))
                    ambushX=spawn.sx
                end
                -- Bottom-align the 78-pixel drop art with the y=90 ceiling.
                enemies[#enemies+1]={x=spawn.x,y=spawn.green and 168 or spawn.y,
                    hp=enemyHealth,face=-1,flying=true,sleeping=true,profile=spawn,green=spawn.green}
            end
        end
        for i=1,#room.wave do
            local x=math.floor(130+(room.width-165)*i/#room.wave)
            for _,nx in ipairs(room.gates) do
                if math.abs(x-nx)<24 then x=nx+25 end
            end
            -- A dash preserves neighbouring spawns when a linked encounter
            -- replaces one of the prototype slots.
            local kind=room.wave:sub(i,i)
            if kind~="-" then
                local flying=kind=="F"
                enemies[#enemies+1]={x=x,y=flying and 123 or 180,hp=enemyHealth,
                    flying=flying,face=-1}
            end
        end
        return
    end
    if sector==3 then
        nodes={235,485,735}
        for _,x in ipairs({198,380,435,625,694,805}) do
            enemies[#enemies+1]={x=x,y=180,hp=enemyHealth,face=-1}
        end
        return
    end
    if sector==last then
        p.x,p.y=68,165
        boss={hp=60,clock=0,low=true,bolts={},flash=0,open=false}
        return
    end
    local wave=sector==1 and {890,1120,1380,1550,1760}
        or {360,410,570,810,920,1100,1320,1370,1580,1750}
    for _,x in ipairs(wave) do
        local y=180
        if sector==1 and x>1620 then y=165 end
        if sector==2 and (x==570 or x==1100 or x==1580) then y=150 end
        enemies[#enemies+1]={x=x,y=y,hp=enemyHealth,face=-1}
    end
    if station then
        for _,spawn in ipairs(serviceAmbush) do
            enemies[#enemies+1]={x=spawn.x,y=spawn.y,hp=enemyHealth,face=-1,trigger=spawn}
        end
        for _,x in ipairs({1630,1810}) do
            enemies[#enemies+1]={x=x,y=lower,hp=enemyHealth,face=-1}
        end
    end
    if sector==2 then
        for _,x in ipairs({450,980,1470,1780}) do
            enemies[#enemies+1]={x=x,y=83,hp=enemyHealth,face=-1,flying=true}
        end
    end
end
local function startSector()
    weapon=sector==1 and 1 or 2
    reset(loadouts["s"..sector])
end
local intro
-- game.cpp uses 32 x 25 ms fades and a 400 ms hold for the developer logo.
local fadeFrames,holdFrames=24,12
local logoFrames=2*fadeFrames+holdFrames
local function showIntro(withLogo)
    playMusic("intro")
    state="intro"
    intro={age=0,back=assert(g.image.new("intro")),story=assert(g.image.new("story")),
        smoke=assert(g.imagetable.new("smoke")),quiet=pd.getReduceFlashing()}
    local _,height=intro.story:getSize()
    intro.height=height
    if withLogo then
        intro.logo=assert(g.image.new("studio"))
        intro.age=-logoFrames
    end
end
local function showTitle()
    soundOptions=false
    stopOpeningAudio()
    if not intro then playMusic("intro") end
    if not intro then selection=unlocked end
    intro=nil
    state="title"
end
-- Original traversal rooms for the Playdate preview.
local previewRooms={
    {name="Pump Gallery",width=560,roof="",strips={},
     ladders={{x=80,radius=7,top=142,bottom=180}},
     platforms={{left=89,right=225,y=142},{left=255,right=346,y=142}},
     springs={{left=376,right=400,y=180,speed=11}},
     pushers={},hazards={{left=150,right=193,top=175,bottom=181,damage=12}}},
    {name="Transfer Hall",width=620,roof="",strips={},
     ladders={{x=466,radius=7,top=146,bottom=180}},
     platforms={{left=206,right=296,y=146},{left=330,right=456,y=146}},
     springs={{left=152,right=179,y=180,speed=11}},
     pushers={{left=60,right=127,top=174,bottom=180,speed=2}},
     hazards={{left=274,right=317,top=176,bottom=181,damage=12}}},
    {name="Return Belt",width=485,roof="",strips={},ladders={},platforms={},
     springs={{left=228,right=255,y=180,speed=12}},
     pushers={{left=72,right=182,top=174,bottom=180,speed=-2}},
     hazards={{left=270,right=296,top=174,bottom=182,damage=12}}},
    {name="Signal Loft",width=540,roof="",strips={},springs={},pushers={},
     ladders={{x=240,radius=7,top=145,bottom=180},{x=402,radius=7,top=145,bottom=180}},
     platforms={{left=249,right=355,y=145},{left=411,right=539,y=145}},
     hazards={{left=114,right=137,top=174,bottom=182,damage=12}},exitHeight=145},
    {name="Breaker Room",width=500,roof="",strips={},springs={},pushers={},hazards={},
     ladders={{x=90,radius=7,top=127,bottom=180}},
     platforms={{left=99,right=202,y=127}},gates={266}},
    {name="Overhead Conveyor",width=475,roof="",strips={},springs={},
     ladders={{x=94,radius=7,top=140,bottom=180},{x=308,radius=7,top=140,bottom=180}},
     platforms={{left=103,right=241,y=140},{left=317,right=474,y=140}},
     pushers={{left=145,right=207,top=139,bottom=140,speed=-2}},
     hazards={},exitHeight=140}
}
local function restartPreview()
    levelPreview.endFrames=0
    weapon=levelPreview.gear.weapon
    reset(levelPreview.gear)
    if not levelPreview.steel then levelPreview.steel=assert(g.image.new("short-steel")) end
    if levelPreview.testBay then
        room={name="Movement test",width=800,roof="",strips={},
            ladders={{x=64,radius=7,top=134,bottom=180},{x=718,radius=7,top=148,bottom=180}},
            springs={{left=160,right=184,y=180,speed=12},{left=480,right=505,y=180,speed=11}},
            platforms={{left=73,right=120,y=134},{left=534,right=601,y=148},{left=634,right=708,y=148}},
            pushers={{left=244,right=296,top=170,bottom=180,speed=2}},
            hazards={{left=362,right=389,top=174,bottom=182,damage=12}}}
        enemies,nodes,health,ambushX,backdrop={},nil,nil,nil,nil
        p.x,p.y=36,180
        exitX=765
    elseif levelPreview.stage then
        room=previewRooms[levelPreview.stage]
        enemies,nodes,health,ambushX,backdrop={},nil,nil,nil,nil
        if room.gates then
            nodes={}
            for i,x in ipairs(room.gates) do nodes[i]=x end
        end
        p.x,p.y,p.hp=30,180,levelPreview.entryHealth
        p.frame,p.ax,p.ay=13,1,0
        exitX=room.width-28
    end
end
if levelPreview then
    sector=5
    assert(rooms[sector-3].art=="room02")
    restartPreview()
else
    showIntro(true)
end
local menu=pd.getSystemMenu()
menu:addMenuItem("Restart sector",function()
    if levelPreview then restartPreview()
    elseif state~="title" and state~="intro" then startSector() end
end)
if levelPreview then menu:addMenuItem("Level 01 checkpoint",levelPreview.leave)
else menu:addMenuItem("Sector select",showTitle) end
local function giveAmmo(id,count)
    local key=weapons[id].ammo
    p[key]=math.min(999,p[key]+count)
    if p.owned[key] then return end
    p.owned[key]=true
    weapon=id
    p.waitRelease=pd.buttonIsPressed(pd.kButtonA)
end
local function swap()
    if p then p.waitRelease=nil end
    repeat
        weapon=weapon%#weapons+1
        local ammo=weapons[weapon].ammo
    until weapon==1 or (ammo and p and p[ammo]>0) or (not levelPreview and not ammo)
    fireSound("swap")
end
menu:addMenuItem("Swap weapon",swap)

local function gateBlocks(y)
    return station and y>=75 and y<upper-station.door
end
local function solid(x,y)
    if boss then return x<20 or x>=380 or y<45 or y>=165 end
    if nodes then
        if not room and (x<30 or x>=840) then return true end
        for _,nx in ipairs(nodes) do
            if x>=nx and x<nx+6 then return true end
        end
    end
    if station then
        -- A retractable cover keeps walkers from falling down the lift shaft.
        if x>=1260 and x<1290 and y>=upper and y<upper+6 then return true end
        if x>=gate and x<gate+12 and gateBlocks(y) then return true end
    end
    if room and room.platforms then
        for _,platform in ipairs(room.platforms) do
            if x>=platform.left and x<=platform.right and y>=platform.y and y<platform.y+4 then return true end
        end
    end
    if room then return x<0 or x>=room.width or y<90 or y>=180 end
    local row=maps[sector][1+math.floor(y/15)]
    local i=1+math.floor(x/30)
    return not row or row:sub(i,i)~="."
end
local function blocked(x,y)
    if room and room.platforms then
        for _,deck in ipairs(room.platforms) do
            if x+6>=deck.left and x-6<=deck.right and y-1>=deck.y and y-28<deck.y+4 then return true end
        end
    end
    for dx=-6,6,12 do
        if solid(x+dx,y-1) or solid(x+dx,y-14) or solid(x+dx,y-28) then return true end
    end
    return false
end
local function move(a,dx)
    if not blocked(a.x+dx,a.y) then a.x=a.x+dx end
end
local function vertical(a,springs)
    a.vy=math.min(9,a.vy+1)
    local step=a.vy<0 and -1 or 1
    a.ground=false
    for i=1,math.abs(a.vy) do
        if springs and step==1 then
            for _,spring in ipairs(springs) do
                if a.y==spring.y and a.x>=spring.left and a.x<=spring.right then
                    a.vy=-spring.speed
                    return
                end
            end
        end
        if blocked(a.x,a.y+step) then
            a.ground=step==1
            a.vy=0
            break
        end
        a.y=a.y+step
    end
end
local function held(key) return pd.buttonIsPressed(key) and 1 or 0 end
-- Sweep each pixel so a hit cannot push the player through a thin node.
local function recoil()
    local push=p.push or 0
    if push==0 then return end
    local step=push<0 and -1 or 1
    for i=1,math.abs(push) do
        if blocked(p.x+step,p.y) then p.push=0 return end
        p.x=p.x+step
    end
    p.push=push-step
end

-- people.lsp scales both incoming damage and HEALTH by 3/4 on Medium.
local function medium(amount)
    return math.floor(amount*3/4)
end

local function damage(direction,pushX,pushY,base)
    if p.immune>0 or p.hp<=0 then return end
    -- Floor strips and custom Vault bolts use a provisional base of 20.
    p.hp=math.max(0,p.hp-medium(base or 20))
    p.immune=32
    -- people.lsp holds each full-body flinch for four 15 Hz ticks.
    p.reaction=p.reaction==86 and 87 or 86
    p.hitTick=tick
    p.quiet=pd.getReduceFlashing()
    local deathSound=p.hp==0 and sample("pldeth02")
    if deathSound then deathSound:play(1) else cue(playerVoice,52,"plpain01") end
    if direction and not (station and station.dest) then
        p.push=pushX or direction*4
        if pushY then
            p.vy=p.vy+pushY
            if p.vy<0 then p.ground=false end
        end
    end
    if p.hp==0 then
        state="SIGNAL LOST"
        p.fallAge=0
        p.parts={}
        for i=1,5 do
            p.parts[i]={x=p.x,y=p.y-5-i*3,dx=(direction or p.face)*(i-3),vy=-8+i,
                first=math.min(i-1,2)*4+1,phase=math.max(0,i-3)}
        end
    end
end

local function attack()
    boss.clock=boss.clock+1
    boss.flash=math.max(0,boss.flash-1)
    if boss.clock==36 then
        local speed=boss.hp<=30 and 6 or 5
        table.insert(boss.bolts,{x=260,y=boss.low and 154 or 115,speed=speed})
        cue(enemyVoice,88)
        boss.open=true
    elseif boss.clock>=84 then
        boss.clock=0
        boss.low=not boss.low
        boss.open=false
    end
    for i=#boss.bolts,1,-1 do
        local b=boss.bolts[i]
        b.x=b.x-b.speed
        if math.abs(b.x-p.x)<12 and b.y>p.y-32 and b.y<p.y+4 then
            damage(-1)
            table.remove(boss.bolts,i)
        elseif b.x<20 then table.remove(boss.bolts,i) end
    end
end

local function landing()
    return station and p.ground and math.abs(p.x-shaft)<=20 and
        (p.y==upper or p.y==lower)
end

local function collectHeart(s)
    -- The source HEALTH object survives contact at full health.
    if p.hp<100 then
        for i,h in ipairs(s.items) do
            if not s.collected[i] and math.abs(p.x-h.x)<15 and p.y>=h.y-11 and p.y<=h.y+40 then
                local gain=math.min(100-p.hp,medium(20))
                p.hp=p.hp+gain
                s.collected[i]=true
                s.message="Health +"..gain
                s.notice=45
                cue(worldVoice,740,"health01")
                break
            end
        end
    end
end

local function triggered(t)
    return math.abs(p.x-t.sx)<t.rx and math.abs(p.y-t.sy)<t.ry
end

-- gates.lsp checks the input when idle and toggles after the countdown.
-- Preserve the 15 Hz object order, including sensor hysteresis on the way out.
local function fieldStep(s)
    for _,node in ipairs(serviceCircuit) do
        local item=s.circuit[node.id]
        if node.sx then
            if item.active then
                if math.abs(p.x-node.sx)>node.offX or math.abs(p.y-node.sy)>node.offY then
                    item.active=false
                end
            else
                item.active=triggered(node)
            end
        elseif node.delay then
            Traps.delay(item,s.circuit[node.source].active,node.delay)
        else
            item.active=s.circuit[node.source].active
            if item.active and not item.bottom then
                local y=node.y
                while y<node.y+200 and not solid(node.x,y+1) do y=y+1 end
                item.bottom=y
            end
        end
    end
end

local function pushFields(s)
    -- doors.lsp ff_push applies to the player only. Projectiles pass through.
    for _,node in ipairs(serviceCircuit) do
        local item=s.circuit[node.id]
        if node.x and item.active and p.y>=node.y and p.y<=item.bottom+20
            and math.abs(p.x-node.x)<35 then
            local step=p.x>node.x and 1 or -1
            local distance=35-math.abs(p.x-node.x)
            for i=1,distance do
                if blocked(p.x+step,p.y) then break end
                p.x=p.x+step
            end
        end
    end
end

local function supplyDrop(s)
    -- Sensor 153 stays active across this passage. Original weapon_icon_ai
    -- descends 10 pixels per 15 Hz tick, then waits for contact on the floor.
    if not s.released and not triggered(ammoTrigger) then return end
    s.released=true
    for i,pack in ipairs(serviceAmmo) do
        if not s.packs[i] then
            local y=s.packY[i] or pack.y
            for step=1,5 do
                if solid(pack.x,y+1) then break end
                y=y+1
            end
            s.packY[i]=y
            if math.abs(p.x-pack.x)<15 and p.y>=y-10 and p.y<=y+32 then
                s.packs[i]=true
                s.ammo=math.min(999,s.ammo+20)
                s.message="AUTO +20"
                s.notice=45
                local sound=sample("ammo01")
                if sound then sound:play(1) end
            end
        end
    end
end

local function stationUpdate()
    local s=station
    if tick%2==0 then fieldStep(s) end
    s.notice=math.max(0,s.notice-1)
    if s.enabled then s.door=math.min(105,s.door+5) end
    if landing() then
        local down=p.y==upper
        if pd.buttonJustPressed(down and pd.kButtonDown or pd.kButtonUp) then
            p.push=0
            s.dest=down and lower or upper
            p.x,p.ground,p.vy=shaft,false,0
            cue(worldVoice,220)
        end
    end
    -- The upper switch is outside this crop. The temporary lift drives
    -- the same hatch animation while the existing platform carries the rider.
    if tick%2==0 then Traps.animate(s.hatch,s.dest~=nil) end
    if s.dest then
        p.y=p.y+(s.dest>p.y and 5 or -5)
        if p.y==s.dest then
            p.ground=true
            s.dest=nil
            cue(worldVoice,440)
        end
        return true
    end
    collectHeart(s)
    supplyDrop(s)
    if p.ground and p.y==lower then
        if math.abs(p.x-switch)<23 and not s.enabled and pd.buttonJustPressed(pd.kButtonDown) then
            s.enabled=true
            cue(worldVoice,940,"switch01")
        end
    end
    return false
end

-- The node is 53 pixels above the muzzle. Standing 53 pixels to its
-- left puts the center on the docked 45-degree diagonal.
local function hitNode(b)
    for i,nx in ipairs(nodes) do
        if math.abs(b.x-(nx-16))<=10 and math.abs(b.y-108)<=10 then
            table.remove(nodes,i)
            Effects.impact(nx-16,108)
            Effects.impact(nx,148)
            cue(worldVoice,760)
            return true
        end
    end
    return false
end

local function drawGrid()
    for _,nx in ipairs(nodes) do
        g.fillRect(nx-18,90,4,9)
        g.fillRect(nx-26,98,21,21)
        g.setColor(g.kColorBlack)
        g.fillRect(nx-24,100,17,17)
        g.setColor(g.kColorWhite)
        g.drawRect(nx-21,103,11,11)
        g.fillRect(nx-17,107,3,3)
        g.drawRect(nx,90,6,90)
        for y=92+tick%8,175,8 do g.fillRect(nx+1,y,4,4) end
        -- Floor chevron marks a firing position for docked players.
        g.setColor(g.kColorBlack)
        g.fillRect(nx-77,168,17,12)
        g.setColor(g.kColorWhite)
        for i=0,6 do g.fillRect(nx-75+i,171+i,13-2*i,1) end
    end
end

-- Original cop.spe sequences, played at the walk cycle cadence.
local function stride(a)
    return math.floor((tick-a.walkSince)/2)%10
end

-- ant.cpp checks for a nearby target on the same floor and waits before
-- jumping. Stagger checks on a repeatable schedule for the scripted route.
local function canPounce(a,d)
    if not a.ground or math.abs(d)>=100 or math.abs(a.y-p.y)>=10 then return false end
    if tick<(a.nextPounce or 0) then return false end
    if not a.phase then a.phase=math.floor(a.x/2)%8 end
    if (tick+a.phase)%8~=0 then return false end
    for x=a.x,a.x+a.face*100,a.face*4 do
        if solid(x,a.y-15) then return (x-p.x)*a.face>6 end
        if not solid(x,a.y) then return false end
    end
    return true
end

-- As in ant.cpp, check both the barrel and the projected target. Four
-- pixels is less than the width of the narrowest security barrier.
local function clearRay(x,y,tx,ty)
    local dx,dy=tx-x,ty-y
    local n=math.max(1,math.ceil(math.max(math.abs(dx),math.abs(dy))/4))
    for i=1,n do
        if solid(x+dx*i/n,y+dy*i/n) then return false end
    end
    return true
end

local function antAim(a,d,vx)
    local x,y=a.x+a.face*15,a.y-15
    if a.aim then
        if tick-a.aim<(a.roof and 6 or 14) then return true end
        a.aim=nil
        a.ready=tick+60
        local tx,ty=p.x+vx*16,p.y-15+p.vy*4
        local dx,dy=tx-x,ty-y
        local length=math.sqrt(dx*dx+dy*dy)
        if d*a.face>22 and dx*a.face>0 and clearRay(a.x,y,x,y) and clearRay(x,y,tx,ty) then
            hostileShots[#hostileShots+1]={x=x,y=y,lastX=x,lastY=y,dx=dx/length,dy=dy/length,age=0}
            fireSound("hostile")
        end
        return true
    end
    if a.ground and not a.crouch and tick>=(a.ready or 0)
        and math.abs(d)>=100 and math.abs(d)<180 and math.abs(p.y-a.y)<100
        and (tick+math.floor(a.x/8))%8==0 and clearRay(a.x,y,x,y)
        and clearRay(x,y,p.x,p.y-15) then
        a.aim=tick
        return true
    end
end

-- flyer.lsp advances at 15 Hz. Velocities are pixels per original tick.
local function wakeFlyer(a)
    if not a.wake then
        if not triggered(a.profile) then return end
        a.wake=tick
    end
    -- The crop has a solid, flat ceiling. Lower the anchor into free
    -- space during the original seven frames before enabling collision.
    local elapsed=tick-a.wake
    if not a.green then a.y=math.max(a.profile.y,math.min(118,a.profile.y+elapsed)) end
    if elapsed>=(a.green and 24 or 14) then
        a.sleeping=nil
        a.flightY=1
    end
end

local function flyerFrame(a)
    if a.green then
        if a.sleeping then return 1+math.floor((tick-(a.wake or tick))/2) end
        if tick<(a.flinchUntil or 0) then return 27 end
        if a.turn and tick-a.turn<14 then return 20+math.floor((tick-a.turn)/2) end
        return 13+math.floor(tick/2)%7
    end
    if a.sleeping then return 25+math.floor((tick-(a.wake or tick))/2) end
    if tick<(a.flinchUntil or 0) then return 24 end
    if a.turn and tick-a.turn<12 then return 13+math.floor((tick-a.turn)/2) end
    return 1+math.floor(tick/2)%12
end

local function flyerFire(a,vx)
    if a.wait and a.wait>0 then a.wait=a.wait-1 return end
    if math.abs(p.x-a.x)>=150 or (p.x-a.x)*a.face<0 then return end
    local x,y=a.x+a.face*10,a.y
    local tx,ty=p.x+vx*8,p.y-15+p.vy*4
    if not clearRay(a.x,y,x,y) or not clearRay(x,y,tx,ty) then return end
    local dx,dy=tx-x,ty-y
    local length=math.sqrt(dx*dx+dy*dy)
    if length<1 then return end
    local angle=math.floor(math.deg(math.atan(-dy,dx)))
    local frame=1+math.floor((angle+2)%360*32/360)
    hostileShots[#hostileShots+1]={x=x,y=y,lastX=x,lastY=y,dx=dx/length,dy=dy/length,age=0,rocket=frame}
    -- The optional zap2 override belongs to AUTO and ant shots only.
    weaponSounds.hostile:play(1)
    local profile=a.profile
    a.burst=(a.burst or 0)+1
    if a.burst>=(profile and profile.total or 2) then
        a.wait=profile and profile.delay or 20
        a.burst=0
    else
        a.wait=profile and profile.gap or 3
    end
end

local function updateFlyer(a,d,vx)
    if tick%2~=0 then return end
    local face=d==0 and a.face or (d>0 and 1 or -1)
    if a.face~=face then a.face,a.turn=face,tick end
    local maxX,maxY=10,5
    if a.profile then maxX,maxY=a.profile.maxX,a.profile.maxY end
    a.flightX=math.max(-maxX,math.min(maxX,(a.flightX or 0)+(d==0 and 0 or face)))
    local height=p.y-a.y
    local vy=a.flightY or 0
    if height>70 then vy=vy>maxY and vy-1 or vy+1
    elseif height<50 then vy=vy< -maxY and vy+1 or vy-1 end
    a.flightY=vy
    -- Check each pixel, including the kick from a nonfatal hit.
    local step=a.flightX<0 and -1 or 1
    for i=1,math.abs(a.flightX) do
        if blocked(a.x+step,a.y) then a.flightX=-step*math.floor(math.abs(a.flightX)/2) break end
        a.x=a.x+step
    end
    step=vy<0 and -1 or 1
    for i=1,math.abs(vy) do
        if blocked(a.x,a.y+step) then a.flightY=-step*math.floor(math.abs(vy)/2) break end
        a.y=a.y+step
    end
    if a.smoke and a.smoke>0 then
        a.smoke=a.smoke-1
        if a.smoke%2==0 then Effects.smoke(a.x,a.y-6) end
    end
    flyerFire(a,vx)
end

local function hitEnemy(j,amount,dx)
    local a=enemies[j]
    -- Keep the source's integer damage precision in five-point units.
    a.hp=(math.floor(a.hp*5+0.5)-amount)/5
    if a.flying then
        a.flinchUntil=tick+6
        a.smoke=30
        a.flightY=math.max(-19,(a.flightY or 0)-14)
    else a.flash=3 end
    if a.hp<=0 then
        Effects.defeat(a,dx)
        table.remove(enemies,j)
        cue(enemyVoice,65,not a.flying and "adie05")
    end
end

-- level.cpp hurt_radius approximates distance to the head or feet.
-- STRAIT_ROCKET offsets its 25-pixel blast centre 20 pixels below impact.
local function blastAmount(a,x,y,radius,power)
    radius,power=radius or 25,power or 15
    local dx=math.abs(a.x-x)
    local dy=math.min(math.abs(a.y-y),math.abs(a.y-28-y))
    if a.kind=="missiles" then dy=math.abs(a.y-y) end
    local distance=math.max(dx,dy)+math.ceil(math.min(dx,dy)/2)
    if distance>=radius then return 0 end
    return math.floor((radius-distance)*power/radius)
end

-- do_explo excludes the creator. Blast damage stops at solid cover.
local function hitWarden(amount)
    if not boss.open or boss.hp<=0 then return end
    boss.hp=math.max(0,boss.hp-amount)
    boss.flash=2
    if boss.hp==0 then
        Effects.vault()
        shots,boss.bolts={},{}
        state="MISSION CLEAR"
        playMusic("victory",true)
        cue(worldVoice,880)
    end
end
local function explosiveDamage(b,radius,power)
    if boss and boss.open and not b.hitBoss then
        local dx,dy=math.max(263-b.x,0,b.x-375),math.max(101-b.y,0,b.y-165)
        if dx*dx+dy*dy<=radius*radius then
            b.hitBoss=true
            hitWarden(math.ceil(power/5))
        end
    end
    for j=#enemies,1,-1 do
        local a=enemies[j]
        if not a.trigger and not a.sleeping then
            local amount=blastAmount(a,b.x,b.y,radius,power)
            if amount>0 and clearRay(b.x,b.y,a.x,a.y-14) then
                hitEnemy(j,amount,a.x-b.x)
            end
        end
    end
end

local function detonate(b)
    if b.kind=="firebombs" then
        Effects.firebomb(b.x,b.y,0)
        explosiveDamage(b,60,40)
    else
        Effects.grenade(b.x,b.y)
        local sound=sample("grenad01") or weaponSounds.scatter
        sound:play(1)
        explosiveDamage(b,40,b.kind=="missiles" and 50 or 36)
    end
end

local function sweepRound(b,x,y)
    local ox,oy=b.x,b.y
    local steps=math.max(1,math.ceil(math.max(math.abs(x-ox),math.abs(y-oy))/2))
    for i=1,steps do
        local nx,ny=ox+(x-ox)*i/steps,oy+(y-oy)*i/steps
        if boss and nx>=263 and ny>=101 then b.x,b.y=nx,ny return true end
        if solid(nx,ny) then return true end
        b.x,b.y=nx,ny
        if b.kind~="firebombs" then
            for _,a in ipairs(enemies) do
                if not a.trigger and not a.sleeping and math.abs(nx-a.x)<=7 and ny>=a.y-28 and ny<=a.y+7 then
                    return true
                end
            end
        end
    end
    return false
end

-- cop.cpp selects the nearest target in the acquisition rectangle.
-- guns.lsp only links it if the launch point has a clear line of sight.
local function missileTarget(x,y)
    local best,distance=nil,math.huge
    for _,a in ipairs(enemies) do
        local dx,dy=math.abs(a.x-p.x),math.abs(a.y-p.y)
        local d=dx*dx+dy*dy
        if not a.trigger and not a.sleeping and dx<160 and dy<130 and d<distance then
            best,distance=a,d
        end
    end
    if best and clearRay(x,y,best.x,best.y-15) then return best end
end

local function steerMissile(b)
    local a=b.target
    if a and a.hp<=0 then b.target=nil a=nil end
    if a then
        local goal=math.deg(math.atan(b.y-a.y+15,a.x-b.x))
        local turn=(goal-b.angle+180)%360-180
        if math.abs(turn)>=5 then b.angle=(b.angle+math.max(-23,math.min(23,turn)))%360 end
    end
    -- Original speed starts at 5 and increases by 2 while below 14.
    if b.speed<14 then b.speed=b.speed+2 end
    local theta=math.rad(b.angle)
    b.dx,b.dy=math.cos(theta)*b.speed/2,-math.sin(theta)*b.speed/2
    b.frame=1+math.floor((b.angle+2)%360*32/360)
    Effects.smoke(b.x,b.y)
end

-- FIRE uses move(0,0,0). Split the 15 Hz movement over two display
-- frames. On landing the default stop_accel is four pixels per tick.
local function stepFirebomb(b)
    if b.age%2==0 then
        Effects.firebomb(b.x,b.y,b.age)
        explosiveDamage(b,60,40)
        if b.age>=6 and math.abs(b.dx)<0.001 then return true end
        if b.grounded then
            b.dx=b.dx<0 and math.min(0,b.dx+2) or math.max(0,b.dx-2)
        elseif b.age>0 then
            b.gravity=b.gravity+200/256
            b.dy=b.dy+b.gravity/2
        end
    end
    local steps=math.max(1,math.ceil(math.max(math.abs(b.dx),math.abs(b.dy))))
    for _=1,steps do
        local x=b.x+b.dx/steps
        if solid(x,b.y) then return true end
        b.x=x
        local y=b.y+b.dy/steps
        if solid(x,y) then
            b.grounded=b.dy>0
            b.dy,b.gravity=0,0
        else
            b.y=y
            if b.grounded and not solid(x,y+1) then b.grounded=false end
        end
    end
    return b.age>=39
end

local function stepRounds()
    for i=#p.rounds,1,-1 do
        local b=p.rounds[i]
        local done
        if b.kind=="firebombs" then
            done=stepFirebomb(b)
        else
            if b.kind=="missiles" then
                b.lastX,b.lastY=b.x,b.y
                if b.age%2==0 then steerMissile(b) end
            elseif b.age>0 and b.age%2==0 then
                b.gravity=b.gravity+200/256
                b.dy=b.dy+b.gravity/2
            end
            local hit=sweepRound(b,b.x+b.dx,b.y+b.dy)
            if b.target and math.abs(b.target.x-b.x)<10 and math.abs(b.target.y-15-b.y)<10 then hit=true end
            if hit then detonate(b) end
            done=hit or b.age>=119
        end
        b.age=b.age+1
        if done then table.remove(p.rounds,i) end
    end
end

local function launchRound(gun,mx,my,angle,vx)
    local b={kind=gun.ammo,x=p.x,y=p.y-19,dx=p.ax*10,dy=p.ay*10+p.vy,
        age=0,gravity=0,frame=math.floor((angle+11)%360/45)}
    if gun.ammo=="missiles" then
        b.target=missileTarget(mx,my)
        b.speed,b.angle,b.hp=5,angle,4
    elseif gun.ammo=="grenades" then
        b.dx=b.dx+vx
    end
    local sound=sample(gun.sample) or weaponSounds[gun.fallback]
    sound:play(1)
    if sweepRound(b,mx,my) then detonate(b)
    else
        b.lastX,b.lastY=b.x,b.y
        p.rounds[#p.rounds+1]=b
    end
    p[gun.ammo]=p[gun.ammo]-1
    if p[gun.ammo]==0 then weapon=p.missiles>0 and 5 or p.grenades>0 and 4 or 1 end
end

local function damageMissile(index,amount)
    local missile=p.rounds[index]
    missile.hp=missile.hp-amount
    if missile.hp<=0 then
        table.remove(p.rounds,index)
        detonate(missile)
    end
end

-- Interpolate both paths at the same substep to catch head-on shots
-- without treating a rocket's entire trail as a stationary target.
local function interceptMissile(b,fraction)
    for i,m in ipairs(p.rounds) do
        if m.kind=="missiles" then
            local x=m.lastX+(m.x-m.lastX)*fraction
            local y=m.lastY+(m.y-m.lastY)*fraction
            if math.abs(x-b.x)<=5 and math.abs(y-b.y)<=5 and clearRay(b.x,b.y,x,y) then
                m.x,m.y=x,y
                damageMissile(i,b.rocket and 15 or 5)
                return true
            end
        end
    end
    return false
end

-- level::hurt_radius measures each axis from the feet. bottom_damage
-- halves each component. Truncate toward zero like the source integers.
local function rocketPush(delta)
    local raw=(25-math.abs(delta))/5
    local speed=raw<0 and math.ceil(raw) or math.floor(raw)
    return delta<0 and -speed or speed
end

local function rocketImpact(b)
    local x,y=b.x,b.y+20
    Effects.rocket(b.x,b.y)
    for i=#p.rounds,1,-1 do
        local m=p.rounds[i]
        if m.kind=="missiles" and clearRay(x,b.y,m.x,m.y) then
            local amount=blastAmount(m,x,y)
            if amount>0 then damageMissile(i,amount) end
        end
    end
    local amount=blastAmount(p,x,y)
    if amount>0 and clearRay(x,b.y,p.x,p.y-14) then
        damage(p.x<x and -1 or 1,rocketPush(p.x-x),rocketPush(p.y-y),amount)
    end
    for j=#enemies,1,-1 do
        local a=enemies[j]
        -- flyer_damage ignores rockets fired by other flyers.
        if not a.flying and not a.trigger then
            local amount=blastAmount(a,x,y)
            if amount>0 and clearRay(x,b.y,a.x,a.y-14) then
                hitEnemy(j,amount,a.x-x)
            end
        end
    end
end

local function rocketTouchesAnt(b)
    for _,a in ipairs(enemies) do
        if not a.flying and not a.trigger and math.abs(b.x-a.x)<7
            and b.y<a.y and b.y>a.y-28 then return true end
    end
    return false
end

-- cop.cpp sgun_ai uses cos and positive sin for the push, while
-- screen-space projectile velocity uses negative sin.
local function shotPush(component)
    local impulse=math.floor(component*10)/2
    return impulse<0 and math.ceil(impulse) or math.floor(impulse)
end

local function stepHostileShots()
    for i=#hostileShots,1,-1 do
        local b=hostileShots[i]
        b.lastX,b.lastY=b.x,b.y
        b.age=b.age+1
        local hit=false
        -- Medium STRAIT_ROCKET speed is 15 pixels per original tick.
        local steps=b.rocket and 4 or 3
        local speed=b.rocket and 1.875 or 2
        for j=1,steps do
            b.x,b.y=b.x+b.dx*speed,b.y+b.dy*speed
            if solid(b.x,b.y) then
                Effects.impact(b.x,b.y)
                hit=true
                break
            elseif #p.rounds>0 and interceptMissile(b,j/steps) then
                if b.rocket then rocketImpact(b) else Effects.impact(b.x,b.y) end
                hit=true
                break
            elseif (math.abs(p.x-b.x)<7 and b.y<p.y and b.y>p.y-28)
                or (b.rocket and rocketTouchesAnt(b)) then
                if b.rocket then rocketImpact(b)
                else damage(b.dx<0 and -1 or 1,shotPush(b.dx),shotPush(-b.dy),5) end
                hit=true
                break
            end
        end
        if hit or b.age>=60 then table.remove(hostileShots,i) end
    end
end

-- The underside of row six is y=90. The original ant anchor sits 31 px below it.
local function roofAt(x)
    if not room or x<7 or x>=room.width-7 then return false end
    local col=1+math.floor(x/30)
    return room.roof:sub(col,col)=="#" and not solid(x,105) and not blocked(x,121)
end

local function crawl(a,d,vx)
    if a.rising then
        a.y=math.max(121,a.y-8)
        if a.y==121 then a.rising=nil a.roof=tick end
    elseif math.abs(d)<10 or a.flash==2 or tick-a.roof>=90 then
        a.roof,a.aim,a.release=nil,nil,tick
    elseif a.aim then
        antAim(a,d,vx)
    elseif math.abs(d)<120 and tick>=a.ready and clearRay(a.x,a.y-15,p.x,p.y-15) then
        a.aim=tick
    else
        local x=a.x+a.face*3
        if roofAt(x) then a.x=x
        else a.roof,a.release=nil,tick end
    end
end

local function leapLane(a)
    for x=a.x,a.x+64*a.face,4*a.face do
        if not solid(x,a.y) or blocked(x,a.y-28) or blocked(x,a.y) then return false end
    end
    return true
end

local function dodge(a,d)
    if a.flash~=2 or a.dodged or not a.ground or a.crouch or math.abs(d)<110 then return false end
    if roofAt(a.x) then
        a.dodged,a.rising,a.aim=true,true,nil
        a.ground=false
        a.ready=tick+18
        return true
    end
    if not leapLane(a) then return false end
    a.dodged,a.dodging,a.aim=true,true,nil
    a.vy=-8
    a.ready=tick+45
    return true
end

-- ant.cpp ANT_RUNNING closes long gaps by jumping when the lane is free.
-- Keep the same trajectory as an evasive jump but leave dodge available.
local function approachLeap(a,d)
    if a.flash==2 or a.dodging or not a.ground or a.crouch or a.aim or a.pouncing or a.jumping
        or math.abs(d)<180 or math.abs(p.y-a.y)>=10 or tick<(a.ready or 0) then return false end
    for _,other in ipairs(enemies) do
        if other~=a and math.abs(other.x-a.x)<30 and math.abs(other.y-a.y)<20 then return false end
    end
    if not leapLane(a) then return false end
    a.leaping,a.vy=true,-8
    return true
end

local function pursueAnt(a,d,vx)
    if a.leaping or approachLeap(a,d) then
        move(a,a.face*4)
        vertical(a)
        if a.ground then a.leaping=nil end
        return
    end
    a.vy=a.vy or 0
    if a.dodging or dodge(a,d) then
        if a.rising then return end
        move(a,a.face*4)
        vertical(a)
        if a.ground then a.dodging=false a.nextPounce=tick+30 end
        return
    end
    if antAim(a,d,vx) then return end
    if a.crouch then
        if tick<a.crouch then return end
        a.crouch=nil
        a.pouncing=true
        a.vy=-5
        cue(enemyVoice,105,"aslash01")
    elseif not a.pouncing and canPounce(a,d) then
        a.crouch=tick+10
        return
    end
    if a.pouncing then
        -- 20 pixels per original 15 Hz tick. Sweep the width of thin gates.
        for i=1,5 do
            if blocked(a.x+2*a.face,a.y) then break end
            a.x=a.x+2*a.face
        end
    elseif math.abs(d)>12 then
        local dx=a.face*2
        local x=a.x+dx
        if not blocked(x,a.y) then
            a.x=x
        elseif a.ground and (station or sector==2) then
            -- Only clear a one- or two-tile step with a floor to land on.
            for rise=15,30,15 do
                local top=a.y-rise
                if not blocked(x,top) and solid(x+a.face*6,top) then
                    local apex=top-6
                    if not blocked(a.x,apex) and not blocked(x,apex) then
                        a.vy=rise==15 and -7 or -9
                        a.jumping=true
                    end
                    break
                end
            end
        end
    end
    vertical(a)
    if a.ground then
        if a.pouncing or a.jumping then
            a.pouncing=nil
            a.nextPounce=tick+30
        end
        a.jumping=false
    end
end

-- The linked sensor only needs its first activation. After release the
-- ant completes the drop even if the player leaves the activation area.
local function dropAnt(a)
    if a.trigger then
        local t=a.trigger
        if triggered(t) then
            a.trigger=nil
            a.release=tick
            a.vy=0
        end
    elseif a.release then
        if tick-a.release>=2 then
            vertical(a)
            if a.ground then
                a.release=nil
                a.landedAt=tick
                a.ready=tick+30
                a.nextPounce=tick+30
            end
        end
    elseif tick-a.landedAt>=8 then
        a.landedAt=nil
    end
end

local function antFrame(a)
    if a.rising then return 72 end
    if a.roof then
        if a.aim then return 83+math.floor((tick-a.aim)/2) end
        return 73+math.floor((tick-a.roof)/2)%10
    end
    if a.trigger then return 65 end
    if a.release then return tick-a.release<2 and 66 or 67 end
    if a.landedAt then return 68+math.floor((tick-a.landedAt)/2) end
    if a.aim then return 58+math.min(6,math.floor((tick-a.aim)/2)) end
    if a.dodging or a.leaping then return 56 end
    if a.crouch then return 57 end
    if a.jumping or a.pouncing then return 56 end
    return a.walkSince and 37+stride(a) or 37
end

local idleFrames={11,51,52,53,54,55}
local function bodyFrame()
    if station and station.dest then return 12 end
    if not p.ground then return p.vy>0 and 47 or 12 end
    if p.walkSince then return 1+stride(p) end
    local elapsed=tick-(p.stillSince or 0)
    if p.landed then
        if elapsed<6 then return 48+math.floor(elapsed/2) end
        elapsed=elapsed-6
    end
    return idleFrames[1+math.floor(elapsed/2)%6]
end

local function contactHit(a)
    if p.immune>0 or a.flying or antFrame(a)~=56 then return false end
    local dx,dy=a.x-p.x,a.y-p.y
    if math.abs(dx)>46 or math.abs(dy)>30 then return false end
    if not clearRay(a.x,a.y-14,p.x,p.y-14) then return false end
    return Melee.intersects(p,a,bodyFrame())
end

local function torsoOrigin()
    return p.x+(p.face<0 and 4 or 0),p.y+torsoOffsets[bodyFrame()]
end

local function muzzlePosition(gun)
    local x,y=torsoOrigin()
    local offsets=gun.large and largeMuzzle or smallMuzzle
    local i=(p.frame-13)*2
    return x+offsets[i+1],y-offsets[i+2]
end

-- guns.lsp starts at 15. cop.cpp multiplies by 6/5 before each of six
-- physics ticks. Split each tick over two 30 Hz frames without rounding.
local autoTravel={}
local speed=15
for i=1,6 do
    speed=math.floor(speed*6/5)
    autoTravel[i]=speed/2
end

-- Ladder bounds use the same foot position as vertical movement.
local function climbLadder(direction,jump,dx)
    if not room or not room.ladders then return false end
    local ladder=p.ladder
    if ladder and (jump or dx~=0 or math.abs(p.x-ladder.x)>ladder.radius) then
        p.ladder=nil
        if jump then p.vy=-10 end
        return false
    end
    if not ladder and direction~=0 and not jump and dx==0 then
        for _,candidate in ipairs(room.ladders) do
            local inside=math.abs(p.x-candidate.x)<=candidate.radius
                and p.y>=candidate.top and p.y<=candidate.bottom
            if inside and ((direction<0 and p.y>candidate.top)
                or (direction>0 and p.y<candidate.bottom)) then
                -- Centre on the rails so a side exit reaches the adjacent deck.
                if direction<0 or p.y<=candidate.top+2 then
                    while p.x~=candidate.x do
                        local step=p.x<candidate.x and 1 or -1
                        if blocked(p.x+step,p.y) then break end
                        p.x=p.x+step
                    end
                end
                ladder=candidate
                p.ladder=ladder
                break
            end
        end
    end
    if not ladder then return false end
    p.vy,p.ground=0,false
    for step=1,2 do
        local ny=p.y+direction
        if ny<ladder.top or ny>ladder.bottom or blocked(p.x,ny) then break end
        p.y=ny
    end
    -- Stay on the top rung until the player steps sideways or jumps.
    if p.y==ladder.bottom and direction>0 then
        p.ladder=nil
        p.ground=blocked(p.x,p.y+1)
    end
    return true
end

local function update()
    tick=tick+1
    p.immune=math.max(0,p.immune-1)
    p.cool=p.cool-1
    local wasGrounded,wasWalking,oldX=p.ground,p.walkSince,p.x
    if room and health then
        health.notice=math.max(0,health.notice-1)
        collectHeart(health)
    end
    local riding=station and stationUpdate()
    local dx=held(pd.kButtonRight)-held(pd.kButtonLeft)
    local climbing=false
    if not riding then
        recoil()
        local jump=pd.buttonJustPressed(pd.kButtonB)
        climbing=climbLadder(held(pd.kButtonDown)-held(pd.kButtonUp),jump,dx)
        if dx~=0 then p.face=dx end
        move(p,dx*4)
        if boss then p.x=math.min(p.x,215) end
        if not climbing then
            if jump and p.ground then p.vy=-10 cue(playerVoice,310) end
            vertical(p,room and room.springs)
        end
        if room and room.pushers then
            for _,zone in ipairs(room.pushers) do
                if p.x>=zone.left and p.x<=zone.right and p.y>=zone.top and p.y<=zone.bottom then
                    local step=zone.speed<0 and -1 or 1
                    for pixel=1,math.abs(zone.speed) do
                        if blocked(p.x+step,p.y) then break end
                        p.x=p.x+step
                    end
                    break
                end
            end
        end
        if station then pushFields(station) end
    end
    p.walkSince=not riding and p.ground and oldX~=p.x and (wasWalking or tick) or nil
    if riding or p.walkSince or not p.ground then
        p.landed=false
    elseif not wasGrounded or wasWalking then
        p.stillSince=tick
        p.landed=not wasGrounded
    end
    if room and room.hazards then
        for _,area in ipairs(room.hazards) do
            if p.x+6>=area.left and p.x-6<=area.right and p.y>=area.top and p.y-28<=area.bottom then
                damage(nil,nil,nil,area.damage)
                if p.hp==0 then return end
            end
        end
    end
    if room then
        for _,x in ipairs(room.strips) do
            if math.abs(p.x-x)<17 and p.y>171 then
                damage(p.x<x and -1 or 1)
                if p.hp==0 then return end
            end
        end
    end
    if sector==2 then
        for _,pack in ipairs(supplies) do
            if not p.taken[pack.id] and math.abs(p.x-pack.x)<16 and math.abs(p.y-pack.y)<32 then
                local gun=weapons[pack.id]
                giveAmmo(pack.id,pack.count)
                p.taken[pack.id],p.packNotice=true,tick+45
                p.message=gun.name.." +"..pack.count
                local sound=sample("ammo01")
                if sound then sound:play(1) end
            end
        end
    end
    local previewSwap=levelPreview and p.grenades+p.missiles+p.firebombs>0
    if not climbing and not riding and not landing() and pd.buttonJustPressed(pd.kButtonUp)
        and (previewSwap or (not levelPreview and not pd.isCrankDocked())) then swap() end
    local angle
    if pd.isCrankDocked() then
        local aimUp=previewSwap and 0 or held(pd.kButtonUp)
        angle=(p.face==1 and 0 or 180)+p.face*45*(aimUp-held(pd.kButtonDown))
    else
        angle=crankAngle(pd.getCrankPosition())
    end
    p.frame=13+math.floor(angle/15+0.5)%24
    p.ax,p.ay=math.cos(math.rad(angle)),-math.sin(math.rad(angle))
    if held(pd.kButtonA)==0 then p.waitRelease=nil end
    if held(pd.kButtonA)==1 and not p.waitRelease and p.cool<=0 then
        local gun=weapons[weapon]
        local mx,my=muzzlePosition(gun)
        Effects.muzzle(mx,my)
        if gun.ammo then
            launchRound(gun,mx,my,angle,p.x-oldX)
        else
            for _,offset in ipairs(gun.angles) do
                local theta=math.rad(angle+offset)
                shots[#shots+1]={x=p.x,y=p.y-19,
                    muzzleX=mx,muzzleY=my,
                    age=gun.automatic and 0 or nil,dx=4*math.cos(theta),dy=-4*math.sin(theta),
                    rail=gun.pierces,remaining=gun.range}
            end
            fireSound(gun.sound)
        end
        local delay=gun.cooldown
        local reserve=station or p
        if reserve.ammo and gun.automatic then
            -- cop.cpp laser_ufun uses 3 or 5 ticks at 15 Hz.
            if reserve.ammo>0 then reserve.ammo=reserve.ammo-1 else delay=10 end
        end
        p.cool,p.reload=delay,delay
    end
    if #p.rounds>0 then stepRounds() end
    if state=="MISSION CLEAR" then p.rounds={} return end
    if boss then
        attack()
        if state~="play" then return end
    end
    for i=#shots,1,-1 do
        local b=shots[i]
        local travel=b.rail and 32 or 16
        local lead=0
        if b.muzzleX then
            -- Sweep all three barrels before the first flight step.
            lead=math.ceil(math.max(math.abs(b.muzzleX-b.x),math.abs(b.muzzleY-b.y))/3)
        end
        if b.age then
            b.lastX,b.lastY=b.muzzleX or b.x,b.muzzleY or b.y
            travel=autoTravel[1+math.floor(b.age/2)] or 0
            b.age=b.age+1
            if travel==0 then b.hit=true end
        end
        for step=1-lead,math.ceil(travel/4) do
            if step<=0 then
                b.x=b.muzzleX+(b.muzzleX-p.x)*step/lead
                b.y=b.muzzleY+(b.muzzleY-p.y+19)*step/lead
            else
                if b.remaining then
                    if b.remaining<=0 then b.hit=true break end
                    b.remaining=b.remaining-4
                end
                local scale=math.min(1,travel/4-step+1)
                b.x,b.y=b.x+b.dx*scale,b.y+b.dy*scale
            end
            if solid(b.x,b.y) then
                Effects.impact(b.x,b.y)
                b.hit=true
                break
            end
            if nodes and hitNode(b) then b.hit=true break end
            if math.abs(b.x-p.x)>360 then b.hit=true break end
            if boss and b.x>=263 and b.y>=101 then
                b.hit=true
                Effects.impact(b.x,b.y)
                hitWarden(b.rail and 4 or 1)
                if state=="MISSION CLEAR" then return end
                break
            end
            for j=#enemies,1,-1 do
                local a=enemies[j]
                if not a.trigger and not a.sleeping and math.abs(b.x-a.x)<17 and b.y<a.y and b.y>=a.y-28
                    and clearRay(b.x,b.y,a.x,b.y) then
                    hitEnemy(j,b.rail and enemyHealth*5 or 5,b.dx)
                    if not b.rail then b.hit=true break end
                end
            end
            if b.hit then break end
        end
        b.muzzleX,b.muzzleY=nil,nil
        if b.hit then table.remove(shots,i) end
    end
    stepHostileShots()
    if p.hp==0 then return end
    local vx=p.x-oldX
    for _,a in ipairs(enemies) do
        local d=p.x-a.x
        if not a.flying and not a.aim and not a.dodging and not a.leaping and not a.crouch and not a.pouncing then a.face=d>0 and 1 or -1 end
        a.flash=math.max(0,(a.flash or 0)-1)
        local oldX=a.x
        if a.sleeping then wakeFlyer(a)
        elseif a.rising or a.roof then crawl(a,d,vx)
        elseif a.trigger or a.release or a.landedAt then dropAnt(a)
        elseif (a.green and a.wake) or a.aim or a.dodging or a.leaping or a.crouch or a.pouncing or a.jumping or (math.abs(d)<255 and (not station or math.abs(a.y-p.y)<70)) then
            if a.flying then
                updateFlyer(a,d,vx)
            else
                pursueAnt(a,d,vx)
            end
            if contactHit(a) then
                damage(p.x<a.x and -1 or 1,0,0,antDive.damage)
                if p.hp==0 then return end
            end
        end
        a.walkSince=not a.flying and not a.jumping and not a.pouncing and a.x~=oldX and (a.walkSince or tick) or nil
    end
    if state=="play" and not boss and p.x>=exitX and (not room or not room.exitHeight or (p.ground and p.y==room.exitHeight)) and (not nodes or #nodes==0) and #enemies==0 and (not station or p.y<=upper and station.enabled) then
        if levelPreview and not levelPreview.testBay and (levelPreview.stage or 0)<#previewRooms then
            levelPreview.stage=(levelPreview.stage or 0)+1
            levelPreview.gear,levelPreview.entryHealth=inventory(),p.hp
            restartPreview()
            return
        end
        state="SECTOR CLEAR"
        if levelPreview then Score.select("victory") else unlock(sector+1,inventory()) end
        cue(worldVoice,880)
    end
end
local function drawDefeat()
    -- The rest of the world pauses, but the pieces finish their arcs.
    for _,piece in ipairs(p.parts) do
        if not piece.rest then
            if solid(piece.x+piece.dx,piece.y) then piece.dx=0 end
            piece.x=piece.x+piece.dx
            piece.vy=math.min(7,piece.vy+1)
            local step=piece.vy<0 and -1 or 1
            for i=1,math.abs(piece.vy) do
                if solid(piece.x,piece.y+step) then
                    piece.rest=step>0
                    piece.vy=0
                    break
                end
                piece.y=piece.y+step
            end
            piece.frame=(math.floor(p.fallAge/2)+piece.phase)%4
        end
        debris:getImage(piece.first+piece.frame):draw(piece.x-12,piece.y-22)
    end
    p.fallAge=p.fallAge+1
end

local function actor(id,a)
    frames:getImage(id):draw(a.x-32,a.y-46,a.face==-1 and g.kImageFlippedX or g.kImageUnflipped)
end
local function label(s,x,y)
    g.setImageDrawMode(g.kDrawModeFillWhite)
    g.drawText(s,x,y)
    g.setImageDrawMode(g.kDrawModeCopy)
end
local function drawBoss()
    if boss.hp==0 then label("VAULT SECURED",220,100) return end
    local pose=1
    if boss.clock>=20 and boss.clock<44 then pose=2+math.floor((boss.clock-20)/6) end
    warden:getImage(pose):draw(243,81,g.kImageFlippedX)
    if boss.flash>0 then g.drawRect(255,90,120,74) end
    g.drawRect(224,55,154,10)
    g.fillRect(226,57,math.ceil(150*boss.hp/60),6)
    if not boss.open then
        g.fillRect(261,98,2,66)
        local y=boss.low and 154 or 115
        for x=26,254,12 do g.fillRect(x,y,4,1) end
    end
    for _,b in ipairs(boss.bolts) do
        g.drawRect(b.x-6,b.y-6,13,13)
            g.fillRect(b.x-3,b.y-3,7,7)
    end
end

local function drawFields(s,camera)
    local phase=s.quiet and 0 or math.floor(tick/4)
    for _,node in ipairs(serviceCircuit) do
        local item=s.circuit[node.id]
        if node.x and item.active and node.x+4>=camera and node.x-4<camera+400 then
            local x,y=node.x,node.y
            g.fillRect(x-4,y-2,9,3)
            g.fillRect(x-4,item.bottom-1,9,2)
            local last=x
            while y<item.bottom do
                local bottom=math.min(y+4,item.bottom)
                local nextX=x+((y+phase+node.id)%5)-2
                g.drawLine(last,y,nextX,bottom)
                g.drawLine(last+1,y,nextX+1,bottom)
                y,last=bottom,nextX
            end
        end
    end
end

local function drawStation(camera)
    local s=station
    drawFields(s,camera)
    for y=upper,lower-10,10 do g.drawRect(shaft-8,y,16,2) end
    if s.dest then g.fillRect(shaft-15,p.y,30,3) end
    if s.door<105 then
        local h=105-s.door
        g.fillRect(gate,75,12,h)
        g.setColor(g.kColorBlack)
        for y=77,75+h-6,8 do g.fillRect(gate+2,y,8,4) end
        g.setColor(g.kColorWhite)
    end
    label("LIFT",shaft-18,upper-55)
    label("LIFT",shaft+20,lower-45)
    for i,pack in ipairs(serviceAmmo) do
        if not s.packs[i] then ammoIcon:draw(pack.x-ammoAnchor.x,(s.packY[i] or pack.y)-ammoAnchor.y) end
    end
    g.drawRect(switch-10,lower-32,20,32)
    local blink=pd.getReduceFlashing() and 0 or (tick//2)%2
    switches:getImage((s.enabled and 3 or 1)+blink):draw(switch-7,lower-(s.enabled and 16 or 28))
    label(s.enabled and "ON" or "POWER",switch-30,lower-55)
end

local function stationHint()
    local s=station
    if s.dest then return "Service lift" end
    if landing() then return p.y==upper and "Down  /  Descend" or "Up  /  Return to corridor" end
    if s.notice>0 then return s.message end
    if p.y>upper+80 then
        if s.enabled then return "<<  Return to the lift" end
        if p.ground and p.y==lower and math.abs(p.x-switch)<23 then return "Down  /  Restore power" end
        return "Find the power switch  >>"
    end
    if p.x>1070 and not s.enabled then return "Gate locked   /   Take the lift down" end
    if p.x>1150 and p.x<1320 and s.enabled then return "Gate open  >>" end
end

-- Draw only on pause. The system menu covers the right half of this image.
local pauseImage=g.image.new(400,240,g.kColorBlack)
function pd.gameWillPause()
    g.pushContext(pauseImage)
    g.setDrawOffset(0,0)
    g.clear(g.kColorBlack)
    g.setColor(g.kColorWhite)
    if state=="intro" then
        label("Opening story",10,12)
        label("A or B   Skip",10,50)
        label("Up on title screen",10,94)
        label("to replay",10,116)
        g.popContext()
        pd.setMenuImage(pauseImage)
        return
    end
    local index=state=="title" and selection or sector
    label(levelPreview and "LEVEL 02 PREVIEW" or string.format("SECTOR  %02d / %02d",index,last),10,6)
    label(room and state~="title" and room.name or names[index],10,28)
    g.fillRect(10,52,178,1)
    if state=="title" then
        label("Sector select",10,76)
        label("Left / Right   Browse",10,108)
        label("A   Play",10,132)
        label("B   Flip crank aim",10,156)
        label("Up   Story",10,180)
        label(unlocked.." unlocked",10,207)
    else
        local width=room and room.width or boss and 400 or station and 2010 or sector==2 and 1860 or 870
        local height=station and 450 or 240
        local function X(x) return 14+math.floor(169*x/width) end
        local function Y(y) return 63+math.floor(90*y/height) end
        local function line(left,y,right)
            g.fillRect(X(left),Y(y),math.max(1,X(right)-X(left)),2)
        end
        if room or boss then
            line(0,boss and 165 or 180,width)
            if room and room.ladders then
                for _,ladder in ipairs(room.ladders) do g.drawRect(X(ladder.x)-1,Y(ladder.top),3,Y(ladder.bottom)-Y(ladder.top)+1) end
            end
            if room and room.springs then
                for _,pad in ipairs(room.springs) do
                    local x,y=X((pad.left+pad.right)//2),Y(pad.y)-2
                    g.drawLine(x-3,y,x,y-4)
                    g.drawLine(x,y-4,x+3,y)
                end
            end
            if room and room.pushers then
                for _,zone in ipairs(room.pushers) do
                    local x,y=X((zone.left+zone.right)//2),Y(zone.bottom)-4
                    local tip=x+(zone.speed>0 and 3 or -3)
                    g.drawLine(x,y-3,tip,y)
                    g.drawLine(tip,y,x,y+3)
                end
            end
            if room and room.hazards then
                for _,area in ipairs(room.hazards) do
                    for x=X(area.left),X(area.right),2 do
                        g.drawLine(x,Y(area.top)-3,x,Y(area.bottom))
                    end
                end
            end
            if room and room.platforms then
                for _,platform in ipairs(room.platforms) do line(platform.left,platform.y,platform.right) end
            end
        else
            local rows=maps[sector]
            for y=2,#rows do
                for x=1,#rows[y] do
                    if rows[y]:sub(x,x)=="#" and rows[y-1]:sub(x,x)=="." then
                        line((x-1)*30,(y-1)*15,x*30)
                    end
                end
            end
        end
        if sector==2 then
            for _,pack in ipairs(supplies) do
                if not p.taken[pack.id] then g.drawRect(X(pack.x)-3,Y(pack.y)-6,7,5) end
            end
        end
        if station then
            g.drawRect(X(shaft)-2,Y(upper),5,Y(lower)-Y(upper))
            if not station.enabled then g.drawRect(X(switch)-3,Y(lower)-9,7,7) end
            for _,node in ipairs(serviceCircuit) do
                if node.x and station.circuit[node.id].active then
                    g.fillRect(X(node.x)-1,Y(node.y),2,math.max(2,Y(upper)-Y(node.y)))
                end
            end
            for i,pack in ipairs(serviceAmmo) do
                if not station.packs[i] then g.drawRect(X(pack.x)-2,Y(station.packY[i] or pack.y)-2,5,5) end
            end
        end
        if health then
            for i,h in ipairs(health.items) do
                if not health.collected[i] then
                    g.fillRect(X(h.x)-3,Y(h.y)-1,7,2)
                    g.fillRect(X(h.x)-1,Y(h.y)-3,2,7)
                end
            end
        end
        if nodes then
            for _,x in ipairs(nodes) do g.drawRect(X(x)-2,Y(108),5,Y(180)-Y(108)) end
        end
        if room then
            for _,x in ipairs(room.strips) do g.fillRect(X(x)-3,Y(180)-4,7,4) end
        end
        local target=X(boss and 320 or exitX)
        local base=Y(room and room.exitHeight or (boss or station) and 165 or 180)
        g.fillRect(target,base-14,2,14)
        g.drawRect(target,base-14,8,6)
        local px,py=X(p.x),Y(p.y)-4
        if levelPreview then
            levelPreview.drawLocator(px,py)
            levelPreview.drawLocator(16,177)
        else
            g.setColor(g.kColorBlack)
            g.fillRect(px-5,py-12,11,12)
            g.setColor(g.kColorWhite)
            for i=0,4 do g.fillRect(px-4+i,py-7+i,9-2*i,1) end
            g.fillRect(px-1,py-2,3,3)
            for i=0,4 do g.fillRect(12+i,175+i,9-2*i,1) end
        end
        g.fillRect(10,162,178,1)
        label("You",27,168)
        g.fillRect(91,172,2,13)
        g.drawRect(91,172,8,6)
        label(boss and "Warden" or "Exit",105,168)
        local goal
        if state~="play" then goal=state
        elseif station and not station.enabled then goal="Power below  >>"
        elseif boss then goal="Warden  "..boss.hp.." / 60"
        elseif nodes and #nodes>0 then goal="Gates left  "..#nodes
        elseif #enemies>0 then goal="Hostiles  "..#enemies
        else goal="Reach the exit" end
        if levelPreview and levelPreview.testBay then
            label("^ Spring    > Belt",10,190)
            label("Stripes   Damage",10,212)
        else label(goal,10,203) end
    end
    g.popContext()
    pd.setMenuImage(pauseImage)
end

local function introFrame()
    -- Scroll one physical pixel per frame. The original smoke advances every 120 ms.
    local y=240-intro.age
    if y<=-intro.height or pd.buttonJustPressed(pd.kButtonA) or pd.buttonJustPressed(pd.kButtonB) then
        showTitle()
        return
    end
    g.setDrawOffset(0,0)
    if intro.age==-logoFrames then
        local logo=sample("logo09")
        if logo then logo:play(1) end
    elseif intro.age==0 then
        stopOpeningAudio()
        local ambience=sample("ambcave1")
        if ambience then
            ambience:setVolume(0.18)
            ambience:play(0)
        end
    end
    if intro.age<0 then
        g.clear(g.kColorBlack)
        local elapsed=logoFrames+intro.age
        local alpha=math.min(1,0.125+0.875*elapsed/fadeFrames,(-intro.age-1)/fadeFrames)
        if intro.quiet or alpha>=1 then
            intro.logo:draw(40,79)
        elseif alpha>0 then
            intro.logo:drawFaded(40,79,alpha,g.image.kDitherTypeBayer8x8)
        end
        intro.age=intro.age+1
        return
    end
    intro.back:draw(0,0)
    local frame=intro.quiet and 1 or 1+math.floor(intro.age*5/18)%5
    intro.smoke:getImage(frame):draw(38,17)
    intro.story:draw(16,y)
    intro.age=intro.age+1
end

local function soundFrame()
    local available=sample("zap2")
    if pd.buttonJustPressed(pd.kButtonB) then soundOptions=false end
    if available and (pd.buttonJustPressed(pd.kButtonLeft) or pd.buttonJustPressed(pd.kButtonRight)) then
        originalShots=not originalShots
        saveControls()
    end
    if pd.buttonJustPressed(pd.kButtonA) then fireSound("auto") end
    g.setDrawOffset(0,0)
    g.clear(g.kColorBlack)
    label("WEAPON SOUNDS",20,20)
    label("AUTO and ant fire",20,62)
    if available then
        label(originalShots and "< Original >" or "< Enhanced >",20,90)
    else
        label("Enhanced",20,90)
        label("Original sample not installed",20,120)
    end
    if settingsSaveFailed then label("Settings not saved",20,160) end
    label("A  Preview",20,204)
    label("B  Back",300,204)
end

local function titleFrame()
    if not soundOptions and pd.buttonJustPressed(pd.kButtonDown) then soundOptions=true end
    if soundOptions then soundFrame() return end
    if pd.buttonJustPressed(pd.kButtonUp) then showIntro() return end
    if pd.buttonJustPressed(pd.kButtonB) then toggleGrip() end
    if pd.buttonJustPressed(pd.kButtonLeft) then selection=selection>1 and selection-1 or unlocked end
    if pd.buttonJustPressed(pd.kButtonRight) then selection=selection%unlocked+1 end
    g.setDrawOffset(0,0)
    g.clear(g.kColorBlack)
    title:draw(0,0)
    label("Up  Story",12,172)
    label("Down  Sound",254,172)
    label(frontRight and "Aim right: crank toward you" or "Aim right: crank away from you",8,200)
    label("B  Flip",322,200)
    if settingsSaveFailed then label("Settings not saved",8,5) end
    label(string.format("< %02d / %02d >",selection,last),8,220)
    label(names[selection],128,220)
    label("A  Play",322,220)
    if pd.buttonJustPressed(pd.kButtonA) then
        sector=selection
        startSector()
    end
end

function pd.update()
    Score.update()
    if state=="intro" then introFrame() return end
    if state=="title" then titleFrame() return end
    Effects.step(solid)
    if state=="play" and levelPreview and not levelPreview.stage and not levelPreview.testBay and p.ground and not p.ladder and p.x<28
        and pd.buttonJustPressed(pd.kButtonDown) then
        levelPreview.testBay=true
        restartPreview()
        return
    end
    if state=="play" then update()
    elseif levelPreview and state=="SECTOR CLEAR" then
        levelPreview.endFrames=(levelPreview.endFrames or 0)+1
        if levelPreview.endFrames>=60 then levelPreview.leave(true) return end
    elseif pd.buttonJustPressed(pd.kButtonB) then
        if state=="SECTOR CLEAR" then sector=sector+1
        elseif state=="MISSION CLEAR" then showTitle() return end
        if levelPreview then restartPreview() else startSector() end
        p.frame,p.ax,p.ay=13,1,0
        for _,a in ipairs(enemies) do a.flash=0 end
    end
    local camera=boss and 0 or math.max(0,math.min(nodes and 470 or 1460,p.x-158))
    if room then
        if room.width<400 then camera=math.floor((room.width-400)/2)
        else
            -- Keep the rear ambush in view while crossing the second gate.
            local rear=ambushX and math.max(0,150-math.max(0,math.abs(p.x-ambushX)-50)/2) or 0
            camera=math.min(room.width-400,math.max(0,math.floor(p.x-158-rear)))
        end
    end
    local scroll=station and math.min(210,math.max(0,p.y-180)) or 0
    if scroll>0 then camera=math.min(1610,math.max(0,p.x-158)) end
    g.setDrawOffset(-camera,-scroll)
    if room and room.width<400 then g.clear(g.kColorBlack) end
    if backdrop then
        -- Cancel the world offset and apply the original level's scroll rate.
        local x=math.max(0,math.floor(camera))
        local y=math.floor(scroll)
        backdrop:draw(x-math.floor((x*layer.xm+layer.xp)/layer.xd),
                      y-math.floor((y*layer.ym+layer.yp)/layer.yd))
    end
    if levelPreview then
        local offset=((levelPreview.stage or 0)*73+(levelPreview.testBay and 210 or 0))%420
        local left=((camera+offset)//420)*420-offset
        for x=left,camera+399,420 do levelPreview.steel:draw(x,0) end
        -- The preview collision lane runs from y=90 to y=179.
        g.setColor(g.kColorBlack)
        g.fillRect(0,88,room.width,4)
        g.fillRect(0,179,room.width,4)
        g.setColor(g.kColorWhite)
        g.drawLine(0,89,room.width-1,89)
        g.drawLine(0,180,room.width-1,180)
        for _,platform in ipairs(room.platforms or {}) do
            local w=platform.right-platform.left+1
            g.setColor(g.kColorBlack)
            g.fillRect(platform.left-1,platform.y-1,w+2,6)
            g.setColor(g.kColorWhite)
            g.drawRect(platform.left,platform.y,w,4)
        end
        for _,ladder in ipairs(room.ladders or {}) do
            for _,side in ipairs({-5,5}) do
                g.drawLine(ladder.x+side,ladder.top,ladder.x+side,ladder.bottom)
            end
            for y=ladder.top,ladder.bottom,6 do g.drawLine(ladder.x-5,y,ladder.x+5,y) end
        end
        for _,spring in ipairs(room.springs or {}) do
            for x=spring.left,spring.right-6,6 do
                g.drawLine(x,spring.y,x+3,spring.y-5)
                g.drawLine(x+3,spring.y-5,x+6,spring.y)
            end
        end
        for _,belt in ipairs(room.pushers or {}) do
            for x=belt.left,belt.right-4,8 do
                local tip=belt.speed>0 and x+4 or x
                local tail=belt.speed>0 and x or x+4
                g.drawLine(tail,belt.bottom-6,tip,belt.bottom-3)
                g.drawLine(tip,belt.bottom-3,tail,belt.bottom)
            end
        end
    else foreground:draw(0,0) end
    Effects.light(p,shots,boss,station)
    if health then
        for i,h in ipairs(health.items) do
            if not health.collected[i] then heart:draw(h.x-heartAnchor.x,h.y-heartAnchor.y) end
        end
    end
    if sector==2 then
        for _,pack in ipairs(supplies) do
            if not p.taken[pack.id] then pack.art:draw(pack.x-pack.w//2,pack.y-pack.h+1) end
        end
    end
    Effects.draw(flies)
    g.setColor(g.kColorWhite)
    for _,a in ipairs(enemies) do
        if a.flash==0 and math.abs(a.x-camera-200)<235 then
            if a.flying then
                local flip=a.face==-1 and g.kImageFlippedX or g.kImageUnflipped
                if a.green then
                    green:getImage(flyerFrame(a)):draw(a.x-20,a.y-79,flip)
                else
                    flies:getImage(flyerFrame(a)):draw(a.x-24,a.y-39,flip)
                end
            else
                actor(antFrame(a),a)
            end
        end
    end
    for _,b in ipairs(hostileShots) do
        if b.rocket then
            rockets:getImage(b.rocket):draw(b.x-9,b.y-9)
        else
            g.setColor(g.kColorBlack)
            g.fillRect(b.x-3,b.y-3,7,7)
            g.setColor(g.kColorWhite)
            g.drawLine(b.lastX,b.lastY,b.x,b.y)
            g.drawRect(b.x-2,b.y-2,5,5)
        end
    end
    if station then
        local hatch=station.hatch
        trapArt:getImage(hatch.frame):draw(hatch.node.x-10,hatch.node.y-16)
    end
    if p.parts then
        drawDefeat()
    elseif p.hitTick and tick-p.hitTick<8 then
        actor(p.reaction,p)
    elseif p.quiet or p.immune%4<2 then
        actor(bodyFrame(),p)
        local pose=weapons[weapon].pose
        local torso=pose and guns:getImage(pose+p.frame-12) or frames:getImage(p.frame)
        local x,y=torsoOrigin()
        torso:draw(x-32,y-46)
    end
    for _,b in ipairs(shots) do
        if b.age then
            g.drawLine(b.lastX,b.lastY,b.x,b.y)
        else
            local radius=b.remaining and 1 or 2
            g.fillRect(b.x-radius,b.y-1,2*radius+1,3)
        end
        if b.rail then
            for t=1,5 do g.fillRect(b.x-t*b.dx,b.y-t*b.dy,3,2) end
        end
    end
    for _,b in ipairs(p.rounds) do
        if b.kind=="missiles" then
            missiles:getImage(b.frame):draw(b.x-10,b.y-10)
        elseif b.kind=="grenades" then
            grenadeFrames:getImage(1+(b.frame+math.floor((b.age-1)/2))%8):draw(b.x-8,b.y-8)
        end
    end
    if not p.parts then g.drawRect(p.x+p.ax*40-3,p.y-22+p.ay*40,6,6) end
    if station then drawStation(camera) end
    if room and room.hazards then
        for _,area in ipairs(room.hazards) do
            g.setColor(g.kColorBlack)
            g.fillRect(area.left,area.top,area.right-area.left+1,area.bottom-area.top+1)
            g.setColor(g.kColorWhite)
            for x=area.left,area.right,6 do
                g.drawLine(x,area.top,math.min(x+3,area.right),math.min(area.top+3,area.bottom))
            end
        end
    end
    if room then
        for _,x in ipairs(room.strips) do
            g.fillRect(x-13,178,27,3)
            for offset=-12,12,6 do
                for j=0,2 do g.fillRect(x+offset-j,171+j*2,1+j*2,3) end
            end
        end
    end
    if nodes then drawGrid() end
    if boss then drawBoss() else label("EXIT",exitX-10,room and room.exitHeight and room.exitHeight-24 or 124) end
    g.setDrawOffset(0,0)
    g.setColor(g.kColorBlack)
    g.fillRect(0,0,400,27)
    g.fillRect(0,210,400,30)
    local ammo=(station or p).ammo
    local count=ammo and weapons[weapon].automatic and (" "..ammo) or ""
    if weapons[weapon].ammo then count=" "..p[weapons[weapon].ammo] end
    label((levelPreview and "02" or string.format("%02d",sector)).."  /  "..weapons[weapon].name..count,9,4)
    label(boss and "WARDEN" or "HOSTILES  "..#enemies,278,4)
    g.setColor(g.kColorWhite)
    if p.cool>0 then
        g.fillRect(10,24,math.ceil(108*p.cool/p.reload),2)
    end
    for i=1,5 do
        local x=132+i*16
        local remaining=p.hp-(i-1)*20
        g.drawRect(x,8,12,10)
        if remaining>0 then g.fillRect(x+1,9,math.min(10,math.ceil(remaining/2)),8) end
    end
    label(tostring(p.hp),230,4)
    if state=="play" then
        local hint=pd.isCrankDocked() and "Menu: Swap weapon" or "Up: Swap weapon"
        if tick<100 and sector==2 then hint="Checkpoint   /   Relay hall" end
        if room then
            hint=health and health.notice>0 and health.message or room.name
            for _,x in ipairs(room.strips) do
                if x>p.x-12 and x<p.x+110 then hint="B  Jump over spikes" end
            end
        end
        if boss then
            hint=boss.open and "Shield down   /   Fire!" or
                (boss.low and "Low shot   /   Jump over it" or "High shot   /   Stay grounded")
        elseif nodes and #nodes>0 and (not room or nodes[1]-p.x<150) then
            local dist=nodes[1]-p.x
            if dist<60 then hint="Step left to the floor marker"
            elseif dist<=78 then hint=pd.isCrankDocked() and "Face right   /   Hold Up + A" or "Aim at the overhead square"
            else hint="Shoot the nodes above each gate" end
        elseif #enemies==0 then hint="Sector secure. Reach the exit  >>"
        elseif tick<100 and sector==1 then hint="A  Fire      B  Jump      Crank  Aim"
        elseif p.x>=exitX then hint="Clear remaining hostiles  <<" end
        if levelPreview and levelPreview.testBay then
            if p.x<130 then hint="Up / Down  Climb     B  Jump off"
            elseif p.x<220 then hint="Spring pad    Move sideways in the air"
            elseif p.x<325 then hint="Arrows push right    Walk left to resist"
            elseif p.x<411 then hint="Striped floor hurts    B  Jump across"
            elseif p.x<534 then hint="Spring right to the upper walkway"
            elseif p.x<700 then hint="B  Jump the gap or take the lower path"
            elseif p.x<=725 then hint="Down at the ladder to descend"
            else hint="Exit ahead    Return to start" end
        elseif levelPreview and levelPreview.stage then
            if room.gates and nodes and #nodes>0 then hint="Climb to the deck and shoot the switch"
            elseif room.exitHeight and p.y>room.exitHeight and p.x>355 then hint="Climb the ladder to the exit"
            else hint=room.name.."    >>" end
        elseif levelPreview and p.x<28 then hint="Down  Enter movement test" end
        if p.packNotice and tick<p.packNotice then hint=p.message end
        label(station and stationHint() or hint,12,215)
    else
        local action=state=="SECTOR CLEAR" and names[sector+1] or
            state=="MISSION CLEAR" and "Sector select" or "Retry sector"
        if levelPreview and state=="SECTOR CLEAR" then
            g.setColor(g.kColorBlack)
            g.fillRect(45,76,310,94)
            g.setColor(g.kColorWhite)
            g.drawRect(45,76,310,94)
            label(levelPreview.testBay and "Movement test complete" or "Demo complete",100,91)
            label("Returning to start screen",97,131)
        else label(state.."    B  "..action,12,215) end
        if saveFailed then label("Save failed",12,32) end
    end
end

Runner={}
local pd,g=playdate,playdate.graphics
local cues={}
for name,volume in pairs({auto=0.24,rail=0.25,hostile=0.17,swap=0.17,scatter=0.21}) do
    local sound=assert(pd.sound.sampleplayer.new("weapons/"..name))
    sound:setVolume(volume)
    cues[name]=sound
end
local platformArt=assert(g.imagetable.new("platform"))
local weapons={"grenades","missiles","firebombs"}
local labels={grenades="GREN",missiles="RKT",firebombs="FIRE"}
local poses={grenades=24,missiles=48,firebombs=72}
local packs={grenades=assert(g.image.new("grenade-pack")),missiles=assert(g.image.new("rocket-pack")),
    firebombs=assert(g.image.new("firebomb-pack"))}
local weaponArt=assert(g.imagetable.new("guns"))
local rockets=assert(g.imagetable.new("missiles"))

function Runner.weapon(p)
    if p.equipped then return labels[p.equipped].." "..p[p.equipped] end
    return "AUTO "..p.ammo
end

function Runner.swap(p)
    local nextSlot=not p.equipped
    for _,key in ipairs(weapons) do
        if nextSlot and p[key]>0 then p.equipped=key return end
        if p.equipped==key then nextSlot=true end
    end
    p.equipped=nil
end
local grenades=assert(g.imagetable.new("grenades"))
local heart=assert(g.image.new("heart"))
local ammo=assert(g.image.new("ammo"))
local sprites=assert(g.imagetable.new("actors"))
local consoles=assert(g.imagetable.new("misc"))
local doorsArt=assert(g.imagetable.new("door"))
local pads=assert(g.imagetable.new("teleport"))
local panels=assert(g.imagetable.new("sect"))
local effects=assert(g.imagetable.new("effects"))
local function terrainHit(x,y)
    if x<0 or y<0 or x>=3000 or y>=1800 then return true end
    local id=collisionCells[y//15+1][x//30+1]
    return (collisionShapes[id][y%15+1] & (1<<(x%30)))~=0
end

local cells={}
for _,w in ipairs(panelsData) do
    for row=(w.y-w.h+1)//15,w.y//15 do
        for col=w.left//30,(w.left+w.w-1)//30 do
            local key=row*100+col
            cells[key]=cells[key] or {}
            table.insert(cells[key],w)
        end
    end
end
local function wall(p,x,y)
    local list=cells[(y//15)*100+x//30]
    if not list then return end
    for _,w in ipairs(list) do
        if p.life[w.id]>0 and x>=w.left and x<w.left+w.w and y<=w.y and y>w.y-w.h then return w end
    end
end

local function solid(p,x,y)
    if terrainHit(x,y) or wall(p,x,y) then return true end
    if y>=524 and y<=584 or y>=330 and y<=389 then
        for i=10,14 do if Traps.blocks(p.doors[i],x,y) then return true end end
    elseif y>=720 and y<=734 or y>=1455 and y<=1469 then
        for _,n in ipairs(upperHatches) do
            if n.first and Traps.blocks(p.hatches[n.id],x,y) then return true end
        end
    end
    for _,lift in ipairs(p.lifts) do
        if x>=lift.x and x<lift.x+30 and y>=lift.y-13 and y<=lift.y then return true end
    end
    return false
end

local function blocked(p,x,y)
    for dx=-5,5,5 do
        if solid(p,x+dx,y-1) or solid(p,x+dx,y-14) or solid(p,x+dx,y-27) then return true end
    end
    return false
end

local function readSave()
    local ok,data=pcall(pd.datastore.read,"level01")
    if ok and type(data)=="table" and data.version==1 and type(data.id)=="number" then
        local r=restarts[data.id]
        if r and type(data.x)=="number" and type(data.y)=="number"
            and data.x%1==0 and data.y%1==0 and math.abs(data.x-r.x)<23 and math.abs(data.y-r.y)<34 then
            return data
        end
    end
end

-- Save only scalar state. Source nodes and their links are rebuilt on load.
local function liftPosition(n,at,progress)
    if not progress or progress<=1 then return n[at].y end
    local dest=n[3-at].y
    return dest+math.floor((n[at].y-dest)*(n.steps+1-progress)/n.steps)
end

local function machinery(p,data,restore)
    local function field(key,value,lo,hi)
        if not restore then data[key]=value return value end
        local v=data[key]
        if lo then
            if type(v)=="number" and v%1==0 and v>=lo and v<=hi then return v end
        elseif type(v)=="boolean" then return v end
        return value
    end
    local function circuit(states,prefix)
        for id,item in pairs(states) do
            local n=item.node
            local key=prefix..id
            item.active=field(key,item.active)
            item.remaining=field(key.."time",item.remaining,0,n.delay or n.pulse or 0)
            item.phase=field(key.."phase",item.phase,0,n.toggle and 4 or 3)
            if n.first then
                item.frame=field(key.."frame",item.frame,n.first,n.first+(n.frames or 7)-1)
            end
        end
    end
    for _,n in ipairs(actors) do
        if n.vx then
            local a=p.state.objects[n.id]
            local key="rock"..n.id
            local y=field(key.."y",a.y,0,1799)
            local vy=field(key.."vy",a.vy,-64,64)
            local spin=field(key.."spin",a.spin,0,11)
            if restore and not Hazards.solid(a.x,y) then
                a.y,a.vy,a.spin,a.frame=y,vy,spin,1+spin//3
            end
        end
    end
    circuit(p.doors,"door")
    circuit(p.hatches,"hatch")
    circuit(p.state.controls,"control")
    p.floorOn=field("floorOn",p.floorOn)
    p.floorGate.active=field("floorGate",p.floorGate.active)
    p.floorGate.remaining=field("floorTime",p.floorGate.remaining,0,floorDelay)
    for _,lift in ipairs(p.lifts) do
        local n=lift.node
        local key="lift"..n.id
        lift.at=field(key,lift.at,1,2)
        lift.progress=field(key.."progress",lift.progress,-1,n.steps)
        lift.disabled=field(key.."off",lift.disabled)
        for i=1,2 do lift.sensors[i]=field(key.."sensor"..i,lift.sensors[i]) end
        lift.y=liftPosition(n,lift.at,lift.progress)
    end
end

function Runner.new(doors,hatches,resume,state)
    local p={hp=100,immune=0,ammo=0,grenades=0,missiles=0,firebombs=0,owned={},rounds={},items={},state=state,x=START.x,y=START.y,face=1,vy=0,tick=0,doors=doors,hatches=hatches,
        fragments={},life={},portalFrames={},floorGate={remaining=0,active=false},falling={},shots={},bursts={},cool=0,angle=0,body=11}
    for _,n in ipairs(supplies) do
        p.items[n.id]={x=n.x,y=n.y,active=not n.linked and (not n.source or n.source==0)}
    end
    p.lifts={}
    for _,n in ipairs(platforms) do
        table.insert(p.lifts,{x=n[1].x,y=n[1].y,node=n,at=1,sensors={}})
    end
    for _,w in ipairs(panelsData) do p.life[w.id]=w.hp end
    local saved=resume and readSave()
    if saved and not blocked(p,saved.x,saved.y) and blocked(p,saved.x,saved.y+1) then
        p.x,p.y,p.ground=saved.x,saved.y,true
        for _,w in ipairs(panelsData) do
            local value=saved["wall"..w.id]
            if type(value)=="number" and value%1==0 and value>=0 and value<=w.hp then
                p.life[w.id]=value
            end
        end
        for i=8,9 do
            if saved["switch"..i]==true then doors[i].active,doors[i].phase=true,2 end
        end
        machinery(p,saved,true)
        if type(saved.ammo)=="number" and saved.ammo%1==0 and saved.ammo>=0 and saved.ammo<=999 then
            p.ammo=saved.ammo
        end
        for _,key in ipairs(weapons) do
            local count=saved[key]
            if type(count)=="number" and count>=0 and count<=999 and count%1==0 then
                p[key],p.owned[key]=count,true
                if count>0 and key==saved.equipped then p.equipped=key end
            end
        end
        for _,n in ipairs(supplies) do
            local item=p.items[n.id]
            item.taken=saved["item"..n.id]==true
            local height=saved["dropY"..n.id]
            if n.linked and type(height)=="number" and height%1==0 and height>=n.y and height<1800 then
                item.active,item.y=true,height
            end
        end
        for id,a in pairs(state.objects) do
            local hp=saved["actor"..id]
            if type(hp)=="number" and hp%1==0 and hp>=0 and hp<=a.hp then a.hp=hp end
        end
        p.notice,p.untilTick="Station "..saved.id.." restored",60
    end
    Encounter.new(p,p.notice and saved or nil)
    return p
end

-- doors.lsp uses two blast sizes. Queue destroyed neighbours once,
-- including the panels released by the opening death sensor.
local function damageWall(p,w,amount)
    if p.life[w.id]==0 then return end
    p.life[w.id]=math.max(0,p.life[w.id]-amount)
    if p.life[w.id]==0 then table.insert(p.falling,w) end
end

local function explode(p)
    local w=table.remove(p.falling,1)
    if not w then return end
    local big=w.first>=16
    local radius,power=big and 110 or 50,big and 120 or 60
    local x,y=w.x+(big and 0 or 15),w.y-(big and 15 or 7)
    table.insert(p.bursts,{x=x,y=y,age=0})
    for _,part in ipairs(panelsData) do
        if part.locked==-w.id then
            damageWall(p,part,part.hp)
        elseif not part.locked and p.life[part.id]>0 then
            local dx=math.abs(part.x-x)
            local dy=math.min(math.abs(part.y-y),math.abs(part.y-y-part.h))
            local d=math.max(dx,dy)+math.ceil(math.min(dx,dy)/2)
            if d<radius then damageWall(p,part,math.floor(power*(radius-d)/radius)) end
        end
    end
end

function Runner.damage(p,amount,sourceX)
    if p.immune>0 or p.done or p.travel or p.hp<=0 then return end
    local loss=math.floor(amount*3/4)
    if loss<=0 then return end
    p.hp=math.max(0,p.hp-loss)
    p.immune=32
    if sourceX and p.x~=sourceX and p.hp>0 then
        local direction=p.x>sourceX and 1 or -1
        for step=1,math.min(6,loss) do
            if blocked(p,p.x+direction,p.y) then break end
            p.x=p.x+direction
        end
    end
end

function Runner.incoming(p,x,y)
    if solid(p,math.floor(x),math.floor(y)) then return true end
    if math.abs(x-p.x)<=6 and y<p.y and y>p.y-28 then
        Runner.damage(p,5)
        return true
    end
    return false
end

-- Launch velocities from bolder_ai in duong.lsp.
local debris={{-4,-8},{4,-9},{2,-5},{-3,-5},{-1,2}}
local function damageActor(p,n,a,damage)
    if damage<=0 or a.hp<=0 or (n.delay and a.frame==1) then return end
    a.hp=math.max(0,a.hp-damage)
    if a.hp>0 then return end
    table.insert(p.bursts,{x=a.x,y=a.y-15,age=0})
    if n.delay then return end
    for _,v in ipairs(debris) do
        table.insert(p.fragments,{x=a.x,y=a.y,vx=v[1],vy=v[2],age=0})
    end
end

local function hitActor(p,x,y)
    for _,a in ipairs(p.ants) do
        if a.hp>0 and math.abs(a.x-x)<10 and y<a.y and y>a.y-26 then
            Encounter.hit(p,a,5)
            return true
        end
    end
    for _,n in ipairs(actors) do
        local a=p.state.objects[n.id]
        if a.hp>0 and math.abs(a.x-x)<(n.delay and 16 or 20) and y<=a.y and y>a.y-(n.delay and 30 or 40) then
            damageActor(p,n,a,5)
            return true
        end
    end
end

local function radialDamage(p,b,a,radius,power)
    local dx,dy=math.abs(a.x-b.x),math.min(math.abs(a.y-b.y),math.abs(a.y-28-b.y))
    local d=math.max(dx,dy)+math.ceil(math.min(dx,dy)/2)
    if d>=radius then return 0 end
    local steps=math.ceil(math.max(dx,math.abs(a.y-14-b.y)))
    for i=1,steps-1 do
        local x=math.floor(b.x+(a.x-b.x)*i/steps)
        local y=math.floor(b.y+(a.y-14-b.y)*i/steps)
        if solid(p,x,y) then return 0 end
    end
    return math.floor((radius-d)*power/radius)
end

local function blast(p,b)
    local radius=b.kind=="firebombs" and 60 or 40
    local power=b.kind=="fragment" and 15 or b.kind=="firebombs" and 40 or b.kind=="missiles" and 50 or 36
    if b.kind~="firebombs" and b.kind~="fragment" then cues.scatter:play(1) end
    table.insert(p.bursts,{x=b.x,y=b.y,age=0})
    if b.kind=="fragment" then
        local damage=radialDamage(p,b,p,radius,power)
        if damage>=2 then Runner.damage(p,damage,b.x) end
    end
    for _,a in ipairs(p.ants) do Encounter.hit(p,a,radialDamage(p,b,a,radius,power)) end
    for _,n in ipairs(actors) do
        local a=p.state.objects[n.id]
        damageActor(p,n,a,radialDamage(p,b,a,radius,power))
    end
end

local function stepFragments(p)
    for i=#p.fragments,1,-1 do
        local b=p.fragments[i]
        b.vy,b.age=b.vy+1,b.age+1
        local sx=b.vx<0 and -1 or 1
        for j=1,math.abs(b.vx) do
            if solid(p,b.x+sx,b.y) then b.vx=-b.vx break end
            b.x=b.x+sx
        end
        local sy=b.vy<0 and -1 or 1
        for j=1,math.abs(b.vy) do
            if solid(p,b.x,b.y+sy) then
                if sy>0 then
                    table.remove(p.fragments,i)
                    b.kind="fragment"
                    blast(p,b)
                else b.vy=-b.vy end
                break
            end
            b.y=b.y+sy
        end
        if b.age>=90 and p.fragments[i]==b then table.remove(p.fragments,i) end
    end
end

local function lock(p)
    local target,distance=nil,math.huge
    for _,a in ipairs(p.ants) do
        local dx,dy=math.abs(a.x-p.x),math.abs(a.y-p.y)
        if a.hp>0 and dx<160 and dy<130 and dx*dx+dy*dy<distance then
            target,distance=a,dx*dx+dy*dy
        end
    end
    if target then
        local steps=math.max(1,math.ceil(math.sqrt(distance)/3))
        for i=1,steps do
            if solid(p,math.floor(p.x+(target.x-p.x)*i/steps),math.floor(p.y-19+(target.y-p.y+4)*i/steps)) then return end
        end
    end
    return target
end

local function advanceFire(p,b)
    if b.age%2==0 then
        blast(p,b)
        if b.age>=6 and math.abs(b.dx)<0.001 then return true end
        if b.grounded then
            b.dx=b.dx<0 and math.min(0,b.dx+2) or math.max(0,b.dx-2)
        else b.dy=b.dy+b.age*50/256 end
    end
    local steps=math.ceil(math.max(1,math.abs(b.dx),math.abs(b.dy)))
    for i=1,steps do
        b.x=b.x+b.dx/steps
        local x=math.floor(b.x)
        if solid(p,x,math.floor(b.y)) then return true end
        local y=b.y+b.dy/steps
        if solid(p,x,math.floor(y)) then
            b.grounded=b.dy>0
            b.dy=0
        else
            b.y=y
            if b.grounded and not solid(p,x,math.floor(y)+1) then b.grounded=false end
        end
    end
    return b.age>=39
end

local function shoot(p,fire)
    if not fire then p.waitRelease=false end
    if p.waitRelease then fire=false end
    p.cool=p.cool-1
    if fire and p.cool<=0 then
        local rad=math.rad(p.angle)
        if p.equipped then
            local key=p.equipped
            cues[key=="missiles" and "rail" or key=="grenades" and "swap" or "scatter"]:play(1)
            local b={x=p.x,y=p.y-19,dx=10*math.cos(rad),dy=p.vy-10*math.sin(rad),age=0,kind=key}
            if key=="missiles" then b.speed,b.angle,b.target=5,p.angle,lock(p) end
            table.insert(p.rounds,b)
            p.cool,p[key]=12,p[key]-1
            if p[key]==0 then p.equipped=p.missiles>0 and "missiles" or p.grenades>0 and "grenades" or nil end
        else
            cues.auto:play(1)
            table.insert(p.shots,{x=p.x,y=p.y-19,dx=math.cos(rad),dy=-math.sin(rad),age=0,speed=15})
            p.cool=p.ammo>0 and 6 or 10
            p.ammo=math.max(0,p.ammo-1)
        end
    end
    for i=#p.rounds,1,-1 do
        local b=p.rounds[i]
        if b.kind=="firebombs" then
            if advanceFire(p,b) then table.remove(p.rounds,i) end
            b.age=b.age+1
        else
            if b.age%2==0 then
                if b.kind=="missiles" then
                    local a=b.target
                    if a and a.hp>0 then
                        local goal=math.deg(math.atan(b.y-a.y+15,a.x-b.x))
                        local turn=(goal-b.angle+180)%360-180
                        if math.abs(turn)>=5 then b.angle=(b.angle+math.max(-23,math.min(23,turn)))%360 end
                    end
                    b.speed=math.min(15,b.speed+2)
                    local theta=math.rad(b.angle)
                    b.dx,b.dy=math.cos(theta)*b.speed/2,-math.sin(theta)*b.speed/2
                else b.dy=b.dy+b.age*50/256 end
            end
            b.age=b.age+1
            local steps=math.ceil(math.max(1,math.abs(b.dx),math.abs(b.dy)))
            for j=1,steps do
                local x,y=b.x+b.dx/steps,b.y+b.dy/steps
                local ix,iy=math.floor(x),math.floor(y)
                local hit=solid(p,ix,iy)
                if not hit then
                    for _,a in ipairs(p.ants) do
                        if a.hp>0 and math.abs(a.x-x)<9 and y<a.y and y>a.y-26 then hit=true break end
                    end
                end
                if hit or b.age>=120 then
                    local part=wall(p,ix,iy)
                    if part and not part.locked then damageWall(p,part,36) end
                    blast(p,b)
                    table.remove(p.rounds,i)
                    break
                end
                b.x,b.y=x,y
            end
        end
    end
    for i=#p.shots,1,-1 do
        local b=p.shots[i]
        b.px,b.py=b.x,b.y
        if b.age%2==0 then b.speed=math.floor(b.speed*6/5) end
        b.age=b.age+1
        local steps=math.ceil(b.speed/2)
        for j=1,steps do
            b.x,b.y=b.x+b.dx*b.speed/(2*steps),b.y+b.dy*b.speed/(2*steps)
            local x,y=math.floor(b.x),math.floor(b.y)
            local part=wall(p,x,y)
            if part and not part.locked then damageWall(p,part,5) end
            if part or solid(p,x,y) or hitActor(p,x,y) then b.age=12 break end
        end
        if b.age>=12 then table.remove(p.shots,i) end
    end
end

local function sense(n,p,active)
    local dx,dy=math.abs(n.x-p.x),math.abs(n.y-p.y)
    if active then return dx<=n.offX and dy<=n.offY end
    return dx<n.rx and dy<n.ry
end

local function platformStep(p,lift)
    local n=lift.node
    for i=1,2 do lift.sensors[i]=sense(n[i],p,lift.sensors[i]) end
    if n.inhibit then lift.disabled=sense(n.inhibit,p,lift.disabled) end
    if lift.disabled then return end
    local riding=p.x>=lift.x-5 and p.x<lift.x+35 and p.y==lift.y-13 and p.ground
    if not lift.progress then
        if lift.sensors[3-lift.at] or (riding and p.action) then lift.progress=-1 end
        return
    end
    lift.progress=lift.progress+1
    if lift.progress<=1 then return end
    local dest=n[3-lift.at].y
    local nextY=liftPosition(n,lift.at,lift.progress)
    local prev=lift.y
    if riding and nextY~=prev then
        local direction=nextY>prev and 1 or -1
        for height=prev+direction,nextY,direction do
            lift.y=height
            if blocked(p,p.x,height-13) then
                lift.y=prev
                lift.progress=lift.progress-1
                return
            end
        end
        p.y=nextY-13
    end
    lift.y=nextY
    if lift.y==dest then lift.at,lift.progress=3-lift.at,nil end
end

local function travel(p,action)
    p.portal=nil
    for id,n in pairs(portals) do
        local dx,dy=math.abs(p.x-n.x),math.abs(p.y-n.y)
        if not n.pad and p.tick%2==0 then
            local to=portals[n.dest]
            local near=dx<100 and dy<80 or math.abs(p.x-to.x)<100 and math.abs(p.y-to.y)<80
            p.portalFrames[id]=math.min(5,math.max(1,(p.portalFrames[id] or 1)+(near and 1 or -1)))
        end
        if dx<20 and dy<30 then p.portal=id end
    end
    if action and p.portal and not p.travel then
        local n=portals[p.portal]
        p.travel=n
        p.time=n.pad and 31 or 1
    end
    if p.travel then
        local n=p.travel
        p.time=p.time-1
        if p.time==0 then n=portals[n.dest] p.travel=nil end
        p.x,p.y,p.vy,p.ground=n.x,n.y-(n.pad and 16 or 0),0,false
        return true
    end
    p.exit=math.abs(p.x-NEXT_LEVEL.x)<24 and math.abs(p.y-NEXT_LEVEL.y)<35
    if action and p.exit then p.done=true end
end

local function collect(p)
    local drop=sense(pickupSensor,p,false)
    for _,n in ipairs(supplies) do
        local a=p.items[n.id]
        if not a.taken then
            if (n.linked and drop) or (n.source==241 and p.life[246]==0) then a.active=true end
            if a.active then
                if n.linked and not terrainHit(a.x,a.y+1) then a.y=a.y+1 end
                if math.abs(p.x-a.x)<15 and p.y>=a.y-11 and p.y<=a.y+40 then
                    local key=n.grenades and "grenades" or n.missiles and "missiles" or n.firebombs and "firebombs"
                    if key then
                        if not p.owned[key] then
                            p.equipped,p.owned[key]=key,true
                            p.waitRelease=pd.buttonIsPressed(pd.kButtonA)
                        end
                        p[key]=math.min(999,p[key]+n[key])
                        a.taken=true
                    elseif n.ammo>0 then
                        p.ammo=math.min(999,p.ammo+n.ammo)
                        a.taken=true
                    elseif p.hp<100 then
                        p.hp=math.min(100,p.hp+15)
                        a.taken=true
                    end
                end
            end
        end
    end
end

function Runner.step(p,dx,jump,action,fire,angle)
    if p.done or p.hp==0 then return end
    p.immune=math.max(0,p.immune-1)
    p.tick=p.tick+1
    if travel(p,action) then return end
    p.action=p.action or action
    if p.tick%2==0 then
        p.floorOn=sense(floorSensor,p,p.floorOn)
        Traps.delay(p.floorGate,p.floorOn,floorDelay)
        for _,w in ipairs(panelsData) do
            if w.locked==204 and p.floorGate.active or w.locked==161 and p.hatches[161].active then
                damageWall(p,w,w.hp)
            end
        end
        for _,lift in ipairs(p.lifts) do platformStep(p,lift) end
        p.action=false
    end
    if dx~=0 then p.face=dx end
    if jump and p.ground then p.vy,p.ground=-10,false end
    local old=p.x
    if dx~=0 then
        for i=1,4 do
            local nx=p.x+dx
            if not blocked(p,nx,p.y) then p.x=nx
            elseif p.ground and not blocked(p,nx,p.y-1) then p.x,p.y=nx,p.y-1
            elseif p.ground and not blocked(p,nx,p.y-2) then p.x,p.y=nx,p.y-2
            elseif p.ground and not blocked(p,nx,p.y-3) then p.x,p.y=nx,p.y-3
            else break end
        end
    end
    p.vy=math.min(9,p.vy+1)
    local dy=p.vy<0 and -1 or 1
    p.ground=false
    for i=1,math.abs(p.vy) do
        if blocked(p,p.x,p.y+dy) then p.vy,p.ground=0,dy>0 break end
        p.y=p.y+dy
    end
    p.body=not p.ground and (p.vy>0 and 47 or 12) or (old~=p.x and 1+(p.tick//2)%10 or 11)
    p.angle=angle or (p.face==1 and 0 or 180)
    collect(p)
    Encounter.step(p,solid)
    for _,n in ipairs(actors) do
        if n.vx then
            local a=p.state.objects[n.id]
            if a.hp>0 and p.state.controls[n.source].active then
                local damage=radialDamage(p,a,p,19,30)
                if damage>=2 then Runner.damage(p,damage,a.x) end
            end
        end
    end
    p.near=nil
    for i,r in ipairs(restarts) do
        if p.ground and math.abs(p.x-r.x)<23 and math.abs(p.y-r.y)<34 then p.near=i end
    end
    if action and p.near and p.tick>=(p.stationFlashUntil or 0) and #p.falling==0 then
        local snapshot={version=1,id=p.near,x=p.x,y=p.y}
        machinery(p,snapshot,false)
        snapshot.ammo=p.ammo
        snapshot.equipped=p.equipped
        for key in pairs(p.owned) do snapshot[key]=p[key] end
        for _,group in ipairs(p.spawns) do
            for i=1,group.total do
                local hp=group[i]
                if hp then snapshot["ant"..group.n.id.."_"..i]=hp end
            end
        end
        for _,n in ipairs(supplies) do
            local item=p.items[n.id]
            if item.taken then
                snapshot["item"..n.id]=true
            elseif n.linked and item.active then
                snapshot["dropY"..n.id]=item.y
            end
        end
        for id,a in pairs(p.state.objects) do snapshot["actor"..id]=a.hp end
        for id,hp in pairs(p.life) do snapshot["wall"..id]=hp end
        for i=8,9 do snapshot["switch"..i]=p.doors[i].active end
        local ok,written=pcall(pd.datastore.write,snapshot,"level01")
        local data=ok and written~=false and readSave()
        local verified=data~=nil and data~=false
        for key,value in pairs(snapshot) do
            if not verified or data[key]~=value then verified=false break end
        end
        if verified then
            for key in pairs(data) do
                if snapshot[key]==nil then verified=false break end
            end
        end
        p.notice=verified
            and "Station "..data.id.." secured" or "Save failed"
        p.untilTick=p.tick+60
        p.stationFlashUntil,p.stationFlashId=p.tick+6,p.near
    end
    for i=#p.bursts,1,-1 do
        local e=p.bursts[i]
        e.age=e.age+1
        if e.age>=14 then table.remove(p.bursts,i) end
    end
    shoot(p,fire)
    if p.tick%2==0 then
        stepFragments(p)
        explode(p)
    end
end

function Runner.hint(p)
    for _,lift in ipairs(p.lifts) do
        if not lift.disabled and not lift.progress and p.ground and p.y==lift.y-13
            and p.x>=lift.x-5 and p.x<lift.x+35 then return "Down  /  Ride lift" end
    end
    for _,nodes in ipairs({inputs,upperDoors,upperHatches}) do
        for _,n in ipairs(nodes) do
            if n.x and not n.first and not n.rx and math.abs(p.x-n.x)<20 and math.abs(p.y-n.y)<30 then
                return "Down  /  Switch"
            end
        end
    end
    if p.grenades+p.missiles+p.firebombs>0 then return "A  Fire    B  Jump    Up  Swap" end
    return "A  Fire     B  Jump     Down  Use"
end

function Runner.hostile(p)
    if p.tick-(p.lastCue or -10)>=5 then
        cues.hostile:play(1)
        p.lastCue=p.tick
    end
end

local function drawActor(fade,image,x,y,flip)
    if fade>0 and not pd.getReduceFlashing() then
        image:drawFaded(x,y,1-fade/15,g.image.kDitherTypeBayer8x8,flip or g.kImageUnflipped)
    else image:draw(x,y,flip or g.kImageUnflipped) end
end

function Runner.draw(p)
    consoles:getImage(4):draw(NEXT_LEVEL_TOP.x-52,NEXT_LEVEL_TOP.y-67)
    consoles:getImage(5):draw(NEXT_LEVEL.x-52,NEXT_LEVEL.y-67)
    pads:getImage(17+(pd.getReduceFlashing() and 0 or (p.tick//2)%5)):draw(TELE_BEAM.x-24,TELE_BEAM.y-91)
    for _,n in ipairs(supplies) do
        local a=p.items[n.id]
        if a.active and not a.taken and math.abs(a.x-p.x)<240 and math.abs(a.y-p.y)<170 then
            local key=n.grenades and "grenades" or n.missiles and "missiles" or n.firebombs and "firebombs"
            if key then packs[key]:draw(a.x-9,a.y-12)
            elseif n.ammo>0 then ammo:draw(a.x-9,a.y-12) else heart:draw(a.x-8,a.y-13) end
        end
    end
    for id,n in pairs(portals) do
        if n.pad then
            local frame=p.travel==n and 2+(30-p.time)//2 or 1
            if pd.getReduceFlashing() then frame=1 end
            pads:getImage(frame):draw(n.x-24,n.y-91)
        else
            doorsArt:getImage(p.portalFrames[id] or 1):draw(n.x-30,n.y-41)
        end
    end
    for _,lift in ipairs(p.lifts) do
        local frame=(lift.disabled or pd.getReduceFlashing()) and 1 or 1+(p.tick//2)%2
        platformArt:getImage(frame):draw(lift.x-16,lift.y-15)
    end
    for i,r in ipairs(restarts) do
        local frame=p.stationFlashId==i and p.tick<p.stationFlashUntil and 3 or 1+(p.tick//6)%2
        consoles:getImage(frame):draw(r.x-53,r.y-67)
    end
    for _,w in ipairs(panelsData) do
        local hp=p.life[w.id]
        if hp>0 and math.abs(w.x-p.x)<300 and math.abs(w.y-p.y)<180 then
            local frame=w.first+math.max(0,(25-hp)*3//25)
            panels:getImage(frame):draw(w.left-(92-w.w)//2,w.y-45)
        end
    end
    Encounter.draw(p,effects)
    for _,b in ipairs(p.rounds) do
        if b.kind=="grenades" then grenades:getImage(1+(b.age//2)%8):draw(b.x-8,b.y-8)
        elseif b.kind=="missiles" then rockets:getImage(1+math.floor((b.angle+2)%360*32/360)):draw(b.x-10,b.y-10) end
    end
    if p.immune>0 and not pd.getReduceFlashing() and p.immune%4>=2 then
        g.setImageDrawMode(g.kDrawModeFillWhite)
    end
    -- TELE2 runs fifteen pictures at 15 Hz. Fade both sprite layers together.
    local fade=p.travel and p.travel.pad and (30-p.time)//2 or 0
    drawActor(fade,sprites:getImage(p.body),p.x-32,p.y-46,p.face<0 and g.kImageFlippedX or g.kImageUnflipped)
    local pose=1+math.floor(p.angle/15+0.5)%24
    local torso=p.equipped and weaponArt:getImage(poses[p.equipped]+pose) or sprites:getImage(12+pose)
    drawActor(fade,torso,p.x-32+(p.face<0 and 4 or 0),p.y+torsoOffsets[p.body]-46)
    g.setImageDrawMode(g.kDrawModeCopy)
    g.setColor(g.kColorWhite)
    for _,b in ipairs(p.shots) do g.drawLine(b.px,b.py,b.x,b.y) end
    for _,e in ipairs(p.bursts) do
        local frame=math.max(pd.getReduceFlashing() and 4 or 0,e.age//2)
        effects:getImage(10+frame):draw(e.x-32,e.y-28)
    end
end

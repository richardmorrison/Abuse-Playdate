-- Original placements and trigger links. Movement uses the Lab's 30 Hz grid.
Encounter={}
local g=playdate.graphics
local cracks=assert(g.imagetable.new("ant"))
local bodies=assert(g.imagetable.new("actors"))
function Encounter.new(p,saved)
    p.ants,p.signals,p.spawns={},{},{}
    for id in pairs(antSignals) do p.signals[id]={active=false,remaining=0} end
    for _,n in ipairs(encounters) do
        local group={n=n,total=math.max(1,n.count),spawned=0}
        p.spawns[#p.spawns+1]=group
        if saved then
            for i=1,group.total do
                local hp=saved["ant"..n.id.."_"..i]
                if type(hp)=="number" and hp>=0 and hp<=n.hp then
                    group[i]=hp
                end
            end
        end
    end
end

local function spawn(p,group)
    local n=group.n
    group.spawned=group.spawned+1
    local i=group.spawned
    local hp=group[i] or n.hp
    if hp<=0 then return end
    local a={x=n.x,y=n.y,face=n.face,vy=0,frame=66,wait=20+n.id%26,
        hp=hp,group=group,slot=i}
    if n.count>0 then
        a.x=a.x+20*n.face
        a.dive=5
        a.vy=-3
    end
    p.ants[#p.ants+1]=a
end

local function activate(p)
    for id,n in pairs(antSignals) do
        local s=p.signals[id]
        if n.rx then
            local dx,dy=math.abs(p.x-n.x),math.abs(p.y-n.y)
            if s.active then s.active=dx<=n.offX and dy<=n.offY
            else s.active=dx<n.rx and dy<n.ry end
        elseif n.watch then
            s.active=true
            for _,key in ipairs(n.watch) do
                if p.life[key] and p.life[key]>0 or p.items[key] and not p.items[key].taken then
                    s.active=false
                end
            end
        end
    end
    for id,n in pairs(antSignals) do
        if n.delay then Traps.delay(p.signals[id],p.signals[n.source].active,n.delay) end
    end
    for _,group in ipairs(p.spawns) do
        local n=group.n
        if group.spawned<group.total then
            if group.age then
                group.age=group.age+1
                if group.age%4==0 then spawn(p,group) end
            elseif n.source~=0 and p.signals[n.source].active or n.source==0
                and math.abs(n.x-p.x)<130 and math.abs(n.y-p.y)<80 then
                if n.count==0 then spawn(p,group) else group.age=0 end
            end
        end
    end
end

function Encounter.hit(p,a,amount)
    if a.hp<=0 then return end
    a.hp=math.max(0,a.hp-amount)
    a.group[a.slot]=a.hp
    if a.hp==0 then a.dead=0 end
end

local function clear(p,a,solid)
    local dx,dy=p.x-a.x,p.y-a.y
    local total=math.ceil(math.max(math.abs(dx),math.abs(dy))/4)
    for i=1,total do
        if solid(p,math.floor(a.x+dx*i/total),math.floor(a.y+dy*i/total)-15) then return false end
    end
    return true
end

-- Limit jumps to one or two tiles, with headroom and a landing beyond the lip.
local function climb(p,a,solid)
    if not a.ground or a.dive or a.climbing then return end
    local front=a.x+6*a.face
    for rise=1,30 do
        if not solid(p,front,a.y-rise-1) then
            if rise<4 then return end
            local speed=rise<=15 and 7 or 9
            local apex=a.y-speed*(speed-1)//2
            if not solid(p,front+6*a.face,a.y-rise) then return end
            for x=a.x,front+6*a.face,a.face*3 do
                for y=apex-22,apex,4 do
                    if solid(p,x,y) then return end
                end
            end
            a.climbing,a.vy=true,-speed
            return
        end
    end
end

local function update(p,a,solid)
    local dx,dy=p.x-a.x,p.y-a.y
    if math.abs(dx)>300 or math.abs(dy)>195 then return end
    a.wait=a.wait-1
    local speed=0
    if a.wind then
        a.wind=a.wind-1
        a.frame=57
        if a.wind==0 then a.wind=nil a.dive=10 a.vy=-5 end
    elseif a.aim then
        a.aim=a.aim-1
        a.frame=58+math.floor((13-a.aim)/2)
        if a.aim==0 then
            a.aim=nil
            local dist=math.sqrt(dx*dx+dy*dy)
            if dx*a.face>20 and clear(p,a,solid) then
                Runner.hostile(p)
                local slow=a.group.n.kind==1
                table.insert(p.state.shots,{x=a.x+a.face*15,y=a.y-15,lastX=a.x,lastY=a.y-15,
                    dx=dx/dist,dy=dy/dist,speed=slow and 6 or 15,life=slow and 40 or 6})
            end
            a.wait=60
        end
    elseif not a.dive then
        a.face=dx>0 and 1 or -1
        if a.ground and a.wait<=0 and math.abs(dx)<100 and math.abs(dy)<10 and clear(p,a,solid) then
            a.wind=10
        elseif a.ground and a.wait<=0 and math.abs(dx)>=100 and math.abs(dx)<180
            and math.abs(dy)<100 and clear(p,a,solid) then
            a.aim=14
        elseif math.abs(dx)>12 then speed=2 end
        a.frame=a.ground and (speed==0 and 37 or 37+(p.tick//2)%10) or 67
    end
    local attacking=a.dive~=nil
    if attacking then
        speed=10
        a.frame=56
        a.dive=a.dive-1
        if a.dive==0 then a.dive=nil a.wait=30 end
    end
    for i=1,speed do
        local nx=a.x+a.face
        if solid(p,nx+a.face*5,a.y-15) or solid(p,nx+a.face*5,a.y-4) then
            climb(p,a,solid)
            break
        end
        if solid(p,nx,a.y-1) then
            if not a.ground or solid(p,nx,a.y-4) then break end
            a.y=a.y-3
        end
        a.x=nx
    end
    a.vy=math.min(9,a.vy+1)
    a.ground=false
    local step=a.vy<0 and -1 or 1
    for i=1,math.abs(a.vy) do
        if solid(p,a.x,a.y+step-(step<0 and 22 or 1)) then
            a.ground=step==1
            a.vy=0
            break
        end
        a.y=a.y+step
    end
    if a.climbing then
        if a.ground then a.climbing=nil else a.frame=56 end
    end
    if attacking and p.immune==0 and math.abs(p.x-a.x)<=46 and math.abs(p.y-a.y)<=30
        and clear(p,a,solid) and Melee.intersects(p,a,p.body) then
        Runner.damage(p,antDive.damage)
    end
end

function Encounter.step(p,solid)
    if p.tick%2==0 then activate(p) end
    for i=#p.ants,1,-1 do
        local a=p.ants[i]
        if a.dead then
            a.dead=a.dead+1
            if a.dead>=18 then table.remove(p.ants,i) end
        else update(p,a,solid) end
    end
end

function Encounter.draw(p,effects)
    for _,group in ipairs(p.spawns) do
        local n=group.n
        if n.count>0 and group.spawned<group.total and math.abs(n.x-p.x)<240 and math.abs(n.y-p.y)<165 then
            cracks:getImage(1+(group.age or 0)%4):draw(n.x-21,n.y-32)
        elseif n.mode==15 and group.spawned==0 and group[1]~=0 and math.abs(n.x-p.x)<240 and math.abs(n.y-p.y)<165 then
            bodies:getImage(65):draw(n.x-32,n.y-46)
        end
    end
    for _,a in ipairs(p.ants) do
        if math.abs(a.x-p.x)<240 and math.abs(a.y-p.y)<165 then
            local flip=a.face<0 and g.kImageFlippedX or g.kImageUnflipped
            if a.dead then effects:getImage(1+a.dead//2):draw(a.x-32,a.y-55,flip)
            else bodies:getImage(a.frame):draw(a.x-32,a.y-46,flip) end
        end
    end
end

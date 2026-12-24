-- Coordinates are absolute Level 01 pixels. Call once per 15 Hz object tick.
Hazards={}
function Hazards.solid(x,y)
    local row=terrain[1+math.floor(y/15)]
    if not row or x<0 or x>=3000 then return true end
    local col=1+math.floor(x/30)
    return row:byte(col)==35
end

function Hazards.new()
    local s={controls=Traps.new(inputs),objects={},shots={}}
    for _,n in ipairs(actors) do
        s.objects[n.id]={x=n.x,y=n.y,vx=n.vx,vy=n.vy,hp=n.hp,age=0,
            angle=n.angle,phase=0,frame=1,spin=0}
    end
    return s
end

local function fire(s,a,n)
    local rad=math.rad(a.angle)
    local dx,dy=math.cos(rad),-math.sin(rad)
    s.shots[#s.shots+1]={x=a.x+dx*20,y=a.y-21+dy*22,dx=dx,dy=dy,
        speed=n.ammo==0 and 15 or 6,life=n.ammo==0 and 6 or 40,source=n.id}
end

local function gun(s,a,n,active)
    if a.phase==0 then
        if not active then a.frame=1 return end
        if a.frame==1 then a.phase,a.frame=1,2 else a.phase=3 end
    elseif a.phase==1 then
        if a.frame==2 then a.frame=3 return end
        a.phase,a.angle=3,n.low
    else
        if a.age<=n.delay then a.age=a.age+1 return end
        local old=a.phase
        if old==3 then
            a.angle=math.max(n.low,a.angle-n.speed)
            if a.angle==n.low then a.phase=4 end
        else
            a.angle=math.min(n.high,a.angle+n.speed)
            if a.angle==n.high then a.phase=0 end
        end
        fire(s,a,n)
        a.age=a.phase==old and 1 or 0
        a.frame=4+math.floor((a.angle+3)%360/15)
        return
    end
    a.age=0
    if a.phase==3 then a.frame=4+math.floor((a.angle+3)%360/15) end
end

-- Level 01 boulders have no initial horizontal velocity. Sweep the
-- bottom anchor a pixel at a time against the foreground tile grid.
local function rock(a)
    a.spin=(a.spin+1)%12
    a.frame=1+math.floor(a.spin/3)
    a.vy=a.vy+1
    local step=a.vy<0 and -1 or 1
    for i=1,math.abs(a.vy) do
        if Hazards.solid(a.x,a.y+step) then
            a.vy=a.vy>1 and 2-a.vy or -a.vy
            break
        end
        a.y=a.y+step
    end
end

function Hazards.step(s,x,y,action,hitTest)
    Traps.step(s.controls,x,y,action,inputs)
    for _,n in ipairs(actors) do
        local a=s.objects[n.id]
        local active=s.controls[n.source].active
        if a.hp>0 then
            if n.delay then
                if math.abs(x-a.x)<450 and math.abs(y-a.y)<400 then
                    gun(s,a,n,active)
                else
                    a.frame,a.phase=1,0
                end
            elseif active then rock(a) end
        end
    end
    for i=#s.shots,1,-1 do
        local b=s.shots[i]
        b.lastX,b.lastY=b.x,b.y
        b.speed=math.floor(b.speed*6/5)
        b.life=b.life-1
        for j=1,b.speed do
            b.x,b.y=b.x+b.dx,b.y+b.dy
            if (hitTest and hitTest(b.x,b.y)) or (not hitTest and Hazards.solid(b.x,b.y)) then b.life=0 break end
        end
        if b.life<=0 then table.remove(s.shots,i) end
    end
end

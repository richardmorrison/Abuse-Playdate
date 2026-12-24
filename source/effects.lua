-- World-space visuals only. Defeated enemies leave combat immediately.
Effects = {}
local g=playdate.graphics
local sprites=assert(g.imagetable.new("effects"))
local lights=assert(g.imagetable.new("lights"))
local events={}
local quiet=false
local rumble=playdate.sound.synth.new(playdate.sound.kWaveNoise)
rumble:setVolume(0.08)

function Effects.reset()
    events={}
    quiet=playdate.getReduceFlashing()
end

local function add(kind,x,y,duration,delay)
    if #events>=24 then table.remove(events,1) end
    local e={kind=kind,x=x,y=y,age=-(delay or 0),duration=duration}
    events[#events+1]=e
    return e
end

function Effects.impact(x,y)
    add("spark",x,y,7)
end

function Effects.muzzle(x,y)
    if not quiet then add("muzzle",x,y,2) end
end

function Effects.grenade(x,y)
    add("blast",x,y-12,14)
    if not quiet then add("blast",x-6,y-18,14,4) end
end

function Effects.firebomb(x,y,age)
    if not quiet or age%8==0 then add("blast",x,y,14) end
end

function Effects.rocket(x,y)
    add("blast",x,y,14)
    if not quiet then add("spark",x-4,y+3,7,2) end
end

function Effects.smoke(x,y)
    add("smoke",x,y,10)
end

function Effects.defeat(a,dx)
    if a.flying then
        -- flyer.lsp schedules explosions at offsets of 0, 2 and 4 ticks.
        add("blast",a.x+5,a.y-16,14)
        if not quiet then
            add("blast",a.x-6,a.y-22,14,4)
            add("blast",a.x,a.y-28,14,8)
        end
        rumble:playNote(100,0.6,0.15)
        return
    end
    local e=add("collapse",a.x,a.y,27)
    e.dx=dx<0 and -1 or 1
    e.flip=a.face<0 and g.kImageFlippedX or g.kImageUnflipped
    Effects.impact(a.x,a.y-13)
end

function Effects.vault()
    add("blast",278,133,14)
    if not quiet then
        add("blast",342,109,14,6)
        add("blast",309,143,14,12)
    end
    rumble:playNote(85,0.8,0.32)
end

function Effects.step(solid)
    for i=#events,1,-1 do
        local e=events[i]
        e.age=e.age+1
        if e.kind=="smoke" then
            e.y=e.y-1
        elseif e.kind=="collapse" and e.age<6 then
            local x=e.x+e.dx*2
            if not solid(x,e.y-5) and solid(x,e.y) then e.x=x end
        end
        if e.age>=e.duration then table.remove(events,i) end
    end
end

local function glow(x,y,id)
    -- Keep the dither anchored to the map as the light moves.
    lights:getImage(id):draw(4*math.floor(x/4)-64,4*math.floor(y/4)-64)
end

function Effects.light(p,shots,boss,station)
    glow(p.x,p.y-18,3)
    if station and station.enabled then glow(1910,354,3) end
    if quiet then return end
    for _,b in ipairs(shots) do glow(b.x,b.y,b.rail and 2 or 1) end
    if boss then
        for _,b in ipairs(boss.bolts) do glow(b.x,b.y,2) end
    end
    for _,e in ipairs(events) do
        if e.kind=="blast" and e.age>=0 then
            glow(e.x,e.y,4-math.floor(e.age/4))
        elseif e.kind=="muzzle" then glow(e.x,e.y,2-e.age) end
    end
end

function Effects.draw(flies)
    for _,e in ipairs(events) do
        if e.age>=0 then
            if e.kind=="collapse" then
                sprites:getImage(math.min(9,1+math.floor(e.age/2))):draw(e.x-32,e.y-55,e.flip)
            elseif e.kind=="smoke" then
                flies:getImage(19+math.floor(e.age/2)):draw(e.x-24,e.y-39)
            elseif e.kind=="blast" then
                local frame=math.floor(e.age/2)
                if quiet then frame=math.max(4,frame) end
                sprites:getImage(10+frame):draw(e.x-32,e.y-28)
            elseif e.kind=="spark" then
                sprites:getImage(17+e.age):draw(e.x-32,e.y-28)
            end
        end
    end
end

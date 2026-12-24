import "level"
import "traps"
import "hazards"
local pd,g=playdate,playdate.graphics
pd.display.setRefreshRate(15)
local guns=assert(g.imagetable.new("gun2"))
local rocks=assert(g.imagetable.new("bold"))
local switches=assert(g.imagetable.new("switches"))
local doors=assert(g.imagetable.new("doors"))
local hatches=assert(g.imagetable.new("trapdoors"))
local stops={
    {"Spray battery",1465,888,75},{"Crossfire",1025,1100,-64},
    {"Gun switch",736,1094,-25},{"Boulders",2340,284,-34},
    {"Paired switches",525,366},{"Timed doors",1625,562},
    {"Hatch switch",1905,705},{"Shaft",1695,1460},
    {"Start",START.x,START.y},{"Exit",NEXT_LEVEL.x,NEXT_LEVEL.y}
}
local index,x,y,state,doorState,hatchState
local chunks={}
local function reset()
    state=Hazards.new()
    doorState=Traps.new(upperDoors)
    hatchState=Traps.new(upperHatches)
end
local function jump(i)
    index=i
    x,y=stops[i][2],stops[i][3]
end
reset()
jump(1)
local menu=pd.getSystemMenu()
menu:addMenuItem("Reset triggers",reset)
menu:addMenuItem("Previous room",function() jump((index-2)%#stops+1) end)

local function clamp(v,max) return math.max(0,math.min(v,max)) end
local function held(k) return pd.buttonIsPressed(k) and 1 or 0 end
local function drawTerrain(cx,cy)
    local left,right=cx//600,(cx+399)//600
    local top,bottom=cy//450,(cy+239)//450
    for key in pairs(chunks) do
        if key%5<left or key%5>right or key//5<top or key//5>bottom then chunks[key]=nil end
    end
    for j=top,bottom do
        for i=left,right do
            local key=5*j+i
            if not chunks[key] then chunks[key]=assert(g.image.new("room"..i.."_"..j)) end
            chunks[key]:draw(i*600,j*450)
        end
    end
end
local function drawNodes(nodes,states)
    for _,n in ipairs(nodes) do
        local a=states[n.id]
        if n.frames then doors:getImage(a.frame-14):draw(n.x-10,n.y-60)
        elseif n.first then hatches:getImage(a.frame):draw(n.x-10,n.y-16)
        elseif n.x and not n.rx then
            switches:getImage(a.active and 3 or 1):draw(n.x-7,n.y-11)
        end
    end
end
function pd.update()
    if pd.buttonJustPressed(pd.kButtonA) then jump(index%#stops+1) end
    x=clamp(x+8*(held(pd.kButtonRight)-held(pd.kButtonLeft)),2999)
    y=clamp(y+8*(held(pd.kButtonDown)-held(pd.kButtonUp)),1799)
    local action=pd.buttonIsPressed(pd.kButtonB)
    Hazards.step(state,x,y,action)
    Traps.step(doorState,x,y,action,upperDoors)
    Traps.step(hatchState,x,y,action,upperHatches)
    local cx,cy=clamp(x-200,2600),clamp(y-120+(stops[index][4] or 0),1560)
    g.setDrawOffset(-cx,-cy)
    drawTerrain(cx,cy)
    for i,pos in ipairs(restarts) do
        g.setColor(g.kColorBlack)
        g.fillRect(pos.x-14,pos.y-22,28,21)
        g.setColor(g.kColorWhite)
        g.drawRect(pos.x-14,pos.y-22,28,21)
        g.setImageDrawMode(g.kDrawModeFillWhite)
        g.drawText("R"..i,pos.x-10,pos.y-21)
        g.setImageDrawMode(g.kDrawModeCopy)
    end
    drawNodes(inputs,state.controls)
    drawNodes(upperDoors,doorState)
    drawNodes(upperHatches,hatchState)
    for _,n in ipairs(actors) do
        local a=state.objects[n.id]
        if n.delay then guns:getImage(a.frame):draw(a.x-19,a.y-31)
        else rocks:getImage(a.frame):draw(a.x-25,a.y-43) end
    end
    for _,b in ipairs(state.shots) do
        g.setColor(g.kColorBlack)
        g.setLineWidth(4)
        g.drawLine(b.lastX,b.lastY,b.x,b.y)
        g.setColor(g.kColorWhite)
        g.setLineWidth(2)
        g.drawLine(b.lastX,b.lastY,b.x,b.y)
    end
    g.setLineWidth(1)
    g.setColor(g.kColorBlack)
    g.drawRect(x-6,y-6,13,13)
    g.setColor(g.kColorWhite)
    g.drawRect(x-5,y-5,11,11)
    g.setDrawOffset(0,0)
    g.setColor(g.kColorBlack)
    g.fillRect(0,0,400,23)
    g.fillRect(0,218,400,22)
    g.setImageDrawMode(g.kDrawModeFillWhite)
    g.drawText("01  /  "..stops[index][1],7,2)
    g.drawText(x.." , "..y,283,2)
    g.drawText("D-pad  Move      A  Next      B  Switch",12,219)
    g.setImageDrawMode(g.kDrawModeCopy)
end

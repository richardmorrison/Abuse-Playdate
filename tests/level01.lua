import "preview"
import "level"
import "melee"
import "score"
import "traps"
import "hazards"
import "encounters"
import "runner"
local pd,g=playdate,playdate.graphics
pd.display.setRefreshRate(30)
local backdrop=assert(g.image.new("backdrop"))
local overview=assert(g.image.new("overview"))
local pauseImage=assert(g.image.new(400,240,g.kColorBlack))
local function readGrip(key)
    local ok,data=pcall(pd.datastore.read,key)
    if ok and type(data)=="table" and type(data.frontRight)=="boolean" then
        return data.frontRight
    end
end
local function grip()
    local saved=readGrip("labControls")
    if saved~=nil then return saved end
    return readGrip("controls")==true
end
local frontRight=grip()
local settingsFailed=false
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
local player,clock,pending=nil,0,false
local function reset()
    state=Hazards.new()
    doorState=Traps.new(upperDoors)
    hatchState=Traps.new(upperHatches)
end
local function jump(i)
    index=i
    x,y=stops[i][2],stops[i][3]
end
local intro
-- game.cpp uses 32 x 25 ms fades and a 400 ms hold for the developer logo.
local fadeFrames,holdFrames=24,12
local logoFrames=2*fadeFrames+holdFrames
local function showIntro()
    intro={age=0,back=assert(g.image.new("preview/intro")),story=assert(g.image.new("preview/story")),
        smoke=assert(g.imagetable.new("preview/smoke")),quiet=pd.getReduceFlashing()}
    local _,height=intro.story:getSize()
    intro.height=height
    intro.logo=assert(g.image.new("preview/studio"))
    intro.age=-logoFrames
end

local function introFrame()
    -- Scroll one physical pixel per frame. The original smoke advances every 120 ms.
    local y=240-intro.age
    if y+intro.height+124<=0 or pd.buttonJustPressed(pd.kButtonA) or pd.buttonJustPressed(pd.kButtonB) then
        intro=nil
        return
    end
    g.setDrawOffset(0,0)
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
    local creditsY=y+intro.height+28
    if creditsY<240 then
        g.setImageDrawMode(g.kDrawModeFillWhite)
        g.drawText("Original game   Crack dot Com",16,creditsY)
        g.drawText("Original music and sound   Bobby Prince",16,creditsY+24)
        g.drawText("SDL2 port   Antonio Radojkovic and team",16,creditsY+48)
        g.drawText("Playdate adaptation   Richard Morrison",16,creditsY+72)
        g.setImageDrawMode(g.kDrawModeCopy)
    end
    intro.age=intro.age+1
end

local atTitle=false
local titleImage=assert(g.image.new("preview/title"))
local function play(resume)
    intro=nil
    atTitle=false
    reset()
    clock,pending=0,false
    Score.select(1)
    player=Runner.new(doorState,hatchState,resume,state)
    x,y=player.x,player.y
end
local function showStart()
    play(true)
    atTitle=true
    Score.select("intro")
end
showStart()
showIntro()
local menu=pd.getSystemMenu()
local function installMenu()
local mode
mode=menu:addOptionsMenuItem("Mode",{"Play","Inspect","Start"},"Play",function(value)
    if value=="Inspect" then
        intro=nil
        atTitle=false
        player=nil
        pending=false
        Score.select(nil)
        reset()
        jump(1)
    else
        play(value~="Start")
        mode:setValue("Play")
    end
end)
menu:addMenuItem("Retry / reset",function() if player then play(true) else reset() end end)
menu:addOptionsMenuItem("Aim right",{"Away","Toward"},frontRight and "Toward" or "Away",function(value)
    frontRight=value=="Toward"
    local ok,written=pcall(pd.datastore.write,{frontRight=frontRight},"labControls")
    settingsFailed=not ok or written==false or readGrip("labControls")~=frontRight
end)
end
installMenu()

local function mapPoint(px,py)
    return 9+math.floor(px*180/3000),37+math.floor(py/15)
end

-- An outlined crosshair stays readable on both light and dark map tiles.
local function drawLocator(px,py)
    for width=5,3,-2 do
        g.setColor(width==5 and g.kColorBlack or g.kColorWhite)
        g.setLineWidth(width)
        g.drawLine(px-7,py,px+7,py)
        g.drawLine(px,py-7,px,py+7)
    end
    g.setLineWidth(1)
    g.setColor(g.kColorBlack)
    g.fillRect(px-1,py-1,3,3)
    g.setColor(g.kColorWhite)
end

function pd.gameWillPause()
    g.pushContext(pauseImage)
    g.setDrawOffset(0,0)
    g.clear(g.kColorBlack)
    g.setImageDrawMode(g.kDrawModeCopy)
    overview:draw(9,37)
    g.setLineWidth(1)
    g.setColor(g.kColorWhite)
    g.drawRect(7,35,184,124)
    for _,r in ipairs(restarts) do
        local sx,sy=mapPoint(r.x,r.y)
        g.setColor(g.kColorBlack)
        g.fillRect(sx-4,sy-4,9,9)
        g.setColor(g.kColorWhite)
        g.drawRect(sx-3,sy-3,7,7)
    end
    local ex,ey=mapPoint(NEXT_LEVEL.x,NEXT_LEVEL.y)
    g.setColor(g.kColorBlack)
    g.fillRect(ex-5,ey-5,11,11)
    g.setColor(g.kColorWhite)
    g.drawLine(ex-3,ey-3,ex+3,ey+3)
    g.drawLine(ex-3,ey+3,ex+3,ey-3)
    local px,py=mapPoint(x,y)
    drawLocator(px,py)
    g.drawRect(9,169,7,7)
    drawLocator(13,194)
    g.setImageDrawMode(g.kDrawModeFillWhite)
    g.drawText("LEVEL 01",9,8)
    g.drawText("Save station",23,163)
    g.drawText("X  Exit",130,163)
    g.drawText(player and "You" or "Cursor",23,186)
    g.drawText(x.." / "..y,84,186)
    g.drawText(player and ("HP "..player.hp.."   "..Runner.weapon(player)) or "Inspection",9,211)
    g.popContext()
    pd.setMenuImage(pauseImage)
end

local function clamp(v,max) return math.max(0,math.min(v,max)) end
local function held(k) return pd.buttonIsPressed(k) and 1 or 0 end
local function drawTerrain(cx,cy)
    -- Foreground draw offset is already -cx,-cy. Cancel it for parallax.
    backdrop:draw(cx-(cx*scroll.xm)//scroll.xd,cy-(cy*scroll.ym)//scroll.yd)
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
-- Register a destination here when its playable entry point ships.
local function enterLockdown(testBay)
    local update,pause=pd.update,pd.gameWillPause
    menu:removeAllMenuItems()
    local function leave(completed)
        menu:removeAllMenuItems()
        pd.update,pd.gameWillPause=update,pause
        installMenu()
        if completed==true then showStart() else play(true) end
    end
    local gear={weapon=1,ammo=player.ammo}
    for index,key in ipairs({"grenades","missiles","firebombs"}) do
        gear[key]=player.owned[key] and player[key] or -1
        if player.equipped==key then gear.weapon=index+3 end
    end
    pd.update,pd.gameWillPause=startLockdown(frontRight,gear,leave,drawLocator,testBay)
end
local playableDestinations={[2]=enterLockdown}
local function completion()
    g.setDrawOffset(0,0)
    g.clear(g.kColorBlack)
    g.setImageDrawMode(g.kDrawModeFillWhite)
    g.drawText("Level 01 complete",126,80)
    local nextLevel=playableDestinations[NEXT_LEVEL.destination]
    local caption=nextLevel and "Level 02 preview: Lockdown" or "End of playable build"
    g.drawText(caption,116,116)
    g.drawText("B  Revisit checkpoint",116,164)
    g.setImageDrawMode(g.kDrawModeCopy)
    if nextLevel and clock-player.finishedAt>=30 and not player.advancing then
        player.advancing=true
        Score.select(NEXT_LEVEL.destination)
        nextLevel()
    end
end

function pd.update()
    if atTitle then
        Score.update()
        if intro then introFrame() return end
        g.setDrawOffset(0,0)
        g.clear(g.kColorBlack)
        titleImage:draw(0,0)
        g.setColor(g.kColorBlack)
        g.fillRect(0,168,400,72)
        g.setImageDrawMode(g.kDrawModeFillWhite)
        g.drawText("Right  Lockdown       Up  Intro",15,170)
        g.drawText("Down  Movement test",15,192)
        g.drawText(player.notice and "A  Resume checkpoint     B  New run" or "A  Start demo",15,214)
        g.setImageDrawMode(g.kDrawModeCopy)
        if pd.buttonJustPressed(pd.kButtonA) then play(true)
        elseif pd.buttonJustPressed(pd.kButtonUp) then showIntro()
        elseif pd.buttonJustPressed(pd.kButtonRight) then enterLockdown(false)
        elseif pd.buttonJustPressed(pd.kButtonDown) then enterLockdown(true)
        elseif player.notice and pd.buttonJustPressed(pd.kButtonB) then play(false) end
        return
    end
    local retry=player and (player.hp==0 or player.done) and pd.buttonJustPressed(pd.kButtonB)
    if retry then play(true) end
    Score.update()
    clock=clock+1
    if player and player.done then completion() return end
    local dx=held(pd.kButtonRight)-held(pd.kButtonLeft)
    if player then
        local angle
        if not pd.isCrankDocked() then angle=(90+(frontRight and 1 or -1)*pd.getCrankPosition())%360
        elseif player.grenades+player.missiles+player.firebombs==0 and held(pd.kButtonUp)==1 then angle=(dx==0 and player.face or dx)==1 and 45 or 135 end
        if player.grenades+player.missiles+player.firebombs>0 and pd.buttonJustPressed(pd.kButtonUp) then Runner.swap(player) end
        local action=pd.buttonJustPressed(pd.kButtonDown)
        local finished=player.done
        Runner.step(player,dx,not retry and pd.buttonJustPressed(pd.kButtonB),action,held(pd.kButtonA)==1,angle)
        if player.done and not finished then
            player.finishedAt=clock
            Score.select("victory")
            completion()
            return
        end
        x,y=player.x,player.y
        pending=pending or action
    else
        if pd.buttonJustPressed(pd.kButtonA) then jump(index%#stops+1) end
        x=clamp(x+4*dx,2999)
        y=clamp(y+4*(held(pd.kButtonDown)-held(pd.kButtonUp)),1799)
        pending=pending or pd.buttonJustPressed(pd.kButtonB)
    end
    if clock%2==0 and not (player and (player.done or player.hp==0)) then
        local action=pending or pd.buttonIsPressed(player and pd.kButtonDown or pd.kButtonB)
        pending=false
        Hazards.step(state,x,y,action,player and function(bx,by) return Runner.incoming(player,bx,by) end)
        Traps.step(doorState,x,y,action,upperDoors)
        -- Keep the last passable frame until the player clears a closing door.
        if player then
            for id=10,14 do
                local door=doorState[id]
                local n=door.node
                if door.phase==3 and door.frame==17 and x>=n.x-14 and x<=n.x+19
                    and y>n.y-59 and y-27<=n.y then door.frame=18 end
            end
        end
        Traps.step(hatchState,x,y,action,upperHatches)
    end
    local cx,cy=clamp(x-200,2600),clamp(y-120+(player and -15 or stops[index][4] or 0),1560)
    g.setDrawOffset(-cx,-cy)
    drawTerrain(cx,cy)
    if not player then
        for i,pos in ipairs(restarts) do
            g.setColor(g.kColorBlack)
            g.fillRect(pos.x-14,pos.y-22,28,21)
            g.setColor(g.kColorWhite)
            g.drawRect(pos.x-14,pos.y-22,28,21)
            g.setImageDrawMode(g.kDrawModeFillWhite)
            g.drawText("R"..i,pos.x-10,pos.y-21)
            g.setImageDrawMode(g.kDrawModeCopy)
        end
    end
    drawNodes(inputs,state.controls)
    drawNodes(upperDoors,doorState)
    drawNodes(upperHatches,hatchState)
    for _,n in ipairs(actors) do
        local a=state.objects[n.id]
        if a.hp>0 and n.delay then guns:getImage(a.frame):draw(a.x-19,a.y-31)
        elseif a.hp>0 then rocks:getImage(a.frame):draw(a.x-25,a.y-43) end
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
    if player then
        for _,b in ipairs(player.fragments) do rocks:getImage(5):draw(b.x-25,b.y-43) end
        Runner.draw(player)
    else
        g.drawRect(x-6,y-6,13,13)
        g.setColor(g.kColorWhite)
        g.drawRect(x-5,y-5,11,11)
    end
    g.setDrawOffset(0,0)
    g.setColor(g.kColorBlack)
    g.fillRect(0,0,400,23)
    g.fillRect(0,218,400,22)
    g.setImageDrawMode(g.kDrawModeFillWhite)
    g.drawText(player and ("01   HP "..player.hp.."   "..Runner.weapon(player)) or "01  /  "..stops[index][1],7,2)
    g.drawText(x.." , "..y,283,2)
    local hint="D-pad  Move      A  Next      B  Switch"
    if player then
        hint=player.hp==0 and "Signal lost    B  Retry" or player.tick<(player.untilTick or 0) and player.notice
            or player.exit and "Down  /  Finish route"
            or player.portal and "Down  /  Teleport"
            or player.near and ("Down  /  Save at station "..player.near)
            or Runner.hint(player)
    end
    g.drawText(settingsFailed and "Grip setting not saved" or hint,12,219)
    g.setImageDrawMode(g.kDrawModeCopy)
end

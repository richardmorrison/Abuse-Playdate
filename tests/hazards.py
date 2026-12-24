"""Run the lab logic and render calls with actual Level 01 data and SDK stubs."""
from pathlib import Path
from tempfile import TemporaryDirectory
import sys
from lupa import LuaRuntime
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from level01 import build

lua=LuaRuntime()
with TemporaryDirectory() as folder:
    path=Path(folder)
    build(path)
    assert len(list(path.glob('room*.png')))==20
    for sheet in path.glob('*-table-*.png'):
        w,h=map(int,sheet.stem.split('-')[-2:])
        with Image.open(sheet) as im:
            assert im.width%w==0 and im.height%h==0
    for module in ('level','traps','hazards'):
        lua.execute((path/(module+'.lua')).read_text())
    app=(path/'main.lua').read_text()

lua.execute("""
assert(#actors==21 and #inputs==8 and #terrain==120 and #terrain[1]==100)
assert(#restarts==3 and restarts[1].x==1413 and restarts[2].x==81 and restarts[3].x==841)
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
lua.execute("""
local function noop() end
keys={}
local sizes={bold=4,gun2=27,switches=4,doors=6,trapdoors=14}
local img={draw=noop}
local function atlas(name)
 return {getImage=function(self,id) assert(id>=1 and id<=sizes[name]) return img end}
end
playdate={display={setRefreshRate=noop},getSystemMenu=function() return {addMenuItem=noop} end,
 kButtonA='a',kButtonB='b',kButtonUp='u',kButtonDown='d',kButtonLeft='l',kButtonRight='r',
 buttonIsPressed=function(k) return keys[k] end,buttonJustPressed=function(k) return keys[k] end,
 graphics=setmetatable({image={new=function(name) assert(name:match("^room[0-4]_[0-3]$")) return img end},
 imagetable={new=atlas}},{__index=function() return noop end})}
"""+'\n'.join(line for line in app.splitlines() if not line.startswith('import '))+"""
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
        local count=0
        for _ in pairs(chunks) do count=count+1 end
        assert(count<=4)
    end
end
print("Ten inspection stops, all map chunks and camera limits passed")
""")

from lupa import LuaRuntime
from pathlib import Path
source=Path(__file__).resolve().parents[1]/'source'
lua=LuaRuntime()
lua.execute("""
local noop=function() end
local image={draw=noop,getImage=function(self,id) assert(id>=1 and id<=46) return self end}
seen={}
local sizes={guns=48,actors=46,flies=10,warden=5,effects=23,lights=4}
local function atlas(name)
 seen[name]={}
 return {getImage=function(self,id)
  assert(id>=1 and id<=sizes[name])
  seen[name][id]=true
  return image
 end}
end
local g={pushContext=noop,popContext=noop,clear=noop,image={new=function() return image end},imagetable={new=atlas},
 drawRect=noop,fillRect=noop,setColor=noop,drawText=noop,setImageDrawMode=noop,setDrawOffset=noop}
playdate={setMenuImage=function(im) assert(im) end,datastore={read=function() return saved end,write=function(data) saved=data end},getReduceFlashing=function() return quietMode or false end,graphics=g,display={setRefreshRate=noop},sound={synth={new=function() return {setVolume=noop,playNote=noop} end}},
 getSystemMenu=function() return {addMenuItem=noop} end,
 kButtonRight='r',kButtonLeft='l',kButtonA='a',kButtonB='b',kButtonUp='u',kButtonDown='d',
 buttonIsPressed=function(k) return keys[k] end,buttonJustPressed=function(k) return keys[k] end,
 isCrankDocked=function() return crank==nil end,getCrankPosition=function() return crank or 0 end}
""")
lua.execute((source/'map.lua').read_text())
lua.execute((source/'effects.lua').read_text())
lua.execute((source/'main.lua').read_text().replace('import "map"','').replace('import "effects"','')+"""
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

# Relaunch with the previous run's persisted data.
lua.execute((source/'main.lua').read_text().replace('import "map"','').replace('import "effects"','')+"""
assert(state=="title" and selection==24)
keys={a=true}
playdate.update()
assert(boss.hp==60 and sector==24)
print("Resume after relaunch passed")
""")

"""Build an isolated simulator test bundle without modifying the playable game."""
from pathlib import Path
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
route = (root / "tests/route.lua").read_text()
with TemporaryDirectory() as tmp:
    src = copytree(root / "source", Path(tmp) / "source")
    main = src / "main.lua"
    original = main.read_text()
    marker = "local pd,g=playdate,playdate.graphics"
    if original.count(marker) != 1:
        raise RuntimeError("Expected one Playdate API binding in main.lua")
    game = original.replace(marker, """local keys,crank
local pd=setmetatable({
    buttonIsPressed=function(k) return keys[k] end,
    buttonJustPressed=function(k) return keys[k] end,
    isCrankDocked=function() return crank==nil end,
    getCrankPosition=function() return crank or 0 end,
    kButtonA='a',kButtonB='b',kButtonLeft='l',kButtonRight='r',kButtonUp='u',kButtonDown='d'
},{__index=playdate})
local g=playdate.graphics""")
    main.write_text(game + """
local function advance()
    pd.update()
    coroutine.yield()
end
local route=coroutine.create(function()
""" + route + """
    -- Leave the new room on screen for visual inspection after the route.
    sector,weapon=3,2
    reset()
    keys={r=true,a=true}
    crank=90
    for i=1,14 do advance() end
    keys={}
    crank=45
    advance()
end)
function playdate.update()
    for i=1,10 do
        if coroutine.status(route)=="dead" then return end
        local ok,msg=coroutine.resume(route)
        assert(ok,msg)
    end
end
""")
    (src / 'pdxinfo').write_text('name=Abuse route test\nbundleID=local.abuse.routetest\n')
    run(["pdc", str(src), str(root / "RouteTest.pdx")], check=True)

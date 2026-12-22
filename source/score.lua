-- Original Playdate score. All pitches and patterns are authored here.
-- Each cue has a tonic (MIDI note number), frames per sixteenth, eight bar
-- offsets, a bass rhythm, two answering phrases and a percussion pattern.
Score={}
local cues={
    -- Airlock
    intro={33,6,{0,0,5,1,0,-2,3,1},"x.....x...x.....","a.....f..e....b.","..d...b.....g.f.","K.......s.....t."},
    -- Pump house
    [1]={35,4,{0,0,-2,0,5,5,1,-2},"x..x..x.x....x..","..c..b....g..f..","a...e..d...b..c.","K..t.s..K.t.s..t"},
    -- Relay
    [2]={31,4,{0,3,0,3,-2,-2,1,1},"x.x...x..x.x....","e..b..d...a...f.","...f....g..c.e..","K.t.s..t.K..s.t."},
    -- Cold grid
    [3]={38,5,{0,0,1,1,-4,0,3,1},"x...xx....x...x.","..h...d.e....b..","c.....a....f..d.","K...t.s.K..t..s."},
    -- Drain
    [4]={32,6,{0,-2,0,5,0,-2,1,1},"x....x..x.......","a..b.....e..d...","....c..h.....g..","K.....t...s..t.."},
    -- Arc lamp
    [5]={36,4,{0,0,3,0,-1,-1,5,3},"x..x.x..x..x..x.","...e.c..g..b....","d....f....h...c.","K..tK.s...K.s..t"},
    -- Cable car
    [6]={34,5,{0,5,3,0,0,5,-2,1},"x.x....x..x.x...","b.....f...e..a..","g..d....e...c...","K.t..s..K.t..st."},
    -- Sluice
    [7]={30,4,{0,1,0,1,5,3,1,0},"xx....x..xx...x.","..f..b.g...e....","a..d..c....h.b..","K...s.t..K..s.t."},
    -- Deep shaft
    [8]={37,6,{0,0,-3,-1,0,0,2,3},"x.....x....x....","....g.....b....f","e......d..c..a..","K..t......s....t"},
    -- Live wire
    [9]={33,4,{0,3,5,1,0,3,1,-2},"x..xx.x...x..x..","d.b..g....f..a..","...e...c.g...h..","K.t.K..s..Kt.s.."},
    -- Rust
    [10]={35,5,{0,-4,1,0,0,-4,1,3},"x...x..x.x...x..","c....h..e....f..","..b....a..g..d..","K....s..Kt..s..t"},
    -- Vent stack
    [11]={31,5,{0,0,5,3,1,3,5,-2},"x..x....x.x...x.","...f...d..b..e..","g.....h..e.a....","K.t..s..K...t.s."},
    -- Breach
    [12]={36,4,{0,1,3,1,0,-2,0,5},"x.x..x...x.x..x.","a..c.g...d....b.","..e..f....a..h..","K..t.s.K..K.s..t"},
    -- Vault
    [24]={30,4,{0,0,1,0,6,5,1,0},"xx.x..x.xx.x.x..","f..c..b..g.e....","h.e..d.b...f..c.","K..Ks.t.K..Ks.t."},
    -- Surface
    victory={38,5,{0,3,5,7,3,5,7,12},"x...x...x..x....","a..c..e....g....","h....e..g...h...","K...t...s...t..."}
}
local notes={a=0,b=1,c=3,d=5,e=7,f=8,g=10,h=12}
local hz={}
for i=24,90 do hz[i]=440*2^((i-69)/12) end
local snd=playdate.sound
local function voice(wave,volume,attack,release)
    local v=snd.synth.new(wave)
    v:setVolume(volume)
    v:setAttack(attack)
    v:setRelease(release)
    return v
end
local bass=voice(snd.kWaveTriangle,0.085,0.004,0.045)
local bell=voice(snd.kWaveSine,0.047,0.012,0.24)
local air=voice(snd.kWaveTriangle,0.024,0.2,0.38)
local drum=voice(snd.kWaveNoise,0.027,0.002,0.023)
local cue,step,wait,once
function Score.select(key)
    if type(key)=="number" and key>12 and key<24 then key=4+(key-13)%9 end
    if cue==cues[key] then return end
    bass:stop() bell:stop() air:stop() drum:stop()
    cue,step,wait,once=cues[key],0,0,key=="victory"
end

function Score.update()
    if not cue then return end
    if wait>0 then wait=wait-1 return end
    local bar=math.floor(step/16)
    local beat=step%16+1
    local root=cue[1]+cue[3][bar%8+1]
    local span=cue[2]/30
    -- Two passes. Pull the rhythm back on the ninth bar, then bring it back.
    if beat==1 then
        air:playNote(hz[root+19],0.8,span*12)
    end
    if bar~=8 and cue[4]:sub(beat,beat)=="x" then
        bass:playNote(hz[root+(beat>12 and 12 or 0)],0.85,span*0.85)
    end
    local phrase=cue[5+(math.floor(bar/2)+math.floor(bar/8))%2]
    local note=notes[phrase:sub(beat,beat)]
    if note and (bar%4~=3 or beat<11) then
        bell:playNote(hz[root+24+note],0.75,span*(bar==7 and 3 or 1.35))
    end
    local hit=cue[7]:sub(beat,beat)
    if bar~=8 and hit~="." then
        drum:playNote(100,hit=="t" and 0.28 or 0.75,hit=="s" and 0.085 or 0.024)
    end
    wait=cue[2]-1
    step=step+1
    if once and step==128 then cue=nil else step=step%256 end
end

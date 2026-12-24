-- Level 01 switch and trapdoor logic, stepped once per 15 Hz source tick.
Traps={}
function Traps.delay(item,input,delay)
    if item.remaining>0 then
        item.remaining=item.remaining-1
        if item.remaining==0 then item.active=not item.active end
    elseif input~=item.active then
        item.remaining=delay
    end
end

function Traps.new()
    local states={}
    for _,node in ipairs(trapCircuit) do
        states[node.id]={active=false,remaining=0,frame=node.first,phase=0,node=node}
    end
    return states
end

-- general_sdoor_ai finishes each seven-frame sequence before checking input again.
function Traps.animate(item,input)
    local first=item.node.first
    if item.phase==0 then
        if input then item.phase=1 end
    elseif item.phase==1 then
        if item.frame<first+6 then item.frame=item.frame+1 else item.phase=2 end
    elseif item.phase==2 then
        if not input then item.phase=3 end
    elseif item.frame>first then
        item.frame=item.frame-1
    else
        item.phase=0
    end
end

function Traps.step(states,x,y,action)
    for _,node in ipairs(trapCircuit) do
        local item=states[node.id]
        if node.first then
            Traps.animate(item,states[node.source].active)
        elseif node.delay then
            Traps.delay(item,states[node.source].active,node.delay)
        elseif action and math.abs(x-node.x)<20 and math.abs(y-node.y)<30 then
            item.active=true
        end
    end
end

function Traps.blocks(item,x,y)
    local b=trapBounds[item.frame]
    if not b then return false end
    local dx,dy=x-item.node.x,y-item.node.y
    return dx>=b[1] and dy>=b[2] and dx<=b[3] and dy<=b[4]
end

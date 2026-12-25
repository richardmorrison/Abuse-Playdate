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

function Traps.new(circuit)
    local states={}
    for _,node in ipairs(circuit or trapCircuit) do
        states[node.id]={active=false,remaining=0,frame=node.first,phase=0,node=node}
    end
    return states
end

-- general_sdoor_ai finishes each sequence before checking input again.
function Traps.animate(item,input)
    local first=item.node.first
    if item.phase==0 then
        if input then item.phase=1 end
    elseif item.phase==1 then
        if item.frame<first+(item.node.frames or 7)-1 then item.frame=item.frame+1 else item.phase=2 end
    elseif item.phase==2 then
        if not input then item.phase=3 end
    elseif item.frame>first then
        item.frame=item.frame-1
    else
        item.phase=0
    end
end

function Traps.step(states,x,y,action,circuit)
    for _,node in ipairs(circuit or trapCircuit) do
        local item=states[node.id]
        if node.first then
            Traps.animate(item,states[node.source].active)
        elseif node.delay then
            Traps.delay(item,states[node.source].active,node.delay)
        elseif node.toggle then
            -- switch.lsp keeps state 4 nonzero until action is released.
            if not action then
                if item.phase==1 then item.phase=2 elseif item.phase==4 then item.phase=0 end
            elseif math.abs(x-node.x)<20 and math.abs(y-node.y)<30 then
                if item.phase==0 then item.phase=1 elseif item.phase==2 then item.phase=4 end
            end
            item.active=item.phase~=0
        elseif node.a then
            item.active=states[node.a].active~=states[node.b].active
        elseif node.rx then
            local dx,dy=math.abs(x-node.x),math.abs(y-node.y)
            if item.active then
                item.active=dx<=node.offX and dy<=node.offY
            else
                item.active=dx<node.rx and dy<node.ry
            end
        elseif node.pulse then
            if states[node.source].active then
                if item.remaining>0 then
                    item.remaining=item.remaining-1
                else
                    item.active=not item.active
                    if item.active then item.remaining=node.pulse end
                end
            end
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

-- level.cpp tests the attack edges against the current player outline.
-- Work in player-relative coordinates without allocating transformed tables.
Melee={}
function Melee.intersects(p,a,bodyId)
    local dx,dy=a.x-p.x,a.y-p.y
    local hit,body=antDive.hit,playerBounds[bodyId]
    for i=1,#hit-2,2 do
        local x,y=dx+a.face*hit[i],dy+hit[i+1]
        local ux,uy=a.face*(hit[i+2]-hit[i]),hit[i+3]-hit[i+1]
        for j=1,#body-2,2 do
            local vx,vy=p.face*(body[j+2]-body[j]),body[j+3]-body[j+1]
            local det=ux*vy-uy*vx
            if det~=0 then
                local rx,ry=p.face*body[j]-x,body[j+1]-y
                local t=(rx*vy-ry*vx)/det
                local u=(rx*uy-ry*ux)/det
                if t>=0 and t<=1 and u>=0 and u<=1 then return true end
            end
        end
    end
    return false
end

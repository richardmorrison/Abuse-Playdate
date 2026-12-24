-- The campaign and full-level build use different map globals and image atlases.
-- Keep the preview's globals local to this invocation and share the synth score.
function startLockdown(frontRight,gear,returnToLevel,drawLocator,testBay)
    local sdk=playdate
    local function prefixed(api)
        return setmetatable({new=function(name,...)
            if type(name)=="string" then name="preview/"..name end
            return api.new(name,...)
        end},{__index=api})
    end
    local graphics=setmetatable({image=prefixed(sdk.graphics.image),
        imagetable=prefixed(sdk.graphics.imagetable)},{__index=sdk.graphics})
    local _ENV=setmetatable({playdate=setmetatable({graphics=graphics},{__index=sdk}),
        levelPreview={frontRight=frontRight,gear=gear,leave=returnToLevel,drawLocator=drawLocator,testBay=testBay}},{__index=_ENV})
    -- CAMPAIGN_MODULES
    return playdate.update,playdate.gameWillPause
end

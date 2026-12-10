-- Engine-independent synchronous notification bus. Errors are isolated.
local M={}
function M.New()
    local listeners, serial={},0
    local bus={}
    function bus.Subscribe(topic,fn)
        assert(type(topic)=='string' and type(fn)=='function')
        serial=serial+1
        local token=serial
        listeners[topic]=listeners[topic] or {}
        listeners[topic][token]=fn
        return function() listeners[topic][token]=nil end
    end
    function bus.Emit(topic,payload)
        local snapshot,errors={},{}
        for id,fn in pairs(listeners[topic] or {}) do snapshot[#snapshot+1]={id=id,fn=fn} end
        table.sort(snapshot,function(a,b) return a.id<b.id end)
        for _,entry in ipairs(snapshot) do
            local ok,err=pcall(entry.fn,payload)
            if not ok then errors[#errors+1]={id=entry.id,error=tostring(err)} end
        end
        return errors
    end
    return bus
end
return M

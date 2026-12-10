-- Explicit dependency graph; stable order; validate before executing loaders.
local M={}
function M.New()
    local entries,order,phase={}, {}, 'OPEN'
    local registry={}
    function registry.Register(id,deps,load)
        assert(phase=='OPEN','registry sealed')
        assert(type(id)=='string' and id~='' and not entries[id],'invalid/duplicate module')
        assert(type(deps)=='table' and type(load)=='function')
        local copy={}
        for i,dep in ipairs(deps) do assert(type(dep)=='string'); copy[i]=dep end
        entries[id]={deps=copy,load=load,state='REGISTERED'}; order[#order+1]=id
    end
    function registry.Start()
        assert(phase=='OPEN','registry already started')
        local sorted,marks={},{}
        local function visit(id)
            assert(entries[id],'missing dependency: '..id)
            assert(marks[id]~=1,'dependency cycle: '..id)
            if marks[id]==2 then return end
            marks[id]=1
            for _,dep in ipairs(entries[id].deps) do visit(dep) end
            marks[id]=2; sorted[#sorted+1]=id
        end
        for _,id in ipairs(order) do visit(id) end
        phase='STARTING'
        for _,id in ipairs(sorted) do
            local e=entries[id]; e.state='LOADING'
            local ok,err=pcall(e.load)
            if not ok then e.state='FAILED'; phase='FAILED'; return false,id,tostring(err) end
            e.state='LOADED'
        end
        phase='READY'; return true
    end
    function registry.Status()
        local modules={}
        for _,id in ipairs(order) do modules[#modules+1]={id=id,state=entries[id].state} end
        return {phase=phase,modules=modules}
    end
    return registry
end
return M

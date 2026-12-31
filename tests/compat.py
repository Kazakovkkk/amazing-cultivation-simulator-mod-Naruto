"""Replay saves made by the test suites in trusted local release ZIPs.

Run from the project root with explicit archive paths. Like smoke.lua, this
executes the mod and its tests. Never pass an untrusted archive.
"""
import sys
import zipfile
from pathlib import Path

from lupa.lua53 import LuaRuntime

CAPTURE = r"""
local snapshots={}
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end
print=function() end
io.open=function(file)
    local text=read_archive(file)
    return {read=function(_,fmt) assert(fmt=="*a") return text end,close=function() end}
end
function dofile(path)
    local result=assert(load(read_archive(path),"@"..path,"t"))()
    if path=="NarutoUniverse/Scripts/NarutoUniverse.lua" then
        local m=GameMain:GetMod("NarutoUniverse")
        local save=m.OnSave
        function m:OnSave()
            local state=save(self)
            snapshots[#snapshots+1]=copy(state)
            return state
        end
    end
    return result
end
dofile("tests/smoke.lua")
local mods={}
GameMain={}
function GameMain:NewMod(name) mods[name]={} return mods[name] end
function GameMain:GetMod(name) return assert(mods[name],name) end
return snapshots
"""

CHECK = r"""
local snapshots=...
local m=GameMain:GetMod("NarutoUniverse")
local function preserved(a,b,path)
    if type(a)~="table" then
        assert(a==b,path.." changed from "..tostring(a).." to "..tostring(b))
        return
    end
    assert(type(b)=="table",path.." missing")
    for k,v in pairs(a) do preserved(v,b[k],path.."."..tostring(k)) end
end
local eyes=0
for i,state in ipairs(snapshots) do
    m:OnLoad(state)
    if not state.moon then assert(m.moon.phase=="quiet" and m.moon.seals==0 and not m.moon.founder) end
    local saved=m:OnSave()
    m:OnLoad(saved)
    local again=m:OnSave()
    for key,p in pairs(state.people or {}) do
        if p.rinne then eyes=eyes+1 end
        local name="save "..i.." "..key
        local new=assert(again.people[key],name)
        for _,k in ipairs({"id","path","mastery","iris","clan","elements","rinne"}) do
            if p[k]~=nil then preserved(p[k],new[k],name.."."..k) end
        end
    end
    for _,k in ipairs({"vault","remains","senjuGifts","raid","family","moon"}) do
        if state[k] then preserved(state[k],again[k],k) end
    end
end
assert(eyes>0)
return #snapshots,eyes
"""


def check(path):
    lua = LuaRuntime()
    with zipfile.ZipFile(path) as archive:
        files = {f.replace("\\", "/"): f for f in archive.namelist()}

        def read(name):
            return archive.read(files[name]).decode("utf-8-sig").replace("\r\n", "\n")

        lua.globals().read_archive = read
        states = lua.execute(CAPTURE)
    for script in sorted(Path("NarutoUniverse/Scripts").glob("*.lua")):
        lua.execute(script.read_text(encoding="utf-8-sig"))
    count, eyes = lua.execute(CHECK, states)
    print(f"{Path(path).name}: {count} snapshots, {eyes} Rinnegan records passed two loads")


if __name__ == "__main__":
    if not sys.argv[1:]:
        raise SystemExit("Pass one or more trusted project release ZIPs")
    for filename in sys.argv[1:]:
        check(filename)

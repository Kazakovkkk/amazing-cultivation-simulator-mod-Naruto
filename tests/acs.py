"""Run ACS's own Lua dispatch, serialization and load order. No game process required.
Usage: python tests/acs.py GAME_DIRECTORY [TRUSTED_MOD_DIRECTORY]
"""
import sys
from pathlib import Path
from lupa.lua53 import LuaRuntime


def runtime(game, mod):
    lua = LuaRuntime()
    lua.execute("""
        local stub={}
        setmetatable(stub,{__index=function() return stub end})
        CS={XiaWorld=stub,UnityEngine={GameObject={},Time={unscaledTime=1}},ResourceLoader=stub}
        function stub:AddNewInputKeyData(...) end
        function stub:FindThingByID(id) return nil end
        g_emEvent={FightBodyBeHit=42,NpcDeath=43}
        DAY_SECOND=600
        failures={}
        WorldLua={LogError=function(_,s) failures[#failures+1]=s end}
        print=function() end
    """)
    for name in ("lib", "modbase", "main"):
        lua.execute((game / "Scripts" / (name + ".lua")).read_text(encoding="utf-8-sig"))
        if name == "lib":
            lua.execute('package.loaded["Scripts/lib.lua"]=true')
    lua.execute("""
        local events=GameMain:NewMod("_Event")
        function events:RegisterEvent(...) end
        function events:UnRegisterEvent(...) end
    """)
    for file in sorted((mod / "Scripts").glob("*.lua")):
        lua.execute(file.read_text(encoding="utf-8-sig"), name="@" + file.name)
    return lua


def verify(game, mod, saved=None):
    lua = runtime(game, mod)
    # Only use a trusted serialized fixture. The ACS loader executes Lua input.
    lua.globals().saved_text = saved
    return lua.execute("""
        local old=Lib:Serialize({founder=16371,focus=16371,
            people={npc16371={id=16371,active=true,mastery=0,lastDate=476.14977606455}}})
        local data=saved_text or Lib:Serialize({NarutoUniverse=old})
        local m=GameMain:GetMod("NarutoUniverse")
        GameMain.BeforeInit()
        GameMain.Load(data)
        GameMain.AfterLoad()
        local before=m.founder
        GameMain.Init()
        local after=m.founder
        for i=1,3 do GameMain.Step(1) GameMain.Render(0.1) end
        local bad={}
        for _,line in ipairs(failures) do
            if line:find("Mod Step Error:",1,true) then bad[#bad+1]=line end
        end
        assert(before==16371 and after==16371 and #failures==0,
            "founder before Init="..tostring(before).." after="..tostring(after)..
            " Step errors="..#bad.." first="..(failures[1] or "none"))
        assert(m.focus==16371 and m.people[16371].active and m.people[16371].mastery==0)
        for key,t in pairs(GameMain.tbMods) do
            for name in pairs(GameMain.tbModBase) do
                if name:sub(1,2)~="On" and name~="NeedSyncData" then
                    assert(rawget(t,name)==nil,key.." overrides "..name)
                end
            end
        end
        m.people[16371].mastery=42.75
        m.moon.phase,m.moon.seals,m.moon.history="saved",1,"Печать\\nСосуд спасён"
        m.moon.trial={id=16371,school="seal",elapsed=59,duration=60,rate=15,before=3.125,after=13.125}
        m.people[16371].clan={school="Hyuga",xp={Hyuga=100},cd={advanced=17},shrine={
            path="hamura",nights=2,last=475,job={kind="night",night=476,elapsed=29,price=300,duration=30}}}
        local text=GameMain.Save()
        GameMain.Destroy()
        assert(not m.founder)
        GameMain.Load(text)
        GameMain.AfterLoad()
        GameMain.Init()
        assert(m.founder==16371 and m.people[16371].mastery==42.75)
        assert(m.moon.seals==1 and m.moon.history=="Печать\\nСосуд спасён")
        assert(m.moon.trial.elapsed==59 and m.moon.trial.before==3.125 and m.moon.trial.school=="seal")
        local c=m.people[16371].clan
        assert(c.shrine.nights==2 and c.shrine.job.elapsed==29 and c.shrine.last==475 and c.cd.advanced==17)
        m.moon.trial=nil
        GameMain.Step(1)
        assert(not c.shrine.job and c.shrine.nights==2)
        c.shrine={awake=true,nights=3,path="hamura",mantle={active=true,orbs=1,regen=5,xp=30,
            training=5,heat=150,rest=0,cd=0,wardCD=15,wardLeft=1,wardId=200}}
        c.shrine.mantle.golden={left=.375,start={x=4.5,y=0,z=8},finish={x=4.5,y=0,z=32},warned=true}
        m.moon.pact,m.moon.vessel=true,16371
        m.people[16371].karma={side="right",xp=35,drain=.625,active=true,rodCD=7.75,smallCD=0,lock=0}
        m.elapsed=.25
        c.shrine.mantle.guardian={left=9.5,nextHit=1.5,allyId=20}
        c.shrine.mantle.guardCD=114.5
        local lunar=GameMain.Save()
        GameMain.Destroy()
        GameMain.Load(lunar)
        GameMain.AfterLoad()
        GameMain.Init()
        local s=m.people[16371].clan.shrine.mantle
        local k=m.people[16371].karma
        assert(m.moon.vessel==16371 and k.side=="right" and k.xp==35 and k.active and k.drain==.625 and k.rodCD==7.75)
        assert(m.elapsed==.25 and s.guardCD==114.5 and s.guardian.left==9.5)
        assert(s.guardian.allyId==20 and s.guardian.nextHit==1.5)
        assert(s.golden.warned and s.golden.left==.375 and s.golden.start.x==4.5 and s.golden.finish.z==32)
        assert(s.active and s.orbs==1 and s.regen==5 and s.wardLeft==1 and s.wardId==200)
        assert(s.wardCD==15 and s.training==5 and s.heat==150)
        assert(not m.people[16371].lunarStage and not m.people[16371].wardShown)
        assert(#failures==0,failures[1])
        return "ACS dispatcher, Load before Init, saved founder, registered callbacks and UTF-8 round trip passed"
    """)


if __name__ == "__main__":
    print(verify(Path(sys.argv[1]), Path(sys.argv[2] if len(sys.argv)>2 else "NarutoUniverse")))

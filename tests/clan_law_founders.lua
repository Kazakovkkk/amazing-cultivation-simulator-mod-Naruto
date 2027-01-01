-- Blind integration contract. Run via clan_law_contract.py --founders.
-- Mock the observed ACS 0.7.8 API only; no dependency on new mod names.
-- Assertions concern effects at the established founder API, not saved-state
-- key names for new laws. This is not a test of the actual game engine.
local clans={"Uchiha","Uzumaki","Hyuga","Senju"}
local law={}
for i,c in ipairs(clans) do law[c]=assert(arg[i],c) end
local mods,actors,unlocks,learns={}, {}, {}, {}
local events={}
function events:RegisterEvent(e,fn,id) end
function events:UnRegisterEvent(e,id) end
mods._Event=events
GameMain={}
function GameMain:NewMod(name) mods[name]=mods[name] or {} return mods[name] end
function GameMain:GetMod(name) return assert(mods[name],"unknown mod from engine adapter: "..name) end
ThingMgr={FindThingByID=function(_,id) return actors[id] end}
g_emNpcRank,g_emFightCamp,g_emEvent={Disciple=2},{Player=1,Enemy=2},{FightBodyBeHit=42,NpcDeath=43}
DAY_SECOND=600
XT=function(s) return s end
WorldLua={GetSelectNpcCallback=function(_,f) return f end}
CS={XiaWorld={},UnityEngine={},Wnd_SelectNpc={Instance={}}}
local say=print
print=function() end -- separate scenario output from normal mod log
local function actor(id,age,blood)
    local n={ID=id,Camp=1,IsDisciple=true,IsAlive=true,RaceDefName="Human",age=age or 18,
        features={},known={},level=6,LingV=4000,MaxLing=5000,activeGong="NR_Ember",FightBody={IsFighting=false},
        ViewPos={x=id,y=0,z=2}}
    actors[id]=n
    for _,c in ipairs(blood or {}) do n.features["NR_Blood_"..c]=true end
    function n:GetName() return "Один и тот же профиль" end
    function n:AddLing(amount) n.LingV=n.LingV+amount end
    n.PropertyMgr={
        AddFeature=function(_,f) n.features[f]=true end,
        RemoveFeature=function(_,f) n.features[f]=nil end,
        RelationData={m_mapRelationShips={}}
    }
    n.LuaHelper={
        CheckFeature=function(_,f) return n.features[f] or false end,
        AddMsg=function(_,message) n.msg=message end,
        GetAge=function() return n.age end,
        GetGLevel=function() return n.level end,
        IsLearnedEsoteric=function(_,s) return n.known[s] or false end,
        LearnEsoteric=function(_,s,attainment) learns[#learns+1]={n.ID,s} n.known[s]=true end,
        UnLockGong=function(_,id) unlocks[id]=(unlocks[id] or 0)+1 end,
        TriggerStory=function(_,id) n.story=id end
    }
    ThingMgr.NpcList={Count=0}
    for _,v in pairs(actors) do
        ThingMgr.NpcList[ThingMgr.NpcList.Count]=v
        ThingMgr.NpcList.Count=ThingMgr.NpcList.Count+1
    end
    return n
end
for i=5,#arg do dofile(arg[i]) end
local m=assert(mods.NarutoUniverse)
local C=assert(mods.NR_Clans)
local function reset()
    actors,unlocks,learns={},{},{}
    ThingMgr.NpcList={Count=0}
    m:OnLoad({})
    m:OnInit()
end
local function found(n,c)
    if c=="Uchiha" then return m:Found(n) end
    return C:Found(n,c)
end
local function founder(c)
    if c=="Uchiha" then return m.founder end
    return (m.clanFounders or {})[c]
end
local function expect(condition,detail)
    if not condition then error("CONTRACT: "..detail,0) end
end
local function count(id) return unlocks[id] or 0 end
local function unchanged(n)
    expect(n.level==6 and n.activeGong=="NR_Ember", "foundation changed existing cultivation")
    expect(n.LingV==4000 and #learns==0 and not next(n.known), "foundation granted knowledge or charged qi")
    expect(not n.features.NR_Eye_Sharingan_1 and not n.features.NR_Byakugan, "foundation awarded an eye ability")
end
local pass,fail,err=0,0,0
local function test(name,fn)
    local ok,why=pcall(function() reset(); fn() end)
    if ok then pass=pass+1; say("PASS "..name)
    elseif tostring(why):find("CONTRACT: ",1,true) then fail=fail+1; say("FAIL "..name.." — "..tostring(why))
    else err=err+1; say("ERROR "..name.." — adapter or runtime failure: "..tostring(why)) end
end
for i,c in ipairs(clans) do
    local wrong=clans[i%#clans+1]
    test(c.."/ordinary-founder",function()
        local n=actor(1,18)
        found(n,c)
        expect(founder(c)==n.ID, "eligible ordinary adult must still be able to found a clan")
        expect(n.features["NR_Blood_"..c],"founder didn't receive own lineage")
        unchanged(n)
    end)
    test(c.."/first-law-unlock-once-and-reload",function()
        local n=actor(1,25)
        found(n,c)
        expect(founder(c)==n.ID,"foundation not accepted")
        expect(not law[c]:find("<missing:",1,true),"planned first law has no native Gong definition")
        expect(count(law[c])==1,"native unlock missing or duplicated for first law")
        for _,other in ipairs(clans) do
            if other~=c then expect(count(law[other])==0,"another clan's first law unlocked") end
        end
        for key in pairs(unlocks) do
            expect(key==law[c] or key=="NR_Ember","foundation unlocked a law other than its first / existing common law")
        end
        found(n,c)
        expect(count(law[c])==1,"repeat foundation duplicated the first law's unlock")
        local snapshot=m:OnSave()
        m:OnLoad(snapshot)
        m:OnInit()
        expect(founder(c)==n.ID,"foundation lost after save/load")
        found(n,c)
        found(actor(2,25,{c}),c)
        expect(founder(c)==n.ID and count(law[c])==1,"loaded/occupied role awarded the first law again")
        unchanged(n)
    end)
    test(c.."/same-lineage-founder-explicit",function()
        local n=actor(10,18,{c})
        m:OnInit()
        expect(not founder(c),"lineage automatically assigned founder role")
        found(n,c)
        expect(founder(c)==n.ID,"eligible adult own-lineage bearer cannot explicitly be appointed")
        unchanged(n)
    end)
    test(c.."/wrong-lineage-denied",function()
        local n=actor(11,30,{wrong})
        found(n,c)
        expect(not founder(c) and not n.features["NR_Blood_"..c],"wrong blood was converted to founder's lineage")
        expect(not next(unlocks) and #learns==0,"failed foundation granted a law or book")
    end)
    test(c.."/occupied-role",function()
        local a,b=actor(12,30),actor(13,30)
        found(a,c)
        expect(founder(c)==a.ID,"test precondition: original founder wasn't appointed")
        local old=count(law[c])
        found(b,c)
        expect(founder(c)==a.ID and count(law[c])==old,"occupied role granted to a second identical-name actor")
        expect(not b.features["NR_Blood_"..c],"second actor gained blood despite failure")
    end)
    test(c.."/underage-own-lineage-denied",function()
        local n=actor(14,17,{c})
        -- The family-book age also marks a known minor, matching the old public
        -- eligibility mechanism. A pre-existing lineage is not a role.
        m.family.members["p14"]={id=14,age=17,home=1,lines={[c]=true}}
        found(n,c)
        expect(not founder(c) and not next(unlocks),"minor gained founder role or law")
    end)
    test(c.."/combat-own-lineage-denied",function()
        local n=actor(15,18,{c})
        n.FightBody.IsFighting=true
        found(n,c)
        expect(not founder(c) and not next(unlocks),"founded during battle")
    end)
end
test("blood/regression-own-lines-not-chosen-school-or-donor-eyes",function()
    local n=actor(20,25,{"Hyuga","Uzumaki"})
    n.features.NR_Eye_Mangekyo=true
    local b=C:Blood(n)
    expect(b.Hyuga and b.Uzumaki and not b.Uchiha and not b.Senju,"mixed inherited lineage or donated eye confused with blood")
    local p=C:Select(n)
    expect(p and p.clan,"eligible mixed carrier could not be selected")
    C:Rotate(n,p,"school")
    b=C:Blood(n)
    expect(b.Hyuga and b.Uzumaki and not b.Uchiha,"changing practice school changed inherited lineage")
end)
say(("Founder integration contract: %d passed, %d failed, %d errors (not ACS engine verification)"):format(pass,fail,err))
os.exit(err>0 and 2 or (fail>0 and 1 or 0))

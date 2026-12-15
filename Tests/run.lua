-- Offline regression tests. Run from addon root with lua Tests/run.lua or texlua Tests/run.lua.
unpack=unpack or table.unpack
local S={}; local n=0
local function load(p) assert(loadfile(p))('SaritusHealCraft',S) end
for _,p in ipairs({'Core/Init.lua','Classes/Priest/Data.lua','Engine/Calculator.lua','Engine/Analysis.lua','Core/Character.lua'}) do load(p) end
local function ok(v,msg) n=n+1; assert(v,msg or 'assertion failed') end
local function near(a,b,msg) ok(math.abs(a-b)<.00001,(msg or 'value')..': '..tostring(a)..' ~= '..tostring(b)) end
local function spell(key,r) for _,s in ipairs(S.Priest.spells) do if s.key==key and s.rank==r then return s end end error('missing spell') end
-- Release version comes from addon metadata; untagged sources remain usable.
local originalModern,originalLegacy=C_AddOns,GetAddOnMetadata
local tag=string.format('v%d.%d',42,7)
local function mockVersion(value)
  C_AddOns={GetAddOnMetadata=function(name,key)
    assert(name=='SaritusHealCraft' and key=='Version')
    return value
  end}
  local ns={}; assert(loadfile('Core/Init.lua'))('SaritusHealCraft',ns); return ns.version
end
ok(mockVersion(tag)==tag,'packaged Git tag is shown as-is')
ok(mockVersion('@project-version@')=='Development','unpackaged source')
ok(mockVersion(tag..'.0')=='Development','invalid release format')
ok(mockVersion(tag..'-abc123')=='Development','untagged package')
C_AddOns=nil; GetAddOnMetadata=function() return tag end
local legacy={}; assert(loadfile('Core/Init.lua'))('SaritusHealCraft',legacy); ok(legacy.version==tag,'legacy metadata API')
C_AddOns,GetAddOnMetadata=originalModern,originalLegacy
ok(S.version=='Development','offline version fallback')
S.LoadSettings()
local c={level=60,race='Dwarf',power=500,crit=20,haste=0,mana=6000,spirit=200,intellect=300,talents={},known={},api={},talentOverrides={},settings=S.Copy(S.defaults),conditions={litany=true,hope=true,inner=true},classData=S.Priest,manaProc=0,cooldownReduction=0}
local ids={}; for _,s in ipairs(S.Priest.spells) do ok(not ids[s.id],'duplicate spell ID'); ids[s.id]=true; ok(s.min<=s.max and s.mana>=0 and s.coefficient>=0 and s.level<=60,'invalid data') end
near(S.Downrank(60,34,c.settings),.55); near(S.Downrank(60,46,c.settings),1); near(S.Downrank(60,1,c.settings),.1)
local g=spell('greater',5); local r=S.Calculate(g,c); near(r.amount,(1960+500*3/3.5)*1.1); near(r.hpm,r.amount/710); near(r.hps,r.amount/3); ok(r.casts==8)
c.talents={healing=3,improved=3,fury=5}; r=S.Calculate(g,c); near(r.amount,(1960+500*3/3.5)*1.1*1.1); near(r.cast,2.5); near(r.cost,603)
c.talents.litany=2; local cond=S.Calculate(g,c,1,true); near(cond.refund,71); near(cond.net,532)
c.talents.inner=1; cond=S.Calculate(g,c,1,true); ok(cond.cost==0 and cond.hpm==nil and not cond.standard)
c.talents={renew=3}; r=S.Calculate(spell('renew',10),c); near(r.amount,1330*1.15*1.1); near(r.tick,r.amount/5); near(r.delivery,r.amount/15); near(r.hps,r.amount/1.5)
c.talents={binding=1}; r=S.Calculate(spell('flash',7),c); near(r.binding,r.heal/3); near(r.amount,r.heal)
c.talents={aegis=3}; r=S.Calculate(g,c); near(r.aegis,math.min(1200,(1960+500*3/3.5)*1.5*.15)*.2); near(r.amount,r.heal+r.absorption)
c.talents={shield=3,soul=1,mental=3}; r=S.Calculate(spell('shield',10),c); near(r.absorption,(928+50)*1.2); near(r.heal,0); near(r.cost,382); near(r.cooldown,0)
c.talents={penance=1,mending=1,nova=1}; r=S.Calculate(spell('penance',4),c); near(r.amount,(425+500*.19)*1.1*3); near(r.cast,2); near(r.tick,r.amount/3)
r=S.Calculate(spell('mending',3),c,5); near(r.amount,(413+500*.43)*1.1*5)
local rows=S.Rows(c,'multi'); local count=0; for _,v in ipairs(rows) do if v.spell.key=='prayer' and v.rank==5 then count=count+1; near(v.amount,v.perTarget*v.targets) end end; ok(count==5,'five group rows')
local f,dom=S.Frontier({{id='a',standard=true,hps=4,hpm=4},{id='b',standard=true,hps=3,hpm=3},{id='c',standard=true,hps=5,hpm=2}}); ok(#f==2 and dom.b and not dom.a)
local single=S.Rows(c,'single'); local filtered=S.Filter(single,{hideUnlearned=true,highest=true}); for _,v in ipairs(filtered) do if v.spell.key=='greater' then ok(v.rank==5) end end
S.Sort(single,{sort='hpm',descending=true}); ok(single[1].hpm>=single[2].hpm)
local family,breaks=S.Breakpoints(c,'greater',2000); ok(#family==5 and #breaks>=2,'breakpoints'); ok(breaks[1].spell.rank==5)
local original=S.Calculate(g,c).amount
c.rankOverrides={[g.id]={coefficient=1,min=1000,max=1000}}; near(S.Calculate(g,c).amount,original); c.rankOverrides=nil
near(S.Downrank(60,43),1); near(S.Downrank(60,42),.95); near(S.Downrank(60,25),.1)
local shield=S.Copy(c); shield.level=6; shield.power=0; shield.talents={}; near(S.Calculate(spell('shield',1),shield).amount,44*1.3)
shield.level=60; shield.talents={twin=5}; near(S.Calculate(spell('shield',10),shield).amount,928)
shield.talents={soul=1,mental=3}; shield.disciplineTuning=true; near(S.Calculate(spell('shield',10),shield).cost,180)
shield.talents={penance=1,twin=5}; shield.power=500; near(S.Calculate(spell('penance',4),shield).amount,(850+500*.19)*1.1*3)
shield.disciplineTuning=false; near(S.Calculate(spell('penance',4),shield).amount,(425+500*.19)*1.1*3)
local detect={classData=S.Priest,talents={soul=1,mental=3},api={[10901]={cost=180}}}; ok(S.DetectDisciplineTuning(detect)==true)
detect.api[10901].cost=382; ok(S.DetectDisciplineTuning(detect)==false)
SaritusHealCraftDB.rankGrace=99; SaritusHealCraftDB.holyCritMode='included'; S.LoadSettings(); ok(S.db.rankGrace==nil and S.db.holyCritMode==nil and S.overrides.ranks==nil)
-- Live diagnostic costs observed on build 71139 (31/20 Discipline/Holy).
local d=S.Copy(c); d.talents={improved=3,mental=3,soul=1,fury=5}; d.haste=15
for _,case in ipairs({{'greater',1,314},{'renew',2,58},{'nova',1,166},{'penance',1,127},{'penance',3,229},{'shield',10,382}}) do
  local v=S.Calculate(spell(case[1],case[2]),d); near(v.cost,case[3]); ok(v.costSource=='model')
end
near(S.Calculate(spell('greater',1),d).cast,2.5/1.15)
-- Mocked client data with effective stats, trait tree, equipped Virtuous pieces and auras.
local combat=false; function InCombatLockdown() return combat end
function UnitClass() return 'Priest','PRIEST' end; function UnitRace() return 'Dwarf','Dwarf' end; function UnitLevel() return 60 end
function GetBuildInfo() return '1.60.1','71139','',16001 end
function GetSpellBonusHealing() return 500 end; function GetSpellCritChance() return 20 end; function UnitSpellHaste() return 0 end
function UnitStat(_,i) return i==4 and 300 or 200,i==4 and 300 or 200 end; function UnitPowerMax() return 6000 end; function GetManaRegen() return 20,10 end
function GetInventoryItemID(_,slot) if slot<=4 then return 22077+slot end end
function GetInventoryItemLink(_,slot) if slot<=4 then return 'item:'..(22077+slot) end end
Enum={SpellBookSpellBank={Player=0}}; C_SpellBook={IsSpellKnown=function(id) return id==g.id or id==2060 end}
C_Spell={GetSpellName=function(id) if id==14901 then return 'Spiritual Guidance' end end,GetSpellInfo=function() return {castTime=2500} end,GetSpellPowerCost=function(id) return {{type=0,cost=id==g.id and 604 or 315}} end}
C_SpecializationInfo={GetActiveSpecGroup=function() return 1 end,GetCombatConfigIDForSpecGroup=function() return 11 end}
C_Traits={GetConfigInfo=function() return {treeIDs={12}} end,GetTreeNodes=function() return {13} end,GetNodeInfo=function() return {activeRank=5,activeEntry={entryID=14}} end,GetEntryInfo=function() return {definitionID=15} end,GetDefinitionInfo=function() return {spellID=14901} end}
C_Item={GetItemInfo=function() return 'Virtuous item' end}; C_UnitAuras={GetAuraDataByIndex=function() end}
S.conditions={litany=true,hope=true}; local live=S.Scan(); ok(live and live.talents.guidance==5); ok(live.sets.virtuous==4); ok(S.baseline~=nil)
local ctx=S.Context(); near(ctx.power,500); ok(ctx.manaProc==10); near(S.Calculate(g,ctx).cost,604); near(S.Calculate(g,ctx).net,594)
S.overrides.stats.spirit=240; ctx=S.Context(); near(ctx.power,510); ok(ctx.useAPI); S.overrides.stats.spirit=nil
S.overrides.sets['virtuous:6']=true; ctx=S.Context(); near(ctx.power,523); S.overrides.sets={}
S.db.includeBuffs=false; ctx=S.Context(); ok(ctx.baselineValid); near(ctx.power,500); ok(ctx.useAPI); near(S.Calculate(g,ctx).cost,604)
S.baseline=nil; ctx=S.Context(); ok(not ctx.baselineValid and ctx.useAPI); ok(ctx.snapshotSource=='live'); near(S.Calculate(g,ctx).cost,604); ok(S.Calculate(g,ctx).costSource=='client')
S.overrides.stats.power=700; ctx=S.Context(); ok(ctx.useAPI); near(S.Calculate(g,ctx).cost,604)
S.overrides.stats.haste=15; ctx=S.Context(); ok(ctx.useAPICost and not ctx.useAPITiming); near(S.Calculate(g,ctx).cast,3/1.15)
S.overrides.stats={}; S.overrides.talents.improved=3; ctx=S.Context(); ok(not ctx.useAPICost and not ctx.useAPITiming); near(S.Calculate(g,ctx).cost,603); S.overrides.talents={}
ctx=S.Context(); local tsv=S.ExportSpells(ctx,S.Rows(ctx,'single')); ok(tsv:find('Cost source',1,true) and tsv:find('Greater Heal',1,true) and tsv:find('client',1,true))
-- v1.2 crit school heuristic and manual modes, from v1.1 diagnostic character.
local raw={crit=6.0752000808716,talents={holycrit=5},critSchools={[2]=6.0752,[3]=6.0752,[4]=6.0752,[5]=6.0752,[6]=6.0752,[7]=6.0752}}
local cr,delta,mode=S.ResolveHolyCrit(raw,{holycrit=5},'auto'); near(cr,11.0752000808716); near(delta,5); ok(mode=='separate')
cr,delta,mode=S.ResolveHolyCrit(raw,{holycrit=2},'auto'); near(cr,8.0752000808716); near(delta,2)
raw.crit=11.0752; raw.critSchools[2]=11.0752; cr,delta,mode=S.ResolveHolyCrit(raw,{holycrit=5},'auto'); near(cr,11.0752); near(delta,0); ok(mode=='included')
cr=S.ResolveHolyCrit(raw,{holycrit=2}); near(cr,8.0752)
raw.crit=6.0752; raw.critSchools={}; cr,delta,mode=S.ResolveHolyCrit(raw,{holycrit=5},'auto'); near(cr,11.0752); ok(mode=='separate')
-- Confirm exact live stat override takes precedence and no talent double counting.
S.live.crit=6.0752; S.live.talents.holycrit=5; S.live.critSchools={[2]=6.0752,[3]=6.0752,[6]=6.0752}; S.db.includeBuffs=true
ctx=S.Context(); near(ctx.crit,11.0752); near(ctx.rawCrit,6.0752)
S.overrides.stats.crit=17; ctx=S.Context(); near(ctx.crit,17); S.overrides.stats.crit=nil
S.db.holyCritMode='included'; ctx=S.Context(); near(ctx.crit,11.0752); S.db.holyCritMode=nil
local diag=S.DiagnosticText(ctx); ok(diag:find('Raw client Holy crit:',1,true) and diag:find('Set pieces and modeled bonuses:',1,true))
local tsv2=S.ExportSpells(ctx,S.Rows(ctx,'single')); ok(tsv2:find('Effective crit pct',1,true) and tsv2:find('Mana gained',1,true))
ok(S.Calculate(spell('shield',10),ctx).delivery==nil); ok(S.Calculate(spell('mending',3),ctx).delivery==nil)
combat=true; ok(S.Scan()==nil); combat=false
-- UI smoke test with basic frame API mocks. This checks Lua callbacks, not actual rendering/API signatures.
local frames={}; local methods={}; local function noop() end
local function frame(parent) local o={parent=parent,width=900,height=650,shown=true,scripts={},text='',scrollValue=0}; frames[#frames+1]=o; return setmetatable(o,{__index=function(_,k) return methods[k] or (k:match('^Set') or k:match('^Register') or k:match('^Enable') or k:match('^Clear') or k:match('^Update') or k:match('^Highlight') or k:match('^Start') or k:match('^Stop') or k:match('^Unregister')) and noop or nil end}) end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetWidth(w) self.width=w end; function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width end; function methods:GetHeight() return self.height end
function methods:GetFrameLevel() return 1 end; function methods:GetFont() return 'font.ttf' end
function methods:GetPoint() return 'CENTER',nil,'CENTER',0,0 end
function methods:CreateFontString() return frame(self) end; function methods:CreateTexture() return frame(self) end; function methods:CreateLine() return frame(self) end
function methods:SetText(t) self.text=t end; function methods:GetText() return self.text end
function methods:GetVerticalScroll() return self.scrollValue end; function methods:GetVerticalScrollRange() return 10000 end; function methods:SetVerticalScroll(v) self.scrollValue=v end
function methods:IsShown() return self.shown end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:Show() local old=self.shown; self.shown=true; if not old and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local old=self.shown; self.shown=false; if old and self.scripts.OnHide then self.scripts.OnHide(self) end end
function CreateFrame(_,_,p) return frame(p) end
UIParent=frame(); GameFontHighlightSmall=frame(); ChatFontNormal=frame(); GameTooltip=frame(); UISpecialFrames={}; tinsert=table.insert
SlashCmdList={}; function IsLoggedIn() return false end
load('UI/Widgets.lua'); load('UI/Main.lua'); load('Core/Events.lua'); local ev=frames[#frames]; ev.scripts.OnEvent(ev,'ADDON_LOADED','SaritusHealCraft')
local sortButton=S.W.NewButton(UIParent); S.W.SortIndicator(sortButton,true); ok(sortButton.sortBars[1]:IsShown() and sortButton.sortBars[1]:GetWidth()==8); S.W.SortIndicator(sortButton,false); ok(sortButton.sortBars[1]:GetWidth()==2); S.W.ButtonState(sortButton,'Other',function() end,false); ok(not sortButton.sortBars[1]:IsShown())
S.UI:Toggle(); ok(S.UI.frame:IsShown()); for _,tab in ipairs({'Spells','Analysis','Character','Settings'}) do S.UI.tab=tab; S.UI:Render(true); ok(not S.UI.rendering,'render '..tab) end
S.UI.tab='Analysis'; S.db.graph='breakpoints'; S.UI:Render(); ok(not S.UI.rendering)
ctx=S.Context(); S.UI:Details(S.Calculate(g,ctx),ctx); ok(S.UI.details:IsShown()); S.UI:CopyText(S.DiagnosticText(ctx),'Test'); ok(S.UI.copyFrame:IsShown())
combat=true; ev.scripts.OnEvent(ev,'PLAYER_REGEN_DISABLED'); ok(not S.UI.frame:IsShown()); S.UI:Toggle(); ok(not S.UI.frame:IsShown()); combat=false; ev.scripts.OnEvent(ev,'PLAYER_REGEN_ENABLED'); ok(not S.UI.frame:IsShown())
print('PASS: '..n..' assertions (engine, character scanner, mocked UI, combat guard)')

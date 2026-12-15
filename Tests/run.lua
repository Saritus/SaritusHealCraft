-- Offline regression tests. Run from addon root with lua Tests/run.lua or texlua Tests/run.lua.
unpack=unpack or table.unpack
local S={}; local n=0
local function load(p) assert(loadfile(p))('SaritusHealCraft',S) end
for _,p in ipairs({'Core/Init.lua','Classes/Priest/Data.lua','Classes/Shaman/Data.lua','Classes/Shaman/Mechanics.lua','Engine/Calculator.lua','Engine/Analysis.lua','Core/Character.lua'}) do load(p) end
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
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsMouseOver() return self.mouseOver==true end
function methods:IsMouseMotionFocus() return self.motionFocus==true end
function methods:EnableMouse(v) self.mouseEnabled=v end
function methods:SetMouseMotionEnabled(v) self.motionEnabled=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:SetFrameLevel(v) self.level=v end
function methods:GetStringWidth() return #self.text*7 end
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
-- UI cleanup: filters remain on Spells, exports are consolidated, hover is name-only.
local function visibleText(pool,kind)
  local found={}
  for _,widget in ipairs(pool.items[kind] or {}) do
    if widget:IsShown() and widget.label then found[widget.label:GetText()]=widget end
  end
  return found
end
S.UI.tab='Settings'; S.UI:Render(true)
local texts=visibleText(S.UI.pool,'text'); local buttons=visibleText(S.UI.pool,'button')
for _,name in ipairs({'Highest ranks only','Hide unlearned spells','Group spell families','Hide dominated ranks','Include live buffs','Show activated-condition rows'}) do ok(not texts[name],'no duplicate setting: '..name) end
ok(texts['Show minimap launcher'] and texts['Window scale (0.7–1.3)'],'global display settings retained')
ok(buttons['Copy diagnostics'] and buttons['Copy all spell data'] and not buttons['Copy visible spell data'],'consolidated exports')
buttons['Copy all spell data'].scripts.OnClick(); ok(S.UI.copyFrame:IsShown()); local exported=S.UI.copyFrame.edit:GetText(); ok(exported:find('Greater Heal',1,true) and exported:find('Prayer of Healing',1,true),'all-view export retained'); S.UI.copyFrame:Hide()
S.UI.tab='Spells'; S.UI:Render(true); buttons=visibleText(S.UI.pool,'button')
for _,name in ipairs({'Highest ranks','Hide unlearned','Group spells','Hide dominated','Include buffs','Activated conditions'}) do ok(buttons['[x] '..name] or buttons['[ ] '..name],'local control: '..name) end
S.UI.tab='Analysis'; S.db.view='single'; S.db.graph='frontier'; S.UI.category=nil; S.UI:Render(true)
local hoverCount=0; local firstDot
for _,dot in ipairs(S.UI.pool.items.dot or {}) do
  if dot:IsShown() then
    hoverCount=hoverCount+1; firstDot=firstDot or dot
    dot.scripts.OnEnter(dot)
    local tip=S.UI.pool.dotHover
    ok(tip and tip:IsShown() and tip.parent==UIParent and tip.strata=='TOOLTIP' and tip.mouseEnabled==false,'independent visible hover popup')
    ok(dot.mouseEnabled and dot.motionEnabled and dot:GetWidth()>=12,'point mouse hit area')
    local value=tip.label:GetText()
    ok(value:match(' R%d+') and not value:find('HPS',1,true) and not value:find('HPM',1,true) and not value:find('\n',1,true),'spell-name-only chart hover')
    ok(not (S.UI.details and S.UI.details:IsShown()),'hover does not open details')
    dot.scripts.OnLeave(dot); ok(not tip:IsShown(),'hover clears')
  end
end
ok(hoverCount>0,'chart hover tested')
-- Shared GameTooltip can be suppressed by other UI code: chart labels must not use it.
GameTooltip:Hide(); local savedSetText=GameTooltip.SetText
GameTooltip.SetText=function() error('chart must not use shared GameTooltip') end
firstDot.mouseOver=true; S.UI.scroll.mouseOver=true
S.UI.frame.scripts.OnUpdate(S.UI.frame,.05)
local tip=S.UI.pool.dotHover; ok(tip:IsShown() and tip.owner==firstDot and not GameTooltip:IsShown(),'polling works without OnEnter or shared tooltip')
S.UI:Render(); ok(not tip:IsShown(),'redraw hides old popup'); S.UI.frame.scripts.OnUpdate(S.UI.frame,.05); ok(tip:IsShown(),'stationary mouse after redraw')
S.UI.scroll.mouseOver=false; S.UI.frame.scripts.OnUpdate(S.UI.frame,.05); ok(not tip:IsShown(),'outside viewport clears popup')
S.UI.scroll.mouseOver=true; firstDot.mouseOver=false; S.UI.frame.scripts.OnUpdate(S.UI.frame,.05); ok(not tip:IsShown(),'leaving point clears popup')
firstDot.motionFocus=true; S.UI.frame.scripts.OnUpdate(S.UI.frame,.05); ok(tip:IsShown(),'motion focus fallback')
firstDot.scripts.OnClick(firstDot); ok(S.UI.details:IsShown() and not tip:IsShown(),'click hides label and opens details')
S.UI.frame.scripts.OnUpdate(S.UI.frame,.05); ok(not tip:IsShown(),'modal blocks hover'); S.UI.details:Hide()
S.UI.frame.scripts.OnUpdate(S.UI.frame,.05); ok(tip:IsShown(),'hover resumes after modal closes')
S.UI.frame:Hide(); ok(not tip:IsShown(),'window closure clears popup'); S.UI.frame:Show()
firstDot.motionFocus=false; S.UI.scroll.mouseOver=false; GameTooltip.SetText=savedSetText

-- Confirm clicking still opens details, independently of hover.
for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then dot.scripts.OnClick(); ok(S.UI.details:IsShown()); S.UI.details:Hide(); break end end
local oldContext=S.Context; S.Context=function() local c=oldContext(); c.warnings={}; return c end; S.UI:Render(); ok(S.UI.footer:GetText()=='','no boilerplate footer'); S.Context=oldContext
S.Context=function() local c=oldContext(); c.warnings={'Useful warning'}; return c end; S.UI:Render(); ok(S.UI.footer:GetText()=='Useful warning','actual warnings retained'); S.Context=oldContext
S.UI.tab='Analysis'; S.db.graph='breakpoints'; S.UI:Render(); ok(not S.UI.rendering)
ctx=S.Context(); S.UI:Details(S.Calculate(g,ctx),ctx); ok(S.UI.details:IsShown()); S.UI:CopyText(S.DiagnosticText(ctx),'Test'); ok(S.UI.copyFrame:IsShown())
combat=true; ev.scripts.OnEvent(ev,'PLAYER_REGEN_DISABLED'); ok(not S.UI.frame:IsShown()); S.UI:Toggle(); ok(not S.UI.frame:IsShown()); combat=false; ev.scripts.OnEvent(ev,'PLAYER_REGEN_ENABLED'); ok(not S.UI.frame:IsShown())
-- Shaman mechanics and actual class dispatch (mocked Forever client).
local H=S.Shaman
local function sham(key,r) for _,v in ipairs(H.spells) do if v.key==key and v.rank==r then return v end end error('missing shaman rank') end
local sh={class='SHAMAN',classData=H,level=60,power=350,crit=20,haste=0,mana=6000,spirit=200,intellect=300,talents={improvedHW=5,tidalFocus=5,tidalMastery=5,healingWay=3,purification=5,restorative=5,totemic=5,riptide=1,tide=1,water=1,swiftness=1},known={},api={},setEffects={},settings=S.Copy(S.defaults),conditions={riptide=true,swiftness=false},talentOverrides={},shamanTuning=false}
local hw=sham('hw',10); local lhw=sham('lhw',6); local ch=sham('chain',3); local rip=sham('riptide',3); local stream=sham('stream',5); local spring=sham('spring',4); local tide=sham('tide',4); local water=sham('water',1)
ok(#H.spells==36,'all modeled shaman ranks'); local ids={}; for _,sp in ipairs(H.spells) do ok(not ids[sp.id],'unique spell ID'); ids[sp.id]=true; sh.known[sp.id]=true end
local hw0=S.Calculate(hw,sh,1,false); near(hw0.heal,(1615+300)*1.10*1.25*1.10); near(hw0.cast,2.5); near(hw0.cost,589); near(hw0.hpm,hw0.heal/hw0.net)
local ch1=S.Calculate(ch,sh,1,false); local ch2=S.Calculate(ch,sh,2,false); local ch3=S.Calculate(ch,sh,3,false)
near(ch2.heal,ch1.heal*1.5); near(ch3.heal,ch1.heal*1.75); near(ch3.jumpHeals[2],ch1.heal*.5); near(ch3.jumpHeals[3],ch1.heal*.25); near(S.Calculate(ch,sh,5,false).targets,3); near(ch3.cost,385)
near(S.Calculate(ch,sh,3,true).heal,ch3.heal*1.25); sh.setEffects.riptideBonus=.25; near(S.Calculate(ch,sh,3,true).heal,ch3.heal*1.50); sh.setEffects={}
local oldRip=S.Calculate(rip,sh,1,false); near(oldRip.coefficient,.5); near(oldRip.ticks,5); near(oldRip.cooldown,12); near(oldRip.heal,(805+175)*1.1*1.1)
sh.shamanTuning=true; local newRip=S.Calculate(rip,sh,1,false); near(newRip.coefficient,1.2); near(newRip.ticks,6); near(newRip.cooldown,8); near(newRip.heal,(966+420)*1.1*1.1); near(S.Calculate(hw,sh,1,false).cast,2); near(S.Calculate(hw,sh,1,false).cost,558); near(S.Calculate(ch,sh,3,false).cast,2); near(S.Calculate(ch,sh,3,true).heal,ch3.heal*1.5)
sh.setEffects={riptideCD=1,chainCast=.5}; near(S.Calculate(rip,sh,1,false).cooldown,7); near(S.Calculate(ch,sh,3,false).cast,1.5); sh.setEffects={}
sh.conditions.swiftness=true; near(S.Calculate(hw,sh,1,true).cast,0); near(S.Calculate(hw,sh,1,true).occupied,1.5); sh.conditions.swiftness=false
local st=S.Calculate(stream,sh,5,false); near(st.ticks,150); near(st.duration,300); near(st.tick,(11+.022*350)*1.5); near(st.heal,st.tick*150*5); near(st.delivery,st.heal/300); near(st.cost,60); ok(st.separate and st.standard)
local sp=S.Calculate(spring,sh,1,false); near(sp.manaGain,10*1.25*150); near(sp.partyMana,sp.manaGain*5); ok(sp.hpm==nil and not sp.standard)
local mt=S.Calculate(tide,sh,1,false); near(mt.manaGain,290*1.25*4); near(mt.cooldown,300)
local ws=S.Calculate(water,sh,1,false); near(ws.manaGain,360); sh.relic={waterCharges=1}; near(S.Calculate(water,sh,1,false).manaGain,480); sh.relic={hwCost=.05}; near(S.Calculate(hw,sh,1,false).cost,530); sh.relic={lhwCrit=4}; near(S.Calculate(lhw,sh,1,false).crit,.24); sh.relic={riptideCost=.05}; near(S.Calculate(rip,sh,1,false).cost,197); sh.relic=nil
local multi=S.Rows(sh,'multi'); local single=S.Rows(sh,'single'); ok(#multi==34 and #single==28,'row counts'); local h,m=S.Leaders(multi); ok(h and h.spell.key=='chain' and m.spell.key=='chain'); h,m=S.Leaders(multi,'totem'); ok(h.spell.key=='stream' and m.spell.key=='stream'); local f=S.Frontier(multi,'totem'); ok(#f>0); local f2=S.Frontier(multi); for _,v in ipairs(f2) do ok(v.spell.key=='chain') end
sh.settings.conditional=true; local has=false; for _,v in ipairs(S.Rows(sh,'multi')) do if v.condition and v.spell.key=='chain' then has=true end end; ok(has); sh.settings.conditional=false
local ranks,breaks=S.Breakpoints(sh,'hw',1000); ok(#ranks==10 and #breaks>0); ok(S.ExportSpells(sh,multi):find('Jump 3',1,true))
sh.api={[hw.id]={cost=558,cast=2}}; local tuning,src=H.DetectTuning(sh); ok(tuning and src:find('Live')); sh.api[hw.id]={cost=589,cast=2.5}; tuning=H.DetectTuning(sh); ok(not tuning); sh.api={}; ok(not H.DetectTuning(sh))
sh.api[hw.id]={cost=555,cast=2.1}; sh.useAPICost=true; sh.useAPITiming=true; local actual=S.Calculate(hw,sh,1,false); near(actual.cost,555); near(actual.cast,2.1); ok(actual.costSource=='client' and actual.castSource=='client')
-- Live scanner switches by UnitClass and scans the Nature school, set/relic IDs and trait IDs.
local oldUnitClass,oldCrit,oldKnown,oldCosts,oldInfo,oldID,oldLink,oldItem,oldNodes,oldNode,oldEntry,oldDef=UnitClass,GetSpellCritChance,C_SpellBook.IsSpellKnown,C_Spell.GetSpellPowerCost,C_Spell.GetSpellInfo,GetInventoryItemID,GetInventoryItemLink,C_Item.GetItemInfo,C_Traits.GetTreeNodes,C_Traits.GetNodeInfo,C_Traits.GetEntryInfo,C_Traits.GetDefinitionInfo
function UnitClass() return 'Shaman','SHAMAN' end
function GetSpellCritChance(school) return school==4 and 12 or 8 end
C_SpellBook.IsSpellKnown=function(id) return ids[id]==true end
C_Traits.GetTreeNodes=function() return {593,594,129404,613,129384,590,29187} end
C_Traits.GetNodeInfo=function(_,id) return {activeRank=(id==29187 and 0 or id==129404 and 2 or (id==129384 or id==590) and 1 or 5),activeEntry={entryID=id}} end
C_Traits.GetEntryInfo=function(_,id) return {definitionID=id} end
C_Traits.GetDefinitionInfo=function(id) return {spellID=id} end
GetInventoryItemID=function(_,slot) if slot==18 then return 23200 elseif slot<=5 then return 16665+slot end end
GetInventoryItemLink=function(_,slot) local id=GetInventoryItemID('player',slot); if id then return 'item:'..id end end
C_Item.GetItemInfo=function() return 'Shaman item' end
C_Spell.GetSpellPowerCost=function(id) local mana; for _,sp in ipairs(H.spells) do if sp.id==id then mana=sp.mana*(sp.totem and 1 or .9) end end; return {{type=0,cost=mana}} end
C_Spell.GetSpellInfo=function(id) return {castTime=id==hw.id and 3000 or 0} end
S.overrides.stats.power=999; live=S.Scan(); ok(live.class=='SHAMAN' and live.classData==H and live.talents.tidalFocus==5 and live.talents.tidalMastery==5); near(live.crit,12); ok(live.sets.elements==5 and live.relic.waterCharges==1); ok(S.overrides.stats.power==nil and S.baseline.class=='SHAMAN'); ctx=S.Context(); near(ctx.crit,17); near(ctx.power,500); ok(ctx.shamanTuning); ok(S.DiagnosticText(ctx):find('Raw client Nature crit:',1,true)); near(S.Calculate(water,ctx,1,false).manaGain,480)
ok(live.talentSeen.naturalGrace and live.talents.naturalGrace==0,'unallocated Natural Grace recognized by spell ID'); S.overrides.stats.power=1000; ctx=S.Context(); near(ctx.detectedStats.power,500); near(ctx.snapshotStats.power,500); near(ctx.power,1000); ok(S.DiagnosticText(ctx):find('stats.power=1000',1,true)); S.overrides.stats.power=nil; ctx=S.Context(); ok(S.DiagnosticText(ctx):find('Active temporary overrides: none',1,true))
S.overrides.talents.thundering=0; ctx=S.Context(); near(ctx.crit,12); S.overrides.talents.thundering=nil
S.overrides.stats.intellect=354; ctx=S.Context(); near(ctx.crit,18); near(ctx.power,516.2); S.overrides.stats.intellect=nil
S.UI:Toggle(); ok(S.UI.frame:IsShown()); for _,view in ipairs({'single','multi'}) do S.db.view=view; for _,tab in ipairs({'Spells','Analysis','Character','Settings'}) do S.UI.tab=tab; S.UI:Render(true); ok(not S.UI.rendering,'shaman render '..view..' '..tab) end end
S.UI.tab='Analysis'; S.db.graph='frontier'; S.UI.category='totem'; S.UI:Render(); ok(not S.UI.rendering); S.db.graph='breakpoints'; S.UI:Render(); ok(not S.UI.rendering); S.UI:Details(S.Calculate(ch,S.Context(),3,false),S.Context()); ok(S.UI.details:IsShown()); S.UI:Details(S.Calculate(water,S.Context(),1,false),S.Context()); ok(S.UI.details:IsShown()); S.UI:Toggle()
UnitClass,GetSpellCritChance,C_SpellBook.IsSpellKnown,C_Spell.GetSpellPowerCost,C_Spell.GetSpellInfo,GetInventoryItemID,GetInventoryItemLink,C_Item.GetItemInfo,C_Traits.GetTreeNodes,C_Traits.GetNodeInfo,C_Traits.GetEntryInfo,C_Traits.GetDefinitionInfo=oldUnitClass,oldCrit,oldKnown,oldCosts,oldInfo,oldID,oldLink,oldItem,oldNodes,oldNode,oldEntry,oldDef
S.overrides.stats.power=999; live=S.Scan(); ok(live.class=='PRIEST' and live.classData==S.Priest and S.overrides.stats.power==nil and S.baseline.class=='PRIEST'); ok(S.Rows(S.Context(),'single')[1].spell.class~='SHAMAN')
-- Regression replay from a level-60 live Shaman, build 71427, pre-maintenance.
-- Client-reported spell data; numerical healing is not an observed combat sample.
local replay=S.Copy(sh); replay.classData=H; replay.shamanTuning=false; replay.level=60; replay.power=1000; replay.crit=25.977201461792; replay.haste=15; replay.mana=4060
replay.talents={improvedHW=5,tidalFocus=5,tidalMastery=5,healingWay=3,purification=5,restorative=5,totemic=0,riptide=1,tide=1,water=1,swiftness=1}; replay.relic={waterCharges=1}; replay.setEffects={}; replay.api={}; replay.known={}; replay.useAPICost=true; replay.useAPITiming=true
local liveRanks={
  {331,true,24,0.87},
  {332,true,43,1.304},
  {547,true,76,1.739},
  {913,true,147,2.174},
  {939,true,190,2.174},
  {959,true,252,2.174},
  {8005,true,323,2.174},
  {10395,true,418,2.174},
  {10396,true,532,2.174},
  {25357,false,nil,nil},
  {8004,true,100,1.304},
  {8008,true,138,1.304},
  {8010,true,176,1.304},
  {10466,true,223,1.304},
  {10467,true,290,1.304},
  {10468,true,361,1.304},
  {1064,true,247,2.174},
  {10622,true,299,2.174},
  {10623,true,385,2.174},
  {408521,true,142,0},
  {1239242,true,171,0},
  {1239243,true,218,0},
  {5394,true,40,0},
  {6375,true,50,0},
  {6377,true,60,0},
  {10462,true,70,0},
  {10463,true,80,0},
  {5675,true,40,0},
  {10495,true,60,0},
  {10496,true,80,0},
  {10497,true,100,0},
  {16190,true,10,0},
  {17354,true,20,0},
  {17359,true,30,0},
  {1325256,true,60,0},
  {408510,true,nil,0},
}
for _,v in ipairs(liveRanks) do replay.known[v[1]]=v[2]; replay.api[v[1]]={cost=v[3],cast=v[4]} end
local tuned,reason=H.DetectTuning(replay); ok(not tuned and reason:find('32 pre-maintenance matches',1,true),'live tuning replay')
local allRows={}; for _,view in ipairs({'single','multi'}) do for _,r in ipairs(S.Rows(replay,view)) do allRows[#allRows+1]=r end end
ok(#allRows==62,'live export row count')
for _,r in ipairs(allRows) do
  local a=replay.api[r.spell.id]; ok(r.eligible==replay.known[r.spell.id],'live rank eligibility')
  if r.eligible and a.cost then near(r.cost,a.cost); ok(r.costSource=='client') end
  if r.eligible and a.cast and a.cast>0 then near(r.cast,a.cast); ok(r.castSource=='client') end
end
near(S.Calculate(water,replay,1,false).manaGain,324.8)
near(S.Calculate(stream,replay,5,false).delivery,123.75)
print('PASS: '..n..' assertions (engine, character scanner, mocked UI, combat guard)')

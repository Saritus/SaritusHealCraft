-- Offline regression tests. Run from addon root with lua Tests/run.lua or texlua Tests/run.lua.
unpack=unpack or table.unpack
local S={}; local n=0
local function load(p) assert(loadfile(p))('SaritusHealCraft',S) end
-- Use the actual addon manifest, not a second hand-maintained load list.
-- The later phase is loaded after the mock frame API has been installed.
local function loadToc(uiPhase)
  local isUI=false
  for line in io.lines('SaritusHealCraft.toc') do
    local path=line:gsub('^\\239\\187\\191',''):match('^%s*(.-)%s*$'):gsub('\\','/')
    if path~='' and path:sub(1,1)~='#' then
      if path=='UI/Widgets.lua' then isUI=true end
      if isUI==uiPhase then load(path) end
    end
  end
end
loadToc(false)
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
c.talents={binding=1}; r=S.Calculate(spell('flash',7),c); near(r.binding,0); near(r.amount,r.heal); ok(r.targets==1 and not r.holyBinding)
local bound=S.Calculate(spell('flash',7),c,2); near(bound.binding,r.heal*.5); near(bound.amount,r.amount*1.5); ok(bound.targets==2 and bound.holyBinding); near(bound.cost,r.cost)
c.talents={aegis=3}; r=S.Calculate(g,c); near(r.aegis,math.min(1200,(1960+500*3/3.5)*1.5*.15)*.2); near(r.amount,r.heal+r.absorption)
c.talents={shield=3,soul=1,mental=3}; r=S.Calculate(spell('shield',10),c); near(r.absorption,(928+50)*1.2); near(r.heal,0); near(r.cost,382); near(r.cooldown,0)
c.talents={penance=1,mending=1,nova=1}; r=S.Calculate(spell('penance',4),c); near(r.amount,(425+500*.19)*1.1*3); near(r.cast,2); near(r.tick,r.amount/3)
r=S.Calculate(spell('mending',3),c,5); near(r.amount,(413+500*.43)*1.1*5)
local rows=S.Rows(c,'multi'); local count=0; for _,v in ipairs(rows) do if v.spell.key=='prayer' and v.rank==5 then count=count+1; near(v.amount,v.perTarget*v.targets) end end; ok(count==4,'four multi-target group rows')
local f,dom=S.Frontier({{id='a',standard=true,hps=4,hpm=4},{id='b',standard=true,hps=3,hpm=3},{id='c',standard=true,hps=5,hpm=2}}); ok(#f==2 and dom.b and not dom.a)
local single=S.Rows(c,'single'); local filtered=S.Filter(single,{hideUnlearned=true,highest=true}); for _,v in ipairs(filtered) do if v.spell.key=='greater' then ok(v.rank==5) end end
-- Rank filtering honors the availability toggle, including entirely unlearned families.
local partial=S.Copy(c); partial.known={[g.id]=false}
local allRanks=S.Rows(partial,'single')
local function checkHighest(rows,key,rank,available,expected)
  local count=0
  for _,row in ipairs(rows) do if row.spell.key==key then
    count=count+1; ok(row.rank==rank and row.eligible==available,'highest rank/availability')
  end end
  ok(count==expected,'highest rows count')
end
checkHighest(S.Filter(allRanks,{highest=true,hideUnlearned=false}),'greater',5,false,1)
checkHighest(S.Filter(allRanks,{highest=true,hideUnlearned=true}),'greater',4,true,1)
local learner=S.Copy(c); learner.level=1
checkHighest(S.Filter(S.Rows(learner,'single'),{highest=true,hideUnlearned=false}),'greater',5,false,1)
checkHighest(S.Filter(S.Rows(learner,'single'),{highest=true,hideUnlearned=true}),'greater',5,false,0)
local partialMulti=S.Copy(c)
local prayer5=spell('prayer',5); partialMulti.known={[prayer5.id]=false}
checkHighest(S.Filter(S.Rows(partialMulti,'multi'),{highest=true,hideUnlearned=false}),'prayer',5,false,4)
checkHighest(S.Filter(S.Rows(partialMulti,'multi'),{highest=true,hideUnlearned=true}),'prayer',4,true,4)
S.Sort(single,{sort='hpm',descending=true,grouped=true}); ok(single[1].hpm>=single[2].hpm)
for i=2,#single do if single[i].hpm then ok(single[i-1].hpm>=single[i].hpm,'sorting ignores obsolete grouping') end end
-- Independent normalized chart viewports, pan bounds and line clipping.
local fit={zoom=1,x=0,y=0}
local zoom=S.ChartZoom(fit,2,.75,.2)
near(zoom.zoom,2); near(zoom.x,.375); near(zoom.y,.1)
near(zoom.x+.75/zoom.zoom,.75); near(zoom.y+.2/zoom.zoom,.2)
local zoomOut=S.ChartZoom(zoom,.5,.75,.2); near(zoomOut.zoom,1); near(zoomOut.x,0); near(zoomOut.y,0)
local maxZoom=S.ChartZoom(fit,64); near(maxZoom.zoom,16)
local pan=S.ChartPan(zoom,10,-10); near(pan.x,.5); near(pan.y,0)
local x1,y1,x2,y2=S.ChartClip(-1,.5,2,.5,0,0,1,1); near(x1,0); near(x2,1); near(y1,.5); near(y2,.5)
x1,y1,x2,y2=S.ChartClip(.5,2,.5,-2,0,0,1,1); near(x1,.5); near(x2,.5); near(y1,1); near(y2,0)
x1,y1,x2,y2=S.ChartClip(-1,-1,2,2,0,0,1,1); near(x1,0); near(y1,0); near(x2,1); near(y2,1)
ok(S.ChartClip(-2,2,-1,2,0,0,1,1)==nil,'fully outside segment rejected')
ok(S.ChartClip(-1,.5,-1,.6,0,0,1,1)==nil,'parallel outside segment rejected')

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
SaritusHealCraftDB.rankGrace=99; SaritusHealCraftDB.holyCritMode='included'; SaritusHealCraftDB.grouped=true; S.LoadSettings(); ok(S.db.rankGrace==nil and S.db.holyCritMode==nil and S.overrides.ranks==nil and S.db.grouped==nil)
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
function methods:SetColorTexture(...) self.color={...} end
function methods:SetJustifyH(v) self.justifyH=v end
function methods:SetPoint(...) self.point={...} end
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
function methods:GetLeft() return self.left or 0 end; function methods:GetTop() return self.top or 0 end
function methods:GetEffectiveScale() return self.effectiveScale or 1 end
function methods:SetStartPoint(_,_,x,y) self.startX=x;self.startY=y end
function methods:SetEndPoint(_,_,x,y) self.endX=x;self.endY=y end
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
loadToc(true); local ev=frames[#frames]; ev.scripts.OnEvent(ev,'ADDON_LOADED','SaritusHealCraft')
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
ok(texts['Show minimap launcher'] and texts['Window scale (0.7–1.3)'] and texts['Color spells in analysis charts'],'global display settings retained')
ok(S.db.spellColors==false,'preserve original chart colors by default')
do
local colorSetting=texts['Color spells in analysis charts']
local function settingToggle(textWidget)
  for _,widget in ipairs(S.UI.pool.items.button or {}) do
    if widget:IsShown() and widget.point and widget.point[5]==textWidget.point[5] and (widget.label:GetText()=='Off' or widget.label:GetText()=='On') then return widget end
  end
end
local colorToggle=settingToggle(colorSetting); ok(colorToggle and colorToggle.label:GetText()=='Off','setting toggle')
colorToggle.scripts.OnClick(); ok(S.db.spellColors); S.LoadSettings(); ok(S.db.spellColors,'persisted color preference')
settingToggle(visibleText(S.UI.pool,'text')['Color spells in analysis charts']).scripts.OnClick(); ok(not S.db.spellColors)
end
ok(buttons['Copy diagnostics'] and buttons['Copy all spell data'] and not buttons['Copy visible spell data'],'consolidated exports')
buttons['Copy all spell data'].scripts.OnClick(); ok(S.UI.copyFrame:IsShown()); local exported=S.UI.copyFrame.edit:GetText(); ok(exported:find('Greater Heal',1,true) and exported:find('Prayer of Healing',1,true),'all-view export retained'); S.UI.copyFrame:Hide()
S.UI.tab='Spells'; S.UI:Render(true); buttons=visibleText(S.UI.pool,'button')
for _,name in ipairs({'Highest ranks','Hide unlearned','Hide dominated','Include buffs','Activated conditions'}) do ok(buttons['[x] '..name] or buttons['[ ] '..name],'local control: '..name) end
ok(not buttons['[x] Group spells'] and not buttons['[ ] Group spells'],'grouping removed')
S.UI.tab='Analysis'; S.db.targetCounts='1'; S.db.graph='frontier'; S.UI.category=nil; S.UI:Render(true)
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
local function noChartButtons()
  local buttons=visibleText(S.UI.pool,'button')
  for _,name in ipairs({'+','-','Reset zoom','Left','Right','Up','Down','Zoom zurücksetzen','Links','Rechts','Hoch','Runter'}) do ok(not buttons[name],'removed chart button '..name) end
  for title in pairs(visibleText(S.UI.pool,'text')) do ok(not title:match('^Zoom:') and title~='Pan' and title~='Verschieben','removed zoom/pan label') end
end
-- Zoom, drag panning, cursor anchoring and graph independence via actual UI callbacks.
do
local frontier=S.UI.activeChart; local key=frontier.key
local function visibleLinesWithinPlot()
  local plot=S.UI.activeChart
  local function inside(x,y) return x>=plot.gx-1e-6 and x<=plot.gx+plot.gw+1e-6 and -y>=plot.gy-1e-6 and -y<=plot.gy+plot.gh+1e-6 end
  for _,line in ipairs(S.UI.pool.items.line or {}) do
    if line.line and line.line:IsVisible() then
      ok(inside(line.line.startX,line.line.startY) and inside(line.line.endX,line.line.endY),'line segment clipped to viewport')
    end
  end
end
local oldCtrl,oldCursor,oldAlt,oldMouse=IsControlKeyDown,GetCursorPosition,IsAltKeyDown,IsMouseButtonDown
local ctrl,alt=true,false; local held
IsControlKeyDown=function() return ctrl end
IsAltKeyDown=function() return alt end
IsMouseButtonDown=function(btn) return held==btn end
S.UI.scroll.left=100; S.UI.scroll.top=900; S.UI.scroll.effectiveScale=1.2
S.UI.scroll:SetVerticalScroll(80)
local cursorX,cursorY
local function setCursor(ax,ay)
  local plot=S.UI.activeChart
  cursorX=(100+plot.gx+plot.gw*ax)*1.2
  cursorY=(900-plot.gy-plot.gh*(1-ay)+S.UI.scroll:GetVerticalScroll())*1.2
end
GetCursorPosition=function() return cursorX,cursorY end
local function chartArea() return S.UI.pool.items.chartarea[1] end
local function wheel(delta)
  chartArea().scripts.OnMouseWheel(chartArea(),delta)
end
local function update() S.UI.frame.scripts.OnUpdate(S.UI.frame,.05) end
local function move(dx,dy)
  cursorX=cursorX+dx*S.UI.activeChart.gw*1.2
  cursorY=cursorY+dy*S.UI.activeChart.gh*1.2
  update()
end
noChartButtons()
setCursor(.7,.25); wheel(1); near(S.UI:ChartView(key).zoom,2); near(S.UI:ChartView(key).x,.35); near(S.UI:ChartView(key).y,.125)
near(S.UI.activeChart.xmax-S.UI.activeChart.xmin,(frontier.xmax-frontier.xmin)/2)
wheel(-1); near(S.UI:ChartView(key).zoom,1)
held='MiddleButton'; chartArea().scripts.OnMouseDown(chartArea(),held); ok(not S.UI.chartDrag,'cannot pan at full zoom'); held=nil
-- Wheel forwarding over dots and plot background.
for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then
  dot.scripts.OnMouseWheel(dot,1); near(S.UI:ChartView(key).zoom,2); break
end end
setCursor(.5,.5); held='MiddleButton'; chartArea().scripts.OnMouseDown(chartArea(),held); ok(S.UI.chartDrag,'middle drag from plot')
move(.2,-.2); near(S.UI:ChartView(key).x,.25); near(S.UI:ChartView(key).y,.225)
ok(S.UI.chartDrag,'drag continues across redraw')
move(2,2); near(S.UI:ChartView(key).x,0); near(S.UI:ChartView(key).y,0)
move(-.4,-.4); near(S.UI:ChartView(key).x,.2); near(S.UI:ChartView(key).y,.2)
held=nil; update(); ok(not S.UI.chartDrag,'mouse release ends drag even outside plot')
local released=S.UI:ChartView(key); move(-.1,-.1); near(S.UI:ChartView(key).x,released.x); near(S.UI:ChartView(key).y,released.y)
visibleLinesWithinPlot()
-- Alt-left starts over a point and never opens its spell, even after releasing Alt.
setCursor(.5,.5)
local dot; for _,v in ipairs(S.UI.pool.items.dot or {}) do if v:IsShown() then dot=v; break end end
-- Zoom around an actual point to guarantee it remains visible.
if not dot then
  wheel(-1)
  for _,v in ipairs(S.UI.pool.items.dot or {}) do if v:IsShown() then dot=v; break end end
  local plot=S.UI.activeChart
  local ax=(dot.point[4]+dot:GetWidth()/2-plot.gx)/plot.gw
  local ay=1-(-dot.point[5]+dot:GetHeight()/2-plot.gy)/plot.gh
  setCursor(ax,ay); wheel(1)
  dot=nil
  for _,v in ipairs(S.UI.pool.items.dot or {}) do if v:IsShown() then dot=v; break end end
end
ok(dot,'visible point for drag')
alt=true; held='LeftButton'; dot.scripts.OnMouseDown(dot,held); ok(S.UI.chartDrag,'alt-left drag from dot')
local beforeDrag=S.UI:ChartView(key); move(-.1,.1)
near(S.UI:ChartView(key).x,math.min(.5,beforeDrag.x+.05)); near(S.UI:ChartView(key).y,math.max(0,beforeDrag.y-.05))
alt=false; held=nil; update(); ok(not S.UI.chartDrag)
dot.scripts.OnClick(dot,'LeftButton'); ok(not S.UI.details:IsShown(),'drag release cannot open details')
for _,v in ipairs(S.UI.pool.items.dot or {}) do if v:IsShown() then dot=v; break end end
dot.scripts.OnMouseDown(dot,'LeftButton'); dot.scripts.OnClick(dot,'LeftButton'); ok(S.UI.details:IsShown(),'ordinary point click retained'); S.UI.details:Hide()
setCursor(.5,.5); wheel(-1); near(S.UI:ChartView(key).zoom,1)
ctrl=false; S.UI.scroll:SetVerticalScroll(100); wheel(1); near(S.UI.scroll:GetVerticalScroll(),48); near(S.UI:ChartView(key).zoom,1)
ctrl=true; cursorX,cursorY=0,0; wheel(-1); near(S.UI.scroll:GetVerticalScroll(),100); near(S.UI:ChartView(key).zoom,1)
setCursor(.5,.5); wheel(1); near(S.UI:ChartView(key).zoom,2)
local originalBreakpoints=S.GroupBreakpoints; local sweepCalls=0
S.GroupBreakpoints=function(...) sweepCalls=sweepCalls+1; return originalBreakpoints(...) end
S.db.graph='breakpoints'; S.UI:Render(); ok(not S.UI.rendering); near(sweepCalls,1)
local breakKey=S.UI.activeChart.key; ok(breakKey~=key); near(S.UI:ChartView(breakKey).zoom,1)
noChartButtons(); setCursor(.5,.5); wheel(1); near(S.UI:ChartView(breakKey).zoom,2); visibleLinesWithinPlot()
alt=true; held='LeftButton'; chartArea().scripts.OnMouseDown(chartArea(),held); ok(S.UI.chartDrag)
move(-.2,.2); near(S.UI:ChartView(breakKey).x,.35); near(S.UI:ChartView(breakKey).y,.15); visibleLinesWithinPlot()
alt=false; held=nil; update(); ok(not S.UI.chartDrag); near(sweepCalls,1,'drag and zoom reuse breakpoint sweep')
local zoomed=S.UI.activeChart
setCursor(.5,.5); wheel(-1); near(S.UI:ChartView(breakKey).zoom,1); ok(S.UI.activeChart.xmax-S.UI.activeChart.xmin>zoomed.xmax-zoomed.xmin)
S.db.graph='frontier'; S.UI:Render(); near(S.UI:ChartView(key).zoom,2); setCursor(.5,.5); wheel(-1)
-- Test closing the window during a gesture, and ensure the viewport is independent.
setCursor(.5,.5); wheel(1); held='MiddleButton'; chartArea().scripts.OnMouseDown(chartArea(),held); ok(S.UI.chartDrag)
S.UI.frame:Hide(); ok(not S.UI.chartDrag); held=nil; S.UI.frame:Show()
setCursor(.5,.5); wheel(-1)
S.db.graph='breakpoints'; S.UI:Render(); near(S.UI:ChartView(breakKey).zoom,1); near(sweepCalls,2,'normal render invalidates sweep'); S.GroupBreakpoints=originalBreakpoints
IsControlKeyDown,GetCursorPosition,IsAltKeyDown,IsMouseButtonDown=oldCtrl,oldCursor,oldAlt,oldMouse
-- Spell family colors do not change the underlying coordinates or point sizes.
local oldKnown=S.live.known; S.live.known=S.Copy(oldKnown); S.live.known[139]=true; S.live.known[10929]=true
S.db.graph='frontier'; S.UI:Render(true)
local function colorEquals(a,b) for i=1,4 do near(a[i],b[i],'RGBA') end end
local function chartPoints()
  local result={}
  for _,v in ipairs(S.UI.pool.items.dot or {}) do if v:IsShown() then
    result[v.hoverText]={color=v.tex.color,size=v.tex:GetWidth(),x=v.point[4],y=v.point[5]}
  end end
  return result
end
local plain=chartPoints(); S.db.spellColors=true; S.UI:Render()
local colored=chartPoints(); local priestContext=S.Context()
local legends=visibleText(S.UI.pool,'text'); local unique={}
for _,r in ipairs(S.Rows(priestContext,'single')) do
  local name=S.RowName(r); local point=colored[name..' R'..r.rank]
  if point then
    local expected=S.UI:SpellColor('PRIEST',r.spell)
    colorEquals(point.color,expected); ok(legends[name],'visible family legend')
    near(point.x,plain[name..' R'..r.rank].x); near(point.y,plain[name..' R'..r.rank].y); near(point.size,plain[name..' R'..r.rank].size)
    unique[r.spell.key]=expected
  end
end
ok(unique.greater and unique.renew and unique.greater~=unique.renew,'greater heal and renew have different colors')
-- Different RGB values alone are insufficient: check dark-background contrast
-- and a perceptual separation floor for the common healing spell families.
local function linear(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
local function luminance(c) return .2126*linear(c[1])+.7152*linear(c[2])+.0722*linear(c[3]) end
local function oklab(c)
  local r,g,b=linear(c[1]),linear(c[2]),linear(c[3])
  local l=(.4122214708*r+.5363325363*g+.0514459929*b)^(1/3)
  local m=(.2119034982*r+.6806995451*g+.1073969566*b)^(1/3)
  local s=(.0883024619*r+.2817188376*g+.6299787005*b)^(1/3)
  return .2104542553*l+.793617785*m-.0040720468*s,
    1.9779984951*l-2.428592205*m+.4505937099*s,
    .0259040371*l+.7827717662*m-.808675766*s
end
local function separation(a,b)
  local l1,a1,b1=oklab(a); local l2,a2,b2=oklab(b)
  return math.sqrt((l1-l2)^2+(a1-a2)^2+(b1-b2)^2)
end
local commonFamilies={
  PRIEST={'lesser','heal','greater','flash','renew','prayer','nova','penance','mending','shield'},
  SHAMAN={'hw','lhw','chain','riptide','stream','spring','tide','water'},
  DRUID={'ht','rejuv','regrowth','tranq','wildgrowth','swiftmend','innervate'},
  PALADIN={'hl','fol','shock','vigil','loh','bulwark','seal','judgement'},
}
for _,class in ipairs({'PRIEST','SHAMAN','DRUID','PALADIN'}) do
  local families,colors={},{}
  for _,spell in ipairs(S.classes[class].spells) do
    local color=S.UI:SpellColor(class,spell); ok(color~=S.W.color.accent,'explicit palette for '..class..' '..spell.key)
    if families[spell.key] then colorEquals(color,families[spell.key])
    else
      local key=table.concat(color,','); ok(not colors[key],'distinct predefined family colors'); colors[key]=true; families[spell.key]=color
      ok((luminance(color)+.05)/(luminance(S.W.color.bg)+.05)>=4.5,'chart point contrast: '..class..' '..spell.key)
    end
  end
  for i,key in ipairs(commonFamilies[class]) do
    for j=i+1,#commonFamilies[class] do
      local other=commonFamilies[class][j]
      ok(separation(families[key],families[other])>=.10,'chart color separation: '..class..' '..key..' / '..other)
    end
  end
  if class=='PRIEST' then
    ok(separation(families.heal,families.flash)>=.25,'Heal and Flash Heal must be readily distinguishable')
    ok(separation(families.prayer,families.shield)>=.13,'Prayer of Healing and Shield must be readily distinguishable')
  end
end
S.db.spellColors=false; S.UI:Render()
for name,v in pairs(chartPoints()) do colorEquals(v.color,plain[name].color) end
S.live.known=oldKnown
S.db.graph='breakpoints'; S.UI:Render()
end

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
local multi=S.Rows(sh,'multi'); local single=S.Rows(sh,'single'); ok(#multi==26 and #single==36,'row counts'); local h,m=S.Leaders(multi); ok(h and h.spell.key=='chain' and m.spell.key=='chain'); h,m=S.Leaders(multi,'totem'); ok(h.spell.key=='stream' and m.spell.key=='stream'); local f=S.Frontier(multi,'totem'); ok(#f>0); local f2=S.Frontier(multi); for _,v in ipairs(f2) do ok(v.spell.key=='chain') end
local shPartial=S.Copy(sh); shPartial.known[hw.id]=false; shPartial.known[ch.id]=false
checkHighest(S.Filter(S.Rows(shPartial,'single'),{highest=true,hideUnlearned=false}),'hw',10,false,1)
checkHighest(S.Filter(S.Rows(shPartial,'single'),{highest=true,hideUnlearned=true}),'hw',9,true,1)
checkHighest(S.Filter(S.Rows(shPartial,'multi'),{highest=true,hideUnlearned=false}),'chain',3,false,2)
checkHighest(S.Filter(S.Rows(shPartial,'multi'),{highest=true,hideUnlearned=true}),'chain',2,true,2)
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
S.UI:Toggle(); ok(S.UI.frame:IsShown()); for _,view in ipairs({'single','multi'}) do S.db.targetCounts=view=='single' and '1' or '23456'; for _,tab in ipairs({'Spells','Analysis','Character','Settings'}) do S.UI.tab=tab; S.UI:Render(true); ok(not S.UI.rendering,'shaman render '..view..' '..tab) end end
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

-- Druid: Forever spell families, independent direct/HoT/Bloom components,
-- conditional Swiftmend source ranks, group targets and live scanner.
local D=S.Druid
local function dru(key,r) for _,v in ipairs(D.spells) do if v.key==key and v.rank==r then return v end end error('missing Druid rank') end
local ht,rj,rg,wg,tr,sm,inn=dru('ht',11),dru('rejuv',10),dru('regrowth',9),dru('wildgrowth',3),dru('tranq',4),dru('swiftmend',1),dru('innervate',1)
local dc={class='DRUID',classData=D,level=60,power=351,crit=20,haste=0,mana=6000,spirit=200,intellect=300,baseMana=1244,spiritRegen=120,
 talents={gift=5,genesis=5,improvedRejuv=3,splendor=1,improvedRegrowth=5,naturalist=5,tranquil=5,bloom=1,swiftmend=1,wildgrowth=1,swiftness=1,improvedTranq=2,grace=1,dreamstate=3},
 known={},api={},setEffects={},settings=S.Copy(S.defaults),conditions={},talentOverrides={},omen=true}
ok(#D.spells==40,'Druid rank coverage'); local dids={}
for _,v in ipairs(D.spells) do ok(not dids[v.id]); dids[v.id]=true; dc.known[v.id]=true end
local dr=S.Calculate(ht,dc); near(dr.amount,(2332+351)*1.1*1.1); near(dr.cast,3); near(dr.cost,756)
local re=S.Calculate(rj,dc); near(re.ticks,5); near(re.duration,15)
-- EV-0274 / PR #1462: reported ordinary R10 tick 321.71 at 351 HP.
near(re.periodicHeal/(5*1.1),(161+70.2)*1.1*1.1*1.15); ok(math.abs(re.tick/1.1-321.71)<.02)
near(re.bloomHeal,220); near(re.heal,re.periodicHeal+220); near(re.delivery,re.heal/15)
local rr=S.Calculate(rg,dc); near(rr.ticks,9); near(rr.crit,.7); near(rr.directHeal,(1021+351*2/7)*1.1*1.35); near(rr.periodicHeal,(142+351*.071)*9*1.21*1.35); near(rr.heal,rr.directHeal+rr.periodicHeal+220)
local lowrg=dru('regrowth',5); near(S.Calculate(lowrg,dc).penalty,.65)
dc.conditions.regrowthDirect=true; local only=S.Calculate(lowrg,dc,1,true); near(only.heal,S.Calculate(lowrg,dc).directHeal); near(only.periodicHeal,0); near(only.bloomHeal,0); dc.conditions.regrowthDirect=nil
local sw=D.Calculate(sm,dc,1,false,rj); near(sw.heal,re.periodicHeal); near(sw.cost,249); ok(not sw.standard and sw.eligible); near(sw.cooldown,15)
local sr=D.Calculate(sm,dc,1,false,rg); near(sr.heal,rr.periodicHeal/1.35*1.1); near(sr.bloomHeal,0)
dc.setEffects={rejuvTicks=1,swiftCD=3}; dc.relic={swiftCD=3}; local sw2=D.Calculate(sm,dc,1,false,rj); near(sw2.heal,sw.heal*6/5); near(sw2.cooldown,9)
dc.setEffects={}; dc.relic=nil
local wg1=S.Calculate(wg,dc,1); local wg5=S.Calculate(wg,dc,5); near(wg5.heal,wg1.heal*5); near(wg1.cast,2.5); near(wg1.cooldown,6); near((wg1.firstTick+wg1.lastTick)/2,wg1.tick); near(wg1.tick,(97+351*.066)*1.21*1.1)
local tr5=S.Calculate(tr,dc,5); near(tr5.heal,(285+351*.067)*1.1*1.1*25); near(tr5.cast,10); near(tr5.cooldown,120); ok(tr5.separate and tr5.standard)
dc.setEffects={tranqCD=.5,healCost=.03,natureBounty=1,htCritRefund=.3}; dc.relic={htRefund=25}
local htr=S.Calculate(ht,dc); near(htr.cost,733); near(htr.proc,10); near(htr.refund,25+733*.3*.2); near(htr.net,htr.cost-htr.refund-htr.proc); near(S.Calculate(tr,dc,5).cooldown,60)
dc.setEffects={}; dc.relic={regrowthRejuv=.05}; dc.conditions.druidRejuv=true; local withIdol=S.Calculate(rg,dc,1,true); near(withIdol.directHeal,rr.directHeal*1.05); near(withIdol.periodicHeal,rr.periodicHeal)
dc.relic=nil; dc.conditions={swiftness=true,clearcast=true}; local free=S.Calculate(ht,dc,1,true); near(free.cast,0); near(free.cost,0); ok(not free.standard and free.hpm==nil)
dc.conditions={naturegrace=true}; local gr=S.Calculate(ht,dc,1,true); near(gr.cast,3/1.1); near(gr.gcd,1.35); dc.conditions={}
local iv=S.Calculate(inn,dc); near(iv.manaGain,2400); near(iv.cost,62); ok(not iv.standard and iv.hpm==nil)
dc.conditions.dreamstate=true; near(S.Calculate(inn,dc,1,true).manaGain,1440); dc.conditions={}
dc.api={[ht.id]={cast=2.3,cost=777}}; dc.useAPICost=true; dc.useAPITiming=true; near(S.Calculate(ht,dc).cast,2.3); near(S.Calculate(ht,dc).cost,777); dc.api={}
local ds,dm=S.Rows(dc,'single'),S.Rows(dc,'multi'); ok(#ds==59 and #dm==28,'Druid row counts including each Swiftmend source rank')
local cnt=0; for _,v in ipairs(S.Filter(ds,{highest=true,hideUnlearned=true})) do if v.spell.key=='swiftmend' then cnt=cnt+1; ok(v.sourceSpell.rank==11 or v.sourceSpell.rank==9) end end; ok(cnt==2)
local partialD=S.Copy(dc); partialD.known={[dru('rejuv',11).id]=false,[rg.id]=false}
for _,hide in ipairs({true,false}) do
  local sourceCount=0
  for _,row in ipairs(S.Filter(S.Rows(partialD,'single'),{highest=true,hideUnlearned=hide})) do
    if row.spell.key=='swiftmend' then
      local wanted=(row.sourceSpell.key=='rejuv' and 11 or 9)-(hide and 1 or 0)
      ok(row.sourceSpell.rank==wanted and row.eligible==hide,'Swiftmend source-rank availability')
      sourceCount=sourceCount+1
    end
  end
  ok(sourceCount==2)
end
for _,v in ipairs(ds) do if v.spell.key=='swiftmend' then ok(not v.standard and v.sourceSpell~=nil) end end
local _,domD=S.Frontier(dm); ok(domD[tr5.id]==nil)
local br,brk=S.Breakpoints(dc,'rejuv',2000); ok(#br==11 and #brk>0)
local exp=S.ExportSpells(dc,ds); ok(exp:find('Source HoT',1,true) and exp:find('Regrowth R9',1,true) and exp:find('Bloom heal',1,true))
-- Low-level data and spellbook availability.
local lv=S.Copy(dc); lv.level=8; lv.talents={}; lv.known={[5185]=true,[5186]=false}; lv.power=0
ok(S.Calculate(dru('ht',1),lv).eligible and not S.Calculate(dru('ht',2),lv).eligible and not S.Calculate(wg,lv).eligible)
-- Mock actual class, localized traits, live API, idol and set detection.
function UnitClass() return 'Druid','DRUID' end
C_SpellBook.IsSpellKnown=function(id) return dids[id] or id==16864 end
C_Traits.GetTreeNodes=function() return {104924,104927,17104,1328621,1223083,17069,34151,17106,17003,1223242} end
C_Traits.GetNodeInfo=function(_,id) return {activeRank=({[104924]=5,[104927]=2,[17104]=5,[1328621]=1,[1223083]=1,[17069]=5,[34151]=3,[17106]=3,[17003]=5,[1223242]=2})[id],activeEntry={entryID=id}} end
C_Traits.GetEntryInfo=function(_,id) return {definitionID=id} end
C_Traits.GetDefinitionInfo=function(id) return {spellID=id} end
GetInventoryItemID=function(_,slot) if slot==18 then return 279250 elseif slot<=5 then return ({280977,280976,280974,280965,280971})[slot] end end
GetInventoryItemLink=function(_,slot) local id=GetInventoryItemID('player',slot); if id then return 'item:'..id end end
C_Item.GetItemInfo=function() return 'Druid item' end
C_Spell.GetSpellPowerCost=function(id) return {{type=0,cost=id==ht.id and 755 or 200}} end
C_Spell.GetSpellInfo=function(id) return {castTime=id==ht.id and 2800 or 0} end
S.overrides.stats.power=999; live=S.Scan(); ok(live.class=='DRUID' and live.talents.genesis==5 and live.talents.bloom==1 and live.talents.swiftmend==1 and live.omen); ok(live.sets.grovekeeper==5 and live.relic.swiftCD==3 and S.overrides.stats.power==nil)
ctx=S.Context(); near(ctx.power,500); near(ctx.crit,20); near(ctx.spirit,200); near(ctx.intellect,300); near(ctx.spiritRegen,100); near(S.Calculate(ht,ctx).cost,755); near(S.Calculate(ht,ctx).cast,2.8)
S.overrides.talents.livingSpirit=0; S.overrides.talents.heart=0; S.overrides.talents.majesty=0
ctx=S.Context(); near(ctx.spirit,200/1.15); near(ctx.intellect,300/1.1); near(ctx.crit,16+(300/1.1-300)/59.9); near(ctx.power,500+.25*(300/1.1-300)); ok(not ctx.useAPI)
S.overrides.talents={}; ctx=S.Context(); ok(S.DiagnosticText(ctx):find('Equipped idol: 279250',1,true))
S.UI:Toggle(); ok(S.UI.frame:IsShown()); for _,view in ipairs({'single','multi'}) do S.db.targetCounts=view=='single' and '1' or '23456'; for _,tab in ipairs({'Spells','Analysis','Character','Settings'}) do S.UI.tab=tab; S.UI:Render(true); ok(not S.UI.rendering,'Druid render '..view..' '..tab) end end
S.UI.tab='Analysis'; S.db.graph='frontier'; S.UI.category='channel'; S.UI:Render(); ok(not S.UI.rendering); S.db.graph='breakpoints'; S.UI:Render(); ok(not S.UI.rendering)
S.UI:Details(D.Calculate(sm,S.Context(),1,false,rj),S.Context()); ok(S.UI.details:IsShown()); S.UI:Details(S.Calculate(wg,S.Context(),5),S.Context()); ok(S.UI.details:IsShown()); S.UI:Toggle()

-- Level-60 Druid client regression: build 71542, German export with
-- 594 effective healing power, 3 Wildheart + 3 Devout, Idol of Synthesis.
-- Exported healing numbers are a regression of the model, not combat observations.
do
  local saved={UnitRace,GetBuildInfo,GetSpellBonusHealing,GetSpellCritChance,UnitSpellHaste,UnitStat,UnitPowerMax,UnitBaseMana,GetManaRegen,C_UnitAuras.GetAuraDataByIndex,C_SpecializationInfo.GetCombatConfigIDForSpecGroup}
  function UnitRace() return 'Skyborne','Skyborne' end
  function GetBuildInfo() return '1.60.1','71542','',16001 end
  function GetSpellBonusHealing() return 594 end
  function GetSpellCritChance() return 20.992698669434 end
  function UnitSpellHaste() return 17.299987792969 end
  function UnitStat(_,i) local v=i==4 and 281 or 274; return v,v end
  function UnitPowerMax() return 5179 end
  function UnitBaseMana() return 1244 end
  function GetManaRegen() return 221.50499343872/5,120.25499343872/5 end
  C_SpecializationInfo.GetCombatConfigIDForSpecGroup=function() return 6355655 end
  local traits={
    [104909]={2,17123},[104910]={1,408120},[104911]={3,1309631},[104912]={1,18562},
    [104913]={5,17074},[104914]={3,17111},[104916]={5,17104},[104917]={3,17118},
    [104918]={1,1328621},[104920]={3,17106},[104921]={1,17116},[104922]={5,17069},
    [104923]={5,16814},[104924]={5,1223081},[104927]={2,1223082},
    [104928]={1,1223083},[104958]={5,17003}}
  C_Traits.GetTreeNodes=function() local result={}; for node in pairs(traits) do result[#result+1]=node end; table.sort(result); return result end
  C_Traits.GetNodeInfo=function(_,id) return {activeRank=traits[id][1],activeEntry={entryID=id+1000000}} end
  C_Traits.GetEntryInfo=function(_,id) return {definitionID=id-1000000} end
  C_Traits.GetDefinitionInfo=function(id) return {spellID=traits[id][2]} end
  local items={16693,18723,16718,270334,16690,16716,18682,280967,16714,16692,275740,13178,272439,18470,12110,18491,15805,272429}
  GetInventoryItemID=function(_,slot) return items[slot] end
  GetInventoryItemLink=function(_,slot) return items[slot] and 'item:'..items[slot] end
  local setsByItem={[16693]=182,[16690]=182,[16692]=182,[16718]=185,[16716]=185,[16714]=185,[280967]=2112}
  C_Item.GetItemInfo=function(link) local id=tonumber(tostring(link):match('%d+')); return unpack({[1]='Item '..id,[16]=setsByItem[id]},1,16) end
  local buffIDs={1250925,1328827,446467,16609,22888}
  C_UnitAuras.GetAuraDataByIndex=function(_,i) return buffIDs[i] and {spellId=buffIDs[i],name='Aura '..buffIDs[i]} end
  local casts={ht={853,1279,1705,2131,2558,2558,2558,2558,2558,2558},rejuv={},regrowth={},tranq={},wildgrowth={},swiftmend={},innervate={}}
  local costs={ht={25,55,110,190,280,350,425,520,630,755},rejuv={25,40,75,105,135,160,195,235,280,335},regrowth={70,125,170,210,250,305,370,445,525},tranq={375,505,695,925},wildgrowth={550,755,1050},swiftmend={249},innervate={62}}
  local spellAPI={}
  for _,v in ipairs(D.spells) do
    local cost=costs[v.key][v.rank]
    if cost then spellAPI[v.id]={cost=cost,ms=v.key=='regrowth' and 1705 or v.key=='wildgrowth' and 2131 or casts[v.key][v.rank] or 0} end
  end
  C_SpellBook.IsSpellKnown=function(id) return spellAPI[id]~=nil or id==16864 end
  C_Spell.GetSpellPowerCost=function(id) return spellAPI[id] and {{type=0,cost=spellAPI[id].cost}} end
  C_Spell.GetSpellInfo=function(id) return spellAPI[id] and {castTime=spellAPI[id].ms} end
  S.overrides={stats={},talents={},sets={}}; S.db.includeBuffs=true; S.db.conditional=false
  local scanned=S.Scan(); ok(scanned.build=='71542' and scanned.race=='Skyborne' and scanned.configID==6355655)
  ok(scanned.sets.wildheart==3 and scanned.sets.devout==3 and scanned.sets.grovekeeper==1,'mixed cloth/leather set detection')
  ok(scanned.relicID==272429 and scanned.relic.swiftPerHot==1)
  local expectedTalents={genesis=5,majesty=2,splendor=1,heart=5,naturalist=5,subtlety=3,reflection=3,improvedRejuv=3,swiftness=1,gift=5,improvedTranq=2,livingSpirit=3,improvedRegrowth=5,swiftmend=1,bloom=1,wildgrowth=1}
  for _,talent in ipairs(D.talents) do near(scanned.talents[talent[1]],expectedTalents[talent[1]] or 0,'export trait '..talent[1]) end
  -- Verify stable node matching when names and spell IDs are unavailable or changed.
  C_Traits.GetDefinitionInfo=function(id) return {spellID=id+9000000} end
  scanned=S.Scan()
  for key,rank in pairs(expectedTalents) do near(scanned.talents[key],rank,'node fallback '..key) end
  local snapshot=S.Context()
  near(snapshot.power,594,'live healing power not double counted'); near(snapshot.crit,20.992698669434); near(snapshot.haste,17.299987792969)
  near(snapshot.spirit,274); near(snapshot.intellect,281); near(snapshot.mana,5179); near(snapshot.regen,221.50499343872); near(snapshot.castingRegen,120.25499343872); near(snapshot.spiritRegen,202.5)
  near(snapshot.setEffects.hp,36,'nominal two +18 set bonuses'); near(snapshot.setEffects.proc,0)
  ok(snapshot.useAPI and not snapshot.baselineValid)
  local expected={
    ht={88.31,170.70,307.42,518.29,793.82,1208.53,1660.93,2179.32,2601.08,3087.27,3556.44},
    rejuv={455.59,486.34,570.91,640.10,853.97,1197.16,1624.91,1938.72,2169.35,2453.80,2707.50},
    regrowth={725.19,978.72,1236.57,1719.19,2257.50,2924.59,3478.09,4107.81,4795.06},
    tranq={635.26,1015.08,1465.83,1973.89},wildgrowth={761.11,1022.04,1274.74},innervate={0}}
  local swift={rejuv={152.83,183.58,268.15,337.34,551.21,894.40,1322.15,1635.96,1866.59,2151.04,2404.74},
    regrowth={207.18,315.48,435.81,683.01,955.58,1300.36,1566.39,1867.22,2216.18}}
  local count,learned=0,0
  for _,view in ipairs({'single','multi'}) do for _,row in ipairs(S.Rows(snapshot,view)) do
    count=count+1
    local source=row.sourceSpell; local key=row.spell.key; local api=spellAPI[row.spell.id]
    local value=(source and swift[source.key][source.rank] or expected[key][row.rank])*row.targets
    -- Export values were rounded to two decimals per target.
    ok(math.abs(row.amount-value)<=.006*row.targets,'export amount '..row.spell.id..' '..row.targets..': '..row.amount..' vs '..value)
    ok(row.eligible==(api~=nil and (not source or spellAPI[source.id]~=nil)),'export availability '..row.spell.id)
    if row.eligible then learned=learned+1 end
    if api then near(row.cost,api.cost,'live rank cost'); ok(row.costSource=='client')
      if api.ms>0 then near(row.cast,api.ms/1000,'live rank cast'); ok(row.castSource=='client') end
    end
    ok(not S.ModelMismatch(row,snapshot),'no false Druid mismatch for export row '..row.spell.id)
    if source then
      near(row.cooldown,14); near(row.cooldown2HoTs,13); near(row.cooldown3HoTs,12)
      near(row.cooldownHPS,row.amount/14)
    end
  end end
  ok(count==87 and learned==84,'all exported ranks and target rows')
  local r10=S.Calculate(dru('ht',10),snapshot); ok(math.abs(r10.hps-1206.91)<.006 and math.abs(r10.hpm-4.089)<.0006)
  local rejuv10=S.Calculate(rj,snapshot); near(rejuv10.ticks,5); ok(math.abs(rejuv10.bloomHeal-302.76)<.006)
  local rg9=S.Calculate(rg,snapshot); near(rg9.ticks,9); near(rg9.crit,.70992698669434)
  local tr4=S.Calculate(tr,snapshot,5); near(tr4.cast,10/(1+snapshot.haste/100)); near(tr4.cooldown,120)
  local sm10=D.Calculate(sm,snapshot,1,false,rj); ok(math.abs(sm10.cooldownHPS-153.65)<.006)
  near(S.Calculate(inn,snapshot).manaGain,4050)
  ok(S.DiagnosticText(snapshot):find('Idol of Synthesis:',1,true),'idol diagnostics')
  local noIdol=S.Copy(snapshot); noIdol.relic=nil
  local plain=D.Calculate(sm,noIdol,1,false,rj); near(plain.cooldown,15); near(plain.amount,sm10.amount)
  local combo=S.Copy(snapshot); combo.setEffects.swiftCD=3; near(D.Calculate(sm,combo,1,false,rj).cooldown,11)
  combo.talents.wildgrowth=0; ok(D.Calculate(sm,combo,1,false,rj).cooldown3HoTs==nil)
  -- Hypothetically activating the Devout proc affects paid heals only;
  -- adding or removing static bonus effects uses deltas against live HP.
  S.overrides.sets['devout:5']=true; local proc=S.Context()
  near(S.Calculate(dru('ht',10),proc).proc,10); near(S.Calculate(inn,proc).proc,0)
  S.overrides.sets['devout:6']=true; near(S.Context().regen,snapshot.regen+8)
  S.overrides.sets['devout:3']=false; near(S.Context().power,576)
  S.overrides.sets={}
  S.UI:Toggle(); S.UI:Details(sm10,snapshot)
  local detailText=visibleText(S.UI.details.pool,'text')
  ok(detailText['Cooldown with 2 own HoTs'] and detailText['Cooldown with 3 own HoTs'],'idol detail cooldowns')
  S.UI.details:Hide(); S.UI:Toggle()
  UnitRace,GetBuildInfo,GetSpellBonusHealing,GetSpellCritChance,UnitSpellHaste,UnitStat,UnitPowerMax,UnitBaseMana,GetManaRegen,C_UnitAuras.GetAuraDataByIndex,C_SpecializationInfo.GetCombatConfigIDForSpecGroup=unpack(saved,1,11)
end

UnitClass,GetSpellCritChance,C_SpellBook.IsSpellKnown,C_Spell.GetSpellPowerCost,C_Spell.GetSpellInfo,GetInventoryItemID,GetInventoryItemLink,C_Item.GetItemInfo,C_Traits.GetTreeNodes,C_Traits.GetNodeInfo,C_Traits.GetEntryInfo,C_Traits.GetDefinitionInfo=oldUnitClass,oldCrit,oldKnown,oldCosts,oldInfo,oldID,oldLink,oldItem,oldNodes,oldNode,oldEntry,oldDef
live=S.Scan(); ok(live.class=='PRIEST' and live.classData==S.Priest)
-- Localization follows the client automatically and supports an independent saved override.
local savedLocale,savedName,savedClass,savedKnown=GetLocale,C_Spell.GetSpellName,UnitClass,C_SpellBook.IsSpellKnown
GetLocale=function() return 'deDE' end
S.db.language='auto'; ok(S.Language()=='deDE' and S.L('Spells')=='Zauber')
GetLocale=function() return 'enGB' end; ok(S.Language()=='enUS' and S.L('Spells')=='Spells')
GetLocale=function() return 'frFR' end; ok(S.Language()=='enUS','unsupported locales fall back to English')
S.db.language='deDE'; ok(S.Language()=='deDE'); S.LoadSettings(); ok(S.db.language=='deDE','saved language survives reload')
S.db.language='bogus'; S.LoadSettings(); ok(S.db.language=='auto','invalid language resets to auto')
GetLocale=function() return 'enUS' end
S.db.language='deDE'
ok(S.DisplaySpellName(1277370,'Divine Grace')=='Göttliche Anmut')
ok(S.DisplaySpellName(402174,'Penance')=='Sühne')
ok(S.DisplaySpellName(408521,'Riptide')=='Springflut')
ok(S.DisplaySpellName(18562,'Swiftmend')=='Rasche Heilung')
ok(S.DisplayFmt(12.5,2)=='12,50' and S.Fmt(12.5,2)=='12.50' and S.ParseNumber('12,5')==12.5)
ok(S.Fold('GROẞE HEILUNG')=='große heilung' and S.Fold('SÜHNE')=='sühne')
GetLocale=function() return 'deDE' end
C_Spell.GetSpellName=function(id) if id==g.id then return 'Große Heilung (Clientname)' end return savedName(id) end
ok(S.DisplaySpellName(g.id,g.name)=='Große Heilung (Clientname)','matching native name takes precedence')
local savedSetName=C_Item.GetItemSetInfo
C_Item.GetItemSetInfo=function(id) if id==182 or id==1674 then return 'Gewänder des Gläubigen (Clientname)' end end
ok(S.SetName(S.Priest.sets[1])=='Gewänder des Gläubigen (Clientname)','native set name')
ok(S.SetName(S.Priest.sets[4])=='Gewänder des Gläubigen (Clientname) (Alternative)','alternate set remains distinguished')
S.db.language='enUS'; ok(S.SetName(S.Priest.sets[1])=='Vestments of the Devout','set name follows manual override')
C_Item.GetItemSetInfo=savedSetName

S.db.language='enUS'; ok(S.DisplaySpellName(g.id,g.name)=='Greater Heal','English override on German client')
C_Spell.GetSpellName=savedName
local dict=S.translations.deDE
for _,classData in pairs(S.classes) do
  for _,spellData in ipairs(classData.spells) do
    ok(dict[spellData.name]~=nil,'missing spell name: '..spellData.name)
    ok(dict[spellData.confidence]~=nil,'missing confidence: '..spellData.confidence)
    ok(not spellData.condition or dict[spellData.condition]~=nil,'missing condition')
  end
  for _,talentData in ipairs(classData.talents) do ok(dict[talentData[2]]~=nil,'missing talent: '..talentData[2]) end
  for _,setData in ipairs(classData.sets) do
    ok(dict[setData.name]~=nil,'missing set: '..setData.name)
    for _,bonus in ipairs(setData.bonuses) do ok(dict[bonus[2]]~=nil,'missing bonus: '..bonus[2]) end
  end
  for _,cond in ipairs(classData.conditions or {}) do ok(dict[cond[2]]~=nil,'missing class condition: '..cond[2]) end
end
-- Exercise each class and both table views in German, including dialogs,
-- graph hover, input overrides and TSV export. Numeric rows must not change.
for _,class in ipairs({'PRIEST','SHAMAN','DRUID','PALADIN'}) do
  UnitClass=function() return class,class end
  C_SpellBook.IsSpellKnown=function() return true end
  S.db.language='enUS'; S.Scan(); if not S.UI.frame:IsShown() then S.UI:Toggle() end
  S.db.hideUnlearned=false; S.db.highest=false; S.db.hideDominated=false; S.db.conditional=true
  S.overrides.stats.power=321
  local english=S.Context(); local before={single=S.Rows(english,'single'),multi=S.Rows(english,'multi')}
  S.UI.tab='Settings'; S.UI:Render(true)
  local langButtons=visibleText(S.UI.pool,'button')
  ok(langButtons['Deutsch'] and langButtons['English'] and langButtons['Automatic'],'language selector')
  langButtons['Deutsch'].scripts.OnClick()
  ok(S.db.language=='deDE' and S.UI.tabs.Spells.label:GetText()=='Zauber' and S.UI.tabs.Settings.label:GetText()=='Einstellungen')
  ok(S.overrides.stats.power==321,'language switch retains overrides')
  local german=S.Context()
  for _,view in ipairs({'single','multi'}) do
    local enRows=before[view]
    local deRows=S.Rows(german,view)
    ok(#enRows==#deRows,'translation preserves row count')
    for i,r in ipairs(deRows) do
      ok(r.id==enRows[i].id,'translation preserves row identity')
      near(r.amount,enRows[i].amount,'translation preserves healing')
      near(r.net,enRows[i].net,'translation preserves mana')
      near(r.cast,enRows[i].cast,'translation preserves cast time')
      if r.effectNote and r.spell.key~='innervate' then ok(dict[r.effectNote]~=nil,'missing effect note: '..r.effectNote) end
    end
    S.db.targetCounts=view=='single' and '1' or '23456'
    for _,tab in ipairs({'Spells','Analysis','Character','Settings'}) do S.UI.tab=tab; S.UI:Render(true); ok(not S.UI.rendering,'German render '..class..' '..view..' '..tab) end
    for _,r in ipairs(deRows) do S.UI:Details(r,german); ok(S.UI.details:IsShown()); S.UI.details:Hide() end
    local export=S.ExportSpells(german,deRows)
    ok(export:find('Zauber\tRang\tZiele',1,true),'German export headers')
  end
  local diag=S.DiagnosticText(german); ok(diag:find('Talente:',1,true) and diag:find('Hilfreiche Auren:',1,true),'German diagnostics')
  ok(diag:find('Daten: '..(german.classData.dataBuild or S.dataBuild)..'\n',1,true) and not diag:find('Hotfix 11.',1,true),'concise diagnostics metadata')
  S.UI.tab='Character'; S.UI:Render(true); local charTexts=visibleText(S.UI.pool,'text')
  local school=(class=='PRIEST' or class=='PALADIN') and 'Heilig' or 'Natur'
  ok(charTexts[school..'-Krit (%)'] and not charTexts[school..'-Krit (%) — API / effektiv'],'simplified German crit label')
  S.UI.tab='Analysis'; S.db.targetCounts='1'; S.db.graph='frontier'; S.UI.category=nil; S.UI:Render(true)
  for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then
    dot.scripts.OnEnter(dot); ok(S.UI.pool.dotHover:IsShown(),'German tooltip visible'); dot.scripts.OnLeave(dot); break
  end end
  -- Render the optional family-color legend for all classes, target views and German spell names.
  S.db.spellColors=true
  for _,view in ipairs({'single','multi'}) do
    S.db.targetCounts=view=='single' and '1' or '23456'; S.UI.category=nil; S.UI:Render(true)
    local expected={}
    for _,r in ipairs(S.Rows(german,view)) do if r.standard and not r.separate then
      local name=S.RowName(r)..' R'..r.rank..(S.RowVariant(r) and ' ('..S.RowVariant(r)..')' or '')..(r.spell.multi and ' ×'..r.targets or '')
      expected[name]=r.spell
    end end
    local labels=visibleText(S.UI.pool,'text'); local count=0
    for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then
      local spell=expected[dot.hoverText]; ok(spell,'localized point identity')
      local color=S.UI:SpellColor(class,spell)
      for i=1,4 do near(dot.tex.color[i],color[i],'localized stable spell color') end
      ok(labels[S.DisplaySpellName(spell.id,spell.name)],'localized color legend')
      count=count+1
    end end
    ok(count>0,'colored plot for '..class..' '..view)
  end
  S.db.spellColors=false; S.db.targetCounts='1'; S.UI.category=nil
  S.db.graph='breakpoints'; S.UI:Render(); ok(not S.UI.rendering)
  local bk=S.UI.activeChart.key
  noChartButtons()
  S.UI:ChangeChartView(bk,S.ChartZoom(S.UI:ChartView(bk),2)); ok(S.UI:ChartView(bk).zoom>1)
  S.UI:ChangeChartView(bk,{zoom=1,x=0,y=0})
  local breakLabels=visibleText(S.UI.pool,'text'); local rankTransition=false
  for title in pairs(breakLabels) do if title:find('Heilkraft -> ',1,true) then rankTransition=true end; ok(not title:find('→',1,true),'no unsupported arrow glyph') end
  ok(rankTransition,'German rank transition')
  S.UI.tab='Settings'; S.UI:Render(true); langButtons=visibleText(S.UI.pool,'button')
  ok(langButtons['Diagnose kopieren'] and langButtons['Alle Zauberdaten kopieren'])
  ok(visibleText(S.UI.pool,'text')['Zauber in Analysediagrammen farblich unterscheiden'],'localized color preference')
  langButtons['Diagnose kopieren'].scripts.OnClick(); ok(S.UI.copyFrame.title:GetText()=='Charakterdiagnose'); S.UI.copyFrame:Hide()
  langButtons['English'].scripts.OnClick(); ok(S.UI.tabs.Spells.label:GetText()=='Spells')
  S.UI.tab='Settings'; S.UI:Render(true); langButtons=visibleText(S.UI.pool,'button'); langButtons['Automatic'].scripts.OnClick()
  ok(S.db.language=='auto' and S.UI.tabs.Spells.label:GetText()=='Zauber','automatic switch follows German client')
  S.UI.frame:Hide()
end
GetLocale,C_Spell.GetSpellName,UnitClass,C_SpellBook.IsSpellKnown=savedLocale,savedName,savedClass,savedKnown
S.db.language='auto'; S.Scan()
;(function()
-- Stat-weight engine: actual item ratings, derived attributes and common
-- baseline across all learned ranks in both views; no mutation of the snapshot.
local wx={class='PRIEST',classData=S.Priest,level=60,race='Scourge',power=400,crit=10,haste=15,intellect=300,spirit=200,mana=6000,regen=176.25,castingRegen=98.125,talents={meditation=3,guidance=5,mentalStrength=5},setEffects={},known={},api={[g.id]={cost=604,cast=2.174}},useAPITiming=true,useAPICost=true,settings=S.Copy(S.defaults),conditions={}}
wx=S.WeightContext(wx)
local dx=S.WeightDelta(wx,'crit',1); near(dx.crit,10+1/14)
dx=S.WeightDelta(wx,'haste',1); near(dx.haste,15.1); near(S.Calculate(g,dx).cast,2.174*1.15/1.151); near(S.Calculate(g,dx).cost,604)
dx=S.WeightDelta(wx,'intellect',1); near(dx.intellect,301.1); near(dx.mana,6016.5); near(dx.crit,10+1.1/59.5)
dx=S.WeightDelta(wx,'spirit',1); near(dx.power,400.25); near(dx.regen,176.875); near(dx.castingRegen,98.4375)
dx=S.WeightDelta(wx,'mp5',10); near(dx.regen,186.25); near(dx.castingRegen,108.125)
dx=S.WeightDelta(wx,'power',25); near(dx.power,425); near(wx.power,400); near(wx.api[g.id].cast,2.174)
local low=S.Copy(wx); low.level=1; low.intellect=19.5; low.spirit=49.5; low.talents={}; low.regen=61.875; low.castingRegen=0
low=S.WeightContext(low)
dx=S.WeightDelta(low,'intellect',1); near(dx.mana,6008); near(dx.crit,10+1/5.2)
dx=S.WeightDelta(low,'spirit',1); near(dx.regen,61.875+.9375); near(dx.castingRegen,0)
local modifier=S.Copy(wx); modifier.race='Human'; modifier.auras={{id=20217}}
dx=S.WeightDelta(modifier,'spirit',1); near(dx.spirit,201.21)
modifier.race='Gnome'; dx=S.WeightDelta(modifier,'intellect',1); near(dx.mana,6000+1.21*15*1.05)
modifier.weightHasteRatingBonus=10; dx=S.WeightDelta(modifier,'haste',1); near(dx.haste,15+.1*1.15/1.10)
local shw=S.Copy(wx); shw.class='SHAMAN'; shw.classData=S.Shaman; shw.talents={mentalQuickness=2,ancestralKnowledge=5,mindfulness=3}
dx=S.WeightDelta(shw,'intellect',1); near(dx.power,400+.33); near(dx.crit,10+1.1/59.2)
local dw=S.Copy(wx); dw.class='DRUID'; dw.classData=S.Druid; dw.talents={heart=5,instinct=2,livingSpirit=3,reflection=3}; dw.relic={spiritMultiplier=.05}
dx=S.WeightDelta(dw,'intellect',1); near(dx.power,400+.275); near(dx.crit,10+1.1/59.9)
dx=S.WeightDelta(dw,'spirit',1); near(dx.spirit,201.2075)
near(S.ImpactScore(400,400.32,1000),3.2); near(S.ImpactScore(1000,1000.48,1000),4.8)
near(S.ImpactScore(50,49,100),-100); ok(S.ImpactScore(5,6,0)==nil and S.ImpactScore(nil,6,100)==nil)
local matrix,ref=S.StatWeights(wx,'hps',300,'single')
local byID={}; for _,row in ipairs(matrix) do byID[row.id]=row end
local goal=S.Calculate(g,wx); local record=byID[goal.id]; ok(record and ref>0,'common reference exists')
near(record.weights.power.gain,S.Calculate(g,S.WeightDelta(wx,'power',1)).hps-goal.hps)
near(record.weights.power.score,record.weights.power.gain/ref*10000)
near(record.weights.mp5.score,0)
local multiRows,refMulti=S.StatWeights(wx,'hps',300,'multi'); near(ref,refMulti)
local baselineMax,learned=0,{}
for _,rows in ipairs({matrix,multiRows}) do for _,row in ipairs(rows) do if row.eligible then
  baselineMax=math.max(baselineMax,row.weightBaseline or 0)
  for _,stat in ipairs(S.weightStats) do local gain=row.weights[stat[1]].gain
    if gain and gain~=0 then learned[#learned+1]=math.abs(gain) end
  end
end end end
near(ref,S.WeightReference(baselineMax,learned),'reference uses both views and learned marginal gains')
ok(ref<=baselineMax and (learned[math.floor((#learned+1)/2)]+learned[math.ceil((#learned+1)/2)])/2/ref*10000>=1-1e-9,'readable median')

local filtered=S.Filter(matrix,{search='Greater Heal',hideUnlearned=true,highest=true}); ok(#filtered==1 and filtered[1].weights.power.score==record.weights.power.score)
local sorted=S.SortWeights(matrix,'power',true); for i=2,#sorted do
  if sorted[i].weights.power.score then ok(sorted[i-1].weights.power.score>=sorted[i].weights.power.score,'stat sort descending') end
end
-- A tenfold common scale adjustment preserves every score ratio. Ignore
-- outliers in deciding readability; all-zero/no-reference stays untouched.
near(S.WeightReference(1000,{.01,.02,100}),100)
near(S.WeightReference(1000,{.001,.002,.003}),10)
near(S.WeightReference(1000,{.1,.2,100}),1000)
near(S.WeightReference(1000,{}),1000)
near(S.WeightReference(0,{.01}),0)
local oldPrefs=S.Copy(S.db); S.db.weightIncrement=50
local again,refAgain=S.StatWeights(wx,'hps',300,'single'); near(refAgain,ref)
for _,row in ipairs(again) do near(row.weights.power.gain,byID[row.id].weights.power.gain) end
S.LoadSettings(); ok(S.db.weightIncrement==nil and S.defaults.weightIncrement==nil,'obsolete increment migrated')
for k,v in pairs(oldPrefs) do S.db[k]=v end
for _,baseContext in ipairs({wx,shw,dw}) do
  for _,metricDef in ipairs(S.weightMetrics) do
    local rs,refA=S.StatWeights(baseContext,metricDef[1],1200,'single')
    local ms,refB=S.StatWeights(baseContext,metricDef[1],1200,'multi')
    near(refA,refB)
    for _,list in ipairs({rs,ms}) do for _,row in ipairs(list) do
      for _,stat in ipairs(S.weightStats) do
        local v=row.weights[stat[1]]
        ok(v.score==nil or (S.Number(v.score) and S.Number(v.gain)), 'finite stat comparison')
        if v.score then near(v.score,S.ImpactScore(v.before,v.after,refA)) end
      end
    end end
  end
end

local rr={spell={kind='direct'},amount=100,occupied=2,cast=2,cost=20,net=20,cooldown=0}
local tc={mana=100,regen=0,castingRegen=0}
near(S.WeightPerformance(rr,tc,'total',60),500)
near(S.WeightPerformance(rr,tc,'endurance',60),10)
tc.mana=1000; near(S.WeightPerformance(rr,tc,'total',60),3000)
tc.mana=100; tc.regen=50; tc.castingRegen=50
near(S.WeightPerformance(rr,tc,'total',60),3000); ok(S.WeightPerformance(rr,tc,'endurance',60)==nil)
tc.regen=50; tc.castingRegen=0; tc.mana=100
-- Sparse mana-limited cast cadence permits time outside the five-second rule.
near(S.WeightPerformance(rr,tc,'total',60),1000)
local cd=S.Copy(rr); cd.cooldown=30; tc.mana=1000; tc.regen=0; tc.castingRegen=0
near(S.WeightPerformance(cd,tc,'total',60),200)
near(S.WeightPerformance(cd,tc,'total',61),200); near(S.WeightPerformance(cd,tc,'total',62),300)
local hot={spell={kind='totem'},amount=1500,occupied=1.5,cast=0,cost=20,net=20,cooldown=0,duration=300,ticks=150}
near(S.WeightPerformance(hot,tc,'total',60),300); near(S.WeightPerformance(hot,tc,'total',302),1510)
hot.condition=true; ok(S.WeightPerformance(hot,tc,'total',60)==nil)
local hybrid={spell={kind='hybrid'},amount=160,occupied=2,cast=2,cost=20,net=20,duration=6,ticks=2,directHeal=100,periodicHeal=40,bloomHeal=20,cooldown=30}
near(S.WeightPerformance(hybrid,tc,'total',5),120)
near(S.WeightPerformance(hybrid,tc,'total',8),160)
local wt=S.Copy(wx); wt.liveFreeCast=true; ok(S.WeightPerformance(goal,S.WeightContext(wt),'total',300)==nil)
local snap=S.Copy(wx); snap.weightSnapshot={spirit=200,regen=176.25,castingRegen=98.125,talents={meditation=3},setEffects={}}; snap.spirit=240
dx=S.WeightContext(snap); near(dx.regen,201.25); near(dx.castingRegen,110.625)
-- UI renders the added view in both languages and classes, including controls,
-- independent reference, absence of hover and increment controls, details, and custom duration.
for _,class in ipairs({'PRIEST','SHAMAN','DRUID','PALADIN'}) do
  UnitClass=function() return class,class end
  C_SpellBook.IsSpellKnown=function() return true end
  S.Scan(); if not S.UI.frame:IsShown() then S.UI:Toggle() end
  S.db.language='enUS'; S.db.graph='weights'; S.db.weightMetric='total'; S.db.weightDuration=300
  S.db.weightSort='name'; S.db.weightDescending=false
  S.db.targetCounts='1'; S.db.highest=true; S.db.hideUnlearned=false; S.db.conditional=false; S.UI.search=''; S.UI.tab='Analysis'
  S.UI:Render(true)
  local buttons=visibleText(S.UI.pool,'button')
  ok(buttons['Stat Weights'] and buttons['Total healing'] and buttons['5m'],'weight controls')
  for _,n in ipairs({1,5,10,25,50}) do ok(not buttons['+'..n],'no increment control') end
  ok(not visibleText(S.UI.pool,'text')['Stat increase'],'increment label removed')
  ok(not buttons['Reset zoom'],'heatmap has no chart zoom')
  local cell,nameCell
  for _,w in ipairs(S.UI.pool.items.weightcell or {}) do if w:IsShown() then
    if w.label.justifyH=='LEFT' then nameCell=nameCell or w else cell=cell or w end
  end end
  ok(nameCell and not nameCell.hoverText and not nameCell.scripts.OnEnter,'spell name cell is clickable without a tooltip')
  nameCell.scripts.OnClick(nameCell); local title=S.UI.details.title:GetText(); ok(S.UI.details:IsShown()); S.UI.details:Hide()
  ok(cell and not cell.hoverText and not cell.scripts.OnEnter and not cell.scripts.OnLeave,'cell has no hover tooltip')
  local hover=S.UI.pool.dotHover
  cell.mouseOver=true; S.UI.scroll.mouseOver=true; S.UI.frame.scripts.OnUpdate(S.UI.frame,.05)
  ok(not hover or not hover:IsShown(),'stationary mouse does not trigger a cell tooltip')
  local previousScroll=S.UI.scroll:GetVerticalScroll()
  cell.scripts.OnMouseWheel(cell,-1); ok(S.UI.scroll:GetVerticalScroll()>=previousScroll,'cell forwards normal scrolling')
  cell.mouseOver=false; S.UI.scroll.mouseOver=false
  cell.scripts.OnClick(cell); ok(S.UI.details:IsShown() and S.UI.details.title:GetText()==title,'spell name and first number open same details'); S.UI.details:Hide()
  buttons['3m'].scripts.OnClick(); ok(S.db.weightDuration==180)
  local edit=S.UI.pool.items.edit[1]; edit:SetText('7.5'); edit.scripts.OnEnterPressed(edit); ok(S.db.weightDuration==450)
  buttons=visibleText(S.UI.pool,'button'); buttons['HPS'].scripts.OnClick(); ok(S.db.weightMetric=='hps' and not visibleText(S.UI.pool,'button')['5m'])
  buttons=visibleText(S.UI.pool,'button'); buttons['Heal power'].scripts.OnClick(); ok(S.db.weightSort=='power' and S.db.weightDescending)
  buttons=visibleText(S.UI.pool,'button'); buttons['2'].scripts.OnClick(); ok(S.db.targetCounts=='12')
  buttons=visibleText(S.UI.pool,'button'); buttons['1'].scripts.OnClick(); ok(S.db.targetCounts=='2')
  S.db.language='deDE'; S.UI:Render(); buttons=visibleText(S.UI.pool,'button')
  ok(buttons['Attributsgewichtung'] and buttons['Gesamtheilung'] and buttons['Willensk.'],'German heatmap controls')
  for _,w in ipairs(S.UI.pool.items.weightcell or {}) do if w:IsShown() then ok(not w.hoverText and not w.scripts.OnEnter,'German cells have no tooltip'); break end end
  S.UI.frame:Hide()
end
GetLocale,C_Spell.GetSpellName,UnitClass,C_SpellBook.IsSpellKnown=savedLocale,savedName,savedClass,savedKnown
S.db.language='auto'; S.Scan()
end)()
;(function()
-- Model mismatch warnings: compare independent, unmodified model against the
-- same snapshot's client data, without changing the displayed calculation.
local previousLanguage=S.db.language
local warningTitle='Warning: Normal spell model differs from client data.'
local function detailsText(row,context)
  S.UI:Details(row,context)
  local p=S.UI.details.pool
  local texts=visibleText(p,'text')
  local buttons=visibleText(p,'button')
  for _,key in ipairs({'Mana cost source','Cast time source'}) do ok(not texts[S.L(key)],'removed details label') end
  ok(not buttons[S.L('Copy calculation')],'removed calculation button')
  local warning
  for value in pairs(texts) do
    ok(not value:find('Confidence:',1,true) and not value:find('Datenbasis:',1,true),'generic confidence removed')
    if value:find(S.L(warningTitle),1,true) then warning=value end
  end
  return warning,texts
end
local function modelContext(classData,class)
  return {class=class,classData=classData,level=60,race='Dwarf',power=400,crit=20,haste=15,
    spirit=200,intellect=300,mana=6000,baseMana=1244,known={},api={},talents={},
    setEffects={},conditions={},settings=S.Copy(S.defaults),useAPICost=true,useAPITiming=true}
end
S.db.language='enUS'
for _,spec in ipairs({{S.Priest,'PRIEST',g},{S.Shaman,'SHAMAN',hw},{S.Druid,'DRUID',ht}}) do
  local context=modelContext(spec[1],spec[2]); local s=spec[3]
  context.known[s.id]=true
  local model=S.Calculate(s,context)
  ok(S.ModelMismatch(model,context)==nil,'missing API')
  ok(not detailsText(model,context),'no missing-data warning')
  context.api[s.id]={cost=model.cost,cast=S.Round(model.cast*1000)/1000}
  local matched=S.Calculate(s,context); ok(not S.ModelMismatch(matched,context),'matching API')
  ok(not detailsText(matched,context),'no matching-data warning')
  context.api[s.id]={cost=model.cost+12,cast=model.cast+.15}
  local row=S.Calculate(s,context); local mismatch=S.ModelMismatch(row,context)
  near(row.cost,model.cost+12); near(row.cast,model.cast+.15)
  near(mismatch.cost.model,model.cost); near(mismatch.cost.client,row.cost)
  near(mismatch.cast.model,model.cast); near(mismatch.cast.client,row.cast)
  local warning=detailsText(row,context)
  ok(warning and warning:find('Mana cost: model '..S.Fmt(model.cost)..', client '..S.Fmt(row.cost),1,true),'cost warning')
  ok(warning:find('Cast time: model '..S.Fmt(model.cast,3),1,true),'cast warning')
  S.db.language='deDE'
  warning=detailsText(row,context)
  ok(warning and warning:find('Manakosten: Modell ',1,true) and warning:find('Wirkzeit: Modell '..S.DisplayFmt(model.cast,3),1,true),'German warning')
  S.db.language='enUS'
  context.useAPITiming=false
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and mismatch.cost and not mismatch.cast,'haste override suppresses timing only')
  context.useAPICost=false
  ok(not S.ModelMismatch(S.Calculate(s,context),context),'incompatible overrides')
  ok(not detailsText(S.Calculate(s,context),context),'warning cleared after override')
  context.useAPICost=true; context.useAPITiming=true
  context.liveFreeCast=true
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and not mismatch.cost and mismatch.cast,'free cast suppresses cost only')
  context.liveFreeCast=false; context.liveInstantCast=true
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and mismatch.cost and not mismatch.cast,'instant aura suppresses cast only')
  context.liveInstantCast=false; context.liveNatureGrace=true
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and mismatch.cost and not mismatch.cast,'temporary cast buff')
  context.liveNatureGrace=false; context.apiCostTransient=true; context.apiTimingTransient=true
  ok(not S.ModelMismatch(S.Calculate(s,context),context),'temporary effects on captured baseline')
  context.apiCostTransient=nil; context.apiTimingTransient=nil
  context.known[s.id]=false
  ok(not S.ModelMismatch(S.Calculate(s,context),context),'unlearned spell')
  context.known[s.id]=true
  context.api[s.id]={cost=model.cost+1,cast=model.cast+.0009}
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and mismatch.cost and not mismatch.cast,'one mana mismatch; millisecond tolerance')
  context.api[s.id]={cast=model.cast+.002}
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and mismatch.cast and not mismatch.cost,'partial API')
  context.api[s.id]={cost=model.cost,cast=0}
  mismatch=S.ModelMismatch(S.Calculate(s,context),context); ok(mismatch and mismatch.cast and not mismatch.cost,'valid unexpected zero cast time')
end
-- Instant spells and channels do not mistake API zero for a cast mismatch.
local context=modelContext(S.Priest,'PRIEST')
local renew=spell('renew',9); context.known[renew.id]=true; context.api[renew.id]={cost=renew.mana,cast=0}
ok(not S.ModelMismatch(S.Calculate(renew,context),context),'normal instant')
local penance=spell('penance',4); context.talents.penance=1; context.known[penance.id]=true
context.api[penance.id]={cost=penance.mana,cast=0}
ok(not S.ModelMismatch(S.Calculate(penance,context),context),'Penance channel')
context.api[penance.id].cost=penance.mana-10
local mismatch=S.ModelMismatch(S.Calculate(penance,context),context); ok(mismatch and mismatch.cost and not mismatch.cast,'channel mana still comparable')
context.talents.inner=1; context.conditions.inner=true; context.known[g.id]=true
context.api[g.id]={cost=g.mana,cast=g.cast/(1+context.haste/100)}
local conditional=S.Calculate(g,context,1,true)
near(conditional.cost,0); ok(not S.ModelMismatch(conditional,context),'conditional free cast not a mismatch')
context.api[g.id].cost=g.mana-10
mismatch=S.ModelMismatch(S.Calculate(g,context,1,true),context)
ok(mismatch and mismatch.cost and mismatch.cost.model==g.mana,'conditional row compares normal model')
local dc=modelContext(S.Druid,'DRUID')
dc.known[tr.id]=true; dc.api[tr.id]={cost=tr.mana,cast=0}
ok(not S.ModelMismatch(S.Calculate(tr,dc,5),dc),'Tranquility channel')
dc.talents.swiftmend=1; dc.known[sm.id]=true; dc.known[rj.id]=true
dc.api[sm.id]={cost=249,cast=0}
local swipe=D.Calculate(sm,dc,1,false,rj)
ok(not S.ModelMismatch(swipe,dc),'Swiftmend required base-mana cost')
dc.api[sm.id].cost=200
mismatch=S.ModelMismatch(D.Calculate(sm,dc,1,false,rj),dc)
ok(mismatch and mismatch.cost and mismatch.cost.model==249,'Swiftmend uses correct source and base mana')
local warning,texts=detailsText(D.Calculate(sm,dc,1,false,rj),dc)
ok(warning and texts[swipe.effectNote],'specific mechanics retained')
S.UI.details:Hide()
S.db.language=previousLanguage
end)()
;(function()
-- Replay the level-60 Holy Priest export from Forever build 71619.
-- The old combined Flash Heal amount must remain the two-recipient potential,
-- while the ordinary row competes using primary healing alone.
local context={class='PRIEST',classData=S.Priest,level=60,race='Scourge',power=451,
  crit=7.7895998954773,haste=14.999992370605,spirit=300,intellect=297,mana=5551,
  regen=252.75499343872,castingRegen=143.37999343872,known={},api={},
  talents={twin=5,mentalStrength=5,mental=2,shield=3,meditation=3,inner=1,soul=1,
    renew=3,holycrit=2,fury=5,improved=3,binding=1,litany=1,guidance=5,healing=3,mending=1,redemption=1},
  manaProc=10,cooldownReduction=0,disciplineTuning=true,setEffects={},warnings={},
  settings=S.Copy(S.defaults),conditions={hope=true,litany=true},useAPICost=true,useAPITiming=true}
local apiByFamily={
  lesser={{25,1.304},{38,1.739},{64,2.174}}, heal={{132,2.174},{174,2.174},{217,2.174},{259,2.174}},
  greater={{314,2.174},{387,2.174},{463,2.174},{557,2.174}},
  flash={{125,1.304},{155,1.304},{185,1.304},{215,1.304},{265,1.304},{315,1.304},{380,1.304}},
  renew={{28,0},{60,0},{98,0},{130,0},{158,0},{191,0},{232,0},{284,0},{339,0}},
  prayer={{410,2.609},{560,2.609},{770,2.609},{1030,2.609}},
  mending={{166,0},{241,0},{308,0}},
  shield={{17,0},{30,0},{48,0},{65,0},{78,0},{93,0},{112,0},{132,0},{158,0},{186,0}}
}
for _,s in ipairs(S.Priest.spells) do
  local a=apiByFamily[s.key] and apiByFamily[s.key][s.rank]
  context.known[s.id]=a~=nil or s.key=='sacrifice'
  if a then context.api[s.id]={cost=a[1],cast=a[2]} end
end
local solo=S.Rows(context,'single'); local multi=S.Rows(context,'multi')
local function flashRows(rows)
  local found={}
  for _,row in ipairs(rows) do if row.spell.key=='flash' then
    ok(not found[row.rank],'one Flash Heal variant per rank in each view')
    found[row.rank]=row
  end end
  return found
end
local a,b=flashRows(solo),flashRows(multi)
ok(#a==7 and #b==7,'all Flash Heal ranks appear in their respective views')
local combined={381.13,495.41,704.53,927.36,1227.90,1466.19,1770.30}
for i=1,7 do
  local first,second=a[i],b[i]
  ok(first.targets==1 and first.category=='direct' and not first.holyBinding)
  ok(second.targets==2 and second.category=='multi' and second.holyBinding)
  ok(first.id~=second.id and first.spell.id==second.spell.id and first.standard and second.standard)
  near(first.binding,0); near(second.binding,first.heal*.5); near(second.heal,first.heal*1.5)
  near(second.perTarget,first.heal); near(first.normal,second.normal)
  near(first.cost,second.cost); near(first.net,second.net); near(first.cast,second.cast)
  near(first.proc,10); near(second.proc,10); near(first.casts,second.casts)
  near(first.mps,second.mps); near(second.hps,1.5*first.hps); near(second.hpm,1.5*first.hpm)
  ok(math.abs(second.heal-combined[i])<=.0051,'original exported potential')
end
ok(S.Fmt(a[7].heal,2)=='1180.20' and S.Fmt(b[7].heal,2)=='1770.30')
ok(S.Fmt(a[7].hpm,2)=='3.19' and S.Fmt(b[7].hpm,2)=='4.78')
near(a[7].net,370)
local greater=S.Calculate(spell('greater',4),context)
ok(S.Fmt(greater.heal,2)=='2495.48' and S.Fmt(greater.hpm,2)=='4.56','Greater Heal unchanged')
local h,m=S.Leaders(solo,'standard'); ok(h.spell.key=='greater' and h.rank==4,'primary-only HPS leader')
for _,f in ipairs({S.Frontier(solo)}) do for _,row in ipairs(f) do ok(not row.holyBinding,'no extra self-heal on single-target frontier') end end
local function highestFlash(rows,hide)
  local flash=flashRows(S.Filter(rows,{highest=true,hideUnlearned=hide,search='Flash Heal'}))
  local count=0; local only; for _,row in pairs(flash) do count=count+1;only=row end
  ok(count==1,'one highest flash rank'); return only
end
ok(highestFlash(solo,true).rank==7 and highestFlash(multi,true).rank==7)
context.known[10917]=false
ok(highestFlash(S.Rows(context,'single'),true).rank==6 and highestFlash(S.Rows(context,'multi'),true).rank==6)
ok(highestFlash(S.Rows(context,'multi'),false).rank==7 and not highestFlash(S.Rows(context,'multi'),false).eligible)
context.known[10917]=true
-- Both rows use the same underlying client cost and activated refunds.
context.settings.conditional=true
for _,view in ipairs({'single','multi'}) do
  local found=0
  for _,row in ipairs(S.Rows(context,view)) do if row.spell.id==10917 and row.condition then
    found=found+1; near(row.refund,19); near(row.net,351); ok(not row.standard)
    near(row.heal,view=='single' and a[7].heal or b[7].heal)
  end end
  ok(found==1,'conditional Litany row in each view')
end
context.settings.conditional=false
-- Without Holy Binding, no extra Flash Heal variant can appear.
local noTalent=S.Copy(context); noTalent.classData=S.Priest; noTalent.talents.binding=0
ok(next(flashRows(S.Rows(noTalent,'multi')))==nil)
near(S.Calculate(spell('flash',7),noTalent).heal,a[7].heal)
ok(S.Calculate(spell('flash',7),noTalent,2).targets==1)
local f0=S.Breakpoints(noTalent,'flash',1000,2); ok(#f0==0,'no two-target breakpoint without talent')
-- Other spells and Aegis modeling are not altered by the new split.
local aegisContext=S.Copy(context); aegisContext.talents.aegis=3
local x,y=S.Calculate(spell('flash',7),aegisContext,1),S.Calculate(spell('flash',7),aegisContext,2)
near(x.aegis,y.aegis); near(y.amount,x.amount+y.binding); near(x.cost,y.cost)
-- Efficiency breakpoints use precisely the selected target scenario.
local fa,ba=S.Breakpoints(context,'flash',1000,1)
local fb,bb=S.Breakpoints(context,'flash',1000,2)
ok(#fa==7 and #fb==7 and #ba==#bb)
for i=1,7 do
  ok(fa[i].targets==1 and fb[i].targets==2 and fb[i].holyBinding)
  near(fb[i].a,fa[i].a*1.5); near(fb[i].b,fa[i].b*1.5)
end
for i=1,#ba do ok(ba[i].spell.id==bb[i].spell.id); near(ba[i].power,bb[i].power) end
-- Marginal impacts use each scenario's amount, while the mana/time cost
-- and common reference remain identical regardless of view.
for _,metric in ipairs({'amount','hps','hpm','total','endurance'}) do
  local sa,ra=S.StatWeights(context,metric,300,'single')
  local sb,rb=S.StatWeights(context,metric,300,'multi')
  local wa,wb=flashRows(sa)[7],flashRows(sb)[7]
  near(ra,rb); ok(wa and wb and wa.id~=wb.id)
  if S.Number(wa.weightBaseline) then near(wb.weightBaseline,wa.weightBaseline*(metric=='endurance' and 1 or 1.5)) end
  for _,def in ipairs(S.weightStats) do
    local xa,xb=wa.weights[def[1]],wb.weights[def[1]]
    if S.Number(xa.gain) then near(xb.gain,xa.gain*(metric=='endurance' and 1 or 1.5)); near(xb.score,xa.score*(metric=='endurance' and 1 or 1.5)) else ok(xb.gain==nil) end
  end
end
-- Names, diagnostic exports and rendered UI consistently distinguish the cases.
local restoreLanguage,restoreContext,restoreDB=S.db.language,S.Context,S.db
local restoreSearch,restoreTab,restoreFamily,restoreCategory=S.UI.search,S.UI.tab,S.UI.breakGroup,S.UI.category
if not S.UI.frame:IsShown() then S.UI.frame:Show() end
S.db=S.Copy(S.defaults); context.settings=S.db; S.Context=function() return context end
S.db.highest=true; S.db.hideUnlearned=true; S.db.spellColors=true; S.db.weightMetric='hpm'
S.UI.search=''; S.UI.category=nil
for _,lang in ipairs({'enUS','deDE'}) do
  S.db.language=lang
  local baseName=lang=='enUS' and 'Flash Heal' or 'Blitzheilung'
  local selfName=baseName..(lang=='enUS' and ' [+self]' or ' [+selbst]')
  ok(S.RowName(a[7])==baseName and S.RowName(b[7])==selfName)
  local export=S.ExportSpells(context,{a[7],b[7]})
  ok(export:find(baseName..'\t7\t1\ttrue\t1180.20',1,true) and export:find(selfName..'\t7\t2\ttrue\t1770.30',1,true))
  ok(export:find('\t1180.20\t0.00\t1\t0.00\n',1,true) and export:find('\t1180.20\t590.10',1,true),'separate export primary and self amounts')
  for _,view in ipairs({'single','multi'}) do
    S.db.targetCounts=view=='single' and '1' or '23456'; S.UI.tab='Spells'; S.UI:Render(true)
    local expectedName=view=='single' and baseName or selfName
    local expectedRow=view=='single' and a[7] or b[7]
    local numFlash=0
    for _,widget in ipairs(S.UI.pool.items.row or {}) do if widget:IsShown() and widget.cells[1]:GetText():find(baseName,1,true) then
      numFlash=numFlash+1
      ok(widget.cells[1]:GetText()==expectedName and widget.cells[2]:GetText()=='7','table correctly labeled')
      ok(widget.cells[3]:GetText()==S.DisplayFmt(expectedRow.amount) and widget.cells[7]:GetText()==S.DisplayFmt(expectedRow.hpm,2),'table correct scenario values')
      widget.scripts.OnClick()
      ok(S.UI.details.title:GetText()==expectedName..' R7','details title identifies scenario')
      local texts=visibleText(S.UI.details.pool,'text')
      ok((texts[S.L('Holy Binding self-healing')]~=nil)==(view=='multi'),'details self-healing only in multi-target')
      ok((texts[S.L('Primary target healing')]~=nil)==(view=='multi'))
      ok(texts[S.L(expectedRow.effectNote)],'localized mechanic note')
      S.UI.details:Hide()
    end end
    ok(numFlash==1,'one visible highest Flash Heal rank')
    S.UI.tab='Analysis'; S.db.graph='frontier'; S.UI.category=nil; S.UI:Render(true)
    local found=false
    for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() and dot.hoverText==expectedName..' R7' then
      found=true; dot.scripts.OnClick(dot); ok(S.UI.details.title:GetText()==expectedName..' R7'); S.UI.details:Hide()
    end end
    ok(found and visibleText(S.UI.pool,'text')[expectedName],'scatter plot and legend distinguish scenarios')
    S.db.graph='breakpoints'; S.UI.breakGroup='fast'; S.UI:Render(true)
    ok(visibleText(S.UI.pool,'button')[S.L('Fast heals')],'breakpoint group selection')
    local choice=view=='single' and '×1' or '×2'..S.L(' [+self]')
    visibleText(S.UI.pool,'button')[choice].scripts.OnClick()
    local labels=visibleText(S.UI.pool,'text')
    ok(labels[expectedName..' R7'] and labels[S.DisplayFmt(expectedRow.hpm,3)..' HPM'],'breakpoint curve labels match scenario')
    ok(S.UI.breakpointCache.family[7].targets==expectedRow.targets,'correct breakpoint scenario')
    S.db.graph='weights'; S.db.targetCounts=view=='single' and '1' or '2'; S.UI:Render(true)
    local cells=visibleText(S.UI.pool,'weightcell'); ok(cells[expectedName..' R7'],'stat weight name/target filter')
    cells[expectedName..' R7'].scripts.OnClick(); ok(S.UI.details.title:GetText()==expectedName..' R7'); S.UI.details:Hide()
    if view=='multi' then
      S.db.targetCounts='3'; S.UI:Render(true)
      ok(not visibleText(S.UI.pool,'weightcell')[expectedName..' R7'],'no binding on 3-target filter')
    end
  end
end
S.db.language='enUS'; context.talents.binding=0; S.db.targetCounts='23456'; S.db.graph='breakpoints'; S.UI.breakGroup='fast'; S.UI:Render(true)
ok(S.UI.breakGroup=='fast' and S.UI.breakpointCache.family[1].targets==1 and not visibleText(S.UI.pool,'button')['×2 [+self]'],'fall back to primary heal when talent removed')
S.UI.frame:Hide(); S.Context=restoreContext; S.db=restoreDB; S.db.language=restoreLanguage
S.UI.search,S.UI.tab,S.UI.breakGroup,S.UI.category=restoreSearch,restoreTab,restoreFamily,restoreCategory
end)()
-- Target classification is a recipient-count invariant across all spell ranks,
-- gear/talent states, and conditional scenarios, including derived calculations.
;(function()
local function setup(class)
  local data=S.classes[class]
  local c={class=class,classData=data,race='Dwarf',level=60,power=451,crit=12,haste=15,
    mana=5551,spirit=300,intellect=297,regen=252,castingRegen=143,baseMana=1244,
    spiritRegen=200,talents={},known={},api={},conditions={},settings=S.Copy(S.defaults),
    setEffects={},manaProc=10,cooldownReduction=0,warnings={},talentOverrides={}}
  for _,t in ipairs(data.talents) do c.talents[t[1]]=t[3] end
  for _,sp in ipairs(data.spells) do c.known[sp.id]=true end
  for _,k in ipairs({'litany','hope','riptide','swiftness','regrowthDirect','naturegrace'}) do c.conditions[k]=true end
  return c
end
local function rowsByClass(c)
  local ids={}; local result={single=S.Rows(c,'single'),multi=S.Rows(c,'multi')}
  for _,view in ipairs({'single','multi'}) do
    for _,r in ipairs(result[view]) do
      ok((r.targets==1)==(view=='single'),c.class..' target view mismatch: '..r.name)
      ok(not ids[r.id],'unique row ID across views: '..r.id); ids[r.id]=true
      local x=S.RecalculateRow(r,c)
      near(r.amount,x.amount); near(r.net,x.net); near(r.cast,x.cast)
      ok(r.targets==x.targets and r.id==x.id,'recalculation preserves target scenario')
    end
  end
  return result
end
local function find(rows,key,rank,targets,mode,condition)
  for _,r in ipairs(rows) do
    if r.spell.key==key and r.rank==rank and r.targets==targets and r.condition==(condition or false) and
       (not mode or r.targetScenario and r.targetScenario.selfMode==mode) then return r end
  end
  error('missing '..key..' rank '..rank..' x'..targets..' '..tostring(mode))
end
local specs={
 PRIEST={{'prayer',5,5},{'nova',6,5},{'mending',3,5},{'binding',6,2}},
 SHAMAN={{'chain',3,3},{'stream',5,5}},
 DRUID={{'wildgrowth',3,5},{'tranq',4,5}},
}
for _,class in ipairs({'PRIEST','SHAMAN','DRUID'}) do
  local context=setup(class)
  local rows=rowsByClass(context)
  for _,spec in ipairs(specs[class]) do
    local key,rank,maxTargets=unpack(spec)
    local one=find(rows.single,key,rank,1)
    for count=2,maxTargets do
      local r=find(rows.multi,key,rank,count)
      local factor=key=='chain' and (count==2 and 1.5 or 1.75) or count
      near(r.amount,one.amount*factor); near(r.net,one.net)
      near(r.cast,one.cast); near(r.occupied,one.occupied)
      if r.hpm then near(r.hpm,one.hpm*factor) end
      if key=='mending' then ok(r.ticks==count and one.ticks==1,'Mending trigger count') end
    end
    if one.standard and one.hpm then
      local f=S.Breakpoints(context,key,500,maxTargets)
      for _,v in ipairs(f) do
        ok(v.targets==maxTargets,'breakpoint uses selected group size')
        local r=find(rows.multi,key,v.s.rank,maxTargets)
        near(S.RecalculateRow(v.row,context).hpm,r.hpm)
      end
      ok(#f>0)
    end
  end
  context.settings.conditional=true; rowsByClass(context)
  if class=='SHAMAN' then
    local conditionalRows=S.Rows(context,'single')
    ok(find(conditionalRows,'chain',3,1,nil,true).targets==1)
    ok(find(conditionalRows,'chain',3,1).category=='direct','one-target Chain Heal is direct')
  end
end
local priest=setup('PRIEST')
local base=rowsByClass(priest)
priest.setEffects.oracleSelf=.02
local active=rowsByClass(priest)
for _,r in ipairs(base.single) do
  local x=find(active.single,r.spell.key,r.rank,1)
  near(x.amount,r.amount,'Oracle does not inflate one-target performance')
end
local greater=find(active.single,'greater',4,1)
local greater2=find(active.multi,'greater',4,2,'extra')
near(greater2.heal,greater.heal*1.02); near(greater2.oracleHealing,greater.heal*.02)
near(greater2.amount,greater.amount+greater2.oracleHealing)
near(greater2.net,greater.net); near(greater2.cast,greater.cast)
local flash=find(active.single,'flash',7,1)
local flash2=find(active.multi,'flash',7,2,'extra')
near(flash2.binding,flash.heal*.5); near(flash2.oracleHealing,flash.heal*.02)
near(flash2.heal,flash.heal*1.52); near(flash2.net,flash.net)
for _,key in ipairs({'lesser','heal','renew','penance','grace','contingency','shield','desperate','sacrifice'}) do
  if key~='grace' and key~='contingency' and key~='sacrifice' then
    local r=find(active.single,key,1,1)
    local found=false
    for _,v in ipairs(active.multi) do if v.spell.key==key and v.rank==1 then found=true; near(v.oracleHealing,r.heal*.02) end end
    ok(found==(key~='shield' and key~='desperate'),'Oracle valid recipient for '..key)
  end
end
for _,key in ipairs({'prayer','mending'}) do
  local r=find(active.multi,key,1,3,'base')
  local included=find(active.multi,key,1,3,'included')
  local extra=find(active.multi,key,1,3,'extra')
  local solo=find(active.single,key,1,1,'base')
  ok(r.id~=included.id and included.id~=extra.id and r.id~=extra.id,'same target count unique scenarios')
  near(r.heal,3*solo.heal); near(included.heal,3.04*solo.heal); near(extra.heal,2.04*solo.heal)
  near(included.net,r.net); near(extra.net,r.net)
  local six=find(active.multi,key,1,6,'extra')
  near(six.heal,5.1*solo.heal)
  local f=S.Breakpoints(priest,key,500,extra.targetScenario)
  ok(#f>0)
  for _,v in ipairs(f) do
    near(S.RecalculateRow(v.row,priest).hpm,find(active.multi,key,v.s.rank,3,'extra').hpm)
    ok(v.row.targetScenario.selfMode=='extra' and v.targets==3)
  end
end
local nova=find(active.multi,'nova',6,5,'included')
local nova1=find(active.single,'nova',6,1)
near(nova.heal,nova1.heal*5.08)
near(find(active.multi,'nova',6,4,'base').heal,nova1.heal*4)
near(find(active.multi,'nova',6,4,'included').heal,nova1.heal*4.06)
local legacy=find(active.multi,'binding',6,2,'included')
near(legacy.heal,find(active.single,'binding',6,1).heal*2.02)
for _,r in ipairs(active.multi) do if r.spell.key=='nova' or r.spell.key=='binding' then ok(r.targets<=r.spell.maxTargets) end end
priest.talents.binding=0
local onlyOracle=find(S.Rows(priest,'multi'),'flash',7,2,'extra')
near(onlyOracle.heal,flash.heal*1.02); ok(not onlyOracle.holyBinding)
priest.talents.binding=1
local renew=find(active.single,'renew',9,1)
priest.setEffects.renewTicks=1
local longer=S.Calculate(renew.spell,priest)
near(longer.tick,renew.tick); near(longer.heal,renew.heal*1.2); near(longer.net,renew.net); near(longer.duration,18); ok(longer.ticks==6)
-- Shared reference and matching marginal gain for each distinct scenario.
priest.talents.aegis=0 -- isolate the extra healing from unchanged primary-target absorption
for _,metric in ipairs({'amount','hps','hpm','total','endurance'}) do
  local one,ref=S.StatWeights(priest,metric,300,'single')
  local many,ref2=S.StatWeights(priest,metric,300,'multi')
  near(ref,ref2)
  local a,b=find(one,'greater',4,1),find(many,'greater',4,2,'extra')
  for _,def in ipairs(S.weightStats) do
    local x,y=a.weights[def[1]],b.weights[def[1]]
    if x.gain then near(y.gain,x.gain*(metric=='endurance' and 1 or 1.02)) else ok(y.gain==nil) end
  end
end
-- Test set scanning, thresholds and existing bonus override infrastructure.
local savedClass,savedID,savedLink,savedItem=UnitClass,GetInventoryItemID,GetInventoryItemLink,C_Item.GetItemInfo
local savedDB,savedOverrides=S.db,S.overrides
UnitClass=function() return 'Priest','PRIEST' end
local gear={21348,21349,21350,21351,21352}; local count=2
GetInventoryItemID=function(_,slot) if slot<=count then return gear[slot] end end
GetInventoryItemLink=function(_,slot) if slot<=count then return 'item:'..gear[slot] end end
C_Item.GetItemInfo=function() return 'Oracle item',nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,507 end
S.db=S.Copy(S.defaults); S.overrides={stats={},sets={},talents={}}
local scanned=S.Scan(); ok(scanned.sets.oracle==2 and scanned.setEffects.oracleSelf==0)
count=3; scanned=S.Scan(); ok(scanned.sets.oracle==3); near(scanned.setEffects.oracleSelf,.02)
count=5; scanned=S.Scan(); near(scanned.setEffects.renewTicks,1)
S.overrides.sets['oracle:3']=false; near(S.Context().setEffects.oracleSelf,0)
S.overrides.sets['oracle:3']=true; near(S.Context().setEffects.oracleSelf,.02)
UnitClass,GetInventoryItemID,GetInventoryItemLink,C_Item.GetItemInfo=savedClass,savedID,savedLink,savedItem
S.db,S.overrides=savedDB,savedOverrides
S.Scan()
-- UI breakpoint selector and target filter use the same modeled row, in
-- each language, including numeric target count and additional caster.
local restoreContext,restoreDB,restoreTab,restoreFamily,restoreSearch=S.Context,S.db,S.UI.tab,S.UI.breakGroup,S.UI.search
if not S.UI.frame:IsShown() then S.UI.frame:Show() end
S.db=S.Copy(S.defaults); S.db.targetCounts='23456'; S.db.highest=true; S.db.hideUnlearned=true; S.db.graph='breakpoints'
S.Context=function() return priest end; priest.settings=S.db; S.UI.tab='Analysis'; S.UI.search=''; S.UI.breakGroup='group'; S.UI.breakScenario={}
for _,lang in ipairs({'enUS','deDE'}) do
  S.db.language=lang; S.db.graph='breakpoints'; S.UI:Render(true)
  local btns=visibleText(S.UI.pool,'button')
  local extraLabel='×3'..S.L(' [+self]')
  ok(btns['×3'] and btns[extraLabel] and btns['×3'..S.L(' [Oracle]')],'distinct breakpoint scenarios')
  btns[extraLabel].scripts.OnClick()
  local cache=S.UI.breakpointCache
  ok(cache.family[1].row.targetScenario.baseTargets==2 and cache.family[1].targets==3)
  local hpm=find(S.Rows(priest,'multi'),'prayer',1,3,'extra').hpm
  ok(visibleText(S.UI.pool,'text')[S.DisplayFmt(hpm,3)..' HPM'],'selected scenario HPM in chart')
  S.db.graph='weights'; S.db.weightMetric='hpm'; S.UI:Render(true)
  btns=visibleText(S.UI.pool,'button')
  ok(btns['1'] and btns['6'],'all supported counts including Oracle'); S.db.targetCounts='1'; S.UI:Render(true); btns=visibleText(S.UI.pool,'button')
  btns['6'].scripts.OnClick(); ok(S.db.targetCounts=='16')
  local cells=visibleText(S.UI.pool,'weightcell')
  local name=S.RowName(find(S.Rows(priest,'multi'),'prayer',5,6,'extra'))..' R5 ×6'
  ok(cells[name],'six-target Oracle scenario shown')
  cells[name].scripts.OnClick(); ok(visibleText(S.UI.details.pool,'text')[S.L('Expected Oracle self-healing')])
  S.UI.details:Hide()
end
for _,case in ipairs({{'SHAMAN','chain',3},{'DRUID','wildgrowth',3},{'DRUID','tranq',4}}) do
  local context=setup(case[1]); S.Context=function() return context end; context.settings=S.db; S.db.language='enUS'; S.db.graph='breakpoints'; S.db.targetCounts='23456'; S.UI.breakGroup=case[2]=='wildgrowth' and 'hot' or case[2]=='tranq' and 'channel' or case[2]; S.UI.category=nil; S.UI:Render(true)
  local btns=visibleText(S.UI.pool,'button'); ok(btns['×3'],'native multi-target scenario selector')
  btns['×3'].scripts.OnClick(); ok(S.UI.breakpointCache.family[1].targets==3)
  local w=find(S.Rows(context,'multi'),case[2],case[3],3)
  ok(visibleText(S.UI.pool,'text')[S.DisplayFmt(w.hpm,3)..' HPM'],'native multi-target curve uses correct HPM')
  S.db.targetCounts='1'; S.UI:Render(true)
  ok(S.UI.breakpointCache.family[1].targets==3,'breakpoint selection independent of shared counts')
  visibleText(S.UI.pool,'button')['×1'].scripts.OnClick()
  ok(S.UI.breakpointCache.family[1].targets==1)
  local solo=find(S.Rows(context,'single'),case[2],case[3],1)
  ok(visibleText(S.UI.pool,'text')[S.DisplayFmt(solo.hpm,3)..' HPM'],'native single-target curve uses correct HPM')
end
-- Combined must preserve every scenario exactly once and use a shared scale.
for _,class in ipairs({'PRIEST','SHAMAN','DRUID'}) do
  local context=setup(class)
  if class=='PRIEST' then context.setEffects.oracleSelf=.02 end
  context.settings.conditional=true
  local separate=rowsByClass(context)
  local merged=S.Rows(context,'combined')
  local byID={}
  for _,row in ipairs(merged) do
    ok(not byID[row.id],'duplicate combined scenario'); byID[row.id]=row
  end
  ok(#merged==#separate.single+#separate.multi)
  for _,set in ipairs({separate.single,separate.multi}) do for _,row in ipairs(set) do
    local actual=byID[row.id]; ok(actual and actual.targets==row.targets)
    near(actual.amount,row.amount)
  end end
  local weights,reference,scale=S.StatWeights(context,'hps',300,'combined')
  local count,maximum=0,0
  for _,view in ipairs({'single','multi'}) do
    local list,ref,peak=S.StatWeights(context,'hps',300,view)
    near(ref,reference); maximum=math.max(maximum,peak)
    for _,row in ipairs(list) do
      count=count+1; local both=weights[count]
      ok(both.id==row.id); near(both.weights.power.score,row.weights.power.score)
    end
  end
  ok(#weights==count); near(scale,maximum)
end
for _,lang in ipairs({'enUS','deDE'}) do
  local context=setup('SHAMAN')
  S.db=S.Copy(S.defaults); S.db.language=lang
  S.Context=function() return context end; context.settings=S.db
  S.UI.tab='Spells'; S.UI.category=nil; S.UI.breakScenario={}; S.UI.breakGroup='chain'
  S.UI:Render(true)
  local function click(name)
    local button=visibleText(S.UI.pool,'button')[S.L(name)]
    ok(button,'missing button '..name); button.scripts.OnClick()
  end
  local buttons=visibleText(S.UI.pool,'button')
  ok(not buttons[S.L('Single target')] and not buttons[S.L('Multi-target')] and not buttons['Combined'])
  click('1'); ok(S.db.targetCounts=='1','at least one count')
  click('3'); click('2'); ok(S.db.targetCounts=='123')
  click('2'); ok(S.db.targetCounts=='13')
  local function matches(name)
    return name:find('×2',1,true) or name:find('×4',1,true) or name:find('×5',1,true)
  end
  for _,widget in ipairs(S.UI.pool.items.row) do if widget:IsShown() then
    ok(not matches(widget.cells[1]:GetText()),'unselected spell row')
  end end
  S.UI.tab='Analysis'; S.UI:Render(true)
  local square,circle=false,false
  for _,dot in ipairs(S.UI.pool.items.dot) do if dot:IsShown() then
    ok(not matches(dot.hoverText),'unselected point')
    if dot.tex:IsShown() then square=true
    elseif dot.strips and dot.strips[1]:IsShown() then circle=true end
  end end
  ok(square and circle,'distinct markers for combined plot')
  click('Stat Weights')
  local cells=visibleText(S.UI.pool,'weightcell')
  for name in pairs(cells) do ok(not matches(name),'unselected weight row') end
  click('3'); click('2'); ok(S.db.targetCounts=='12')
  click('HPS vs HPM')
  local two=false
  for _,dot in ipairs(S.UI.pool.items.dot) do if dot:IsShown() then
    ok(not dot.hoverText:find('×3',1,true))
    if dot.hoverText:find('×2',1,true) then two=true end
  end end
  ok(two,'weights selection carries to frontier')
  click('Efficiency breakpoints')
  ok(not visibleText(S.UI.pool,'button')['1'])
  click('×3'); local cache=S.UI.breakpointCache
  ok(cache.family[1].targets==3 and S.db.targetCounts=='12')
  S.UI:Render(false,true); ok(S.UI.breakpointCache==cache)
  click('Standard heals'); ok(S.UI.breakpointCache.family[1].s.key=='hw')
  click('HPS vs HPM'); click('Select all'); ok(S.db.targetCounts=='12345')
  local oldShift=IsShiftKeyDown; IsShiftKeyDown=function() return true end
  click('1'); IsShiftKeyDown=oldShift; ok(S.db.targetCounts=='1')
  for _,dot in ipairs(S.UI.pool.items.dot) do if dot:IsShown() then
    ok(dot.tex:IsShown() and (not dot.strips or not dot.strips[1]:IsShown()),'pooled square restored')
  end end
end
-- The Bounce/Chain mechanism filters intersect the shared target counts,
-- including single, mixed, and multi-only selections. The engine summaries
-- and points must agree even when the recipient classification is different.
local previousCategory,previousViews,previousDetails=S.UI.category,S.UI.chartViews,S.UI.Details
local previousShift=IsShiftKeyDown
for _,case in ipairs({{'PRIEST','mending','Bounce','bounce','5'},{'SHAMAN','chain','Chain','chain','3'}}) do
  local context=setup(case[1]); local family=case[2]; local category=case[4]
  local all=S.Rows(context,'combined')
  local function expected(counts)
    local selected,byID={},{}
    local bestH,bestM
    for _,r in ipairs(all) do
      if r.standard and counts:find(tostring(r.targets),1,true) then
        selected[#selected+1]=r
        if r.spell.key==family then
          byID[r.id]=r
          if not bestH or r.hps>bestH.hps then bestH=r end
          if not bestM or r.hpm>bestM.hpm then bestM=r end
        end
      end
    end
    return selected,byID,bestH,bestM
  end
  -- Check every nonempty subset of supported counts (including counts with
  -- no Chain Heal row). Independent reference uses the family key, not the
  -- category predicate under test.
  for mask=1,31 do
    local counts=''
    for i=1,5 do if math.floor(mask/2^(i-1))%2==1 then counts=counts..i end end
    local selected,byID,bestH,bestM=expected(counts)
    local frontier,dom=S.Frontier(selected,category)
    local h,m,b=S.Leaders(selected,category)
    ok(h==bestH and m==bestM,'category leaders for '..family..' x'..counts)
    ok((b==nil)==(h==nil),'balanced eligibility')
    if b then ok(byID[b.id]) end
    local n=0
    for id,row in pairs(byID) do
      n=n+1; ok(S.AnalysisMatch(row,category),'mechanism category lost '..id)
      ok(dom[id]~=nil,'missing dominance result '..id)
    end
    for id in pairs(dom) do ok(byID[id],'unrelated row in category frontier') end
    ok((#frontier==0)==(n==0),'empty frontier')
    for _,r in ipairs(frontier) do ok(byID[r.id] and not dom[r.id]) end
  end
  for _,lang in ipairs({'enUS','deDE'}) do
    S.db=S.Copy(S.defaults); S.db.language=lang; S.db.graph='frontier'; S.db.targetCounts='12345'
    S.Context=function() return context end; context.settings=S.db
    S.UI.tab='Analysis'; S.UI.category=nil; S.UI.chartViews={}; S.UI:Render(true)
    local function click(name)
      local button=visibleText(S.UI.pool,'button')[S.L(name)]
      ok(button,'missing category or target button '..name); button.scripts.OnClick()
    end
    local function verify(counts)
      ok(S.UI.category==category,'category retained when targets changed')
      local _,byID,bestH,bestM=expected(counts)
      local byLabel={}
      for _,r in pairs(byID) do byLabel[S.RowName(r)..' R'..r.rank..' ×'..r.targets]=r end
      local clicked
      S.UI.Details=function(_,r) clicked=r end
      local n=0
      for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then
        n=n+1; local row=byLabel[dot.hoverText]
        ok(row,'unexpected chart point '..tostring(dot.hoverText))
        dot.scripts.OnMouseDown(dot,'LeftButton')
        dot.scripts.OnClick(dot,'LeftButton')
        ok(clicked and clicked.id==row.id,'chart point opens matching target details')
        byLabel[dot.hoverText]=nil
      end end
      ok(next(byLabel)==nil,'a selected category point was omitted')
      local texts=visibleText(S.UI.pool,'text')
      if bestH then
        ok(texts[S.RowName(bestH)..' R'..bestH.rank..' ×'..bestH.targets])
        ok(texts[S.RowName(bestM)..' R'..bestM.rank..' ×'..bestM.targets])
      else
        ok(n==0 and texts[S.L('No eligible paid spells in this group for the selected target counts.')])
      end
      S.UI.Details=previousDetails
    end
    click(case[3]); verify('12345')
    -- Shift-click selects a single count. Ordinary clicks can combine counts.
    for i=1,5 do
      IsShiftKeyDown=function() return true end; click(tostring(i)); IsShiftKeyDown=previousShift
      verify(tostring(i))
    end
    IsShiftKeyDown=function() return true end; click('2'); IsShiftKeyDown=previousShift
    click('3'); verify('23')
    click('1'); verify('123')
    click('Select all'); verify('12345')
    click('1'); verify('2345')
  end
end
-- Shared functional grouping: validate independently of the group predicates,
-- including recipient-specific alternatives and cross-spell HPM transitions.
;(function()
  local expected={
    PRIEST={standard={'lesser','heal','greater'},fast={'flash','binding'},
      group={'prayer','nova'},hot={'renew'},channel={'penance'},bounce={'mending'},absorb={'shield'}},
    SHAMAN={standard={'hw'},fast={'lhw'},hot={'riptide'},chain={'chain'},totem={'stream'}},
    DRUID={standard={'ht'},hot={'rejuv','wildgrowth'},hybrid={'regrowth'},channel={'tranq'}},
    PALADIN={standard={'hl'},fast={'fol'},instant={'shock'},triggered={'vigil','judgement'}},
  }
  local labels={standard='Standard heals',fast='Fast heals',instant='Instant heals',
    group='Group heals',hot='HoT',hybrid='Hybrid',channel='Channel',
    bounce='Bounce',chain='Chain',absorb='Absorb',totem='Totems',triggered='Triggered heals'}
  local function rowLabel(r)
    return S.RowName(r)..' R'..r.rank..(S.RowVariant(r) and ' ('..S.RowVariant(r)..')' or '')..
      (r.spell.multi and ' ×'..r.targets or '')
  end
  for _,class in ipairs({'PRIEST','SHAMAN','DRUID','PALADIN'}) do
    local c=setup(class)
    if class=='PRIEST' then c.setEffects.oracleSelf=.02 end
    if class=='PALADIN' then c.health=4200; c.relic={judgementHeal=true} end
    c.settings.conditional=true
    local assigned={}
    for group,families in pairs(expected[class]) do
      for _,family in ipairs(families) do assigned[family]=group end
    end
    local all=S.Rows(c,'combined')
    local byGroup={}
    for _,sp in ipairs(c.classData.spells) do
      ok(S.AnalysisGroup(sp)==assigned[sp.key],class..' grouping '..sp.key)
    end
    for _,r in ipairs(all) do
      local group=assigned[r.spell.key]
      if r.standard then
        ok(group,class..' eligible row has a group: '..r.id)
        byGroup[group]=byGroup[group] or {}
        local key=S.ScenarioKey(r)
        byGroup[group][key]=byGroup[group][key] or {}
        byGroup[group][key][r.id]=r
      end
      for g in pairs(expected[class]) do
        ok(S.AnalysisMatch(r,g)==(r.standard and group==g),class..' group eligibility: '..r.id)
      end
    end
    local definitions=S.AnalysisGroups(all)
    local seen={}
    for _,g in ipairs(definitions) do
      ok(not seen[g.key] and byGroup[g.key] and labels[g.key]==g.label,'shared group definition')
      ok(S.translations.deDE[g.label],'localized grouping label: '..g.label)
      seen[g.key]=true
      local scenarios,lookup=S.BreakpointScenarios(all,g.key)
      local scenarioCount=0
      for key,rows in pairs(byGroup[g.key]) do
        scenarioCount=scenarioCount+1
        ok(lookup[key],'missing breakpoint scenario '..key)
        local curves,points,limit=S.GroupBreakpoints(c,g.key,400,key,all)
        ok(limit==400 and #points>0 and points[1].power==0)
        local found={}
        for _,v in ipairs(curves) do
          local original=rows[v.row.id]
          ok(original and not found[v.row.id],'candidate must preserve exact scenario: '..v.row.id)
          found[v.row.id]=true
          ok(v.targets==original.targets and v.s.key==original.spell.key)
          near(S.RecalculateRow(v.row,c).hpm,original.hpm)
        end
        for id in pairs(rows) do ok(found[id],'group curve omitted '..id) end
        -- At known power values, the most recent transition must identify an
        -- optimal curve, even if several ranks tie exactly.
        local cx=S.Copy(c)
        local j=1
        for power=0,400,100 do
          cx.power=power
          while points[j+1] and points[j+1].power<=power do j=j+1 end
          local best=0
          for _,r in pairs(rows) do best=math.max(best,S.RecalculateRow(r,cx).hpm) end
          ok(rows[points[j].row.id],'transition from a different group or scenario')
          near(S.RecalculateRow(points[j].row,cx).hpm,best,'group envelope '..class..':'..g.key)
        end
      end
      ok(#scenarios==scenarioCount,'exact scenario set')
      local none,transitions=S.GroupBreakpoints(c,g.key,400,'invalid',all)
      ok(#none==0 and #transitions==0,'no fallback to an unrelated scenario')
    end
    for g in pairs(byGroup) do ok(seen[g],'every eligible group advertised') end
    local none=S.GroupBreakpoints(c,nil,400,'1',all)
    ok(#none==0,'no All breakpoint group')
    -- Identical group buttons in both charts (except All), independent of
    -- target count, and translated in both client languages.
    for _,lang in ipairs({'enUS','deDE'}) do
      S.db=S.Copy(S.defaults); S.db.language=lang; S.db.targetCounts='123456'; S.db.spellColors=true
      c.settings=S.db; S.Context=function() return c end
      S.UI.tab='Analysis'; S.UI.category=nil; S.UI.breakGroup='standard'; S.UI.breakScenario={}
      S.UI.chartViews={}; S.db.graph='frontier'; S.UI:Render(true)
      local function click(name)
        local b=visibleText(S.UI.pool,'button')[S.L(name)]
        ok(b,'missing shared group button: '..name); b.scripts.OnClick()
      end
      local function buttonsMatch(allButton)
        local buttons=visibleText(S.UI.pool,'button')
        ok((buttons[S.L('All')]~=nil)==allButton,'All limited to scatter chart')
        ok(not buttons[S.L('Direct')] and not buttons[S.L('Multi')],'old overlapping filters removed')
        for key,name in pairs(labels) do
          ok((buttons[S.L(name)]~=nil)==(seen[key]==true),'group button visibility: '..class..' '..name)
        end
        for _,spell in ipairs(c.classData.spells) do
          ok(not buttons[S.DisplaySpellName(spell.id,spell.name)],'no individual spell selector')
        end
      end
      local function checkCompactLeaders()
        local selected={}
        for _,r in ipairs(S.Rows(c,'combined')) do
          if S.db.targetCounts:find(tostring(r.targets),1,true) then selected[#selected+1]=r end
        end
        local h,m,b=S.Leaders(selected,S.UI.category)
        local textAfterHeader={}
        local header
        for _,widget in ipairs(S.UI.pool.items.text or {}) do
          if widget:IsShown() then
            local value=widget.label:GetText()
            if value==S.L('Performance leaders') then
              header=widget
            elseif header then textAfterHeader[#textAfterHeader+1]=widget end
          end
        end
        if not h then
          ok(not header,'empty chart has no performance leaders')
          return
        end
        ok(header and #textAfterHeader==9,'exactly three leader rows, no group summaries or footer')
        local expected={
          S.L('Highest HPS'),rowLabel(h),S.DisplayFmt(h.hps),
          S.L('Highest HPM'),rowLabel(m),S.DisplayFmt(m.hpm,2),
          S.L('Balanced'),rowLabel(b),S.DisplayFmt(b.hps)..' HPS / '..S.DisplayFmt(b.hpm,2)..' HPM'
        }
        for i,value in ipairs(expected) do
          ok(textAfterHeader[i].label:GetText()==value,'compact leader value '..class..' '..lang..' '..i)
        end
        local lastY=-textAfterHeader[9].point[5]+textAfterHeader[9]:GetHeight()
        near(S.UI.content:GetHeight(),math.max(lastY+14,S.UI.scroll:GetHeight()),'no trailing summary space')
      end
      buttonsMatch(true)
      checkCompactLeaders()
      -- Check scatter group membership for each class, including HoTs,
      -- hybrids, chain spells and normally separate support heals.
      for _,g in ipairs(definitions) do
        click(g.label)
        local byLabel={}
        for _,scenario in pairs(byGroup[g.key]) do for _,r in pairs(scenario) do
          byLabel[rowLabel(r)]=r
        end end
        for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then
          ok(byLabel[dot.hoverText],'wrong spell in shared scatter group: '..tostring(dot.hoverText))
          byLabel[dot.hoverText]=nil
        end end
        ok(next(byLabel)==nil,'scatter group is incomplete: '..g.key)
        checkCompactLeaders()
      end
      -- A target-count change must also update the compact summary.
      click('All')
      S.db.targetCounts='1'; S.UI:Render(true); checkCompactLeaders()
      S.db.targetCounts='2'; S.UI:Render(true); checkCompactLeaders()
      click('Efficiency breakpoints'); buttonsMatch(false)
      S.db.targetCounts='2'
      for _,g in ipairs(definitions) do
        click(g.label)
        local cache=S.UI.breakpointCache
        local family=cache.family
        ok(#family>0 and S.db.targetCounts=='2','breakpoint ignores common target count')
        local reference=byGroup[g.key][S.ScenarioKey(family[1].row)]
        local matched={}
        local different=false
        local byLabel={}
        for _,v in ipairs(family) do
          ok(reference[v.row.id] and not matched[v.row.id],'correct grouped UI candidates')
          matched[v.row.id]=true
          local r=S.RecalculateRow(v.row,c)
          byLabel[rowLabel(r)..' HPM '..S.DisplayFmt(r.hpm,3)]=r
          different=different or v.s.key~=family[1].s.key
        end
        for id in pairs(reference) do ok(matched[id],'UI missing rank in group') end
        local texts=visibleText(S.UI.pool,'text')
        ok(texts[S.L('Highest HPM in this group')] and texts[S.L('Optimal spell and rank transitions')])
        local opened
        S.UI.Details=function(_,r) opened=r end
        for _,dot in ipairs(S.UI.pool.items.dot or {}) do if dot:IsShown() then
          local r=byLabel[dot.hoverText]
          ok(r,'correct breakpoint point label')
          if different then for i=1,4 do near(dot.tex.color[i],S.UI:SpellColor(class,r.spell)[i],'group curve color') end end
          dot.scripts.OnMouseDown(dot,'LeftButton'); dot.scripts.OnClick(dot,'LeftButton')
          ok(opened and opened.id==r.id,'breakpoint point opens exact rank and scenario')
          byLabel[dot.hoverText]=nil
        end end
        ok(next(byLabel)==nil,'all rank curves have clickable points')
        S.UI.Details=previousDetails
      end
    end
  end
  -- A real cross-spell downranking transition, not just ranks of one spell.
  local c=setup('PRIEST')
  c.talents={improved=3,fury=5}; c.manaProc=0
  for id in pairs(c.known) do c.known[id]=id==6064 or id==25314 end
  local all=S.Rows(c,'combined')
  local groups=S.AnalysisGroups(all)
  ok(#groups==1 and groups[1].key=='standard','unlearned groups hidden')
  local f,b=S.GroupBreakpoints(c,'standard',5000,'1:base',all)
  ok(#f==2 and #b==2,'cross-spell HPM transitions')
  ok(b[1].spell.key=='greater' and b[1].spell.rank==5)
  ok(b[2].spell.key=='heal' and b[2].spell.rank==4)
  near(b[2].power,(f[1].a-f[2].a)/(f[2].b-f[1].b),'analytic cross-spell intersection')
  S.db=S.Copy(S.defaults); S.db.graph='breakpoints'; S.db.targetCounts='5'
  S.Context=function() return c end; c.settings=S.db; S.UI.breakGroup='fast'; S.UI.breakScenario={}; S.UI.chartViews={}
  S.UI:Render(true)
  ok(S.UI.breakGroup=='standard','unavailable group selection falls back')
  ok(not visibleText(S.UI.pool,'button')[S.L('Fast heals')])
  ok(#S.UI.breakpointCache.breaks==2,'transition shown in actual chart')
  local text=visibleText(S.UI.pool,'text')
  local crossing=S.UI.breakpointCache.breaks[2]
  ok(text[S.T('%s healing power -> %s rank %d',S.L('At ~')..S.DisplayFmt(crossing.power,1),
    S.RowName(crossing.row),crossing.spell.rank)],'cross-spell transition label')
end)()
S.UI.category,S.UI.chartViews,S.UI.Details=previousCategory,previousViews,previousDetails
IsShiftKeyDown=previousShift
S.UI.frame:Hide(); S.Context=restoreContext; S.db=restoreDB; S.UI.tab=restoreTab; S.UI.breakGroup=restoreFamily; S.UI.search=restoreSearch
end)()
do
  local db,overrides,old= S.db,S.overrides,SaritusHealCraftDB
  for _,case in ipairs({{{},'1'},{{view='multi'},'23456'},{{view='combined'},'123456'},
    {{view='combined',graph='weights',combinedTargets=3},'3'},{{view='multi',graph='weights',weightTargets=2},'2'},
    {{targetCounts='31x1130'},'13'},{{targetCounts=''},'1'}}) do
    SaritusHealCraftDB=case[1]; S.LoadSettings(); S.LoadSettings()
    ok(S.db.targetCounts==case[2] and S.db.view==nil,'target settings migration')
  end
  S.db,S.overrides,SaritusHealCraftDB=db,overrides,old
end
-- Forever Paladin: post-tuning base values, critical recovery, conditional
-- casts, relics, emergency abilities, rank penalties and target scenarios.
;(function()
  local P=S.Paladin
  local function sp(key,rank)
    for _,v in ipairs(P.spells) do if v.key==key and v.rank==rank then return v end end
    error('missing Paladin rank: '..key..rank)
  end
  local c={class='PALADIN',classData=P,level=60,power=500,crit=20,haste=0,
    mana=6000,baseMana=1512,health=4200,spirit=200,intellect=300,regen=200,
    castingRegen=80,talents={},known={},api={},conditions={},settings=S.Copy(S.defaults),
    setEffects={},relic={},itemEffects={},talentOverrides={},warnings={}}
  for _,v in ipairs(P.spells) do c.known[v.id]=true end
  local ids={}
  for _,v in ipairs(P.spells) do
    ok(not ids[v.id] and v.min<=v.max and v.mana>=0 and v.coefficient>=0 and v.level<=60,'Paladin rank data')
    ids[v.id]=true
  end
  local hl,fol,shock,vigil=sp('hl',9),sp('fol',6),sp('shock',4),sp('vigil',3)
  local function calc(v,targets,condition) return S.Calculate(v,c,targets,condition) end
  local h=calc(hl)
  near(h.normal,1580+500*2.5/3.5)
  near(h.amount,h.normal*1.1); near(h.cost,660); near(h.cast,2.5)
  c.talents={healingLight=3,illumination=5,holyPower=5,shock=1,vigil=1}
  h=calc(hl); near(h.normal,(1580+500*2.5/3.5)*1.12)
  near(h.amount,h.normal*1.15); near(h.critMultiplier,1.75)
  near(h.illuminationRefund,660*.7*.2); near(h.hpm,h.amount/(660-660*.7*.2))
  local sh=calc(shock); near(sh.normal,(768+500*1.5/3.5)*1.12); near(sh.cost,325)
  near(sh.cooldown,10)
  c.talents.boundless=2; c.talents.oath=1; c.conditions.oath=true
  sh=calc(shock); near(sh.crit,.5)
  local marked=calc(shock,1,true); near(marked.crit,.2)
  near(marked.normal-sh.normal,600*1.12)
  near(calc(fol,1,true).normal-calc(fol).normal,350*1.12)
  c.conditions={holyInfusion=true}; c.talents.holyInfusion=2
  near(calc(hl,1,true).cast,1.5); near(calc(hl).cast,2.5)
  c.conditions={favor=true}; c.talents.favor=1
  local fav=calc(hl,1,true); near(fav.crit,1); near(fav.illuminationRefund,462)
  ok(fav.cost>660 and not fav.standard and fav.noTime)
  c.conditions={}; c.relic={folHeal=83,hlCost=.05,shockCrit=6,hlAfterShock=.2}
  c.itemEffects={folCrit=2}; c.setEffects={hlCast=.1,shockCD=1,healProc=10}
  local light=calc(fol); near(light.crit,.22); near(light.itemBonus,83); near(light.proc,10)
  h=calc(hl); near(h.cost,627); near(h.cast,2.4); near(h.illuminationRefund,92.4)
  near(calc(shock).cooldown,9)
  c.conditions={libramShock=true}; near(calc(hl,1,true).cast,2.2)
  c.useAPICost=true; c.useAPITiming=true; c.api[hl.id]={cost=627,cast=2.4}
  ok(S.ModelMismatch(calc(hl),c)==nil)
  c.api[hl.id]={cost=620,cast=2.2}
  local diff=S.ModelMismatch(calc(hl),c); near(diff.cost.model,627); near(diff.cast.model,2.4)
  c.api[vigil.id]={cost=1070,cast=1.5}
  local v1,v5=calc(vigil,1),calc(vigil,5)
  near(v1.cost,1070+160); near(v1.occupied,3); near(v5.amount,v1.amount*5)
  near(v5.cost,v1.cost); near(v5.illuminationRefund,1070*.7*(1-.8^5))
  ok(v5.triggerSpell.rank==1 and v5.eligible and v5.noTime)
  ok(S.ModelMismatch(v5,c)==nil,'Vigil cost compared without trigger')
  ok(S.WeightPerformance(v5,c,'total',300)==nil)
  c.known[sp('shock',1).id]=false
  near(calc(vigil,2).activationCost,225)
  c.talents.shock=0; ok(not calc(vigil,2).eligible)
  c.talents.shock=1; c.known[sp('shock',1).id]=true
  for _,view in ipairs({'single','multi','combined'}) do
    local count=0
    for _,v in ipairs(S.Rows(c,view)) do if v.spell.key=='vigil' and v.rank==3 then
      count=count+1
      ok(view=='combined' or (v.targets==1)==(view=='single'))
      near(S.RecalculateRow(v,c).amount,v.amount)
    end end
    ok(count==({single=1,multi=4,combined=5})[view])
  end
  local weights=S.StatWeights(c,'hps',300,'combined'); ok(#weights>0)
  c.setEffects={lohCD=720}; c.talents.bulwark=1
  local loh=calc(sp('loh',3)); near(loh.amount,4200); near(loh.cost,6000); near(loh.recipientMana,550)
  near(loh.cooldown,480); ok(loh.hpm==nil and not loh.standard)
  local bulwark=calc(sp('bulwark',1)); near(bulwark.absorption,4200); ok(bulwark.hps==nil)
  local wisdom=calc(sp('wisdom',6)); near(wisdom.manaGain,40*720); ok(wisdom.hpm==nil)
  c.setEffects={cleanseHeal=200}; near(calc(sp('cleanse',1)).amount,200)
  c.relic={judgementHeal=true}; c.talents.sanctified=3; c.activeSealID=20349
  local j=calc(sp('judgement',1),5); near(j.amount,5*25); near(j.sanctifiedRefund,126)
  c.activeSealID=nil; ok(calc(sp('judgement',1),5).sanctifiedRefund==nil)
  c.useAPICost=false; c.useAPITiming=false; c.api={}; c.relic={}; c.setEffects={}
  c.talents={shock=1,vigil=1,illumination=5}; c.conditions={}
  for lv=1,60 do
    c.level=lv; c.baseMana=P.baseMana[lv]
    for _,v in ipairs(S.Rows(c,'combined')) do
      ok(v.amount==v.amount and v.amount>=0 and v.amount<math.huge and v.net>=0 and v.occupied>=0,'finite Paladin model')
      ok(not (v.eligible and v.spell.level>lv),'level availability')
      if v.hpm then ok(v.hpm>=0 and v.hpm<math.huge) end
    end
  end
end)()
-- Character scan of a German Holy Paladin with recognized item/set IDs.
;(function()
  local data=S.Paladin
  local original={UnitClass=UnitClass,UnitHealthMax=UnitHealthMax,UnitBaseMana=UnitBaseMana,
    GetInventoryItemID=GetInventoryItemID,GetInventoryItemLink=GetInventoryItemLink,
    C_Item=C_Item,C_Spell=C_Spell,C_SpellBook=C_SpellBook,C_Traits=C_Traits,C_UnitAuras=C_UnitAuras}
  local prev={live=S.live,baseline=S.baseline,overrides=S.overrides,db=S.db}
  S.db=S.Copy(S.defaults); S.db.includeBuffs=true; S.db.language='deDE'
  UnitClass=function() return 'Paladin','PALADIN' end
  UnitHealthMax=function() return 4200 end
  UnitBaseMana=function() return 1512 end
  local items={[1]=280936,[3]=280935,[5]=273914,[6]=280934,[7]=280931,[18]=23006}
  GetInventoryItemID=function(_,slot) return items[slot] end
  GetInventoryItemLink=function(_,slot) return items[slot] and ('item:'..items[slot]) end
  C_Item={GetItemInfo=function() return 'Item' end}
  C_SpellBook={IsSpellKnown=function(id) return id==635 or id==20930 end}
  C_Spell={
    GetSpellName=function(id) if id==20210 then return 'Illumination' end end,
    GetSpellInfo=function(id) return {castTime=id==635 and 2500 or 0} end,
    GetSpellPowerCost=function(id) return {{type=0,cost=id==635 and 35 or 325}} end
  }
  C_Traits={GetConfigInfo=function() return {treeIDs={12}} end,GetTreeNodes=function() return {13} end,
    GetNodeInfo=function() return {activeRank=5,activeEntry={entryID=14}} end,
    GetEntryInfo=function() return {definitionID=15} end,GetDefinitionInfo=function() return {spellID=20210} end}
  C_UnitAuras={GetAuraDataByIndex=function() end}
  local live=S.Scan()
  ok(live and live.classData==data and live.talents.illumination==5 and live.talents.shock==1)
  near(live.sets.justice,5); near(live.setEffects.shockCD,1)
  near(live.relic.folHeal,83); near(live.health,4200); near(live.baseMana,1512)
  local context=S.Context()
  near(context.power,live.power); near(context.crit,live.crit)
  ok(context.useAPICost and context.useAPITiming)
  local sh
  for _,row in ipairs(S.Rows(context,'single')) do if row.spell.id==20930 then sh=row end end
  ok(sh and sh.eligible); near(sh.cost,325); near(sh.cooldown,9)
  ok(S.DiagnosticText(context):find('23006',1,true))
  ok(S.ExportSpells(context,S.Rows(context,'combined')):find('20930',1,true))
  for k,v in pairs(original) do _G[k]=v end
  UnitHealthMax=original.UnitHealthMax; UnitBaseMana=original.UnitBaseMana
  S.live=prev.live; S.baseline=prev.baseline; S.overrides=prev.overrides; S.db=prev.db
end)()
-- Level-11 live export, build 71619: test observed inputs and costs/timings
-- separately from the calculated (not combat-log-measured) heal amounts.
;(function()
  local data=S.Paladin
  local original={UnitClass=UnitClass,UnitRace=UnitRace,UnitLevel=UnitLevel,GetBuildInfo=GetBuildInfo,
    GetSpellBonusHealing=GetSpellBonusHealing,GetSpellCritChance=GetSpellCritChance,UnitSpellHaste=UnitSpellHaste,
    UnitStat=UnitStat,UnitPowerMax=UnitPowerMax,UnitHealthMax=UnitHealthMax,UnitBaseMana=UnitBaseMana,GetManaRegen=GetManaRegen,
    GetInventoryItemID=GetInventoryItemID,GetInventoryItemLink=GetInventoryItemLink,
    C_Item=C_Item,C_Spell=C_Spell,C_SpellBook=C_SpellBook,C_Traits=C_Traits,C_UnitAuras=C_UnitAuras}
  local prev={live=S.live,baseline=S.baseline,overrides=S.overrides,db=S.db}
  S.live=nil; S.baseline=nil; S.overrides={stats={},talents={},sets={}}
  S.db=S.Copy(S.defaults); S.db.includeBuffs=true; S.db.language='enUS'
  UnitClass=function() return 'Paladin','PALADIN' end
  UnitRace=function() return 'Untoter','Scourge' end
  UnitLevel=function() return 11 end
  GetBuildInfo=function() return '1.60.1','71619','',16001 end
  GetSpellBonusHealing=function() return 80 end
  GetSpellCritChance=function() return 14.942500114441 end
  UnitSpellHaste=function() return 14.999992370605 end
  UnitStat=function(_,i) local v=i==4 and 25 or 39; return v,v end
  UnitPowerMax=function() return 300 end
  UnitHealthMax=function() return 833 end
  UnitBaseMana=function() return 205 end
  GetManaRegen=function() return 58.75500202179/5,10.004999637604/5 end
  local items={[1]=4368,[4]=6125,[5]=3283,[6]=2851,[7]=3473,[8]=250620,[9]=2853,[10]=3472,[15]=2310,[16]=6214}
  GetInventoryItemID=function(_,slot) return items[slot] end
  GetInventoryItemLink=function(_,slot) return items[slot] and ('item:'..items[slot]) end
  C_Item={GetItemInfo=function() return 'Item' end}
  local learned={[635]=true,[639]=true,[633]=true,[20271]=true}
  local costs={[635]=35,[639]=60,[20271]=12}
  C_SpellBook={IsSpellKnown=function(id) return learned[id]==true end}
  local talents={{25956,'Verbessertes Richturteil',1},{20060,'Abwehr',5},
    {20257,'Göttliche Weisheit',0},{1311074,'Gesegnetes Richturteil',0},{429144,'Reinigende Macht',0},
    {20205,'Göttliche Stärke',0}}
  C_Spell={
    GetSpellName=function(id) for _,v in ipairs(talents) do if v[1]==id then return v[2] end end end,
    GetSpellInfo=function(id) return {castTime=(id==635 or id==639) and 2174 or 0} end,
    GetSpellPowerCost=function(id) if costs[id] then return {{type=0,cost=costs[id]}} end end}
  C_Traits={GetConfigInfo=function() return {treeIDs={12}} end,GetTreeNodes=function() return {1,2,3,4,5,6} end,
    GetNodeInfo=function(_,id) return {activeRank=talents[id][3],activeEntry={entryID=id}} end,
    GetEntryInfo=function(_,id) return {definitionID=id} end,
    GetDefinitionInfo=function(id) return {spellID=talents[id][1]} end}
  local auras={{spellId=1229741,name='Lagervorteile'},{spellId=22888,name='Schlachtruf der Drachentöter'},{spellId=16609,name='Segen des Kriegshäuptlings'}}
  C_UnitAuras={GetAuraDataByIndex=function(_,i) return auras[i] end}
  local live=S.Scan()
  ok(live and live.classData==data and live.race=='Scourge' and live.level==11)
  for _,key in ipairs({'intellect','sanctified','purifying'}) do
    ok(live.talentSeen[key] and live.talents[key]==0,'recognized unlearned Forever talent '..key)
  end
  near(live.talents.improvedJudgement,1)
  near(data.baseMana[11],205)
  local c=S.Context(); near(c.power,80); near(c.crit,14.942500114441); near(c.haste,14.999992370605)
  near(c.mana,300); near(c.health,833); near(c.baseMana,205); near(c.regen,58.75500202179)
  near(c.castingRegen,10.004999637604)
  ok(c.useAPICost and c.useAPITiming and not c.baselineValid)
  local rows={}
  for _,r in ipairs(S.Rows(c,'single')) do rows[r.spell.id]=r end
  for _,id in ipairs({635,639}) do
    local r=rows[id]; ok(r.eligible and r.costSource=='client' and r.castSource=='client')
    near(r.cost,costs[id]); near(r.cast,2.174)
    ok(S.ModelMismatch(r,c)==nil,'observed low-level Holy Light timing and cost')
    near(r.amount,(r.min+r.max)/2*(1+c.crit/200)); near(r.hpm,r.amount/r.cost)
  end
  local loh=rows[633]; ok(loh.eligible); near(loh.amount,833); near(loh.cost,300)
  ok(loh.hpm==nil and not loh.standard)
  ok(not rows[647].eligible and not rows[19750].eligible and not rows[1311606].eligible)
  ok(rows[20271]==nil,'ordinary non-healing Judgement is not listed')
  -- Test the same localized nodes once trained; Divine Strength must not
  -- accidentally be identified as Divine Intellect, even with no spell names.
  talents[3][3]=3; talents[4][3]=2; talents[5][3]=1; talents[6][3]=5
  C_Spell.GetSpellName=function() end
  live=S.Scan()
  near(live.talents.intellect,3); near(live.talents.sanctified,2); near(live.talents.purifying,1)
  C_Traits.GetDefinitionInfo=function(id) return {spellID=0,overrideName=talents[id][2]} end
  -- Name-only fallback should match the official German names.
  live=S.Scan()
  near(live.talents.intellect,3); near(live.talents.sanctified,2); near(live.talents.purifying,1)
  for k,v in pairs(original) do _G[k]=v end
  UnitHealthMax=original.UnitHealthMax; UnitBaseMana=original.UnitBaseMana
  S.live=prev.live; S.baseline=prev.baseline; S.overrides=prev.overrides; S.db=prev.db
end)()
print('PASS: '..n..' assertions (engine, character scanner, mocked UI, combat guard)')

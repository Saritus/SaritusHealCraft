-- Characterization tests: frozen outputs from the last pre-refactor source.
-- Run from addon root. Regeneration is a deliberate, reviewable operation.
unpack=unpack or table.unpack
local record=arg and arg[1]=='--record-contract'
assert(not record or not os.getenv('CI'),'Never regenerate the contract in CI')
assert(not arg or not arg[1] or record,'Unknown argument')
local S={}
local mock=dofile('Tests/mock_client.lua')
local combat=false
local client={}
function InCombatLockdown() return combat end
function GetLocale() return client.locale or 'enUS' end
function UnitClass() return client.class,client.class end
function UnitRace() return client.race,client.race end
function UnitLevel() return client.level end
function GetBuildInfo() return '1.60.1','71619','',16001 end
function GetSpellBonusHealing() return client.power end
function GetSpellCritChance(school) return client.crit end
function UnitSpellHaste() return client.haste end
function UnitStat(_,i) local v=i==4 and client.intellect or client.spirit; return v,v end
function UnitPowerMax() return client.mana end
function UnitHealthMax() return client.health end
function UnitBaseMana() return client.baseMana end
function GetManaRegen() return client.regen/5,client.castingRegen/5 end
function GetInventoryItemID(_,slot) return client.items[slot] end
function GetInventoryItemLink(_,slot) local id=client.items[slot]; return id and 'item:'..id end
C_Item={GetItemInfo=function(link)
 local id=tonumber(tostring(link):match('%d+$'))
 return 'Fixture '..tostring(link),nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,(client.setIDs or {})[id]
end}
C_SpellBook={IsSpellKnown=function(id) return client.known[id]==true end}
C_Spell={GetSpellName=function() end,GetSpellTexture=function(id) return id end,
 GetSpellInfo=function(id) local a=client.api[id]; return a and {castTime=a.cast*1000} end,
 GetSpellPowerCost=function(id) local a=client.api[id]; return a and {{type=0,cost=a.cost}} end}
C_SpecializationInfo={GetActiveSpecGroup=function() return 1 end,GetCombatConfigIDForSpecGroup=function() return 42 end}
C_Traits={GetConfigInfo=function() return {treeIDs={12}} end,GetTreeNodes=function() return client.nodes end,
 GetNodeInfo=function(_,id) return {activeRank=client.ranks[id],activeEntry={entryID=id}} end,
 GetEntryInfo=function(_,id) return {definitionID=id} end,
 GetDefinitionInfo=function(id) return {spellID=client.talentIDs[id],overrideName=client.talentNames[id]} end}
C_UnitAuras={GetAuraDataByIndex=function(_,i) return client.auras[i] end}
Enum={SpellBookSpellBank={Player=0}}
for line in io.lines('SaritusHealCraft.toc') do
 local path=line:gsub('^\239\187\191',''):match('^%s*(.-)%s*$'):gsub('\\','/')
 if path~='' and path:sub(1,1)~='#' then assert(loadfile(path))('SaritusHealCraft',S) end
end
local event
for _,f in ipairs(mock.frames) do if f.events and f.events.ADDON_LOADED then event=f end end
assert(event,'Addon did not register load event')
local function dispatch(e,a) event.scripts.OnEvent(event,e,a) end

-- TSV fields are typed, escaped, and checked individually. Numeric tolerance covers
-- interpreter rounding only. User-visible strings must match exactly.
-- Split by class so changes can be reviewed and regenerated as plain text.
local files={}
local function fixturePath(name) return 'Tests/Fixtures/'..name..'.tsv' end
for _,name in ipairs({'PRIEST','SHAMAN','DRUID','PALADIN','common'}) do
 files[name]=assert(io.open(fixturePath(name)..(record and '.tmp' or ''),record and 'wb' or 'rb'))
end
local checks,records=0,0
local function token(v)
 if v==nil then return '-' end
 local t=type(v)
 if t=='number' then assert(v==v and math.abs(v)<math.huge,'Nonfinite number'); return 'n'..string.format('%.15g',v==0 and 0 or v) end
 if t=='boolean' then return v and 'b1' or 'b0' end
 assert(t=='string','Unsupported contract type '..t)
 return 's'..v:gsub('\\','\\\\'):gsub('\t','\\t'):gsub('\r','\\r'):gsub('\n','\\n')
end
local scenario=''
local currentFields
local function check(key,...)
 local file=files[scenario:match('^[^/]+')] or files.common
 local vals={token(scenario..'/'..key)}
 for i=1,select('#',...) do vals[i+1]=token(select(i,...)) end
 records=records+1
 if record then file:write(table.concat(vals,'\t'),'\n') else
  local line=file:read('*l')
  assert(line,'Missing snapshot record '..records..' '..vals[1])
  local i=0
  for expected in line:gmatch('[^\t]+') do
   i=i+1; local actual=vals[i]
   if not actual then error('Missing field '..i..' '..vals[1]) end
   local same=actual==expected
   if not same and expected:sub(1,1)=='n' and actual:sub(1,1)=='n' then
    local a,b=tonumber(actual:sub(2)),tonumber(expected:sub(2))
    same=math.abs(a-b)<=1e-8+math.abs(b)*1e-11
   end
   if not same then error(('Contract mismatch at record %d, %s field %d%s: expected %s, got %s'):format(records,vals[1],i,currentFields and i>1 and (' ('..(currentFields[i-1] or '?')..')') or '',expected,actual)) end
  end
  assert(i==#vals,'Extra fields or changed schema at '..vals[1])
 end
 checks=checks+#vals
end
local function keys(t) local a={}; for k in pairs(t or {}) do a[#a+1]=k end; table.sort(a); return a end
local function rowKey(r)
 if not r then return '-' end
 return table.concat({r.spell.id,r.targets,S.ScenarioKey(r),r.sourceSpell and r.sourceSpell.id or '-',r.triggerSpell and r.triggerSpell.id or '-',tostring(r.condition)},':')
end
local full={'eligible','standard','separate','amount','heal','absorption','cost','net','refund','proc','cast','gcd','occupied','cooldown','hps','hpm','delivery','cooldownHPS','mps','casts','poolHealing','base','min','max','normal','crit','coefficient','penalty','effectiveCoefficient','bonus','modifier','growth','costSource','castSource','duration','ticks','tick','perTarget','binding','holyBinding','aegis','oracleHealing','primaryHealing','manaGain','healthCost','resourceTick','partyMana','directHeal','periodicHeal','bloomHeal','firstTick','lastTick','oathBonus','critMultiplier','illuminationRefund','vigilCost','activationCost','recipientMana','judgementHeal','judgementMana','sanctifiedRefund','itemBonus','cooldown2HoTs','cooldown3HoTs'}
local compact={'eligible','standard','amount','heal','absorption','cost','net','cast','gcd','occupied','cooldown','hps','hpm','delivery','crit','effectiveCoefficient','tick','duration','manaGain','proc','refund','binding','oracleHealing','directHeal','periodicHeal','bloomHeal'}
local function values(row,fields)
 local a={}; for i,k in ipairs(fields) do a[i]=row[k] end; return a
end
local function snapshotRows(c,fields)
 local rows=S.Rows(c,'combined')
 check('count',#rows)
 for i,r in ipairs(rows) do
  local a=values(r,fields)
  currentFields=fields
  check('row/'..i..'/'..rowKey(r),unpack(a,1,#fields))
  currentFields=nil
  if fields==full then
   check('extra/'..i,S.RowName(r),S.RowVariant(r),r.spell.level,r.spell.name,S.AnalysisGroup(r.spell),r.effectNote,table.concat(r.effectNotes or {},'\n'),unpack(r.jumpHeals or {}))
   local m=S.ModelMismatch(r,c)
   check('mismatch/'..i,m and m.cost and m.cost.model,m and m.cost and m.cost.client,m and m.cast and m.cast.model,m and m.cast and m.cast.client)
  end
 end
 return rows
end
local function contextSnapshot(c)
 check('context',c.class,c.race,c.level,c.power,c.crit,c.haste,c.spirit,c.intellect,c.mana,c.health,c.baseMana,c.regen,c.castingRegen,c.rawCrit,c.holyCritDelta,c.holyCritResolved,c.baselineValid,c.snapshotSource,c.useAPICost,c.useAPITiming,c.shamanTuning,c.disciplineTuning,c.liveFreeCast,c.liveInstantCast,c.liveHolyInfusion,c.liveDivineFavor,c.relicID,#c.warnings)
 for _,k in ipairs(keys(c.talents)) do check('talent/'..k,c.talents[k],c.talentSeen[k]) end
 for _,k in ipairs(keys(c.sets)) do check('pieces/'..k,c.sets[k]) end
 for _,k in ipairs(keys(c.setEffects)) do check('effect/'..k,c.setEffects[k]) end
end
local classes={'PRIEST','SHAMAN','DRUID','PALADIN'}
local function profile(class,level,build,stats)
 local data=S.classes[class]
 client={class=class,level=level,race=class=='PRIEST' and 'Dwarf' or 'Skyborne',locale='enUS',
  power=451,crit=17.92,haste=15,spirit=274,intellect=281,mana=5671,health=4400,regen=221.505,castingRegen=120.255,
  baseMana=data.baseMana and data.baseMana[level],items={},known={},api={},nodes={},ranks={},talentIDs={},talentNames={},auras={}}
 for k,v in pairs(stats or {}) do client[k]=v end
 local ranks={}
 for i,t in ipairs(data.talents) do
  local n=build=='max' and t[3] or build=='partial' and math.floor(t[3]/2) or 0
  ranks[t[1]]=n; client.nodes[i]=i; client.ranks[i]=n; client.talentIDs[i]=t[4][1]; client.talentNames[i]=t[2]
 end
 for _,s in ipairs(data.spells) do
  local known=s.level<=level and (not s.talent or ranks[s.talent]>0) and (not s.race or s.race==client.race)
  if build=='partial' and s.rank>1 and s.rank%2==0 then known=false end
  client.known[s.id]=known
  if known then client.api[s.id]={cost=s.mana,cast=math.floor(s.cast/(1+client.haste/100)*1000+.5)/1000} end
 end
 client.known[16864]=class=='DRUID' and level>=20
 S.live=nil; S.baseline=nil
 SaritusHealCraftDB={language='enUS',targetCounts='123456'}
 S.LoadSettings()
 S.conditions={litany=true,hope=true,infusion=true,inner=true,nova=true,redemption=true,riptide=true,swiftness=true,clearcast=true,naturegrace=true,druidRejuv=true,regrowthDirect=true,dreamstate=true,oath=true,favor=true,holyInfusion=true,libramShock=true}
 assert(S.Scan(),'Scan failed for '..class)
 return S.Context()
end
local function freshOverrides()
 S.overrides={stats={},sets={},talents={}}
end
local function model(c) c.useAPI=false; c.useAPICost=false; c.useAPITiming=false; return c end
local function rowIDs(rows) local a={}; for _,r in ipairs(rows) do a[#a+1]=rowKey(r) end; return a end

-- All character levels, every rank and target count, real class dispatch.
for _,class in ipairs(classes) do
 for lv=1,60 do
  scenario=class..'/level/'..lv
  local c=profile(class,lv,'none',{power=lv*8,crit=4+lv/5,haste=lv%4*10,spirit=20+lv*4,intellect=20+lv*4,mana=70+lv*90,health=100+lv*70})
  snapshotRows(model(c),full)
 end
 -- Legal isolated talent changes with all other talents left at zero; all
 -- modeled bonus thresholds and all known relics/item effects individually.
 scenario=class..'/max-api'
 local c=profile(class,60,'max')
 contextSnapshot(c); local rows=snapshotRows(c,full)
 for _,case in ipairs({{'zero',0,0,0,0},{'high',5000,100,200,20000},{'partial',600,33,25,4000},{'floor',451,0,49.99,1}}) do
  scenario=class..'/stats/'..case[1]
  c=profile(class,60,case[1]=='partial' and 'partial' or 'max',{power=case[2],crit=case[3],haste=case[4],mana=case[5]})
  S.db.conditional=true; c=S.Context()
  if case[1]~='partial' then model(c) end
  if case[1]=='high' then c.shamanTuning=true; c.disciplineTuning=true end
  contextSnapshot(c); snapshotRows(c,full)
 end
 c=profile(class,60,'none'); S.db.conditional=true
 for _,t in ipairs(c.classData.talents) do
  for rank=1,t[3] do
   scenario=class..'/talent/'..t[1]..'/'..rank
   freshOverrides(); S.overrides.talents[t[1]]=rank
   local x=S.Context(); contextSnapshot(x); snapshotRows(x,compact)
  end
 end
 c=profile(class,60,'max'); S.db.conditional=true
 for _,set in ipairs(c.classData.sets) do
  for _,bonus in ipairs(set.bonuses) do
   scenario=class..'/set/'..set.key..'/'..bonus[1]
   freshOverrides(); S.overrides.sets[set.key..':'..bonus[1]]=true
   local x=S.Context(); contextSnapshot(x); snapshotRows(x,compact)
  end
 end
 freshOverrides()
 for _,id in ipairs(keys(c.classData.relics)) do
  scenario=class..'/relic/'..id
  client.items[18]=id; S.Scan(); local x=S.Context(); contextSnapshot(x); snapshotRows(x,compact)
 end
 client.items[18]=nil
 for _,id in ipairs(keys(c.classData.itemEffects)) do
  scenario=class..'/item/'..id
  client.items[1]=id; S.Scan(); local x=S.Context(); contextSnapshot(x); snapshotRows(x,compact)
 end
 -- Exercise actual scanned set IDs, not just the temporary overrides.
 -- Scan every bonus immediately below and at its threshold. Also check
 -- item-ID identification for sets whose data has known gear IDs.
 c=profile(class,60,'max')
 for _,set in ipairs(c.classData.sets) do
  for _,bonus in ipairs(set.bonuses) do
   for _,count in ipairs({bonus[1]-1,bonus[1]}) do
    if set.ids[1] then
     scenario=class..'/gear/'..set.key..'/'..bonus[1]..'/'..count
     client.items={}; client.setIDs={}
     for slot=1,count do local id=900000+slot; client.items[slot]=id; client.setIDs[id]=set.ids[1] end
     S.Scan(); contextSnapshot(S.Context())
    end
   end
  end
  if set.items[1] then
   scenario=class..'/gear-item/'..set.key
   client.items={[1]=set.items[1]}; client.setIDs={}
   S.Scan(); contextSnapshot(S.Context())
  end
 end
 -- Baseline/live fallback and overrides are part of the public calculation contract.
 scenario=class..'/snapshot'
 c=profile(class,60,'max')
 local aura=({PRIEST=14751,SHAMAN=16188,DRUID=16870,PALADIN=20216})[class]
 client.auras={{spellId=aura,name='Fixture buff'}}; client.power=777; client.haste=30; S.Scan()
 for _,buffs in ipairs({true,false}) do
  S.db.includeBuffs=buffs
  scenario=class..'/auras/'..tostring(buffs); c=S.Context(); contextSnapshot(c); snapshotRows(c,full)
 end
 client.items[1]=999999; S.Scan()
 scenario=class..'/baseline-invalid'; c=S.Context(); contextSnapshot(c); snapshotRows(c,compact)
 scenario=class..'/manual-stats'; S.overrides.stats={power=900,crit=42,haste=23,intellect=333,spirit=350,mana=9000,level=50}
 c=S.Context(); contextSnapshot(c); snapshotRows(c,full)
end

-- Analysis, filter order and weights: exact winners, transitions and per-stat gains.
for _,class in ipairs(classes) do
 local c=profile(class,60,'max'); c=model(c)
 local rows=S.Rows(c,'combined')
 for _,locale in ipairs({'enUS','deDE'}) do
  S.db.language=locale
  scenario=class..'/filter/'..locale
  for m=0,7 do
   local q={highest=m%2==1,hideUnlearned=math.floor(m/2)%2==1,hideDominated=math.floor(m/4)%2==1}
   for _,sort in ipairs({'name','rank','amount','net','cast','hps','hpm'}) do
    for _,desc in ipairs({false,true}) do
     q.sort=sort; q.descending=desc
     check(m..'/'..sort..'/'..tostring(desc),unpack(rowIDs(S.Sort(S.Filter(rows,q),q))))
    end
   end
  end
  for _,q in ipairs({'R1','heal','Heil','R3','no results xyz'}) do check('search/'..q,unpack(rowIDs(S.Filter(rows,{search=q})))) end
 end
 S.db.language='enUS'
 local groups=S.AnalysisGroups(rows); local defs={{key=false}}
 for _,g in ipairs(groups) do defs[#defs+1]=g end
 for _,g in ipairs(defs) do
  scenario=class..'/analysis/'..tostring(g.key)
  for _,counts in ipairs({'1','2','3','4','5','6','12','35','23456','123456'}) do
   local selected={}; for _,r in ipairs(rows) do if counts:find(tostring(r.targets),1,true) then selected[#selected+1]=r end end
   local frontier,dom=S.Frontier(selected,g.key); local h,m,b=S.Leaders(selected,g.key)
   check(counts..'/leaders',rowKey(h),rowKey(m),rowKey(b))
   check(counts..'/frontier',unpack(rowIDs(frontier)))
   for _,r in ipairs(selected) do if dom[r.id]~=nil then check(counts..'/dom/'..rowKey(r),dom[r.id]) end end
  end
  if g.key then
   for _,sc in ipairs(S.BreakpointScenarios(rows,g.key)) do
    local family,breaks,limit=S.GroupBreakpoints(c,g.key,2000,sc.key,rows)
    check('break/'..sc.key,#family,#breaks,limit)
    for i,v in ipairs(family) do check('curve/'..sc.key..'/'..i,rowKey(v.row),v.a,v.b) end
    for i,v in ipairs(breaks) do check('transition/'..sc.key..'/'..i,rowKey(v.row),v.power) end
   end
  end
 end
 for _,def in ipairs(S.weightMetrics) do
  local durations=def[1]=='total' and {30,60,300,1200} or {300}
  for _,duration in ipairs(durations) do
   scenario=class..'/weights/'..def[1]..'/'..duration
   local w,ref,maxAbs=S.StatWeights(c,def[1],duration,'combined')
   check('reference',#w,ref,maxAbs)
   for i,r in ipairs(w) do
    check('baseline/'..i..'/'..rowKey(r),r.weightBaseline)
    for _,stat in ipairs(S.weightStats) do local a=r.weights[stat[1]]; check('gain/'..i..'/'..stat[1],a.before,a.after,a.gain,a.relative,a.score) end
   end
   for _,stat in ipairs(S.weightStats) do
    for _,desc in ipairs({false,true}) do check('sort/'..stat[1]..'/'..tostring(desc),unpack(rowIDs(S.SortWeights(S.Copy(w),stat[1],desc)))) end
   end
  end
 end
 for _,locale in ipairs({'enUS','deDE'}) do
  scenario=class..'/export/'..locale; S.db.language=locale
  for line in S.ExportSpells(c,rows):gmatch('[^\n]+') do check('tsv',line) end
  for line in S.DiagnosticText(c):gmatch('[^\n]+') do
   -- Keep all labels, order and values; Lua 5.1 and 5.3 differ in
   -- tostring(whole-valued floats) and the last few fractional digits.
   line=line:gsub('%-?%d+%.%d+',function(v) return string.format('%.10g',tonumber(v)) end)
   check('diagnostic',line)
  end
 end
end

-- Saved-variable migration, clamps and defaults.
for i,db in ipairs({{}, {language='invalid',width=10000,height=0,scale=2,weightDuration=1,weightMetric='bad',weightSort='bad',targetCounts='996331'},
 {view='multi',graph='weights',weightTargets=3,rankGrace=99,grouped=true}, {view='combined',graph='weights',combinedTargets=2,weightIncrement=10},
 {view='multi'}, {view='combined'}, {targetCounts='x'}, {language='deDE',width=1000,height=800,scale=.8,spellColors=true,conditional=true,weightDuration=1199.6}}) do
 scenario='settings/migrate/'..i
 SaritusHealCraftDB=db; S.LoadSettings()
 for _,k in ipairs(keys(S.defaults)) do check(k,S.db[k]) end
 for _,k in ipairs({'view','weightTargets','combinedTargets','rankGrace','grouped','weightIncrement'}) do check('removed/'..k,S.db[k]) end
end

-- UI snapshots: visible semantic elements, their bounds, active state, fonts,
-- colors, texts, icons and chart coordinates. No internal frame identities.
local function color(t)
 if not t then return nil end
 local a={}; for i,v in ipairs(t) do a[i]=string.format('%.10g',v) end
 return table.concat(a,',')
end
local function font(key,f)
 check(key,f.text,f.fontSize,f.justifyH,f.justifyV,f.wordWrap,color(f.textColor))
end
local function geometry(key,f)
 local p=f.point or {}
 check(key,p[1],p[3] and type(p[3])=='string' and p[3] or nil,p[4],p[5],f.width,f.height,color(f.background),color(f.border),f.scripts.OnClick~=nil)
end
local function poolSnapshot(pool)
 for _,kind in ipairs(keys(pool.items)) do
  local n=0
  for _,f in ipairs(pool.items[kind]) do if f:IsShown() then
   n=n+1; local k=kind..'/'..n
   geometry(k,f)
   if f.label then font(k..'/label',f.label) end
   if kind=='edit' then check(k..'/value',f:GetText()) end
   if f.cells then for i,cell in ipairs(f.cells) do font(k..'/cell/'..i,cell); geometry(k..'/cellPos/'..i,cell) end end
   if f.icon then check(k..'/icon',f.icon.texture,f.icon.desaturated) end
   if kind=='dot' then check(k..'/marker',f.hoverText,f.tex:IsShown(),f.tex.width,f.tex.height,color(f.tex.color),f.mouseEnabled) end
   if kind=='line' then
    if f.line and f.line:IsShown() then local l=f.line; check(k..'/segment',l.startX,l.startY,l.endX,l.endY,l.thickness,color(l.color))
    else check(k..'/rect',color(f.tex.color)) end
   end
   if f.sortBars then for i,bar in ipairs(f.sortBars) do if bar:IsShown() then check(k..'/sort/'..i,bar.width,bar.height,color(bar.color)) end end end
  end end
  check(kind..'/count',n)
 end
end
local function screen()
 local U=S.UI
 assert(not U.rendering,'Render did not finish')
 check('header',U.tab,U.versionLabel:GetText(),U.mode:GetText(),U.footer:GetText(),U.content:GetWidth(),U.content:GetHeight())
 for _,name in ipairs({'Spells','Analysis','Character','Settings'}) do font('tab/'..name,U.tabs[name].label); geometry('tab/'..name..'/pos',U.tabs[name]) end
 poolSnapshot(U.pool)
end
local function detail(row,c)
 S.UI:Details(row,c)
 local f=S.UI.details
 check('title',f.title:GetText(),f.width,f.height,f.content:GetHeight())
 poolSnapshot(f.pool); f:Hide()
end
profile('PRIEST',60,'max')
dispatch('ADDON_LOADED','SaritusHealCraft')
S.UI:Toggle()
for _,class in ipairs(classes) do
 local c=profile(class,60,'max'); local U=S.UI
 U.search=''; U.category=nil; U.breakGroup='standard'; U.breakScenario={}; U.chartViews={}
 for _,locale in ipairs({'enUS','deDE'}) do
  S.db.language=locale
  for _,width in ipairs({780,930,1500}) do
   U.frame:SetSize(width,650); U.scroll:SetHeight(525)
   S.db.targetCounts='123456'; S.db.highest=true; S.db.hideUnlearned=true; S.db.spellColors=true
   for _,tab in ipairs({'Spells','Analysis','Character','Settings'}) do
    scenario=class..'/ui/'..locale..'/'..width..'/'..tab
    U.tab=tab; S.db.graph='frontier'; U:Render(true); screen()
   end
  end
  U.frame:SetSize(930,650); U.tab='Analysis'
  for _,graph in ipairs({'breakpoints','weights'}) do
   scenario=class..'/ui/'..locale..'/'..graph
   S.db.graph=graph; U:Render(true); screen()
  end
  scenario=class..'/ui/'..locale..'/details'
  c=S.Context(); local seen={}
  for _,row in ipairs(S.Rows(c,'combined')) do
   local key=row.spell.key..':'..row.targets
   if row.eligible and not seen[key] then seen[key]=true; scenario=class..'/ui/'..locale..'/details/'..rowKey(row); detail(row,c) end
  end
 end
end
-- Shared user workflows through the actual click/edit handlers, across
-- all supported classes and both display languages.
local function visible(kind,label)
 for _,f in ipairs(S.UI.pool.items[kind] or {}) do
  if f:IsShown() and (not label or f.label and f.label:GetText()==label) then return f end
 end
end
local function click(label)
 local f=assert(visible('button',label),'Missing button '..label)
 assert(f.scripts.OnClick,'Missing click handler '..label); f.scripts.OnClick(f,'LeftButton')
end
for _,class in ipairs(classes) do
 for _,locale in ipairs({'enUS','deDE'}) do
  profile(class,60,'max'); S.db.language=locale
  local U=S.UI; U.search=''; U.category=nil; U.chartViews={}; U.tab='Spells'; U.frame:SetSize(930,650); U:Render(true)
  scenario=class..'/interaction/'..locale
  click(S.L('Select all')); check('all',S.db.targetCounts)
  click('2'); check('toggle2',S.db.targetCounts)
  click('2'); check('restore2',S.db.targetCounts)
  click('[ ] '..S.L('Highest ranks')); check('highest',S.db.highest)
  click(S.L('HPM')); check('sort',S.db.sort,S.db.descending)
  local edit=assert(visible('edit')); edit:SetText('no results xyz'); edit.scripts.OnEnterPressed(edit)
  check('empty',visible('row')==nil,U.search); screen()
  edit=assert(visible('edit')); edit:SetText(''); edit.scripts.OnEnterPressed(edit)
  local row=assert(visible('row')); local spell=row.cells[1]:GetText()
  row.scripts.OnClick(row,'LeftButton'); check('row-click',spell,U.details.title:GetText(),U.details:IsShown()); U.details:Hide()
  U.tabs.Analysis.scripts.OnClick(); check('analysis',U.tab)
  click(S.L('HPS vs HPM'))
  local dot=assert(visible('dot')); dot.scripts.OnEnter(dot)
  check('hover',U.pool.dotHover.label:GetText(),U.pool.dotHover:IsShown()); dot.scripts.OnLeave(dot)
  check('leave',U.pool.dotHover:IsShown()); dot.scripts.OnClick(dot,'LeftButton')
  check('dot-click',U.details.title:GetText(),U.details:IsShown()); U.details:Hide()
  click(S.L('Stat Weights')); click('3m'); check('duration',S.db.weightDuration)
  local cell=assert(visible('weightcell')); cell.scripts.OnClick(cell,'LeftButton')
  check('weight-name-click',cell.label:GetText(),U.details.title:GetText(),U.details:IsShown()); U.details:Hide()
  U.tabs.Settings.scripts.OnClick(); click(S.L('Copy all spell data'))
  check('copy-open',U.copyFrame.title:GetText(),U.copyFrame:IsShown(),U.copyFrame.edit:GetText()==S.ExportSpells(S.Context(),S.Rows(S.Context(),'combined')))
  U.copyFrame.edit.scripts.OnEscapePressed(); check('copy-close',U.copyFrame:IsShown())
 end
end
-- Explicit event delivery, timer coalescing, wrong-unit rejection, combat guards.
scenario='events'
profile('PRIEST',60,'max')
local U=S.UI; U.tab='Spells'; U:Render(true)
local function eventState(key) check(key,#mock.timers,U.frame:IsShown(),S.minimap:IsShown(),S.live and S.live.power,S.db.minimap) end
eventState('start')
client.power=555; dispatch('UNIT_STATS','target'); eventState('wrong-unit')
dispatch('UNIT_STATS','player'); dispatch('PLAYER_EQUIPMENT_CHANGED'); dispatch('UNIT_AURA','player'); eventState('queued')
mock.flush(); eventState('coalesced')
combat=true; dispatch('PLAYER_REGEN_DISABLED'); eventState('combat-enter')
client.power=666; dispatch('UNIT_STATS','player'); SlashCmdList.SARITUSHEALCRAFT('refresh'); mock.flush(); eventState('combat-blocked')
combat=false; dispatch('PLAYER_REGEN_ENABLED'); eventState('combat-exit')
SlashCmdList.SARITUSHEALCRAFT(''); eventState('slash-open')
SlashCmdList.SARITUSHEALCRAFT('minimap'); eventState('minimap-hide')
SlashCmdList.SARITUSHEALCRAFT('minimap'); eventState('minimap-show')
for name,file in pairs(files) do
 if not record then assert(file:read('*l')==nil,'Unexpected remaining snapshot records in '..name) end
 assert(file:close())
end
if record then for name in pairs(files) do assert(os.rename(fixturePath(name)..'.tmp',fixturePath(name))) end end
print((record and 'RECORDED: ' or 'PASS: ')..checks..' behavior assertions across '..records..' records')

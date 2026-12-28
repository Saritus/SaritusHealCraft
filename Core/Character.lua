local _, S=...
local L,T=S.L,S.T
local function safe(f,...) return S.Safe(f,...) end
local function num(f,...) return S.Num(f,...) end
local function warn(c,s) c.warnings[#c.warnings+1]=L(s) end
local function stat(index) local _,v=safe(UnitStat,'player',index); return S.Number(v) and v or nil end
local function known(id)
  local b=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  local f=C_SpellBook and C_SpellBook.IsSpellKnown
  local v=safe(f,id,b); if type(v)=='boolean' then return v end
  v=safe(IsSpellKnown,id); if type(v)=='boolean' then return v end
  local slot=safe(C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell,id,true,true,false,false)
  if slot then return true end
  return nil
end
local traitIDs={aegis=130569,binding={130585,105856},litany=130584,penance=130563,mending=130580,hope=130564,soul=130568,improved=408,nova=442}
local function scanTalents(c)
  local traitIDs=c.classData.traitIDs or traitIDs
  local P=c.classData; local result,seen,details={},{},{}
  local byID,byName,names={},{},{}
  for _,t in ipairs(P.talents) do
    result[t[1]]=0; byName[S.Fold(t[2])]=t; if t[5] then byName[S.Fold(t[5])]=t end; local german=S.translations.deDE[t[2]]; if german then byName[S.Fold(german)]=t end
    for _,id in ipairs(t[4]) do byID[id]=t; local name=S.SpellName(id); if name then byName[S.Fold(name)]=t end end
    local node=traitIDs[t[1]]
    if type(node)=='table' then for _,id in ipairs(node) do byID[id]=t end
    elseif node then byID[node]=t end
  end
  local g=num(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup)
  local config=g and num(C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup,g)
  config=config or num(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
  local info=config and safe(C_Traits and C_Traits.GetConfigInfo,config)
  if type(info)=='table' and type(info.treeIDs)=='table' then
    for _,tree in ipairs(info.treeIDs) do
      local nodes=safe(C_Traits.GetTreeNodes,tree)
      for _,nid in ipairs(nodes or {}) do
        local n=safe(C_Traits.GetNodeInfo,config,nid)
        if type(n)=='table' then
          local entry=n.activeEntry and n.activeEntry.entryID or n.entryIDs and n.entryIDs[1]
          local e=entry and safe(C_Traits.GetEntryInfo,config,entry)
          local d=e and e.definitionID and safe(C_Traits.GetDefinitionInfo,e.definitionID)
          local id=d and d.spellID
          local name=d and (d.overrideName or (id and S.SpellName(id)))
          local r=n.activeRank or (n.activeEntry and n.activeEntry.rank) or n.currentRank or n.ranksPurchased or 0
          local match=(name and byName[S.Fold(name)]) or byID[id] or byID[nid] or byID[entry]
          if match then result[match[1]]=math.max(result[match[1]],S.Clamp(tonumber(r) or 0,0,match[3])); seen[match[1]]=true; if name then names[match[1]]=name end end
          if r>0 then details[#details+1]=T('%s rank %s (node %s, spell %s)%s',match and S.TalentName(match,names) or name or '?',r,nid,tostring(id),match and ' -> '..match[1] or '') end
        end
      end
    end
  end
  -- A legacy talent API may be provided by a loaded compatibility UI; never require it.
  if not next(seen) and type(GetNumTalentTabs)=='function' and type(GetTalentInfo)=='function' then
    for tree=1,(num(GetNumTalentTabs) or 0) do for idx=1,(num(GetNumTalents,tree) or 0) do
      local name,_,_,_,r=safe(GetTalentInfo,tree,idx)
      local match=type(name)=='string' and byName[S.Fold(name)]
      if match then result[match[1]]=S.Clamp(tonumber(r) or 0,0,match[3]); seen[match[1]]=true; if name then names[match[1]]=name end end
    end end
  end
  for _,s in ipairs(P.spells) do if s.talent and c.known[s.id] then result[s.talent]=1; seen[s.talent]=true end end
  local missing={}
  for _,t in ipairs(P.talents) do if not seen[t[1]] then missing[#missing+1]=S.TalentName(t) end end
  if #missing>0 and c.level>=10 then warn(c,T('Some talents were not recognized: %s. Some results may be incomplete.',table.concat(missing,', '))) end
  c.talentSeen=seen; c.talentNames=names; c.traitDetails=details; c.configID=config; c.talents=result
end
local function scanEquipment(c)
  c.sets={}; c.equipment={}; c.itemEffects={}; local fingerprint={}
  local bySet,byItem={},{}
  for _,s in ipairs(c.classData.sets) do c.sets[s.key]=0; for _,id in ipairs(s.ids) do bySet[id]=s.key end; for _,id in ipairs(s.items) do byItem[id]=s.key end end
  for slot=1,19 do
    local id=num(GetInventoryItemID,'player',slot)
    local link=safe(GetInventoryItemLink,'player',slot)
    if id then
      local name,_,_,_,_,_,_,_,_,_,_,_,_,_,_,setID=safe(C_Item and C_Item.GetItemInfo,link or id)
      local key=bySet[setID] or byItem[id]
      if key then c.sets[key]=c.sets[key]+1 end
      for k,v in pairs((c.classData.itemEffects or {})[id] or {}) do c.itemEffects[k]=(c.itemEffects[k] or 0)+v end
      if slot==18 and c.classData.relics then c.relic=c.classData.relics[id]; c.relicID=id end
      c.equipment[#c.equipment+1]={slot=slot,id=id,link=link,name=name,set=setID}
      if not name and C_Item and C_Item.RequestLoadItemDataByID then safe(C_Item.RequestLoadItemDataByID,id) end
    end
    fingerprint[#fingerprint+1]=link or tostring(id or 0)
  end
  for _,t in ipairs(c.classData.talents) do fingerprint[#fingerprint+1]=t[1]..'='..c.talents[t[1]] end
  c.fingerprint=table.concat(fingerprint,'|')..':'..c.class..':'..tostring(c.race)..':'..c.level..':'..tostring(c.configID)
end
-- Helpful auras can include harmless effects, so no attempt is made to subtract unknown aura stats.
local function scanAuras(c)
  c.auras={}; c.infusion=false; c.liveFreeCast=false; c.liveInstantCast=false
  local a=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if type(a)~='function' then c.auraUnavailable=true; warn(c,'Aura API unavailable; capture an unbuffed baseline manually.'); return end
  for i=1,80 do
    local v=safe(a,'player',i,'HELPFUL'); if not v then break end
    if type(v)=='table' then
      local id=v.spellId or v.spellID
      local name=v.name or ('Aura '..tostring(id))
      c.auras[#c.auras+1]={id=id,name=name,duration=v.duration or 0}
      if id==10060 then c.infusion=true end
      if id==16188 and c.class=='SHAMAN' then c.liveInstantCast=true end
      if id==14751 or name=='Inner Focus' then c.liveFreeCast=true end
      if c.class=='PALADIN' then
        local folded=S.Fold(name)
        for _,spell in ipairs(c.classData.spells) do if (spell.key=='seal' or spell.key=='sealWisdom') and id==spell.id then c.activeSealID=id end end
        if id==20216 or folded=='divine favor' or folded=='göttliche gunst' then c.liveDivineFavor=true end
        if id==54149 or folded=='infusion of light' or folded=='lichtinfusion' then c.liveHolyInfusion=true end
      end
      if c.class=='DRUID' then
        if id==16870 then c.liveFreeCast=true end
        if id==17116 then c.liveInstantCast=true end
        if id==16886 then c.liveNatureGrace=true end
        if id==29166 then c.liveInnervate=true end
      end
    end
  end
end
-- The new Soul Warding discount is an observable server-side signal. Do not
-- activate announced tuning solely from the client build or local clock.
function S.DetectDisciplineTuning(c)
  if (c.talents.soul or 0)>0 and not c.liveFreeCast then
    local discount=({[0]=0,.03,.07,.10})[c.talents.mental or 0] or 0
    -- Highest known rank minimizes ambiguity due to integer mana rounding.
    for i=#c.classData.spells,1,-1 do
      local spell=c.classData.spells[i]; local api=c.api[spell.id]
      if spell.key=='shield' and api and S.Number(api.cost) and api.cost>0 then
        local normal=spell.mana*(1-discount)
        if math.abs(api.cost-normal*.4)<=1 then return true,'Soul Warding live mana cost' end
        if math.abs(api.cost-normal*.85)<=1 then return false,'Soul Warding live mana cost (old tuning)' end
        break
      end
    end
  end
  local desc=S.Safe(C_Spell and C_Spell.GetSpellDescription,402000)
  if type(desc)=='string' and desc:find('60%s*%%') then return true,'Soul Warding client description' end
  return false,'No new tuning signal; using pre-maintenance rules' 
end
local setEffects
function S.Scan()
  if S.Combat() then return nil,'In combat' end
  local _,class=safe(UnitClass,'player'); local _,race=safe(UnitRace,'player')
  local data=S.classes[class]
  if not data then return nil,'No healing data available for this class.' end
  if S.live and S.live.class~=class then
    S.baseline=nil; S.overrides={stats={},talents={},sets={}}
    if S.UI then S.UI.category=nil; S.UI.breakFamily=nil; S.UI.search='' end
  end
  local c={class=class,classData=data,race=race,level=num(UnitLevel,'player') or 60,warnings={},known={},api={}}
  local _,build,_,toc=safe(GetBuildInfo); c.build=build; c.toc=toc; if toc and toc~=S.interface then warn(c,'Client interface differs from SHC data target (16001). Verify spell mechanics before relying on rankings.') end
  c.power=num(GetSpellBonusHealing); c.crit=num(GetSpellCritChance,data.critSchool or 2); c.critSchools={}
  for school=2,7 do c.critSchools[school]=num(GetSpellCritChance,school) end
  c.haste=num(UnitSpellHaste,'player') or num(GetHaste)
  c.weightHasteRatingBonus=num(GetCombatRatingBonus,CR_HASTE_SPELL or 20)
  c.spirit=stat(5); c.intellect=stat(4); c.mana=num(UnitPowerMax,'player',0)
  c.baseMana=num(UnitBaseMana,'player')
  if class=='PALADIN' then c.health=num(UnitHealthMax,'player'); if not c.health then warn(c,'Maximum health unavailable; health-based abilities cannot be calculated.') end end
  local regen,casting=safe(GetManaRegen); c.regen=S.Number(regen) and regen*5 or nil; c.castingRegen=S.Number(casting) and casting*5 or nil
  for _,k in ipairs({'power','crit','haste','spirit','intellect','mana'}) do if not S.Number(c[k]) then warn(c,T('Missing live %s; using 0; refresh character data.',k)); c[k]=0 end end
  for _,s in ipairs(data.spells) do c.known[s.id]=known(s.id) end
  scanTalents(c); scanEquipment(c); scanAuras(c)
  if class=='DRUID' then c.omen=known(16864); if c.omen==nil then c.omen=c.level>=20 end end
  for _,s in ipairs(data.spells) do
    if c.known[s.id] then
      local costs=safe(C_Spell and C_Spell.GetSpellPowerCost,s.id)
      local cost
      if type(costs)=='table' then for _,v in ipairs(costs) do if v.type==0 and S.Number(v.cost) then cost=v.cost; break end end end
      local info=safe(C_Spell and C_Spell.GetSpellInfo,s.id)
      local cast=info and S.Number(info.castTime) and info.castTime/1000 or nil
      c.api[s.id]={cost=cost,cast=cast}
    end
  end
  c.setEffects=setEffects(data,c.sets)
  if class=='SHAMAN' then c.shamanTuning,c.tuningSource=data.DetectTuning(c) elseif class=='PRIEST' then c.disciplineTuning,c.tuningSource=S.DetectDisciplineTuning(c) elseif class=='DRUID' then c.tuningSource='Forever Druid rank data / combat-log model' end
  c.fingerprint=c.fingerprint..':tuning='..tostring(class=='SHAMAN' and c.shamanTuning or c.disciplineTuning)
  if #c.auras==0 and not c.auraUnavailable then S.baseline=S.Copy(c); S.baseline.classData=data end
  S.live=c; return c
end
function S.CaptureBaseline()
  local c=S.Scan(); if not c then return end
  S.baseline=S.Copy(c); S.baseline.classData=c.classData
  S.baseline.manual=true; S.Msg('Baseline captured. Verify that unwanted buffs were removed first.')
end
setEffects=function(data,counts,overrides)
  local totals={hp=0,spirit=0,mp5=0,proc=0,cooldown=0}
  for _,k in ipairs(data.setKeys or {}) do totals[k]=0 end
  for _,s in ipairs(data.sets) do for _,b in ipairs(s.bonuses) do
    local active=(counts[s.key] or 0)>=b[1]
    local ov=overrides and overrides[s.key..':'..b[1]]
    if ov~=nil then active=ov end
    if active then for k in pairs(totals) do totals[k]=totals[k]+(b[k] or 0) end end
  end end
  return totals
end
-- Holy Specialization is a spell-specific crit modifier in Forever, not necessarily
-- reflected in the general school crit API. Auto is a heuristic, not live proof.
function S.ResolveHolyCrit(snapshot, talents)
  local raw=snapshot.crit or 0
  local old=snapshot.talents.holycrit or 0; local new=talents.holycrit or 0
  local schools=snapshot.critSchools or {}; local peers={}
  for i=3,7 do if S.Number(schools[i]) then peers[#peers+1]=schools[i] end end
  table.sort(peers)
  local peer=#peers>0 and peers[math.floor((#peers+1)/2)] or nil
  local inferred,reason
  if old==0 then inferred='separate'; reason='no detected Holy Specialization bonus'
  elseif peer and math.abs(raw-peer-old)<.1 then inferred='included'; reason='Holy API crit exceeds other schools by detected talent rank'
  elseif peer and math.abs(raw-peer)<.1 then inferred='separate'; reason='Holy API crit matches other schools'
  else inferred='separate'; reason='spell-specific modifier; API comparison inconclusive' end
  local delta=inferred=='separate' and new or new-old
  return raw+delta,delta,inferred,reason,peer
end
function S.Context()
  local live=S.live; if not live then return nil end
  local b=live; local q=S.db; local o=S.overrides
  local baselineValid=S.baseline and S.baseline.fingerprint==live.fingerprint
  if not q.includeBuffs and baselineValid then b=S.baseline end
  local c=S.Copy(b); c.classData=live.classData; c.settings=q; c.conditions=S.conditions or {}; c.talentOverrides=o.talents
  c.warnings=S.Copy(live.warnings)
  if not q.includeBuffs then
    if not baselineValid then warn(c,'Unbuffed baseline unavailable for this gear/talent configuration. Showing live stats; remove buffs then capture baseline.')
    else c.infusion=false; c.liveFreeCast=false; c.liveInstantCast=false; c.liveNatureGrace=false; c.liveHolyInfusion=false; c.liveDivineFavor=false; c.activeSealID=nil; if b.manual and #b.auras>0 then warn(c,'Manual baseline contains auras; verify that no stat buffs remained.') end end
  end
  for k,v in pairs(o.talents) do c.talents[k]=v end
  local old=setEffects(c.classData,b.sets); local new=setEffects(c.classData,b.sets,o.sets)
  c.weightSnapshot={spirit=b.spirit,regen=b.regen,castingRegen=b.castingRegen,talents=b.talents,setEffects=old}
  c.spirit=b.spirit+new.spirit-old.spirit
  for k,v in pairs(o.stats) do if k~='power' and k~='crit' and k~='mana' then c[k]=v end end
  -- Work from reported effective stats. Only apply the CHANGE in derived bonuses.
  if c.class=='SHAMAN' then
    local oldMental=1+.02*(b.talents.ancestralKnowledge or 0); local newMental=1+.02*(c.talents.ancestralKnowledge or 0)
    if o.stats.intellect==nil then c.intellect=b.intellect/oldMental*newMental end
    c.power=b.power+new.hp-old.hp+.15*(c.intellect*(c.talents.mentalQuickness or 0)-b.intellect*(b.talents.mentalQuickness or 0))
    -- Tidal Mastery is healing-specific, not a generic Nature-school crit aura.
    c.rawCrit=b.crit; c.holyCritDelta=c.talents.tidalMastery or 0; c.holyCritResolved='separate'; c.holyCritReason='Tidal Mastery (healing-specific)'
    c.crit=b.crit+c.holyCritDelta+(c.intellect-b.intellect)/54+((c.talents.thundering or 0)-(b.talents.thundering or 0))
  elseif c.class=='PALADIN' then
    S.Paladin.ApplyStats(c,b,old,new,o.stats)
  elseif c.class=='DRUID' then
    c.classData.ApplyStats(c,b,old,new,o.stats)
  else
  c.power=b.power+new.hp-old.hp + (c.spirit*(c.talents.guidance or 0)-b.spirit*(b.talents.guidance or 0))*.05
  local oldMental=1+.02*(b.talents.mentalStrength or 0); local newMental=1+.02*(c.talents.mentalStrength or 0)
  if o.stats.intellect==nil then c.intellect=b.intellect/oldMental*newMental end
  local crit,delta,mode,reason,peer=S.ResolveHolyCrit(b,c.talents)
  c.rawCrit=b.crit; c.holyCritDelta=delta; c.holyCritResolved=mode; c.holyCritReason=reason; c.critPeer=peer
  c.crit=crit+(c.intellect-b.intellect)/59.2
  end
  c.mana=math.max(0,b.mana+(c.intellect-b.intellect)*15)
  if c.class=='DRUID' then c.mana=math.max(0,b.mana+math.max(0,c.intellect-20)*15+math.min(20,c.intellect)-math.max(0,b.intellect-20)*15-math.min(20,b.intellect)+(o.stats.level and (c.baseMana-(b.baseMana or S.Druid.baseMana[b.level])) or 0)) end
  if c.class=='PALADIN' then c.mana=S.Paladin.Mana(c,b) end
  for _,k in ipairs({'power','crit','mana'}) do if o.stats[k]~=nil then c[k]=o.stats[k] end end
  c.power=math.max(0,c.power); c.crit=S.Clamp(c.crit,0,100)
  c.manaProc=c.class=='PALADIN' and (new.healProc or 0) or new.proc; c.cooldownReduction=new.cooldown; c.setEffects=new
  c.regen=(b.regen or 0)+(new.mp5-old.mp5); c.castingRegen=(b.castingRegen or 0)+(new.mp5-old.mp5)
  if c.class=='DRUID' or c.class=='PALADIN' then c.classData.ApplyRegen(c,b,old,new) end
  -- The selected snapshot owns both its stats and its API spell values. Even when
  -- the unbuffed request falls back to live data, those live values are consistent.
  -- Power, crit, spirit, intellect and mana overrides do not change fixed costs.
  local sameMechanics=o.stats.level==nil and not next(o.talents) and not next(o.sets)
  c.useAPICost=sameMechanics
  c.useAPITiming=sameMechanics and o.stats.haste==nil
  c.useAPI=c.useAPICost and c.useAPITiming
  -- Remember temporary effects on the original API snapshot even when
  -- an unbuffed view clears the corresponding effective aura flags.
  c.apiCostTransient=b.liveFreeCast
  c.apiTimingTransient=b.liveInstantCast or b.liveNatureGrace or b.liveHolyInfusion
  c.snapshotSource=b==live and 'live' or 'captured baseline'
  -- Keep original inputs distinct from effective simulation values in diagnostics.
  c.detectedStats={}; c.snapshotStats={}
  for _,key in ipairs({'level','power','crit','haste','spirit','intellect','mana','regen','castingRegen'}) do
    c.detectedStats[key]=live[key]; c.snapshotStats[key]=b[key]
  end
  c.activeOverrides=S.Copy(o)
  c.shamanTuning=live.shamanTuning; c.disciplineTuning=live.disciplineTuning; c.tuningSource=live.tuningSource
  c.known=S.Copy(live.known) -- Learning a spell does not invalidate a stat baseline.
  c.baselineValid=baselineValid and true or false
  return c
end
function S.DiagnosticText(c)
  if not c then return L('No character snapshot.') end
  local lines={'SaritusHealCraft '..L(S.version),T('Client build: %s | interface %s',tostring(c.build),tostring(c.toc)),T('Data: %s',c.classData.dataBuild or S.dataBuild),T('Class %s | Level %s | race %s | config %s',c.class,tostring(c.level),tostring(c.race),tostring(c.configID))}
  for _,k in ipairs({'power','crit','haste','spirit','intellect','mana','regen','castingRegen'}) do lines[#lines+1]=k..' = '..tostring(c[k]) end
  local function showInputs(label,values)
    local parts={}; for _,key in ipairs({'level','power','crit','haste','spirit','intellect','mana','regen','castingRegen'}) do
      parts[#parts+1]=key..'='..tostring((values or {})[key])
    end
    lines[#lines+1]=L(label)..': '..table.concat(parts,' | ')
  end
  showInputs('Detected live stats (raw API)',c.detectedStats)
  showInputs('Selected snapshot stats (before overrides)',c.snapshotStats)
  local overrides=c.activeOverrides or {}; local parts={}
  for _,group in ipairs({'stats','talents','sets'}) do
    local keys={}; for key in pairs(overrides[group] or {}) do keys[#keys+1]=key end; table.sort(keys)
    for _,key in ipairs(keys) do parts[#parts+1]=group..'.'..key..'='..tostring(overrides[group][key]) end
  end
  lines[#lines+1]=T('Active temporary overrides: %s',#parts>0 and table.concat(parts,' | ') or L('none'))
  lines[#lines+1]=T('API timing/cost: %s | baseline valid: %s',tostring(c.useAPI),tostring(c.baselineValid))
  lines[#lines+1]=T('Requested buffs: %s | actual snapshot: %s | API cost: %s | API cast: %s',tostring(c.settings.includeBuffs),L(tostring(c.snapshotSource)),tostring(c.useAPICost),tostring(c.useAPITiming))
  local school=c.classData.critLabel or 'Holy'
  lines[#lines+1]=T('Raw client %s crit: %s | effective %s crit: %s | talent adjustment: %s | automatic mode: %s (%s)',L(school),tostring(c.rawCrit),L(school),tostring(c.crit),tostring(c.holyCritDelta),L(tostring(c.holyCritResolved)),L(tostring(c.holyCritReason)))
  local schools={}; for i=2,7 do schools[#schools+1]=i..'='..tostring((c.critSchools or {})[i]) end
  lines[#lines+1]=T('Client school crit: %s',table.concat(schools,' | '))
  lines[#lines+1]=T('Expected set mana return per eligible cast: %s',tostring(c.manaProc))
  lines[#lines+1]=L('Set pieces and modeled bonuses:')
  for _,set in ipairs(c.classData.sets) do lines[#lines+1]=T('%s: %s pieces',S.SetName(set),tostring(c.sets[set.key] or 0)) end
  for _,key in ipairs({'hp','spirit','mp5','proc','cooldown'}) do lines[#lines+1]='  '..key..' = '..tostring((c.setEffects or {})[key]) end
  local conditions={}; local allowed={}; if c.classData.conditions then for _,a in ipairs(c.classData.conditions) do allowed[a[1]]=true end end; for key,value in pairs(c.conditions or {}) do if value and (c.classData.conditions and allowed[key] or not c.classData.conditions and key~='riptide' and key~='swiftness' and key~='clearcast' and key~='naturegrace' and key~='druidRejuv' and key~='regrowthDirect' and key~='dreamstate' and key~='oath' and key~='holyInfusion' and key~='favor' and key~='libramShock') then conditions[#conditions+1]=key end end; table.sort(conditions)
  lines[#lines+1]=T('Conditional rows: %s | selected conditions: %s',tostring(c.settings.conditional),table.concat(conditions,', '))
  lines[#lines+1]=L('Downranking: 17-level grace, 5% decay, 10% floor (fixed model)')
  if c.class=='SHAMAN' then
    lines[#lines+1]=T('Shaman tuning: %s | %s',tostring(c.shamanTuning),L(tostring(c.tuningSource)))
    lines[#lines+1]=T('Equipped relic: %s',tostring(c.relicID))
    for _,key in ipairs(c.classData.setKeys or {}) do lines[#lines+1]='  '..key..' = '..tostring((c.setEffects or {})[key]) end
  elseif c.class=='DRUID' then
    lines[#lines+1]=T('Druid data: %s',L(tostring(c.tuningSource)))
    lines[#lines+1]=T('Equipped idol: %s | Base mana: %s',tostring(c.relicID),tostring(c.baseMana or S.Druid.baseMana[c.level]))
    if (c.relic or {}).swiftPerHot then
      lines[#lines+1]=T('Idol of Synthesis: %s sec Swiftmend cooldown reduction per own active HoT.',tostring(c.relic.swiftPerHot))
    end
    lines[#lines+1]=T("Spirit-based MP5: %s | Omen of Clarity: %s | Clearcasting: %s | Nature's Swiftness: %s | Nature's Grace: %s",tostring(c.spiritRegen),tostring(c.omen),tostring(c.liveFreeCast),tostring(c.liveInstantCast),tostring(c.liveNatureGrace))
    for _,key in ipairs(c.classData.setKeys or {}) do lines[#lines+1]='  '..key..' = '..tostring((c.setEffects or {})[key]) end
  elseif c.class=='PALADIN' then
    lines[#lines+1]=T('Equipped libram: %s | Base mana: %s | Maximum health: %s',tostring(c.relicID),tostring(c.baseMana),tostring(c.health))
    lines[#lines+1]=T('Infusion of Light: %s | Divine Favor: %s',tostring(c.liveHolyInfusion),tostring(c.liveDivineFavor))
    for _,key in ipairs(c.classData.setKeys or {}) do lines[#lines+1]='  '..key..' = '..tostring((c.setEffects or {})[key]) end
    for key,value in pairs(c.itemEffects or {}) do lines[#lines+1]='  '..key..' = '..tostring(value) end
  else
    lines[#lines+1]=T('Discipline tuning: %s | %s',tostring(c.disciplineTuning),L(tostring(c.tuningSource)))
    for _,key in ipairs(c.classData.setKeys or {}) do lines[#lines+1]='  '..key..' = '..tostring((c.setEffects or {})[key]) end
  end
  for _,w in ipairs(c.warnings) do lines[#lines+1]=T('WARNING: %s',w) end
  lines[#lines+1]=L('Talents:'); for _,t in ipairs(c.classData.talents) do lines[#lines+1]=S.TalentName(t,c.talentNames)..': '..c.talents[t[1]]..'/'..t[3] end
  lines[#lines+1]=L('Traits read from client:'); for _,v in ipairs(c.traitDetails) do lines[#lines+1]=v end
  lines[#lines+1]=L('Equipment:'); for _,v in ipairs(c.equipment) do lines[#lines+1]=T('%s : %s %s set %s',tostring(v.slot),tostring(v.id),v.name or '?',tostring(v.set)) end
  lines[#lines+1]=L('Helpful auras:'); for _,v in ipairs(c.auras) do lines[#lines+1]=tostring(v.id)..' '..v.name end
  lines[#lines+1]=L('Spell rank IDs / known / API cost / cast:'); for _,s in ipairs(c.classData.spells) do local a=c.api[s.id] or {}; lines[#lines+1]=S.SpellRank(s)..' '..s.id..' '..tostring(c.known[s.id])..' '..tostring(a.cost)..' '..tostring(a.cast) end
  return table.concat(lines,'\n')
end

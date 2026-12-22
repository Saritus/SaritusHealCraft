local _, S=...
local function rank(t,k) return t[k] or 0 end
local function stepped(n,values) return values[n] or 0 end
-- Forever's server-side downranking is not a client-table coefficient.
-- Community measured model: https://guildloot.de/en/forever/guide/priest-healing/
-- Full coefficient through 17 levels; five percentage points per extra level; 10% floor.
function S.Downrank(level,learn)
  return math.max(.1,1-.05*math.max(0,level-learn-17))
end
function S.Calculate(s,c,targets,condition)
  if s.class=="DRUID" then return S.Druid.Calculate(s,c,targets,condition) end
  if s.class=="SHAMAN" then return S.Shaman.Calculate(s,c,targets,condition) end
  targets=targets or 1; condition=condition or false
  local t=c.talents; local q=c.settings
  -- Holy Binding is the same Flash Heal cast with a second recipient,
  -- not an unconditional increase to the primary target's healing.
  local holyBinding=s.key=='flash' and targets==2 and rank(t,'binding')>0
  if s.key=='flash' then targets=holyBinding and 2 or 1 end
  local lvl=math.max(c.level,s.level)
  local growth=s.growth*S.Clamp((lvl-s.level)/s.growthLevels,0,1)
  local min,max=s.min+growth,s.max+growth
  -- December 11 live hotfix modifies shield base points, not the gear coefficient.
  if s.shieldBaseMultiplier then
    min=s.min*s.shieldBaseMultiplier+growth; max=s.max*s.shieldBaseMultiplier+growth
  end
  -- December 15/16 scheduled tuning: use live evidence, not the client build/date alone.
  if s.key=='penance' and c.disciplineTuning then min=min*2; max=max*2 end
  local base=(min+max)/2
  local coefficient=s.coefficient
  local penalty=S.Downrank(lvl,s.level)
  local coeff=coefficient*penalty
  local hp=c.power
  local raw=base+coeff*hp
  local isShield=s.kind=='absorb'; local isResource=s.kind=='resource'
  local mult=1
  if not isShield and not isResource then mult=mult*(1+stepped(rank(t,'healing'),{.03,.07,.10})) end
  if s.instant and not isShield and not isResource then mult=mult*(1+.01*rank(t,'twin')) end
  if s.key=='renew' then mult=mult*(1+.05*rank(t,'renew')) end
  if isShield then mult=mult*(1+stepped(rank(t,'shield'),{.07,.14,.20})) end
  if (not isShield or c.disciplineTuning) and not isResource and (c.infusion or (condition and c.conditions.infusion and rank(t,'infusion')>0)) then mult=mult*1.2 end
  local crit=(s.noCrit or isResource) and 0 or S.Clamp(c.crit+(condition and c.conditions.hope and s.hope and rank(t,'hope')*2 or 0)+(condition and c.conditions.inner and rank(t,'inner')>0 and s.kind~='hot' and not s.noCrit and 25 or 0),0,100)/100
  local count=(s.kind=='channel' or s.kind=='bounce') and s.ticks or 1
  if s.multi and s.kind~='bounce' then count=targets end
  local normal=raw*mult
  local expected=normal*(1+.5*crit)
  local healing=expected*count; local absorption=0; local binding=0; local aegis=0
  if isShield then absorption=healing; healing=0 end
  if s.key=='contingency' then absorption=s.absorbBase; end
  if holyBinding then binding=healing*.5; healing=healing+binding end
  if s.kind~='hot' and s.kind~='contingency' and not s.noCrit and rank(t,'aegis')>0 then
    -- One critical nonperiodic event; cap per event. Full consumption is assumed.
    aegis=math.min(1200,normal*1.5*.05*rank(t,'aegis'))*crit*count; absorption=absorption+aegis
  end
  if isResource then healing=0; absorption=0; aegis=0 end
  local mana=s.mana
  local cost=mana
  if s.improved then cost=cost*(1-.05*rank(t,'improved')) end
  if s.instant then cost=cost*(1-stepped(rank(t,'mental'),{.03,.07,.10})) end
  if isShield and rank(t,'soul')>0 then cost=cost*(c.disciplineTuning and .4 or .85) end
  local cast=s.cast
  if s.fury then cast=math.max(0,cast-.1*rank(t,'fury')) end
  cast=cast/(1+c.haste/100)
  -- Prefer live values only for matching live inputs, no conditional buff or user override.
  local api=c.api and c.api[s.id]
  local costSource,castSource='model','model'
  local useCost=c.useAPICost; if useCost==nil then useCost=c.useAPI end
  local useTiming=c.useAPITiming; if useTiming==nil then useTiming=c.useAPI end
  if api then
    if useCost and api.cost~=nil and (api.cost>0 or mana==0) and not c.liveFreeCast then cost=api.cost; costSource='client' end
    if useTiming and api.cast and api.cast>0 and s.cast>0 and s.kind~='channel' then cast=api.cast; castSource='client' end
  end
  -- Live build 71139 examples consistently round half-mana ties down.
  -- This is a fallback model, not an independently proven general rounding rule.
  cost=math.max(0,math.ceil(cost-.5-1e-8))
  local refund=0
  if condition and c.conditions.litany and not isShield and not isResource then refund=mana*.05*rank(t,'litany') end
  local free=condition and ((c.conditions.inner and rank(t,'inner')>0) or (s.key=='nova' and c.conditions.nova and rank(t,'searing')>0) or (c.conditions.redemption and rank(t,'redemption')>0)) and not isResource
  if free then cost=0; refund=0 end
  local proc=(cost>0 and not isResource) and math.min(math.max(0,cost-refund),c.manaProc or 0) or 0
  local net=math.max(0,cost-refund-proc)
  local gcd=math.max(1,1.5/(1+c.haste/100)); local occupied=math.max(gcd,cast)
  local cd=s.cooldown or 0
  if isShield and rank(t,'soul')>0 then cd=math.max(0,cd-4) end
  if s.key=='penance' or s.key=='mending' then cd=math.max(0,cd-(c.cooldownReduction or 0)) end
  local amount=healing+absorption
  local duration=s.kind=='channel' and cast or s.duration or occupied
  local eligible=c.known[s.id]
  if eligible==nil then eligible=s.level<=c.level and (not s.talent or rank(t,s.talent)>0) end
  if s.talent and rank(t,s.talent)==0 then eligible=false end
  if s.talent and c.talentOverrides and c.talentOverrides[s.talent] and rank(t,s.talent)>0 then eligible=s.level<=c.level end
  if s.level>c.level or (s.race and s.race~=c.race) then eligible=false end
  local manaPool=c.mana
  local casts=net>0 and math.floor(manaPool/net) or nil
  local r={spell=s,id=s.id..':'..targets..':'..tostring(condition),name=s.name,rank=s.rank,targets=targets,condition=condition,eligible=eligible,amount=amount,heal=healing,absorption=absorption,binding=binding,holyBinding=holyBinding,aegis=aegis,base=base,min=(min+hp*coeff)*mult,max=(max+hp*coeff)*mult,normal=normal*count,crit=crit,coefficient=coefficient,penalty=penalty,effectiveCoefficient=coeff,bonus=coeff*hp,modifier=mult,growth=growth,cost=cost,costSource=costSource,castSource=castSource,net=net,refund=refund,proc=proc,cast=cast,gcd=gcd,occupied=occupied,cooldown=cd,hps=amount/occupied,hpm=net>0 and amount/net or nil,mps=net/occupied,casts=casts,poolHealing=casts and casts*amount or nil,delivery=amount/math.max(.01,duration),cooldownHPS=amount/math.max(occupied,cd),tick=(s.ticks and (s.kind=='hot' and expected/s.ticks or expected)) or nil,perTarget=expected,manaGain=isResource and base+c.spirit or nil,healthCost=isResource and base or nil}
  if s.kind=='bounce' or isShield or isResource or s.kind=='contingency' then r.delivery=nil end
  r.category=isResource and 'resource' or isShield and 'absorb' or s.kind=='hot' and 'hot' or s.kind=='channel' and 'channel' or (s.multi or holyBinding) and 'multi' or s.cooldown and s.cooldown>=600 and 'emergency' or 'direct'
  r.standard=not condition and eligible and not isResource and net>0 and cd<600
  if holyBinding then
    r.effectNote='Holy Binding: assumes Flash Heal is cast on another injured player and the priest can use the full additional self-heal. Only one cast and mana cost are counted.'
  elseif s.key=='flash' and rank(t,'binding')>0 then
    r.effectNote='Only the primary heal is included here. Holy Binding self-healing is shown in Multi-target.'
  end
  return r
end
-- Compare the normal spell model with the API values from the same snapshot.
-- Only run when opening details; ordinary calculations still prefer the API.
function S.ModelMismatch(row,c)
  local spell=row.spell
  local api=c.api and c.api[spell.id]
  if not api or not row.eligible then return nil end
  local useCost=c.useAPICost; if useCost==nil then useCost=c.useAPI end
  local useTiming=c.useAPITiming; if useTiming==nil then useTiming=c.useAPI end
  local checkCost=useCost and not c.liveFreeCast and not c.apiCostTransient and S.Number(api.cost) and api.cost>=0
  -- SpellInfo's cast time is not the duration of a channeled spell.
  local checkCast=useTiming and spell.kind~='channel' and not c.liveInstantCast and not c.liveNatureGrace and not c.apiTimingTransient and S.Number(api.cast) and api.cast>=0
  if not checkCost and not checkCast then return nil end
  -- Shallow copy: Calculate is read-only. Bypass client replacement and
  -- conditional scenarios to obtain the independent normal spell model.
  local modelContext={}
  for k,v in pairs(c) do modelContext[k]=v end
  modelContext.useAPI=false; modelContext.useAPICost=false; modelContext.useAPITiming=false
  modelContext.api=nil
  local model
  if spell.class=='DRUID' then model=S.Druid.Calculate(spell,modelContext,row.targets,false,row.sourceSpell)
  else model=S.Calculate(spell,modelContext,row.targets,false) end
  local mismatch={}
  -- Costs are whole mana; a difference of even one mana is observable.
  if checkCost and S.Round(model.cost)~=S.Round(api.cost) then
    mismatch.cost={model=model.cost,client=api.cost}
  end
  -- Ignore sub-millisecond / one-millisecond API rounding differences.
  if checkCast and math.abs(model.cast-api.cast)>.001+1e-8 then
    mismatch.cast={model=model.cast,client=api.cast}
  end
  return next(mismatch) and mismatch or nil
end
function S.Rows(c,view)
  if c.class=="DRUID" or c.classData==S.Druid then return S.Druid.Rows(c,view) end
  if c.class=="SHAMAN" or c.classData==S.Shaman then return S.Shaman.Rows(c,view) end
  local rows={}; local data=c.classData.spells
  local function add(s,n)
    local r=S.Calculate(s,c,n,false); rows[#rows+1]=r
    local t=c.talents; local k=c.conditions
    if c.settings.conditional and ((k.litany and rank(t,'litany')>0 and s.kind~='resource' and s.kind~='absorb') or (k.hope and s.hope and rank(t,'hope')>0) or (k.inner and rank(t,'inner')>0) or (k.infusion and rank(t,'infusion')>0 and not c.infusion) or (k.nova and s.key=='nova' and rank(t,'searing')>0) or (k.redemption and rank(t,'redemption')>0)) then
      local x=S.Calculate(s,c,n,true); if math.abs(x.amount-r.amount)>.001 or x.net~=r.net then rows[#rows+1]=x end
    end
  end
  for _,s in ipairs(data) do
    if (not s.legacy or c.known[s.id]) and (not s.race or s.race==c.race) then
      if s.key=='flash' then
        if view=='single' then add(s,1)
        elseif view=='multi' and rank(c.talents,'binding')>0 then add(s,2) end
      elseif s.kind=='bounce' then if view=='multi' then add(s,s.ticks) end
      elseif s.multi then if view=='multi' then if s.key=='binding' then add(s,2) else for n=1,5 do add(s,n) end end end
      elseif view=='single' then add(s,1) end
    end
  end
  return rows
end

-- Complete diagnostic export: both views can be exported independently of filters.
function S.ExportSpells(c,rows)
  local F=S.Fmt
  local out={'Spell\tRank\tTargets\tAvailable\tExpected heal\tAbsorb\tCost\tNet cost\tCast\tHPS\tHPM\tSpell ID\tCondition\tCost source\tCast source\tGCD\tOccupied\tDelivery HPS\tCooldown HPS\tCoefficient\tRank multiplier\tNormal min (full HoT or event)\tNormal max (full HoT or event)\tNormal total before secondary effects\tEffective crit pct\tTick expected\tEffective coefficient\tMana proc expected\tMana gained\tHealth sacrificed\tJump 1\tJump 2\tJump 3\tDuration\tTicks\tMana per pulse\tParty mana maximum'}
  if c.class=='DRUID' then out[1]=out[1]..'\tSource HoT\tDirect heal\tPeriodic heal\tBloom heal\tFirst tick\tLast tick' end
  if c.class=='PRIEST' then out[1]=out[1]..'\tPrimary target heal (Flash Heal)\tHoly Binding self-healing' end
  if S.Language()=='deDE' then local headers={}; for header in out[1]:gmatch('[^\t]+') do headers[#headers+1]=S.L(header) end; out[1]=table.concat(headers,'\t') end
  for _,r in ipairs(rows) do
    out[#out+1]=table.concat({S.RowName(r),r.rank,r.targets,tostring(r.eligible),F(r.heal,2),F(r.absorption,2),F(r.cost,2),F(r.net,2),F(r.cast,3),F(r.hps,2),F(r.hpm,3),r.spell.id,tostring(r.condition),S.L(r.costSource),S.L(r.castSource),F(r.gcd,3),F(r.occupied,3),F(r.delivery,2),F(r.cooldownHPS,2),F(r.coefficient,5),F(r.penalty,5),F(r.min,2),F(r.max,2),F(r.normal,2),F(r.crit*100,4),F(r.tick,2),F(r.effectiveCoefficient,5),F(r.proc,2),F(r.manaGain,2),F(r.healthCost,2),F((r.jumpHeals or {})[1],2),F((r.jumpHeals or {})[2],2),F((r.jumpHeals or {})[3],2),F(r.duration,2),F(r.ticks),F(r.resourceTick,2),F(r.partyMana,2)},'\t')
    if c.class=='DRUID' then out[#out]=out[#out]..'\t'..table.concat({r.sourceSpell and S.SpellRank(r.sourceSpell) or '-', F(r.directHeal,2),F(r.periodicHeal,2),F(r.bloomHeal,2),F(r.firstTick,2),F(r.lastTick,2)},'\t') end
    if c.class=='PRIEST' then out[#out]=out[#out]..'\t'..table.concat({F(r.spell.key=='flash' and r.perTarget or nil,2),F(r.holyBinding and r.binding or (r.spell.key=='flash' and 0 or nil),2)},'\t') end
  end
  return table.concat(out,'\n')
end

local _, S=...
-- Stat deltas use Forever equipment units, not percentage points.
-- Client tables: https://foreverdb.net/stats/priest and /stats/shaman
-- Rating table: https://github.com/gunba/wow-forever-sim/blob/forever/docs/forever_gear_data.md
-- Spirit/5SR measurements: https://www.askmrrobot.com/forever/mechanics/spirit-mana-regeneration
S.weightStats={{'power','Healing power','Heal power'},{'intellect','Intellect','Intellect'},{'spirit','Spirit','Spirit'},
  {'crit','Crit rating','Crit rating'},{'haste','Haste rating','Haste rating'},{'mp5','MP5','MP5'}}
S.weightMetrics={{'total','Total healing'},{'hps','HPS'},{'hpm','HPM'},{'amount','Average heal'},{'endurance','Casting endurance'}}
local intCrit={
  PRIEST={5.2,5.5,5.7,6,6.4,6.7,6.9,7.1,7.4,7.9,8.6,9.5,10.2,11.4,12.4,13.1,14.3,15,15.9,17.2,17.9,19,19.8,21,21.9,22.8,23.8,24.8,25.7,26.9,27.9,28.8,29.8,31,31.9,32.9,34,35,36,37.2,38,39.2,40.2,41.5,42.6,43.5,44.8,45.7,46.9,48.1,49,50.3,51.3,52.4,53.8,54.6,55.9,56.8,58.5,59.5},
  SHAMAN={7.8,8.1,8.5,8.5,8.9,9.3,9.6,10,10.4,10.4,11.1,11.8,13,13.7,14.8,15.6,16.3,17.4,18.1,19.3,20,20.7,21.8,22.6,23.7,24.4,25.2,26.3,27,28.2,29.2,30,31.2,31.8,33,34.1,34.8,36,36.6,38.2,38.9,39.7,40.8,41.8,42.9,44.1,44.8,45.9,46.9,48.1,49.3,50,51.5,52.4,53.8,54.3,55.6,57.1,57.8,59.2},
  DRUID=S.Druid.critInt,PALADIN=S.Paladin.critInt}
local function clone(c) local x={}; for k,v in pairs(c) do x[k]=v end; return x end
local function rank(t,k) return (t or {})[k] or 0 end
local function spiritMP5(spirit) return math.min(1.25*math.max(0,spirit),31.25+.625*math.max(0,spirit)) end
local function manaInt(i) return math.min(i,20)+15*math.max(0,i-20) end
local function regenTalent(class,t,e)
  if class=='PALADIN' then return .15*rank(t,'reverence') end
  local key=class=='PRIEST' and 'meditation' or class=='SHAMAN' and 'mindfulness' or 'reflection'
  return math.min(1,(({[0]=0,.17,.33,.50})[rank(t,key)] or 0)+((e or {}).castingSpirit or 0))
end
-- Use the selected snapshot, not live gear queried during a hypothetical change.
-- Correct the spirit delta for overrides within this analysis only; retain the
-- measured flat component and the measured in-FSR fraction (including gear).
function S.WeightContext(c)
  local x=clone(c); local b=c.weightSnapshot
  if b and S.Number(b.regen) and S.Number(b.castingRegen) then
    local oldSpirit=spiritMP5(b.spirit)
    local f0=oldSpirit>0 and S.Clamp(1-(b.regen-b.castingRegen)/oldSpirit,0,1) or regenTalent(c.class,b.talents,b.setEffects)
    local f=S.Clamp(f0+regenTalent(c.class,c.talents,c.setEffects)-regenTalent(c.class,b.talents,b.setEffects),0,1)
    local ds=spiritMP5(c.spirit)-oldSpirit
    local flat=(c.setEffects and c.setEffects.mp5 or 0)-(b.setEffects and b.setEffects.mp5 or 0)
    x.regen=math.max(0,b.regen+ds+flat)
    x.castingRegen=math.max(0,b.castingRegen+ds*f+oldSpirit*(f-f0)+flat)
    x.weightRegenFraction=f
  elseif S.Number(c.regen) and S.Number(c.castingRegen) then
    local base=spiritMP5(c.spirit)
    x.weightRegenFraction=base>0 and S.Clamp(1-(c.regen-c.castingRegen)/base,0,1) or regenTalent(c.class,c.talents,c.setEffects)
  end
  -- Innervate and one-shot buffs are not sustained for an entire fight.
  x.weightTimedUnavailable=c.liveFreeCast or c.liveInstantCast or c.liveNatureGrace or c.liveInnervate or c.liveHolyInfusion or c.liveDivineFavor or c.infusion or (b and not (S.Number(b.regen) and S.Number(b.castingRegen)))
  return x
end
local function attrBuff(c)
  local kings,zandalar=false,false
  for _,a in ipairs(c.auras or {}) do
    if a.id==20217 or a.id==25898 then kings=true end
    if a.id==24425 then zandalar=true end
  end
  return (kings and 1.10 or 1)*(zandalar and 1.15 or 1)
end
function S.WeightDelta(c,key,n)
  local x=clone(c); local t=c.talents or {}; local class=c.class or 'PRIEST'
  if key=='power' then x.power=c.power+n
  elseif key=='crit' then x.crit=S.Clamp(c.crit+n/14,0,100)
  elseif key=='haste' then
    -- Preserve multiplicative existing haste modifiers when rating bonus is available.
    local factor=1
    if S.Number(c.weightHasteRatingBonus) and not (c.activeOverrides and c.activeOverrides.stats.haste~=nil) then
      factor=(1+c.haste/100)/(1+c.weightHasteRatingBonus/100)
    end
    x.haste=c.haste+n/10*factor
    -- Scale the observed live cast, not a possibly outdated model cast.
    if c.useAPITiming or (c.useAPITiming==nil and c.useAPI) then
      x.api={}; local ratio=(1+c.haste/100)/(1+x.haste/100)
      for id,a in pairs(c.api or {}) do x.api[id]={cost=a.cost,cast=S.Number(a.cast) and a.cast*ratio or a.cast} end
    end
  elseif key=='intellect' then
    local talent=class=='PRIEST' and 'mentalStrength' or class=='SHAMAN' and 'ancestralKnowledge' or class=='PALADIN' and 'intellect' or 'heart'
    local d=n*(1+.02*rank(t,talent))*attrBuff(c)
    x.intellect=c.intellect+d
    local manaMultiplier=c.race=='Gnome' and 1.05 or 1
    x.mana=c.mana+(manaInt(x.intellect)-manaInt(c.intellect))*manaMultiplier
    local tableForClass=intCrit[class] or intCrit.PRIEST
    x.crit=S.Clamp(c.crit+d/tableForClass[S.Clamp(math.floor(c.level),1,60)],0,100)
    if class=='SHAMAN' then x.power=c.power+d*.15*rank(t,'mentalQuickness')
    elseif class=='DRUID' then x.power=c.power+d*(({[0]=0,.12,.25})[rank(t,'instinct')] or 0) end
  elseif key=='spirit' then
    local d=n*attrBuff(c)*(c.race=='Human' and 1.10 or 1)
    if class=='DRUID' then d=d*(1+.05*rank(t,'livingSpirit'))*(1+((c.relic or {}).spiritMultiplier or 0)) end
    x.spirit=c.spirit+d
    if class=='PRIEST' then x.power=c.power+d*.05*rank(t,'guidance') end
    local delta=spiritMP5(x.spirit)-spiritMP5(c.spirit)
    if S.Number(c.regen) then x.regen=c.regen+delta end
    if S.Number(c.castingRegen) then x.castingRegen=c.castingRegen+delta*(c.weightRegenFraction or regenTalent(class,t,c.setEffects)) end
  elseif key=='mp5' then
    if S.Number(c.regen) then x.regen=c.regen+n end
    if S.Number(c.castingRegen) then x.castingRegen=c.castingRegen+n end
  end
  return x
end
-- Events from the existing spell model: offset from cast start, expected amount.
-- Delayed bounces/triggered heals have no guaranteed delivery time.
local function events(r)
  local s=r.spell; local e={}
  local function add(time,amount) if amount and amount>0 then e[#e+1]={time,amount} end end
  if r.directHeal~=nil then
    add(r.cast,r.directHeal)
    local ticks=r.ticks or 0; local duration=r.duration or 0
    if ticks>0 then
      for i=1,ticks do
        local v=r.periodicHeal/ticks
        if s.key=='wildgrowth' and ticks>1 and r.firstTick and r.lastTick then v=(r.firstTick+(r.lastTick-r.firstTick)*(i-1)/(ticks-1))*r.targets end
        add((s.kind=='channel' and 0 or r.cast)+duration*i/ticks,v)
      end
      add(r.cast+duration,r.bloomHeal)
    end
  elseif s.kind=='hot' or s.kind=='totem' or s.kind=='channel' then
    local ticks=r.ticks or s.ticks or 1; local duration=s.kind=='channel' and r.cast or r.duration or s.duration or 0
    for i=1,ticks do
      local delay=s.kind=='channel' and ticks>1 and duration*(i-1)/(ticks-1) or duration*i/ticks
      add((s.kind=='channel' and 0 or r.cast)+delay,r.amount/ticks)
    end
  else add(r.cast,r.amount) end
  return e
end
local function timeApplicable(r,c)
  return not c.weightTimedUnavailable and not r.condition and not r.noTime and r.spell.kind~='dependent' and r.spell.kind~='bounce' and r.spell.kind~='contingency' and S.Number(c.regen) and S.Number(c.castingRegen)
end
local function cycle(r) return math.max(.01,r.occupied,r.cooldown or 0,r.spell.kind=='totem' and (r.duration or 0) or 0) end
local function regen(c,period)
  local inside=math.min(1,5/period)
  return (c.castingRegen*inside+c.regen*(1-inside))/5
end
-- Smooth expected-value solo-spell budget for frequently cast heals.
-- Spending mana resets the five-second rule: solve the two linear regimes.
local function castBudget(r,c,T,period)
  local cap=T/period
  if r.net<=0 then return cap end
  local low=math.max(0,c.castingRegen)/5; local high=math.max(low,c.regen/5)
  local n=(c.mana+low*T)/r.net
  if n<T/5 then n=(c.mana+high*T)/(r.net+5*(high-low)) end
  return math.max(0,math.min(cap,n))
end
function S.WeightPerformance(r,c,metric,T,delivery)
  if r.spell.kind=='resource' or r.amount<=0 then return nil end
  if metric=='amount' or metric=='hps' or metric=='hpm' then return r[metric] end
  if not timeApplicable(r,c) then return nil end
  local period=cycle(r)
  if r.cost>c.mana then return 0 end
  if metric=='endurance' then
    local drain=r.net/period-regen(c,period)
    return drain>1e-9 and c.mana/drain or nil
  end
  if metric~='total' then return nil end
  local ev=delivery or events(r)
  if period>r.occupied+1e-8 then
    -- Sparse cooldowns and totems: actual start opportunities, mana capped at
    -- maximum, no simultaneous identical totems. Count events inside the fight.
    local total,mana,time,last=0,c.mana,0,-1e9
    local low,high=math.max(0,c.castingRegen)/5,math.max(0,c.regen)/5
    local function recover(a,b)
      local restricted=math.max(0,math.min(b,last+5)-a)
      return restricted*low+(b-a-restricted)*high
    end
    while time<T-1e-8 do
      if mana+1e-8<r.cost then
        local shortage=r.cost-mana
        local inside=math.max(0,last+5-time)
        local wait
        if low>0 and shortage<=low*inside then wait=shortage/low
        elseif high>0 then wait=inside+math.max(0,shortage-inside*low)/high
        else break end
        if time+wait>=T then break end
        mana=math.min(c.mana,mana+recover(time,time+wait)); time=time+wait
      end
      if mana+1e-7<r.cost then break end
      mana=math.max(0,mana-r.net); if r.cost>0 then last=time end
      for _,v in ipairs(ev) do if time+v[1]<=T+1e-8 then total=total+v[2] end end
      local nextTime=time+period
      mana=math.min(c.mana,mana+recover(time,nextTime)); time=nextTime
    end
    return total
  end
  local n=castBudget(r,c,T,period)
  if n<=0 then return 0 end
  -- An even cadence spreads affordable casts over the fight; fractional
  -- boundary casts avoid artificial all-or-nothing marginal stat weights.
  local cadence=T/n; local total=0
  for _,v in ipairs(ev) do
    if v[1]<=T then total=total+v[2]*S.Clamp(1+(T-v[1])/cadence,0,n) end
  end
  return total
end
local function recalc(row,c)
  return S.RecalculateRow(row,c)
end
function S.ImpactScore(original,improved,reference)
  if not (S.Number(original) and S.Number(improved) and S.Number(reference)) or reference<=0 then return nil end
  local gain=improved-original
  if math.abs(gain)<1e-10 then gain=0 end
  return gain/reference*10000
end
-- A common power-of-ten adjustment preserves the ratio of every absolute gain.
-- Use the median non-zero absolute gain, not the largest outlier, to avoid
-- tiny scores for most spells. All-zero and unavailable datasets stay unchanged.
function S.WeightReference(reference,gains)
  if reference<=0 or #gains==0 then return reference end
  table.sort(gains)
  local median=(gains[math.floor((#gains+1)/2)]+gains[math.ceil((#gains+1)/2)])/2
  if median<=0 then return reference end
  while median/reference*10000<1-1e-10 and reference/10>0 do reference=reference/10 end
  return reference
end
function S.StatWeights(context,metric,duration,view)
  local c=S.WeightContext(context); local sets={single=S.Rows(c,'single'),multi=S.Rows(c,'multi')}
  local reference,modelReference=0,0
  local learnedGains,modelGains={},{}
  local variants={}
  for _,def in ipairs(S.weightStats) do variants[def[1]]=S.WeightDelta(c,def[1],1) end
  local results={single={},multi={}}
  -- Both views, all ranks and targets; filters never change the reference.
  for _,v in ipairs({'single','multi'}) do for _,row in ipairs(sets[v]) do
    if row.spell.kind~='resource' and row.amount>0 then
      local original=S.WeightPerformance(row,c,metric,duration)
      if S.Number(original) then
        modelReference=math.max(modelReference,original)
        if row.eligible then reference=math.max(reference,original) end
      end
      row.weights={}; row.weightBaseline=original
      for _,def in ipairs(S.weightStats) do
        local key=def[1]; local alt=variants[key]
        local changed=S.WeightPerformance(recalc(row,alt),alt,metric,duration)
        local gain=S.Number(original) and S.Number(changed) and changed-original or nil
        if gain and math.abs(gain)<1e-10 then gain=0 end
        row.weights[key]={before=original,after=changed,gain=gain,relative=gain and original>0 and gain/original*100 or nil}
        if gain and gain~=0 then
          local magnitude=math.abs(gain); modelGains[#modelGains+1]=magnitude
          if row.eligible then learnedGains[#learnedGains+1]=magnitude end
        end
      end
      results[v][#results[v]+1]=row
    end
  end end
  if reference<=0 then reference=modelReference end
  reference=S.WeightReference(reference,#learnedGains>0 and learnedGains or modelGains)
  if view=='combined' then
    results.combined=results.single
    for _,row in ipairs(results.multi) do results.combined[#results.combined+1]=row end
  end
  local result,maxAbs=results[view] or {},0
  for _,row in ipairs(result) do
    for _,def in ipairs(S.weightStats) do
      local a=row.weights[def[1]]
      a.score=S.ImpactScore(a.before,a.after,reference)
      if a.score then maxAbs=math.max(maxAbs,math.abs(a.score)) end
    end
  end
  return result,reference,maxAbs
end
function S.SortWeights(rows,key,descending)
  table.sort(rows,function(a,b)
    if key=='name' then
      local av,bv=S.Fold(S.RowName(a)),S.Fold(S.RowName(b))
      if av~=bv then if descending then return av>bv else return av<bv end end
    else
      local av,bv=a.weights[key].score,b.weights[key].score
      if av==nil or bv==nil then if av~=bv then return av~=nil end
      elseif av~=bv then if descending then return av>bv else return av<bv end end
    end
    if a.spell.key~=b.spell.key then return a.spell.key<b.spell.key end
    if a.rankGroup~=b.rankGroup then return tostring(a.rankGroup)<tostring(b.rankGroup) end
    if (a.comparisonRank or a.rank)~=(b.comparisonRank or b.rank) then return (a.comparisonRank or a.rank)<(b.comparisonRank or b.rank) end
    if a.targets~=b.targets then return a.targets<b.targets end
    return a.id<b.id
  end)
  return rows
end

local _, S=...
local D=S.Druid
local function rank(t,k) return t[k] or 0 end
local function at(t,n) return t[S.Clamp(math.floor(n or 60),1,60)] end
local function growth(s,level)
  return s.growth*S.Clamp((math.max(level,s.level)-s.level)/math.max(1,s.growthLevels),0,1)
end
local function eligible(s,c)
  if s.level>c.level or (s.talent and rank(c.talents,s.talent)==0) then return false end
  if s.talent and c.talentOverrides and c.talentOverrides[s.talent] then return true end
  if c.known and c.known[s.id]~=nil then return c.known[s.id] end
  return true
end
local function frac(t,e)
  return math.min(.99,(({[0]=0,.17,.33,.50})[rank(t,'reflection')] or 0)+(e.castingSpirit or 0))
end
-- Use the selected live snapshot as the baseline, avoiding double counting stats.
function D.ApplyStats(c,b,old,new,overrides)
  local t,bt=c.talents,b.talents
  if overrides.intellect==nil then c.intellect=b.intellect/(1+.02*rank(bt,'heart'))*(1+.02*rank(t,'heart')) end
  if overrides.spirit==nil then
    local lm=1+.05*rank(bt,'livingSpirit')
    local nm=1+.05*rank(t,'livingSpirit')
    local idol=1+((c.relic or {}).spiritMultiplier or 0)
    c.spirit=(b.spirit/lm/idol+new.spirit-old.spirit)*nm*idol
  end
  local instinct={[0]=0,.12,.25}
  c.power=b.power+new.hp-old.hp+c.intellect*(instinct[rank(t,'instinct')] or 0)-b.intellect*(instinct[rank(bt,'instinct')] or 0)
  c.rawCrit=b.crit
  c.holyCritDelta=2*(rank(t,'majesty')-rank(bt,'majesty'))+(new.spellCrit or 0)-(old.spellCrit or 0)
  c.holyCritResolved='included'; c.holyCritReason="Nature's Majesty / gear: effective client stats"
  c.crit=b.crit+c.holyCritDelta+(c.intellect-b.intellect)/at(D.critInt,c.level)
  if overrides.haste==nil then c.haste=b.haste+(new.haste or 0)-(old.haste or 0) end
  if overrides.level~=nil then c.baseMana=at(D.baseMana,c.level) end
end
function D.ApplyRegen(c,b,old,new)
  local oldF,newF=frac(b.talents,old),frac(c.talents,new)
  -- Derive spirit-based and unconditional components from the API's two rates.
  -- Innervate temporarily makes the rates equal; there is no clean decomposition.
  if b.liveInnervate or not S.Number(b.regen) or not S.Number(b.castingRegen) then
    c.spiritRegen=nil; return
  end
  local spirit=math.max(0,(b.regen-b.castingRegen)/(1-oldF))
  local static=b.regen-spirit+new.mp5-old.mp5
  if b.spirit>0 then spirit=spirit*c.spirit/b.spirit end
  c.spiritRegen=spirit
  c.regen=static+spirit; c.castingRegen=static+spirit*newF
end
local function components(s,c,directOnly,rejuvTarget)
  local t,e,rel=c.talents,c.setEffects or {},c.relic or {}
  local g=growth(s,c.level)
  local penalty=S.Downrank(math.max(c.level,s.level),s.level)
  local gift=s.key=='tranq' and 1 or 1+.02*rank(t,'gift')
  local periodic=gift*(1+.02*rank(t,'genesis'))
  if s.key=='rejuv' then periodic=periodic*(1+.05*rank(t,'improvedRejuv')) end
  local directCoef,hotCoef,min,max,hot,base,first,last=0,0,0,0,0,0,nil,nil
  local ticks=s.ticks or 0
  local duration=s.duration or 0
  if s.key=='rejuv' then ticks=ticks+rank(t,'splendor')+(e.rejuvTicks or 0); duration=ticks*3
  elseif s.key=='regrowth' then ticks=ticks+2*rank(t,'splendor'); duration=ticks*3 end
  if s.kind=='direct' or s.kind=='hybrid' then
    directCoef=s.coefficient
    local mult=gift
    if s.key=='regrowth' and rejuvTarget then mult=mult*(1+(rel.regrowthRejuv or 0)) end
    min=(s.min+g+directCoef*penalty*c.power)*mult
    max=(s.max+g+directCoef*penalty*c.power)*mult
    base=(s.min+s.max)/2+g
  end
  if ticks>0 and not directOnly and s.kind~='resource' then
    local perBase=s.key=='regrowth' and s.hotBase/s.ticks or (s.min+g)/s.ticks
    hotCoef=s.tickCoefficient*ticks
    local perPower=s.tickCoefficient*penalty*c.power
    hot=(perBase+perPower)*ticks*periodic
    base=base+perBase*ticks
    first=(perBase+perPower)*periodic; last=first
    if s.key=='wildgrowth' then
      first=(perBase*(1+3/7)+perPower)*periodic
      last=(perBase*(1-3/7)+perPower)*periodic
    end
  elseif directOnly then ticks=0; duration=0 end
  local crit=S.Clamp(c.crit+(s.key=='regrowth' and 10*rank(t,'improvedRegrowth') or 0),0,100)/100
  local bloom=0
  if not directOnly and rank(t,'bloom')>0 and (s.key=='rejuv' or s.key=='regrowth') then
    bloom=c.spirit*(1+.5*S.Clamp(c.crit,0,100)/100)
  end
  local factor=1+.5*crit
  return {direct=(min+max)/2*factor,hot=hot*factor,bloom=bloom,normalDirect=(min+max)/2,normalHot=hot,
    min=min+hot,max=max+hot,base=base,coef=directCoef+hotCoef,penalty=penalty,growth=g,ticks=ticks,duration=duration,
    crit=crit,first=first and first*factor,last=last and last*factor}
end
function D.Calculate(s,c,targets,condition,source)
  targets=math.max(1,math.min(targets or 1,s.maxTargets or 1))
  condition=condition or false
  local t,e,rel,k=c.talents,c.setEffects or {},c.relic or {},c.conditions or {}
  local res=s.kind=='resource'; local swift=s.key=='swiftmend'
  local directOnly=condition and k.regrowthDirect and s.key=='regrowth' and s.rank<9
  local rejuvTarget=condition and k.druidRejuv and s.key=='regrowth' and (rel.regrowthRejuv or 0)>0
  local a=components(s,c,directOnly,rejuvTarget)
  local variant,group,compareRank,eligibleRow=nil,nil,nil,eligible(s,c)
  local cd=s.cooldown or 0
  local cooldown2HoTs,cooldown3HoTs
  if swift then
    if not source then
      for _,v in ipairs(D.spells) do if v.key=='rejuv' and (not source or eligible(v,c)) then source=v end end
    end
    local h=components(source,c,false,false)
    -- Not a second HoT: use the uncritted total of the existing HoT, with
    -- its modifiers already applied. Swiftmend independently rolls a crit.
    a.direct=h.normalHot*(1+.5*S.Clamp(c.crit,0,100)/100)
    a.hot=0; a.bloom=0; a.normalDirect=h.normalHot; a.normalHot=0
    a.min=h.normalHot; a.max=h.normalHot; a.base=h.base; a.coef=h.coef
    if source.key=='regrowth' then a.coef=source.tickCoefficient*h.ticks; a.base=source.hotBase/source.ticks*h.ticks end
    a.penalty=h.penalty; a.crit=S.Clamp(c.crit,0,100)/100
    a.ticks=0; a.duration=0; a.first=nil; a.last=nil
    variant=S.SpellRank(source)
    group=s.key..':'..source.key; compareRank=source.rank
    eligibleRow=eligibleRow and eligible(source,c)
    cd=math.max(0,cd-(e.swiftCD or 0)-(rel.swiftCD or 0))
    if (rel.swiftPerHot or 0)>0 then
      -- Every source row represents one existing HoT; other owned HoTs are
      -- target-dependent and shown separately rather than assumed active.
      cooldown2HoTs=math.max(0,cd-2*rel.swiftPerHot)
      if rank(t,'wildgrowth')>0 then cooldown3HoTs=math.max(0,cd-3*rel.swiftPerHot) end
      cd=math.max(0,cd-rel.swiftPerHot)
    end
  elseif s.key=='tranq' then cd=cd*(1-.3*rank(t,'improvedTranq'))*(1-(e.tranqCD or 0)) end
  local cost=s.manaPct and s.manaPct*(c.baseMana and c.baseMana>0 and c.baseMana or at(D.baseMana,c.level)) or s.mana
  if s.key=='ht' or s.key=='tranq' then cost=cost*(1-.02*rank(t,'tranquil')) end
  if s.key=='ht' or s.key=='tranq' or s.key=='rejuv' or s.key=='regrowth' then cost=cost*(1-(e.healCost or 0)) end
  local cast=s.cast
  if s.key=='ht' or s.key=='wildgrowth' then cast=cast-.1*rank(t,'naturalist') end
  if s.key=='ht' then cast=cast-(rel.htCast or 0) end
  if s.key=='regrowth' then cast=cast-(e.regrowthCast or 0) end
  if s.key=='tranq' then cast=s.duration end
  local haste=1+c.haste/100
  cast=math.max(0,cast)/haste
  local api=c.api and c.api[s.id]; local costSource,castSource='model','model'
  local useCost=c.useAPICost; if useCost==nil then useCost=c.useAPI end
  local useTiming=c.useAPITiming; if useTiming==nil then useTiming=c.useAPI end
  if api and useCost and S.Number(api.cost) and api.cost>0 and not c.liveFreeCast then cost=api.cost; costSource='client' end
  if api and useTiming and S.Number(api.cast) and api.cast>0 and s.cast>0 and not c.liveInstantCast then cast=api.cast; castSource='client' end
  local grace=condition and k.naturegrace and rank(t,'grace')>0 and not c.liveNatureGrace
  if grace then cast=cast/1.1; haste=haste*1.1; castSource='Nature\'s Grace' end
  local instant=s.cast>0 and (c.liveInstantCast or (condition and k.swiftness and rank(t,'swiftness')>0))
  if instant then cast=0; castSource='Nature\'s Swiftness' end
  if s.key=='tranq' then a.duration=cast end
  cost=math.max(0,math.ceil(cost-.5-1e-8))
  local free=not res and (c.liveFreeCast or (condition and k.clearcast and c.omen))
  if free then cost=0; costSource='Clearcasting' end
  local refund=0
  if s.key=='ht' then
    refund=math.min(cost,(rel.htRefund or 0)+cost*(e.htCritRefund or 0)*a.crit)
  end
  -- Forever proc measurements: Nature's Bounty, shared Wildheart/Feralheart
  -- effect, 1 PPM priced on cast duration, minimum 1.5 sec, paid casts.
  -- https://github.com/wowsims/forever/issues/964 (EV-0144)
  local bounty=(e.natureBounty or 0)>0 and 200*math.max(1.5,cast)/60 or 0
  -- Devout's five-piece proc is a separate per-cast expectation, not PPM.
  local proc=not res and cost>0 and math.min(math.max(0,cost-refund),bounty+(e.proc or c.manaProc or 0)) or 0
  local net=math.max(0,cost-refund-proc)
  local gcd=math.max(1,1.5/haste*(grace and .99 or 1)); local occupied=math.max(gcd,cast)
  local amount=res and 0 or (a.direct+a.hot+a.bloom)*targets
  local delivered=s.key=='tranq' and cast or (a.duration>0 and cast+a.duration or occupied)
  local manaGain,resourceNote
  if res then
    local spirit=c.spiritRegen
    if spirit~=nil then
      -- Innervate modifies spirit regeneration, not flat MP5.
      local factor=condition and k.dreamstate and .2*rank(t,'dreamstate') or 1
      manaGain=math.max(0,spirit*5*(s.duration/5)*factor)
    end
    resourceNote=S.L('Estimated gross spirit-based mana regenerated over 20 sec; excludes passive MP5 and mana cost. Actual benefit depends on casting, remaining mana and target. ')..(manaGain==nil and S.L('Clean mana regeneration snapshot unavailable.') or '')
  end
  local category=res and 'resource' or swift and 'dependent' or s.kind=='channel' and 'channel' or s.kind=='hot' and 'hot' or s.kind=='hybrid' and 'hybrid' or 'direct'
  local casts=net>0 and math.floor(c.mana/net) or nil
  local out={spell=s,id=s.id..':'..targets..':'..tostring(condition)..(source and ':'..source.id or ''),name=s.name,rank=s.rank,
    targets=targets,condition=condition,eligible=eligibleRow,amount=amount,heal=amount,absorption=0,binding=0,aegis=0,
    base=a.base,min=a.min,max=a.max,normal=(a.normalDirect+a.normalHot)*targets,crit=res and 0 or a.crit,
    coefficient=a.coef,penalty=a.penalty,effectiveCoefficient=a.coef*a.penalty,bonus=a.coef*a.penalty*c.power,modifier=1,growth=a.growth,
    cost=cost,costSource=costSource,castSource=castSource,net=net,refund=refund,proc=proc,cast=cast,gcd=gcd,occupied=occupied,cooldown=cd,
    hps=res and 0 or amount/occupied,hpm=not res and net>0 and amount/net or nil,mps=net/occupied,casts=not res and casts or nil,
    poolHealing=not res and casts and casts*amount or nil,delivery=not res and not swift and amount/math.max(.01,delivered) or nil,
    cooldown2HoTs=cooldown2HoTs,cooldown3HoTs=cooldown3HoTs,
    cooldownHPS=not res and amount/math.max(occupied,cd) or nil,tick=a.ticks>0 and a.hot/a.ticks or nil,perTarget=amount/targets,
    manaGain=manaGain,duration=res and s.duration or (a.duration>0 and a.duration or nil),ticks=a.ticks>0 and a.ticks or nil,
    category=category,separate=s.key=='tranq',standard=not condition and eligibleRow and not res and not swift and net>0 and not free and not instant,
    directHeal=not res and a.direct*targets or nil,periodicHeal=not res and a.hot*targets or nil,bloomHeal=not res and a.bloom*targets or nil,
    firstTick=a.first,lastTick=a.last,variant=variant,rankGroup=group,comparisonRank=compareRank,sourceSpell=source}
  if swift then out.effectNote='Requires the indicated existing HoT; no consumption. If both are present the larger uncritted full HoT is used. Previous HoT cost and healing are not counted again. Excluded from unconditional rankings.'
  elseif res then out.effectNote=resourceNote
  elseif s.key=='tranq' then out.effectNote='Full uninterrupted channel on your party; compare in Channel analysis. Genesis only; channel haste is modeled.'
  elseif s.key=='wildgrowth' then out.effectNote='Target party; seven decaying base ticks with constant healing-power contribution. Full targets and duration.'
  elseif directOnly then out.effectNote='Lower rank direct heal only: higher rank Regrowth HoT remains. No new ticks or Bloom.'
  elseif a.ticks>0 then out.effectNote='Full-duration potential. Bloom requires natural expiry; refreshing does not trigger it; dispel produces half the Bloom heal. HPS is per occupied cast second, not single-target delivery rate.' end
  return out
end
function D.Rows(c,view)
  local rows={}; local k=c.conditions or {}; local t=c.talents
  local function add(s,n,source)
    local r=D.Calculate(s,c,n,false,source); rows[#rows+1]=r
    if c.settings.conditional and ((k.swiftness and s.cast>0 and rank(t,'swiftness')>0 and not c.liveInstantCast)
      or (k.clearcast and c.omen and s.kind~='resource' and not c.liveFreeCast)
      or (k.naturegrace and rank(t,'grace')>0 and not c.liveNatureGrace and s.kind~='resource')
      or (k.druidRejuv and s.key=='regrowth' and ((c.relic or {}).regrowthRejuv or 0)>0)
      or (k.regrowthDirect and s.key=='regrowth') or (k.dreamstate and s.key=='innervate' and rank(t,'dreamstate')>0)) then
      local x=D.Calculate(s,c,n,true,source)
      if x.amount~=r.amount or x.net~=r.net or x.occupied~=r.occupied or x.manaGain~=r.manaGain then rows[#rows+1]=x end
    end
  end
  for _,s in ipairs(D.spells) do
    if (view=='multi' and s.multi) or (view=='single' and not s.multi) then
      if s.key=='swiftmend' then for _,src in ipairs(D.spells) do if src.key=='rejuv' or src.key=='regrowth' then add(s,1,src) end end
      else for n=1,s.maxTargets or 1 do add(s,n) end end
    end
  end
  return rows
end

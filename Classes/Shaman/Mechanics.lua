local _, S=...
local H=S.Shaman
local function rank(t,k) return t[k] or 0 end
local function effects(c) return c.setEffects or {} end
local function relic(c) return c.relic or {} end
local function round(v) return math.max(0,math.ceil(v-.5-1e-8)) end
local function costModel(s,c,new)
  local t=c.talents; local e=effects(c); local r=relic(c)
  if s.totem then return s.mana*(1-.05*rank(t,'totemic'))*(1-(r.totemCost or 0))*(1-(e.totemCost or 0)) end
  if s.kind=='resource' then return s.mana end
  return s.mana*(1-(new and .02 or .01)*rank(t,'tidalFocus'))*(1-(s.key=='hw' and (r.hwCost or 0) or s.key=='riptide' and (r.riptideCost or 0) or 0))
end
local function castModel(s,c,new)
  local t=c.talents; local cast=s.cast
  if s.key=='hw' then cast=cast-.1*rank(t,'improvedHW') end
  if new and (s.key=='hw' or s.key=='chain') then cast=cast-.1*rank(t,'purification') end
  if s.key=='chain' then cast=cast-(effects(c).chainCast or 0) end
  return math.max(0,cast)/(1+c.haste/100)
end
function H.DetectTuning(c)
  local old,new=0,0
  for _,s in ipairs(H.spells) do
    local a=c.api[s.id]
    if a and c.known[s.id] and not s.totem and s.kind~='resource' then
      if S.Number(a.cost) and a.cost>0 then
        local x,y=costModel(s,c,false),costModel(s,c,true)
        if math.abs(x-y)>2 then
          if math.abs(a.cost-x)<=1 then old=old+1 elseif math.abs(a.cost-y)<=1 then new=new+1 end
        end
      end
      if S.Number(a.cast) and a.cast>0 and (s.key=='hw' or s.key=='chain') and not c.liveInstantCast then
        local x,y=castModel(s,c,false),castModel(s,c,true)
        if math.abs(x-y)>.08 then
          if math.abs(a.cast-x)<.035 then old=old+1 elseif math.abs(a.cast-y)<.035 then new=new+1 end
        end
      end
    end
  end
  if new>0 and old==0 then return true,S.T('Live Tidal Focus / Purification evidence (%d matches)',new) end
  if old>0 and new==0 then return false,S.T('Live Tidal Focus / Purification evidence (%d pre-maintenance matches)',old) end
  -- A cooldown description is not sufficient evidence for server changes; no date guess.
  return false,old+new>0 and 'Conflicting live tuning signals; pre-maintenance model' or 'No decisive tuning signal; pre-maintenance model'
end
function H.Calculate(s,c,targets,condition)
  targets=math.max(1,math.min(targets or 1,s.maxTargets or 1)); condition=condition or false
  local t=c.talents; local e=effects(c); local r=relic(c); local k=c.conditions or {}; local new=c.shamanTuning
  local lvl=math.max(c.level,s.level); local penalty=S.Downrank(lvl,s.level)
  local growth=s.growth*S.Clamp((lvl-s.level)/s.growthLevels,0,1)
  local lo,hi=s.min+growth,s.max+growth; local coefficient=s.coefficient
  local ticks=s.ticks; local duration=s.duration; local cd=s.cooldown or 0; local resource=s.kind=='resource'; local totem=s.kind=='totem'
  if s.key=='riptide' then
    if new then lo=lo*6/5; hi=hi*6/5; ticks=6; coefficient=1.2; cd=8 end
    cd=math.max(0,cd-(e.riptideCD or 0))
  end
  if totem then lo=lo*ticks; hi=hi*ticks; coefficient=coefficient*ticks end
  if resource then coefficient=0 end
  local coeff=coefficient*penalty; local hp=c.power
  local mult=resource and 1 or (1+.02*rank(t,'purification'))
  if s.key=='hw' then mult=mult*(1+(({[0]=0,.08,.17,.25})[rank(t,'healingWay')] or 0)) end
  if totem then mult=(1+.1*rank(t,'restorative')) end -- Guardian scaling; Purification interaction unverified.
  local riptideBonus=condition and k.riptide and s.key=='chain' and rank(t,'riptide')>0
  if riptideBonus then mult=mult*(1+(new and .50 or .25)+(e.riptideBonus or 0)) end
  local crit=(resource or totem) and 0 or S.Clamp(c.crit+(s.key=='lhw' and (r.lhwCrit or 0) or 0),0,100)/100
  local extra=s.key=='lhw' and (r.lhwHeal or 0) or 0
  local base=(lo+hi)/2; local normal=(base+coeff*(hp+extra))*mult; local expected=normal*(1+.5*crit)
  local jumps={}; local weight=1
  if s.kind=='chain' then weight=0; for i=1,targets do local factor=.5^(i-1); jumps[i]=expected*factor; weight=weight+factor end elseif totem then weight=targets end
  local heal=resource and 0 or expected*weight; local manaGain,resourceTick,partyMana
  if resource then
    if s.key=='water' then ticks=ticks+(r.waterCharges or 0); resourceTick=.02*c.mana; manaGain=resourceTick*ticks
    elseif s.key=='spring' then resourceTick=base*(1+.05*rank(t,'restorative'))*(1+(e.springBonus or 0)); manaGain=resourceTick*ticks; partyMana=manaGain*5
    elseif s.key=='tide' then resourceTick=base*(new and 1.25 or 1); manaGain=resourceTick*ticks; partyMana=manaGain*5 end
  end
  local cost=costModel(s,c,new); local cast=castModel(s,c,new); local costSource,castSource='model','model'; local api=c.api and c.api[s.id]
  local useCost=c.useAPICost; if useCost==nil then useCost=c.useAPI end
  local useTiming=c.useAPITiming; if useTiming==nil then useTiming=c.useAPI end
  if api and useCost and S.Number(api.cost) and (api.cost>0 or s.mana==0) then cost=api.cost; costSource='client' end
  if api and useTiming and S.Number(api.cast) and api.cast>0 and s.cast>0 and not c.liveInstantCast then cast=api.cast; castSource='client' end
  if s.cast>0 and (c.liveInstantCast or (condition and k.swiftness and rank(t,'swiftness')>0)) then cast=0; castSource='Nature\'s Swiftness' end
  cost=round(cost); local gcd=math.max(1,1.5/(1+c.haste/100)); local occupied=math.max(gcd,cast); local refund=s.key=='lhw' and math.min(cost,r.lhwRefund or 0) or 0; local net=cost-refund
  local eligible=c.known[s.id]; if eligible==nil then eligible=s.level<=c.level and (not s.talent or rank(t,s.talent)>0) end
  if s.talent and rank(t,s.talent)==0 then eligible=false end
  if s.talent and c.talentOverrides and c.talentOverrides[s.talent] and rank(t,s.talent)>0 then eligible=s.level<=c.level end
  if s.level>c.level then eligible=false end
  local casts=net>0 and math.floor(c.mana/net) or nil
  local category=resource and 'resource' or totem and 'totem' or s.kind=='chain' and 'chain' or s.kind=='hot' and 'hot' or 'direct'
  local delivery=not resource and heal/math.max(.01,duration or occupied) or nil
  local out={spell=s,id=s.id..':'..targets..':'..tostring(condition),name=s.name,rank=s.rank,targets=targets,condition=condition,eligible=eligible,amount=heal,heal=heal,absorption=0,binding=0,aegis=0,base=base,min=(lo+coeff*(hp+extra))*mult,max=(hi+coeff*(hp+extra))*mult,normal=resource and 0 or normal*weight,crit=crit,coefficient=coefficient,penalty=penalty,effectiveCoefficient=coeff,bonus=coeff*(hp+extra),modifier=mult,growth=growth,cost=cost,costSource=costSource,castSource=castSource,net=net,refund=refund,proc=0,cast=cast,gcd=gcd,occupied=occupied,cooldown=cd,hps=heal/occupied,hpm=not resource and net>0 and heal/net or nil,mps=net/occupied,casts=not resource and casts or nil,poolHealing=not resource and casts and casts*heal or nil,delivery=delivery,cooldownHPS=not resource and heal/math.max(occupied,cd,totem and duration or 0) or nil,tick=not resource and ticks and expected/ticks or nil,perTarget=resource and 0 or expected,manaGain=manaGain,resourceTick=resourceTick,partyMana=partyMana,duration=duration,ticks=ticks,jumpHeals=jumps,category=category,separate=totem,standard=not condition and eligible and not resource and net>0 and not (c.liveInstantCast and s.cast>0)}
  if totem then out.effectNote='Full five-minute potential, not burst healing. Compare totems separately; the per-tick coefficient and guardian modifiers are estimates.'
  elseif s.key=='water' then out.effectNote='Potential charge returns (including equipped relic), not guaranteed per cast. No crit-trigger refund is included in heal HPM.'
  elseif s.key=='spring' or s.key=='tide' then out.effectNote='Gross return per recipient, before casting cost; party maximum assumes five eligible recipients in range for every pulse.'
  elseif s.kind=='chain' then out.effectNote='Each jump heals 50% of the previous jump. Riptide on the primary target is a separate conditional result.' end
  return out
end
function H.Rows(c,view)
  local rows={}; local k=c.conditions or {}
  for _,s in ipairs(H.spells) do
    if (view=='multi' and s.multi) or (view=='single' and not s.multi) then
      for n=1,s.maxTargets or 1 do
        local r=H.Calculate(s,c,n,false); rows[#rows+1]=r
        if c.settings.conditional and ((k.riptide and s.key=='chain' and rank(c.talents,'riptide')>0) or (k.swiftness and s.cast>0 and rank(c.talents,'swiftness')>0 and not c.liveInstantCast)) then
          local a=H.Calculate(s,c,n,true); if a.amount~=r.amount or a.cast~=r.cast then rows[#rows+1]=a end
        end
      end
    end
  end
  return rows
end

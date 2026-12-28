local _, S=...
local P=S.Paladin
local function rank(t,k) return (t or {})[k] or 0 end
local function round(x) return math.max(0,math.ceil(x-.5-1e-8)) end
local function level(c) return S.Clamp(math.floor(c.level),1,60) end
local function manaBase(c) return S.Number(c.baseMana) and c.baseMana>0 and c.baseMana or P.baseMana[level(c)] end
local function manaInt(x) return math.min(20,x)+15*math.max(0,x-20) end
local function spiritMP5(x) return math.min(1.25*x,31.25+.625*x) end
function P.ApplyStats(c,b,old,new,overrides)
  if overrides.intellect==nil then c.intellect=b.intellect/(1+.02*rank(b.talents,'intellect'))*(1+.02*rank(c.talents,'intellect')) end
  c.baseMana=overrides.level and P.baseMana[level(c)] or manaBase(b)
  c.power=b.power+new.hp-old.hp
  if overrides.haste==nil then c.haste=((1+b.haste/100)/(1+(old.hastePct or 0)/100)*(1+(new.hastePct or 0)/100)-1)*100 end
  c.rawCrit=b.crit; c.holyCritDelta=2*(rank(c.talents,'conviction')-rank(b.talents,'conviction'))+(new.spellCrit or 0)-(old.spellCrit or 0)
  c.holyCritResolved='included'; c.holyCritReason='Conviction: effective client stats'
  c.crit=b.crit+c.holyCritDelta+(c.intellect-b.intellect)/P.critInt[level(c)]
end
function P.Mana(c,b)
  return math.max(0,b.mana+manaInt(c.intellect)-manaInt(b.intellect)+manaBase(c)-manaBase(b))
end
function P.ApplyRegen(c,b,old,new)
  local base=spiritMP5(b.spirit); local current=spiritMP5(c.spirit)
  local f0=base>0 and S.Clamp(1-((b.regen or 0)-(b.castingRegen or 0))/base,0,1) or .15*rank(b.talents,'reverence')
  local f=S.Clamp(f0+.15*(rank(c.talents,'reverence')-rank(b.talents,'reverence')),0,1)
  c.regen=math.max(0,(b.regen or 0)+current-base+new.mp5-old.mp5)
  c.castingRegen=math.max(0,(b.castingRegen or 0)+current*f-base*f0+new.mp5-old.mp5)
end
local function known(s,c)
  local k=c.known[s.id]
  if k==nil then k=s.level<=c.level end
  if s.talent then
    if rank(c.talents,s.talent)==0 then return false end
    if (c.talentOverrides or {})[s.talent] then k=true end
  end
  return k and s.level<=c.level
end
local function baseCost(s,c)
  if s.key=='judgement' then return manaBase(c)*.06 end
  if s.key=='cleanse' then return manaBase(c)*.08 end
  if s.key=='loh' then return c.mana end
  return s.mana
end
local function spellCost(s,c)
  local cost=baseCost(s,c)
  if s.key~='loh' and s.cast==0 then cost=cost*(1-.02*rank(c.talents,'benediction')) end
  if s.key=='hl' then cost=cost*(1-((c.relic or {}).hlCost or 0)) end
  if s.key=='cleanse' then cost=cost*(1-.10*rank(c.talents,'purifying')) end
  return round(cost)
end
local function cost(s,c)
  local a=(c.api or {})[s.id]
  local use=c.useAPICost; if use==nil then use=c.useAPI end
  if s.key~='loh' and use and a and S.Number(a.cost) and a.cost>0 then return a.cost,'client' end
  return spellCost(s,c),'model'
end
local function lowestShock(c)
  local first
  for _,s in ipairs(P.spells) do
    if s.key=='shock' then first=first or s; if known(s,c) then return s,true end end
  end
  return first,false
end
function P.Calculate(s,c,targets,condition)
  targets=math.max(1,math.min(targets or 1,s.maxTargets or 1)); condition=condition or false
  local t=c.talents or {}; local r=c.relic or {}; local e=c.setEffects or {}; local k=c.conditions or {}
  local hl,fol,shock,vigil=s.key=='hl',s.key=='fol',s.key=='shock',s.key=='vigil'
  local regular=hl or fol or shock
  local oath=condition and k.oath and rank(t,'oath')>0 and regular
  local favor=regular and (c.liveDivineFavor or (condition and k.favor and rank(t,'favor')>0))
  local infused=hl and (c.liveHolyInfusion or (condition and k.holyInfusion and rank(t,'holyInfusion')>0))
  local afterShock=hl and condition and k.libramShock and (r.hlAfterShock or 0)>0
  local lvl=math.max(c.level,s.level); local penalty=S.Downrank(lvl,s.level)
  local growth=s.growth*S.Clamp((lvl-s.level)/s.growthLevels,0,1)
  local lo,hi=s.min+growth,s.max+growth; local coefficient=s.coefficient
  local bonus=coefficient*penalty*c.power; local oathBonus=oath and (fol and 350 or 600)*math.min(60,lvl)/60 or 0
  local itemBonus=fol and (r.folHeal or 0) or 0
  local mult=regular and (1+.04*rank(t,'healingLight')) or 1
  local crit=regular or vigil
  crit=crit and S.Clamp(c.crit+(fol and ((c.itemEffects or {}).folCrit or 0) or 0)+(shock and ((r.shockCrit or 0)+(not oath and 15*rank(t,'boundless') or 0)) or 0),0,100)/100 or 0
  if favor then crit=1 end
  local critMult=(regular or vigil) and (1.5+.05*rank(t,'holyPower')) or 1
  local min,max=(lo+bonus+oathBonus+itemBonus)*mult,(hi+bonus+oathBonus+itemBonus)*mult
  local normal=(min+max)/2; local expected=normal*(1+(critMult-1)*crit)
  local heal,absorb=expected*targets,0
  local cd=s.cooldown or 0; local duration=s.duration
  local paid,costSource=cost(s,c); local activationCost,triggerSpell,vigilCost,triggerKnown
  local castSource='model'; local haste=1+c.haste/100; local gcd=math.max(1,1.5/haste)
  local baseCast=s.cast-(hl and (e.hlCast or 0) or 0)
  local cast=math.max(0,baseCast)/haste
  local useTiming=c.useAPITiming; if useTiming==nil then useTiming=c.useAPI end
  local api=(c.api or {})[s.id]
  if useTiming and api and S.Number(api.cast) and api.cast>0 and s.cast>0 and not (hl and c.liveHolyInfusion) then cast=api.cast; castSource='client' end
  if infused then
    cast=math.max(0,cast-.5*rank(t,'holyInfusion')/haste)
    castSource='Infusion of Light'
  end
  if afterShock then cast=math.max(0,cast-r.hlAfterShock/haste); castSource='model' end
  local occupied=math.max(gcd,cast)
  local eligible=known(s,c)
  if shock then cd=math.max(0,cd-(e.shockCD or 0)) end
  if vigil then
    triggerSpell,triggerKnown=lowestShock(c)
    activationCost=cost(triggerSpell,c); vigilCost=paid; paid=paid+activationCost
    occupied=occupied+gcd; eligible=eligible and triggerKnown
  end
  if favor and not c.liveDivineFavor then
    activationCost=round(manaBase(c)*.04*(1-.02*rank(t,'benediction')))
    paid=paid+activationCost
  end
  local proc=0
  if regular or vigil then proc=e.healProc or 0 end
  local refund=0
  if regular or vigil then
    local chance=crit*.2*rank(t,'illumination')
    -- Vigil may crit on several targets: conservative one refund per cast.
    refund=baseCost(s,c)*.70*(vigil and (1-(1-chance)^targets) or chance)
  end
  local illuminationRefund=refund
  local note; local recipientMana,judgementHeal,manaGain,resourceTick,judgementMana,sanctifiedRefund
  if s.key=='loh' or s.key=='bulwark' then
    normal=c.health or 0; min,max=normal,normal; expected=normal
    heal=s.key=='loh' and normal or 0; absorb=s.key=='bulwark' and normal or 0
    if s.key=='loh' then
      recipientMana=({0,250,550})[s.rank]; cd=math.max(0,cd-(e.lohCD or 0))
      note='Lay on Hands uses your maximum health and all remaining mana. The calculation assumes a full mana pool; recipient mana is shown separately.'
    else
      cd=math.max(0,cd-30*rank(t,'sacredDuty')); gcd=0; occupied=0
      note='Templar’s Bulwark absorbs up to your maximum health on yourself. No healing throughput or mana-efficiency ranking is assigned to this off-GCD emergency ability.'
    end
  elseif s.key=='seal' then
    judgementHeal=({25,34,49,61})[s.rank]+(e.judgementHeal or 0); duration=duration+(r.sealDuration or 0)
    note='One successful Seal of Light melee proc on yourself. Judgement healing is shown per eligible attack; neither trigger frequency nor sustained healing is assumed.'
  elseif s.key=='wisdom' or s.key=='greaterWisdom' then
    resourceTick=s.min; manaGain=resourceTick*s.ticks; heal=0; expected=0
    note='Mana restored per recipient over the full one-hour blessing. Actual mana gain depends on missing mana; the effect is not added again to the detected mana regeneration.'
  elseif s.key=='sealWisdom' then
    manaGain=s.min; judgementMana=({33,46,59})[s.rank]; heal=0; expected=0; duration=duration+(r.sealDuration or 0)
    note='Mana per successful melee proc, not total mana over the seal. Judgement mana is shown per eligible attack or spell. No proc rate is assumed.'
  elseif s.key=='cleanse' then
    eligible=eligible and (e.cleanseHeal or 0)>0; heal=e.cleanseHeal or 0; expected=heal; normal=heal; min,max=heal,heal
    note='Redemption eight-piece healing effect on Cleanse. Only modeled with that set bonus and not ranked as an ordinary heal.'
  elseif s.key=='judgement' then
    eligible=eligible and r.judgementHeal==true; cd=math.max(0,cd-rank(t,'improvedJudgement')); proc=e.judgementRefund or 0
    -- Only actual recognized active seals provide a reliable specific cost.
    for _,seal in ipairs(P.spells) do
      if (seal.key=='seal' or seal.key=='sealWisdom') and seal.id==c.activeSealID then
        local n=rank(t,'sanctified')
        sanctifiedRefund=cost(seal,c)*({0,.33,.66,1})[n+1]*(.20*n)
        refund=refund+sanctifiedRefund
        break
      end
    end
    note='Libram of Divinity healing only, with an active seal. Assumes the listed injured party members are in range; only recognized active seals contribute Sanctified Judgement refunds. Melee-trigger healing is not included.'
  elseif vigil then
    note='Light’s Vigil requires Holy Shock. Total mana and occupied time include the lowest available Holy Shock rank; the trigger does not add a separate heal. Illumination is estimated with at most one refund per Vigil.'
  elseif regular then
    note='Oath of Light heals only the marked target; Boundless Light instead increases Holy Shock crit on an unmarked ally. Infusion and Divine Favor are temporary conditions, not permanent ordinary-cast bonuses.'
  end
  local amount=heal+absorb; local net=math.max(0,paid-refund-proc)
  local unranked=s.key=='loh' or s.key=='bulwark' or s.key=='seal' or s.kind=='resource' or s.key=='cleanse'
  local hps=not unranked and amount/math.max(.01,occupied) or nil
  local hpm=not unranked and net>0 and amount/net or nil
  local casts=not unranked and net>0 and math.floor(c.mana/net) or nil
  return {spell=s,id=s.id..':'..targets..':'..tostring(condition),name=s.name,rank=s.rank,targets=targets,condition=condition,eligible=eligible,amount=amount,heal=heal,absorption=absorb,binding=0,aegis=0,base=(lo+hi)/2,min=min,max=max,normal=normal*targets,crit=crit,critMultiplier=critMult,coefficient=coefficient,penalty=penalty,effectiveCoefficient=coefficient*penalty,bonus=bonus,modifier=mult,growth=growth,cost=paid,costSource=costSource,castSource=castSource,net=net,refund=refund,illuminationRefund=illuminationRefund,sanctifiedRefund=sanctifiedRefund,proc=proc,cast=cast,gcd=gcd,occupied=occupied,cooldown=cd,hps=hps,hpm=hpm,mps=not unranked and net/math.max(.01,occupied) or nil,casts=casts,poolHealing=casts and casts*amount or nil,delivery=hps,cooldownHPS=not unranked and amount/math.max(.01,cd,occupied) or nil,perTarget=expected,duration=duration,category=targets>1 and 'multi' or s.kind=='absorb' and 'absorb' or 'direct',standard=not condition and eligible and not unranked and net>0 and not favor and not infused,effectNote=note,activationCost=activationCost,vigilCost=vigilCost,triggerSpell=triggerSpell,oathBonus=oathBonus,itemBonus=itemBonus,recipientMana=recipientMana,judgementHeal=judgementHeal,judgementMana=judgementMana,manaGain=manaGain,resourceTick=resourceTick,ticks=s.ticks,noTime=unranked or vigil or favor or infused}
end
function P.Rows(c,view)
  local rows={}
  for _,s in ipairs(P.spells) do
    if (not s.relicOnly or (c.relic or {}).judgementHeal) and (not s.setOnly or ((c.setEffects or {}).cleanseHeal or 0)>0) then
      for _,n in ipairs(S.TargetCounts(s,view)) do
        local row=P.Calculate(s,c,n,false); rows[#rows+1]=row
        if c.settings.conditional then
          local alt=P.Calculate(s,c,n,true)
          if math.abs(alt.amount-row.amount)>.001 or math.abs(alt.cast-row.cast)>.001 or math.abs(alt.net-row.net)>.001 then rows[#rows+1]=alt end
        end
      end
    end
  end
  return rows
end

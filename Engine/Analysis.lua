local _, S=...
-- Functional groups are deliberately independent of target count, rank,
-- talents, items, cast-time modifiers and the row's delivery classification.
-- Both analysis charts use these same class-specific spell assignments.
local groups={
  {'standard','Standard heals'}, {'fast','Fast heals'}, {'instant','Instant heals'},
  {'group','Group heals'}, {'hot','HoT'}, {'hybrid','Hybrid'}, {'channel','Channel'},
  {'bounce','Bounce'}, {'chain','Chain'}, {'absorb','Absorb'}, {'totem','Totems'},
  {'triggered','Triggered heals'},
}
local assignments={
  PRIEST={lesser='standard',heal='standard',greater='standard',flash='fast',binding='fast',
    prayer='group',nova='group',renew='hot',penance='channel',mending='bounce',shield='absorb'},
  SHAMAN={hw='standard',lhw='fast',riptide='hot',chain='chain',stream='totem'},
  DRUID={ht='standard',rejuv='hot',wildgrowth='hot',regrowth='hybrid',tranq='channel'},
  PALADIN={hl='standard',fol='fast',shock='instant',vigil='triggered',judgement='triggered'},
}
function S.AnalysisGroup(spell)
  -- Priest spell records predate the class field used by the other classes.
  return spell and (assignments[spell.class or 'PRIEST'] or {})[spell.key]
end
function S.AnalysisMatch(row,group)
  if not row.standard then return false end
  -- Preserve the ordinary All/table ranking: long-duration totems and
  -- Tranquility have their own analysis groups rather than competing here.
  if not group then return not row.separate end
  return S.AnalysisGroup(row.spell)==group
end
function S.AnalysisGroups(rows)
  local seen,result={},{}
  for _,row in ipairs(rows) do
    local key=S.AnalysisGroup(row.spell)
    if row.standard and key then seen[key]=true end
  end
  for _,def in ipairs(groups) do
    if seen[def[1]] then result[#result+1]={key=def[1],label=def[2]} end
  end
  return result
end
-- Different target scenarios with the same recipient count are not
-- interchangeable (for example 3 native recipients vs 2 + Oracle self heal).
function S.BreakpointScenarios(rows,group)
  local list,byKey={},{}
  for _,row in ipairs(rows) do if S.AnalysisMatch(row,group) then
    local key=S.ScenarioKey(row)
    if not byKey[key] then
      local scenario={key=key,targets=row.targets,selfMode=row.targetScenario and row.targetScenario.selfMode}
      byKey[key]=scenario; list[#list+1]=scenario
    end
  end end
  local order={base=1,extra=2,included=3}
  table.sort(list,function(a,b)
    if a.targets~=b.targets then return a.targets<b.targets end
    return (order[a.selfMode] or 1)<(order[b.selfMode] or 1)
  end)
  return list,byKey
end
function S.Frontier(rows,category)
  local f={}; local dom={}
  for _,a in ipairs(rows) do
    if S.AnalysisMatch(a,category) then
      local dominated=false
      for _,b in ipairs(rows) do
        if S.AnalysisMatch(b,category) and b~=a and b.hps>=a.hps-1e-8 and b.hpm>=a.hpm-1e-8 and (b.hps>a.hps+1e-8 or b.hpm>a.hpm+1e-8) then dominated=true; break end
      end
      dom[a.id]=dominated; if not dominated then f[#f+1]=a end
    end
  end
  table.sort(f,function(a,b) return a.hpm<b.hpm end); return f,dom
end
function S.Filter(rows,q)
  local maxrank={}
  for _,r in ipairs(rows) do
    local key=r.rankGroup or r.spell.key; local rank=r.comparisonRank or r.rank
    -- Select the highest rank among the rows that the availability filter allows.
    if not q.hideUnlearned or r.eligible then maxrank[key]=math.max(maxrank[key] or 0,rank) end
  end
  local out={}; local _,dom=S.Frontier(rows)
  for _,r in ipairs(rows) do
    local needle=q.search and S.Fold(q.search) or ''
    if (not q.hideUnlearned or r.eligible) and (not q.highest or (r.comparisonRank or r.rank)==maxrank[r.rankGroup or r.spell.key]) and (not q.hideDominated or not dom[r.id]) and (needle=='' or S.Fold(r.name..' R'..r.rank..' '..S.RowName(r)..' R'..r.rank..' '..(S.translations.deDE[r.name] or r.name)..' R'..r.rank..' '..r.rank..' '..(S.RowVariant(r) or '')):find(needle,1,true)) then out[#out+1]=r end
  end
  return out
end
function S.Sort(rows,q)
  table.sort(rows,function(a,b)
    local an,bn=S.Fold(S.RowName(a)),S.Fold(S.RowName(b))
    local av,bv=a[q.sort],b[q.sort]
    if q.sort=='name' then av,bv=an,bn end
    if av==nil or bv==nil then if av~=bv then return av~=nil end
    elseif av~=bv then if q.descending then return av>bv else return av<bv end end
    if a.name~=b.name then return a.name<b.name end
    if a.rank~=b.rank then return a.rank<b.rank end
    if a.targets~=b.targets then return a.targets<b.targets end
    if a.condition~=b.condition then return not a.condition end
    return tostring(a.id)<tostring(b.id)
  end); return rows
end
function S.Leaders(rows,category)
  local h,p,bal
  for _,r in ipairs(rows) do if S.AnalysisMatch(r,category) then
    if not h or r.hps>h.hps then h=r end; if not p or r.hpm>p.hpm then p=r end
  end end
  if h and p then for _,r in ipairs(rows) do if S.AnalysisMatch(r,category) then
    local score=math.sqrt(r.hps/h.hps*r.hpm/p.hpm)
    if not bal or score>bal.score then bal={row=r,score=score} end
  end end end
  return h,p,bal and bal.row
end
-- Evaluate curves using their original row, not a representative spell's
-- inferred recipient scenario. This preserves talent and set-effect details.
local function sweepBreakpoints(c,candidates,limit)
  limit=limit or math.max(2000,c.power*2)
  local rows={}
  local cx=S.Copy(c)
  for _,candidate in ipairs(candidates) do
    cx.power=0; local a=S.RecalculateRow(candidate,cx)
    cx.power=1; local b=S.RecalculateRow(candidate,cx)
    if a.standard and a.hpm and b.hpm then
      rows[#rows+1]={s=a.spell,a=a.hpm,b=b.hpm-a.hpm,targets=a.targets,holyBinding=a.holyBinding,row=a}
    end
  end
  -- Piecewise effects (Aegis cap) can break linearity; use numerical sweep
  -- + bisection on the real calculations, now across all spells in the group.
  local function best(hp)
    cx.power=hp; local winner,score
    for _,v in ipairs(rows) do
      local r=S.RecalculateRow(v.row,cx)
      if r.hpm and (not score or r.hpm>score) then winner,score=v,r.hpm end
    end
    return winner,score
  end
  local points={}; local prev=best(0)
  if not prev then return rows,points,limit end
  points[1]={power=0,spell=prev.s,row=prev.row}
  local step=math.max(1,limit/400)
  local x=math.min(step,limit)
  while x>0 do
    local winner=best(x)
    if winner and winner~=prev then
      local lo,hi=math.max(0,x-step),x
      for i=1,22 do local mid=(lo+hi)/2; if best(mid)==prev then lo=mid else hi=mid end end
      points[#points+1]={power=hi,spell=winner.s,row=winner.row}; prev=winner
    end
    if x>=limit then break end
    x=math.min(limit,x+step)
  end
  return rows,points,limit
end
-- Single-spell curve helper retained for focused calculations.
function S.Breakpoints(c,key,limit,targets)
  targets=targets or 1
  local candidates={}
  local requested=type(targets)=='table' and targets.baseTargets+(targets.selfMode=='extra' and 1 or 0) or targets
  for _,s in ipairs(c.classData.spells) do if s.key==key then
    local r=S.Calculate(s,c,targets,false)
    if r.targets==requested and (type(targets)~='table' or r.targetScenario.selfMode==targets.selfMode) and r.standard then
      candidates[#candidates+1]=r
    end
  end end
  return sweepBreakpoints(c,candidates,limit)
end
function S.GroupBreakpoints(c,group,limit,scenarioKey,rows)
  local candidates={}
  -- No All group here: only compare real alternatives with this scenario.
  if group and scenarioKey then
    for _,r in ipairs(rows or S.Rows(c,'combined')) do
      if S.AnalysisMatch(r,group) and S.ScenarioKey(r)==scenarioKey then
        candidates[#candidates+1]=r
      end
    end
  end
  return sweepBreakpoints(c,candidates,limit)
end

-- Chart viewports are normalized to the full data domain. Zoom and pan never
-- alter the data, eligibility, rank comparisons or performance statistics.
function S.ChartZoom(view,factor,ax,ay)
  local old=view.zoom or 1
  local zoom=S.Clamp(old*factor,1,16)
  local span=1/zoom; local oldSpan=1/old
  ax=S.Clamp(ax or .5,0,1); ay=S.Clamp(ay or .5,0,1)
  return {zoom=zoom,x=S.Clamp(view.x+ax*(oldSpan-span),0,1-span),
    y=S.Clamp(view.y+ay*(oldSpan-span),0,1-span)}
end
function S.ChartPan(view,dx,dy)
  local span=1/view.zoom
  return {zoom=view.zoom,x=S.Clamp(view.x+dx*span,0,1-span),
    y=S.Clamp(view.y+dy*span,0,1-span)}
end
-- Clip line segments to the visible data rectangle before mapping to pixels.
-- Liang-Barsky; preserves crossings whose endpoints both lie outside.
function S.ChartClip(x1,y1,x2,y2,xmin,ymin,xmax,ymax)
  local dx,dy=x2-x1,y2-y1; local lo,hi=0,1
  local function edge(p,q)
    if p==0 then return q>=0 end
    local t=q/p
    if p<0 then if t>hi then return false end; lo=math.max(lo,t)
    else if t<lo then return false end; hi=math.min(hi,t) end
    return true
  end
  if edge(-dx,x1-xmin) and edge(dx,xmax-x1) and edge(-dy,y1-ymin) and edge(dy,ymax-y1) then
    return x1+lo*dx,y1+lo*dy,x1+hi*dx,y1+hi*dy
  end
end

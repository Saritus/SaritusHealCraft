local _, S=...
-- A spell's healing mechanism can coexist with its recipient classification.
-- Keep x1 Chain Heal in Direct and multi-recipient Mending in Multi, but
-- include all their scenarios in the corresponding mechanism categories.
-- Use one eligibility predicate for points, frontiers and performance leaders.
function S.AnalysisMatch(row,category)
  if not row.standard then return false end
  if not category then return not row.separate end
  if row.category==category then return true end
  return (category=='bounce' or category=='chain') and row.spell and row.spell.kind==category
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
function S.Breakpoints(c,key,limit,targets)
  targets=targets or 1
  local rows={}; limit=limit or math.max(2000,c.power*2)

  local c0=S.Copy(c); c0.power=0
  local c1=S.Copy(c0); c1.power=1
  for _,s in ipairs(c.classData.spells) do if s.key==key then
    local a,b=S.Calculate(s,c0,targets,false),S.Calculate(s,c1,targets,false)
    local requested=type(targets)=='table' and targets.baseTargets+(targets.selfMode=='extra' and 1 or 0) or targets
    if a.targets==requested and (type(targets)~='table' or a.targetScenario.selfMode==targets.selfMode) and a.standard and a.hpm and b.hpm then rows[#rows+1]={s=s,a=a.hpm,b=b.hpm-a.hpm,targets=a.targets,holyBinding=a.holyBinding,row=a} end
  end end
  -- Piecewise effects (Aegis cap) can break linearity; use numerical sweep + bisection on actual engine.
  local cx=S.Copy(c)
  local function best(hp)
    cx.power=hp; local winner,score
    for _,v in ipairs(rows) do local r=S.RecalculateRow(v.row,cx); if r.hpm and (not score or r.hpm>score) then winner,score=v.s,r.hpm end end
    return winner,score
  end
  local points={}; local prev=best(0); if not prev then return rows,points,limit end
  points[1]={power=0,spell=prev}
  local step=math.max(1,limit/400)
  local x=step
  while x<=limit+1e-6 do
    local winner=best(x)
    if winner and winner.id~=prev.id then
      local lo,hi=x-step,x
      for i=1,22 do local mid=(lo+hi)/2; if best(mid).id==prev.id then lo=mid else hi=mid end end
      points[#points+1]={power=hi,spell=winner}; prev=winner
    end
    x=x+step
  end
  return rows,points,limit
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

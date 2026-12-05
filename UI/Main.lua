local _, S=...
local W=S.W; local C=W.color
local U={tab='Spells',search='',category=nil,breakFamily='greater'}; S.UI=U
local function F(v,d) return S.Fmt(v,d) end
local function label(r) return (r.localized or S.SpellName(r.spell.id,r.name))..' R'..r.rank..(r.spell.multi and ' ×'..r.targets or '') end
local function refresh() if U.frame and U.frame:IsShown() then U:Render() end end
local function opt(k,v) S.db[k]=v; if k=='view' then U.category=nil end; refresh() end
local function boolBtn(pool,x,y,w,text,key) return W.Button(pool,x,y,w,25,(S.db[key] and '[x] ' or '[ ] ')..text,function() opt(key,not S.db[key]) end,S.db[key]) end
local function text(pool,x,y,w,h,t,color,size,align,wrap) return W.Text(pool,x,y,w,h,t,color,size,align,wrap) end
local function note(pool,y,w,t,color) text(pool,0,y,w,42,t,color or C.muted,11,'LEFT',true); return y+44 end
local function section(pool,y,w,t) text(pool,0,y,w,24,t,C.accent,14); W.Rect(pool,0,y+25,w,1,C.edge); return y+32 end
local function resetOverrides() S.overrides={stats={},talents={},sets={},ranks={}}; refresh() end
local function getRows(c)
  local r=S.Rows(c,S.db.view)
  for _,v in ipairs(r) do v.localized=S.SpellName(v.spell.id,v.name) end
  local q=S.Copy(S.db); q.search=U.search
  return S.Sort(S.Filter(r,q),q),r
end
local function report(c) return #c.warnings>0 and c.warnings[1] or 'Out of combat • potential healing, full utilization • estimates, not combat observations' end
function U:Create()
  if self.frame then return end
  local f=CreateFrame('Frame','SaritusHealCraftWindow',UIParent,'BackdropTemplate'); self.frame=f; W.Paint(f,C.bg); f:SetSize(S.db.width,S.db.height); f:SetScale(S.db.scale); f:SetFrameStrata('DIALOG'); f:SetClampedToScreen(true); f:SetMovable(true); f:SetResizable(true); if f.SetResizeBounds then f:SetResizeBounds(780,510,1500,1000) end
  f:SetPoint(S.db.point or 'CENTER',UIParent,S.db.relativePoint or 'CENTER',S.db.x or 0,S.db.y or 0); f:EnableMouse(true)
  local head=CreateFrame('Frame',nil,f); head:SetPoint('TOPLEFT'); head:SetPoint('TOPRIGHT'); head:SetHeight(46); head:EnableMouse(true); head:RegisterForDrag('LeftButton'); head:SetScript('OnDragStart',function() f:StartMoving() end); head:SetScript('OnDragStop',function() f:StopMovingOrSizing(); local a,_,b,x,y=f:GetPoint(); S.db.point=a;S.db.relativePoint=b;S.db.x=x;S.db.y=y end)
  local brand=W.Font(head,20,C.accent); brand:SetPoint('TOPLEFT',14,-8); brand:SetText('SaritusHealCraft')
  local v=W.Font(head,11,C.muted); v:SetPoint('TOPLEFT',15,-31); v:SetText('FOREVER  /  PRIEST  /  v'..S.version)
  local close=W.NewButton(head); close:SetPoint('TOPRIGHT',-10,-9); close:SetSize(30,26); W.ButtonState(close,'X',function() f:Hide() end)
  local ref=W.NewButton(head); ref:SetPoint('RIGHT',close,'LEFT',-8,0); ref:SetSize(76,26); W.ButtonState(ref,'Refresh',function() S.Scan(); U:Render() end)
  self.mode=W.Font(head,11,C.muted,'RIGHT'); self.mode:SetPoint('RIGHT',ref,'LEFT',-12,0); self.mode:SetWidth(260)
  self.tabs={}; for i,t in ipairs({'Spells','Analysis','Character','Settings'}) do local b=W.NewButton(f); b:SetPoint('TOPLEFT',12+(i-1)*122,-52); b:SetSize(116,28); self.tabs[t]=b end
  self.scroll,self.content,self.pool=W.Scroll(f,88,37,12,30)
  self.footer=W.Font(f,11,C.muted); self.footer:SetPoint('BOTTOMLEFT',12,12); self.footer:SetPoint('BOTTOMRIGHT',-30,12); self.footer:SetHeight(18); self.footer:SetWordWrap(false)
  local grip=W.NewButton(f); grip:SetPoint('BOTTOMRIGHT',-3,3); grip:SetSize(19,19); W.ButtonState(grip,'//',nil); grip:SetScript('OnMouseDown',function() f:StartSizing('BOTTOMRIGHT') end); grip:SetScript('OnMouseUp',function() f:StopMovingOrSizing(); S.db.width=f:GetWidth(); S.db.height=f:GetHeight(); U:Render() end)
  f:SetScript('OnShow',function() if S.Combat() then f:Hide(); return end; S.Scan(); U:Render(true) end)
  f:SetScript('OnHide',function() if U.details then U.details:Hide() end; if U.copyFrame then U.copyFrame:Hide() end end)
  f:SetScript('OnSizeChanged',function() if f:IsShown() and not U.rendering then U.pendingSize=true end end)
  f:SetScript('OnUpdate',function(_,dt) if U.pendingSize then U.resizeElapsed=(U.resizeElapsed or 0)+dt; if U.resizeElapsed>.15 then U.pendingSize=false; U.resizeElapsed=0; U:Render() end end end)
  if UISpecialFrames then tinsert(UISpecialFrames,'SaritusHealCraftWindow') end
  f:Hide()
end
function U:Toggle()
  if S.Combat() then S.Msg('Available out of combat only.'); return end
  local _,cl=UnitClass('player'); if not S.classes[cl] then S.Msg('SHC '..S.version..' supports Priests only.'); return end
  self:Create(); self.frame:SetShown(not self.frame:IsShown())
end
function U:Render(resetScroll)
  if S.Combat() or not self.frame or not self.frame:IsShown() then return end
  if self.rendering then return end; self.rendering=true
  local c=S.Context(); if not c then self.rendering=false; return end
  local scroll=self.scroll; local old=scroll:GetVerticalScroll(); W.Reset(self.pool)
  local w=math.max(720,self.frame:GetWidth()-44); self.content:SetWidth(w)
  for t,b in pairs(self.tabs) do local name=t; W.ButtonState(b,t,function() U.tab=name; U:Render(true) end,self.tab==t) end
  local overridden=next(S.overrides.stats) or next(S.overrides.talents) or next(S.overrides.sets) or next(S.overrides.ranks)
  self.mode:SetText(overridden and 'MANUAL OVERRIDES' or S.db.includeBuffs and 'LIVE / BUFFS INCLUDED' or c.baselineValid and 'UNBUFFED BASELINE' or 'BASELINE UNAVAILABLE')
  self.mode:SetTextColor(unpack(overridden and C.warn or C.accent)); self.footer:SetText(report(c)); self.footer:SetTextColor(unpack(#c.warnings>0 and C.warn or C.muted))
  local y=0
  if self.tab=='Spells' then y=self:Spells(c,w)
  elseif self.tab=='Analysis' then y=self:Analysis(c,w)
  elseif self.tab=='Character' then y=self:Character(c,w)
  else y=self:Settings(c,w) end
  self.content:SetHeight(math.max(y+12,scroll:GetHeight())); scroll:UpdateScrollChildRect(); scroll:SetVerticalScroll(resetScroll and 0 or math.min(old,scroll:GetVerticalScrollRange())); self.rendering=false
end
function U:StatStrip(c,w)
  local p=self.pool; local cell=(w-15)/4
  for i,s in ipairs({{'HEALING POWER','+'..F(c.power)},{'HOLY CRIT',F(c.crit,2)..'%'},{'HASTE',F(c.haste,2)..'%'},{'MANA POOL',F(c.mana)}}) do local x=(i-1)*(cell+5); local r=W.Take(p,'panel'); W.Place(r,p.parent,x,0,cell,54); text(p,x+8,4,cell-16,15,s[1],C.muted,10); text(p,x+8,20,cell-16,29,s[2],C.text,19) end
  return 63
end
function U:ViewControls(w,y)
  local p=self.pool
  W.Button(p,0,y,130,26,'Single target',function() opt('view','single') end,S.db.view=='single'); W.Button(p,136,y,130,26,'Multi-target',function() opt('view','multi') end,S.db.view=='multi')
  boolBtn(p,280,y,155,'Include buffs','includeBuffs'); boolBtn(p,441,y,180,'Activated conditions','conditional')
  return y+34
end
local cols={{'Spell','name'},{'Rank','rank'},{'Average heal','amount'},{'Mana cost','net'},{'Cast time','cast'},{'HPS','hps'},{'HPM','hpm'}}
function U:Spells(c,w)
  local p=self.pool; local y=self:StatStrip(c,w); y=self:ViewControls(w,y)
  boolBtn(p,0,y,145,'Highest ranks','highest'); boolBtn(p,151,y,142,'Hide unlearned','hideUnlearned'); boolBtn(p,299,y,130,'Group spells','grouped'); boolBtn(p,435,y,145,'Hide dominated','hideDominated')
  W.Edit(p,586,y,w-586,25,self.search,function(v) U.search=v; refresh() end,'Search by spell name or rank; Enter to apply.'); y=y+32
  local rows,all=getRows(c); local bestH,bestM=S.Leaders(rows); local widths={w-6*83,58,98,88,86,80,88}; widths[1]=w-(58+98+88+86+80+88)
  local positions={0}; for i=2,7 do positions[i]=positions[i-1]+widths[i-1] end
  for i,v in ipairs(cols) do local key=v[2]; W.Button(p,positions[i],y,widths[i]-1,26,v[1]..(S.db.sort==key and (S.db.descending and ' ↓' or ' ↑') or ''),function() if S.db.sort==key then S.db.descending=not S.db.descending else S.db.sort=key; S.db.descending=key~='name' end; refresh() end,S.db.sort==key) end
  y=y+27
  for i,r in ipairs(rows) do
    local f=W.Take(p,'row'); W.Place(f,p.parent,0,y,w,25); f.baseColor=i%2==0 and C.alt or C.panel; f:SetBackdropColor(unpack(f.baseColor)); f.icon:SetTexture(S.Icon(r.spell.id)); f.icon:SetDesaturated(not r.eligible)
    local suffix=r.spell.multi and ' ×'..r.targets or ''; if r.spell.kind=='absorb' then suffix=suffix..' [A]' elseif r.spell.kind=='resource' then suffix=suffix..' [Mana]' elseif r.absorption>0 then suffix=suffix..' [+A]' end
    if r.binding>0 then suffix=suffix..' [+self]' end; if r.condition then suffix=suffix..' *' end
    local values={(r.localized or r.name)..suffix,tostring(r.rank),r.manaGain and ('+'..F(r.manaGain)..' mana') or F(r.amount),F(r.net,r.net%1~=0 and 1 or 0)..(r.refund+r.proc>0 and ' *' or ''),r.cast==0 and 'Instant' or F(r.cast,2)..'s',r.manaGain and '—' or F(r.hps),F(r.hpm,2)}
    for j=1,7 do local t=f.cells[j]; t:ClearAllPoints(); t:SetPoint('LEFT',f,'LEFT',positions[j]+(j==1 and 29 or 5),0); t:SetWidth(widths[j]-(j==1 and 35 or 12)); t:SetHeight(22); t:SetText(values[j]); t:SetWordWrap(false); t:SetTextColor(unpack(not r.eligible and C.muted or ((j==6 and bestH==r or j==7 and bestM==r) and C.accent or (r.condition and C.warn or C.text)))) end
    f:SetScript('OnClick',function() U:Details(r,c) end); y=y+25
  end
  if #rows==0 then text(p,0,y,w,50,'No matching spells. Disable filters or clear search.',C.warn,13,'CENTER'); y=y+50 end
  y=y+8; y=note(p,y,w,'Average = expected total including crits; [A] = absorption, [+self] = Holy Binding. HPS = potential per occupied cast second; Mana and HPM use net expected cost. * = conditional or refund/proc. Gray = unlearned. Click a row for details.');
  text(p,0,y,w,20,string.format('%d rows • %d before filters • zero-cost and unlearned spells are excluded from performance leaders',#rows,#all),C.muted,11); return y+24
end
function U:Analysis(c,w)
  local p=self.pool; local y=self:StatStrip(c,w); y=self:ViewControls(w,y)
  W.Button(p,0,y,166,26,'HPS vs HPM',function() opt('graph','frontier') end,S.db.graph=='frontier'); W.Button(p,172,y,166,26,'Efficiency breakpoints',function() opt('graph','breakpoints') end,S.db.graph=='breakpoints'); y=y+35
  if S.db.view=='multi' and self.category~='multi' then self.category=nil elseif S.db.view=='single' and self.category=='multi' then self.category=nil end
  local rows=S.Rows(c,S.db.view); local good={}; for _,r in ipairs(rows) do if r.standard and (not self.category or r.category==self.category) then good[#good+1]=r end end
  if S.db.graph=='frontier' then
    local cats=S.db.view=='single' and {{'All',nil},{'Direct','direct'},{'HoT','hot'},{'Channel','channel'},{'Absorb','absorb'}} or {{'All',nil},{'Multi','multi'}}
    local x=0; for _,a in ipairs(cats) do local cat=a[2]; W.Button(p,x,y,95,24,a[1],function() U.category=cat; refresh() end,self.category==cat); x=x+101 end; y=y+32
    local top=y; local gx=52; local gy=y+18; local gw=w-80; local gh=250
    local f,dom=S.Frontier(good); local h,m,b=S.Leaders(good)
    if not h then return note(p,y,w,'No eligible paid spells in this category. Try another category.',C.warn) end
    local mx=math.max(1,math.ceil(m.hpm*1.1)); local my=math.max(100,math.ceil(h.hps*1.1/100)*100)
    for i=0,5 do local xx=gx+gw*i/5; W.Rect(p,xx,gy,1,gh,C.edge); text(p,xx-25,gy+gh+4,50,16,F(mx*i/5,1),C.muted,10,'CENTER') end
    for i=0,4 do local yy=gy+gh-gh*i/4; W.Rect(p,gx,yy,gw,1,C.edge); text(p,0,yy-8,46,16,F(my*i/4),C.muted,10,'RIGHT') end
    local function point(r) return gx+gw*r.hpm/mx,gy+gh-gh*r.hps/my end
    for i=2,#f do local x1,y1=point(f[i-1]); local x2,y2=point(f[i]); W.Segment(p,x1,y1,x2,y2,C.accent,2) end
    for _,r in ipairs(good) do local a,b=point(r); W.Dot(p,a,b,dom[r.id] and 6 or 9,dom[r.id] and C.muted or C.accent,label(r)..'\nHPS '..F(r.hps)..' | HPM '..F(r.hpm,2),function() U:Details(r,c) end) end
    text(p,0,top,w,16,'HPS',C.muted,10); text(p,gx,gy+gh+20,gw,20,'Healing per mana (HPM)',C.muted,11,'CENTER'); y=gy+gh+47
    y=note(p,y,w,'Teal = efficiency frontier; gray = dominated. Includes raw potential, not urgency, overhealing, cooldowns or actual target availability. Hover a point or click for details.')
    y=section(p,y,w,'Performance leaders'); for _,a in ipairs({{'Highest HPS',h,F(h.hps)},{'Highest HPM',m,F(m.hpm,2)},{'Balanced',b,b and (F(b.hps)..' HPS / '..F(b.hpm,2)..' HPM') or ''}}) do if a[2] then text(p,0,y,160,24,a[1],C.muted); text(p,170,y,w-360,24,label(a[2]),C.accent,13); text(p,w-185,y,185,24,a[3],C.text,12,'RIGHT'); y=y+26 end end
    for _,cat in ipairs(S.db.view=='single' and {'direct','hot','channel','absorb'} or {'multi'}) do local ch,cm=S.Leaders(rows,cat); if ch then text(p,0,y,w,22,cat:upper()..': HPS '..label(ch)..' | HPM '..label(cm),C.muted,11); y=y+22 end end
    return note(p,y+8,w,'Balanced = geometric mean of HPS/max HPS and HPM/max HPM. Free, long-cooldown racial, unlearned and conditional rows do not compete for normal leaders.')
  end
  local families={}; local seen={}; for _,r in ipairs(rows) do if r.standard and not seen[r.spell.key] then seen[r.spell.key]=true; families[#families+1]={r.spell.key,r.localized or S.SpellName(r.spell.id,r.name)} end end
  if #families==0 then return note(p,y,w,'No eligible paid spells for breakpoint analysis.',C.warn) end
  if not seen[self.breakFamily] then self.breakFamily=families[1][1] end
  local x=0; for _,a in ipairs(families) do if x+125>w then x=0; y=y+30 end; local key=a[1]; W.Button(p,x,y,122,25,a[2],function() U.breakFamily=key; refresh() end,self.breakFamily==key); x=x+128 end; y=y+34
  local family,breaks,limit=S.Breakpoints(c,self.breakFamily)
  if #family==0 then return note(p,y,w,'No eligible ranks.',C.warn) end
  local gx,gy,gw,gh=52,y+15,w-80,260; local maxY=1; local palette={{.47,.76,.66,1},{.45,.65,.90,1},{.86,.68,.38,1},{.75,.54,.85,1},{.88,.5,.5,1},{.55,.75,.45,1}}
  local cx=S.Copy(c)
  local function value(s,hp) cx.power=hp; return S.Calculate(s,cx,1,false).hpm or 0 end
  for _,v in ipairs(family) do maxY=math.max(maxY,value(v.s,limit)) end; maxY=math.ceil(maxY*1.1)
  for i=0,5 do local xx=gx+gw*i/5; W.Rect(p,xx,gy,1,gh,C.edge); text(p,xx-28,gy+gh+4,56,16,F(limit*i/5),C.muted,10,'CENTER') end
  for i=0,4 do local yy=gy+gh-gh*i/4; W.Rect(p,gx,yy,gw,1,C.edge); text(p,0,yy-8,46,16,F(maxY*i/4,1),C.muted,10,'RIGHT') end
  for i,v in ipairs(family) do local color=palette[(i-1)%#palette+1]; local lx,ly=gx,gy+gh-gh*value(v.s,0)/maxY; for j=1,32 do local hp=limit*j/32; local nx,ny=gx+gw*j/32,gy+gh-gh*value(v.s,hp)/maxY; W.Segment(p,lx,ly,nx,ny,color,1.7); lx,ly=nx,ny end; W.Dot(p,gx+gw*math.min(c.power,limit)/limit,gy+gh-gh*value(v.s,math.min(c.power,limit))/maxY,7,color,v.s.name..' R'..v.s.rank..' HPM '..F(value(v.s,c.power),3)) end
  W.Rect(p,gx+gw*math.min(c.power,limit)/limit,gy,1,gh,C.text); y=gy+gh+30
  text(p,0,y,w,20,'Current healing power: '..F(c.power)..'  |  Healing power on X-axis; HPM on Y-axis',C.muted,11,'CENTER'); y=y+26
  for i,v in ipairs(family) do local color=palette[(i-1)%#palette+1]; W.Rect(p,0,y+8,10,10,color); text(p,18,y,w-120,24,v.s.name..' R'..v.s.rank,C.text,12); text(p,w-105,y,105,24,F(value(v.s,c.power),3)..' HPM',C.text,12,'RIGHT'); y=y+24 end
  y=section(p,y+8,w,'Optimal rank transitions (same spell family)'); for i,b in ipairs(breaks) do text(p,0,y,w,24,(i==1 and 'From 0' or 'At ~'..F(b.power,1))..' healing power → '..b.spell.name..' rank '..b.spell.rank,C.accent,12); y=y+24 end
  return note(p,y,w,'Calculated using one target / full duration and the active character model. Curves use the same available client costs or modeled costs as the spell table. Very narrow transitions may be missed by numerical sampling.')
end
function U:Character(c,w)
  local p=self.pool; local live=S.live; local y=self:StatStrip(c,w)
  boolBtn(p,0,y,170,'Include buffs','includeBuffs'); W.Button(p,176,y,200,25,'Capture unbuffed baseline',function() S.CaptureBaseline(); refresh() end); W.Button(p,382,y,140,25,'Reset overrides',resetOverrides); y=y+34
  y=note(p,y,w,'For a true unbuffed baseline, remove temporary stat buffs and click Capture. Baseline is valid only for the same equipment, talents and level. Overrides are absolute effective values; blank + Enter restores automatic data.')
  y=section(p,y,w,'Statistics'); text(p,0,y,w*.40,22,'Statistic',C.muted,11); text(p,w*.40,y,w*.18,22,'Detected',C.muted,11,'RIGHT'); text(p,w*.61,y,w*.17,22,'Effective',C.muted,11,'RIGHT'); text(p,w*.80,y,w*.20,22,'Override',C.muted,11,'CENTER'); y=y+23
  for _,a in ipairs({{'level','Level',1,60,0},{'power','Healing power',0,5000,1},{'crit','Holy crit (%) — API / effective',0,100,2},{'haste','Haste (%)',0,200,2},{'spirit','Spirit',0,3000,0},{'intellect','Intellect',0,3000,0},{'mana','Maximum mana',0,100000,0}}) do
    local k=a[1]; text(p,0,y,w*.4,26,a[2]); text(p,w*.40,y,w*.18,26,F(live[k],a[5]),C.muted,12,'RIGHT'); text(p,w*.61,y,w*.17,26,F(c[k],a[5]),S.overrides.stats[k]~=nil and C.warn or C.text,12,'RIGHT')
    W.Edit(p,w*.81,y+1,w*.19,24,S.overrides.stats[k]~=nil and S.overrides.stats[k] or '',function(v) local n=tonumber(v); if v=='' then S.overrides.stats[k]=nil elseif S.Number(n) then S.overrides.stats[k]=S.Clamp(n,a[3],a[4]); if k=='level' then S.overrides.stats[k]=S.Round(S.overrides.stats[k]) end else S.Msg('Enter a number or leave blank.') end; refresh() end,'Enter absolute override; empty restores live value.'); y=y+30
  end
  y=note(p,y,w,'Holy crit: raw API '..F(c.rawCrit,2)..'% + talent adjustment '..F(c.holyCritDelta,2)..' pp. Effective column includes the selected Holy Specialization model; manual crit override is final. See Settings.',C.muted)
  text(p,0,y,w,24,'Detected mana regen: '..F(live.regen,1)..' MP5 outside / '..F(live.castingRegen,1)..' MP5 inside five-second rule',C.muted,11); y=y+28
  y=section(p,y+8,w,'Healing-relevant talents'); y=note(p,y,w,'Detected talent ranks are read from the active Forever trait tree. +/- simulates the rank independently; this is not a legal-build planner. Yellow = overridden; ? = talent not recognized by the client scan.')
  for _,a in ipairs(c.classData.talents) do
    local k=a[1]; local v=c.talents[k] or 0; local detected=live.talents[k] or 0
    text(p,0,y,w-272,25,a[2]..(live.talentSeen[k] and '' or '  [?]'),S.overrides.talents[k]~=nil and C.warn or C.text)
    text(p,w-270,y,90,25,'Live '..detected..'/'..a[3],C.muted,11,'RIGHT')
    W.Button(p,w-173,y,28,25,'-',function() S.overrides.talents[k]=math.max(0,v-1); refresh() end)
    text(p,w-142,y,48,25,v..'/'..a[3],C.accent,12,'CENTER')
    W.Button(p,w-91,y,28,25,'+',function() S.overrides.talents[k]=math.min(a[3],v+1); refresh() end)
    W.Button(p,w-60,y,60,25,'Reset',function() S.overrides.talents[k]=nil; refresh() end); y=y+29
  end
  y=section(p,y+8,w,'Equipment and healing set bonuses')
  text(p,0,y,w,24,#live.equipment..' equipped items detected. Static gear/enchants are already included in client stats.',C.muted,11); y=y+27
  for _,s in ipairs(c.classData.sets) do
    text(p,0,y,w,25,s.name..'  •  '..(live.sets[s.key] or 0)..' pieces',C.accent,13); y=y+26
    for _,b in ipairs(s.bonuses) do local k=s.key..':'..b[1]; local active=(live.sets[s.key] or 0)>=b[1]; local val=S.overrides.sets[k]; if val==nil then val=active end
      text(p,0,y,w-240,25,b[1]..'pc  '..b[2],C.text); text(p,w-240,y,90,25,active and 'Active' or 'Inactive',C.muted,11,'RIGHT'); W.Button(p,w-143,y,78,25,val and 'Enabled' or 'Disabled',function() S.overrides.sets[k]=not val; refresh() end,val); W.Button(p,w-60,y,60,25,'Reset',function() S.overrides.sets[k]=nil; refresh() end); y=y+29
    end
  end
  y=section(p,y+8,w,'Detected helpful auras'); if #live.auras==0 then text(p,0,y,w,24,'No helpful auras detected.',C.muted); y=y+26 end
  for _,a in ipairs(live.auras) do text(p,0,y,w,22,a.name..'  (#'..tostring(a.id)..')',C.muted,11); y=y+23 end
  return y
end
function U:Settings(c,w)
  local p=self.pool; local y=section(p,0,w,'Display and calculation preferences')
  local opts={{'includeBuffs','Include live buffs'}, {'hideUnlearned','Hide unlearned spells'}, {'highest','Highest ranks only'}, {'grouped','Group spell families'}, {'hideDominated','Hide dominated ranks'}, {'conditional','Show activated-condition rows'}, {'expectedProcs','Include expected set mana-return procs'}, {'minimap','Show minimap launcher'}}
  for _,a in ipairs(opts) do local k=a[1]; text(p,0,y,w-110,26,a[2]); W.Button(p,w-100,y,100,25,S.db[k] and 'On' or 'Off',function() S.db[k]=not S.db[k]; if k=='minimap' and S.minimap then S.minimap:SetShown(S.db.minimap) end; refresh() end,S.db[k]); y=y+30 end
  text(p,0,y,w-110,25,'Window scale (0.7–1.3)'); W.Edit(p,w-100,y,100,25,S.db.scale,function(v) local n=tonumber(v); if S.Number(n) then S.db.scale=S.Clamp(n,.7,1.3); U.frame:SetScale(S.db.scale); refresh() end end); y=y+32
  W.Button(p,0,y,140,25,'Reset window',function() U.frame:ClearAllPoints(); U.frame:SetPoint('CENTER'); U.frame:SetSize(930,650); U.frame:SetScale(1); S.db.width=930;S.db.height=650;S.db.scale=1;S.db.point='CENTER';S.db.relativePoint='CENTER';S.db.x=0;S.db.y=0;refresh() end); y=y+38
  y=section(p,y,w,'Hypothetical conditions'); y=note(p,y,w,'Enable individual conditions to evaluate a separate activated result. If several are enabled they are evaluated together; toggle off any that are not applicable. They do not affect the baseline performance leaders.')
  for _,a in ipairs({{'litany','Litany of Light: different previous heal'}, {'hope','Renewed Hope: Weakened Soul target'}, {'infusion','Power Infusion: active'}, {'inner','Inner Focus: next cast free'}, {'nova','Searing Light: free Holy Nova proc'}, {'redemption','Spirit of Redemption: free spell'}}) do local k=a[1]; text(p,0,y,w-110,25,a[2]); W.Button(p,w-100,y,100,25,S.conditions[k] and 'On' or 'Off',function() S.conditions[k]=not S.conditions[k]; refresh() end,S.conditions[k]); y=y+29 end
  y=section(p,y+8,w,'Advanced model assumptions');
  y=note(p,y,w,'Holy Specialization adds spell-specific critical chance. Auto compares Holy with other school API values; if inconclusive it assumes the bonus is separate. This is provisional until verified in game.',C.warn)
  text(p,0,y,w-150,25,'Holy Specialization crit mode'); local modes={auto='Auto',separate='Add separately',included='Already included'}; local nextMode={auto='separate',separate='included',included='auto'}
  W.Button(p,w-145,y,145,25,modes[S.db.holyCritMode] or 'Auto',function() opt('holyCritMode',nextMode[S.db.holyCritMode] or 'auto') end); y=y+29
  y=note(p,y,w,'Resolved: '..tostring(c.holyCritResolved)..' — '..tostring(c.holyCritReason)..'. An absolute Holy crit override takes precedence.')
   y=note(p,y,w,'Forever downranking formula is community-measured, not officially specified. The default retains full scaling through a 17-level gap, then loses 5% per level (10% floor). No legacy sub-20 penalty by default.',C.warn)
  for _,a in ipairs({{'rankPenalty','Apply Forever downrank penalty'}, {'lowPenalty','Also apply legacy sub-20 penalty'}}) do local k=a[1]; text(p,0,y,w-110,25,a[2]); W.Button(p,w-100,y,100,25,S.db[k] and 'On' or 'Off',function() opt(k,not S.db[k]) end,S.db[k]); y=y+29 end
  for _,a in ipairs({{'rankGrace','Grace levels',0,60},{'rankDecay','Decay per level (0.05 = 5%)',0,1},{'rankFloor','Minimum retained coefficient',0,1}}) do local k=a[1]; text(p,0,y,w-110,25,a[2]); W.Edit(p,w-100,y,100,25,S.db[k],function(v) local n=tonumber(v); if S.Number(n) then S.db[k]=S.Clamp(n,a[3],a[4]); refresh() end end); y=y+29 end
  W.Button(p,0,y,170,25,'Restore model defaults',function() for _,k in ipairs({'rankPenalty','lowPenalty','rankGrace','rankDecay','rankFloor','holyCritMode'}) do S.db[k]=S.defaults[k] end; S.overrides.ranks={}; refresh() end); y=y+36
  y=section(p,y,w,'Diagnostics and validation')
  text(p,0,y,w,23,'Client build: '..tostring(c.build)..' | Data: '..S.dataBuild,C.muted,11); y=y+26
  for _,v in ipairs(c.warnings) do y=note(p,y,w,v,C.warn) end
  W.Button(p,0,y,180,27,'Copy diagnostics',function() U:CopyText(S.DiagnosticText(c),'Character diagnostics') end); W.Button(p,186,y,180,27,'Copy visible spell data',function() U:CopyText(S.ExportSpells(c,getRows(c)),'Visible spell data (TSV)') end); W.Button(p,372,y,190,27,'Copy all spell data',function() local all={}; for _,view in ipairs({'single','multi'}) do for _,r in ipairs(S.Rows(c,view)) do all[#all+1]=r end end; U:CopyText(S.ExportSpells(c,all),'All spell data (TSV)') end); y=y+37
  return note(p,y,w,'No networking, no action-bar changes, no combat tracking. Open with /shc. All temporary character and per-spell calibration overrides reset when reloading or logging in. UI preferences and model settings are saved.')
end
function U:Modal(which,title,width,height)
  local f=self[which]
  if not f then
    f=W.Frame(self.frame); self[which]=f; f:SetFrameStrata('DIALOG'); f:SetFrameLevel(self.frame:GetFrameLevel()+30); W.Paint(f,C.bg,C.accent); f:EnableMouse(true); f:SetClampedToScreen(true)
    f.title=W.Font(f,15,C.accent); f.title:SetPoint('TOPLEFT',12,-9); f.title:SetPoint('TOPRIGHT',-48,-9); f.title:SetHeight(22)
    local close=W.NewButton(f); close:SetPoint('TOPRIGHT',-8,-7); close:SetSize(29,25); W.ButtonState(close,'X',function() f:Hide() end)
  end
  f:ClearAllPoints(); f:SetPoint('CENTER',self.frame); f:SetSize(width,height); f.title:SetText(title); f:Show(); return f
end
function U:CopyText(value,title)
  if S.Combat() then return end
  local f=self:Modal('copyFrame',title,math.min(740,self.frame:GetWidth()-36),math.min(480,self.frame:GetHeight()-36))
  if not f.edit then
    local sc=CreateFrame('ScrollFrame',nil,f,'UIPanelScrollFrameTemplate'); sc:SetPoint('TOPLEFT',12,-42); sc:SetPoint('BOTTOMRIGHT',-30,38)
    local e=CreateFrame('EditBox',nil,sc); f.edit=e; e:SetMultiLine(true); e:SetAutoFocus(false); e:SetFontObject(ChatFontNormal); e:SetWidth(sc:GetWidth()); e:SetMaxLetters(0); sc:SetScrollChild(e); e:SetScript('OnEscapePressed',function() f:Hide() end); f.sc=sc
    local t=W.Font(f,11,C.muted); t:SetPoint('BOTTOMLEFT',12,12); t:SetText('Ctrl+A, Ctrl+C (Cmd+A, Cmd+C on Mac). Paste into your report.')
  end
  f.edit:SetWidth(f.sc:GetWidth()); f.edit:SetText(value); f.edit:SetFocus(); f.edit:HighlightText()
end
function U:Details(r,c)
  if S.Combat() then return end
  local w=math.min(660,self.frame:GetWidth()-36); local h=math.min(570,self.frame:GetHeight()-36)
  local f=self:Modal('details',label(r)..(r.condition and ' • activated' or ''),w,h)
  if not f.scroll then f.scroll,f.content,f.pool=W.Scroll(f,39,12,12,30) end
  w=w-44; f.content:SetWidth(w); local p=f.pool; W.Reset(p); local y=0
  local function line(a,b,col) text(p,0,y,w*.60,24,a,C.muted,12); text(p,w*.60,y,w*.40,24,b,col or C.text,12,'RIGHT'); y=y+25 end
  line('Availability',r.eligible and 'Learned / available' or 'Hypothetical',r.eligible and C.accent or C.warn); line('Effect type',r.spell.kind); line('Spell ID / learned at level',r.spell.id..' / '..r.spell.level)
  y=section(p,y+4,w,'Expected potential'); line('Average total (healing + absorption)',F(r.amount,2),C.accent); line('Healing only',F(r.heal,2)); line('Absorption only',F(r.absorption,2)); if r.binding>0 then line('Holy Binding self-healing',F(r.binding,2)) end; if r.aegis>0 then line('Expected Divine Aegis absorption',F(r.aegis,2)) end
  if r.manaGain then line('Mana gained (estimated)',F(r.manaGain)); line('Health sacrificed',F(r.healthCost)) end
  line('Per event / target expected',F(r.perTarget,2)); if r.tick then line('Expected healing per tick / volley / trigger',F(r.tick,2)) end
  line('HPS (cast / GCD)',F(r.hps,2)); line('HPM (net mana)',F(r.hpm,3)); line('Delivery HPS',r.spell.kind=='bounce' and 'Variable' or F(r.delivery,2)); line('Cooldown HPS',r.cooldown>0 and F(r.cooldownHPS,2) or '—');
  y=section(p,y+4,w,'Healing breakdown'); line('Base mean (with modeled level growth)',F(r.base,2)); line('Level growth added per endpoint',F(r.growth,2)); line(r.spell.kind=='hot' and 'Normal min / max (full duration)' or 'Normal min / max (per event)',F(r.min,2)..' – '..F(r.max,2)); line('Normal healing total, before secondary effects',F(r.normal,2)); line('Healing power',F(c.power,2)); line('Base coefficient',F(r.coefficient*100,3)..'%'); line('Downrank multiplier',F(r.penalty*100,2)..'%'); line('Effective coefficient',F(r.effectiveCoefficient*100,3)..'%'); line('Bonus from healing power per event',F(r.bonus,2)); line('Healing modifier multiplier',F(r.modifier,4)); line('Critical strike chance',F(r.crit*100,2)..'%')
  y=section(p,y+4,w,'Mana and timing'); line('Initial mana cost',F(r.cost,2)); line('Conditional refund',F(r.refund,2)); line('Expected set proc return',F(r.proc,2)); line('Net expected cost',F(r.net,2)); line('Cast / channel time',F(r.cast,3)..'s'); line('Global cooldown',F(r.gcd,3)..'s'); line('Occupied time',F(r.occupied,3)..'s'); line('Cooldown',F(r.cooldown,2)..'s'); line('Mana spent / second',F(r.mps,2)); line('Casts per starting mana pool',F(r.casts)); line('Potential per starting mana pool',F(r.poolHealing,2))
  y=note(p,y+4,w,'Confidence: '..r.spell.confidence..'. Values are theoretical; no overhealing, interrupted channels or target availability. '..(r.spell.condition or ''),C.warn)
  y=section(p,y,w,'Optional rank calibration'); y=note(p,y,w,'Enter observed base min/max (at current level), coefficient as decimal, or base mana/cast. Clear an input + Enter to restore the model. Changes update every target-count row of this rank.')
  line('Mana cost source',r.costSource); line('Cast time source',r.castSource)
  local o=S.overrides.ranks[r.spell.id] or {}
  for _,a in ipairs({{'min','Base minimum',0,20000},{'max','Base maximum',0,20000},{'coefficient','Intrinsic coefficient',0,5},{'mana','Base mana cost',0,20000},{'cast','Base cast time',0,20}}) do local k=a[1]; text(p,0,y,w-120,25,a[2]); W.Edit(p,w-110,y,110,25,o[k] or '',function(v) local n=tonumber(v); local t=S.overrides.ranks[r.spell.id] or {}; if v=='' then t[k]=nil elseif S.Number(n) then t[k]=S.Clamp(n,a[3],a[4]) end; if not next(t) then S.overrides.ranks[r.spell.id]=nil else S.overrides.ranks[r.spell.id]=t end; local cc=S.Context(); refresh(); U:Details(S.Calculate(r.spell,cc,r.targets,r.condition),cc) end); y=y+29 end
  if r.spell.kind=='bounce' or r.spell.kind=='channel' then text(p,0,y,w-120,25,'Maximum triggers / volleys'); W.Edit(p,w-110,y,110,25,o.ticks or '',function(v) local n=tonumber(v); local t=S.overrides.ranks[r.spell.id] or {}; if v=='' then t.ticks=nil elseif S.Number(n) then t.ticks=S.Clamp(S.Round(n),1,10) end; if next(t) then S.overrides.ranks[r.spell.id]=t else S.overrides.ranks[r.spell.id]=nil end; local cc=S.Context(); refresh(); U:Details(S.Calculate(r.spell,cc,r.targets,r.condition),cc) end); y=y+29 end
  W.Button(p,0,y,170,25,'Reset rank calibration',function() S.overrides.ranks[r.spell.id]=nil; local cc=S.Context(); refresh(); U:Details(S.Calculate(r.spell,cc,r.targets,r.condition),cc) end); W.Button(p,178,y,170,25,'Copy calculation',function() U:CopyText(label(r)..'\n'..S.DiagnosticText(c)..'\nRank amount '..r.amount..' cost '..r.cost..' net '..r.net..' cast '..r.cast..' HPS '..r.hps..' HPM '..tostring(r.hpm)..'\nCoefficient '..r.coefficient..' penalty '..r.penalty..' modifier '..r.modifier,'Calculation diagnostics') end); y=y+35
  f.content:SetHeight(math.max(y,f.scroll:GetHeight())); f.scroll:UpdateScrollChildRect(); f.scroll:SetVerticalScroll(0)
end

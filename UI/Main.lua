local _, S=...
local W=S.W; local C=W.color; local L,T=S.L,S.T
local U={tab='Spells',search='',category=nil,breakFamily='greater',chartViews={}}; S.UI=U
local function F(v,d) return S.DisplayFmt(v,d) end
local function label(r) return S.RowName(r)..' R'..r.rank..(S.RowVariant(r) and ' ('..S.RowVariant(r)..')' or '')..(r.spell.multi and ' ×'..r.targets or '') end
local function refresh() if U.frame and U.frame:IsShown() then U:Render() end end
local function opt(k,v) S.db[k]=v; if k=='view' then U.category=nil end; refresh() end
local function boolBtn(pool,x,y,w,text,key) return W.Button(pool,x,y,w,25,(S.db[key] and '[x] ' or '[ ] ')..L(text),function() opt(key,not S.db[key]) end,S.db[key]) end
local function text(pool,x,y,w,h,t,color,size,align,wrap) return W.Text(pool,x,y,w,h,t,color,size,align,wrap) end
local function note(pool,y,w,t,color)
  local f=text(pool,0,y,w,42,t,color or C.muted,11,'LEFT',true)
  local height=42; if f.label.GetStringHeight then height=math.max(height,math.ceil(f.label:GetStringHeight())+6) end
  f:SetHeight(height); return y+height+2
end
local function section(pool,y,w,t) text(pool,0,y,w,24,t,C.accent,14); W.Rect(pool,0,y+25,w,1,C.edge); return y+32 end
local function resetOverrides() S.overrides={stats={},talents={},sets={}}; refresh() end
local function getRows(c)
  local r=S.Rows(c,S.db.view)
  for _,v in ipairs(r) do v.localized=S.RowName(v) end
  local q=S.Copy(S.db); q.search=U.search
  return S.Sort(S.Filter(r,q),q),r
end
local function report(c) return #c.warnings>0 and c.warnings[1] or '' end
function U:Create()
  if self.frame then return end
  local f=CreateFrame('Frame','SaritusHealCraftWindow',UIParent,'BackdropTemplate'); self.frame=f; W.Paint(f,C.bg); f:SetSize(S.db.width,S.db.height); f:SetScale(S.db.scale); f:SetFrameStrata('DIALOG'); f:SetClampedToScreen(true); f:SetMovable(true); f:SetResizable(true); if f.SetResizeBounds then f:SetResizeBounds(780,510,1500,1000) end
  f:SetPoint(S.db.point or 'CENTER',UIParent,S.db.relativePoint or 'CENTER',S.db.x or 0,S.db.y or 0); f:EnableMouse(true)
  local head=CreateFrame('Frame',nil,f); head:SetPoint('TOPLEFT'); head:SetPoint('TOPRIGHT'); head:SetHeight(46); head:EnableMouse(true); head:RegisterForDrag('LeftButton'); head:SetScript('OnDragStart',function() f:StartMoving() end); head:SetScript('OnDragStop',function() f:StopMovingOrSizing(); local a,_,b,x,y=f:GetPoint(); S.db.point=a;S.db.relativePoint=b;S.db.x=x;S.db.y=y end)
  local brand=W.Font(head,20,C.accent); brand:SetPoint('TOPLEFT',14,-8); brand:SetText('SaritusHealCraft')
  local v=W.Font(head,11,C.muted); v:SetPoint('TOPLEFT',15,-31); self.versionLabel=v; v:SetText('FOREVER  /  '..L(S.version))
  local close=W.NewButton(head); close:SetPoint('TOPRIGHT',-10,-9); close:SetSize(30,26); W.ButtonState(close,'X',function() f:Hide() end)
  local ref=W.NewButton(head); ref:SetPoint('RIGHT',close,'LEFT',-8,0); ref:SetSize(106,26); self.refreshButton=ref; W.ButtonState(ref,'Refresh',function() S.Scan(); U:Render() end)
  self.mode=W.Font(head,11,C.muted,'RIGHT'); self.mode:SetPoint('RIGHT',ref,'LEFT',-12,0); self.mode:SetWidth(270)
  self.tabs={}; for i,t in ipairs({'Spells','Analysis','Character','Settings'}) do local b=W.NewButton(f); b:SetPoint('TOPLEFT',12+(i-1)*122,-52); b:SetSize(116,28); self.tabs[t]=b end
  self.scroll,self.content,self.pool=W.Scroll(f,88,37,12,30)
  local normalWheel=self.pool.wheel
  self.pool.wheel=function(delta) if not U:WheelZoom(delta) then normalWheel(delta) end end
  self.pool.chartMouseDown=function(button) U:BeginChartDrag(button) end
  self.pool.dotClickAllowed=function(button) return U:ChartClickAllowed(button) end
  self.footer=W.Font(f,11,C.muted); self.footer:SetPoint('BOTTOMLEFT',12,12); self.footer:SetPoint('BOTTOMRIGHT',-30,12); self.footer:SetHeight(18); self.footer:SetWordWrap(false)
  local grip=W.NewButton(f); grip:SetPoint('BOTTOMRIGHT',-3,3); grip:SetSize(19,19); W.ButtonState(grip,'//',nil); grip:SetScript('OnMouseDown',function() f:StartSizing('BOTTOMRIGHT') end); grip:SetScript('OnMouseUp',function() f:StopMovingOrSizing(); S.db.width=f:GetWidth(); S.db.height=f:GetHeight(); U:Render() end)
  f:SetScript('OnShow',function() if S.Combat() then f:Hide(); return end; S.Scan(); U:Render(true) end)
  f:SetScript('OnHide',function() U.chartDrag=nil; W.HideDotHover(U.pool); if U.details then U.details:Hide() end; if U.copyFrame then U.copyFrame:Hide() end end)
  f:SetScript('OnSizeChanged',function() if f:IsShown() and not U.rendering then U.pendingSize=true end end)
  f:SetScript('OnUpdate',function(_,dt) U:UpdateChartDrag(dt); if U.tab=='Analysis' then W.UpdateDotHover(U.pool,dt) end; if U.pendingSize then U.resizeElapsed=(U.resizeElapsed or 0)+dt; if U.resizeElapsed>.15 then U.pendingSize=false; U.resizeElapsed=0; U:Render() end end end)
  if UISpecialFrames then tinsert(UISpecialFrames,'SaritusHealCraftWindow') end
  f:Hide()
end
function U:Toggle()
  if S.Combat() then S.Msg('Available out of combat only.'); return end
  local _,cl=UnitClass('player'); if not S.classes[cl] then S.Msg('No healing data available for this class.'); return end
  self:Create(); self.frame:SetShown(not self.frame:IsShown())
end
function U:Render(resetScroll,viewportOnly)
  if S.Combat() or not self.frame or not self.frame:IsShown() then return end
  if self.rendering then return end; self.rendering=true
  local c=S.Context(); if not c then self.rendering=false; return end
  -- Ordinary redraws invalidate the breakpoint sweep (stats, talents and
  -- selected family may have changed). A viewport-only redraw reuses it.
  if not viewportOnly then self.breakpointCache=nil end
  local scroll=self.scroll; local old=scroll:GetVerticalScroll(); self.activeChart=nil; W.Reset(self.pool)
  local w=math.max(720,self.frame:GetWidth()-44); self.content:SetWidth(w)
  for t,b in pairs(self.tabs) do local name=t; W.ButtonState(b,t,function() U.tab=name; U:Render(true) end,self.tab==t) end
  local overridden=next(S.overrides.stats) or next(S.overrides.talents) or next(S.overrides.sets)
  self.versionLabel:SetText('FOREVER  /  '..L(S.version)); W.ButtonState(self.refreshButton,'Refresh',function() S.Scan(); U:Render() end)
  self.mode:SetText(L(overridden and 'MANUAL OVERRIDES' or S.db.includeBuffs and 'LIVE / BUFFS INCLUDED' or c.baselineValid and 'UNBUFFED BASELINE' or 'BASELINE UNAVAILABLE'))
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
  for i,s in ipairs({{'HEALING POWER','+'..F(c.power)},{(c.classData.critLabel or 'Holy'):upper()..' CRIT',F(c.crit,2)..'%'},{'HASTE',F(c.haste,2)..'%'},{'MANA POOL',F(c.mana)}}) do local x=(i-1)*(cell+5); local r=W.Take(p,'panel'); W.Place(r,p.parent,x,0,cell,54); text(p,x+8,4,cell-16,15,s[1],C.muted,10); text(p,x+8,20,cell-16,29,s[2],C.text,19) end
  return 63
end
function U:ViewControls(w,y)
  local p=self.pool
  W.Button(p,0,y,130,26,'Single target',function() opt('view','single') end,S.db.view=='single'); W.Button(p,136,y,130,26,'Multi-target',function() opt('view','multi') end,S.db.view=='multi')
  W.Button(p,272,y,112,26,'Combined',function() opt('view','combined') end,S.db.view=='combined')
  local x=390
  if w<x+376 then y=y+32; x=0 end
  boolBtn(p,x,y,170,'Include buffs','includeBuffs'); boolBtn(p,x+176,y,200,'Activated conditions','conditional')
  return y+34
end
local cols={{'Spell','name'},{'Rank','rank'},{'Average heal','amount'},{'Mana cost','net'},{'Cast time','cast'},{'HPS','hps'},{'HPM','hpm'}}
function U:Spells(c,w)
  local p=self.pool; local y=self:StatStrip(c,w); y=self:ViewControls(w,y)
  boolBtn(p,0,y,145,'Highest ranks','highest'); boolBtn(p,151,y,142,'Hide unlearned','hideUnlearned'); boolBtn(p,299,y,145,'Hide dominated','hideDominated')
  W.Edit(p,450,y,w-450,25,self.search,function(v) U.search=v; refresh() end,'Search by spell name or rank; Enter to apply.'); y=y+32
  local rows,all=getRows(c); local bestH,bestM=S.Leaders(rows); local widths={w-6*83,58,98,88,86,80,88}; widths[1]=w-(58+98+88+86+80+88)
  local positions={0}; for i=2,7 do positions[i]=positions[i-1]+widths[i-1] end
  for i,v in ipairs(cols) do local key=v[2]; local button=W.Button(p,positions[i],y,widths[i]-1,26,v[1],function() if S.db.sort==key then S.db.descending=not S.db.descending else S.db.sort=key; S.db.descending=key~='name' end; refresh() end,S.db.sort==key); if S.db.sort==key then W.SortIndicator(button,S.db.descending) end end
  y=y+27
  for i,r in ipairs(rows) do
    local f=W.Take(p,'row'); W.Place(f,p.parent,0,y,w,25); f.baseColor=i%2==0 and C.alt or C.panel; f:SetBackdropColor(unpack(f.baseColor)); f.icon:SetTexture(S.Icon(r.spell.id)); f.icon:SetDesaturated(not r.eligible)
    local suffix=(S.RowVariant(r) and ' ('..S.RowVariant(r)..')' or '')..(r.spell.multi and ' ×'..r.targets or ''); if r.spell.kind=='absorb' then suffix=suffix..' [A]' elseif r.spell.kind=='resource' then suffix=suffix..' [Mana]' elseif r.absorption>0 then suffix=suffix..' [+A]' end
    if r.condition then suffix=suffix..' *' end
    local values={S.RowName(r)..suffix,tostring(r.rank),r.spell.kind=='resource' and not r.manaGain and c.class=='DRUID' and '-' or r.manaGain and ('+'..F(r.manaGain)..' Mana') or F(r.amount),F(r.net,r.net%1~=0 and 1 or 0)..(r.refund+r.proc>0 and ' *' or ''),r.cast==0 and L('Instant') or F(r.cast,2)..'s',(r.manaGain or (c.class=='DRUID' and r.spell.kind=='resource')) and '—' or F(r.hps),F(r.hpm,2)}
    for j=1,7 do local t=f.cells[j]; t:ClearAllPoints(); t:SetPoint('LEFT',f,'LEFT',positions[j]+(j==1 and 29 or 5),0); t:SetWidth(widths[j]-(j==1 and 35 or 12)); t:SetHeight(22); t:SetText(values[j]); t:SetWordWrap(false); t:SetTextColor(unpack(not r.eligible and C.muted or ((j==6 and bestH==r or j==7 and bestM==r) and C.accent or (r.condition and C.warn or C.text)))) end
    f:SetScript('OnClick',function() U:Details(r,c) end); y=y+25
  end
  if #rows==0 then text(p,0,y,w,50,'No matching spells. Disable filters or clear search.',C.warn,13,'CENTER'); y=y+50 end
  y=y+8; y=note(p,y,w,L('Average = expected total including crits; [A] = absorption, [+self] = self-healing. HPS = potential per occupied cast second; Mana and HPM use net expected cost. * = conditional or refund/proc. Gray = unlearned. Click a row for details.')..(c.class=='SHAMAN' and L(' Totems use full duration; see delivery HPS and separate Totem analysis.') or c.class=='DRUID' and L(' Swiftmend requires the shown existing HoT; Tranquility is compared separately.') or ''));
  text(p,0,y,w,20,T('%d rows • %d before filters • zero-cost and unlearned spells are excluded from performance leaders',#rows,#all),C.muted,11); return y+24
end
-- Each graph/category/spell family retains its own session viewport.
function U:ChartView(key)
  if not self.chartViews[key] then self.chartViews[key]={zoom=1,x=0,y=0} end
  return self.chartViews[key]
end
function U:ChangeChartView(key,view)
  local old=self:ChartView(key)
  if old.zoom==view.zoom and old.x==view.x and old.y==view.y then return end
  self.chartViews[key]=view; self:Render(false,true)
end
function U:ChartInputAvailable()
  return self.tab=='Analysis' and self.activeChart and not S.Combat() and self.frame:IsShown() and
    not ((self.details and self.details:IsShown()) or (self.copyFrame and self.copyFrame:IsShown()))
end
function U:ChartCursor()
  local plot=self.activeChart
  local sx,sy=S.Safe(GetCursorPosition)
  local scroll=self.scroll
  local left=S.Safe(scroll.GetLeft,scroll); local top=S.Safe(scroll.GetTop,scroll)
  local scale=S.Safe(scroll.GetEffectiveScale,scroll); local offset=scroll:GetVerticalScroll()
  if not (plot and S.Number(sx) and S.Number(sy) and S.Number(left) and S.Number(top) and S.Number(scale) and S.Number(offset)) or scale<=0 then return end
  -- Screen coordinates corrected for frame scale and scroll offset.
  local screenX,screenY=sx/scale-left,top-sy/scale
  if screenX<0 or screenX>scroll:GetWidth() or screenY<0 or screenY>scroll:GetHeight() then return end
  local ax=(screenX-plot.gx)/plot.gw
  local ay=1-(screenY+offset-plot.gy)/plot.gh
  if ax<0 or ax>1 or ay<0 or ay>1 then return end
  return ax,ay,sx,sy,scale
end
function U:WheelZoom(delta)
  if self.chartDrag then return true end
  if not self:ChartInputAvailable() or not S.Safe(IsControlKeyDown) then return false end
  local ax,ay=self:ChartCursor()
  if not ax then return false end
  local plot=self.activeChart
  if delta~=0 then self:ChangeChartView(plot.key,S.ChartZoom(self:ChartView(plot.key),delta>0 and 2 or .5,ax,ay)) end
  return true
end
-- Track the gesture from its initial mouse-down, independently of pooled plot
-- widgets. Redrawing or crossing a point must not interrupt a drag.
function U:BeginChartDrag(button)
  local altLeft=button=='LeftButton' and S.Safe(IsAltKeyDown)
  if button=='LeftButton' then self.suppressChartClick=altLeft and true or false end
  if button~='MiddleButton' and not altLeft then return end
  if not self:ChartInputAvailable() or self.chartDrag then return end
  local plot=self.activeChart
  if self:ChartView(plot.key).zoom<=1 then return end
  local ax,_,sx,sy,scale=self:ChartCursor()
  if not ax then return end
  self.chartDrag={key=plot.key,button=button,x=sx/scale,y=sy/scale,elapsed=0}
  W.HideDotHover(self.pool)
end
function U:ChartClickAllowed(button)
  return not self.chartDrag and not self.suppressChartClick and not S.Safe(IsAltKeyDown)
    and (not button or button=='LeftButton')
end
function U:UpdateChartDrag(dt)
  local drag=self.chartDrag
  if not drag then return end
  local plot=self.activeChart
  if not self:ChartInputAvailable() or plot.key~=drag.key or not S.Safe(IsMouseButtonDown,drag.button) then
    self.chartDrag=nil; return
  end
  drag.elapsed=drag.elapsed+dt
  if drag.elapsed<1/30 then return end
  drag.elapsed=0
  local sx,sy=S.Safe(GetCursorPosition)
  local scale=S.Safe(self.scroll.GetEffectiveScale,self.scroll)
  if not (S.Number(sx) and S.Number(sy) and S.Number(scale)) or scale<=0 then self.chartDrag=nil; return end
  local x,y=sx/scale,sy/scale
  -- Grab the plot and move its contents with the pointer on both axes.
  local dx,dy=(drag.x-x)/plot.gw,(drag.y-y)/plot.gh
  drag.x,drag.y=x,y
  self:ChangeChartView(drag.key,S.ChartPan(self:ChartView(drag.key),dx,dy))
end
local function axisFormat(value,step,minimum)
  local d=minimum
  while step*10^d<.99 and d<3 do d=d+1 end
  return F(value,d)
end
function U:Plot(p,key,gx,gy,gw,gh,maxX,maxY,xDecimals,yDecimals)
  local view=self:ChartView(key); local span=1/view.zoom
  local plot={key=key,gx=gx,gy=gy,gw=gw,gh=gh,
    xmin=maxX*view.x,xmax=maxX*(view.x+span),ymin=maxY*view.y,ymax=maxY*(view.y+span)}
  self.activeChart=plot
  W.ChartArea(p,gx,gy,gw,gh)
  function plot:Contains(x,y)
    return x>=self.xmin and x<=self.xmax and y>=self.ymin and y<=self.ymax
  end
  function plot:Point(x,y)
    return gx+gw*S.Clamp((x-self.xmin)/(self.xmax-self.xmin),0,1),
      gy+gh*(1-S.Clamp((y-self.ymin)/(self.ymax-self.ymin),0,1))
  end
  function plot:Segment(x1,y1,x2,y2,color,width)
    local ax,ay,bx,by=S.ChartClip(x1,y1,x2,y2,self.xmin,self.ymin,self.xmax,self.ymax)
    if ax then
      local px,py=self:Point(ax,ay); local qx,qy=self:Point(bx,by)
      W.Segment(p,px,py,qx,qy,color,width)
    end
  end
  local dx=(plot.xmax-plot.xmin)/5; local dy=(plot.ymax-plot.ymin)/4
  for i=0,5 do
    local xx=gx+gw*i/5; W.Rect(p,xx,gy,1,gh,C.edge)
    text(p,xx-30,gy+gh+4,60,16,axisFormat(plot.xmin+dx*i,dx,xDecimals),C.muted,10,'CENTER')
  end
  for i=0,4 do
    local yy=gy+gh-gh*i/4; W.Rect(p,gx,yy,gw,1,C.edge)
    text(p,0,yy-8,46,16,axisFormat(plot.ymin+dy*i,dy,yDecimals),C.muted,10,'RIGHT')
  end
  return plot
end
-- Colors are presentation only: a spell family retains its color across ranks,
-- target counts, filters, zoom, and localization. Contrasting hues and lightness
-- keep small chart points legible on the dark UI without changing its teal accent.
local function swatch(hex)
  return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,1}
end
local spellPalette={
  PRIEST={
    lesser=swatch("D6DCE5"), heal=swatch("C96DB3"), greater=swatch("E89851"),
    flash=swatch("F5DF7D"), renew=swatch("89CB70"), prayer=swatch("C3B3ED"),
    nova=swatch("E66F69"), penance=swatch("9475DB"), mending=swatch("5ECFE3"),
    shield=swatch("5C99DF"), binding=swatch("E7B7D2"),
    desperate=swatch("F1C4A0"), grace=swatch("E8E9BB"), contingency=swatch("B0A35E"), sacrifice=swatch("9D91A8"),
  },
  SHAMAN={
    hw=swatch("5C99DF"), lhw=swatch("F5DF7D"), chain=swatch("C3B3ED"),
    riptide=swatch("5ECFE3"), stream=swatch("89CB70"), spring=swatch("E89851"),
    tide=swatch("C96DB3"), water=swatch("D6DCE5"),
  },
  DRUID={
    ht=swatch("F5DF7D"), rejuv=swatch("C3B3ED"), regrowth=swatch("89CB70"),
    tranq=swatch("5C99DF"), wildgrowth=swatch("5ECFE3"), swiftmend=swatch("E66F69"),
    innervate=swatch("D6DCE5"),
  },
}
function U:SpellColor(class,spell) return (spellPalette[class] or {})[spell.key] or C.accent end
function U:SpellLegend(p,w,y,c,rows)
  local seen,mixed={},{}; for _,r in ipairs(rows) do if seen[r.spell.key] and S.RowName(r)~=S.RowName(seen[r.spell.key]) then mixed[r.spell.key]=true end; seen[r.spell.key]=r end
  local shown={}; local col=0; local width=w/3
  for _,spell in ipairs(c.classData.spells) do
    if seen[spell.key] and not shown[spell.key] then
      shown[spell.key]=true
      local x=col*width
      W.Rect(p,x,y+7,10,10,self:SpellColor(c.class,spell))
      text(p,x+16,y,width-22,24,mixed[spell.key] and S.DisplaySpellName(spell.id,spell.name) or S.RowName(seen[spell.key]),C.text,12)
      col=col+1; if col==3 then col=0; y=y+24 end
    end
  end
  return y+(col>0 and 24 or 0)+4
end
function U:Analysis(c,w)
  local p=self.pool; local y=self:StatStrip(c,w); y=self:ViewControls(w,y)
  W.Button(p,0,y,166,26,'HPS vs HPM',function() opt('graph','frontier') end,S.db.graph=='frontier'); W.Button(p,172,y,166,26,'Efficiency breakpoints',function() opt('graph','breakpoints') end,S.db.graph=='breakpoints'); W.Button(p,344,y,166,26,'Stat Weights',function() opt('graph','weights') end,S.db.graph=='weights'); y=y+35
  if S.db.graph=='weights' then return self:Weights(c,w,y) end
  local cats=S.db.view=='single' and {{'All',nil},{'Direct','direct'},{'HoT','hot'},{'Channel','channel'},{'Absorb','absorb'},{'Bounce','bounce'}} or {{'All',nil},{'Multi','multi'},{'HoT','hot'},{'Channel','channel'}}
  if c.class=='SHAMAN' then cats=S.db.view=='single' and {{'All',nil},{'Direct','direct'},{'HoT','hot'},{'Totem','totem'}} or {{'All',nil},{'Chain','chain'},{'Totem','totem'}} end
  if c.class=='DRUID' then cats=S.db.view=='single' and {{'All',nil},{'Direct','direct'},{'HoT','hot'},{'Hybrid','hybrid'},{'Channel','channel'}} or {{'All',nil},{'HoT','hot'},{'Channel','channel'}} end
  if S.db.view=='combined' then
    cats={{'All',nil},{'Direct','direct'},{'HoT','hot'}}
    if c.class=='SHAMAN' then
      cats[#cats+1]={'Chain','chain'}; cats[#cats+1]={'Totem','totem'}
    elseif c.class=='DRUID' then
      cats[#cats+1]={'Hybrid','hybrid'}; cats[#cats+1]={'Channel','channel'}
    else
      cats[#cats+1]={'Channel','channel'}; cats[#cats+1]={'Absorb','absorb'}
      cats[#cats+1]={'Bounce','bounce'}; cats[#cats+1]={'Multi','multi'}
    end
  end
  local valid=false; for _,a in ipairs(cats) do if a[2]==self.category then valid=true end end; if not valid then self.category=nil end
  local rows=S.Rows(c,S.db.view); local good={}; for _,r in ipairs(rows) do if r.standard and (self.category and r.category==self.category or not self.category and not r.separate) then good[#good+1]=r end end
  if S.db.graph=='frontier' then
    local x=0; for _,a in ipairs(cats) do local cat=a[2]; if x+95>w then x=0; y=y+30 end; W.Button(p,x,y,95,24,a[1],function() U.category=cat; refresh() end,self.category==cat); x=x+101 end; y=y+32
    local f,dom=S.Frontier(good,self.category); local h,m,b=S.Leaders(good,self.category)
    if not h then return note(p,y,w,'No eligible paid spells in this category. Try another category.',C.warn) end
    local key=c.class..':'..S.db.view..':frontier:'..(self.category or 'all')
    local top=y; local gx=52; local gy=y+18; local gw=w-80; local gh=250
    local mx=math.max(1,math.ceil(m.hpm*1.1)); local my=math.max(100,math.ceil(h.hps*1.1/100)*100)
    local plot=self:Plot(p,key,gx,gy,gw,gh,mx,my,1,0)
    for i=2,#f do plot:Segment(f[i-1].hpm,f[i-1].hps,f[i].hpm,f[i].hps,C.accent,2) end
    for _,r in ipairs(good) do
      if plot:Contains(r.hpm,r.hps) then
        local a,b=plot:Point(r.hpm,r.hps)
        local color=S.db.spellColors and self:SpellColor(c.class,r.spell) or (dom[r.id] and C.muted or C.accent)
        W.Dot(p,a,b,dom[r.id] and 6 or 9,color,label(r),function() U:Details(r,c) end,S.db.view=='combined' and r.targets>1)
      end
    end
    text(p,0,top,w,16,'HPS',C.muted,10); text(p,gx,gy+gh+20,gw,20,'Healing per mana (HPM)',C.muted,11,'CENTER'); y=gy+gh+47
    if S.db.view=='combined' then
      y=note(p,y,w,'Squares = one recipient. Circles = multiple recipients. Each point represents one cast.')
    end
    if S.db.spellColors then
      y=self:SpellLegend(p,w,y,c,good)
      y=note(p,y,w,'Large points and teal line = efficiency frontier; small points = dominated. Hover for spell name; click for details.')
    else
      y=note(p,y,w,'Teal = efficiency frontier; gray = dominated. Hover for spell name; click for details.')
    end
    y=section(p,y,w,'Performance leaders'); for _,a in ipairs({{'Highest HPS',h,F(h.hps)},{'Highest HPM',m,F(m.hpm,2)},{'Balanced',b,b and (F(b.hps)..' HPS / '..F(b.hpm,2)..' HPM') or ''}}) do if a[2] then text(p,0,y,160,24,a[1],C.muted); text(p,170,y,w-360,24,label(a[2]),C.accent,13); text(p,w-185,y,185,24,a[3],C.text,12,'RIGHT'); y=y+26 end end
    for _,a in ipairs(cats) do local cat=a[2]; if cat then local ch,cm=S.Leaders(rows,cat); if ch then text(p,0,y,w,22,L(a[1])..': HPS '..label(ch)..' | HPM '..label(cm),C.muted,11); y=y+22 end end end
    return note(p,y+8,w,'Balanced = geometric mean of HPS/max HPS and HPM/max HPM. Free, long-cooldown racial, unlearned and conditional rows do not compete for normal leaders.')
  end
  local families,seen,scenarios={},{},{}
  for _,r in ipairs(rows) do if r.standard then
    local family=r.spell.key
    if not seen[family] then
      seen[family]=r; families[#families+1]={family,S.RowName(r)}
      scenarios[family]={list={},byKey={}}
    end
    local group=scenarios[family]; local id=S.ScenarioKey(r)
    if not group.byKey[id] then group.byKey[id]=r; group.list[#group.list+1]=r end
  end end
  if #families==0 then return note(p,y,w,'No eligible paid spells for breakpoint analysis.',C.warn) end
  if not seen[self.breakFamily] then self.breakFamily=families[1][1] end
  local x=0
  for _,a in ipairs(families) do
    local group=scenarios[a[1]]
    local name=#group.list==1 and a[2] or S.DisplaySpellName(seen[a[1]].spell.id,seen[a[1]].name)
    local bw=math.min(w,math.max(122,#name*7+16)); if x+bw>w then x=0; y=y+30 end
    local key=a[1]; W.Button(p,x,y,bw,25,name,function() U.breakFamily=key; refresh() end,self.breakFamily==key); x=x+bw+6
  end
  y=y+34
  local group=scenarios[self.breakFamily]
  self.breakScenario=self.breakScenario or {}
  local familyKey=c.class..':'..S.db.view..':'..self.breakFamily
  local selection=self.breakScenario[familyKey]
  if not group.byKey[selection] then selection=S.ScenarioKey(group.list[1]); self.breakScenario[familyKey]=selection end
  local representative=group.byKey[selection]
  if #group.list>1 then
    x=0
    for _,r in ipairs(group.list) do
      local id=S.ScenarioKey(r)
      local name='×'..r.targets
      if r.targetScenario and r.targetScenario.selfMode=='extra' then name=name..L(' [+self]')
      elseif r.targetScenario and r.targetScenario.selfMode=='included' then name=name..L(' [Oracle]') end
      local bw=math.max(55,#name*7+16); if x+bw>w then x=0; y=y+29 end
      W.Button(p,x,y,bw,24,name,function() U.breakScenario[familyKey]=id; refresh() end,selection==id); x=x+bw+6
    end
    y=y+32
  end
  local key=c.class..':'..S.db.view..':breakpoints:'..self.breakFamily..':'..selection
  local targets=representative.targetScenario or representative.targets
  local pinned
  if S.db.view=='combined' then
    local hint=false
    local pin=self.breakPin
    local other=pin and pin.class==c.class and scenarios[pin.family]
    local row=other and other.byKey[pin.selection]
    if row then
      W.Button(p,0,y,175,25,'Clear comparison',function() U.breakPin=nil; refresh() end)
      text(p,184,y,w-184,25,L('Pinned')..': '..S.RowName(row)..' ×'..row.targets,C.accent,12)
      if pin.family~=self.breakFamily or pin.selection~=selection then
        pinned=row; key=key..':pin:'..pin.family..':'..pin.selection
      else
        hint=true
      end
    else
      self.breakPin=nil
      W.Button(p,0,y,175,25,'Pin comparison',function()
        U.breakPin={class=c.class,family=representative.spell.key,selection=selection}; refresh()
      end)
    end
    y=y+32
    if hint then y=note(p,y,w,'Select another spell or target count to compare.') end
  end
  local cached=self.breakpointCache
  if not cached or cached.key~=key then
    local family,breaks,limit=S.Breakpoints(c,self.breakFamily,nil,targets)
    cached={key=key,family=family,breaks=breaks,limit=limit}; self.breakpointCache=cached
    if pinned then
      cached.pinFamily,cached.pinBreaks=S.Breakpoints(c,pinned.spell.key,limit,pinned.targetScenario or pinned.targets)
    end
  end
  local family,breaks,limit=cached.family,cached.breaks,cached.limit
  if #family==0 then return note(p,y,w,'No eligible ranks.',C.warn) end
  local top=y; local gx,gy,gw,gh=52,y+18,w-80,260; local maxY=1; local palette={{.47,.76,.66,1},{.45,.65,.90,1},{.86,.68,.38,1},{.75,.54,.85,1},{.88,.5,.5,1},{.55,.75,.45,1}}
  local cx=S.Copy(c)
  local curves=family
  if pinned then
    curves={{ranks=family,color=C.accent},{ranks=cached.pinFamily,color={1,.76,.35,1}}}
  end
  local function value(v,hp)
    cx.power=hp
    if not v.ranks then
      local r=S.RecalculateRow(v.row,cx)
      return r.hpm or 0,r
    end
    local best
    for _,rank in ipairs(v.ranks) do
      local r=S.RecalculateRow(rank.row,cx)
      if r.hpm and (not best or r.hpm>best.hpm) then best=r end
    end
    return best and best.hpm or 0,best
  end
  for _,v in ipairs(curves) do maxY=math.max(maxY,(value(v,limit))) end
  maxY=math.ceil(maxY*1.1)
  local plot=self:Plot(p,key,gx,gy,gw,gh,limit,maxY,0,1)
  for i,v in ipairs(curves) do
    local color=v.color or palette[(i-1)%#palette+1]; local prevX=plot.xmin; local prevY=value(v,prevX)
    for j=1,48 do
      local hp=plot.xmin+(plot.xmax-plot.xmin)*j/48; local hpm=value(v,hp)
      plot:Segment(prevX,prevY,hp,hpm,color,pinned and 2.5 or 1.7); prevX,prevY=hp,hpm
    end
    local hpm,row=value(v,c.power)
    if row and plot:Contains(c.power,hpm) then
      local px,py=plot:Point(c.power,hpm); W.Dot(p,px,py,7,color,label(row)..' HPM '..F(hpm,3))
    end
  end
  if c.power>=plot.xmin and c.power<=plot.xmax then
    local px=plot:Point(c.power,plot.ymin); W.Rect(p,px,gy,1,gh,C.text)
  end
  text(p,0,top,w,16,'HPM',C.muted,10); y=gy+gh+30
  text(p,0,y,w,20,T('Current healing power: %s  |  Healing power on X-axis; HPM on Y-axis',F(c.power)),C.muted,11,'CENTER'); y=y+26
  if pinned then y=note(p,y,w,'Each line shows the best HPM at each healing power. Gold marks the pinned spell.') end
  for i,v in ipairs(curves) do
    local hpm,row=value(v,c.power)
    W.Rect(p,0,y+8,10,10,v.color or palette[(i-1)%#palette+1])
    text(p,18,y,w-120,24,label(row),C.text,12)
    text(p,w-105,y,105,24,F(hpm,3)..' HPM',C.text,12,'RIGHT'); y=y+24
  end
  local function transitions(title,list,scenario)
    y=section(p,y+8,w,title)
    for i,b in ipairs(list) do
      local r=S.Calculate(b.spell,c,scenario,false)
      local name=S.RowName(r)..(pinned and ' ×'..r.targets or '')
      text(p,0,y,w,24,T('%s healing power -> %s rank %d',i==1 and L('From 0') or L('At ~')..F(b.power,1),name,b.spell.rank),C.accent,12); y=y+24
    end
  end
  transitions('Optimal rank transitions (same spell family)',breaks,targets)
  if pinned then
    transitions(L('Pinned rank transitions'),cached.pinBreaks,pinned.targetScenario or pinned.targets)
    return note(p,y,w,'Both scenarios assume full duration. Very narrow rank transitions may be missed.')
  end
  return note(p,y,w,T('Calculated for %d healing targets using the selected scenario and full effect duration. Very narrow rank transitions may be missed by numerical sampling.',representative.targets))
end
-- A single score scale represents absolute improvement, not a row-normalized percentage.
local function compactNumber(v,digits)
  local value=string.format('%.'..digits..'g',v)
  return S.Language()=='deDE' and (value:gsub('%.',',')) or value
end
local function impactText(v,precision)
  if not S.Number(v) then return '-' end
  if math.abs(v)>=100000 then return compactNumber(v,4) end
  if v==0 then return F(0,precision or 1) end
  local d=precision or 1; while math.abs(v)*10^d<.5 and d<6 do d=d+1 end
  if math.abs(v)*10^d<.5 then return (v<0 and '>' or '<')..F(v<0 and -.000001 or .000001,6) end
  return F(v,d)
end
local function impactColor(v,maxAbs)
  if not v or v==0 or maxAbs<=0 then return C.alt end
  local k=.14+.86*math.abs(v)/maxAbs
  return v>0 and {.08+.10*k,.14+.39*k,.13+.20*k,1} or {.15+.42*k,.09+.07*k,.10+.06*k,1}
end
function U:Weights(c,w,y)
  local p=self.pool; local q=S.db; local metric=q.weightMetric; local duration=q.weightDuration
  local mw=(w-24)/5
  for i,def in ipairs(S.weightMetrics) do
    local key=def[1]; W.Button(p,(i-1)*(mw+6),y,mw,26,def[2],function() opt('weightMetric',key) end,metric==key)
  end
  y=y+34
  if metric=='total' then
    text(p,0,y,144,25,'Fight length (min)',C.muted)
    for i,minutes in ipairs({1,3,5,8,10}) do
      W.Button(p,148+(i-1)*58,y,52,25,minutes..'m',function() opt('weightDuration',minutes*60) end,duration==minutes*60)
    end
    W.Edit(p,444,y,90,25,F(duration/60,4),function(v)
      local t=S.ParseNumber(v); if S.Number(t) then opt('weightDuration',S.Clamp(S.Round(t*60),30,1200)) else refresh() end
    end,'Custom fight length in minutes (0.5-20); Enter to apply.')
    y=y+32
  end
  boolBtn(p,0,y,145,'Highest ranks','highest'); boolBtn(p,151,y,142,'Hide unlearned','hideUnlearned')
  W.Edit(p,299,y,w-299,25,self.search,function(v) U.search=v; refresh() end,'Search by spell name or rank; Enter to apply.')
  y=y+32
  local all,ref,maxAbs=S.StatWeights(c,metric,duration,q.view)
  if q.view=='multi' or q.view=='combined' then
    local counts={[0]=true}; for _,r in ipairs(all) do counts[r.targets]=true end
    local filterKey=q.view=='combined' and 'combinedTargets' or 'weightTargets'
    if not counts[q[filterKey]] then q[filterKey]=0 end
    text(p,0,y,144,25,'Targets',C.muted)
    local x=148
    for i=0,6 do if counts[i] then
      local n=i; W.Button(p,x,y,52,25,n==0 and 'All' or tostring(n),function() opt(filterKey,n) end,q[filterKey]==n); x=x+58
    end end
    y=y+32
  end
  local filters={highest=q.highest,hideUnlearned=q.hideUnlearned,search=self.search}
  local rows=S.Filter(all,filters)
  local targetFilter=q.view=='combined' and q.combinedTargets or q.view=='multi' and q.weightTargets or 0
  if targetFilter>0 then
    local selected={}; for _,r in ipairs(rows) do if r.targets==targetFilter then selected[#selected+1]=r end end; rows=selected
  end
  S.SortWeights(rows,q.weightSort,q.weightDescending)
  text(p,0,y,w,20,T('Impact Score (bp) per +1 stat | Reference: %s %s',compactNumber(ref,7),L(metric=='total' and 'Total healing' or metric=='amount' and 'Average heal' or metric=='endurance' and 'Seconds' or metric:upper())),C.accent,11)
  y=y+23
  text(p,0,y,w,18,'Green = gain | Red = loss | Gray = no gain | - = not applicable',C.muted,11)
  y=y+22
  local first=math.max(220,math.floor(w*.32)); local cell=(w-first)/6
  local function header(x,width,name,key)
    local btn=W.Button(p,x,y,width-1,26,name,function()
      if q.weightSort==key then q.weightDescending=not q.weightDescending else q.weightSort=key; q.weightDescending=key~='name' end
      refresh()
    end,q.weightSort==key)
    if q.weightSort==key then W.SortIndicator(btn,q.weightDescending) end
  end
  header(0,first,'Spell','name')
  local shortGerman={intellect='Weight Int',spirit='Weight Spirit',crit='Weight Crit',haste='Weight Haste'}
  for i,def in ipairs(S.weightStats) do header(first+(i-1)*cell,cell,(S.Language()=='deDE' and shortGerman[def[1]]) or def[3],def[1]) end
  y=y+28
  for i,r in ipairs(rows) do
    local name=label(r)..(r.condition and ' *' or '')
    W.WeightCell(p,0,y,first-1,25,name,i%2==0 and C.alt or C.panel,function() U:Details(r,c) end,not r.eligible,true)
    for j,def in ipairs(S.weightStats) do
      local a=r.weights[def[1]]
      W.WeightCell(p,first+(j-1)*cell,y,cell-1,25,impactText(a.score),impactColor(a.score,maxAbs),function() U:Details(r,c) end,not r.eligible or a.score==nil)
    end
    y=y+27
  end
  if #rows==0 then text(p,0,y,w,44,'No matching spells. Disable filters or clear search.',C.warn,13,'CENTER'); y=y+48 end
  y=y+5
  y=note(p,y,w,'Impact Score = absolute gain per stat point / shared reference x 10000. The reference is automatically reduced when typical nonzero scores are below 1 bp. Click a cell for spell details.')
  if metric=='total' or metric=='endurance' then
    y=note(p,y,w,'Time model: full starting mana, repeated use of one spell, five-second-rule regeneration, full utilization and supported refunds. Cooldowns and delivery times are respected; frequent casts use fractional expected values. HoTs may be spread across targets. No potions or mixed rotations.')
    y=note(p,y,w,'Dependent, triggered and temporary-condition spells have no sustained estimate. Endurance is not applicable when casting is sustainable. Remove temporary cast buffs for time-based comparisons.')
  end
  return y
end
function U:Character(c,w)
  local p=self.pool; local live=S.live; local y=self:StatStrip(c,w)
  boolBtn(p,0,y,170,'Include buffs','includeBuffs'); W.Button(p,176,y,216,25,'Capture unbuffed baseline',function() S.CaptureBaseline(); refresh() end); W.Button(p,398,y,158,25,'Reset overrides',resetOverrides); y=y+34
  y=note(p,y,w,'For a true unbuffed baseline, remove temporary stat buffs and click Capture. Baseline is valid only for the same equipment, talents and level. Overrides are absolute effective values; blank + Enter restores automatic data.')
  y=section(p,y,w,'Statistics'); text(p,0,y,w*.40,22,'Statistic',C.muted,11); text(p,w*.40,y,w*.18,22,'Detected',C.muted,11,'RIGHT'); text(p,w*.61,y,w*.17,22,'Effective',C.muted,11,'RIGHT'); text(p,w*.80,y,w*.20,22,'Override',C.muted,11,'CENTER'); y=y+23
  for _,a in ipairs({{'level','Level',1,60,0},{'power','Healing power',0,5000,1},{'crit',T('%s crit (%%)',L(c.classData.critLabel or 'Holy')),0,100,2},{'haste','Haste (%)',0,200,2},{'spirit','Spirit',0,3000,0},{'intellect','Intellect',0,3000,0},{'mana','Maximum mana',0,100000,0}}) do
    local k=a[1]; text(p,0,y,w*.4,26,a[2]); text(p,w*.40,y,w*.18,26,F(live[k],a[5]),C.muted,12,'RIGHT'); text(p,w*.61,y,w*.17,26,F(c[k],a[5]),S.overrides.stats[k]~=nil and C.warn or C.text,12,'RIGHT')
    W.Edit(p,w*.81,y+1,w*.19,24,S.overrides.stats[k]~=nil and tostring(S.overrides.stats[k]):gsub('%.',S.Language()=='deDE' and ',' or '.') or '',function(v) local n=S.ParseNumber(v); if v=='' then S.overrides.stats[k]=nil elseif S.Number(n) then S.overrides.stats[k]=S.Clamp(n,a[3],a[4]); if k=='level' then S.overrides.stats[k]=S.Round(S.overrides.stats[k]) end else S.Msg('Enter a number or leave blank.') end; refresh() end,'Enter absolute override; empty restores live value.'); y=y+30
  end
  y=note(p,y,w,'Effective crit includes applicable talent bonuses automatically. A character crit override represents a hypothetical final value.',C.muted)
  text(p,0,y,w,24,T('Detected mana regen: %s MP5 outside / %s MP5 inside five-second rule',F(live.regen,1),F(live.castingRegen,1)),C.muted,11); y=y+28
  y=section(p,y+8,w,'Healing-relevant talents'); y=note(p,y,w,'Detected talent ranks are read from the active Forever trait tree. +/- simulates the rank independently; this is not a legal-build planner. Yellow = overridden; ? = talent not recognized by the client scan.')
  for _,a in ipairs(c.classData.talents) do
    local k=a[1]; local v=c.talents[k] or 0; local detected=live.talents[k] or 0
    text(p,0,y,w-272,25,S.TalentName(a,live.talentNames)..(live.talentSeen[k] and '' or '  [?]'),S.overrides.talents[k]~=nil and C.warn or C.text)
    text(p,w-270,y,90,25,L('Live')..' '..detected..'/'..a[3],C.muted,11,'RIGHT')
    W.Button(p,w-173,y,28,25,'-',function() S.overrides.talents[k]=math.max(0,v-1); refresh() end)
    text(p,w-142,y,48,25,v..'/'..a[3],C.accent,12,'CENTER')
    W.Button(p,w-91,y,28,25,'+',function() S.overrides.talents[k]=math.min(a[3],v+1); refresh() end)
    W.Button(p,w-60,y,60,25,'Reset',function() S.overrides.talents[k]=nil; refresh() end); y=y+29
  end
  y=section(p,y+8,w,'Equipment and healing set bonuses')
  text(p,0,y,w,24,T('%d equipped items detected. Static gear/enchants are already included in client stats.',#live.equipment),C.muted,11); y=y+27
  for _,s in ipairs(c.classData.sets) do
    text(p,0,y,w,25,T('%s  •  %d pieces',S.SetName(s),live.sets[s.key] or 0),C.accent,13); y=y+26
    for _,b in ipairs(s.bonuses) do local k=s.key..':'..b[1]; local active=(live.sets[s.key] or 0)>=b[1]; local val=S.overrides.sets[k]; if val==nil then val=active end
      local bonusText=text(p,0,y,w-240,25,T('%dpc  %s',b[1],L(b[2])),C.text,12,'LEFT',true); local rowHeight=25; if bonusText.label.GetStringHeight then rowHeight=math.max(rowHeight,math.ceil(bonusText.label:GetStringHeight())+4) end; bonusText:SetHeight(rowHeight); text(p,w-240,y,90,25,active and 'Active' or 'Inactive',C.muted,11,'RIGHT'); W.Button(p,w-143,y,78,25,val and 'Enabled' or 'Disabled',function() S.overrides.sets[k]=not val; refresh() end,val); W.Button(p,w-60,y,60,25,'Reset',function() S.overrides.sets[k]=nil; refresh() end); y=y+rowHeight+4
    end
  end
  if c.class=='DRUID' and live.relicID then
    local idol; for _,item in ipairs(live.equipment) do if item.slot==18 then idol=item.name end end
    text(p,0,y,w,25,T('Equipped idol: %s',idol or tostring(live.relicID)),C.accent,13); y=y+28
  end
  y=section(p,y+8,w,'Detected helpful auras'); if #live.auras==0 then text(p,0,y,w,24,'No helpful auras detected.',C.muted); y=y+26 end
  for _,a in ipairs(live.auras) do text(p,0,y,w,22,a.name..'  (#'..tostring(a.id)..')',C.muted,11); y=y+23 end
  return y
end
function U:Settings(c,w)
  local p=self.pool; local y=section(p,0,w,'Display preferences')
  text(p,0,y,w-385,26,'Language')
  for i,choice in ipairs({{'auto','Automatic'},{'enUS','English'},{'deDE','Deutsch'}}) do
    local id=choice[1]
    W.Button(p,w-384+(i-1)*129,y,125,26,choice[2],function()
      S.db.language=id
      if U.details then U.details:Hide() end; if U.copyFrame then U.copyFrame:Hide() end
      if GameTooltip then GameTooltip:Hide() end
      -- Rebuild user-facing scan messages, not the hypothetical character.
      S.Scan(); U:Render()
    end,S.db.language==id)
  end
  y=y+34; y=note(p,y,w,'Automatic follows the game client. Choose a language to override it; changes apply immediately.')
  local opts={{'minimap','Show minimap launcher'},{'spellColors','Color spells in HPS vs HPM'}}
  for _,a in ipairs(opts) do local k=a[1]; text(p,0,y,w-110,26,a[2]); W.Button(p,w-100,y,100,25,S.db[k] and 'On' or 'Off',function() S.db[k]=not S.db[k]; if k=='minimap' and S.minimap then S.minimap:SetShown(S.db.minimap) end; refresh() end,S.db[k]); y=y+30 end
  text(p,0,y,w-110,25,'Window scale (0.7–1.3)'); W.Edit(p,w-100,y,100,25,tostring(S.db.scale):gsub('%.',S.Language()=='deDE' and ',' or '.'),function(v) local n=S.ParseNumber(v); if S.Number(n) then S.db.scale=S.Clamp(n,.7,1.3); U.frame:SetScale(S.db.scale); refresh() end end); y=y+32
  W.Button(p,0,y,140,25,'Reset window',function() U.frame:ClearAllPoints(); U.frame:SetPoint('CENTER'); U.frame:SetSize(930,650); U.frame:SetScale(1); S.db.width=930;S.db.height=650;S.db.scale=1;S.db.point='CENTER';S.db.relativePoint='CENTER';S.db.x=0;S.db.y=0;refresh() end); y=y+38
  y=section(p,y,w,'Hypothetical conditions'); y=note(p,y,w,'Enable individual conditions to evaluate a separate activated result. If several are enabled they are evaluated together; toggle off any that are not applicable. They do not affect the baseline performance leaders.')
  for _,a in ipairs(c.classData.conditions or {{'litany','Litany of Light: different previous heal'}, {'hope','Renewed Hope: Weakened Soul target'}, {'infusion','Power Infusion: active'}, {'inner','Inner Focus: next cast free'}, {'nova','Searing Light: free Holy Nova proc'}, {'redemption','Spirit of Redemption: free spell'}}) do local k=a[1]; text(p,0,y,w-110,25,a[2]); W.Button(p,w-100,y,100,25,S.conditions[k] and 'On' or 'Off',function() S.conditions[k]=not S.conditions[k]; refresh() end,S.conditions[k]); y=y+29 end
  y=section(p,y,w,'Diagnostics and exports')
  text(p,0,y,w,23,T('Client build: %s | Addon: %s | Data: %s',tostring(c.build),L(S.version),S.dataBuild),C.muted,11); y=y+26
  for _,v in ipairs(c.warnings) do y=note(p,y,w,v,C.warn) end
  W.Button(p,0,y,180,27,'Copy diagnostics',function() U:CopyText(S.DiagnosticText(c),'Character diagnostics') end); W.Button(p,186,y,230,27,'Copy all spell data',function() local all=S.Rows(c,'combined'); U:CopyText(S.ExportSpells(c,all),'All spell data (TSV)') end); y=y+37
  return y
end
function U:Modal(which,title,width,height)
  local f=self[which]
  if not f then
    f=W.Frame(self.frame); self[which]=f; f:SetFrameStrata('DIALOG'); f:SetFrameLevel(self.frame:GetFrameLevel()+30); W.Paint(f,C.bg,C.accent); f:EnableMouse(true); f:SetClampedToScreen(true)
    f.title=W.Font(f,15,C.accent); f.title:SetPoint('TOPLEFT',12,-9); f.title:SetPoint('TOPRIGHT',-48,-9); f.title:SetHeight(22)
    local close=W.NewButton(f); close:SetPoint('TOPRIGHT',-8,-7); close:SetSize(29,25); W.ButtonState(close,'X',function() f:Hide() end)
  end
  f:ClearAllPoints(); f:SetPoint('CENTER',self.frame); f:SetSize(width,height); f.title:SetText(L(title)); f:Show(); return f
end
function U:CopyText(value,title)
  if S.Combat() then return end
  local f=self:Modal('copyFrame',title,math.min(740,self.frame:GetWidth()-36),math.min(480,self.frame:GetHeight()-36))
  if not f.edit then
    local sc=CreateFrame('ScrollFrame',nil,f,'UIPanelScrollFrameTemplate'); sc:SetPoint('TOPLEFT',12,-42); sc:SetPoint('BOTTOMRIGHT',-30,38)
    local e=CreateFrame('EditBox',nil,sc); f.edit=e; e:SetMultiLine(true); e:SetAutoFocus(false); e:SetFontObject(ChatFontNormal); e:SetWidth(sc:GetWidth()); e:SetMaxLetters(0); sc:SetScrollChild(e); e:SetScript('OnEscapePressed',function() f:Hide() end); f.sc=sc
    local t=W.Font(f,11,C.muted); t:SetPoint('BOTTOMLEFT',12,12); f.copyHint=t
  end
  f.copyHint:SetText(L('Ctrl+A, Ctrl+C (Cmd+A, Cmd+C on Mac). Paste into your report.')); f.edit:SetWidth(f.sc:GetWidth()); f.edit:SetText(value); f.edit:SetFocus(); f.edit:HighlightText()
end
function U:Details(r,c)
  if S.Combat() then return end
  local w=math.min(660,self.frame:GetWidth()-36); local h=math.min(570,self.frame:GetHeight()-36)
  local f=self:Modal('details',label(r)..(r.condition and L(' • activated') or ''),w,h)
  if not f.scroll then f.scroll,f.content,f.pool=W.Scroll(f,39,12,12,30) end
  w=w-44; f.content:SetWidth(w); local p=f.pool; W.Reset(p); local y=0
  local function line(a,b,col)
    local left=text(p,0,y,w*.60-8,24,a,C.muted,12,'LEFT',true); local right=text(p,w*.60,y,w*.40,24,b,col or C.text,12,'RIGHT',true)
    local height=24; if left.label.GetStringHeight then height=math.max(height,math.ceil(left.label:GetStringHeight())+4,math.ceil(right.label:GetStringHeight())+4) end
    left:SetHeight(height); right:SetHeight(height); y=y+height+1
  end
  line('Availability',r.eligible and 'Learned / available' or 'Hypothetical',r.eligible and C.accent or C.warn); line('Effect type',r.holyBinding and 'Multi-target' or (r.targets==1 and (r.spell.kind=='group' or r.spell.kind=='chain')) and 'direct' or r.spell.kind); if r.spell.kind~='resource' then line('Healing targets',tostring(r.targets)) end; line('Spell ID / learned at level',r.spell.id..' / '..r.spell.level)
  local mismatch=S.ModelMismatch(r,c)
  if mismatch then
    local warning={L('Warning: Normal spell model differs from client data.')}
    if mismatch.cost then warning[#warning+1]=T('Mana cost: model %s, client %s.',F(mismatch.cost.model),F(mismatch.cost.client)) end
    if mismatch.cast then warning[#warning+1]=T('Cast time: model %s s, client %s s.',F(mismatch.cast.model,3),F(mismatch.cast.client,3)) end
    y=note(p,y+4,w,table.concat(warning,'\n'),C.warn)
  end
  y=section(p,y+4,w,'Expected potential'); line('Average total (healing + absorption)',F(r.amount,2),C.accent); line('Healing only',F(r.heal,2)); line('Absorption only',F(r.absorption,2)); if r.holyBinding then line('Primary target healing',F(r.perTarget,2)); line('Holy Binding self-healing',F(r.binding,2)) end; if (r.oracleHealing or 0)>0 then line('Base spell healing',F(r.primaryHealing,2)); line('Expected Oracle self-healing',F(r.oracleHealing,2)) end; if r.aegis>0 then line('Expected Divine Aegis absorption',F(r.aegis,2)) end
  if r.sourceSpell then line('Required existing HoT',S.RowVariant(r)) end
  if r.directHeal~=nil then line('Expected direct healing',F(r.directHeal,2)); line('Expected periodic healing',F(r.periodicHeal,2)); if r.bloomHeal>0 then line('Bloom on natural expiry',F(r.bloomHeal,2)) end end
  if r.firstTick and r.lastTick and math.abs(r.firstTick-r.lastTick)>.01 then line('First / last tick (per target)',F(r.firstTick,2)..' / '..F(r.lastTick,2)) end
  if r.manaGain then line('Mana gained (estimated)',F(r.manaGain)); if r.healthCost then line('Health sacrificed',F(r.healthCost)) end; if r.resourceTick then line('Mana per pulse / charge',F(r.resourceTick,2)) end; if r.partyMana then line('Maximum party mana (gross)',F(r.partyMana,2)) end end
  for i,v in ipairs(r.jumpHeals or {}) do line(T('Expected heal: target %d',i),F(v,2)) end
  if r.duration then line('Effect duration',F(r.duration)..'s') end; if r.ticks then line('Pulses / ticks / charges',F(r.ticks)) end
  line('Per event / target expected',F(r.perTarget,2)); if r.tick then line('Expected healing per tick / volley / trigger',F(r.tick,2)) end
  line('HPS (cast / GCD)',F(r.hps,2)); line('HPM (net mana)',F(r.hpm,3)); line('Delivery HPS',r.spell.kind=='bounce' and 'Variable' or F(r.delivery,2)); line('Cooldown HPS',r.cooldown>0 and F(r.cooldownHPS,2) or '—');
  y=section(p,y+4,w,'Healing breakdown'); line('Base mean (with modeled level growth)',F(r.base,2)); line('Level growth added per endpoint',F(r.growth,2)); line((r.spell.kind=='hot' or c.class=='DRUID') and 'Normal min / max (per target, full effect)' or 'Normal min / max (per event)',F(r.min,2)..' – '..F(r.max,2)); line('Normal healing total, before secondary effects',F(r.normal,2)); line('Healing power',F(c.power,2)); line('Base coefficient',F(r.coefficient*100,3)..'%'); line('Downrank multiplier',F(r.penalty*100,2)..'%'); line('Effective coefficient',F(r.effectiveCoefficient*100,3)..'%'); line('Bonus from healing power per event',F(r.bonus,2)); if c.class~='DRUID' then line('Healing modifier multiplier',F(r.modifier,4)) end; line('Critical strike chance',F(r.crit*100,2)..'%')
  y=section(p,y+4,w,'Mana and timing'); line('Initial mana cost',F(r.cost,2)); line('Conditional refund',F(r.refund,2)); line('Expected set proc return',F(r.proc,2)); line('Net expected cost',F(r.net,2)); line('Cast / channel time',F(r.cast,3)..'s'); line('Global cooldown',F(r.gcd,3)..'s'); line('Occupied time',F(r.occupied,3)..'s'); line('Cooldown',F(r.cooldown,2)..'s'); line('Mana spent / second',F(r.mps,2)); line('Casts per starting mana pool',F(r.casts)); line('Potential per starting mana pool',F(r.poolHealing,2))
  if r.cooldown2HoTs then
    line('Cooldown with 2 own HoTs',F(r.cooldown2HoTs,2)..'s')
    if r.cooldown3HoTs then line('Cooldown with 3 own HoTs',F(r.cooldown3HoTs,2)..'s') end
    y=note(p,y,w,'Idol of Synthesis: the main cooldown assumes only the required HoT. Additional own active HoTs at cast time reduce it further.')
  end
  -- Keep spell-specific mechanics and requirements without generic confidence text.
  if r.spell.condition and r.spell.condition~='' then y=note(p,y+4,w,r.spell.condition) end
  if r.effectNotes then for _,desc in ipairs(r.effectNotes) do y=note(p,y+4,w,desc) end
  elseif r.effectNote and r.effectNote~='' then y=note(p,y+4,w,r.effectNote) end
  y=y+8
  f.content:SetHeight(math.max(y,f.scroll:GetHeight())); f.scroll:UpdateScrollChildRect(); f.scroll:SetVerticalScroll(0)
end

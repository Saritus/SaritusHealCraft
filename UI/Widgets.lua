local _, S=...
local W={}; S.W=W
W.color={bg={.065,.07,.08,1},panel={.095,.105,.12,1},alt={.115,.125,.14,1},edge={.23,.25,.28,1},text={.89,.9,.92,1},muted={.58,.62,.67,1},accent={.47,.76,.66,1},warn={.96,.71,.36,1},red={.9,.45,.43,1}}
function W.Paint(f,bg,border)
  f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
  f:SetBackdropColor(unpack(bg or W.color.panel)); f:SetBackdropBorderColor(unpack(border or W.color.edge))
end
function W.Frame(parent,kind)
  return CreateFrame(kind or 'Frame',nil,parent,'BackdropTemplate')
end
function W.Font(parent,size,color,align)
  local t=parent:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
  local path=STANDARD_TEXT_FONT or (GameFontHighlightSmall and GameFontHighlightSmall:GetFont()) or 'Fonts\\FRIZQT__.TTF'
  t:SetFont(path,size or 12,''); t:SetTextColor(unpack(color or W.color.text)); t:SetJustifyH(align or 'LEFT'); t:SetJustifyV('MIDDLE'); return t
end
function W.Place(f,p,x,y,w,h)
  f:ClearAllPoints(); f:SetPoint('TOPLEFT',p,'TOPLEFT',x,-y); f:SetSize(math.max(1,w),math.max(1,h)); f:Show()
end
function W.NewButton(parent)
  local b=W.Frame(parent,'Button'); W.Paint(b)
  b.label=W.Font(b,12); b.label:SetPoint('LEFT',8,0); b.label:SetPoint('RIGHT',-8,0); b.label:SetJustifyH('CENTER')
  b:SetScript('OnEnter',function(self) self:SetBackdropColor(.17,.21,.23,1) end)
  b:SetScript('OnLeave',function(self) self:SetBackdropColor(unpack(self.baseColor or W.color.panel)) end)
  return b
end
function W.ButtonState(b,text,fn,active)
  if b.sortBars then for _,bar in ipairs(b.sortBars) do bar:Hide() end end
  b.label:ClearAllPoints(); b.label:SetPoint('LEFT',8,0); b.label:SetPoint('RIGHT',-8,0)
  b.label:SetText(S.L(text)); b.label:SetTextColor(unpack(active and W.color.accent or W.color.text)); b.baseColor=active and {.15,.23,.22,1} or W.color.panel
  b:SetBackdropColor(unpack(b.baseColor)); b:SetBackdropBorderColor(unpack(active and W.color.accent or W.color.edge)); b:SetScript('OnClick',fn)
end
-- Native solid textures form a tiny triangle without relying on glyph coverage.
function W.SortIndicator(b,descending)
  b.sortBars=b.sortBars or {}
  b.label:ClearAllPoints(); b.label:SetPoint('LEFT',6,0); b.label:SetPoint('RIGHT',-18,0)
  for i=1,4 do
    local bar=b.sortBars[i]
    if not bar then bar=b:CreateTexture(nil,'OVERLAY'); b.sortBars[i]=bar end
    bar:ClearAllPoints(); bar:SetPoint('CENTER',b,'RIGHT',-10,3.0-(i-1)*2)
    bar:SetSize(descending and (10-2*i) or (2*i),2)
    bar:SetColorTexture(unpack(W.color.accent)); bar:Show()
  end
end
function W.NewEdit(parent)
  local e=CreateFrame('EditBox',nil,parent,'BackdropTemplate'); W.Paint(e,W.color.bg); e:SetAutoFocus(false); e:SetFontObject(GameFontHighlightSmall); e:SetTextInsets(7,7,0,0); e:SetMaxLetters(90)
  e:SetScript('OnEscapePressed',function(self) self:ClearFocus() end); return e
end
function W.Pool(parent)
  return {parent=parent,items={},used={}}
end
function W.Reset(pool)
  W.HideDotHover(pool)
  for _,list in pairs(pool.items) do for _,f in ipairs(list) do if f.ClearFocus then f:ClearFocus() end; f:Hide() end end
  pool.used={}
end
function W.Take(pool,kind)
  local i=(pool.used[kind] or 0)+1; pool.used[kind]=i; local list=pool.items[kind] or {}; pool.items[kind]=list
  if list[i] then return list[i] end
  local p=pool.parent; local f
  if kind=='text' then f=W.Frame(p); f.label=W.Font(f,12); f.label:SetAllPoints(f)
  elseif kind=='button' then f=W.NewButton(p)
  elseif kind=='edit' then f=W.NewEdit(p)
  elseif kind=='line' then f=W.Frame(p); f.tex=f:CreateTexture(nil,'ARTWORK'); f.tex:SetAllPoints(f)
  elseif kind=='chartarea' then f=W.Frame(p); f:EnableMouse(true)
  elseif kind=='dot' then f=W.Frame(p,'Button'); f.tex=f:CreateTexture(nil,'ARTWORK'); f.tex:SetAllPoints(f)
  elseif kind=='weightcell' then f=W.Frame(p,'Button'); W.Paint(f); f.label=W.Font(f,12,W.color.text,'CENTER'); f.label:SetAllPoints(f)
  elseif kind=='row' then f=W.Frame(p,'Button'); W.Paint(f,W.color.panel,{0,0,0,0}); f.icon=f:CreateTexture(nil,'ARTWORK'); f.icon:SetSize(18,18); f.icon:SetPoint('LEFT',6,0); f.cells={}; for j=1,7 do f.cells[j]=W.Font(f,12,nil,j==1 and 'LEFT' or 'RIGHT') end; f:SetScript('OnEnter',function(self) self:SetBackdropColor(.16,.21,.22,1) end); f:SetScript('OnLeave',function(self) self:SetBackdropColor(unpack(self.baseColor or W.color.panel)) end)
  else f=W.Frame(p); W.Paint(f) end
  list[i]=f; return f
end
function W.Text(pool,x,y,w,h,text,color,size,align,wrap)
  local f=W.Take(pool,'text'); W.Place(f,pool.parent,x,y,w,h); local t=f.label; t:SetText(S.L(text or '')); t:SetTextColor(unpack(color or W.color.text)); t:SetJustifyH(align or 'LEFT'); t:SetJustifyV(wrap and 'TOP' or 'MIDDLE'); t:SetWordWrap(wrap and true or false)
  local path=t:GetFont(); t:SetFont(path,size or 12,''); return f
end
function W.Button(pool,x,y,w,h,text,fn,active)
  local f=W.Take(pool,'button'); W.Place(f,pool.parent,x,y,w,h); W.ButtonState(f,text,fn,active); return f
end
function W.Edit(pool,x,y,w,h,value,fn,placeholder)
  local f=W.Take(pool,'edit'); W.Place(f,pool.parent,x,y,w,h); f:SetScript('OnTextChanged',nil); f:SetText(tostring(value or '')); f:SetCursorPosition(0)
  f:SetScript('OnEnterPressed',function(self) local v=self:GetText(); self:ClearFocus(); fn(v) end)
  f:SetScript('OnEditFocusLost',nil); if placeholder then f:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetText(S.L(placeholder)); GameTooltip:Show() end); f:SetScript('OnLeave',function() GameTooltip:Hide() end) else f:SetScript('OnEnter',nil); f:SetScript('OnLeave',nil) end; return f
end
function W.Rect(pool,x,y,w,h,color)
  local f=W.Take(pool,'line'); W.Place(f,pool.parent,x,y,w,h); f.tex:SetRotation(0); f.tex:SetColorTexture(unpack(color or W.color.edge)); return f
end
function W.Segment(pool,x1,y1,x2,y2,color,width)
  local dx,dy=x2-x1,y2-y1; local l=math.sqrt(dx*dx+dy*dy); if l<.01 then return end
  local f=W.Take(pool,'line'); local x,y=(x1+x2)/2,(y1+y2)/2; W.Place(f,pool.parent,x-l/2,y-(width or 2)/2,l,width or 2); f.tex:SetColorTexture(unpack(color));
  -- Frame line regions rotate independently of textures and support native screen-space endpoints.
  if f.CreateLine then
    f.tex:Hide(); if not f.line then f.line=f:CreateLine(nil,'ARTWORK') end
    f.line:SetColorTexture(unpack(color)); f.line:SetThickness(width or 2); f.line:SetStartPoint('TOPLEFT',pool.parent,x1,-y1); f.line:SetEndPoint('TOPLEFT',pool.parent,x2,-y2); f.line:Show()
  else
    f.tex:Show(); local atan2=math.atan2 or function(a,b) if b==0 then return a>=0 and math.pi/2 or -math.pi/2 end; local v=math.atan(a/b); return b<0 and v+math.pi or v end; f.tex:SetRotation(atan2(-dy,dx))
  end
end
-- Reset a reused drawing region's alternate Line object as well.
local originalRect=W.Rect
function W.Rect(...) local f=originalRect(...); if f.line then f.line:Hide() end; f.tex:Show(); return f end
-- Chart labels are ordinary SHC-owned frames, not the shared GameTooltip.
-- Keep them outside the scroll child so its clipping cannot hide the text.
function W.HideDotHover(pool,owner)
  local tip=pool.dotHover
  if tip and (not owner or tip.owner==owner) then
    tip:Hide(); tip.owner=nil
  end
end
local function hoverBlocked(pool)
  local ui=S.UI
  return S.Combat() or not pool.parent:IsVisible() or
    (ui and (ui.chartDrag or (ui.details and ui.details:IsShown()) or (ui.copyFrame and ui.copyFrame:IsShown())))
end
function W.ShowDotHover(pool,dot)
  if hoverBlocked(pool) or not dot:IsVisible() or not dot.hoverText or dot.hoverText=='' then return end
  local tip=pool.dotHover
  if not tip then
    tip=W.Frame(UIParent); pool.dotHover=tip; W.Paint(tip,W.color.bg,W.color.edge)
    tip:SetFrameStrata('TOOLTIP'); tip:SetClampedToScreen(true); tip:EnableMouse(false)
    tip.label=W.Font(tip,12,W.color.text,'CENTER'); tip.label:SetPoint('CENTER'); tip.label:SetWordWrap(false)
    tip:Hide()
  end
  if tip.owner~=dot or not tip:IsShown() then
    local width,lines=0,0
    for line in (dot.hoverText..'\n'):gmatch('(.-)\n') do
      tip.label:SetText(line); width=math.max(width,tip.label:GetStringWidth()); lines=lines+1
    end
    tip.label:SetText(dot.hoverText)
    tip:SetSize(math.max(60,math.ceil(width)+16),math.max(24,(lines-1)*15+24))
    tip:ClearAllPoints(); tip:SetPoint('BOTTOMLEFT',dot,'TOPRIGHT',7,5)
    tip.owner=dot; tip:Show()
  end
end
local function mouseOver(frame)
  if frame.IsMouseOver then return frame:IsMouseOver() end
  if InputUtil and InputUtil.IsMouseOver then return InputUtil.IsMouseOver(frame) end
  if MouseIsOver then return MouseIsOver(frame) end
  return false
end
-- Recheck hover periodically so a redraw under a stationary mouse (or a missed
-- OnEnter event) does not leave the label permanently hidden. Check the actual
-- scroll viewport as well: off-screen points must not trigger the popup.
function W.UpdateDotHover(pool,elapsed)
  if not pool or not pool.used.dot then return end
  pool.hoverElapsed=(pool.hoverElapsed or 0)+elapsed
  if pool.hoverElapsed<.04 then return end
  pool.hoverElapsed=0
  if hoverBlocked(pool) or (pool.viewport and not mouseOver(pool.viewport)) then W.HideDotHover(pool); return end
  local dots=pool.items.dot or {}; local best
  -- Prefer the actual motion focus when available (important for overlapping points).
  for i=pool.used.dot,1,-1 do
    local dot=dots[i]
    if dot:IsVisible() and dot.IsMouseMotionFocus and dot:IsMouseMotionFocus() then best=dot; break end
  end
  if not best then
    for i=pool.used.dot,1,-1 do
      local dot=dots[i]
      if dot:IsVisible() and mouseOver(dot) then best=dot; break end
    end
  end
  if best then W.ShowDotHover(pool,best) else W.HideDotHover(pool) end
end
function W.ChartArea(pool,x,y,w,h)
  local f=W.Take(pool,'chartarea')
  f:SetFrameLevel(pool.parent:GetFrameLevel()+3)
  f:EnableMouseWheel(true); f:SetScript('OnMouseWheel',function(_,delta) if pool.wheel then pool.wheel(delta) end end)
  f:SetScript('OnMouseDown',function(_,button) if pool.chartMouseDown then pool.chartMouseDown(button) end end)
  W.Place(f,pool.parent,x,y,w,h)
  return f
end
function W.Dot(pool,x,y,size,color,tooltip,click,circle)
  local f=W.Take(pool,'dot'); f.hoverText=tooltip
  -- A slightly larger transparent hit area makes the small chart points easier to hover.
  local hit=math.max(size,12)
  f.tex:ClearAllPoints(); f.tex:SetPoint('CENTER',f,'CENTER'); f.tex:SetSize(size,size); f.tex:SetColorTexture(unpack(color))
  -- Centered horizontal strips keep circles crisp without relying on fonts or external assets.
  if circle then f.tex:Hide() else f.tex:Show() end
  if f.strips then for _,strip in ipairs(f.strips) do strip:Hide() end end
  if circle then
    f.strips=f.strips or {}
    for i=1,size do
      local dy=i-(size+1)/2
      local width=math.floor(2*math.sqrt(size*size/4-dy*dy)+.5)
      local t=f.strips[i] or f:CreateTexture(nil,'ARTWORK'); f.strips[i]=t
      t:ClearAllPoints(); t:SetPoint('CENTER',f,'CENTER',0,dy)
      t:SetSize(width,1); t:SetColorTexture(unpack(color)); t:Show()
    end
  end
  f:SetFrameLevel(pool.parent:GetFrameLevel()+5); f:EnableMouse(true)
  if f.SetMouseMotionEnabled then f:SetMouseMotionEnabled(true) end
  f:SetScript('OnEnter',function(self) W.ShowDotHover(pool,self) end)
  f:SetScript('OnLeave',function(self) W.HideDotHover(pool,self) end)
  f:SetScript('OnHide',function(self) W.HideDotHover(pool,self) end)
  -- Forward wheel events over a chart point to the same handler as its scroll viewport.
  f:EnableMouseWheel(true); f:SetScript('OnMouseWheel',function(_,delta) if pool.wheel then pool.wheel(delta) end end)
  f:SetScript('OnMouseDown',function(_,button) if pool.chartMouseDown then pool.chartMouseDown(button) end end)
  f:SetScript('OnClick',click and function(self,button)
    if pool.dotClickAllowed and not pool.dotClickAllowed(button) then return end
    W.HideDotHover(pool); click(self,button)
  end or nil)
  W.Place(f,pool.parent,x-hit/2,y-hit/2,hit,hit)
  return f
end
function W.WeightCell(pool,x,y,w,h,value,color,click,muted,nameCell)
  local f=W.Take(pool,'weightcell')
  f:SetBackdropColor(unpack(color)); f:SetBackdropBorderColor(unpack(W.color.edge)); f.label:SetText(value)
  -- A pooled cell can be a spell name on one redraw and a number on the next.
  f.label:ClearAllPoints()
  if nameCell then
    f.label:SetPoint('TOPLEFT',f,'TOPLEFT',5,0); f.label:SetPoint('BOTTOMRIGHT',f,'BOTTOMRIGHT',-5,0)
  else f.label:SetAllPoints(f) end
  f.label:SetJustifyH(nameCell and 'LEFT' or 'CENTER'); f.label:SetWordWrap(false)
  f.label:SetFont(f.label:GetFont(),nameCell and 11 or 12,'')
  f.label:SetTextColor(unpack(muted and W.color.muted or W.color.text))
  f:EnableMouse(true)
  f:EnableMouseWheel(true); f:SetScript('OnMouseWheel',function(_,delta) if pool.wheel then pool.wheel(delta) end end)
  f:SetScript('OnClick',click)
  W.Place(f,pool.parent,x,y,w,h); return f
end
function W.Scroll(parent,top,bottom,left,right)
  local scroll=CreateFrame('ScrollFrame',nil,parent,'UIPanelScrollFrameTemplate'); scroll:SetPoint('TOPLEFT',parent,'TOPLEFT',left or 12,-top); scroll:SetPoint('BOTTOMRIGHT',parent,'BOTTOMRIGHT',-(right or 30),bottom or 12)
  local content=CreateFrame('Frame',nil,scroll); content:SetSize(800,1); scroll:SetScrollChild(content)
  local pool=W.Pool(content); pool.viewport=scroll
  pool.wheel=function(delta) scroll:SetVerticalScroll(S.Clamp(scroll:GetVerticalScroll()-delta*52,0,scroll:GetVerticalScrollRange())) end
  scroll:EnableMouseWheel(true); scroll:SetScript('OnMouseWheel',function(_,delta) pool.wheel(delta) end)
  return scroll,content,pool
end

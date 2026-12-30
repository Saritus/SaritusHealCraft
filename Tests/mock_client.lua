-- Lightweight UI adapter; deliberately not a replacement for in-client testing.
local frames={}; local methods={}; local function noop() end
local function frame(parent) local o={parent=parent,width=900,height=650,shown=true,scripts={},text='',scrollValue=0}; frames[#frames+1]=o; return setmetatable(o,{__index=function(_,k) return methods[k] or (k:match('^Set') or k:match('^Register') or k:match('^Enable') or k:match('^Clear') or k:match('^Update') or k:match('^Highlight') or k:match('^Start') or k:match('^Stop') or k:match('^Unregister')) and noop or nil end}) end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:SetColorTexture(...) self.color={...} end
function methods:SetJustifyH(v) self.justifyH=v end
function methods:SetPoint(...) self.point={...} end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetWidth(w) self.width=w end; function methods:SetHeight(h) self.height=h end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsMouseOver() return self.mouseOver==true end
function methods:IsMouseMotionFocus() return self.motionFocus==true end
function methods:EnableMouse(v) self.mouseEnabled=v end
function methods:SetMouseMotionEnabled(v) self.motionEnabled=v end
function methods:SetFrameStrata(v) self.strata=v end
function methods:SetFrameLevel(v) self.level=v end
function methods:GetStringWidth() return #self.text*7 end
function methods:GetWidth() return self.width end; function methods:GetHeight() return self.height end
function methods:GetLeft() return self.left or 0 end; function methods:GetTop() return self.top or 0 end
function methods:GetEffectiveScale() return self.effectiveScale or 1 end
function methods:SetStartPoint(_,_,x,y) self.startX=x;self.startY=y end
function methods:SetEndPoint(_,_,x,y) self.endX=x;self.endY=y end
function methods:GetFrameLevel() return 1 end; function methods:GetFont() return 'font.ttf' end
function methods:GetPoint() return 'CENTER',nil,'CENTER',0,0 end
function methods:CreateFontString() return frame(self) end; function methods:CreateTexture() return frame(self) end; function methods:CreateLine() return frame(self) end
function methods:SetText(t) self.text=t end; function methods:GetText() return self.text end
function methods:GetVerticalScroll() return self.scrollValue end; function methods:GetVerticalScrollRange() return 10000 end; function methods:SetVerticalScroll(v) self.scrollValue=v end
function methods:IsShown() return self.shown end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:Show() local old=self.shown; self.shown=true; if not old and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local old=self.shown; self.shown=false; if old and self.scripts.OnHide then self.scripts.OnHide(self) end end
function CreateFrame(_,_,p) return frame(p) end
UIParent=frame(); GameFontHighlightSmall=frame(); ChatFontNormal=frame(); GameTooltip=frame(); UISpecialFrames={}; tinsert=table.insert
SlashCmdList={}; function IsLoggedIn() return true end

-- Record visible styling and layout without requiring the WoW renderer.
function methods:SetFont(path,size,flags) self.fontSize=size; self.fontFlags=flags end
function methods:SetTextColor(...) self.textColor={...} end
function methods:SetBackdropColor(...) self.background={...} end
function methods:SetBackdropBorderColor(...) self.border={...} end
function methods:SetJustifyV(v) self.justifyV=v end
function methods:SetWordWrap(v) self.wordWrap=v end
function methods:SetTexture(v) self.texture=v end
function methods:SetDesaturated(v) self.desaturated=v end
function methods:SetThickness(v) self.thickness=v end
function methods:SetScale(v) self.scale=v end
function methods:RegisterEvent(v) self.events=self.events or {}; self.events[v]=true end
function methods:UnregisterEvent(v) self.events[v]=nil end
Minimap=frame(UIParent); Minimap:SetSize(150,150)
local timers={}
C_Timer={After=function(delay,fn) timers[#timers+1]={delay,fn} end}
local mock={frames=frames,timers=timers}
function mock.flush()
  while #timers>0 do local t=table.remove(timers,1); t[2]() end
end
return mock

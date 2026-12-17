local addon,S=...
local events=CreateFrame('Frame')
S.conditions={litany=true,hope=true,infusion=false,inner=false,nova=false,redemption=false,riptide=true,swiftness=false,clearcast=false,naturegrace=false,druidRejuv=false,regrowthDirect=false,dreamstate=false}
local function minimap()
  local _,class=UnitClass('player'); if not Minimap or not S.classes[class] then return end
  local b=CreateFrame('Button','SaritusHealCraftMinimapButton',Minimap); S.minimap=b; b:SetSize(30,30); b:SetFrameStrata('MEDIUM'); b:SetFrameLevel(8)
  local icon=b:CreateTexture(nil,'ARTWORK'); icon:SetTexture('Interface\\Icons\\Spell_Holy_GreaterHeal'); icon:SetSize(22,22); icon:SetPoint('CENTER'); icon:SetTexCoord(.07,.93,.07,.93)
  local border=b:CreateTexture(nil,'OVERLAY'); border:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder'); border:SetSize(50,50); border:SetPoint('TOPLEFT',0,0)
  local function position() local angle=S.db.minimapAngle or 220; local rad=math.rad(angle); local r=Minimap:GetWidth()/2+5; b:ClearAllPoints(); b:SetPoint('CENTER',Minimap,'CENTER',math.cos(rad)*r,math.sin(rad)*r) end
  position(); b:RegisterForClicks('LeftButtonUp','RightButtonUp'); b:SetScript('OnClick',function(_,key) if S.Combat() then return end; if key=='RightButton' then S.db.minimap=false;b:Hide();S.Msg('Minimap button hidden. /shc minimap restores it.') else S.UI:Toggle() end end)
  b:RegisterForDrag('LeftButton'); b:SetScript('OnDragStart',function(self) if S.Combat() then return end; self:SetScript('OnUpdate',function() if S.Combat() then self:SetScript('OnUpdate',nil); return end; local cx,cy=Minimap:GetCenter(); local px,py=GetCursorPosition(); local scale=Minimap:GetEffectiveScale(); local x,y=px/scale-cx,py/scale-cy; local a=math.atan2 and math.atan2(y,x) or (x==0 and (y>=0 and math.pi/2 or -math.pi/2) or math.atan(y/x)+(x<0 and math.pi or 0)); S.db.minimapAngle=math.deg(a); position() end) end); b:SetScript('OnDragStop',function(self) self:SetScript('OnUpdate',nil) end)
  b:SetScript('OnEnter',function(self) if S.Combat() then return end; GameTooltip:SetOwner(self,'ANCHOR_LEFT'); GameTooltip:SetText('SaritusHealCraft'); GameTooltip:AddLine(S.L('Left-click: open calculator')); GameTooltip:AddLine(S.L('Drag: move | Right-click: hide')); GameTooltip:Show() end); b:SetScript('OnLeave',function() GameTooltip:Hide() end); b:SetShown(S.db.minimap and not S.Combat())
end
local dirty=false
local function queue()
  if S.Combat() then dirty=true; return end
  if dirty then return end; dirty=true
  local function run() dirty=false; if S.Combat() then dirty=true; return end; if S.UI.frame and S.UI.frame:IsShown() then S.Scan(); S.UI:Render() end end
  if C_Timer and C_Timer.After then C_Timer.After(.20,run) else run() end
end
local function register(name) local ok=pcall(events.RegisterEvent,events,name); if not ok then S.unsupportedEvents=S.unsupportedEvents or {}; S.unsupportedEvents[#S.unsupportedEvents+1]=name end end
register('ADDON_LOADED')
events:SetScript('OnEvent',function(_,event,arg)
  if event=='ADDON_LOADED' then
    if arg~=addon then return end; events:UnregisterEvent('ADDON_LOADED'); S.LoadSettings()
    SLASH_SARITUSHEALCRAFT1='/shc'; SLASH_SARITUSHEALCRAFT2='/saritushealcraft'
    SlashCmdList.SARITUSHEALCRAFT=function(msg)
      local cmd=(msg or ''):lower():match('^%s*(.-)%s*$')
      if cmd=='minimap' then S.db.minimap=not S.db.minimap; if S.minimap then S.minimap:SetShown(S.db.minimap and not S.Combat()) end
      elseif cmd=='help' then S.Msg('/shc opens the calculator; /shc minimap toggles the launcher; /shc refresh rescans; /shc baseline captures current stats.')
      elseif S.Combat() then S.Msg('Available out of combat only.')
      elseif cmd=='refresh' then S.Scan(); if S.UI.frame and S.UI.frame:IsShown() then S.UI:Render() end
      elseif cmd=='baseline' then S.CaptureBaseline(); if S.UI.frame and S.UI.frame:IsShown() then S.UI:Render() end
      else S.UI:Toggle() end
    end
    for _,e in ipairs({'PLAYER_LOGIN','PLAYER_ENTERING_WORLD','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED','PLAYER_EQUIPMENT_CHANGED','UNIT_STATS','UNIT_AURA','UNIT_MAXPOWER','UNIT_SPELL_HASTE','SPELLS_CHANGED','PLAYER_LEVEL_UP','PLAYER_TALENT_UPDATE','ACTIVE_TALENT_GROUP_CHANGED','TRAIT_CONFIG_UPDATED','TRAIT_NODE_CHANGED','PLAYER_SPECIALIZATION_CHANGED','GET_ITEM_INFO_RECEIVED','SPELL_DATA_LOAD_RESULT','COMBAT_RATING_UPDATE','PLAYER_DAMAGE_DONE_MODS','UPDATE_SHAPESHIFT_FORM'}) do register(e) end
    if IsLoggedIn and IsLoggedIn() then minimap() end
  elseif event=='PLAYER_LOGIN' then
    if not S.minimap then minimap() end
  elseif event=='PLAYER_REGEN_DISABLED' then
    dirty=true; if S.UI.frame then S.UI.frame:Hide() end; if S.minimap then S.minimap:Hide() end
  elseif event=='PLAYER_REGEN_ENABLED' then
    dirty=false; if S.minimap then S.minimap:SetShown(S.db.minimap) end; S.Scan()
  elseif event:sub(1,5)=='UNIT_' and arg~='player' then return
  else queue() end
end)

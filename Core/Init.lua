local addonName, S = ...
S.interface = 16001
S.dataBuild = '1.60.1.71427'
S.defaults = { language = 'auto', includeBuffs = true, highest = false, hideUnlearned = true, hideDominated = false, sort = 'hpm', descending = true, targetCounts = '1', graph = 'frontier', spellColors = false, minimap = true, scale = 1, width = 930, height = 650, conditional = false, weightMetric = 'total', weightDuration = 300, weightSort = 'name', weightDescending = false }
function S.Copy(t)
  if type(t) ~= 'table' then return t end
  local r = {}; for k,v in pairs(t) do r[k] = S.Copy(v) end; return r
end
function S.Clamp(v,a,b) return math.max(a, math.min(b,v)) end
function S.Round(v) return math.floor(v+.5) end
function S.Number(v) return not (issecretvalue and issecretvalue(v)) and type(v)=='number' and v==v and math.abs(v)<math.huge end
function S.Safe(f,...)
  if type(f)~='function' then return nil end
  local ok,a,b,c,d,e,fv,g,h,i,j,k,l,m,n,o,p,q=pcall(f,...)
  if not ok then return nil end
  if issecretvalue and issecretvalue(a) then return nil end
  return a,b,c,d,e,fv,g,h,i,j,k,l,m,n,o,p,q
end
-- The packager substitutes the Git tag in the TOC, not in this Lua file.
-- An unpackaged checkout remains usable without a release version.
function S.ResolveVersion(name)
  local version = S.Safe(C_AddOns and C_AddOns.GetAddOnMetadata, name, 'Version')
  if type(version) ~= 'string' or version == '' then
    version = S.Safe(GetAddOnMetadata, name, 'Version')
  end
  if type(version) == 'string' and version:match('^v%d+%.%d+$') then
    return version
  end
  return 'Development'
end
S.version = S.ResolveVersion(addonName)
function S.Num(f,...) local v=S.Safe(f,...); if S.Number(v) then return v end end
function S.Combat() return InCombatLockdown and InCombatLockdown() end
function S.Msg(t) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage('|cff76bfa9SHC|r: '..(S.L and S.L(t) or t)) end end
-- One digit per recipient count, sorted for stable saved settings and zoom keys.
function S.TargetSelection(counts,available)
  local selected=''
  for digit in available:gmatch('%d') do
    if counts:find(digit,1,true) then selected=selected..digit end
  end
  return selected~='' and selected or available:sub(1,1)
end
function S.LoadSettings()
  SaritusHealCraftDB=type(SaritusHealCraftDB)=='table' and SaritusHealCraftDB or {}
  S.db=SaritusHealCraftDB
  -- Keep the previous scope on upgrade, including a narrower heatmap selection.
  local counts=S.db.targetCounts
  if type(counts)~='string' then
    local old=S.db.view
    local n=old=='combined' and S.db.combinedTargets or (old=='multi' and S.db.weightTargets)
    counts=old=='combined' and '123456' or old=='multi' and '23456' or '1'
    if S.db.graph=='weights' and S.Number(n) and counts:find(tostring(n),1,true) and n>=1 and n<=6 then counts=tostring(n) end
  end
  S.db.targetCounts=S.TargetSelection(counts,'123456')
  S.db.view,S.db.weightTargets,S.db.combinedTargets=nil,nil,nil
  for k,v in pairs(S.defaults) do if type(S.db[k])~=type(v) then S.db[k]=v end end
  if S.db.language~="auto" and S.db.language~="enUS" and S.db.language~="deDE" then S.db.language="auto" end
  S.db.scale=S.Clamp(S.db.scale,.7,1.3); S.db.width=S.Clamp(S.db.width,780,1500); S.db.height=S.Clamp(S.db.height,510,1000)
  if not ({total=true,hps=true,hpm=true,amount=true,endurance=true})[S.db.weightMetric] then S.db.weightMetric='total' end
  if not S.Number(S.db.weightDuration) then S.db.weightDuration=300 end
  S.db.weightDuration=S.Clamp(S.Round(S.db.weightDuration),30,1200)
  if not ({name=true,power=true,intellect=true,spirit=true,crit=true,haste=true,mp5=true})[S.db.weightSort] then S.db.weightSort='name' end
  -- Discard obsolete calculation-repair preferences from earlier releases.
  for _,k in ipairs({"grouped","rankGrace","rankFloor","rankDecay","rankPenalty","lowPenalty","holyCritMode","expectedProcs","rankOverrides","weightIncrement"}) do S.db[k]=nil end
  S.overrides={stats={},talents={},sets={}}
end
function S.SpellName(id,fallback)
  local n=S.Safe(C_Spell and C_Spell.GetSpellName,id)
  return type(n)=='string' and n or fallback
end
function S.Icon(id) return S.Safe(C_Spell and C_Spell.GetSpellTexture,id) or 136043 end
function S.Fmt(v,dec)
  if not S.Number(v) then return '-' end
  return string.format('%.'..(dec or 0)..'f',v)
end

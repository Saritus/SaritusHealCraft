local _, S=...
-- Canonical English keys never depend on the display locale.
S.translations={}
function S.ClientLocale()
  local locale=S.Safe(GetLocale)
  return type(locale)=='string' and locale or 'enUS'
end
function S.Language()
  local choice=S.db and S.db.language
  if choice=='deDE' or choice=='enUS' then return choice end
  return S.ClientLocale()=='deDE' and 'deDE' or 'enUS'
end
function S.L(key)
  local dict=S.translations[S.Language()]
  return dict and dict[key] or key
end
function S.T(key,...) return string.format(S.L(key),...) end
function S.DisplaySpellName(id,english)
  local locale=S.ClientLocale()
  local target=S.Language()
  if locale==target or (target=='enUS' and locale=='enGB') then
    local name=S.SpellName(id)
    -- Missing/English-only records on a German client have a curated fallback.
    if name and name~='' and (target~='deDE' or name~=english or S.L(english)==english) then return name end
  end
  return S.L(english)
end
function S.TalentName(t,names)
  -- A matched trait name from the current client is authoritative; fallback
  -- names cover unlearned talents and an explicitly different display locale.
  local locale=S.ClientLocale(); local target=S.Language()
  local name=names and names[t[1]]
  if type(name)=='string' and name~='' and (locale==target or (target=='enUS' and locale=='enGB')) then
    if target~='deDE' or name~=t[2] or S.L(t[2])==t[2] then return name end
  end
  return S.L(t[2])
end
function S.SetName(set)
  local locale=S.ClientLocale(); local target=S.Language()
  local suffix=set.name:match(' (%(alternate[^)]*%))$')
  local base=suffix and set.name:sub(1,#set.name-#suffix-1) or set.name
  if locale==target or (target=='enUS' and locale=='enGB') then
    for _,id in ipairs(set.ids or {}) do
      local name=S.Safe(C_Item and C_Item.GetItemSetInfo,id) or S.Safe(GetItemSetInfo,id)
      if type(name)=='string' and name~='' and (target~='deDE' or name~=base or S.L(base)==base) then
        return suffix and (name..' '..(target=='deDE' and '(Alternative)' or suffix)) or name
      end
    end
  end
  return S.L(set.name)
end
function S.RowName(r)
  local extra=r.holyBinding or (r.targetScenario and r.targetScenario.selfMode=='extra')
  local included=r.targetScenario and r.targetScenario.selfMode=='included'
  return S.DisplaySpellName(r.spell.id,r.name)..(extra and S.L(' [+self]') or included and S.L(' [Oracle]') or '')
end
function S.SpellRank(s) return S.DisplaySpellName(s.id,s.name)..' R'..s.rank end
function S.RowVariant(r)
  if r.sourceSpell then return S.SpellRank(r.sourceSpell) end
  return r.variant
end
function S.Fold(s)
  return (s:gsub('Ä','ä'):gsub('Ö','ö'):gsub('Ü','ü'):gsub('ẞ','ß'):lower())
end
function S.DisplayFmt(v,dec)
  local t=S.Fmt(v,dec)
  if S.Language()=='deDE' then t=t:gsub('%.',',') end
  return t
end
function S.ParseNumber(s)
  if type(s)=='string' then s=s:gsub(',','.') end
  return tonumber(s)
end

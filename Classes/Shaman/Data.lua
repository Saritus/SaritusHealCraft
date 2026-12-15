local _, S=...
-- Forever 1.60.1: base rank data from ForeverDiff / Codex, with estimated level growth.
-- Scheduled Dec 15/16 changes are selected by client evidence in Mechanics.lua.
local H={spells={},talents={},sets={},critSchool=4,critLabel='Nature',conditions={{'riptide','Chain Heal: primary target has Riptide'},{'swiftness','Nature\'s Swiftness: next heal is instant'}}}
S.classes.SHAMAN=H; S.Shaman=H
local function family(key,name,kind,coef,cast,rows,opts)
  for i,r in ipairs(rows) do
    local s={class='SHAMAN',key=key,name=name,kind=kind,id=r[1],level=r[2],mana=r[3],min=r[4],max=r[5] or r[4],growth=r[6] or 0,growthLevels=5,rank=i,coefficient=coef,cast=cast,confidence='Forever rank data; scaling and level growth modeled'}
    for k,v in pairs(opts or {}) do s[k]=v end
    if key=='hw' then s.cast=({1.5,2,2.5})[i] or 3; s.coefficient=s.cast/3.5 end
    H.spells[#H.spells+1]=s
  end
end
family('hw','Healing Wave','direct',3/3.5,3,{{331,1,25,34,44,3.5},{332,6,45,64,78,5},{547,12,80,119,143,7.5},{913,18,155,235,277,11.5},{939,24,200,315,369,13.5},{959,32,265,448,520,16.5},{8005,40,340,636,734,19.5},{10395,48,440,905,1039,23.5},{10396,56,560,1255,1433,27.5},{25357,60,620,1508,1722}})
family('lhw','Lesser Healing Wave','direct',1.5/3.5,1.5,{{8004,20,105,142,164,7.5},{8008,28,145,210,238,10},{8010,36,185,285,323,12.5},{10466,44,235,401,451,15},{10467,52,305,574,642,18},{10468,60,380,775,865}})
family('chain','Chain Heal','chain',2.5/3.5,2.5,{{1064,40,260,233,269,12.5},{10622,46,315,312,358,14},{10623,54,405,458,522,16.5}},{multi=true,maxTargets=3,confidence='Extracted base; modeled coefficient and 50% jump decay'})
family('riptide','Riptide','hot',.5,0,{{408521,40,150,445},{1239242,50,180,575},{1239243,60,230,805}},{talent='riptide',ticks=5,duration=15,cooldown=12,confidence='Forever periodic base; maintenance tuning detected from client'})
family('stream','Healing Stream Totem','totem',.022,0,{{5394,20,40,5},{6375,30,50,6},{6377,40,60,7},{10462,50,70,9},{10463,60,80,11}},{multi=true,maxTargets=5,duration=300,ticks=150,totem=true,confidence='2.2% per tick estimate; full duration and range assumed'})
family('spring','Mana Spring Totem','resource',0,0,{{5675,26,40,4},{10495,36,60,6},{10496,46,80,8},{10497,56,100,10}},{totem=true,duration=300,ticks=150,confidence='Base mana per pulse; full duration assumed'})
family('tide','Mana Tide Totem','resource',0,0,{{16190,25,10,88},{17354,38,20,133},{17359,48,30,197},{1325256,58,60,290}},{totem=true,talent='tide',duration=12,ticks=4,cooldown=300,confidence='Forever rank data; maintenance tuning detected from client'})
family('water','Water Shield','resource',0,0,{{408510,20,0,0}},{talent='water',duration=600,ticks=3,cooldown=15,confidence='Potential of three charges; proc rate and cooldown not modeled as guaranteed mana'})
H.talents={
 {'thundering','Thundering Strikes',5,{16255,16302,16303,16304,16305},'Donnernde Stöße'},
 {'improvedHW','Improved Healing Wave',5,{16182,16226,16227,16228,16229},'Verbesserte Welle der Heilung'},
 {'tidalFocus','Tidal Focus',5,{16179,16214,16215,16216,16217},'Gezeitenfokus'},
 {'tidalMastery','Tidal Mastery',5,{16194,16218,16219,16220,16221},'Gezeitenbeherrschung'},
 {'healingWay','Healing Way',3,{29206,29205,29202},'Pfad der Heilung'},
 {'purification','Purification',5,{16178,16210,16211,16212,16213},'Läuterung'},
 {'restorative','Restorative Totems',5,{16187,16205,16206,16207,16208},'Totemfokus der Wiederherstellung'},
 {'totemic','Totemic Focus',5,{16173,16222,16223,16224,16225},'Totemfokus'},
 {'swiftness','Nature\'s Swiftness',1,{16188},'Schnelligkeit der Natur'},
 {'riptide','Riptide',1,{408521},'Springflut'},
 {'water','Water Shield',1,{408510,409941},'Wasserschild'},
 {'tide','Mana Tide Totem',1,{16190},'Totem der Manaflut'},
 {'mindfulness','Mindfulness',3,{},'Achtsamkeit'},
 {'ancestralKnowledge','Ancestral Knowledge',5,{17485,17486,17487,17488,17489},'Wissen der Ahnen'},
 {'mentalQuickness','Mental Quickness',2,{},'Geistige Schnelligkeit'},
 {'healingFocus','Healing Focus',3,{16181,16230,16232,16233,16234},'Heilfokus'},
 {'ancestralHealing','Ancestral Healing',3,{16176,16235,16240},'Heilung der Ahnen'},
 {'naturalGrace','Natural Grace',3,{29187,29189,29191},'Natürliche Anmut'},
}
H.traitIDs={thundering=613,tidalFocus=593,tidalMastery=594,healingWay=1648,totemic=595,naturalGrace=1646,riptide=129384,water=129392,mindfulness=129394,mentalQuickness=129404,restorative=588,tide=590}
H.setKeys={'riptideCD','riptideBonus','chainCast','totemCost','springBonus','spellCrit'}
H.sets={
 {key='elements',name='The Elements',ids={187},items={16666,16667,16668,16669,16670,16671,16672,16673},bonuses={{3,'+18 healing power',hp=18},{5,'Temporary +65 spell power proc (live aura)',},{6,'+8 mana per 5 sec',mp5=8}}},
 {key='thunders',name='The Five Thunders',ids={1679},items={},bonuses={{3,'+8 mana per 5 sec (Forever variant)',mp5=8},{4,'Temporary +65 spell power proc (live aura)'},{6,'+23 healing power',hp=23}}},
 {key='thundersLegacy',name='The Five Thunders (alternate set)',ids={519},items={22095,22096,22097,22098,22099,22100,22101,22102},bonuses={{4,'Temporary +65 spell power proc (live aura)'},{6,'+23 healing power',hp=23}}},
 {key='spiritcaller',name='The Spiritcaller',ids={2109},items={},bonuses={{2,'+10 Spirit',spirit=10},{3,'+10 yd totem radius'},{4,'+26 healing power',hp=26},{5,'Riptide cooldown reduced by 1 sec',riptideCD=1}}},
 {key='earthshatter',name='The Earthshatterer',ids={530},items={},bonuses={{2,'Totem mana cost reduced by 12%',totemCost=.12},{4,'Mana Spring return increased by 25%',springBonus=.25},{6,'Totemic Power proc (live auras)'}}},
 {key='stormgarb',name="Stormcaller's Garb",ids={501},items={},bonuses={{5,'Chain Heal cast time reduced by 0.4 sec',chainCast=.4}}},
 {key='wartide',name="Warlord's Wartide",ids={2091},items={},bonuses={{6,'+44 healing power',hp=44}}},
 {key='stormrelief',name="Stormcaller's Relief",ids={1850},items={},bonuses={{2,'+25 percentage points Riptide / Chain Heal bonus',riptideBonus=.25},{4,'Chain Heal cast time reduced by 0.5 sec',chainCast=.5}}},
}
H.relics={[272431]={hwCost=.05},[279249]={lhwCrit=4},[263436]={totemCost=.05},[23200]={waterCharges=1},[22345]={riptideCost=.05},[22396]={lhwHeal=80},[23005]={lhwRefund=10}}

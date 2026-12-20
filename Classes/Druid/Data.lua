local _, S=...
-- WoW Forever 1.60.1, December tuning. Rank data: ForeverDB / ForeverDiff.
-- Combat-log evidence: https://github.com/wowsims/forever/pull/1462 (Druid Dec 2026).
-- Level growth between learned rank and its cap is an estimate; the client
-- provides actual mana costs and cast times for learned spells.
local D={spells={},talents={},sets={},critSchool=4,critLabel='Nature',conditions={
 {'swiftness',"Nature's Swiftness: next eligible heal is instant"},
 {'clearcast','Clearcasting: next eligible heal is free'},
 {'naturegrace',"Nature's Grace: temporary cast speed"},
 {'druidRejuv','Target has your Rejuvenation (Idol of Rejuvenation)'},
 {'regrowthDirect','Higher rank Regrowth HoT remains on target'},
 {'dreamstate','Innervate another player: personal Dreamstate return'},
}}
S.classes.DRUID=D; S.Druid=D
local function family(key,name,kind,coef,cast,rows,opts)
  for i,r in ipairs(rows) do
    local s={class='DRUID',key=key,name=name,kind=kind,id=r[1],level=r[2],mana=r[3],min=r[4],max=r[5] or r[4],growth=r[6] or 0,growthLevels=math.min(5,60-r[2]),rank=i,coefficient=coef,cast=cast,confidence='Forever rank data; scaling and level growth modeled'}
    for k,v in pairs(opts or {}) do s[k]=v end
    if key=='ht' then s.cast=({1.5,2,2.5,3})[i] or 3.5; s.coefficient=s.cast/3.5 end
    if key=='regrowth' then s.hotBase=r[7]; s.coefficient=2/7; s.tickCoefficient=.071 end
    D.spells[#D.spells+1]=s
  end
end
family('ht','Healing Touch','direct',1,3.5,{
 {5185,1,25,37,51,3.2},{5186,8,55,88,112,6.5},{5187,14,110,179,223,9.5},{5188,20,190,325,399,13.5},{5189,26,280,493,599,18},{6778,32,350,641,773,20},{8903,38,425,818,978,23},{9758,44,520,1071,1275,26},{9888,50,630,1388,1644,30},{9889,56,755,1762,2078,26},{25297,60,840,2139,2525}})
family('rejuv','Rejuvenation','hot',.8,0,{
 {774,4,25,32},{1058,10,40,48},{1430,16,75,92},{2090,22,105,128},{2091,28,135,168},{3627,34,160,204},{8910,40,195,284},{9839,46,235,376},{9840,52,280,496},{9841,58,335,644},{25299,60,360,776}},
 {ticks=4,duration=12,tickCoefficient=.2})
family('regrowth','Regrowth','hybrid',2/7,2,{
 {8936,12,70,80,94,9,91},{8938,18,125,153,175,13,154},{8939,24,170,219,251,16,224},{8940,30,210,292,330,18,294},{8941,36,250,370,418,21,364},{9750,42,305,474,534,24,476},{9856,48,370,608,682,27,616},{9857,54,445,771,863,30,791},{9858,60,525,965,1077,0,994}},
 {ticks=7,duration=21,confidence='Forever direct and periodic rank data; community combat-log coefficients'})
family('tranq','Tranquility','channel',.335,0,{{740,30,375,435,435,18},{8918,40,505,645,645,21},{9862,50,695,980,980,27},{9863,60,925,1425}},
 {ticks=5,duration=10,cooldown=300,multi=true,maxTargets=5,tickCoefficient=.067})
family('wildgrowth','Wild Growth','hot',.462,3,{{408120,40,550,280,280,56},{1238214,50,755,420,420,70},{1238215,60,1050,679}},
 {ticks=7,duration=7,cooldown=6,multi=true,maxTargets=5,talent='wildgrowth',tickCoefficient=.066,confidence='Forever November tuning and community combat-log tick model'})
family('swiftmend','Swiftmend','dependent',0,0,{{18562,25,0,0}},
 {talent='swiftmend',manaPct=.20,cooldown=15,confidence='Forever full existing HoT amount; community combat-log validation'})
family('innervate','Innervate','resource',0,0,{{29166,40,0,0}},
 {manaPct=.05,duration=20,cooldown=360,confidence='Estimated return from character spirit-based regeneration'})
D.baseMana={50,57,65,74,84,95,107,120,134,149,165,182,200,219,239,260,282,305,329,354,380,392,420,449,479,509,524,554,584,614,629,659,689,704,734,749,779,809,824,854,869,899,914,944,959,989,1004,1019,1049,1064,1079,1109,1124,1139,1154,1169,1199,1214,1229,1244}
D.critInt={6.9,7.2,7.5,7.8,8.1,8.4,8.7,8.7,9.1,10,10.6,11.6,12.2,13.1,14.4,15,15.9,16.6,17.5,19,19.7,20.6,21.2,22.5,23.4,24,25,25.6,26.9,28.4,29.1,30.3,31,31.8,33.1,33.8,34.7,35.6,36.5,38.5,39.1,40.3,41,42.2,43.1,44.1,45,45.9,47.2,48.8,49.8,51,51.5,52.9,54.1,54.9,55.9,56.8,58.1,59.9}
D.talents={
 {'genesis','Genesis',5,{1223081},'Genesis'},
 {'majesty',"Nature's Majesty",2,{1223082},'Majestät der Natur'},
 {'splendor',"Nature's Splendor",1,{1223083},'Pracht der Natur'},
 {'grace',"Nature's Grace",1,{16880},'Anmut der Natur'},
 {'instinct','Natural Instinct',2,{1223242},'Natürlicher Instinkt'},
 {'dreamstate','Dreamstate',5,{408258},'Traumzustand'},
 {'moonglow','Moonglow',3,{16845,16846,16847},'Mondschein'},
 {'heart','Heart of the Wild',5,{17003,17004,17005,17006,17007},'Herz der Wildnis'},
 {'naturalist','Naturalist',5,{17069,17070,17071,17072,17073},'Naturalist'},
 {'focus',"Nature's Focus",5,{17063,17065,17066,17067,17068},'Fokus der Natur'},
 {'subtlety','Subtlety',3,{17118,17119,17120,17121,17122},'Feingefühl'},
 {'reflection','Reflection',3,{17106,17107,17108},'Reflexion'},
 {'tranquil','Tranquil Spirit',5,{24968,24969,24970,24971,24972},'Gleichmut'},
 {'improvedRejuv','Improved Rejuvenation',3,{17111,17112,17113},'Verbesserte Verjüngung'},
 {'swiftness',"Nature's Swiftness",1,{17116},'Schnelligkeit der Natur'},
 {'gift','Gift of Nature',5,{17104,24943,24944,24945,24946},'Gabe der Natur'},
 {'improvedTranq','Improved Tranquility',2,{17123,17124},'Verbesserte Gelassenheit'},
 {'livingSpirit','Living Spirit',3,{1309631,34151,34152,34153},'Lebendiger Geist'},
 {'improvedRegrowth','Improved Regrowth',5,{17074,17075,17076,17077,17078},'Verbessertes Nachwachsen'},
 {'swiftmend','Swiftmend',1,{18562},'Rasche Heilung'},
 {'bloom','Bloom',1,{1328621},'Blüte'},
 {'wildgrowth','Wild Growth',1,{408120,409810},'Wildwuchs'},
}
-- Stable node IDs observed in the level-60 Forever 71542 client.
-- Preserve the older alternate node for Improved Tranquility.
D.traitIDs={genesis=104924,majesty=104927,splendor=104928,dreamstate=134397,
 heart=104958,naturalist=104922,subtlety=104917,reflection=104920,
 improvedRejuv=104914,swiftness=104921,gift=104916,improvedTranq={104909,134370},
 livingSpirit=104911,improvedRegrowth=104913,swiftmend=104912,bloom=104918,wildgrowth=104910}
D.setKeys={'natureBounty','spellCrit','haste','swiftCD','tranqCD','castingSpirit','regrowthCast','rejuvTicks','healCost','htCritRefund'}
D.sets={
 {key='wildheart',name='Wildheart Raiment',ids={185},items={16706,16714,16715,16716,16717,16718,16719,16720},bonuses={{3,'+18 healing power',hp=18},{5,"Nature's Bounty: 200 mana proc (1 PPM)",natureBounty=1},{6,'+8 mana per 5 sec',mp5=8}}},
 {key='wildheartAlt',name='Wildheart Raiment (alternate)',ids={1666},items={},bonuses={{4,'+44 healing power',hp=44},{6,"Nature's Bounty: 200 mana proc (1 PPM)",natureBounty=1}}},
 {key='feralheart',name='Feralheart Raiment',ids={1667},items={},bonuses={{3,'+8 mana per 5 sec',mp5=8},{4,"Nature's Bounty: 200 mana proc (1 PPM)",natureBounty=1},{6,'+23 healing power',hp=23}}},
 {key='feralheartAlt',name='Feralheart Raiment (alternate)',ids={513},items={22106,22107,22108,22109,22110,22111,22112,22113},bonuses={{6,'+15 healing power',hp=15}}},
 {key='grovekeeper',name='Grovekeeper Raiment',ids={2112},items={280977,280976,280974,280965,280971,280967},bonuses={{2,'+10 Spirit',spirit=10},{3,'Rebirth range and mana cost'},{4,'+26 healing power',hp=26},{5,'Swiftmend cooldown reduced by 3 sec',swiftCD=3}}},
 {key='groveFerocity',name='Grovekeeper Ferocity',ids={2115},items={},bonuses={{2,'+1% haste',haste=1}}},
 {key='cenarion',name='Cenarion Raiment',ids={205},items={16828,16829,16830,16831,16833,16834,16835,16836},bonuses={{5,'+2% spell crit',spellCrit=2},{8,'Tranquility cooldown reduced by 50%',tranqCD=.5}}},
 {key='cenarionAlt',name='Cenarion Raiment (alternate)',ids={2142},items={},bonuses={{5,'+2% spell crit',spellCrit=2},{8,'Tranquility cooldown reduced by 50%',tranqCD=.5}}},
 {key='stormrage',name='Stormrage Raiment',ids={214},items={16897,16898,16899,16900,16901,16902,16903,16904},bonuses={{3,'15% additional mana regeneration while casting',castingSpirit=.15},{5,'Regrowth cast time reduced by 0.2 sec',regrowthCast=.2},{8,'Rejuvenation lasts 3 sec longer',rejuvTicks=1}}},
 {key='dreamwalker',name='Dreamwalker Raiment',ids={521},items={},bonuses={{2,'Rejuvenation may restore target resources (not guaranteed)'},{4,'Healing Touch, Regrowth, Rejuvenation and Tranquility cost 3% less mana',healCost=.03},{6,'Healing increases target maximum health'},{8,'Healing Touch crit refunds 30% of mana cost',htCritRefund=.3}}},
 {key='haruspex',name="Haruspex's Garb",ids={479},items={},bonuses={{2,'+4 mana per 5 sec',mp5=4}}},
 {key='champion',name="Champion's Refuge",ids={539,1749},items={},bonuses={{2,'+44 healing power',hp=44}}},
 {key='warlord',name="Warlord's Refuge",ids={2076},items={},bonuses={{6,'+44 healing power',hp=44}}},
 {key='marshal',name="Field Marshal's Refuge",ids={2077},items={},bonuses={{6,'+44 healing power',hp=44}}},
 {key='bloodguard',name="Blood Guard's Restoration",ids={1629},items={},bonuses={{6,'+33 healing power',hp=33}}},
}
-- Cloth Devout pieces can be equipped by Druids as confirmed by live gear.
-- Static effects are already represented by character stats; only differences
-- from the selected snapshot are applied to hypothetical builds.
for _,set in ipairs(S.Priest.sets) do
  if set.key=='devout' or set.key=='devoutLegacy' then D.sets[#D.sets+1]=S.Copy(set) end
end
-- Idol of Synthesis (Forever item 272429): 1 sec per caster-owned HoT
-- on the target at Swiftmend cast time. The required source HoT is certain.
D.relics={[272429]={swiftPerHot=1},[249396]={spiritMultiplier=.05},[279250]={swiftCD=3},[22399]={htCast=.15},[22398]={regrowthRejuv=.05},[23004]={htRefund=25}}

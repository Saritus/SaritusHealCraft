local _, S=...
-- Forever 1.60.1 rank records, post Holy Shock base-healing balance changes.
-- Static stats from equipment are already included in the live API snapshot.
local P={spells={},talents={},sets={},critSchool=2,critLabel='Holy',dataBuild='1.60.1.71619',traitIDs={},
 conditions={{'oath','Oath of Light: marked target'},{'holyInfusion','Infusion of Light: faster Holy Light'},{'favor','Divine Favor: guaranteed critical heal'},{'libramShock','Libram: Holy Light after Holy Shock'}}}
S.Paladin=P; S.classes.PALADIN=P
local function family(key,name,kind,coef,cast,rows,opts)
  for i,r in ipairs(rows) do
    local s={class='PALADIN',key=key,name=name,kind=kind,id=r[1],level=r[2],mana=r[3],min=r[4],max=r[5] or r[4],growth=r[6] or 0,growthLevels=5,rank=i,coefficient=coef,cast=cast,confidence='Forever rank data; scaling and level growth modeled'}
    for k,v in pairs(opts or {}) do s[k]=v end
    P.spells[#P.spells+1]=s
  end
end
family('hl','Holy Light','direct',2.5/3.5,2.5,{{635,1,35,39,47,4},{639,6,60,76,90,5.5},{647,14,110,142,168,8},{1026,22,190,267,307,12},{1042,30,275,425,479,15.5},{3472,38,365,610,682,19},{10328,46,465,850,948,23},{10329,54,580,1151,1283,27},{25292,60,660,1495,1665}})
family('fol','Flash of Light','direct',1.5/3.5,1.5,{{19750,20,35,43,49,5},{19939,26,50,62,70,6.5},{19940,34,70,95,107,8},{19941,42,90,142,160,9.5},{19942,50,115,210,236,11},{19943,58,140,286,320,13}})
family('shock','Holy Shock','direct',1.5/3.5,0,{{1311606,30,160,264,284},{20473,40,225,360,388},{20929,48,275,531,573},{20930,56,325,738,798}},{talent='shock',cooldown=10})
family('vigil',"Light's Vigil",'dependent',.143,1.5,{{1310911,40,585,315,333,10},{1311590,50,800,473,501,13.5},{1311595,60,1070,684,724}},{talent='vigil',multi=true,maxTargets=5,cooldown=6})
family('loh','Lay on Hands','emergency',0,0,{{633,10,0,0},{2800,30,0,0},{10310,50,0,0}},{cooldown=1200})
family('bulwark',"Templar's Bulwark",'absorb',0,0,{{1311015,20,110,0}},{talent='bulwark',cooldown=300,duration=8})
family('seal','Seal of Light','trigger',0,0,{{20165,30,110,39},{20347,40,140,53},{20348,50,180,76},{20349,60,210,94}},{duration=30})
family('judgement','Judgement','direct',0,0,{{20271,4,0,22,28}},{multi=true,maxTargets=5,cooldown=10,relicOnly=true})
family('wisdom','Blessing of Wisdom','resource',0,0,{{19742,14,30,12},{19850,24,45,18},{19852,34,60,24},{19853,44,90,30},{19854,54,110,36},{25290,60,125,40}},{duration=3600,ticks=720})
family('greaterWisdom','Greater Blessing of Wisdom','resource',0,0,{{25894,54,230,36},{25918,60,250,40}},{duration=3600,ticks=720})
family('sealWisdom','Seal of Wisdom','resource',0,0,{{20166,38,125,55},{20356,48,160,71},{20357,58,200,90}},{duration=30})
family('cleanse','Cleanse','direct',0,0,{{4987,42,0,200}},{setOnly=true})
P.talents={
 {'intellect','Divine Intellect',5,{20205,20206,20207,20209,20208},'Göttlicher Intellekt'},
 {'healingLight','Healing Light',3,{20237,20238,20239},'Heilendes Licht'},
 {'reverence','Reverence',2,{1310899},'Andacht'},
 {'illumination','Illumination',5,{20210,20212,20213,20214,20215},'Illumination'},
 {'favor','Divine Favor',1,{20216},'Göttliche Gunst'},
 {'holyInfusion','Infusion of Light',2,{426065},'Lichtinfusion'},
 {'holyPower','Holy Power',5,{5923,5924,5925,5926,25829},'Heilige Macht'},
 {'shock','Holy Shock',1,{1311606,20473},'Heiliger Schock'},
 {'oath','Oath of Light',1,{1328548},'Eid des Lichts'},
 {'boundless','Boundless Light',2,{1328550},'Grenzenloses Licht'},
 {'vigil',"Light's Vigil",1,{1310911},'Lichtwacht'},
 {'benediction','Benediction',5,{20101,20102,20103,20104,20105},'Segnung'},
 {'conviction','Conviction',3,{20117,20118,20119},'Überzeugung'},
 {'improvedJudgement','Improved Judgement',2,{25956,25957},'Verbessertes Richturteil'},
 {'bulwark',"Templar's Bulwark",1,{1311015},'Bollwerk des Templers'},
 {'sacredDuty','Sacred Duty',2,{31848,31849},'Heilige Pflicht'},
 {'spiritualFocus','Spiritual Focus',5,{20224,20225,20330,20331,20332},'Spiritueller Fokus'},
 {'sanctified','Sanctified Judgement',3,{},'Geheiligtes Richturteil'},
 {'purifying','Purifying Power',2,{},'Läuternde Macht'},
}
P.setKeys={'shockCD','hlCast','hastePct','judgementRefund','healProc','spellCrit','lohCD','judgementHeal','cleanseHeal'}
P.sets={
 {key='lightforge',name='Lightforge Armor',ids={188},items={16722,16723,16724,16725,16726,16727,16728,16729},bonuses={{3,'+18 healing power',hp=18},{5,'Temporary +65 spell power proc (live aura)'},{6,'+8 mana per 5 sec',mp5=8}}},
 {key='soulforge',name='Soulforge Armor',ids={1673},items={},bonuses={{3,'+8 mana per 5 sec',mp5=8},{4,'Temporary +65 spell power proc (live aura)'},{6,'+23 healing power',hp=23}}},
 {key='soulforgeLegacy',name='Soulforge Armor (alternate set)',ids={516},items={},bonuses={{4,'Temporary +65 spell power proc (live aura)'}}},
 {key='justice',name='Justice Armor',ids={2107},items={280936,280935,273914,280934,280931,273913,280933,273912,280932,273915},bonuses={{2,'+10 Spirit',spirit=10},{4,'+26 healing power',hp=26},{5,'Holy Shock cooldown reduced by 1 sec',shockCD=1}}},
 {key='justiceBattle',name='Justice Battlegear',ids={2106},items={},bonuses={{2,'+1% haste',hastePct=1}}},
 {key='freethinker',name="Freethinker's Armor",ids={475},items={},bonuses={{2,'+4 mana per 5 sec',mp5=4},{3,'Holy Light cast time reduced by 0.1 sec',hlCast=.1}}},
 {key='marshal',name="Field Marshal's Aegis",ids={402},items={},bonuses={{6,'+44 healing power',hp=44}}},
 {key='lieutenant',name="Lieutenant Commander's Aegis",ids={401},items={},bonuses={{2,'+44 healing power',hp=44}}},
 {key='champion',name="Champion's Aegis",ids={2082},items={},bonuses={{2,'+44 healing power',hp=44}}},
 {key='warlord',name="Warlord's Aegis",ids={2083},items={},bonuses={{6,'+44 healing power',hp=44}}},
 {key='eternal',name='Battlegear of Eternal Justice',ids={506},items={},bonuses={{3,'Judgement: 20% chance to restore 100 mana',judgementRefund=20}}},
 {key='lawbringer',name='Lawbringer Armor',ids={208},items={},bonuses={{3,'Judgement of Light proc chance increased by 10%'},{5,'+1% spell crit',spellCrit=1},{8,'Chance on melee hit to heal party (proc rate unknown)'}}},
 {key='judgementArmor',name='Judgement Armor',ids={217},items={},bonuses={{5,'+47 healing power',hp=47}}},
 {key='redemption',name='Redemption Armor',ids={528},items={},bonuses={{2,'Judgement of Light heals for 20 more',judgementHeal=20},{4,'Lay on Hands cooldown reduced by 12 min',lohCD=720},{6,'Chance to grant Holy Power (live aura)'},{8,'Cleanse heals the target for 200',cleanseHeal=200}}},
 {key='devout',name='Vestments of the Devout',ids={182},items={},bonuses={{3,'+18 healing power',hp=18},{5,'Healing spells: 5% chance to restore 200 mana',healProc=10}}},
}
P.relics={[23006]={folHeal=83},[272436]={hlCost=.05},[279248]={shockCrit=6},[228175]={hlAfterShock=.2},[22401]={sealDuration=4},[23201]={judgementHeal=true}}
P.itemEffects={[273329]={folCrit=2},[273363]={folCrit=2},[274250]={folCrit=2},[274256]={folCrit=2}}
P.critInt={13.3,14,14,14.7,14.7,15.3,16,16,16.7,16.7,17.3,18,18.7,19.3,20.7,20.7,21.3,22.7,22.7,24,24.7,25.3,26,26.7,28,28.7,28.7,30,30.7,31.9,32.7,33.3,34,34.7,36,36.6,37.3,38.6,39.4,40.7,41.3,42,43.3,43.3,44.6,45.2,46.7,48.1,48.8,50,50.8,51.3,52.6,53.2,54.6,55.2,55.9,58.1,58.8,59.9}
P.baseMana={60,64,84,90,112,120,129,154,165,192,205,219,249,265,282,315,334,354,390,412,435,459,499,525,552,579,621,648,675,702,729,756,798,825,852,879,906,933,960,987,1014,1041,1068,1110,1137,1164,1176,1203,1230,1257,1284,1311,1338,1365,1392,1419,1446,1458,1485,1512}

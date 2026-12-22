local _, S=...
-- Each row: spell ID, learned level, base mana, raw min/max (or total), optional base growth to rank cap.
-- Raw direct heal ranges cross-checked against ForeverDiff; growth deltas are estimates from rendered Codex values.
local P={spells={},talents={},sets={}}
S.classes={PRIEST=P}; S.Priest=P
local function family(key,name,kind,coefficient,cast,rows,opts)
  opts=opts or {}; for i,r in ipairs(rows) do
    local s={key=key,name=name,kind=kind,coefficient=coefficient,cast=cast,id=r[1],level=r[2],mana=r[3],min=r[4],max=r[5] or r[4],growth=r[6] or 0,rank=i,confidence='Extracted / modeled',growthLevels=5}
    for k,v in pairs(opts) do s[k]=v end
    if key=='shield' and i<10 then local raw=({44,86,154,226,291,368,470,591,749})[i]; s.growth=s.min-raw; s.min=raw; s.max=raw; s.shieldBaseMultiplier=({1.3,1.3,1.3,1.3,1.3,1.3,1.2,1.15,1.07})[i] end
    if key=='lesser' then s.cast=1+i*.5; s.coefficient=s.cast/3.5 end
    P.spells[#P.spells+1]=s
  end
end
family('lesser','Lesser Heal','direct',0,0,{{2050,1,30,46,56,1.5},{2052,4,45,86,102,3},{2053,10,75,151,175,6}},{improved=true,hope=true})
family('heal','Heal','direct',3/3.5,3,{{2054,16,155,250,290,10},{2055,22,205,350,400,14.5},{6063,28,255,490,556,20},{6064,34,305,611,691,22}},{improved=true,fury=true,hope=true})
family('greater','Greater Heal','direct',3/3.5,3,{{2060,40,370,794,894,25.5},{10963,46,455,1036,1162,29},{10964,52,545,1324,1482,33},{10965,58,655,1685,1879,37.5},{25314,60,710,1853,2067}},{improved=true,fury=true,hope=true})
family('flash','Flash Heal','direct',1.5/3.5,1.5,{{2061,20,125,174,214,9},{9472,26,155,225,273,11},{9473,32,185,283,341,12},{9474,38,215,349,417,13},{10915,44,265,463,551,16},{10916,50,315,589,699,18},{10917,56,380,757,893,18}},{hope=true})
family('renew','Renew','hot',1,0,{{139,8,30,45},{6074,14,65,75},{6075,20,105,125},{6076,26,140,160},{6077,32,170,205},{6078,38,205,270},{10927,44,250,370},{10928,50,305,510},{10929,56,365,670},{25315,60,410,830}},{ticks=5,duration=15,instant=true})
family('prayer','Prayer of Healing','group',2/7,3,{{596,30,410,172,184,4},{996,40,560,257,273,5},{10960,50,770,390,412,6.5},{10961,60,1030,567,599},{25316,60,1070,631,667}},{multi=true,maxTargets=5})
family('nova','Holy Nova','group',.107,0,{{15237,20,185,47,55,2},{15430,28,290,77,87,3},{15431,36,400,108,124,3},{27799,44,520,147,171,4},{27800,52,635,221,255,4},{27801,60,750,288,334}},{multi=true,maxTargets=5,talent='nova',instant=true})
family('penance','Penance','channel',.19,2,{{402174,30,150,126,126,7},{1240720,40,220,200,200,8},{1240721,50,270,268,268,11},{1316995,60,385,425}},{ticks=3,duration=2,cooldown=12,talent='penance',improved=true,hope=true,confidence='Estimated; rank cost/ID cross-source conflict'})
family('mending','Prayer of Mending','bounce',.43,0,{{401859,40,210,172},{1240826,50,305,298},{1240827,60,390,413}},{ticks=5,cooldown=10,talent='mending',multi=true,maxTargets=5,instant=true,improved=true,confidence='Estimated coefficient and charge count'})
family('shield','Power Word: Shield','absorb',.10,0,{{17,6,45,48},{592,12,80,92},{600,18,130,162},{3747,24,175,236},{6065,30,210,302},{6066,36,250,380},{10898,42,300,485},{10899,48,355,608},{10900,54,425,768},{10901,60,500,928}},{instant=true,cooldown=4,duration=30,noCrit=true})
local racial={{10,131,167},{18,247,305},{26,414,502},{34,540,650},{42,781,931},{50,1046,1240},{58,1269,1497}}
local function racials(ids) local r={}; for i,v in ipairs(racial) do r[i]={ids[i],v[1],0,v[2],v[3]} end; return r end
family('desperate','Desperate Prayer','direct',3/7,0,racials({13908,19236,19238,19240,19241,19242,19243}),{race='Dwarf',instant=true,cooldown=600,confidence='Estimated coefficient; long cooldown'})
family('grace','Divine Grace','direct',3/7,0,racials({1277370,1277371,1277372,1277374,1277376,1277377,1277378}),{race='Human',instant=true,cooldown=600,condition='Ally below 50% health; not self',confidence='Estimated; long cooldown'})
family('contingency','Contingency Plan','contingency',0,0,{{1277462,20,0,125},{1277634,30,0,200},{1277638,40,0,280},{1277639,50,0,510},{1277640,60,0,670}},{race='Gnome',instant=true,cooldown=600,duration=15,ticks=5,confidence='Base only; heal/absorb coefficients unknown',condition='Target drops below 35% health'})
family('sacrifice','Dark Sacrifice','resource',0,0,{{1277324,20,0,400},{1277325,30,0,680},{1277326,40,0,1020},{1277327,50,0,1290},{1277328,60,0,1600}},{race='Scourge',instant=true,cooldown=600,duration=15,noCrit=true,confidence='Spirit bonus estimated'})
for _,s in ipairs(P.spells) do if s.key=='contingency' then s.absorbBase=({155,290,467,596,926})[s.rank] end end
-- Legacy DB records, never presented as trainable without a positive spellbook check.
family('binding','Binding Heal','group',3/7,1.5,{{401937,25,155,225,273},{1240770,32,185,283,341},{1240771,38,215,349,417},{1240772,44,265,463,551},{1240773,50,315,589,699},{1240774,56,380,757,893}},{multi=true,maxTargets=2,legacy=true,confidence='Legacy record; only shown if learned'})
P.talents={
 {'twin','Twin Disciplines',5,{1225132,47586,47587,47588,47589,47590},'Zwillingsdisziplinen'},
 {'mentalStrength','Mental Strength',5,{18551,18552,18553,18554,18555},'Mentale Stärke'},
 {'mental','Mental Agility',3,{14520,14780,14781,14782,14783},'Mentale Beweglichkeit'},
 {'shield','Improved Power Word: Shield',3,{14748,14768,14769},'Verbessertes Machtwort: Schild'},
 {'meditation','Meditation',3,{14521,14776,14777},'Meditation'},
 {'inner','Inner Focus',1,{14751},'Innerer Fokus'},
 {'soul','Soul Warding',1,{402000,63574},'Seelenschutz'},
 {'penance','Penance',1,{402174,47540},'Sühne'},
 {'hope','Renewed Hope',5,{425280,57470,57472},'Erneuerte Hoffnung'},
 {'aegis','Divine Aegis',3,{431622,47509,47511,47515},'Göttliche Aegis'},
 {'infusion','Power Infusion',1,{10060},'Seele der Macht'},
 {'renew','Improved Renew',3,{14908,15020,17191},'Verbesserte Erneuerung'},
 {'holycrit','Holy Specialization',5,{14889,15008,15009,15010,15011},'Heiligspezialisierung'},
 {'fury','Divine Fury',5,{18530,18531,18533,18534,18535},'Göttlicher Furor'},
 {'nova','Holy Nova',1,{15237},'Heilige Nova'},
 {'improved','Improved Healing',3,{14912,15013,15014},'Verbessertes Heilen'},
 {'searing','Searing Light',2,{14909,15017},'Sengendes Licht'},
 {'binding','Holy Binding',1,{1328569},'Heilige Bindung'},
 {'litany','Litany of Light',2,{},'Litanei des Lichts'},
 {'guidance','Spiritual Guidance',5,{14901,15028,15029,15030,15031},'Geistige Führung'},
 {'healing','Spiritual Healing',3,{14898,15349,15354,15355,15356},'Spirituelle Heilung'},
 {'mending','Prayer of Mending',1,{401859,33076},'Gebet der Besserung'},
 {'redemption','Spirit of Redemption',1,{20711},'Geist der Erlösung'},
}
P.setKeys={'oracleSelf','renewTicks'}
P.sets={
 {key='devout',name='Vestments of the Devout',ids={182},items={16690,16691,16692,16693,16694,16695,16696,16697},bonuses={{3,'Healing +18',hp=18},{5,'5% chance to restore 200 mana',proc=10},{6,'MP5 +8',mp5=8}}},
 {key='virtuous',name='Vestments of the Virtuous',ids={1675},items={22078,22079,22080,22081,22082,22083,22084,22085},bonuses={{3,'MP5 +8',mp5=8},{4,'5% chance to restore 200 mana',proc=10},{6,'Healing +23',hp=23}}},
 {key='virtuousLegacy',name='Vestments of the Virtuous (alternate set)',ids={514},items={},bonuses={{6,'Healing +23',hp=23}}},
 {key='devoutLegacy',name='Vestments of the Devout (alternate set)',ids={1674},items={},bonuses={{4,'Healing +23',hp=23},{6,'5% chance to restore 200 mana',proc=10}}},
 {key='conviction',name='Vestments of Conviction',ids={2104},items={280918,280917,280912,280913,280915,280914},bonuses={{2,'Spirit +10',spirit=10},{4,'Healing +26',hp=26},{5,'Penance / Mending cooldown -1s',cooldown=1}}},
 -- Forever set 507, spells 26169/26171: https://www.wowhead.com/forever/item-set=507/garments-of-the-oracle
 {key='oracle',name='Garments of the Oracle',ids={507},items={21348,21349,21350,21351,21352},bonuses={{3,'20% chance to heal yourself for 10% of healing on others',oracleSelf=.02},{5,'Renew lasts 3 sec longer',renewTicks=1}}},
}

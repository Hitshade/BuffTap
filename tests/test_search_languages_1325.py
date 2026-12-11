"""Intent/discovery checks; no controls are executed by searching."""
import json
from test_bufftap import test

cases={
 'deDE':[('Waffenöl nur im Dungeon','weap.location'),('Ton ausschalten','sound.default'),('Vorräte Warnschwelle','sup.stock'),('Danke flüstern','thanks.message'),('Sprache Englisch','interface.language'),('Maus Essen auswählen','helpers.quick'),('kleinsten Vorrat zuerst','cons.food')],
 'esES':[('aceite solo en mazmorras','weap.location'),('silenciar sonido','sound.default'),('comida al pasar el ratón','helpers.quick'),('umbral de existencias','sup.stock'),('susurrar gracias','thanks.message'),('idioma inglés','interface.language'),('restaurar recordatorios descartados','helpers.restore')],
 'frFR':[('huile seulement en donjon','weap.location'),('couper le son','sound.default'),('nourriture au survol','helpers.quick'),('seuil de stock','sup.stock'),('chuchoter merci','thanks.message'),('langue anglaise','interface.language'),('muet rappels','sound.default')],
 'ptBR':[('óleo só em masmorras','weap.location'),('desativar som','sound.default'),('comida ao passar o mouse','helpers.quick'),('limite de estoque','sup.stock'),('sussurrar obrigado','thanks.message'),('idioma inglês','interface.language'),('masmorra óleos','weap.location')],
 'ruRU':[('масло только в подземельях','weap.location'),('отключить звук','sound.default'),('еда при наведении','helpers.quick'),('порог запасов','sup.stock'),('спасибо шепотом','thanks.message'),('английский язык','interface.language'),('ВЫКЛЮЧИТЬ ЗВУКИ','sound.default')],
 'zhCN':[('武器油仅限副本','weap.location'),('关闭声音','sound.default'),('鼠标悬停选择食物','helpers.quick'),('库存不足提醒','sup.stock'),('私聊感谢','thanks.message'),('英语界面','interface.language'),('食物库存最少优先','cons.food')],
 'zhTW':[('武器油僅限副本','weap.location'),('關閉音效','sound.default'),('滑鼠懸停選擇食物','helpers.quick'),('庫存不足提醒','sup.stock'),('密語感謝','thanks.message'),('英文介面','interface.language'),('食物庫存最少優先','cons.food')],
 'koKR':[('던전에서만 오일','weap.location'),('소리 끄기','sound.default'),('마우스 오버 음식 선택','helpers.quick'),('재고 부족 알림','sup.stock'),('감사 귓속말','thanks.message'),('영어 언어','interface.language'),('저주 해제 전투','cleanse.self')],
 'itIT':[('olio solo nelle spedizioni','weap.location'),('disattivare suono','sound.default'),('cibo al passaggio del mouse','helpers.quick'),('soglia scorte','sup.stock'),('sussurrare grazie','thanks.message'),('lingua inglese','interface.language'),('audio promemoria','sound.default')],
}
for loc, queries in cases.items():
    code='playerClass="PRIEST"; local B=BuffTap; B:InitDB(); B:Options(); local before=B:ExportSettings(); '
    for query,destination in queries:
        code+='do local rows=B:FindSettings('+json.dumps(query,ensure_ascii=False)+'); local found=false; for i=1,math.min(3,#rows) do if rows[i].entry.id=='+json.dumps(destination)+' then found=true end end; assert(found,'+json.dumps(query,ensure_ascii=False)+'); end; '
    code+='assert(B:ExportSettings()==before)'
    test('Native task queries and unseen combinations '+loc,code,locale=loc)

for locale,base in [('esMX','esES'),('ptPT','ptBR')]:
    query,destination=cases[base][0]
    test('Search task vocabulary inherits runtime locale alias '+locale,'BuffTap:Options(); local rows=BuffTap:FindSettings('+json.dumps(query,ensure_ascii=False)+'); assert(rows[1].entry.id=='+json.dumps(destination)+')',locale=locale)

negatives={'enUS':'do not cleanse','deDE':'nicht reinigen','esES':'no disipar','frFR':'ne pas dissiper','ptBR':'não dissipar','ruRU':'не очищение','zhCN':'不要驱散','zhTW':'不要驅散','koKR':'해제 금지','itIT':'non dissolvi'}
for loc,query in negatives.items():
    test('Negation preserves Never cleanse intent '+loc,'playerClass="PRIEST"; local B=BuffTap; B:InitDB(); B:Options(); local rows=B:FindSettings('+json.dumps(query,ensure_ascii=False)+'); assert(rows[1] and rows[1].entry.id=="cleanse.never"); assert(#B:FindSettings('+json.dumps(query+' gibberish qzxv',ensure_ascii=False)+')==0)',locale=loc)

for loc in cases:
    test('Exact UI titles remain first-tier matches '+loc,'local B=BuffTap; B:Options(); for _,e in ipairs(B:SettingsDestinations()) do if B:SettingsDestinationApplies(e) then local query=B:Text(e.title); local rows=B:FindSettings(query); local found=false; for _,r in ipairs(rows) do if r.entry.id==e.id then found=true; if not e.id:match("^page%.") then assert(rows[1].score==r.score,query) end end end; assert(found,query) end end',locale=loc)

for loc in ('zhCN','zhTW'):
    test('Unknown CJK tails do not become partial task matches '+loc,'local B=BuffTap; B:Options(); assert(#B:FindSettings('+json.dumps('鼠标悬停食物火星飞船' if loc=='zhCN' else '滑鼠懸停食物火星飛船',ensure_ascii=False)+')==0)',locale=loc)

for cls in ('WARRIOR','PALADIN','HUNTER','ROGUE','PRIEST','SHAMAN','MAGE','WARLOCK','DRUID'):
    test('Local task routing preserves class applicability '+cls,'playerClass="'+cls+'"; local B=BuffTap; B:InitDB(); B:Options(); local before=B:ExportSettings(); for _,q in ipairs({"战斗驱散","私聊感谢","食物库存最少优先"}) do local rows=B:FindSettings(q); assert(#rows<=8); for _,r in ipairs(rows) do assert(B:SettingsDestinationApplies(r.entry)) end end; if playerClass=="WARRIOR" or playerClass=="HUNTER" or playerClass=="ROGUE" or playerClass=="WARLOCK" then assert(#B:FindSettings("战斗驱散")==0) end; assert(B:ExportSettings()==before)',locale='zhCN')

test('English override retains client task words without loading dictionaries', 'GetLocale=function() return "deDE" end; local B=BuffTap; B.clientLocale="deDE"; B.locale="enUS"; B.settingsIndex=nil; B:Options(); assert(B:Text("Language")=="Language"); assert(B:FindSettings("Sprache Englisch")[1].entry.id=="interface.language"); assert(B:FindSettings("food hover")[1].entry.id=="helpers.quick")')
test('Korean ambiguous all/enchanting terms are not oil or rebirth commands','local B=BuffTap; B:Options(); assert(#B:FindSettings("전부")==0); assert(#B:FindSettings("마법부여")==0)',locale='koKR')

test('Locale task terms have no conflicting literal meanings','for locale,v in pairs(BuffTap.SearchVocabulary) do local seen={}; for canonical,variants in pairs(v.words) do for term in variants:gmatch("[^|]+") do assert(not seen[term] or seen[term]==canonical,locale.." "..term); seen[term]=canonical end end; for term in v.ignore:gmatch("[^|]+") do assert(not seen[term],locale.." filler "..term) end end')
test('English diagnostics negation is not rewritten into cleansing','local B=BuffTap; B:Options(); local rows=B:FindSettings("not working"); local found=false; for _,r in ipairs(rows) do if r.entry.id=="diag.why" then found=true end end; assert(found); assert(B:FindSettings("not cleanse")[1].entry.id=="cleanse.never")')

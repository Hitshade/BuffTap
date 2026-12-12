-- This Source Code Form is subject to the Mozilla Public License, v. 2.0.
local _,B=...
-- Small task vocabulary, not UI translations or a general language parser.
-- Variants are literal phrases separated by |. Only the active/client locale is built.
B.SearchIntentTerms={
 ["weap.location"]="oil weapon dungeon raid location only",
 ["sound.default"]="mute sound off reminder",
 ["helpers.quick"]="food hover mouse choose",
 ["sup.stock"]="stock threshold low reminder",
 ["thanks.message"]="thank whisper message",
 ["helpers.restore"]="restore dismissed hidden reminder",
 ["cleanse.self"]="cleanse combat self",
 ["cleanse.never"]="never cleanse ignore debuff",
 ["interface.language"]="english language interface",
 ["interface.chatlanguage"]="whisper message request thank",
 ["cons.food"]="food stock lowest first order",
}
B.SearchVocabulary={
 deDE={ignore="nur|im|in|beim|am|der|die|das|den|dem|ein|eine|fur|zu|mit|ich|meine",words={
 oil="waffenol|waffenole|ol|ole",weapon="waffe|waffen",dungeon="dungeon|dungeons|instanz|instanzen",raid="schlachtzug|schlachtzuge",
 mute="stumm|stummschalten",off="ausschalten|abschalten|deaktivieren",sound="ton|tone|klang|sound",food="essen|nahrung",hover="uberfahren|mauszeiger|mouseover",mouse="maus",choose="auswahlen|wahlen",
 stock="vorrate|vorrat|bestand",threshold="warnschwelle|schwelle|grenze",low="wenig|niedrig",thank="danke|bedanken",whisper="flustern|flusternachricht",message="nachricht",
 restore="wiederherstellen|fortsetzen",dismissed="ausgeblendete|ausgeblendet|verworfene",hidden="versteckte|versteckt",reminder="erinnerung|erinnerungen",cleanse="reinigen|entfluchen|bannen",combat="kampf",never="nicht|niemals|nie",
 english="englisch|englische",language="sprache",interface="oberflache",lowest="kleinste|kleinsten|niedrigsten",first="zuerst",order="reihenfolge"}},
 esES={ignore="solo|solamente|en|al|el|la|los|las|un|una|de|del|para|por|mi|mis|como",words={
 oil="aceite|aceites",weapon="arma|armas",dungeon="mazmorra|mazmorras|instancia|instancias",raid="banda|bandas",
 mute="silenciar|silencio",off="desactivar|apagar",sound="sonido|sonidos",food="comida|alimento|alimentos",hover="pasar|sobre|pasar el raton",mouse="raton|mouse",choose="elegir|seleccionar",
 stock="existencias|suministros|inventario",threshold="umbral|limite",low="bajo|bajas|pocas",thank="gracias|agradecer",whisper="susurrar|susurro|susurros",message="mensaje",
 restore="restaurar|recuperar",dismissed="descartados|descartado|ignorados",hidden="ocultos|ocultas",reminder="recordatorio|recordatorios",cleanse="disipar|limpiar|desmaldecir",combat="combate",never="no|nunca",
 english="ingles|inglesa",language="idioma|lengua",interface="interfaz",lowest="menor|menores",first="primero",order="orden"}},
 frFR={ignore="seulement|uniquement|en|le|la|les|un|une|de|des|du|au|aux|pour|mon|mes|comment",words={
 oil="huile|huiles",weapon="arme|armes",dungeon="donjon|donjons|instance|instances",raid="raid|raids",
 mute="muet|silencieux",off="couper|desactiver|arreter",sound="son|sons|sonore",food="nourriture|repas",hover="survol|survoler",mouse="souris",choose="choisir|selectionner",
 stock="stock|stocks|reserves",threshold="seuil|limite",low="faible|bas",thank="merci|remercier",whisper="chuchoter|chuchotement|chuchotements",message="message",
 restore="retablir|restaurer|recuperer",dismissed="masques|ignores",hidden="masque|cache|caches",reminder="rappel|rappels",cleanse="dissiper|purifier|decurs|decurse",combat="combat",never="ne|pas|jamais",
 english="anglais|anglaise",language="langue",interface="interface",lowest="petit|petits|petites",first="abord|premier",order="ordre"}},
 ptBR={ignore="so|somente|apenas|em|ao|a|o|as|os|um|uma|de|do|da|dos|das|para|por|meu|minha|como",words={
 oil="oleo|oleos",weapon="arma|armas",dungeon="masmorra|masmorras|instancia|instancias",raid="raide|raides|raid",
 mute="silenciar|mudo",off="desativar|desligar",sound="som|sons",food="comida|alimento|alimentos",hover="passar|sobre|passar o mouse|passar o rato",mouse="mouse|rato",choose="escolher|selecionar",
 stock="estoque|estoques|inventario|suprimentos",threshold="limite|limiar",low="baixo|pouco",thank="obrigado|obrigada|agradecer",whisper="sussurrar|sussurro|sussurros",message="mensagem",
 restore="restaurar|recuperar",dismissed="dispensados|dispensado|ignorados",hidden="ocultos|escondidos",reminder="lembrete|lembretes",cleanse="dissipar|purificar|remover maldicao",combat="combate",never="nao|nunca",
 english="ingles|inglesa",language="idioma|lingua",interface="interface",lowest="menor|menores",first="primeiro",order="ordem"}},
 ruRU={ignore="только|в|во|на|при|для|из|я|мои|мой|как",words={
 oil="масло|масла",weapon="оружие|оружия",dungeon="подземелье|подземельях|подземелья|инстанс|инстансах",raid="рейд|рейдах|рейды",
 mute="беззвучно",off="отключить|выключить|убрать",sound="звук|звуки|звука",food="еда|еду|пища",hover="наведении|наведение|навести",mouse="мышь|мыши|мышкой",choose="выбор|выбрать",
 stock="запасы|запасов|припасы|остаток",threshold="порог|порога|лимит",low="мало|низкий",thank="спасибо|благодарность|поблагодарить",whisper="шепот|шепотом|шепнуть",message="сообщение",
 restore="восстановить|вернуть",dismissed="скрытые|отклоненные|отмененные",hidden="скрыть|скрытый",reminder="напоминания|напоминание|напоминаний",cleanse="очищение|очистить|диспел|снять проклятие",combat="бой|бою|боевое",never="не|никогда",
 english="английский|английском",language="язык|языка",interface="интерфейс",lowest="меньше|наименьший",first="сначала",order="порядок"}},
 zhCN={segment=true,ignore="仅限|只在|只|在|时|的|已|从|为|我|我的|如何",words={
 oil="武器油|法力之油|巫师之油",weapon="武器",dungeon="副本|地下城",raid="团队副本",
 mute="静音",off="关闭|关掉|禁用",sound="声音|音效",food="食物|食品",hover="鼠标悬停|悬停|鼠标移上",mouse="鼠标",choose="选择",
 stock="库存|补给|存量",threshold="阈值|下限",low="不足|低于",thank="感谢|谢谢",whisper="私聊|密语|悄悄话",message="消息",
 restore="恢复|重新显示",dismissed="忽略|已忽略",hidden="隐藏",reminder="提醒|提示",cleanse="驱散|净化|解诅咒",combat="战斗|战斗中",never="不要|不|永不",
 english="英语|英文",language="语言",interface="界面",lowest="最少|最低|最小",first="优先|先",order="顺序"}},
 zhTW={segment=true,ignore="僅限|只在|只|在|時|的|已|從|為|我|我的|如何",words={
 oil="武器油|法力之油|巫師之油",weapon="武器",dungeon="副本|地城|地下城",raid="團隊副本",
 mute="靜音",off="關閉|關掉|停用",sound="聲音|音效",food="食物|食品",hover="滑鼠懸停|懸停|滑鼠移上",mouse="滑鼠",choose="選擇",
 stock="庫存|補給|存量",threshold="閾值|下限",low="不足|低於",thank="感謝|謝謝",whisper="密語|私聊|悄悄話",message="訊息",
 restore="恢復|重新顯示",dismissed="忽略|已忽略",hidden="隱藏",reminder="提醒|提示",cleanse="驅散|淨化|解詛咒",combat="戰鬥|戰鬥中",never="不要|不|永不",
 english="英語|英文",language="語言",interface="介面",lowest="最少|最低|最小",first="優先|先",order="順序"}},
 koKR={ignore="중|동안|에서|만|내|나의|어떻게",words={
 oil="오일|무기 오일",weapon="무기",dungeon="던전|던전에서|던전에서만|인스턴스",raid="공격대|공대",
 mute="음소거|무음",off="끄기|끄는|끄고|비활성화",sound="소리|효과음",food="음식|음식을",hover="오버|마우스오버",mouse="마우스",choose="선택|고르기",
 stock="재고|보급품",threshold="기준|한도|임계값",low="부족|낮은",thank="감사|고마움",whisper="귓속말|귓말",message="메시지",
 restore="복원|복구|다시 표시",dismissed="숨긴|무시한",hidden="숨기기|숨김",reminder="알림|알림을",cleanse="해제|정화|저주 해제",combat="전투|전투중",never="않기|금지|절대 안",
 english="영어",language="언어",interface="인터페이스",lowest="최소|적은",first="먼저|우선",order="순서"}},
 itIT={ignore="solo|soltanto|in|nelle|nella|nel|al|alla|del|della|di|il|lo|la|i|gli|le|un|una|per|mio|come",words={
 oil="olio|oli",weapon="arma|armi",dungeon="spedizione|spedizioni|istanza|istanze",raid="incursione|incursioni|raid",
 mute="silenzioso|silenziare",off="disattivare|disattiva|spegnere",sound="suono|suoni|audio",food="cibo|alimenti",hover="passaggio|passare|sorvolo",mouse="mouse",choose="scegliere|selezionare",
 stock="scorte|scorta|inventario",threshold="soglia|limite",low="basso|basse|poche",thank="grazie|ringraziare",whisper="sussurrare|sussurro|sussurri",message="messaggio",
 restore="ripristinare|ripristina|recuperare",dismissed="ignorati|ignorato|scartati",hidden="nascosti|nascosto",reminder="promemoria|avviso|avvisi",cleanse="dissolvi|dissolvere|purificare",combat="combattimento|battaglia",never="non|mai",
 english="inglese",language="lingua",interface="interfaccia",lowest="minore|minori|piccole",first="prima",order="ordine"}},
}
-- Cross-page discovery terms. Keep ambiguity (for example a generic "size") in
-- the bounded result list instead of making it an instruction to change a value.
local common={
 deDE={resting="stadt|gasthaus|ausruhen|ruhend",camp="lager|lagerfeuer|schlafsack",nearby="nahe|umgebung|spieler in der nahe",target="ziel",party="gruppe",raid="raid|schlachtzug|schlachtzuge",invite="einladen|einladung",request="anfragen|anfrage|bitten",size="grosse|grosser|kleiner",opacity="deckkraft|transparenz",font="schrift|schriftart",color="farbe|farben",key="taste|tastenbelegung|bindung",grid="raster|kastchen",spacing="abstand",poison="gift|gifte",curse="fluch|fluche",disease="krankheit|krankheiten",magic="magie",pet="begleiter|haustier",spec="spezialisierung",blacklist="sperrliste|blockieren",mana="mana",flask="flaschchen",elixir="elixier",tracking="aufspuren|krauter|bergbau",reagent="reagenz|reagenzien",ammo="munition|pfeile|kugeln"},
 esES={resting="ciudad|posada|descanso|descansando",camp="campamento|fogata|saco de dormir",nearby="cercanos|cerca",target="objetivo",party="grupo",invite="invitar|invitacion",request="pedir|solicitar|solicitud",size="tamano|grande|pequeno",opacity="opacidad|transparencia",font="fuente|letra",color="color|colores",key="tecla|atajo",grid="cuadricula",spacing="espaciado|separacion",poison="veneno|venenos",curse="maldicion|maldiciones",disease="enfermedad|enfermedades",magic="magia",pet="mascota",spec="especializacion",blacklist="lista negra|bloquear",mana="mana",flask="frasco|frascos",elixir="elixir|elixires",tracking="rastreo|hierbas|mineria",reagent="reactivo|reactivos",ammo="municion|flechas|balas"},
 frFR={resting="ville|auberge|repos",camp="campement|feu de camp|sac de couchage",nearby="proximite|proches",target="cible",party="groupe",invite="inviter|invitation",request="demander|demande",size="taille|agrandir|reduire",opacity="opacite|transparence",font="police|ecriture",color="couleur|couleurs",key="touche|raccourci",grid="grille",spacing="espacement",poison="poison|poisons",curse="malediction|maledictions",disease="maladie|maladies",magic="magie",pet="familier",spec="specialisation",blacklist="liste noire|bloquer",mana="mana",flask="flacon|flacons",elixir="elixir|elixirs",tracking="pistage|herbes|minage",reagent="composant|composants",ammo="munitions|fleches|balles"},
 ptBR={resting="cidade|estalagem|descanso|descansando",camp="acampamento|fogueira|saco de dormir",nearby="proximos|perto",target="alvo",party="grupo",invite="convidar|convite",request="pedir|solicitar|pedido",size="tamanho|maior|pequeno",opacity="opacidade|transparencia",font="fonte|letra",color="cor|cores",key="tecla|atalho",grid="grade",spacing="espacamento",poison="veneno|venenos",curse="maldicao|maldicoes",disease="doenca|doencas",magic="magia",pet="ajudante|mascote|pet",spec="especializacao",blacklist="lista negra|bloquear",mana="mana",flask="frasco|frascos",elixir="elixir|elixires",tracking="rastrear|ervas|mineracao",reagent="reagente|reagentes",ammo="municao|flechas|balas"},
 ruRU={resting="город|городе|таверна|отдых",camp="лагерь|костер|спальный мешок",nearby="рядом|поблизости",target="цель|цели",party="группа|группе",invite="пригласить|приглашение",request="попросить|запрос",size="размер|увеличить|уменьшить",opacity="прозрачность|непрозрачность",font="шрифт",color="цвет|цвета",key="клавиша|клавиши|бинд",grid="сетка",spacing="интервал|расстояние",poison="яд|яды",curse="проклятие|проклятия",disease="болезнь|болезни",magic="магия|магии",pet="питомец|питомца",spec="спек|специализация",blacklist="черный список|заблокировать",mana="мана|маны",flask="настой|фласка",elixir="эликсир",tracking="отслеживание|травы|руда",reagent="реагент|реагенты",ammo="боеприпасы|стрелы|пули"},
 zhCN={resting="主城|城市|旅馆|休息",camp="营地|篝火|睡袋",nearby="附近",target="目标",party="小队",raid="团队|团队副本",invite="邀请",request="请求|索要",size="大小|放大|缩小",opacity="透明度|不透明度",font="字体",color="颜色",key="快捷键|按键",grid="网格|格子",spacing="间距",poison="毒药|中毒",curse="诅咒",disease="疾病",magic="魔法",pet="宠物",spec="专精|天赋",blacklist="黑名单|屏蔽",mana="法力",flask="合剂",elixir="药剂",tracking="追踪|草药|采矿",reagent="施法材料|材料",ammo="弹药|箭矢|子弹"},
 zhTW={resting="主城|城市|旅館|休息",camp="營地|營火|睡袋",nearby="附近",target="目標",party="隊伍|小隊",raid="團隊|團隊副本",invite="邀請",request="請求|索取",size="大小|放大|縮小",opacity="透明度|不透明度",font="字體",color="顏色",key="快捷鍵|按鍵",grid="網格|格子",spacing="間距",poison="毒藥|中毒",curse="詛咒",disease="疾病",magic="魔法",pet="寵物",spec="專精|天賦",blacklist="黑名單|封鎖",mana="法力",flask="精煉藥劑",elixir="藥劑",tracking="追蹤|草藥|採礦",reagent="施法材料|材料",ammo="彈藥|箭矢|子彈"},
 koKR={resting="도시|여관|휴식",camp="야영|야영지|모닥불|침낭",nearby="주변|근처",target="대상",party="파티",invite="초대",request="요청",size="크기|확대|축소",opacity="투명도|불투명도",font="글꼴|폰트",color="색상",key="단축키|키",grid="격자",spacing="간격",poison="독|독약",curse="저주",disease="질병",magic="마법",pet="소환수|야수",spec="특성|전문화",blacklist="차단 목록",mana="마나",flask="영약",elixir="비약",tracking="추적|약초|채광",reagent="재료",ammo="탄약|화살|총알"},
 itIT={resting="citta|locanda|riposo",camp="accampamento|falo|sacco a pelo",nearby="vicini|vicino",target="bersaglio",party="gruppo",invite="invitare|invito",request="richiedere|richiesta",size="dimensione|dimensioni|ingrandire|rimpicciolire",opacity="opacita|trasparenza",font="carattere|font",color="colore|colori",key="tasto|scorciatoia",grid="griglia",spacing="spaziatura",poison="veleno|veleni",curse="maledizione|maledizioni",disease="malattia|malattie",magic="magia",pet="famiglio",spec="specializzazione",blacklist="lista nera|bloccare",mana="mana",flask="tonico|tonici",elixir="elisir",tracking="individuazione|erbe|estrazione",reagent="reagente|reagenti",ammo="munizioni|frecce|proiettili"},
}
for locale,words in pairs(common) do
 local destination=B.SearchVocabulary[locale].words
 for canonical,variants in pairs(words) do
  destination[canonical]=destination[canonical] and destination[canonical].."|"..variants or variants
 end
end

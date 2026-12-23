from test_bufftap import test, tests
test('Ticked elixirs each get a reminder; a line-mate covers its line',"""local B=BuffTap
stock(13452,17538); stock(250350,1250985); stock(9187,11334); consumables('ferocity')
B.db.consumableFamilies['elixir:13452']=true; B.db.consumableFamilies['elixir:250350']=true
refresh(); assert(B.action and (B.action.itemID==13452 or B.action.itemID==250350),'first elixir offered')
aura('player',17538,'Elixir of the Mongoose',1700,1800); B:InvalidateConsumables(); refresh()
assert(B.action and B.action.itemID==250350,'second elixir offered while first is up')
aura('player',1250985,'Elixir of Ferocity',1700,1800); B:InvalidateConsumables(); refresh(); assert(not B.action,'all up '..tostring(B.action and (B.action.itemID or B.action.name)))""")
test('Greater Agility counts for a ticked Mongoose',"""local B=BuffTap
stock(13452,17538); consumables('ferocity'); B.db.consumableFamilies['elixir:13452']=true
aura('player',11334,'Greater Agility',1700,1800); refresh(); assert(not B.action,tostring(B.action and (B.action.itemID or B.action.name)))""")
test('Old single choice still works until something is ticked',"""local B=BuffTap
stock(250350,1250985); consumables('ferocity'); refresh(); assert(B.action and B.action.itemID==250350)
assert(B:ElixirTicked(B:ElixirFamilyFor(250350)))""")
test('Ticking an elixir unticks its line-mates',"""local B=BuffTap; consumables('ferocity')
B:ToggleElixir(13452); B:ToggleElixir(9187)
assert(B:ElixirTicked(B:ElixirFamilyFor(9187)) and not B:ElixirTicked(B:ElixirFamilyFor(13452)))
assert(B:ElixirLineTicked(B:ElixirFamilyFor(13452))~=nil)
B:ToggleElixir(250350); assert(B:ElixirTicked(B:ElixirFamilyFor(250350)) and B:ElixirTicked(B:ElixirFamilyFor(9187)))""")
test('Elixir icons and a scrolling supply list',"""local B=BuffTap; B.db.suppliesEnabled=true
for _,id in ipairs({13452,250350,13454,9264,250335,250341,20004}) do stock(id,1); B.db.consumableFamilies['elixir:'..id]=true end
consumables('ferocity'); B.db.consumableFamilies.food=true; B.db.consumableFamilies.flask=true
B:Options()
local f=B.options; local row
for _,r in ipairs(f.consumableRows) do if r.family.key=='ferocity' then row=r end end
local shown=0; for _,b in ipairs(row.strip) do if b:IsShown() then shown=shown+1 end end; assert(shown==7,'icons '..shown)
local bt=B.itemPicker; B.db.pickerBagsOnly=false; B:ChooseConsumable(row.family,row.prev); assert(not B.itemPicker.bags:GetChecked(),'bags filter remembered')
B:UpdateSupplyOptions(); assert(f.supplyMaxOffset>0,'scrolls '..tostring(f.supplyMaxOffset))
f.supplyOffset=1; B:UpdateSupplyOptions(); assert(f.supplyRows[1].entry and f.supplyRows[1].entry.key~=nil)""")
test('Utility is a checklist; Firewaters share a line',"""local B=BuffTap
stock(12217,15852); stock(9088,11371); consumables('utility')
B:ToggleElixir(12217); B:ToggleElixir(9088)
refresh(); assert(B.action and (B.action.itemID==12217 or B.action.itemID==9088))
aura('player',15852,'Dragonbreath Chili',500,600); B:InvalidateConsumables(); refresh(); assert(B.action and B.action.itemID==9088,'second utility')
B:ToggleElixir(246948); B:ToggleElixir(12820); assert(not B:ElixirTicked(B:ElixirFamilyFor(246948)))""")
test('Custom supply items are tracked and removable',"""local B=BuffTap; B.db.suppliesEnabled=true; B:InitSupplies()
stock(2589,1); assert(B:AddSupplyItem('2589')); assert(not B:AddSupplyItem('2589'))
advance(2.1); B:InvalidateSupplies(true); local found
for _,e in ipairs(B:SyncSupplies()) do if e.key=='custom:2589' then found=e end end
assert(found and found.kind=='custom' and found.count>0,'tracked '..tostring(found and found.count))
B:RemoveSupplyItem(2589); B:InvalidateSupplies(true); for _,e in ipairs(B:SyncSupplies()) do assert(e.key~='custom:2589') end""")
test('Dropping an item on the supply list tracks it',"""local B=BuffTap; B.db.suppliesEnabled=true; B:InitSupplies(); B:Options()
GetCursorInfo=function() return 'item',2589 end; ClearCursor=function() end
B.options.supplyList:GetScript('OnReceiveDrag')(B.options.supplyList)
local found=false; for _,id in ipairs(B.db.supplyCustom) do if id==2589 then found=true end end; assert(found,'n='..#B.db.supplyCustom..' cur='..tostring(GetCursorInfo())..' combat='..tostring(InCombatLockdown and InCombatLockdown()))""")
test('Tracked items show even with supply warnings off',"""local B=BuffTap; B.db.suppliesEnabled=false; B.db.supplyCustom={2589}; stock(2589,1); B:Options()
B:UpdateSupplyOptions(); assert(B.options.supplyRows[1]:IsShown() and B.options.supplyRows[1].entry.key=='custom:2589')
assert(B.options.supplyRows[1].remove:IsShown())""")
test('Supplies reminder: resting only by default, anywhere when asked, preview on its tab',"""local B=BuffTap; B.db.suppliesEnabled=true; B.db.supplyCustom={2589}; stock(2589,1)
B.db.supplySettings['custom:2589']={enabled=true,minimum=10,target=12}
B:InitSupplies(); advance(2.1); B:InvalidateSupplies(true); B:SyncSupplies()
assert(#B.supplyWarnings>0,'warning')
IsResting=function() return false end; B:UpdateSupplyBadge(); assert(not (B.supplyBadge and B.supplyBadge:IsShown()),'hidden out in the world')
IsResting=function() return true end; B:UpdateSupplyBadge(); assert(B.supplyBadge and B.supplyBadge:IsShown(),'shown while resting')
assert(B.supplyBadge.time:GetText():find('/ 12'),'count label '..tostring(B.supplyBadge.time:GetText()))
IsResting=function() return false end; B.db.supplyAnywhere=true; B:UpdateSupplyBadge(); assert(B.supplyBadge:IsShown(),'anywhere')
B.db.supplyReminder=false; B:UpdateSupplyBadge(); assert(not B.supplyBadge:IsShown(),'switched off')
B:Options(); assert(B.options.appearancePanes.supply and B.options.supplyShowIcon and B.options.supplyTextFont and B.optionsPreviews.supply,'customize tab and preview')
B:SetAppearanceView('supply'); B:Options()""")
test('Choose window uses the orange check box and Clear all empties the list',"""local B=BuffTap; consumables('ferocity'); B:Options()
local fam=B:ConsumableFamily('ferocity'); B:ChooseConsumable(fam,B.options); local f=B.itemPicker; B.db.pickerBagsOnly=false; f.bags:SetChecked(false); B:UpdateConsumablePicker()
assert(f.rows[1].categoryHeader:IsShown()); local row=f.rows[2]; local was=row.tick:GetChecked(); row.tick:GetScript('OnClick')(row.tick); B:UpdateConsumablePicker()
assert(f.rows[2].tick:GetChecked()~=was,'tick toggles')
f.clear:GetScript('OnClick')(f.clear); for _,c in ipairs(B.ElixirFamilies) do assert(not B:ElixirTicked(c)) end""")
test('Elixir regeneration ranks keep mana and health separate and sort weakest first',"""
local B=BuffTap; B:Options(); B:ChooseConsumable(B:ConsumableFamily('ferocity'))
local f=B.itemPicker; f.bags:SetChecked(false); f.categoryKey='regeneration'; B:UpdateConsumablePicker()
local ids={}
for offset=0,f.maxOffset do
  f.offset=offset; B:UpdateConsumablePicker()
  if offset==0 then for _,row in ipairs(f.rows) do if row.itemID then ids[#ids+1]=row.itemID end end
  elseif f.rows[8].itemID then ids[#ids+1]=f.rows[8].itemID end
end
assert(table.concat(ids,',')=='3382,3388,3826,20004,250339,250340,20007,250341,250336',table.concat(ids,','))
""")
test('Supplies look settings are its own',"""local B=BuffTap; B:NormalizeSupplyReminder(); B:VisualSetting('supplyEffectStyle','pulse'); B:VisualSetting('supplyIconStyle','modern')
assert(B.db.supplyEffectStyle=='pulse' and B.db.supplyIconStyle=='modern' and B.db.effectStyle~='pulse')""")
test('Clicking the chosen food again unticks it; ticked elixirs untick too',"""local B=BuffTap; stock(6888,1248377); B:Options()
local fam=B:ConsumableFamily('food'); B:ChooseConsumable(fam,B.options); local f=B.itemPicker
local row=f.rows[2]; row.tick:GetScript('OnClick')(row.tick); assert(B:ConsumableChoiceID(fam)==row.itemID,'chosen')
f.rows[2].tick:GetScript('OnClick')(f.rows[2].tick); assert(B:ConsumableChoiceID(fam)==nil,'unticked back to Auto')
assert(not f.rows[2].tick:GetChecked())
local el=B:ConsumableFamily('ferocity'); B:ChooseConsumable(el,B.options); f.bags:SetChecked(false); B:UpdateConsumablePicker()
local r=f.rows[2]; r.tick:GetScript('OnClick')(r.tick); B:UpdateConsumablePicker(); local on=f.rows[2].tick:GetChecked()
f.rows[2].tick:GetScript('OnClick')(f.rows[2].tick); B:UpdateConsumablePicker(); assert(f.rows[2].tick:GetChecked()~=on,'elixir toggles both ways')""")
test('Supplies preview shows the supplies sample, not the buff reminder',"""local B=BuffTap; B:Options(); local f=B.options
if f.selectTab then f.selectTab(8) end; f.activeTab=8; B:SetAppearanceView('supply'); B:UpdateOptionsPreviews()
local p=B.optionsPreviews.supply.icon; assert(tostring(p.icon.texture):find('INV_Crate_01'),'crate with nothing tracked '..tostring(p.icon.texture))
assert(not p.nameLabel:IsShown())
B.db.supplyCustom={4306}; stock(4306,1); B:UpdateOptionsPreviews(); assert(tostring(p.time.text):find('Item 4306') or tostring(p.time.text):find('4306') or not tostring(p.icon.texture):find('INV_Crate_01'),'uses a tracked item')
assert(tostring(f.supplyEffect.text):find('Soft'),'effect selector label '..tostring(f.supplyEffect.text))""")
test('Magical Awareness is one buff that either source refreshes',"""local B=BuffTap
stock(275730,1297774); consumables('utility'); B:ToggleElixir(281371)
refresh(); assert(B.action and B.action.itemID==275730,'uses the Arcane Censer when only it is carried')
assert(B:ElixirLineTicked(B:ElixirFamilyFor(275730))~=nil,'one buff, not two choices')
aura('player',1297774,'Magical Awareness',7000,7200); B:InvalidateConsumables(); refresh(); assert(not B.action,'active')""")
test('Zanza is one at a time; Juju and Blasted Lands tick independently',"""local B=BuffTap; consumables('utility')
B:ToggleElixir(20079); B:ToggleElixir(20081)
assert(B:ElixirTicked(B:ElixirFamilyFor(20081)) and not B:ElixirTicked(B:ElixirFamilyFor(20079)))
B:ToggleElixir(12451); B:ToggleElixir(8410); B:ToggleElixir(11564)
for _,id in ipairs({12451,8410,11564,20081}) do assert(B:ElixirTicked(B:ElixirFamilyFor(id)),'ticked '..id) end
stock(12451,16323); stock(8410,10667); refresh(); assert(B.action,'offers one')
aura('player',24382,'Spirit of Zanza',7000,7200); B:InvalidateConsumables(); refresh()
assert(not (B.action and B.action.itemID==20081),'another Zanza active counts')""")
test('Short combat items are not offered for upkeep',"""local B=BuffTap
for _,id in ipairs({12450,12459,13506,250327,11567,281234}) do assert(not B:ElixirFamilyFor(id),'excluded '..id) end""")
test('Supplies counts stay fresh with warnings off',"""local B=BuffTap; B.db.suppliesEnabled=false; B.db.supplyCustom={4306}; bags[4306]=1; B:Options()
B.options:Show(); B:UpdateSupplyOptions(); assert(B.options.supplyRows[1].entry.count==1,'1')
bags[4306]=3; B:SuppliesEvent('BAG_UPDATE_DELAYED'); advance(.3); assert(B.options.supplyRows[1].entry.count==3,'3 '..tostring(B.options.supplyRows[1].entry.count))""")
test('Export carries tracked supplies and the Supplies reminder look',"""local B=BuffTap; B.db.supplyCustom={4306}; B.db.supplyX=123; B.db.supplyEffectStyle='pulse'; B.db.pickerBagsOnly=false
local text=B:ExportSettings(false)
B.db.supplyCustom={}; B.db.supplyX=0; B.db.supplyEffectStyle='soft'; B.db.pickerBagsOnly=true
local ok,why=B:ImportSettings(text); assert(ok~=false,'import '..tostring(why))
assert(B.db.supplyCustom[1]==4306,'tracked items'); assert(B.db.supplyX==123 and B.db.supplyEffectStyle=='pulse','look'); assert(B.db.pickerBagsOnly==false,'bags filter')""")
test('Live Supplies icon can pulse',"""local B=BuffTap; B.db.supplyAnywhere=true; B:CreateSupplyBadge(); assert(B.supplyBadge.pulseAnimation,'pulse group')""")

test('Stat scrolls require a tick and use an exact self-targeted rank', """local B=BuffTap
stock(954,8118); stock(10310,12179); stock(1181,8112); consumables('utility')
refresh(); assert(not B.action, 'legacy Utility must never auto-enable a new scroll')
B:ToggleElixir(954); B:ToggleElixir(10310)
local settings=B:EditorSettings('consumables')
assert(not B:ElixirTicked(B:ElixirFamilyFor(954),settings))
assert(B:ElixirTicked(B:ElixirFamilyFor(10310),settings))
refresh(); assert(B.action and B.action.itemID==10310 and B.button.attrs.unit=='player')
B:ToggleElixir(1181); assert(B:ElixirTicked(B:ElixirFamilyFor(10310),settings),'unrelated stat stays selected')
bags[10310]=0; B:InvalidateConsumables(); refresh(); assert(B.action and B.action.itemID==1181,'no lower-rank substitution')
""")

test('Scroll blockers apply through expiry; distinct buffs and weaker ranks remain eligible', """local B=BuffTap
consumables('utility'); stock(10310,12179); B:ToggleElixir(10310)
aura('player',8118,'Strength',900,1800); refresh(); assert(B.action and B.action.itemID==10310)
aura('player',11405,'Greater Strength',20,3600); refresh(); assert(not B.action)
local f=B:ElixirFamilyFor(10310)
local missing,state,_,_,wake=B:ConsumableFamilyState(f,B:GetAuras('player',false))
assert(not missing and state=='overlapping buff' and wake>20)
auras.player=nil; aura('player',11334,'Greater Agility',900,3600); refresh(); assert(B.action and B.action.itemID==10310)
auras.player=nil; B:ToggleElixir(954); stock(954,8118)
aura('player',12179,'Strength',20,1800); refresh(); assert(not B.action,'preserve better scroll through expiry')
auras.player=nil; refresh(); assert(B.action and B.action.itemID==954)
""")

test('Class buff and armor overlaps use precise aura IDs in either reminder mode', """local B=BuffTap
consumables('utility'); B.db.consumableModes.utility='manual'; UnitInVehicle=function() return false end
for _,case in ipairs({{10308,12176,23028},{10306,12177,27681},{10307,12178,21564},{10305,12175,1250920}}) do
  local id,spell,other=unpack(case); stock(id,spell); B:ToggleElixir(id)
  aura('player',other,'Class or elixir aura',3,1800); refresh()
  assert(#B.manualConsumableEntries==0,id)
  auras.player=nil; aura('player',1250931,'Greater Fortitude elixir',900,1800); refresh()
  assert(#B.manualConsumableEntries==1 and B.manualConsumableEntries[1].item.id==id,id)
  local button=B.manualConsumableButtons[1]
  assert(button.attrs.unit=='player' and button.attrs.item=='item:'..id,id)
  B:ToggleElixir(id); auras.player=nil
end
""")

test('Utility Scrolls groups 24 ranks, collapses, and stays searchable', """local B=BuffTap
B.db.pickerBagsOnly=false; B:Options(); B:ChooseConsumable(B:ConsumableFamily('utility'))
local f=B.itemPicker; local heading=f.rows[1].categoryHeader
assert(heading:IsShown() and heading:GetText()=='+  Scrolls (24)')
heading:GetScript('OnClick')(heading)
assert(heading:GetText()=='-  Scrolls (24)')
for i,id in ipairs({3012,1477,4425,10309,955,2290}) do assert(f.rows[i+1].itemID==id,id) end
heading:GetScript('OnClick')(heading)
f.search:SetText('scroll of strength'); f.search:GetScript('OnTextChanged')(f.search)
for i,id in ipairs({954,2289,4426,10310}) do assert(f.rows[i].itemID==id,id) end
f.search:SetText('scrolls'); f.search:GetScript('OnTextChanged')(f.search); assert(f.rows[1].itemID==3012 and f.rows[4].itemID==10309)
f.search:SetText(''); f.search:GetScript('OnTextChanged')(f.search); assert(heading:GetText()=='+  Scrolls (24)')
assert(B:FindSettings('scroll of strength')[1].entry.id=='cons.scrolls')
assert(B:SettingsDestinationAnchor(B:FindSettings('scrolls')[1].entry)==B.options.consumableRows[4].prev)
""")

test('The French scroll category is searchable in the picker and settings', """local B=BuffTap
stock(10310,12179); items[10310].name='Parchemin de force IV'
B.db.pickerBagsOnly=false; B:Options(); B:ChooseConsumable(B:ConsumableFamily('utility'))
local f=B.itemPicker
assert(f.rows[1].categoryHeader:GetText()=='+  Parchemins (24)')
f.search:SetText('parchemin de force'); f.search:GetScript('OnTextChanged')(f.search); assert(f.rows[1].itemID==10310)
assert(B:FindSettings('parchemins')[1].entry.id=='cons.scrolls')
""",locale='frFR')

test('Rumsey is opt-in and preserves an active alcohol buff', """local B=BuffTap
consumables('utility'); stock(20709,25037); stock(287972,25722); stock(21151,25804)
refresh(); assert(not B.action)
B:ToggleElixir(20709); refresh(); assert(B.action and B.action.itemID==20709)
B:ToggleElixir(287972); refresh(); assert(B.action and B.action.itemID==287972)
assert(not B:ElixirTicked(B:ElixirFamilyFor(20709)))
B:ToggleElixir(18269); B:ToggleElixir(21151)
assert(not B:ElixirTicked(B:ElixirFamilyFor(18269)))
assert(not B:ElixirTicked(B:ElixirFamilyFor(287972)))
assert(B:ElixirTicked(B:ElixirFamilyFor(21151)))
local rum=B:ElixirFamilyFor(21151)
for _,id in ipairs({22789,22790,20875,25037,25722}) do
  auras.player=nil; aura('player',id,'Other drink',5,900); refresh()
  assert(not B.action,id)
  local missing,state,_,_,wake=B:ConsumableFamilyState(rum,B:GetAuras('player',false))
  assert(missing==false and state=='overlapping buff' and wake>5,id)
end
auras.player=nil
aura('player',10938,'Power Word: Fortitude',1000,1800)
aura('player',19705,'Well Fed',800,900)
refresh(); assert(B.action and B.action.itemID==21151 and B.button.attrs.unit=='player')
aura('player',25804,'Rumsey Rum Black Label',700,900)
refresh(); assert(not B.action)
""")

test('Alcohol and Blasted Lands allow a separate choice each', """local B=BuffTap
consumables('utility'); B.db.consumableModes.utility='manual'; UnitInVehicle=function() return false end
stock(18284,22790); stock(8412,10669)
B:ToggleElixir(21151); B:ToggleElixir(18284)
B:ToggleElixir(8410); B:ToggleElixir(8412)
assert(not B:ElixirTicked(B:ElixirFamilyFor(21151)))
assert(not B:ElixirTicked(B:ElixirFamilyFor(8410)))
assert(B:ElixirTicked(B:ElixirFamilyFor(18284)) and B:ElixirTicked(B:ElixirFamilyFor(8412)))
aura('player',25804,'Rumsey Rum Black Label',20,900); refresh()
assert(#B.manualConsumableEntries==1 and B.manualConsumableEntries[1].item.id==8412)
auras.player=nil; aura('player',10667,'R.O.I.D.S.',20,3600); refresh()
assert(#B.manualConsumableEntries==1 and B.manualConsumableEntries[1].item.id==18284)
""")

test('Utility shows collapsible categories and locates Rumsey by its name', """local B=BuffTap
B.db.pickerBagsOnly=false; B:Options(); B:ChooseConsumable(B:ConsumableFamily('utility'))
local f=B.itemPicker
for i,name in ipairs({'Scrolls','Alcohol','Juju','Blasted Lands','Zanza','Equipment','Other'}) do
  assert(f.rows[i].categoryHeader:IsShown() and f.rows[i].categoryHeader:GetText():find('+  '..name,1,true),name)
end
local header=f.rows[2].categoryHeader; header:GetScript('OnClick')(header)
assert(header:GetText()=='-  Alcohol (5)' and f.rows[5].itemID==21151)
assert(f.rows[6].itemID==287972 and f.rows[7].itemID==20709)
f.search:SetText('rumsey rum'); f.search:GetScript('OnTextChanged')(f.search)
assert(not f.rows[1].categoryHeader:IsShown() and f.rows[1].itemID==21151)
assert(f.rows[2].itemID==287972 and f.rows[3].itemID==20709)
local found=false
for _,result in ipairs(B:FindSettings('rumsey rum black label')) do
  if result.entry.id=='cons.utility' then found=true end
end
assert(found)
""")
from test_bufftap import test
test('Mage familiars are opt-in, mutually exclusive, and never replace a live familiar', """local B=BuffTap
playerClass='MAGE'; spells={}; book={}
consumables('utility'); stock(275069,1296202); stock(277483,1302285); stock(277493,1302303)
refresh(); assert(not B.action)
for _,id in ipairs({275069,277483,277493}) do
  B:ToggleElixir(id); refresh()
  assert(B.action and B.action.itemID==id and B.action.pendingSeconds==5)
end
assert(not B:ElixirTicked(B:ElixirFamilyFor(275069)) and not B:ElixirTicked(B:ElixirFamilyFor(277483)))
for _,spellID in ipairs({1296202,1302285,1302303}) do
  auras.player=nil; aura('player',spellID,'Localized familiar',5,3600); refresh()
  assert(not B.action)
end
auras.player=nil; aura('player',1459,'Arcane Intellect',700,1800); refresh()
assert(B.action and B.action.itemID==277493)
playerClass='DRUID'; refresh(); assert(not B.action)
""")

test('Familiar scrolls appear in the Utility picker only for Mages', """local B=BuffTap
B.db.pickerBagsOnly=false
B:Options(); B:ChooseConsumable(B:ConsumableFamily('utility'))
local f=B.itemPicker
f.search:SetText('familiar'); f.search:GetScript('OnTextChanged')(f.search)
assert(not f.rows[1].itemID)
playerClass='MAGE'; f.search:GetScript('OnTextChanged')(f.search)
assert(f.rows[1].itemID==275069 and f.rows[2].itemID==277483 and f.rows[3].itemID==277493)
f.search:SetText(''); f.search:GetScript('OnTextChanged')(f.search)
assert(f.rows[1].categoryHeader:GetText()=='+  Familiar scrolls (3)')
assert(f.rows[2].categoryHeader:GetText()=='+  Scrolls (24)')
""")

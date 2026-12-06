import test_bufftap as t
from test_bufftap import test

test('Dismissal diagnostics distinguish manual expiry and automatic rejection',"local B=BuffTap; B.db.helperDismissMinutes=10; local a=B.action; B:DismissHelper(a); advance(2); local s=B:HelperSuppressionReason(a); assert(s:find('dismissed') and s:find('age=2s') and s:find('remaining=598s')); B:DismissHelper(a,'stronger effect rejected this action'); s=B:HelperSuppressionReason(a); assert(s:find('stronger effect') and s:find('until zone change')); B:RestoreHelpers(); assert(not B:HelperSuppressed(a))")
test('Manual dismiss expires and clears its diagnostic timestamp',"local B=BuffTap; B.db.helperDismissMinutes=1; local a=B.action; B:DismissHelper(a); advance(61); assert(not B:HelperSuppressed(a)); assert(not B.helperDismissAt[B:HelperKey(a)])")
test('Zone change clears all suppression evidence',"local B=BuffTap; B:DismissHelper(B.action,'stronger effect rejected this action'); B.events.scripts.OnEvent(nil,'ZONE_CHANGED_NEW_AREA'); assert(not next(B.helperDismissed) and not next(B.helperDismissAt))")
test('Manual food icon opens picker at itself and retains safe item validation',"""local B=BuffTap
UnitInVehicle=function() return false end
for _,b in ipairs(B.Buffs) do B.db.buffs[b.key]=false end
local f=B:ConsumableFamily('food'); local one,two=f.items[1],f.items[2]
stock(one.id,one.useSpell); stock(two.id,two.useSpell)
B.db.helperQuick=true; B.db.consumablesEnabled=true; B.db.consumableFamilies.food=true; B.db.consumableModes.food='manual'; B.db.showReminder=false
refresh(); local icon=B.manualConsumableButtons[1]; assert(icon and icon.entry and icon.entry.family.key=='food')
icon.scripts.OnEnter(icon); local menu=B.quickChoices; assert(menu and menu.shown and menu.anchor==icon)
local row=menu.rows[2]; local chosen=row.itemID; assert(chosen); row.scripts.OnClick(row); advance(.2); assert(B:ConsumableChoiceID(f)==chosen)
bags[chosen]=0; icon.scripts.PreClick(icon,'LeftButton',false); assert(not icon.attrs.type1)
""")
test('Disabled hover chooser remains closed for Manual icons',"""local B=BuffTap; UnitInVehicle=function() return false end; local f=B:ConsumableFamily('food'); local i=f.items[1]; stock(i.id,i.useSpell); B.db.consumablesEnabled=true; B.db.consumableFamilies.food=true; B.db.consumableModes.food='manual'; B.db.helperQuick=false; refresh(); local icon=B.manualConsumableButtons[1]; icon.scripts.OnEnter(icon); assert(not B.quickChoices or not B.quickChoices.shown)""")
test('Quiet Nearby keeps empty-state hover explanation',"local B=BuffTap; B.db.nearbyEnabled=true; B.db.nearbyShowAll=true; B.db.quietStatusText=true; B:UpdateNearbyWindow(); local f=B.nearbyFrame; assert(f and not f.status.shown and f.statusButton.shown and B.nearbyStatusText); B.db.quietStatusText=false; B:UpdateNearbyWindow(); assert(f.status.shown)")
test('Quiet pause overlay retains hover text without visible graphics',"local B=BuffTap; B.db.nearbyEnabled=true; B:UpdateNearbyWindow(); local f=B.nearbyFrame; B.db.quietStatusText=true; B:ShowNearbyPauseRow(f,'resting',true); local p=f.pauseRow; assert(p.shown and not p.text.shown and not p.bg.shown); p.scripts.OnEnter(); assert(GameTooltip.shown); B.db.quietStatusText=false; B:ShowNearbyPauseRow(f,'resting',true); assert(p.text.shown and p.bg.shown)")
test('Quiet control stays on Nearby customization and fits above footer',"BuffTap:Options(); local f=BuffTap.options; assert(f.quietStatus and f.quietStatus.parent==f.nearbyHideHeader.parent); f.quietStatus:SetChecked(true); f.quietStatus.scripts.OnClick(f.quietStatus); assert(BuffTap.db.quietStatusText)")

test('Supply initialization preserves ammo-sized values and caps excess at 9999',"local B=BuffTap; B.db.supplyCustom={12345}; B.db.supplySettings['custom:12345']={enabled=true,minimum=2000,target=3200}; B:InitSupplies(); assert(B.db.supplySettings['custom:12345'].minimum==2000 and B.db.supplySettings['custom:12345'].target==3200); B.db.supplySettings['custom:12345'].minimum=12000; B.db.supplySettings['custom:12345'].target=20000; B:InitSupplies(); assert(B.db.supplySettings['custom:12345'].minimum==9999 and B.db.supplySettings['custom:12345'].target==9999)")

from test_bufftap import test,ROOT
MODERN=(ROOT/'tests/test_coatings.py').read_text().split('modern="""',1)[1].split('"""',1)[0]
for apply in (False,True):
 for kind in ('none','party','raid','pvp','arena'):
  inside=kind!='none'
  code=MODERN+"local B=BuffTap; B.db.weaponApply="+str(apply).lower()+"; B.db.weaponLocation='instances'; IsInInstance=function() return "+str(inside).lower()+",'"+kind+"' end; refresh(); "
  code+=("assert(B.action and B.action.coating and B.action.manual=="+str(not apply).lower()+")" if kind in ('party','raid') else "assert(not B.action,'outside allowed instance'); assert(not B.button.attrs.type1)")
  test('Weapon location '+kind+' apply='+str(apply),code)
test('Everywhere preserves outdoor oil reminders',MODERN+"IsInInstance=function() return false,'none' end; refresh(); assert(BuffTap.action and BuffTap.action.coating)")
test('Unreadable instance cannot enable restricted weapon use',MODERN+"BuffTap.db.weaponLocation='instances'; IsInInstance=function() error('unavailable') end; refresh(); assert(not BuffTap.action)")
test('Leaving instance rejects stale oil at actual PreClick',MODERN+"local B=BuffTap; B.db.weaponLocation='instances'; IsInInstance=function() return true,'party' end; refresh(); local a=B.action; assert(a and a.coating); IsInInstance=function() return false,'none' end; assert(not B:ValidateWeaponReminder(a)); B.button.scripts.PreClick(B.button,'LeftButton',true); assert(not B.button.attrs.type1)")
test('Weapon location does not alter consumable location',"local B=BuffTap; B.db.weaponLocation='instances'; B.db.consumablesInstanceOnly=false; IsInInstance=function() return false,'none' end; assert(B:CategoryRestingPause('weapons')); assert(not B:CategoryRestingPause('consumables','food'))")
test('Weapon location honours resting pause inside instance',MODERN+"BuffTap.db.weaponLocation='instances'; BuffTap.db.weaponsPauseResting=true; IsInInstance=function() return true,'raid' end; IsResting=function() return true end; assert(BuffTap:CategoryRestingPause('weapons')=='paused while resting')")
test('Weapon Party location does not change Solo or Raid',"local B=BuffTap; assert(B:SetSituationValue('party','weapons','weaponLocation','instances')); assert(B:SituationPreview('party','weapons').weaponLocation=='instances'); assert(B:SituationPreview('solo','weapons').weaponLocation=='everywhere'); assert(B:SituationPreview('raid','weapons').weaponLocation=='everywhere')")
test('Weapon location invalid values removed from context',"local B=BuffTap; assert(not B:CleanSituationCategory('weapons',{weaponLocation='pvp'}).weaponLocation); B.db.weaponLocation='bad'; B:InitDB(); assert(B.db.weaponLocation=='everywhere')")
test('Weapon setup pill buttons reflect edited situation',"local B=BuffTap; B:Options(); local btns=B.contextControls.weapons.setupButtons; btns.instances.scripts.OnClick(btns.instances); assert(B:ItemEditScope('weapons')=='instances' and btns.instances.navSelected); btns.everywhere.scripts.OnClick(btns.everywhere); assert(B:ItemEditScope('weapons')=='everywhere' and btns.everywhere.navSelected)")

for mode in (False,True):
 test('Shaman imbue location apply='+str(mode),MODERN+"local B=BuffTap; playerClass='SHAMAN'; spell(8232,'Windfury Weapon'); B.db.weaponChoices.main='windfury'; B.db.weaponCoatings={}; B.db.weaponApply="+str(mode).lower()+"; B.db.weaponLocation='instances'; IsInInstance=function() return false,'none' end; refresh(); assert(not B.action); IsInInstance=function() return true,'party' end; refresh(); assert(B.action and B.action.source=='weapon-reminder')")
test('Weapon spec location stays separate',"local B=BuffTap; GetNumSpecGroups=function() return 1 end; B:SetSpecEnabled(true); B:SetSpecValue(2,'weapons','weaponLocation','instances'); B:SetEditSpec(2); assert(B:EditorSettings('weapons').weaponLocation=='instances'); B:SetEditSpec(1); assert(B:EditorSettings('weapons').weaponLocation=='everywhere')")

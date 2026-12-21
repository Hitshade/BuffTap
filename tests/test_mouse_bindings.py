from test_readiness import test

capture = "BuffTap:CaptureBinding(); local f=BuffTap.capture; "

test('Middle and side buttons capture and persist', capture + "for _,v in ipairs({{'MiddleButton','BUTTON3'},{'Button4','BUTTON4'},{'Button5','BUTTON5'}}) do BuffTap:CaptureBinding(); f.scripts.OnMouseDown(f,v[1]); assert(not f.shown and BuffTap.db.keys[1]==v[2]); BuffTap:InitDB(); assert(BuffTap.db.keys[1]==v[2]) end")
test('Plain primary clicks leave capture and binding unchanged', capture + "local before=BuffTap.db.keys[1]; f.scripts.OnMouseDown(f,'LeftButton'); f.scripts.OnMouseDown(f,'RightButton'); assert(f.shown and BuffTap.db.keys[1]==before)")
test('Modified primary clicks and side buttons preserve modifiers', capture + "IsShiftKeyDown=function() return true end; f.scripts.OnMouseDown(f,'LeftButton'); assert(BuffTap.db.keys[1]=='SHIFT-BUTTON1'); BuffTap:CaptureBinding(); IsShiftKeyDown=function() return false end; IsControlKeyDown=function() return true end; f.scripts.OnMouseDown(f,'RightButton'); assert(BuffTap.db.keys[1]=='CTRL-BUTTON2'); BuffTap:CaptureBinding(); IsAltKeyDown=function() return true end; IsShiftKeyDown=function() return true end; f.scripts.OnMouseDown(f,'Button5'); assert(BuffTap.db.keys[1]=='ALT-CTRL-SHIFT-BUTTON5')")
test('Escape cancels mouse capture without changing binding', capture + "local before=BuffTap.db.keys[1]; f.scripts.OnKeyDown(f,'ESCAPE'); assert(not f.shown and BuffTap.db.keys[1]==before)")
test('Combat cancels capture and rejects mouse binding changes', capture + "local before=BuffTap.db.keys[1]; combat=true; f.scripts.OnEvent(f,'PLAYER_REGEN_DISABLED'); assert(not f.shown); f.scripts.OnMouseDown(f,'Button5'); assert(BuffTap.db.keys[1]==before); BuffTap:CaptureBinding(); assert(not f.shown)")
test('Unknown mouse input leaves binding unchanged', capture + "local before=BuffTap.db.keys[1]; f.scripts.OnMouseDown(f,'UnknownButton'); f.scripts.OnMouseDown(f,nil); assert(f.shown and BuffTap.db.keys[1]==before)")
test('Side binding installs secure override and releases when satisfied', capture + "f.scripts.OnMouseDown(f,'Button5'); advance(.1); assert(bindings.BUTTON5 and not bindings.MOUSEWHEELDOWN); aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns'); refresh(); assert(not next(bindings))")
test('Side binding releases in combat and returns on exit', capture + "f.scripts.OnMouseDown(f,'Button4'); advance(.1); assert(bindings.BUTTON4); combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not next(bindings)); combat=false; safety('ready'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED'); assert(bindings.BUTTON4)")

test('Punctuation captures survive settings normalization', capture + "for _,key in ipairs({'=','[',']','`',',',';','-','/'}) do BuffTap:CaptureBinding(); IsControlKeyDown=function() return true end; f.scripts.OnKeyDown(f,key); assert(BuffTap.db.keys[1]=='CTRL-'..key); BuffTap:InitDB(); assert(BuffTap.db.keys[1]=='CTRL-'..key) end")
test('Binding paths share normalization and preserve punctuation', "SlashCmdList.BUFFTAP('bind ctrl-=,SHIFT-['); assert(BuffTap.db.keys[1]=='CTRL-=' and BuffTap.db.keys[2]=='SHIFT-['); BuffTap:InitDB(); assert(#BuffTap.db.keys==2); local keys=BuffTap:NormalizeBindings({'ctrl-b','CTRL-B',true,'BAD KEY','BAD'..string.char(1),string.rep('X',65),'ALT-]'}); assert(#keys==2 and keys[1]=='CTRL-B' and keys[2]=='ALT-]')")
test('Punctuation binding installs and releases secure overrides', capture + "f.scripts.OnKeyDown(f,'='); advance(.1); assert(bindings['=']); BuffTap:InitDB(); refresh(); assert(bindings['=']); combat=true; safety('blocked'); BuffTap.events.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED'); assert(not next(bindings))")

test('Gamepad saves on release, persists, routes through the existing secure action, and clears at idle', capture + """
assert(f.gamepadInput)
local before=BuffTap.db.keys[1]
f.scripts.OnGamePadButtonDown(f,'PAD1')
f.scripts.OnGamePadButtonUp(f,'PAD2')
assert(f.shown and BuffTap.db.keys[1]==before and not bindings.PAD1)
f.scripts.OnGamePadButtonUp(f,'PAD1')
assert(not f.shown and not f.gamepadInput and BuffTap.db.keys[1]=='PAD1')
BuffTap:InitDB(); refresh()
assert(BuffTap.db.keys[1]=='PAD1' and bindings.PAD1=='BuffTapActionButton:LeftButton')
aura('player',5232,'Mark of the Wild'); aura('player',467,'Thorns'); refresh()
assert(not bindings.PAD1)
""")

test('Gamepad snapshots the client chord on press and moves duplicate bindings between Main and Nearby', """
BuffTap.db.keys={'CTRL-SHIFT-PAD3'}
BuffTap:CaptureBinding('nearby')
local f=BuffTap.capture
IsKeyPressIgnoredForBinding=function(key) return key=='PADLTRIGGER' end
CreateKeyChordStringUsingMetaKeyState=function(key) return 'CTRL-SHIFT-'..key end
f.scripts.OnGamePadButtonDown(f,'PADLTRIGGER')
f.scripts.OnGamePadButtonUp(f,'PADLTRIGGER')
assert(f.shown and #BuffTap.db.nearbyKeys==0)
f.scripts.OnGamePadButtonDown(f,'PAD3')
CreateKeyChordStringUsingMetaKeyState=function(key) return key end
f.scripts.OnGamePadButtonUp(f,'PAD3')
assert(BuffTap.db.nearbyKeys[1]=='CTRL-SHIFT-PAD3' and #BuffTap.db.keys==0)
""")

test('Combat and Escape cancel pending gamepad capture without writing a binding', capture + """
local before=BuffTap.db.keys[1]
f.scripts.OnGamePadButtonDown(f,'PAD1')
f.scripts.OnKeyDown(f,'ESCAPE')
assert(not f.shown and not f.gamepadInput)
BuffTap:CaptureBinding()
f.scripts.OnGamePadButtonUp(f,'PAD1')
assert(f.shown and BuffTap.db.keys[1]==before)
f.scripts.OnGamePadButtonDown(f,'PAD1')
combat=true
f.scripts.OnEvent(f,'PLAYER_REGEN_DISABLED')
f.scripts.OnGamePadButtonUp(f,'PAD1')
assert(not f.shown and not f.gamepadInput and BuffTap.db.keys[1]==before)
""")


macro_setup = """
local B=BuffTap
local account,character={},{}
local lastMessage,createCalls=nil,0
local command='/click BuffTapActionButton LeftButton 1'
Constants={MacroConsts={MAX_ACCOUNT_MACROS=5}}
B.Print=function(message) lastMessage=message end
GetNumMacros=function() return #account,#character end
GetMacroInfo=function(index)
  local record=index>5 and character[index-5] or account[index]
  if record then return record[1],136078,record[2] end
end
CreateMacro=function(name,icon,body,perCharacter)
  assert((icon==136078 or icon==136065) and not perCharacter)
  createCalls=createCalls+1
  account[#account+1]={name,body}
  return #account
end
B:Options()
B.options.selectTab(8)
B:SetAppearanceView('binding')
local button=B.options.actionBarMacroButton
assert(B.options.appearancePanes.binding:IsShown() and button:GetParent()==B.options.appearancePanes.binding)
assert(createCalls==0)
local function click() button.scripts.OnClick(button) end
"""

test('Action-bar macro is created on request and reused without touching bindings', macro_setup + """
B.db.keys={'PAD1'}; B.db.nearbyKeys={'PAD2'}
click(); click()
assert(createCalls==1 and account[1][1]=='BuffTap' and account[1][2]==command)
assert(lastMessage:find('BuffTap',1,true) and lastMessage:find('/macro',1,true))
assert(B.db.keys[1]=='PAD1' and B.db.nearbyKeys[1]=='PAD2')
""")

test('An existing equivalent general macro can be reused even if the tab is full', macro_setup + """
account={{'One',''},{'Two',''},{'Three',''},{'Four',''},{'My rebuff','  '..command..'\\n'}}
click()
assert(createCalls==0 and lastMessage:find('My rebuff',1,true))
""")

test('Macro names avoid both general and character collisions without editing either', macro_setup + """
account={{'bufftap','/cast Thorns'}}
character={{'BuffTap Bar',command},{'BuffTap Bar 2','/cast Thorns'}}
click()
assert(createCalls==1 and account[2][1]=='BuffTap Bar 3' and account[2][2]==command)
assert(account[1][2]=='/cast Thorns' and character[1][2]==command and character[2][2]=='/cast Thorns')
""")

test('Macro creation fails cleanly with a full tab, in combat, or if the API refuses', macro_setup + """
account={{'One',''},{'Two',''},{'Three',''},{'Four',''},{'Five',''}}
click(); assert(createCalls==0 and lastMessage:find('full',1,true))
account={}; combat=true
click(); assert(createCalls==0 and lastMessage:find('combat',1,true))
combat=false; CreateMacro=function() error('blocked') end
click(); assert(#account==0 and lastMessage=='Could not create the action-bar macro.')
""")

test('Creating an optional Nearby macro splits its queue and preserves direct bindings', macro_setup + """
local nearby=B.options.nearbyMacroButton
B.db.keys={'PAD1'}
assert(B:NearbyOnMainKey() and not B.db.nearbySeparateMacro)
nearby.scripts.OnClick(nearby); nearby.scripts.OnClick(nearby); click()
assert(createCalls==2 and account[1][1]=='BuffTap Nearby')
assert(account[1][2]=='/click BuffTapNearbyActionButton LeftButton 1' and account[2][2]==command)
assert(B.options.nearbySeparateSlot:GetChecked() and not B:NearbyOnMainKey())
assert(B.db.keys[1]=='PAD1' and #B.db.nearbyKeys==0)
B.options.nearbySeparateSlot:SetChecked(false)
B.options.nearbySeparateSlot.scripts.OnClick(B.options.nearbySeparateSlot)
assert(B:NearbyOnMainKey() and not B.db.nearbySeparateMacro)
B.db.nearbyKeys={'PAD2'}
assert(not B:NearbyOnMainKey() and B.db.nearbyKeys[1]=='PAD2')
""")

test('Failure to create the Nearby macro does not split the main queue', macro_setup + """
CreateMacro=function() return nil end
local nearby=B.options.nearbyMacroButton
nearby.scripts.OnClick(nearby)
assert(B:NearbyOnMainKey() and not B.options.nearbySeparateSlot:GetChecked())
""")

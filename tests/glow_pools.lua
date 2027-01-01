CreateFromMixins=CreateFromMixins or function(...) local o={} for i=1,select('#',...) do for k,v in pairs((select(i,...))) do o[k]=v end end return o end
local function pool(make,reset) local p={free={},live={}}
 function p:Acquire() local o=table.remove(self.free); local new=not o; if new then o=make(); reset(self,o,true) end; self.live[o]=true; return o,new end
 function p:Release(o) if self.live[o] then self.live[o]=nil; reset(self,o); self.free[#self.free+1]=o end end
 return p end
plain={name=1,textures=1,masks=1,bg=1,timer=1,info=1,_PixelGlow=1,_AutoCastGlow=1,_ButtonGlow=1,buffTapEffect=1,cooldown=1}
function fix(f) local m=getmetatable(f); local o=m and m.__index; setmetatable(f,{__index=function(t,k) if k==nil or plain[k] then return nil end; if type(o)=='function' then return o(t,k) end; return o and o[k] end}); rawset(f,'GetSize',function() return 64,64 end); rawset(f,'GetWidth',function() return 64 end); rawset(f,'GetHeight',function() return 64 end); return f end
CreateTexturePool=function(parent,layer,sub,tpl,reset) return pool(function() local t=fix(parent:CreateTexture(nil,layer)); t.masks=0
  rawset(t,'GetNumMaskTextures',function(s) return s.masks end); rawset(t,'AddMaskTexture',function(s) s.masks=s.masks+1 end); rawset(t,'RemoveMaskTexture',function(s) s.masks=s.masks-1 end); rawset(t,'GetMaskTexture',function() return {} end); return t end,reset) end
CreateFramePool=function(kind,parent,tpl,reset) return pool(function() return fix(CreateFrame(kind,nil,parent)) end,reset) end
min=min or math.min; max=max or math.max; tinsert=tinsert or table.insert; tremove=tremove or table.remove
fix(UIParent); WOW_PROJECT_MAINLINE=1; WOW_PROJECT_ID=18; UIParent.CreateMaskTexture=function() return UIParent:CreateTexture() end

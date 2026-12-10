-- Geometry audit for the options window (mock client). Appended after the recorder; prints findings.
local create2=CreateFrame
CreateFrame=function(kind,name,parent,template) local o=create2(kind,name,parent,template); if o.__draw then o.__draw.wtype=kind end; return o end
local function nm(n) return (n.text and n.text~='') and n.text or ('#'..n.id) end
function AUDIT(cls)
 playerClass=cls; BuffTap:Options(); local f=BuffTap.options
 local findings={}
 for tab=1,15 do
  local ok,err=pcall(function() f.selectTab(tab) end)
  if not ok then findings[#findings+1]='tab '..tab..': page build failed: '..tostring(err) end
  if ok then
   local byId={}; for _,n in ipairs(recorded) do byId[n.id]=n end
   local function vis(n) while n do if n.visible==false then return false end; n=byId[n.parent] end return true end
   local groups={}
   for _,n in ipairs(recorded) do
    if n.kind=='frame' and (n.wtype=='Button' or n.wtype=='EditBox' or n.wtype=='CheckButton') and n.w and n.h and #n.points>=1 and vis(n) and n.h<=32 and n.w>=18 then
     local p=n.points[#n.points]
     local x,y
     if #p==3 and type(p[2])=='number' then x,y=p[2],p[3] elseif #p==5 and p[2]==n.parent and type(p[4])=='number' then x,y=p[4],p[5] end
     if p[1]=='TOPLEFT' and x then
      local g=groups[n.parent] or {}; groups[n.parent]=g; g[#g+1]={n=n,x=x,y=y,cy=y-n.h/2}
     end
    end
   end
   for parent,g in pairs(groups) do
    table.sort(g,function(a,b) return a.cy>b.cy end)
    for i=1,#g do for j=i+1,#g do
     local a,b=g[i],g[j]
     if math.abs(a.cy-b.cy)<=8 and a.x+a.n.w>b.x and b.x+b.n.w>a.x then
      findings[#findings+1]=string.format('tab %d: overlapping controls (%s #%d %d,%d %dx%d | %s #%d %d,%d %dx%d)',tab,nm(a.n),a.n.id,a.x,a.y,a.n.w,a.n.h,nm(b.n),b.n.id,b.x,b.y,b.n.w,b.n.h)
     elseif math.abs(a.cy-b.cy)<=8 and math.max(a.x-(b.x+b.n.w),b.x-(a.x+a.n.w))<=30 then
      local d=math.abs(a.cy-b.cy)
      if d>0 then findings[#findings+1]=string.format('tab %d: centre off by %.1f (%s h%d @%d,%d | %s h%d @%d,%d)',tab,d,nm(a.n),a.n.h,a.x,a.y,nm(b.n),b.n.h,b.x,b.y) end
      if a.n.h~=b.n.h and a.n.wtype~='CheckButton' and b.n.wtype~='CheckButton' and a.n.w>=40 and b.n.w>=40 then findings[#findings+1]=string.format('tab %d: heights %d vs %d (%s | %s)',tab,a.n.h,b.n.h,nm(a.n),nm(b.n)) end
     end
    end end
   end
  end
 end
 return findings
end

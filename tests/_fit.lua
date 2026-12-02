
local function computeFit(w,h,insetY)
  local margin=10
  local availW=math.max(200,w-margin*2)
  local availH=math.max(160,h-(insetY or 0)-margin*2)
  local s=math.min(availW/840, availH/560, 1)
  if s<0.30 then s=0.30 end
  return s
end
local cases={
 {"iPhone SE portrait",375,667,58},
 {"iPhone 14 portrait",390,844,58},
 {"Pixel 7 portrait",412,915,58},
 {"phone landscape",844,390,58},
 {"floating window small",420,480,58},
 {"tablet",820,1180,50},
 {"desktop",1366,768,36},
}
for _,c in ipairs(cases) do
  local s=computeFit(c[2],c[3],c[4])
  local w=840*s; local h=560*s
  print(string.format("%-22s vp=%dx%d inset=%d -> scale=%.3f window=%.0fx%.0f top=%d bottom=%d %s",
    c[1],c[2],c[3],c[4],s,w,h,c[4]+10,math.floor(c[4]+10+h),
    (h <= c[3]-c[4]-20 and w <= c[2]-20) and "FIT" or "CLIP"))
end

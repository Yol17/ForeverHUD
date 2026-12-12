ALL = {}
local now = 100
GetTime = function() return now end
Tick = function(d) now = now + d; for _, f in ipairs(ALL) do local s = f.scripts and f.scripts.OnUpdate; if s and f:IsVisible() then s(f, d) end end end
local W = {}
W.__index = function(t, k)
    local m = rawget(W, k); if m then return m end
    if type(k) == "string" and k:match("^[A-Z]") then MISSING = MISSING or {}; MISSING[k] = true; return function() end end
end
local seq = 0
function Make(kind, name, parent, tpl)
    seq = seq + 1
    local f = setmetatable({ kind = kind, name = name, parent = parent, shown = true, scripts = {}, hooks = {}, pts = {}, scale = 1, alpha = 1, level = parent and parent.level and parent.level + 1 or 1, kids = {}, attr = {}, seq = seq, tpl = tpl }, W)
    if parent and parent.kids then parent.kids[#parent.kids + 1] = f end
    if name then _G[name] = f end
    ALL[#ALL + 1] = f
    if (tpl == "UICheckButtonTemplate" or tpl=="OptionsSliderTemplate") and name then
        _G[name .. "Text"] = f:CreateFontString(name .. "Text"); _G[name .. "Text"]:SetPoint("LEFT", f, "RIGHT", -2, 1); f.w=32;f.h=32
        if tpl=="OptionsSliderTemplate" then _G[name.."Low"]=f:CreateFontString();_G[name.."High"]=f:CreateFontString() end
    elseif tpl == "UIPanelScrollFrameTemplate" then
        local b = Make("Slider", name .. "ScrollBar", f); b:SetPoint("TOPLEFT", f, "TOPRIGHT", 6, -16); b.w=16; b.h=50
    end
    return f
end
CreateFrame = function(k, n, p, t) return Make(k, n, p, t) end
function W:CreateTexture(n, l) local t = Make("Texture", n, self); t.layer = l or "ARTWORK"; t.level = self.level; return t end
function W:CreateFontString(n, l, tpl) local t = Make("FontString", n, self); t.layer = l or "OVERLAY"; t.level = self.level; t.size = 12; t.col = {1,1,1,1}; if tpl then t.col={1,.82,0,1} end; return t end
function W:GetObjectType() return self.kind end
function W:GetName() return self.name end
function W:GetParent() return self.parent end
function W:SetParent(p) for i, k in ipairs(self.parent and self.parent.kids or {}) do if k == self then table.remove(self.parent.kids, i) break end end; self.parent = p; if p then p.kids[#p.kids + 1] = self end end
function W:SetPoint(p, a, b, c, d)
    if type(a) == "number" or a == nil then c, d, a, b = a, b, self.parent, p elseif type(b) == "number" or b == nil then c, d, b = b, c, p end
    if type(a) == "string" then a = _G[a] end
    for i, q in ipairs(self.pts) do if q[1] == p then table.remove(self.pts, i) break end end
    self.pts[#self.pts + 1] = { p, a, b, c or 0, d or 0 }
end
function W:GetPoint(i) local p = self.pts[i or 1]; if p then return unpack(p) end end
function W:GetNumPoints() return #self.pts end
function W:ClearAllPoints() self.pts = {} end
function W:SetAllPoints(o) if o==nil or o==true then o=self.parent end; self.pts = { { "TOPLEFT", o, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", o, "BOTTOMRIGHT", 0, 0 } } end
function W:SetWidth(w) assert(type(w)=="number"); self.w = w end
function W:SetHeight(h) assert(type(h)=="number"); self.h = h end
function W:GetWidth() if self.w then return self.w end; local l,t,r,b = self:Rect(); return l and (r - l)/self:GetEffectiveScale() or 0 end
function W:GetHeight()
    if self.h then return self.h end
    if self.kind == "FontString" then local w, h = MEASURE(tostring(self.text or ""), self.size, self.w or 0, self.spacing or 0); return h end
    local l,t,r,b = self:Rect(); return l and (b - t)/self:GetEffectiveScale() or 0 end
function W:GetStringWidth() return (MEASURE(tostring(self.text or ""), self.size, 0, 0)) end
function W:SetScale(s) self.scale = s end
function W:GetScale() return self.scale end
function W:GetEffectiveScale() local s, p = self.scale, self.parent; while p do s = s * p.scale; p = p.parent end return s end
local FX = { LEFT = 0, TOPLEFT = 0, BOTTOMLEFT = 0, RIGHT = 1, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
local FY = { TOP = 0, TOPLEFT = 0, TOPRIGHT = 0, BOTTOM = 1, BOTTOMLEFT = 1, BOTTOMRIGHT = 1 }
function W:Rect(depth) -- pantalla, y hacia abajo
    depth = (depth or 0) + 1; if depth > 60 then return end
    if self == UIParent then return 0, 0, 1365, 768 end
    local s = self:GetEffectiveScale()
    local w, h = self.w, self.h
    if self.kind == "FontString" then local mw, mh = MEASURE(tostring(self.text or ""), self.size, self.w or 0, self.spacing or 0); w = w or mw; h = h or mh end
    local X, Y = {}, {}
    for _, p in ipairs(self.pts) do
        local o = p[2] or self.parent; if not o then return end
        local l, t, r, b = o:Rect(depth); if not l then return end
        local x = l + (r - l) * (FX[p[3]] or .5) + p[4] * s
        local y = t + (b - t) * (FY[p[3]] or .5) - p[5] * s
        X[FX[p[1]] or .5] = x; Y[FY[p[1]] or .5] = y
    end
    local l, r, t, b
    if X[0] and X[1] then l, r = X[0], X[1] elseif w then local f = next(X); if not f then return end; l = X[f] - w * s * f; r = l + w * s else return end
    if Y[0] and Y[1] then t, b = Y[0], Y[1] elseif h then local f = next(Y); if not f then return end; t = Y[f] - h * s * f; b = t + h * s else return end
    return l, t, r, b
end
function W:GetCenter() local l,t,r,b = self:Rect(); if not l then return end; local s=self:GetEffectiveScale(); return (l+r)/2/s, (768-(t+b)/2)/s end
function W:GetLeft() local l=self:Rect(); return l and l/self:GetEffectiveScale() end
function W:GetTop() local _,t=self:Rect(); return t and (768-t)/self:GetEffectiveScale() end
function W:Show() if not self.shown then self.shown = true; self:Fire("OnShow") end end
function W:Hide() if self.shown then self.shown = false; self:Fire("OnHide") end end
function W:IsShown() return self.shown and 1 or nil end
function W:IsVisible() local f = self; while f do if not f.shown then return nil end f = f.parent end return 1 end
function W:SetScript(e, fn) self.scripts[e] = fn end
function W:GetScript(e) return self.scripts[e] end
function W:HasScript() return true end
function W:HookScript(e, fn) local o = self.scripts[e]; self.scripts[e] = function(...) if o then o(...) end fn(...) end end
function W:Fire(e, ...) local s = self.scripts[e]; if s then s(self, ...) end end
function W:Click(b) if self.kind == "CheckButton" then self.checked = not self.checked end; self:Fire("OnClick", b or "LeftButton") end
function W:RegisterEvent(e) self.ev = self.ev or {}; self.ev[e] = true end
function Event(e, ...) for _, f in ipairs(ALL) do if f.ev and f.ev[e] and f.scripts.OnEvent then f.scripts.OnEvent(f, e, ...) end end end
function W:SetFrameLevel(l) assert(type(l)=="number" and l >= 0, "nivel"); local d = l - self.level; local function sh(f) f.level = f.level + d; for _, k in ipairs(f.kids) do sh(k) end end sh(self) end
function W:GetFrameLevel() return self.level end
function W:GetFrameStrata() return self.strata end
function W:SetFrameStrata(s) self.strata = s end
function W:SetText(t) self.text = t; if self.isTip then self.lines = { tostring(t) } end end
function W:GetText() return self.text end
function W:SetFont(f, s, fl) assert(f and s and s > 0); self.size = s; self.outline = fl end
function W:SetTextColor(r, g, b, a) self.col = { r, g, b, a or 1 } end
function W:SetSpacing(s) self.spacing = s end
function W:SetJustifyH(j) self.just = j end
function W:SetTexture(a, b, c, d) self.tex = a; if type(a) == "number" then self.rgb = { a, b, c, d or 1 }; self.tex = nil else self.rgb = nil end; return 1 end
function W:SetVertexColor(r, g, b, a) self.vc = { r, g, b, a or 1 } end
function W:SetAlpha(a) self.alpha = a end
function W:GetAlpha() return self.alpha end
function W:SetBackdrop(b) self.bd = b end
function W:SetBackdropColor(r, g, b, a) self.bdc = { r, g, b, a or 1 } end
function W:SetBackdropBorderColor(r, g, b, a) self.bbc = { r, g, b, a or 1 } end
function W:SetAttribute(k, v) self.attr[k] = v end
function W:GetAttribute(k) return self.attr[k] end
function W:SetChecked(v) self.checked = v and true or false end
function W:GetChecked() return self.checked and 1 or nil end
function W:SetScrollChild(c) self.sc = c; c:SetParent(self); c:ClearAllPoints(); c:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0) end
function W:SetMinMaxValues() end
function W:SetValue(v) self.val = v end
function W:GetNumRegions() local n=0; for _,k in ipairs(self.kids) do if k.kind=="Texture" or k.kind=="FontString" then n=n+1 end end return n end
function W:GetChildren() local r={}; for _,k in ipairs(self.kids) do if k.kind~="Texture" and k.kind~="FontString" then r[#r+1]=k end end return unpack(r) end
function W:GetRegions() local r={}; for _,k in ipairs(self.kids) do if k.kind=="Texture" or k.kind=="FontString" then r[#r+1]=k end end return unpack(r) end
function W:AddLine(t) self.lines = self.lines or {}; self.lines[#self.lines + 1] = tostring(t) end
function W:AddDoubleLine(a, b) self:AddLine(a .. "  ||  " .. b) end
function W:SetOwner(o) self.owner = o; self.lines = {} end
function W:GetOwner() return self.owner end
function W:NumLines() return self.lines and #self.lines or 0 end
function W:GetUnit() return self.unitName, self.unit end
function W:GetItem() return self.itemName, self.item end
function W:IsMouseOver() return nil end
function W:GetZoom() return 0 end
hooksecurefunc = function(a, b, c) if type(a) == "string" then local o = _G[a]; assert(o, a); _G[a] = function(...) local r = { o(...) }; b(...); return unpack(r) end else local o = a[b]; a[b] = function(...) local r = { o(...) }; c(...); return unpack(r) end end end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
tremove, tinsert = table.remove, table.insert
bit = { band = function(a, b) local r, p = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + p end a = math.floor(a / 2); b = math.floor(b / 2); p = p * 2 end return r end }
UIParent = Make("Frame", "UIParent"); UIParent.w = 1365; UIParent.h = 768
function W:GetHorizontalScrollRange() local c=self.sc; return c and math.max(0,(c.w or 0)*c.scale-(self.w or 0)) or 0 end
function W:GetVerticalScrollRange() local c=self.sc; return c and math.max(0,(c.h or 0)*c.scale-(self.h or 0)) or 0 end
function W:SetHorizontalScroll(v) self.hs=v; local c=self.sc; if c then c:ClearAllPoints(); c:SetPoint("TOPLEFT",self,"TOPLEFT",-(self.hs or 0),(self.vs or 0)) end end
function W:SetVerticalScroll(v) self.vs=v; self:SetHorizontalScroll(self.hs or 0) end
function W:GetHorizontalScroll() return self.hs or 0 end
function W:GetVerticalScroll() return self.vs or 0 end
IsMouseButtonDown=function() return MOUSEDOWN end
LINES={}
DrawRouteLine=function(T,C,sx,sy,ex,ey,w) LINES[#LINES+1]={sx,sy,ex,ey,w} end
PositionWorldMapArrowFrame=function() end; ShowWorldMapArrowFrame=function() end
function W:GetRight() local l,t,r,b=self:Rect(); return r and r/self:GetEffectiveScale() end
function W:GetBottom() local l,t,r,b=self:Rect(); return b and (768-b)/self:GetEffectiveScale() end

-- clip check: overlap depth between two rigs' body boxes (OBB separating axes) + lowest foot, sampled while a segment plays
local M = {}
local names = {"Head","Torso","Right Arm","Left Arm","Right Leg","Left Leg"}
local function box(m,n) local p=m[n]; local s=p.Size; if n=="Head" then s=Vector3.new(1.2,1.2,1.2) end return p.CFrame, s/2 end
local function pen(c1,h1,c2,h2)
	local A={c1.XVector,c1.YVector,c1.ZVector}; local B={c2.XVector,c2.YVector,c2.ZVector}
	local axes={} for i=1,3 do table.insert(axes,A[i]) table.insert(axes,B[i]) end
	for i=1,3 do for j=1,3 do local x=A[i]:Cross(B[j]) if x.Magnitude>1e-4 then table.insert(axes,x.Unit) end end end
	local d=c2.Position-c1.Position; local best=1e9
	local a={h1.X,h1.Y,h1.Z}; local b={h2.X,h2.Y,h2.Z}
	for _,ax in axes do local r=0 for i=1,3 do r+=a[i]*math.abs(A[i]:Dot(ax))+b[i]*math.abs(B[i]:Dot(ax)) end local o=r-math.abs(d:Dot(ax)) if o<=0 then return 0 end best=math.min(best,o) end
	return best
end
function M.watch(m1, m2, T0, secs, floor)
	local worst, low = {}, {}
	local t0 = os.clock()
	while os.clock()-t0 < secs do
		local t = T0 + os.clock()-t0
		for _,a in names do for _,b in names do
			local c1,h1=box(m1,a); local c2,h2=box(m2,b)
			local p=pen(c1,h1,c2,h2)
			if p>0.08 then local k=m1.Name.."."..a.." x "..m2.Name.."."..b; local w=worst[k] or {0,0,t,t}; if p>w[1] then w[1]=p; w[2]=t end w[4]=t; worst[k]=w end
		end end
		for _,m in {m1,m2} do for _,n in {"Right Leg","Left Leg"} do
			local p=m[n] local y=1e9
			for x=-1,1,2 do for yy=-1,1,2 do for z=-1,1,2 do y=math.min(y,(p.CFrame*Vector3.new(p.Size.X/2*x,p.Size.Y/2*yy,p.Size.Z/2*z)).Y) end end end
			if y < (low[m.Name] or 1e9) then low[m.Name]=y; low[m.Name.." t"]=t end
		end end
		task.wait()
	end
	local out={}
	for k,v in worst do table.insert(out,string.format("%s depth %.2f worst %.2f (%.2f-%.2f)",k,v[1],v[2],v[3],v[4])) end
	for k,v in low do table.insert(out,string.format("lowest foot %s %.3f (floor %.3f)",k,v,floor)) end
	table.sort(out)
	return table.concat(out,"\n")
end
return M

((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,B,D,A={
b1V(d){var x=B.x(d.toLowerCase(),"\u017f","s")
x=B.x(x,"\xe6","ae")
return B.x(x,"\u0153","oe")},
eN2(d){return d.a.f==="la"&&D.b.S(d.gcM(),new A.dWD())},
fNs(d){var x=J.bg(d),w=B.e1(x.gA(d))
x=x.eu(d,1)
return A.fEe(w,new B.W(x,B.b40(),x.$ti.j("W<Y.E,b4>")))},
eO2(d,e){var x=B.a([d],y.A)
D.b.t(x,A.eHC(d,e))
return d.a.a+"-reading-v2-"+D.a.M(B.ed(D.av.a2(new B.fi(new B.W(x,new A.e1L(),y.W).v(0,"/"))).a),0,16)},
ej6(d){var x,w,v,u,t,s=null
if(d==null)x=s
else{w=d.d.h(0,"bbox")
x=w==null?s:B.a(w.split(","),y.s)}if(x==null||x.length!==4)return s
w=y.Y
v=B.M(new B.b3(new B.W(x,B.eLC(),B.P(x).j("W<1,e?>")),w),w.j("I.E"))
if(v.length!==4||v[2]<=0||v[3]<=0)return s
w=v[0]
u=v[1]
t=v[2]
return new B.aUc([v[3],t,w,u])},
fjK(){return new A.Z9(B.a([],y.X))},
eCI(d,e){var x,w,v,u=null,t=$.erc(),s=t.ab(d),r=t.ab(e)
t=!1
if(s!=null)if(r!=null){x=s.b
w=x[1]
v=r.b
if(w==v[1])if(x[2]==v[2]){t=x[3]
t.toString
t=B.bi(t,u,u)
v=v[3]
v.toString
v=t+1===B.bi(v,u,u)
t=v}}return t},
eE5(d,e){var x,w,v,u,t,s=$.b4y().ab(d),r=$.edH().ab(e)
if(s==null||r==null)return null
x=new A.dn9()
w=x.$1(d)
v=x.$1(e)
x=w.length
if(x<10||v.length<10)return null
u=s.b[1]
u.toString
u=A.b1V(u)
t=r.b[1]
t.toString
return u+":"+A.b1V(t)+":"+D.a.a_(w,x-10)+":"+D.a.M(v,0,10)},
eGg(d){var x,w,v,u,t,s,r,q=B.n(y.S,y.x)
for(x=d.gcM(),w=x.length,v=0;v<x.length;x.length===w||(0,B.k)(x),++v){u=x[v]
if(u.a!=="line"||u.b>=u.c||u.d.h(0,"region")!=="MainZone")continue
t=u.b
s=d.av(t)
r=d.gU()
if(r[s]===t&&r[s+1]===u.c)q.i(0,s,u)}return q},
eHC(d,e){var x,w,v,u,t=d.a.a
if(!C.tM.J(t))return B.a([],y.A)
x=B.n(y.N,y.k)
for(w=J.A(e);w.k();){v=w.gp()
u=v.a.a
if(u!==t&&C.tM.J(u)&&A.eN2(v))x.i(0,u,v)}t=B.a([],y.A)
for(w=C.tM.gb1(),w=w.gB(w);w.k();){v=x.h(0,w.gp())
if(v!=null)t.push(v)}return t},
fEe(c2,c3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1=null
if(!A.eN2(c2))throw B.t(B.c7("Expected Latin OCR line annotations",c1))
x=c2.a
w=A.eHC(c2,c3)
v=y.N
u=new A.ce9(B.n(v,y.a))
for(t=w.length,s=0;s<w.length;w.length===t||(0,B.k)(w),++s)u.u(0,w[s])
t=B.bF(x.G(),v,y.O)
t.i(0,"id",A.eO2(c2,w))
t.i(0,"title",x.b+" (continuous OCR)")
r=B.M(x.as,v)
q=x.a
r.push("Inferred reading blocks from "+q+". Consult original for scans and annotations.")
t.i(0,"notes",r)
p=B.cA(B.jg(t))
t=c2.gL()
o=t.a.length-1
n=J.dN(o,v)
for(m=0;m<o;m=k){r=c2.gc2().h(0,m)
l=c2.gU()
k=m+1
n[m]=D.a.n(r+c2.bm(l[m],l[k]))}r=y.S
j=new A.boK(B.n(v,r),B.n(v,y.y))
j.b6P(n)
i=A.eGg(c2)
h=B.n(v,y.Z)
g=B.n(r,v)
f=B.T(r)
e=new A.dNL(c2)
for(r=new B.cl(i,i.r,i.e,B.w(i).j("cl<1>"));r.k();){l=r.d
d=A.ej6(i.h(0,l))
if(d!=null)h.ak(e.$1(l),A.fNF()).a.push(d)}a0=new A.dNM(i,n)
a1=new A.dNN(i,c2,C.tM.h(0,q),a0,n,u,g,h,e,j,f)
for(r=p.at,l=p.f,a2=y.t,a3=y.U,a4=0;a4<n.length;a4=a5){a5=a4+1
a6=n[a4]
a7=B.a([0],a2)
a8=B.a([C.hc],a3)
for(;;){if(!(a5<n.length&&a1.$1(a5)))break
if(a0.$1(a5)||g.J(a5)){a9=$.b4y().ab(n[a5-1])
b0=(a9==null?c1:a9.b[2])===""?C.Hi:C.Hh}else b0=j.aME(n[a5-1],n[a5])
if(b0===C.hc)a6+=" "
else if(b0!==C.Hi)a6=D.a.M(a6,0,a6.length-1)
a8.push(b0)
a7.push(a6.length)
b1=a5+1
a6+=n[a5]
a5=b1}b2=B.ee(p,t.h(0,a4),a6,D.aF,a7)
for(b3=0;a9=b2.length,b3<a9;b3=b6){b4=a4+b3
b0=a8[b3]
b5=b0===C.Hh||b0===C.VT
b6=b3+1
if(b6<a9)b7=b2[b6]
else{a9=l.h(0,"text")
a9=a9==null?c1:J.a4(a9)
b7=a9==null?p.z:a9}a9=b2[b3]
b8=!1
if(b6<b2.length)if(a8[b6]!==C.hc){b8=l.h(0,"text")
b8=b8==null?c1:J.a4(b8)
b8=b7<(b8==null?p.z:b8)}b8=b8?b7+1:b7
b9=B.n(v,v)
b9.i(0,"source",q)
if(b3>0&&a0.$1(b4))b9.i(0,"evidence","ALTO")
c0=g.h(0,b4)
if(c0!=null)b9.i(0,"witness",c0)
if(f.l(0,b4))b9.i(0,"paragraph","geometry")
b9.i(0,"ref",t.h(0,b4))
b9.i(0,"offset",""+a7[b3])
b9.i(0,"boundary",b3===0?"block":b0.b)
if(b5){c0=n[b4-1]
b9.i(0,"removed",D.a.a_(c0,c0.length-1))}r.push(new B.b1("source-line",a9,b8,b9))}}return p.dN()},
Nv:function Nv(d,e){this.a=d
this.b=e},
boK:function boK(d,e){this.a=d
this.b=e},
boL:function boL(d){this.a=d},
dWD:function dWD(){},
e1L:function e1L(){},
Z9:function Z9(d){var _=this
_.a=d
_.d=_.c=_.b=$},
c8Y:function c8Y(){},
c8Z:function c8Z(){},
c8X:function c8X(){},
dn9:function dn9(){},
ce9:function ce9(d){this.a=d},
cea:function cea(){},
dNL:function dNL(d){this.a=d},
dNM:function dNM(d,e){this.a=d
this.b=e},
dNN:function dNN(d,e,f,g,h,i,j,k,l,m,n){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l
_.y=m
_.z=n}},C,E
J=c[1]
B=c[0]
D=c[2]
A=a.updateHolder(c[9],A)
C=c[8]
E=c[21]
A.Nv.prototype={
Z(){return"LatinBoundary."+this.b}}
A.boK.prototype={
b6P(d){var x,w,v,u,t,s,r,q,p,o,n
for(x=d.length,w=this.a,v=y.F,u=0;u<d.length;d.length===x||(0,B.k)(d),++u){t=d[u]
for(s=$.f6B().aM(0,t),s=new B.bU(s.a,s.b,s.c),r=t.length;s.k();){q=s.d
p=(q==null?v.a(q):q).b
o=p.index
if(o===0||o+p[0].length===r)continue
p=p[0].toLowerCase()
p=B.x(p,"\u017f","s")
p=B.x(p,"\xe6","ae")
n=B.x(p,"\u0153","oe")
p=w.h(0,n)
w.i(0,n,(p==null?0:p)+1)}}},
a0Z(d){return this.b.ak(d,new A.boL(d))},
aME(d,e){var x,w,v,u,t,s,r,q,p,o=this,n=$.b4y().ab(d),m=$.edH().ab(e)
if(n==null||m==null)return C.hc
x=n.b
w=x[2]
w.toString
if(w==="\xac"||w==="\u2e17"||w==="\xad")return C.Hh
x=x[1]
x.toString
v=A.b1V(x)
x=m.b[1]
x.toString
u=A.b1V(x)
t=v+u
x=o.a
s=x.h(0,t)
if(s==null)s=0
if(w.length!==0)return s>0||o.a0Z(t)?C.VT:C.hc
w=!0
if(v.length>=2)if(u.length>=2){w=t.length
w=w<5||w>32}if(w)return C.hc
r=x.h(0,v)
if(r==null)r=0
q=x.h(0,u)
if(q==null)q=0
p=r<q?r:q
if(p>=2)x=p>10||s<10*p
else x=!1
if(x)return C.hc
if(s===0)x=r>0||q>0
else x=!1
if(x)return C.hc
if(s<4&&!o.a0Z(t))return C.hc
if(r>=2||o.a0Z(v))x=q>=2||o.a0Z(u)
else x=!1
if(x){if(s>=2)x=p>0&&s<10*p
else x=!0
if(x)return C.hc
if(C.jUf.l(0,v))return C.hc}return C.Hi}}
A.Z9.prototype={
ad8(d){var x=B.M(d,d.$ti.j("Y.E"))
D.b.az(x)
return x[this.a.length/2|0]},
gL3(){var x,w,v=this,u=v.b
if(u===$){x=v.a
w=v.ad8(new B.W(x,new A.c8Y(),B.P(x).j("W<1,e>")))
v.b!==$&&B.ao()
v.b=w
u=w}return u},
gf0(){var x,w,v=this,u=v.c
if(u===$){x=v.a
w=v.ad8(new B.W(x,new A.c8Z(),B.P(x).j("W<1,e>")))
v.c!==$&&B.ao()
v.c=w
u=w}return u},
gc5(){var x,w,v=this,u=v.d
if(u===$){x=v.a
w=v.ad8(new B.W(x,new A.c8X(),B.P(x).j("W<1,e>")))
v.d!==$&&B.ao()
v.d=w
u=w}return u},
c_s(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n=this
if(n.a.length<6||d==null||e==null||e.a[3]<=d.a[3])return!1
x=d.a
w=x[2]
v=x[1]
u=n.gL3()
t=n.gf0()
s=w+v<u+0.82*t
w=e.a
v=w[2]
r=v>u+0.035*t&&v<u+0.24*t&&v>x[2]+0.02*t
q=w[3]-x[3]-x[0]>1.15*n.gc5()
x=B.r("[.!?]$",!0,!1,!1,!1)
p=x.b.test(f)
x=B.r("^\\p{Lu}",!0,!1,!1,!0)
o=x.b.test(g)
if(r)x=s||p||q
else x=!1
if(!x)x=(s||q)&&p&&o
else x=!0
return x}}
A.ce9.prototype={
u(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=B.n(y.N,y.T),l=A.eGg(e)
for(x=new B.cl(l,l.r,l.e,B.w(l).j("cl<1>")),w=e.a.a+"@";x.k();){v=x.d
u=v+1
if(l.J(u)){t=e.gL()
t=!A.eCI(t.h(0,v),t.h(0,u))}else t=!0
if(t)continue
t=e.gc2()
s=t.h(0,v)
r=e.gU()
q=D.a.n(s+e.bm(r[v],r[u]))
if(!D.a.ac(q,"\xac")&&!D.a.ac(q,"\u2e17"))continue
p=A.eE5(q,D.a.n(t.h(0,u)+e.bm(r[u],r[u+1])))
if(p==null)continue
m.i(0,p,m.J(p)?null:w+e.gL().h(0,v))}for(x=new B.a6(m,m.$ti.j("a6<1,2>")).gB(0),w=this.a;x.k();){o=x.d
n=o.b
if(n!=null)J.aN(w.ak(o.a,new A.cea()),n)}},
b60(d,e){var x,w,v=this.a
if(v.a===0)return null
x=D.a.ac(d,".")
w=v.h(0,A.eE5(x?D.a.M(d,0,d.length-1):d,e))
if(w!=null)v=x&&J.a4(w)<2
else v=!0
if(v)return null
return J.d0(w,"|")}}
var z=a.updateTypes(["bN(v<bN>)","Z9()"])
A.boL.prototype={
$0(){var x=E.ecC(this.a),w=B.P(x).j("W<1,iM>")
x=B.M(new B.W(x,E.dOF(),w),w.j("Y.E"))
return x.length!==0},
$S:12}
A.dWD.prototype={
$1(d){return d.a==="line"&&d.d.h(0,"region")==="MainZone"},
$S:27}
A.e1L.prototype={
$1(d){return D.av.a2(d.d)},
$S:2479}
A.c8Y.prototype={
$1(d){return d.a[2]},
$S:467}
A.c8Z.prototype={
$1(d){return d.a[1]},
$S:467}
A.c8X.prototype={
$1(d){return d.a[0]},
$S:467}
A.dn9.prototype={
$1(d){var x=A.b1V(d),w=B.r("[^a-z]",!0,!1,!1,!1)
return B.x(x,w,"")},
$S:3}
A.cea.prototype={
$0(){return B.a([],y.s)},
$S:59}
A.dNL.prototype={
$1(d){return D.b.gA(this.a.gL().h(0,d).split("."))},
$S:32}
A.dNM.prototype={
$1(d){var x,w,v=this.a,u=d-1,t=v.h(0,u),s=t==null?null:t.d.h(0,"joinAfter")
t=!0
if(s!=null)if(s.length!==0){v=v.h(0,d)
v=(v==null?null:v.d.h(0,"joinBefore"))!==s}else v=t
else v=t
if(v)return!1
v=this.b
x=$.b4y().ab(v[u])
w=$.edH().ab(v[d])
v=!1
if(x!=null)if(w!=null){v=x.b[1]
v.toString
u=w.b[1]
u.toString
u=v+u===s
v=u}return v},
$S:10}
A.dNN.prototype={
$1(d){var x,w,v,u,t,s,r=this,q=r.a,p=d-1
if(!q.J(p)||!q.J(d))return!1
x=r.b.gL()
if(!A.eCI(x.h(0,p),x.h(0,d)))return!1
x=$.erc().ab(x.h(0,d)).b[1]
x.toString
w=B.bi(x,null,null)
x=r.c
if(x!=null)x=w<x.a||w>x.b
else x=!1
if(x)return!1
if(r.d.$1(d))return!0
x=r.e
v=x[p]
u=x[d]
x=!0
if(v.length>=35)if(u.length>=10){t=$.eZW().b
if(!t.test(v))x=t.test(u)}if(x)return!1
s=r.f.b60(v,u)
if(s!=null)r.r.i(0,d,s)
else{x=r.w.h(0,r.x.$1(d))
if((x==null?null:x.c_s(A.ej6(q.h(0,p)),A.ej6(q.h(0,d)),v,u))===!0&&r.y.aME(v,u)===C.hc){r.z.u(0,d)
return!1}}return!0},
$S:10};(function installTearOffs(){var x=a._static_1,w=a._static_0
x(A,"fNG","fNs",0)
w(A,"fNF","fjK",1)})();(function inheritance(){var x=a.inherit,w=a.inheritMany
x(A.Nv,B.uo)
w(B.a0,[A.boK,A.Z9,A.ce9])
w(B.l7,[A.boL,A.cea])
w(B.iD,[A.dWD,A.e1L,A.c8Y,A.c8Z,A.c8X,A.dn9,A.dNL,A.dNM,A.dNN])})()
var y=(function rtii(){var x=B.aj
return{x:x("b1"),U:x("z<Nv>"),A:x("z<b4>"),X:x("z<+h,w,x,y(e,e,e,e)>"),s:x("z<b>"),t:x("z<e>"),a:x("v<b>"),W:x("W<b4,n5>"),k:x("b4"),F:x("jE"),N:x("b"),Y:x("b3<e>"),Z:x("Z9"),y:x("G"),S:x("e"),O:x("a0?"),T:x("b?")}})();(function constants(){C.axl=A.fNG()
C.fnm={"maimonides-dux-1520-bamberg":0,"maimonides-dux-1520-munich":1,"maimonides-dux-1520-regensburg":2,"maimonides-dux-1520-paris":3}
C.hxF=new B.f(6,226)
C.hCg=new B.f(8,228)
C.h1E=new B.f(10,230)
C.hcd=new B.f(1,264)
C.tM=new B.c(C.fnm,[C.hxF,C.hCg,C.h1E,C.hcd],B.aj("c<b,+(e,e)>"))
C.Qt=C.tM
C.hc=new A.Nv(0,"space")
C.Hh=new A.Nv(1,"division")
C.VT=new A.Nv(2,"hyphen")
C.Hi=new A.Nv(3,"inferred")
C.fAS={in:0,et:1,ad:2,de:3,ex:4,ab:5,per:6,cum:7,non:8}
C.jUf=new B.a5(C.fAS,9,B.aj("a5<b>"))})();(function lazyInitializers(){var x=a.lazyFinal
x($,"h9I","erc",()=>B.r("^(\\d+)([a-z]*)\\.(\\d+)$",!0,!1,!1,!1))
x($,"h5y","b4y",()=>B.r("(\\p{L}[\\p{L}\\p{M}]*)([\xac\u2e17\u2010\\u00ad-]?)$",!0,!1,!1,!0))
x($,"h9U","edH",()=>B.r("^(\\p{Ll}[\\p{L}\\p{M}]*)",!0,!1,!1,!0))
x($,"hdO","f6B",()=>B.r("\\p{L}[\\p{L}\\p{M}]*",!0,!1,!1,!0))
x($,"h3R","eZW",()=>B.r("(^\xb6|^cap[it]*\\.?\\s+[ivxlcdm0-9]+\\b|\\bcapitulum\\b)",!1,!1,!1,!1))})()};
(a=>{a["Tw26+oDNavAw1w0yfxlk5WplQ4U="]=a.current})($__dart_deferred_initializers__);
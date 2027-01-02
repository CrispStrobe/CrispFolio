((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,B,D,A={
b1X(d){var x=B.x(d.toLowerCase(),"\u017f","s")
x=B.x(x,"\xe6","ae")
return B.x(x,"\u0153","oe")},
eND(d){return d.a.f==="la"&&D.b.S(d.gcN(),new A.dX3())},
fO6(d){var x=J.bh(d),w=B.e1(x.gA(d))
x=x.eu(d,1)
return A.fES(w,new B.W(x,B.b42(),x.$ti.j("W<Y.E,b4>")))},
eOD(d,e){var x=B.a([d],y.A)
D.b.t(x,A.eI9(d,e))
return d.a.a+"-reading-v2-"+D.a.M(B.e6(D.at.a2(new B.fj(new B.W(x,new A.e2b(),y.W).v(0,"/"))).a),0,16)},
ejy(d){var x,w,v,u,t,s=null
if(d==null)x=s
else{w=d.d.h(0,"bbox")
x=w==null?s:B.a(w.split(","),y.s)}if(x==null||x.length!==4)return s
w=y.Y
v=B.M(new B.b3(new B.W(x,B.eMb(),B.P(x).j("W<1,e?>")),w),w.j("I.E"))
if(v.length!==4||v[2]<=0||v[3]<=0)return s
w=v[0]
u=v[1]
t=v[2]
return new B.aUe([v[3],t,w,u])},
fkl(){return new A.Z9(B.a([],y.X))},
eDd(d,e){var x,w,v,u=null,t=$.erH(),s=t.ab(d),r=t.ab(e)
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
eEB(d,e){var x,w,v,u,t,s=$.b4A().ab(d),r=$.ee8().ab(e)
if(s==null||r==null)return null
x=new A.dnm()
w=x.$1(d)
v=x.$1(e)
x=w.length
if(x<10||v.length<10)return null
u=s.b[1]
u.toString
u=A.b1X(u)
t=r.b[1]
t.toString
return u+":"+A.b1X(t)+":"+D.a.a_(w,x-10)+":"+D.a.M(v,0,10)},
eGO(d){var x,w,v,u,t,s,r,q=B.n(y.S,y.x)
for(x=d.gcN(),w=x.length,v=0;v<x.length;x.length===w||(0,B.k)(x),++v){u=x[v]
if(u.a!=="line"||u.b>=u.c||u.d.h(0,"region")!=="MainZone")continue
t=u.b
s=d.au(t)
r=d.gU()
if(r[s]===t&&r[s+1]===u.c)q.i(0,s,u)}return q},
eI9(d,e){var x,w,v,u,t=d.a.a
if(!C.tP.J(t))return B.a([],y.A)
x=B.n(y.N,y.k)
for(w=J.A(e);w.k();){v=w.gp()
u=v.a.a
if(u!==t&&C.tP.J(u)&&A.eND(v))x.i(0,u,v)}t=B.a([],y.A)
for(w=C.tP.gb1(),w=w.gB(w);w.k();){v=x.h(0,w.gp())
if(v!=null)t.push(v)}return t},
fES(c2,c3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1=null
if(!A.eND(c2))throw B.t(B.c7("Expected Latin OCR line annotations",c1))
x=c2.a
w=A.eI9(c2,c3)
v=y.N
u=new A.ceg(B.n(v,y.a))
for(t=w.length,s=0;s<w.length;w.length===t||(0,B.k)(w),++s)u.u(0,w[s])
t=B.bF(x.G(),v,y.O)
t.i(0,"id",A.eOD(c2,w))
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
n[m]=D.a.n(r+c2.bk(l[m],l[k]))}r=y.S
j=new A.boM(B.n(v,r),B.n(v,y.y))
j.b6S(n)
i=A.eGO(c2)
h=B.n(v,y.Z)
g=B.n(r,v)
f=B.T(r)
e=new A.dO6(c2)
for(r=new B.cl(i,i.r,i.e,B.w(i).j("cl<1>"));r.k();){l=r.d
d=A.ejy(i.h(0,l))
if(d!=null)h.ak(e.$1(l),A.fOj()).a.push(d)}a0=new A.dO7(i,n)
a1=new A.dO8(i,c2,C.tP.h(0,q),a0,n,u,g,h,e,j,f)
for(r=p.at,l=p.f,a2=y.t,a3=y.U,a4=0;a4<n.length;a4=a5){a5=a4+1
a6=n[a4]
a7=B.a([0],a2)
a8=B.a([C.hc],a3)
for(;;){if(!(a5<n.length&&a1.$1(a5)))break
if(a0.$1(a5)||g.J(a5)){a9=$.b4A().ab(n[a5-1])
b0=(a9==null?c1:a9.b[2])===""?C.Hl:C.Hk}else b0=j.aMH(n[a5-1],n[a5])
if(b0===C.hc)a6+=" "
else if(b0!==C.Hl)a6=D.a.M(a6,0,a6.length-1)
a8.push(b0)
a7.push(a6.length)
b1=a5+1
a6+=n[a5]
a5=b1}b2=B.ee(p,t.h(0,a4),a6,D.aF,a7)
for(b3=0;a9=b2.length,b3<a9;b3=b6){b4=a4+b3
b0=a8[b3]
b5=b0===C.Hk||b0===C.VU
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
Nw:function Nw(d,e){this.a=d
this.b=e},
boM:function boM(d,e){this.a=d
this.b=e},
boN:function boN(d){this.a=d},
dX3:function dX3(){},
e2b:function e2b(){},
Z9:function Z9(d){var _=this
_.a=d
_.d=_.c=_.b=$},
c9_:function c9_(){},
c90:function c90(){},
c8Z:function c8Z(){},
dnm:function dnm(){},
ceg:function ceg(d){this.a=d},
ceh:function ceh(){},
dO6:function dO6(d){this.a=d},
dO7:function dO7(d,e){this.a=d
this.b=e},
dO8:function dO8(d,e,f,g,h,i,j,k,l,m,n){var _=this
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
E=c[22]
A.Nw.prototype={
Z(){return"LatinBoundary."+this.b}}
A.boM.prototype={
b6S(d){var x,w,v,u,t,s,r,q,p,o,n
for(x=d.length,w=this.a,v=y.F,u=0;u<d.length;d.length===x||(0,B.k)(d),++u){t=d[u]
for(s=$.f7d().aM(0,t),s=new B.bU(s.a,s.b,s.c),r=t.length;s.k();){q=s.d
p=(q==null?v.a(q):q).b
o=p.index
if(o===0||o+p[0].length===r)continue
p=p[0].toLowerCase()
p=B.x(p,"\u017f","s")
p=B.x(p,"\xe6","ae")
n=B.x(p,"\u0153","oe")
p=w.h(0,n)
w.i(0,n,(p==null?0:p)+1)}}},
a10(d){return this.b.ak(d,new A.boN(d))},
aMH(d,e){var x,w,v,u,t,s,r,q,p,o=this,n=$.b4A().ab(d),m=$.ee8().ab(e)
if(n==null||m==null)return C.hc
x=n.b
w=x[2]
w.toString
if(w==="\xac"||w==="\u2e17"||w==="\xad")return C.Hk
x=x[1]
x.toString
v=A.b1X(x)
x=m.b[1]
x.toString
u=A.b1X(x)
t=v+u
x=o.a
s=x.h(0,t)
if(s==null)s=0
if(w.length!==0)return s>0||o.a10(t)?C.VU:C.hc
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
if(s<4&&!o.a10(t))return C.hc
if(r>=2||o.a10(v))x=q>=2||o.a10(u)
else x=!1
if(x){if(s>=2)x=p>0&&s<10*p
else x=!0
if(x)return C.hc
if(C.jW5.l(0,v))return C.hc}return C.Hl}}
A.Z9.prototype={
ad9(d){var x=B.M(d,d.$ti.j("Y.E"))
D.b.az(x)
return x[this.a.length/2|0]},
gL6(){var x,w,v=this,u=v.b
if(u===$){x=v.a
w=v.ad9(new B.W(x,new A.c9_(),B.P(x).j("W<1,e>")))
v.b!==$&&B.ao()
v.b=w
u=w}return u},
gf0(){var x,w,v=this,u=v.c
if(u===$){x=v.a
w=v.ad9(new B.W(x,new A.c90(),B.P(x).j("W<1,e>")))
v.c!==$&&B.ao()
v.c=w
u=w}return u},
gc6(){var x,w,v=this,u=v.d
if(u===$){x=v.a
w=v.ad9(new B.W(x,new A.c8Z(),B.P(x).j("W<1,e>")))
v.d!==$&&B.ao()
v.d=w
u=w}return u},
c_x(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n=this
if(n.a.length<6||d==null||e==null||e.a[3]<=d.a[3])return!1
x=d.a
w=x[2]
v=x[1]
u=n.gL6()
t=n.gf0()
s=w+v<u+0.82*t
w=e.a
v=w[2]
r=v>u+0.035*t&&v<u+0.24*t&&v>x[2]+0.02*t
q=w[3]-x[3]-x[0]>1.15*n.gc6()
x=B.r("[.!?]$",!0,!1,!1,!1)
p=x.b.test(f)
x=B.r("^\\p{Lu}",!0,!1,!1,!0)
o=x.b.test(g)
if(r)x=s||p||q
else x=!1
if(!x)x=(s||q)&&p&&o
else x=!0
return x}}
A.ceg.prototype={
u(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=B.n(y.N,y.T),l=A.eGO(e)
for(x=new B.cl(l,l.r,l.e,B.w(l).j("cl<1>")),w=e.a.a+"@";x.k();){v=x.d
u=v+1
if(l.J(u)){t=e.gL()
t=!A.eDd(t.h(0,v),t.h(0,u))}else t=!0
if(t)continue
t=e.gc2()
s=t.h(0,v)
r=e.gU()
q=D.a.n(s+e.bk(r[v],r[u]))
if(!D.a.ac(q,"\xac")&&!D.a.ac(q,"\u2e17"))continue
p=A.eEB(q,D.a.n(t.h(0,u)+e.bk(r[u],r[u+1])))
if(p==null)continue
m.i(0,p,m.J(p)?null:w+e.gL().h(0,v))}for(x=new B.a6(m,m.$ti.j("a6<1,2>")).gB(0),w=this.a;x.k();){o=x.d
n=o.b
if(n!=null)J.aN(w.ak(o.a,new A.ceh()),n)}},
b63(d,e){var x,w,v=this.a
if(v.a===0)return null
x=D.a.ac(d,".")
w=v.h(0,A.eEB(x?D.a.M(d,0,d.length-1):d,e))
if(w!=null)v=x&&J.a4(w)<2
else v=!0
if(v)return null
return J.d0(w,"|")}}
var z=a.updateTypes(["bN(v<bN>)","Z9()"])
A.boN.prototype={
$0(){var x=E.ed3(this.a),w=B.P(x).j("W<1,iM>")
x=B.M(new B.W(x,E.dP0(),w),w.j("Y.E"))
return x.length!==0},
$S:12}
A.dX3.prototype={
$1(d){return d.a==="line"&&d.d.h(0,"region")==="MainZone"},
$S:28}
A.e2b.prototype={
$1(d){return D.at.a2(d.d)},
$S:2482}
A.c9_.prototype={
$1(d){return d.a[2]},
$S:466}
A.c90.prototype={
$1(d){return d.a[1]},
$S:466}
A.c8Z.prototype={
$1(d){return d.a[0]},
$S:466}
A.dnm.prototype={
$1(d){var x=A.b1X(d),w=B.r("[^a-z]",!0,!1,!1,!1)
return B.x(x,w,"")},
$S:3}
A.ceh.prototype={
$0(){return B.a([],y.s)},
$S:60}
A.dO6.prototype={
$1(d){return D.b.gA(this.a.gL().h(0,d).split("."))},
$S:31}
A.dO7.prototype={
$1(d){var x,w,v=this.a,u=d-1,t=v.h(0,u),s=t==null?null:t.d.h(0,"joinAfter")
t=!0
if(s!=null)if(s.length!==0){v=v.h(0,d)
v=(v==null?null:v.d.h(0,"joinBefore"))!==s}else v=t
else v=t
if(v)return!1
v=this.b
x=$.b4A().ab(v[u])
w=$.ee8().ab(v[d])
v=!1
if(x!=null)if(w!=null){v=x.b[1]
v.toString
u=w.b[1]
u.toString
u=v+u===s
v=u}return v},
$S:10}
A.dO8.prototype={
$1(d){var x,w,v,u,t,s,r=this,q=r.a,p=d-1
if(!q.J(p)||!q.J(d))return!1
x=r.b.gL()
if(!A.eDd(x.h(0,p),x.h(0,d)))return!1
x=$.erH().ab(x.h(0,d)).b[1]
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
if(v.length>=35)if(u.length>=10){t=$.f_w().b
if(!t.test(v))x=t.test(u)}if(x)return!1
s=r.f.b63(v,u)
if(s!=null)r.r.i(0,d,s)
else{x=r.w.h(0,r.x.$1(d))
if((x==null?null:x.c_x(A.ejy(q.h(0,p)),A.ejy(q.h(0,d)),v,u))===!0&&r.y.aMH(v,u)===C.hc){r.z.u(0,d)
return!1}}return!0},
$S:10};(function installTearOffs(){var x=a._static_1,w=a._static_0
x(A,"fOk","fO6",0)
w(A,"fOj","fkl",1)})();(function inheritance(){var x=a.inherit,w=a.inheritMany
x(A.Nw,B.uq)
w(B.a_,[A.boM,A.Z9,A.ceg])
w(B.l8,[A.boN,A.ceh])
w(B.iD,[A.dX3,A.e2b,A.c9_,A.c90,A.c8Z,A.dnm,A.dO6,A.dO7,A.dO8])})()
var y=(function rtii(){var x=B.ai
return{x:x("b1"),U:x("z<Nw>"),A:x("z<b4>"),X:x("z<+h,w,x,y(e,e,e,e)>"),s:x("z<b>"),t:x("z<e>"),a:x("v<b>"),W:x("W<b4,n5>"),k:x("b4"),F:x("jE"),N:x("b"),Y:x("b3<e>"),Z:x("Z9"),y:x("G"),S:x("e"),O:x("a_?"),T:x("b?")}})();(function constants(){C.axs=A.fOk()
C.fnH={"maimonides-dux-1520-bamberg":0,"maimonides-dux-1520-munich":1,"maimonides-dux-1520-regensburg":2,"maimonides-dux-1520-paris":3}
C.hy3=new B.f(6,226)
C.hCF=new B.f(8,228)
C.h22=new B.f(10,230)
C.hcC=new B.f(1,264)
C.tP=new B.c(C.fnH,[C.hy3,C.hCF,C.h22,C.hcC],B.ai("c<b,+(e,e)>"))
C.Qt=C.tP
C.hc=new A.Nw(0,"space")
C.Hk=new A.Nw(1,"division")
C.VU=new A.Nw(2,"hyphen")
C.Hl=new A.Nw(3,"inferred")
C.fBe={in:0,et:1,ad:2,de:3,ex:4,ab:5,per:6,cum:7,non:8}
C.jW5=new B.a5(C.fBe,9,B.ai("a5<b>"))})();(function lazyInitializers(){var x=a.lazyFinal
x($,"hak","erH",()=>B.r("^(\\d+)([a-z]*)\\.(\\d+)$",!0,!1,!1,!1))
x($,"h6a","b4A",()=>B.r("(\\p{L}[\\p{L}\\p{M}]*)([\xac\u2e17\u2010\\u00ad-]?)$",!0,!1,!1,!0))
x($,"haw","ee8",()=>B.r("^(\\p{Ll}[\\p{L}\\p{M}]*)",!0,!1,!1,!0))
x($,"hes","f7d",()=>B.r("\\p{L}[\\p{L}\\p{M}]*",!0,!1,!1,!0))
x($,"h4t","f_w",()=>B.r("(^\xb6|^cap[it]*\\.?\\s+[ivxlcdm0-9]+\\b|\\bcapitulum\\b)",!1,!1,!1,!1))})()};
(a=>{a["ZlqQGnnatjWZ6eTCVKx5hEnfcdA="]=a.current})($__dart_deferred_initializers__);
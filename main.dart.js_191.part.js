((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,B,D,A={
b27(d){var x=B.x(d.toLowerCase(),"\u017f","s")
x=B.x(x,"\xe6","ae")
return B.x(x,"\u0153","oe")},
eOJ(d){return d.a.f==="la"&&D.b.S(d.gcN(),new A.dXW())},
fPB(d){var x=J.bh(d),w=B.e4(x.gA(d))
x=x.ev(d,1)
return A.fGh(w,new B.W(x,B.b4j(),x.$ti.j("W<X.E,b1>")))},
ePK(d,e){var x=B.a([d],y.A)
D.b.t(x,A.eJc(d,e))
return d.a.a+"-reading-v2-"+D.a.M(B.e6(D.ar.a2(new B.fk(new B.W(x,new A.e34(),y.W).v(0,"/"))).a),0,16)},
ekv(d){var x,w,v,u,t,s=null
if(d==null)x=s
else{w=d.d.h(0,"bbox")
x=w==null?s:B.a(w.split(","),y.s)}if(x==null||x.length!==4)return s
w=y.Y
v=B.L(new B.b5(new B.W(x,B.eNe(),B.P(x).j("W<1,e?>")),w),w.j("I.E"))
if(v.length!==4||v[2]<=0||v[3]<=0)return s
w=v[0]
u=v[1]
t=v[2]
return new B.aUn([v[3],t,w,u])},
flE(){return new A.Zg(B.a([],y.X))},
eEe(d,e){var x,w,v,u=null,t=$.esI(),s=t.aa(d),r=t.aa(e)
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
eFD(d,e){var x,w,v,u,t,s=$.b4S().aa(d),r=$.ef5().aa(e)
if(s==null||r==null)return null
x=new A.doi()
w=x.$1(d)
v=x.$1(e)
x=w.length
if(x<10||v.length<10)return null
u=s.b[1]
u.toString
u=A.b27(u)
t=r.b[1]
t.toString
return u+":"+A.b27(t)+":"+D.a.a_(w,x-10)+":"+D.a.M(v,0,10)},
eHQ(d){var x,w,v,u,t,s,r,q=B.n(y.S,y.x)
for(x=d.gcN(),w=x.length,v=0;v<x.length;x.length===w||(0,B.k)(x),++v){u=x[v]
if(u.a!=="line"||u.b>=u.c||u.d.h(0,"region")!=="MainZone")continue
t=u.b
s=d.aq(t)
r=d.gU()
if(r[s]===t&&r[s+1]===u.c)q.i(0,s,u)}return q},
eJc(d,e){var x,w,v,u,t=d.a.a
if(!C.tQ.J(t))return B.a([],y.A)
x=B.n(y.N,y.k)
for(w=J.A(e);w.k();){v=w.gp()
u=v.a.a
if(u!==t&&C.tQ.J(u)&&A.eOJ(v))x.i(0,u,v)}t=B.a([],y.A)
for(w=C.tQ.gb0(),w=w.gB(w);w.k();){v=x.h(0,w.gp())
if(v!=null)t.push(v)}return t},
fGh(c2,c3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1=null
if(!A.eOJ(c2))throw B.t(B.c7("Expected Latin OCR line annotations",c1))
x=c2.a
w=A.eJc(c2,c3)
v=y.N
u=new A.ceN(B.n(v,y.a))
for(t=w.length,s=0;s<w.length;w.length===t||(0,B.k)(w),++s)u.u(0,w[s])
t=B.bF(x.G(),v,y.O)
t.i(0,"id",A.ePK(c2,w))
t.i(0,"title",x.b+" (continuous OCR)")
r=B.L(x.as,v)
q=x.a
r.push("Inferred reading blocks from "+q+". Consult original for scans and annotations.")
t.i(0,"notes",r)
p=B.cC(B.ji(t))
t=c2.gL()
o=t.a.length-1
n=J.dO(o,v)
for(m=0;m<o;m=k){r=c2.gc0().h(0,m)
l=c2.gU()
k=m+1
n[m]=D.a.n(r+c2.bj(l[m],l[k]))}r=y.S
j=new A.bpi(B.n(v,r),B.n(v,y.y))
j.b77(n)
i=A.eHQ(c2)
h=B.n(v,y.Z)
g=B.n(r,v)
f=B.T(r)
e=new A.dP5(c2)
for(r=new B.ci(i,i.r,i.e,B.w(i).j("ci<1>"));r.k();){l=r.d
d=A.ekv(i.h(0,l))
if(d!=null)h.ak(e.$1(l),A.fPO()).a.push(d)}a0=new A.dP6(i,n)
a1=new A.dP7(i,c2,C.tQ.h(0,q),a0,n,u,g,h,e,j,f)
for(r=p.at,l=p.f,a2=y.t,a3=y.U,a4=0;a4<n.length;a4=a5){a5=a4+1
a6=n[a4]
a7=B.a([0],a2)
a8=B.a([C.hd],a3)
for(;;){if(!(a5<n.length&&a1.$1(a5)))break
if(a0.$1(a5)||g.J(a5)){a9=$.b4S().aa(n[a5-1])
b0=(a9==null?c1:a9.b[2])===""?C.Hn:C.Hm}else b0=j.aMY(n[a5-1],n[a5])
if(b0===C.hd)a6+=" "
else if(b0!==C.Hn)a6=D.a.M(a6,0,a6.length-1)
a8.push(b0)
a7.push(a6.length)
b1=a5+1
a6+=n[a5]
a5=b1}b2=B.ef(p,t.h(0,a4),a6,D.aF,a7)
for(b3=0;a9=b2.length,b3<a9;b3=b6){b4=a4+b3
b0=a8[b3]
b5=b0===C.Hm||b0===C.W8
b6=b3+1
if(b6<a9)b7=b2[b6]
else{a9=l.h(0,"text")
a9=a9==null?c1:J.a3(a9)
b7=a9==null?p.z:a9}a9=b2[b3]
b8=!1
if(b6<b2.length)if(a8[b6]!==C.hd){b8=l.h(0,"text")
b8=b8==null?c1:J.a3(b8)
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
b9.i(0,"removed",D.a.a_(c0,c0.length-1))}r.push(new B.b2("source-line",a9,b8,b9))}}return p.dN()},
NC:function NC(d,e){this.a=d
this.b=e},
bpi:function bpi(d,e){this.a=d
this.b=e},
bpj:function bpj(d){this.a=d},
dXW:function dXW(){},
e34:function e34(){},
Zg:function Zg(d){var _=this
_.a=d
_.d=_.c=_.b=$},
c9w:function c9w(){},
c9x:function c9x(){},
c9v:function c9v(){},
doi:function doi(){},
ceN:function ceN(d){this.a=d},
ceO:function ceO(){},
dP5:function dP5(d){this.a=d},
dP6:function dP6(d,e){this.a=d
this.b=e},
dP7:function dP7(d,e,f,g,h,i,j,k,l,m,n){var _=this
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
A.NC.prototype={
Z(){return"LatinBoundary."+this.b}}
A.bpi.prototype={
b77(d){var x,w,v,u,t,s,r,q,p,o,n
for(x=d.length,w=this.a,v=y.F,u=0;u<d.length;d.length===x||(0,B.k)(d),++u){t=d[u]
for(s=$.f8s().aM(0,t),s=new B.bV(s.a,s.b,s.c),r=t.length;s.k();){q=s.d
p=(q==null?v.a(q):q).b
o=p.index
if(o===0||o+p[0].length===r)continue
p=p[0].toLowerCase()
p=B.x(p,"\u017f","s")
p=B.x(p,"\xe6","ae")
n=B.x(p,"\u0153","oe")
p=w.h(0,n)
w.i(0,n,(p==null?0:p)+1)}}},
a19(d){return this.b.ak(d,new A.bpj(d))},
aMY(d,e){var x,w,v,u,t,s,r,q,p,o=this,n=$.b4S().aa(d),m=$.ef5().aa(e)
if(n==null||m==null)return C.hd
x=n.b
w=x[2]
w.toString
if(w==="\xac"||w==="\u2e17"||w==="\xad")return C.Hm
x=x[1]
x.toString
v=A.b27(x)
x=m.b[1]
x.toString
u=A.b27(x)
t=v+u
x=o.a
s=x.h(0,t)
if(s==null)s=0
if(w.length!==0)return s>0||o.a19(t)?C.W8:C.hd
w=!0
if(v.length>=2)if(u.length>=2){w=t.length
w=w<5||w>32}if(w)return C.hd
r=x.h(0,v)
if(r==null)r=0
q=x.h(0,u)
if(q==null)q=0
p=r<q?r:q
if(p>=2)x=p>10||s<10*p
else x=!1
if(x)return C.hd
if(s===0)x=r>0||q>0
else x=!1
if(x)return C.hd
if(s<4&&!o.a19(t))return C.hd
if(r>=2||o.a19(v))x=q>=2||o.a19(u)
else x=!1
if(x){if(s>=2)x=p>0&&s<10*p
else x=!0
if(x)return C.hd
if(C.k19.l(0,v))return C.hd}return C.Hn}}
A.Zg.prototype={
ado(d){var x=B.L(d,d.$ti.j("X.E"))
D.b.av(x)
return x[this.a.length/2|0]},
gLg(){var x,w,v=this,u=v.b
if(u===$){x=v.a
w=v.ado(new B.W(x,new A.c9w(),B.P(x).j("W<1,e>")))
v.b!==$&&B.ao()
v.b=w
u=w}return u},
gf1(){var x,w,v=this,u=v.c
if(u===$){x=v.a
w=v.ado(new B.W(x,new A.c9x(),B.P(x).j("W<1,e>")))
v.c!==$&&B.ao()
v.c=w
u=w}return u},
gc6(){var x,w,v=this,u=v.d
if(u===$){x=v.a
w=v.ado(new B.W(x,new A.c9v(),B.P(x).j("W<1,e>")))
v.d!==$&&B.ao()
v.d=w
u=w}return u},
c_Y(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n=this
if(n.a.length<6||d==null||e==null||e.a[3]<=d.a[3])return!1
x=d.a
w=x[2]
v=x[1]
u=n.gLg()
t=n.gf1()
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
A.ceN.prototype={
u(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=B.n(y.N,y.T),l=A.eHQ(e)
for(x=new B.ci(l,l.r,l.e,B.w(l).j("ci<1>")),w=e.a.a+"@";x.k();){v=x.d
u=v+1
if(l.J(u)){t=e.gL()
t=!A.eEe(t.h(0,v),t.h(0,u))}else t=!0
if(t)continue
t=e.gc0()
s=t.h(0,v)
r=e.gU()
q=D.a.n(s+e.bj(r[v],r[u]))
if(!D.a.ac(q,"\xac")&&!D.a.ac(q,"\u2e17"))continue
p=A.eFD(q,D.a.n(t.h(0,u)+e.bj(r[u],r[u+1])))
if(p==null)continue
m.i(0,p,m.J(p)?null:w+e.gL().h(0,v))}for(x=new B.a7(m,m.$ti.j("a7<1,2>")).gB(0),w=this.a;x.k();){o=x.d
n=o.b
if(n!=null)J.aN(w.ak(o.a,new A.ceO()),n)}},
b6j(d,e){var x,w,v=this.a
if(v.a===0)return null
x=D.a.ac(d,".")
w=v.h(0,A.eFD(x?D.a.M(d,0,d.length-1):d,e))
if(w!=null)v=x&&J.a3(w)<2
else v=!0
if(v)return null
return J.cX(w,"|")}}
var z=a.updateTypes(["bO(v<bO>)","Zg()"])
A.bpj.prototype={
$0(){var x=E.ee0(this.a),w=B.P(x).j("W<1,iO>")
x=B.L(new B.W(x,E.dQ_(),w),w.j("X.E"))
return x.length!==0},
$S:12}
A.dXW.prototype={
$1(d){return d.a==="line"&&d.d.h(0,"region")==="MainZone"},
$S:28}
A.e34.prototype={
$1(d){return D.ar.a2(d.d)},
$S:2487}
A.c9w.prototype={
$1(d){return d.a[2]},
$S:394}
A.c9x.prototype={
$1(d){return d.a[1]},
$S:394}
A.c9v.prototype={
$1(d){return d.a[0]},
$S:394}
A.doi.prototype={
$1(d){var x=A.b27(d),w=B.r("[^a-z]",!0,!1,!1,!1)
return B.x(x,w,"")},
$S:3}
A.ceO.prototype={
$0(){return B.a([],y.s)},
$S:60}
A.dP5.prototype={
$1(d){return D.b.gA(this.a.gL().h(0,d).split("."))},
$S:32}
A.dP6.prototype={
$1(d){var x,w,v=this.a,u=d-1,t=v.h(0,u),s=t==null?null:t.d.h(0,"joinAfter")
t=!0
if(s!=null)if(s.length!==0){v=v.h(0,d)
v=(v==null?null:v.d.h(0,"joinBefore"))!==s}else v=t
else v=t
if(v)return!1
v=this.b
x=$.b4S().aa(v[u])
w=$.ef5().aa(v[d])
v=!1
if(x!=null)if(w!=null){v=x.b[1]
v.toString
u=w.b[1]
u.toString
u=v+u===s
v=u}return v},
$S:10}
A.dP7.prototype={
$1(d){var x,w,v,u,t,s,r=this,q=r.a,p=d-1
if(!q.J(p)||!q.J(d))return!1
x=r.b.gL()
if(!A.eEe(x.h(0,p),x.h(0,d)))return!1
x=$.esI().aa(x.h(0,d)).b[1]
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
if(v.length>=35)if(u.length>=10){t=$.f0J().b
if(!t.test(v))x=t.test(u)}if(x)return!1
s=r.f.b6j(v,u)
if(s!=null)r.r.i(0,d,s)
else{x=r.w.h(0,r.x.$1(d))
if((x==null?null:x.c_Y(A.ekv(q.h(0,p)),A.ekv(q.h(0,d)),v,u))===!0&&r.y.aMY(v,u)===C.hd){r.z.u(0,d)
return!1}}return!0},
$S:10};(function installTearOffs(){var x=a._static_1,w=a._static_0
x(A,"fPP","fPB",0)
w(A,"fPO","flE",1)})();(function inheritance(){var x=a.inherit,w=a.inheritMany
x(A.NC,B.uu)
w(B.a_,[A.bpi,A.Zg,A.ceN])
w(B.la,[A.bpj,A.ceO])
w(B.iF,[A.dXW,A.e34,A.c9w,A.c9x,A.c9v,A.doi,A.dP5,A.dP6,A.dP7])})()
var y=(function rtii(){var x=B.ai
return{x:x("b2"),U:x("z<NC>"),A:x("z<b1>"),X:x("z<+h,w,x,y(e,e,e,e)>"),s:x("z<b>"),t:x("z<e>"),a:x("v<b>"),W:x("W<b1,n7>"),k:x("b1"),F:x("jH"),N:x("b"),Y:x("b5<e>"),Z:x("Zg"),y:x("G"),S:x("e"),O:x("a_?"),T:x("b?")}})();(function constants(){C.axH=A.fPP()
C.fts={"maimonides-dux-1520-bamberg":0,"maimonides-dux-1520-munich":1,"maimonides-dux-1520-regensburg":2,"maimonides-dux-1520-paris":3}
C.hE9=new B.f(6,226)
C.hIL=new B.f(8,228)
C.h88=new B.f(10,230)
C.hiI=new B.f(1,264)
C.tQ=new B.c(C.fts,[C.hE9,C.hIL,C.h88,C.hiI],B.ai("c<b,+(e,e)>"))
C.QE=C.tQ
C.hd=new A.NC(0,"space")
C.Hm=new A.NC(1,"division")
C.W8=new A.NC(2,"hyphen")
C.Hn=new A.NC(3,"inferred")
C.fH_={in:0,et:1,ad:2,de:3,ex:4,ab:5,per:6,cum:7,non:8}
C.k19=new B.a5(C.fH_,9,B.ai("a5<b>"))})();(function lazyInitializers(){var x=a.lazyFinal
x($,"hbU","esI",()=>B.r("^(\\d+)([a-z]*)\\.(\\d+)$",!0,!1,!1,!1))
x($,"h7J","b4S",()=>B.r("(\\p{L}[\\p{L}\\p{M}]*)([\xac\u2e17\u2010\\u00ad-]?)$",!0,!1,!1,!0))
x($,"hc5","ef5",()=>B.r("^(\\p{Ll}[\\p{L}\\p{M}]*)",!0,!1,!1,!0))
x($,"hg3","f8s",()=>B.r("\\p{L}[\\p{L}\\p{M}]*",!0,!1,!1,!0))
x($,"h61","f0J",()=>B.r("(^\xb6|^cap[it]*\\.?\\s+[ivxlcdm0-9]+\\b|\\bcapitulum\\b)",!1,!1,!1,!1))})()};
(a=>{a["/0laiARQCQmfpMCWhaZdwwX9b2U="]=a.current})($__dart_deferred_initializers__);
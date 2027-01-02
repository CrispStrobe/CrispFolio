((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,D,B={
fFn(d){return B.fvT(d,null,C.f8D,D.py,null)},
fPu(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i=d.hN("Gender")
if(i!=null&&i!=="Com")return D.d
if(d.hN("Case")==null||d.hN("Number")==null)return D.d
x=y.s
w=y.U
v=w.j("I.E")
u=A.cc(new A.H(A.a(d.c.split("|"),x),new B.e2M(),w),v)
t=y.N
s=A.T(t)
for(r=e.length,q=d.a,p=d.b,o=i==="Com",n=0;n<e.length;e.length===r||(0,A.k)(e),++n){m=e[n]
if(m.a!==q||m.b!==p)continue
l=m.hN("Gender")
k=!0
if(l!=null)if(C.uJ.l(0,l))k=o&&l==="Neut"
if(k)continue
k=A.a(m.c.split("|"),x)
j=A.hZ(v)
j.t(0,new A.H(k,new B.e2N(),w))
if(!j.n4(u))continue
if(j.i8(u).S(0,new B.e2O(d)))continue
s.u(0,l)}return A.aU(new A.H(C.uJ,s.gef(s),A.w(C.uJ).j("H<1>")),t)},
ePF(d,e,f){var x,w
if(d.length<2||!C.apq.l(0,e.toLowerCase()))return null
x=D.b.gA(d)
if(x.b!=="noun"||x.hN("Gender")!=="Neut"||x.hN("Case")!=="Nom"||x.f==="spelling"||f.length===0||!D.b.b5(f,new B.e2E()))return null
w=D.b.cw(d,new B.e2F(x,D.a.cr(x.c,"Case=Nom","Case=Acc")))
return w<0?null:w},
fPs(a4,a5){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0=null,a1="Person",a2="Number",a3=a4.length
if(a3!==a5.length)throw A.t(A.c7("Expected one separator per reading",a0))
x=A.aE(a3,a0,!1,y._)
w=new B.e2G()
for(a3=y.t,v=A.r("[.,;:!?\u2026\\n]",!0,!1,!1,!1).b,u=0;u<a4.length;u=t){t=u+1
for(;;){if(t<a4.length){s=a5[t-1]
s=!v.test(s)}else s=!1
if(!s)break;++t}r=A.a([],a3)
q=A.a([],a3)
p=A.a([],a3)
o=A.a([],a3)
for(s=u+2,n=u;n<t;++n){m=a4[n]
if(m==null||m.f==="spelling")continue
l=m.hN("VerbForm")
if(m.b==="verb")if(l!=="Fin")k=l==null&&m.hN(a1)!=null&&m.hN("Mood")!=null
else k=!0
else k=!1
if(k)r.push(n)
if(!w.$1(m))continue
j=m.hN("Case")
if(n>u){k=a4[n-1]
k=(k==null?a0:k.b)==="prep"}else k=!1
if(k){if(j==="Acc"||j==="Abl"){x[n-1]=new A.Bn("preposition",n,"case")
o.push(n)}continue}k=j==="Acc"
i=!1
if(k)if(n>=s){h=a4[n-1]
if((h==null?a0:h.b)==="conj")if(C.apq.l(0,h.a.toLowerCase())){h=n-2
if(D.b.l(p,h)||D.b.l(o,h)){i=a4[h]
i=(i==null?a0:i.hN("Case"))==="Acc"}}}if(i){x[n-1]=new A.Bn("coordination",n,"cc")
x[n]=new A.Bn("coordinated-case",n-2,"conj")
continue}if(j==="Nom")q.push(n)
if(k)p.push(n)}if(r.length===1){g=D.b.gaz(r)
f=a4[g]
s=f.a
if(s!=="sum"&&s!=="esse"){x[g]=new A.Bn("single-finite",a0,"root")
for(s=o.length,e=0;e<s;++e)x[o[e]]=new A.Bn("governed-case",g,"obl")
if(q.length===1){d=D.b.gaz(q)
s=a4[d]
s.toString
k=!1
if(f.hN(a2)!=null)if(s.hN(a2)==f.hN(a2)){s=s.hN(a1)
if(s==null)s="3"
s=s===f.hN(a1)}else s=k
else s=k
if(s)x[d]=new A.Bn("agreement",g,"nsubj")}if(p.length===1&&f.hN("Voice")==="Act")x[D.b.gaz(p)]=new A.Bn("accusative",g,"obj")}}}return x},
elX(d){return new A.W(A.a(d.split(""),y.s),new B.dB9(),y.e).bP(0).toLowerCase()},
eom(d){var x=B.elX(d)
if(C.k4f.l(0,x))return"Acc"
if(C.k3F.l(0,x))return"Abl"
return null},
dN2(d,e){var x,w,v,u,t,s=null
if(d.b!=="adj"&&d.hN("VerbForm")!=="Part")return s
x=d.hN("Case")
w=d.hN("Number")
if(x==null||w==null)return s
v=A.T(y.T)
for(u=J.A(e);u.k();){t=u.gp()
if(t.b==="noun"&&t.hN("Number")===w&&t.hN("Case")===x)v.u(0,t.hN("Gender"))}if(v.a!==1||!C.uJ.l(0,v.gaz(0)))return s
if(d.hN("Gender")==="Com"&&v.gaz(0)==="Neut")return s
return v.gaz(0)},
ePH(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i="VerbForm"
if(d.length<2)return null
x=D.b.gA(d)
w=x.b
if(w!=="adj"&&x.hN(i)!=="Part")return null
v=A.T(y.S)
for(u=e.length,t=y.F,s=x.a,r=y.T,q=0;q<e.length;e.length===u||(0,A.k)(e),++q){p=e[q]
o=J.aa(p)
if(o.gX(p)||o.S(p,new B.e2S()))continue
for(o=A.ag(d,0,t),n=J.A(o.a),m=o.b,o=new A.S(n,m,A.w(o).j("S<1>"));o.k();){l=o.c
l=l>=0?new A.f(m+l,n.gp()):A.J(A.a9())
k=l.b
if(k.a!==s||k.b!==w||k.hN(i)!=x.hN(i))continue
j=B.dN2(k,p)
if(j!=null&&A.bD([j,"Com",null],r).l(0,k.hN("Gender")))v.u(0,l.a)}}return A.nb(v)},
eoO(d){return new A.b7(B.fPG(d),y.B)},
fPG(d){return function(){var x=d
var w=0,v=2,u=[],t,s,r,q,p,o,n,m,l,k,j,i,h,g
return function $async$eoO(e,f,a0){if(f===1){u.push(a0)
w=v}for(;;)switch(w){case 0:if(x!==x.toLowerCase()){w=1
break}t=B.elX(x)
s=t.length
r=!0
if(s>=5)if(s<=48){r=A.r("^[a-z]+$",!0,!1,!1,!1)
r=!r.b.test(t)}if(r){w=1
break}r=$.f7S().aM(0,t),r=new A.bV(r.a,r.b,r.c),q=y.d
case 3:if(!r.k()){w=4
break}p=r.d
o=(p==null?q.a(p):p).b
n=o[0]
A:{if("e"===n){m=C.cx6
break A}if("ti"===n){m=C.cCD
break A}if("ci"===n){m=C.dlY
break A}if("y"===n||"gi"===n){m=C.cTb
break A}if("i"===n){m=C.dv7
break A}if("n"===n){m=C.d1y
break A}if("ch"===n){m=C.cAX
break A}if("u"===n){m=C.doe
break A}m=C.cGs
break A}l=m.length,k=o.index,j=0
case 5:if(!(j<l)){w=7
break}i=m[j]
h=o[0].length
g=A.f_(k,k+h,s,null,null)
w=8
return e.b=t.substring(0,k)+i+t.substring(g),1
case 8:case 6:++j
w=5
break
case 7:w=3
break
case 4:r=A.r("[aeiou]([bcdfgpt])(?=[lr])",!0,!1,!1,!1).aM(0,t),r=new A.bV(r.a,r.b,r.c)
case 9:if(!r.k()){w=10
break}p=r.d
o=(p==null?q.a(p):p).b
m=o.index+o[0].length
o=o[1]
o.toString
g=A.f_(m,m,s,null,null)
w=11
return e.b=t.substring(0,m)+o+t.substring(g),1
case 11:w=9
break
case 10:w=D.a.H(t,"h")?12:14
break
case 12:w=15
return e.b=D.a.a_(t,1),1
case 15:w=13
break
case 14:w=D.a.l("aeiouy",t[0])?16:17
break
case 16:w=18
return e.b="h"+t,1
case 18:case 17:case 13:s=A.r("^sub[cfgpr]",!0,!1,!1,!1)
w=s.b.test(t)?19:21
break
case 19:w=22
return e.b=D.a.jd(t,2,3,t[3]),1
case 22:w=20
break
case 21:s=A.r("^sus[cpt]",!0,!1,!1,!1)
w=s.b.test(t)?23:25
break
case 23:w=26
return e.b="sub"+D.a.a_(t,2),1
case 26:w=24
break
case 25:s=A.r("^com[aeiou]",!0,!1,!1,!1)
w=s.b.test(t)?27:28
break
case 27:w=29
return e.b="com"+D.a.a_(t,2),1
case 29:case 28:case 24:case 20:case 1:return 0
case 2:return e.c=u.at(-1),3}}}},
fwt(d){var x,w,v,u,t,s,r=E.ee0(d)
if(r.length!==0){x=A.P(r).j("W<1,iO>")
x=A.L(new A.W(r,E.dQ_(),x),x.j("X.E"))
return x}x=y.q
w=A.a([],x)
for(v=B.eoO(d),v=new A.aQ(v.a(),v.$ti.j("aQ<1>"));v.k();)for(u=E.ee0(v.b),t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s)w.push(E.ez6(u[s],"spelling"))
if(new A.W(w,new B.dx1(),y.i).cE(0).a!==1)return A.a([],x)
return A.at(w,0,A.aO(8,"count",y.S),y.F).b7(0)},
fyX(d){var x
switch(d){case"AUX":x="verb"
break
case"PROPN":x="name"
break
case"DET":x="pron"
break
case"ADP":x="prep"
break
default:x=d.toLowerCase()
break}return x},
fvT(e0,e1,e2,e3,e4){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4=null,d5="VerbForm",d6=y.j,d7=A.a([],d6),d8=y.S,d9=A.n(y.D,d8)
for(x=A.ag(C.a1Q,0,y.P),w=J.A(x.a),v=x.b,x=new A.S(w,v,A.w(x).j("S<1>")),u=0;x.k();u=q){t=x.c
t=t>=0?new A.f(v+t,w.gp()):A.J(A.a9())
s=t.b
r=s.h(0,"start")
q=s.h(0,"end")
p=s.h(0,"text")
if(!A.c9(r)||!A.c9(q)||typeof p!="string"||r<u||r>=q)throw A.t(C.aPV)
d9.i(0,new A.m(r,q,p),t.a)}o=A.n(d8,d8)
d8=y.N
n=A.n(d8,y.v)
for(x=$.f8r().aM(0,e0),x=new A.bV(x.a,x.b,x.c),w=y.F,v=y.s,t=y.e,m=y.d,l=0,k=0;x.k();k=f){j=x.d
i=(j==null?m.a(j):j).b
h=i[0]
h.toString
g=i.index
k+=D.F.a2(D.a.M(e0,l,g)).length
f=k+D.F.a2(h).length
e=d9.h(0,new A.m(k,f,h))
d=e==null
if(!d)o.i(0,e,d7.length)
e2.h(0,g)
a0=A.n(d8,w)
for(a1=J.A(n.ak(h,new B.dv1(h)));a1.k();){a2=a1.gp()
a0.i(0,new A.W(A.a([a2.f,a2.a,a2.b,a2.c,a2.d,a2.e],v),A.dSt(),t).v(0,"/"),a2)}a1=a0.$ti.j("aL<2>")
a3=A.L(new A.aL(a0,a1),a1.j("I.E"))
l=g+i[0].length
i=d?d4:C.a1Q[e]
a4=A.dI(a3,!1,w)
a4.$flags=3
d7.push(new B.FV(h,g,l,k,f,a4,d4,d4,d4,D.d,d4,D.d,i))}a5=new B.dv0(d7,e0)
a6=A.a([],d6)
for(d6=y.c,x=A.ag(d7,0,d6),t=J.A(x.a),m=x.b,x=new A.S(t,m,A.w(x).j("S<1>")),i=y.m;x.k();){h=x.c
h=h>=0?new A.f(m+h,t.gp()):A.J(A.a9())
a7=h.a
a8=h.b
a9=B.fyX("")
h=a7-1
b0=a5.$2(h,a7)?B.eom(d7[h].a):d4
g=b0==null
if(g){switch(null){case"obj":d="Acc"
break
case"nsubj":d="Nom"
break
case"iobj":d="Dat"
break
case"vocative":d="Voc"
break
default:d=d4
break}b1=d}else b1=b0
b2=new B.dv5(a9,b1)
d=a8.f
b3=A.a(d.slice(0),A.P(d))
b4=A.a([],v)
if(b3.length!==0){d=a8.b
b5=D.b.cw(b3,new B.dv2(e3.h(0,d)))
if(b5>=0)b4.push("choice")
else{b5=0
if(e2.J(d))b4.push("edition")
else{for(b6=1;d=b3.length,b6<d;++b6)if(b2.$1(b3[b6])>b2.$1(b3[b5]))b5=b6
b7=b3[b5]
a0=!1
if(b1==null)if(b7.f==="words")if(d>1)d=b7.b==="adj"||b7.hN(d5)==="Part"
else d=a0
else d=a0
else d=a0
if(d){b8=A.a([],i)
for(d=[h,a7+1],a0=d.length,b9=0;b9<a0;++b9){b6=d[b9]
if(!(b6<a7?a5.$2(b6,a7):a5.$2(a7,b6)))continue
c0=d7[b6]
a1=c0.b
e3.h(0,a1)
a2=c0.f
if(e2.J(a1)){a1=A.P(a2)
c1=new A.bs(a2,0,1,a1.j("bs<1>"))
c1.cH(a2,0,1,a1.c)
c2=c1}else c2=a2
b8.push(c2)}j=B.ePH(b3,b8)
if(j!=null&&j!==b5){b4.push("noun.agreement")
b5=j}}d=!1
if(b1==null)if(b7.f==="words")if(b7.b==="noun"){d=a7+1
d=a5.$2(a7,d)&&a5.$2(d,a7+2)}if(d){c3=d7[a7+2]
d=c3.b
if(!e3.J(d)&&!e2.J(d)){j=B.ePF(b3,d7[a7+1].a,c3.f)
if(j!=null){b4.push("coordinated.case")
b5=j}}}if(b1!=null&&b3[b5].hN("Case")===b1)b4.push(!g?"preposition":"model.role")}}D.b.eS(b3,0,D.b.es(b3,b5))
b4.push(D.b.gA(b3).f)}c4=A.al(b3)
o.h(0,d4)
g=c4==null
if(!g)d=(c4.b==="adj"||c4.hN(d5)==="Part")&&c4.f!=="spelling"&&!e2.J(a8.b)
else d=!1
c5=d4
c6=d4
c3=d4
if(d){h=[h,a7+1]
d=h.length
c7=c3
c8=c6
c9=c5
b9=0
for(;;){if(!(b9<d)){c3=c7
c6=c8
c5=c9
break}A:{b6=h[b9]
if(!(b6<a7?a5.$2(b6,a7):a5.$2(a7,b6)))break A
c0=d7[b6]
a0=c0.f
a1=A.al(a0)
a1=(a1==null?d4:a1.b)!=="noun"
if(a1)break A
a1=A.al(a0)
if((a1==null?d4:a1.f)==="spelling")break A
a3=new A.H(a0,new B.dv3(e3.h(0,c0.b)),A.P(a0).j("H<1>"))
d0=B.dN2(c4,a3)
if(d0==null)break A
if(c7!=null)break
d1=c4.hN("Gender")
if(C.uJ.l(0,d1)){if(d1===d0||D.b.S(b3,new B.dv4(c4,a3,d0))){c7=b6
break A}c8="agreement"}c9="Gender="+d0
c7=b6}++b9}if(c5!=null)b4.push("possible.agreement")}h=a8.a
d2=B.fPJ(h)
g=(g?d4:c4.f)==="spelling"?"spelling":c6
d=c5==null?d4:c3
a4=A.dI(b4,!1,d8)
a4.$flags=3
a0=B.fov(d2)
d3=A.dI(b3,!1,w)
d3.$flags=3
a6.push(new B.FV(h,a8.b,a8.c,a8.d,a8.e,d3,c5,g,d,d2,a0,a4,a8.as))}return new B.bp7(e0,"la",e4,A.aU(a6,d6))},
fPJ(d){var x,w,v,u,t,s,r,q,p,o,n,m=B.elX(d),l=A.r("^[a-z]+$",!0,!1,!1,!1)
if(!l.b.test(m))return D.d
x=A.a([],y.n)
for(l=m.length,w=l>1,v=0;v<l;++v){u=m[v]
if(!A.aW("aeiouy",u,0))continue
if(v>0&&m[v-1]==="q"&&m[v]==="u")continue
u=!1
if(v===0)if(D.a.H(m,"i"))if(w){u=m[1]
u=A.aW("aeou",u,0)}if(u)continue
t=v+1
s=t<l&&C.k2M.l(0,D.a.M(m,v,v+2))
x.push(new A.f(v,v+(s?2:1)))
if(s)v=t}if(x.length===0)return D.d
r=A.a([],y.s)
for(q=0,v=1;v<x.length;++v,q=n){p=x[v].a
o=D.a.M(m,x[v-1].b,p)
l=A.r("(qu|[bcdfgpt][lr]|[cpt]h)$",!0,!1,!1,!1)
if(l.b.test(o))l=2
else l=o.length===0?0:1
n=p-l
r.push(D.a.M(d,q,n))}l=A.L(r,y.z)
l.push(D.a.a_(d,q))
return A.aU(l,y.N)},
ePN(d){var x,w
if(d.length===0)return"unknown"
x=d.toLowerCase()
w=A.r("[\u0101\u0113\u012b\u014d\u016b\u0233]|ae|au|oe",!0,!1,!1,!1)
if(w.b.test(x)||!D.a.l("aeiouyAEIOUY",x[x.length-1]))return"heavy"
return"unknown"},
fov(d){var x=d.length
if(x===0)return null
if(x<=2)return 0
x-=2
if(B.ePN(d[x])==="heavy")return x
return null},
FV:function FV(d,e,f,g,h,i,j,k,l,m,n,o,p){var _=this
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
_.z=n
_.Q=o
_.as=p},
b61:function b61(){},
b62:function b62(d,e){this.a=d
this.b=e},
b63:function b63(){},
bp7:function bp7(d,e,f,g){var _=this
_.a=d
_.b=e
_.c=f
_.d=g},
bp8:function bp8(){},
e2M:function e2M(){},
e2N:function e2N(){},
e2O:function e2O(d){this.a=d},
e2E:function e2E(){},
e2F:function e2F(d,e){this.a=d
this.b=e},
e2G:function e2G(){},
dB9:function dB9(){},
e2S:function e2S(){},
dx1:function dx1(){},
dv1:function dv1(d){this.a=d},
dv0:function dv0(d,e){this.a=d
this.b=e},
dv5:function dv5(d,e){this.a=d
this.b=e},
dv2:function dv2(d){this.a=d},
dv3:function dv3(d){this.a=d},
dv4:function dv4(d,e,f){this.a=d
this.b=e
this.c=f},
fOD(d){var x,w,v,u,t,s,r,q=E.a1k(D.a.n(d)),p=$.aoR()
p.aSq(q)
x=p.b.h(0,q)
if(x==null)return F.a27
p=A.T(y.p)
for(w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
for(t=$.aoR().aNW(u.a[0]),s=t.length,r=0;r<t.length;t.length===s||(0,A.k)(t),++r)p.u(0,E.eGD(u,t[r],""))}p=A.L(p,p.$ti.c)
return p}},C,E,F
J=c[1]
A=c[0]
D=c[2]
B=a.updateHolder(c[20],B)
C=c[178]
E=c[22]
F=c[179]
B.FV.prototype={
gb1g(){var x,w,v,u,t,s,r,q=this.f,p=A.al(q)
if(p==null)return D.d
if(p.f==="spelling"){q=new A.W(q,new B.b61(),A.P(q).j("W<1,b>")).cE(0)
q=A.L(q,A.w(q).c)
return q}if(this.w!=="agreement")return D.d
q=A.T(y.N)
x=B.fOD(p.a)
w=A.P(x).j("W<1,iO>")
x=A.L(new A.W(x,E.dQ_(),w),w.j("X.E"))
w=x.length
v=p.b
u=this.r
t=y.s
s=0
for(;s<x.length;x.length===w||(0,A.k)(x),++s){r=x[s]
if(r.b===v&&"Gender="+A.l(r.hN("Gender"))===u&&D.b.b5(A.a(["Case","Number","Degree","Tense","Voice","VerbForm"],t),new B.b62(p,r)))q.u(0,r.d)}q=A.L(q,q.$ti.c)
return q},
gbVN(){var x,w,v,u,t,s,r,q=A.bD([this.a],y.N)
for(x=this.f,w=x.length,v=y.s,u=0;u<w;++u){t=x[u]
s=A.a([t.a],v)
r=t.e
if(r.length!==0)s.push(r)
q.t(0,s)}q=A.L(q,q.$ti.c)
return q},
G(){var x,w,v,u=this,t=A.n(y.N,y.X)
t.i(0,"text",u.a)
t.i(0,"start",u.b)
t.i(0,"end",u.c)
t.i(0,"byteStart",u.d)
t.i(0,"byteEnd",u.e)
x=u.f
w=A.P(x).j("W<1,K<b,a_?>>")
w=A.L(new A.W(x,new B.b63(),w),w.j("X.E"))
t.i(0,"readings",w)
w=A.al(x)
t.i(0,"preferred",w==null?null:w.gf5())
t.i(0,"evidence",u.Q)
t.i(0,"ambiguous",x.length>1)
t.i(0,"headwords",u.gbVN())
x=u.r
if(x!=null)t.i(0,"agreement",x)
x=u.x
if(x!=null)t.i(0,"agreesWith",x)
x=u.w
w=x!=null
if(w)t.i(0,"issue",x)
if(w)t.i(0,"suggestions",u.gb1g())
x=u.y
w=x.length!==0
if(w){v=A.P(x).j("W<1,b>")
v=A.L(new A.W(x,B.fGN(),v),v.j("X.E"))
t.i(0,"weights",v)}if(w)t.i(0,"syllables",x)
x=u.z
if(x!=null)t.i(0,"stress",x)
return t}}
B.bp7.prototype={
G(){var x,w,v=A.n(y.N,y.X)
v.i(0,"version","0.2.1")
x=this.b
v.i(0,"language",x)
v.i(0,"text",this.a)
if(x==="la")v.i(0,"words","e958a5bbc17327884dacfcfe8ec5df789a30eaa4")
x=this.d
w=A.P(x).j("W<1,K<b,a_?>>")
x=A.L(new A.W(x,new B.bp8(),w),w.j("X.E"))
v.i(0,"tokens",x)
return v}}
var z=a.updateTypes(["K<b,a_?>(FV)","b(b)"])
B.b61.prototype={
$1(d){return d.d},
$S:507}
B.b62.prototype={
$1(d){return this.a.hN(d)==this.b.hN(d)},
$S:1}
B.b63.prototype={
$1(d){return d.G()},
$S:2232}
B.bp8.prototype={
$1(d){return d.G()},
$S:z+0}
B.e2M.prototype={
$1(d){return!D.a.H(d,"Gender=")},
$S:1}
B.e2N.prototype={
$1(d){return!D.a.H(d,"Gender=")},
$S:1}
B.e2O.prototype={
$1(d){var x
if(d!=="Degree=Pos")x=!(this.a.b==="pron"&&D.a.H(d,"PronType="))
else x=!1
return x},
$S:1}
B.e2E.prototype={
$1(d){return d.b==="noun"&&d.hN("Case")==="Acc"&&d.f!=="spelling"},
$S:193}
B.e2F.prototype={
$1(d){var x=this.a
return d.a===x.a&&d.b===x.b&&d.f===x.f&&d.c===this.b},
$S:193}
B.e2G.prototype={
$1(d){return C.k5P.l(0,d.b)},
$S:2234}
B.dB9.prototype={
$1(d){var x="\u0101\u0113\u012b\u014d\u016b\u0233\u0100\u0112\u012a\u014c\u016a\u0232"
return D.a.l(x,d)?"aeiouyAEIOUY"[D.a.aC(x,d)]:d},
$S:3}
B.e2S.prototype={
$1(d){return d.b!=="noun"||d.f==="spelling"},
$S:193}
B.dx1.prototype={
$1(d){return d.a},
$S:507}
B.dv1.prototype={
$0(){return B.fwt(this.a)},
$S:2235}
B.dv0.prototype={
$2(d,e){var x
if(d>=0){x=this.a
x=e<x.length&&e===d+1&&D.a.n(D.a.M(this.b,x[d].c,x[e].b)).length===0}else x=!1
return x},
$S:86}
B.dv5.prototype={
$1(d){var x=d.b===this.a?4:0,w=this.b
return x+(w!=null&&d.hN("Case")===w?2:0)},
$S:2236}
B.dv2.prototype={
$1(d){d.gf5()
return!1},
$S:193}
B.dv3.prototype={
$1(d){return!0},
$S:193}
B.dv4.prototype={
$1(d){var x
if(d.a===this.a.a){x=this.c
x=B.dN2(d,this.b)===x&&A.bD([null,"Com",x],y.T).l(0,d.hN("Gender"))}else x=!1
return x},
$S:193};(function installTearOffs(){var x=a._static_1
x(B,"fGN","ePN",1)})();(function inheritance(){var x=a.inheritMany,w=a.inherit
x(A.a_,[B.FV,B.bp7])
x(A.iF,[B.b61,B.b62,B.b63,B.bp8,B.e2M,B.e2N,B.e2O,B.e2E,B.e2F,B.e2G,B.dB9,B.e2S,B.dx1,B.dv5,B.dv2,B.dv3,B.dv4])
w(B.dv1,A.la)
w(B.dv0,A.lb)})()
var y=(function rtii(){var x=A.ai
return{c:x("FV"),M:x("a5<b>"),j:x("z<FV>"),m:x("z<I<iO>>"),q:x("z<iO>"),n:x("z<+(e,e)>"),s:x("z<b>"),t:x("z<e>"),v:x("v<iO>"),P:x("K<b,@>"),i:x("W<iO,b>"),e:x("W<b,b>"),F:x("iO"),D:x("+(e,e,b)"),p:x("+citation,features,form,lemma,pos(b,b,b,b,b)"),d:x("jH"),N:x("b"),U:x("H<b>"),B:x("b7<b>"),z:x("@"),S:x("e"),X:x("a_?"),_:x("+evidence,head,relation(b,e?,b)?"),T:x("b?")}})();(function constants(){var x=a.makeConstList
C.aPV=new A.ad("Invalid token span",null,null)
C.cx6=x(["ae","oe"],y.s)
C.cAX=x(["c"],y.s)
C.cCD=x(["ci"],y.s)
C.cGs=x(["e"],y.s)
C.a1Q=x([],A.ai("z<K<b,@>>"))
C.cTb=x(["i"],y.s)
C.d1y=x(["m"],y.s)
C.dlY=x(["ti"],y.s)
C.doe=x(["um"],y.s)
C.dv7=x(["y"],y.s)
C.f8D=new A.c(D.al,[],A.ai("c<e,iO>"))
C.fK2={ae:0,au:1,oe:2}
C.k2M=new A.a5(C.fK2,3,y.M)
C.fGo={ab:0,a:1,cum:2,de:3,ex:4,e:5,pro:6,sine:7}
C.k3F=new A.a5(C.fGo,8,y.M)
C.fGL={apud:0,ante:1,ad:2,contra:3,inter:4,per:5,post:6,propter:7}
C.k4f=new A.a5(C.fGL,8,y.M)
C.fN7={Fem:0,Masc:1,Neut:2}
C.uJ=new A.a5(C.fN7,3,y.M)
C.fDk={noun:0,name:1,pron:2}
C.k5P=new A.a5(C.fDk,3,y.M)
C.fuC={et:0,atque:1,ac:2,aut:3,vel:4,uel:5}
C.apq=new A.a5(C.fuC,6,y.M)})();(function lazyInitializers(){var x=a.lazyFinal
x($,"hg2","f8r",()=>A.r("[\\p{Script=Latin}][\\p{Script=Latin}\\p{M}]*",!0,!1,!1,!0))
x($,"hfl","f7S",()=>A.r("[ct]i(?=[aeou])|ae|oe|e|y|i|n(?=[pb])|ch|gi(?=[aeou])|u$",!0,!1,!1,!1))})()};
(a=>{a["KUZXTHvws1xi4d+hTKIQ82G00Wc="]=a.current})($__dart_deferred_initializers__);
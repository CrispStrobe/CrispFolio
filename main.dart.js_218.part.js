((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,D,B={
fDY(d){return B.fuy(d,null,C.f2T,D.pw,null)},
fO_(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i=d.hL("Gender")
if(i!=null&&i!=="Com")return D.e
if(d.hL("Case")==null||d.hL("Number")==null)return D.e
x=y.s
w=y.U
v=w.j("I.E")
u=A.cb(new A.H(A.a(d.c.split("|"),x),new B.e1T(),w),v)
t=y.N
s=A.T(t)
for(r=e.length,q=d.a,p=d.b,o=i==="Com",n=0;n<e.length;e.length===r||(0,A.k)(e),++n){m=e[n]
if(m.a!==q||m.b!==p)continue
l=m.hL("Gender")
k=!0
if(l!=null)if(C.uI.l(0,l))k=o&&l==="Neut"
if(k)continue
k=A.a(m.c.split("|"),x)
j=A.hY(v)
j.t(0,new A.H(k,new B.e1U(),w))
if(!j.n1(u))continue
if(j.iw(u).S(0,new B.e1V(d)))continue
s.u(0,l)}return A.aV(new A.H(C.uI,s.geh(s),A.w(C.uI).j("H<1>")),t)},
eOy(d,e,f){var x,w
if(d.length<2||!C.ap8.l(0,e.toLowerCase()))return null
x=D.b.gA(d)
if(x.b!=="noun"||x.hL("Gender")!=="Neut"||x.hL("Case")!=="Nom"||x.f==="spelling"||f.length===0||!D.b.b4(f,new B.e1L()))return null
w=D.b.cw(d,new B.e1M(x,D.a.cs(x.c,"Case=Nom","Case=Acc")))
return w<0?null:w},
fNY(a4,a5){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0=null,a1="Person",a2="Number",a3=a4.length
if(a3!==a5.length)throw A.t(A.c7("Expected one separator per reading",a0))
x=A.aE(a3,a0,!1,y._)
w=new B.e1N()
for(a3=y.t,v=A.r("[.,;:!?\u2026\\n]",!0,!1,!1,!1).b,u=0;u<a4.length;u=t){t=u+1
for(;;){if(t<a4.length){s=a5[t-1]
s=!v.test(s)}else s=!1
if(!s)break;++t}r=A.a([],a3)
q=A.a([],a3)
p=A.a([],a3)
o=A.a([],a3)
for(s=u+2,n=u;n<t;++n){m=a4[n]
if(m==null||m.f==="spelling")continue
l=m.hL("VerbForm")
if(m.b==="verb")if(l!=="Fin")k=l==null&&m.hL(a1)!=null&&m.hL("Mood")!=null
else k=!0
else k=!1
if(k)r.push(n)
if(!w.$1(m))continue
j=m.hL("Case")
if(n>u){k=a4[n-1]
k=(k==null?a0:k.b)==="prep"}else k=!1
if(k){if(j==="Acc"||j==="Abl"){x[n-1]=new A.Bf("preposition",n,"case")
o.push(n)}continue}k=j==="Acc"
i=!1
if(k)if(n>=s){h=a4[n-1]
if((h==null?a0:h.b)==="conj")if(C.ap8.l(0,h.a.toLowerCase())){h=n-2
if(D.b.l(p,h)||D.b.l(o,h)){i=a4[h]
i=(i==null?a0:i.hL("Case"))==="Acc"}}}if(i){x[n-1]=new A.Bf("coordination",n,"cc")
x[n]=new A.Bf("coordinated-case",n-2,"conj")
continue}if(j==="Nom")q.push(n)
if(k)p.push(n)}if(r.length===1){g=D.b.gaw(r)
f=a4[g]
s=f.a
if(s!=="sum"&&s!=="esse"){x[g]=new A.Bf("single-finite",a0,"root")
for(s=o.length,e=0;e<s;++e)x[o[e]]=new A.Bf("governed-case",g,"obl")
if(q.length===1){d=D.b.gaw(q)
s=a4[d]
s.toString
k=!1
if(f.hL(a2)!=null)if(s.hL(a2)==f.hL(a2)){s=s.hL(a1)
if(s==null)s="3"
s=s===f.hL(a1)}else s=k
else s=k
if(s)x[d]=new A.Bf("agreement",g,"nsubj")}if(p.length===1&&f.hL("Voice")==="Act")x[D.b.gaw(p)]=new A.Bf("accusative",g,"obj")}}}return x},
ekZ(d){return new A.W(A.a(d.split(""),y.s),new B.dAa(),y.e).bP(0).toLowerCase()},
enl(d){var x=B.ekZ(d)
if(C.jZc.l(0,x))return"Acc"
if(C.jYC.l(0,x))return"Abl"
return null},
dM3(d,e){var x,w,v,u,t,s=null
if(d.b!=="adj"&&d.hL("VerbForm")!=="Part")return s
x=d.hL("Case")
w=d.hL("Number")
if(x==null||w==null)return s
v=A.T(y.T)
for(u=J.A(e);u.k();){t=u.gp()
if(t.b==="noun"&&t.hL("Number")===w&&t.hL("Case")===x)v.u(0,t.hL("Gender"))}if(v.a!==1||!C.uI.l(0,v.gaw(0)))return s
if(d.hL("Gender")==="Com"&&v.gaw(0)==="Neut")return s
return v.gaw(0)},
eOA(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i="VerbForm"
if(d.length<2)return null
x=D.b.gA(d)
w=x.b
if(w!=="adj"&&x.hL(i)!=="Part")return null
v=A.T(y.S)
for(u=e.length,t=y.F,s=x.a,r=y.T,q=0;q<e.length;e.length===u||(0,A.k)(e),++q){p=e[q]
o=J.aa(p)
if(o.gX(p)||o.S(p,new B.e1Z()))continue
for(o=A.af(d,0,t),n=J.A(o.a),m=o.b,o=new A.S(n,m,A.w(o).j("S<1>"));o.k();){l=o.c
l=l>=0?new A.f(m+l,n.gp()):A.J(A.a9())
k=l.b
if(k.a!==s||k.b!==w||k.hL(i)!=x.hL(i))continue
j=B.dM3(k,p)
if(j!=null&&A.bD([j,"Com",null],r).l(0,k.hL("Gender")))v.u(0,l.a)}}return A.n9(v)},
enN(d){return new A.b6(B.fOb(d),y.B)},
fOb(d){return function(){var x=d
var w=0,v=2,u=[],t,s,r,q,p,o,n,m,l,k,j,i,h,g
return function $async$enN(e,f,a0){if(f===1){u.push(a0)
w=v}for(;;)switch(w){case 0:if(x!==x.toLowerCase()){w=1
break}t=B.ekZ(x)
s=t.length
r=!0
if(s>=5)if(s<=48){r=A.r("^[a-z]+$",!0,!1,!1,!1)
r=!r.b.test(t)}if(r){w=1
break}r=$.f6D().aM(0,t),r=new A.bU(r.a,r.b,r.c),q=y.d
case 3:if(!r.k()){w=4
break}p=r.d
o=(p==null?q.a(p):p).b
n=o[0]
A:{if("e"===n){m=C.cst
break A}if("ti"===n){m=C.cxS
break A}if("ci"===n){m=C.dgq
break A}if("y"===n||"gi"===n){m=C.cO9
break A}if("i"===n){m=C.dps
break A}if("n"===n){m=C.cXh
break A}if("ch"===n){m=C.cwc
break A}if("u"===n){m=C.diF
break A}m=C.cBC
break A}l=m.length,k=o.index,j=0
case 5:if(!(j<l)){w=7
break}i=m[j]
h=o[0].length
g=A.eZ(k,k+h,s,null,null)
w=8
return e.b=t.substring(0,k)+i+t.substring(g),1
case 8:case 6:++j
w=5
break
case 7:w=3
break
case 4:r=A.r("[aeiou]([bcdfgpt])(?=[lr])",!0,!1,!1,!1).aM(0,t),r=new A.bU(r.a,r.b,r.c)
case 9:if(!r.k()){w=10
break}p=r.d
o=(p==null?q.a(p):p).b
m=o.index+o[0].length
o=o[1]
o.toString
g=A.eZ(m,m,s,null,null)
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
fv7(d){var x,w,v,u,t,s,r=E.ed3(d)
if(r.length!==0){x=A.P(r).j("W<1,iM>")
x=A.M(new A.W(r,E.dP0(),x),x.j("Y.E"))
return x}x=y.q
w=A.a([],x)
for(v=B.enN(d),v=new A.aQ(v.a(),v.$ti.j("aQ<1>"));v.k();)for(u=E.ed3(v.b),t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s)w.push(E.ey5(u[s],"spelling"))
if(new A.W(w,new B.dw2(),y.i).cE(0).a!==1)return A.a([],x)
return A.au(w,0,A.aO(8,"count",y.S),y.F).b7(0)},
fxA(d){var x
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
fuy(e0,e1,e2,e3,e4){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4=null,d5="VerbForm",d6=y.j,d7=A.a([],d6),d8=y.S,d9=A.n(y.D,d8)
for(x=A.af(C.a1z,0,y.P),w=J.A(x.a),v=x.b,x=new A.S(w,v,A.w(x).j("S<1>")),u=0;x.k();u=q){t=x.c
t=t>=0?new A.f(v+t,w.gp()):A.J(A.a9())
s=t.b
r=s.h(0,"start")
q=s.h(0,"end")
p=s.h(0,"text")
if(!A.c8(r)||!A.c8(q)||typeof p!="string"||r<u||r>=q)throw A.t(C.aMZ)
d9.i(0,new A.m(r,q,p),t.a)}o=A.n(d8,d8)
d8=y.N
n=A.n(d8,y.v)
for(x=$.f7c().aM(0,e0),x=new A.bU(x.a,x.b,x.c),w=y.F,v=y.s,t=y.e,m=y.d,l=0,k=0;x.k();k=f){j=x.d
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
for(a1=J.A(n.ak(h,new B.du6(h)));a1.k();){a2=a1.gp()
a0.i(0,new A.W(A.a([a2.f,a2.a,a2.b,a2.c,a2.d,a2.e],v),A.dRC(),t).v(0,"/"),a2)}a1=a0.$ti.j("aK<2>")
a3=A.M(new A.aK(a0,a1),a1.j("I.E"))
l=g+i[0].length
i=d?d4:C.a1z[e]
a4=A.dH(a3,!1,w)
a4.$flags=3
d7.push(new B.FN(h,g,l,k,f,a4,d4,d4,d4,D.e,d4,D.e,i))}a5=new B.du5(d7,e0)
a6=A.a([],d6)
for(d6=y.c,x=A.af(d7,0,d6),t=J.A(x.a),m=x.b,x=new A.S(t,m,A.w(x).j("S<1>")),i=y.m;x.k();){h=x.c
h=h>=0?new A.f(m+h,t.gp()):A.J(A.a9())
a7=h.a
a8=h.b
a9=B.fxA("")
h=a7-1
b0=a5.$2(h,a7)?B.enl(d7[h].a):d4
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
b2=new B.dua(a9,b1)
d=a8.f
b3=A.a(d.slice(0),A.P(d))
b4=A.a([],v)
if(b3.length!==0){d=a8.b
b5=D.b.cw(b3,new B.du7(e3.h(0,d)))
if(b5>=0)b4.push("choice")
else{b5=0
if(e2.J(d))b4.push("edition")
else{for(b6=1;d=b3.length,b6<d;++b6)if(b2.$1(b3[b6])>b2.$1(b3[b5]))b5=b6
b7=b3[b5]
a0=!1
if(b1==null)if(b7.f==="words")if(d>1)d=b7.b==="adj"||b7.hL(d5)==="Part"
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
c1.cG(a2,0,1,a1.c)
c2=c1}else c2=a2
b8.push(c2)}j=B.eOA(b3,b8)
if(j!=null&&j!==b5){b4.push("noun.agreement")
b5=j}}d=!1
if(b1==null)if(b7.f==="words")if(b7.b==="noun"){d=a7+1
d=a5.$2(a7,d)&&a5.$2(d,a7+2)}if(d){c3=d7[a7+2]
d=c3.b
if(!e3.J(d)&&!e2.J(d)){j=B.eOy(b3,d7[a7+1].a,c3.f)
if(j!=null){b4.push("coordinated.case")
b5=j}}}if(b1!=null&&b3[b5].hL("Case")===b1)b4.push(!g?"preposition":"model.role")}}D.b.eR(b3,0,D.b.er(b3,b5))
b4.push(D.b.gA(b3).f)}c4=A.al(b3)
o.h(0,d4)
g=c4==null
if(!g)d=(c4.b==="adj"||c4.hL(d5)==="Part")&&c4.f!=="spelling"&&!e2.J(a8.b)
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
a3=new A.H(a0,new B.du8(e3.h(0,c0.b)),A.P(a0).j("H<1>"))
d0=B.dM3(c4,a3)
if(d0==null)break A
if(c7!=null)break
d1=c4.hL("Gender")
if(C.uI.l(0,d1)){if(d1===d0||D.b.S(b3,new B.du9(c4,a3,d0))){c7=b6
break A}c8="agreement"}c9="Gender="+d0
c7=b6}++b9}if(c5!=null)b4.push("possible.agreement")}h=a8.a
d2=B.fOe(h)
g=(g?d4:c4.f)==="spelling"?"spelling":c6
d=c5==null?d4:c3
a4=A.dH(b4,!1,d8)
a4.$flags=3
a0=B.fnb(d2)
d3=A.dH(b3,!1,w)
d3.$flags=3
a6.push(new B.FN(h,a8.b,a8.c,a8.d,a8.e,d3,c5,g,d,d2,a0,a4,a8.as))}return new B.boB(e0,"la",e4,A.aV(a6,d6))},
fOe(d){var x,w,v,u,t,s,r,q,p,o,n,m=B.ekZ(d),l=A.r("^[a-z]+$",!0,!1,!1,!1)
if(!l.b.test(m))return D.e
x=A.a([],y.n)
for(l=m.length,w=l>1,v=0;v<l;++v){u=m[v]
if(!A.aX("aeiouy",u,0))continue
if(v>0&&m[v-1]==="q"&&m[v]==="u")continue
u=!1
if(v===0)if(D.a.H(m,"i"))if(w){u=m[1]
u=A.aX("aeou",u,0)}if(u)continue
t=v+1
s=t<l&&C.jXJ.l(0,D.a.M(m,v,v+2))
x.push(new A.f(v,v+(s?2:1)))
if(s)v=t}if(x.length===0)return D.e
r=A.a([],y.s)
for(q=0,v=1;v<x.length;++v,q=n){p=x[v].a
o=D.a.M(m,x[v-1].b,p)
l=A.r("(qu|[bcdfgpt][lr]|[cpt]h)$",!0,!1,!1,!1)
if(l.b.test(o))l=2
else l=o.length===0?0:1
n=p-l
r.push(D.a.M(d,q,n))}l=A.M(r,y.z)
l.push(D.a.a_(d,q))
return A.aV(l,y.N)},
eOG(d){var x,w
if(d.length===0)return"unknown"
x=d.toLowerCase()
w=A.r("[\u0101\u0113\u012b\u014d\u016b\u0233]|ae|au|oe",!0,!1,!1,!1)
if(w.b.test(x)||!D.a.l("aeiouyAEIOUY",x[x.length-1]))return"heavy"
return"unknown"},
fnb(d){var x=d.length
if(x===0)return null
if(x<=2)return 0
x-=2
if(B.eOG(d[x])==="heavy")return x
return null},
FN:function FN(d,e,f,g,h,i,j,k,l,m,n,o,p){var _=this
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
b5K:function b5K(){},
b5L:function b5L(d,e){this.a=d
this.b=e},
b5M:function b5M(){},
boB:function boB(d,e,f,g){var _=this
_.a=d
_.b=e
_.c=f
_.d=g},
boC:function boC(){},
e1T:function e1T(){},
e1U:function e1U(){},
e1V:function e1V(d){this.a=d},
e1L:function e1L(){},
e1M:function e1M(d,e){this.a=d
this.b=e},
e1N:function e1N(){},
dAa:function dAa(){},
e1Z:function e1Z(){},
dw2:function dw2(){},
du6:function du6(d){this.a=d},
du5:function du5(d,e){this.a=d
this.b=e},
dua:function dua(d,e){this.a=d
this.b=e},
du7:function du7(d){this.a=d},
du8:function du8(d){this.a=d},
du9:function du9(d,e,f){this.a=d
this.b=e
this.c=f},
fN8(d){var x,w,v,u,t,s,r,q=E.a1c(D.a.n(d)),p=$.aoJ()
p.aS9(q)
x=p.b.h(0,q)
if(x==null)return F.a1S
p=A.T(y.p)
for(w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
for(t=$.aoJ().aNF(u.a[0]),s=t.length,r=0;r<t.length;t.length===s||(0,A.k)(t),++r)p.u(0,E.eFB(u,t[r],""))}p=A.M(p,p.$ti.c)
return p}},C,E,F
J=c[1]
A=c[0]
D=c[2]
B=a.updateHolder(c[20],B)
C=c[178]
E=c[22]
F=c[179]
B.FN.prototype={
gb10(){var x,w,v,u,t,s,r,q=this.f,p=A.al(q)
if(p==null)return D.e
if(p.f==="spelling"){q=new A.W(q,new B.b5K(),A.P(q).j("W<1,b>")).cE(0)
q=A.M(q,A.w(q).c)
return q}if(this.w!=="agreement")return D.e
q=A.T(y.N)
x=B.fN8(p.a)
w=A.P(x).j("W<1,iM>")
x=A.M(new A.W(x,E.dP0(),w),w.j("Y.E"))
w=x.length
v=p.b
u=this.r
t=y.s
s=0
for(;s<x.length;x.length===w||(0,A.k)(x),++s){r=x[s]
if(r.b===v&&"Gender="+A.l(r.hL("Gender"))===u&&D.b.b4(A.a(["Case","Number","Degree","Tense","Voice","VerbForm"],t),new B.b5L(p,r)))q.u(0,r.d)}q=A.M(q,q.$ti.c)
return q},
gbVo(){var x,w,v,u,t,s,r,q=A.bD([this.a],y.N)
for(x=this.f,w=x.length,v=y.s,u=0;u<w;++u){t=x[u]
s=A.a([t.a],v)
r=t.e
if(r.length!==0)s.push(r)
q.t(0,s)}q=A.M(q,q.$ti.c)
return q},
G(){var x,w,v,u=this,t=A.n(y.N,y.X)
t.i(0,"text",u.a)
t.i(0,"start",u.b)
t.i(0,"end",u.c)
t.i(0,"byteStart",u.d)
t.i(0,"byteEnd",u.e)
x=u.f
w=A.P(x).j("W<1,K<b,a_?>>")
w=A.M(new A.W(x,new B.b5M(),w),w.j("Y.E"))
t.i(0,"readings",w)
w=A.al(x)
t.i(0,"preferred",w==null?null:w.gf5())
t.i(0,"evidence",u.Q)
t.i(0,"ambiguous",x.length>1)
t.i(0,"headwords",u.gbVo())
x=u.r
if(x!=null)t.i(0,"agreement",x)
x=u.x
if(x!=null)t.i(0,"agreesWith",x)
x=u.w
w=x!=null
if(w)t.i(0,"issue",x)
if(w)t.i(0,"suggestions",u.gb10())
x=u.y
w=x.length!==0
if(w){v=A.P(x).j("W<1,b>")
v=A.M(new A.W(x,B.fFn(),v),v.j("Y.E"))
t.i(0,"weights",v)}if(w)t.i(0,"syllables",x)
x=u.z
if(x!=null)t.i(0,"stress",x)
return t}}
B.boB.prototype={
G(){var x,w,v=A.n(y.N,y.X)
v.i(0,"version","0.2.1")
x=this.b
v.i(0,"language",x)
v.i(0,"text",this.a)
if(x==="la")v.i(0,"words","e958a5bbc17327884dacfcfe8ec5df789a30eaa4")
x=this.d
w=A.P(x).j("W<1,K<b,a_?>>")
x=A.M(new A.W(x,new B.boC(),w),w.j("Y.E"))
v.i(0,"tokens",x)
return v}}
var z=a.updateTypes(["K<b,a_?>(FN)","b(b)"])
B.b5K.prototype={
$1(d){return d.d},
$S:730}
B.b5L.prototype={
$1(d){return this.a.hL(d)==this.b.hL(d)},
$S:1}
B.b5M.prototype={
$1(d){return d.G()},
$S:2230}
B.boC.prototype={
$1(d){return d.G()},
$S:z+0}
B.e1T.prototype={
$1(d){return!D.a.H(d,"Gender=")},
$S:1}
B.e1U.prototype={
$1(d){return!D.a.H(d,"Gender=")},
$S:1}
B.e1V.prototype={
$1(d){var x
if(d!=="Degree=Pos")x=!(this.a.b==="pron"&&D.a.H(d,"PronType="))
else x=!1
return x},
$S:1}
B.e1L.prototype={
$1(d){return d.b==="noun"&&d.hL("Case")==="Acc"&&d.f!=="spelling"},
$S:196}
B.e1M.prototype={
$1(d){var x=this.a
return d.a===x.a&&d.b===x.b&&d.f===x.f&&d.c===this.b},
$S:196}
B.e1N.prototype={
$1(d){return C.k_N.l(0,d.b)},
$S:2232}
B.dAa.prototype={
$1(d){var x="\u0101\u0113\u012b\u014d\u016b\u0233\u0100\u0112\u012a\u014c\u016a\u0232"
return D.a.l(x,d)?"aeiouyAEIOUY"[D.a.aD(x,d)]:d},
$S:3}
B.e1Z.prototype={
$1(d){return d.b!=="noun"||d.f==="spelling"},
$S:196}
B.dw2.prototype={
$1(d){return d.a},
$S:730}
B.du6.prototype={
$0(){return B.fv7(this.a)},
$S:2233}
B.du5.prototype={
$2(d,e){var x
if(d>=0){x=this.a
x=e<x.length&&e===d+1&&D.a.n(D.a.M(this.b,x[d].c,x[e].b)).length===0}else x=!1
return x},
$S:88}
B.dua.prototype={
$1(d){var x=d.b===this.a?4:0,w=this.b
return x+(w!=null&&d.hL("Case")===w?2:0)},
$S:2234}
B.du7.prototype={
$1(d){d.gf5()
return!1},
$S:196}
B.du8.prototype={
$1(d){return!0},
$S:196}
B.du9.prototype={
$1(d){var x
if(d.a===this.a.a){x=this.c
x=B.dM3(d,this.b)===x&&A.bD([null,"Com",x],y.T).l(0,d.hL("Gender"))}else x=!1
return x},
$S:196};(function installTearOffs(){var x=a._static_1
x(B,"fFn","eOG",1)})();(function inheritance(){var x=a.inheritMany,w=a.inherit
x(A.a_,[B.FN,B.boB])
x(A.iD,[B.b5K,B.b5L,B.b5M,B.boC,B.e1T,B.e1U,B.e1V,B.e1L,B.e1M,B.e1N,B.dAa,B.e1Z,B.dw2,B.dua,B.du7,B.du8,B.du9])
w(B.du6,A.l8)
w(B.du5,A.l9)})()
var y=(function rtii(){var x=A.ai
return{c:x("FN"),M:x("a5<b>"),j:x("z<FN>"),m:x("z<I<iM>>"),q:x("z<iM>"),n:x("z<+(e,e)>"),s:x("z<b>"),t:x("z<e>"),v:x("v<iM>"),P:x("K<b,@>"),i:x("W<iM,b>"),e:x("W<b,b>"),F:x("iM"),D:x("+(e,e,b)"),p:x("+citation,features,form,lemma,pos(b,b,b,b,b)"),d:x("jE"),N:x("b"),U:x("H<b>"),B:x("b6<b>"),z:x("@"),S:x("e"),X:x("a_?"),_:x("+evidence,head,relation(b,e?,b)?"),T:x("b?")}})();(function constants(){var x=a.makeConstList
C.aMZ=new A.ad("Invalid token span",null,null)
C.cst=x(["ae","oe"],y.s)
C.cwc=x(["c"],y.s)
C.cxS=x(["ci"],y.s)
C.cBC=x(["e"],y.s)
C.a1z=x([],A.ai("z<K<b,@>>"))
C.cO9=x(["i"],y.s)
C.cXh=x(["m"],y.s)
C.dgq=x(["ti"],y.s)
C.diF=x(["um"],y.s)
C.dps=x(["y"],y.s)
C.f2T=new A.c(D.al,[],A.ai("c<e,iM>"))
C.fEh={ae:0,au:1,oe:2}
C.jXJ=new A.a5(C.fEh,3,y.M)
C.fAD={ab:0,a:1,cum:2,de:3,ex:4,e:5,pro:6,sine:7}
C.jYC=new A.a5(C.fAD,8,y.M)
C.fB_={apud:0,ante:1,ad:2,contra:3,inter:4,per:5,post:6,propter:7}
C.jZc=new A.a5(C.fB_,8,y.M)
C.fHm={Fem:0,Masc:1,Neut:2}
C.uI=new A.a5(C.fHm,3,y.M)
C.fxy={noun:0,name:1,pron:2}
C.k_N=new A.a5(C.fxy,3,y.M)
C.foS={et:0,atque:1,ac:2,aut:3,vel:4,uel:5}
C.ap8=new A.a5(C.foS,6,y.M)})();(function lazyInitializers(){var x=a.lazyFinal
x($,"her","f7c",()=>A.r("[\\p{Script=Latin}][\\p{Script=Latin}\\p{M}]*",!0,!1,!1,!0))
x($,"hdK","f6D",()=>A.r("[ct]i(?=[aeou])|ae|oe|e|y|i|n(?=[pb])|ch|gi(?=[aeou])|u$",!0,!1,!1,!1))})()};
(a=>{a["X7ghDGLElnqoLjl6OYDrSsparI0="]=a.current})($__dart_deferred_initializers__);
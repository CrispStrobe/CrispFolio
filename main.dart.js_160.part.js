((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,C,B={
a4k(e6,e7,e8,e9){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3=null,e4=A.my(e6,e7),e5=A.a([],y.D)
for(x=e4.b,w=x.d,v=w.length,u=y.N,t=y.X,s=y.t,r=y.d,q=x.b,p=0;p<v;++p){o=w[p]
n=e4.a4x(o)
if(n===0)continue
if(o===q){m=A.a([],r)
l=0
for(;;){if(!(l<n&&m.length<e8))break
m.push(A.R(["id",l,"ref",e4.r2(l),"text",e4.Gm(l),"features",e4.a4y(l)],u,t));++l}e5.push(new B.a85(o,n,1,1,1,0,m))
continue}k=A.a([],s)
m=A.a([],r)
for(j=e4.BR(o),j=new A.aQ(j.a(),j.$ti.j("aQ<1>")),i=e3,h=0,g=0;j.k();){f=j.b
e=e4.xb(f)
if(i==null||e<i)i=e
if(e>h)h=e
if(!e4.tx(f))++g
if(k.length<4096)k.push(e)
if(m.length<e8){d=e4.Gm(f)
a0=A.n(u,t)
a0.i(0,"id",f)
a0.i(0,"ref",e4.r2(f))
a0.i(0,"slots",e)
if(!e4.tx(f))a0.i(0,"discontinuous",!0)
a0.i(0,"text",d.length>120?C.a.M(d,0,120)+"\u2026":d)
a0.i(0,"features",e4.a4y(f))
m.push(a0)}}C.b.az(k)
j=k.length
a1=j===0?0:k[j/2|0]
e5.push(new B.a85(o,n,i==null?0:i,a1,h,g,m))}t=y.s
s=A.a([],t)
for(p=0;p<v;++p){o=w[p]
if(o!==q&&e4.a4x(o)>0)s.push(o)}a2=A.a([],y.v)
for(a3=0;a3<s.length;a3=a4)for(a4=a3+1,a5=a4;a5<s.length;++a5){a6=s[a3]
a7=s[a5]
w=e4.BR(a6)
w=A.fY(w,2000,w.$ti.j("I.E"))
a8=A.M(w,A.w(w).j("I.E"))
for(w=a8.length,a9=0,b0=0,b1=0,b2=0,p=0;p<a8.length;a8.length===w||(0,A.k)(a8),++p){b3=a8[p]
for(v=e4.Uf(b3,a7),r=v.length,b4=0;b4<v.length;v.length===r||(0,A.k)(v),++b4){b5=v[b4]
if(e4.aoS(b3,b5))++b2
else if(e4.t9(b3,b5))++a9
else if(e4.t9(b5,b3))++b0
else ++b1}}if(b1>0)b6="overlaps_crossing"
else{w=a9>0
if(w&&b0===0)b6="nests"
else{v=b0>0
if(v&&a9===0)w="nested_in"
else if(b2>0&&a9===0&&b0===0)w="identical"
else w=w&&v?"mutually_nested":"disjoint"
b6=w}}a2.push(new B.GQ(a6,a7,b6,a9,b0,b1))}w=y.H
b7=A.a([],w)
for(v=e4.gqZ(),s=v.length,r=y.q,j=x.c,f=j>0,a0=y.S,b8=e6.a,b9=b8.a,p=0;p<s;++p){c0=v[p]
c1=e4.alC(c0)
c2=e4.bT3(c0)
c3=c2.gcQ()
c4=c3.bo(c3,0,new B.bcB(),a0)
c3=c1==null
if(!c3&&c1.x>0)c5=c1.x
else c5=f?j:1
c6=c2.gah()
c7=c6.b7(c6)
C.b.a3(c7,new B.bcC())
c6=A.a([],r)
c8=A.P(c7)
c9=c8.j("bs<1>")
d0=new A.bs(c7,0,e9,c9)
d0.cG(c7,0,e9,c8.c)
d0=new A.N(d0,d0.gq(0),c9.j("N<Y.E>"))
c9=c9.j("Y.E")
while(d0.k()){d1=d0.d
if(d1==null)d1=c9.a(d1)
d2=d1.a
c6.push(new A.ain(d1.b,B.emf(c0,d2),d2))}if(c7.length>e9){c9=A.a([],t)
c8=c8.j("bV<1>")
d0=new A.bV(c7,c8)
d1=c8.j("bs<Y.E>")
d2=new A.bs(d0,0,3,d1)
d2.cG(d0,0,3,c8.j("Y.E"))
d2=new A.N(d2,d2.gq(0),d1.j("N<Y.E>"))
d1=d1.j("Y.E")
while(d2.k()){c8=d2.d
c9.push((c8==null?d1.a(c8):c8).a)}d3=c9}else d3=C.e
c8=c3?e3:c1.e
c8=c8===!0?"token_layer":"node_feature"
c9=c3?e3:c1.b
if(c9==null)c9="str"
d0=C.i.a7(c4/c5,0,1)
d1=c2.gq(c2)
d2=c3?e3:c1.f
if(d2==null)d2=B.eFU(c0)
c3=c3?e3:c1.r
b7.push(new B.MK(c0,c8,c9,c4,d0,d1,c6,d3,d2,c3==null?b9:c3))}d4=A.a([],w)
for(w=e4.gti(),v=w.length,t=j===0,s=x.as,p=0;p<v;++p){c0=w[p]
f=s.h(0,c0)
c1=f==null?e3:f.a
f=s.h(0,c0)
d5=f==null?e3:f.c.length
if(d5==null)d5=0
d6=A.n(u,a0)
for(d7=0,d8=0;d8<j;++d8){d9=e4.yC(c0,d8)
f=d9.length
if(f===0)continue;++d7
for(b4=0;b4<d9.length;d9.length===f||(0,A.k)(d9),++b4){e0=d9[b4].c
if(e0==null)e0="(unlabeled)"
c3=d6.h(0,e0)
d6.i(0,e0,(c3==null?0:c3)+1)}}f=d6.$ti.j("a6<1,2>")
c7=A.M(new A.a6(d6,f),f.j("I.E"))
C.b.a3(c7,new B.bcD())
f=c1==null
c3=f?e3:c1.d
c3=c3===!0?"str":"none"
c6=t?0:C.i.a7(d7/j,0,1)
c8=f?e3:c1.d
c8=c8===!0?d6.a:0
c9=A.a([],r)
d0=A.P(c7)
d1=d0.j("bs<1>")
d2=new A.bs(c7,0,e9,d1)
d2.cG(c7,0,e9,d0.c)
d2=new A.N(d2,d2.gq(0),d1.j("N<Y.E>"))
d1=d1.j("Y.E")
while(d2.k()){d0=d2.d
if(d0==null)d0=d1.a(d0)
e1=d0.a
c9.push(new A.ain(d0.b,B.emf(c0,e1),e1))}d0=f?e3:c1.f
if(d0==null)d0=B.eFU(c0)
f=f?e3:c1.r
d4.push(new B.MK(c0,"edge_feature",c3,d5,c6,c8,c9,C.e,d0,f==null?b9:f))}e2=B.f9t(e4,a2,b7,d4)
return new B.bcA(b8,e4.a.e.$1("graph.meta")!=null,q,x.a,j,e6.gL().a.length-1,e5,a2,b7,d4,e2,x.at,e4.c)},
f9t(d,e,f,g){var x,w,v,u,t,s,r,q,p=A.a([],y.L),o=A.al(new A.H(D.bHT,new B.bcE(d),y.U))
if(o==null){x=d.b.d
o=A.al(new A.H(x,new B.bcF(d),A.P(x).j("H<1>")))}w=A.al(new A.H(f,new B.bcG(),A.P(f).j("H<1>")))
if(o!=null&&w!=null&&w.r.length!==0){v=C.b.gA(w.r).c
x=w.a
p.push(new A.f(o+" containing "+x+"="+v,o+"\n  "+d.b.b+" "+x+"="+v))}x=A.a([],y.v)
for(u=e.length,t=0;t<e.length;e.length===u||(0,A.k)(e),++t){s=e[t]
if(s.f>0)x.push(s)}C.b.a3(x,new B.bcH())
if(x.length!==0){r=C.b.gA(x)
x=r.a
u=r.b
p.push(new A.f(x+" crossing "+u+" boundaries","a:"+x+"\nb:"+u+"\na <> b"))}if(g.length!==0){x=C.b.gA(g).a
p.push(new A.f('Traverse "'+x+'" edge',"a:*\n  -"+x+"> b:*"))}q=A.a([],y.A)
for(x=p.length,t=0;t<p.length;p.length===x||(0,A.k)(p),++t){u=p[t]
q.push(B.ety(d,"measured",u.b,u.a))}return q},
ety(d,e,f,g){var x,w,v,u,t,s,r,q,p=5e4
try{x=new B.Jq(f).hz()
x.wS(d)
w=0
v=null
for(s=x.aTw(d,p),s=new A.aQ(s.a(),s.$ti.j("aQ<1>"));s.k();){u=s.b
if(v==null)v=d.r2(C.b.gA(u.a));++w}s=w
r=v
return new B.yp(g,f,!0,e,s,r,null)}catch(q){t=A.ag(q)
s=A.l(t)
return new B.yp(g,f,!1,e,null,null,s)}},
eFU(d){var x
A:{if("text"===d){x="Diplomatic surface token form (immutable source text)"
break A}if("after"===d){x="Trailing whitespace/punctuation immediately after token"
break A}if("form"===d){x="Diacritic- and case-folded search form"
break A}if("lemma"===d||"lex"===d||"lex_utf8"===d){x="Dictionary headword / lexeme"
break A}if("pos"===d||"sp"===d){x="Part of speech tag"
break A}if("morph"===d){x="Morphological analysis tag"
break A}if("gloss"===d){x="Short lexical gloss"
break A}if("strong"===d){x="Strong concordance reference number"
break A}if("speaker"===d){x="Attributed speaker or quoted author"
break A}if("relation"===d){x="Syntactic dependency relation label"
break A}if("head"===d){x="Syntactic dependency head pointer"
break A}if("mother"===d){x="Syntactic or discourse mother node"
break A}if("typ"===d){x="Structural phrase or clause type"
break A}if("ref"===d){x="Canonical passage or section citation reference"
break A}x=""
break A}return x},
emf(d,e){var x,w
if(e.length===0)return null
x=d.toLowerCase()
if(x==="strong"||x==="strongs"){w=A.r("^H\\d+$",!0,!1,!1,!1)
if(w.b.test(e))return"Hebrew Strong's #"+e
w=A.r("^G\\d+$",!0,!1,!1,!1)
if(w.b.test(e))return"Greek Strong's #"+e}if(x==="pos"||x==="sp"||x==="upos")return D.eXb.h(0,e)
if(x==="typ"||x==="clause_type")return D.e1J.h(0,e)
if(x==="vs"||x==="stem")return D.fc8.h(0,e)
if(x==="dep"||x==="relation")return D.eL5.h(0,e)
return null},
a85:function a85(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
GQ:function GQ(d,e,f,g,h,i){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i},
MK:function MK(d,e,f,g,h,i,j,k,l,m){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l
_.y=m},
yp:function yp(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bcA:function bcA(d,e,f,g,h,i,j,k,l,m,n,o,p){var _=this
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
bcB:function bcB(){},
bcC:function bcC(){},
bcD:function bcD(){},
bcE:function bcE(d){this.a=d},
bcF:function bcF(d){this.a=d},
bcG:function bcG(){},
bcH:function bcH(){},
bcI:function bcI(){},
bcJ:function bcJ(){},
bcK:function bcK(){},
bcL:function bcL(){},
dwm(d,e){var x,w,v,u
if(!C.a.l(e,"*")&&!C.a.l(e,"?"))return d===e
for(x=e.length,w=0,v="^";w<x;++w){u=e[w]
if(u==="*")v+=".*"
else v=u==="?"?v+".":v+A.lu(u)}x=v+"$"
x=A.r(x.charCodeAt(0)==0?x:x,!0,!0,!1,!1)
return x.b.test(d)},
fl2(d){var x
switch(d.a){case 0:x=D.asX
break
case 1:x=D.OY
break
case 2:x=D.at3
break
case 3:x=D.at4
break
case 4:x=D.at5
break
case 5:x=D.P3
break
case 6:x=D.at7
break
case 7:x=D.at6
break
case 8:x=D.P5
break
case 9:x=D.P4
break
case 10:x=D.asY
break
case 11:x=D.asZ
break
case 12:x=D.at_
break
case 13:x=D.OZ
break
case 14:x=D.at1
break
case 15:x=D.at0
break
case 16:x=D.at2
break
case 17:x=D.Dd
break
case 18:x=D.De
break
case 19:x=D.P1
break
case 20:x=D.P2
break
case 21:x=D.P_
break
case 22:x=D.P0
break
default:x=null}return x},
fc1(d,e,f,g){var x,w=new B.bkY(d,f,g)
switch(e.b.a){case 0:x=!w.$1(C.b.gA(e.c))
break
case 1:x=w.$1(C.b.gA(e.c))
break
case 2:x=C.b.S(e.c,w)
break
default:x=null}return x},
fc2(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l=e.b
if(l==="*")l=null
for(x=e.d,w=x.length,v=y.S,u=null,t=0;t<x.length;x.length===w||(0,A.k)(x),++t){s=x[t]
r=s.a
if(r==="discontinuous")continue
q=s.b
if(q===D.asQ&&C.b.b4(s.c,new B.bl1())){q=A.T(v)
for(p=s.c,o=p.length,n=0;n<p.length;p.length===o||(0,A.k)(p),++n)q.t(0,d.alE(r,p[n],l))
m=A.M(q,q.$ti.c)
C.b.az(m)
if(u==null||m.length<u.length)u=m}else if(q===D.asS&&C.b.b4(s.c,new B.bl2())){q=A.T(v)
for(p=s.c,o=p.length,n=0;n<p.length;p.length===o||(0,A.k)(p),++n)q.t(0,d.aRe(r,p[n],!0,l))
m=A.M(q,q.$ti.c)
C.b.az(m)
if(u==null||m.length<u.length)u=m}}return u},
a5X:function a5X(d,e){this.a=d
this.b=e},
bkV:function bkV(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
bkW:function bkW(){},
rW:function rW(d,e){this.a=d
this.b=e},
rT:function rT(d,e,f,g,h,i){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i},
cj1:function cj1(d){this.a=d},
cj2:function cj2(d){this.a=d},
cj3:function cj3(d,e){this.a=d
this.b=e},
kA:function kA(d,e){this.a=d
this.b=e},
Bh:function Bh(d,e,f,g,h,i,j,k,l){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l},
cQN:function cQN(d){this.a=d},
ah3:function ah3(d,e){this.a=d
this.b=e},
ah4:function ah4(d,e,f){this.a=d
this.b=e
this.c=f},
adw:function adw(d,e){this.b=d
this.d=e},
V4:function V4(d,e,f,g){var _=this
_.b=d
_.c=e
_.d=f
_.e=g},
bl3:function bl3(d){this.a=d},
bkZ:function bkZ(d,e){this.a=d
this.b=e},
bl_:function bl_(d,e){this.a=d
this.b=e},
bl0:function bl0(d,e,f,g,h,i,j,k,l,m){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l
_.y=m},
bkY:function bkY(d,e,f){this.a=d
this.b=e
this.c=f},
bl1:function bl1(){},
bl2:function bl2(){},
aNi:function aNi(d,e,f){this.a=d
this.b=e
this.c=f},
Jq:function Jq(d){this.a=d},
cmu:function cmu(){},
JD:function JD(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
nU(d){var x,w=A.x(d,"\t"," ")
w=A.x(w,"\r"," ")
x=A.x(w,"\n"," ")
if(x.length!==0&&D.jXE.l(0,x[0]))return"'"+x
return x},
frV(d){var x=B.nU(d)
if(C.a.l(x,",")||C.a.l(x,'"'))return'"'+A.x(x,'"','""')+'"'
return x},
eMM(d){var x,w,v,u=new A.aP(""),t=new B.dWd(u)
if(d.h(0,"results")!=null)for(x=A.bk(d,"results"),w=A.w(x),x=new A.N(x,x.gq(x),w.j("N<a_.E>")),w=w.j("a_.E");x.k();){v=x.d
t.$1(v==null?w.a(v):v)}else t.$1(d)
x=u.a
return C.a.cs(x.charCodeAt(0)==0?x:x,A.r("\\n$",!0,!1,!1,!1),"")},
emM(a3,a4){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g="overlays",f="value",e="count",d=a4?",":"\t",a0=new B.dWb(a4),a1=y.b,a2=a1.a(a3.h(0,"source"))
if(a2==null)a2=C.b5
x=a3.h(0,"groupBy")
w=A.l(x==null?"":x)
v=A.U(a3.h(0,"crossBy"))
u=new A.aP("")
if(!a4){x=a2.h(0,"id")
x=B.nU(A.l(x==null?"":x))
t=a2.h(0,"licence")
t=B.nU(A.l(t==null?"":t))
s=B.nU(w)
r=v==null?"":"\tcross_by="+B.nU(v)
r=u.a="# edition="+x+"\tlicence="+t+"\tgroup_by="+s+r+"\ttotal="+A.l(a3.h(0,"totalMatches"))+"\n"
if(y.j.b(a3.h(0,g))){for(x=A.bk(a3,g),t=A.w(x),x=new A.N(x,x.gq(x),t.j("N<a_.E>")),t=t.j("a_.E"),s=r;x.k();s=r){r=x.d
if(r==null)r=t.a(r)
r=s+("# layer="+B.nU(A.l(r.h(0,"id")))+"\tlicence="+B.nU(A.l(r.h(0,"licence")))+"\tattribution="+B.nU(A.l(r.h(0,"attribution")))+"\n")
u.a=r}x=s}else x=r}else x=""
q=a1.a(a3.h(0,"matrix"))
if(v!=null&&q!=null){p=A.n(y.N,y.S)
for(x=q.gcQ(),x=x.gB(x),t=y.f;x.k();){o=x.gp()
if(t.b(o))for(s=o.gah(),s=s.gB(s);s.k();){r=s.gp()
n=r.a
m=p.h(0,n)
if(m==null)m=0
r=A.cR(r.b)
p.i(0,n,m+(r==null?0:r))}}x=p.$ti.j("ar<1>")
l=A.M(new A.ar(p,x),x.j("I.E"))
C.b.a3(l,new B.dWc(p))
x=y.s
t=A.a([a0.$1(w+"\\"+v)],x)
for(s=l.length,k=0;k<l.length;l.length===s||(0,A.k)(l),++k)t.push(a0.$1(l[k]))
t.push(a0.$1("total"))
t=C.b.v(t,d)+"\n"
t=u.a+=t
for(s=A.bk(a3,"counts"),r=A.w(s),s=new A.N(s,s.gq(s),r.j("N<a_.E>")),r=r.j("a_.E");s.k();){t=s.d
if(t==null)t=r.a(t)
j=A.l(t.h(0,f))
i=a1.a(q.h(0,j))
if(i==null)i=C.b5
n=A.a([a0.$1(j)],x)
for(m=l.length,k=0;k<l.length;l.length===m||(0,A.k)(l),++k){h=i.h(0,l[k])
n.push(A.l(h==null?0:h))}n.push(A.l(t.h(0,e)))
t=C.b.v(n,d)+"\n"
t=u.a+=t}a1=t}else{a1=y.s
x+=C.b.v(A.a([a0.$1(f),a0.$1(e)],a1),d)+"\n"
u.a=x
for(t=A.bk(a3,"counts"),s=A.w(t),t=new A.N(t,t.gq(t),s.j("N<a_.E>")),s=s.j("a_.E");t.k();x=r){r=t.d
if(r==null)r=s.a(r)
r=x+(C.b.v(A.a([a0.$1(A.l(r.h(0,f))),A.l(r.h(0,e))],a1),d)+"\n")
u.a=r}a1=x}return C.a.bT(a1.charCodeAt(0)==0?a1:a1)},
dWd:function dWd(d){this.a=d},
dWb:function dWb(d){this.a=d},
dWc:function dWc(d){this.a=d},
emJ(d){var x=(d.a+" "+d.x+" "+d.w+" "+C.b.v(d.as," ")).toLowerCase()
return C.a.l(x,"suttacentral")||C.a.l(x,"bilara")||C.a.l(x,"no generative ai")||C.a.l(x,"no-ai")||C.a.l(x,"no ai training")},
b3B(a4,a5,a6,a7){var x=0,w=A.F(y.V),v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3
var $async$b3B=A.B(function(a8,a9){if(a8===1)return A.C(a9,w)
for(;;)switch(x){case 0:a3=B.a4k(a4,a6,3,15)
if(a7==null){v=new B.a4g(a3,null,C.k,C.e,D.a23,null,!1)
x=1
break}u=a4.a
if(B.emJ(u))throw A.t(A.a7('Source rights for "'+u.a+'" prohibit generative-AI processing; use deterministic offline profiling (folio profile) instead.'))
x=3
return A.p(a7.a1Y('You are documenting a scholarly annotated text corpus for human philologists and AI query agents (Doc4CF style).\nYou receive ONLY a compact measured schema profile (node types, hierarchy overlap matrix, feature distributions, sample attested nodes).\nReturn strictly valid JSON with this shape:\n{\n  "overview": "2-4 sentence factual summary of the corpus structure and layers",\n  "featureExplanations": { "<featureName>": "plain-language explanation of cryptic tags/codes" },\n  "disambiguationNotes": ["concise caveat about overlapping hierarchies, sparse features, or tag ambiguity"],\n  "queryRecipes": [\n    { "title": "short description", "query": "valid CrispFolio GraphQuery template using ONLY listed node types, features, and edges" }\n  ]\n}\nRules:\n- Never invent node types, feature names, feature values, or edge names not present in the input profile.\n- Never extrapolate corpus counts beyond what is explicitly measured.\n- Keep GraphQuery templates concise (indentation = containment `[[`, `a <> b` = crossing boundary, `a # b` = distinct nodes, `a .feat. b` / `a .f1!=f2. b` = cross-node feature comparison, `-edge>` / `<edge>` = edges).\n',A.cV(a3.G(),null,"  ")),$async$b3B)
case 3:t=a9
s=C.a.n(t)
r=A.r("```(?:json)?\\s*([\\s\\S]*?)```",!0,!1,!1,!1).ab(s)
u=r==null?null:r.b[1]
q=C.a.n(u==null?s:u)
p=C.a.aD(q,"{")
o=C.a.fT(q,"}")
if(p<0||o<=p)A.J(A.af("LLM response did not contain a JSON object",null,null))
n=C.p.b6(C.a.M(q,p,o+1),null)
u=y.f
if(!u.b(n))A.J(D.aNj)
if(typeof n.h(0,"overview")=="string"){m=n.h(0,"overview")
m.toString
l=C.a.n(A.X(m))}else l=null
m=y.N
k=A.n(m,m)
j=n.h(0,"featureExplanations")
if(u.b(j))for(m=j.gah(),m=m.gB(m);m.k();){i=m.gp()
h=i.b
if(typeof h=="string"&&C.a.n(h).length!==0)k.i(0,i.a,C.a.n(h))}m=A.a([],y.s)
g=n.h(0,"disambiguationNotes")
i=y.j
if(i.b(g))for(h=J.A(g);h.k();){f=h.gp()
if(typeof f=="string"&&C.a.n(f).length!==0)m.push(C.a.n(f))}e=A.my(a4,a6)
d=A.a([],y.A)
a0=n.h(0,"queryRecipes")
if(i.b(a0))for(i=J.A(a0);i.k();){f=i.gp()
if(!u.b(f))continue
h=A.U(f.h(0,"title"))
a1=C.a.n(h==null?"":h)
h=A.U(f.h(0,"query"))
a2=C.a.n(h==null?"":h)
if(a1.length===0||a2.length===0)continue
d.push(B.ety(e,"ai-generated / unreviewed",a2,a1))}u=a7.gfe()
v=new B.a4g(a3,l,k,m,d,u,!0)
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$b3B,w)},
a4g:function a4g(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bcd:function bcd(){},
bce:function bce(){},
bca:function bca(){},
bcb:function bcb(){},
bcc:function bcc(){},
a1K(d,e,f,g,h){var x=0,w=A.F(y.P),v,u,t,s,r,q,p,o
var $async$a1K=A.B(function(i,j){if(i===1)return A.C(j,w)
for(;;)switch(x){case 0:p=A.a5Y(e)
o=p.a.r
if(!(g?o.gcI()===C.b4:o.gcI()!==C.aU))throw A.t(A.a7("This layer is unavailable in this edition of the app."))
if(f!=null&&p.b!==f)throw A.t(A.a7("This layer belongs to a different edition."))
o=p.b
x=3
return A.p(d.ar(o),$async$a1K)
case 3:u=j
A.dOo(u,p)
x=4
return A.p(d.FX(o),$async$a1K)
case 4:t=j
s=J.bg(t)
r=s.eT(t,new B.dN2(p))
q=A.M(r,r.$ti.j("I.E"))
if(!h&&q.length!==s.gq(t))throw A.t(A.a7("This annotation layer is already attached."))
s=A.M(q,y.P)
s.push(p)
A.my(u,s)
x=5
return A.p(d.GR(o,e),$async$a1K)
case 5:v=p
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$a1K,w)},
pB(d,e,f){var x=0,w=A.F(y.a),v,u,t,s,r,q
var $async$pB=A.B(function(g,h){if(g===1)return A.C(h,w)
for(;;)switch(x){case 0:if(!(d instanceof A.ds)){v=C.fb
x=1
break}x=3
return A.p(d.FX(e),$async$pB)
case 3:u=h
if(!f){v=u
x=1
break}t=A.a([],y.h)
for(s=J.A(u);s.k();){r=s.gp()
q=r.a.r.gcI()
if(q===C.b4)t.push(r)}v=t
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$pB,w)},
dN2:function dN2(d){this.a=d}},D
J=c[1]
A=c[0]
C=c[2]
B=a.updateHolder(c[173],B)
D=c[203]
B.a85.prototype={
G(){var x=this
return A.R(["type",x.a,"count",x.b,"minSlots",x.c,"medianSlots",x.d,"maxSlots",x.e,"discontinuousCount",x.f,"samples",x.r],y.N,y.X)}}
B.GQ.prototype={
G(){var x=this
return A.R(["typeA",x.a,"typeB",x.b,"relation",x.c,"nestedAB",x.d,"nestedBA",x.e,"crossingCount",x.f],y.N,y.X)}}
B.MK.prototype={
G(){var x,w,v,u,t,s,r,q=this,p=y.N,o=y.X,n=A.n(p,o)
n.i(0,"name",q.a)
n.i(0,"kind",q.b)
n.i(0,"valueType",q.c)
n.i(0,"populatedCount",q.d)
n.i(0,"coverage",A.cg(C.i.K(q.e,4)))
n.i(0,"distinctCount",q.f)
x=q.x
if(x.length!==0)n.i(0,"description",x)
x=q.y
if(x.length!==0)n.i(0,"source",x)
x=A.a([],y.d)
for(w=q.r,v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){t=w[u]
s=A.n(p,o)
s.i(0,"value",t.c)
s.i(0,"count",t.a)
r=t.b
if(r!=null)s.i(0,"gloss",r)
x.push(s)}n.i(0,"topValues",x)
p=q.w
if(p.length!==0)n.i(0,"rareExamples",p)
return n}}
B.yp.prototype={
G(){var x,w=this,v=A.n(y.N,y.X)
v.i(0,"title",w.a)
v.i(0,"query",w.b)
v.i(0,"verified",w.c)
v.i(0,"provenance",w.d)
x=w.e
if(x!=null)v.i(0,"hitCount",x)
x=w.f
if(x!=null)v.i(0,"sampleRef",x)
x=w.r
if(x!=null)v.i(0,"error",x)
return v}}
B.bcA.prototype={
G(){var x,w,v,u,t,s=this,r=y.N,q=y.X,p=A.n(r,q)
q=A.bF(s.a.G(),r,q)
q.i(0,"isNativeGraph",s.b)
x=y.d
w=A.a([],x)
for(v=s.as,u=v.length,t=0;t<u;++t)w.push(v[t].G())
q.i(0,"overlays",w)
p.i(0,"provenance",q)
q=s.r
w=s.x
v=s.y
p.i(0,"summary",A.R(["slotType",s.c,"slotCount",s.d,"nodeCount",s.e,"passageCount",s.f,"nodeTypeCount",q.length,"featureCount",w.length,"edgeCount",v.length],r,y.K))
r=s.Q
if(r.gaB(r))p.i(0,"config",r)
p.i(0,"textFormats",s.gni())
r=A.a([],x)
for(u=q.length,t=0;t<q.length;q.length===u||(0,A.k)(q),++t)r.push(q[t].G())
p.i(0,"nodeTypes",r)
r=A.a([],x)
for(q=s.w,u=q.length,t=0;t<q.length;q.length===u||(0,A.k)(q),++t)r.push(q[t].G())
p.i(0,"hierarchy",r)
r=A.a([],x)
for(q=w.length,t=0;t<w.length;w.length===q||(0,A.k)(w),++t)r.push(w[t].G())
p.i(0,"features",r)
r=A.a([],x)
for(q=v.length,t=0;t<v.length;v.length===q||(0,A.k)(v),++t)r.push(v[t].G())
p.i(0,"edges",r)
r=A.a([],x)
for(q=s.z,x=q.length,t=0;t<q.length;q.length===x||(0,A.k)(q),++t)r.push(q[t].G())
p.i(0,"recipes",r)
return p},
gni(){var x,w,v,u=y.N,t=A.n(u,u)
for(x=this.Q.gah(),x=x.gB(x);x.k();){w=x.gp()
v=w.a
if(C.a.H(v,"fmt:")&&v.length>4)t.i(0,C.a.a_(v,4),w.b)}if(t.a===0)t.i(0,"text-orig-full","{text}{after}")
return A.fU(t,u,u)},
ej(){var x,w,v,u,t,s,r,q,p,o,n,m=this,l=", ",k=m.a,j=k.y
j=j==null?"":" (`"+j+"`)"
x=m.b?"native `FOLIO1` corpus graph":"projected `FOLIO1` pack"
x="# "+k.b+" (`"+k.a+"`)\n\n"+("- **Language:** `"+k.f+"`\n")+("- **Licence:** `"+k.r.a+"` \u2014 "+k.w+"\n")+("- **Source:** "+k.x+j+"\n")+("- **Graph:** "+x+" \u2014 "+m.d+" `"+m.c+"` slots, "+m.e+" total nodes, "+m.f+" passages\n")
k=m.as
k=k.length!==0?x+("- **Overlays:** "+new A.W(k,new B.bcI(),A.P(k).j("W<1,b>")).v(0,l)+"\n"):x
j=m.gni()
if(j.gaB(j)){j=m.gni().gah()
j=k+("- **Text formats:** "+j.dj(j,new B.bcJ(),y.N).v(0,l)+"\n")
k=j}k+="\n## Node Types (`otype`)\n\n| Type | Count | Min slots | Median | Max | Discontinuous |\n|---|---:|---:|---:|---:|---:|\n"
for(j=m.r,x=j.length,w=0;w<x;++w){v=j[w]
k+="| `"+v.a+"` | "+v.b+" | "+v.c+" | "+v.d+" | "+v.e+" | "+v.f+" |\n"}j=m.w
x=j.length
if(x!==0){k+="\n## Hierarchy & Overlap Matrix\n\n| Type A | Type B | Relationship | A nests B | B nests A | Crossing |\n|---|---|---|---:|---:|---:|\n"
for(w=0;w<x;++w){u=j[w]
k+="| `"+u.a+"` | `"+u.b+"` | `"+u.c+"` | "+u.d+" | "+u.e+" | "+u.f+" |\n"}}k+="\n## Features\n\n| Feature | Kind | Type | Populated | Distinct | Top values | Description |\n|---|---|---|---:|---:|---|---|\n"
for(j=m.x,x=j.length,w=0;w<j.length;j.length===x||(0,A.k)(j),++w,k=q){t=j[w]
s=t.r
r=A.P(s)
q=r.j("bs<1>")
p=new A.bs(s,0,5,q)
p.cG(s,0,5,r.c)
q=k+("| `"+t.a+"` | "+t.b+" | `"+t.c+"` | "+t.d+" | "+t.f+" | "+new A.W(p,new B.bcK(),q.j("W<Y.E,b>")).v(0,l)+" | "+t.x+" |\n")}j=m.y
x=j.length
if(x!==0){k+="\n## Edge Features\n\n| Edge | Values | Count | Top labels | Description |\n|---|---|---:|---|---|\n"
for(w=0;w<j.length;j.length===x||(0,A.k)(j),++w,k=q){o=j[w]
s=o.r
r=A.P(s)
q=r.j("bs<1>")
p=new A.bs(s,0,5,q)
p.cG(s,0,5,r.c)
q=k+("| `"+o.a+"` | `"+o.c+"` | "+o.d+" | "+new A.W(p,new B.bcL(),q.j("W<Y.E,b>")).v(0,l)+" | "+o.x+" |\n")}}j=m.z
x=j.length
if(x!==0){k+="\n## Verified Example Queries (`measured`)\n\n"
for(w=0;w<x;++w,k=s){n=j[w]
s=n.c?A.l(n.e)+" hits":"error: "+A.l(n.r)
s=k+("### "+n.a+" ("+s+")\n")+"```text\n"+(n.b+"\n")+"```\n\n"}}return k.charCodeAt(0)==0?k:k}}
B.a5X.prototype={
h(d,e){return this.a[e]},
aTS(d,e,f){var x,w,v,u,t,s,r,q,p,o,n,m=this.a,l=y.N,k=A.n(l,y.X)
k.i(0,"ref",d.r2(C.b.gA(m)))
x=A.a([],y.J)
for(w=m.length,v=y.K,u=0;u<w;++u){t=m[u]
s=A.n(l,v)
s.i(0,"id",t)
s.i(0,"type",d.kO(t))
s.i(0,"firstSlot",d.iT(t))
s.i(0,"lastSlot",d.ku(t))
if(!d.tx(t))s.i(0,"discontinuous",!0)
s.i(0,"text",d.Fk(t,f))
r=e.length
if(r!==0){q=A.n(l,l)
for(p=0;p<e.length;e.length===r||(0,A.k)(e),++p){o=e[p]
n=d.lg(o,t)
if(n!=null)q.i(0,o,n)}s.i(0,"features",q)}x.push(s)}k.i(0,"nodes",x)
m=this.b
if(m.gaB(m))k.i(0,"aliases",m)
return k}}
B.bkV.prototype={
G(){var x,w,v,u,t,s=this,r=s.c,q=A.w(r).j("a6<1,2>"),p=A.M(new A.a6(r,q),q.j("I.E"))
C.b.a3(p,new B.bkW())
r=y.N
q=A.n(r,y.X)
q.i(0,"totalMatches",s.a)
q.i(0,"groupBy",s.b)
x=A.a([],y.J)
for(w=p.length,v=y.K,u=0;u<p.length;p.length===w||(0,A.k)(p),++u){t=p[u]
x.push(A.R(["value",t.a,"count",t.b],r,v))}q.i(0,"counts",x)
r=s.d
if(r!=null)q.i(0,"crossBy",r)
r=s.e
if(r!=null)q.i(0,"matrix",r)
return q}}
B.rW.prototype={
Z(){return"_PredOp."+this.b}}
B.rT.prototype={
on(d,e){var x,w,v,u,t=this,s=t.a
if(s==="discontinuous"){s=d.tx(e)
x=t.c
if(x.length!==0)w=C.b.gA(x)==="true"||C.b.gA(x)==="1"||C.b.gA(x)==="yes"
else w=!1
s=!s===w
return t.b===D.OW?!s:s}switch(t.b.a){case 9:return d.lg(s,e)!=null
case 10:return d.lg(s,e)==null
case 0:v=d.lg(s,e)
if(v==null)return!1
return C.b.S(t.c,new B.cj1(v))
case 1:v=d.lg(s,e)
if(v==null)return!0
return!C.b.S(t.c,new B.cj2(v))
case 2:v=d.lg(s,e)
if(v==null)return!1
return C.b.S(t.c,new B.cj3(A.aL(v,d.a.a.f),d))
case 3:v=d.lg(s,e)
if(v!=null){s=t.f.b
s=s.test(v)}else s=!1
return s
case 4:u=d.Tt(s,e)
if(u!=null){s=t.d
s.toString
s=u>s}else s=!1
return s
case 5:u=d.Tt(s,e)
if(u!=null){s=t.d
s.toString
s=u>=s}else s=!1
return s
case 6:u=d.Tt(s,e)
if(u!=null){s=t.d
s.toString
s=u<s}else s=!1
return s
case 7:u=d.Tt(s,e)
if(u!=null){s=t.d
s.toString
s=u<=s}else s=!1
return s
case 8:u=d.Tt(s,e)
s=!1
if(u!=null){x=t.d
x.toString
if(u>=x){s=t.e
s.toString
s=u<=s}}return s}}}
B.kA.prototype={
Z(){return"_RelKind."+this.b}}
B.Bh.prototype={
gaQ5(){var x,w=this.c
A:{x=D.P3===w||D.P4===w||D.P5===w||D.OZ===w||D.De===w||D.P_===w||D.P0===w||D.P1===w||D.P2===w
break A}return!x},
bMJ(d,e,f){var x,w,v,u,t,s,r=this,q=r.c,p=q.a
switch(p){case 0:return d.t9(e,f)
case 1:return d.t9(f,e)
case 2:return d.Ug(e,f)
case 3:return d.bPX(e,f)
case 4:return d.aoS(e,f)
case 5:return!d.Ug(e,f)
case 6:return d.ku(e)+1===d.iT(f)
case 7:return d.ku(f)+1===d.iT(e)
case 8:return d.ku(e)<d.iT(f)
case 9:return d.iT(e)>d.ku(f)
case 10:return d.iT(e)===d.iT(f)
case 11:return d.ku(e)===d.ku(f)
case 12:return d.iT(e)===d.iT(f)&&d.ku(e)===d.ku(f)
case 13:return e!==f
case 14:return r.a_g(d,e,f,!0)
case 15:return r.a_g(d,e,f,!1)
case 16:return r.a_g(d,e,f,!0)||r.a_g(d,e,f,!1)
case 17:case 18:case 19:case 20:case 21:case 22:x=r.w
x.toString
w=d.lg(x,e)
x=r.x
x.toString
v=d.lg(x,f)
if(w==null||v==null)return!1
if(q===D.Dd)return w===v
if(q===D.De)return w!==v
u=A.bc(w,null)
t=A.bc(v,null)
s=u!=null&&t!=null?C.h.P(u,t):C.a.P(w,v)
switch(p){case 19:q=s<0
break
case 20:q=s<=0
break
case 21:q=s>0
break
case 22:q=s>=0
break
default:q=!1
break}return q}},
aaF(d){var x=this.e
if(x.length===0)return!0
if(d==null)return!1
return C.b.S(x,new B.cQN(d))},
a_g(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i=this,h=i.d
h.toString
x=i.f
if(x===1&&i.r===1){w=g?d.yC(h,e):d.Sz(h,e)
for(h=w.length,v=0;v<w.length;w.length===h||(0,A.k)(w),++v){u=w[v]
if((g?u.b:u.a)===f&&i.aaF(u.c))return!0}return!1}t=y.S
s=A.bD([e],t)
r=A.T(t)
q=i.r
p=1
for(;;){if(!(p<=q&&s.a!==0))break
o=A.T(t)
for(n=s.$ti,m=new A.dn(s,s.r,n.j("dn<1>")),m.c=s.e,l=p>=x,n=n.c;m.k();){k=m.d
if(k==null)k=n.a(k)
w=g?d.yC(h,k):d.Sz(h,k)
for(k=w.length,v=0;v<w.length;w.length===k||(0,A.k)(w),++v){u=w[v]
if(!i.aaF(u.c))continue
j=g?u.b:u.a
if(l&&j===f)return!0
if(r.u(0,j))o.u(0,j)}}++p
s=o}return!1},
bYI(d,e,f,g){var x,w,v,u,t,s,r,q,p,o=this,n=o.c
switch((f?n:B.fl2(n)).a){case 0:return d.akY(e,g)
case 1:return d.akZ(e,g)
case 2:case 4:case 12:return d.Uf(e,g)
case 3:x=A.a([],y.t)
for(w=d.Uf(e,g),v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){t=w[u]
if(d.Ug(e,t)&&!d.t9(e,t)&&!d.t9(t,e))x.push(t)}return x
case 6:s=d.ku(e)+1
if(s>=d.b.a)return C.H
x=A.a([],y.t)
for(w=d.U_(s,g),v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){t=w[u]
if(d.iT(t)===s)x.push(t)}return x
case 7:s=d.iT(e)-1
if(s<0)return C.H
x=A.a([],y.t)
for(w=d.U_(s,g),v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){t=w[u]
if(d.ku(t)===s)x.push(t)}return x
case 10:s=d.iT(e)
x=A.a([],y.t)
for(w=d.U_(s,g),v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){t=w[u]
if(d.iT(t)===s)x.push(t)}return x
case 11:s=d.ku(e)
x=A.a([],y.t)
for(w=d.U_(s,g),v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){t=w[u]
if(d.ku(t)===s)x.push(t)}return x
case 14:return o.a0T(d,e,!0,g)
case 15:return o.a0T(d,e,!1,g)
case 16:x=A.cb(o.a0T(d,e,!0,g),y.S)
x.t(0,o.a0T(d,e,!1,g))
x=A.M(x,A.w(x).c)
C.b.az(x)
return x
case 17:if(f){x=o.w
x.toString
r=x}else{x=o.x
x.toString
r=x}if(f){x=o.x
x.toString
q=x}else{x=o.w
x.toString
q=x}p=d.lg(r,e)
if(p==null)return C.H
return d.alE(q,p,g)
case 5:case 8:case 9:case 13:case 18:case 19:case 20:case 21:case 22:return null}},
a0T(d,a0,a1,a2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f=this,e=f.d
e.toString
x=y.S
w=A.T(x)
v=A.bD([a0],x)
u=A.T(x)
t=f.f
s=a2!=null
r=f.r
q=1
for(;;){if(!(q<=r&&v.a!==0))break
p=A.T(x)
for(o=v.$ti,n=new A.dn(v,v.r,o.j("dn<1>")),n.c=v.e,m=q>=t,o=o.c;n.k();){l=n.d
if(l==null)l=o.a(l)
k=a1?d.yC(e,l):d.Sz(e,l)
for(l=k.length,j=0;j<k.length;k.length===l||(0,A.k)(k),++j){i=k[j]
if(!f.aaF(i.c))continue
h=a1?i.b:i.a
if(m)g=!s||d.kO(h)===a2
else g=!1
if(g)w.u(0,h)
if(u.u(0,h))p.u(0,h)}}++q
v=p}e=A.M(w,w.$ti.c)
C.b.az(e)
return e}}
B.ah3.prototype={
Z(){return"_QuantKind."+this.b}}
B.ah4.prototype={}
B.adw.prototype={
on(d,e){var x,w,v=this.b
if(v!=="*"&&d.kO(e)!==v)return!1
for(v=this.d,x=v.length,w=0;w<v.length;v.length===x||(0,A.k)(v),++w)if(!v[w].on(d,e))return!1
return!0}}
B.V4.prototype={
gaSM(){var x,w,v,u,t,s,r,q,p=A.T(y.N)
for(x=this.b,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)for(u=x[v].d,t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s){r=u[s].a
if(r!=="discontinuous")p.u(0,r)}for(x=this.c,w=x.length,u=y.s,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){q=x[v]
t=A.a([],u)
r=q.w
if(r!=null)t.push(r)
r=q.x
if(r!=null)t.push(r)
p.t(0,t)}for(x=this.d,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)for(u=x[v].c,t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s)p.t(0,u[s].gaSM())
return p},
gaSL(){var x,w,v,u,t,s,r=A.T(y.N)
for(x=this.c,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v].d
if(u!=null)r.u(0,u)}for(x=this.d,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)for(u=x[v].c,t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s)r.t(0,u[s].gaSL())
return r},
wS(d){var x,w,v,u,t,s,r,q=this,p=null,o=d.b.d,n=A.db(o,A.P(o).c)
for(o=q.b,x=o.length,w=0;w<o.length;o.length===x||(0,A.k)(o),++w){v=o[w].b
if(v!=="*"&&!n.l(0,v))throw A.t(A.af('Unknown node type "'+v+'". Available node types: '+C.b.v(d.galD(),", "),p,p))}o=d.gqZ()
u=A.db(o,A.P(o).c)
for(x=q.gaSM(),x=A.bH(x,x.r,A.w(x).c),v=x.$ti.c;x.k();){t=x.d
if(t==null)t=v.a(t)
if(!u.l(0,t))throw A.t(A.af('Unknown feature "'+t+'". Available features: '+C.b.v(o,", "),p,p))}o=d.gti()
s=A.db(o,A.P(o).c)
for(o=q.gaSL(),o=A.bH(o,o.r,A.w(o).c),x=o.$ti.c;o.k();){v=o.d
if(v==null)v=x.a(v)
if(!s.l(0,v)){o=C.b.gX(d.gti())?"none":C.b.v(d.gti(),", ")
throw A.t(A.af('Unknown edge "'+v+'". Available edges: '+o,p,p))}}for(o=q.d,x=o.length,w=0;w<o.length;o.length===x||(0,A.k)(o),++w)for(v=o[w].c,t=v.length,r=0;r<v.length;v.length===t||(0,A.k)(v),++r)v[r].wS(d)},
a62(d,e,f,g){return new A.b6(this.c2Y(d,e,f,g),y.Z)},
aTw(d,e){return this.a62(d,null,e,0)},
c2Y(d,e,f,g){var x=this
return function(){var w=d,v=e,u=f,t=g
var s=0,r=2,q=[],p,o,n,m,l,k,j,i,h,a0,a1,a2,a3,a4,a5
return function $async$a62(a6,a7,a8){if(a7===1){q.push(a8)
s=r}for(;;)switch(s){case 0:x.wS(w)
if(x.b.length===0){s=1
break}p=x.Oj(w,null,v)
o=new A.aQ(p.a(),p.$ti.j("aQ<1>")),n=y.S,m=y.N,l=x.e,k=A.w(l).j("dv<1,2>"),j=v==null,i=0,h=0
case 3:if(!o.k()){s=4
break}a0=o.b
a1=j?null:v.$0()
if(a1==null?!1:a1){s=4
break}if(i<t){++i
s=3
break}a1=A.n(m,n)
for(a2=new A.dv(l,l.r,l.e,k),a3=J.a9(a0);a2.k();){a4=a2.d
a1.i(0,a4.a,a3.h(a0,a4.b))}a5=A.dH(a0,!1,n)
a5.$flags=3
s=5
return a6.b=new B.a5X(a5,A.fU(a1,m,n)),1
case 5:++h
if(h>=u){s=4
break}s=3
break
case 4:case 1:return 0
case 2:return a6.c=q.at(-1),3}}}},
aiF(d,e){var x,w,v,u
this.wS(d)
if(this.b.length===0)return 0
for(x=this.Oj(d,null,e),x=new A.aQ(x.a(),x.$ti.j("aQ<1>")),w=e==null,v=0;x.k();){u=w?null:e.$0()
if(u==null?!1:u)break;++v}return v},
aiE(d){return this.aiF(d,null)},
ah4(d,e,f,a0,a1,a2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=this,g=null
h.wS(d)
if(a2<0||a2>=h.b.length)throw A.t(A.eO(a2,0,h.b.length-1,"nodeIndex",g))
x=f==null?a2:f
w=e==null
v=!w
if(v)u=x<0||x>=h.b.length
else u=!1
if(u)throw A.t(A.eO(x,0,h.b.length-1,"crossNodeIndex",g))
t=new B.bl3(d)
u=y.N
s=y.S
r=A.n(u,s)
q=w?g:A.n(u,y.c)
for(w=h.Oj(d,g,a1),w=new A.aQ(w.a(),w.$ti.j("aQ<1>")),p=a1==null,o=0;w.k();){n=w.b
m=p?g:a1.$0()
if(m==null?!1:m)break;++o
m=J.a9(n)
l=t.$2(m.h(n,a2),a0)
k=r.h(0,l)
r.i(0,l,(k==null?0:k)+1)
if(v){j=t.$2(m.h(n,x),e)
i=q.h(0,l)
if(i==null){i=A.n(u,s)
q.i(0,l,i)}n=i.h(0,j)
i.i(0,j,(n==null?0:n)+1)}}return new B.bkV(o,a0,r,e,q)},
bKm(d,e,f,g,h){return this.ah4(d,e,f,g,null,h)},
Oj(d,e,f){return new A.b6(this.bi5(d,e,f),y.T)},
bi5(d,e,f){var x=this
return function(){var w=d,v=e,u=f
var t=0,s=2,r=[],q,p,o,n,m,l,k,j,i,h,g,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6
return function $async$Oj(b7,b8,b9){if(b8===1){r.push(b9)
t=s}for(;;)A:switch(t){case 0:b1=x.b
b2=b1.length
b3=A.aE(b2,null,!1,y.u)
b4=w.b.c
b5=y.S
b6=A.aE(b2,b4,!1,b5)
for(q=y.t,p=0;p<b2;++p){if(p===0&&v!=null){if(!b1[0].on(w,v)){t=1
break A}b3[0]=A.a([v],q)
b6[0]=1
continue}o=B.fc2(w,b1[p])
if(o!=null){n=o.length
if(n===0){t=1
break A}b3[p]=o
b6[p]=n}else{n=b1[p].b
n=n==="*"?b4:w.a4x(n)
b6[p]=n
if(n===0){t=1
break A}}}m=A.a([],q)
l=A.T(b5)
k=v!=null?0:new B.bkZ(b2,b6).$0()
m.push(k)
l.u(0,k)
for(b1=x.c;m.length<b2;){for(j=null,i=0,p=0;p<b2;++p){if(l.l(0,p))continue
h=C.b.S(b1,new B.bl_(p,l))?C.h.ao(b6[p],4):b6[p]+1e5
if(j==null||h<i){i=h
j=p}}j.toString
m.push(j)
l.u(0,j)}g=J.dN(b2,y.W)
for(b4=y.p,a0=0;a0<b2;++a0)g[a0]=A.a([],b4)
a1=A.aE(b2,null,!1,y.R)
a2=J.dN(b2,y.x)
for(b4=y.l,a3=0;a3<b2;++a3)a2[a3]=A.a([],b4)
a4=A.T(b5)
for(b4=x.d,a5=0;a5<b2;++a5){a6=m[a5]
for(q=b1.length,a7=0;a7<b1.length;b1.length===q||(0,A.k)(b1),++a7){a8=b1[a7]
n=a8.a
if(!(n===a6&&a4.l(0,a8.b)))a9=a8.b===a6&&a4.l(0,n)
else a9=!0
if(a9){g[a5].push(a8)
if(a8.gaQ5())if(a1[a5]==null)a1[a5]=a8}}a4.u(0,a6)
for(q=b4.length,a7=0;a7<b4.length;b4.length===q||(0,A.k)(b4),++a7){b0=b4[a7]
if(b0.a===a6)a2[a5].push(b0)}}t=3
return b7.fc(new B.bl0(x,u,b2,A.aE(b2,-1,!1,b5),m,a1,w,b3,g,a2).$1(0))
case 3:case 1:return 0
case 2:return b7.c=r.at(-1),3}}}}}
B.aNi.prototype={}
B.Jq.prototype={
hz(){var x,w,v,u,t,s,r=A.x(this.a,"\r\n","\n").split("\n"),q=A.a([],y.m)
for(x=0;x<r.length;++x){w=r[x]
v=C.a.n(w)
if(v.length===0||C.a.H(v,"#"))continue
u=w.length
t=0
for(;;){if(t<u){s=w[t]
s=s===" "||s==="\t"}else s=!1
if(!s)break
t+=w[t]==="\t"?2:1}q.push(new B.aNi(t,v,x+1))}u=q.length
if(u===0)throw A.t(D.aJo)
return this.ay8(q,0,u,null)},
ay8(b8,b9,c0,c1){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0=this,b1=null,b2=A.a([],y._),b3=A.a([],y.p),b4=A.a([],y.l),b5=y.S,b6=A.n(y.N,b5),b7=A.a([],y.n)
if(c1!=null){b2.push(new B.adw(c1,D.cFB))
b7.push(C.Ma)}for(x=y.I,w=y.k,v=y.t,u=b9;u<c0;){t=b8[u]
s=t.b
r=s==="/without/"
if(r||s==="/with/"||s==="/or/"){q=t.a
for(;;){if(!(b7.length!==0&&C.b.gN(b7).a>=q))break
b7.pop()}if(b7.length===0)throw A.t(A.af("Line "+t.c+': "'+s+'" must be indented under a node',b1,b1))
p=C.b.gN(b7).b
if(r)o=D.lUI
else o=s==="/with/"?D.lUJ:D.asV
n=A.a([],v)
l=u+1
r=o===D.asV
k=l
j=1
for(;;){if(!(k<c0)){m=-1
break}i=b8[k].b
if(i==="/without/"||i==="/with/"||i==="/or/")++j
else if(i==="/-/"){--j
if(j===0){m=k
break}}else if(j===1&&r&&i==="||")n.push(k);++k}if(m<0)throw A.t(A.af("Line "+t.c+': Unclosed quantifier "'+s+'" (missing /-/)',b1,b1))
h=A.a([],w)
r=A.M(n,b5)
r.push(m)
q=r.length
g=l
f=0
for(;f<r.length;r.length===q||(0,A.k)(r),++f){e=r[f]
h.push(b0.ay8(b8,g,e,b2[p].b))
g=e+1}b4.push(new B.ah4(p,o,h))
u=m+1
continue}d=b0.bGI(s,b6)
if(d!=null){b3.push(d);++u
continue}r=t.a
for(;;){if(!(b7.length!==0&&C.b.gN(b7).a>=r))break
b7.pop()}p=b7.length===0?b1:C.b.gN(b7).b
q=t.c
a0=b0.bGj(s,q)
if(a0.length===0){++u
continue}a1=b0.aHh(C.b.gA(a0))
if(a1!=null){if(p==null)throw A.t(A.af("Line "+q+': Leading relation "'+C.b.gA(a0)+'" requires a parent node',b1,b1))
a2=a1
a3=1}else{a2=b1
a3=0}if(a3>=a0.length)throw A.t(A.af("Line "+q+": Expected node type after relation",b1,b1))
a4=a3+1
a5=a0[a3]
a6=C.a.aD(a5,":")
if(a6>0&&a6<a5.length-1){a7=C.a.M(a5,0,a6)
a5=C.a.a_(a5,a6+1)}else a7=b1
a8=A.a([],x)
for(i=a4;i<a0.length;++i)a8.push(b0.bwr(a0[i],q))
a9=b2.length
b2.push(new B.adw(a5,a8))
if(a7!=null)b6.i(0,a7,a9)
if(p!=null)if(a2!=null)b3.push(new B.Bh(p,a9,a2.a,a2.b,a2.c,a2.d,a2.e,a2.f,a2.r))
else b3.push(new B.Bh(p,a9,D.OY,b1,C.e,1,1,b1,b1))
b7.push(new A.f(r,a9));++u}return new B.V4(b2,b3,b4,b6)},
bGI(d,e){var x,w,v,u=C.a.bk(d,A.r("\\s+",!0,!1,!1,!1))
if(u.length!==3)return null
x=e.h(0,u[0])
w=e.h(0,u[2])
if(x==null||w==null)return null
v=this.aHh(u[1])
if(v==null)return null
return new B.Bh(x,w,v.a,v.b,v.c,v.d,v.e,v.f,v.r)},
aHh(d){var x,w,v,u,t,s,r,q,p,o,n,m=null
A:{if("[["===d){x=D.OY
break A}if("]]"===d){x=D.asX
break A}if("&&"===d){x=D.at3
break A}if("<>"===d){x=D.at4
break A}if("=="===d){x=D.at5
break A}if("||"===d){x=D.P3
break A}if("<:"===d){x=D.at6
break A}if(":>"===d){x=D.at7
break A}if("<<"===d){x=D.P4
break A}if(">>"===d){x=D.P5
break A}if("=:"===d){x=D.asY
break A}if(":="===d){x=D.asZ
break A}if("::"===d){x=D.at_
break A}if("#"===d||"!="===d){x=D.OZ
break A}x=m
break A}if(x!=null)return new B.JD(x,m,C.e,1,1,m,m)
w=A.r("^-([A-Za-z0-9_.:-]+)(?:\\[([^\\]]+)\\])?(?:\\*(\\d+)(?:\\.\\.(\\d+))?)?>$",!0,!1,!1,!1).ab(d)
if(w!=null){x=w.b
v=x[3]
if(v==null)u=1
else{v=v
v.toString
u=A.bi(v,m,m)}v=x[4]
if(v==null)t=x[3]==null?1:u
else{v=v
v.toString
t=A.bi(v,m,m)}v=x[1]
x=x[2]
x=x==null?C.e:A.a(x.split("|"),y.s)
return new B.JD(D.at0,v,x,u,t,m,m)}s=A.r("^<([A-Za-z0-9_.:-]+)(?:\\[([^\\]]+)\\])?(?:\\*(\\d+)(?:\\.\\.(\\d+))?)?-$",!0,!1,!1,!1).ab(d)
if(s!=null){x=s.b
v=x[3]
if(v==null)u=1
else{v=v
v.toString
u=A.bi(v,m,m)}v=x[4]
if(v==null)t=x[3]==null?1:u
else{v=v
v.toString
t=A.bi(v,m,m)}v=x[1]
x=x[2]
x=x==null?C.e:A.a(x.split("|"),y.s)
return new B.JD(D.at1,v,x,u,t,m,m)}r=A.r("^<([A-Za-z0-9_.:-]+)(?:\\[([^\\]]+)\\])?(?:\\*(\\d+)(?:\\.\\.(\\d+))?)?>$",!0,!1,!1,!1).ab(d)
if(r!=null){x=r.b
v=x[3]
if(v==null)u=1
else{v=v
v.toString
u=A.bi(v,m,m)}v=x[4]
if(v==null)t=x[3]==null?1:u
else{v=v
v.toString
t=A.bi(v,m,m)}v=x[1]
x=x[2]
x=x==null?C.e:A.a(x.split("|"),y.s)
return new B.JD(D.at2,v,x,u,t,m,m)}q=A.r("^\\.([A-Za-z0-9_:-]+)\\.$",!0,!1,!1,!1).ab(d)
if(q!=null){x=q.b[1]
x.toString
return new B.JD(D.Dd,m,C.e,1,1,x,x)}p=A.r("^\\.([A-Za-z0-9_:-]+)(!=|#|<=|>=|=|<|>)([A-Za-z0-9_:-]*)\\.$",!0,!1,!1,!1).ab(d)
if(p!=null){x=p.b
v=x[1]
v.toString
o=x[2]
o.toString
x=x[3]
if(x.length===0)n=v
else{x=x
x.toString
n=x}B:{if("="===o){x=D.Dd
break B}if("!="===o||"#"===o){x=D.De
break B}if("<"===o){x=D.P_
break B}if("<="===o){x=D.P0
break B}if(">"===o){x=D.P1
break B}if(">="===o){x=D.P2
break B}x=m
break B}if(x!=null)return new B.JD(x,m,C.e,1,1,v,n)}return m},
bGj(d,e){var x,w,v,u,t,s,r=null,q=A.a([],y.s),p=new A.aP("")
for(x=d.length,w=r,v=!1,u=0;u<x;++u){t=d[u]
if(w!=null){if(t==="\\"&&u+1<x){++u
p.a+=d[u]}else if(t===w)w=r
else p.a+=t
continue}if(v){p.a+=t
if(t==="/")s=u===0||d[u-1]!=="\\"
else s=!1
v=!s
continue}if(t==='"'||t==="'"){w=t
continue}if(t==="/"){s=p.a
s=C.a.ac(s.charCodeAt(0)==0?s:s,"~")}else s=!1
if(s){p.a+=t
v=!0
continue}if(t===" "||t==="\t"){s=p.a
if(s.length!==0){q.push(s.charCodeAt(0)==0?s:s)
p.a=""}}else p.a+=t}if(w!=null)throw A.t(A.af("Line "+e+": Unterminated quote",r,r))
x=p.a
if(x.length!==0)q.push(x.charCodeAt(0)==0?x:x)
return q},
bwr(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=null,g=': Expected integer in "'
if(C.a.H(d,"!")&&d.length>1)return new B.rT(C.a.a_(d,1),D.asR,C.e,h,h,h)
x=C.a.ac(d,"/")
if(x&&!C.a.l(d,"~/")&&d.length>1)return new B.rT(C.a.M(d,0,d.length-1),D.asR,C.e,h,h,h)
if(C.a.ac(d,"*")&&!C.a.l(d,"=")&&!C.a.l(d,"~")&&d.length>1)return new B.rT(C.a.M(d,0,d.length-1),D.lUC,C.e,h,h,h)
w=C.a.aD(d,"~/")
if(w>0&&x&&d.length>w+2)return new B.rT(C.a.M(d,0,w),D.lUw,C.e,h,h,A.r(C.a.M(d,w+2,d.length-1),!0,!1,!1,!1))
for(v=0;v<3;++v){x=D.bf5[v]
u=x.a
t=x.b
s=C.a.aD(d,u)
if(s>0){r=C.a.M(d,0,s)
q=C.a.a_(d,s+u.length)
if(t===D.OW)return new B.rT(r,t,A.a(q.split("|"),y.s),h,h,h)
p=A.bc(q,h)
if(p==null)throw A.t(A.af("Line "+e+': Expected integer after "'+u+'" in "'+d+'"',h,h))
return new B.rT(r,t,C.e,p,h,h)}}o=C.a.aD(d,"=")
n=C.a.aD(d,"~")
m=C.a.aD(d,">")
l=C.a.aD(d,"<")
x=A.a([],y.G)
if(o>0)x.push(new A.f(o,"="))
if(n>0)x.push(new A.f(n,"~"))
if(m>0)x.push(new A.f(m,">"))
if(l>0)x.push(new A.f(l,"<"))
C.b.a3(x,new B.cmu())
if(x.length===0)throw A.t(A.af("Line "+e+': Invalid feature predicate "'+d+'"',h,h))
k=C.b.gA(x)
s=k.a
r=C.a.M(d,0,s)
q=C.a.a_(d,s+1)
switch(k.b){case"=":j=A.r("^(-?\\d+)\\.\\.(-?\\d+)$",!0,!1,!1,!1).ab(q)
if(j!=null){x=j.b
i=x[1]
i.toString
i=A.bi(i,h,h)
x=x[2]
x.toString
return new B.rT(r,D.lUB,C.e,i,A.bi(x,h,h),h)}return new B.rT(r,D.asQ,A.a(q.split("|"),y.s),h,h,h)
case"~":return new B.rT(r,D.asS,A.a(q.split("|"),y.s),h,h,h)
case">":p=A.bc(q,h)
if(p==null)throw A.t(A.af("Line "+e+g+d+'"',h,h))
return new B.rT(r,D.lUx,C.e,p,h,h)
case"<":p=A.bc(q,h)
if(p==null)throw A.t(A.af("Line "+e+g+d+'"',h,h))
return new B.rT(r,D.lUz,C.e,p,h,h)
default:throw A.t(A.af("Line "+e+': Unsupported predicate "'+d+'"',h,h))}}}
B.JD.prototype={}
B.a4g.prototype={
gc5a(){var x,w=this.a.z
w=A.M(new A.H(w,new B.bcd(),A.P(w).j("H<1>")),y.y)
x=this.e
C.b.t(w,new A.H(x,new B.bce(),A.P(x).j("H<1>")))
return w},
ga5C(){var x=this.e
x=A.M(new A.H(x,new B.bca(),A.P(x).j("H<1>")),y.y)
return x},
G(){var x,w,v,u,t=this,s=y.N,r=y.X,q=A.n(s,r)
q.i(0,"measured",t.a.G())
if(t.r){s=A.n(s,r)
s.i(0,"provenance","ai-generated / unreviewed")
r=t.f
if(r!=null)s.i(0,"model",r)
r=t.b
if(r!=null)s.i(0,"overview",r)
r=t.c
if(r.gaB(r))s.i(0,"featureExplanations",r)
r=t.d
if(r.length!==0)s.i(0,"disambiguationNotes",r)
r=y.d
x=A.a([],r)
for(w=t.e,v=C.b.gB(w),w=new A.aW(v,new B.bcb(),A.P(w).j("aW<1>"));w.k();)x.push(v.gp().G())
s.i(0,"verifiedRecipes",x)
if(t.ga5C().length!==0){r=A.a([],r)
for(x=t.ga5C(),w=x.length,u=0;u<x.length;x.length===w||(0,A.k)(x),++u)r.push(x[u].G())
s.i(0,"rejectedRecipes",r)}q.i(0,"aiAssisted",s)}return q},
ej(){var x,w,v,u,t,s=this,r=s.a.ej()
if(!s.r)return r.charCodeAt(0)==0?r:r
x=s.f
x=x==null?"":" (`"+x+"`)"
x=r+"---\n\n## AI-Assisted Explanations (`ai-generated / unreviewed`)\n\n"+("> **Provenance notice:** The notes below were generated by an LLM"+x+" from the measured schema profile above and have not been reviewed by an editor. Every query recipe below was executed against the local pack before inclusion.\n")+"\n"
r=s.b
r=r!=null&&r.length!==0?x+(r+"\n")+"\n":x
x=s.c
if(x.gaB(x)){r+="### Feature & Tag Explanations (`ai-generated / unreviewed`)\n\n"
for(x=x.gah(),x=x.gB(x);x.k();r=w){w=x.gp()
w=r+("- **`"+w.a+"`:** "+w.b+"\n")}r+="\n"}x=s.d
w=x.length
if(w!==0){r+="### Disambiguation & Caveats (`ai-generated / unreviewed`)\n\n"
for(v=0;v<w;++v)r+="- "+x[v]+"\n"
r+="\n"}x=s.e
w=A.P(x).j("H<1>")
u=A.M(new A.H(x,new B.bcc(),w),w.j("I.E"))
x=u.length
if(x!==0){r+="### Verified Query Recipes (`ai-generated / unreviewed`, execution-checked)\n\n"
for(v=0;v<x;++v,r=w){t=u[v]
w=t.f
w=w==null?"":", e.g. `"+w+"`"
w=r+("#### "+t.a+" ("+A.l(t.e)+" hits"+w+")\n")+"```text\n"+(t.b+"\n")+"```\n\n"}}if(s.ga5C().length!==0){r+="### Rejected Candidate Queries (failed execution verification)\n\n"
for(x=s.ga5C(),w=x.length,v=0;v<w;++v){t=x[v]
r+="- **"+t.a+"**: rejected (`"+A.l(t.r)+"`)\n"}r+="\n"}return r.charCodeAt(0)==0?r:r}}
var z=a.updateTypes(["G(yp)","G(MK)","e(GQ,GQ)","G(Bh)","G(V4)"])
B.bcB.prototype={
$2(d,e){return d+e},
$S:18}
B.bcC.prototype={
$2(d,e){var x=e.b,w=d.b
return x!==w?C.h.P(x,w):C.a.P(d.a,e.a)},
$S:37}
B.bcD.prototype={
$2(d,e){var x=e.b,w=d.b
return x!==w?C.h.P(x,w):C.a.P(d.a,e.a)},
$S:37}
B.bcE.prototype={
$1(d){return this.a.a4x(d)>0},
$S:1}
B.bcF.prototype={
$1(d){return d!==this.a.b.b},
$S:1}
B.bcG.prototype={
$1(d){var x=d.a
return x==="pos"||x==="sp"},
$S:z+1}
B.bcH.prototype={
$2(d,e){return C.h.P(e.f,d.f)},
$S:z+2}
B.bcI.prototype={
$1(d){return"`"+d.a+"` ("+d.r.a+")"},
$S:138}
B.bcJ.prototype={
$1(d){return"`"+d.a+"` (`"+d.b+"`)"},
$S:214}
B.bcK.prototype={
$1(d){var x=d.b,w="`"+d.c,v=""+d.a
return x==null?w+"` ("+v+")":w+"` ["+x+"] ("+v+")"},
$S:454}
B.bcL.prototype={
$1(d){return"`"+d.c+"` ("+d.a+")"},
$S:454}
B.bkW.prototype={
$2(d,e){var x=e.b,w=d.b
return x!==w?C.h.P(x,w):C.a.P(d.a,e.a)},
$S:37}
B.cj1.prototype={
$1(d){return B.dwm(this.a,d)},
$S:1}
B.cj2.prototype={
$1(d){return B.dwm(this.a,d)},
$S:1}
B.cj3.prototype={
$1(d){return B.dwm(this.a,A.aL(d,this.b.a.a.f))},
$S:1}
B.cQN.prototype={
$1(d){return B.dwm(this.a,d)},
$S:1}
B.bl3.prototype={
$2(d,e){var x,w,v,u=this
if(e==="@type")return u.a.kO(d)
if(e==="@ref"){x=u.a.r2(d)
return x==null?"(none)":x}if(e==="@section"){w=u.a.r2(d)
if(w==null)w=""
v=C.a.aD(w,".")
if(v>0)x=C.a.M(w,0,v)
else x=w.length===0?"(none)":w
return x}x=u.a.lg(e,d)
return x==null?"(missing)":x},
$S:603}
B.bkZ.prototype={
$0(){var x,w,v,u
for(x=this.a,w=this.b,v=0,u=1;u<x;++u)if(w[u]<w[v])v=u
return v},
$S:8}
B.bl_.prototype={
$1(d){var x,w
if(d.gaQ5()){x=d.a
w=this.a
if(!(x===w&&this.b.l(0,d.b)))x=d.b===w&&this.b.l(0,x)
else x=!0}else x=!1
return x},
$S:z+3}
B.bl0.prototype={
aV7(d){var x=this
return function(){var w=d
var v=0,u=2,t=[],s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,a0,a1,a2,a3,a4,a5,a6
return function $async$$1(a7,a8,a9){if(a8===1){t.push(a9)
v=u}for(;;)switch(v){case 0:a4=x.b
a5=a4==null
a6=a5?null:a4.$0()
if(a6==null?!1:a6){v=1
break}v=w===x.c?3:4
break
case 3:a4=A.M(x.d,y.S)
v=5
return a7.b=a4,1
case 5:v=1
break
case 4:s=x.e[w]
r=x.a.b[s]
q=x.f[w]
if(q!=null){a6=q.a
p=a6!==s
a6=p?a6:q.b
o=x.d[a6]
a6=x.r
n=r.b
m=n==="*"
l=q.bYI(a6,o,p,m?null:n)
k=x.w
if(l!=null){j=k[s]
if(j!=null&&j.length<l.length){i=A.db(l,A.P(l).c)
h=new A.H(j,i.geg(i),A.P(j).j("H<1>"))}else h=l}else{h=k[s]
if(h==null)h=m?A.kI(a6.b.c,null,y.S):a6.BR(n)}}else{h=x.w[s]
if(h==null){a6=r.b
n=x.r
h=a6==="*"?A.kI(n.b.c,null,y.S):n.BR(a6)}}g=x.x[w]
f=x.y[w]
a6=J.A(h),n=x.r,m=x.d,k=w+1
case 6:if(!a6.k()){v=7
break}e=a6.gp()
a0=a5?null:a4.$0()
if(a0==null?!1:a0){v=1
break}if(!r.on(n,e)){v=6
break}m[s]=e
a0=g.length
a2=0
for(;;){if(!(a2<g.length)){a1=!0
break}a3=g[a2]
if(!a3.bMJ(n,m[a3.a],m[a3.b])){a1=!1
break}g.length===a0||(0,A.k)(g);++a2}if(a1&&f.length!==0)for(a0=f.length,a2=0;a2<f.length;f.length===a0||(0,A.k)(f),++a2)if(!B.fc1(n,f[a2],e,a4)){a1=!1
break}v=a1?8:9
break
case 8:v=10
return a7.fc(x.$1(k))
case 10:case 9:v=6
break
case 7:m[s]=-1
case 1:return 0
case 2:return a7.c=t.at(-1),3}}}},
$1(d){return new A.b6(this.aV7(d),y.T)},
$S:2470}
B.bkY.prototype={
$1(d){return!d.Oj(this.a,this.b,this.c).gX(0)},
$S:z+4}
B.bl1.prototype={
$1(d){return!C.a.l(d,"*")&&!C.a.l(d,"?")},
$S:1}
B.bl2.prototype={
$1(d){return!C.a.l(d,"*")&&!C.a.l(d,"?")},
$S:1}
B.cmu.prototype={
$2(d,e){return C.h.P(d.a,e.a)},
$S:2471}
B.dWd.prototype={
$1(a8){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3="attribution",a4="overlays",a5="totalMatches",a6="features",a7=y.b.a(a8.h(0,"source"))
if(a7==null)a7=C.b5
x=a7.h(0,"id")
w=B.nU(A.l(x==null?"":x))
x=a7.h(0,"licence")
v=B.nU(A.l(x==null?"":x))
x=a7.h(0,a3)
u=this.a
x="# edition="+w+"\tlicence="+v+"\tattribution="+B.nU(A.l(x==null?"":x))+"\n"
u.a+=x
if(y.j.b(a8.h(0,a4)))for(x=A.bk(a8,a4),t=A.w(x),x=new A.N(x,x.gq(x),t.j("N<a_.E>")),t=t.j("a_.E");x.k();){s=x.d
if(s==null)s=t.a(s)
s="# layer="+B.nU(A.l(s.h(0,"id")))+"\tlicence="+B.nU(A.l(s.h(0,"licence")))+"\tattribution="+B.nU(A.l(s.h(0,a3)))+"\n"
u.a+=s}if(a8.h(0,a5)!=null){u.a+="edition\ttotal_matches\n"
x=w+"\t"+A.l(a8.h(0,a5))+"\n"
u.a+=x
return}x=y.g.a(a8.h(0,a6))
r=x==null?null:J.bb(x,y.N)
if(r==null)r=C.e
x=y.s
t=A.a(["edition","ref","node_ids","node_types","text"],x)
for(s=J.bg(r),q=s.gB(r);q.k();)t.push(B.nU(q.gp()))
t=C.b.v(t,"\t")+"\n"
u.a+=t
for(t=A.bk(a8,"matches"),q=A.w(t),t=new A.N(t,t.gq(t),q.j("N<a_.E>")),p=y.Y,o=y.f,n=y.z,q=q.j("a_.E");t.k();){m=t.d
if(m==null)m=q.a(m)
l=n.a(m.h(0,"nodes"))
l=J.bb(l==null?C.d:l,o)
m=m.h(0,"ref")
k=B.nU(A.l(m==null?"":m))
m=A.a([],x)
for(j=A.w(l),i=j.j("N<a_.E>"),h=new A.N(l,l.gq(l),i),j=j.j("a_.E");h.k();){g=h.d
m.push(A.l((g==null?j.a(g):g).h(0,"id")))}f=C.b.v(m,",")
m=A.a([],x)
for(h=new A.N(l,l.gq(l),i);h.k();){g=h.d
m.push(A.l((g==null?j.a(g):g).h(0,"type")))}e=C.b.v(m,",")
m=A.a([],x)
for(h=new A.N(l,l.gq(l),i);h.k();){g=h.d
g=(g==null?j.a(g):g).h(0,"text")
m.push(A.l(g==null?"":g))}d=B.nU(C.b.v(m," | "))
m=A.a([],x)
for(h=s.gB(r);h.k();){g=h.gp()
a0=A.a([],x)
for(a1=new A.N(l,l.gq(l),i);a1.k();){a2=a1.d
a2=p.a((a2==null?j.a(a2):a2).h(0,a6))
a2=a2==null?null:a2.h(0,g)
a0.push(J.dp(a2==null?"":a2))}m.push(B.nU(C.b.v(a0," | ")))}l=A.a([w,k,f,e,d],x)
C.b.t(l,m)
l=C.b.v(l,"\t")+"\n"
u.a+=l}},
$S:2472}
B.dWb.prototype={
$1(d){return this.a?B.frV(d):B.nU(d)},
$S:3}
B.dWc.prototype={
$2(d,e){var x,w=this.a,v=w.h(0,e)
if(v==null)v=0
w=w.h(0,d)
x=C.h.P(v,w==null?0:w)
return x!==0?x:C.a.P(d,e)},
$S:43}
B.bcd.prototype={
$1(d){return d.c},
$S:z+0}
B.bce.prototype={
$1(d){return d.c},
$S:z+0}
B.bca.prototype={
$1(d){return!d.c},
$S:z+0}
B.bcb.prototype={
$1(d){return d.c},
$S:z+0}
B.bcc.prototype={
$1(d){return d.c},
$S:z+0}
B.dN2.prototype={
$1(d){return d.a.a!==this.a.a.a},
$S:222};(function inheritance(){var x=a.inheritMany,w=a.inherit
x(A.a0,[B.a85,B.GQ,B.MK,B.yp,B.bcA,B.a5X,B.bkV,B.rT,B.Bh,B.ah4,B.adw,B.V4,B.aNi,B.Jq,B.JD,B.a4g])
x(A.l8,[B.bcB,B.bcC,B.bcD,B.bcH,B.bkW,B.bl3,B.cmu,B.dWc])
x(A.iD,[B.bcE,B.bcF,B.bcG,B.bcI,B.bcJ,B.bcK,B.bcL,B.cj1,B.cj2,B.cj3,B.cQN,B.bl_,B.bl0,B.bkY,B.bl1,B.bl2,B.dWd,B.dWb,B.bcd,B.bce,B.bca,B.bcb,B.bcc,B.dN2])
x(A.uo,[B.rW,B.kA,B.ah3])
w(B.bkZ,A.l7)})()
var y=(function rtii(){var x=A.aj
return{w:x("c<b,b>"),V:x("a4g"),P:x("pT"),H:x("z<MK>"),h:x("z<pT>"),k:x("z<V4>"),v:x("z<GQ>"),J:x("z<K<b,a0>>"),d:x("z<K<b,a0?>>"),D:x("z<a85>"),L:x("z<+(b,b)>"),G:x("z<+(e,b)>"),n:x("z<+(e,e)>"),q:x("z<+count,gloss,value(e,b?,b)>"),s:x("z<b>"),A:x("z<yp>"),_:x("z<adw>"),I:x("z<rT>"),m:x("z<aNi>"),l:x("z<ah4>"),p:x("z<Bh>"),t:x("z<e>"),a:x("v<pT>"),x:x("v<ah4>"),W:x("v<Bh>"),j:x("v<@>"),c:x("K<b,e>"),f:x("K<b,a0?>"),K:x("a0"),N:x("b"),y:x("yp"),U:x("H<b>"),Z:x("b6<a5X>"),T:x("b6<v<e>>"),S:x("e"),g:x("v<@>?"),u:x("v<e>?"),z:x("v<a0?>?"),Y:x("K<@,@>?"),b:x("K<b,a0?>?"),X:x("a0?"),R:x("Bh?")}})();(function constants(){var x=a.makeConstList
D.aJo=new A.ac("Empty structural graph query",null,null)
D.aNj=new A.ac("Expected JSON object from LLM",null,null)
D.OW=new B.rW(1,"neq")
D.hGk=new A.f("!=",D.OW)
D.lUy=new B.rW(5,"gte")
D.hch=new A.f(">=",D.lUy)
D.lUA=new B.rW(7,"lte")
D.hF5=new A.f("<=",D.lUA)
D.bf5=x([D.hGk,D.hch,D.hF5],A.aj("z<+(b,rW)>"))
D.bHT=x(["clause","verse","sentence","passage","phrase","line"],y.s)
D.a23=x([],y.A)
D.cFB=x([],y.I)
D.fwN={WayX:0,Way0:1,WQtX:2,WQt0:3,NmCl:4,AjCl:5,Ptcp:6,InfC:7,InfA:8,Ellp:9,Voct:10,NP:11,VP:12,PP:13,CP:14}
D.e1J=new A.c(D.fwN,["wayyiqtol clause with explicit subject","wayyiqtol clause without explicit subject","weqatal clause with explicit subject","weqatal clause without explicit subject","nominal (verbless) clause","adjectival clause","participial clause","infinitive construct clause","infinitive absolute clause","elliptical clause","vocative clause","noun phrase","verb phrase","prepositional phrase","conjunctive phrase"],y.w)
D.frG={subj:0,nsubj:1,obj:2,iobj:3,obl:4,advmod:5,amod:6,case:7,det:8,cc:9,conj:10,root:11}
D.eL5=new A.c(D.frG,["subject","nominal subject","direct object","indirect object","oblique nominal","adverbial modifier","adjectival modifier","case marking / adposition","determiner","coordinating conjunction","conjunct","sentence root"],y.w)
D.fyH={NOUN:0,VERB:1,ADJ:2,ADP:3,ADV:4,AUX:5,CCONJ:6,SCONJ:7,DET:8,INTJ:9,NUM:10,PART:11,PRON:12,PROPN:13,PUNCT:14,subs:15,verb:16,prep:17,conj:18,art:19,nmpr:20,adjv:21,advb:22,prps:23,prde:24,prin:25,intj:26,nega:27,inrg:28,noun:29,pron:30,part:31}
D.eXb=new A.c(D.fyH,["noun","verb","adjective","adposition (preposition/postposition)","adverb","auxiliary verb","coordinating conjunction","subordinating conjunction","determiner","interjection","numeral","particle","pronoun","proper noun","punctuation","noun (substantive)","verb","preposition","conjunction","definite article","proper noun","adjective","adverb","personal pronoun","demonstrative pronoun","interrogative pronoun","interjection","negative particle","interrogative particle","noun","pronoun","particle"],y.w)
D.fxC={qal:0,nif:1,piel:2,pual:3,hif:4,hof:5,hit:6}
D.fc8=new A.c(D.fxC,["Qal (G-stem, simple active)","Niphal (N-stem, passive/reflexive)","Piel (D-stem, intensive/factitive)","Pual (Dp-stem, passive of Piel)","Hiphil (H-stem, causative active)","Hophal (Hp-stem, causative passive)","Hithpael (HtD-stem, reflexive/reciprocal)"],y.w)
D.fBG={"=":0,"+":1,"-":2,"@":3}
D.jXE=new A.a5(D.fBG,4,A.aj("a5<b>"))
D.asQ=new B.rW(0,"eq")
D.asR=new B.rW(10,"absent")
D.asS=new B.rW(2,"folded")
D.lUw=new B.rW(3,"regex")
D.lUx=new B.rW(4,"gt")
D.lUz=new B.rW(6,"lt")
D.lUB=new B.rW(8,"range")
D.lUC=new B.rW(9,"present")
D.lUI=new B.ah3(0,"without")
D.lUJ=new B.ah3(1,"withExist")
D.asV=new B.ah3(2,"orBranch")
D.OY=new B.kA(0,"embeds")
D.asX=new B.kA(1,"embeddedIn")
D.asY=new B.kA(10,"sameStart")
D.asZ=new B.kA(11,"sameEnd")
D.at_=new B.kA(12,"sameBounds")
D.OZ=new B.kA(13,"distinct")
D.at0=new B.kA(14,"edgeOut")
D.at1=new B.kA(15,"edgeIn")
D.at2=new B.kA(16,"edgeBoth")
D.Dd=new B.kA(17,"featEq")
D.De=new B.kA(18,"featNeq")
D.P_=new B.kA(19,"featLt")
D.at3=new B.kA(2,"overlaps")
D.P0=new B.kA(20,"featLte")
D.P1=new B.kA(21,"featGt")
D.P2=new B.kA(22,"featGte")
D.at4=new B.kA(3,"crosses")
D.at5=new B.kA(4,"sameSlots")
D.P3=new B.kA(5,"disjoint")
D.at6=new B.kA(6,"adjacentBefore")
D.at7=new B.kA(7,"adjacentAfter")
D.P4=new B.kA(8,"precedes")
D.P5=new B.kA(9,"follows")})()};
(a=>{a["Lhf9xvuXcyXKppb9iV3SmWr6Ppo="]=a.current})($__dart_deferred_initializers__);
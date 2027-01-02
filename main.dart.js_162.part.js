((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,C,B={
a4v(e6,e7,e8,e9){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3=null,e4=A.m4(e6,e7),e5=A.a([],y.D)
for(x=e4.b,w=x.d,v=w.length,u=y.N,t=y.X,s=y.t,r=y.d,q=x.b,p=0;p<v;++p){o=w[p]
n=e4.a4H(o)
if(n===0)continue
if(o===q){m=A.a([],r)
l=0
for(;;){if(!(l<n&&m.length<e8))break
m.push(A.Q(["id",l,"ref",e4.r4(l),"text",e4.Gy(l),"features",e4.a4I(l)],u,t));++l}e5.push(new B.a8g(o,n,1,1,1,0,m))
continue}k=A.a([],s)
m=A.a([],r)
for(j=e4.BW(o),j=new A.aQ(j.a(),j.$ti.j("aQ<1>")),i=e3,h=0,g=0;j.k();){f=j.b
e=e4.xf(f)
if(i==null||e<i)i=e
if(e>h)h=e
if(!e4.ty(f))++g
if(k.length<4096)k.push(e)
if(m.length<e8){d=e4.Gy(f)
a0=A.n(u,t)
a0.i(0,"id",f)
a0.i(0,"ref",e4.r4(f))
a0.i(0,"slots",e)
if(!e4.ty(f))a0.i(0,"discontinuous",!0)
a0.i(0,"text",d.length>120?C.a.M(d,0,120)+"\u2026":d)
a0.i(0,"features",e4.a4I(f))
m.push(a0)}}C.b.av(k)
j=k.length
a1=j===0?0:k[j/2|0]
e5.push(new B.a8g(o,n,i==null?0:i,a1,h,g,m))}t=y.s
s=A.a([],t)
for(p=0;p<v;++p){o=w[p]
if(o!==q&&e4.a4H(o)>0)s.push(o)}a2=A.a([],y.v)
for(a3=0;a3<s.length;a3=a4)for(a4=a3+1,a5=a4;a5<s.length;++a5){a6=s[a3]
a7=s[a5]
w=e4.BW(a6)
w=A.fZ(w,2000,w.$ti.j("I.E"))
a8=A.L(w,A.w(w).j("I.E"))
for(w=a8.length,a9=0,b0=0,b1=0,b2=0,p=0;p<a8.length;a8.length===w||(0,A.k)(a8),++p){b3=a8[p]
for(v=e4.Up(b3,a7),r=v.length,b4=0;b4<v.length;v.length===r||(0,A.k)(v),++b4){b5=v[b4]
if(e4.ap5(b3,b5))++b2
else if(e4.ta(b3,b5))++a9
else if(e4.ta(b5,b3))++b0
else ++b1}}if(b1>0)b6="overlaps_crossing"
else{w=a9>0
if(w&&b0===0)b6="nests"
else{v=b0>0
if(v&&a9===0)w="nested_in"
else if(b2>0&&a9===0&&b0===0)w="identical"
else w=w&&v?"mutually_nested":"disjoint"
b6=w}}a2.push(new B.GZ(a6,a7,b6,a9,b0,b1))}w=y.H
b7=A.a([],w)
for(v=e4.gr0(),s=v.length,r=y.q,j=x.c,f=j>0,a0=y.S,b8=e6.a,b9=b8.a,p=0;p<s;++p){c0=v[p]
c1=e4.alP(c0)
c2=e4.bTw(c0)
c3=c2.gcF()
c4=c3.bl(c3,0,new B.bcW(),a0)
c3=c1==null
if(!c3&&c1.x>0)c5=c1.x
else c5=f?j:1
c6=c2.gaf()
c7=c6.b7(c6)
C.b.a3(c7,new B.bcX())
c6=A.a([],r)
c8=A.P(c7)
c9=c8.j("bs<1>")
d0=new A.bs(c7,0,e9,c9)
d0.cH(c7,0,e9,c8.c)
d0=new A.N(d0,d0.gq(0),c9.j("N<X.E>"))
c9=c9.j("X.E")
while(d0.k()){d1=d0.d
if(d1==null)d1=c9.a(d1)
d2=d1.a
c6.push(new A.aiy(d1.b,B.enJ(c0,d2),d2))}if(c7.length>e9){c9=A.a([],t)
c8=c8.j("bW<1>")
d0=new A.bW(c7,c8)
d1=c8.j("bs<X.E>")
d2=new A.bs(d0,0,3,d1)
d2.cH(d0,0,3,c8.j("X.E"))
d2=new A.N(d2,d2.gq(0),d1.j("N<X.E>"))
d1=d1.j("X.E")
while(d2.k()){c8=d2.d
c9.push((c8==null?d1.a(c8):c8).a)}d3=c9}else d3=C.d
c8=c3?e3:c1.e
c8=c8===!0?"token_layer":"node_feature"
c9=c3?e3:c1.b
if(c9==null)c9="str"
d0=C.i.a5(c4/c5,0,1)
d1=c2.gq(c2)
d2=c3?e3:c1.f
if(d2==null)d2=B.eHt(c0)
c3=c3?e3:c1.r
b7.push(new B.MQ(c0,c8,c9,c4,d0,d1,c6,d3,d2,c3==null?b9:c3))}d4=A.a([],w)
for(w=e4.gtj(),v=w.length,t=j===0,s=x.as,p=0;p<v;++p){c0=w[p]
f=s.h(0,c0)
c1=f==null?e3:f.a
f=s.h(0,c0)
d5=f==null?e3:f.c.length
if(d5==null)d5=0
d6=A.n(u,a0)
for(d7=0,d8=0;d8<j;++d8){d9=e4.yF(c0,d8)
f=d9.length
if(f===0)continue;++d7
for(b4=0;b4<d9.length;d9.length===f||(0,A.k)(d9),++b4){e0=d9[b4].c
if(e0==null)e0="(unlabeled)"
c3=d6.h(0,e0)
d6.i(0,e0,(c3==null?0:c3)+1)}}f=d6.$ti.j("a7<1,2>")
c7=A.L(new A.a7(d6,f),f.j("I.E"))
C.b.a3(c7,new B.bcY())
f=c1==null
c3=f?e3:c1.d
c3=c3===!0?"str":"none"
c6=t?0:C.i.a5(d7/j,0,1)
c8=f?e3:c1.d
c8=c8===!0?d6.a:0
c9=A.a([],r)
d0=A.P(c7)
d1=d0.j("bs<1>")
d2=new A.bs(c7,0,e9,d1)
d2.cH(c7,0,e9,d0.c)
d2=new A.N(d2,d2.gq(0),d1.j("N<X.E>"))
d1=d1.j("X.E")
while(d2.k()){d0=d2.d
if(d0==null)d0=d1.a(d0)
e1=d0.a
c9.push(new A.aiy(d0.b,B.enJ(c0,e1),e1))}d0=f?e3:c1.f
if(d0==null)d0=B.eHt(c0)
f=f?e3:c1.r
d4.push(new B.MQ(c0,"edge_feature",c3,d5,c6,c8,c9,C.d,d0,f==null?b9:f))}e2=B.fbk(e4,a2,b7,d4)
return new B.bcV(b8,e4.a.e.$1("graph.meta")!=null,q,x.a,j,e6.gL().a.length-1,e5,a2,b7,d4,e2,x.at,e4.c)},
fbk(d,e,f,g){var x,w,v,u,t,s,r,q,p=A.a([],y.L),o=A.al(new A.H(D.bLR,new B.bcZ(d),y.U))
if(o==null){x=d.b.d
o=A.al(new A.H(x,new B.bd_(d),A.P(x).j("H<1>")))}w=A.al(new A.H(f,new B.bd0(),A.P(f).j("H<1>")))
if(o!=null&&w!=null&&w.r.length!==0){v=C.b.gA(w.r).c
x=w.a
p.push(new A.f(o+" containing "+x+"="+v,o+"\n  "+d.b.b+" "+x+"="+v))}x=A.a([],y.v)
for(u=e.length,t=0;t<e.length;e.length===u||(0,A.k)(e),++t){s=e[t]
if(s.f>0)x.push(s)}C.b.a3(x,new B.bd1())
if(x.length!==0){r=C.b.gA(x)
x=r.a
u=r.b
p.push(new A.f(x+" crossing "+u+" boundaries","a:"+x+"\nb:"+u+"\na <> b"))}if(g.length!==0){x=C.b.gA(g).a
p.push(new A.f('Traverse "'+x+'" edge',"a:*\n  -"+x+"> b:*"))}q=A.a([],y.A)
for(x=p.length,t=0;t<p.length;p.length===x||(0,A.k)(p),++t){u=p[t]
q.push(B.ev3(d,"measured",u.b,u.a))}return q},
ev3(d,e,f,g){var x,w,v,u,t,s,r,q,p=5e4
try{x=new B.EI(f).hA()
x.tZ(d)
w=0
v=null
for(s=x.aTO(d,p),s=new A.aQ(s.a(),s.$ti.j("aQ<1>"));s.k();){u=s.b
if(v==null)v=d.r4(C.b.gA(u.a));++w}s=w
r=v
return new B.yw(g,f,!0,e,s,r,null)}catch(q){t=A.ah(q)
s=A.l(t)
return new B.yw(g,f,!1,e,null,null,s)}},
eHt(d){var x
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
enJ(d,e){var x,w
if(e.length===0)return null
x=d.toLowerCase()
if(x==="strong"||x==="strongs"){w=A.r("^H\\d+$",!0,!1,!1,!1)
if(w.b.test(e))return"Hebrew Strong's #"+e
w=A.r("^G\\d+$",!0,!1,!1,!1)
if(w.b.test(e))return"Greek Strong's #"+e}if(x==="pos"||x==="sp"||x==="upos")return D.f29.h(0,e)
if(x==="typ"||x==="clause_type")return D.e7G.h(0,e)
if(x==="vs"||x==="stem")return D.fib.h(0,e)
if(x==="dep"||x==="relation")return D.eR2.h(0,e)
return null},
a8g:function a8g(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
GZ:function GZ(d,e,f,g,h,i){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i},
MQ:function MQ(d,e,f,g,h,i,j,k,l,m){var _=this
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
yw:function yw(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bcV:function bcV(d,e,f,g,h,i,j,k,l,m,n,o,p){var _=this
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
bcW:function bcW(){},
bcX:function bcX(){},
bcY:function bcY(){},
bcZ:function bcZ(d){this.a=d},
bd_:function bd_(d){this.a=d},
bd0:function bd0(){},
bd1:function bd1(){},
bd2:function bd2(){},
bd3:function bd3(){},
bd4:function bd4(){},
bd5:function bd5(){},
dxx(d,e){var x,w,v,u
if(!C.a.l(e,"*")&&!C.a.l(e,"?"))return d===e
for(x=e.length,w=0,v="^";w<x;++w){u=e[w]
if(u==="*")v+=".*"
else v=u==="?"?v+".":v+A.lx(u)}x=v+"$"
x=A.r(x.charCodeAt(0)==0?x:x,!0,!0,!1,!1)
return x.b.test(d)},
fmX(d){var x
switch(d.a){case 0:x=D.atl
break
case 1:x=D.P4
break
case 2:x=D.atp
break
case 3:x=D.atq
break
case 4:x=D.atr
break
case 5:x=D.Pd
break
case 6:x=D.Pf
break
case 7:x=D.Pe
break
case 8:x=D.Ph
break
case 9:x=D.Pg
break
case 10:x=D.P5
break
case 11:x=D.P6
break
case 12:x=D.P7
break
case 13:x=D.P8
break
case 14:x=D.atn
break
case 15:x=D.atm
break
case 16:x=D.ato
break
case 17:x=D.Dh
break
case 18:x=D.Di
break
case 19:x=D.Pb
break
case 20:x=D.Pc
break
case 21:x=D.P9
break
case 22:x=D.Pa
break
default:x=null}return x},
fdV(d,e,f,g){var x,w,v,u,t,s=new B.blq(d,g)
switch(e.b.a){case 0:return!C.b.S(e.d,new B.blr(s,f))
case 1:case 2:return C.b.S(e.d,new B.bls(s,f))
case 3:for(x=e.c.I6(d,f,g),x=new A.aQ(x.a(),x.$ti.j("aQ<1>")),w=e.d,v=g==null;x.k();){u=x.b
t=v?null:g.$0()
if(t==null?!1:t)return!1
if(!C.b.S(w,new B.blt(s,J.ay(u,1))))return!1}return!0}},
fdW(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l=e.b
if(l==="*")l=null
for(x=e.d,w=x.length,v=y.S,u=null,t=0;t<x.length;x.length===w||(0,A.k)(x),++t){s=x[t]
r=s.a
if(r==="discontinuous")continue
q=s.b
if(q===D.atf&&C.b.b5(s.c,new B.blx())){q=A.T(v)
for(p=s.c,o=p.length,n=0;n<p.length;p.length===o||(0,A.k)(p),++n)q.t(0,d.alR(r,p[n],l))
m=A.L(q,q.$ti.c)
C.b.av(m)
if(u==null||m.length<u.length)u=m}else if(q===D.ath&&C.b.b5(s.c,new B.bly())){q=A.T(v)
for(p=s.c,o=p.length,n=0;n<p.length;p.length===o||(0,A.k)(p),++n)q.t(0,d.aRx(r,p[n],!0,l))
m=A.L(q,q.$ti.c)
C.b.av(m)
if(u==null||m.length<u.length)u=m}}return u},
a67:function a67(d,e){this.a=d
this.b=e},
bln:function bln(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
blo:function blo(){},
t1:function t1(d,e){this.a=d
this.b=e},
rZ:function rZ(d,e,f,g,h,i){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i},
cjF:function cjF(d){this.a=d},
cjG:function cjG(d){this.a=d},
cjH:function cjH(d,e){this.a=d
this.b=e},
kC:function kC(d,e){this.a=d
this.b=e},
Bp:function Bp(d,e,f,g,h,i,j,k,l,m){var _=this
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
cRv:function cRv(d){this.a=d},
Rw:function Rw(d,e){this.a=d
this.b=e},
a_y:function a_y(d,e,f,g){var _=this
_.a=d
_.b=e
_.c=f
_.d=g},
adH:function adH(d,e){this.b=d
this.d=e},
GW:function GW(d,e,f,g){var _=this
_.b=d
_.c=e
_.d=f
_.e=g},
blz:function blz(d){this.a=d},
blu:function blu(d,e){this.a=d
this.b=e},
blv:function blv(d,e){this.a=d
this.b=e},
blw:function blw(d,e,f,g,h,i,j,k,l,m){var _=this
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
blq:function blq(d,e){this.a=d
this.b=e},
blr:function blr(d,e){this.a=d
this.b=e},
bls:function bls(d,e){this.a=d
this.b=e},
blt:function blt(d,e){this.a=d
this.b=e},
blx:function blx(){},
bly:function bly(){},
aNv:function aNv(d,e,f){this.a=d
this.b=e
this.c=f},
EI:function EI(d){this.a=d},
cn7:function cn7(){},
uA:function uA(d,e,f,g,h,i,j,k){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k},
nX(d){var x,w=A.x(d,"\t"," ")
w=A.x(w,"\r"," ")
x=A.x(w,"\n"," ")
if(x.length!==0&&D.k4x.l(0,x[0]))return"'"+x
return x},
ftO(d){var x=B.nX(d)
if(C.a.l(x,",")||C.a.l(x,'"'))return'"'+A.x(x,'"','""')+'"'
return x},
eOs(d){var x,w,v,u=new A.aP(""),t=new B.dXw(u)
if(d.h(0,"results")!=null)for(x=A.bj(d,"results"),w=A.w(x),x=new A.N(x,x.gq(x),w.j("N<a0.E>")),w=w.j("a0.E");x.k();){v=x.d
t.$1(v==null?w.a(v):v)}else t.$1(d)
x=u.a
return C.a.cr(x.charCodeAt(0)==0?x:x,A.r("\\n$",!0,!1,!1,!1),"")},
eoh(a3,a4){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g="overlays",f="value",e="count",d=a4?",":"\t",a0=new B.dXu(a4),a1=y.b,a2=a1.a(a3.h(0,"source"))
if(a2==null)a2=C.b5
x=a3.h(0,"groupBy")
w=A.l(x==null?"":x)
v=A.U(a3.h(0,"crossBy"))
u=new A.aP("")
if(!a4){x=a2.h(0,"id")
x=B.nX(A.l(x==null?"":x))
t=a2.h(0,"licence")
t=B.nX(A.l(t==null?"":t))
s=B.nX(w)
r=v==null?"":"\tcross_by="+B.nX(v)
r=u.a="# edition="+x+"\tlicence="+t+"\tgroup_by="+s+r+"\ttotal="+A.l(a3.h(0,"totalMatches"))+"\n"
if(y.j.b(a3.h(0,g))){for(x=A.bj(a3,g),t=A.w(x),x=new A.N(x,x.gq(x),t.j("N<a0.E>")),t=t.j("a0.E"),s=r;x.k();s=r){r=x.d
if(r==null)r=t.a(r)
r=s+("# layer="+B.nX(A.l(r.h(0,"id")))+"\tlicence="+B.nX(A.l(r.h(0,"licence")))+"\tattribution="+B.nX(A.l(r.h(0,"attribution")))+"\n")
u.a=r}x=s}else x=r}else x=""
q=a1.a(a3.h(0,"matrix"))
if(v!=null&&q!=null){p=A.n(y.N,y.S)
for(x=q.gcF(),x=x.gB(x),t=y.f;x.k();){o=x.gp()
if(t.b(o))for(s=o.gaf(),s=s.gB(s);s.k();){r=s.gp()
n=r.a
m=p.h(0,n)
if(m==null)m=0
r=A.cU(r.b)
p.i(0,n,m+(r==null?0:r))}}x=p.$ti.j("ar<1>")
l=A.L(new A.ar(p,x),x.j("I.E"))
C.b.a3(l,new B.dXv(p))
x=y.s
t=A.a([a0.$1(w+"\\"+v)],x)
for(s=l.length,k=0;k<l.length;l.length===s||(0,A.k)(l),++k)t.push(a0.$1(l[k]))
t.push(a0.$1("total"))
t=C.b.v(t,d)+"\n"
t=u.a+=t
for(s=A.bj(a3,"counts"),r=A.w(s),s=new A.N(s,s.gq(s),r.j("N<a0.E>")),r=r.j("a0.E");s.k();){t=s.d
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
for(t=A.bj(a3,"counts"),s=A.w(t),t=new A.N(t,t.gq(t),s.j("N<a0.E>")),s=s.j("a0.E");t.k();x=r){r=t.d
if(r==null)r=s.a(r)
r=x+(C.b.v(A.a([a0.$1(A.l(r.h(0,f))),A.l(r.h(0,e))],a1),d)+"\n")
u.a=r}a1=x}return C.a.bT(a1.charCodeAt(0)==0?a1:a1)},
dXw:function dXw(d){this.a=d},
dXu:function dXu(d){this.a=d},
dXv:function dXv(d){this.a=d},
eoe(d){var x=(d.a+" "+d.x+" "+d.w+" "+C.b.v(d.as," ")).toLowerCase()
return C.a.l(x,"suttacentral")||C.a.l(x,"bilara")||C.a.l(x,"no generative ai")||C.a.l(x,"no-ai")||C.a.l(x,"no ai training")},
b3U(a4,a5,a6,a7){var x=0,w=A.F(y.V),v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3
var $async$b3U=A.B(function(a8,a9){if(a8===1)return A.C(a9,w)
for(;;)switch(x){case 0:a3=B.a4v(a4,a6,3,15)
if(a7==null){v=new B.a4r(a3,null,C.k,C.d,D.a2l,null,!1)
x=1
break}u=a4.a
if(B.eoe(u))throw A.t(A.a6('Source rights for "'+u.a+'" prohibit generative-AI processing; use deterministic offline profiling (folio profile) instead.'))
x=3
return A.p(a7.a27('You are documenting a scholarly annotated text corpus for human philologists and AI query agents (Doc4CF style).\nYou receive ONLY a compact measured schema profile (node types, hierarchy overlap matrix, feature distributions, sample attested nodes).\nReturn strictly valid JSON with this shape:\n{\n  "overview": "2-4 sentence factual summary of the corpus structure and layers",\n  "featureExplanations": { "<featureName>": "plain-language explanation of cryptic tags/codes" },\n  "disambiguationNotes": ["concise caveat about overlapping hierarchies, sparse features, or tag ambiguity"],\n  "queryRecipes": [\n    { "title": "short description", "query": "valid CrispFolio GraphQuery template using ONLY listed node types, features, and edges" }\n  ]\n}\nRules:\n- Never invent node types, feature names, feature values, or edge names not present in the input profile.\n- Never extrapolate corpus counts beyond what is explicitly measured.\n- Keep GraphQuery templates concise (indentation = containment `[[`, `a <> b` = crossing boundary, `a <k: b` = within k slots before, `a # b` = distinct nodes, `a .feat. b` / `a .f1!=f2. b` = cross-node feature comparison, `-edge>` / `<edge>` = edges, `/without/`, `/with/ ... /or/`, `/where/ ... /have/ ... /-/` = quantifiers).\n',A.cT(a3.G(),null,"  ")),$async$b3U)
case 3:t=a9
s=C.a.n(t)
r=A.r("```(?:json)?\\s*([\\s\\S]*?)```",!0,!1,!1,!1).aa(s)
u=r==null?null:r.b[1]
q=C.a.n(u==null?s:u)
p=C.a.aC(q,"{")
o=C.a.fO(q,"}")
if(p<0||o<=p)A.J(A.af("LLM response did not contain a JSON object",null,null))
n=C.p.b4(C.a.M(q,p,o+1),null)
u=y.f
if(!u.b(n))A.J(D.aQm)
if(typeof n.h(0,"overview")=="string"){m=n.h(0,"overview")
m.toString
l=C.a.n(A.Y(m))}else l=null
m=y.N
k=A.n(m,m)
j=n.h(0,"featureExplanations")
if(u.b(j))for(m=j.gaf(),m=m.gB(m);m.k();){i=m.gp()
h=i.b
if(typeof h=="string"&&C.a.n(h).length!==0)k.i(0,i.a,C.a.n(h))}m=A.a([],y.s)
g=n.h(0,"disambiguationNotes")
i=y.j
if(i.b(g))for(h=J.A(g);h.k();){f=h.gp()
if(typeof f=="string"&&C.a.n(f).length!==0)m.push(C.a.n(f))}e=A.m4(a4,a6)
d=A.a([],y.A)
a0=n.h(0,"queryRecipes")
if(i.b(a0))for(i=J.A(a0);i.k();){f=i.gp()
if(!u.b(f))continue
h=A.U(f.h(0,"title"))
a1=C.a.n(h==null?"":h)
h=A.U(f.h(0,"query"))
a2=C.a.n(h==null?"":h)
if(a1.length===0||a2.length===0)continue
d.push(B.ev3(e,"ai-generated / unreviewed",a2,a1))}u=a7.gff()
v=new B.a4r(a3,l,k,m,d,u,!0)
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$b3U,w)},
a4r:function a4r(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bcy:function bcy(){},
bcz:function bcz(){},
bcv:function bcv(){},
bcw:function bcw(){},
bcx:function bcx(){},
a1V(d,e,f,g,h){var x=0,w=A.F(y.P),v,u,t,s,r,q,p,o
var $async$a1V=A.B(function(i,j){if(i===1)return A.C(j,w)
for(;;)switch(x){case 0:p=A.a68(e)
o=p.a.r
if(!(g?o.gcJ()===C.b4:o.gcJ()!==C.aU))throw A.t(A.a6("This layer is unavailable in this edition of the app."))
if(f!=null&&p.b!==f)throw A.t(A.a6("This layer belongs to a different edition."))
o=p.b
x=3
return A.p(d.ap(o),$async$a1V)
case 3:u=j
A.dPJ(u,p)
x=4
return A.p(d.G7(o),$async$a1V)
case 4:t=j
s=J.bh(t)
r=s.eU(t,new B.dOn(p))
q=A.L(r,r.$ti.j("I.E"))
if(!h&&q.length!==s.gq(t))throw A.t(A.a6("This annotation layer is already attached."))
s=A.L(q,y.P)
s.push(p)
A.m4(u,s)
x=5
return A.p(d.H3(o,e),$async$a1V)
case 5:v=p
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$a1V,w)},
oR(d,e,f){var x=0,w=A.F(y.a),v,u,t,s,r,q
var $async$oR=A.B(function(g,h){if(g===1)return A.C(h,w)
for(;;)switch(x){case 0:if(!(d instanceof A.dq)){v=C.fc
x=1
break}x=3
return A.p(d.G7(e),$async$oR)
case 3:u=h
if(!f){v=u
x=1
break}t=A.a([],y.h)
for(s=J.A(u);s.k();){r=s.gp()
q=r.a.r.gcJ()
if(q===C.b4)t.push(r)}v=t
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$oR,w)},
dOn:function dOn(d){this.a=d}},D
J=c[1]
A=c[0]
C=c[2]
B=a.updateHolder(c[175],B)
D=c[205]
B.a8g.prototype={
G(){var x=this
return A.Q(["type",x.a,"count",x.b,"minSlots",x.c,"medianSlots",x.d,"maxSlots",x.e,"discontinuousCount",x.f,"samples",x.r],y.N,y.X)}}
B.GZ.prototype={
G(){var x=this
return A.Q(["typeA",x.a,"typeB",x.b,"relation",x.c,"nestedAB",x.d,"nestedBA",x.e,"crossingCount",x.f],y.N,y.X)}}
B.MQ.prototype={
G(){var x,w,v,u,t,s,r,q=this,p=y.N,o=y.X,n=A.n(p,o)
n.i(0,"name",q.a)
n.i(0,"kind",q.b)
n.i(0,"valueType",q.c)
n.i(0,"populatedCount",q.d)
n.i(0,"coverage",A.cn(C.i.K(q.e,4)))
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
B.yw.prototype={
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
B.bcV.prototype={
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
p.i(0,"summary",A.Q(["slotType",s.c,"slotCount",s.d,"nodeCount",s.e,"passageCount",s.f,"nodeTypeCount",q.length,"featureCount",w.length,"edgeCount",v.length],r,y.K))
r=s.Q
if(r.gaA(r))p.i(0,"config",r)
p.i(0,"textFormats",s.gmh())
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
gmh(){var x,w,v,u=y.N,t=A.n(u,u)
for(x=this.Q.gaf(),x=x.gB(x);x.k();){w=x.gp()
v=w.a
if(C.a.H(v,"fmt:")&&v.length>4)t.i(0,C.a.a_(v,4),w.b)}if(t.a===0)t.i(0,"text-orig-full","{text}{after}")
return A.fF(t,u,u)},
e3(){var x,w,v,u,t,s,r,q,p,o,n,m=this,l=", ",k=m.a,j=k.y
j=j==null?"":" (`"+j+"`)"
x=m.b?"native `FOLIO1` corpus graph":"projected `FOLIO1` pack"
x="# "+k.b+" (`"+k.a+"`)\n\n"+("- **Language:** `"+k.f+"`\n")+("- **Licence:** `"+k.r.a+"` \u2014 "+k.w+"\n")+("- **Source:** "+k.x+j+"\n")+("- **Graph:** "+x+" \u2014 "+m.d+" `"+m.c+"` slots, "+m.e+" total nodes, "+m.f+" passages\n")
k=m.as
k=k.length!==0?x+("- **Overlays:** "+new A.W(k,new B.bd2(),A.P(k).j("W<1,b>")).v(0,l)+"\n"):x
j=m.gmh()
if(j.gaA(j)){j=m.gmh().gaf()
j=k+("- **Text formats:** "+j.d7(j,new B.bd3(),y.N).v(0,l)+"\n")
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
p.cH(s,0,5,r.c)
q=k+("| `"+t.a+"` | "+t.b+" | `"+t.c+"` | "+t.d+" | "+t.f+" | "+new A.W(p,new B.bd4(),q.j("W<X.E,b>")).v(0,l)+" | "+t.x+" |\n")}j=m.y
x=j.length
if(x!==0){k+="\n## Edge Features\n\n| Edge | Values | Count | Top labels | Description |\n|---|---|---:|---|---|\n"
for(w=0;w<j.length;j.length===x||(0,A.k)(j),++w,k=q){o=j[w]
s=o.r
r=A.P(s)
q=r.j("bs<1>")
p=new A.bs(s,0,5,q)
p.cH(s,0,5,r.c)
q=k+("| `"+o.a+"` | `"+o.c+"` | "+o.d+" | "+new A.W(p,new B.bd5(),q.j("W<X.E,b>")).v(0,l)+" | "+o.x+" |\n")}}j=m.z
x=j.length
if(x!==0){k+="\n## Verified Example Queries (`measured`)\n\n"
for(w=0;w<x;++w,k=s){n=j[w]
s=n.c?A.l(n.e)+" hits":"error: "+A.l(n.r)
s=k+("### "+n.a+" ("+s+")\n")+"```text\n"+(n.b+"\n")+"```\n\n"}}return k.charCodeAt(0)==0?k:k}}
B.a67.prototype={
h(d,e){return this.a[e]},
aU9(d,e,f){var x,w,v,u,t,s,r,q,p,o,n,m=this.a,l=y.N,k=A.n(l,y.X)
k.i(0,"ref",d.r4(C.b.gA(m)))
x=A.a([],y.J)
for(w=m.length,v=y.K,u=0;u<w;++u){t=m[u]
s=A.n(l,v)
s.i(0,"id",t)
s.i(0,"type",d.kz(t))
s.i(0,"firstSlot",d.iC(t))
s.i(0,"lastSlot",d.jV(t))
if(!d.ty(t))s.i(0,"discontinuous",!0)
s.i(0,"text",d.Fu(t,f))
r=e.length
if(r!==0){q=A.n(l,l)
for(p=0;p<e.length;e.length===r||(0,A.k)(e),++p){o=e[p]
n=d.lh(o,t)
if(n!=null)q.i(0,o,n)}s.i(0,"features",q)}x.push(s)}k.i(0,"nodes",x)
m=this.b
if(m.gaA(m))k.i(0,"aliases",m)
return k}}
B.bln.prototype={
G(){var x,w,v,u,t,s=this,r=s.c,q=A.w(r).j("a7<1,2>"),p=A.L(new A.a7(r,q),q.j("I.E"))
C.b.a3(p,new B.blo())
r=y.N
q=A.n(r,y.X)
q.i(0,"totalMatches",s.a)
q.i(0,"groupBy",s.b)
x=A.a([],y.J)
for(w=p.length,v=y.K,u=0;u<p.length;p.length===w||(0,A.k)(p),++u){t=p[u]
x.push(A.Q(["value",t.a,"count",t.b],r,v))}q.i(0,"counts",x)
r=s.d
if(r!=null)q.i(0,"crossBy",r)
r=s.e
if(r!=null)q.i(0,"matrix",r)
return q}}
B.t1.prototype={
Z(){return"_PredOp."+this.b}}
B.rZ.prototype={
oo(d,e){var x,w,v,u,t=this,s=t.a
if(s==="discontinuous"){s=d.ty(e)
x=t.c
if(x.length!==0)w=C.b.gA(x)==="true"||C.b.gA(x)==="1"||C.b.gA(x)==="yes"
else w=!1
s=!s===w
return t.b===D.P1?!s:s}switch(t.b.a){case 9:return d.lh(s,e)!=null
case 10:return d.lh(s,e)==null
case 0:v=d.lh(s,e)
if(v==null)return!1
return C.b.S(t.c,new B.cjF(v))
case 1:v=d.lh(s,e)
if(v==null)return!0
return!C.b.S(t.c,new B.cjG(v))
case 2:v=d.lh(s,e)
if(v==null)return!1
return C.b.S(t.c,new B.cjH(A.aJ(v,d.a.a.f),d))
case 3:v=d.lh(s,e)
if(v!=null){s=t.f.b
s=s.test(v)}else s=!1
return s
case 4:u=d.TE(s,e)
if(u!=null){s=t.d
s.toString
s=u>s}else s=!1
return s
case 5:u=d.TE(s,e)
if(u!=null){s=t.d
s.toString
s=u>=s}else s=!1
return s
case 6:u=d.TE(s,e)
if(u!=null){s=t.d
s.toString
s=u<s}else s=!1
return s
case 7:u=d.TE(s,e)
if(u!=null){s=t.d
s.toString
s=u<=s}else s=!1
return s
case 8:u=d.TE(s,e)
s=!1
if(u!=null){x=t.d
x.toString
if(u>=x){s=t.e
s.toString
s=u<=s}}return s}}}
B.kC.prototype={
Z(){return"_RelKind."+this.b}}
B.Bp.prototype={
gaQp(){var x,w=this.c
A:{x=D.Pd===w||D.Pg===w||D.Ph===w||D.P8===w||D.Di===w||D.P9===w||D.Pa===w||D.Pb===w||D.Pc===w
break A}return!x},
bN9(d,e,f){var x,w,v,u,t,s,r,q=this,p=q.c,o=p.a
switch(o){case 0:return d.ta(e,f)
case 1:return d.ta(f,e)
case 2:return d.Uq(e,f)
case 3:return d.bQo(e,f)
case 4:return d.ap5(e,f)
case 5:return!d.Uq(e,f)
case 6:x=d.iC(f)-d.jV(e)-1
return x>=0&&x<=q.w
case 7:x=d.iC(e)-d.jV(f)-1
return x>=0&&x<=q.w
case 8:return d.jV(e)<d.iC(f)
case 9:return d.iC(e)>d.jV(f)
case 10:return Math.abs(d.iC(e)-d.iC(f))<=q.w
case 11:return Math.abs(d.jV(e)-d.jV(f))<=q.w
case 12:p=q.w
return Math.abs(d.iC(e)-d.iC(f))<=p&&Math.abs(d.jV(e)-d.jV(f))<=p
case 13:return e!==f
case 14:return q.a_r(d,e,f,!0)
case 15:return q.a_r(d,e,f,!1)
case 16:return q.a_r(d,e,f,!0)||q.a_r(d,e,f,!1)
case 17:case 18:case 19:case 20:case 21:case 22:w=q.x
w.toString
v=d.lh(w,e)
w=q.y
w.toString
u=d.lh(w,f)
if(v==null||u==null)return!1
if(p===D.Dh)return v===u
if(p===D.Di)return v!==u
t=A.bb(v,null)
s=A.bb(u,null)
r=t!=null&&s!=null?C.h.P(t,s):C.a.P(v,u)
switch(o){case 19:p=r<0
break
case 20:p=r<=0
break
case 21:p=r>0
break
case 22:p=r>=0
break
default:p=!1
break}return p}},
aaU(d){var x=this.e
if(x.length===0)return!0
if(d==null)return!1
return C.b.S(x,new B.cRv(d))},
a_r(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i=this,h=i.d
h.toString
x=i.f
if(x===1&&i.r===1){w=g?d.yF(h,e):d.SL(h,e)
for(h=w.length,v=0;v<w.length;w.length===h||(0,A.k)(w),++v){u=w[v]
if((g?u.b:u.a)===f&&i.aaU(u.c))return!0}return!1}t=y.S
s=A.bD([e],t)
r=A.T(t)
q=i.r
p=1
for(;;){if(!(p<=q&&s.a!==0))break
o=A.T(t)
for(n=s.$ti,m=new A.dl(s,s.r,n.j("dl<1>")),m.c=s.e,l=p>=x,n=n.c;m.k();){k=m.d
if(k==null)k=n.a(k)
w=g?d.yF(h,k):d.SL(h,k)
for(k=w.length,v=0;v<w.length;w.length===k||(0,A.k)(w),++v){u=w[v]
if(!i.aaU(u.c))continue
j=g?u.b:u.a
if(l&&j===f)return!0
if(r.u(0,j))o.u(0,j)}}++p
s=o}return!1},
bZb(d,e,f,a0){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=this,g=h.c
switch((f?g:B.fmX(g)).a){case 0:return d.ala(e,a0)
case 1:return d.alb(e,a0)
case 2:case 4:x=d.Up(e,a0)
if(a0==null||d.kz(e)===a0){w=A.L(x,y.S)
w.push(e)
C.b.av(w)
return w}return x
case 3:w=A.a([],y.t)
for(v=d.Up(e,a0),u=v.length,t=0;t<v.length;v.length===u||(0,A.k)(v),++t){s=v[t]
if(d.Uq(e,s)&&!d.ta(e,s)&&!d.ta(s,e))w.push(s)}return w
case 6:w=d.b.a
if(w===0)return C.G
r=d.jV(e)+1
if(r>=w)return C.G
q=C.h.a5(r+h.w,r,w-1)
p=A.T(y.S)
for(o=r;o<=q;++o)for(w=d.Ln(o,a0),v=w.length,t=0;t<w.length;w.length===v||(0,A.k)(w),++t){s=w[t]
if(d.iC(s)===o)p.u(0,s)}w=A.L(p,p.$ti.c)
C.b.av(w)
return w
case 7:if(d.b.a===0)return C.G
q=d.iC(e)-1
if(q<0)return C.G
r=C.h.a5(q-h.w,0,q)
p=A.T(y.S)
for(o=r;o<=q;++o)for(w=d.Ln(o,a0),v=w.length,t=0;t<w.length;w.length===v||(0,A.k)(w),++t){s=w[t]
if(d.jV(s)===o)p.u(0,s)}w=A.L(p,p.$ti.c)
C.b.av(w)
return w
case 10:w=d.b.a
if(w===0)return C.G
n=d.iC(e)
v=h.w;--w
r=C.h.a5(n-v,0,w)
q=C.h.a5(n+v,0,w)
p=A.T(y.S)
for(o=r;o<=q;++o)for(w=d.Ln(o,a0),v=w.length,t=0;t<w.length;w.length===v||(0,A.k)(w),++t){s=w[t]
if(d.iC(s)===o)p.u(0,s)}w=A.L(p,p.$ti.c)
C.b.av(w)
return w
case 11:w=d.b.a
if(w===0)return C.G
n=d.jV(e)
v=h.w;--w
r=C.h.a5(n-v,0,w)
q=C.h.a5(n+v,0,w)
p=A.T(y.S)
for(o=r;o<=q;++o)for(w=d.Ln(o,a0),v=w.length,t=0;t<w.length;w.length===v||(0,A.k)(w),++t){s=w[t]
if(d.jV(s)===o)p.u(0,s)}w=A.L(p,p.$ti.c)
C.b.av(w)
return w
case 12:w=d.b.a
if(w===0)return C.G
m=d.iC(e)
l=d.jV(e)
v=h.w;--w
r=C.h.a5(m-v,0,w)
q=C.h.a5(m+v,0,w)
p=A.T(y.S)
for(o=r;o<=q;++o)for(w=d.Ln(o,a0),u=w.length,t=0;t<w.length;w.length===u||(0,A.k)(w),++t){s=w[t]
if(d.iC(s)===o&&Math.abs(d.jV(s)-l)<=v)p.u(0,s)}w=A.L(p,p.$ti.c)
C.b.av(w)
return w
case 14:return h.a13(d,e,!0,a0)
case 15:return h.a13(d,e,!1,a0)
case 16:w=A.cc(h.a13(d,e,!0,a0),y.S)
w.t(0,h.a13(d,e,!1,a0))
w=A.L(w,A.w(w).c)
C.b.av(w)
return w
case 17:if(f){w=h.x
w.toString
k=w}else{w=h.y
w.toString
k=w}if(f){w=h.y
w.toString
j=w}else{w=h.x
w.toString
j=w}i=d.lh(k,e)
if(i==null)return C.G
return d.alR(j,i,a0)
case 5:case 8:case 9:case 13:case 18:case 19:case 20:case 21:case 22:return null}},
a13(d,a0,a1,a2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f=this,e=f.d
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
for(o=v.$ti,n=new A.dl(v,v.r,o.j("dl<1>")),n.c=v.e,m=q>=t,o=o.c;n.k();){l=n.d
if(l==null)l=o.a(l)
k=a1?d.yF(e,l):d.SL(e,l)
for(l=k.length,j=0;j<k.length;k.length===l||(0,A.k)(k),++j){i=k[j]
if(!f.aaU(i.c))continue
h=a1?i.b:i.a
if(m)g=!s||d.kz(h)===a2
else g=!1
if(g)w.u(0,h)
if(u.u(0,h))p.u(0,h)}}++q
v=p}e=A.L(w,w.$ti.c)
C.b.av(e)
return e}}
B.Rw.prototype={
Z(){return"_QuantKind."+this.b}}
B.a_y.prototype={}
B.adH.prototype={
oo(d,e){var x,w,v=this.b
if(v!=="*"&&d.kz(e)!==v)return!1
for(v=this.d,x=v.length,w=0;w<v.length;v.length===x||(0,A.k)(v),++w)if(!v[w].oo(d,e))return!1
return!0}}
B.GW.prototype={
gamU(){var x,w,v,u,t,s,r,q,p,o=y.s,n=A.a([],o)
for(x=this.b,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v].b
if(u!=="*")n.push(u)}for(x=this.d,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){t=x[v]
u=A.a([],o)
s=t.c
if(s!=null)C.b.t(u,s.gamU())
for(r=t.d,q=r.length,p=0;p<r.length;r.length===q||(0,A.k)(r),++p)C.b.t(u,r[p].gamU())
C.b.t(n,u)}return n},
ga5N(){var x,w,v,u,t,s,r,q,p,o,n,m=A.T(y.N)
for(x=this.b,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)for(u=x[v].d,t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s){r=u[s].a
if(r!=="discontinuous")m.u(0,r)}for(x=this.c,w=x.length,u=y.s,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){q=x[v]
t=A.a([],u)
r=q.x
if(r!=null)t.push(r)
r=q.y
if(r!=null)t.push(r)
m.t(0,t)}for(x=this.d,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){p=x[v]
t=A.a([],u)
o=p.c
if(o!=null)C.b.t(t,o.ga5N())
for(r=p.d,n=r.length,s=0;s<r.length;r.length===n||(0,A.k)(r),++s)C.b.t(t,r[s].ga5N())
m.t(0,t)}return m},
ga5M(){var x,w,v,u,t,s,r,q,p,o,n=A.T(y.N)
for(x=this.c,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v].d
if(u!=null)n.u(0,u)}for(x=this.d,w=x.length,u=y.s,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){t=x[v]
s=A.a([],u)
r=t.c
if(r!=null)C.b.t(s,r.ga5M())
for(q=t.d,p=q.length,o=0;o<q.length;q.length===p||(0,A.k)(q),++o)C.b.t(s,q[o].ga5M())
n.t(0,s)}return n},
tZ(d){var x,w,v,u,t,s,r,q,p=this,o=null,n=d.b.d,m=A.d9(n,A.P(n).c)
for(n=p.b,x=n.length,w=0;w<n.length;n.length===x||(0,A.k)(n),++w){v=n[w].b
if(v!=="*"&&!m.l(0,v))throw A.t(A.af('Unknown node type "'+v+'". Available node types: '+C.b.v(d.galQ(),", "),o,o))}n=d.gr0()
u=A.d9(n,A.P(n).c)
for(x=p.ga5N(),x=A.bI(x,x.r,A.w(x).c),v=x.$ti.c;x.k();){t=x.d
if(t==null)t=v.a(t)
if(!u.l(0,t))throw A.t(A.af('Unknown feature "'+t+'". Available features: '+C.b.v(n,", "),o,o))}n=d.gtj()
s=A.d9(n,A.P(n).c)
for(n=p.ga5M(),n=A.bI(n,n.r,A.w(n).c),x=n.$ti.c;n.k();){v=n.d
if(v==null)v=x.a(v)
if(!s.l(0,v)){n=C.b.gX(d.gtj())?"none":C.b.v(d.gtj(),", ")
throw A.t(A.af('Unknown edge "'+v+'". Available edges: '+n,o,o))}}for(n=p.d,x=n.length,w=0;w<n.length;n.length===x||(0,A.k)(n),++w){r=n[w]
v=r.c
if(v!=null)v.tZ(d)
for(v=r.d,t=v.length,q=0;q<v.length;v.length===t||(0,A.k)(v),++q)v[q].tZ(d)}},
a6g(d,e,f,g){return new A.b7(this.c3u(d,e,f,g),y.Z)},
aTO(d,e){return this.a6g(d,null,e,0)},
c3u(d,e,f,g){var x=this
return function(){var w=d,v=e,u=f,t=g
var s=0,r=2,q=[],p,o,n,m,l,k,j,i,h,a0,a1,a2,a3,a4,a5
return function $async$a6g(a6,a7,a8){if(a7===1){q.push(a8)
s=r}for(;;)switch(s){case 0:x.tZ(w)
if(x.b.length===0){s=1
break}p=x.I6(w,null,v)
o=new A.aQ(p.a(),p.$ti.j("aQ<1>")),n=y.S,m=y.N,l=x.e,k=A.w(l).j("dh<1,2>"),j=v==null,i=0,h=0
case 3:if(!o.k()){s=4
break}a0=o.b
a1=j?null:v.$0()
if(a1==null?!1:a1){s=4
break}if(i<t){++i
s=3
break}a1=A.n(m,n)
for(a2=new A.dh(l,l.r,l.e,k),a3=J.aa(a0);a2.k();){a4=a2.d
a1.i(0,a4.a,a3.h(a0,a4.b))}a5=A.dI(a0,!1,n)
a5.$flags=3
s=5
return a6.b=new B.a67(a5,A.fF(a1,m,n)),1
case 5:++h
if(h>=u){s=4
break}s=3
break
case 4:case 1:return 0
case 2:return a6.c=q.at(-1),3}}}},
aiS(d,e){var x,w,v,u
this.tZ(d)
if(this.b.length===0)return 0
for(x=this.I6(d,null,e),x=new A.aQ(x.a(),x.$ti.j("aQ<1>")),w=e==null,v=0;x.k();){u=w?null:e.$0()
if(u==null?!1:u)break;++v}return v},
aiR(d){return this.aiS(d,null)},
ahi(d,e,f,a0,a1,a2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=this,g=null
h.tZ(d)
if(a2<0||a2>=h.b.length)throw A.t(A.eR(a2,0,h.b.length-1,"nodeIndex",g))
x=f==null?a2:f
w=e==null
v=!w
if(v)u=x<0||x>=h.b.length
else u=!1
if(u)throw A.t(A.eR(x,0,h.b.length-1,"crossNodeIndex",g))
t=new B.blz(d)
u=y.N
s=y.S
r=A.n(u,s)
q=w?g:A.n(u,y.c)
for(w=h.I6(d,g,a1),w=new A.aQ(w.a(),w.$ti.j("aQ<1>")),p=a1==null,o=0;w.k();){n=w.b
m=p?g:a1.$0()
if(m==null?!1:m)break;++o
m=J.aa(n)
l=t.$2(m.h(n,a2),a0)
k=r.h(0,l)
r.i(0,l,(k==null?0:k)+1)
if(v){j=t.$2(m.h(n,x),e)
i=q.h(0,l)
if(i==null){i=A.n(u,s)
q.i(0,l,i)}n=i.h(0,j)
i.i(0,j,(n==null?0:n)+1)}}return new B.bln(o,a0,r,e,q)},
bKK(d,e,f,g,h){return this.ahi(d,e,f,g,null,h)},
I6(d,e,f){return new A.b7(this.bir(d,e,f),y.T)},
bir(d,e,f){var x=this
return function(){var w=d,v=e,u=f
var t=0,s=2,r=[],q,p,o,n,m,l,k,j,i,h,g,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6
return function $async$I6(b7,b8,b9){if(b8===1){r.push(b9)
t=s}for(;;)A:switch(t){case 0:b1=x.b
b2=b1.length
b3=A.aE(b2,null,!1,y.u)
b4=w.b.c
b5=y.S
b6=A.aE(b2,b4,!1,b5)
for(q=y.t,p=0;p<b2;++p){if(p===0&&v!=null){if(!b1[0].oo(w,v)){t=1
break A}b3[0]=A.a([v],q)
b6[0]=1
continue}o=B.fdW(w,b1[p])
if(o!=null){n=o.length
if(n===0){t=1
break A}b3[p]=o
b6[p]=n}else{n=b1[p].b
n=n==="*"?b4:w.a4H(n)
b6[p]=n
if(n===0){t=1
break A}}}m=A.a([],q)
l=A.T(b5)
k=v!=null?0:new B.blu(b2,b6).$0()
m.push(k)
l.u(0,k)
for(b1=x.c;m.length<b2;){for(j=null,i=0,p=0;p<b2;++p){if(l.l(0,p))continue
h=C.b.S(b1,new B.blv(p,l))?C.h.ao(b6[p],4):b6[p]+1e5
if(j==null||h<i){i=h
j=p}}j.toString
m.push(j)
l.u(0,j)}g=J.dO(b2,y.W)
for(b4=y.p,a0=0;a0<b2;++a0)g[a0]=A.a([],b4)
a1=A.aE(b2,null,!1,y.R)
a2=J.dO(b2,y.x)
for(b4=y.l,a3=0;a3<b2;++a3)a2[a3]=A.a([],b4)
a4=A.T(b5)
for(b4=x.d,a5=0;a5<b2;++a5){a6=m[a5]
for(q=b1.length,a7=0;a7<b1.length;b1.length===q||(0,A.k)(b1),++a7){a8=b1[a7]
n=a8.a
if(!(n===a6&&a4.l(0,a8.b)))a9=a8.b===a6&&a4.l(0,n)
else a9=!0
if(a9){g[a5].push(a8)
if(a8.gaQp())if(a1[a5]==null)a1[a5]=a8}}a4.u(0,a6)
for(q=b4.length,a7=0;a7<b4.length;b4.length===q||(0,A.k)(b4),++a7){b0=b4[a7]
if(b0.a===a6)a2[a5].push(b0)}}t=3
return b7.fe(new B.blw(x,u,b2,A.aE(b2,-1,!1,b5),m,a1,w,b3,g,a2).$1(0))
case 3:case 1:return 0
case 2:return b7.c=r.at(-1),3}}}}}
B.aNv.prototype={}
B.EI.prototype={
hA(){var x,w,v,u,t,s,r=A.x(this.a,"\r\n","\n").split("\n"),q=A.a([],y.m)
for(x=0;x<r.length;++x){w=r[x]
v=C.a.n(w)
if(v.length===0||C.a.H(v,"#"))continue
u=w.length
t=0
for(;;){if(t<u){s=w[t]
s=s===" "||s==="\t"}else s=!1
if(!s)break
t+=w[t]==="\t"?2:1}q.push(new B.aNv(t,v,x+1))}u=q.length
if(u===0)throw A.t(D.aMm)
return this.YH(q,0,u,null)},
YH(c6,c7,c8,c9){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8=this,b9=null,c0=A.a([],y._),c1=A.a([],y.p),c2=A.a([],y.l),c3=y.S,c4=A.n(y.N,c3),c5=A.a([],y.n)
if(c9!=null){c0.push(new B.adH(c9,D.cKF))
c5.push(C.Mf)}for(x=y.I,w=y.k,v=y.E,u=y.t,t=c7;t<c8;){s=c6[t]
r=s.b
if(r==="/have/"||r==="/-/")throw A.t(A.af("Line "+s.c+': Unexpected "'+r+'" outside quantifier',b9,b9))
if(r==="/without/"||r==="/with/"||r==="/or/"||r==="/where/"){q=s.a
for(;;){if(!(c5.length!==0&&C.b.gN(c5).a>q))break
c5.pop()}if(c5.length===0)throw A.t(A.af("Line "+s.c+': "'+r+'" must follow or be indented under a node',b9,b9))
p=C.b.gN(c5).b
switch(r){case"/without/":q=D.Df
break
case"/with/":q=D.Dg
break
case"/where/":q=D.vt
break
default:q=D.P2
break}o=A.a([q],v)
n=A.a([],u)
l=t+1
k=q!==D.P2
j=q===D.Dg
i=!j
h=q!==D.Df
g=q===D.vt
f=l
e=-1
for(;;){if(!(f<c8)){m=-1
break}d=c6[f]
a0=d.b
if(a0==="/without/")o.push(D.Df)
else if(a0==="/with/")o.push(D.Dg)
else if(a0==="/where/")o.push(D.vt)
else if(a0==="/have/"){if(o.length===1&&g){if(e>=0)throw A.t(A.af("Line "+d.c+': Duplicate "/have/" in /where/ quantifier',b9,b9))
e=f}else if(C.b.gN(o)!==D.vt)throw A.t(A.af("Line "+c6[f].c+': "/have/" requires a matching /where/ quantifier',b9,b9))}else if(a0==="/or/"){if(o.length===1){d=!0
if(i)if(h)d=g&&e>=0}else d=!1
if(d)n.push(f)
else if(!(C.b.gN(o)===D.Dg||C.b.gN(o)===D.Df||C.b.gN(o)===D.vt))o.push(D.P2)}else if(a0==="/-/"){o.pop()
if(o.length===0){m=f
break}}else{if(o.length===1)d=(!k||j)&&a0==="||"
else d=!1
if(d)n.push(f)}++f}if(m<0)throw A.t(A.af("Line "+s.c+': Unclosed quantifier "'+r+'" (missing /-/)',b9,b9))
if(g){if(e<0)throw A.t(A.af("Line "+s.c+': /where/ quantifier is missing "/have/" before /-/',b9,b9))
a1=b8.YH(c6,l,e,c0[p].b)
k=a1.b
if(k.length<2)throw A.t(A.af("Line "+s.c+": /where/ antecedent must declare at least one node",b9,b9))
a2=k[1].b
a3=A.a([],w)
a4=e+1
k=A.L(n,c3)
k.push(m)
j=k.length
a5=0
for(;a5<k.length;k.length===j||(0,A.k)(k),++a5){a6=k[a5]
a3.push(b8.YH(c6,a4,a6,a2))
a4=a6+1}c2.push(new B.a_y(p,q,a1,a3))}else{a3=A.a([],w)
k=A.L(n,c3)
k.push(m)
j=k.length
a4=l
a5=0
for(;a5<k.length;k.length===j||(0,A.k)(k),++a5){a6=k[a5]
a3.push(b8.YH(c6,a4,a6,c0[p].b))
a4=a6+1}c2.push(new B.a_y(p,q,b9,a3))}t=m+1
continue}a7=b8.bH4(r,c4)
if(a7!=null){c1.push(a7);++t
continue}q=s.a
for(;;){if(!(c5.length!==0&&C.b.gN(c5).a>=q))break
c5.pop()}p=c5.length===0?b9:C.b.gN(c5).b
k=s.c
a8=b8.bGG(r,k)
if(a8.length===0){++t
continue}a9=b8.aHz(C.b.gA(a8))
if(a9!=null){if(p==null)throw A.t(A.af("Line "+k+': Leading relation "'+C.b.gA(a8)+'" requires a parent node',b9,b9))
b0=a9
b1=1}else{b0=b9
b1=0}if(b1>=a8.length)throw A.t(A.af("Line "+k+": Expected node type after relation",b9,b9))
b2=b1+1
b3=a8[b1]
b4=C.a.aC(b3,":")
if(b4>0&&b4<b3.length-1){b5=C.a.M(b3,0,b4)
b3=C.a.a_(b3,b4+1)}else b5=b9
b6=A.a([],x)
for(a0=b2;a0<a8.length;++a0)b6.push(b8.bwO(a8[a0],k))
b7=c0.length
c0.push(new B.adH(b3,b6))
if(b5!=null)c4.i(0,b5,b7)
if(p!=null)if(b0!=null)c1.push(new B.Bp(p,b7,b0.a,b0.b,b0.c,b0.d,b0.e,b0.f,b0.r,b0.w))
else c1.push(new B.Bp(p,b7,D.P4,b9,C.d,1,1,0,b9,b9))
c5.push(new A.f(q,b7));++t}return new B.GW(c0,c1,c2,c4)},
bH4(d,e){var x,w,v,u=C.a.bk(d,A.r("\\s+",!0,!1,!1,!1))
if(u.length!==3)return null
x=e.h(0,u[0])
w=e.h(0,u[2])
if(x==null||w==null)return null
v=this.aHz(u[1])
if(v==null)return null
return new B.Bp(x,w,v.a,v.b,v.c,v.d,v.e,v.f,v.r,v.w)},
aHz(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=null
A:{if("[["===d){x=D.P4
break A}if("]]"===d){x=D.atl
break A}if("&&"===d){x=D.atp
break A}if("<>"===d){x=D.atq
break A}if("=="===d){x=D.atr
break A}if("||"===d){x=D.Pd
break A}if("<:"===d){x=D.Pe
break A}if(":>"===d){x=D.Pf
break A}if("<<"===d){x=D.Pg
break A}if(">>"===d){x=D.Ph
break A}if("=:"===d){x=D.P5
break A}if(":="===d){x=D.P6
break A}if("::"===d){x=D.P7
break A}if("#"===d||"!="===d){x=D.P8
break A}x=h
break A}if(x!=null)return new B.uA(x,h,C.d,1,1,0,h,h)
w=A.r("^<(\\d+):$",!0,!1,!1,!1).aa(d)
if(w!=null){x=w.b[1]
x.toString
return new B.uA(D.Pe,h,C.d,1,1,A.bi(x,h,h),h,h)}v=A.r("^:(\\d+)>$",!0,!1,!1,!1).aa(d)
if(v!=null){x=v.b[1]
x.toString
return new B.uA(D.Pf,h,C.d,1,1,A.bi(x,h,h),h,h)}u=A.r("^=(\\d+):$",!0,!1,!1,!1).aa(d)
if(u!=null){x=u.b[1]
x.toString
return new B.uA(D.P5,h,C.d,1,1,A.bi(x,h,h),h,h)}t=A.r("^:(\\d+)=$",!0,!1,!1,!1).aa(d)
if(t!=null){x=t.b[1]
x.toString
return new B.uA(D.P6,h,C.d,1,1,A.bi(x,h,h),h,h)}s=A.r("^:(\\d+):$",!0,!1,!1,!1).aa(d)
if(s!=null){x=s.b[1]
x.toString
return new B.uA(D.P7,h,C.d,1,1,A.bi(x,h,h),h,h)}r=A.r("^-([A-Za-z0-9_.:-]+)(?:\\[([^\\]]+)\\])?(?:\\*(\\d+)(?:\\.\\.(\\d+))?)?>$",!0,!1,!1,!1).aa(d)
if(r!=null){x=r.b
q=x[3]
if(q==null)p=1
else{q=q
q.toString
p=A.bi(q,h,h)}q=x[4]
if(q==null)o=x[3]==null?1:p
else{q=q
q.toString
o=A.bi(q,h,h)}q=x[1]
x=x[2]
x=x==null?C.d:A.a(x.split("|"),y.s)
return new B.uA(D.atm,q,x,p,o,0,h,h)}n=A.r("^<([A-Za-z0-9_.:-]+)(?:\\[([^\\]]+)\\])?(?:\\*(\\d+)(?:\\.\\.(\\d+))?)?-$",!0,!1,!1,!1).aa(d)
if(n!=null){x=n.b
q=x[3]
if(q==null)p=1
else{q=q
q.toString
p=A.bi(q,h,h)}q=x[4]
if(q==null)o=x[3]==null?1:p
else{q=q
q.toString
o=A.bi(q,h,h)}q=x[1]
x=x[2]
x=x==null?C.d:A.a(x.split("|"),y.s)
return new B.uA(D.atn,q,x,p,o,0,h,h)}m=A.r("^<([A-Za-z0-9_.:-]+)(?:\\[([^\\]]+)\\])?(?:\\*(\\d+)(?:\\.\\.(\\d+))?)?>$",!0,!1,!1,!1).aa(d)
if(m!=null){x=m.b
q=x[3]
if(q==null)p=1
else{q=q
q.toString
p=A.bi(q,h,h)}q=x[4]
if(q==null)o=x[3]==null?1:p
else{q=q
q.toString
o=A.bi(q,h,h)}q=x[1]
x=x[2]
x=x==null?C.d:A.a(x.split("|"),y.s)
return new B.uA(D.ato,q,x,p,o,0,h,h)}l=A.r("^\\.([A-Za-z0-9_:-]+)\\.$",!0,!1,!1,!1).aa(d)
if(l!=null){x=l.b[1]
x.toString
return new B.uA(D.Dh,h,C.d,1,1,0,x,x)}k=A.r("^\\.([A-Za-z0-9_:-]+)(!=|#|<=|>=|=|<|>)([A-Za-z0-9_:-]*)\\.$",!0,!1,!1,!1).aa(d)
if(k!=null){x=k.b
q=x[1]
q.toString
j=x[2]
j.toString
x=x[3]
if(x.length===0)i=q
else{x=x
x.toString
i=x}B:{if("="===j){x=D.Dh
break B}if("!="===j||"#"===j){x=D.Di
break B}if("<"===j){x=D.P9
break B}if("<="===j){x=D.Pa
break B}if(">"===j){x=D.Pb
break B}if(">="===j){x=D.Pc
break B}x=h
break B}if(x!=null)return new B.uA(x,h,C.d,1,1,0,q,i)}return h},
bGG(d,e){var x,w,v,u,t,s,r=null,q=A.a([],y.s),p=new A.aP("")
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
bwO(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=null,g=': Expected integer in "'
if(C.a.H(d,"!")&&d.length>1)return new B.rZ(C.a.a_(d,1),D.atg,C.d,h,h,h)
x=C.a.ac(d,"/")
if(x&&!C.a.l(d,"~/")&&d.length>1)return new B.rZ(C.a.M(d,0,d.length-1),D.atg,C.d,h,h,h)
if(C.a.ac(d,"*")&&!C.a.l(d,"=")&&!C.a.l(d,"~")&&d.length>1)return new B.rZ(C.a.M(d,0,d.length-1),D.m5q,C.d,h,h,h)
w=C.a.aC(d,"~/")
if(w>0&&x&&d.length>w+2)return new B.rZ(C.a.M(d,0,w),D.m5k,C.d,h,h,A.r(C.a.M(d,w+2,d.length-1),!0,!1,!1,!1))
for(v=0;v<3;++v){x=D.bit[v]
u=x.a
t=x.b
s=C.a.aC(d,u)
if(s>0){r=C.a.M(d,0,s)
q=C.a.a_(d,s+u.length)
if(t===D.P1)return new B.rZ(r,t,A.a(q.split("|"),y.s),h,h,h)
p=A.bb(q,h)
if(p==null)throw A.t(A.af("Line "+e+': Expected integer after "'+u+'" in "'+d+'"',h,h))
return new B.rZ(r,t,C.d,p,h,h)}}o=C.a.aC(d,"=")
n=C.a.aC(d,"~")
m=C.a.aC(d,">")
l=C.a.aC(d,"<")
x=A.a([],y.G)
if(o>0)x.push(new A.f(o,"="))
if(n>0)x.push(new A.f(n,"~"))
if(m>0)x.push(new A.f(m,">"))
if(l>0)x.push(new A.f(l,"<"))
C.b.a3(x,new B.cn7())
if(x.length===0)throw A.t(A.af("Line "+e+': Invalid feature predicate "'+d+'"',h,h))
k=C.b.gA(x)
s=k.a
r=C.a.M(d,0,s)
q=C.a.a_(d,s+1)
switch(k.b){case"=":j=A.r("^(-?\\d+)\\.\\.(-?\\d+)$",!0,!1,!1,!1).aa(q)
if(j!=null){x=j.b
i=x[1]
i.toString
i=A.bi(i,h,h)
x=x[2]
x.toString
return new B.rZ(r,D.m5p,C.d,i,A.bi(x,h,h),h)}return new B.rZ(r,D.atf,A.a(q.split("|"),y.s),h,h,h)
case"~":return new B.rZ(r,D.ath,A.a(q.split("|"),y.s),h,h,h)
case">":p=A.bb(q,h)
if(p==null)throw A.t(A.af("Line "+e+g+d+'"',h,h))
return new B.rZ(r,D.m5l,C.d,p,h,h)
case"<":p=A.bb(q,h)
if(p==null)throw A.t(A.af("Line "+e+g+d+'"',h,h))
return new B.rZ(r,D.m5n,C.d,p,h,h)
default:throw A.t(A.af("Line "+e+': Unsupported predicate "'+d+'"',h,h))}}}
B.uA.prototype={}
B.a4r.prototype={
gc5H(){var x,w=this.a.z
w=A.L(new A.H(w,new B.bcy(),A.P(w).j("H<1>")),y.y)
x=this.e
C.b.t(w,new A.H(x,new B.bcz(),A.P(x).j("H<1>")))
return w},
ga5P(){var x=this.e
x=A.L(new A.H(x,new B.bcv(),A.P(x).j("H<1>")),y.y)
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
if(r.gaA(r))s.i(0,"featureExplanations",r)
r=t.d
if(r.length!==0)s.i(0,"disambiguationNotes",r)
r=y.d
x=A.a([],r)
for(w=t.e,v=C.b.gB(w),w=new A.aX(v,new B.bcw(),A.P(w).j("aX<1>"));w.k();)x.push(v.gp().G())
s.i(0,"verifiedRecipes",x)
if(t.ga5P().length!==0){r=A.a([],r)
for(x=t.ga5P(),w=x.length,u=0;u<x.length;x.length===w||(0,A.k)(x),++u)r.push(x[u].G())
s.i(0,"rejectedRecipes",r)}q.i(0,"aiAssisted",s)}return q},
e3(){var x,w,v,u,t,s=this,r=s.a.e3()
if(!s.r)return r.charCodeAt(0)==0?r:r
x=s.f
x=x==null?"":" (`"+x+"`)"
x=r+"---\n\n## AI-Assisted Explanations (`ai-generated / unreviewed`)\n\n"+("> **Provenance notice:** The notes below were generated by an LLM"+x+" from the measured schema profile above and have not been reviewed by an editor. Every query recipe below was executed against the local pack before inclusion.\n")+"\n"
r=s.b
r=r!=null&&r.length!==0?x+(r+"\n")+"\n":x
x=s.c
if(x.gaA(x)){r+="### Feature & Tag Explanations (`ai-generated / unreviewed`)\n\n"
for(x=x.gaf(),x=x.gB(x);x.k();r=w){w=x.gp()
w=r+("- **`"+w.a+"`:** "+w.b+"\n")}r+="\n"}x=s.d
w=x.length
if(w!==0){r+="### Disambiguation & Caveats (`ai-generated / unreviewed`)\n\n"
for(v=0;v<w;++v)r+="- "+x[v]+"\n"
r+="\n"}x=s.e
w=A.P(x).j("H<1>")
u=A.L(new A.H(x,new B.bcx(),w),w.j("I.E"))
x=u.length
if(x!==0){r+="### Verified Query Recipes (`ai-generated / unreviewed`, execution-checked)\n\n"
for(v=0;v<x;++v,r=w){t=u[v]
w=t.f
w=w==null?"":", e.g. `"+w+"`"
w=r+("#### "+t.a+" ("+A.l(t.e)+" hits"+w+")\n")+"```text\n"+(t.b+"\n")+"```\n\n"}}if(s.ga5P().length!==0){r+="### Rejected Candidate Queries (failed execution verification)\n\n"
for(x=s.ga5P(),w=x.length,v=0;v<w;++v){t=x[v]
r+="- **"+t.a+"**: rejected (`"+A.l(t.r)+"`)\n"}r+="\n"}return r.charCodeAt(0)==0?r:r}}
var z=a.updateTypes(["G(yw)","G(GW)","G(MQ)","e(GZ,GZ)","G(Bp)","G(GW,e)"])
B.bcW.prototype={
$2(d,e){return d+e},
$S:18}
B.bcX.prototype={
$2(d,e){var x=e.b,w=d.b
return x!==w?C.h.P(x,w):C.a.P(d.a,e.a)},
$S:37}
B.bcY.prototype={
$2(d,e){var x=e.b,w=d.b
return x!==w?C.h.P(x,w):C.a.P(d.a,e.a)},
$S:37}
B.bcZ.prototype={
$1(d){return this.a.a4H(d)>0},
$S:1}
B.bd_.prototype={
$1(d){return d!==this.a.b.b},
$S:1}
B.bd0.prototype={
$1(d){var x=d.a
return x==="pos"||x==="sp"},
$S:z+2}
B.bd1.prototype={
$2(d,e){return C.h.P(e.f,d.f)},
$S:z+3}
B.bd2.prototype={
$1(d){return"`"+d.a+"` ("+d.r.a+")"},
$S:135}
B.bd3.prototype={
$1(d){return"`"+d.a+"` (`"+d.b+"`)"},
$S:230}
B.bd4.prototype={
$1(d){var x=d.b,w="`"+d.c,v=""+d.a
return x==null?w+"` ("+v+")":w+"` ["+x+"] ("+v+")"},
$S:361}
B.bd5.prototype={
$1(d){return"`"+d.c+"` ("+d.a+")"},
$S:361}
B.blo.prototype={
$2(d,e){var x=e.b,w=d.b
return x!==w?C.h.P(x,w):C.a.P(d.a,e.a)},
$S:37}
B.cjF.prototype={
$1(d){return B.dxx(this.a,d)},
$S:1}
B.cjG.prototype={
$1(d){return B.dxx(this.a,d)},
$S:1}
B.cjH.prototype={
$1(d){return B.dxx(this.a,A.aJ(d,this.b.a.a.f))},
$S:1}
B.cRv.prototype={
$1(d){return B.dxx(this.a,d)},
$S:1}
B.blz.prototype={
$2(d,e){var x,w,v,u=this
if(e==="@type")return u.a.kz(d)
if(e==="@ref"){x=u.a.r4(d)
return x==null?"(none)":x}if(e==="@section"){w=u.a.r4(d)
if(w==null)w=""
v=C.a.aC(w,".")
if(v>0)x=C.a.M(w,0,v)
else x=w.length===0?"(none)":w
return x}x=u.a.lh(e,d)
return x==null?"(missing)":x},
$S:499}
B.blu.prototype={
$0(){var x,w,v,u
for(x=this.a,w=this.b,v=0,u=1;u<x;++u)if(w[u]<w[v])v=u
return v},
$S:8}
B.blv.prototype={
$1(d){var x,w
if(d.gaQp()){x=d.a
w=this.a
if(!(x===w&&this.b.l(0,d.b)))x=d.b===w&&this.b.l(0,x)
else x=!0}else x=!1
return x},
$S:z+4}
B.blw.prototype={
aVp(d){var x=this
return function(){var w=d
var v=0,u=2,t=[],s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,a0,a1,a2,a3,a4,a5,a6
return function $async$$1(a7,a8,a9){if(a8===1){t.push(a9)
v=u}for(;;)switch(v){case 0:a4=x.b
a5=a4==null
a6=a5?null:a4.$0()
if(a6==null?!1:a6){v=1
break}v=w===x.c?3:4
break
case 3:a4=A.L(x.d,y.S)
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
l=q.bZb(a6,o,p,m?null:n)
k=x.w
if(l!=null){j=k[s]
if(j!=null&&j.length<l.length){i=A.d9(l,A.P(l).c)
h=new A.H(j,i.gef(i),A.P(j).j("H<1>"))}else h=l}else{h=k[s]
if(h==null)h=m?A.kL(a6.b.c,null,y.S):a6.BW(n)}}else{h=x.w[s]
if(h==null){a6=r.b
n=x.r
h=a6==="*"?A.kL(n.b.c,null,y.S):n.BW(a6)}}g=x.x[w]
f=x.y[w]
a6=J.A(h),n=x.r,m=x.d,k=w+1
case 6:if(!a6.k()){v=7
break}e=a6.gp()
a0=a5?null:a4.$0()
if(a0==null?!1:a0){v=1
break}if(!r.oo(n,e)){v=6
break}m[s]=e
a0=g.length
a2=0
for(;;){if(!(a2<g.length)){a1=!0
break}a3=g[a2]
if(!a3.bN9(n,m[a3.a],m[a3.b])){a1=!1
break}g.length===a0||(0,A.k)(g);++a2}if(a1&&f.length!==0)for(a0=f.length,a2=0;a2<f.length;f.length===a0||(0,A.k)(f),++a2)if(!B.fdV(n,f[a2],e,a4)){a1=!1
break}v=a1?8:9
break
case 8:v=10
return a7.fe(x.$1(k))
case 10:case 9:v=6
break
case 7:m[s]=-1
case 1:return 0
case 2:return a7.c=t.at(-1),3}}}},
$1(d){return new A.b7(this.aVp(d),y.T)},
$S:2478}
B.blq.prototype={
$2(d,e){return!d.I6(this.a,e,this.b).gX(0)},
$S:z+5}
B.blr.prototype={
$1(d){return this.a.$2(d,this.b)},
$S:z+1}
B.bls.prototype={
$1(d){return this.a.$2(d,this.b)},
$S:z+1}
B.blt.prototype={
$1(d){return this.a.$2(d,this.b)},
$S:z+1}
B.blx.prototype={
$1(d){return!C.a.l(d,"*")&&!C.a.l(d,"?")},
$S:1}
B.bly.prototype={
$1(d){return!C.a.l(d,"*")&&!C.a.l(d,"?")},
$S:1}
B.cn7.prototype={
$2(d,e){return C.h.P(d.a,e.a)},
$S:2479}
B.dXw.prototype={
$1(a8){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3="attribution",a4="overlays",a5="totalMatches",a6="features",a7=y.b.a(a8.h(0,"source"))
if(a7==null)a7=C.b5
x=a7.h(0,"id")
w=B.nX(A.l(x==null?"":x))
x=a7.h(0,"licence")
v=B.nX(A.l(x==null?"":x))
x=a7.h(0,a3)
u=this.a
x="# edition="+w+"\tlicence="+v+"\tattribution="+B.nX(A.l(x==null?"":x))+"\n"
u.a+=x
if(y.j.b(a8.h(0,a4)))for(x=A.bj(a8,a4),t=A.w(x),x=new A.N(x,x.gq(x),t.j("N<a0.E>")),t=t.j("a0.E");x.k();){s=x.d
if(s==null)s=t.a(s)
s="# layer="+B.nX(A.l(s.h(0,"id")))+"\tlicence="+B.nX(A.l(s.h(0,"licence")))+"\tattribution="+B.nX(A.l(s.h(0,a3)))+"\n"
u.a+=s}if(a8.h(0,a5)!=null){u.a+="edition\ttotal_matches\n"
x=w+"\t"+A.l(a8.h(0,a5))+"\n"
u.a+=x
return}x=y.g.a(a8.h(0,a6))
r=x==null?null:J.bc(x,y.N)
if(r==null)r=C.d
x=y.s
t=A.a(["edition","ref","node_ids","node_types","text"],x)
for(s=J.bh(r),q=s.gB(r);q.k();)t.push(B.nX(q.gp()))
t=C.b.v(t,"\t")+"\n"
u.a+=t
for(t=A.bj(a8,"matches"),q=A.w(t),t=new A.N(t,t.gq(t),q.j("N<a0.E>")),p=y.Y,o=y.f,n=y.z,q=q.j("a0.E");t.k();){m=t.d
if(m==null)m=q.a(m)
l=n.a(m.h(0,"nodes"))
l=J.bc(l==null?C.e:l,o)
m=m.h(0,"ref")
k=B.nX(A.l(m==null?"":m))
m=A.a([],x)
for(j=A.w(l),i=j.j("N<a0.E>"),h=new A.N(l,l.gq(l),i),j=j.j("a0.E");h.k();){g=h.d
m.push(A.l((g==null?j.a(g):g).h(0,"id")))}f=C.b.v(m,",")
m=A.a([],x)
for(h=new A.N(l,l.gq(l),i);h.k();){g=h.d
m.push(A.l((g==null?j.a(g):g).h(0,"type")))}e=C.b.v(m,",")
m=A.a([],x)
for(h=new A.N(l,l.gq(l),i);h.k();){g=h.d
g=(g==null?j.a(g):g).h(0,"text")
m.push(A.l(g==null?"":g))}d=B.nX(C.b.v(m," | "))
m=A.a([],x)
for(h=s.gB(r);h.k();){g=h.gp()
a0=A.a([],x)
for(a1=new A.N(l,l.gq(l),i);a1.k();){a2=a1.d
a2=p.a((a2==null?j.a(a2):a2).h(0,a6))
a2=a2==null?null:a2.h(0,g)
a0.push(J.ca(a2==null?"":a2))}m.push(B.nX(C.b.v(a0," | ")))}l=A.a([w,k,f,e,d],x)
C.b.t(l,m)
l=C.b.v(l,"\t")+"\n"
u.a+=l}},
$S:2480}
B.dXu.prototype={
$1(d){return this.a?B.ftO(d):B.nX(d)},
$S:3}
B.dXv.prototype={
$2(d,e){var x,w=this.a,v=w.h(0,e)
if(v==null)v=0
w=w.h(0,d)
x=C.h.P(v,w==null?0:w)
return x!==0?x:C.a.P(d,e)},
$S:41}
B.bcy.prototype={
$1(d){return d.c},
$S:z+0}
B.bcz.prototype={
$1(d){return d.c},
$S:z+0}
B.bcv.prototype={
$1(d){return!d.c},
$S:z+0}
B.bcw.prototype={
$1(d){return d.c},
$S:z+0}
B.bcx.prototype={
$1(d){return d.c},
$S:z+0}
B.dOn.prototype={
$1(d){return d.a.a!==this.a.a.a},
$S:209};(function inheritance(){var x=a.inheritMany,w=a.inherit
x(A.a_,[B.a8g,B.GZ,B.MQ,B.yw,B.bcV,B.a67,B.bln,B.rZ,B.Bp,B.a_y,B.adH,B.GW,B.aNv,B.EI,B.uA,B.a4r])
x(A.lb,[B.bcW,B.bcX,B.bcY,B.bd1,B.blo,B.blz,B.blq,B.cn7,B.dXv])
x(A.iF,[B.bcZ,B.bd_,B.bd0,B.bd2,B.bd3,B.bd4,B.bd5,B.cjF,B.cjG,B.cjH,B.cRv,B.blv,B.blw,B.blr,B.bls,B.blt,B.blx,B.bly,B.dXw,B.dXu,B.bcy,B.bcz,B.bcv,B.bcw,B.bcx,B.dOn])
x(A.uu,[B.t1,B.kC,B.Rw])
w(B.blu,A.la)})()
var y=(function rtii(){var x=A.ai
return{w:x("c<b,b>"),V:x("a4r"),P:x("pX"),H:x("z<MQ>"),h:x("z<pX>"),k:x("z<GW>"),v:x("z<GZ>"),J:x("z<K<b,a_>>"),d:x("z<K<b,a_?>>"),D:x("z<a8g>"),L:x("z<+(b,b)>"),G:x("z<+(e,b)>"),n:x("z<+(e,e)>"),q:x("z<+count,gloss,value(e,b?,b)>"),s:x("z<b>"),A:x("z<yw>"),_:x("z<adH>"),I:x("z<rZ>"),m:x("z<aNv>"),E:x("z<Rw>"),l:x("z<a_y>"),p:x("z<Bp>"),t:x("z<e>"),a:x("v<pX>"),x:x("v<a_y>"),W:x("v<Bp>"),j:x("v<@>"),c:x("K<b,e>"),f:x("K<b,a_?>"),K:x("a_"),N:x("b"),y:x("yw"),U:x("H<b>"),Z:x("b7<a67>"),T:x("b7<v<e>>"),S:x("e"),g:x("v<@>?"),u:x("v<e>?"),z:x("v<a_?>?"),Y:x("K<@,@>?"),b:x("K<b,a_?>?"),X:x("a_?"),R:x("Bp?")}})();(function constants(){var x=a.makeConstList
D.aMm=new A.ad("Empty structural graph query",null,null)
D.aQm=new A.ad("Expected JSON object from LLM",null,null)
D.P1=new B.t1(1,"neq")
D.hMQ=new A.f("!=",D.P1)
D.m5m=new B.t1(5,"gte")
D.hiM=new A.f(">=",D.m5m)
D.m5o=new B.t1(7,"lte")
D.hLA=new A.f("<=",D.m5o)
D.bit=x([D.hMQ,D.hiM,D.hLA],A.ai("z<+(b,t1)>"))
D.bLR=x(["clause","verse","sentence","passage","phrase","line"],y.s)
D.a2l=x([],y.A)
D.cKF=x([],y.I)
D.fCV={WayX:0,Way0:1,WQtX:2,WQt0:3,NmCl:4,AjCl:5,Ptcp:6,InfC:7,InfA:8,Ellp:9,Voct:10,NP:11,VP:12,PP:13,CP:14}
D.e7G=new A.c(D.fCV,["wayyiqtol clause with explicit subject","wayyiqtol clause without explicit subject","weqatal clause with explicit subject","weqatal clause without explicit subject","nominal (verbless) clause","adjectival clause","participial clause","infinitive construct clause","infinitive absolute clause","elliptical clause","vocative clause","noun phrase","verb phrase","prepositional phrase","conjunctive phrase"],y.w)
D.fxM={subj:0,nsubj:1,obj:2,iobj:3,obl:4,advmod:5,amod:6,case:7,det:8,cc:9,conj:10,root:11}
D.eR2=new A.c(D.fxM,["subject","nominal subject","direct object","indirect object","oblique nominal","adverbial modifier","adjectival modifier","case marking / adposition","determiner","coordinating conjunction","conjunct","sentence root"],y.w)
D.fEQ={NOUN:0,VERB:1,ADJ:2,ADP:3,ADV:4,AUX:5,CCONJ:6,SCONJ:7,DET:8,INTJ:9,NUM:10,PART:11,PRON:12,PROPN:13,PUNCT:14,subs:15,verb:16,prep:17,conj:18,art:19,nmpr:20,adjv:21,advb:22,prps:23,prde:24,prin:25,intj:26,nega:27,inrg:28,noun:29,pron:30,part:31}
D.f29=new A.c(D.fEQ,["noun","verb","adjective","adposition (preposition/postposition)","adverb","auxiliary verb","coordinating conjunction","subordinating conjunction","determiner","interjection","numeral","particle","pronoun","proper noun","punctuation","noun (substantive)","verb","preposition","conjunction","definite article","proper noun","adjective","adverb","personal pronoun","demonstrative pronoun","interrogative pronoun","interjection","negative particle","interrogative particle","noun","pronoun","particle"],y.w)
D.fDK={qal:0,nif:1,piel:2,pual:3,hif:4,hof:5,hit:6}
D.fib=new A.c(D.fDK,["Qal (G-stem, simple active)","Niphal (N-stem, passive/reflexive)","Piel (D-stem, intensive/factitive)","Pual (Dp-stem, passive of Piel)","Hiphil (H-stem, causative active)","Hophal (Hp-stem, causative passive)","Hithpael (HtD-stem, reflexive/reciprocal)"],y.w)
D.fHO={"=":0,"+":1,"-":2,"@":3}
D.k4x=new A.a5(D.fHO,4,A.ai("a5<b>"))
D.atf=new B.t1(0,"eq")
D.atg=new B.t1(10,"absent")
D.ath=new B.t1(2,"folded")
D.m5k=new B.t1(3,"regex")
D.m5l=new B.t1(4,"gt")
D.m5n=new B.t1(6,"lt")
D.m5p=new B.t1(8,"range")
D.m5q=new B.t1(9,"present")
D.Df=new B.Rw(0,"without")
D.Dg=new B.Rw(1,"withExist")
D.P2=new B.Rw(2,"orBranch")
D.vt=new B.Rw(3,"whereHave")
D.P4=new B.kC(0,"embeds")
D.atl=new B.kC(1,"embeddedIn")
D.P5=new B.kC(10,"sameStart")
D.P6=new B.kC(11,"sameEnd")
D.P7=new B.kC(12,"sameBounds")
D.P8=new B.kC(13,"distinct")
D.atm=new B.kC(14,"edgeOut")
D.atn=new B.kC(15,"edgeIn")
D.ato=new B.kC(16,"edgeBoth")
D.Dh=new B.kC(17,"featEq")
D.Di=new B.kC(18,"featNeq")
D.P9=new B.kC(19,"featLt")
D.atp=new B.kC(2,"overlaps")
D.Pa=new B.kC(20,"featLte")
D.Pb=new B.kC(21,"featGt")
D.Pc=new B.kC(22,"featGte")
D.atq=new B.kC(3,"crosses")
D.atr=new B.kC(4,"sameSlots")
D.Pd=new B.kC(5,"disjoint")
D.Pe=new B.kC(6,"adjacentBefore")
D.Pf=new B.kC(7,"adjacentAfter")
D.Pg=new B.kC(8,"precedes")
D.Ph=new B.kC(9,"follows")})()};
(a=>{a["GaRAMRn0QY7rQEz+JtmErEr8rLU="]=a.current})($__dart_deferred_initializers__);
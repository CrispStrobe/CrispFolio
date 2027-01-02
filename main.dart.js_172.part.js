((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,C,B={
etI(d){var x,w,v,u,t,s,r,q,p,o,n,m=A.a(d.slice(0),A.P(d)),l=A.n(y.A,y.S),k=new B.bbf(m)
for(x=m.length,w=0;w<m.length;m.length===x||(0,A.k)(m),++w)m[w].y.aE(0,new B.bba(l))
x=C.b.gA(m)
v=C.b.gA(m)
u=C.b.gA(m)
t=C.b.gA(m)
s=k.$1(new B.bbb())
r=k.$1(new B.bbc())
q=k.$1(new B.bbd())
p=k.$1(new B.bbe())
o=A.a([],y.e)
for(n=m.length,w=0;w<m.length;m.length===n||(0,A.k)(m),++w)C.b.t(o,m[w].x)
return new B.v8(x.a,v.b,u.c,t.d,s,r,q,p,o,l)},
eLI(d,e){var x,w,v,u,t=d.a,s=e.a,r=new B.dPx(t.z==="bible"&&s.z==="bible"&&t.Q!=s.Q),q=r.$1(d),p=r.$1(e),o=A.w(q),n=o.j("ar<1>")
n=new A.H(new A.ar(q,n),p.gjB(),n.j("H<I.E>")).gq(0)*2
if(n<q.a||n<p.a){o=y.t
n=A.a([],o)
for(x=0;x<d.gL().a.length-1;++x)n.push(x)
o=A.a([],o)
for(x=0;x<e.gL().a.length-1;++x)o.push(x)
return A.a([new A.a_z(n,o)],y.d)}n=A.a([],y.d)
for(o=new A.a6(q,o.j("a6<1,2>")).gB(0);o.k();){w=o.d
v=w.a
u=w.b
w=p.R(0,v)
n.push(new A.a_z(u,w==null?C.H:w))}for(o=new A.b2(p,p.r,p.e,A.w(p).j("b2<2>"));o.k();)n.push(new A.a_z(C.H,o.d))
return n},
eQV(d,e){var x,w,v,u,t,s,r,q,p,o,n=new B.eaf(),m=y.s,l=A.a([],m)
for(x=B.dpY(d,"text",null),w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)l.push(x[v].d)
m=A.a([],m)
for(x=B.dpY(e,"text",null),w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)m.push(x[v].d)
x=l.length
if(x<4||m.length<4)return x!==0&&m.length!==0
u=x<m.length?new A.f(l,m):new A.f(m,l)
t=u.a
s=u.b
m=A.T(y.N)
for(r=0;r+4<=s.length;++r)m.u(0,n.$2(s,r))
q=(t.length/2000|0)+1
for(p=0,o=0,r=0;r+4<=t.length;r+=q){++p
if(m.l(0,n.$2(t,r)))++o}return o>=p*0.05},
dPp(a6,a7,a8,a9,b0,b1,b2,b3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5
if(a9==null&&b3==null){x=B.eLI(a6,a7)
if(x.length>1){w=A.a([],y.L)
for(v=x.length,u=0;u<x.length;x.length===v||(0,A.k)(x),++u){t=x[u]
w.push(B.dPp(a6,a7,a8,t.a,b0,!0,b2,t.b))}return B.etI(w)}}s=B.dpY(a6,a8,a9)
r=B.dpY(a7,b2,b3)
w=a6.a
v=y.s
q=A.a([],v)
for(p=s.length,u=0;u<s.length;s.length===p||(0,A.k)(s),++u)q.push(s[u].d)
v=A.a([],v)
for(p=r.length,u=0;u<r.length;r.length===p||(0,A.k)(r),++u)v.push(r[u].d)
o=A.b4c(q,v)
n=A.a([],y.b)
for(m=0;m<s.length;){l=o[m]
if(l==null){++m
continue}k=l.a
j=l.b
i=m+1
for(;;){if(!(i<s.length&&J.y(o[i],l)))break;++i}n.push(new A.a8([m,i,k,k+j]))
m=i}h=A.a([],y.e)
g=A.n(y.A,y.S)
f=new B.dPq(h,g)
e=new B.dPs(b0,s,r,f)
d=new B.dPu(!0,new B.dPw(new B.dPr(s,r),new B.dPv(s,r,f)),s,w.f,r,f,e)
for(v=n.length,a0=0,a1=0,a2=0,a3=0,u=0;u<n.length;n.length===v||(0,A.k)(n),++u,a1=a5,a0=i){q=n[u].a
a4=q[0]
i=q[1]
k=q[2]
a5=q[3]
d.$4(a0,a4,a1,k)
a2+=i-a4
a3+=a5-k
e.$4(a4,i,k,a5)}d.$4(a0,s.length,a1,r.length)
return new B.v8(w.a,a7.a.a,a8,b2,s.length,r.length,a2,a3,h,g)},
dpY(a3,a4,a5){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1=null,a2=a3.I(a4)
if(a2==null)throw A.t(A.c7('Pack "'+a3.a.a+'" has no layer "'+a4+'"',a1))
x=a3.I("after")
w=a3.a.f
v=$.f27()
A.du(a2)
u=v.a.get(a2)
if(u==null){u=A.aE(a2.b.a.length-1,a1,!1,y.T)
v.i(0,a2,u)}t=A.a([],y.B)
if(a5==null){v=A.a([],y.t)
for(s=0;s<a3.gL().a.length-1;++s)v.push(s)
r=v}else r=a5
for(v=J.A(r),q=x==null,p=a2.c,o=a2.b,n=J.aa(u);v.k();){m=v.gp()
l=a3.gL().h(0,m)
k=a3.gU()
j=k[m]
i=k[m+1]
for(h=j;h<i;++h){g=p[h]
f=o.h(0,g)
e=n.h(u,g)
if(e==null){k=$.f5N()
e=A.aL(A.x(f,k,""),w)
n.i(u,g,e)}if(e.length===0)continue
if(h===j)d=a3.gc2().h(0,m)
else{k=q?a1:x.b.h(0,x.c[h-1])
d=k==null?"":k}a0=q?a1:x.b.h(0,x.c[h])
t.push(new B.aZZ(h,l,f,e,d,a0==null?"":a0))}}return t},
eIB(d,e){var x=d.length
if(x===0)return""
if(e<x)return d[e].b
return C.b.gN(d).b},
ejM(d,e,f){var x,w,v,u,t=d.length
if(t===0)return""
x=e-3
if(x<0)x=0
w=f+3
t=w>t?t:w
v=A.a([],y.s)
for(u=x;u<t;++u)v.push(d[u].c)
return C.b.v(v," ")},
eFU(d){var x=C.a.ze(d,$.f5r(),new B.dso()),w=C.a.fT(x,$.eed()),v=$.f2M(),u=w<0?x:C.a.a_(x,w+1)
return v.b.test(u)},
eHL(d){var x=C.a.fT(d,$.eed()),w=x<0?d:C.a.a_(d,x+1)
if(C.a.l(w,"["))return"square"
if(C.a.l(w,"("))return"paren"
return"none"},
eEp(d){var x=C.a.aD(d,$.eed()),w=x<0?d:C.a.M(d,0,x)
if(C.a.l(w,"]"))return"square"
if(C.a.l(w,")"))return"paren"
return"none"},
foi(d,e){var x=new B.djT()
if(e==="none")return A.l(x.$1(d))+" only in base"
if(d==="none")return A.l(x.$1(e))+" only in witness"
return A.l(x.$1(d))+" in base vs "+A.l(x.$1(e))+" in witness"},
pO:function pO(d,e){this.a=d
this.b=e},
ty:function ty(d,e,f,g,h,i,j,k){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k},
v8:function v8(d,e,f,g,h,i,j,k,l,m){var _=this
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
bbf:function bbf(d){this.a=d},
bbg:function bbg(d){this.a=d},
bba:function bba(d){this.a=d},
bb8:function bb8(d){this.a=d},
bb9:function bb9(d){this.a=d},
bbb:function bbb(){},
bbc:function bbc(){},
bbd:function bbd(){},
bbe:function bbe(){},
aZZ:function aZZ(d,e,f,g,h,i){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i},
dPx:function dPx(d){this.a=d},
eaf:function eaf(){},
dPq:function dPq(d,e){this.a=d
this.b=e},
dPr:function dPr(d,e){this.a=d
this.b=e},
dPv:function dPv(d,e,f){this.a=d
this.b=e
this.c=f},
dPw:function dPw(d,e){this.a=d
this.b=e},
dPs:function dPs(d,e,f,g){var _=this
_.a=d
_.b=e
_.c=f
_.d=g},
dPt:function dPt(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
dPu:function dPu(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
dso:function dso(){},
djT:function djT(){},
bVc(d,e,f){var x,w,v,u,t,s=e.I("text")
s.toString
x=f==null
w=x?0:e.gU()[f]
v=x?e.b:e.gU()[f+1]
x=A.a([],y.s)
for(u=s.b,s=s.c,t=w;t<v;++t)x.push(u.h(0,s[t]))
return new B.YH(d,x)},
eic(d,e,f){var x,w,v,u,t,s,r=e.I("text")
r.toString
x=A.a([],y.s)
for(w=J.A(f),v=r.b,r=r.c;w.k();){u=w.gp()
for(t=e.gU(),s=t[u],++u;s<t[u];++s)x.push(v.h(0,r[s]))}return new B.YH(d,x)},
ex0(d){var x=A.r("[^A-Za-z0-9._-]",!0,!1,!1,!1),w=A.x(d,x,"_")
x=A.r("^[0-9.-]",!0,!1,!1,!1)
return x.b.test(w)?"w"+w:w},
dPi(e1,e2,e3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0
if(e1.length===0)return new B.W5(C.e,D.a1m,D.a1n,e2)
x=new B.dPo(e2,e3)
w=y.s
v=A.a([],w)
for(u=e1.length,t=0;t<e1.length;e1.length===u||(0,A.k)(e1),++t)v.push(e1[t].a)
u=y.Q
s=A.a([],u)
for(r=C.b.gA(e1).b,q=r.length,p=y.N,t=0;t<r.length;r.length===q||(0,A.k)(r),++t){o=r[t]
s.push(new B.Ja(A.R([C.b.gA(e1).a,o],p,p),A.R([C.b.gA(e1).a,x.$1(o)],p,p)))}for(r=y.c,q=r.j("Y.E"),n=y.W,m=y.S,l=y.p,k=s,j=1;j<e1.length;++j){i=e1[j]
h=i.b
s=A.a([],w)
for(g=h.length,t=0;f=h.length,t<f;h.length===g||(0,A.k)(h),++t)s.push(x.$1(h[t]))
e=k.length
d=e+1
a0=A.a(new Array(d),l)
for(g=f+1,a1=0;a1<d;++a1)a0[a1]=A.aE(g,0,!1,m)
a2=A.a(new Array(d),l)
for(a3=0;a3<d;++a3)a2[a3]=A.aE(g,0,!1,m)
for(a4=1;a4<=e;++a4){a0[a4][0]=a4*-2
a2[a4][0]=2}for(a5=1;a5<=f;++a5){a0[0][a5]=a5*-2
a2[0][a5]=3}g=A.a([],n)
for(a6=k.length,t=0;t<k.length;k.length===a6||(0,A.k)(k),++t)g.push(k[t].gbYS())
for(a4=1;a4<=e;++a4){a6=a4-1
a7=g[a6]
for(a5=1;a5<=f;++a5){a8=a5-1
a9=s[a8]
b0=a9.length
if(b0!==0&&a7.l(0,a9))b1=3
else b1=b0>=4&&a7.S(0,new B.dPj(a9))?1:-1
b0=a0[a6]
b2=b0[a8]+b1
b3=b0[a5]+-2
b0=a0[a4]
b4=b0[a8]+-2
if(b3>b2){b5=b3
b6=2}else{b5=b2
b6=1}if(b4>b5){b5=b4
b6=3}b0[a5]=b5
a2[a4][a5]=b6}}b7=A.a([],u)
g=i.a
a4=e
for(;;){if(!(a4>0||f>0))break
b6=a2[a4][f]
if(b6===1){--a4
b8=k[a4];--f
b8.a.i(0,g,h[f])
b8.b.i(0,g,s[f])
b7.push(b8)}else if(b6===2){--a4
b8=k[a4]
b8.a.i(0,g,"")
b8.b.i(0,g,"")
b7.push(b8)}else{a6=A.n(p,p)
for(b9=0;b9<j;++b9)a6.i(0,e1[b9].a,"");--f
a6.i(0,g,h[f])
a8=A.n(p,p)
for(b9=0;b9<j;++b9)a8.i(0,e1[b9].a,"")
a8.i(0,g,s[f])
b7.push(new B.Ja(a6,a8))}}k=A.M(new A.bV(b7,r),q)}c0=new B.dPn(v)
c1=new B.dPl(v)
c2=A.a([],y.J)
for(c3=0;c3<k.length;c3=c5){c4=c0.$1(k[c3])
c5=c3+1
if(!c4)for(;;){if(!(c5<k.length&&!c0.$1(k[c5])))break;++c5}else if(c1.$1(k[c3]))for(;;){if(!(c5<k.length&&c0.$1(k[c5])&&c1.$1(k[c5])))break;++c5}c6=A.n(p,p)
c7=A.n(p,p)
for(u=v.length,t=0;t<v.length;v.length===u||(0,A.k)(v),++t){i=v[t]
c8=A.a([],w)
c9=A.a([],w)
for(d0=c3;d0<c5;++d0){d1=k[d0].a.h(0,i)
if(d1==null)d1=""
if(d1.length!==0)c8.push(d1)
d2=k[d0].b.h(0,i)
if(d2==null)d2=""
if(d2.length!==0)c9.push(d2)}c6.i(0,i,C.b.v(c8," "))
c7.i(0,i,C.b.v(c9," "))}d3=B.eEn(c4,c6,c7)
c2.push(new B.Cb(c2.length,c6,c7,c4,d3))}d4=A.a([],y.h)
d5=A.T(y.x)
for(a4=0;a4<c2.length;++a4){d6=c2[a4]
if(!d6.d)continue
for(w=v.length,u=d6.c,s=a4-6,r=a4+6+1,t=0;t<v.length;v.length===w||(0,A.k)(v),++t){i=v[t]
if(d5.l(0,new A.f(i,a4)))continue
d7=u.h(0,i)
if(d7==null)d7=""
q=d6.gGR()
d8=u.h(0,J.e8(new A.a6(q,A.w(q).j("a6<1,2>")).cQ(0,new B.dPk()).b))
if(d8==null)d8=""
if(d7.length===0&&d8.length!==0){d9=Math.min(c2.length,r)
for(f=Math.max(0,s);f<d9;++f){if(f===a4||!c2[f].d||d5.l(0,new A.f(i,f)))continue
e0=c2[f].c.h(0,i)
if(e0==null)e0=""
if(e0.length!==0&&e0===d8){q=c2[f].b.h(0,i)
d4.push(new A.aUa([a4,q==null?"":q,f,i]))
d6.e=D.CE
c2[f].e=D.CE
d5.u(0,new A.f(i,a4))
d5.u(0,new A.f(i,f))
break}}}}}return new B.W5(v,c2,d4,e2)},
eEn(d,e,f){var x,w,v
if(!d)return D.CC
x=A.w(f).j("aK<2>")
w=A.cb(new A.aK(f,x),x.j("I.E"))
if(w.a===1)return D.CD
x=A.w(e).j("aK<2>")
v=new A.H(new A.aK(e,x),new B.dm7(),x.j("H<I.E>")).gq(0)
if(v>0&&w.a===2)return v*2<=e.a?D.Or:D.Os
return D.Ot},
ePu(d3,d4){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0=new B.e6c(),d1=y.N,d2=A.n(d1,d1)
for(x=$.f_7().aM(0,d3),x=new A.bU(x.a,x.b,x.c),w=y.F;x.k();){v=x.d
u=(v==null?w.a(v):v).b[1]
if(u==null)u=""
t=B.Sm(u,"id")
s=B.Sm(u,"attr.name")
if(s==null)s=B.Sm(u,"name")
if(t!=null&&s!=null)d2.i(0,t,s.toLowerCase())}r=A.n(d1,d1)
x=y.S
q=A.n(d1,x)
p=y.r
o=A.n(d1,p)
n=y.s
m=A.a([],n)
for(l=$.f_8().aM(0,d3),l=new A.bU(l.a,l.b,l.c);l.k();){v=l.d
k=(v==null?w.a(v):v).b
j=k[1]
t=B.Sm(j==null?"":j,"id")
if(t==null||t.length===0)continue
m.push(t)
i=k[2]
if(i==null)i=""
for(k=$.eqT().aM(0,i),k=new A.bU(k.a,k.b,k.c);k.k();){h=k.d
j=(h==null?w.a(h):h).b
g=j[1]
f=B.Sm(g==null?"":g,"key")
if(f==null)f=""
j=j[2]
e=J.jn(d0.$1(j==null?"":j))
s=d2.h(0,f)
if(s==null)s=f.toLowerCase()
if(s==="text"||s==="t"||s==="label"||s==="d0")r.i(0,t,e)
else if(s==="rank"||s==="d1"){d=A.bb(e,null)
if(d!=null)q.i(0,t,d)}else if(s==="category"||s==="d3")for(a0=0;a0<9;++a0){a1=D.a2H[a0]
if(a1.b===e){o.i(0,t,a1)
break}}}}if(m.length===0)throw A.t(D.aM4)
a2=A.a([],n)
a3=A.T(d1)
l=y.a
a4=A.n(d1,l)
a5=A.n(d1,l)
l=A.n(d1,x)
for(k=m.length,a0=0;a0<m.length;m.length===k||(0,A.k)(m),++a0)l.i(0,m[a0],0)
for(k=$.f_6().aM(0,d3),k=new A.bU(k.a,k.b,k.c);k.k();){v=k.d
j=(v==null?w.a(v):v).b
u=j[1]
if(u==null)u=""
a6=B.Sm(u,"source")
a7=B.Sm(u,"target")
if(a6==null||a7==null)continue
g=a5.h(0,a6)
if(g==null){g=A.a([],n)
a5.i(0,a6,g)}g.push(a7)
g=l.h(0,a7)
l.i(0,a7,(g==null?0:g)+1)
i=j[2]
if(i==null)i=""
a8=A.a([],n)
for(j=$.eqT().aM(0,i),j=new A.bU(j.a,j.b,j.c);j.k();){h=j.d
g=(h==null?w.a(h):h).b
a9=g[1]
f=B.Sm(a9==null?"":a9,"key")
if(f==null)f=""
g=g[2]
e=J.jn(d0.$1(g==null?"":g))
s=d2.h(0,f)
if(s==null)s=f.toLowerCase()
if(s==="witnesses"||s==="witness"||s==="w"||s==="sigla"||s==="d2")for(g=C.a.bm(e,A.r("[\\s,]+",!0,!1,!1,!1)),a9=g.length,a0=0;a0<g.length;g.length===a9||(0,A.k)(g),++a0){b0=g[a0]
if(b0.length!==0)a8.push(b0)}}for(j=a8.length,a0=0;a0<a8.length;a8.length===j||(0,A.k)(a8),++a0){b0=a8[a0]
if(a3.u(0,b0))a2.push(b0)
g=a4.h(0,b0)
if(g==null){g=A.a([],n)
a4.i(0,b0,g)}g.push(a7)}}b1=new B.e6b(r)
if(C.b.S(m,new B.e68(b1,q))){b2=A.hA(l,d1,x)
w=A.a([],n)
for(n=m.length,a0=0;a0<m.length;m.length===n||(0,A.k)(m),++a0){t=m[a0]
l=b2.h(0,t)
if((l==null?0:l)===0)w.push(t)}n=A.n(d1,x)
for(l=w.length,a0=0;a0<w.length;w.length===l||(0,A.k)(w),++a0)n.i(0,w[a0],0)
for(b3=0;b3<w.length;b3=b4){b4=b3+1
b5=w[b3]
b6=n.h(0,b5)
if(b6==null)b6=0
l=a5.h(0,b5)
if(l==null)l=C.e
k=l.length
b7=b6+1
a0=0
for(;a0<l.length;l.length===k||(0,A.k)(l),++a0){b8=l[a0]
j=n.h(0,b8)
if((j==null?0:j)<b7)n.i(0,b8,b7)
j=b2.h(0,b8)
b2.i(0,b8,(j==null?1:j)-1)
if(b2.h(0,b8)===0)w.push(b8)}}for(w=m.length,a0=0;a0<m.length;m.length===w||(0,A.k)(m),++a0){t=m[a0]
if(!b1.$1(t))q.ak(t,new B.e69(n,t))}}w=A.T(x)
for(n=m.length,a0=0;a0<m.length;m.length===n||(0,A.k)(m),++a0){t=m[a0]
if(!b1.$1(t)&&q.J(t)){l=q.h(0,t)
l.toString
w.u(0,l)}}b9=A.M(w,w.$ti.c)
C.b.az(b9)
w=A.n(x,y.f)
for(n=b9.length,a0=0;a0<b9.length;b9.length===n||(0,A.k)(b9),++a0){c0=b9[a0]
l=A.n(d1,d1)
for(k=a2.length,c1=0;c1<a2.length;a2.length===k||(0,A.k)(a2),++c1)l.i(0,a2[c1],"")
w.i(0,c0,l)}c2=A.n(x,p)
for(x=a2.length,a0=0;a0<a2.length;a2.length===x||(0,A.k)(a2),++a0){b0=a2[a0]
p=a4.h(0,b0)
if(p==null)p=C.e
n=p.length
c1=0
for(;c1<p.length;p.length===n||(0,A.k)(p),++c1){c3=p[c1]
if(b1.$1(c3))continue
c0=q.h(0,c3)
if(c0==null)continue
c4=r.h(0,c3)
if(c4==null)c4=""
c5=w.h(0,c0).h(0,b0)
if(c5==null)c5=""
l=w.h(0,c0)
l.toString
l.i(0,b0,c5.length===0?c4:c5+" "+c4)
if(o.J(c3))c2.ak(c0,new B.e6a(o,c3))}}c6=A.a([],y.J)
for(x=b9.length,a0=0;a0<b9.length;b9.length===x||(0,A.k)(b9),++a0){c0=b9[a0]
p=w.h(0,c0)
p.toString
n=A.n(d1,d1)
for(l=a2.length,c1=0;c1<a2.length;a2.length===l||(0,A.k)(a2),++c1){b0=a2[c1]
if(p.h(0,b0).length===0)k=""
else{k=p.h(0,b0)
k.toString
k=A.aL(k,d4)}n.i(0,b0,k)}l=A.w(p).j("aK<2>")
k=A.hY(l.j("I.E"))
k.t(0,new A.aK(p,l))
c7=k.a>1
c8=c2.h(0,c0)
c9=c8==null?B.eEn(c7,p,n):c8
l=c6.length
c6.push(new B.Cb(l,p,n,c9!==D.CC&&c7,c9))}return new B.W5(a2,c6,D.a1n,d4)},
Sm(d,e){var x,w=A.r(e+'\\s*=\\s*"([^"]*)"',!1,!1,!1,!1).ab(d)
if(w!=null)return w.b[1]
x=A.r(e+"\\s*=\\s*'([^']*)'",!1,!1,!1,!1).ab(d)
return x==null?null:x.b[1]},
lo:function lo(d,e){this.a=d
this.b=e},
YH:function YH(d,e){this.a=d
this.b=e},
Cb:function Cb(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
bbh:function bbh(d){this.a=d},
bbi:function bbi(){},
W5:function W5(d,e,f,g){var _=this
_.a=d
_.b=e
_.c=f
_.d=g},
bx5:function bx5(){},
bx4:function bx4(){},
bx2:function bx2(d){this.a=d},
bx3:function bx3(d,e,f){this.a=d
this.b=e
this.c=f},
bx1:function bx1(d){this.a=d},
bx0:function bx0(){},
bwZ:function bwZ(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bx_:function bx_(d,e,f){this.a=d
this.b=e
this.c=f},
bwY:function bwY(){},
bwW:function bwW(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
bwX:function bwX(d,e){this.a=d
this.b=e},
bwV:function bwV(){},
Ja:function Ja(d,e){this.a=d
this.b=e},
bZf:function bZf(){},
dPo:function dPo(d,e){this.a=d
this.b=e},
dPj:function dPj(d){this.a=d},
dPn:function dPn(d){this.a=d},
dPl:function dPl(d){this.a=d},
dPm:function dPm(d){this.a=d},
dPk:function dPk(){},
dm7:function dm7(){},
e6c:function e6c(){},
e6b:function e6b(d){this.a=d},
e68:function e68(d,e){this.a=d
this.b=e},
e69:function e69(d,e){this.a=d
this.b=e},
e6a:function e6a(d,e){this.a=d
this.b=e},
ePl(a3,a4,a5,a6){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1=null,a2=A.a([],y.e)
for(x=a4.x,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
if(u.a!==D.r1&&u.w!=null)a2.push(u)}x=A.n(y.N,y.S)
for(t=0;w=a3.gL(),t<w.a.length-1;t=r){s=a3.gU()
r=t+1
if(s[t]===s[r])x.i(0,w.h(0,t),t)}q=A.a([],y.y)
p=A.a([a5],y.s)
o=A.a([],y.n)
for(s=a2.length,n=!a6,v=0;v<a2.length;a2.length===s||(0,A.k)(a2),++v){u=a2[v]
m=u.w
l=m.c
k=m.b
j=m.a
i=u.a
if(D.w2===i){if(o.length!==0&&B.dxp(a3,C.b.gN(o).b)===l)C.b.sN(o,new A.f(C.b.gN(o).a,k))
else o.push(new A.f(l,k))
continue}if(D.w3===i){h=x.h(0,u.c)
A:{if(h!=null){g=a3.gU()[h]
g=new A.ny(g,g,a1,w.h(0,h))
break A}if(j){g=a3.I("text")
g=new A.ny(l,l,g.b.h(0,g.c[l]).length,a1)
break A}g=new A.ny(l,l,0,a1)
break A}q.push(new A.mF(g,u.e,p,a1,"",""))
continue}if(D.ji===i&&n)continue
g=i===D.ji?"spelling":a1
q.push(new A.mF(new A.ny(l,k,a1,a1),u.e,p,g,"",""))}f=B.dxp(a3,0)
e=a3.b
for(a2=o.length,v=0;v<o.length;o.length===a2||(0,A.k)(o),++v){x=o[v]
l=x.a
k=x.b
if(l===f||B.dxp(a3,k)===e){q.push(new A.mF(new A.ny(l,k,a1,a1),"",p,"missing","",""))
continue}for(d=l;d<k;){x=a3.au(d)
a0=a3.gU()[x+1]
if(a0>k)a0=k
q.push(new A.mF(new A.ny(d,a0,a1,a1),"",p,a1,"",""))
d=B.dxp(a3,a0)}}C.b.a3(q,new B.e5t())
return q},
dxp(d,e){var x,w,v=d.I("text"),u=d.b,t=v.b,s=v.c,r=e
for(;;){if(r<u){x=$.f1_()
w=t.h(0,s[r])
x=!x.b.test(w)}else x=!1
if(!x)break;++r}return r},
e5t:function e5t(){},
ban(d,a0){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h=d.a,g=A.a([],y.s),f=y.p,e=A.a([],f)
for(x=d.b,w=x.length,v=y.N,u=y.S,t=y.t,s=0;s<x.length;x.length===w||(0,A.k)(x),++s){r=x[s]
if(!r.d)continue
if(a0&&r.e===D.CD)continue
q=A.n(v,u)
p=A.a([],t)
for(o=h.length,n=r.b,m=r.c,l=0;l<h.length;h.length===o||(0,A.k)(h),++l){k=h[l]
if(a0){j=m.h(0,k)
i=j==null?"":j}else{j=n.h(0,k)
i=j==null?"":j}p.push(q.ak(i,new B.bao(q)))}if(q.a>=2){g.push("seg_"+r.a)
e.push(p)}}f=A.a([],f)
for(k=0;k<h.length;++k){x=A.a([],t)
for(w=e.length,s=0;s<e.length;e.length===w||(0,A.k)(e),++s)x.push(e[s][k])
f.push(x)}return new A.a3N(h,g,f)},
bao:function bao(d){this.a=d}},D
J=c[1]
A=c[0]
C=c[2]
B=a.updateHolder(c[174],B)
D=c[181]
B.pO.prototype={
Z(){return"CollationKind."+this.b}}
B.ty.prototype={}
B.v8.prototype={
gaJJ(){var x=this,w=x.e+x.f
if(w===0)return 1
return(x.r+x.w)/w}}
B.aZZ.prototype={}
B.lo.prototype={
Z(){return"VariantCategory."+this.b}}
B.YH.prototype={}
B.Cb.prototype={
gGR(){var x=A.n(y.N,y.a)
this.b.aE(0,new B.bbh(x))
return x},
galc(){var x=this.gGR(),w=A.w(x).j("a6<1,2>"),v=A.M(new A.a6(x,w),w.j("I.E"))
C.b.a3(v,new B.bbi())
return v.length===0?"":C.b.gA(v).a}}
B.W5.prototype={
ga6H(){var x=this.b
return new A.H(x,new B.bx5(),A.P(x).j("H<1>")).gq(0)},
c5y(d,e){var x,w,v,u,t,s=this,r=A.a([],y.J)
for(x=s.b,w=y.N,v=e!==D.CC,u=0;u<x.length;++u){if(u===d){t=x[u]
t=new B.Cb(t.a,A.hA(t.b,w,w),A.hA(x[u].c,w,w),v,e)}else t=x[u]
r.push(t)}return new B.W5(s.a,r,s.c,s.d)},
aUa(d,e){var x,w,v,u,t,s,r,q,p,o,n,m,l='<?xml version="1.0" encoding="UTF-8"?>\n<TEI xmlns="http://www.tei-c.org/ns/1.0">\n  <teiHeader>\n    <fileDesc>\n',k=new B.bx4(),j=new A.aP("")
j.a='<?xml version="1.0" encoding="UTF-8"?>\n'
j.a='<?xml version="1.0" encoding="UTF-8"?>\n<TEI xmlns="http://www.tei-c.org/ns/1.0">\n'
j.a='<?xml version="1.0" encoding="UTF-8"?>\n<TEI xmlns="http://www.tei-c.org/ns/1.0">\n  <teiHeader>\n'
j.a=l
x=l+("      <titleStmt><title>"+A.l(k.$1(e==null?"Multi-witness Collation":e))+"</title></titleStmt>\n")
j.a=x
x+="      <publicationStmt><p>Generated by CrispFolio</p></publicationStmt>\n"
j.a=x
x+="      <sourceDesc>\n"
j.a=x
x=j.a=x+"        <listWit>\n"
for(w=this.a,v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u,x=r){t=w[u]
x=A.r("[^A-Za-z0-9._-]",!0,!1,!1,!1)
s=A.x(t,x,"_")
x=A.r("^[0-9.-]",!0,!1,!1,!1)
r='          <witness xml:id="'+A.l(k.$1(x.b.test(s)?"w"+s:s))+'">'+A.l(k.$1(t))+"</witness>\n"
r=j.a+=r}x+="        </listWit>\n"
j.a=x
x+="      </sourceDesc>\n"
j.a=x
x+="    </fileDesc>\n"
j.a=x
x+="    <encodingDesc>\n"
j.a=x
x+='      <variantEncoding method="parallel-segmentation" location="internal"/>\n'
j.a=x
x+="    </encodingDesc>\n"
j.a=x
j.a=x+"  </teiHeader>\n"
x='  <text xml:lang="'+A.l(k.$1(this.d))+'">\n'
j.a=(j.a+=x)+"    <body>\n"
x="      <ab"+(d==null?"":' n="'+A.l(k.$1(d))+'"')+">"
x=j.a+=x
for(w=this.b,v=w.length,r=y.N,q=!0,u=0;u<w.length;w.length===v||(0,A.k)(w),++u,q=!1){p=w[u]
if(!q)j.a=x+" "
if(!p.d){x=A.l(k.$1(p.galc()))
x=j.a+=x
continue}o=p.galc()
n=p.gGR()
j.a+='<app type="'+p.e.b+'">'
m=n.h(0,o)
if(m==null)m=C.e
x='<lem wit="'+J.fy(m,new B.bx2(k),r).v(0," ")+'">'+A.l(k.$1(o))+"</lem>"
j.a+=x
n.aE(0,new B.bx3(o,j,k))
x=j.a+="</app>"}x+="</ab>\n"
j.a=x
x+="    </body>\n"
j.a=x
x+="  </text>\n"
j.a=x
x=j.a=x+"</TEI>\n"
return x.charCodeAt(0)==0?x:x},
c46(d){return this.aUa(d,null)},
nk(){var x,w,v,u,t,s,r,q,p,o,n={},m=new B.bx0(),l=new A.aP("")
l.a='<?xml version="1.0" encoding="UTF-8"?>\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="d0" for="node" attr.name="text" attr.type="string"/>\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="d0" for="node" attr.name="text" attr.type="string"/>\n  <key id="d1" for="node" attr.name="rank" attr.type="int"/>\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="d0" for="node" attr.name="text" attr.type="string"/>\n  <key id="d1" for="node" attr.name="rank" attr.type="int"/>\n  <key id="d2" for="edge" attr.name="witnesses" attr.type="string"/>\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="d0" for="node" attr.name="text" attr.type="string"/>\n  <key id="d1" for="node" attr.name="rank" attr.type="int"/>\n  <key id="d2" for="edge" attr.name="witnesses" attr.type="string"/>\n  <key id="d3" for="node" attr.name="category" attr.type="string"/>\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="d0" for="node" attr.name="text" attr.type="string"/>\n  <key id="d1" for="node" attr.name="rank" attr.type="int"/>\n  <key id="d2" for="edge" attr.name="witnesses" attr.type="string"/>\n  <key id="d3" for="node" attr.name="category" attr.type="string"/>\n  <graph id="collation" edgedefault="directed">\n'
l.a='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="d0" for="node" attr.name="text" attr.type="string"/>\n  <key id="d1" for="node" attr.name="rank" attr.type="int"/>\n  <key id="d2" for="edge" attr.name="witnesses" attr.type="string"/>\n  <key id="d3" for="node" attr.name="category" attr.type="string"/>\n  <graph id="collation" edgedefault="directed">\n    <node id="start"><data key="d0">#start</data><data key="d1">0</data></node>\n'
x=y.N
x=A.n(x,x)
for(w=this.a,v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u)x.i(0,w[u],"start")
t=A.n(y.O,y.a)
n.a=0
for(v=this.b,s=v.length,u=0;r=v.length,u<r;v.length===s||(0,A.k)(v),++u){q=v[u]
q.gGR().aE(0,new B.bwZ(n,l,m,q.a+1,q,x,t))}l.a+='    <node id="end"><data key="d0">#end</data><data key="d1">'+(r+1)+"</data></node>\n"
for(v=w.length,s=y.s,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){p=w[u]
r=x.h(0,p)
r.toString
r=new A.f(r,"end")
o=t.h(0,r)
if(o==null){o=A.a([],s)
t.i(0,r,o)
r=o}else r=o
r.push(p)}n.b=0
t.aE(0,new B.bx_(n,l,m))
x=l.a=(l.a+="  </graph>\n")+"</graphml>\n"
return x.charCodeAt(0)==0?x:x},
pf(){var x,w,v,u,t,s,r,q,p,o={},n=new B.bwY(),m=new A.aP("")
m.a="digraph collation {\n"
m.a="digraph collation {\n  rankdir=LR;\n"
m.a='digraph collation {\n  rankdir=LR;\n  start [label="#start", shape=circle];\n'
x=y.N
x=A.n(x,x)
for(w=this.a,v=w.length,u=0;u<w.length;w.length===v||(0,A.k)(w),++u)x.i(0,w[u],"start")
t=A.n(y.O,y.a)
o.a=0
for(v=this.b,s=v.length,u=0;u<v.length;v.length===s||(0,A.k)(v),++u)v[u].gGR().aE(0,new B.bwW(o,m,n,x,t))
m.a+='  end [label="#end", shape=doublecircle];\n'
for(v=w.length,s=y.s,u=0;u<w.length;w.length===v||(0,A.k)(w),++u){r=w[u]
q=x.h(0,r)
q.toString
q=new A.f(q,"end")
p=t.h(0,q)
if(p==null){p=A.a([],s)
t.i(0,q,p)
q=p}else q=p
q.push(r)}t.aE(0,new B.bwX(m,n))
x=m.a+="}\n"
return x.charCodeAt(0)==0?x:x},
G(){var x,w,v,u,t,s,r,q,p,o,n,m,l=this,k=l.a,j=l.ga6H(),i=y.z,h=A.a([],i)
for(x=k.length,w=y.N,v=y.K,u=l.b,t=y.s,s=0;s<k.length;k.length===x||(0,A.k)(k),++s){r=k[s]
q=A.a([],t)
for(p=u.length,o=0;o<u.length;u.length===p||(0,A.k)(u),++o){n=u[o].b.h(0,r)
q.push(n==null?"":n)}h.push(A.R(["witness",r,"segments",q],w,v))}x=A.a([],i)
for(t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s){m=u[s]
x.push(A.R(["index",m.a,"variant",m.d,"category",m.e.b,"majority",m.galc(),"readings",m.b],w,v))}i=A.a([],i)
for(u=l.c,t=u.length,s=0;s<u.length;u.length===t||(0,A.k)(u),++s){q=u[s].a
i.push(A.R(["witness",q[3],"from_segment",q[0],"to_segment",q[2],"text",q[1]],w,v))}return A.R(["witnesses",k,"variant_count",j,"table",h,"segments",x,"transpositions",i],w,y.X)},
ey(){var x,w,v,u,t,s,r,q,p,o=new B.bwV(),n=y.s,m=A.a(["witness"],n)
for(x=this.b,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)m.push("seg_"+x[v].a)
m=A.a([C.b.v(m,",")],n)
for(w=this.a,u=w.length,v=0;v<w.length;w.length===u||(0,A.k)(w),++v){t=w[v]
s=A.a([o.$1(t)],n)
for(r=x.length,q=0;q<x.length;x.length===r||(0,A.k)(x),++q){p=x[q].b.h(0,t)
s.push(o.$1(p==null?"":p))}m.push(C.b.v(s,","))}return C.b.v(m,"\n")}}
B.Ja.prototype={
gbYS(){var x=this.b,w=A.w(x).j("aK<2>"),v=w.j("H<I.E>")
return A.cb(new A.H(new A.aK(x,w),new B.bZf(),v),v.j("I.E"))}}
var z=a.updateTypes(["e(v8)","G(Ja)","e(e(v8))","e(e,v8)","~(pO,e)","~(ty)","G(Cb)","lo()"])
B.bbf.prototype={
$1(d){return C.b.bo(this.a,0,new B.bbg(d),y.S)},
$S:z+2}
B.bbg.prototype={
$2(d,e){return d+this.a.$1(e)},
$S:z+3}
B.bba.prototype={
$2(d,e){return this.a.bz(d,new B.bb8(e),new B.bb9(e))},
$S:z+4}
B.bb8.prototype={
$1(d){return d+this.a},
$S:6}
B.bb9.prototype={
$0(){return this.a},
$S:8}
B.bbb.prototype={
$1(d){return d.e},
$S:z+0}
B.bbc.prototype={
$1(d){return d.f},
$S:z+0}
B.bbd.prototype={
$1(d){return d.r},
$S:z+0}
B.bbe.prototype={
$1(d){return d.w},
$S:z+0}
B.dPx.prototype={
$1(d){var x,w,v,u,t,s,r,q=A.n(y.N,y.H)
for(x=this.a,w=y.t,v=0;u=d.gL(),v<u.a.length-1;++v){u=u.h(0,v)
t=$.f_r()
s=A.dw(u,t,".0",0)
r=x?C.a.aD(s,"."):C.a.fT(s,".")
u=r<0?"":C.a.M(s,0,r)
t=q.h(0,u)
if(t==null){t=A.a([],w)
q.i(0,u,t)
u=t}else u=t
J.aN(u,v)}return q},
$S:2467}
B.eaf.prototype={
$2(d,e){var x=e+4
A.eZ(e,x,d.length,null,null)
return A.au(d,e,x,A.P(d).c).v(0," ")},
$S:675}
B.dPq.prototype={
$1(d){var x,w,v
this.a.push(d)
x=this.b
w=d.a
v=x.h(0,w)
x.i(0,w,(v==null?0:v)+1)},
$S:z+5}
B.dPr.prototype={
$4(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n,m=y.b,l=A.a([new A.a8([d,e,f,g])],m)
if(f===g)return l
x=A.a([],y.s)
for(w=Math.max(0,d-1),v=this.a,u=e+1;w<Math.min(v.length,u);++w)if(!J.y(A.fB(x),v[w].b))x.push(v[w].b)
t=A.a([],m)
for(m=x.length,u=this.b,s=f,r=d,q=0;q<x.length;x.length===m||(0,A.k)(x),++q,s=n,r=o){p=x[q]
o=r
for(;;){if(!(o<e&&v[o].b===p))break;++o}n=s
for(;;){if(!(n<g&&u[n].b===p))break;++n}if(o>r||n>s)t.push(new A.a8([r,o,s,n]))}return s===g?t:l},
$S:2468}
B.dPv.prototype={
$4(d,e,f,g){var x,w,v,u,t,s,r,q,p,o,n=this,m=null,l=n.a,k=l.length===0,j=k?n.b:l,i=B.eIB(j,k?f:d)
k=n.b
j=k.length===0
x=j?l:k
w=B.eIB(x,j?d:f)
x=y.s
v=A.a([],x)
for(u=d;u<e;++u)v.push(l[u].c)
t=C.b.v(v," ")
j=A.a([],x)
for(u=f;u<g;++u)j.push(k[u].c)
s=C.b.v(j," ")
r=B.ejM(l,d,e)
if(d===e){if(d>0)if(d!==l.length){j=l[d-1]
k=k[f].b
k=j.b===k||l[d].b!==k
q=k}else q=!0
else q=!1
if(l.length===0)p=m
else p=q?l[d-1].a:l[d].a
l=p==null?m:new A.JP(q,p,p)
n.c.$1(new B.ty(D.w3,i,w,"",s,r,m,l))
return}k=l[d]
o=new A.JP(!1,l[e-1].a+1,k.a)
if(f===g){n.c.$1(new B.ty(D.w2,i,w,t,"",r,m,o))
return}n.c.$1(new B.ty(D.El,i,w,t,s,r,m,o))},
$S:105}
B.dPw.prototype={
$4(d,e,f,g){var x,w,v,u,t
if(d===e&&f===g)return
for(x=this.a.$4(d,e,f,g),w=x.length,v=this.b,u=0;u<x.length;x.length===w||(0,A.k)(x),++u){t=x[u].a
v.$4(t[0],t[1],t[2],t[3])}},
$S:105}
B.dPs.prototype={
$4(a6,a7,a8,a9){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3=this,a4="none",a5={}
if(!a3.a)return
x=a3.b
w=x[a6]
v=x[a7-1]
u=a3.c
t=u[a8]
s=w.e
r=t.e
q=s===r
p=!q
o=v.f
n=u[a9-1].f
m=o===n
if(q&&m)return
a5.a=a5.b=a5.c=null
x=new B.dPt(a5,a6,a7,x,a8,a9,u)
if(p){l=B.eFU(s)
if(l!==B.eFU(r)){x.$0()
u=C.a.is(s)
q=a5.c
k=C.a.is(r)
j=a5.b
i=a5.a
i.toString
h=l?"opening quote only in base":"opening quote only in witness"
a3.d.$1(new B.ty(D.r1,w.b,t.b,u+A.l(q),k+A.l(j),i,h,new A.JP(!1,v.a+1,w.a)))}}g=!1
if(p){f=B.eHL(s)
e=B.eHL(r)
if(f!==e)g=f==="square"||e==="square"}else{e=a4
f=e}d=!1
if(!m){a0=B.eEp(o)
a1=B.eEp(n)
if(a0!==a1)d=a0==="square"||a1==="square"}else{a1=a4
a0=a1}if(g||d){x.$0()
x=g?f:a0
a2=B.foi(x,g?e:a1)
x=C.a.is(s)
u=a5.c
o=C.a.bT(o)
r=C.a.is(r)
s=a5.b
n=C.a.bT(n)
a5=a5.a
a5.toString
a3.d.$1(new B.ty(D.r1,w.b,t.b,x+A.l(u)+o,r+A.l(s)+n,a5,a2,new A.JP(!1,v.a+1,w.a)))}},
$S:105}
B.dPt.prototype={
$0(){var x,w,v,u,t=this,s=t.a
if(s.c==null){x=A.a([],y.s)
for(w=t.b,v=t.c,u=t.d;w<v;++w)x.push(u[w].c)
s.c=C.b.v(x," ")}if(s.b==null){x=A.a([],y.s)
for(w=t.e,v=t.f,u=t.r;w<v;++w)x.push(u[w].c)
s.b=C.b.v(x," ")}if(s.a==null)s.a=B.ejM(t.d,t.b,t.c)},
$S:0}
B.dPu.prototype={
$4(a6,a7,a8,a9){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5=this
if(a6===a7||a8===a9||!a5.a){a5.b.$4(a6,a7,a8,a9)
return}x=y.s
w=A.a([],x)
for(v=a5.c,u=a5.d,t=a6;t<a7;++t)w.push(A.kE(v[t].d,u))
s=A.a([],x)
for(r=a5.e,t=a8;t<a9;++t)s.push(A.kE(r[t].d,u))
q=A.b4c(w,s)
p=a7-a6
for(w=a5.r,u=a5.b,s=a5.f,o=a8,n=a6,t=0;t<p;){m=q[t]
if(m==null){++t
continue}l=m.a
k=m.b
j=t+1
for(;;){if(!(j<p&&J.y(q[j],m)))break;++j}i=a6+t
h=a6+j
g=a8+l
f=g+k
u.$4(n,i,o,g)
e=v[i]
d=r[g]
a0=A.a([],x)
for(a1=i;a1<h;++a1)a0.push(v[a1].c)
a0=C.b.v(a0," ")
a2=A.a([],x)
for(a1=g;a1<f;++a1)a2.push(r[a1].c)
a2=C.b.v(a2," ")
a3=B.ejM(v,i,h)
a4=v[i]
s.$1(new B.ty(D.ji,e.b,d.b,a0,a2,a3,null,new A.JP(!1,v[h-1].a+1,a4.a)))
w.$4(i,h,g,f)
t=j
o=f
n=h}u.$4(n,a7,o,a9)},
$S:105}
B.dso.prototype={
$1(d){var x=d.b[1]
x.toString
return x},
$S:13}
B.djT.prototype={
$1(d){var x
switch(d){case"square":x="square bracket [ ]"
break
case"paren":x="parenthesis ( )"
break
default:x="no bracket"
break}return x},
$S:3}
B.bbh.prototype={
$2(d,e){var x=this.a,w=x.h(0,e)
if(w==null){w=A.a([],y.s)
x.i(0,e,w)
x=w}else x=w
return J.aN(x,d)},
$S:73}
B.bbi.prototype={
$2(d,e){return C.h.P(J.a4(e.b),J.a4(d.b))},
$S:2469}
B.bx5.prototype={
$1(d){return d.d},
$S:z+6}
B.bx4.prototype={
$1(d){var x=A.x(d,"&","&amp;")
x=A.x(x,"<","&lt;")
x=A.x(x,">","&gt;")
return A.x(x,'"',"&quot;")},
$S:3}
B.bx2.prototype={
$1(d){return"#"+A.l(this.a.$1(B.ex0(d)))},
$S:3}
B.bx3.prototype={
$2(d,e){var x,w
if(d===this.a)return
x=this.b
w=this.c
w='<rdg wit="'+J.fy(e,new B.bx1(w),y.N).v(0," ")+'">'+A.l(w.$1(d))+"</rdg>"
x.a+=w},
$S:182}
B.bx1.prototype={
$1(d){return"#"+A.l(this.a.$1(B.ex0(d)))},
$S:3}
B.bx0.prototype={
$1(d){var x=A.x(d,"&","&amp;")
x=A.x(x,"<","&lt;")
x=A.x(x,">","&gt;")
return A.x(x,'"',"&quot;")},
$S:3}
B.bwZ.prototype={
$2(d,e){var x,w,v,u,t,s,r,q,p=this
if(d.length===0)return
x="n"+ ++p.a.a
w=p.b
v='    <node id="'+x+'"><data key="d0">'+A.l(p.c.$1(d))+'</data><data key="d1">'+p.d+'</data><data key="d3">'+p.e.e.b+"</data></node>\n"
w.a+=v
for(w=J.A(e),v=p.f,u=p.r,t=y.s;w.k();){s=w.gp()
r=v.h(0,s)
r.toString
r=new A.f(r,x)
q=u.h(0,r)
if(q==null){q=A.a([],t)
u.i(0,r,q)
r=q}else r=q
r.push(s)
v.i(0,s,x)}},
$S:182}
B.bx_.prototype={
$2(d,e){var x=this.b,w='    <edge id="e'+ ++this.a.b+'" source="'+d.a+'" target="'+d.b+'"><data key="d2">'+A.l(this.c.$1(J.d0(e," ")))+"</data></edge>\n"
x.a+=w},
$S:542}
B.bwY.prototype={
$1(d){var x=A.x(d,"\\","\\\\")
return A.x(x,'"','\\"')},
$S:3}
B.bwW.prototype={
$2(d,e){var x,w,v,u,t,s,r,q,p=this
if(d.length===0)return
x="n"+ ++p.a.a
w=p.b
v="  "+x+' [label="'+A.l(p.c.$1(d))+'"];\n'
w.a+=v
for(w=J.A(e),v=p.d,u=p.e,t=y.s;w.k();){s=w.gp()
r=v.h(0,s)
r.toString
r=new A.f(r,x)
q=u.h(0,r)
if(q==null){q=A.a([],t)
u.i(0,r,q)
r=q}else r=q
r.push(s)
v.i(0,s,x)}},
$S:182}
B.bwX.prototype={
$2(d,e){var x=this.a,w="  "+d.a+" -> "+d.b+' [label="'+A.l(this.b.$1(J.d0(e,", ")))+'"];\n'
x.a+=w},
$S:542}
B.bwV.prototype={
$1(d){var x
if(C.a.l(d,",")||C.a.l(d,'"')||C.a.l(d,"\n"))x='"'+A.x(d,'"','""')+'"'
else x=d
return x},
$S:3}
B.bZf.prototype={
$1(d){return d.length!==0},
$S:1}
B.dPo.prototype={
$1(d){var x=this.a,w=A.aL(d,x)
if(w.length===0)return""
return this.b?A.kE(w,x):w},
$S:3}
B.dPj.prototype={
$1(d){return d.length>=4&&A.b4f(d,this.a,1)},
$S:1}
B.dPn.prototype={
$1(d){var x,w,v=d.a,u=this.a,t=v.h(0,C.b.gA(u))
if(t==null)t=""
for(u=A.au(u,1,null,A.P(u).c),x=u.$ti,u=new A.N(u,u.gq(0),x.j("N<Y.E>")),x=x.j("Y.E");u.k();){w=u.d
w=v.h(0,w==null?x.a(w):w)
if((w==null?"":w)!==t)return!0}return!1},
$S:z+1}
B.dPl.prototype={
$1(d){return C.b.S(this.a,new B.dPm(d))},
$S:z+1}
B.dPm.prototype={
$1(d){var x=this.a.a.h(0,d)
return(x==null?"":x).length===0},
$S:1}
B.dPk.prototype={
$2(d,e){return J.a4(d.b)>=J.a4(e.b)?d:e},
$S:2471}
B.dm7.prototype={
$1(d){return d.length===0},
$S:1}
B.e6c.prototype={
$1(d){var x=A.x(d,"&quot;",'"')
x=A.x(x,"&apos;","'")
x=A.x(x,"&lt;","<")
x=A.x(x,"&gt;",">")
return A.x(x,"&amp;","&")},
$S:3}
B.e6b.prototype={
$1(d){var x,w=this.a.h(0,d)
if(w==null)w=""
x=w.toLowerCase()
return d==="start"||d==="end"||x==="#start"||x==="#end"},
$S:1}
B.e68.prototype={
$1(d){return!this.a.$1(d)&&!this.b.J(d)},
$S:1}
B.e69.prototype={
$0(){var x=this.a.h(0,this.b)
return x==null?1:x},
$S:8}
B.e6a.prototype={
$0(){var x=this.a.h(0,this.b)
x.toString
return x},
$S:z+7}
B.e5t.prototype={
$2(d,e){return d.a.a-e.a.a},
$S:2472}
B.bao.prototype={
$0(){return this.a.a},
$S:8};(function inheritance(){var x=a.inheritMany
x(A.uq,[B.pO,B.lo])
x(A.a_,[B.ty,B.v8,B.aZZ,B.YH,B.Cb,B.W5,B.Ja])
x(A.iD,[B.bbf,B.bb8,B.bbb,B.bbc,B.bbd,B.bbe,B.dPx,B.dPq,B.dPr,B.dPv,B.dPw,B.dPs,B.dPu,B.dso,B.djT,B.bx5,B.bx4,B.bx2,B.bx1,B.bx0,B.bwY,B.bwV,B.bZf,B.dPo,B.dPj,B.dPn,B.dPl,B.dPm,B.dm7,B.e6c,B.e6b,B.e68])
x(A.l9,[B.bbg,B.bba,B.eaf,B.bbh,B.bbi,B.bx3,B.bwZ,B.bx_,B.bwW,B.bwX,B.dPk,B.e5t])
x(A.l8,[B.bb9,B.dPt,B.e69,B.e6a,B.bao])})()
var y=(function rtii(){var x=A.ai
return{A:x("pO"),e:x("z<ty>"),L:x("z<v8>"),J:x("z<Cb>"),p:x("z<v<e>>"),z:x("z<K<b,a_>>"),y:x("z<mF>"),d:x("z<+base,witness(v<e>,v<e>)>"),n:x("z<+(e,e)>"),b:x("z<+(e,e,e,e)>"),h:x("z<+fromSegment,text,toSegment,witness(e,b,e,b)>"),W:x("z<bw<b>>"),s:x("z<b>"),Q:x("z<Ja>"),B:x("z<aZZ>"),t:x("z<e>"),a:x("v<b>"),H:x("v<e>"),f:x("K<b,b>"),K:x("a_"),O:x("+(b,b)"),x:x("+(b,e)"),F:x("jE"),c:x("bV<Ja>"),N:x("b"),r:x("lo"),S:x("e"),X:x("a_?"),T:x("b?")}})();(function constants(){var x=a.makeConstList
D.w2=new B.pO(0,"omission")
D.w3=new B.pO(1,"insertion")
D.El=new B.pO(2,"substitution")
D.ji=new B.pO(3,"spelling")
D.r1=new B.pO(4,"punctuation")
D.aM4=new A.ad("GraphML contains no <node> elements",null,null)
D.Ot=new B.lo(8,"substantive")
D.CD=new B.lo(1,"orthographic")
D.Or=new B.lo(2,"omission")
D.Os=new B.lo(3,"addition")
D.CE=new B.lo(4,"transposition")
D.a1m=x([],y.J)
D.a1n=x([],y.h)
D.CC=new B.lo(0,"invariant")
D.lR6=new B.lo(5,"grammatical")
D.lR7=new B.lo(6,"lexical")
D.lR8=new B.lo(7,"nonsense")
D.a2H=x([D.CC,D.CD,D.Or,D.Os,D.CE,D.lR6,D.lR7,D.lR8,D.Ot],A.ai("z<lo>"))})();(function lazyInitializers(){var x=a.lazyFinal
x($,"hcA","f5N",()=>A.r("[\\-\\u00AD\\u2010\\u2011\\u2E17]",!0,!1,!1,!1))
x($,"h8G","f2M",()=>A.r('["\xab\xbb\u201c\u201e\u201a\u2018\u2039\u203a]',!0,!1,!1,!1))
x($,"hc2","eed",()=>A.r("\\s",!0,!1,!1,!1))
x($,"h4m","f_r",()=>A.r("\\.head\\d*$",!0,!1,!1,!1))
x($,"hc3","f5r",()=>A.r("([\xab\u2039])[\\s\\u00A0\\u202F]+$",!0,!1,!1,!1))
x($,"h7T","f27",()=>A.eF(null))
x($,"h3Y","f_7",()=>A.r("<key\\b([^>]*)/?>",!1,!1,!1,!1))
x($,"h3Z","f_8",()=>A.r("<node\\b([^>]*)>(.*?)</node>",!1,!0,!1,!1))
x($,"h3X","f_6",()=>A.r("<edge\\b([^>]*)>(.*?)</edge>",!1,!0,!1,!1))
x($,"h3W","eqT",()=>A.r("<data\\b([^>]*)>(.*?)</data>",!1,!0,!1,!1))
x($,"h6q","f1_",()=>A.r("[\\p{L}\\p{N}]",!0,!1,!1,!0))})()};
(a=>{a["Ze2MwNWbL9nRFc14sqJ+OMqxdLE="]=a.current})($__dart_deferred_initializers__);
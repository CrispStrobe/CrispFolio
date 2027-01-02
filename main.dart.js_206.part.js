((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,B,A,C={
eH3(d){var x,w=d.toLowerCase()
if(A.a.l(w,"pirkei derabbi eliezer")||A.a.l(w,"pirqei"))return D.iFN
if(A.a.l(w,"rashi")||A.a.l(w,"ibn ezra")||A.a.l(w,"ramban")||A.a.l(w,"mishneh torah"))return D.iHd
if(A.a.l(w,"zohar"))return D.iBo
if(A.a.H(w,"mishnah "))return D.izL
if(A.a.H(w,"tosefta "))return D.izo
if(A.a.l(w,"rabbah")||A.a.l(w,"midrash"))return D.iGT
x=B.r("\\b(shabbat|sanhedrin|berakhot|yoma|pesachim|megillah|sotah|bava|ketubot|gittin)\\b",!0,!1,!1,!1)
if(x.b.test(w))return D.iE4
return D.iBp},
eKr(d){var x,w,v,u,t,s,r=B.a([],y.x),q=new B.aP("")
for(x=d.length,w=!1,v=0;v<x;++v){u=d[v]
if(u==='"'){if(w){t=v+1
t=t<x&&d[t]==='"'}else t=!1
if(t){q.a+='"';++v}else w=!w}else{t=u===","&&!w
s=q.a
if(t){r.push(A.a.n(s.charCodeAt(0)==0?s:s))
q.a=""}else q.a=s+u}}x=q.a
r.push(A.a.n(x.charCodeAt(0)==0?x:x))
return r},
epk(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j="allusion",i=A.a.n(d),h=y.w,g=B.n(h,y.m),f=B.a([],y.C),e=new C.e7t(g,f)
if(A.a.H(i,"["))for(x=J.A(y.t.a(A.p.b4(i,null))),w=y.d,v=y.B,u=0;x.k();){t=x.gp()
if(u>=5000)break
if(!v.b(t))continue
s=w.a(t.h(0,"refs"))
if(s==null)r=null
else{s=J.fz(s,new C.e7w(),h)
s=B.L(s,s.$ti.j("X.E"))
r=s}if(r==null)r=A.d
if(r.length<2)continue
s=r[0]
q=r[1]
p=t.h(0,"type");++u
e.$4(s,q,B.l(p==null?j:p),u)}else{o=A.a.bk(i,B.r("\\r?\\n",!0,!1,!1,!1))
u=0
n=0
for(;;){if(!(n<o.length&&u<5000))break
A:{m=A.a.n(o[n])
if(m.length===0)break A
l=C.eKr(m)
if(l.length<2)break A
if(n===0){h=l[0]
h=B.aW(h.toLowerCase(),"citation",0)}else h=!1
if(h)break A
k=l.length>=3&&l[2].length!==0?l[2]:j;++u
e.$4(l[0],l[1],k,u)}++n}}return B.Nu(f,new B.aL(g,g.$ti.j("aL<2>")))},
epg(a3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=null,d="urn:cts:",a0=A.a.bk(A.a.n(a3),B.r("\\r?\\n",!0,!1,!1,!1)),a1=B.n(y.w,y.m),a2=B.a([],y.C)
for(x=(a0.length!==0&&A.a.l(A.b.gA(a0),"\t")?"\t":",")==="\t",w=y.x,v=y.e,u=v.j("X.E"),t=0;t<a0.length;++t){s=A.a.n(a0[t])
if(s.length===0||A.a.H(s,"#"))continue
if(x)r=B.L(new B.W(B.a(s.split("\t"),w),new C.e6S(),v),u)
else r=C.eKr(s)
if(r.length<4)continue
if(t===0){q=r[0]
q=B.aW(q.toLowerCase(),"id",0)}else q=!1
if(q)continue
p=r[0]
if(p.length===0)p="biblindex-"+t
o=r[1]
n=r[2]
m=C.fet(r[3])
q=r.length
l=q>4&&r[4].length!==0?r[4]:"grc"
k=q>5&&r[5].length!==0?r[5]:o
j=q>6?B.bb(r[6],e):e
i=r.length>7?B.bb(r[7],e):e
h=r.length>8&&r[8].length!==0?r[8]:n+" in "+k
if(A.a.H(n,"sefaria:")||A.a.H(n,d))g=n
else g="sefaria:"+B.x(n," ","_")
f=A.a.H(o,d)||A.a.H(o,"biblindex:")?o:"biblindex:"+o
a1.ak(g,new C.e6T(g,n))
a1.ak(f,new C.e6U(f,k,l,j,i))
q=m===A.kM?0.92:0.8
a2.push(new B.ix("biblindex-"+p,g,f,m,h,"BIBLINDEX patristic citation ("+n+" \u2192 "+k+").",q,"BIBLINDEX","",""))}return B.Nu(a2,new B.aL(a1,a1.$ti.j("aL<2>")))},
e7t:function e7t(d,e){this.a=d
this.b=e},
e7u:function e7u(d,e,f){this.a=d
this.b=e
this.c=f},
e7v:function e7v(d,e,f){this.a=d
this.b=e
this.c=f},
e7w:function e7w(){},
e6S:function e6S(){},
e6T:function e6T(d,e){this.a=d
this.b=e},
e6U:function e6U(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
fet(d){var x,w,v=A.a.n(d),u=B.x(v.toLowerCase(),"-","_")
for(x=0;x<6;++x){w=D.a3u[x]
if(w.c===u||w.b.toLowerCase()===u)return w}if(A.a.l(u,"quot"))return A.kM
if(A.a.l(u,"polem"))return A.H7
if(A.a.l(u,"oral")||A.a.l(u,"motif"))return A.kN
if(A.a.l(u,"exeg")||A.a.l(u,"tafsir")||A.a.l(u,"comment"))return A.kL
if(A.a.l(u,"cognate")||A.a.l(u,"lex"))return D.VT
return A.iC}},D
J=c[1]
B=c[0]
A=c[2]
C=a.updateHolder(c[173],C)
D=c[193]
var z=a.updateTypes([])
C.e7t.prototype={
$4(d,e,f,g){var x,w,v,u,t,s={}
if(d.length===0||e.length===0)return
x="sefaria:"+B.x(d," ","_")
w="sefaria:"+B.x(e," ","_")
s.a=s.b=s.c=s.d=null
v=C.eH3(d).a
s.d=v[0]
s.c=v[1]
s.b=v[2]
s.a=v[3]
s.e=s.f=s.r=s.w=null
v=C.eH3(e).a
s.w=v[0]
s.r=v[1]
s.f=v[2]
s.e=v[3]
v=this.a
v.ak(x,new C.e7u(s,x,d))
v.ak(w,new C.e7v(s,w,e))
u=f.toLowerCase()
A:{if("quotation"===u||"explicit"===u){v=A.kM
break A}if("commentary"===u||"midrash"===u||"targum"===u){v=A.kL
break A}v=A.iC
break A}t=v===A.kL?0.85:0.78
this.b.push(new B.ix("sefaria-link-"+g,x,w,v,"Sefaria "+f+" ("+d+" \u2192 "+e+")",'Imported from Sefaria-Export links table (type="'+f+'").',t,"Sefaria Open Data","CC-BY-SA-4.0",""))},
$S:2489}
C.e7u.prototype={
$0(){var x=this.a
return new B.ht(this.b,this.c,x.d,x.c,x.b,x.a,"sefaria","Sefaria Open Data","CC-BY-SA-4.0","")},
$S:317}
C.e7v.prototype={
$0(){var x=this.a
return new B.ht(this.b,this.c,x.w,x.r,x.f,x.e,"sefaria","Sefaria Open Data","CC-BY-SA-4.0","")},
$S:317}
C.e7w.prototype={
$1(d){return B.l(d)},
$S:183}
C.e6S.prototype={
$1(d){return A.a.n(d)},
$S:3}
C.e6T.prototype={
$0(){return new B.ht(this.a,this.b,A.hb,"grc",-300,100,"","BIBLINDEX / Septuagint-NT","","")},
$S:317}
C.e6U.prototype={
$0(){var x=this,w=x.c,v=w==="syr"?A.mp:A.rZ
return new B.ht(x.a,x.b,v,w,x.d,x.e,"","BIBLINDEX","","")},
$S:317};(function inheritance(){var x=a.inheritMany
x(B.iF,[C.e7t,C.e7w,C.e6S])
x(B.la,[C.e7u,C.e7v,C.e6T,C.e6U])})()
var y={m:B.ai("ht"),C:B.ai("z<ix>"),x:B.ai("z<b>"),t:B.ai("v<a_?>"),B:B.ai("K<@,@>"),e:B.ai("W<b,b>"),w:B.ai("b"),d:B.ai("v<@>?")};(function constants(){var x=a.makeConstList
D.VT=new B.xG("lexical_cognate","Semitic lexical cognate / loanword",5,"lexicalCognate")
D.a3u=x([A.kM,A.iC,A.H7,A.kN,A.kL,D.VT],B.ai("z<xG>"))
D.izo=new B.a8([A.e7,"hbo",220,300])
D.izL=new B.a8([A.e7,"hbo",180,220])
D.iBo=new B.a8([A.e7,"arc",1280,1300])
D.iBp=new B.a8([A.hb,"hbo",-600,-200])
D.iE4=new B.a8([A.e7,"arc",350,550])
D.iFN=new B.a8([A.e7,"hbo",750,850])
D.iGT=new B.a8([A.e7,"arc",400,550])
D.iHd=new B.a8([A.e7,"hbo",1050,1270])})()};
(a=>{a["lRRkk2r5lGcsiD/jlpS5Ayczirg="]=a.current})($__dart_deferred_initializers__);
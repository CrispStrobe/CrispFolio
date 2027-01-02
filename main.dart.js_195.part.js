((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,B,C={
emz(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j="id\tlabel\tdomain\tsense\tloci\texpressions\n",i="\t",h=" ",g="[\\r\\n]+",f=new A.aP(j)
for(x=d.length,w=y.s,v=j,u=0;u<d.length;d.length===x||(0,A.k)(d),++u){t=d[u]
v=A.a([],w)
for(s=t.d,r=s.length,q=0;q<s.length;s.length===r||(0,A.k)(s),++q){p=s[q]
o=p.c
n=p.a
o=o.length===0?n:n+"-"+o
n=A.a([p.b],w)
B.b.t(n,p.e)
v.push(o+": "+B.b.v(n,"|"))}m=B.b.v(v,"; ")
v=A.x(t.a,i,h)
s=A.r(g,!0,!1,!1,!1)
v=B.a.n(A.x(v,s,h))
s=A.x(t.b,i,h)
r=A.r(g,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,h))
r=A.x(t.c,i,h)
o=A.r(g,!0,!1,!1,!1)
r=B.a.n(A.x(r,o,h))
o=A.x(t.e,i,h)
n=A.r(g,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,h))
n=J.d0(t.w,"; ")
n=A.x(n,i,h)
l=A.r(g,!0,!1,!1,!1)
n=B.a.n(A.x(n,l,h))
l=A.x(m,i,h)
k=A.r(g,!0,!1,!1,!1)
v=B.b.v(A.a([v,s,r,o,n,B.a.n(A.x(l,k,h))],w),i)+"\n"
v=f.a+=v}return v.charCodeAt(0)==0?v:v},
fP9(b2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0=A.a([],y.x),b1=B.aT.a2(b2)
for(x=b1.length,w=y.s,v=y.T,u=!0,t=0;t<b1.length;b1.length===x||(0,A.k)(b1),++t){s=b1[t]
r=B.a.n(s)
q=!1
if(r.length===0||B.a.H(r,"#"))continue
p=s.split("\t")
if(u){o=p.length
o=o!==0&&B.a.n(p[0]).toLowerCase()==="id"&&o>=2&&B.a.n(p[1]).toLowerCase()==="label"}else o=!1
if(o){u=q
continue}o=p.length
if(o<4){u=q
continue}n=B.a.n(p[0])
m=B.a.n(p[1])
l=B.a.n(p[2])
if(o>=6){k=B.a.n(p[3])
o=A.a([],w)
for(j=p[4].split(";"),i=j.length,h=0;h<i;++h){g=B.a.n(j[h])
if(g.length!==0)o.push(g)}f=p[5]
e=o}else{if(o===5){k=B.a.n(p[3])
f=p[4]}else{f=p[3]
k=""}e=B.e}d=A.a([],v)
for(o=f.split(";"),j=o.length,h=0;h<o.length;o.length===j||(0,A.k)(o),++h){a0=o[h]
a1=B.a.aD(a0,":")
if(a1<=0)continue
a2=B.a.n(B.a.M(a0,0,a1))
a3=B.a.n(B.a.a_(a0,a1+1))
if(a2.length===0||a3.length===0)continue
i=A.a([],w)
for(g=a3.split("|"),a4=g.length,a5=0;a5<a4;++a5){a6=B.a.n(g[a5])
if(a6.length!==0)i.push(a6)}if(i.length===0)continue
a7=B.a.aD(a2,"-")
g=a7>0
a8=g?B.a.n(B.a.M(a2,0,a7)):a2
a9=g?B.a.n(B.a.a_(a2,a7+1)):""
g=B.b.gA(i)
d.push(new A.d(a8,g,a9,"",i.length>1?B.b.eL(i,1):B.e))}if(n.length===0||m.length===0||d.length===0){u=q
continue}b0.push(new A.aa(n,m,l.length===0?"Custom":l,d,k,"","",e))
u=q}return b0},
eMr(d){var x,w,v=A.a([],y.d)
for(x=d.length,w=0;w<d.length;d.length===x||(0,A.k)(d),++w)v.push(d[w].G())
return A.cV(A.R(["concepts",v],y.N,y.J),null,"  ")},
fP8(d){var x,w,v,u,t,s,r,q="concepts",p=B.p.b6(d,null),o=y.W
if(o.b(p))x=p
else{if(y.F.b(p)&&y.j.b(p.h(0,q))){w=p.h(0,q)
w.toString
o.a(w)}else throw A.t(D.aIs)
x=w}v=A.a([],y.x)
for(o=J.A(x),w=y.N,u=y.X,t=y.f;o.k();){s=o.gp()
if(!t.b(s))continue
r=A.ez6(s.cC(0,w,u))
if(r.a.length!==0&&r.b.length!==0&&r.d.length!==0)v.push(r)}return v},
eP6(d){var x=B.a.is(d)
if(x.length===0)return B.p2
if(B.a.H(x,"{")||B.a.H(x,"["))return C.fP8(x)
return C.fP9(d)},
eMf(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g="\t",f=" ",e="[\\r\\n]+"
for(x=d.length,w=y.s,v=0,u="ref\tconcept_id\tconcept\tdomain\tstatus\tsource_lang\tsource_form\ttarget_lang\ttarget_form\tsource_excerpt\ttarget_excerpt\n";v<d.length;d.length===x||(0,A.k)(d),++v){t=d[v]
s=A.x(t.d,g,f)
r=A.r(e,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,f))
r=A.x(t.a,g,f)
q=A.r(e,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,f))
q=A.x(t.b,g,f)
p=A.r(e,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,f))
p=A.x(t.c,g,f)
o=A.r(e,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,f))
o=t.z?"matched":"unmatched"
n=A.x(t.e,g,f)
m=A.r(e,!0,!1,!1,!1)
n=B.a.n(A.x(n,m,f))
m=A.x(t.r,g,f)
l=A.r(e,!0,!1,!1,!1)
m=B.a.n(A.x(m,l,f))
l=A.x(t.f,g,f)
k=A.r(e,!0,!1,!1,!1)
l=B.a.n(A.x(l,k,f))
k=A.x(t.w,g,f)
j=A.r(e,!0,!1,!1,!1)
k=B.a.n(A.x(k,j,f))
j=A.x(t.x,g,f)
i=A.r(e,!0,!1,!1,!1)
j=B.a.n(A.x(j,i,f))
i=A.x(t.y,g,f)
h=A.r(e,!0,!1,!1,!1)
u+=B.b.v(A.a([s,r,q,p,o,n,m,l,k,j,B.a.n(A.x(i,h,f))],w),g)+"\n"}return u.charCodeAt(0)==0?u:u},
eLo(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=y.N,l=y.m,k=A.n(m,l)
for(x=d.r,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
k.i(0,u.a,u)}m=A.n(m,l)
for(l=e.r,w=l.length,v=0;v<l.length;l.length===w||(0,A.k)(l),++v){u=l[v]
m.i(0,u.a,u)}t=A.a([],y.O)
w=y.K
s=A.a([],w)
r=A.a([],w)
for(w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
q=u.a
p=m.h(0,q)
if(p!=null)t.push(new C.Il(q,u.b,u.c,u.d,p.d,u.f,p.f))
else s.push(u)}for(m=l.length,v=0;v<l.length;l.length===m||(0,A.k)(l),++v){u=l[v]
if(!k.J(u.a))r.push(u)}B.b.a3(t,new C.dQE())
o=k.a+r.length
n=o===0?0:t.length/o
return new C.bW5(d.a,d.b,d.c,e.a,e.b,e.c,n,t,s,r)},
eMy(d){var x,w,v,u,t,s,r,q,p,o,n,m,l="\t",k=" ",j="[\\r\\n]+"
for(x=d.r,w=x.length,v=y.s,u=0,t="concept_id\tlabel\tdomain\tpassage_count\tmatched_forms\tsample_refs\n";u<x.length;x.length===w||(0,A.k)(x),++u){s=x[u]
r=A.x(s.a,l,k)
q=A.r(j,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,k))
q=A.x(s.b,l,k)
p=A.r(j,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,k))
p=A.x(s.c,l,k)
o=A.r(j,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,k))
o=B.b.v(s.f,"; ")
o=A.x(o,l,k)
n=A.r(j,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,k))
n=J.d0(s.e,", ")
n=A.x(n,l,k)
m=A.r(j,!0,!1,!1,!1)
t+=B.b.v(A.a([r,q,p,""+s.d,o,B.a.n(A.x(n,m,k))],v),l)+"\n"}return t.charCodeAt(0)==0?t:t},
KC(d){var x=A.x(d,"|","\\|"),w=A.r("[\\r\\n]+",!0,!1,!1,!1)
return B.a.n(A.x(x,w," "))},
eMx(d){var x,w,v,u,t,s,r,q,p,o="|",n="\\|",m="[\\r\\n]+",l=" ",k=d.r,j="# Philosophical Concept Profile: "+C.KC(d.b)+"\n\n"+("- Edition: `"+d.a+"` ("+d.c+") \xb7 Passages with terms: **"+d.e+"/"+d.d+"** \xb7 Concepts attested: **"+k.length+"**\n"),i=d.f
if(i.a!==0){x=A.w(i).j("a6<1,2>")
w=A.M(new A.a6(i,x),x.j("I.E"))
B.b.a3(w,new C.dV2())
j+="- Domains: "+new A.W(w,new C.dV3(),A.P(w).j("W<1,b>")).v(0," \xb7 ")+"\n"}j+="\n"
i=k.length
if(i===0){j+="_No attested philosophical concepts found._\n"
return j.charCodeAt(0)==0?j:j}j+="| Concept | Domain | Passages | Matched Forms | Sample Refs |\n|---|---|---:|---|---|\n"
for(v=0;v<k.length;k.length===i||(0,A.k)(k),++v){u=k[v]
x=A.x(u.b,o,n)
t=A.r(m,!0,!1,!1,!1)
x=B.a.n(A.x(x,t,l))
t=A.x(u.a,o,n)
s=A.r(m,!0,!1,!1,!1)
t=B.a.n(A.x(t,s,l))
s=A.x(u.c,o,n)
r=A.r(m,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,l))
r=B.b.v(u.f,", ")
r=A.x(r,o,n)
q=A.r(m,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,l))
q=J.d0(u.e,", ")
q=A.x(q,o,n)
p=A.r(m,!0,!1,!1,!1)
j+="| "+x+" (`"+t+"`) | "+s+" | "+u.d+" | "+r+" | "+B.a.n(A.x(q,p,l))+" |\n"}i=d.w
if(i.length!==0){j+="\n## Top Concept Co-Occurrences\n\n| Concept A | Concept B | Shared Passages | Sample Refs |\n|---|---|---:|---|\n"
for(i=A.au(i,0,A.aO(15,"count",y.S),A.P(i).c),x=i.$ti,i=new A.N(i,i.gq(0),x.j("N<Y.E>")),x=x.j("Y.E");i.k();){t=i.d
if(t==null)t=x.a(t)
s=t.b
s=A.x(s,o,n)
r=A.r(m,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,l))
r=t.d
r=A.x(r,o,n)
q=A.r(m,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,l))
q=t.e
t=J.d0(t.f,", ")
t=A.x(t,o,n)
p=A.r(m,!0,!1,!1,!1)
j+="| "+s+" | "+r+" | "+q+" | "+B.a.n(A.x(t,p,l))+" |\n"}}return j.charCodeAt(0)==0?j:j},
eMw(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k="\t",j=" ",i="[\\r\\n]+",h="; "
for(x=d.w,w=x.length,v=y.s,u=0,t="status\tconcept_id\tlabel\tdomain\tfirst_count\tsecond_count\tfirst_forms\tsecond_forms\n";u<x.length;x.length===w||(0,A.k)(x),++u){s=x[u]
r=A.x(s.a,k,j)
q=A.r(i,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,j))
q=A.x(s.b,k,j)
p=A.r(i,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=A.x(s.c,k,j)
o=A.r(i,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=B.b.v(s.f,h)
o=A.x(o,k,j)
n=A.r(i,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,j))
n=B.b.v(s.r,h)
n=A.x(n,k,j)
m=A.r(i,!0,!1,!1,!1)
t+=B.b.v(A.a(["shared",r,q,p,""+s.d,""+s.e,o,B.a.n(A.x(n,m,j))],v),k)+"\n"}for(x=d.x,w=x.length,u=0;u<x.length;x.length===w||(0,A.k)(x),++u){l=x[u]
r=A.x(l.a,k,j)
q=A.r(i,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,j))
q=A.x(l.b,k,j)
p=A.r(i,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=A.x(l.c,k,j)
o=A.r(i,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=B.b.v(l.f,h)
o=A.x(o,k,j)
n=A.r(i,!0,!1,!1,!1)
t+=B.b.v(A.a(["only_first",r,q,p,""+l.d,"0",B.a.n(A.x(o,n,j)),""],v),k)+"\n"}for(x=d.y,w=x.length,u=0;u<x.length;x.length===w||(0,A.k)(x),++u){l=x[u]
r=A.x(l.a,k,j)
q=A.r(i,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,j))
q=A.x(l.b,k,j)
p=A.r(i,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=A.x(l.c,k,j)
o=A.r(i,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=B.b.v(l.f,h)
o=A.x(o,k,j)
n=A.r(i,!0,!1,!1,!1)
t+=B.b.v(A.a(["only_second",r,q,p,"0",""+l.d,"",B.a.n(A.x(o,n,j))],v),k)+"\n"}return t.charCodeAt(0)==0?t:t},
eMv(d){var x,w,v,u,t="\\|",s="[\\r\\n]+",r=", ",q="- **Distinct to `",p=C.KC(d.b),o=C.KC(d.e),n=d.a,m=d.c,l=d.d,k=d.f,j=B.i.K(d.r*100,1),i=d.w,h=i.length,g=d.x,f=d.y
j="# Cross-Work Concept Comparison: "+p+" \u2194 "+o+"\n\n"+("- First: `"+n+"` ("+m+") \xb7 Second: `"+l+"` ("+k+") \xb7 Jaccard overlap: **"+j+"%** \xb7 Shared: **"+h+"** \xb7 Only in first: **"+g.length+"** \xb7 Only in second: **"+f.length+"**\n")+"\n"
if(h!==0){p=j+"## Shared Concepts\n\n"+("| Concept | Domain | "+m+" Passages | "+k+" Passages | "+m+" Forms | "+k+" Forms |\n")+"|---|---|---:|---:|---|---|\n"
for(x=0;x<i.length;i.length===h||(0,A.k)(i),++x){w=i[x]
o=A.x(w.b,"|",t)
m=A.r(s,!0,!1,!1,!1)
o=B.a.n(A.x(o,m," "))
m=A.x(w.a,"|",t)
k=A.r(s,!0,!1,!1,!1)
m=B.a.n(A.x(m,k," "))
k=A.x(w.c,"|",t)
j=A.r(s,!0,!1,!1,!1)
k=B.a.n(A.x(k,j," "))
j=B.b.v(w.f,r)
j=A.x(j,"|",t)
v=A.r(s,!0,!1,!1,!1)
j=B.a.n(A.x(j,v," "))
v=B.b.v(w.r,r)
v=A.x(v,"|",t)
u=A.r(s,!0,!1,!1,!1)
p+="| "+o+" (`"+m+"`) | "+k+" | "+w.d+" | "+w.e+" | "+j+" | "+B.a.n(A.x(v,u," "))+" |\n"}p+="\n"}else p=j
if(g.length!==0)p+=q+n+"`:** "+new A.W(g,new C.dV0(),A.P(g).j("W<1,b>")).v(0,r)+"\n"
if(f.length!==0)p+=q+l+"`:** "+new A.W(f,new C.dV1(),A.P(f).j("W<1,b>")).v(0,r)+"\n"
return p.charCodeAt(0)==0?p:p},
eMk(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h="\t",g=" ",f="[\\r\\n]+"
for(x=d.f,w=x.length,v=y.s,u=y.N,t=0,s="concept_id\tlabel\tdomain\twork_count\ttotal_passages\tlanguages\tcounts_by_edition\tforms_by_language\n";t<w;++t){r=x[t]
q=r.r.gah()
p=q.dj(q,new C.dUt(),u).v(0,"; ")
q=r.w
o=A.w(q).j("a6<1,2>")
n=A.eM(new A.a6(q,o),new C.dUu(),o.j("I.E"),u).v(0," | ")
q=A.x(r.a,h,g)
o=A.r(f,!0,!1,!1,!1)
q=B.a.n(A.x(q,o,g))
o=A.x(r.b,h,g)
m=A.r(f,!0,!1,!1,!1)
o=B.a.n(A.x(o,m,g))
m=A.x(r.c,h,g)
l=A.r(f,!0,!1,!1,!1)
m=B.a.n(A.x(m,l,g))
l=B.b.v(r.f,", ")
l=A.x(l,h,g)
k=A.r(f,!0,!1,!1,!1)
l=B.a.n(A.x(l,k,g))
k=A.x(p,h,g)
j=A.r(f,!0,!1,!1,!1)
k=B.a.n(A.x(k,j,g))
j=A.x(n,h,g)
i=A.r(f,!0,!1,!1,!1)
s+=B.b.v(A.a([q,o,m,""+r.d,""+r.e,l,k,B.a.n(A.x(j,i,g))],v),h)+"\n"}return s.charCodeAt(0)==0?s:s},
eMj(d,e){var x,w,v,u,t,s,r,q,p,o,n,m="|",l="\\|",k="[\\r\\n]+",j=" ",i=B.a.n(e).length===0?"Multilingual Subcorpus Concept Profile":"Subcorpus Concept Profile: "+C.KC(e),h=d.f,g="# "+i+"\n\n"+("- Editions: **"+d.a.length+"** ("+B.b.v(d.b,", ")+") \xb7 Passages with terms: **"+d.d+"/"+d.c+"** \xb7 Concepts attested: **"+h.length+"**\n"),f=d.e
if(f.gaB(f)){f=f.gah()
x=f.b7(f)
B.b.a3(x,new C.dUq())
g+="- Domains: "+new A.W(x,new C.dUr(),A.P(x).j("W<1,b>")).v(0," \xb7 ")+"\n"}g+="\n"
f=h.length
if(f===0){g+="_No attested philosophical concepts found across this subcorpus._\n"
return g.charCodeAt(0)==0?g:g}g+="| Concept | Domain | Works | Passages | Languages | Attested Forms |\n|---|---|---:|---:|---|---|\n"
for(w=y.N,v=0;v<h.length;h.length===f||(0,A.k)(h),++v){u=h[v]
t=u.w
s=A.w(t).j("a6<1,2>")
r=A.eM(new A.a6(t,s),new C.dUs(),s.j("I.E"),w).v(0,"; ")
t=A.x(u.b,m,l)
s=A.r(k,!0,!1,!1,!1)
t=B.a.n(A.x(t,s,j))
s=A.x(u.a,m,l)
q=A.r(k,!0,!1,!1,!1)
s=B.a.n(A.x(s,q,j))
q=A.x(u.c,m,l)
p=A.r(k,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=B.b.v(u.f,", ")
p=A.x(p,m,l)
o=A.r(k,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=A.x(r,m,l)
n=A.r(k,!0,!1,!1,!1)
g+="| "+t+" (`"+s+"`) | "+q+" | "+u.d+" | "+u.e+" | "+p+" | "+B.a.n(A.x(o,n,j))+" |\n"}f=d.r
if(f.length!==0){g+="\n## Top Co-Occurring Concepts\n\n| Concept A | Concept B | Shared Passages |\n|---|---|---:|\n"
for(f=A.au(f,0,A.aO(15,"count",y.S),A.P(f).c),w=f.$ti,f=new A.N(f,f.gq(0),w.j("N<Y.E>")),w=w.j("Y.E");f.k();){t=f.d
if(t==null)t=w.a(t)
s=t.b
s=A.x(s,m,l)
q=A.r(k,!0,!1,!1,!1)
s=B.a.n(A.x(s,q,j))
q=t.d
q=A.x(q,m,l)
p=A.r(k,!0,!1,!1,!1)
g+="| "+s+" | "+B.a.n(A.x(q,p,j))+" | "+t.e+" |\n"}}return g.charCodeAt(0)==0?g:g},
eMq(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j=" ",i="\t",h="[\\r\\n]+"
for(x=d.length,w=y.s,v=0,u="#separator:tab\n#html:false\n#tags column:6\n";v<d.length;d.length===x||(0,A.k)(d),++v){t=d[v]
s=A.a([],w)
r=t.x
if(r.length!==0)s.push(r)
r=t.as
if(r.length!==0)s.push(r)
q=B.b.v(s," \u2192 ")
s=A.r("[^a-z0-9]+",!0,!1,!1,!1)
p=A.x(t.c.toLowerCase(),s,"-")
s=A.x(t.w,i,j)
r=A.r(h,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,j))
r=A.x(t.Q,i,j)
o=A.r(h,!0,!1,!1,!1)
r=B.a.n(A.x(r,o,j))
o=A.x(q,i,j)
n=A.r(h,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,j))
n=t.d
m=t.b
n=n.length!==0?m+": "+n:m
n=A.x(n,i,j)
m=A.r(h,!0,!1,!1,!1)
n=B.a.n(A.x(n,m,j))
m=J.d0(t.e,"; ")
m=A.x(m,i,j)
l=A.r(h,!0,!1,!1,!1)
m=B.a.n(A.x(m,l,j))
l=A.x("crispfolio terminology "+p+" "+t.f+"-"+t.y,i,j)
k=A.r(h,!0,!1,!1,!1)
u+=B.b.v(A.a([s,r,o,n,m,B.a.n(A.x(l,k,j))],w),i)+"\n"}return u.charCodeAt(0)==0?u:u},
eMi(d){var x,w,v,u,t,s,r,q,p,o,n="\t",m=" ",l="[\\r\\n]+",k=y.s,j=A.a(["concept_id","label","domain","total_passages"],k)
for(x=d.e,w=x.length,v=0;v<w;++v){u=x[v]
t=A.x(u,n,m)
s=A.r(l,!0,!1,!1,!1)
j.push(B.a.n(A.x(t,s,m)))}j=B.b.v(j,n)+"\n"
r=new A.aP(j)
for(x=d.r,w=x.length,v=0;v<w;++v){q=x[v]
j=A.x(q.a,n,m)
t=A.r(l,!0,!1,!1,!1)
j=B.a.n(A.x(j,t,m))
t=A.x(q.b,n,m)
s=A.r(l,!0,!1,!1,!1)
t=B.a.n(A.x(t,s,m))
s=A.x(q.c,n,m)
p=A.r(l,!0,!1,!1,!1)
j=A.a([j,t,B.a.n(A.x(s,p,m)),""+q.d],k)
for(t=q.e,s=t.length,o=0;o<s;++o)j.push(""+t[o])
j=B.b.v(j,n)+"\n"
j=r.a+=j}return j.charCodeAt(0)==0?j:j},
fD6(d){var x=A.x(d,"&","&amp;")
x=A.x(x,"<","&lt;")
x=A.x(x,">","&gt;")
x=A.x(x,'"',"&quot;")
return A.x(x,"'","&apos;")},
eMh(d,e){var x,w,v,u,t,s,r,q,p="&amp;",o="&lt;",n="&gt;",m="&quot;",l="&apos;",k=y.N,j=A.n(k,k)
for(k=d.length,x=0;x<d.length;d.length===k||(0,A.k)(d),++x){w=d[x]
j.i(0,w.a,w.b)
j.i(0,w.c,w.d)}k='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="label" for="node" attr.name="label" attr.type="string"/>\n  <key id="weight" for="edge" attr.name="weight" attr.type="int"/>\n  <key id="refs" for="edge" attr.name="refs" attr.type="string"/>\n'+('  <graph id="'+C.fD6(e.length===0?"concept_network":e)+'" edgedefault="undirected">\n')
v=j.$ti.j("ar<1>")
u=A.M(new A.ar(j,v),v.j("I.E"))
B.b.az(u)
for(v=u.length,x=0;x<u.length;u.length===v||(0,A.k)(u),++x){t=u[x]
s=A.x(t,"&",p)
s=A.x(s,"<",o)
s=A.x(s,">",n)
s=A.x(s,'"',m)
s=A.x(s,"'",l)
r=j.h(0,t)
r.toString
r=A.x(r,"&",p)
r=A.x(r,"<",o)
r=A.x(r,">",n)
r=A.x(r,'"',m)
k=k+('    <node id="'+s+'">\n')+('      <data key="label">'+A.x(r,"'",l)+"</data>\n")+"    </node>\n"}for(q=0;q<d.length;++q){w=d[q]
v=A.x(w.a,"&",p)
v=A.x(v,"<",o)
v=A.x(v,">",n)
v=A.x(v,'"',m)
v=A.x(v,"'",l)
s=A.x(w.c,"&",p)
s=A.x(s,"<",o)
s=A.x(s,">",n)
s=A.x(s,'"',m)
s=A.x(s,"'",l)
r=J.d0(w.f,"; ")
r=A.x(r,"&",p)
r=A.x(r,"<",o)
r=A.x(r,">",n)
r=A.x(r,'"',m)
k=k+('    <edge id="e'+q+'" source="'+v+'" target="'+s+'">\n')+('      <data key="weight">'+w.e+"</data>\n")+('      <data key="refs">'+A.x(r,"'",l)+"</data>\n")+"    </edge>\n"}k+="  </graph>\n</graphml>\n"
return k.charCodeAt(0)==0?k:k},
dnL(d){var x=A.r("[\\r\\n]+",!0,!1,!1,!1),w=B.a.n(A.x(d,x," "))
if(B.a.l(w,",")||B.a.l(w,'"'))return'"'+A.x(w,'"','""')+'"'
return w},
eMg(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=y.s,l=A.a(["edition_id","title","language","total_passages"],m)
for(x=d.a,w=x.length,v=0;v<w;++v)l.push(C.dnL(x[v]))
l=B.b.v(l,",")+"\n"
u=new A.aP(l)
for(x=d.d,w=x.length,v=0;v<w;++v){t=x[v]
l=t.d
s=A.a([C.dnL(t.a),C.dnL(t.b),C.dnL(t.c),""+l],m)
for(r=t.e,q=r.length,p=l<=0,o=0;o<q;++o){if(e)n=B.i.K(p?0:r[o]*1000/l,2)
else n=""+r[o]
s.push(n)}l=B.b.v(s,",")+"\n"
l=u.a+=l}return l.charCodeAt(0)==0?l:l},
eLm(b2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9=b2.d,b0=b2.a.length,b1=a9.length
if(b1<2||b0===0)return D.I8
x=A.a([],y.b)
for(w=y.n,v=0;v<b1;++v){u=a9[v]
t=A.a([],w)
for(s=u.e,r=u.d,q=r<=0,p=0;p<b0;++p)t.push(q?0:s[p]*1000/r)
x.push(t)}w=A.a([],w)
for(t=x.length,s=y.V,v=0;v<x.length;x.length===t||(0,A.k)(x),++v)w.push(Math.sqrt(B.b.bo(x[v],0,new C.dQA(),s)))
o=A.a([],y.i)
for(t=y.N,s=y.D,r=y.C,q=r.j("N<Y.E>"),n=r.j("Y.E"),m=b2.b,l=y.k,k=0;k<b1;k=j)for(j=k+1,i=j;i<b1;++i){h=A.a([],l)
for(g=0,p=0;p<b0;++p){f=x[k][p]
e=x[i][p]
if(f>0&&e>0){d=f*e
g+=d
h.push(new A.f(d,m[p]))}}a0=w[k]*w[i]
a1=a0<=0?0:B.i.a7(g/a0,0,1)
B.b.a3(h,new C.dQB())
a2=a9[k]
a3=a9[i]
a4=h.length
a5=[]
a6=new A.bs(h,0,5,r)
a6.cG(h,0,5,s)
a6=new A.N(a6,a6.gq(0),q)
while(a6.k()){a7=a6.d
a5.push((a7==null?n.a(a7):a7).b)}a8=A.dH(a5,!1,t)
a8.$flags=3
o.push(new C.xd(a2.a,a2.b,a2.c,a3.a,a3.b,a3.c,a1,a4,a8))}B.b.a3(o,new C.dQC())
return o},
emy(a0){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h="|",g="\\|",f="[\\r\\n]+",e=" ",d=B.a.n("").length!==0
if(d)x="# "+C.KC("")
else{w=a0.length
x=w===1?"# "+C.KC(B.b.gaw(a0).b)+" (`"+B.b.gaw(a0).a+"`)":"# Philosophical Terminology Registry ("+w+")"}w=x+"\n"
v=a0.length
if(v===0){d=w+"\n_No matching philosophical concepts._\n"
return d.charCodeAt(0)==0?d:d}for(u=y.N,t=0;s=a0.length,t<s;a0.length===v||(0,A.k)(a0),++t){r=a0[t]
w+="\n"
if(s>1||d){s=A.x(r.b,h,g)
q=A.r(f,!0,!1,!1,!1)
w=w+("## "+B.a.n(A.x(s,q,e))+" (`"+r.a+"`)\n")+"\n"}s=A.x(r.c,h,g)
q=A.r(f,!0,!1,!1,!1)
w+="- **Domain:** "+B.a.n(A.x(s,q,e))+"\n"
s=r.e
if(s.length!==0){s=A.x(s,h,g)
q=A.r(f,!0,!1,!1,!1)
w+="- **Sense:** "+B.a.n(A.x(s,q,e))+"\n"}s=r.w
q=J.a9(s)
w=(q.gaB(s)?w+("- **Canonical loci:** "+q.dj(s,C.fRN(),u).v(0,"; ")+"\n"):w)+"\n| Language | Form | Transliteration | Variants |\n|---|---|---|---|\n"
for(s=r.d,q=s.length,p=0;p<s.length;s.length===q||(0,A.k)(s),++p){o=s[p]
n=o.c
m=o.a
if(n.length!==0)m=m+"-"+n
n=A.x(m,h,g)
l=A.r(f,!0,!1,!1,!1)
n=B.a.n(A.x(n,l,e))
l=A.x(o.b,h,g)
k=A.r(f,!0,!1,!1,!1)
l=B.a.n(A.x(l,k,e))
k=A.x(o.d,h,g)
j=A.r(f,!0,!1,!1,!1)
k=B.a.n(A.x(k,j,e))
j=J.d0(o.e,", ")
j=A.x(j,h,g)
i=A.r(f,!0,!1,!1,!1)
w+="| "+n+" | "+l+" | "+k+" | "+B.a.n(A.x(j,i,e))+" |\n"}}return w.charCodeAt(0)==0?w:w},
Il:function Il(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bW5:function bW5(d,e,f,g,h,i,j,k,l,m){var _=this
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
dQE:function dQE(){},
dV2:function dV2(){},
dV3:function dV3(){},
dV0:function dV0(){},
dV1:function dV1(){},
dUt:function dUt(){},
dUu:function dUu(){},
dUq:function dUq(){},
dUr:function dUr(){},
dUs:function dUs(){},
xd:function xd(d,e,f,g,h,i,j,k,l){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l},
dQA:function dQA(){},
dQB:function dQB(){},
dQC:function dQC(){}},D
J=c[1]
A=c[0]
B=c[2]
C=a.updateHolder(c[175],C)
D=c[217]
C.Il.prototype={
G(){var x=this
return A.R(["conceptId",x.a,"label",x.b,"domain",x.c,"firstPassageCount",x.d,"secondPassageCount",x.e,"firstForms",x.f,"secondForms",x.r],y.N,y.X)}}
C.bW5.prototype={
G(){var x,w,v=this,u=v.w,t=u.length,s=v.x,r=s.length,q=v.y,p=q.length,o=y.d,n=A.a([],o)
for(x=u.length,w=0;w<u.length;u.length===x||(0,A.k)(u),++w)n.push(u[w].G())
u=A.a([],o)
for(x=s.length,w=0;w<s.length;s.length===x||(0,A.k)(s),++w)u.push(s[w].G())
s=A.a([],o)
for(o=q.length,w=0;w<q.length;q.length===o||(0,A.k)(q),++w)s.push(q[w].G())
return A.R(["firstEditionId",v.a,"firstTitle",v.b,"firstLanguage",v.c,"secondEditionId",v.d,"secondTitle",v.e,"secondLanguage",v.f,"jaccardSimilarity",v.r,"sharedCount",t,"onlyInFirstCount",r,"onlyInSecondCount",p,"shared",n,"onlyInFirst",u,"onlyInSecond",s],y.N,y.X)}}
C.xd.prototype={
G(){var x=this
return A.R(["firstEditionId",x.a,"firstTitle",x.b,"firstLanguage",x.c,"secondEditionId",x.d,"secondTitle",x.e,"secondLanguage",x.f,"cosineSimilarity",A.cg(B.i.K(x.r,4)),"sharedConceptCount",x.w,"topSharedLabels",x.x],y.N,y.X)}}
var z=a.updateTypes(["e(Il,Il)","e(xd,xd)","b(b)"])
C.dQE.prototype={
$2(d,e){var x=B.h.P(e.d+e.e,d.d+d.e)
return x!==0?x:B.a.P(d.b,e.b)},
$S:z+0}
C.dV2.prototype={
$2(d,e){return B.h.P(e.b,d.b)},
$S:37}
C.dV3.prototype={
$1(d){return d.a+" ("+d.b+")"},
$S:307}
C.dV0.prototype={
$1(d){return C.KC(d.b)+" ("+d.d+")"},
$S:826}
C.dV1.prototype={
$1(d){return C.KC(d.b)+" ("+d.d+")"},
$S:826}
C.dUt.prototype={
$1(d){return d.a+"="+d.b},
$S:307}
C.dUu.prototype={
$1(d){return d.a+": "+J.d0(d.b,", ")},
$S:755}
C.dUq.prototype={
$2(d,e){return B.h.P(e.b,d.b)},
$S:37}
C.dUr.prototype={
$1(d){return d.a+" ("+d.b+")"},
$S:307}
C.dUs.prototype={
$1(d){return d.a+": "+J.d0(d.b,", ")},
$S:755}
C.dQA.prototype={
$2(d,e){return d+e*e},
$S:38}
C.dQB.prototype={
$2(d,e){return B.i.P(e.a,d.a)},
$S:2478}
C.dQC.prototype={
$2(d,e){var x=B.i.P(e.r,d.r)
return x!==0?x:B.h.P(e.w,d.w)},
$S:z+1};(function installTearOffs(){var x=a._static_1
x(C,"fRN","KC",2)})();(function inheritance(){var x=a.inheritMany
x(A.a0,[C.Il,C.bW5,C.xd])
x(A.l8,[C.dQE,C.dV2,C.dUq,C.dQA,C.dQB,C.dQC])
x(A.iD,[C.dV3,C.dV0,C.dV1,C.dUt,C.dUu,C.dUr,C.dUs])})()
var y=(function rtii(){var x=A.aj
return{i:x("z<xd>"),b:x("z<v<O>>"),d:x("z<K<b,a0?>>"),k:x("z<+(O,b)>"),O:x("z<Il>"),s:x("z<b>"),x:x("z<aa>"),T:x("z<d>"),K:x("z<ui>"),n:x("z<O>"),J:x("v<K<b,a0?>>"),j:x("v<@>"),W:x("v<a0?>"),f:x("K<@,@>"),F:x("K<a0?,a0?>"),D:x("+(O,b)"),N:x("b"),C:x("bs<+(O,b)>"),m:x("ui"),V:x("O"),S:x("e"),X:x("a0?")}})();(function constants(){var x=a.makeConstList
D.aIs=new A.ac('Expected a JSON list or {"concepts": [...]} object.',null,null)
D.I8=x([],y.i)})()};
(a=>{a["ILxSe2iR6/WTd/EL/YSOFPnFH8I="]=a.current})($__dart_deferred_initializers__);
// Variante C2: Jeder primitive Ziegel hat genau eine Fläche (a, b) mit größter Kante a:
// a gerade: b ist die andere gerade Kante, c ungerade und c < a (Paar des Teilerverfahrens);
// a ungerade: b ist die größere gerade Kante, c gerade und c < b.
// c folgt aus den Teilern von a² oder b². Pakete nach größter Kante a.
#include <algorithm>
#include <array>
#include <bit>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <numeric>
#include <string>
#include <vector>
using namespace std;
using i64 = int64_t;

// Primitives Kathetenpaar mit Primfaktoren beider Katheten im gemeinsamen Vorrat
// (je Eintrag p<<5 | Exponent): erst big, dann small.
struct Prim {uint32_t big, small, off; uint8_t nb, ns;};

// Kleinste Primfaktoren bis n, 0 für Primzahlen.
vector<uint32_t> sieve(i64 n){
    vector<uint32_t> spf(n+1);
    for(i64 p=2;p*p<=n;++p)
        if(!spf[p])for(i64 j=p*p;j<=n;j+=p)if(!spf[j])spf[j]=uint32_t(p);
    return spf;
}
struct PK {uint32_t p; int k;};
struct Factors {
    PK f[20]; int n=0;
    Factors(i64 m,const vector<uint32_t>& spf){
        while(m>1){
            uint32_t p=spf[m]?spf[m]:uint32_t(m); int k=0;
            do{m/=p; ++k;}while(m%p==0);
            f[n++]={p,k};
        }
    }
    Factors(const uint32_t* packed,int count){
        for(;n<count;++n)f[n]={packed[n]>>5,int(packed[n]&31)};
    }
};
struct Factor {i64 p, power; bool shared;};
// Exponenten von N = (b/2)² bzw. b², gemeinsame Primzahlen mit k nur 0 oder voll.
struct Plan {
    Factor f[20]; int n=0; i64 cost=1;
    Plan(const Factors& B,const Factors& K,bool even){
        int i=0,j=0;
        while(i<B.n || j<K.n){
            uint32_t p;
            if(j==K.n || (i<B.n && B.f[i].p<K.f[j].p))p=B.f[i].p; else p=K.f[j].p;
            int e=0; bool shared=false;
            if(i<B.n && B.f[i].p==p)e+=B.f[i++].k;
            if(j<K.n && K.f[j].p==p){e+=K.f[j++].k; shared=true;}
            if(p==2 && even)--e;              // b/2
            if(e==0)continue;
            i64 q=1; for(int s=0;s<2*e;++s)q*=p;
            f[n++]={p,q,shared};
            cost*=shared?2:2*e+1;
        }
    }
};
using Brick = array<int,3>;
struct Run {
    vector<Brick>* output=nullptr;
    i64 faces=0,choices=0,checks=0,found=0;
    i64 caseFaces[2]{},caseChoices[2]{},caseChecks[2]{},caseFound[2]{};
    i64 a=0,b=0,other=0,limit=0; bool even=false,sym=false;
    // d*e = N. Noch nicht verteilte Potenzen stecken in e (Produkt free).
    // sym: eine gemeinsame Primzahl liegt fest in e; (d, e) und (e, d) sind dann
    // verschiedene Zerlegungen, c = |e − d|. Sonst gilt d < e.
    void walk(const Plan& plan,int i,i64 d,i64 e,i64 free){
        if(sym){
            if(d-e>=limit || e/free-d*free>=limit)return;
        }else if(d>=e || e/free-d*free>=limit)return;
        if(!i){
            if(d==e)return;
            ++checks;
            i64 g=d<e?e-d:d-e, c=even?g:g/2, s=other+c*c;
            i64 h=i64(sqrt(double(s)));
            while(h*h>s)--h;
            while((h+1)*(h+1)<=s)++h;
            if(h*h==s){
                ++found;
                if(output){
                    Brick brick{int(a),int(b),int(c)};
                    sort(brick.begin(),brick.end(),greater<int>());
                    output->push_back(brick);
                }
            }
            return;
        }
        auto [p,q,shared]=plan.f[i-1];
        free/=q;
        walk(plan,i-1,d,e,free);
        if(shared)walk(plan,i-1,d*q,e/q,free);
        else for(i64 t=q;t>1;t/=p)walk(plan,i-1,d*t,e/t,free);
    }
    // fb/fs: Faktoren der primitiven Katheten. c ist Partner von a und von b;
    // zerlegt wird die Seite mit weniger Kandidaten, die andere prüft der Quadrattest.
    void face(i64 k,const Prim& pr,const Factors& fb,const Factors& fs,const vector<uint32_t>& spf){
        // k ≡ 0 (mod 4): beide Kanten gerade, Fall a gerade.
        // k ungerade und big ungerade: Fall a ungerade. Sonst gehört die Fläche zu keinem
        // primitiven Ziegel als (a, b) (Kanten ≡ 2 mod 4 oder a gerade mit ungeradem b).
        bool aEven=k%4==0;
        if(!aEven && !(k%2==1 && pr.big%2==1))return;
#ifdef NUR
        if(int(aEven)!=NUR)return;
#endif
        ++faces;
        a=k*pr.big; b=k*pr.small;
        Factors fk(k,spf);
        Plan pa(fb,fk,a%2==0),pb(fs,fk,b%2==0);
        bool useA=pa.cost<pb.cost;
        const Plan& plan=useA?pa:pb;
        i64 x=useA?a:b;
        even=x%2==0; other=useA?b*b:a*a;
        choices+=plan.cost;
        i64 c0=checks,f0=found;
        int cs=aEven?0:1; caseFaces[cs]++; caseChoices[cs]+=plan.cost;
        struct After{Run* r;int cs;i64 c0,f0;~After(){r->caseChecks[cs]+=r->checks-c0;r->caseFound[cs]+=r->found-f0;}} after{this,cs,c0,f0};
        i64 N=even?(x/2)*(x/2):x*x;
        i64 bound=aEven?a:b;                 // c < a bzw. c < b
        limit=even?bound:2*bound;
        Plan pl=plan; i64 free=N; sym=false;
        for(int j=0;j<pl.n;++j)if(pl.f[j].shared){
            free/=pl.f[j].power; sym=true;
            for(int s=j;s+1<pl.n;++s)pl.f[s]=pl.f[s+1];
            --pl.n; break;
        }
        walk(pl,pl.n,1,N,free);
    }
};
// Global vorbereitet: alle primitiven Paare mit größerer Kathete bis X, nach big sortiert,
// mit den Primfaktoren beider Katheten. Pakete lesen die Zerlegungen nur noch aus.
struct Prepared {vector<Prim> v; vector<uint32_t> pool;};
Prepared prims(i64 X,const vector<uint32_t>& spf){
    Prepared r;
    for(i64 m=2;m*m<=2*X;++m)
        for(i64 n=1+m%2;n<m;n+=2){
            i64 o=m*m-n*n,e=2*m*n;
            if(max(o,e)>X){if(o<e)break; else continue;}
            if(gcd(m,n)==1)r.v.push_back({uint32_t(max(o,e)),uint32_t(min(o,e)),0,0,0});
        }
    sort(r.v.begin(),r.v.end(),[](Prim x,Prim y){return x.big<y.big;});
    for(auto& pr:r.v){
        pr.off=uint32_t(r.pool.size());
        Factors fb(pr.big,spf),fs(pr.small,spf);
        for(int i=0;i<fb.n;++i)r.pool.push_back(fb.f[i].p<<5|uint32_t(fb.f[i].k));
        for(int i=0;i<fs.n;++i)r.pool.push_back(fs.f[i].p<<5|uint32_t(fs.f[i].k));
        pr.nb=uint8_t(fb.n); pr.ns=uint8_t(fs.n);
    }
    return r;
}
// Alle Flächen (k*big, k*small) mit k*big in [L,U].
void package(i64 L,i64 U,const Prepared& P,const vector<uint32_t>& spf,Run& r){
    const auto& v=P.v;
    auto fb=[&](const Prim& pr){return Factors(P.pool.data()+pr.off,pr.nb);};
    auto fs=[&](const Prim& pr){return Factors(P.pool.data()+pr.off+pr.nb,pr.ns);};
    const i64 cut=max<i64>(4,i64(sqrt(double(U))));
    // Kleine big: alle Paare direkt, k aus dem Bereich.
    for(auto it=v.begin(); it!=v.end() && it->big<=cut; ++it){
        i64 k0=(L+it->big-1)/it->big,k1=U/it->big;
        if(k0>k1)continue;
        Factors b=fb(*it),s=fs(*it);
        for(i64 k=k0;k<=k1;++k)r.face(k,*it,b,s,spf);
    }
    // Große big: je k die passenden Paare per Binärsuche.
    for(i64 k=1;k*cut<U;++k){
        i64 lo=max(cut+1,(L+k-1)/k),hi=U/k;
        if(lo>hi)continue;
        auto first=lower_bound(v.begin(),v.end(),lo,[](Prim x,i64 y){return x.big<y;});
        for(auto it=first; it!=v.end() && it->big<=hi; ++it){
            if(k%4==2 || (k%4!=0 && it->big%2==0))continue;
            r.face(k,*it,fb(*it),fs(*it),spf);
        }
    }
}
int main(int argc,char** argv){
    auto t=[](auto s){return chrono::duration<double>(chrono::steady_clock::now()-s).count();};
    if(argc==3 && string(argv[1])=="--all"){
        i64 X=stoll(argv[2]); if(X<1||X>100000000)return 2;
        auto spf=sieve(X); auto v=prims(X,spf);
        vector<Brick> list; Run r; r.output=&list;
        package(1,X,v,spf,r);
        sort(list.begin(),list.end());
        cout<<"a\tb\tc\n";
        for(auto [a,b,c]:list)cout<<a<<'\t'<<b<<'\t'<<c<<'\n';
        return cout.flush()?0:1;
    }
    if(argc==4 && string(argv[1])=="--packages"){
        // Ein Lauf bis X in Paketen fester Größe, Spalten wie unten plus Paketzahl.
        i64 X=stoll(argv[2]),S=stoll(argv[3]); if(X<1||X>100000000||S<1)return 2;
        auto s0=chrono::steady_clock::now();
        auto spf=sieve(X); auto v=prims(X,spf);
        double prep=t(s0);
        Run r; i64 count=0;
        for(i64 L=1;L<=X;L+=S,++count)package(L,min(X,L+S-1),v,spf,r);
        cout<<X<<' '<<S<<' '<<count<<' '<<r.found<<' '<<r.faces<<' '<<r.choices<<' '<<r.checks<<' '<<prep<<' '<<t(s0)<<endl;
        return 0;
    }
    // X: Anzahl, Flächen, Kandidaten, Quadrattests, Vorbereitung s, gesamt s.
    for(int i=1;i<argc;++i){
        i64 X=stoll(argv[i]); if(X<1||X>100000000)return 2;
        auto s0=chrono::steady_clock::now();
        auto spf=sieve(X); auto v=prims(X,spf);
        double prep=t(s0);
        Run r; package(1,X,v,spf,r);
        cout<<X<<' '<<r.found<<' '<<r.faces<<' '<<r.choices<<' '<<r.checks<<' '<<prep<<' '<<t(s0)<<endl;
        for(int c=0;c<2;++c)cerr<<(c?"  a ungerade: ":"  a gerade:   ")<<r.caseFound[c]<<" Ziegel, "<<r.caseFaces[c]<<" Flächen, "<<r.caseChoices[c]<<" Kandidaten, "<<r.caseChecks[c]<<" Quadrattests"<<endl;
    }
}

// Schnittzahl aus Primfaktoren, keine Partnermengen.
#include <algorithm>
#include <array>
#include <functional>
#include <bit>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <numeric>
#include <vector>
#include <string>
using namespace std;
using i64 = int64_t;
// Alle primitiven pythagoreischen Kathetenpaare bis X, auch wenn die
// Hypotenuse groesser ist. o ungerade, e durch 4 teilbar.
template<class F> void faces(i64 X, F emit){
    for(i64 m=2; m*m<=2*X; ++m)
        for(i64 n=1+m%2; n<m && 2*m*n<=X; n+=2){
            i64 o=m*m-n*n, e=2*m*n;
            if(o<=X && gcd(m,n)==1) emit(o,e);
        }
}
struct Factor {int p; i64 power; bool shared;};
// Ungerader Anteil einer Zahl als aufsteigende Liste (p,k).
struct Odd {
    struct PK {int p,k;} f[16]; int n=0;
    Odd(i64 m,const vector<int>& spf){
        m>>=countr_zero(uint64_t(m));
        while(m>1){
            int p=spf[m],k=0;
            do{m/=p; ++k;}while(m%p==0);
            f[n++]={p,k};
        }
    }
};
struct Plan {
    Factor f[16]; int n=0,cost=1;
    Plan(int u,int g,const vector<int>& spf){
        int m=u>>countr_zero(unsigned(u));
        while(m>1){
            int p=spf[m],k=0;
            i64 q=1;
            do{m/=p; q*=i64(p)*p; k+=2;}while(m%p==0);
            bool shared=g%p==0;
            f[n++]={p,q,shared};
            cost*=shared?2:k+1;
        }
    }
    // Ungerade Faktoren von u = 4t*b aus den getrennt zerlegten b und t.
    // Ungerade p teilt g = 4t genau dann, wenn p | t.
    Plan(const Odd& b,const Odd& t){
        int i=0,j=0;
        while(i<b.n || j<t.n){
            int p,k=0;
            if(j==t.n || (i<b.n && b.f[i].p<t.f[j].p))p=b.f[i].p;
            else p=t.f[j].p;
            bool shared=false;
            if(i<b.n && b.f[i].p==p)k+=b.f[i++].k;
            if(j<t.n && t.f[j].p==p){k+=t.f[j++].k; shared=true;}
            i64 q=1;
            for(int s=0;s<k;++s)q*=i64(p)*p;
            f[n++]={p,q,shared};
            cost*=shared?2:2*k+1;
        }
    }
};
using Brick = array<int,3>;
struct Count {
    vector<Brick>* output=nullptr;
    int edge1=0,edge2=0;
    i64 pairs=0,choices=0,checks=0,found=0;
    int X;
    void walk(const Plan& plan,int i,i64 d,i64 e,i64 free,i64 vv){
        // d*e=(u/2)^2. Noch nicht verteilte ungerade Potenzen stecken in e.
        if(d>e+X || e/free>d*free+X)return;
        if(!i){
            ++checks;
            i64 w=abs(d-e),s=w*w+vv;
            // Ab s > 2^53 rundet double; ganzzahlig auf floor(sqrt(s)) korrigieren.
            i64 h=i64(sqrt(double(s)));
            while(h*h>s)--h;
            while((h+1)*(h+1)<=s)++h;
            if(h*h==s){
                ++found;
                if(output){
                    Brick brick{edge1,edge2,int(w)};
                    sort(brick.begin(),brick.end(),greater<int>());
                    output->push_back(brick);
                }
            }
            return;
        }
        auto [p,q,shared]=plan.f[i-1];
        free/=q;
        walk(plan,i-1,d,e,free,vv);
        if(shared)walk(plan,i-1,d*q,e/q,free,vv);
        else for(i64 t=q;t>1;t/=p)walk(plan,i-1,d*t,e/t,free,vv);
    }
    void pair(int u,int v,int g,const vector<int>& spf){
        pair(u,v,Plan(u,g,spf),Plan(v,g,spf));
    }
    void pair(int u,int v,const Plan& a,const Plan& b){
        ++pairs;
        edge1=u; edge2=v;
        bool flip=b.cost<a.cost || (b.cost==a.cost && v>u);
        if(flip)swap(u,v);
        const Plan& plan=flip?b:a;
        choices+=plan.cost;
        i64 m=u>>countr_zero(unsigned(u));
        walk(plan,plan.n,1,i64(u/2)*(u/2),m*m,i64(v)*v);
    }
};
Count anzahl_bricks(int X, vector<Brick>* output=nullptr){
    vector<int> spf(X/4+1);
    for(int p=3;p<=X/4;p+=2)
        if(!spf[p])for(int j=p;j<=X/4;j+=2*p)if(!spf[j])spf[j]=p;
    Count r{};r.X=X; r.output=output;
    // Pro Flaeche o,e einmal zerlegen; die Vielfachen t sind klein.
    faces(X/4,[&](i64 o,i64 e){
        Odd fo(o,spf),fe(e,spf);
        for(int t=1;4*t*max(o,e)<=X;++t){
            Odd ft(t,spf);
            r.pair(4*t*o,4*t*e,Plan(fo,ft),Plan(fe,ft));
        }
    });
    return r;
}
// Unabhaengige Kontrolle je Paar durch direktes Durchlaufen der ungeraden w.
int check_pairs(){
    constexpr int X=10000;
    vector<int> spf(X/4+1);
    for(int i=3;i<=X/4;i+=2){
        int p=3;
        while(i%p)p+=2;
        spf[i]=p;
    }
    auto square=[](i64 n){i64 r=sqrt(double(n));return r*r==n;};
    Count c{}; c.X=X;
    for(i64 u=4;u<=X;u+=4)for(i64 v=u+4;v<=X;v+=4){
        if(!square(u*u+v*v))continue;
        int g=gcd(u,v);
        i64 before=c.found,expect=0;
        for(i64 w=1;w<=X;w+=2)
            if(square(w*w+u*u)&&square(w*w+v*v)&&gcd(w,i64(g))==1)++expect;
        c.pair(u,v,g,spf);
        if(c.found-before!=expect){cerr<<u<<" "<<v<<endl;return 1;}
    }
    const auto full=anzahl_bricks(X);
    cout<<c.pairs<<" Paare, "<<c.found<<" primitive Ziegel"<<endl;
    return (c.pairs!=full.pairs || c.found!=full.found);
}
int main(int argc,char** argv){
    if(argc==2 && string(argv[1])=="--check")return check_pairs();
    if(argc==3 && string(argv[1])=="--all"){
        auto x=stoll(argv[2]);
        if(x<0 || x>100000000)return 2;
        vector<Brick> list;
        auto r=anzahl_bricks(int(x),&list);
        if(i64(list.size())!=r.found)return 1;
        sort(list.begin(),list.end());
        cout<<"a\tb\tc\n";
        for(auto [a,b,c]:list)cout<<a<<'\t'<<b<<'\t'<<c<<'\n';
        return cout.flush()?0:1;
    }
    for(int i=1;i<argc;++i){
        auto x=stoll(argv[i]);
        if(x<0 || x>100000000)return 2;
        auto start=chrono::steady_clock::now();
        auto r=anzahl_bricks(int(x));
        cout<<x<<' '<<r.found<<' '<<r.pairs<<' '<<r.choices<<' '<<r.checks<<' '<<chrono::duration<double>(chrono::steady_clock::now()-start).count()<<endl;
    }
}

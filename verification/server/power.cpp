// Replay core inputs at cycle boundaries. Count stable logic transitions only.
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
struct Gate { int op,y,a,b; };
struct Reg { int q,d; };
int main(int argc, char **argv) {
    if(argc!=3) return 2;
    ifstream graph(argv[1]), samples(argv[2]);
    int size,ng,nf,ni,nc,clk;
    if(!(graph>>size>>ng>>nf>>ni>>nc>>clk)) return 2;
    vector<int> ports(ni+nc), ones(size), flips(size);
    vector<unsigned char> x(size),last(size),next(nf);
    vector<Gate> gates(ng);
    vector<Reg> regs(nf);
    for(auto &i:ports) graph>>i;
    for(auto &g:gates) graph>>g.op>>g.y>>g.a>>g.b;
    for(auto &r:regs) graph>>r.q>>r.d;
    x[1]=1;
    int cycle=0;
    const int warm=64, count=2048;
    string bits;
    while(samples>>bits){
        if(bits.size()!=ports.size() || bits.find_first_not_of("01")!=string::npos) return 3;
        for(int i=0;i<ni;i++) x[ports[i]]=bits[i]-'0';
        for(auto &g:gates) {
            int a=x[g.a],b=x[g.b];
            x[g.y]=g.op==0 ? a&b : g.op==1 ? a|b : g.op==2 ? a^b : !a;
        }
        if(cycle>=warm){
            for(int j=0;j<nc;j++) if(x[ports[ni+j]]!=bits[ni+j]-'0'){
                cerr<<"RTL discrepancy at cycle "<<cycle<<" output bit "<<j<<endl;
                return 4;
            }
            for(int i=0;i<size;i++){
                ones[i]+=x[i];
                flips[i]+=x[i]!=last[i];
            }
        }
        last=x;
        for(int i=0;i<nf;i++) next[i]=x[regs[i].d];
        for(int i=0;i<nf;i++) x[regs[i].q]=next[i];
        cycle++;
    }
    if(cycle!=warm+count) return 5;
    ones[clk]=count/2;
    flips[clk]=2*count;
    cout<<"(SAIFILE (SAIFVERSION \"2.0\") (DIRECTION \"backward\") (DIVIDER /) (TIMESCALE 1 ns) (DURATION "<<1000*count<<") (INSTANCE core\n";
    string cell,pin;
    int n,i;
    while(graph>>cell>>n){
        cout<<"(INSTANCE "<<cell<<" (NET ";
        while(n--){
            graph>>pin>>i;
            cout<<"("<<pin<<" (T0 "<<(count-ones[i])*1000<<") (T1 "<<ones[i]*1000<<") (TX 0) (TC "<<flips[i]<<"))";
        }
        cout<<"))\n";
    }
    cout<<"))\n";
    cerr<<"PASS "<<count<<" cycles, "<<nf<<" flops, "<<ng<<" Boolean operations\n";
}

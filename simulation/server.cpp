#include "Vserver.h"
#include "memory.hpp"
#include <poll.h>
#include <unistd.h>
constexpr unsigned n=X1_COUNT;
template<class T> u64 get(const T& x,int i) {
    if constexpr(n==1) return x;
    else return x[2*i] | (u64(x[2*i+1])<<32);
}
template<class T> void put(T& x,int i,u64 v) {
    if constexpr(n==1) x=v;
    else { x[2*i]=v; x[2*i+1]=v>>32; }
}
int main(int argc,char **argv) {
    if(argc!=5 && argc!=7) return 2;
    unsigned mib=std::stoul(argv[1]), latency=std::stoul(argv[2]);
    u64 limit=std::stoull(argv[3]);
    if(mib<64 || mib>2048) return 2;
    Memory m(mib);
    m.image("build/server/reset.bin",4096,4096);
    m.image(argv[4],base,0x200000);
    bool linux_boot=argc==7;
    if(linux_boot) {
        m.image(argv[5],0x80200000,0x2000000);
        m.image(argv[6],0x82200000,0x100000);
        m.image("build/server/root.cpio",0x83000000,0x1000000);
    }
    Vserver s;
    const char *seed=getenv("X1_LATENCY_SEED");
    uint32_t state=seed ? std::stoul(seed) : 0;
    auto wait_cycles=[&]() -> unsigned {
        if(!seed) return latency;
        state=1664525u*state+1013904223u;
        return state%(u64(latency)+1);
    };
    unsigned delay=wait_cycles(),byte=0,bit=0;
    u64 sample=0,send=0,cycle=0;
    std::string serial;
    const char *cmd=getenv("X1_INPUT"),*stop=getenv("X1_STOP");
    const bool interactive=getenv("X1_INTERACTIVE")!=nullptr;
    char input[2]={};
    if(interactive) {cmd=input;stop=nullptr;}
    bool passed=false;
    u64 held_addr=0,held_data=0;
    unsigned held_sel=0;
    bool held=false,held_write=false;
    s.rx=1;
    s.reset=1;
    s.eval();
    for(;cycle<limit;cycle++){
        s.clk=0;
        s.reset=cycle<3;
        if(interactive && send && !*cmd && cycle>=send && cycle%4096==0){
            pollfd fd{STDIN_FILENO,POLLIN,0};
            if(poll(&fd,1,0)>0 && read(fd.fd,input,1)==1){
                if(input[0]=='\n') input[0]='\r';
                send=cycle;
            }
        }
        if(send && cmd && *cmd && cycle>=send){
            unsigned t=(cycle-send)/8;
            s.rx=t>=9 || (t && ((*cmd>>(t-1))&1));
            if(t==10){
                if(interactive) input[0]=0;
                else cmd++;
                send=cycle+60000;
            }
        }
        s.ipte_err=s.dpte_err=0;
        for(int i=0;i<n;i++){
            auto a=get(s.ipte_addr,i),b=get(s.dpte_addr,i);
            put(s.ipte,i,m.read(a)); put(s.dpte,i,m.read(b));
            s.ipte_err|=(!m.inside(a))<<i;
            s.dpte_err|=(!m.inside(b))<<i;
        }
        s.mem_ready=s.mem_error=0;
        s.eval();
        if(held && (!s.mem_valid || held_addr!=s.mem_addr || held_write!=s.mem_write ||
                    (held_write && (held_data!=s.mem_wdata || held_sel!=s.mem_sel))))
            throw std::runtime_error("external transfer changed while stalled");
        held=s.mem_valid && delay;
        held_addr=s.mem_addr; held_write=s.mem_write;
        held_data=s.mem_wdata; held_sel=s.mem_sel;
        if(s.mem_valid && !delay){
            u64 a=s.mem_addr & ~63ULL;
            bool ram=m.inside(a),rom=a>=4096 && a<8192 && !s.mem_write;
            s.mem_error=!(ram||rom);
            s.mem_ready=1;
            if(!s.mem_error && !s.mem_write)
                memcpy(s.mem_line.data(),ram?&m.ram[a-base]:m.rom+a-4096,64);
            s.eval();
            if(ram && s.mem_write)
                for(int j=0;j<8;j++) if((s.mem_sel>>j)&1)
                    m.ram[(s.mem_addr&~7ULL)-base+j]=s.mem_wdata>>(8*j);
            delay=wait_cycles();
        } else if(s.mem_valid) delay--;
        s.clk=1;
        s.eval();
        if(!sample && !s.tx){sample=cycle+12;bit=byte=0;}
        if(sample && cycle==sample){
            if(bit<8){byte|=s.tx<<bit++;sample+=8;}
            else {
                if(!s.tx) throw std::runtime_error("invalid UART stop bit");
                sample=0;
                putchar(byte); fflush(stdout);
                serial+=char(byte);
                if(!send && serial.find("x1# ")!=std::string::npos) send=cycle+10000;
                if(stop && serial.find(stop)!=std::string::npos){passed=true;break;}
            }
        }
        if(!linux_boot && m.read(base+0x10000)==n){passed=true;break;}
        if(cycle%1000000==999999) fprintf(stderr,"%lu sleeping=%x bus=%lx\n",cycle+1,s.sleeping,s.mem_addr);
    }
    printf("\ncycles=%lu l3=%lu/%lu\n",cycle+(cycle<limit),s.l3hits,s.l3misses);
    for(int i=0;i<n;i++)
        printf("hart=%d retired=%lu stalls=%lu I=%lu/%lu D=%lu/%lu L2=%lu/%lu\n",
            i,get(s.retired,i),get(s.stalls,i),get(s.ih,i),get(s.im,i),
            get(s.dh,i),get(s.dm,i),get(s.lh,i),get(s.lm,i));
    return !passed;
}

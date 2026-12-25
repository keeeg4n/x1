// Simulation-only physical memory, timer and polled serial port.
#include "Vcore.h"
#include "Vcore___024root.h"
#include "memory.hpp"
int main(int argc,char **argv) {
    if(argc!=6) return 2;
    Verilated::commandArgs(argc,argv);
    Vcore cpu;
    unsigned mib=std::stoul(argv[4]);
    if(mib<64 || mib>2048) return 2;
    Memory mem(mib);
    const char* stop=getenv("X1_STOP");
    std::string line;
    const char* command=getenv("X1_INPUT");
    const char* rx=nullptr;
    u64 user_calls=0;
    mem.image("build/reset.bin",4096,4096);
    mem.image(argv[1],base,0x200000);
    mem.image(argv[2],0x80200000,0x2000000);
    mem.image(argv[3],0x82200000,0x100000);
    mem.image("build/initramfs.cpio",0x83000000,0x1000000);
    bool msip=false;
    u64 compare=~0ULL, ticks=0, limit=std::stoull(argv[5]);
    uint8_t regs[8]{};
    setvbuf(stdout,nullptr,_IONBF,0);
    unsigned traps=0;
    cpu.eval();
    for(u64 cycle=0;cycle<limit;cycle++) {
        cpu.reset=cycle<3;
        cpu.clk=0;
        cpu.timer_irq=ticks>=compare;
        cpu.time_value=ticks;
        cpu.software_irq=msip;
        cpu.external_irq=0;
        cpu.ipte=mem.read(cpu.ipte_addr);
        cpu.dpte=mem.read(cpu.dpte_addr);
        cpu.ipte_err=!mem.inside(cpu.ipte_addr);
        cpu.dpte_err=!mem.inside(cpu.dpte_addr);
        cpu.eval();
        const u64 pc=cpu.pc, p=cpu.addr & ~7ULL;
        cpu.instruction=mem.read(pc);
        cpu.fetch_error=!mem.inside(pc) && !(pc>=4096 && pc<8192);
        bool io=p==uart, timer=p==clint+0xbff8, cmp=p==clint+0x4000;
        bool ram=mem.inside(p);
        cpu.err=!(ram || timer || cmp || io || p==clint);
        cpu.ack=!cpu.err;
        if(io) {
            const bool available=rx && *rx && !(regs[3]&128);
            regs[5]=available ? 0x61 : 0x60;
            regs[2]=available && (regs[1]&1) ? 0xc4 : 0xc1;
            if(available) regs[0]=*rx;
            std::memcpy(&cpu.rdata,regs,8);
        } else cpu.rdata=timer?ticks:cmp?compare:p==clint?msip:mem.read(p);
        cpu.eval();
        if(cpu.request && !cpu.we && cpu.addr==uart && !(regs[3]&128) && rx && *rx)
            ++rx;
        if(cpu.request && cpu.we && cpu.ack) {
            for(unsigned k=0;k<8;k++) if(cpu.sel&(1u<<k)) {
                uint8_t v=cpu.wdata>>(8*k);
                if(p==clint && k==0) msip=v&1;
                if(ram) mem.ram[p-base+k]=v;
                if(cmp) reinterpret_cast<uint8_t*>(&compare)[k]=v;
                if(io) {
                    if(k==0 && !(regs[3]&128)) {
                        putchar(v);
                        if(v=='\n') line.clear();
                        else if(v!='\r') line+=char(v);
                        if(stop && line==stop) {
                            if(command && !rx) {
                                rx=command;
                                continue;
                            }
                            fprintf(stderr,"cycles=%lu retired=%lu user_ecalls=%lu\n",cycle,cpu.retired,user_calls);
                            return 0;
                        }
                    }
                    else regs[k]=v;
                }
            }
        }
        if(cpu.rootp->core__DOT__trap && (++traps<42 || traps%1000==0))
            fprintf(stderr,"trap pc=%lx ex=%u ins=%08x va=%lx\n",
                cpu.rootp->core__DOT__mp,cpu.rootp->core__DOT__exception,
                cpu.rootp->core__DOT__mi,cpu.rootp->core__DOT__ea);
        if(cpu.rootp->core__DOT__trap && cpu.rootp->core__DOT__mode==0 &&
           cpu.rootp->core__DOT__mi==0x73) ++user_calls;
        cpu.clk=1;
        cpu.eval();
        ++ticks;
        if(cycle && !(cycle%5000987))
            fprintf(stderr,"cycle=%lu retired=%lu pc=%lx traps=%u\n",cycle,cpu.retired,cpu.rvfi_pc_rdata,traps);
    }
    fprintf(stderr,"limit retired=%lu pc=%lx traps=%u\n",cpu.retired,cpu.rvfi_pc_rdata,traps);
    return 1;
}

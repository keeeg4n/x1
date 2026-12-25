#include <cstdio>
#include <cstring>
#include <fstream>
#include <stdexcept>
#include <vector>
using u64 = uint64_t;
constexpr u64 base=0x80000000, uart=0x10000000, clint=0x2000000;
struct Memory {
    std::vector<uint8_t> ram;
    uint8_t rom[4096]{};
    explicit Memory(size_t mib):ram(mib<<20) {}
    bool inside(u64 p) const { return p>=base && p-base<=ram.size()-8; }
    void image(const char *file,u64 p,size_t max) {
        std::ifstream f(file,std::ios::binary|std::ios::ate);
        if(!f || size_t(f.tellg())>max) throw std::runtime_error(file);
        auto bytes=f.tellg();
        f.seekg(0);
        if(!f.read(reinterpret_cast<char*>(p==4096?rom:&ram.at(p-base)),bytes))
            throw std::runtime_error(file);
    }
    u64 read(u64 p) const {
        u64 x=0;
        if(inside(p)) std::memcpy(&x,&ram[p-base],8);
        else if(p>=4096 && p<=8184) std::memcpy(&x,rom+p-4096,8);
        return x;
    }
};

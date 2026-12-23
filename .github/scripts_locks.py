p='Sources/CoreFoundation/include/CFLocking.h';s=open(p).read()
a=s.index('#elif TARGET_OS_LINUX || TARGET_OS_BSD');h,t=s[:a],s[a:]
n=t.replace('while (__sync_val_compare_and_swap(lock, 0, ~0) != 0) {','for (int32_t e = 0; !__atomic_compare_exchange_n(lock, &e, ~0, 0, __ATOMIC_ACQUIRE, __ATOMIC_RELAXED); e = 0) {',1)
n=n.replace('  __sync_synchronize();\n  *lock = 0;','  __atomic_store_n(lock, 0, __ATOMIC_RELEASE);',1)
assert n.count('__atomic_')==2
open(p,'w').write(h+n)

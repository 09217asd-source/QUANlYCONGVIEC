from qthu import *
B = ((7521, 'CU '), (7522, 'MOI'))
def het(ten):
    print('##', ten, flush=True)
    with cf.ThreadPoolExecutor(8) as x:
        r = {(t, u): x.submit(lambda p=p, u=u: (quyen(p, u), man(p, u))) for p, t in B for u in NG}
        for k, v in r.items(): print('  ', *k, *v.result(), flush=True)
het('moc')
time.sleep(63); print('dut', dk('cat')); het('1. dut mot nhip, hoi ngay')
het('1b. ngay sau do')
time.sleep(63); print('dong', dk('dong')); het('2. CSDL mat han'); print(dk('mo')); time.sleep(3)
het('2b. co lai sau 3 giay')
time.sleep(63); het('2c. hon mot phut sau')

// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
    .macro  MUL_STEP mcand          # handle one bit of the multiplier
    slli    t0, t0, 1               # sum = sum * 2
    bgez    t1, mul_skip_\@         # top bit of t1 is 0: nothing to add
    add     t0, t0, \mcand
mul_skip_\@:
    slli    t1, t1, 1               # next bit
    .endm

    .macro  MUL bits, mcand         # t0 = t1 * mcand, t1 >= 0 and has `bits` bits
    li      t0, 0
    slli    t1, t1, 32-\bits        # move the multiplier to the top
    .rept   \bits
    MUL_STEP \mcand
    .endr
    .endm

    .globl quiz_net
    .type quiz_net, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    slli      t0, a0, 3
    add       a0, a0, t0
    slli      t0, a0, 2
    slli      t1, a0, 7
    add       a0, a0, t0
    add       a0, a0, t1
    add       a0, a0, a1
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7           # 128 * i
    slli    a0, a0, 1           # 2 * i
    add     a0, a0, t0          # 130 * i
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)
    add     a0, a0, t0
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    lui     t2, %hi(quiz_states)
    addi    t2, t2, %lo(quiz_states)
    slli    t0, a0, 7           # dst = a0
    slli    a0, a0, 1
    add     a0, a0, t0
    add     a0, a0, t2
    slli    t0, a1, 7           # src = a1
    slli    a1, a1, 1
    add     a1, a1, t0
    add     a1, a1, t2
    addi    a2, a1, 128         # end position of src
copy_loop:
    lw      t0, 0(a1)           # move 4 bytes
    sw      t0, 0(a0)
    addi    a1, a1, 4
    addi    a0, a0, 4
    bne     a1, a2, copy_loop
    lh      t0, 0(a1)           # last 2 bytes
    sh      t0, 0(a0)
    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    mv      t1, a1              # t1 = b, the multiplier
    bgez    t1, mul16_start
    neg     t1, t1              # make b positive: flip both signs
    neg     a0, a0
mul16_start:
    MUL     13, a0              # t0 = b * a
    mv      a0, t0
    ret
    .size quiz_mul16, .-quiz_mul16

    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
        mv      a2, a1              # a2 = pointer to the current unit
    addi    a3, a1, 16          # a3 = end of the units
    li      a4, 0               # a4 = acc
    li      a5, 16384
    li      a6, 32767
net_unit:
    # t = ((W * u) >> 12) + B + 16384
    lh      t2, 0(a2)           # W
    mv      t1, a0
    MUL     13, t2              # u * W
    srai    t0, t0, 12
    lh      t2, 16(a2)          # B
    add     t0, t0, t2
    add     t0, t0, a5

    # clamp t to 0..32767
    bgez    t0, net_check_high
    li      t0, 0
net_check_high:
    ble     t0, a6, net_lookup
    mv      t0, a6
net_lookup:
    # act = TAB[i] + (((TAB[i+1] - TAB[i]) * f) >> 10)
    srli    t3, t0, 10          # i = t >> 10
    slli    t3, t3, 1           # 2 bytes per entry
    add     t3, t3, a1
    lh      t4, 50(t3)          # TAB[i]
    lh      t2, 52(t3)          # TAB[i+1]
    sub     t2, t2, t4
    andi    t1, t0, 1023        # f = t & 1023
    MUL     10, t2
    srai    t0, t0, 10
    add     t1, t0, t4          # act
    # acc += V * act
    lh      t2, 32(a2)          # V
    bgez    t1, net_weight
    neg     t1, t1              # make act positive: flip both signs
    neg     t2, t2
net_weight:
    MUL     13, t2
    add     a4, a4, t0
    addi    a2, a2, 2           # next unit
    bne     a2, a3, net_unit
    # result = (acc >> 12) + B2
    srai    a0, a4, 12
    lh      t0, 48(a1)          # B2
    add     a0, a0, t0
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    mv      a2, a0              # a2 = current dfs_level m
    mv      a0, a1              # sum from x ^ 0 = x
    beqz    a2, dfs_end
dfs_level:
    addi    sp, sp, -16         # 16-byte frame at each level
    sw      ra, 0(sp)
    xor     t0, a1, a2
    add     a0, a0, t0          # sum += x ^ m
    addi    a2, a2, -1
    beqz    a2, dfs_return      # no extra level
    jal     dfs_level           # recursion
dfs_return:
    lw      ra, 0(sp)
    addi    sp, sp, 16
dfs_end:
    ret
    .size quiz_dfs, .-quiz_dfs
    ret
    .size quiz_dfs, .-quiz_dfs

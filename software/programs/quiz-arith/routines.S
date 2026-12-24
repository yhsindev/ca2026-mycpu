// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    li      t0, 0
mulu_loop:
    andi    t1, a1, 1           # pick mul bit
    beqz    t1, mulu_shift      # skip when the low bit is 0
    add     t0, t0, a0
mulu_shift:
    slli    a0, a0, 1           # shift left for 1 bit
    srli    a1, a1, 1           # shift right for 1 bit
    bnez    a1, mulu_loop
    mv      a0, t0
    ret
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    addi    sp, sp, -16
    sw      ra, 12(sp)          # store ra first
    bgez    a1, qmul_call       # if b >= 0, call directly
    neg     a0, a0              # a = -a
    neg     a1, a1              # if b < 0, turn b = -b
qmul_call:
    call    quiz_mulu
    li      t0, 0x4000          # check if the result is Negative
    bltz    a0, sign_neg
    add     a0, a0, t0          # If the result is positive
    srli    a0, a0, 15
    j       sign_pos
sign_neg:
    neg     a0, a0              # abs{result}
    add     a0, a0, t0
    srli    a0, a0, 15
    neg     a0, a0              # change to original sign(negtive)
sign_pos:
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    li      t0, 0               # quotient(q)
    li      t1, 0               # remainder(r)
    li      t2, 32              # loop counter
loop:
    srli    t3, a0, 31          # highest bit
    slli    a0, a0, 1
    slli    t1, t1, 1           # r << 1
    or      t1, t1, t3
    slli    t0, t0, 1           # q << 1
    bltu    t1, a1, loop_done
    sub     t1, t1, a1          # q is enough for r
    ori     t0, t0, 1           # change q to 1
loop_done:
    addi    t2, t2, -1
    bnez    t2, loop            # not end
    mv      a0, t0              # return q
    mv      a1, t1              # return r
    ret
    ret
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    mv   t2, a0
    li   t1, 1

    srli t3, t2, 16
    beqz t3, .L_isqrt_check8
    slli t1, t1, 16
    mv   t2, t3
.L_isqrt_check8:
    srli t3, t2, 8
    beqz t3, .L_isqrt_check4
    slli t1, t1, 8
    mv   t2, t3
.L_isqrt_check4:
    srli t3, t2, 4
    beqz t3, .L_isqrt_check2
    slli t1, t1, 4
    mv   t2, t3
.L_isqrt_check2:
    srli t3, t2, 2
    beqz t3, .L_isqrt_even

    slli t0, t1, 2
    sub  a0, a0, t0
    j    .L_isqrt_odd

.L_isqrt_loop:
    or   t2, t0, t1
    srli t0, t0, 1
    bltu a0, t2, trial_1
    sub  a0, a0, t2
    or   t0, t0, t1
trial_1:
    srli t1, t1, 2
.L_isqrt_odd:
    or   t2, t0, t1
    srli t0, t0, 1
    bltu a0, t2, trial_2
    sub  a0, a0, t2
    or   t0, t0, t1
trial_2:
    srli t1, t1, 2
    bnez t1, .L_isqrt_loop

.L_isqrt_done:
    mv   a1, a0
    mv   a0, t0
    ret

.L_isqrt_even:
    bltu a0, t1, .L_isqrt_zero
    sub  a0, a0, t1
    mv   t0, t1
    srli t1, t1, 2
    bnez t1, .L_isqrt_loop
    j    .L_isqrt_done

.L_isqrt_zero:
    mv   a1, zero
    ret

    ret
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    slt     t0, a0, a1          # true: t0 = 1; false: t0 = 0
    neg     t0, t0              # t0 = 0XFFFFFFFF or 0. ow, a0 = 0
    and     a0, a0, t0          # if a is min, save a0
    not     t0, t0              # let mask be opposite
    and     a1, a1, t0          # if b is min, save a1. ow, a1 = 0
    or      a0, a0, a1          # at least one reg is 0
    ret
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    li      t0, 1               # Add 1 in the beginning
    srli    t1, a0, 16          # Binary Search
    bnez    t1, clz_check8
    addi    t0, t0, 16
    slli    a0, a0, 16
clz_check8:
    srli    t1, a0, 24
    bnez    t1, clz_check4
    addi    t0, t0, 8
    slli    a0, a0, 8
clz_check4:
    srli    t1, a0, 28
    bnez    t1, clz_check2
    addi    t0, t0, 4
    slli    a0, a0, 4
clz_check2:
    srli    t1, a0, 30
    bnez    t1, clz_check1
    addi    t0, t0, 2
    slli    a0, a0, 2
clz_check1:
    srai    a0, a0, 31          # MSB = 1 → -1，MSB = 0 → 0
    add     a0, a0, t0
    ret
    .size quiz_clz5, .-quiz_clz5

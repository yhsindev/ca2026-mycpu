// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    lui     t0, 8
    add     a0, a0, t0
    slli    t1, a0, 16
    beqz    t1, bf16
    srli    a0, a0, 16
    ret
bf16:
    srli    a0, a0, 16
    andi    a0, a0, -2          # Clear lowest bit to 0
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    a1, a0, 11
    andi    a1, a1, 1
    slli    a0, a0, 21
    srai    a0, a0, 21
    bgez    a0, fold_done
    neg     a0, a0
fold_done:
    ret
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    bgeu    a1, a0, mulq_start  # a0 is small, don't need to swap
    mv      t0, a0              # swap a0、a1
    mv      a0, a1
    mv      a1, t0
mulq_start:
    li      t0, 0
mulq_loop:
    andi    t1, a0, 1           # check the lowest bit of mul
    beqz    t1, mulq_skip       # false
    add     t0, t0, a1          # true
mulq_skip:
    slli    a1, a1, 1
    srli    a0, a0, 1
    bnez    a0, mulq_loop       # mul is 0 -> stop
    srli    a0, t0, 15
    ret
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function

    .macro  MUL_STEPS bits, mcand
    .rept   \bits
    bgez    t0, 1f
    add     t0, t0, \mcand
1:
    slli    t0, t0, 1
    .endr
    .endm
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    slli    t0, a0, 21          # u2 = (x * x) >> 5
    MUL_STEPS 11, a0
    srli    t1, t0, 6

    li      t2, 2269            # t0 = (C * u2) >> 15
    slli    t0, t2, 20
    MUL_STEPS 12, t1
    srli    t0, t0, 16

    li      t2, 20922           # t2 = B - t0
    sub     t2, t2, t0
    slli    t0, t2, 17          # t0 = (u2 * t2) >> 15
    MUL_STEPS 15, t1
    srli    t0, t0, 16

    li      t2, 51421           # t2 = A - t0
    sub     t2, t2, t0
    slli    t0, a0, 21          # p = (x * t2) >> 10
    MUL_STEPS 11, t2
    srli    a0, t0, 11
    ret
    .size quiz_sinq, .-quiz_sinq

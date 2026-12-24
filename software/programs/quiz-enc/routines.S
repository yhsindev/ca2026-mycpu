// SPDX-License-Identifier: MIT
// quiz-enc: write the instruction builders of Problem A of the quiz here, in RV32I
// assembly. The contracts are in quiz-enc.h; the checks in main.c say what each
// routine must return, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); the arguments are in a0, a1, ... and the word comes back in a0; s0 to
// s11 and sp must come back as they were; a routine may call another one of this file.
// Every routine below returns zero, so every check fails until you replace it.

    .text

    .globl quiz_mk_i
    .type quiz_mk_i, @function
quiz_mk_i:                      # a0 = opcode, a1 = funct3, a2 = rd, a3 = rs1, a4 = imm (12 bits)
    slli      a1, a1, 12        # funct3
    slli      a2, a2, 7         # rd
    slli      a3, a3, 15        # rs1
    slli      a4, a4, 20        # imm
    or        a0, a0, a1
    or        a0, a0, a2
    or        a0, a0, a3
    or        a0, a0, a4
    ret
    .size quiz_mk_i, .-quiz_mk_i

    .globl quiz_mk_s
    .type quiz_mk_s, @function
quiz_mk_s:                      # a0 = funct3, a1 = rs1, a2 = rs2, a3 = imm (-2048 to 2047)
    andi      t0, a3, 31        # t0 = imm[4:0] = w[11:7]
    sub       a3, a3, t0        # set [4:0] to 0
    or        a3, a3, a2        # rs2
    slli      a3, a3, 20        # imm[11:5]
    slli      t0, t0, 7         # imm[4:0]
    slli      a1, a1, 15        # rs1
    slli      a0, a0, 12        # funct3
    or        a0, a0, a1
    or        a0, a0, a3
    or        a0, a0, t0
    ori       a0, a0, 0x23      # opcode
    ret
    .size quiz_mk_s, .-quiz_mk_s

    .globl quiz_mk_b
    .type quiz_mk_b, @function
quiz_mk_b:                      # a0 = funct3, a1 = rs1, a2 = rs2, a3 = off (even, -4096 to 4094)
    srai      t0, a3, 11        # bit 0 = off[11]，bit 11 = off[12]
    andi      t0, t0, -2047     # clear bits 10:1
    andi      a3, a3, 2046      # save off[10:1]
    or        a3, a3, t0        # merge
    andi      t0, a3, 31
    sub       a3, a3, t0
    or        a3, a3, a2
    slli      a3, a3, 20
    slli      t0, t0, 7
    slli      a1, a1, 15
    slli      a0, a0, 12
    or        a0, a0, a1
    or        a0, a0, a3
    or        a0, a0, t0
    ori       a0, a0, 0x63      # opcode
    ret
    .size quiz_mk_b, .-quiz_mk_b

    .globl quiz_mk_j
    .type quiz_mk_j, @function
quiz_mk_j:                      # a0 = rd, a1 = off (even, -1048576 to 1048574)
    lui     t1, 0xFF            # t1 = 0x000FF000, mask of off[19:12]
    and     t1, t1, a1          # off[19:12]
    srai    t0, a1, 11          # bit 0 = off[11], bit 11 = off[20]
    andi    t0, t0, -2047       # clear bits 10:1
    andi    a1, a1, 2046        # save off[10:1]
    or      a1, a1, t0          # merge two register
    slli    a1, a1, 20          # place w[31:20]
    slli    a0, a0, 7           # rd → w[11:7]
    or      a0, a0, a1
    or      a0, a0, t1
    ori     a0, a0, 0x6F        # opcode(jal)
    ret
    .size quiz_mk_j, .-quiz_mk_j

    .globl quiz_mk_u
    .type quiz_mk_u, @function
quiz_mk_u:                      # a0 = opcode (lui 0x37, auipc 0x17), a1 = rd, a2 = imm20
    slli      a1, a1, 7         # rd
    slli      a2, a2, 12        # imme
    or        a0, a0, a1
    or        a0, a0, a2
    ret
    .size quiz_mk_u, .-quiz_mk_u

#ifndef IAMBIC_H
#define IAMBIC_H

enum { KEYER_OFF, KEYER_A, KEYER_B };
enum { IAMBIC_DIT = 1, IAMBIC_DAH = 2, IAMBIC_BOTH = IAMBIC_DIT | IAMBIC_DAH };
enum { KEYER_HOLD_DEFAULT = 2, KEYER_HOLD_OPTIONS = 6 };

#define KEYER_TX_CW_FLAG 4u
#define KEYER_TX(e)  (((unsigned)(e) & ~KEYER_TX_CW_FLAG) - 0xC1u < IAMBIC_BOTH)
#define KEYER_CW_TX(e) (KEYER_TX(e) && ((e) & KEYER_TX_CW_FLAG))
#define KEYER_CW_BIAS_ADDR 0x0000D4B4u

/* Cached settings in struct ram_extra (ajustes.c). */
#define KEYER_MODE_RAM()    (RAM(u8, 0x0000D4A8) == 0x5E ? (RAM(u8, 0x0000D4A9) >> 2) & 3u : 0)
#define KEYER_QSK_RAM()     ((RAM(u8, 0x0000D4A9) & 0x40) != 0)
#define KEYER_REVERSE_RAM() ((RAM(u8, 0x0000D4A9) & 0x80) != 0)

static inline unsigned iambic_map_paddles(unsigned paddles, unsigned reversed)
{
    return reversed ? ((paddles & IAMBIC_DIT) << 1) | ((paddles & IAMBIC_DAH) >> 1) : paddles;
}

struct iambic_state {
    unsigned char paddles, pending, squeeze;
};

static inline void iambic_sample(struct iambic_state *i, unsigned paddles, unsigned opposite)
{
    /* Remember a separate tap during a mark or gap. A squeeze follows the selected release mode. */
    if (paddles == IAMBIC_BOTH)
        i->squeeze = 1;
    else
        i->pending |= paddles & ~i->paddles & opposite;
    i->paddles = (unsigned char)paddles;
}

static inline unsigned iambic_next(struct iambic_state *i, unsigned previous, unsigned mode)
{
    unsigned opposite = previous ^ IAMBIC_BOTH;
    unsigned next = i->pending ? i->pending : i->paddles;

    if (next == IAMBIC_BOTH)
        next = previous ? opposite : IAMBIC_DIT;
    if (!next && i->squeeze && mode == KEYER_B)
        next = opposite;
    i->pending = 0;
    i->squeeze = i->paddles == IAMBIC_BOTH;
    return next;
}

#endif

/* Exercise paddle mapping and element selection without a radio. */
#include <assert.h>
#include <stdio.h>
#include "../firmware/src/iambic.h"

static void check_repeat(unsigned paddle)
{
    struct iambic_state i = {0};

    iambic_sample(&i, paddle, 0);
    assert(iambic_next(&i, 0, KEYER_A) == paddle);
    assert(iambic_next(&i, paddle, KEYER_A) == paddle);
    iambic_sample(&i, 0, paddle ^ IAMBIC_BOTH);
    assert(iambic_next(&i, paddle, KEYER_A) == 0);
}

static void squeeze(unsigned mode, unsigned previous)
{
    struct iambic_state i = {0};
    unsigned opposite = previous ^ IAMBIC_BOTH;

    iambic_sample(&i, IAMBIC_BOTH, 0);
    assert(iambic_next(&i, 0, mode) == IAMBIC_DIT);
    assert(iambic_next(&i, IAMBIC_DIT, mode) == IAMBIC_DAH);
    assert(iambic_next(&i, IAMBIC_DAH, mode) == IAMBIC_DIT);
    if (previous == IAMBIC_DAH)
        assert(iambic_next(&i, IAMBIC_DIT, mode) == IAMBIC_DAH);
    iambic_sample(&i, opposite, opposite);    /* Release one paddle before the other. */
    iambic_sample(&i, 0, opposite);
    assert(iambic_next(&i, previous, mode) == (mode == KEYER_B ? opposite : 0));
    assert(iambic_next(&i, opposite, mode) == 0);
}

static void check_separate_tap(unsigned mode, unsigned previous)
{
    struct iambic_state i = {(unsigned char)previous, 0, 0};
    unsigned opposite = previous ^ IAMBIC_BOTH;

    iambic_sample(&i, 0, opposite);
    iambic_sample(&i, opposite, opposite);
    iambic_sample(&i, 0, opposite);
    assert(iambic_next(&i, previous, mode) == opposite);
    assert(iambic_next(&i, opposite, mode) == 0);
}

int main(void)
{
    for (unsigned paddles = 0; paddles <= IAMBIC_BOTH; paddles++) {
        assert(iambic_map_paddles(paddles, 0) == paddles);
        assert(KEYER_TX(0xC0 | paddles) == (paddles != 0));
        assert(!KEYER_CW_TX(0xC0 | paddles));
        assert(KEYER_TX(0xC4 | paddles) == (paddles != 0));
        assert((KEYER_CW_TX(0xC4 | paddles) != 0) == (paddles != 0));
    }
    assert(!KEYER_TX('n'));
    assert(iambic_map_paddles(0, 1) == 0);
    assert(iambic_map_paddles(IAMBIC_DIT, 1) == IAMBIC_DAH);
    assert(iambic_map_paddles(IAMBIC_DAH, 1) == IAMBIC_DIT);
    assert(iambic_map_paddles(IAMBIC_BOTH, 1) == IAMBIC_BOTH);
    check_repeat(IAMBIC_DIT);
    check_repeat(IAMBIC_DAH);
    squeeze(KEYER_A, IAMBIC_DIT);
    squeeze(KEYER_B, IAMBIC_DIT);
    squeeze(KEYER_A, IAMBIC_DAH);
    squeeze(KEYER_B, IAMBIC_DAH);
    check_separate_tap(KEYER_A, IAMBIC_DIT);
    check_separate_tap(KEYER_B, IAMBIC_DAH);
    puts("KEYER: reversal, repeat, A/B squeeze release and tap memory passed");
    return 0;
}

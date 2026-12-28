/*
 * ZPAESGCM.c — AES-256-GCM (CommonCrypto для ECB-блоков + GHASH на C)
 */

#include "ZPAESGCM.h"
#include <string.h>
#include <CommonCrypto/CommonCryptor.h>

static int aes_ecb_block(const uint8_t key[32], const uint8_t in[16], uint8_t out[16]) {
    size_t moved = 0;
    CCCryptorStatus st = CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionECBMode,
                                 key, kCCKeySizeAES256, NULL,
                                 in, 16, out, 16, &moved);
    return st == kCCSuccess;
}

/* Умножение в GF(2^128) (GHASH, bit-reflected) */
static void gf_mul(uint8_t *X, const uint8_t *H) {
    uint8_t Z[16] = {0};
    uint8_t V[16];
    memcpy(V, H, 16);
    for (int i = 0; i < 128; i++) {
        int bit = (X[i >> 3] >> (7 - (i & 7))) & 1;
        if (bit) {
            for (int j = 0; j < 16; j++) Z[j] ^= V[j];
        }
        int lsb = V[15] & 1;
        for (int j = 15; j > 0; j--) {
            V[j] = (uint8_t)((V[j] >> 1) | ((V[j - 1] & 1) << 7));
        }
        V[0] >>= 1;
        if (lsb) V[0] ^= 0xE1;
    }
    memcpy(X, Z, 16);
}

static void ghash_block(uint8_t Y[16], const uint8_t *block, const uint8_t *H) {
    for (int i = 0; i < 16; i++) Y[i] ^= block[i];
    gf_mul(Y, H);
}

static void ghash(const uint8_t *H, const uint8_t *aad, size_t aadlen,
                  const uint8_t *ct, size_t ctlen, uint8_t out[16]) {
    uint8_t Y[16] = {0};
    size_t off = 0;
    while (off < aadlen) {
        uint8_t blk[16] = {0};
        size_t n = aadlen - off; if (n > 16) n = 16;
        memcpy(blk, aad + off, n);
        ghash_block(Y, blk, H);
        off += n;
    }
    off = 0;
    while (off < ctlen) {
        uint8_t blk[16] = {0};
        size_t n = ctlen - off; if (n > 16) n = 16;
        memcpy(blk, ct + off, n);
        ghash_block(Y, blk, H);
        off += n;
    }
    uint8_t lenblk[16] = {0};
    uint64_t ab = (uint64_t)aadlen * 8;
    uint64_t cb = (uint64_t)ctlen * 8;
    for (int i = 0; i < 8; i++) {
        lenblk[7 - i] = (uint8_t)(ab >> (8 * i));
        lenblk[15 - i] = (uint8_t)(cb >> (8 * i));
    }
    ghash_block(Y, lenblk, H);
    memcpy(out, Y, 16);
}

int zp_aes256_gcm_decrypt(const uint8_t *key, const uint8_t *nonce,
                          const uint8_t *aad, size_t aadlen,
                          const uint8_t *ct, size_t ctlen,
                          uint8_t *out) {
    if (ctlen < 16) return 0;
    size_t dataLen = ctlen - 16;

    /* H = E(K, 0^16) */
    uint8_t zero[16] = {0};
    uint8_t H[16];
    if (!aes_ecb_block(key, zero, H)) return 0;

    /* J0 = nonce || 0x00000001 */
    uint8_t J0[16] = {0};
    memcpy(J0, nonce, 12);
    J0[15] = 1;

    /* GCTR: шифртекст XOR keystream */
    uint8_t ctr[16];
    memcpy(ctr, J0, 16);
    size_t off = 0;
    while (off < dataLen) {
        /* инкремент последних 4 байт (big endian) */
        for (int i = 15; i >= 12; i--) {
            ctr[i]++;
            if (ctr[i] != 0) break;
        }
        uint8_t ks[16];
        if (!aes_ecb_block(key, ctr, ks)) return 0;
        size_t n = dataLen - off; if (n > 16) n = 16;
        for (size_t i = 0; i < n; i++) out[off + i] = (uint8_t)(ct[off + i] ^ ks[i]);
        off += n;
    }

    /* GHASH */
    uint8_t S[16];
    ghash(H, aad, aadlen, ct, dataLen, S);

    uint8_t EK[16];
    if (!aes_ecb_block(key, J0, EK)) return 0;
    uint8_t T[16];
    for (int i = 0; i < 16; i++) T[i] = (uint8_t)(S[i] ^ EK[i]);

    /* сравнение тега */
    const uint8_t *tag = ct + dataLen;
    uint8_t diff = 0;
    for (int i = 0; i < 16; i++) diff |= (uint8_t)(T[i] ^ tag[i]);
    if (diff != 0) return 0;
    return 1;
}

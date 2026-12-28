/*
 * ZPAESGCM.h — минимальная реализация AES-256-GCM (для iOS 8, без CryptoKit)
 */

#ifndef ZPAESGCM_H
#define ZPAESGCM_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Расшифровка AES-256-GCM. ct = ciphertext || tag(16).
 * Возвращает 1 при успехе (тег совпал), 0 при ошибке. out должен быть >= ctlen-16. */
int zp_aes256_gcm_decrypt(const uint8_t *key,        /* 32 байта */
                          const uint8_t *nonce,      /* 12 байт */
                          const uint8_t *aad, size_t aadlen,
                          const uint8_t *ct, size_t ctlen,
                          uint8_t *out);

#ifdef __cplusplus
}
#endif

#endif

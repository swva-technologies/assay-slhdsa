/* SPDX-License-Identifier: MIT */
/*
 * The NIST signature API over a FIPS 205 implementation (see api.h), so that Assay's
 * differential driver can run it beside the Lean model (scripts/Differential.lean):
 *
 * - randombytes is the SHAKE256 stream of the 48-byte seed;
 * - crypto_sign_keypair is slh_keygen, drawing SK.seed, SK.prf and PK.seed (3n bytes);
 * - crypto_sign is hedged pure signing with an empty context, drawing opt_rand (n bytes),
 *   and lays out the message followed by the signature;
 * - crypto_sign_open takes the last signature-size bytes as the signature and verifies the
 *   rest as the message with an empty context.
 */

#include <string.h>

#include "api.h"
#include "sha3_api.h"

static sha3_var_t stream;

void randombytes_init(unsigned char *entropy_input, unsigned char *personalization_string,
                      int security_strength) {
  (void)personalization_string;
  (void)security_strength;
  shake256_init(&stream);
  sha3_update(&stream, entropy_input, 48);
}

static int randombytes(uint8_t *x, size_t xlen) {
  shake_out(&stream, x, xlen);
  return 0;
}

int crypto_sign_keypair(unsigned char *pk, unsigned char *sk) {
  return slh_keygen(sk, pk, randombytes, &SLH_PARAM) == 0 ? 0 : -1;
}

int crypto_sign(unsigned char *sm, unsigned long long *smlen, const unsigned char *m,
                unsigned long long mlen, const unsigned char *sk) {
  uint8_t addrnd[32];
  /* n bytes: the public key is PK.seed and PK.root, n bytes each. */
  randombytes(addrnd, slh_pk_sz(&SLH_PARAM) / 2);
  memmove(sm, m, mlen);
  size_t sig_sz = slh_sign(sm + mlen, m, mlen, NULL, 0, sk, addrnd, &SLH_PARAM);
  if (sig_sz == 0) return -1;
  *smlen = mlen + sig_sz;
  return 0;
}

int crypto_sign_open(unsigned char *m, unsigned long long *mlen, const unsigned char *sm,
                     unsigned long long smlen, const unsigned char *pk) {
  size_t sig_sz = slh_sig_sz(&SLH_PARAM);
  if (smlen < sig_sz) return -1;
  unsigned long long n = smlen - sig_sz;
  if (slh_verify(sm, n, sm + n, sig_sz, NULL, 0, pk, &SLH_PARAM) != 1) return -1;
  memmove(m, sm, n);
  *mlen = n;
  return 0;
}

/* SPDX-License-Identifier: MIT */
/*
 * The NIST signature API over a FIPS 205 implementation, for Assay's differential
 * driver: pure SLH-DSA (Algorithms 22 and 24) with an empty context, at the parameter set
 * SLH_PARAM (for example slh_dsa_shake_128f), given at compile time.
 */

#ifndef ASSAY_SLHDSA_API_H
#define ASSAY_SLHDSA_API_H

#include <stddef.h>

#include "slh_dsa.h"

#define CRYPTO_PUBLICKEYBYTES slh_pk_sz(&SLH_PARAM)
#define CRYPTO_SECRETKEYBYTES slh_sk_sz(&SLH_PARAM)
#define CRYPTO_BYTES slh_sig_sz(&SLH_PARAM)

int crypto_sign_keypair(unsigned char *pk, unsigned char *sk);
int crypto_sign(unsigned char *sm, unsigned long long *smlen, const unsigned char *m,
                unsigned long long mlen, const unsigned char *sk);
int crypto_sign_open(unsigned char *m, unsigned long long *mlen, const unsigned char *sm,
                     unsigned long long smlen, const unsigned char *pk);
void randombytes_init(unsigned char *entropy_input, unsigned char *personalization_string,
                      int security_strength);

#endif

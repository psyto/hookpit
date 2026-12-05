# Score: 27.89 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -34.75 | 0.548% | 0.390% | yes | 2914 |
| UMIA | -37.77 | 0.932% | 0.413% | yes | 1940 |
| wOCT | 29.13 | 0.962% | 0.617% | yes | 430 |
| FOLD | 137.88 | 0.990% | 0.620% | yes | 931 |
| BALANCE | 44.98 | 0.833% | 0.463% | yes | 3720 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 4616 | 0.401 | 10000 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 2542 | 0.131 | 3000 | True | True | 10609 | 10.894862 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 2297 | 0.119 | 3000 | True | True | 8881 | 10.940162 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 5246 | 0.106 | 10000 | True | True | 55777 | 3.001653 | 0x43ca2ec8bbc84debe2623916a1339255bd10dfd8 |
| 62 | 0.106 | 3000 | True | True | 457 | 1.406352 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4695 | 0.09 | 10000 | True | True | 42373 | 11.998012 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4639 | 0.079 | 35000 | True | True | 41641 | 1.300214 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 63 | 0.074 | 3000 | True | True | 457 | 0.995856 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 2862 | 0.072 | 3000 | True | True | 11473 | 2.522319 | 0x3980daa7eaad0b7e0c53cfc5c2760037270da54d |
| 4576 | 0.065 | 3000 | True | True | 41341 | 0.574665 | 0x00000027f490acee7f11ab5fdd47209d6422c5a7 |
| 23 | 0.063 | 3000 | True | True | 289 | 0.308233 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 52 | 0.061 | 3000 | True | True | 409 | 0.716244 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 4185 | 0.053 | 10000 | True | True | 31633 | 12.312429 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 5239 | 0.052 | 3000 | True | True | 55645 | 1.159093 | 0x0fe6d6443e7136fcab5d8be304fa80c45ee9f2eb |
| 4619 | 0.052 | 10000 | True | True | 41569 | 0.709311 | 0xaa1862ac65d2941b1254508eee8f1765dbb58b50 |
| 5663 | 0.05 | 10000 | True | True | 76417 | 9.037609 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 841 | 0.048 | 3000 | True | True | 1681 | 1.015983 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 5851 | 0.047 | 3000 | True | True | 83917 | 6.276731 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 60 | 0.046 | 3000 | True | True | 421 | 0.53908 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 776 | 0.046 | 3000 | True | True | 1621 | 1.229403 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 22 | 0.045 | 3000 | True | True | 277 | 0.221536 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 4620 | 0.044 | 10000 | True | True | 41569 | 0.61028 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 2005 | 0.043 | 3000 | True | True | 4813 | 4.36059 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4570 | 0.041 | 3000 | True | True | 41233 | 0.751682 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 653 | 0.041 | 3000 | True | True | 1549 | 1.028225 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 639 | 0.04 | 3000 | True | True | 1537 | 0.962608 | 0x9307514e06a07b149471ccfd690d0e3e6ace8df2 |
| 5249 | 0.04 | 10000 | True | True | 55801 | 1.153766 | 0xa4f2bb39f9cb852a75a03c6523a7af7df08d613b |
| 667 | 0.039 | 3000 | True | True | 1585 | 1.044012 | 0xb83e9c4f75b1dbce00fc3fdd00dc4b96fb5a6604 |
| 4829 | 0.037 | 3000 | True | True | 45493 | 0.883318 | 0x11445b5d1178de4e84e7ca0381b86b0699ab1360 |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 1463 | 1.548 | 3000 | True | True | 663 | 17810.093893 | 0x4381045063b19a615a272733fa6b5f169b622646 |
| 1404 | 1.194 | 3000 | True | True | 613 | 9949.264576 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 1409 | 1.022 | 3000 | True | True | 619 | 8514.24847 | 0xd460b4182ed80992d498290bcbc6b60e95de181b |
| 1430 | 0.803 | 3000 | True | True | 637 | 8103.059047 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 1468 | 0.767 | 3000 | True | True | 667 | 11219.351412 | 0xe209e0047731aa494289e1af9a0d03da19c5ef08 |
| 1429 | 0.722 | 3000 | True | True | 637 | 6499.575 | 0xbe9ca43007d5b87062d21be7168b92f2c3a528b7 |
| 2660 | 0.713 | 35000 | True | True | 3045 | 9770.255419 | 0xf45c052d807ccd88f6957b1b28bb7fb14f9ec259 |
| 664 | 0.548 | 3000 | True | True | 235 | 9081.695926 | 0x10c921d0d3c0cfb2c8d6631005fc3846126cff04 |
| 1458 | 0.492 | 3000 | True | True | 659 | 4621.625051 | 0x67d698a325f29e17a9477f28ba4fe50f1cec60e4 |
| 1433 | 0.486 | 3000 | True | True | 641 | 4721.598941 | 0x4381045063b19a615a272733fa6b5f169b622646 |
| 1444 | 0.451 | 3000 | True | True | 653 | 4603.11744 | 0xd460b4182ed80992d498290bcbc6b60e95de181b |
| 2997 | 0.406 | 35000 | True | True | 5059 | 5396.86476 | 0x6aea17b3257ac7758bb51d9feba51722a28ca818 |
| 1401 | 0.37 | 3000 | True | True | 607 | 3083.850385 | 0xdf2968383a3872e5036cd73fb411d0dabb224253 |
| 7009 | 0.337 | 35000 | True | True | 64251 | 8523.157722 | 0xc2a78a603eae5778cecbffeddaa96daaf3e0dca5 |
| 721 | 0.331 | 35000 | True | True | 253 | 4263.544301 | 0x85eb39c6fbf1a3f73d46e523fc5e6fb987f93d79 |
| 674 | 0.33 | 35000 | True | True | 237 | 9228.130547 | 0xf76b17ce8ff08f96ad7bb785d4ed898d5d5014ef |
| 2655 | 0.325 | 35000 | True | True | 3029 | 4044.225521 | 0xaf5a8ac0cf188de4801d1578a1c8b1e74fb8c48f |
| 1418 | 0.323 | 3000 | True | True | 625 | 3356.836202 | 0xa5a5491bca93dd4c076e4906e79e7673f4a5a142 |
| 1239 | 0.319 | 3000 | True | True | 481 | 6993.903927 | 0x6085932878d587332419ac976fc13d98eba6fdab |
| 2664 | 0.312 | 35000 | True | True | 3053 | 4828.221732 | 0x4337013ef5cd421cef649fc58c1b0defd37bbeb1 |
| 4052 | 0.307 | 3000 | True | True | 22683 | 11934.648183 | 0xff0d50aa955729909463c8a321fe8b88739a7610 |
| 1436 | 0.303 | 3000 | True | True | 645 | 3149.510246 | 0x0ec4e45f9ce3020024c0418a74cd31fbc487038f |
| 2998 | 0.295 | 35000 | True | True | 5067 | 4297.002887 | 0x4337009be43c7ecc9bfbde0f1780553aa065187e |
| 1246 | 0.292 | 3000 | True | True | 485 | 6244.449724 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 1425 | 0.278 | 3000 | True | True | 629 | 2726.972118 | 0x1cd9d560440aab96f7b0a007ced7c2191cac5baf |
| 1411 | 0.278 | 3000 | True | True | 619 | 2372.17748 | 0x69133d265e47ca00123bf4b4f1af87852734f7f5 |
| 2181 | 0.266 | 35000 | True | True | 1695 | 7480.132914 | 0x6b12d1647c7f42be0217bcd52fb214615a8dd5b9 |
| 3815 | 0.264 | 3000 | True | True | 16301 | 6170.510709 | 0xf664d7b5f23755c74606d4b4ecfc2dd8aa2926a4 |
| 1683 | 0.263 | 35000 | True | True | 861 | 4727.665214 | 0xd5afbbb5cd64865a22da2c6c308e8ea4de09d6ab |
| 2768 | 0.259 | 35000 | True | True | 3491 | 8309.368627 | 0x21412bb5fe7d2bd77df39820cf80f752eab0eb88 |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 561 | 4.046 | 3000 | True | True | 3073 | 8.774945 | 0x5d1289739c57603e62f47b8c8dcc0f5791aacf79 |
| 680 | 3.027 | 3000 | True | True | 3229 | 6.565203 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 368 | 2.739 | 3000 | True | True | 2785 | 5.94 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 704 | 2.701 | 3000 | True | True | 3265 | 6.39565 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 203 | 2.61 | 3000 | True | True | 2209 | 5.661038 | 0x0d0f340682fe8ae41e231c4e6f2a1c49343e8cc1 |
| 765 | 2.334 | 3000 | True | True | 3373 | 5.061066 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 334 | 2.283 | 3000 | True | True | 2677 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 326 | 2.283 | 3000 | True | True | 2653 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 97 | 2.283 | 3000 | True | True | 1873 | 4.95 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 554 | 2.211 | 3000 | True | True | 3061 | 4.794614 | 0x094b46a4fa3efe55e825fca8404ab100b830bee8 |
| 643 | 2.181 | 3000 | True | True | 3169 | 4.730318 | 0x804dbce1520894b4c5b4f9c922a90cf3d946c9ee |
| 26 | 1.844 | 3000 | True | True | 1441 | 4.0 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 36 | 1.826 | 3000 | True | True | 1573 | 3.96 | 0xd9e391abe558d10f7b9e5b99f3dd61cc37921782 |
| 729 | 1.75 | 3000 | True | True | 3301 | 3.894484 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 536 | 1.569 | 3000 | True | True | 3037 | 3.401963 | 0x40e56fa7759c1bdc67764fcd76c8ee7bc9486c08 |
| 370 | 1.533 | 3000 | True | True | 2785 | 4.314064 | 0x4b41b29e70e1eae063b977616f3131baae4bd4b8 |
| 564 | 1.494 | 3000 | True | True | 3085 | 3.240124 | 0x40e56fa7759c1bdc67764fcd76c8ee7bc9486c08 |
| 574 | 1.44 | 3000 | True | True | 3097 | 3.123727 | 0x0a9c52dcce024dd72aafeb43c1c253b93ab6ee2c |
| 782 | 1.413 | 3000 | True | True | 3385 | 7.010062 | 0x606eed5a3e247fd641711e8c8e9094925ff7c090 |
| 28 | 1.383 | 3000 | True | True | 1501 | 3.0 | 0xf13176ece4ed8d9aa4c335cd4f247458d4863fe4 |
| 967 | 1.37 | 3000 | True | True | 3709 | 2.97 | 0x88ac13a759736a0a71f0964bf85c2ccc21304569 |
| 361 | 1.37 | 3000 | True | True | 2761 | 2.97 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 330 | 1.37 | 3000 | True | True | 2665 | 2.97 | 0x16f5ef133d0d15b196a778d22bf1ec56f8f37c05 |
| 94 | 1.37 | 3000 | True | True | 1861 | 2.97 | 0x93cf03a92091266dbea9242278f1a719622e8215 |
| 618 | 1.288 | 3000 | True | True | 3157 | 2.79397 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 673 | 1.242 | 3000 | True | True | 3217 | 2.692433 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 703 | 1.215 | 3000 | True | True | 3265 | 2.635391 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 1828 | 1.171 | 35000 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 229 | 1.097 | 3000 | True | True | 2269 | 2.379489 | 0xa36f035d92e433392f4618dee4fac4e88e8d1876 |
| 626 | 1.097 | 3000 | True | True | 3157 | 2.378062 | 0x97453bd30e0b89a0095902be677e0cd8f46d76ff |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 6967 | 1.035 | 3000 | True | True | 7885 | 10.451049 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1247 | 0.98 | 3000 | True | True | 661 | 9.9 | 0x592065d6f0e076a7ed1878be458e6f1e4f643d9c |
| 2569 | 0.896 | 3000 | True | True | 1621 | 9.048822 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4597 | 0.814 | 3000 | True | True | 2353 | 8.224284 | 0x492d255234c83f2ddc5aa904d8a9db6743e9f046 |
| 3604 | 0.708 | 3000 | True | True | 1945 | 7.147942 | 0x43370402cbeba6ab53fbc8a52894537024a39269 |
| 6998 | 0.699 | 35000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 8927 | 0.663 | 35000 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 7017 | 0.635 | 3000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 11967 | 0.598 | 3000 | True | True | 66829 | 8.80181 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 11973 | 0.584 | 3000 | True | True | 66889 | 6.593882 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 3719 | 0.567 | 3000 | True | True | 1981 | 7.229903 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 4555 | 0.566 | 3000 | True | True | 2317 | 5.715711 | 0x51738c512e4db6068856b7ad9241b0e2aed33777 |
| 2363 | 0.563 | 3000 | True | True | 1525 | 5.688915 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 3607 | 0.518 | 3000 | True | True | 1945 | 5.236521 | 0xd60d9a56f827e62d2278c45d5387dce60b8c5464 |
| 4917 | 0.514 | 3000 | True | True | 2545 | 5.188288 | 0x5c096ef846447cb935c5d247e4ab2a867ecc33a9 |
| 2044 | 0.511 | 3000 | True | True | 1321 | 5.161113 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 2303 | 0.511 | 3000 | True | True | 1489 | 5.158273 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 2439 | 0.51 | 3000 | True | True | 1561 | 5.156751 | 0x51738c512e4db6068856b7ad9241b0e2aed33777 |
| 2916 | 0.51 | 3000 | True | True | 1789 | 5.153829 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 1414 | 0.506 | 3000 | True | True | 817 | 5.107151 | 0x18dd3c14e34c1bc379f7538068c59160d9f68e25 |
| 2121 | 0.503 | 3000 | True | True | 1381 | 5.081379 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 2081 | 0.495 | 3000 | True | True | 1357 | 5.00485 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 8860 | 0.494 | 3000 | True | True | 25189 | 4.994526 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 1262 | 0.493 | 3000 | True | True | 673 | 4.976489 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 2129 | 0.49 | 3000 | True | True | 1405 | 4.95 | 0x921979e2c824a96d64caa5edd62e3b77c1b81b50 |
| 2156 | 0.487 | 3000 | True | True | 1417 | 4.923033 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 4242 | 0.481 | 3000 | True | True | 2149 | 4.861261 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 4645 | 0.469 | 3000 | True | True | 2377 | 4.742809 | 0x15e52a04b9d6de94332499dc8690950cb833ed6c |
| 3013 | 0.463 | 3000 | True | True | 1825 | 5.140927 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 7070 | 0.461 | 3000 | True | True | 8341 | 5.188587 | 0x7623ffbce77efd9d66ca13835dbeefea2379b195 |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 1010 | 3.038 | 3000 | True | True | 1453 | 2.144921 | 0x84529b584a6b959fc3288b070cf6996b3fc78ec6 |
| 519 | 2.784 | 3000 | True | True | 649 | 2.295272 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 497 | 2.401 | 3000 | True | True | 613 | 2.881873 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 480 | 1.985 | 3000 | True | True | 601 | 1.401522 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 484 | 1.187 | 3000 | True | True | 601 | 0.837729 | 0x233afd107d3f1fb673ab9cb41ae4c6551a9d3b68 |
| 560 | 1.16 | 3000 | True | True | 709 | 1.62929 | 0xb9b9fd76f4eda0e3b6a2f0a8102e73bf0e0db84e |
| 899 | 1.101 | 3000 | True | True | 1189 | 0.777347 | 0x05ec1101936a5f097c512af8d7bf08c8a9850000 |
| 1862 | 1.098 | 3000 | True | True | 13609 | 2.0335 | 0x55e1d60c15174e9e06d7e125169933feace1de46 |
| 885 | 1.005 | 3000 | True | True | 1177 | 0.709231 | 0x4671fb2fb50a8001e13523a8a3df37bc67777777 |
| 578 | 0.978 | 3000 | True | True | 733 | 1.921035 | 0x5ba9d9cb003e23828967c908789f37d6a7f2b69c |
| 847 | 0.941 | 3000 | True | True | 1141 | 0.664654 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 891 | 0.903 | 3000 | True | True | 1189 | 0.637758 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 33 | 0.895 | 35000 | True | True | 37 | 0.943202 | 0x9ed82bd42e7f0a2b5b0899e4cfdf34fa0f834592 |
| 555 | 0.855 | 3000 | True | True | 697 | 0.639859 | 0x11111215b72e894c60f24e91ac2c8ccb1d373911 |
| 2485 | 0.805 | 3000 | True | True | 41989 | 1.334346 | 0x4337007ab182ebe9cdb0bc4b96734c32176d44cc |
| 691 | 0.795 | 3000 | True | True | 877 | 1.371491 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 545 | 0.758 | 3000 | True | True | 685 | 1.694909 | 0xc0aa7dc633e1302be1e46f54a50f8277e3eeeffe |
| 1320 | 0.708 | 35000 | True | True | 3205 | 1.387806 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 1160 | 0.67 | 10000 | True | True | 2173 | 2.46051 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 983 | 0.661 | 3000 | True | True | 1369 | 0.545826 | 0x2743a5337628cd931b00c9b868c4340112096e9b |
| 1304 | 0.643 | 35000 | True | True | 3049 | 1.163127 | 0x979eb11ede1d538f7973415908fb8bab91c3ec98 |
| 627 | 0.639 | 3000 | True | True | 781 | 0.451505 | 0xbdfc22de1c7307c691a59a4e605029740bfe37d3 |
| 2409 | 0.592 | 3000 | True | True | 37765 | 0.567376 | 0x4fb79d3c8f6f3a383e35462714408144fad57f89 |
| 1734 | 0.563 | 35000 | True | True | 8521 | 0.950117 | 0x5320bedc1980f5b56d6bdea71a450a287493142f |
| 1605 | 0.54 | 35000 | True | True | 6025 | 1.380968 | 0x82dcba7a8bf3aa462040038ecb3d5d90901676e8 |
| 2359 | 0.496 | 3000 | True | True | 33397 | 0.35045 | 0xace000003c87f110c071353da69c7a7a8646d54c |
| 1827 | 0.495 | 3000 | True | True | 12949 | 2.497647 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 903 | 0.488 | 3000 | True | True | 1201 | 0.344345 | 0x515c065557fadf8ce9e0796ae3fa4a91787721ce |
| 898 | 0.485 | 3000 | True | True | 1189 | 0.342405 | 0x6ea33d435c3a990ae3f7dc1e9f231545c742d9eb |
| 877 | 0.474 | 3000 | True | True | 1177 | 0.334546 | 0x05ec1101936a5f097c512af8d7bf08c8a9850000 |


(source sha256 d30416c07eaad27e30d2bd003eeadde5df8a9f14cc88ca1167232c5e1f43ba31)

# Score: 54.64 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -34.41 | 0.492% | 0.383% | yes | 2865 |
| UMIA | -33.82 | 0.911% | 0.456% | yes | 2013 |
| wOCT | 118.82 | 0.876% | 0.606% | yes | 437 |
| FOLD | 144.16 | 0.792% | 0.570% | yes | 887 |
| BALANCE | 78.47 | 0.819% | 0.449% | yes | 3800 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 4616 | 0.347 | 15000 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 62 | 0.106 | 3000 | True | True | 457 | 1.406352 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 5244 | 0.082 | 15000 | True | True | 55777 | 2.901746 | 0xb10add86b25eedc751da183716c415783d40d638 |
| 4576 | 0.065 | 3000 | True | True | 41341 | 0.574665 | 0x00000027f490acee7f11ab5fdd47209d6422c5a7 |
| 23 | 0.063 | 3000 | True | True | 289 | 0.308233 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 4619 | 0.062 | 3000 | True | True | 41569 | 0.709311 | 0xaa1862ac65d2941b1254508eee8f1765dbb58b50 |
| 52 | 0.061 | 3000 | True | True | 409 | 0.716244 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 5239 | 0.052 | 3000 | True | True | 55645 | 1.159093 | 0x0fe6d6443e7136fcab5d8be304fa80c45ee9f2eb |
| 5851 | 0.047 | 3000 | True | True | 83917 | 6.276731 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 60 | 0.046 | 3000 | True | True | 421 | 0.53908 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 22 | 0.045 | 3000 | True | True | 277 | 0.221536 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 5334 | 0.044 | 3000 | True | True | 57733 | 5.698656 | 0xd0d9d9ce39b641823d5d7825eab26f70bcacfbf4 |
| 4617 | 0.044 | 3000 | True | True | 41569 | 0.492682 | 0xe629d9927b668fba4c228eeb0406c16f9956b45c |
| 4570 | 0.041 | 3000 | True | True | 41233 | 0.751682 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 4169 | 0.041 | 3000 | True | True | 31405 | 2.128786 | 0xa60ded4c899e7560dc4ca56b57fbab25c90addeb |
| 4620 | 0.038 | 15000 | True | True | 41569 | 0.61028 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 4829 | 0.037 | 3000 | True | True | 45493 | 0.883318 | 0x11445b5d1178de4e84e7ca0381b86b0699ab1360 |
| 4831 | 0.035 | 3000 | True | True | 45541 | 0.883333 | 0x11445b5d1178de4e84e7ca0381b86b0699ab1360 |
| 4609 | 0.035 | 3000 | True | True | 41521 | 0.938132 | 0xb3588dd7ae2fba1158b5d511093eecf12ab17d2a |
| 4628 | 0.034 | 35000 | True | True | 41617 | 0.534918 | 0xb4c59482b421844036ff9710a1d23e2f4e668de6 |
| 4629 | 0.034 | 35000 | True | True | 41617 | 0.53222 | 0xb4c59482b421844036ff9710a1d23e2f4e668de6 |
| 4001 | 0.033 | 3000 | True | True | 29269 | 1.017736 | 0x016a88b7678abeecc7f9ad67ed33231e331d1358 |
| 4612 | 0.033 | 3000 | True | True | 41545 | 0.88209 | 0xc86e84d7c0d4fb95be7766ac3affc4ab912f55a6 |
| 2138 | 0.032 | 3000 | True | True | 6529 | 1.018984 | 0x11445b5d1178de4e84e7ca0381b86b0699ab1360 |
| 4827 | 0.031 | 3000 | True | True | 45373 | 0.882267 | 0x11445b5d1178de4e84e7ca0381b86b0699ab1360 |
| 51 | 0.031 | 3000 | True | True | 397 | 0.355154 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 4599 | 0.03 | 3000 | True | True | 41485 | 0.700956 | 0xae93ecce9e01fce84759e446af16ef18cd65eda3 |
| 2768 | 0.03 | 3000 | True | True | 11233 | 1.007277 | 0x57251c1212c76e5acb5d011f2319abce86984262 |
| 4631 | 0.03 | 15000 | True | True | 41629 | 0.283879 | 0x6e2c8549ecc8615f14351889066a4ef196a688cd |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 7037 | 1.171 | 35000 | True | True | 65075 | 21578.317933 | 0xb235b9bd19b929d881c1d3fda561eeeb140469c8 |
| 3267 | 0.751 | 3000 | True | True | 7799 | 23156.728859 | 0x8ff60b1608a59814aa977ada1ef7460c7b33ff8b |
| 2660 | 0.713 | 35000 | True | True | 3045 | 9770.255419 | 0xf45c052d807ccd88f6957b1b28bb7fb14f9ec259 |
| 3336 | 0.584 | 3000 | True | True | 9469 | 13346.803135 | 0x8d10551fbb0da1eadf34b25210fe75f278fa9321 |
| 3161 | 0.562 | 3000 | True | True | 6545 | 17302.611764 | 0x4337019d937ebcbd73dd750072d86c1ce664b350 |
| 664 | 0.548 | 3000 | True | True | 235 | 9081.695926 | 0x10c921d0d3c0cfb2c8d6631005fc3846126cff04 |
| 3332 | 0.531 | 3000 | True | True | 9435 | 12833.062115 | 0x85eb39c6fbf1a3f73d46e523fc5e6fb987f93d79 |
| 3551 | 0.522 | 3000 | True | True | 11417 | 19375.0 | 0xc912027e7143b98ae64aedaa8f60cecb641bc247 |
| 3660 | 0.428 | 3000 | True | True | 12995 | 8354.929989 | 0xa2e28dedaab59d732ae375832fb855510aa7fe57 |
| 2997 | 0.406 | 35000 | True | True | 5059 | 5396.86476 | 0x6aea17b3257ac7758bb51d9feba51722a28ca818 |
| 3157 | 0.397 | 3000 | True | True | 6505 | 8259.059718 | 0xe27f08a01a3b1380866919ff768dfcf8cd7f3488 |
| 3206 | 0.358 | 3000 | True | True | 6953 | 15555.0 | 0xb9c15f9b580318135036e7970cf841ca50f88607 |
| 3350 | 0.34 | 3000 | True | True | 9991 | 5259.507232 | 0x30411d53e20272a2b7c6498700267d67bcf0b82a |
| 7009 | 0.337 | 35000 | True | True | 64251 | 8523.157722 | 0xc2a78a603eae5778cecbffeddaa96daaf3e0dca5 |
| 721 | 0.331 | 35000 | True | True | 253 | 4263.544301 | 0x85eb39c6fbf1a3f73d46e523fc5e6fb987f93d79 |
| 674 | 0.33 | 35000 | True | True | 237 | 9228.130547 | 0xf76b17ce8ff08f96ad7bb785d4ed898d5d5014ef |
| 2655 | 0.325 | 35000 | True | True | 3029 | 4044.225521 | 0xaf5a8ac0cf188de4801d1578a1c8b1e74fb8c48f |
| 3364 | 0.323 | 3000 | True | True | 10145 | 6944.442552 | 0x52503cd057090d826b455a07620c9501bd590310 |
| 3337 | 0.321 | 3000 | True | True | 9521 | 13801.789355 | 0x79223601dfea3d21aec5b4ee3c381e0c66f762f3 |
| 1239 | 0.319 | 3000 | True | True | 481 | 6993.903927 | 0x6085932878d587332419ac976fc13d98eba6fdab |
| 1759 | 0.317 | 15000 | True | True | 977 | 21152.329122 | 0xdf69482b91bd9d50211d5155e097cc1aebf2021a |
| 2664 | 0.312 | 35000 | True | True | 3053 | 4828.221732 | 0x4337013ef5cd421cef649fc58c1b0defd37bbeb1 |
| 7173 | 0.308 | 3000 | True | True | 66505 | 5000.0 | 0xb55a609c0c03bc79017f5989121071b0a4e75d70 |
| 2998 | 0.295 | 35000 | True | True | 5067 | 4297.002887 | 0x4337009be43c7ecc9bfbde0f1780553aa065187e |
| 2186 | 0.293 | 3000 | True | True | 1699 | 9649.839863 | 0x4ac4a33101abb2aa21167de2b881429b915818a3 |
| 1246 | 0.292 | 3000 | True | True | 485 | 6244.449724 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 3815 | 0.264 | 3000 | True | True | 16301 | 6170.510709 | 0xf664d7b5f23755c74606d4b4ecfc2dd8aa2926a4 |
| 1683 | 0.263 | 35000 | True | True | 861 | 4727.665214 | 0xd5afbbb5cd64865a22da2c6c308e8ea4de09d6ab |
| 3663 | 0.26 | 3000 | True | True | 13011 | 7350.094463 | 0x4e20c9028dd384c9a39c73cc3929681d29e3a085 |
| 2768 | 0.259 | 35000 | True | True | 3491 | 8309.368627 | 0x21412bb5fe7d2bd77df39820cf80f752eab0eb88 |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 2168 | 2.773 | 3000 | True | True | 16177 | 6.012688 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 2307 | 1.796 | 3000 | True | True | 24145 | 3.895107 | 0x4b0aba5b8501f215c2c13cc7ce4ef857d5a4f67c |
| 2249 | 1.706 | 3000 | True | True | 18433 | 3.9501 | 0xb5e6ed0948a8ee09feca51f63cb733252b5040a9 |
| 782 | 1.413 | 3000 | True | True | 3385 | 7.010062 | 0x606eed5a3e247fd641711e8c8e9094925ff7c090 |
| 2355 | 1.391 | 3000 | True | True | 25837 | 7.5 | 0x44a41650b6ef6021c7e8bae10e435e96105d67e2 |
| 2133 | 1.366 | 3000 | True | True | 15265 | 4.95 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 673 | 1.242 | 3000 | True | True | 3217 | 2.692433 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 1828 | 1.171 | 35000 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 668 | 1.044 | 3000 | True | True | 3205 | 2.264229 | 0xe6791e0fcd75369c30cde9c56d2d1b3aec953f6d |
| 658 | 1.022 | 3000 | True | True | 3193 | 2.216616 | 0x93cf03a92091266dbea9242278f1a719622e8215 |
| 2084 | 0.998 | 3000 | True | True | 13957 | 2.163727 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 2170 | 0.965 | 3000 | True | True | 16189 | 2.092643 | 0x9953a4404e63c51d14fc96a8e0bc81ddb09a2078 |
| 2127 | 0.922 | 3000 | True | True | 15145 | 2.0 | 0x42cc11a7bca00df294b289b3e857bd4dea0f02e9 |
| 2131 | 0.92 | 3000 | True | True | 15229 | 1.995 | 0x625778e399125ceb8687343dc65a33afc23bbbbb |
| 1822 | 0.913 | 3000 | True | True | 9445 | 1.98 | 0x3c3720f397270226f6b12aca1103913665f03e13 |
| 442 | 0.913 | 3000 | True | True | 2917 | 1.98 | 0x02a3ac79f64217e4e466eb19217fefb1ded59dd8 |
| 399 | 0.889 | 3000 | True | True | 2833 | 2.475 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 660 | 0.841 | 3000 | True | True | 3193 | 1.82292 | 0xbafb709a3d8ac58f683ed65f6393875fa82b5e0d |
| 2352 | 0.829 | 3000 | True | True | 25729 | 1.797118 | 0xa0b1c5f88d9a1acdd4f7ff869e947bfd54c07c61 |
| 2705 | 0.782 | 3000 | True | True | 59125 | 2.0 | 0xbbdfa1394dbb373c60ee2cee23c894a0574b3e36 |
| 1232 | 0.777 | 3000 | True | True | 4321 | 1.829329 | 0x30a6e2e37453903c76dfaef6ebfc704176242471 |
| 2166 | 0.772 | 3000 | True | True | 16153 | 1.675132 | 0x93764f433f1eff622f9b7649272e14c5780a929d |
| 1781 | 0.766 | 3000 | True | True | 8557 | 2.0 | 0x42cc11a7bca00df294b289b3e857bd4dea0f02e9 |
| 385 | 0.755 | 3000 | True | True | 2809 | 2.764544 | 0x0d0f340682fe8ae41e231c4e6f2a1c49343e8cc1 |
| 1376 | 0.678 | 35000 | True | True | 4933 | 2.194288 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 1777 | 0.666 | 3000 | True | True | 8521 | 1.586 | 0x829f1d8c6ed6959aca4b1f393737bbeee723025c |
| 1026 | 0.613 | 35000 | True | True | 3841 | 1.983 | 0x4c69791cbd16204925b13ccdd6514f82cc1af509 |
| 1652 | 0.611 | 3000 | True | True | 7429 | 5.874135 | 0xd9f0834e7ca9b9262df3189b850ebf9514027e82 |
| 1280 | 0.603 | 3000 | True | True | 4489 | 2.081479 | 0xe277c5d08c712708c28c3266b7278027acb6634c |
| 2831 | 0.528 | 3000 | True | True | 77557 | 4.282776 | 0x67cbd1aee9576c14049e720bb35bc18b3386322d |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 10661 | 4.977 | 10000 | True | True | 43417 | 54.184983 | 0xb58555fcba6479fced7de1485eb054943a09af7b |
| 6561 | 1.514 | 10000 | True | True | 6661 | 16.511213 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 6998 | 0.967 | 10000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 6967 | 0.96 | 10000 | True | True | 7885 | 10.451049 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 8927 | 0.918 | 10000 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 8845 | 0.909 | 10000 | True | True | 25165 | 9.9 | 0x4959e556a1be6bba4c89deea1bb49140e5ca7d29 |
| 8083 | 0.712 | 10000 | True | True | 17065 | 9.408467 | 0x433702256b464248dcbe403c1334757be4ed9f26 |
| 7017 | 0.635 | 3000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 12104 | 0.582 | 10000 | True | True | 67657 | 14.609175 | 0x0bf5ee128d559eef716172a2e535a700129d278f |
| 3719 | 0.567 | 3000 | True | True | 1981 | 7.229903 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 11536 | 0.55 | 10000 | True | True | 61597 | 7.739517 | 0xe79502e6a2c36b3e907a088a0f3d50c4279c1d66 |
| 11973 | 0.537 | 10000 | True | True | 66889 | 6.593882 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 11967 | 0.535 | 10000 | True | True | 66829 | 8.80181 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 3607 | 0.518 | 3000 | True | True | 1945 | 5.236521 | 0xd60d9a56f827e62d2278c45d5387dce60b8c5464 |
| 4917 | 0.514 | 3000 | True | True | 2545 | 5.188288 | 0x5c096ef846447cb935c5d247e4ab2a867ecc33a9 |
| 9455 | 0.501 | 10000 | True | True | 27373 | 5.450841 | 0x895bbeafe599f27c6abb3b917cfd226fa3077e01 |
| 9469 | 0.5 | 10000 | True | True | 27433 | 5.449 | 0x895bbeafe599f27c6abb3b917cfd226fa3077e01 |
| 7249 | 0.496 | 10000 | True | True | 9589 | 6.507612 | 0x783bab630aa288b706b5b9805e1fba2b1d700137 |
| 6255 | 0.493 | 10000 | True | True | 4981 | 7.149243 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 6743 | 0.484 | 10000 | True | True | 6913 | 9.9 | 0x9423e8565cfab041ff3541d65d48e71d1694b54e |
| 6903 | 0.464 | 10000 | True | True | 7513 | 5.05278 | 0xf47a4719986c175be9b0671385c728d26e7cf67e |
| 3013 | 0.463 | 3000 | True | True | 1825 | 5.140927 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 7070 | 0.461 | 3000 | True | True | 8341 | 5.188587 | 0x7623ffbce77efd9d66ca13835dbeefea2379b195 |
| 8860 | 0.459 | 10000 | True | True | 25189 | 4.994526 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 9440 | 0.455 | 10000 | True | True | 27313 | 4.95 | 0x4e0e372160ad718658ddeceda18fa5a26ecbce70 |
| 6242 | 0.455 | 10000 | True | True | 4909 | 4.95 | 0x4e0e372160ad718658ddeceda18fa5a26ecbce70 |
| 6556 | 0.451 | 10000 | True | True | 6625 | 4.914844 | 0x43370146366cfea21302962ae3a558d72bbcc487 |
| 8847 | 0.438 | 10000 | True | True | 25165 | 4.76982 | 0xfd7e55a555555c2f25053a38ec744de1afea4fa4 |
| 6789 | 0.423 | 10000 | True | True | 6973 | 4.95 | 0x4959e556a1be6bba4c89deea1bb49140e5ca7d29 |
| 7437 | 0.423 | 10000 | True | True | 10885 | 4.602739 | 0x728aad5445e7a1727b67b5b30aa153f5851ae274 |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 1970 | 1.412 | 3000 | True | True | 17785 | 1.580781 | 0xf31c6e89a1b3aa03e9a89f8f3ce5a5092160fb91 |
| 1862 | 1.098 | 3000 | True | True | 13609 | 2.0335 | 0x55e1d60c15174e9e06d7e125169933feace1de46 |
| 33 | 0.895 | 35000 | True | True | 37 | 0.943202 | 0x9ed82bd42e7f0a2b5b0899e4cfdf34fa0f834592 |
| 2485 | 0.805 | 3000 | True | True | 41989 | 1.334346 | 0x4337007ab182ebe9cdb0bc4b96734c32176d44cc |
| 691 | 0.795 | 3000 | True | True | 877 | 1.371491 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 1114 | 0.719 | 35000 | True | True | 1873 | 0.757724 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 1320 | 0.708 | 35000 | True | True | 3205 | 1.387806 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 2151 | 0.645 | 10000 | True | True | 22381 | 0.4905 | 0xf11d632d9e3fc469adb3230e6cfa4a90354d2f11 |
| 1304 | 0.643 | 35000 | True | True | 3049 | 1.163127 | 0x979eb11ede1d538f7973415908fb8bab91c3ec98 |
| 2411 | 0.619 | 3000 | True | True | 37825 | 0.964577 | 0xf0add48152127e2f2cd3e51d1ad530cad8c864d2 |
| 1734 | 0.563 | 35000 | True | True | 8521 | 0.950117 | 0x5320bedc1980f5b56d6bdea71a450a287493142f |
| 1605 | 0.54 | 35000 | True | True | 6025 | 1.380968 | 0x82dcba7a8bf3aa462040038ecb3d5d90901676e8 |
| 2359 | 0.496 | 3000 | True | True | 33397 | 0.35045 | 0xace000003c87f110c071353da69c7a7a8646d54c |
| 1827 | 0.495 | 3000 | True | True | 12949 | 2.497647 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 1160 | 0.49 | 15000 | True | True | 2173 | 2.46051 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 32 | 0.443 | 35000 | True | True | 37 | 0.466615 | 0x595caa1ce7d8cb5df54c017d07d86ed0e24a3b2c |
| 2022 | 0.428 | 3000 | True | True | 18397 | 0.495 | 0x340c4cdb74ea6ccf98592b9e63ee80f814673ad7 |
| 2245 | 0.421 | 3000 | True | True | 28021 | 0.297441 | 0x953503d27e0cdf2e27775e4c49dc875b47ee81ae |
| 1146 | 0.42 | 15000 | True | True | 2125 | 0.473198 | 0x0f053e31010fd346f3f7c59d71a19566b41cabd4 |
| 1277 | 0.413 | 15000 | True | True | 2701 | 0.621 | 0x7b8a6e7777793614f27799199e32e80f03d18dbe |
| 2250 | 0.41 | 3000 | True | True | 28189 | 1.243729 | 0x4337019d937ebcbd73dd750072d86c1ce664b350 |
| 2146 | 0.407 | 3000 | True | True | 22333 | 0.287547 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1148 | 0.399 | 15000 | True | True | 2125 | 0.792903 | 0xaa474c639cfcc22baf602f31c3ce1f13702a87b4 |
| 1732 | 0.376 | 35000 | True | True | 8485 | 0.396004 | 0xabb2acd3be814a80e502575d6c1dc5f789e9cd10 |
| 335 | 0.367 | 3000 | True | True | 433 | 0.565663 | 0x7202932b3be70edf0657d5bada261d610e0d7db9 |
| 1969 | 0.361 | 3000 | True | True | 17785 | 4.224773 | 0xefc55e6b1352583e4bc07fc692a9898a557ab8ba |
| 22 | 0.338 | 3000 | True | True | 25 | 0.843429 | 0x8369491cf9c5050418f931d5d0eb9c1ed8864edc |
| 2409 | 0.327 | 35000 | True | True | 37765 | 0.567376 | 0x4fb79d3c8f6f3a383e35462714408144fad57f89 |
| 2001 | 0.313 | 3000 | True | True | 18133 | 0.246971 | 0x741ce0f1170722e4e2a94bc5332ae6d709f3c4c1 |
| 565 | 0.307 | 3000 | True | True | 709 | 0.642849 | 0x0fe4429b79d26035b1029a9befda769ceaa07359 |


(source sha256 07e909a16643d5bdb1d9a10cbf0029ed0901ab479b754fb9f07e0dde2a3f1308)

# Score: 68.33 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -39.72 | 0.340% | 0.316% | yes | 2423 |
| UMIA | -29.05 | 0.943% | 0.403% | yes | 1969 |
| wOCT | 146.61 | 0.968% | 0.606% | yes | 475 |
| FOLD | 180.91 | 0.981% | 0.611% | yes | 941 |
| BALANCE | 82.91 | 0.804% | 0.449% | yes | 3788 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 4616 | 0.477 | 3000 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 4695 | 0.266 | 3000 | True | True | 42373 | 11.998012 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4185 | 0.234 | 3000 | True | True | 31633 | 12.312429 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4679 | 0.178 | 3000 | True | True | 42301 | 10.671312 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4627 | 0.159 | 35000 | True | True | 41617 | 2.436634 | 0x68d32dc3474fd3ac48d204108ca00232ae7592cf |
| 5244 | 0.155 | 3000 | True | True | 55777 | 2.901746 | 0xb10add86b25eedc751da183716c415783d40d638 |
| 4170 | 0.148 | 3000 | True | True | 31465 | 9.065469 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 2542 | 0.131 | 3000 | True | True | 10609 | 10.894862 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 2297 | 0.119 | 3000 | True | True | 8881 | 10.940162 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 62 | 0.106 | 3000 | True | True | 457 | 1.406352 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 5752 | 0.081 | 3000 | True | True | 80737 | 12.517856 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 63 | 0.074 | 3000 | True | True | 457 | 0.995856 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 2862 | 0.072 | 3000 | True | True | 11473 | 2.522319 | 0x3980daa7eaad0b7e0c53cfc5c2760037270da54d |
| 4576 | 0.065 | 3000 | True | True | 41341 | 0.574665 | 0x00000027f490acee7f11ab5fdd47209d6422c5a7 |
| 2779 | 0.063 | 3000 | True | True | 11257 | 2.506338 | 0x13ab6ca8dfbae565c3496e865fa76e560c43cece |
| 23 | 0.063 | 3000 | True | True | 289 | 0.308233 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 2822 | 0.062 | 3000 | True | True | 11353 | 2.026287 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4619 | 0.062 | 3000 | True | True | 41569 | 0.709311 | 0xaa1862ac65d2941b1254508eee8f1765dbb58b50 |
| 52 | 0.061 | 3000 | True | True | 409 | 0.716244 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 4180 | 0.06 | 3000 | True | True | 31537 | 2.128797 | 0xa60ded4c899e7560dc4ca56b57fbab25c90addeb |
| 5249 | 0.057 | 3000 | True | True | 55801 | 1.153766 | 0xa4f2bb39f9cb852a75a03c6523a7af7df08d613b |
| 4620 | 0.053 | 3000 | True | True | 41569 | 0.61028 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 5239 | 0.052 | 3000 | True | True | 55645 | 1.159093 | 0x0fe6d6443e7136fcab5d8be304fa80c45ee9f2eb |
| 5750 | 0.051 | 3000 | True | True | 80557 | 4.479541 | 0xc28d7505407f1076ba30e983cc5b6c836c6bbd63 |
| 841 | 0.048 | 3000 | True | True | 1681 | 1.015983 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 5851 | 0.047 | 3000 | True | True | 83917 | 6.276731 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 2889 | 0.047 | 3000 | True | True | 11629 | 1.511749 | 0xb3588dd7ae2fba1158b5d511093eecf12ab17d2a |
| 60 | 0.046 | 3000 | True | True | 421 | 0.53908 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 776 | 0.046 | 3000 | True | True | 1621 | 1.229403 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 2660 | 0.713 | 35000 | True | True | 3045 | 9770.255419 | 0xf45c052d807ccd88f6957b1b28bb7fb14f9ec259 |
| 1759 | 0.631 | 3000 | True | True | 977 | 21152.329122 | 0xdf69482b91bd9d50211d5155e097cc1aebf2021a |
| 664 | 0.548 | 3000 | True | True | 235 | 9081.695926 | 0x10c921d0d3c0cfb2c8d6631005fc3846126cff04 |
| 2997 | 0.406 | 35000 | True | True | 5059 | 5396.86476 | 0x6aea17b3257ac7758bb51d9feba51722a28ca818 |
| 1557 | 0.362 | 3000 | True | True | 731 | 7974.413452 | 0x4381045063b19a615a272733fa6b5f169b622646 |
| 7009 | 0.337 | 35000 | True | True | 64251 | 8523.157722 | 0xc2a78a603eae5778cecbffeddaa96daaf3e0dca5 |
| 721 | 0.331 | 35000 | True | True | 253 | 4263.544301 | 0x85eb39c6fbf1a3f73d46e523fc5e6fb987f93d79 |
| 674 | 0.33 | 35000 | True | True | 237 | 9228.130547 | 0xf76b17ce8ff08f96ad7bb785d4ed898d5d5014ef |
| 2655 | 0.325 | 35000 | True | True | 3029 | 4044.225521 | 0xaf5a8ac0cf188de4801d1578a1c8b1e74fb8c48f |
| 1239 | 0.319 | 3000 | True | True | 481 | 6993.903927 | 0x6085932878d587332419ac976fc13d98eba6fdab |
| 2664 | 0.312 | 35000 | True | True | 3053 | 4828.221732 | 0x4337013ef5cd421cef649fc58c1b0defd37bbeb1 |
| 4052 | 0.307 | 3000 | True | True | 22683 | 11934.648183 | 0xff0d50aa955729909463c8a321fe8b88739a7610 |
| 2358 | 0.298 | 3000 | True | True | 1953 | 19693.289883 | 0x745652507d9632b41402b83e6616defb71f00615 |
| 2998 | 0.295 | 35000 | True | True | 5067 | 4297.002887 | 0x4337009be43c7ecc9bfbde0f1780553aa065187e |
| 2186 | 0.293 | 3000 | True | True | 1699 | 9649.839863 | 0x4ac4a33101abb2aa21167de2b881429b915818a3 |
| 1246 | 0.292 | 3000 | True | True | 485 | 6244.449724 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 2648 | 0.277 | 3000 | True | True | 2987 | 2665.058634 | 0xaf5a8ac0cf188de4801d1578a1c8b1e74fb8c48f |
| 1736 | 0.268 | 3000 | True | True | 921 | 9215.231711 | 0x87edc5258c6436e239ad851d05c52802ea27c19e |
| 2181 | 0.266 | 35000 | True | True | 1695 | 7480.132914 | 0x6b12d1647c7f42be0217bcd52fb214615a8dd5b9 |
| 3815 | 0.264 | 3000 | True | True | 16301 | 6170.510709 | 0xf664d7b5f23755c74606d4b4ecfc2dd8aa2926a4 |
| 1683 | 0.263 | 35000 | True | True | 861 | 4727.665214 | 0xd5afbbb5cd64865a22da2c6c308e8ea4de09d6ab |
| 2768 | 0.259 | 35000 | True | True | 3491 | 8309.368627 | 0x21412bb5fe7d2bd77df39820cf80f752eab0eb88 |
| 2979 | 0.256 | 35000 | True | True | 4915 | 4867.438478 | 0x43370146366cfea21302962ae3a558d72bbcc487 |
| 3349 | 0.254 | 3000 | True | True | 9987 | 3555.692709 | 0x4337003fcd2f56de3977ccb806383e9161628d0e |
| 2775 | 0.244 | 35000 | True | True | 3603 | 4028.216024 | 0xb01caea8c6c47bbf4f4b4c5080ca642043359c2e |
| 1684 | 0.241 | 35000 | True | True | 861 | 4914.552269 | 0x8b8189e29b2614c8985758171ee0e9fad69a5d5b |
| 7011 | 0.235 | 35000 | True | True | 64255 | 8438.436699 | 0xc2a78a603eae5778cecbffeddaa96daaf3e0dca5 |
| 3091 | 0.231 | 3000 | True | True | 5665 | 9000.0 | 0x1278c1e48e3c9548a5d9f2b16dc27ed311b0697c |
| 3347 | 0.228 | 3000 | True | True | 9897 | 6619.964289 | 0x11dd408954faf2b78611de3e2b5f1d19901d54f0 |
| 678 | 0.221 | 3000 | True | True | 237 | 3299.109049 | 0x3547325936551a0870b1895c44a1129c937dba29 |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 782 | 1.413 | 3000 | True | True | 3385 | 7.010062 | 0x606eed5a3e247fd641711e8c8e9094925ff7c090 |
| 1828 | 1.171 | 35000 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 442 | 0.913 | 3000 | True | True | 2917 | 1.98 | 0x02a3ac79f64217e4e466eb19217fefb1ded59dd8 |
| 399 | 0.889 | 3000 | True | True | 2833 | 2.475 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 1232 | 0.777 | 3000 | True | True | 4321 | 1.829329 | 0x30a6e2e37453903c76dfaef6ebfc704176242471 |
| 2309 | 0.758 | 35000 | True | True | 24205 | 2.45467 | 0x625778e399125ceb8687343dc65a33afc23bbbbb |
| 385 | 0.755 | 3000 | True | True | 2809 | 2.764544 | 0x0d0f340682fe8ae41e231c4e6f2a1c49343e8cc1 |
| 2131 | 0.616 | 35000 | True | True | 15229 | 1.995 | 0x625778e399125ceb8687343dc65a33afc23bbbbb |
| 1026 | 0.613 | 35000 | True | True | 3841 | 1.983 | 0x4c69791cbd16204925b13ccdd6514f82cc1af509 |
| 2133 | 0.613 | 35000 | True | True | 15265 | 4.95 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 1822 | 0.612 | 35000 | True | True | 9445 | 1.98 | 0x3c3720f397270226f6b12aca1103913665f03e13 |
| 1280 | 0.603 | 3000 | True | True | 4489 | 2.081479 | 0xe277c5d08c712708c28c3266b7278027acb6634c |
| 444 | 0.52 | 35000 | True | True | 2917 | 4.95 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 790 | 0.488 | 3000 | True | True | 3397 | 5.212236 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 2705 | 0.478 | 35000 | True | True | 59125 | 2.0 | 0xbbdfa1394dbb373c60ee2cee23c894a0574b3e36 |
| 779 | 0.432 | 3000 | True | True | 3385 | 1.075901 | 0x3aff89488542a1b3301a88017f8b6d1a472abd2e |
| 1777 | 0.425 | 35000 | True | True | 8521 | 1.586 | 0x829f1d8c6ed6959aca4b1f393737bbeee723025c |
| 1074 | 0.422 | 3000 | True | True | 3925 | 2.475 | 0x0a658b6e06601cfe543686b9dd3e50cc9b18d69b |
| 157 | 0.416 | 3000 | True | True | 2089 | 2.336543 | 0x31a2e5cf07857a233492385acfd7b9863182f395 |
| 767 | 0.404 | 3000 | True | True | 3373 | 0.993395 | 0x1a62abad3d03c8f7e986062844f78ad61377731d |
| 1834 | 0.361 | 3000 | True | True | 9817 | 2.97 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 1179 | 0.361 | 35000 | True | True | 4201 | 1.168555 | 0xe4f3c2e834de80ecf959a5ed19685c381c47b89f |
| 2005 | 0.36 | 3000 | True | True | 12109 | 0.781131 | 0x11e8c97b1cfaa0b633803a503cdd034a6a970693 |
| 1643 | 0.33 | 3000 | True | True | 7285 | 0.716686 | 0xd5b7c7969eabaf5f10ebe440b7e89dd16fa51ea8 |
| 1572 | 0.315 | 35000 | True | True | 6601 | 2.768474 | 0x3aaed9a23613eefc57d9d7a88b7ce9a19cfd6b15 |
| 2314 | 0.314 | 35000 | True | True | 24337 | 2.194216 | 0x20e9e05130f258663982d086e7825ec926db36ed |
| 2255 | 0.307 | 3000 | True | True | 18829 | 5.0 | 0x7f9d01fde77f0775244402587bdfa3ef2b550da8 |
| 1029 | 0.306 | 35000 | True | True | 3841 | 0.99 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 405 | 0.296 | 35000 | True | True | 2833 | 0.99 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 1833 | 0.287 | 3000 | True | True | 9805 | 1.07976 | 0xe56c99cb1c72f3605ea65ca3a1fbc093d6bd7f96 |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 6998 | 0.699 | 35000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 6967 | 0.693 | 35000 | True | True | 7885 | 10.451049 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 8927 | 0.663 | 35000 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 7017 | 0.635 | 3000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 11967 | 0.598 | 3000 | True | True | 66829 | 8.80181 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 11973 | 0.584 | 3000 | True | True | 66889 | 6.593882 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 3719 | 0.567 | 3000 | True | True | 1981 | 7.229903 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 3607 | 0.518 | 3000 | True | True | 1945 | 5.236521 | 0xd60d9a56f827e62d2278c45d5387dce60b8c5464 |
| 4917 | 0.514 | 3000 | True | True | 2545 | 5.188288 | 0x5c096ef846447cb935c5d247e4ab2a867ecc33a9 |
| 6903 | 0.5 | 3000 | True | True | 7513 | 5.05278 | 0xf47a4719986c175be9b0671385c728d26e7cf67e |
| 8860 | 0.494 | 3000 | True | True | 25189 | 4.994526 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 3013 | 0.463 | 3000 | True | True | 1825 | 5.140927 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 7070 | 0.461 | 3000 | True | True | 8341 | 5.188587 | 0x7623ffbce77efd9d66ca13835dbeefea2379b195 |
| 9897 | 0.446 | 3000 | True | True | 29305 | 7.055935 | 0x43370250bfc02c7f085cb105558da41e9cdb2d79 |
| 11979 | 0.446 | 3000 | True | True | 66937 | 6.612041 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 6102 | 0.419 | 35000 | True | True | 4525 | 6.313299 | 0x9cd7bf58b036d7bc4be6e8b06ab1ed5e399db1f0 |
| 5083 | 0.362 | 35000 | True | True | 2665 | 6.954526 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 13041 | 0.359 | 3000 | True | True | 81685 | 7.03 | 0x84e5903bc51928de36397d73d36141e6e6ede1a8 |
| 11536 | 0.352 | 35000 | True | True | 61597 | 7.739517 | 0xe79502e6a2c36b3e907a088a0f3d50c4279c1d66 |
| 1433 | 0.349 | 3000 | True | True | 829 | 4.348575 | 0xd057527ef20a2a4dc5c9618287ef875d7672be8f |
| 7029 | 0.34 | 3000 | True | True | 8137 | 4.488417 | 0xffa3f4daf2f4699653f086553df9052689bbe480 |
| 12238 | 0.338 | 3000 | True | True | 68761 | 9.356367 | 0x4337026d731283f9917fa3c9194d74809bfbec26 |
| 4575 | 0.336 | 35000 | True | True | 2329 | 5.071974 | 0x433702948d7be4201a2bcee6c349ad807c547a5d |
| 7249 | 0.33 | 35000 | True | True | 9589 | 6.507612 | 0x783bab630aa288b706b5b9805e1fba2b1d700137 |
| 6242 | 0.328 | 35000 | True | True | 4909 | 4.95 | 0x4e0e372160ad718658ddeceda18fa5a26ecbce70 |
| 6556 | 0.326 | 35000 | True | True | 6625 | 4.914844 | 0x43370146366cfea21302962ae3a558d72bbcc487 |
| 854 | 0.317 | 3000 | True | True | 457 | 3.205883 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 6255 | 0.31 | 35000 | True | True | 4981 | 7.149243 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 9003 | 0.309 | 3000 | True | True | 25741 | 3.546246 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 6968 | 0.299 | 35000 | True | True | 7885 | 4.513848 | 0x4e4bd74115cb7151cd198e9d6f8e7daf75e6f85b |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 1862 | 1.098 | 3000 | True | True | 13609 | 2.0335 | 0x55e1d60c15174e9e06d7e125169933feace1de46 |
| 1160 | 0.921 | 3000 | True | True | 2173 | 2.46051 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 33 | 0.895 | 35000 | True | True | 37 | 0.943202 | 0x9ed82bd42e7f0a2b5b0899e4cfdf34fa0f834592 |
| 2485 | 0.805 | 3000 | True | True | 41989 | 1.334346 | 0x4337007ab182ebe9cdb0bc4b96734c32176d44cc |
| 691 | 0.795 | 3000 | True | True | 877 | 1.371491 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 1304 | 0.643 | 35000 | True | True | 3049 | 1.163127 | 0x979eb11ede1d538f7973415908fb8bab91c3ec98 |
| 847 | 0.631 | 35000 | True | True | 1141 | 0.664654 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 1734 | 0.563 | 35000 | True | True | 8521 | 0.950117 | 0x5320bedc1980f5b56d6bdea71a450a287493142f |
| 1605 | 0.54 | 35000 | True | True | 6025 | 1.380968 | 0x82dcba7a8bf3aa462040038ecb3d5d90901676e8 |
| 1148 | 0.538 | 3000 | True | True | 2125 | 0.792903 | 0xaa474c639cfcc22baf602f31c3ce1f13702a87b4 |
| 1146 | 0.503 | 3000 | True | True | 2125 | 0.473198 | 0x0f053e31010fd346f3f7c59d71a19566b41cabd4 |
| 2359 | 0.496 | 3000 | True | True | 33397 | 0.35045 | 0xace000003c87f110c071353da69c7a7a8646d54c |
| 1827 | 0.495 | 3000 | True | True | 12949 | 2.497647 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 32 | 0.443 | 35000 | True | True | 37 | 0.466615 | 0x595caa1ce7d8cb5df54c017d07d86ed0e24a3b2c |
| 1387 | 0.422 | 35000 | True | True | 3457 | 0.567477 | 0x5d48658222669034a6ae68ea249e983171e9afeb |
| 2249 | 0.42 | 35000 | True | True | 28117 | 0.627064 | 0x731471a0cbdd906bff9bf7432ec1485ac69d112a |
| 2250 | 0.41 | 3000 | True | True | 28189 | 1.243729 | 0x4337019d937ebcbd73dd750072d86c1ce664b350 |
| 2146 | 0.407 | 3000 | True | True | 22333 | 0.287547 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1732 | 0.376 | 35000 | True | True | 8485 | 0.396004 | 0xabb2acd3be814a80e502575d6c1dc5f789e9cd10 |
| 335 | 0.367 | 3000 | True | True | 433 | 0.565663 | 0x7202932b3be70edf0657d5bada261d610e0d7db9 |
| 1969 | 0.361 | 3000 | True | True | 17785 | 4.224773 | 0xefc55e6b1352583e4bc07fc692a9898a557ab8ba |
| 2446 | 0.338 | 35000 | True | True | 38341 | 0.495 | 0x29db5a11f9e18f5543ce0b04181e6b96be192478 |
| 22 | 0.338 | 3000 | True | True | 25 | 0.843429 | 0x8369491cf9c5050418f931d5d0eb9c1ed8864edc |
| 2409 | 0.327 | 35000 | True | True | 37765 | 0.567376 | 0x4fb79d3c8f6f3a383e35462714408144fad57f89 |
| 565 | 0.307 | 3000 | True | True | 709 | 0.642849 | 0x0fe4429b79d26035b1029a9befda769ceaa07359 |
| 1312 | 0.306 | 35000 | True | True | 3097 | 0.322794 | 0xb5b87fc92e35d8bd32541363ad0f0e1f829fa89c |
| 1101 | 0.301 | 3000 | True | True | 1789 | 0.843374 | 0x0cf9bdccc7e8370ae4d5f6f4e8de7b62983a35be |
| 2687 | 0.299 | 3000 | True | True | 55297 | 0.465471 | 0xb00b06073d459a5c0c9d6040b2a0e665642faced |
| 1705 | 0.295 | 3000 | True | True | 7801 | 0.486782 | 0xe469ee44d92bb173b7edc576ebb09da55dbfe32e |
| 2142 | 0.286 | 3000 | True | True | 22297 | 0.20212 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |


(source sha256 a5da92c9bb27206a63b34c02e013ceb62a4a43ecf14767cc6c526aee891da97e)

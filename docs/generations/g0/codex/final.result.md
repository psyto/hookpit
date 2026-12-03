# Score: -98.56 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -70.49 | 0.846% | 0.829% | yes | 2308 |
| UMIA | -173.51 | 0.889% | 0.737% | yes | 1831 |
| wOCT | -121.45 | 0.850% | 0.731% | yes | 294 |
| FOLD | -27.91 | 0.737% | 0.623% | yes | 683 |
| BALANCE | -99.43 | 0.861% | 0.810% | yes | 5329 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 30 | 9.406 | 3000 | True | True | 385 | 71.545326 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 27 | 7.643 | 3000 | True | True | 349 | 37.584601 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 29 | 6.912 | 3000 | True | True | 373 | 36.83181 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 4640 | 4.622 | 8500 | True | True | 41653 | 54.351762 | 0x9194bdacc89dccc3df5c27834b50f684a93ee730 |
| 4644 | 1.262 | 8500 | True | True | 41689 | 52.736183 | 0x9194bdacc89dccc3df5c27834b50f684a93ee730 |
| 4616 | 0.418 | 8500 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 4627 | 0.295 | 8500 | True | True | 41617 | 2.436634 | 0x68d32dc3474fd3ac48d204108ca00232ae7592cf |
| 1236 | 0.283 | 8500 | True | True | 2041 | 7.579303 | 0x333c92538e7f47d17c79e5975d4e40e901427558 |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 1851 | 0.169 | 8500 | True | True | 3541 | 4.336921 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 4002 | 0.164 | 8500 | True | True | 29293 | 13.130826 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4639 | 0.151 | 8500 | True | True | 41641 | 1.300214 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 1345 | 0.131 | 8500 | True | True | 2281 | 3.992269 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 4695 | 0.128 | 8500 | True | True | 42373 | 11.998012 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 5269 | 0.126 | 8500 | True | True | 55861 | 6.828669 | 0xec9513dff3fd1eefa0a73962093cb658725413f4 |
| 1667 | 0.123 | 8500 | True | True | 3013 | 7.049023 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 5244 | 0.122 | 8500 | True | True | 55777 | 2.901746 | 0xb10add86b25eedc751da183716c415783d40d638 |
| 1848 | 0.122 | 8500 | True | True | 3517 | 2.828583 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 5254 | 0.119 | 8500 | True | True | 55801 | 4.176922 | 0x8ef64bb5853b67c2932424927f7a689fdb748871 |
| 1877 | 0.116 | 8500 | True | True | 3625 | 3.410309 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 5246 | 0.116 | 8500 | True | True | 55777 | 3.001653 | 0x43ca2ec8bbc84debe2623916a1339255bd10dfd8 |
| 5252 | 0.113 | 8500 | True | True | 55801 | 3.420465 | 0xe842bfa7f5b4ff3a1d3b0dda780e49294f1bbb65 |
| 62 | 0.106 | 3000 | True | True | 457 | 1.406352 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 31 | 0.103 | 3000 | True | True | 385 | 1.125989 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 1279 | 0.094 | 8500 | True | True | 2161 | 3.041867 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 5277 | 0.094 | 8500 | True | True | 55945 | 8.299915 | 0xc44d3e19fc43a4ab50c80e3aca0d3e9167d6c67b |
| 4185 | 0.092 | 8500 | True | True | 31633 | 12.312429 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1615 | 0.088 | 8500 | True | True | 2833 | 2.920085 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 1620 | 0.084 | 8500 | True | True | 2857 | 2.91456 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 1320 | 0.083 | 8500 | True | True | 2245 | 2.074868 | 0xc0ffeebabe5d496b2dde509f9fa189c25cf29671 |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 550 | 9.225 | 3000 | True | True | 189 | 76854.676683 | 0x81adf99fcc6073157008e25010967d307875c13c |
| 1350 | 3.507 | 8500 | True | True | 561 | 30976.803681 | 0x10c921d0d3c0cfb2c8d6631005fc3846126cff04 |
| 2317 | 2.634 | 3000 | True | True | 1895 | 25123.04043 | 0x8797a47a9200b52ee90b4c5b5fa5a0ded56dd5f5 |
| 851 | 2.413 | 3000 | True | True | 303 | 20101.22181 | 0x58e327d64fc77fa36f698989623c3e4f058c8a89 |
| 7037 | 1.879 | 8500 | True | True | 65075 | 21578.317933 | 0xb235b9bd19b929d881c1d3fda561eeeb140469c8 |
| 5585 | 1.464 | 8500 | True | True | 45133 | 49937.505908 | 0x43370277ecaab8cb1f98622138efc679f9ac3063 |
| 454 | 1.414 | 3000 | True | True | 135 | 11778.466443 | 0x9c58d138adf9cb3d048d96b102c6ab4fb1b98594 |
| 977 | 1.411 | 3000 | True | True | 349 | 11756.810999 | 0x433700890211c1c776c391d414cffd38efdd1811 |
| 2782 | 1.321 | 8500 | True | True | 3635 | 22476.304443 | 0x4ac4a33101abb2aa21167de2b881429b915818a3 |
| 1028 | 1.237 | 3000 | True | True | 363 | 10309.31358 | 0x24b1edfd5fe28e4a50b0d0bc248d1d84fd91d62a |
| 904 | 1.235 | 3000 | True | True | 323 | 10287.531302 | 0x2352a1fca90182509dca9c12b2cad582a38e8b82 |
| 1040 | 1.225 | 3000 | True | True | 365 | 10206.243884 | 0x0b77624b9f30474aa26a6ac81007941b491df837 |
| 966 | 1.224 | 3000 | True | True | 345 | 10199.189953 | 0xa9da13717df802a33e1973a204882fabd00a25f0 |
| 863 | 1.201 | 3000 | True | True | 305 | 10005.036935 | 0x0de5126791aec56b82a5307fa2af7ec0f7ad920a |
| 427 | 1.188 | 3000 | True | True | 125 | 9900.0 | 0x9315ecf9fc0e52388c7b6d7badd7041c346fbcc6 |
| 917 | 1.174 | 3000 | True | True | 327 | 9782.110177 | 0x8d10551fbb0da1eadf34b25210fe75f278fa9321 |
| 2286 | 1.152 | 3000 | True | True | 1855 | 9593.787328 | 0x607aaebece105255be33c4b5f1f696f3a1776d29 |
| 2083 | 1.14 | 8500 | True | True | 1595 | 10072.921465 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 734 | 1.137 | 3000 | True | True | 255 | 9474.99958 | 0x80838e4274c07c9c68a9e652cb9e1778c3094ad5 |
| 1404 | 1.126 | 8500 | True | True | 613 | 9949.264576 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 892 | 1.104 | 3000 | True | True | 315 | 9201.588306 | 0x3f9d71a1c67964b3f587812044ca89ede93ef979 |
| 3075 | 1.071 | 8500 | True | True | 5415 | 28500.0 | 0x048ef1062cbb39b338ac2685da72adf104b4cef5 |
| 2340 | 1.07 | 3000 | True | True | 1917 | 11809.427146 | 0x925c4adc5a23375f96a669e901b19c916f3934ac |
| 1009 | 1.047 | 3000 | True | True | 355 | 8726.052357 | 0xff58b64e0f09ac6f13d7a197c074865b6cf1a3c8 |
| 1102 | 1.045 | 3000 | True | True | 381 | 9732.138811 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 2070 | 1.042 | 8500 | True | True | 1577 | 9201.639209 | 0xcc4bc7882d5ec4a3716e589ab3d816b61ae47a1a |
| 2660 | 1.033 | 8500 | True | True | 3045 | 9770.255419 | 0xf45c052d807ccd88f6957b1b28bb7fb14f9ec259 |
| 872 | 1.03 | 3000 | True | True | 309 | 8580.51813 | 0x8ff60b1608a59814aa977ada1ef7460c7b33ff8b |
| 2331 | 1.025 | 3000 | True | True | 1909 | 12651.550813 | 0x9b35c3602c664773b99f0e2c1639ebe659be788a |
| 582 | 0.964 | 3000 | True | True | 201 | 9992.70932 | 0x1cd9d560440aab96f7b0a007ced7c2191cac5baf |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 478 | 4.591 | 3000 | True | True | 2965 | 10.9199 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 561 | 4.046 | 3000 | True | True | 3073 | 8.774945 | 0x5d1289739c57603e62f47b8c8dcc0f5791aacf79 |
| 684 | 3.949 | 3000 | True | True | 3241 | 8.563653 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1865 | 3.554 | 8500 | True | True | 10321 | 8.17163 | 0x8d73a36d78e2ae4a437053c9ce3be70d483ab74d |
| 680 | 3.027 | 3000 | True | True | 3229 | 6.565203 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 8 | 2.732 | 3000 | True | True | 181 | 7.944254 | 0xc912027e7143b98ae64aedaa8f60cecb641bc247 |
| 704 | 2.701 | 3000 | True | True | 3265 | 6.39565 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 1112 | 2.666 | 3000 | True | True | 4021 | 5.975253 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 2168 | 2.615 | 8500 | True | True | 16177 | 6.012688 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 203 | 2.61 | 3000 | True | True | 2209 | 5.661038 | 0x0d0f340682fe8ae41e231c4e6f2a1c49343e8cc1 |
| 368 | 2.584 | 8500 | True | True | 2785 | 5.94 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 765 | 2.334 | 3000 | True | True | 3373 | 5.061066 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 1146 | 2.31 | 3000 | True | True | 4093 | 5.009387 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 97 | 2.283 | 3000 | True | True | 1873 | 4.95 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 554 | 2.211 | 3000 | True | True | 3061 | 4.794614 | 0x094b46a4fa3efe55e825fca8404ab100b830bee8 |
| 334 | 2.153 | 8500 | True | True | 2677 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 326 | 2.153 | 8500 | True | True | 2653 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 1163 | 1.896 | 8500 | True | True | 4153 | 4.682426 | 0x4b41b29e70e1eae063b977616f3131baae4bd4b8 |
| 24 | 1.857 | 8500 | True | True | 1405 | 4.27 | 0x185196c8c5dd5729f22315203e09e33c3f7d7680 |
| 729 | 1.75 | 3000 | True | True | 3301 | 3.894484 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 26 | 1.74 | 8500 | True | True | 1441 | 4.0 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 1091 | 1.736 | 8500 | True | True | 3961 | 3.990564 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 1133 | 1.727 | 3000 | True | True | 4069 | 3.74504 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 36 | 1.722 | 8500 | True | True | 1573 | 3.96 | 0xd9e391abe558d10f7b9e5b99f3dd61cc37921782 |
| 2307 | 1.694 | 8500 | True | True | 24145 | 3.895107 | 0x4b0aba5b8501f215c2c13cc7ce4ef857d5a4f67c |
| 1057 | 1.668 | 8500 | True | True | 3889 | 4.9575 | 0xeb4a482c136c55ba8ee7731bcbb68956560838d2 |
| 1828 | 1.648 | 8500 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 1103 | 1.64 | 3000 | True | True | 3997 | 3.819879 | 0x804dbce1520894b4c5b4f9c922a90cf3d946c9ee |
| 2249 | 1.603 | 8500 | True | True | 18433 | 3.9501 | 0xb5e6ed0948a8ee09feca51f63cb733252b5040a9 |
| 744 | 1.575 | 3000 | True | True | 3337 | 3.843811 | 0x7dd75f3c7016dd27aeeb29470ae997e8e60f6734 |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 840 | 2.641 | 3000 | True | True | 457 | 26.680312 | 0xbeea3fc7f306cbba9b292f247455b92ad66b3500 |
| 2362 | 2.463 | 3000 | True | True | 1525 | 24.883922 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 720 | 1.585 | 3000 | True | True | 397 | 16.01302 | 0x36a234967caee8b1299dc5df406f427c79ac515b |
| 6561 | 1.539 | 8500 | True | True | 6661 | 16.511213 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 593 | 1.466 | 3000 | True | True | 361 | 14.812607 | 0x1bbef4931ad2b59e9bcbd217aa3d1ce2745b91e0 |
| 1937 | 1.129 | 3000 | True | True | 1201 | 11.402863 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 6998 | 1.043 | 3000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 866 | 1.038 | 3000 | True | True | 469 | 10.488839 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 2802 | 1.018 | 3000 | True | True | 1741 | 10.280859 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 1247 | 0.98 | 3000 | True | True | 661 | 9.9 | 0x592065d6f0e076a7ed1878be458e6f1e4f643d9c |
| 915 | 0.98 | 3000 | True | True | 517 | 9.9 | 0x9fbd096ab9dddee2a2a858fcb9187637c234dacd |
| 1015 | 0.968 | 3000 | True | True | 541 | 9.78008 | 0x000461a73d3985eef4923655782aa5d0de75c111 |
| 8927 | 0.934 | 8500 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 8845 | 0.924 | 8500 | True | True | 25165 | 9.9 | 0x4959e556a1be6bba4c89deea1bb49140e5ca7d29 |
| 3473 | 0.912 | 3000 | True | True | 1933 | 9.215345 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 5894 | 0.903 | 3000 | True | True | 3841 | 11.599445 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 2569 | 0.896 | 3000 | True | True | 1621 | 9.048822 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4063 | 0.885 | 3000 | True | True | 2101 | 8.944929 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 4378 | 0.885 | 3000 | True | True | 2221 | 8.940238 | 0xf4dd3ab2d2de6f9dae3805d4563d0ecbd66eb9c3 |
| 4597 | 0.814 | 3000 | True | True | 2353 | 8.224284 | 0x492d255234c83f2ddc5aa904d8a9db6743e9f046 |
| 733 | 0.738 | 3000 | True | True | 421 | 7.453297 | 0x40e56fa7759c1bdc67764fcd76c8ee7bc9486c08 |
| 8083 | 0.726 | 8500 | True | True | 17065 | 9.408467 | 0x433702256b464248dcbe403c1334757be4ed9f26 |
| 3604 | 0.708 | 3000 | True | True | 1945 | 7.147942 | 0x43370402cbeba6ab53fbc8a52894537024a39269 |
| 2953 | 0.683 | 3000 | True | True | 1801 | 13.871808 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 907 | 0.682 | 3000 | True | True | 481 | 6.891466 | 0x0c8ff509c6c31abd9b768993308225df7f4fc8c7 |
| 7017 | 0.635 | 3000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 6102 | 0.625 | 3000 | True | True | 4525 | 6.313299 | 0x9cd7bf58b036d7bc4be6e8b06ab1ed5e399db1f0 |
| 12104 | 0.605 | 8500 | True | True | 67657 | 14.609175 | 0x0bf5ee128d559eef716172a2e535a700129d278f |
| 5083 | 0.589 | 3000 | True | True | 2665 | 6.954526 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 5516 | 0.588 | 3000 | True | True | 3157 | 6.303839 | 0x9a14bac8263b3493ef32b029edfa8c65cb6d7bc0 |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 368 | 5.074 | 8500 | True | True | 481 | 3.797503 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 238 | 4.052 | 3000 | True | True | 301 | 2.97 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 432 | 3.819 | 8500 | True | True | 541 | 2.858291 | 0xb2648dbb919249ba99564d660a5eef4a3aae2845 |
| 1010 | 2.866 | 8500 | True | True | 1453 | 2.144921 | 0x84529b584a6b959fc3288b070cf6996b3fc78ec6 |
| 270 | 2.863 | 3000 | True | True | 337 | 2.021723 | 0x12ceae28a372231f8bf3cace2d5eea3923481487 |
| 519 | 2.784 | 3000 | True | True | 649 | 2.295272 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 196 | 2.634 | 3000 | True | True | 253 | 1.85954 | 0xbdfc22de1c7307c691a59a4e605029740bfe37d3 |
| 310 | 2.62 | 3000 | True | True | 397 | 1.849479 | 0x04a9379a9452b9f79b0b4a37798576c5279db9d7 |
| 497 | 2.401 | 3000 | True | True | 613 | 2.881873 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 120 | 2.123 | 3000 | True | True | 157 | 1.498574 | 0x741ce0f1170722e4e2a94bc5332ae6d709f3c4c1 |
| 116 | 1.991 | 3000 | True | True | 145 | 1.405737 | 0x45db9d3457c2cb05c4bfc7334a33cee6e19d508f |
| 480 | 1.985 | 3000 | True | True | 601 | 1.401522 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 264 | 1.881 | 3000 | True | True | 325 | 1.327978 | 0xbdfc22de1c7307c691a59a4e605029740bfe37d3 |
| 405 | 1.725 | 8500 | True | True | 517 | 1.290877 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 323 | 1.599 | 3000 | True | True | 409 | 1.367954 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 763 | 1.582 | 3000 | True | True | 973 | 1.793128 | 0x297acf78b7fa38832ee65831a502db71ad7e7dac |
| 103 | 1.532 | 3000 | True | True | 133 | 1.081549 | 0x05ec1101936a5f097c512af8d7bf08c8a9850000 |
| 1048 | 1.375 | 8500 | True | True | 1585 | 1.473041 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 369 | 1.344 | 8500 | True | True | 481 | 1.005881 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 33 | 1.336 | 3000 | True | True | 37 | 0.943202 | 0x9ed82bd42e7f0a2b5b0899e4cfdf34fa0f834592 |
| 370 | 1.323 | 8500 | True | True | 481 | 0.990121 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 938 | 1.323 | 8500 | True | True | 1261 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 913 | 1.323 | 8500 | True | True | 1225 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 1320 | 1.245 | 8500 | True | True | 3205 | 1.387806 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 121 | 1.237 | 3000 | True | True | 157 | 1.73694 | 0x84529b584a6b959fc3288b070cf6996b3fc78ec6 |
| 484 | 1.187 | 3000 | True | True | 601 | 0.837729 | 0x233afd107d3f1fb673ab9cb41ae4c6551a9d3b68 |
| 128 | 1.173 | 3000 | True | True | 169 | 1.175069 | 0x4a58a63efddc53cc05dfc9a74d7a2c4e0694cd10 |
| 921 | 1.163 | 8500 | True | True | 1225 | 0.870682 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 127 | 1.154 | 3000 | True | True | 169 | 0.814997 | 0xbaa84fcc0268543bdd95112f7f1090068f3c3399 |
| 234 | 1.141 | 3000 | True | True | 301 | 0.805486 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |


(source sha256 b1d27b3db4cb347c36b89f32307ae90a4b82501709cdb88f6d04a33279602e81)

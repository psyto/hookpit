# Score: -137.01 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -200.64 | 0.439% | 0.402% | yes | 1252 |
| UMIA | -214.92 | 0.740% | 0.465% | yes | 1474 |
| wOCT | -119.48 | 0.725% | 0.651% | yes | 263 |
| FOLD | -14.30 | 0.797% | 0.695% | yes | 596 |
| BALANCE | -135.75 | 0.743% | 0.517% | yes | 4712 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 1216 | 62.062 | 3000 | True | True | 2005 | 377.398054 | 0x3980daa7eaad0b7e0c53cfc5c2760037270da54d |
| 13 | 38.613 | 3000 | True | True | 217 | 189.880033 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 26 | 15.764 | 3000 | True | True | 325 | 77.521064 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 30 | 9.406 | 3000 | True | True | 385 | 71.545326 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 27 | 7.643 | 3000 | True | True | 349 | 37.584601 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 29 | 6.912 | 3000 | True | True | 373 | 36.83181 | 0x943dea1f105e0d09e200b4df25226084243734f7 |
| 4640 | 5.021 | 5000 | True | True | 41653 | 54.351762 | 0x9194bdacc89dccc3df5c27834b50f684a93ee730 |
| 102 | 2.124 | 3000 | True | True | 505 | 72.869826 | 0xb5b5c6612de0abb4a4fdcb71fdc3523bfe5c90cd |
| 4644 | 1.649 | 5000 | True | True | 41689 | 52.736183 | 0x9194bdacc89dccc3df5c27834b50f684a93ee730 |
| 4616 | 0.456 | 5000 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 1236 | 0.37 | 3000 | True | True | 2041 | 7.579303 | 0x333c92538e7f47d17c79e5975d4e40e901427558 |
| 4002 | 0.316 | 3000 | True | True | 29293 | 13.130826 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4627 | 0.312 | 5000 | True | True | 41617 | 2.436634 | 0x68d32dc3474fd3ac48d204108ca00232ae7592cf |
| 2154 | 0.284 | 3000 | True | True | 6745 | 27.36364 | 0x3980daa7eaad0b7e0c53cfc5c2760037270da54d |
| 4185 | 0.234 | 3000 | True | True | 31633 | 12.312429 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1851 | 0.219 | 3000 | True | True | 3541 | 4.336921 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 4695 | 0.216 | 5000 | True | True | 42373 | 11.998012 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1667 | 0.204 | 3000 | True | True | 3013 | 7.049023 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 4194 | 0.179 | 3000 | True | True | 31645 | 12.125406 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 1345 | 0.177 | 3000 | True | True | 2281 | 3.992269 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 5269 | 0.176 | 5000 | True | True | 55861 | 6.828669 | 0xec9513dff3fd1eefa0a73962093cb658725413f4 |
| 4639 | 0.16 | 5000 | True | True | 41641 | 1.300214 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 1877 | 0.155 | 3000 | True | True | 3625 | 3.410309 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 5277 | 0.155 | 5000 | True | True | 55945 | 8.299915 | 0xc44d3e19fc43a4ab50c80e3aca0d3e9167d6c67b |
| 1848 | 0.154 | 3000 | True | True | 3517 | 2.828583 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 4030 | 0.154 | 3000 | True | True | 29437 | 11.755004 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 5254 | 0.15 | 5000 | True | True | 55801 | 4.176922 | 0x8ef64bb5853b67c2932424927f7a689fdb748871 |
| 4170 | 0.148 | 3000 | True | True | 31465 | 9.065469 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1477 | 0.147 | 3000 | True | True | 2509 | 7.229731 | 0xc0ffeebabe5d496b2dde509f9fa189c25cf29671 |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 550 | 9.225 | 3000 | True | True | 189 | 76854.676683 | 0x81adf99fcc6073157008e25010967d307875c13c |
| 1350 | 3.718 | 3000 | True | True | 561 | 30976.803681 | 0x10c921d0d3c0cfb2c8d6631005fc3846126cff04 |
| 410 | 3.331 | 3000 | True | True | 115 | 27750.0 | 0x5f8d74fcfe0b42a3a4d5646c0f5d9124059817a2 |
| 2317 | 2.634 | 3000 | True | True | 1895 | 25123.04043 | 0x8797a47a9200b52ee90b4c5b5fa5a0ded56dd5f5 |
| 851 | 2.413 | 3000 | True | True | 303 | 20101.22181 | 0x58e327d64fc77fa36f698989623c3e4f058c8a89 |
| 7037 | 2.026 | 3000 | True | True | 65075 | 21578.317933 | 0xb235b9bd19b929d881c1d3fda561eeeb140469c8 |
| 5585 | 1.804 | 3000 | True | True | 45133 | 49937.505908 | 0x43370277ecaab8cb1f98622138efc679f9ac3063 |
| 1463 | 1.548 | 3000 | True | True | 663 | 17810.093893 | 0x4381045063b19a615a272733fa6b5f169b622646 |
| 2782 | 1.474 | 3000 | True | True | 3635 | 22476.304443 | 0x4ac4a33101abb2aa21167de2b881429b915818a3 |
| 414 | 1.414 | 3000 | True | True | 119 | 11779.36997 | 0x9c58d138adf9cb3d048d96b102c6ab4fb1b98594 |
| 454 | 1.414 | 3000 | True | True | 135 | 11778.466443 | 0x9c58d138adf9cb3d048d96b102c6ab4fb1b98594 |
| 977 | 1.411 | 3000 | True | True | 349 | 11756.810999 | 0x433700890211c1c776c391d414cffd38efdd1811 |
| 3075 | 1.265 | 3000 | True | True | 5415 | 28500.0 | 0x048ef1062cbb39b338ac2685da72adf104b4cef5 |
| 1028 | 1.237 | 3000 | True | True | 363 | 10309.31358 | 0x24b1edfd5fe28e4a50b0d0bc248d1d84fd91d62a |
| 904 | 1.235 | 3000 | True | True | 323 | 10287.531302 | 0x2352a1fca90182509dca9c12b2cad582a38e8b82 |
| 1040 | 1.225 | 3000 | True | True | 365 | 10206.243884 | 0x0b77624b9f30474aa26a6ac81007941b491df837 |
| 966 | 1.224 | 3000 | True | True | 345 | 10199.189953 | 0xa9da13717df802a33e1973a204882fabd00a25f0 |
| 2083 | 1.209 | 3000 | True | True | 1595 | 10072.921465 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 863 | 1.201 | 3000 | True | True | 305 | 10005.036935 | 0x0de5126791aec56b82a5307fa2af7ec0f7ad920a |
| 512 | 1.199 | 3000 | True | True | 165 | 9992.721364 | 0x1cd9d560440aab96f7b0a007ced7c2191cac5baf |
| 301 | 1.199 | 3000 | True | True | 85 | 9992.680669 | 0x2bb27b73c602643f42471d4751fe4fc4eebefbd1 |
| 526 | 1.195 | 3000 | True | True | 171 | 9952.72097 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 1404 | 1.194 | 3000 | True | True | 613 | 9949.264576 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 427 | 1.188 | 3000 | True | True | 125 | 9900.0 | 0x9315ecf9fc0e52388c7b6d7badd7041c346fbcc6 |
| 268 | 1.188 | 3000 | True | True | 71 | 9900.0 | 0x9315ecf9fc0e52388c7b6d7badd7041c346fbcc6 |
| 3006 | 1.178 | 3000 | True | True | 5155 | 78433.084229 | 0xc1ef7a0fcbebe929aff635b60f0d394dde19d3e9 |
| 917 | 1.174 | 3000 | True | True | 327 | 9782.110177 | 0x8d10551fbb0da1eadf34b25210fe75f278fa9321 |
| 2286 | 1.152 | 3000 | True | True | 1855 | 9593.787328 | 0x607aaebece105255be33c4b5f1f696f3a1776d29 |
| 734 | 1.137 | 3000 | True | True | 255 | 9474.99958 | 0x80838e4274c07c9c68a9e652cb9e1778c3094ad5 |
| 548 | 1.11 | 3000 | True | True | 189 | 9250.0 | 0x64ddc0430eec16dbf928e985177b5a93f4cb3d27 |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 220 | 7.435 | 20311 | True | True | 2245 | 19.625597 | 0xd8349e874934593c85eafa8e534b495d80848e41 |
| 3 | 4.312 | 3000 | True | True | 97 | 9.350375 | 0xd9af4455b56f8c703b63392f25a66e083b26c379 |
| 561 | 3.963 | 5000 | True | True | 3073 | 8.774945 | 0x5d1289739c57603e62f47b8c8dcc0f5791aacf79 |
| 684 | 3.867 | 5000 | True | True | 3241 | 8.563653 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 478 | 3.722 | 19727 | True | True | 2965 | 10.9199 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 1865 | 3.69 | 5000 | True | True | 10321 | 8.17163 | 0x8d73a36d78e2ae4a437053c9ce3be70d483ab74d |
| 680 | 2.965 | 5000 | True | True | 3229 | 6.565203 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 8 | 2.732 | 3000 | True | True | 181 | 7.944254 | 0xc912027e7143b98ae64aedaa8f60cecb641bc247 |
| 2168 | 2.715 | 5000 | True | True | 16177 | 6.012688 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 583 | 2.695 | 5000 | True | True | 3109 | 7.901718 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 368 | 2.683 | 5000 | True | True | 2785 | 5.94 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 704 | 2.641 | 5000 | True | True | 3265 | 6.39565 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 1112 | 2.609 | 5000 | True | True | 4021 | 5.975253 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 203 | 2.328 | 13498 | True | True | 2209 | 5.661038 | 0x0d0f340682fe8ae41e231c4e6f2a1c49343e8cc1 |
| 765 | 2.286 | 5000 | True | True | 3373 | 5.061066 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 1146 | 2.262 | 5000 | True | True | 4093 | 5.009387 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 334 | 2.235 | 5000 | True | True | 2677 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 326 | 2.235 | 5000 | True | True | 2653 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 97 | 2.235 | 5000 | True | True | 1873 | 4.95 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 554 | 2.165 | 5000 | True | True | 3061 | 4.794614 | 0x094b46a4fa3efe55e825fca8404ab100b830bee8 |
| 643 | 2.136 | 5000 | True | True | 3169 | 4.730318 | 0x804dbce1520894b4c5b4f9c922a90cf3d946c9ee |
| 1163 | 1.974 | 5000 | True | True | 4153 | 4.682426 | 0x4b41b29e70e1eae063b977616f3131baae4bd4b8 |
| 24 | 1.969 | 3000 | True | True | 1405 | 4.27 | 0x185196c8c5dd5729f22315203e09e33c3f7d7680 |
| 26 | 1.844 | 3000 | True | True | 1441 | 4.0 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 2307 | 1.759 | 5000 | True | True | 24145 | 3.895107 | 0x4b0aba5b8501f215c2c13cc7ce4ef857d5a4f67c |
| 1057 | 1.751 | 5000 | True | True | 3889 | 4.9575 | 0xeb4a482c136c55ba8ee7731bcbb68956560838d2 |
| 729 | 1.713 | 5000 | True | True | 3301 | 3.894484 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 1828 | 1.711 | 5000 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 1133 | 1.691 | 5000 | True | True | 4069 | 3.74504 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 2249 | 1.668 | 5000 | True | True | 18433 | 3.9501 | 0xb5e6ed0948a8ee09feca51f63cb733252b5040a9 |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 840 | 2.641 | 3000 | True | True | 457 | 26.680312 | 0xbeea3fc7f306cbba9b292f247455b92ad66b3500 |
| 2362 | 2.209 | 13000 | True | True | 1525 | 24.883922 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 6561 | 1.598 | 5000 | True | True | 6661 | 16.511213 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 720 | 1.585 | 3000 | True | True | 397 | 16.01302 | 0x36a234967caee8b1299dc5df406f427c79ac515b |
| 593 | 1.466 | 3000 | True | True | 361 | 14.812607 | 0x1bbef4931ad2b59e9bcbd217aa3d1ce2745b91e0 |
| 866 | 1.038 | 3000 | True | True | 469 | 10.488839 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 6998 | 1.021 | 5000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 6967 | 1.013 | 5000 | True | True | 7885 | 10.451049 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1937 | 1.012 | 13000 | True | True | 1201 | 11.402863 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 50 | 0.98 | 3000 | True | True | 73 | 9.9 | 0x15e52a04b9d6de94332499dc8690950cb833ed6c |
| 8927 | 0.97 | 5000 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 8845 | 0.96 | 5000 | True | True | 25165 | 9.9 | 0x4959e556a1be6bba4c89deea1bb49140e5ca7d29 |
| 2802 | 0.913 | 13000 | True | True | 1741 | 10.280859 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 5894 | 0.879 | 5000 | True | True | 3841 | 11.599445 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 915 | 0.879 | 13000 | True | True | 517 | 9.9 | 0x9fbd096ab9dddee2a2a858fcb9187637c234dacd |
| 1247 | 0.879 | 13000 | True | True | 661 | 9.9 | 0x592065d6f0e076a7ed1878be458e6f1e4f643d9c |
| 1015 | 0.868 | 13000 | True | True | 541 | 9.78008 | 0x000461a73d3985eef4923655782aa5d0de75c111 |
| 4063 | 0.867 | 5000 | True | True | 2101 | 8.944929 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 4378 | 0.867 | 5000 | True | True | 2221 | 8.940238 | 0xf4dd3ab2d2de6f9dae3805d4563d0ecbd66eb9c3 |
| 3473 | 0.818 | 13000 | True | True | 1933 | 9.215345 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 2569 | 0.803 | 13000 | True | True | 1621 | 9.048822 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4597 | 0.797 | 5000 | True | True | 2353 | 8.224284 | 0x492d255234c83f2ddc5aa904d8a9db6743e9f046 |
| 8083 | 0.76 | 5000 | True | True | 17065 | 9.408467 | 0x433702256b464248dcbe403c1334757be4ed9f26 |
| 733 | 0.738 | 3000 | True | True | 421 | 7.453297 | 0x40e56fa7759c1bdc67764fcd76c8ee7bc9486c08 |
| 907 | 0.682 | 3000 | True | True | 481 | 6.891466 | 0x0c8ff509c6c31abd9b768993308225df7f4fc8c7 |
| 12104 | 0.657 | 5000 | True | True | 67657 | 14.609175 | 0x0bf5ee128d559eef716172a2e535a700129d278f |
| 2953 | 0.655 | 5000 | True | True | 1801 | 13.871808 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 3604 | 0.634 | 13107 | True | True | 1945 | 7.147942 | 0x43370402cbeba6ab53fbc8a52894537024a39269 |
| 7017 | 0.621 | 5000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 6102 | 0.612 | 5000 | True | True | 4525 | 6.313299 | 0x9cd7bf58b036d7bc4be6e8b06ab1ed5e399db1f0 |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 368 | 5.379 | 3000 | True | True | 481 | 3.797503 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 238 | 4.052 | 3000 | True | True | 301 | 2.97 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 432 | 4.048 | 3000 | True | True | 541 | 2.858291 | 0xb2648dbb919249ba99564d660a5eef4a3aae2845 |
| 1010 | 3.038 | 3000 | True | True | 1453 | 2.144921 | 0x84529b584a6b959fc3288b070cf6996b3fc78ec6 |
| 270 | 2.863 | 3000 | True | True | 337 | 2.021723 | 0x12ceae28a372231f8bf3cace2d5eea3923481487 |
| 682 | 2.819 | 3000 | True | True | 853 | 1.990091 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 519 | 2.784 | 3000 | True | True | 649 | 2.295272 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 196 | 2.634 | 3000 | True | True | 253 | 1.85954 | 0xbdfc22de1c7307c691a59a4e605029740bfe37d3 |
| 310 | 2.62 | 3000 | True | True | 397 | 1.849479 | 0x04a9379a9452b9f79b0b4a37798576c5279db9d7 |
| 497 | 2.401 | 3000 | True | True | 613 | 2.881873 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 63 | 2.204 | 3000 | True | True | 73 | 1.55633 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 120 | 2.123 | 3000 | True | True | 157 | 1.498574 | 0x741ce0f1170722e4e2a94bc5332ae6d709f3c4c1 |
| 653 | 2.032 | 3000 | True | True | 829 | 1.434532 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 116 | 1.991 | 3000 | True | True | 145 | 1.405737 | 0x45db9d3457c2cb05c4bfc7334a33cee6e19d508f |
| 480 | 1.985 | 3000 | True | True | 601 | 1.401522 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 264 | 1.881 | 3000 | True | True | 325 | 1.327978 | 0xbdfc22de1c7307c691a59a4e605029740bfe37d3 |
| 405 | 1.828 | 3000 | True | True | 517 | 1.290877 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 65 | 1.793 | 3000 | True | True | 73 | 1.266015 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 1368 | 1.72 | 3000 | True | True | 3385 | 1.214532 | 0x2b0dcb06176fe092984be0898b7e24c57d1539c7 |
| 840 | 1.657 | 3000 | True | True | 1129 | 1.169953 | 0xbdfc22de1c7307c691a59a4e605029740bfe37d3 |
| 323 | 1.599 | 3000 | True | True | 409 | 1.367954 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 72 | 1.588 | 3000 | True | True | 85 | 1.121477 | 0x39e3f02bf9eca115bfd0fc647fa0ce53ffddfbc0 |
| 763 | 1.582 | 3000 | True | True | 973 | 1.793128 | 0x297acf78b7fa38832ee65831a502db71ad7e7dac |
| 45 | 1.537 | 3000 | True | True | 61 | 1.085062 | 0x32ca30b23e4c64e0b3412b1548d55b5301ad0aa0 |
| 103 | 1.532 | 3000 | True | True | 133 | 1.081549 | 0x05ec1101936a5f097c512af8d7bf08c8a9850000 |
| 1048 | 1.493 | 3000 | True | True | 1585 | 1.473041 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 369 | 1.425 | 3000 | True | True | 481 | 1.005881 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 370 | 1.402 | 3000 | True | True | 481 | 0.990121 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 938 | 1.402 | 3000 | True | True | 1261 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 913 | 1.402 | 3000 | True | True | 1225 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |


(source sha256 b71b1be024fcbdbf07f74b03aacca57f0d896f9f539475ea46d3a1814c9d64f6)

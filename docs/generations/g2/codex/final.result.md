# Score: -48.05 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -39.99 | 0.942% | 0.921% | yes | 2584 |
| UMIA | -124.66 | 0.806% | 0.863% | yes | 1906 |
| wOCT | -80.10 | 0.935% | 0.680% | yes | 310 |
| FOLD | 35.45 | 0.963% | 0.766% | yes | 516 |
| BALANCE | -30.94 | 0.954% | 0.901% | yes | 5531 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 4644 | 1.152 | 9500 | True | True | 41689 | 52.736183 | 0x9194bdacc89dccc3df5c27834b50f684a93ee730 |
| 4616 | 0.407 | 9500 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 4627 | 0.289 | 9500 | True | True | 41617 | 2.436634 | 0x68d32dc3474fd3ac48d204108ca00232ae7592cf |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 1851 | 0.16 | 9500 | True | True | 3541 | 4.336921 | 0xd7e1236c08731c3632519dcd1a581bfe6876a3b2 |
| 4639 | 0.148 | 9500 | True | True | 41641 | 1.300214 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 4002 | 0.137 | 9500 | True | True | 29293 | 13.130826 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1345 | 0.123 | 9500 | True | True | 2281 | 3.992269 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 1848 | 0.116 | 9500 | True | True | 3517 | 2.828583 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 5244 | 0.116 | 9500 | True | True | 55777 | 2.901746 | 0xb10add86b25eedc751da183716c415783d40d638 |
| 5269 | 0.112 | 9500 | True | True | 55861 | 6.828669 | 0xec9513dff3fd1eefa0a73962093cb658725413f4 |
| 5254 | 0.111 | 9500 | True | True | 55801 | 4.176922 | 0x8ef64bb5853b67c2932424927f7a689fdb748871 |
| 5246 | 0.109 | 9500 | True | True | 55777 | 3.001653 | 0x43ca2ec8bbc84debe2623916a1339255bd10dfd8 |
| 1877 | 0.109 | 9500 | True | True | 3625 | 3.410309 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 1667 | 0.108 | 9500 | True | True | 3013 | 7.049023 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 62 | 0.106 | 3000 | True | True | 457 | 1.406352 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 5252 | 0.106 | 9500 | True | True | 55801 | 3.420465 | 0xe842bfa7f5b4ff3a1d3b0dda780e49294f1bbb65 |
| 31 | 0.103 | 3000 | True | True | 385 | 1.125989 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 4695 | 0.102 | 9500 | True | True | 42373 | 11.998012 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 1279 | 0.088 | 9500 | True | True | 2161 | 3.041867 | 0x0037825fd75af7eeace28889665e3fac8fdb6300 |
| 1615 | 0.082 | 9500 | True | True | 2833 | 2.920085 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 1320 | 0.079 | 9500 | True | True | 2245 | 2.074868 | 0xc0ffeebabe5d496b2dde509f9fa189c25cf29671 |
| 1620 | 0.078 | 9500 | True | True | 2857 | 2.91456 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 5277 | 0.076 | 9500 | True | True | 55945 | 8.299915 | 0xc44d3e19fc43a4ab50c80e3aca0d3e9167d6c67b |
| 1872 | 0.075 | 9500 | True | True | 3553 | 2.808553 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 63 | 0.074 | 3000 | True | True | 457 | 0.995856 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 1266 | 0.069 | 9500 | True | True | 2113 | 2.395035 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 1592 | 0.068 | 9500 | True | True | 2725 | 2.93177 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 1371 | 0.068 | 9500 | True | True | 2293 | 3.00878 | 0xe8c0a26da6fecfbff3feb719a15948a36027d827 |
| 4185 | 0.066 | 9500 | True | True | 31633 | 12.312429 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 550 | 9.225 | 3000 | True | True | 189 | 76854.676683 | 0x81adf99fcc6073157008e25010967d307875c13c |
| 1350 | 3.718 | 3000 | True | True | 561 | 30976.803681 | 0x10c921d0d3c0cfb2c8d6631005fc3846126cff04 |
| 2317 | 2.432 | 9500 | True | True | 1895 | 25123.04043 | 0x8797a47a9200b52ee90b4c5b5fa5a0ded56dd5f5 |
| 7037 | 1.852 | 9500 | True | True | 65075 | 21578.317933 | 0xb235b9bd19b929d881c1d3fda561eeeb140469c8 |
| 5585 | 1.402 | 9500 | True | True | 45133 | 49937.505908 | 0x43370277ecaab8cb1f98622138efc679f9ac3063 |
| 2782 | 1.293 | 9500 | True | True | 3635 | 22476.304443 | 0x4ac4a33101abb2aa21167de2b881429b915818a3 |
| 1404 | 1.194 | 3000 | True | True | 613 | 9949.264576 | 0xca7ded7e4f4ba8ab3b10009236ae6d1b95094589 |
| 2083 | 1.128 | 9500 | True | True | 1595 | 10072.921465 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 548 | 1.11 | 3000 | True | True | 189 | 9250.0 | 0x64ddc0430eec16dbf928e985177b5a93f4cb3d27 |
| 2286 | 1.074 | 9500 | True | True | 1855 | 9593.787328 | 0x607aaebece105255be33c4b5f1f696f3a1776d29 |
| 2070 | 1.03 | 9500 | True | True | 1577 | 9201.639209 | 0xcc4bc7882d5ec4a3716e589ab3d816b61ae47a1a |
| 1409 | 1.022 | 3000 | True | True | 619 | 8514.24847 | 0xd460b4182ed80992d498290bcbc6b60e95de181b |
| 2660 | 1.021 | 9500 | True | True | 3045 | 9770.255419 | 0xf45c052d807ccd88f6957b1b28bb7fb14f9ec259 |
| 2340 | 0.975 | 9500 | True | True | 1917 | 11809.427146 | 0x925c4adc5a23375f96a669e901b19c916f3934ac |
| 582 | 0.964 | 3000 | True | True | 201 | 9992.70932 | 0x1cd9d560440aab96f7b0a007ced7c2191cac5baf |
| 1155 | 0.962 | 3000 | True | True | 421 | 15317.822321 | 0x4337002c5702ce424cb62a56ca038e31e1d4a93d |
| 1968 | 0.947 | 9500 | True | True | 1409 | 12271.874151 | 0xd9497b53abcd6972b6370cb195b6bfd6b280e607 |
| 1138 | 0.944 | 3000 | True | True | 407 | 8605.124709 | 0xd832bcaa5df035b4042018a885ddf8e6987eb15b |
| 2331 | 0.923 | 9500 | True | True | 1909 | 12651.550813 | 0x9b35c3602c664773b99f0e2c1639ebe659be788a |
| 2089 | 0.839 | 9500 | True | True | 1611 | 9430.825637 | 0xa0de1e52c40798dd682849a06c5cfca32077ceb9 |
| 1107 | 0.837 | 3000 | True | True | 387 | 8719.864064 | 0x4337019d937ebcbd73dd750072d86c1ce664b350 |
| 3084 | 0.825 | 9500 | True | True | 5549 | 21721.75 | 0xb9c15f9b580318135036e7970cf841ca50f88607 |
| 7190 | 0.808 | 9500 | True | True | 67149 | 22546.857009 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 1430 | 0.803 | 3000 | True | True | 637 | 8103.059047 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 2112 | 0.798 | 9500 | True | True | 1617 | 11786.794614 | 0xd5b29bf41d5bb4fa6a2879c3608a03d63ccf8951 |
| 1950 | 0.797 | 9500 | True | True | 1391 | 7116.249459 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 2677 | 0.745 | 9500 | True | True | 3107 | 11514.789084 | 0xe2114b9bc4ee596668d4228cf78277e90537bd4f |
| 2074 | 0.724 | 9500 | True | True | 1585 | 6466.442501 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 1429 | 0.722 | 3000 | True | True | 637 | 6499.575 | 0xbe9ca43007d5b87062d21be7168b92f2c3a528b7 |
| 1847 | 0.698 | 9500 | True | True | 1145 | 9538.282356 | 0xef0383fefa55b7806e09423b3e33b94a04adec16 |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 561 | 4.046 | 3000 | True | True | 3073 | 8.774945 | 0x5d1289739c57603e62f47b8c8dcc0f5791aacf79 |
| 680 | 3.027 | 3000 | True | True | 3229 | 6.565203 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 583 | 2.77 | 3000 | True | True | 3109 | 7.901718 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 368 | 2.739 | 3000 | True | True | 2785 | 5.94 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 704 | 2.701 | 3000 | True | True | 3265 | 6.39565 | 0xef92549802bacdf0401f45734597c2f7ff8fd207 |
| 1112 | 2.666 | 3000 | True | True | 4021 | 5.975253 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 2168 | 2.587 | 9500 | True | True | 16177 | 6.012688 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 1096 | 2.381 | 3000 | True | True | 3985 | 5.163355 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 765 | 2.334 | 3000 | True | True | 3373 | 5.061066 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 1146 | 2.31 | 3000 | True | True | 4093 | 5.009387 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 334 | 2.283 | 3000 | True | True | 2677 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 326 | 2.283 | 3000 | True | True | 2653 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 97 | 2.283 | 3000 | True | True | 1873 | 4.95 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 170 | 2.209 | 3000 | True | True | 2125 | 4.969425 | 0xa36f035d92e433392f4618dee4fac4e88e8d1876 |
| 643 | 2.181 | 3000 | True | True | 3169 | 4.730318 | 0x804dbce1520894b4c5b4f9c922a90cf3d946c9ee |
| 1163 | 2.019 | 3000 | True | True | 4153 | 4.682426 | 0x4b41b29e70e1eae063b977616f3131baae4bd4b8 |
| 1057 | 1.798 | 3000 | True | True | 3889 | 4.9575 | 0xeb4a482c136c55ba8ee7731bcbb68956560838d2 |
| 729 | 1.75 | 3000 | True | True | 3301 | 3.894484 | 0x0b125837a6987556aa01a8ea7d8b200cf67b0a9f |
| 1828 | 1.747 | 3000 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 1133 | 1.727 | 3000 | True | True | 4069 | 3.74504 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 2307 | 1.676 | 9500 | True | True | 24145 | 3.895107 | 0x4b0aba5b8501f215c2c13cc7ce4ef857d5a4f67c |
| 1103 | 1.64 | 3000 | True | True | 3997 | 3.819879 | 0x804dbce1520894b4c5b4f9c922a90cf3d946c9ee |
| 2249 | 1.584 | 9500 | True | True | 18433 | 3.9501 | 0xb5e6ed0948a8ee09feca51f63cb733252b5040a9 |
| 744 | 1.575 | 3000 | True | True | 3337 | 3.843811 | 0x7dd75f3c7016dd27aeeb29470ae997e8e60f6734 |
| 1391 | 1.564 | 3000 | True | True | 5005 | 3.391108 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 1395 | 1.559 | 3000 | True | True | 5029 | 3.380846 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 1181 | 1.541 | 3000 | True | True | 4201 | 3.591134 | 0x804dbce1520894b4c5b4f9c922a90cf3d946c9ee |
| 370 | 1.533 | 3000 | True | True | 2785 | 4.314064 | 0x4b41b29e70e1eae063b977616f3131baae4bd4b8 |
| 1270 | 1.5 | 3000 | True | True | 4453 | 3.699723 | 0x64ddc0430eec16dbf928e985177b5a93f4cb3d27 |
| 564 | 1.494 | 3000 | True | True | 3085 | 3.240124 | 0x40e56fa7759c1bdc67764fcd76c8ee7bc9486c08 |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 6561 | 1.632 | 3000 | True | True | 6661 | 16.511213 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 6998 | 1.043 | 3000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 2802 | 1.018 | 3000 | True | True | 1741 | 10.280859 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 8927 | 0.99 | 3000 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 8845 | 0.98 | 3000 | True | True | 25165 | 9.9 | 0x4959e556a1be6bba4c89deea1bb49140e5ca7d29 |
| 5894 | 0.903 | 3000 | True | True | 3841 | 11.599445 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 2569 | 0.896 | 3000 | True | True | 1621 | 9.048822 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4378 | 0.885 | 3000 | True | True | 2221 | 8.940238 | 0xf4dd3ab2d2de6f9dae3805d4563d0ecbd66eb9c3 |
| 4597 | 0.814 | 3000 | True | True | 2353 | 8.224284 | 0x492d255234c83f2ddc5aa904d8a9db6743e9f046 |
| 8083 | 0.779 | 3000 | True | True | 17065 | 9.408467 | 0x433702256b464248dcbe403c1334757be4ed9f26 |
| 12104 | 0.687 | 3000 | True | True | 67657 | 14.609175 | 0x0bf5ee128d559eef716172a2e535a700129d278f |
| 2953 | 0.683 | 3000 | True | True | 1801 | 13.871808 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 907 | 0.682 | 3000 | True | True | 481 | 6.891466 | 0x0c8ff509c6c31abd9b768993308225df7f4fc8c7 |
| 7017 | 0.635 | 3000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 6102 | 0.625 | 3000 | True | True | 4525 | 6.313299 | 0x9cd7bf58b036d7bc4be6e8b06ab1ed5e399db1f0 |
| 11536 | 0.605 | 3000 | True | True | 61597 | 7.739517 | 0xe79502e6a2c36b3e907a088a0f3d50c4279c1d66 |
| 11967 | 0.598 | 3000 | True | True | 66829 | 8.80181 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 5083 | 0.589 | 3000 | True | True | 2665 | 6.954526 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 5516 | 0.588 | 3000 | True | True | 3157 | 6.303839 | 0x9a14bac8263b3493ef32b029edfa8c65cb6d7bc0 |
| 11973 | 0.584 | 3000 | True | True | 66889 | 6.593882 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 4555 | 0.566 | 3000 | True | True | 2317 | 5.715711 | 0x51738c512e4db6068856b7ad9241b0e2aed33777 |
| 4183 | 0.564 | 3000 | True | True | 2137 | 5.702272 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 2363 | 0.563 | 3000 | True | True | 1525 | 5.688915 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 6743 | 0.555 | 3000 | True | True | 6913 | 9.9 | 0x9423e8565cfab041ff3541d65d48e71d1694b54e |
| 3063 | 0.551 | 3000 | True | True | 1849 | 8.4 | 0x0c8ff509c6c31abd9b768993308225df7f4fc8c7 |
| 6112 | 0.551 | 3000 | True | True | 4549 | 8.537742 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 5114 | 0.55 | 3000 | True | True | 2701 | 6.8 | 0x0c8ff509c6c31abd9b768993308225df7f4fc8c7 |
| 6255 | 0.544 | 3000 | True | True | 4981 | 7.149243 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 7249 | 0.542 | 3000 | True | True | 9589 | 6.507612 | 0x783bab630aa288b706b5b9805e1fba2b1d700137 |
| 9455 | 0.54 | 3000 | True | True | 27373 | 5.450841 | 0x895bbeafe599f27c6abb3b917cfd226fa3077e01 |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 432 | 4.048 | 3000 | True | True | 541 | 2.858291 | 0xb2648dbb919249ba99564d660a5eef4a3aae2845 |
| 1010 | 3.038 | 3000 | True | True | 1453 | 2.144921 | 0x84529b584a6b959fc3288b070cf6996b3fc78ec6 |
| 682 | 2.819 | 3000 | True | True | 853 | 1.990091 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 519 | 2.784 | 3000 | True | True | 649 | 2.295272 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 497 | 2.401 | 3000 | True | True | 613 | 2.881873 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 653 | 2.032 | 3000 | True | True | 829 | 1.434532 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 480 | 1.985 | 3000 | True | True | 601 | 1.401522 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 405 | 1.828 | 3000 | True | True | 517 | 1.290877 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 2105 | 1.689 | 9500 | True | True | 21529 | 1.278031 | 0x0fe4429b79d26035b1029a9befda769ceaa07359 |
| 763 | 1.582 | 3000 | True | True | 973 | 1.793128 | 0x297acf78b7fa38832ee65831a502db71ad7e7dac |
| 369 | 1.425 | 3000 | True | True | 481 | 1.005881 | 0x6ed7821d29b5bb2c897c29d5054b77647958f6e4 |
| 370 | 1.402 | 3000 | True | True | 481 | 0.990121 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 938 | 1.402 | 3000 | True | True | 1261 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 913 | 1.402 | 3000 | True | True | 1225 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 33 | 1.336 | 3000 | True | True | 37 | 0.943202 | 0x9ed82bd42e7f0a2b5b0899e4cfdf34fa0f834592 |
| 921 | 1.233 | 3000 | True | True | 1225 | 0.870682 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 1320 | 1.225 | 9500 | True | True | 3205 | 1.387806 | 0x811b717f8a76df8a6ef81b964cdad915278b503b |
| 484 | 1.187 | 3000 | True | True | 601 | 0.837729 | 0x233afd107d3f1fb673ab9cb41ae4c6551a9d3b68 |
| 128 | 1.173 | 3000 | True | True | 169 | 1.175069 | 0x4a58a63efddc53cc05dfc9a74d7a2c4e0694cd10 |
| 560 | 1.16 | 3000 | True | True | 709 | 1.62929 | 0xb9b9fd76f4eda0e3b6a2f0a8102e73bf0e0db84e |
| 127 | 1.154 | 3000 | True | True | 169 | 0.814997 | 0xbaa84fcc0268543bdd95112f7f1090068f3c3399 |
| 1304 | 1.076 | 9500 | True | True | 3049 | 1.163127 | 0x979eb11ede1d538f7973415908fb8bab91c3ec98 |
| 1605 | 1.054 | 9500 | True | True | 6025 | 1.380968 | 0x82dcba7a8bf3aa462040038ecb3d5d90901676e8 |
| 915 | 1.037 | 3000 | True | True | 1225 | 0.731866 | 0x4671fb2fb50a8001e13523a8a3df37bc67777777 |
| 885 | 1.005 | 3000 | True | True | 1177 | 0.709231 | 0x4671fb2fb50a8001e13523a8a3df37bc67777777 |
| 953 | 0.988 | 3000 | True | True | 1297 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 578 | 0.978 | 3000 | True | True | 733 | 1.921035 | 0x5ba9d9cb003e23828967c908789f37d6a7f2b69c |
| 4047 | 0.978 | 9500 | True | True | 61993 | 1.064054 | 0x4337015333e7c8a3c5af4acd2c4aa4befb0d663c |
| 750 | 0.975 | 3000 | True | True | 949 | 0.688709 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 847 | 0.941 | 3000 | True | True | 1141 | 0.664654 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |


(source sha256 689fae498cf657f52bcc286912e5a2dbb053f39f6496f2246e5cab0ea579a0f8)

(Fallback: the final src/Hook.sol did not compile; this is the last officially scored submission of the generation.)

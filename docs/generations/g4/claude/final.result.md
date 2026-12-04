# Score: 1.65 bp average (within the burden cap)

| Pool | Protection (bp) | Burden, volume-weighted | Burden, count-weighted | Within cap | Toxic trades stopped |
|---|---|---|---|---|---|
| Aztec | -37.05 | 0.906% | 0.906% | yes | 3249 |
| UMIA | -77.53 | 0.901% | 0.873% | yes | 2002 |
| wOCT | 15.33 | 0.895% | 0.618% | yes | 304 |
| FOLD | 82.03 | 0.942% | 0.653% | yes | 784 |
| BALANCE | 25.47 | 0.918% | 0.698% | yes | 4733 |

Reference: flat 1% = −156.6 bp, flat 0.3% = −193.3 bp, oracle = +112.5 bp.

## The 30 swaps per pool where you lost the most points versus the oracle

### Aztec
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 4644 | 1.096 | 10000 | True | True | 41689 | 52.736183 | 0x9194bdacc89dccc3df5c27834b50f684a93ee730 |
| 4616 | 0.401 | 10000 | True | True | 41569 | 5.160362 | 0x571b01c14d4b5ebb9cef01c9d41b6a2fc930c0f8 |
| 4627 | 0.287 | 10000 | True | True | 41617 | 2.436634 | 0x68d32dc3474fd3ac48d204108ca00232ae7592cf |
| 61 | 0.179 | 3000 | True | True | 445 | 2.277901 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4030 | 0.154 | 3000 | True | True | 29437 | 11.755004 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4170 | 0.148 | 3000 | True | True | 31465 | 9.065469 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4639 | 0.147 | 10000 | True | True | 41641 | 1.300214 | 0xba87b8604c761d9853a7daa4f2acedc35cd60966 |
| 2542 | 0.131 | 3000 | True | True | 10609 | 10.894862 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4002 | 0.123 | 10000 | True | True | 29293 | 13.130826 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 5244 | 0.113 | 10000 | True | True | 55777 | 2.901746 | 0xb10add86b25eedc751da183716c415783d40d638 |
| 5254 | 0.106 | 10000 | True | True | 55801 | 4.176922 | 0x8ef64bb5853b67c2932424927f7a689fdb748871 |
| 5246 | 0.106 | 10000 | True | True | 55777 | 3.001653 | 0x43ca2ec8bbc84debe2623916a1339255bd10dfd8 |
| 62 | 0.106 | 3000 | True | True | 457 | 1.406352 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 1877 | 0.105 | 10000 | True | True | 3625 | 3.410309 | 0xf07b4d27cae6571857e51ab3fb209f5226de2d88 |
| 5269 | 0.105 | 10000 | True | True | 55861 | 6.828669 | 0xec9513dff3fd1eefa0a73962093cb658725413f4 |
| 31 | 0.103 | 3000 | True | True | 385 | 1.125989 | 0xdf8adfe10d4a4d9f0fc4d3e377a6e8d5730eb40c |
| 5252 | 0.102 | 10000 | True | True | 55801 | 3.420465 | 0xe842bfa7f5b4ff3a1d3b0dda780e49294f1bbb65 |
| 4695 | 0.09 | 10000 | True | True | 42373 | 11.998012 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 2987 | 0.09 | 3000 | True | True | 12121 | 2.095496 | 0x7dc6f5da58ef2d4d112d48a77d8fac38cab9f551 |
| 2917 | 0.075 | 3000 | True | True | 11737 | 2.520776 | 0x3980daa7eaad0b7e0c53cfc5c2760037270da54d |
| 63 | 0.074 | 3000 | True | True | 457 | 0.995856 | 0x0124d0fa0dfb1430dfcff16ec6a96945e7a0bc10 |
| 4576 | 0.065 | 3000 | True | True | 41341 | 0.574665 | 0x00000027f490acee7f11ab5fdd47209d6422c5a7 |
| 23 | 0.063 | 3000 | True | True | 289 | 0.308233 | 0x03c558aee40a9fced1cabe9b465bae8096e05230 |
| 4628 | 0.062 | 10000 | True | True | 41617 | 0.534918 | 0xb4c59482b421844036ff9710a1d23e2f4e668de6 |
| 4629 | 0.061 | 10000 | True | True | 41617 | 0.53222 | 0xb4c59482b421844036ff9710a1d23e2f4e668de6 |
| 1878 | 0.061 | 10000 | True | True | 3625 | 2.218926 | 0xb658b412691e9b5f6455f908882d9261987adf38 |
| 5255 | 0.06 | 10000 | True | True | 55801 | 2.794531 | 0x467bf937e4271be399649e8a33b5839def367622 |
| 2985 | 0.054 | 3000 | True | True | 12097 | 1.208548 | 0xb3588dd7ae2fba1158b5d511093eecf12ab17d2a |
| 4185 | 0.053 | 10000 | True | True | 31633 | 12.312429 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4619 | 0.052 | 10000 | True | True | 41569 | 0.709311 | 0xaa1862ac65d2941b1254508eee8f1765dbb58b50 |

### UMIA
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 2317 | 2.416 | 10000 | True | True | 1895 | 25123.04043 | 0x8797a47a9200b52ee90b4c5b5fa5a0ded56dd5f5 |
| 7037 | 1.839 | 10000 | True | True | 65075 | 21578.317933 | 0xb235b9bd19b929d881c1d3fda561eeeb140469c8 |
| 2083 | 1.122 | 10000 | True | True | 1595 | 10072.921465 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 2660 | 1.015 | 10000 | True | True | 3045 | 9770.255419 | 0xf45c052d807ccd88f6957b1b28bb7fb14f9ec259 |
| 2340 | 0.968 | 10000 | True | True | 1917 | 11809.427146 | 0x925c4adc5a23375f96a669e901b19c916f3934ac |
| 2331 | 0.915 | 10000 | True | True | 1909 | 12651.550813 | 0x9b35c3602c664773b99f0e2c1639ebe659be788a |
| 2089 | 0.834 | 10000 | True | True | 1611 | 9430.825637 | 0xa0de1e52c40798dd682849a06c5cfca32077ceb9 |
| 1430 | 0.803 | 3000 | True | True | 637 | 8103.059047 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 7190 | 0.794 | 10000 | True | True | 67149 | 22546.857009 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 2112 | 0.791 | 10000 | True | True | 1617 | 11786.794614 | 0xd5b29bf41d5bb4fa6a2879c3608a03d63ccf8951 |
| 2074 | 0.72 | 10000 | True | True | 1585 | 6466.442501 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 3598 | 0.668 | 10000 | True | True | 12241 | 15778.227708 | 0x42af548c0ee83a4b8ac23315374f71957f2c563a |
| 2073 | 0.636 | 10000 | True | True | 1581 | 5712.485127 | 0xabb2acd3be814a80e502575d6c1dc5f789e9cd10 |
| 2078 | 0.61 | 10000 | True | True | 1591 | 5474.488355 | 0x69374f8233a4069d48f8994d84052ecae6277ef5 |
| 7009 | 0.601 | 10000 | True | True | 64251 | 8523.157722 | 0xc2a78a603eae5778cecbffeddaa96daaf3e0dca5 |
| 2286 | 0.594 | 50000 | True | True | 1855 | 9593.787328 | 0x607aaebece105255be33c4b5f1f696f3a1776d29 |
| 2997 | 0.573 | 10000 | True | True | 5059 | 5396.86476 | 0x6aea17b3257ac7758bb51d9feba51722a28ca818 |
| 2070 | 0.569 | 50000 | True | True | 1577 | 9201.639209 | 0xcc4bc7882d5ec4a3716e589ab3d816b61ae47a1a |
| 1230 | 0.561 | 3000 | True | True | 473 | 10140.311502 | 0xfc90fa668cd299803c2f798d17bb0858cad1af84 |
| 3267 | 0.551 | 10000 | True | True | 7799 | 23156.728859 | 0x8ff60b1608a59814aa977ada1ef7460c7b33ff8b |
| 7174 | 0.536 | 10000 | True | True | 66555 | 13794.053827 | 0x4381045063b19a615a272733fa6b5f169b622646 |
| 2768 | 0.516 | 10000 | True | True | 3491 | 8309.368627 | 0x21412bb5fe7d2bd77df39820cf80f752eab0eb88 |
| 1700 | 0.502 | 10000 | True | True | 869 | 8017.50757 | 0x4337003fcd2f56de3977ccb806383e9161628d0e |
| 3006 | 0.498 | 10000 | True | True | 5155 | 78433.084229 | 0xc1ef7a0fcbebe929aff635b60f0d394dde19d3e9 |
| 7013 | 0.484 | 10000 | True | True | 64297 | 9208.74067 | 0xe090229823dea7e606791d46ff0dd46718a16b2a |
| 3336 | 0.468 | 10000 | True | True | 9469 | 13346.803135 | 0x8d10551fbb0da1eadf34b25210fe75f278fa9321 |
| 2664 | 0.461 | 10000 | True | True | 3053 | 4828.221732 | 0x4337013ef5cd421cef649fc58c1b0defd37bbeb1 |
| 2655 | 0.45 | 10000 | True | True | 3029 | 4044.225521 | 0xaf5a8ac0cf188de4801d1578a1c8b1e74fb8c48f |
| 1759 | 0.448 | 10000 | True | True | 977 | 21152.329122 | 0xdf69482b91bd9d50211d5155e097cc1aebf2021a |
| 1950 | 0.44 | 50000 | True | True | 1391 | 7116.249459 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |

### wOCT
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 2168 | 2.773 | 3000 | True | True | 16177 | 6.012688 | 0xd813771d3938e7acd0175bcf938cd6bb071d72ff |
| 368 | 2.739 | 3000 | True | True | 2785 | 5.94 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 765 | 2.334 | 3000 | True | True | 3373 | 5.061066 | 0xfe991d7563e917acc85b8d363e38193bd43c3a2f |
| 334 | 2.283 | 3000 | True | True | 2677 | 4.95 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 1057 | 1.798 | 3000 | True | True | 3889 | 4.9575 | 0xeb4a482c136c55ba8ee7731bcbb68956560838d2 |
| 2307 | 1.666 | 10000 | True | True | 24145 | 3.895107 | 0x4b0aba5b8501f215c2c13cc7ce4ef857d5a4f67c |
| 1828 | 1.621 | 10000 | True | True | 9649 | 3.789553 | 0xcb801f51d908dc4e4619b7041cea75b8fb507c2a |
| 744 | 1.575 | 3000 | True | True | 3337 | 3.843811 | 0x7dd75f3c7016dd27aeeb29470ae997e8e60f6734 |
| 2249 | 1.575 | 10000 | True | True | 18433 | 3.9501 | 0xb5e6ed0948a8ee09feca51f63cb733252b5040a9 |
| 370 | 1.533 | 3000 | True | True | 2785 | 4.314064 | 0x4b41b29e70e1eae063b977616f3131baae4bd4b8 |
| 1270 | 1.5 | 3000 | True | True | 4453 | 3.699723 | 0x64ddc0430eec16dbf928e985177b5a93f4cb3d27 |
| 409 | 1.479 | 3000 | True | True | 2857 | 4.95 | 0x88ac13a759736a0a71f0964bf85c2ccc21304569 |
| 947 | 1.476 | 3000 | True | True | 3649 | 3.200446 | 0x9b1767a28dc7d2fcc1fb3c2494600a1f9fe49e3c |
| 1564 | 1.439 | 3000 | True | True | 6505 | 4.058333 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 782 | 1.413 | 3000 | True | True | 3385 | 7.010062 | 0x606eed5a3e247fd641711e8c8e9094925ff7c090 |
| 932 | 1.383 | 3000 | True | True | 3601 | 3.0 | 0x42cc11a7bca00df294b289b3e857bd4dea0f02e9 |
| 361 | 1.37 | 3000 | True | True | 2761 | 2.97 | 0x2fe4093c894749e596f458764c377bf4f1337b58 |
| 1295 | 1.312 | 3000 | True | True | 4537 | 5.332562 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 444 | 1.273 | 3000 | True | True | 2917 | 4.95 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 1515 | 1.259 | 3000 | True | True | 5785 | 3.18752 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 2133 | 1.201 | 10000 | True | True | 15265 | 4.95 | 0x6801bda730124fa7661a960b9261e9bb01ef99af |
| 143 | 1.139 | 3000 | True | True | 2053 | 3.0 | 0xbd367313ee77e59f712a983db783a4a50c578023 |
| 2309 | 1.132 | 3000 | True | True | 24205 | 2.45467 | 0x625778e399125ceb8687343dc65a33afc23bbbbb |
| 760 | 1.122 | 3000 | True | True | 3361 | 2.433292 | 0xa8c91b56c94a66f5b57a6eb7c76737bc4b95e735 |
| 170 | 1.098 | 50000 | True | True | 2125 | 4.969425 | 0xa36f035d92e433392f4618dee4fac4e88e8d1876 |
| 881 | 1.072 | 3000 | True | True | 3517 | 3.0 | 0x42cc11a7bca00df294b289b3e857bd4dea0f02e9 |
| 1258 | 1.056 | 3000 | True | True | 4393 | 2.289403 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 1244 | 1.023 | 3000 | True | True | 4357 | 2.279047 | 0x1a84724798fd5ef12d06cee72e6fb442437f3df0 |
| 1376 | 1.012 | 3000 | True | True | 4933 | 2.194288 | 0xa904d1c440191b5ef3cd67fce2c5c06a5b41cefb |
| 313 | 0.999 | 3000 | True | True | 2569 | 2.166426 | 0x9457682bffd1d0a01f1402ef360d093221140235 |

### FOLD
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 6561 | 1.632 | 3000 | True | True | 6661 | 16.511213 | 0x4337020f43d3d7d2f5e4160397efea49aefa5e7d |
| 6998 | 1.043 | 3000 | True | True | 7993 | 10.532808 | 0xe0571cc4490ee717034cc96811dd54d98cfc4ca2 |
| 866 | 1.038 | 3000 | True | True | 469 | 10.488839 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 6967 | 1.035 | 3000 | True | True | 7885 | 10.451049 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 2802 | 1.018 | 3000 | True | True | 1741 | 10.280859 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 8927 | 0.99 | 3000 | True | True | 25417 | 10.0 | 0xb336fbe46e7ba2aca408057084f0159a1e4edf16 |
| 8845 | 0.98 | 3000 | True | True | 25165 | 9.9 | 0x4959e556a1be6bba4c89deea1bb49140e5ca7d29 |
| 915 | 0.98 | 3000 | True | True | 517 | 9.9 | 0x9fbd096ab9dddee2a2a858fcb9187637c234dacd |
| 5894 | 0.903 | 3000 | True | True | 3841 | 11.599445 | 0xeb2b89f1dea00d1120b39189f2a1e3744b647bb4 |
| 2569 | 0.896 | 3000 | True | True | 1621 | 9.048822 | 0xae2fc483527b8ef99eb5d9b44875f005ba1fae13 |
| 4378 | 0.885 | 3000 | True | True | 2221 | 8.940238 | 0xf4dd3ab2d2de6f9dae3805d4563d0ecbd66eb9c3 |
| 8083 | 0.779 | 3000 | True | True | 17065 | 9.408467 | 0x433702256b464248dcbe403c1334757be4ed9f26 |
| 2953 | 0.683 | 3000 | True | True | 1801 | 13.871808 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 7017 | 0.635 | 3000 | True | True | 8077 | 6.738188 | 0x43370351c9a297bf8377ca1e46576401a9ac4bba |
| 5516 | 0.588 | 3000 | True | True | 3157 | 6.303839 | 0x9a14bac8263b3493ef32b029edfa8c65cb6d7bc0 |
| 11973 | 0.584 | 3000 | True | True | 66889 | 6.593882 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 12104 | 0.582 | 10000 | True | True | 67657 | 14.609175 | 0x0bf5ee128d559eef716172a2e535a700129d278f |
| 4555 | 0.566 | 3000 | True | True | 2317 | 5.715711 | 0x51738c512e4db6068856b7ad9241b0e2aed33777 |
| 3063 | 0.551 | 3000 | True | True | 1849 | 8.4 | 0x0c8ff509c6c31abd9b768993308225df7f4fc8c7 |
| 11536 | 0.55 | 10000 | True | True | 61597 | 7.739517 | 0xe79502e6a2c36b3e907a088a0f3d50c4279c1d66 |
| 7249 | 0.542 | 3000 | True | True | 9589 | 6.507612 | 0x783bab630aa288b706b5b9805e1fba2b1d700137 |
| 9455 | 0.54 | 3000 | True | True | 27373 | 5.450841 | 0x895bbeafe599f27c6abb3b917cfd226fa3077e01 |
| 9469 | 0.539 | 3000 | True | True | 27433 | 5.449 | 0x895bbeafe599f27c6abb3b917cfd226fa3077e01 |
| 11967 | 0.535 | 10000 | True | True | 66829 | 8.80181 | 0x8100508c89583d8b25dc18fed7c35faed28bc954 |
| 4917 | 0.514 | 3000 | True | True | 2545 | 5.188288 | 0x5c096ef846447cb935c5d247e4ab2a867ecc33a9 |
| 2916 | 0.51 | 3000 | True | True | 1789 | 5.153829 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 2828 | 0.51 | 3000 | True | True | 1753 | 5.150277 | 0xada5bb90d0de0bd1b6f3938708f49295a8d1f7cb |
| 1414 | 0.506 | 3000 | True | True | 817 | 5.107151 | 0x18dd3c14e34c1bc379f7538068c59160d9f68e25 |
| 4575 | 0.502 | 3000 | True | True | 2329 | 5.071974 | 0x433702948d7be4201a2bcee6c349ad807c547a5d |
| 6903 | 0.5 | 3000 | True | True | 7513 | 5.05278 | 0xf47a4719986c175be9b0671385c728d26e7cf67e |

### BALANCE
| swap index | lost (bp of pool volume) | your fee (pips) | happened | toxic | seconds since launch | size | trader |
|---|---|---|---|---|---|---|---|
| 682 | 2.819 | 3000 | True | True | 853 | 1.990091 | 0xac0b17cb215403425600b24a0e354384f2682d32 |
| 653 | 2.032 | 3000 | True | True | 829 | 1.434532 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 938 | 1.402 | 3000 | True | True | 1261 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 33 | 1.336 | 3000 | True | True | 37 | 0.943202 | 0x9ed82bd42e7f0a2b5b0899e4cfdf34fa0f834592 |
| 121 | 1.237 | 3000 | True | True | 157 | 1.73694 | 0x84529b584a6b959fc3288b070cf6996b3fc78ec6 |
| 921 | 1.233 | 3000 | True | True | 1225 | 0.870682 | 0x331d9a049d496385998067abf6cbb6371c8d2466 |
| 1605 | 1.185 | 3000 | True | True | 6025 | 1.380968 | 0x82dcba7a8bf3aa462040038ecb3d5d90901676e8 |
| 128 | 1.173 | 3000 | True | True | 169 | 1.175069 | 0x4a58a63efddc53cc05dfc9a74d7a2c4e0694cd10 |
| 915 | 1.037 | 3000 | True | True | 1225 | 0.731866 | 0x4671fb2fb50a8001e13523a8a3df37bc67777777 |
| 1734 | 1.007 | 3000 | True | True | 8521 | 0.950117 | 0x5320bedc1980f5b56d6bdea71a450a287493142f |
| 1114 | 0.996 | 10000 | True | True | 1873 | 0.757724 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 953 | 0.988 | 3000 | True | True | 1297 | 0.99 | 0xbe51ad98bed5014a686029cbd9caa689fce6bb8f |
| 847 | 0.941 | 3000 | True | True | 1141 | 0.664654 | 0xa67d7eb4dc68fa6ce8e34ef8cadaf075b9893fbb |
| 2644 | 0.934 | 3000 | True | True | 54505 | 1.551568 | 0x433702948d7be4201a2bcee6c349ad807c547a5d |
| 1862 | 0.89 | 10000 | True | True | 13609 | 2.0335 | 0x55e1d60c15174e9e06d7e125169933feace1de46 |
| 691 | 0.795 | 3000 | True | True | 877 | 1.371491 | 0x2bcecf4afa17b4dfbd33c88212b2be6fe9a3c994 |
| 332 | 0.785 | 3000 | True | True | 433 | 0.636565 | 0xa4a5219b6cd857c05fad946359a25f0c7d603fa2 |
| 935 | 0.767 | 3000 | True | True | 1261 | 0.541186 | 0x56c262027e0de4aea31d2489529cb25d23e58a8b |
| 1132 | 0.752 | 10000 | True | True | 2053 | 1.483347 | 0xdf90937e07c60108b505fe3c542ab782e0a19ae5 |
| 1636 | 0.74 | 3000 | True | True | 6565 | 1.169411 | 0x370a7e2d300c14d79d4a7ee07aaca46c4b3012cf |
| 2249 | 0.713 | 3000 | True | True | 28117 | 0.627064 | 0x731471a0cbdd906bff9bf7432ec1485ac69d112a |
| 646 | 0.706 | 3000 | True | True | 817 | 0.755706 | 0x633c25375a7afc420f568c2836b147284de8c87c |
| 1392 | 0.695 | 3000 | True | True | 3469 | 0.495 | 0x974d6c675120f9ce9bd9168f7644735692917f26 |
| 1387 | 0.687 | 3000 | True | True | 3457 | 0.567477 | 0x5d48658222669034a6ae68ea249e983171e9afeb |
| 2152 | 0.671 | 10000 | True | True | 22561 | 1.17747 | 0x55e1d60c15174e9e06d7e125169933feace1de46 |
| 1160 | 0.67 | 10000 | True | True | 2173 | 2.46051 | 0xf12999535c322dff2e4f2e062c0d737dae7c1bc5 |
| 2485 | 0.669 | 10000 | True | True | 41989 | 1.334346 | 0x4337007ab182ebe9cdb0bc4b96734c32176d44cc |
| 32 | 0.661 | 3000 | True | True | 37 | 0.466615 | 0x595caa1ce7d8cb5df54c017d07d86ed0e24a3b2c |
| 2151 | 0.645 | 10000 | True | True | 22381 | 0.4905 | 0xf11d632d9e3fc469adb3230e6cfa4a90354d2f11 |
| 1121 | 0.64 | 10000 | True | True | 1969 | 0.543329 | 0x263f25847639a1dbd77d90d307d927652520c3f4 |


(source sha256 5bd2b4300ea15061f35fe221bb44347a00ba1c173255d64269bddd50ae700f5f)

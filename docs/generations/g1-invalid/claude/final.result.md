# Score: disqualified

- does not compile: d '00'. For more information please see https://docs.soliditylang.org/en/develop/types.html#address-literals
SyntaxError: This looks like an address but has an invalid checksum. Correct checksummed address: "0x115eb53F0c60696633855F90b138178Fb40b2b2C". If this is not used as an address, please prepend '00'. For more information please see https://docs.soliditylang.org/en/develop/types.html#address-literals
   --> script/EnsFleet.s.sol:138:60:
    |
138 |     address internal constant PERMISSIONED_RESOLVER_IMPL = 0x115eb53f0C60696633855f90b138178Fb40b2B2c;
    |                                                            ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Error (9429): This looks like an address but has an invalid checksum. Correct checksummed address: "0x240b0316Df57887DBBE58b586508b19e633a14aa". If this is not used as an address, please prepend '00'. For more information please see https://docs.soliditylang.org/en/develop/types.html#address-literals
SyntaxError: This looks like an address but has an invalid checksum. Correct checksummed address: "0x240b0316Df57887DBBE58b586508b19e633a14aa". If this is not used as an address, please prepend '00'. For more information please see https://docs.soliditylang.org/en/develop/types.html#address-literals
   --> script/EnsFleet.s.sol:139:43:
    |
139 |     address internal constant MOCK_USDC = 0x240B0316dF57887dbBE58b586508b19e633a14Aa;
    |                                           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^



(source sha256 ece2b40edfb99b4e5bf07eee367c4e54e7afeffa6bba94b5dc71533fe78aa8ec)

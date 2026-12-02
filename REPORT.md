> Pre-event research for hookpit (written 2026-11-21, in Japanese). English summary: [README.md](README.md).

# CCA 後の v4 プールの初日 LP 損益(2026-11-21 実測)

すべて公開 RPC と鍵なし API で取った。トランザクションは送っていない。数字は `data/` から再現できる(手順は末尾)。

## 結論
- **母数は小さい。** 4 チェーンで CCA は 1,114 件(2025-11-13〜2026-11-20)。graduated は 274 件。ただし graduated で $10k 以上は **14 件**、$100k 以上は **10 件**しかない(13 か月で)。graduated の合計は約 $75.5M で、うち Aztec が $58.9M(78%)。
- **v4 で初日に取引が立ったのは、$100k 以上の 10 件のうち 5 件だけ**(Aztec・UMIA・wOCT・FOLD・BALANCE)。3 件は資金を Safe に送り v4 に移していない(rCAP $3.84M・FOLD/USDC $0.53M・rIDOS $0.40M)。STRATO は migrate したが 24 時間で 7 件・$23。RNBW は migrate 後 7 日間 swap なし。
- **初日の LP の損はある。ただし大きさは小さい。** 上の 5 プールの合計: 出来高 $46.0M、手数料 $182k。markout(LP から見た、プール自身の価格で測定)は **5 分後で −$643k(手数料後、出来高の −140bp)**、1 時間後 −$509k、24 時間後 −$254k(手数料前 −$437k)。CCA が置いた位置そのものの 24 時間の損益(HODL 比、手数料こみ)は、Aztec −$169k(TVL の −1.0%)、BALANCE −$59k(−22%、価格が 1/10 に)、FOLD −$4k、UMIA +$1k、wOCT +$14k。
- **dealer hook で取り返せる上限の目安は、大型 1 件あたり 5 分 markout の $35k〜$258k。年間の全 CCA で合計 $0.6M 程度。** 損の主な原因は値段がつく直後の偏った流れではなく、上場後の値崩れ(BALANCE −90%、Aztec −27%)の方が大きい。事業の母数としては薄い。ハッカソンのデモ(Aztec や UMIA の初日を再生して比べる)には足りる。
- **前提の修正:** 「migrate() は約定値に全範囲を 1 つ置くだけ」は v2 までの話。liquidity-launcher v3.0.0(2026-06-16)から、上場チームは自作の hook(IInitializerHook を継ぐもの、dynamic fee も可)と複数の位置を指定できる。ただし実際の上場は、ほぼ全部が全範囲 1 本・hook なしか strategy の hook だった。自作 hook は Base の 4 件(BITE・JollyB・AIFROG・LILY、どれも少額か試験)と Ethereum の 2 件(GAVEL・TESTAUTION の `TaxHook`)だけ。

## 1. コントラクトと差し替えの可否

確認した版: `Uniswap/continuous-clearing-auction` ce78b4d(2026-10-22)、`Uniswap/liquidity-launcher` 266c187(2026-10-05)。`vendor/` に clone した。

### CCA factory(4 チェーンとも同じアドレス、CCA README の表)
| 版 | アドレス | Base でのデプロイ block |
|---|---|---|
| v2.1.0 | 0x000000001F26a0044BaA66024e7b6599c61963F8 | 48,456,182 |
| v2.0.0 | 0x00cCa200BF124dBfA848937c553864f4B4CE0632 | 47,420,514 |
| v1.1.0 | 0xCCccCcCAE7503Cac057829BF2811De42E16e0bD5 | 41,336,767 |
| v1.0.0 | 0x0000ccaDF55C911a2FbC0BB9d2942Aa77c6FAa1D | 38,441,212 |

### Liquidity Launcher と strategy
- LiquidityLauncher v3.2.0: 0x0000FffFBE8efE702c8703aE3477FF5dE3d319C0(全チェーン同じ)。旧 v1.0.0 は 0x00000008412db3394C91A5CbD01635c6d140637C。
- LBPStrategy v3.3.0(singleton で、アドレスが v4 の hook): Mainnet 0x2EEF0e2a9a652d755AccAD95a24541A98B5CA000 / Base 0xf10124B01E9fa88b0a2eF3fA95a53B3310446000 / Unichain 0x48F55E7E8ac229aA4e2f3F2d44aa9284D86da000 / Arbitrum 0xc80f3f4497CD9ae41bf8cB5C8809620182B6E000。
- v2.0.0 の strategy factory(廃止扱い、docs/DeploymentGuide.md:172-208): FullRange は Mainnet 0x65aF3B62EE79763c704f04238080fBADD005B332 / Unichain 0xAa56d4d68646B4858A5A3a99058169D0100b38e2 / Base 0x39E5eB34dD2c8082Ee1e556351ae660F33B04252。Advanced は Mainnet 0x982DC187cbeB4E21431C735B01Ecbd8A606129C5 / Unichain 0xeB44195e1847F23D4ff411B7d501b726C7620529 / Base 0x9C5A6fb9B0D9A60e665d93a3e6923bDe428c389a。Governed は Base 0xBc869216dAD02E1A95c1478a459D064b16F41B24。Arbitrum の v2 strategy factory は表に無い(未確認)。
- 実際の strategy(Blockscout の検証済みの名前): Aztec 0xd53006d1…e080 = `VirtualLBPStrategyBasic`、wOCT 0x890681cf…2000 と STRATO 0x358ac5a3…a000 = `FullRangeLBPStrategy`、BALANCE 0x2eef…a000 = `LBPStrategy`。

### 差し替えられるか(file:line は liquidity-launcher 266c187)
- **strategy そのもの: 差し替えられる。** `distributeToken` は呼び手が渡した任意の `distribution.strategy` を呼ぶだけ(src/LiquidityLauncher.sol:49-66)。factory も誰でも使える(CCA README:31-33)。
- **hook: v3.0.0 からは差し替えられる。** `MigratorParameters.poolParameters.hook` で指定する(src/libraries/MigratorParams.sol:34-38)。条件は 3 つ。ERC165 で IInitializerHook を名乗る、`authorized()` が strategy を返す、hook アドレスに BEFORE_INITIALIZE の権限ビットがある(MigratorParams.sol:142-157)。dynamic fee の pool には hook が必須(MigratorParams.sol:106-107)。strategy 自身を hook にはできない(src/strategies/lbp/LBPStrategy.sol:79-82)。hook=0 のとき hookless の pool が既にあれば、strategy を hook にした pool に切り替わる(LBPStrategy.sol:250-256)。
- **位置: v3.0.0 からは全範囲 1 本に限らない。** `positionDefinitions` で最大 10 本と残りの全範囲を置ける(src/types/PositionPlannerTypes.sol:12-16、src/libraries/PositionPlanner.sol:31,163)。
- **v2.0.0 以前は差し替えられない。** hook は strategy 自身に固定(commit 610603e の src/strategies/lbp/LBPStrategyBase.sol:336,381 `hooks: IHooks(address(this))`)。Aztec・wOCT・STRATO はこの世代。
- hook で dealer を入れるなら、IInitializerHook を継いで beforeSwap で値段を返す hook を作り、上場チームに `poolParameters.hook` で指定してもらう形になる。公式の例は GatedSwapHook(src/periphery/hooks/GatedSwapHook.sol)。

### 後を引き継ぐ hook やサービスの名指し検索
検索した範囲: GitHub の code search(`IInitializerHook`・`LBPStrategy`)、repo 検索、awesome-uniswap-hooks、web 検索。
- **一番近いもの**: programmablehq/PROGRAMMABLE(★13、2026-11-20 更新)の `BoundedDynamicFeeHookV1`。IInitializerHook を継いだ上場用の hook で、tick の動きに応じて手数料を 0.30〜1.00% に動かす。dealer が値段を出すものではない。
- mainnet で使われた自作 hook: Ethereum の GAVEL・TESTAUTION の pool に 0xb1691d0e7a9fc12792cfcd5a06680ef10c1360cc(Blockscout 上の名前は `TaxHook`)。Base の BITE・JollyB(hook 0x3820cd74…e0cc)、AIFROG(0x385e40e1…20cc、2 本の位置)、LILY(0xad9dc748…b0c4、dynamic fee・3 本の位置、通貨は試験用の tUSDC)。Base の hook の名前は未確認(Base の Blockscout が Cloudflare で弾かれた)。
- ハッカソン作品: hrsh22/ethonline-26(CCA 後の pool に CanonicalFeeHook)、OffGrid0xDAO/r00t.fund(RegenArbHook)、prism-toggle-ai/Prophit、40-Acres/ace(RunwayHook)、kay9T/kay9-protocol。自作 strategy の例は 0xdevant/liquidity-launcher-strategies。
- 周辺ツール: Shubham-Singh-Shoora/Beacon-(全チェーンの CCA 一覧・入札 agent・SDK)、dzmbs/uniswap-cca-indexer。
- **「CCA 後の pool で dealer や AI が値段を出す hook」は見つからなかった。** 近い型の先例は Lime(ETHGlobal、MM が値段を入れる hook)、am-AMM、IntegrumSwap(RFQ)。ETHGlobal showcase の中の全文検索はしていない(web 検索だけ)。

## 2. オークションの一覧
全 1,114 件を `data/auctions_all.csv` と `data/catalog.json` に置いた。列は token・通貨・開始と終了・集めた額・約定値・graduated・資金の受け手・migrate の block と tx・poolId・hook・fee。

チェーン別: Ethereum 402 件(graduated 91)/ Base 495 件(141)/ Unichain 131 件(22)/ Arbitrum 86 件(36)。

月別(作られた月):
| 月 | 作成 | graduated | grad ≥$10k | grad ≥$100k |
|---|---|---|---|---|
| 2025-11 | 1 | 1 | 1 | 1 |
| 2025-12 | 14 | 4 | 0 | 0 |
| 2026-01 | 123 | 105 | 1 | 1 |
| 2026-02 | 37 | 24 | 2 | 1 |
| 2026-03 | 14 | 8 | 0 | 0 |
| 2026-04 | 88 | 19 | 2 | 1 |
| 2026-05 | 143 | 10 | 0 | 0 |
| 2026-06 | 154 | 29 | 3 | 3 |
| 2026-07 | 225 | 33 | 2 | 1 |
| 2026-08 | 137 | 13 | 2 | 1 |
| 2026-09 | 74 | 22 | 0 | 0 |
| 2026-10 | 77 | 18 | 1 | 1 |
| 2026-11 | 27 | 4 | 0 | 0 |

graduated で $10k 以上の 14 件(USD は終了日の ETH/USD の日足で換算。USDC は 1)。
| chain | token | 集めた額 USD | 期間(UTC) | 約定値 | v4 |
|---|---|---|---|---|---|
| ethereum | VAZT(Aztec、仮想 token → 実 AZTEC 0xa27e…62d2) | 58,880,329 | 2025-11-13〜12-06 | 1.55e-5 ETH | migrate block 23,955,288、tx 0x00121057f0e778bca3488da84a82ec08929a94e79f1c0b64c4dae6c4d3b39472、pool 0xce2899b16743cfd5a954d8122d5e07f410305b1aebee39fd73d9f3b9ebf10c2f、fee 0.05%、hook=strategy。最初の swap は block 24,439,064(2026-02-12) |
| base | UMIA | 6,112,005 | 2026-06-13〜06-18 | 0.36 USDC | block 50,780,830、tx 0x626782219eca0cd8119726c0a2030bdcfb7de06fc42cb4316a22315a6c737e67、pool 0xbc6683f3fed27bbfdfb6d9f342a29c5f2c2f02de9f9d65fb35d77d4f43a7b51e、1%、hook=strategy 0x128bed…3a80 |
| ethereum | rCAP | 3,842,507 | 2026-06-08〜06-17 | 0.0107 USDC | migrate なし(資金は Safe 0xa388cf78…69fd へ) |
| ethereum | wOCT | 2,724,926 | 2026-04-13〜04-20 | 1.24e-5 ETH | block 24,921,379、pool 0x5eb459d3fc44f3f412ef43f93fa1e44ecb4ca9cb62a16bcbd94b5d0b834ff854、0.3% |
| ethereum | STRATO | 1,344,025 | 2026-06-03〜06-11 | 5.35e-4 ETH | block 25,295,576、pool 0x92c5fc4b31…、0.3%(24 時間で 7 件だけ) |
| ethereum | FOLD/ETH | 940,604 | 2026-07-06〜07-10 | 1.2e-5 ETH | block 25,502,775、pool 0x909e4a022a7505d44b19b36fe76ee18567379ee4c9697438acde2e159c006c32、0.3%、hook なし。最初の swap は 25,789,614(FOLD/USDC の終了直後) |
| ethereum | FOLD/USDC | 532,425 | 2026-08-17〜08-19 | 0.0224 USDC | migrate なし(Safe 0x5429d8c7…c018) |
| arbitrum | rIDOS | 399,301 | 2026-02-25〜03-05 | 3.61e-5 ETH | migrate なし(Safe 0xbcf2428b…987b) |
| base | RNBW | 330,578 | 2026-01-17〜01-19 | 0.111 USDC | block 41,757,913、pool 0x33747d0908b5165b1c9f3dfd6f7652c0134bc85418af0e2753e13571ec537093、1%。migrate 後 7 日 swap なし(その先は未確認) |
| ethereum | BALANCE | 135,874 | 2026-10-20〜10-21 | 2.27e-4 ETH | block 26,241,566、tx 0xc80dc40df9dc670020a51961e141dfe324544af0c6a9b495bdce27d442449eca、pool 0xd262227cd6ad883b3d85c5138f017f90aaac0ff3ce69136c36a7280dbd009a03、0.3%、hook=LBPStrategy v3.3.0 |
| arbitrum | HUDL | 63,467 | 2026-02-05〜02-11 | 0.10 USDC | migrate なし(EOA 0x7bbfea8b…a8d0) |
| ethereum | BFX | 37,732 | 2026-08-31〜09-30 | 2.19e-5 ETH | block 26,092,319、1% |
| unichain | AGS | 28,448 | 2026-04-16〜04-21 | 9.24e-6 ETH | migrate なし(Safe 0x14806b4f…6bd8) |
| ethereum | BWLK(Boardwalk) | 23,215 | 2026-07-16〜07-19 | 1.6e-4 ETH | block 25,568,719、1% |

除外したもの: Base で偽の "USD Coin"(0xfdf2d30db46f0d56e4c6aba6a8615ec4ce30f36f)を通貨にした試験 28 件(TQO1〜4・ORBM。額面 $2M〜$5.6M)。USD に直せない通貨(IMD・XAUt0・AAPLc・NVDAc・METAc・RARE・tUSDC)の graduated 15 件は「$10k 以上」の数に入れていない。

## 3. 初日の LP 損益
- **やり方**: migrate した block から 48 時間の Swap を PoolManager から poolId で絞って取り、最初の 24 時間の swap を測る。migrate 後 48 時間 swap が無い pool(Aztec・FOLD/ETH)は、最初の swap から 24 時間を測る。LP の損益 = −(利用者が受け取った token × P_h) − (利用者が受け取った通貨)。P_h は t+5 分・1 時間・24 時間の時点のプールの価格(直前の swap 後の sqrtPrice)。v4 の amount は手数料こみなので、これが「手数料後」。「手数料前」は手数料後から手数料収入(入力側 × fee)を引いた値。送り手は tx の from。基準の作り方は <other-project>/flowfee.py に倣ったが、外部の参照価格は無いのでプール自身の価格を使った。
- 位置の損益(HODL 比)は CCA が置いた全範囲の位置だけで出した。IL = 2√k/(1+k) − 1(k = 24 時間後の価格 / 初めの価格)。手数料の取り分 = 各 swap の手数料 × (位置の L / swap 時の L)。

主な 5 プール(初日に取引が立った $100k 以上のもの):
| token | LP TVL USD | swap 件数 | 出来高 USD | 手数料 USD | 5分 後/前 | 1時間 後/前 | 24時間 後/前 | 5分 bp(後) | 上位5の割合 | 送り手 | 最初の5ブロック |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Aztec | 16,496,815 | 5,880 | 9,291,213 | 4,646 | −257,870 / −262,515 | −231,533 / −236,179 | −165,918 / −170,563 | −278 | 42% | 760 | 6 件・5% |
| UMIA | 2,444,802 | 7,432 | 8,081,518 | 80,815 | −163,219 / −244,034 | −115,436 / −196,251 | +1,691 / −79,124 | −202 | 8% | 1,220 | 22 件・4% |
| wOCT | 572,384 | 2,882 | 4,869,082 | 14,607 | −87,278 / −101,886 | −23,708 / −38,315 | +14,767 / +160 | −179 | 12% | 1,049 | 0 件(最初の swap は migrate の 18 block 後) |
| FOLD | 589,891 | 13,280 | 22,064,406 | 77,203 | −99,431 / −176,634 | −96,666 / −173,869 | −36,313 / −113,516 | −45 | 10% | 2,388 | 43 件・1% |
| BALANCE | 271,749 | 12,282 | 1,693,423 | 5,080 | −35,444 / −40,525 | −41,561 / −46,641 | −68,715 / −73,795 | −209 | 14% | 9,356 | 52 件・8% |
| **合計** | 20,375,641 | 41,756 | 45,999,642 | 182,351 | **−643,242** / −825,593 | −508,904 / −691,255 | **−254,488** / −436,838 | −140 | | | |

CCA の位置だけの 24 時間の損益(HODL 比):
| token | 24h 価格比 | IL USD | 手数料の取り分 USD | 差引 USD | TVL 比 |
|---|---|---|---|---|---|
| Aztec | 0.731 | −173,290 | 4,593 | −168,697 | −1.0% |
| UMIA | 1.578 | −80,139 | 80,815 | +676 | 0.0% |
| wOCT | 1.036 | −90 | 14,544 | +14,454 | +2.5% |
| FOLD | 2.070 | −56,771 | 53,214 | −3,557 | −0.6% |
| BALANCE | 0.105 | −62,058 | 3,172 | −58,886 | −21.7% |

読み方:
- 5 分 markout はどれも負(−45〜−278bp)。上場直後の流れが LP に不利なのは確か。ただし 24 時間では UMIA・wOCT は手数料で取り返し、FOLD は手数料が損の 2/3 を埋めた。
- 送り手は散っている。上位 5 アドレスの割合は 8〜14%(Aztec だけ 42%、1 位は 11%)。同じ block や最初の 5 block の取引は出来高の 1〜8% だけ。「migrate 直後の数 block で狙い撃ち」は大きくない。
- 複数のプールに顔を出す同じ送り手がいる: 0xae2fc48352…(Aztec 10.5%、FOLD 2.1%、ETH/BFX の上位)、0x3ee92cd009…(wOCT・CORN の 1 位)。初日を回る bot か MM と見られる(中身は未確認)。
- Aztec の最初の swap(block 24,439,064、tx 0x308eb7680848a2f5731e5a93dff26461816e7d8fd57fa77f3415e7dba0b9cd27)は、strategy の解除と同じ tx の中で 249 ETH 分を売っている。送り手は 0x0e63ee1a039bcc422b1baaf65c7ae30c497d3fc8。
- 小さいプール(LILUNI・FRONG・UNICORN など $1k〜$10k、22 件)も `data/lp_all.json` に入れた。合計の規模は小さい。

## 4. 判断の材料
- **(1) 件数**: 意味のある規模の上場($100k 以上)は 13 か月で 10 件、月 1 件に届かない。うち v4 で初日の取引が立つのは半分。Uniswap Web アプリで始められるようになっても(2026-02〜)、作られる数は増えた(月 74〜225 件)が、graduated で $10k を超えるのは月 0〜3 件のまま。
- **(2) 損の大きさ**: 主な 5 件の初日 5 分 markout の合計は −$643k(1 件平均 −$129k、出来高の −140bp)。dealer hook が 5 分の逆選択を全部消せても、年に $0.6M 規模。24 時間の手数料こみでは −$254k で、そのうち −$166k は Aztec 1 件。BALANCE(−22%)のような損は値崩れによるもので、値付けでは避けにくい。
- **(3) 差し替えの入口はある**: v3 の LBPStrategy は自作 hook と複数の位置を正式に受け付ける。上場チームに「この hook を指定して」と頼む形で入れる。ただ今のところ、ほとんどの上場は全範囲・hook なしを選んでいる。
- ハッカソン向けの材料: Aztec(5 分で −278bp、TVL $16.5M)と UMIA(5 分で −202bp、24 時間で手数料が IL を埋めた)は、「初日の 5 分を dealer が持てばどうなったか」を再生して比べる題材に使える。

## 5. 絞ったこと・分からなかったこと
- Base の AuctionCreated は Tenderly の公開 RPC で 1,000 block ずつ、38,441,212〜60,206,043 を全部走査した。Arbitrum は arb1 で 400,000,000〜526,120,824 を走査した(この開始は v1.0.0 公開の 2025-11 より前)。Ethereum と Unichain は Blockscout の factory のログを全件取った。
- 公式 4 factory 以外で作られた CCA(自分で factory をデプロイした場合)は数えていない。
- migrate の探索は、資金の受け手(strategy)のログから Initialize を含む tx を探した。窓は Ethereum・Unichain・Arbitrum が終了から 30 日、Base は 3 日。Base の RNBW の最初の swap は 7 日まで探して見つからず、その先は未確認。
- LP 損益を測ったのは、migrate 済みで USD に直せるもの(全 36 件中、Ethereum 18・Unichain 9・Base 9・Arbitrum 1 を回した)。markout はプール自身の未来の価格で測ったので、外部の価格(CEX など)と比べた逆選択ではない。後から足された他人の LP も pool の損益に入る(位置の損益の表は CCA の位置だけ)。
- ETH/USD は CoinGecko の日足(2025-11-22 から)。それより前は最初の値で代用した。
- Routescan が swap のログの data を空で返すことがまれにあった。その block は RPC で取り直した(Aztec で 3 件)。
- 使った入口: Blockscout v2(Ethereum・Unichain)、Routescan(Ethereum のログ)、公開 RPC(rpc.mevblocker.io・ethereum-rpc.publicnode.com・arb1.arbitrum.io・gateway.tenderly.co/public/base と /unichain)、CoinGecko。Base の Blockscout・Basescan・Arbitrum の Blockscout は Cloudflare か 403 で使えなかった。

## 再現
```
python3 fetch_auctions.py                     # Ethereum/Unichain(Blockscout)
python3 scan_rpc_auctions.py base 38441212 8  # Base(1000 block ずつ、約 2 時間)
python3 scan_rpc_auctions.py arbitrum 400000000
python3 enrich.py                             # configData を解き、今の状態を読む
python3 find_migration.py CHAIN 1000          # migrate の tx・poolId・hook・位置
python3 run_measure.py CHAIN N                # 初日の swap と markout
python3 catalog.py; python3 tables.py         # 一覧・月別・表
```

## 6. 追加(2026-11-21 夕): Robinhood Chain・他 4 チェーン・Elysium
スクリプト: newchains.py(AuctionCreated と LiquidityLauncher のログ)、newchains_catalog.py(状態の読み取り)、rh_strategy_logs.py・rh_migr.py(migrate)、rh_slop.py。データは data/newchains/。rpc.py・logs.py・measure.py・run_measure.py には robinhood の設定を足しただけ。

### 6.1 アドレス
- Robinhood Chain(4663、RPC rpc.mainnet.chain.robinhood.com、head 119,718,224): CCA factory v2.1.0・v2.0.0・v1.1.0 は 4 チェーンと同じアドレスに code あり。v1.0.0 は無し。LiquidityLauncher v3.2.0 も同じアドレス。
- 件数は factory の nonce(= 作った契約数 + 1)で確かめた。Robinhood では nonce と AuctionCreated の件数が一致した(v2.1.0 5,568 = 5,567+1)。

| チェーン | CCA 件数(v2.1.0/v2.0.0/v1.1.0/v1.0.0) |
|---|---|
| Robinhood Chain | 5,580(5,567/11/2/0) |
| Arc(5042) | 133(133/0/0/0) |
| Avalanche | 20(19/1/0/0 ※v1.0.0 factory は code ありで nonce 1=0 件) |
| XLayer | 3(2/1/0/0) |
| Ink | 1(1/0/0/0) |
| Elysium(99901) | 0(factory も launcher も code なし) |

### 6.2 Robinhood Chain の CCA
| 月 | 作成 | graduated | grad ≥$10k | grad ≥$100k | grad の額 USD |
|---|---|---|---|---|---|
| 2026-07 | 507 | 107 | 2 | 1 | 321,021 |
| 2026-08 | 3,452 | 632 | 37 | 4 | 2,103,954 |
| 2026-09 | 681 | 315 | 3 | 2 | 674,169 |
| 2026-10 | 826 | 689 | 0 | 0 | 16,725 |
| 2026-11 | 114 | 29 | 1 | 1 | 993,870 |
| 計 | 5,580 | 1,772 | 43 | 8 | 4,109,740 |

- graduated の中央値は $3.6。$1k 以上は 189 件。通貨は ETH 5,327 件・USDG(0x5fc5360d…)113 件。
- 資金の受け手: LBPStrategy 0x05d55239…6000 が 5,065 件、v3.3.0 の 0xbf1ab81f…e000 が 472 件。pools.trade の Crowd Launch(CCA 4 時間)と見られる。
- $100k 超の 8 件: SLOP $988k(USDG、11-02〜11-10、独自 strategy 0x037af830、1%・hook 0xbea11b03…3a80 の pool に移行、tx 0x25e64d72…0173)、NOTE $283k(USDG、1%)、GOAT $278k、XBOW $221k、CHWDR $156k、SNOW $152k、FROGE $133k、CORNYBOB $107k。
- migrate: $10k 以上 43 件のうち 42 件で Migrated を確認。ほぼ全部が hook なし・0.25%・全範囲 1 本。例外は LOOT(dynamic fee、hook 0xd29470f5…2080、authorized()=0x05d5 strategy、位置 3 本)と SLOP。
- 8 月の山は 08-05〜08-08 に集中している(pools.trade の公開 08-05)。10 月以降 $10k 超はほぼ無い。
- 初日の markout は測定中だった(run_measure.py robinhood 12 → data/lp_robinhood.json、SLOP は rh_slop.py → data/lp_robinhood_slop.json)。この章を書いた時点では結果が出ていない。

### 6.3 Robinhood Chain の LiquidityLauncher のほかの使われ方
- TokenDistributed は 64,577 件。行き先の strategy の内訳: InstantLaunch 型 0x23f82095… 56,148・0xad44d55e… 3,240・0x7c48dde3… 812・0xc9566675… 95(どれも LP_FEE 2500=25bp・供給 10 億)。UniversalRouterStrategy 型 0x1242c943… 25,216。LBPStrategy 0x05d5… 3,252・0xbf1a… 471。
- 一番多いのは CCA ではなく、0.25% 固定の即時上場(約 6 万件)。

### 6.4 Elysium
- CCA factory・LiquidityLauncher・LBPStrategy は無い。Permit2 0x000000000022D473…・CREATE2 deployer 0x4e59b448…・Multicall3 はある。
- CCA factory は CREATE2 deployer で誰でも出せる(script/deploy/DeployContinuousAuctionFactory.s.sol)。Robinhood の v2.1.0・v2.0.0 は protocolFeeController()=0 なので、同じ引数なら同じアドレスにできる見込み(未実行)。LBPStrategy は PoolManager・PositionManager がチェーンごとに違うので、hook ビットを掘って新しく出す必要がある。
- v4 Initialize(全期間 0〜9,103,337): 計 182,550 件。PoolManager 0xe2e105d3…23f1 が 130,739、0x06c63714…c4(Boxa V1 の自前)45,464、0x5c54a729…37da 3,799、0xb308b5df… 1,614。
- hook 別: Montra 0x6b1216a4…f8ec(registry の hooks() で確認)103,571、Boxa V1 0xb3e25cdf… 43,438・0xbcc1f22d… 1,914、hook なし 10,319、Ascend 0xe0def422… 4,975、0x86809655…(0x5c54 PM)3,743、Volta 0x3ab88ddc… 3,485。

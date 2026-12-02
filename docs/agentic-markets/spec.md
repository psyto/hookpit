# 仕様 v0: 上場初日の hook を AI が書いて戦う(作業名 hookpit)

ETHGlobal Agentic Markets(2026-12-03〜12-07 02:00 JST、Continuity 部門)用。開始前(12-02)に書いた。開始前からある物は本リポの 11-21 の調査(REPORT.md・replay_policies.py・データ、DATA_SHA256.txt)とこの仕様だけで、以下で「作る」と書いた物はすべて大会中に作る。

## 1. 一言

上場初日の暴落から LP を守る Uniswap v4 hook を、AI(Claude Code と Codex)が書いて本物の初日の流れで戦わせる。負けた AI は勝った hook を読んで書き直す。最後の勝者は公式の CCA → LBPStrategy → v4 の上場に付けて Sepolia で動かす。

## 2. 問い

**普通の買い手を高い手数料に巻き込まずに、LP に損をさせる流れからだけ取れるか。**

12-02 に手元で確かめたこと(frontier.py、数字は 5 分 markout・M2):

| | 一律 0.3% | 一律 1% | 一律 10% | 人の答え: 5% から 4h で減衰 | 神の目: 悪い流れにだけ 10%、他は 0.3% |
|---|---|---|---|---|---|
| Aztec の LP | −$237k | −$190k | +$190k | −$115k | −$26k |
| Aztec の普通の買い手の平均手数料 | 0.30% | 1.00% | 10.00% | 0.94% | 0.30% |
| FOLD の LP | −$111k | +$38k | +$1.58M | +$426k | +$601k |
| FOLD の普通の買い手の平均手数料 | 0.30% | 1.00% | 10.00% | 3.00% | 0.30% |

- LP の損益だけで順位をつけると、一律 10% が全部のプールで勝つ(普通の買い手は手数料で逃げない前提のため)。**だから採点は 2 軸にする**(§5)。
- 神の目は未来を見ているので実現できない。hook が見られるのは過去と今だけ。この差をどこまで詰められるかが試合。

## 3. 題材のデータ

- 本リポの 11-21 の調査で取った、CCA で上場し v4 に移った大型 5 件の初日 24 時間の swap(Aztec 5,880・UMIA 7,432・wOCT 2,882・FOLD 13,280・BALANCE 12,282、計 41,756 件)。各 swap に block・時刻・送り手(tx.origin)・router・量・直前の値段と流動性・実際の手数料・5 分/1 時間/24 時間後の値段で測った LP の markout がある。
- **学習用 4 件**(UMIA・wOCT・FOLD・BALANCE)は agent に渡す。**Aztec は伏せる**。agent に Aztec のデータも成績も見せない。Aztec の成績は最後と動画でだけ出す。
- 加えられれば: 大会中に mainnet の CCA が v4 に移って初日の取引が立った場合、その 1 件を「本番の初見の試験」にする(起きるかは分からない。約束しない)。

## 4. hook の決まり(agent が書く物)

- Solidity の Uniswap v4 hook。共通の土台 `HookpitBase`(大会中に作る)を継承する。土台は uniswap-hooks の `BaseHook` と liquidity-launcher の `InitializerHook` を継承し、LBPStrategy の上場にそのまま付けられる(liquidity-launcher TechnicalReference「LBP Hook Requirement」: 0 でない hook は InitializerHook 継承・`authorized()` が strategy・動的手数料のプールは hook 必須)。
- agent が書くのは `beforeSwap` で返す手数料(動的手数料の上書き)と、`afterSwap` での観測(自分の storage に記録)だけ。
- **禁止**: ReturnDelta 系の権限(取引者のトークンを抜けるため)、外部への呼び出し、`selfdestruct`・`delegatecall`、手数料 10% 超(土台が切り詰める)。
- hook が見られるもの: PoolManager の今の状態(値段・流動性)、`block.timestamp`・`block.number`、`sender`(router)、`tx.origin`(送り手)、取引の向きと量、自分の storage(過去の観測)。未来は見られない。
- 注: 同じ送り手が複数のプールに出る(REPORT.md: 0xae2fc48352… が Aztec と FOLD)。送り手で見分ける hook は伏せた Aztec でも効きうる。これは実際の hook でもできることなので禁止しない。

## 5. 採点

各 swap について、hook が決めた手数料 f と、記録の「手数料前の LP の markout」pre(= 記録の m5 − 記録の手数料収入)を使う。取引者の 5 分の得 edge = −pre。

- **普通の買い手**: edge ≤ 0(5 分で損かとんとん)の取引。手数料で逃げないとみなす(M2 の前提)。
- **悪い流れ**: edge > 0 の取引。edge ≤ f·N なら来ない(LP の損 pre を避けられる)。来れば pre + f·N。
- **LP の取り分** = Σ(来た取引の pre + f·N)を USD に直したもの。プールごとに出来高で割った bp も出す。
- **普通の買い手の負担** = 普通の買い手が払った手数料 ÷ その出来高(出来高で重みをつけた平均手数料)。

**順位**: 普通の買い手の負担が **1.00% 以下** のプールでだけ LP の取り分を数える。上限を超えたプールの点は「一律 1%」の点にする(上限を守った一番素朴な答えに落とす)。学習用 4 件の bp の平均で順位をつける。Aztec は別に出す。

- 一律 1% が上限ちょうどの基準になる。人の答え(5% から 4h で減衰)は Aztec 以外で上限を超える(UMIA 4.06%・FOLD 3.00%)ので、上限の中に収まる人の答え(例: 減衰の速さを上限に合わせた版)を開始時に 1 本決めて基準に加える。
- 画面と動画では、横軸 = 普通の買い手の負担、縦軸 = LP の取り分の散布図に、一律の手数料の曲線・上限の線・神の目の点を描き、各世代の hook がどこに来るかを見せる。
- M1(流れは変わらない)と 1 時間・24 時間の markout も参考に出す。順位には使わない。

**限界**(README と動画で先に言う): 手数料が変われば流れも値段の経路も変わる。M2 は「悪い流れは得が手数料以下なら来ない・普通の買い手は逃げない」という単純な仮定。値段の経路は記録のまま。だから結果は「この仮定のもとでの比較」であり、実際の LP の儲けの約束ではない。

## 6. 採点器(大会中に作る)

- **本物の v4 の PoolManager** を forge の中に置き、hook を付けたプールで記録の swap を 1 件ずつ実行する。各 swap の前に `vm.store` でプールの値段と流動性を記録の直前の値に戻し、`vm.warp`・`vm.roll` で時刻と block を、`vm.prank(router, origin)` で送り手を記録どおりにする。hook の `beforeSwap`・`afterSwap` は本物の呼び出しで動く。実際にかかった手数料は Swap イベントから読む。
- 位置は全範囲の 1 本(CCA の移行の実態に合わせる)なので tick をまたがない。
- 確かめること(12-03 の最初): (a) 記録の手数料のままの hook で、Python の replay_policies.py と点が一致する(誤差は丸めのみ)。(b) 一律・減衰の基準も一致する。(c) 4 万件の実行時間。PoolManager の storage の位置(StateLibrary の POOLS_SLOT と offset)を `vm.store` で書けるかは最初に確かめ、無理なら PoolManager の代わりに採点器自身が hook を呼ぶ形に落とす(この場合も hook のコードは同じ)。
- ffi は切る。agent の hook は採点器の外から何も読めない。

## 7. 世代の回し方

- 選手: Claude Code(`claude -p`)と Codex(`codex exec`)。基準: 実際の手数料・一律 0.3%/1%/3%・人の答え・神の目(参考、順位外)。
- 第 0 世代: 両 agent に同じお題(この仕様の §2・§4・§5、土台、学習用 4 件のデータ、手元の採点器)を同時に渡す。時間の上限つき。
- 第 n 世代: 各 agent に、順位表(学習用のみ)・相手の hook のソース・自分の hook が一番損をした場面の一覧を渡し、書き直させる。3〜5 世代。
- **凍結**: 各世代の提出は採点の前に commit し、sha256 を docs/generations.md に書く。Aztec の採点は凍結の後にだけ回し、結果を agent に渡さない。
- agent への指示文と出力はすべてリポに置く(大会の AI 利用の規則)。

## 8. Sepolia での上場(Uniswap の差し込み口)

- 公式の配備を使う(12-02 に eth_getCode で確認): CCA factory v2.1.0 `0x000000001F26a0044BaA66024e7b6599c61963F8`、CCALens `0xc3C65F5453A3674aDb693cbdA3C842545cD30f53`、LBPStrategy v3.3.0 `0x95434E898Af471945Cab33D5064d2aC1A6Ba2000`。
- 流れ: 試験用トークンを作る → LBPStrategy の `initializeDistribution` で CCA を開き、`poolParameters.hook` に勝者の hook(許可ビットに合うアドレスを CREATE2 の salt で探す)を指定 → 自分の財布数個で入札 → `migrate()` → 勝者の hook 付きの v4 プールで数回 swap し、手数料が変わるのを Sepolia のエクスプローラで見せる。
- 未確認: LBPStrategy の `initializeDistribution` の引数の細部(開始時に読む)。

## 9. ENS(ENSv2・Sepolia)

- 親の名前の下に、agent と各世代の hook のサブネームを付ける(例 `claude.<親>.eth`・`g3.claude.<親>.eth`)。
- text record(ENSIP-26 の agent の記録に合わせる): 世代・hook のアドレス・学習用の点・普通の買い手の負担・親の hook・提出の sha256。
- **淘汰**: 世代ごとに負けた系統のサブネームを外す。順位表のページは ENS からサブネームを読んで並べる(値の固定はしない。ENS 賞の条件)。
- 未確認: ENSv2 の Sepolia での登録の手順(<other-project> の Tokyo での手順を開始時に読む)。

## 10. 見せる物

- live demo: 順位表のページ(ENS と Sepolia から読む)+ 再生(Aztec の初日の値段の線と、hook ごとの LP の残高が並んで動く)+ 散布図。置き場所は開始時に決める。
- 動画 2〜4 分(本人の声、英語): 暴落の再生 → 第 0 世代は人の答えに負ける → 相手の hook を読んで盗む差分 → 伏せた Aztec での最終結果 → Sepolia の上場に勝者を付ける → ENS の系統樹。

## 11. やらないこと

- mainnet に AI の hook を配備しない。実際の LP の儲けを約束しない。
- 値段の経路を作り直す模擬はしない(時間が余れば検討)。
- 外部の人の hook の受け付けはしない(大会後の検討)。

## 12. 日程(途中で止めても出せる順)

| 日 | 作る物 | ここで止めたら |
|---|---|---|
| 12-03 | 土台・採点器・基準が Python と一致 | ベンチとして出せる |
| 12-04 | 世代の回し方・3 世代・凍結 | 試合として出せる |
| 12-05 | Sepolia の上場・ENSv2・順位表のページ | ENS を削って出す |
| 12-06 | 動画・README・FEEDBACK.md・DISCLOSURE.md・public 化・Uniswap のフォーム | 締切 12-07 02:00 JST |

## 13. 決めていないこと

- 作品の名前(hookpit は仮)と ENS の親の名前。
- 上限 1.00% の値と、上限内に収まる人の答えの形。
- live demo の置き場所。
